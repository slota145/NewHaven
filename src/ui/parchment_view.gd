class_name ParchmentView
extends Control
## Rising above the highest place turns the settlement into a drawing: the land seen so far melts into an old map of it, with
## the same camera, so every house, wood and ship is drawn just where it is (LandChart, assets/shaders/parchment.gdshader).
## Higher still the houses become one small picture of the settlement, which grows with it, on a patch of known coast in the
## mist. A tap goes down to the place. The land itself is not drawn while the parchment covers all of it.

## Going onto the map (true) and leaving it.
signal turned(on: bool)
signal nobody_there

## Metres in a pixel where houses give way to the picture of the settlement.
const HOUSES_TO := 0.85
const PICTURE_FROM := 1.15
const EMBLEMS: Array[String] = ["camp", "hamlet", "village", "port", "city"]
const EMBLEM_TALL: Array[float] = [76.0, 104.0, 124.0, 142.0, 156.0]
const FOREIGN: Dictionary[StringName, String] = {&"guest_garden": "brig", &"guest_glass": "caravel", &"guest_north": "cog", &"guest_spice": "ship"}
const TAP_MOVES := 14.0
const TAP_MS := 450

## On the map (more than half of it is there).
var on := false
var chart: LandChart
## How big the settlement's picture is, 0..4 (EMBLEMS).
var stage := 0

var _sim: Simulation
var _clock: SimClock
var _rig: CameraRig
var _paper: ColorRect
var _ink: ShaderMaterial
var _sets: Array[MultiMeshInstance2D] = []
var _stamp_ink: Array[ShaderMaterial] = []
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
var _fingers := 0
var _bay := ""


func setup(sim: Simulation, clock: SimClock, rig: CameraRig) -> void:
	_sim = sim
	_clock = clock
	_rig = rig
	var size_m := sim.region.size
	rig.highest = 1500.0 + size_m * 2.2
	rig.roam = LandChart.AROUND * 1.2 if sim.region.version >= 4 else 60.0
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
		var node := MultiMeshInstance2D.new()
		node.multimesh = MultiMesh.new()
		node.multimesh.transform_format = MultiMesh.TRANSFORM_2D
		node.multimesh.use_custom_data = true
		node.multimesh.mesh = quad
		node.texture = atlas[0]
		node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		node.material = m
		# the shader puts them on the screen, so their own places say nothing about what can be seen
		RenderingServer.canvas_item_set_custom_rect(node.get_canvas_item(), true, Rect2(-20000, -20000, 40000, 40000))
		add_child(node)
		_sets.append(node)
		_stamp_ink.append(m)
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
	_hint_text = UiTheme.ink("Stuknij miejsce, żeby tam zejść", 17)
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
		_sets[level_i].visible = shown * clear > 0.01 and chart != null and _sets[level_i].multimesh.instance_count > 0
		if _sets[level_i].visible:
			var m := _stamp_ink[level_i]
			m.set_shader_parameter("to_screen", _to_screen)
			m.set_shader_parameter("grow", pow(2.0, -from_mid))
			m.set_shader_parameter("shown", shown * clear * 0.95)
	_houses.modulate.a = clear
	_signs.modulate.a = clear
	_hint.modulate.a = clear
	_hint.visible = on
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
		var numbers := chart.stamps[level]
		var many := _sets[level].multimesh
		@warning_ignore("integer_division")
		many.instance_count = numbers.size() / LandChart.NUMBERS
		if many.instance_count:
			many.buffer = numbers
		_known(_stamp_ink[level])
	_marked = ""
	_mark()


func _known(m: ShaderMaterial) -> void:
	m.set_shader_parameter("known_middle", Vector2.ONE * chart.size * 0.5)
	m.set_shader_parameter("known_half", chart.known_half)


## Roads, trodden ways, fields and quays, one pixel for a metre.
func _mark() -> void:
	stage = _stage()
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
	for id: int in buildings:
		var b: Building = buildings[id]
		if b.def_id == &"field":
			for cell: int in b.cells:
				@warning_ignore("integer_division")
				image.set_pixel(cell % wide, cell / wide, Color(0, 1, 0))
	_ink.set_shader_parameter("marks", ImageTexture.create_from_image(image))


