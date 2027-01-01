class_name ParchmentView
extends Control
## Rising above the highest place turns the settlement into a drawing: the land seen so far melts into an old map of it, with
## the same camera, so every house, wood and ship is drawn just where it is (LandChart, assets/shaders/parchment.gdshader).
## Higher still the houses become one small picture of the settlement, which grows with it, on a patch of known coast in the
## mist. Explorers (Explorers) lift it: WideChart draws the land they have seen, and names stand where they found something.
## A tap goes down to the place, or asks who should have a look there (ExplorePanel). The land itself is not drawn while the parchment covers all of it.

## Going onto the map (true) and leaving it.
signal turned(on: bool)
signal nobody_there
## Somebody could go there; a party on its way, or a place with a name, was tapped.
signal asked(place: Vector2)
signal party_tapped(id: int)
signal sight_tapped(id: String)
## Another settlement of ours.
signal town_tapped(site: int)

## Metres in a pixel where houses give way to the picture of the settlement.
const HOUSES_TO := 0.85
const PICTURE_FROM := 1.15
const EMBLEMS: Array[String] = ["camp", "hamlet", "village", "port", "city"]
const EMBLEM_TALL: Array[float] = [76.0, 104.0, 124.0, 142.0, 156.0]
const FOREIGN: Dictionary[StringName, String] = {&"guest_garden": "brig", &"guest_glass": "caravel", &"guest_north": "cog", &"guest_spice": "ship"}
## How far beyond the region the map can be moved, and the pictures of what can be found, with their height.
const FAR_ROAM := 2300.0
const SIGHTS: Dictionary[StringName, float] = {&"ruin": 84.0, &"stones": 62.0, &"oak": 80.0, &"spring": 62.0, &"waterfall": 80.0, &"wreck": 66.0, &"whirlpool": 54.0, &"site": 44.0}
const TALL: Array[StringName] = [&"galleon", &"frigate", &"fluyt", &"carrack", &"liner"]
const SHIPS: Dictionary[StringName, String] = {&"cog": "cog", &"caravel": "caravel", &"brig": "brig", &"galleon": "galleon", &"schooner": "caravel", &"gunboat": "cog", &"corvette": "brig", &"frigate": "galleon", &"fluyt": "galleon", &"yacht": "caravel", &"carrack": "galleon", &"liner": "galleon", &"raven": "brig"}
const TAP_MOVES := 14.0
const TAP_MS := 450

## On the map (more than half of it is there).
var on := false
var chart: LandChart
## How big the settlement's picture is, 0..4 (EMBLEMS).
var stage := 0

## A card lies where the hint is.
var busy := false
## Where the next party may be sent (INF = nothing chosen).
var aim := Vector2.INF
var wide: WideChart
var realm: Realm

var _sim: Simulation
var _clock: SimClock
var _rig: CameraRig
var _paper: ColorRect
var _ink: ShaderMaterial
var _sets: Array[MultiMeshInstance2D] = []
var _stamp_ink: Array[ShaderMaterial] = []
var _far_sets: Array[MultiMeshInstance2D] = []
var _far_field: Image
var _far_picture: ImageTexture
var _far_task := -1
var _far_wait := 0.0
var _seen_shown := -1
## What can be tapped: [place on the screen, signal, its number or name].
var _spots: Array[Array] = []
## Other settlements: site -> [stage, when to look again].
var _looks: Dictionary[int, Vector2i] = {}
var _houses: Control
var _signs: Control
var _hint: PanelContainer
var _hint_text: Label
var _drawing: Label
var _new: LandChart
var _task := -1
## What the marks and the trees were drawn after: roads, buildings, felled trees.
var _marked := ""
var _trees := -1
var _marks_left := 0.0
var _drawn := 0.0
var _time := 0.0
var _part := 0.0
var _metre := 1.0
var _to_screen := Basis.IDENTITY
var _emblem := Rect2()
var _textures: Dictionary[String, Texture2D] = {}
var _press := Vector2.INF
var _press_ms := 0
var _fingers := Fingers.Held.new()
var _bay := ""


func setup(sim: Simulation, clock: SimClock, rig: CameraRig) -> void:
	_sim = sim
	_clock = clock
	_rig = rig
	var size_m := sim.region.size
	rig.highest = 1500.0 + size_m * 2.2 if not sim.explorers.possible() else 3000.0 + size_m * 1.5
	rig.roam = FAR_ROAM if sim.explorers.possible() else 60.0
	if sim.region.version >= 4:
		_bay = SiteScreen.bay_name(sim.region.world_seed, sim.region.site)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_priority = 1  # after the camera
	_paper = ColorRect.new()
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	_paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ink = ShaderMaterial.new()
	_ink.shader = load("res://assets/shaders/parchment.gdshader")
	_ink.set_shader_parameter("grain", SiteScreen.noise_picture())
	_paper.material = _ink
	var atlas := _atlas()
	var quad := _quad()
	for level: int in LandChart.LEVELS:
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/map_stamps.gdshader")
		m.set_shader_parameter("grain", SiteScreen.noise_picture())
		m.set_shader_parameter("pictures", atlas[1])
		m.set_shader_parameter("sheet", (atlas[0] as Texture2D).get_size())
		var node := _many(quad, atlas[0], m)
		_sets.append(node)
		_stamp_ink.append(m)
	for level: int in LandChart.LEVELS:
		_far_sets.append(_many(quad, atlas[0], _stamp_ink[level]))
	_houses = _layer(_draw_houses)
	var drawing := ShaderMaterial.new()
	drawing.shader = load("res://assets/shaders/ink_drawing.gdshader")
	_houses.material = drawing
	_signs = _layer(_draw_signs)
	_drawing = UiTheme.title("Kartograf macza pióro…", 26)
	_drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_drawing)
	_drawing.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_build_hint()
	visible = false


