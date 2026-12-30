class_name FieldTool
extends Node3D
## Drawing a field with a finger or the mouse: go around the land and what is inside becomes the field; a
## straight stroke gives a rectangle from corner to corner. A stroke that starts in the drawn field adds to it,
## one that starts elsewhere begins again. A tap on the field (or "Zasiej") lays it out.
## Two fingers move the camera meanwhile. The tool only submits commands.

signal changed

const TAP_MAX_MOVE := 14.0
const NONE := Vector2i(-1, -1)
## A stroke bending less than this part of its length is a rectangle's diagonal.
const STRAIGHT := 0.18

var runner: SimRunner
var camera: Camera3D
## Longest side of what one stroke can cover (cells).
var reach := 40
var def_id: StringName = &""
var plan: FieldPlan
## For a vegetable garden; the last choice stays for the next one.
var crop: StringName = Crops.MIXED

var _wanted: Dictionary[int, bool] = {}
var _before: Dictionary[int, bool] = {}
var _stroke: Array[Vector2i] = []
var _mesh := MeshInstance3D.new()
var _touch := -1
var _touches := Fingers.Held.new()
var _press_pos := Vector2.ZERO
var _press_cell := NONE
var _moved := false
var _check_in := 0.0


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.render_priority = 1
	material.no_depth_test = true  # seen through the trees
	_mesh.material_override = material
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)


func active() -> bool:
	return def_id != &""


func start(p_def_id: StringName) -> void:
	def_id = p_def_id
	_clear()


func set_crop(p_crop: StringName) -> void:
	crop = p_crop
	_refresh()


func cancel() -> void:
	def_id = &""
	_clear()


func confirm() -> void:
	if active() and plan and plan.problem == BuildingSystem.Problem.NONE:
		runner.simulation.submit(PlaceFieldCommand.new(def_id, plan.cells, crop))
		_clear()


## For the camera input: while drawing, one finger draws.
func claims_touch(_screen_pos: Vector2) -> bool:
	return active()


## The whole stroke at once (also used by the screenshot tool and tests).
func draw_stroke(points: Array[Vector2i]) -> void:
	_begin(points[0])
	_stroke = points
	_fill()


func _clear() -> void:
	_wanted.clear()
	_stroke.clear()
	_touch = -1
	_refresh()


