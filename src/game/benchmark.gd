class_name Benchmark
extends CanvasLayer
## The performance test from the main menu: the game screen with a village that grows in stages. For each
## stage it measures the simulation (a whole day as fast as it goes) and drawing at 8×, seen from above, from
## near, in the port and in the rain. From the fourth unit on there is everything one can build: every workshop, all animals with
## full herds, roads and carts, a port with a ship, a shipyard and a cutter. The report is text (tabs between columns), shown and kept by the menu, easy to send on.
## The same seed every time, so devices and versions can be compared. Nothing of it is saved as a game.

const FILE := "user://benchmark.txt"
const SEED := 4242
## One unit: homes, work and food for about 40 people.
const UNIT: Array[StringName] = [&"storehouse", &"field", &"field", &"mill", &"bakery", &"woodcutter", &"woodcutter",
	&"sawmill", &"sawmill", &"house_medium", &"house_medium", &"house_medium", &"house_medium", &"house_medium",
	&"house_medium", &"house_medium", &"house_medium", &"house_medium", &"house_medium"]
## With each unit one of these as well, by turns: together with UNIT and PORT every kind of building there is
## (tests/test_benchmark.gd watches over that).
const MORE: Array[Array] = [
	[&"granary", &"coop", &"garden", &"sheep_pasture", &"hunter_lodge", &"tannery"],
	[&"pig_pen", &"shoemaker", &"tailor", &"gatherer_hut", &"house_small", &"town_house", &"quarry"],
	[&"cow_pasture", &"dairy", &"cart_shed", &"fisher_hut", &"house_large", &"orchard"],
	[&"sheep_pasture", &"pig_pen", &"cow_pasture", &"coop", &"brewery", &"hop_garden", &"tavern", &"inn", &"apiary", &"salt_works", &"pottery", &"tar_yard", &"vineyard", &"winery", &"ore_mine", &"iron_works", &"forge", &"stud", &"olive_grove", &"oil_mill", &"bathhouse", &"spice_garden", &"spice_house", &"woad_field", &"dye_house", &"watch_house", &"powder_mill"]]
const PORT: Array[StringName] = [&"shipyard", &"big_shipyard", &"net_house", &"harbour_store", &"harbour_crane", &"fish_market", &"harbour_office", &"battery"]
## Inside the walls: where they stand in the castle.
const COURT: Dictionary[StringName, Vector2i] = {&"castle_keep": Vector2i(21, 9), &"training_yard": Vector2i(6, 15), &"castle_well": Vector2i(17, 13), &"long_table": Vector2i(15, 24), &"campfire": Vector2i(8, 25),
	&"castle_barracks": Vector2i(43, 5), &"castle_kitchen": Vector2i(33, 23), &"castle_chapel": Vector2i(35, 8), &"castle_armoury": Vector2i(46, 20)}
## 40 people as before; more of them are grown, because there is more to do.
const UNIT_FAMILIES := 13
const UNIT_CHILDREN := 14
## Which test this is. A higher number measures more, so its results do not compare with those of a lower one.
const TEST := 31
const HOUR := 9
const FAR := 110.0
const NEAR := 28.0
## What lies ready in each workshop.
const FULL_LOAD := 24
## Time of a frame spent on the simulation while preparing, and the longest preparation of a stage.
const STEP_BUDGET_USEC := 25000
const PREPARE_LIMIT_SECONDS := 60.0
const COLUMNS: Array[String] = ["Ludzie", "Budynki", "Zwierzęta", "FPS z góry", "najgorszy 1%", "FPS z bliska", "najgorszy 1%", "FPS w porcie", "FPS w deszczu",
	"Symulacja ms/tick", "Tempo ×8", "CPU ms", "GPU ms", "Rysowania", "Trójkąty tys."]

## On a big region: two stages only, and in place of the port and the rain the view from as high as one can go and a flight
## over the land, while its chunks are worked out.
const BIG_STAGES: Array[int] = [1, 4]
const BIG_COLUMNS: Dictionary[int, String] = {7: "FPS najwyżej", 8: "FPS w locie"}
## How fast the camera flies (m/s).
const FLIGHT := 45.0

## Rounds of the same little sum in every frame: if it takes longer in one view than in another, the phone itself has slowed down.
const PACE_ROUNDS := 1500

## The sea battle: ours and theirs at each stage. Nobody can win or lose in it, somebody always burns, and the governor fires
## whenever a raven is before the guns.
const FLEETS: Array[Array] = [
	[[&"brig"], []],
	[[&"brig"], [&"brig"]],
	[[&"frigate", &"brig", &"galleon"], [&"brig", &"frigate", &"corvette"]],
	[[&"liner", &"galleon", &"frigate", &"carrack", &"corvette"], [&"liner", &"galleon", &"frigate", &"brig", &"corvette", &"fluyt"]]]
