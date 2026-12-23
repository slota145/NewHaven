class_name Benchmark
extends CanvasLayer
## The performance test from the main menu: the game screen with a village that grows in stages. For each
## stage it measures the simulation (a whole day as fast as it goes) and drawing at 8×, seen from above and
## from near. The report is text (tabs between columns), shown and kept by the menu, easy to send on.
## The same seed every time, so devices and versions can be compared. Nothing of it is saved as a game.

const FILE := "user://benchmark.txt"
const SEED := 4242
## One unit: homes, work and food for about 40 people.
const UNIT: Array[StringName] = [&"storehouse", &"field", &"field", &"mill", &"bakery", &"woodcutter", &"woodcutter",
	&"sawmill", &"sawmill", &"house_medium", &"house_medium", &"house_medium", &"house_medium", &"house_medium",
	&"house_medium", &"house_medium", &"house_medium", &"house_medium", &"house_medium"]
const UNIT_FAMILIES := 10
const UNIT_CHILDREN := 20
const HOUR := 9
const FAR := 110.0
const NEAR := 28.0
## Time of a frame spent on the simulation while preparing, and the longest preparation of a stage.
const STEP_BUDGET_USEC := 25000
const PREPARE_LIMIT_SECONDS := 60.0
const COLUMNS: Array[String] = ["Ludzie", "Budynki", "FPS z góry", "najgorszy 1%", "FPS z bliska", "najgorszy 1%",
	"Symulacja ms/tick", "Tempo ×8", "CPU ms", "GPU ms", "Rysowania", "Trójkąty tys."]

signal finished(report: String)

## Units at each stage and seconds of measuring one view (tests use less).
static var stages: Array[int] = [1, 2, 4, 8, 12]
static var seconds := 5.0

var runner: SimRunner
var rig: CameraRig
var _units := 0
var _radius: Dictionary[StringName, int] = {}
var _centre := Vector2i.ZERO
var _rows: Array[PackedStringArray] = []
var _smooth_people := 0
var _stopped := ""
var _label: Label


static func setup() -> GameSetup:
	var s := DefDatabase.setup(&"sandbox")
	s.settlement_name = "Test wydajności"
	s.world_seed = SEED
	s.region_size = 256
	s.starting_families = 1
	s.starting_children = 0
	s.build_time_multiplier = 0.01
	s.starting_goods[&"bread"] = 1000000
	return s


func _ready() -> void:
	layer = 10
	# covers the game's own buttons
	var cover := ColorRect.new()
	cover.color = Color(0, 0, 0, 0)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var panel := PanelContainer.new()
	panel.add_child(UiStyle.margin(row, 12))
	cover.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.offset_top = 120
	panel.offset_bottom = 120
	_label = UiStyle.label("Test wydajności…", 22)
	row.add_child(_label)
	var stop := UiStyle.button("Przerwij", Vector2(120, 48))
	stop.pressed.connect(func() -> void: stop_test("przerwany"))
	row.add_child(stop)
	run.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		stop_test("przerwany wyjściem z gry")


## Ends the test early; what has been measured so far is kept.
func stop_test(why: String) -> void:
	_stopped = why


func run() -> void:
	var vsync := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var sim := runner.simulation
	@warning_ignore("integer_division")
	_centre = Vector2i(sim.routine.camp() % sim.region.size, sim.routine.camp() / sim.region.size)
	for i: int in stages.size():
		var title := "Test wydajności: etap %d z %d" % [i + 1, stages.size()]
		_label.text = title + " · buduję wioskę"
		await _grow(stages[i])
		_label.text = title + " · mija dzień"
		var tick_ms := await _pass_day()
		_label.text = "%s · %d osób" % [title, sim.population.count()]
		runner.clock.set_speed_index(SimClock.SPEEDS.size() - 1)
		var far := await _measure(FAR)
		var near := await _measure(NEAR)
		runner.clock.set_paused(true)
		if _stopped != "":
			break
		_add_row(tick_ms, far, near)
		if minf(far["fps"], near["fps"]) < 6.0:
			_stopped = "zakończony wcześniej: za wolno na większą wioskę"
			break
	RenderingServer.viewport_set_measure_render_time(view, false)
	DisplayServer.window_set_vsync_mode(vsync)
	var report := _report()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(report)
		f.close()
	finished.emit(report)


## Adds buildings and settlers up to the number of units.
func _grow(units: int) -> void:
	var sim := runner.simulation
	runner.clock.set_paused(true)
	while _units < units and _stopped == "":
		for id: StringName in UNIT:
			_place(id)
			await get_tree().process_frame
		sim.population.add_settlers(UNIT_FAMILIES, UNIT_CHILDREN)
		sim.workforce.mark_changed()
		_units += 1


## The nearest free spot to the camp, 2 m from other buildings. Each kind goes on from where it last found one.
func _place(id: StringName) -> void:
	var sim := runner.simulation
	var def: BuildingDef = sim.building_defs[id]
	@warning_ignore("integer_division")
	for r: int in range(_radius.get(id, 6), sim.region.size / 2, 2):
		for z: int in range(_centre.y - r, _centre.y + r + 1, 2):
			var edge := absi(z - _centre.y) == r
			for x: int in range(_centre.x - r, _centre.x + r + 1, 2 if edge else r * 2):
				var turn := (x + z) / 2 % 2
				var around := Rect2i(Vector2i(x, z), BuildingSystem.rotated_size(def, turn)).grow(2)
				if _free(sim, around) and sim.buildings.check(id, Vector2i(x, z), turn) == BuildingSystem.Problem.NONE:
					sim.buildings.place(id, Vector2i(x, z), turn)
					_radius[id] = r
					return