func _many(quad: ArrayMesh, sheet: Texture2D, m: ShaderMaterial) -> MultiMeshInstance2D:
	var node := MultiMeshInstance2D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_2D
	node.multimesh.use_custom_data = true
	node.multimesh.mesh = quad
	node.texture = sheet
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.material = m
	# the shader puts them on the screen, so their own places say nothing about what can be seen
	RenderingServer.canvas_item_set_custom_rect(node.get_canvas_item(), true, Rect2(-20000, -20000, 40000, 40000))
	add_child(node)
	return node


func _layer(draw_it: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw.connect(draw_it)
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


func _build_hint() -> void:
	_hint = PanelContainer.new()
	_hint.add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(26, 9)))
	add_child(_hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_hint.add_child(row)
	_hint_text = UiTheme.ink("Stuknij mgłę, żeby kogoś tam wysłać" if _sim and _sim.explorers.possible() else "Stuknij miejsce, żeby tam zejść", 17)
	_hint_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_hint_text)
	var back := UiStyle.button("Wróć do osady", Vector2(170, 50), 19)
	back.pressed.connect(go_home)
	row.add_child(back)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 12)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN


## Down to the settlement.
func go_home() -> void:
	_rig.fly_to(heart(), 70.0)


## Up onto the map, or back down.
func toggle() -> void:
	if _rig.on_map():
		_rig.fly_to(Vector2(_rig.target.x, _rig.target.z), minf(110.0, _rig.farthest))
	else:
		_rig.distance = maxf(_rig.farthest * CameraRig.MAP_ALL, 1250.0)


## Shows a place on the map, a little above the middle: cards lie below.
func go_to(at: Vector2) -> void:
	_rig.look_at_place(at + Vector2(0, metres_at(_rig.distance) * size.y * 0.12))


## The middle of the settlement: of its houses, or of the camp.
func heart() -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if b.def_id != &"field":
			sum += Vector2(b.rect().get_center())
			n += 1
	return sum / n if n else _sim.region.heart


## Is the drawing of the land finished?
func is_drawn() -> bool:
	return chart != null and _task < 0


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _far_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_far_task)
		_far_task = -1
	if on:
		get_viewport().disable_3d = false


func _process(delta: float) -> void:
	if _sim == null:
		return
	_time += delta
	_part = _rig.map_part()
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_take()
	# the mapmaker begins when the view nears the top
	if _task < 0 and _rig.distance > _rig.farthest * 0.8:
		var felled := _sim.region.removed_trees.size() + _sim.region.tree_cells.size() * 3
		if chart == null or felled != _trees and _part == 0.0:
			_trees = felled
			_new = LandChart.of(_sim, metres_at(_rig.farthest * CameraRig.MAP_FROM))
			_task = WorkerThreadPool.add_task(_new.draw, false, "map of the land")
	_draw_far(delta)
	visible = _part > 0.0
	var all := _part >= 1.0
	if get_viewport().disable_3d != all:
		get_viewport().disable_3d = all
	if on != (_part > 0.5):
		on = _part > 0.5
		turned.emit(on)
	if not visible:
		return
	if chart:
		_drawn = minf(_drawn + delta / 0.7, 1.0)
	_marks_left -= delta
	if _marks_left <= 0.0:
		_marks_left = 1.0
		_mark()
	_look()


## The mist lifts where explorers have been, as soon as the land there is drawn.
func _draw_far(delta: float) -> void:
	var ex := _sim.explorers
	if _far_task >= 0 and WorkerThreadPool.is_task_completed(_far_task):
		WorkerThreadPool.wait_for_task_completion(_far_task)
		_far_task = -1
		_take_far()
	_far_wait -= delta
	if chart == null or _far_task >= 0 or _far_wait > 0.0 or ex.version == _seen_shown or not ex.possible():
		return
	_far_wait = 0.4
	if wide == null:
		wide = WideChart.new(_sim.region)
	if wide.wants(ex.seen):
		_far_task = WorkerThreadPool.add_task(wide.draw, false, "map of the far land")
		return
	_seen_shown = ex.version
	var mist := ImageTexture.create_from_image(Image.create_from_data(WideLand.COLS, WideLand.ROWS, false, Image.FORMAT_R8, ex.seen))
	var area := ex.land().rect
	for m: ShaderMaterial in [_ink] + _stamp_ink:
		m.set_shader_parameter("explored", mist)
		m.set_shader_parameter("explored_rect", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))