func _process(delta: float) -> void:
	# the stock or the land may change while the drawing waits
	_check_in -= delta
	if active() and plan and _touch < 0 and _check_in <= 0.0:
		_check_in = 0.5
		var now := runner.simulation.buildings.plan_field(def_id, PackedInt32Array(_wanted.keys()), crop)
		if now.problem != plan.problem or now.cells != plan.cells:
			_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not active():
		_touches.clear()
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if _touches.press(t.index) == 1:
				_press_pos = t.position
				_press_cell = _cell_at(t.position)
				_moved = false
				_touch = t.index if _press_cell != NONE else -1
			elif _touch >= 0:
				# a second finger: this is for the camera, the field stays as it was
				_touch = -1
				if _moved:
					_wanted = _before.duplicate()
					_refresh()
		else:
			_touches.lift(t.index)
			if t.index == _touch:
				_touch = -1
				if not _moved and _in_plan(_press_cell):
					confirm()
				elif not _moved:
					_tap(_press_cell)
				changed.emit()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _touch:
			_drag(d.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.pressed and b.button_index == MOUSE_BUTTON_RIGHT:
			cancel()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.physical_keycode == KEY_ESCAPE:
			cancel()
			get_viewport().set_input_as_handled()


## A tap beside what is drawn.
func _tap(_cell: Vector2i) -> void:
	pass


func _drag(at: Vector2) -> void:
	if not _moved:
		if at.distance_to(_press_pos) <= TAP_MAX_MOVE:
			return
		_moved = true
		_begin(_press_cell)
	var cell := _cell_at(at)
	if cell == NONE or cell == _stroke[-1]:
		return
	cell = cell.clamp(_stroke[0] - Vector2i(reach, reach), _stroke[0] + Vector2i(reach, reach))
	_stroke.append(cell)
	_fill()


func _begin(cell: Vector2i) -> void:
	_before = _wanted.duplicate()
	if not _in_plan(cell):
		_wanted.clear()
	_stroke = [cell]


func _in_plan(cell: Vector2i) -> bool:
	return plan != null and cell != NONE and _wanted.has(runner.simulation.region.index(cell.x, cell.y))


func _fill() -> void:
	# always from what was there before this stroke
	if not _before.is_empty() and _before.has(runner.simulation.region.index(_stroke[0].x, _stroke[0].y)):
		_wanted = _before.duplicate()
	else:
		_wanted.clear()
	for cell: int in cells_in(_stroke, runner.simulation.region.size):
		_wanted[cell] = true
	_refresh()


## The cells a stroke takes in: a rectangle when it is straight, else all it goes around (and passes through).
static func cells_in(stroke: Array[Vector2i], map_size: int) -> PackedInt32Array:
	var first := stroke[0]
	var last := stroke[-1]
	var chord := Vector2(last - first)
	var bend := 0.0
	for p: Vector2i in stroke:
		var v := Vector2(p - first)
		var along := clampf(v.dot(chord) / maxf(chord.length_squared(), 1.0), 0.0, 1.0)
		bend = maxf(bend, v.distance_to(chord * along))
	if bend <= maxf(chord.length() * STRAIGHT, 1.0):
		return FieldPlan.rect_cells(Rect2i(first.min(last), (last - first).abs() + Vector2i.ONE), map_size)
	var found: Dictionary[int, bool] = {}
	var line := PackedVector2Array()
	var lo := first
	var hi := first
	for i: int in stroke.size():
		line.append(Vector2(stroke[i]))
		lo = lo.min(stroke[i])
		hi = hi.max(stroke[i])
		# the stroke itself, without gaps where the finger went fast
		var next := stroke[i + 1] if i + 1 < stroke.size() else stroke[i]
		var steps := maxi(maxi(absi(next.x - stroke[i].x), absi(next.y - stroke[i].y)), 1)
		for k: int in steps:
			var p := Vector2i(Vector2(stroke[i]).lerp(Vector2(next), float(k) / steps).round())
			if p.x >= 0 and p.y >= 0 and p.x < map_size and p.y < map_size:
				found[p.y * map_size + p.x] = true
	for z: int in range(maxi(lo.y, 0), mini(hi.y + 1, map_size)):
		for x: int in range(maxi(lo.x, 0), mini(hi.x + 1, map_size)):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.01, z + 0.01), line):
				found[z * map_size + x] = true
	return PackedInt32Array(found.keys())


func _refresh() -> void:
	plan = null
	_mesh.mesh = null
	if active() and not _wanted.is_empty():
		plan = runner.simulation.buildings.plan_field(def_id, PackedInt32Array(_wanted.keys()), crop)
		_mesh.mesh = _picture()
	changed.emit()


## The cells to plough (gold; red when the field cannot be laid out) and, fainter, those it will go around.
func _picture() -> ArrayMesh:
	var map := runner.simulation.region
	var m := MeshBuilder.new()
	var bad := plan.problem != BuildingSystem.Problem.NONE
	for cell: int in plan.cells:
		_square(m, map, cell, Color(1.0, 0.3, 0.25, 0.5) if bad else Color(1.0, 0.82, 0.3, 0.55))
	for cell: int in plan.skipped:
		_square(m, map, cell, Color(1.0, 0.3, 0.25, 0.28))
	return m.build()


static func _square(m: MeshBuilder, map: RegionMap, cell: int, color: Color) -> void:
	var x := cell % map.size
	@warning_ignore("integer_division")
	var z := cell / map.size
	var y := map.surface_m(x, z) + 0.09
	m.quad(Vector3(x + 0.03, y, z + 0.03), Vector3(x + 0.97, y, z + 0.03), Vector3(x + 0.97, y, z + 0.97),
		Vector3(x + 0.03, y, z + 0.97), Vector3.UP, color)


func _cell_at(screen_pos: Vector2) -> Vector2i:
	if camera == null:
		return NONE
	var p := TerrainPicker.pick(camera, screen_pos, runner.simulation.region)
	return NONE if p == Vector3.INF else Vector2i(floori(p.x), floori(p.z))