const SEA_COLUMNS: Array[String] = ["Nasze okręty", "Kruki", "Ludzie na pokładach", "FPS dookoła", "najgorszy 1%", "FPS w ogniu", "najgorszy 1%", "CPU ms", "GPU ms", "Rysowania", "Trójkąty tys."]
## How far from the governor the ravens begin (m), and seconds of fighting before anything is measured.
const CLOSE := 48.0
const WARMS_UP := 7.0

signal finished(report: String)


## The last node of a frame: when it is its turn, all scripts of the frame have run.
class LastOne:
	extends Node
	var at := 0

	func _init() -> void:
		process_priority = 1 << 20

	func _process(_delta: float) -> void:
		at = Time.get_ticks_usec()


## Calls the scripts of the game itself, in their order, and notes how long each takes.
class Stopwatch:
	extends Node
	var spent: Dictionary[String, int] = {}
	var frames := 0
	var _nodes: Array[Node] = []

	func take_over(game: Node, but: Node) -> void:
		var order: Array[Array] = []
		for n: Node in game.find_children("*", "", true, false):
			if n.get_script() and n.is_processing() and n != but and not but.is_ancestor_of(n) and n.has_method("_process"):
				order.append([n.process_priority, order.size(), n])
		order.sort()
		for o: Array in order:
			var n: Node = o[2]
			n.set_process(false)
			_nodes.append(n)

	func _process(delta: float) -> void:
		frames += 1
		for n: Variant in _nodes:
			if not is_instance_valid(n):
				continue
			var from := Time.get_ticks_usec()
			(n as Node).call(&"_process", delta)
			var what: String = ((n as Node).get_script() as Script).resource_path.get_file().get_basename()
			spent[what] = spent.get(what, 0) + Time.get_ticks_usec() - from

	func give_back() -> void:
		for n: Variant in _nodes:
			if is_instance_valid(n):
				(n as Node).set_process(true)

	## The dearest ones (ms a frame).
	func words() -> String:
		var names := spent.keys()
		names.sort_custom(func(a: String, b: String) -> bool: return spent[a] > spent[b])
		var out: PackedStringArray = []
		for what: String in names.slice(0, 6):
			out.append("%s %.1f" % [what, spent[what] / 1000.0 / maxi(frames, 1)])
		return ", ".join(out)


## Units at each stage and seconds of measuring one view (tests use less).
static var stages: Array[int] = [1, 2, 4, 7, 10]
static var seconds := 5.0
static var big := false
## Only the sea battle.
static var battle := false
static var big_size := 512
## How long the game scene needed to get ready (s).
var loaded_in := 0.0
var _speed := 0.0

var runner: SimRunner
## In the sea battle: what plays it.
var trial: TrialBattle
var _smooth_ships := 0
var rig: CameraRig
var _units := 0
var _radius: Dictionary[StringName, int] = {}
var _centre := Vector2i.ZERO
var _port := Vector2i(-1, -1)
var _rows: Array[PackedStringArray] = []
## What each view of a stage costs, in words.
var _views: Array[String] = []
var _flight := ""
var _smooth_people := 0
var _stopped := ""
var _label: Label


static func setup() -> GameSetup:
	if battle:
		return TrialBattle.setup()
	var s := DefDatabase.setup(&"sandbox")
	s.settlement_name = "Test wydajności"
	s.world_seed = SEED
	s.region_size = big_size if big else 256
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
	sim.weather.forced = 0.0
	@warning_ignore("integer_division")
	_centre = Vector2i(sim.routine.camp() % sim.region.size, sim.routine.camp() / sim.region.size)
	if battle:
		await _sea_battles()
	var steps: Array[int] = []
	if not battle:
		steps.assign(BIG_STAGES if big and stages.size() > 2 else stages)
	for i: int in steps.size():
		var title := "Test wydajności: etap %d z %d" % [i + 1, steps.size()]
		_label.text = title + " · buduję wioskę"
		await _grow(steps[i])
		_label.text = title + " · mija dzień"
		var tick_ms := await _pass_day()
		_label.text = "%s · %d osób" % [title, sim.population.count()]
		runner.clock.set_speed_index(SimClock.SPEEDS.size() - 1)
		var far := await _measure(FAR)
		var near := await _measure(NEAR)
		var port := near
		var rain := near
		if big:
			port = await _measure(rig.farthest)
			_speed = FLIGHT
			@warning_ignore("integer_division")
			rain = await _measure(FAR, Vector2i(sim.region.size / 5, sim.region.size / 5))
			_speed = 0.0
		else:
			if _port.x >= 0:
				port = await _measure(NEAR * 1.6, _port + Vector2i(0, 8))
			sim.weather.forced = 1.0
			rain = await _measure(NEAR)
			sim.weather.forced = 0.0
		var walk := await _walk()
		runner.clock.set_paused(true)
		if _stopped != "":
			break
		_add_row(tick_ms, far, near, port, rain, walk)
		if minf(minf(far["fps"], rain["fps"]), minf(near["fps"], port["fps"])) < 6.0:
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
		if _units == 0:
			await _build_port()
			_build_roads()
			_build_castle()
		for id: StringName in UNIT + MORE[_units % MORE.size()]:
			_place(id, _port if (sim.building_defs[id] as BuildingDef).harvest == ProductionSystem.SALT else Vector2i(-1, -1))
			await get_tree().process_frame
		sim.population.add_settlers(UNIT_FAMILIES, UNIT_CHILDREN)
		_recruit()
		sim.workforce.mark_changed()
		_units += 1