func _free(sim: Simulation, rect: Rect2i) -> bool:
	for z: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if sim.buildings.at(Vector2i(x, z)) != 0:
				return false
	return true


## Runs the simulation to the next day's morning. Returns the average milliseconds of a tick.
func _pass_day() -> float:
	var sim := runner.simulation
	var day := sim.calendar.day(sim.tick) + 1
	# always at harvest time: the most people and the most to draw on the fields
	for b: Building in sim.farming.fields():
		Farming.put(b, sim.building_defs[b.def_id], Farming.MOW_FROM + 0.01, sim.tick)
	var start := Time.get_ticks_msec()
	var used := 0
	var ticks := 0
	while _stopped == "" and (sim.calendar.day(sim.tick) < day or sim.calendar.hour(sim.tick) != HOUR):
		var from := Time.get_ticks_usec()
		while Time.get_ticks_usec() - from < STEP_BUDGET_USEC \
				and (sim.calendar.day(sim.tick) < day or sim.calendar.hour(sim.tick) != HOUR):
			sim.step()
			ticks += 1
		used += Time.get_ticks_usec() - from
		if Time.get_ticks_msec() - start > PREPARE_LIMIT_SECONDS * 1000.0:
			break
		await get_tree().process_frame
	return used / 1000.0 / maxi(ticks, 1)


## Watches the village from a distance while the camera turns slowly around it.
func _measure(distance: float) -> Dictionary[String, float]:
	var view := get_viewport().get_viewport_rid()
	rig.distance = distance
	rig.target = Vector3(_centre.x, 0.0, _centre.y)
	rig.snap()
	# new shaders and shadows settle first
	var settle := Time.get_ticks_msec()
	while Time.get_ticks_msec() - settle < seconds * 300.0:
		await get_tree().process_frame
	var times: Array[float] = []
	var cpu := 0.0
	var gpu := 0.0
	var calls := 0.0
	var triangles := 0.0
	var start := Time.get_ticks_usec()
	var last := start
	var first_tick := runner.simulation.tick
	while last - start < seconds * 1000000.0 and _stopped == "":
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		rig.yaw += (now - last) / 1000000.0 * 0.15
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		triangles += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var out: Dictionary[String, float] = {"fps": 0.0, "low": 0.0, "cpu": 0.0, "gpu": 0.0, "calls": 0.0, "triangles": 0.0, "pace": 0.0}
	if times.is_empty():
		return out
	var n := times.size()
	var real := (last - start) / 1000000.0
	times.sort()
	out["fps"] = n / real
	out["low"] = 1000.0 / maxf(times[mini(floori(n * 0.99), n - 1)], 0.001)
	out["cpu"] = cpu / n
	out["gpu"] = gpu / n
	out["calls"] = calls / n
	out["triangles"] = triangles / n
	out["pace"] = (runner.simulation.tick - first_tick) / (real * runner.clock.base_rate * SimClock.SPEEDS[-1])
	return out


func _add_row(tick_ms: float, far: Dictionary[String, float], near: Dictionary[String, float]) -> void:
	var sim := runner.simulation
	var people := sim.population.count()
	if minf(far["fps"], near["fps"]) >= 30.0:
		_smooth_people = maxi(_smooth_people, people)
	var gpu := maxf(far["gpu"], near["gpu"])
	_rows.append(PackedStringArray([str(people), str(sim.buildings.buildings.size()),
		"%.0f" % far["fps"], "%.0f" % far["low"], "%.0f" % near["fps"], "%.0f" % near["low"],
		"%.2f" % tick_ms, "%d%%" % roundi(minf(far["pace"], near["pace"]) * 100.0),
		"%.1f" % maxf(far["cpu"], near["cpu"]), "%.1f" % gpu if gpu > 0.0 else "?",
		"%.0f" % maxf(far["calls"], near["calls"]), "%.0f" % (maxf(far["triangles"], near["triangles"]) / 1000.0)]))


## Lines about the device, then the table: a line of column names and one line for each stage.
func _report() -> String:
	var version := str(ProjectSettings.get_setting("application/config/version"))
	var size := DisplayServer.window_get_size()
	var lines: PackedStringArray = [
		"NewHaven %s (kompilacja %d) · %s" % [version, Updater.build, Time.get_datetime_string_from_system(false, true)],
		"%s %s · %s · %s (%d rdzeni)" % [OS.get_name(), OS.get_version(), OS.get_model_name(), OS.get_processor_name(), OS.get_processor_count()],
		"%s · %d × %d · ekran %.0f Hz · pamięć grafiki %d MB" % [RenderingServer.get_video_adapter_name(), size.x, size.y,
			DisplayServer.screen_get_refresh_rate(), roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)],
		"Płynnie (co najmniej 30 FPS): do %d osób" % _smooth_people if _smooth_people else "Płynnie (co najmniej 30 FPS): na żadnym etapie",
	]
	if _stopped != "":
		lines.append("Test %s." % _stopped)
	lines.append("\t".join(PackedStringArray(COLUMNS)))
	for row: PackedStringArray in _rows:
		lines.append("\t".join(row))
	return "\n".join(lines)