func _take_far() -> void:
	if _far_field == null:
		_far_field = Image.create(wide.cols * WideChart.SIDE, wide.rows * WideChart.SIDE, false, Image.FORMAT_RGBAH)
		_far_field.fill(Color(-200.0, 99.0, 0.0, 0.0))
	for one: Array in wide.ready:
		_far_field.blit_rect(one[1], Rect2i(0, 0, WideChart.SIDE, WideChart.SIDE), (one[0] as Vector2i) * WideChart.SIDE)
	wide.ready.clear()
	if _far_picture == null:
		_far_picture = ImageTexture.create_from_image(_far_field)
	else:
		_far_picture.update(_far_field)
	_ink.set_shader_parameter("far_field", _far_picture)
	_ink.set_shader_parameter("far_rect", Vector4(wide.rect.position.x, wide.rect.position.y, wide.rect.size.x, wide.rect.size.y))
	_ink.set_shader_parameter("far_known", true)
	for level: int in _far_sets.size():
		_fill(_far_sets[level].multimesh, wide.stamps[level])


static func _fill(many: MultiMesh, numbers: PackedFloat32Array) -> void:
	@warning_ignore("integer_division")
	many.instance_count = numbers.size() / LandChart.NUMBERS
	if many.instance_count:
		many.buffer = numbers


## Metres in a pixel in the middle of the screen from so far away.
func metres_at(distance: float) -> float:
	return distance * 2.0 * tan(deg_to_rad(_rig.camera.fov * 0.5)) / maxf(size.y, 1.0)


## The same eye as the one that sees the land.
func _look() -> void:
	var camera := _rig.camera.global_transform
	var level := _sim.region.water_level_m() + 0.5
	var turn := camera.basis.inverse()
	var f := size.y * 0.5 / tan(deg_to_rad(_rig.camera.fov * 0.5))
	# of a point (x, z) on the ground, seen by the camera
	var from := turn * (Vector3(0.0, level, 0.0) - camera.origin)
	var seen := Basis(turn.x, turn.z, from)
	_to_screen = Basis(Vector3(f, 0, 0), Vector3(0, -f, 0), Vector3(-size.x * 0.5, -size.y * 0.5, -1.0)) * seen
	_metre = metres_at(camera.origin.distance_to(_rig._shown_target))
	_ink.set_shader_parameter("to_land", _to_screen.inverse())
	_ink.set_shader_parameter("screen", size)
	_ink.set_shader_parameter("metre", _metre)
	_ink.set_shader_parameter("part", _part)
	_ink.set_shader_parameter("time", _time)
	_ink.set_shader_parameter("drawn", smoothstep(0.0, 1.0, _drawn))
	_drawing.visible = chart == null
	var clear := smoothstep(0.35, 0.95, _part) * smoothstep(0.2, 1.0, _drawn)
	var octave := log(_metre / LandChart.FINEST) / log(2.0)
	for level_i: int in _sets.size():
		var from_mid := octave - level_i
		var shown := smoothstep(-0.62, -0.42, from_mid) * (1.0 - smoothstep(0.38, 0.58, from_mid))
		if level_i == _sets.size() - 1 and from_mid > 0.0:
			shown = 1.0
		# close by the far woods are drawn with the trees of a higher view
		var seen_from := shown * clear > 0.01 and chart != null
		_sets[level_i].visible = seen_from and _sets[level_i].multimesh.instance_count > 0
		_far_sets[level_i].visible = seen_from and _far_sets[level_i].multimesh.instance_count > 0
		if seen_from:
			var m := _stamp_ink[level_i]
			m.set_shader_parameter("to_screen", _to_screen)
			m.set_shader_parameter("grow", pow(2.0, -from_mid))
			m.set_shader_parameter("shown", shown * clear * 0.95)
	_houses.modulate.a = clear
	_signs.modulate.a = clear
	_hint.modulate.a = clear
	_hint.visible = on and not busy
	_houses.queue_redraw()
	_signs.queue_redraw()


func _take() -> void:
	chart = _new
	_new = null
	_ink.set_shader_parameter("field", SiteScreen.numbers(chart.field))
	_ink.set_shader_parameter("field_rect", Vector4(chart.rect.position.x, chart.rect.position.y, chart.rect.size.x, chart.rect.size.y))
	_ink.set_shader_parameter("land", float(chart.size))
	_known(_ink)
	for level: int in _sets.size():
		_fill(_sets[level].multimesh, chart.stamps[level])
		_known(_stamp_ink[level])
	_marked = ""
	_mark()


func _known(m: ShaderMaterial) -> void:
	m.set_shader_parameter("known_middle", Vector2.ONE * chart.size * 0.5)
	m.set_shader_parameter("known_half", chart.known_half)