## A camp, a hamlet, a village, a harbour town, a city.
func _stage() -> int:
	var houses := 0
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if b.done and String(b.def_id).begins_with("house_"):
			houses += 1
	var people := _sim.population.count()
	if houses == 0:
		return 0
	var harbour := _sim.roads.kinds.values().any(func(kind: int) -> bool: return kind >= RoadSystem.Kind.PIER_LOW)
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
	return (at - Vector2.ONE * chart.size * 0.5).length() < chart.known_half + 60.0


func _draw_signs() -> void:
	_emblem = Rect2()
	if chart == null:
		return
	var far := smoothstep(HOUSES_TO, PICTURE_FROM, _metre)
	var home := heart()
	var at := on_screen(home)
	var font := UiTheme.title_font
	if far < 1.0 and stage == 0:
		_stamp("camp", on_screen(chart.camp) + Vector2(0, 14), 54.0, 1.0 - far)
	if far > 0.0:
		var middle := Vector2.ONE * chart.size * 0.5
		var reach := chart.known_half
		var sway := Vector2(sin(_time * 0.5), sin(_time * 0.8)) * 3.0
		for i: int in 3:
			var way: Vector2 = [Vector2(-1.5, -0.5), Vector2(1.5, -0.35), Vector2(0.75, -1.3)][i]
			_stamp("question", on_screen(middle + way * reach) + sway.rotated(i * 2.0), 92.0, 0.55 * far)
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
	if _bay != "":
		# out on the water, clear of the settlement's own name
		var sea := on_screen(Vector2(chart.camp.x, chart.camp.y + 34.0))
		var spot := Vector2(sea.x, maxf(sea.y + 118.0, lerpf(sea.y, at.y + EMBLEM_TALL[stage] * 0.3 + 86.0, far)))
		var long := font.get_string_size(_bay, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_signs.draw_string_outline(font, spot - Vector2(long * 0.5, 0), _bay, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color("#e6ead8b0"))
		_signs.draw_string(font, spot - Vector2(long * 0.5, 0), _bay, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#3d5a63"))
	# the rose turns with the land
	var rose := _map_part("rose")
	var way := on_screen(home + Vector2(0, -10)) - at
	_signs.draw_set_transform(Vector2(UiTheme.side_margin(get_viewport()) + 74.0, size.y - 92.0), way.angle() + PI * 0.5)
	var s := Vector2(108.0 * rose.get_width() / rose.get_height(), 108.0)
	_signs.draw_texture_rect(rose, Rect2(-s * 0.5, s), false, Color(1, 1, 1, 0.9))
	_signs.draw_set_transform(Vector2.ZERO)


func _sea_guest(picture: String, places: Array[Vector2], tall: float, clear: float) -> void:
	for place: Vector2 in places:
		var at := Vector2.ONE * chart.size * 0.5 + place * chart.known_half
		if chart.at(at).r < -tall * _metre * 0.8 and chart.at(at + Vector2(0, -tall * _metre)).r < 0.0:
			_stamp(picture, on_screen(at) + Vector2(0, 2.0 * sin(_time * 1.1 + tall)), tall, clear * 0.95)
			return


func _stamp(picture: String, foot: Vector2, tall: float, clear: float) -> void:
	var t := _map_part(picture)
	var s := Vector2(tall * t.get_width() / t.get_height(), tall)
	_signs.draw_texture_rect(t, Rect2(foot - Vector2(s.x * 0.5, s.y), s), false, Color(1, 1, 1, clear))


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
		_fingers += 1
		_press = t.position if _fingers == 1 else Vector2.INF
		_press_ms = Time.get_ticks_msec()
	else:
		_fingers = maxi(_fingers - 1, 0)
		if _press != Vector2.INF and t.position.distance_to(_press) < TAP_MOVES and Time.get_ticks_msec() - _press_ms < TAP_MS:
			tap(t.position)
		_press = Vector2.INF


## Down to that place, or to the settlement when its picture is there.
func tap(at: Vector2) -> void:
	if _emblem.has_point(at):
		UiSound.tap()
		go_home()
		return
	var place := on_land(at)
	if Rect2(Vector2.ZERO, Vector2.ONE * _sim.region.size).has_point(place):
		UiSound.tap()
		_rig.fly_to(place, 70.0)
	else:
		nobody_there.emit()