## A quay for ships at the coast nearest to the camp, a pier for the cutter, a shipyard that has just finished it and the
## house of its crew.
func _build_port() -> void:
	var sim := runner.simulation
	var map := sim.region
	var shape := RegionShape.of(sim.region)
	var x := roundi(shape.bay_x)
	_port = Vector2i(x, _coast(x))
	sim.roads.build(_port + Vector2i(-7, -1), _port + Vector2i(7, 15), RoadSystem.Kind.QUAY_HIGH)
	var crane := HarbourCranes.nearest(sim, sim.building_defs[&"harbour_crane"], _port + Vector2i(4, 12), 12)
	if crane.z >= 0:
		sim.buildings.place(&"harbour_crane", Vector2i(crane.x, crane.y), crane.z)
	_place(&"harbour_store", _port - Vector2i(9, 14))
	_place(&"fish_market", _port - Vector2i(-12, 14))
	_place(&"harbour_office", _port + Vector2i(-6, 2))
	# the guns have a quay of their own, out of the way of the ships
	for dx: int in [-50, -58, 46, 54, 86, -70]:
		var foot := Vector2i(clampi(x + dx, 12, map.size - 13), 0)
		foot.y = _coast(foot.x)
		if sim.roads.plan(foot + Vector2i(-8, -1), foot + Vector2i(8, 11), RoadSystem.Kind.QUAY_HIGH).problem != RoadSystem.Problem.NONE:
			continue
		sim.roads.build(foot + Vector2i(-8, -1), foot + Vector2i(8, 11), RoadSystem.Kind.QUAY_HIGH)
		var guns := HarbourCranes.nearest(sim, sim.building_defs[&"battery"], foot + Vector2i(0, 7), 8)
		if guns.z >= 0:
			sim.buildings.place(&"battery", Vector2i(guns.x, guns.y), guns.z)
			break
	await get_tree().process_frame
	var yard: Building = null
	var spot := ShoreFace.nearest(sim, sim.building_defs[&"shipyard"], _port + Vector2i(34, 0), 60)
	if spot.z >= 0:
		yard = sim.buildings.buildings.get(sim.buildings.place(&"shipyard", Vector2i(spot.x, spot.y), spot.z))
	await get_tree().process_frame
	for dx: int in [-22, -28, -34, 22, 28, 62, 70]:
		var foot := Vector2i(clampi(x + dx, 4, map.size - 5), 0)
		foot.y = _coast(foot.x)
		var end := Vector2i(foot.x + 2, mini(foot.y + 22, map.size - 2))
		if sim.roads.plan(foot, end, RoadSystem.Kind.PIER_LOW).problem == RoadSystem.Problem.NONE:
			sim.roads.build(foot, end, RoadSystem.Kind.PIER_LOW)
			_place(&"net_house", foot - Vector2i(4, 12))
			break
	await get_tree().process_frame
	var big := ShoreFace.nearest(sim, sim.building_defs[&"big_shipyard"], _port - Vector2i(60, 0), 90)
	if big.z >= 0:
		sim.buildings.place(&"big_shipyard", Vector2i(big.x, big.y), big.z)
	await get_tree().process_frame
	if yard == null:
		return
	_run_ticks(func() -> bool: return yard.done, 600)
	if sim.fleet.order(yard.id, "Próbny"):
		yard.order.stage = ShipOrder.STAGES


## A dozen soldiers in full gear, from the first settlers.
func _recruit() -> void:
	var g := runner.simulation.garrison
	if g.keeps().is_empty():
		return
	g.wanted = 12
	for c: Citizen in runner.simulation.population.citizens.values():
		if g.soldiers.size() < 12 and c.stage == Citizen.Stage.ADULT and not g.has(c):
			var s := Garrison.Soldier.new()
			s.gambeson = true
			s.arms = true
			s.practice = 300 + c.id
			s.bent = SoldierCrafts.bent_for(g.soldiers)
			s.craft = s.bent
			g.soldiers[c.id] = s