## Roads, trodden ways, fields and quays, one pixel for a metre.
func _mark() -> void:
	stage = _stage(_sim)
	var buildings := _sim.buildings.buildings
	var now := "%d %d" % [_sim.roads.version, buildings.size()]
	if now == _marked:
		return
	_marked = now
	var wide := _sim.region.size
	var image := Image.create(wide, wide, false, Image.FORMAT_RGB8)
	var kinds := _sim.roads.kinds
	for cell: int in kinds:
		@warning_ignore("integer_division")
		image.set_pixel(cell % wide, cell / wide, Color(0, 0, 1) if kinds[cell] >= RoadSystem.Kind.PIER_LOW else Color(1, 0, 0))
	for cell: int in _sim.walls.cells:
		@warning_ignore("integer_division")
		image.set_pixel(cell % wide, cell / wide, Color(0, 0, 1))
	for id: int in buildings:
		var b: Building = buildings[id]
		if b.def_id == &"field":
			for cell: int in b.cells:
				@warning_ignore("integer_division")
				image.set_pixel(cell % wide, cell / wide, Color(0, 1, 0))
	_ink.set_shader_parameter("marks", ImageTexture.create_from_image(image))


## A camp, a hamlet, a village, a harbour town, a city.
func _stage(sim: Simulation) -> int:
	var houses := 0
	for id: int in sim.buildings.buildings:
		var b: Building = sim.buildings.buildings[id]
		if b.done and String(b.def_id).begins_with("house_"):
			houses += 1
	var people := sim.population.count()
	if houses == 0:
		return 0
	var harbour := sim.roads.kinds.values().any(func(kind: int) -> bool: return kind >= RoadSystem.Kind.PIER_LOW)
	if harbour and people >= 120:
		return 4
	if harbour and people >= 40:
		return 3
	return 2 if people >= 20 else 1


# --- drawing ------------------------------------------------------------------------------------------------

func on_screen(at: Vector2) -> Vector2:
	var q := _to_screen * Vector3(at.x, at.y, 1.0)
	return Vector2(q.x, q.y) / q.z if q.z > 0.0 else Vector2(-9999, -9999)


func on_land(at: Vector2) -> Vector2:
	var q := _to_screen.inverse() * Vector3(at.x, at.y, 1.0)
	return Vector2(q.x, q.y) / q.z


## Every building as itself, a little bigger than it is; ships where they sail.
func _draw_houses() -> void:
	if chart == null:
		return
	var near := 1.0 - smoothstep(HOUSES_TO, PICTURE_FROM, _metre)
	var things: Array[Array] = []  # y on the screen, picture, place, width, turned round, how clear
	var room := Rect2(Vector2.ZERO, size).grow(80.0)
	if near > 0.0:
		for id: int in _sim.buildings.buildings:
			var b: Building = _sim.buildings.buildings[id]
			var at := on_screen(Vector2(b.origin) + Vector2(b.size) * 0.5)
			if b.def_id == &"field" or not room.has_point(at):
				continue
			var wide := maxf((b.size.x + b.size.y) * 0.84 / _metre, 26.0)
			things.append([at.y, "build_" + b.def_id, at + Vector2(0, wide * 0.34), wide, b.flip, near * (1.0 if b.done else 0.45)])
	var time := _sim.tick + (_clock.alpha() if _clock else 0.0)
	for id: int in _sim.fleet.boats:
		var boat: Boat = _sim.fleet.boats[id]
		if boat.phase != Boat.Phase.AWAY and boat.phase != Boat.Phase.SLIDE:
			_add_ship(things, "build_" + String(FOREIGN.get(boat.kind, boat.kind)), boat.pose(time), room)
	if _sim.harbour.ship:
		_add_ship(things, "build_ship", _sim.harbour.ship.pose(time), room)
	things.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for t: Array in things:
		var picture := _icon(t[1])
		if picture == null:
			continue
		var wide: float = t[3]
		var foot: Vector2 = t[2]
		var high := wide * picture.get_height() / picture.get_width()
		var rect := Rect2(foot - Vector2(wide * 0.5, high), Vector2(-wide if t[4] else wide, high))
		_houses.draw_texture_rect(picture, rect, false, Color(1, 1, 1, float(t[5])))


func _add_ship(things: Array[Array], picture: String, pose: Vector3, room: Rect2) -> void:
	var at := on_screen(Vector2(pose.x, pose.y))
	if room.has_point(at) and _known_at(Vector2(pose.x, pose.y)):
		var wide := clampf(26.0 / _metre, 30.0, 80.0)
		# the pictures sail to the left
		things.append([at.y, picture, at + Vector2(0, wide * 0.2 + 1.2 * sin(_time * 1.6 + pose.x)), wide, sin(pose.z) < 0.0, 1.0])


func _known_at(at: Vector2) -> bool:
	return _sim.explorers.is_known(at) if _sim.explorers.possible() else (at - Vector2.ONE * chart.size * 0.5).length() < chart.known_half + 60.0


