class_name BuildTool
extends Node3D
## Placing buildings and picking them, for mouse and touch alike.
## While a building is chosen a ghost shows where it would stand: green when it can, red with the reason
## when not. The mouse moves the ghost (a click places it); on a phone a tap moves it and a tap on the
## same spot (or the "Postaw" button) places it. R rotates, Esc / right click cancels.
## Without a chosen building a tap selects the building under the finger.
## The tool only submits commands; the simulation decides.

signal changed
signal selected(building_id: int)

const TAP_MAX_MOVE := 14.0

var runner: SimRunner
var camera: Camera3D
var def_id: StringName = &""
var rotation_q := 0
var origin := Vector2i(-1, -1)
var problem: BuildingSystem.Problem = BuildingSystem.Problem.NONE

var _ghost: MeshInstance3D
var _ghost_material := StandardMaterial3D.new()
var _press_pos := Vector2.ZERO
var _press_touches := 0
var _touches := 0
var _multi := false


func _ready() -> void:
	_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_material.no_depth_test = false
	_ghost = MeshInstance3D.new()
	_ghost.material_override = _ghost_material
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false
	add_child(_ghost)


func active() -> bool:
	return def_id != &""


func start(p_def_id: StringName) -> void:
	def_id = p_def_id
	origin = Vector2i(-1, -1)
	var centre := _screen_centre_cell()
	if centre != Vector2i(-1, -1):
		_move_to(centre)
	_refresh()


func cancel() -> void:
	def_id = &""
	_ghost.visible = false
	changed.emit()


func rotate_building() -> void:
	if not active():
		return
	rotation_q = (rotation_q + 1) % 4
	if origin != Vector2i(-1, -1):
		var centre := _centre_cell()
		_move_to(centre)
	_refresh()


## Places the building where the ghost is; stays in building mode so more can be placed.
func confirm() -> void:
	if not active() or origin == Vector2i(-1, -1):
		return
	runner.simulation.submit(PlaceBuildingCommand.new(def_id, origin, rotation_q))
	changed.emit()


func size() -> Vector2i:
	var def: BuildingDef = runner.simulation.building_defs.get(def_id)
	return BuildingSystem.rotated_size(def, rotation_q) if def else Vector2i.ONE


func problem_text() -> String:
	return BuildingSystem.PROBLEM_TEXT.get(problem, "")


func _process(_delta: float) -> void:
	if active() and origin != Vector2i(-1, -1):
		# the stock or the ground may change while the ghost waits
		var p := runner.simulation.buildings.check(def_id, origin, rotation_q)
		if p != problem:
			_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if runner == null:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_touches += 1
			_multi = _touches > 1
			if _touches == 1:
				_press_pos = t.position
		else:
			_touches = maxi(_touches - 1, 0)
			if not _multi and t.position.distance_to(_press_pos) <= TAP_MAX_MOVE:
				_tap(t.position)
			if _touches == 0:
				_multi = false
	elif event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		if active() and m.button_mask == 0:
			var cell := _cell_at(m.position)
			if cell != Vector2i(-1, -1):
				_move_to(cell)
	elif event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.pressed and b.button_index == MOUSE_BUTTON_RIGHT and active():
			cancel()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo or not active():
			return
		if k.physical_keycode == KEY_R:
			rotate_building()
		elif k.physical_keycode == KEY_ESCAPE:
			cancel()
		else:
			return
		get_viewport().set_input_as_handled()


func _tap(screen_pos: Vector2) -> void:
	var cell := _cell_at(screen_pos)
	if cell == Vector2i(-1, -1):
		return
	if not active():
		selected.emit(runner.simulation.buildings.at(cell))
		return
	var before := origin
	_move_to(cell)
	if origin == before:
		confirm()


## Puts the ghost so that the given cell is in its middle.
func _move_to(cell: Vector2i) -> void:
	var s := size()
	@warning_ignore("integer_division")
	var o := cell - Vector2i(s.x / 2, s.y / 2)
	if o != origin:
		origin = o
		_refresh()


func _centre_cell() -> Vector2i:
	var s := size()
	@warning_ignore("integer_division")
	return origin + Vector2i(s.y / 2, s.x / 2)


func _refresh() -> void:
	if not active():
		_ghost.visible = false
		changed.emit()
		return
	var sim := runner.simulation
	problem = sim.buildings.check(def_id, origin, rotation_q)
	var s := size()
	var map := sim.region
	var rect := Rect2i(origin, s).intersection(Rect2i(0, 0, map.size, map.size))
	var top := 0.0
	if rect.has_area():
		top = map.height_range(rect).y * RegionMap.HEIGHT_STEP
	var def: BuildingDef = sim.building_defs.get(def_id)
	var m := MeshBuilder.new()
	var h := (def.wall_height + 2.5) if def else 3.0
	m.box(Vector3(0, -0.6, 0), Vector3(s.x, h, s.y), Color.WHITE)
	_ghost.mesh = m.build()
	_ghost.position = Vector3(origin.x, top, origin.y)
	_ghost_material.albedo_color = Color(0.35, 0.95, 0.45, 0.38) if problem == BuildingSystem.Problem.NONE \
		else Color(1.0, 0.3, 0.25, 0.42)
	_ghost.visible = true
	changed.emit()


func _cell_at(screen_pos: Vector2) -> Vector2i:
	if camera == null:
		return Vector2i(-1, -1)
	var p := TerrainPicker.pick(camera, screen_pos, runner.simulation.region)
	if p == Vector3.INF:
		return Vector2i(-1, -1)
	return Vector2i(floori(p.x), floori(p.z))


func _screen_centre_cell() -> Vector2i:
	if camera == null:
		return Vector2i(-1, -1)
	return _cell_at(get_viewport().get_visible_rect().size * 0.5)