## A castle of medium size: high walls with a platform and a road through them, and a low wall out into the sea.
func _build_castle() -> void:
	var sim := runner.simulation
	var W := WallSystem.Kind
	for at: Vector2i in [Vector2i(-84, -64), Vector2i(40, -64), Vector2i(-84, 30), Vector2i(40, 30), Vector2i(-130, -20), Vector2i(90, -20)]:
		var r := Rect2i(_centre + at, Vector2i(60, 36))
		if not Rect2i(4, 4, sim.region.size - 8, sim.region.size - 8).encloses(r) or not _free(sim, r) or _by_water(sim, r):
			continue
		var a := r.position
		var b := r.end
		for line: Array in [[a, Vector2i(b.x, a.y)], [Vector2i(b.x, a.y), b], [b, Vector2i(a.x, b.y)], [Vector2i(a.x, b.y), a]]:
			sim.walls.build(line[0], line[1], W.HIGH)
		sim.walls.build(a + Vector2i(2, 2), a + Vector2i(11, 11), W.HIGH, true)
		sim.walls.build(a + Vector2i(26, 3), a + Vector2i(18, 3), W.STAIRS)
		var kinds := CastleTower.Shape
		for t: Array in [[a, kinds.ROUND, 2, CastleTower.Top.CONE], [Vector2i(b.x, a.y), kinds.OCTAGON, 2, CastleTower.Top.GALLERY], [b, kinds.BASTION, 1, CastleTower.Top.BATTLEMENTS],
				[Vector2i(a.x, b.y), kinds.ROUND, 3, CastleTower.Top.CONE], [Vector2i(b.x, a.y + 18), kinds.HALF, 1, CastleTower.Top.BATTLEMENTS], [Vector2i(a.x + 16, b.y), kinds.SQUARE, 2, CastleTower.Top.BATTLEMENTS]]:
			sim.walls.towers.build(t[0], t[1], t[2], t[3])
		sim.roads.build(Vector2i(a.x + 30, b.y - 8), Vector2i(a.x + 30, b.y + 8), RoadSystem.Kind.DIRT)
		sim.walls.towers.build_gate(Vector2i(a.x + 30, b.y), CastleTower.Form.TWIN, 1, CastleTower.Top.BATTLEMENTS, true)
		# a gun, a ballista and the two big ones, all at drill
		var k := CastleEngine.Kind
		for one: Array in [[Vector2(a) + Vector2(6.5, 6.5), k.TREBUCHET], [Vector2(b.x, a.y) + Vector2(-9, 0.5), k.CANNON], [Vector2(a.x + 16, b.y) + Vector2(0.5, 0.5), k.BALLISTA], [Vector2(b), k.MANGONEL]]:
			sim.engines.build(one[0], one[1])
		for e: CastleEngine in sim.engines.list.values():
			e.phase = CastleEngine.Phase.READY
		# the donjon, what stands in the courtyard, and those who live there
		for id: StringName in COURT:
			# a few steps aside where a rock lies
			for i: int in 15 * 15:
				@warning_ignore("integer_division")
				var aside := Vector2i(i % 15, i / 15)
				aside = Vector2i((aside.x + 1) / 2 * (1 if aside.x % 2 else -1), (aside.y + 1) / 2 * (1 if aside.y % 2 else -1))
				if sim.buildings.place(id, a + COURT[id] + aside, 0):
					break
		# a moat around it, wet where it can be, and stakes before the gate
		var c := a - Vector2i(7, 7)
		var d := b + Vector2i(7, 7)
		for line: Array in [[c, Vector2i(d.x, c.y)], [Vector2i(d.x, c.y), d], [d, Vector2i(c.x, d.y)], [Vector2i(c.x, d.y), c]]:
			sim.moats.order(line[0], line[1], W.MOAT, 5, false, false)
		sim.moats.order(Vector2i(a.x, d.y + 5), Vector2i(a.x + 24, d.y + 5), W.STAKES, 1, false, false)
		break
	# a pond by the sea for the ducks
	for x: int in [20, 34, -30, 48, -44]:
		var pond := Vector2i(clampi(_port.x + x, 12, sim.region.size - 13), 0)
		pond.y = _coast(pond.x)
		if sim.moats.plan(pond - Vector2i(6, 12), pond + Vector2i(6, 0), W.MOAT, 5, true, false).water == 2:
			sim.moats.order(pond - Vector2i(6, 12), pond + Vector2i(6, 0), W.MOAT, 5, true, false)
			break
	sim.moats.finish_all()
	var foot := Vector2i(clampi(_port.x - 92, 6, sim.region.size - 7), 0)
	foot.y = _coast(foot.x)
	sim.walls.build(foot - Vector2i(0, 6), foot + Vector2i(0, 14), W.LOW)


## The last dry row before the sea.
func _coast(x: int) -> int:
	var map := runner.simulation.region
	var z := map.size - 1
	while z > 0 and map.is_water(x, z):
		z -= 1
	return z