func _draw_signs() -> void:
	_emblem = Rect2()
	if chart == null:
		return
	var far := smoothstep(HOUSES_TO, PICTURE_FROM, _metre)
	var home := heart()
	var at := on_screen(home)
	var font := UiTheme.title_font
	var spring := _sim.spring
	if spring.exists() and far < 1.0 and (spring.house() == null or not spring.house().done) and _known_at(spring.middle()):
		_stamp("spring", on_screen(spring.middle()) + Vector2(0, 14), 46.0, 1.0 - far)
	if far < 1.0 and stage == 0:
		_stamp("camp", on_screen(chart.camp) + Vector2(0, 14), 54.0, 1.0 - far)
	if far > 0.0:
		var middle := Vector2.ONE * chart.size * 0.5
		var reach := chart.known_half
		var sway := Vector2(sin(_time * 0.5), sin(_time * 0.8)) * 3.0
		_draw_rumours(sway, far)
		if not _known_at(middle + Vector2(-0.8, -1.5) * reach):
			_stamp("puff", on_screen(middle + Vector2(-0.8, -1.35) * reach) + sway, 84.0, 0.6 * far)
		# where the mist meets the sea nobody is quite sure what lives there
		_sea_guest("serpent", [Vector2(0.86, 0.8), Vector2(0.7, 0.95), Vector2(0.4, 1.0)], 78.0, far)
		_sea_guest("whale", [Vector2(-0.75, 0.75), Vector2(-0.5, 0.92), Vector2(-0.2, 1.0)], 52.0, far)
		var tall := EMBLEM_TALL[stage]
		var picture := _map_part(EMBLEMS[stage])
		var wide := tall * picture.get_width() / picture.get_height()
		for r: float in [1.0, 0.8, 0.6]:
			_signs.draw_circle(at - Vector2(0, tall * 0.2), wide * 0.62 * r, Color(1.0, 0.93, 0.72, 0.13 * far))
		_emblem = Rect2(at - Vector2(wide * 0.5, tall * 0.7), Vector2(wide, tall))
		_signs.draw_texture_rect(picture, _emblem, false, Color(1, 1, 1, far))
		var text := _sim.setup.settlement_name
		var long := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
		var band := Rect2(at + Vector2(-maxf(long / 0.6, 190.0) * 0.5, tall * 0.3 - 2.0), Vector2(maxf(long / 0.6, 190.0), 58))
		_signs.draw_texture_rect(_map_part("ribbon_long"), band, false, Color(1, 1, 1, far))
		_signs.draw_string(font, band.position + Vector2((band.size.x - long) * 0.5, 32), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color(UiTheme.INK, far))
		_emblem = _emblem.merge(band)
		_emblem = _emblem.merge(_draw_gifts(_sim.gifts.signs_here(), Vector2(at.x, band.end.y - 4.0), 27.0, far))
	if _bay != "":
		# out on the water, clear of the settlement's own name
		var sea := on_screen(Vector2(chart.camp.x, chart.camp.y + 34.0))
		var spot := Vector2(sea.x, maxf(sea.y + 118.0, lerpf(sea.y, at.y + EMBLEM_TALL[stage] * 0.3 + 116.0, far)))
		var long := font.get_string_size(_bay, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_signs.draw_string_outline(font, spot - Vector2(long * 0.5, 0), _bay, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color("#e6ead8b0"))
		_signs.draw_string(font, spot - Vector2(long * 0.5, 0), _bay, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#3d5a63"))
	_spots.clear()
	_draw_found()
	_draw_ferries()
	_draw_parties()
	# the rose turns with the land
	var rose := _map_part("rose")
	var way := on_screen(home + Vector2(0, -10)) - at
	_signs.draw_set_transform(Vector2(UiTheme.side_margin(get_viewport()) + 74.0, size.y - 92.0), way.angle() + PI * 0.5)
	var s := Vector2(108.0 * rose.get_width() / rose.get_height(), 108.0)
	_signs.draw_texture_rect(rose, Rect2(-s * 0.5, s), false, Color(1, 1, 1, 0.9))
	_signs.draw_set_transform(Vector2.ZERO)


## Question marks in the mist: people say there is something, though nobody can tell exactly where.
func _draw_rumours(sway: Vector2, clear: float) -> void:
	var ex := _sim.explorers
	if not ex.possible():
		return
	var n := 0
	for s: WideLand.Sight in ex.land().sights():
		if not SIGHTS.has(s.kind) or s.kind == &"site" or ex.discovery(s.id):
			continue
		var roll := hash(s.id)
		var about := s.at + Vector2(roll % 121 - 60, (roll >> 8) % 121 - 60)
		if ex.is_known(about) or ex.is_known(about + Vector2(0, -60)):
			continue
		_stamp("question", on_screen(about) + sway.rotated(n * 2.0) + Vector2(0, 30), 74.0, 0.5 * clear)
		n += 1


## Our other settlements, where they really lie, each with its name. Returns the places they take.
func _draw_towns() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if realm == null or not _sim.explorers.possible():
		return out
	var font := UiTheme.title_font
	for sim: Simulation in realm.all:
		if sim == _sim:
			continue
		var at := on_screen(_sim.explorers.land().site_at(sim.region.site))
		if not Rect2(Vector2.ZERO, size).grow(160.0).has_point(at):
			continue
		if not _looks.has(sim.region.site) or Time.get_ticks_msec() > _looks[sim.region.site].y:
			_looks[sim.region.site] = Vector2i(_stage(sim), Time.get_ticks_msec() + 2000)
		var look := _looks[sim.region.site].x
		var tall := EMBLEM_TALL[look] * 0.72
		var picture := _map_part(EMBLEMS[look])
		var wide_ := tall * picture.get_width() / picture.get_height()
		var place := Rect2(at - Vector2(wide_ * 0.5, tall * 0.7), Vector2(wide_, tall))
		_signs.draw_texture_rect(picture, place, false)
		var text := sim.setup.settlement_name
		var long := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var band := Rect2(at + Vector2(-maxf(long / 0.6, 160.0) * 0.5, tall * 0.3 - 2.0), Vector2(maxf(long / 0.6, 160.0), 48))
		_signs.draw_texture_rect(_map_part("ribbon_long"), band, false)
		_signs.draw_string(font, band.position + Vector2((band.size.x - long) * 0.5, 27), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UiTheme.INK)
		out.append(place.merge(band).merge(_draw_gifts(sim.gifts.signs_here(), Vector2(at.x, band.end.y - 4.0), 24.0)))
		_spots.append([out[-1], town_tapped, sim.region.site])
	return out


## What has been found, with its name.
func _draw_found() -> void:
	var small := 1.0 - 0.35 * smoothstep(1.4, 3.2, _metre)
	var room := Rect2(Vector2.ZERO, size).grow(90.0)
	var taken: Array[Rect2] = [_emblem]
	var own: Dictionary[String, Rect2] = {}
	var order := _sim.explorers.found.filter(func(d: Discovery) -> bool: return d.kind != &"site" or not _sim.explorers.neighbours.has(d.site))
	order.sort_custom(func(a: Discovery, b: Discovery) -> bool: return a.at.y < b.at.y)
	for d: Discovery in order:
		var at := on_screen(d.at)
		if not room.has_point(at) or not SIGHTS.has(d.kind):
			continue
		var tall := SIGHTS[d.kind] * small
		var picture := "pin" if d.kind == &"site" else String(d.kind)
		_stamp(picture, at + Vector2(0, tall * 0.3), tall, 1.0)
		if not d.named:
			_signs.draw_circle(at + Vector2(tall * 0.4, -tall * 0.62), 6.0 + sin(_time * 4.0), Color("#e0a52c"))
		taken.append(Rect2(at - Vector2(tall * 0.4, tall * 0.6), Vector2(tall * 0.8, tall * 0.85)))
		own[d.id] = taken[-1]
		_spots.append([taken[-1].grow(10.0), sight_tapped, d.id])
	taken.append_array(_draw_towns())  # on top of rocks and wrecks, and before the names, which make room for them
	# the most telling names first; one that would lie on another waits for a closer look
	order.sort_custom(func(a: Discovery, b: Discovery) -> bool: return _weight(a) > _weight(b))
	var font := UiTheme.title_font
	for d: Discovery in order:
		var at := on_screen(d.at)
		if not room.has_point(at):
			continue
		var big := roundi(19.0 * lerpf(1.0, small, 0.6))
		var long := font.get_string_size(d.name, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		var below := SIGHTS[d.kind] * small * 0.3 + 17.0 if SIGHTS.has(d.kind) else 26.0 if d.kind == &"mountain" else 6.0 if d.kind != &"island" else d.radius / _metre + 20.0
		var spot := at + Vector2(-long * 0.5, below)
		var band := Rect2(spot - Vector2(4, big), Vector2(long + 8, big + (28 if d.kind == &"site" else 6)))
		var mine: Rect2 = own.get(d.id, Rect2())
		if taken.any(func(other: Rect2) -> bool: return other != mine and other.intersects(band)):
			continue
		taken.append(band)
		_spots.append([band.grow(12.0), sight_tapped, d.id])
		var wet := d.kind in [&"bay", &"lake", &"wreck", &"whirlpool"]
		_signs.draw_string_outline(font, spot, d.name, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 6, Color("#e6ead8c0") if wet else Color("#f3e8c8c8"))
		_signs.draw_string(font, spot, d.name, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color("#3d5a63") if wet else Color("#5b3a22"))
		if d.kind == &"site":
			_draw_gifts(LandGifts.signs_at(_sim.world_seed, d.site), Vector2(at.x, spot.y + 5.0), 22.0)


## Pictures of what a land is known for, in a row below its name. Returns the place they take.
func _draw_gifts(goods: Array[StringName], top: Vector2, tall: float, clear := 1.0) -> Rect2:
	var place := Rect2(top - Vector2(goods.size() * (tall + 2.0) * 0.5, 0), Vector2(goods.size() * (tall + 2.0), tall))
	for i: int in goods.size():
		var id := "good_" + String(goods[i])
		if not _textures.has(id):
			_textures[id] = _smooth(UiTheme.icon(id))
		_signs.draw_texture_rect(_textures[id], Rect2(place.position + Vector2(i * (tall + 2.0), 0), Vector2(tall, tall)), false, Color(1, 1, 1, clear))
	return place


static func _weight(d: Discovery) -> float:
	return (300.0 if d.kind == &"site" else 200.0 if SIGHTS.has(d.kind) else 100.0 if d.kind == &"mountain" else 0.0) + minf(d.radius, 90.0)


## Our ships between the settlements, each on its way over the sea.
func _draw_ferries() -> void:
	if realm == null or realm.all.size() < 2:
		return
	var alpha := _clock.alpha() if _clock and not _clock.paused else 0.0
	var land := _sim.explorers.land()
	for sim: Simulation in realm.all:
		var ferries := sim.fleet.ferries
		for line: FerryLine in ferries.lines.values():
			if line.guest:
				continue
			var way := ferries.way(line.site)
			if sim != _sim:
				var away := land.site_at(sim.region.site) - sim.explorers.land().site_at(sim.region.site)
				var moved := PackedVector2Array()
				for p: Vector2 in way:
					moved.append(p + away)
				way = moved
			_dashes(way, INF, Color("#3d5a63", 0.45))
			var k := ferries.progress(line, sim.tick + alpha)
			if k < 0.0:
				continue
			var trip := Expedition.new()
			trip.way = way
			var here := trip.place(k * trip.length())
			var ahead := here[1] * (1.0 if line.stage == FerryLine.Stage.OUT else -1.0)
			var kind: StringName = sim.fleet.boats[line.boat_id].kind
			var tall := 78.0 if kind in TALL else 60.0
			var foot := on_screen(here[0])
			_stamp(String(SHIPS.get(kind, "cog")), foot + Vector2(0, tall * 0.25 - 2.0 * sin(_time * 1.6 + line.boat_id)), tall, 1.0, ahead.x < 0.0)
			_spots.append([Rect2(foot - Vector2(42, 54), Vector2(84, 76)), town_tapped, line.site if sim == _sim else sim.region.site])


## Those on their way, with the way behind them; and the place the player looks at.
func _draw_parties() -> void:
	var ink := Color("#6b3f22")
	var alpha := _clock.alpha() if _clock and not _clock.paused else 0.0
	for e: Expedition in _sim.explorers.parties:
		var at := Vector2.INF
		var ahead := Vector2.RIGHT
		var asleep := false
		if e.far():
			var minute := _sim.calendar.minute_of_day(_sim.tick)
			asleep = e.on_foot() and (minute < Explorers.AWAKE_FROM or minute >= Explorers.AWAKE_TO)
			var home := e.stage == Expedition.Stage.BACK
			var along := e.along + (0.0 if asleep else alpha * _sim.explorers.pace(e.boat_id) * (-Explorers.HOMEWARD if home else 1.0))
			var here := e.place(clampf(along, 0.0, e.length()))
			at = here[0]
			ahead = here[1] * (-1.0 if home else 1.0)
			_dashes(e.way, e.length() if home else along, ink)
		elif e.on_foot() and not e.people.is_empty() and e.stage != Expedition.Stage.WAIT:
			var c: Citizen = _sim.population.citizens.get(e.people[0])
			if c:
				at = Walk.centre(_sim.routine.cell_now(c), _sim.region.size)
				ahead = Vector2(e.target.x - at.x, 0.0) * (-1.0 if e.stage == Expedition.Stage.HOME else 1.0)
		if e.stage != Expedition.Stage.BACK and e.stage != Expedition.Stage.HOME:
			_stamp("pin_gold", on_screen(e.target) + Vector2(0, 4), 34.0, 0.85)
		if at == Vector2.INF:
			continue
		var foot := on_screen(at)
		var boat: Boat = _sim.fleet.boats.get(e.boat_id)
		var picture := "sleepers" if asleep else "scouts" if boat == null else String(SHIPS.get(boat.kind, "cog"))
		var tall := 58.0 if boat == null else 78.0 if boat.kind in TALL else 66.0
		var bob := 0.0 if asleep or _clock and _clock.paused else absf(sin(_time * 5.0)) * 2.5 if boat == null else 2.0 * sin(_time * 1.6)
		_stamp(picture, foot + Vector2(0, tall * (0.12 if boat == null else 0.25) - bob), tall, 1.0, ahead.x < 0.0)
		_spots.append([Rect2(foot - Vector2(46, 60), Vector2(92, 84)), party_tapped, e.id])
	if aim != Vector2.INF:
		var from := on_screen(heart())
		var to := on_screen(aim)
		_dashes(PackedVector2Array([on_land(from), aim]), INF, Color(ink, 0.45))
		for r: float in [1.0, 0.6]:
			_signs.draw_arc(to, (16.0 + 3.0 * sin(_time * 3.0)) * r, 0.0, TAU, 28, Color("#a8321f"), 2.5, true)
		_stamp("pin_gold", to + Vector2(2, 2), 44.0, 1.0)


func _dashes(way: PackedVector2Array, metres: float, ink: Color) -> void:
	var left := metres
	var gone := 0.0
	for i: int in range(1, way.size()):
		var step := way[i].distance_to(way[i - 1])
		var k := minf(left / step, 1.0) if step > 0.0 else 1.0
		if k <= 0.0:
			return
		var a := on_screen(way[i - 1])
		var b := on_screen(way[i - 1].lerp(way[i], k))
		var long := a.distance_to(b)
		if long > 0.01 and Rect2(Vector2.ZERO, size).grow(long).has_point(a):
			var t := -fposmod(gone, 15.0)
			while t < long:
				if t + 9.0 > 0.0:
					_signs.draw_line(a.lerp(b, maxf(t, 0.0) / long), a.lerp(b, minf(t + 9.0, long) / long), ink, 2.6, true)
				t += 15.0
		gone += long
		left -= step


func _sea_guest(picture: String, places: Array[Vector2], tall: float, clear: float) -> void:
	for place: Vector2 in places:
		var at := Vector2.ONE * chart.size * 0.5 + place * chart.known_half
		if chart.at(at).r < -tall * _metre * 0.8 and chart.at(at + Vector2(0, -tall * _metre)).r < 0.0:
			_stamp(picture, on_screen(at) + Vector2(0, 2.0 * sin(_time * 1.1 + tall)), tall, clear * 0.95)
			return


func _stamp(picture: String, foot: Vector2, tall: float, clear: float, turned_round := false) -> void:
	var t := _map_part(picture)
	var s := Vector2(tall * t.get_width() / t.get_height(), tall)
	_signs.draw_texture_rect(t, Rect2(foot - Vector2(s.x * 0.5, s.y), Vector2(-s.x if turned_round else s.x, s.y)), false, Color(1, 1, 1, clear))


## Kept here (with smaller copies for a smooth look): a picture that is only drawn, not held, is gone before the screen shows it.
func _icon(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = _smooth(UiTheme.icon(id))
	return _textures[id]


func _map_part(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = _smooth(UiTheme.map_part(id))
	return _textures[id]


static func _smooth(t: Texture2D) -> Texture2D:
	var image := t.get_image() if t else null
	if image == null:
		return t
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## All stamps in one picture: [texture, where each of them is in it].
static func _atlas() -> Array:
	var images: Array[Image] = []
	var wide := 2
	var high := 0
	for id: String in LandChart.PICTURES:
		var image := UiTheme.map_part(id).get_image()
		image.convert(Image.FORMAT_RGBA8)
		images.append(image)
		wide += image.get_width() + 4
		high = maxi(high, image.get_height() + 4)
	var sheet := Image.create(wide, high, false, Image.FORMAT_RGBA8)
	var places: Array[Vector4] = []
	var x := 2
	for image: Image in images:
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(x, 2))
		places.append(Vector4(x, 2, image.get_width(), image.get_height()))
		x += image.get_width() + 4
	while places.size() < 12:
		places.append(places[0])
	sheet.generate_mipmaps()
	return [ImageTexture.create_from_image(sheet), places]


## Standing on the middle of its lower edge.
static func _quad() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-0.5, -1), Vector2(0.5, -1), Vector2(0.5, 0), Vector2(-0.5, 0)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh


# --- touch --------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	var t := event as InputEventScreenTouch
	if t == null or not on:
		return
	if t.pressed:
		_press = t.position if _fingers.press(t.index) == 1 else Vector2.INF
		_press_ms = Time.get_ticks_msec()
	else:
		_fingers.lift(t.index)
		if _press != Vector2.INF and t.position.distance_to(_press) < TAP_MOVES and Time.get_ticks_msec() - _press_ms < TAP_MS:
			tap(t.position)
		_press = Vector2.INF


## Down to that place, or to the settlement when its picture is there.
func tap(at: Vector2) -> void:
	for i: int in range(_spots.size() - 1, -1, -1):  # those drawn last lie on top
		if (_spots[i][0] as Rect2).has_point(at):
			UiSound.tap()
			(_spots[i][1] as Signal).emit(_spots[i][2])
			return
	if _emblem.has_point(at):
		UiSound.tap()
		go_home()
		return
	var place := on_land(at)
	if Rect2(Vector2.ZERO, Vector2.ONE * _sim.region.size).has_point(place):
		UiSound.tap()
		_rig.fly_to(place, 70.0)
	elif _sim.explorers.possible() and _sim.explorers.land().rect.has_point(place):
		UiSound.tap()
		asked.emit(place)
	else:
		nobody_there.emit()