## Two cart roads that cross near the camp, and a square of planks around it.
func _build_roads() -> void:
	var roads := runner.simulation.roads
	var c := _centre + Vector2i(4, 4)
	for line: Array in [[Vector2i(-70, 0), Vector2i(0, 0), RoadSystem.Kind.DIRT], [Vector2i(0, 0), Vector2i(70, 0), RoadSystem.Kind.DIRT],
			[Vector2i(0, -70), Vector2i(0, 0), RoadSystem.Kind.DIRT], [Vector2i(0, 0), Vector2i(0, 60), RoadSystem.Kind.DIRT],
			[Vector2i(-20, -20), Vector2i(20, -20), RoadSystem.Kind.PLANKS], [Vector2i(20, -20), Vector2i(20, 20), RoadSystem.Kind.PLANKS],
			[Vector2i(20, 20), Vector2i(-20, 20), RoadSystem.Kind.PLANKS], [Vector2i(-20, 20), Vector2i(-20, -20), RoadSystem.Kind.PLANKS]]:
		if roads.plan(c + line[0], c + line[1], line[2]).problem == RoadSystem.Problem.NONE:
			roads.build(c + line[0], c + line[1], line[2])


func _run_ticks(until: Callable, most: int) -> void:
	for i: int in most:
		if until.call():
			return
		runner.simulation.step()


## Every coop and pasture gets all its animals at once.
func _settle_animals() -> void:
	var sim := runner.simulation
	for b: Building in sim.buildings.buildings.values():
		var def: BuildingDef = sim.building_defs[b.def_id]
		if not b.done:
			continue
		if def.pasture and (b.herd == null or b.herd.coming != FarmHerd.Coming.HOME):
			sim.herder(def).settle(b)
		elif Poultry.keeps(def) and (b.flock == null or b.flock.hens.is_empty()):
			sim.poultry.settle(b)


## Birds and beasts of the coops and pastures.
func _animals() -> int:
	var n := 0
	for b: Building in runner.simulation.buildings.buildings.values():
		n += b.herd.sheep.size() if b.herd else 0
		n += b.flock.hens.size() if b.flock else 0
	return n


## Something to work on in every workshop, so that all of them are at it.
func _supply() -> void:
	var sim := runner.simulation
	for b: Building in sim.buildings.buildings.values():
		for good: StringName in ProductionSystem.needs(b, sim.building_defs[b.def_id]):
			b.input[good] = maxi(b.input.get(good, 0), FULL_LOAD)


## The nearest free spot to the camp (or to `near`), 2 m from other buildings. Each kind goes on from where it last found one.
func _place(id: StringName, near := Vector2i(-1, -1)) -> void:
	# the test has the treasures of all lands
	var gifts := runner.simulation.gifts
	var land := gifts.land
	var bound := (runner.simulation.building_defs[id] as BuildingDef).land
	var earth := gifts.fertile
	var wants := (runner.simulation.building_defs[id] as BuildingDef).fertile
	gifts.land = land if bound == &"" else bound
	gifts.fertile = earth if wants == &"" else wants
	_find_place(id, near)
	gifts.land = land
	gifts.fertile = earth


func _find_place(id: StringName, near: Vector2i) -> void:
	var sim := runner.simulation
	var def: BuildingDef = sim.building_defs[id]
	var middle := _centre if near.x < 0 else near
	if def.rock_cells > 0:
		var rock := RockFace.nearest(sim, def, middle, 110)
		if rock.z >= 0:
			sim.buildings.place(id, Vector2i(rock.x, rock.y), rock.z)
		return
	@warning_ignore("integer_division")
	for r: int in range(_radius.get(id, 6 if near.x < 0 else 0), sim.region.size / 2, 2):
		for z: int in range(middle.y - r, middle.y + r + 1, 2):
			var edge := absi(z - middle.y) == r
			for x: int in range(middle.x - r, middle.x + r + 1, 2 if edge else maxi(r * 2, 1)):
				var turn := (x + z) / 2 % 2
				var around := Rect2i(Vector2i(x, z), BuildingSystem.rotated_size(def, turn)).grow(2)
				if not _free(sim, around) or def.harvest in [&"fish", ProductionSystem.SALT] and not _by_water(sim, around):
					continue
				if def.pasture:
					var cells := FieldPlan.rect_cells(Rect2i(Vector2i(x, z), def.footprint), sim.region.size)
					var plan := sim.buildings.plan_field(id, cells)
					if plan.problem == BuildingSystem.Problem.NONE and plan.cells.size() == cells.size():
						sim.buildings.place_field(id, cells)
						_radius[id] = r
						return
				elif sim.buildings.check(id, Vector2i(x, z), turn) == BuildingSystem.Problem.NONE:
					sim.buildings.place(id, Vector2i(x, z), turn)
					_radius[id] = r
					return
	# no room for another one: do not look again
	_radius[id] = sim.region.size


func _free(sim: Simulation, rect: Rect2i) -> bool:
	for z: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if sim.buildings.at(Vector2i(x, z)) != 0:
				return false
	return true


func _by_water(sim: Simulation, rect: Rect2i) -> bool:
	for at: Vector2i in [rect.position, rect.end, Vector2i(rect.position.x, rect.end.y), Vector2i(rect.end.x, rect.position.y)] as Array[Vector2i]:
		if at.x >= 0 and at.y >= 0 and at.x < sim.region.size and at.y < sim.region.size and sim.region.is_water(at.x, at.y):
			return true
	return false


## Runs the simulation to the next day's morning. Returns the average milliseconds of a tick.
func _pass_day() -> float:
	var sim := runner.simulation
	var day := sim.calendar.day(sim.tick) + 1
	# always at harvest time: the most people and the most to draw on the fields
	for b: Building in sim.farming.fields():
		Farming.put(b, sim.building_defs[b.def_id], Farming.MOW_FROM + 0.01, sim.tick)
	_run_ticks(func() -> bool: return sim.buildings.buildings.values().all(func(b: Building) -> bool: return b.done), 30)
	_settle_animals()
	_supply()
	sim.harbour.hurry()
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
	_supply()
	return used / 1000.0 / maxi(ticks, 1)


## Watches the village from a distance while the camera turns slowly around it.
## The view of the governor who walks in the middle of the settlement.
func _walk() -> Dictionary[String, float]:
	var mode: StrollMode = get_parent().get("stroll")
	if mode == null or not mode.enter(Vector2(_centre), true):
		return {}
	mode.listen(false)
	runner.clock.set_speed_index(SimClock.SPEEDS.size() - 1)
	var out := await _measure(rig.walk_distance)
	mode.leave()
	return out


func _measure(distance: float, at := _centre) -> Dictionary[String, float]:
	rig.distance = distance
	rig.target = Vector3(at.x, 0.0, at.y)
	rig.snap()
	return await _sample()


## Counts frames for a while; each: what has to be done in every one of them.
func _sample(each := Callable()) -> Dictionary[String, float]:
	var view := get_viewport().get_viewport_rid()
	# new shaders and shadows settle first
	var settle := Time.get_ticks_msec()
	while Time.get_ticks_msec() - settle < seconds * 300.0:
		await get_tree().process_frame
		if each.is_valid():
			each.call()
	var times: Array[float] = []
	var cpu := 0.0
	var gpu := 0.0
	var calls := 0.0
	var triangles := 0.0
	var scripts := 0.0
	var last_one := LastOne.new()
	add_child(last_one)
	var watch: Stopwatch = null
	if _speed > 0.0 or battle:
		watch = Stopwatch.new()
		watch.take_over(get_parent(), self)
		add_child(watch)
	var pace := 0
	var start := Time.get_ticks_usec()
	var last := start
	var first_tick := runner.simulation.tick
	while last - start < seconds * 1000000.0 and _stopped == "":
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var sum := 0
		for i: int in PACE_ROUNDS:
			sum += i & 7
		pace += Time.get_ticks_usec() - now
		times.append((now - last) / 1000.0)
		if each.is_valid():
			each.call()
		rig.yaw += (now - last) / 1000000.0 * 0.15
		rig.target += Vector3(1.0, 0.0, 0.4) * (now - last) / 1000000.0 * _speed
		var from := last
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
		scripts += maxf(last_one.at - from, 0.0) / 1000.0
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		triangles += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	last_one.queue_free()
	if watch:
		watch.give_back()
		_flight = watch.words()
		watch.queue_free()
	var out: Dictionary[String, float] = {"fps": 0.0, "low": 0.0, "cpu": 0.0, "gpu": 0.0, "calls": 0.0, "triangles": 0.0, "pace": 0.0, "scripts": 0.0, "sum": 0.0, "frames": 0.0}
	if times.is_empty():
		return out
	var n := times.size()
	var real := (last - start) / 1000000.0
	times.sort()
	out["frames"] = float(n)
	out["fps"] = n / real
	out["low"] = 1000.0 / maxf(times[mini(floori(n * 0.99), n - 1)], 0.001)
	out["cpu"] = cpu / n
	out["gpu"] = gpu / n
	out["calls"] = calls / n
	out["scripts"] = scripts / n
	out["sum"] = float(pace) / n
	out["triangles"] = triangles / n
	out["pace"] = (runner.simulation.tick - first_tick) / (real * runner.clock.base_rate * SimClock.SPEEDS[-1])
	return out


# --- the sea battle -------------------------------------------------------------------------------------------

func _sea_battles() -> void:
	for i: int in mini(FLEETS.size(), stages.size()):
		if _stopped != "":
			return
		var plan := BattlePlan.new()
		plan.ours.assign(FLEETS[i][0])
		plan.theirs.assign(FLEETS[i][1])
		plan.ravens = BattlePlan.Ravens.HARD
		_label.text = "Test bitwy morskiej: etap %d z %d · %d na %d" % [i + 1, mini(FLEETS.size(), stages.size()), plan.ours.size(), plan.theirs.size()]
		if i == 0:
			trial.begin(plan)
		else:
			trial._sail(plan)
		var sea: BattleMode = trial.game.stroll.ship.sea
		_gather(sea.battle)
		var from := Time.get_ticks_msec()
		while Time.get_ticks_msec() - from < WARMS_UP * 200.0 * seconds and _stopped == "":
			await get_tree().process_frame
			_keep_fighting(sea)
		sea.view.watched = true
		var around := await _sample(_keep_fighting.bind(sea))
		sea.view.spent.clear()
		var fire := await _sample(func() -> void:
			_keep_fighting(sea)
			var them := sea.battle.nearest_enemy(sea.battle.flagship())
			if them:
				var to := them.at - sea.battle.flagship().at
				rig.yaw = atan2(to.x, to.y) + PI)
		var words := _flight
		for what: StringName in sea.view.spent:
			words += ", %s %.1f" % [{&"ships": "morze i statki", &"crews": "załogi", &"smoke": "dym i ogień", &"steps": "kapitanowie i kule"}.get(what, what), sea.view.spent[what] / 1000.0 / maxf(fire["frames"], 1.0)]
		sea.view.watched = false
		_flight = ""
		_add_fleet(sea, around, fire, words)
		sea.go_home()
		while sea.battle and sea.state != BattleMode.State.ASHORE:
			await get_tree().process_frame
		if fire["fps"] < 6.0:
			_stopped = "zakończony wcześniej: za wolno na większą flotę"


## The ravens are there at once, all around.
func _gather(b: SeaBattle) -> void:
	var me := b.flagship()
	var n := 0
	for s: BattleShip in b.ships:
		if s.team == BattleShip.Team.RAVENS:
			var a := me.yaw + PI * 0.5 + n * TAU / 6.0
			s.at = me.at + Vector2(sin(a), cos(a)) * (CLOSE + 14.0 * (n % 3))
			s.yaw = a + PI * 0.5
			n += 1


func _keep_fighting(sea: BattleMode) -> void:
	var b := sea.battle
	if b == null or sea.state != BattleMode.State.FIGHT:
		return
	sea.slow = 0.0
	trial.game.stroll.controls.stick = Vector2(0.3, 0.0)
	var me := b.flagship()
	var burning := 0
	for s: BattleShip in b.ships:
		s.strength = maxi(s.strength, roundi(s.hull.strength * 0.5))
		burning += s.fires.size()
	for i: int in b.ships.size():
		if burning < mini(3, b.ships.size()):
			var s := b.ships[i]
			if s.fires.is_empty() and b.ships.size() > 1:
				s.fires.append(ShipFire.new(Vector2(0.8, 1.0), b.steps, b.steps + i))
				burning += 1
	var them := b.nearest_enemy(me)
	if them == null:
		if not b.waits(me, 1):
			b.fire(me, 1, Cannonade.aim(me.at, me.yaw, 1, Cannonade.beam(me.yaw, 1), 45.0))
		return
	for side: int in [-1, 1]:
		var shot := b.lead(me, side, them)
		if not shot.is_empty() and not b.waits(me, side):
			b.fire(me, side, shot)


func _add_fleet(sea: BattleMode, around: Dictionary[String, float], fire: Dictionary[String, float], words: String) -> void:
	var ours := 0
	var people := 0
	for s: BattleShip in sea.battle.ships:
		ours += 1 if s.team == BattleShip.Team.OURS else 0
		people += sea.view.crews[s.id].hands.size()
	var all := sea.battle.ships.size()
	if minf(around["fps"], fire["fps"]) >= 30.0:
		_smooth_ships = maxi(_smooth_ships, all)
	var gpu := maxf(around["gpu"], fire["gpu"])
	_rows.append(PackedStringArray([str(ours), str(all - ours), str(people), "%.0f" % around["fps"], "%.0f" % around["low"], "%.0f" % fire["fps"], "%.0f" % fire["low"],
		"%.1f" % maxf(around["cpu"], fire["cpu"]), "%.1f" % gpu if gpu > 0.0 else "?", "%.0f" % maxf(around["calls"], fire["calls"]), "%.0f" % (maxf(around["triangles"], fire["triangles"]) / 1000.0)]))
	_views.append("%d na %d, GPU ms / skrypty ms / próbka tempa telefonu µs: dookoła %.1f / %.1f / %.0f, w ogniu %.1f / %.1f / %.0f" % [ours, all - ours, around["gpu"], around["scripts"], around["sum"], fire["gpu"], fire["scripts"], fire["sum"]])
	_views.append("%d na %d, najdłużej liczą (ms): %s" % [ours, all - ours, words])


func _add_row(tick_ms: float, far: Dictionary[String, float], near: Dictionary[String, float], port: Dictionary[String, float],
		rain: Dictionary[String, float], walk: Dictionary[String, float] = {}) -> void:
	var sim := runner.simulation
	var people := sim.population.count()
	if minf(minf(far["fps"], rain["fps"]), minf(near["fps"], port["fps"])) >= 30.0:
		_smooth_people = maxi(_smooth_people, people)
	var names: Array[String] = ["z góry", "z bliska", "najwyżej" if big else "port", "lot" if big else "deszcz"]
	var parts: PackedStringArray = []
	for i: int in 4:
		var v: Dictionary[String, float] = [far, near, port, rain][i]
		parts.append("%s %.1f / %.1f / %.0f / %.0f" % [names[i], v["gpu"], v["scripts"], v["triangles"] / 1000.0, v["sum"]])
	_views.append("%d osób, GPU ms / skrypty ms / trójkąty tys. / próbka tempa telefonu µs: %s" % [people, ", ".join(parts)])
	if not walk.is_empty():
		_views.append("%d osób, spacer: %.0f FPS (najgorzej %.0f), %.1f / %.1f / %.0f / %.0f" % [people, walk["fps"], walk["low"], walk["gpu"], walk["scripts"], walk["triangles"] / 1000.0, walk["sum"]])
	if _flight != "":
		_views.append("%d osób, w locie najdłużej liczą (ms): %s" % [people, _flight])
		_flight = ""
	var gpu := maxf(maxf(far["gpu"], rain["gpu"]), maxf(near["gpu"], port["gpu"]))
	_rows.append(PackedStringArray([str(people), str(sim.buildings.buildings.size()), str(_animals()),
		"%.0f" % far["fps"], "%.0f" % far["low"], "%.0f" % near["fps"], "%.0f" % near["low"], "%.0f" % port["fps"], "%.0f" % rain["fps"],
		"%.2f" % tick_ms, "%d%%" % roundi(minf(far["pace"], near["pace"]) * 100.0),
		"%.1f" % maxf(far["cpu"], maxf(near["cpu"], port["cpu"])), "%.1f" % gpu if gpu > 0.0 else "?",
		"%.0f" % maxf(far["calls"], maxf(near["calls"], port["calls"])), "%.0f" % (maxf(far["triangles"], maxf(near["triangles"], port["triangles"])) / 1000.0)]))


## Lines about the device, then the table: a line of column names and one line for each stage.
func _report() -> String:
	var version := str(ProjectSettings.get_setting("application/config/version"))
	var size := DisplayServer.window_get_size()
	var lines: PackedStringArray = [
		"NewHaven %s (kompilacja %d) · %s" % [version, Updater.build, Time.get_datetime_string_from_system(false, true)],
		"%s %s · %s · %s (%d rdzeni)" % [OS.get_name(), OS.get_version(), OS.get_model_name(), OS.get_processor_name(), OS.get_processor_count()],
		"%s · %d × %d · ekran %.0f Hz · pamięć grafiki %d MB" % [RenderingServer.get_video_adapter_name(), size.x, size.y,
			DisplayServer.screen_get_refresh_rate(), roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)],
		("Płynnie (co najmniej 30 FPS): do %d okrętów naraz" % _smooth_ships if _smooth_ships else "Płynnie (co najmniej 30 FPS): na żadnym etapie") if battle
			else "Płynnie (co najmniej 30 FPS): do %d osób" % _smooth_people if _smooth_people else "Płynnie (co najmniej 30 FPS): na żadnym etapie",
	]
	var columns := COLUMNS.duplicate()
	if battle:
		lines.append("Test nr %d, bitwa morska: coraz większe floty na pełnym morzu, z dymem, pożarami i załogami. „W ogniu” = patrząc na wroga przy działach." % TEST)
		columns = SEA_COLUMNS.duplicate()
	elif big:
		lines.append("Test nr %d na wielkiej mapie (%d m), wczytanej w %.1f s: widok z najwyższa i lot nad krainą zamiast portu i deszczu." % [TEST, big_size, loaded_in])
		for i: int in BIG_COLUMNS:
			columns[i] = BIG_COLUMNS[i]
	else:
		lines.append("Test nr %d: z portem, warsztatami, zwierzętami i deszczem. Mierzy więcej niż dawny, więc wyników nie porównuj z tamtymi." % TEST)
	if _stopped != "":
		lines.append("Test %s." % _stopped)
	lines.append("\t".join(PackedStringArray(columns)))
	for row: PackedStringArray in _rows:
		lines.append("\t".join(row))
	lines.append_array(_views)
	return "\n".join(lines)
