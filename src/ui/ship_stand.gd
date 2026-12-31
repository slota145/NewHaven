class_name ShipStand
extends SubViewportContainer
## One of our ships as a model on a wooden stand, turning slowly by itself or with the finger. It shows a dress that is only
## being thought of (ShipWorkshopPanel); what is looked at comes nearer. Has a world of its own.

const TURNING := 0.22
const ZOOM := 3.0

var view := SubViewport.new()
var _camera := Camera3D.new()
var _ship: Node3D
var _look: ShipLook
var _rig: ShipRig
var _planks: MeshInstance3D
var _finery: Node3D
var _sun: MeshInstance3D
var _wood := ShaderMaterial.new()
var _yaw := 2.3
var _pitch := 0.22
## Seconds until it turns by itself again after somebody has turned it.
var _held := 0.0
var _shown := ""
## The ship from its middle to its ends and from the keel to the top of the mast.
var _middle := Vector3.ZERO
var _reach := 10.0
var _aim := Vector3.ZERO
var _far := 30.0
var _slot: StringName


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	view.handle_input_locally = false
	add_child(view)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0, 0, 0, 0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#dfe4ef")
	world.environment.ambient_light_energy = 0.62
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -35, 0)
	sun.light_energy = 0.95
	# the light stays where the eye is
	_camera.add_child(sun)
	_camera.fov = 32.0
	_camera.near = 0.3
	_camera.far = 200.0
	view.add_child(_camera)
	_wood.shader = ShipView.SHADER
	_wood.set_shader_parameter("water_y", -100.0)


## The ship as it would be in that dress.
func show_ship(boat: Boat, dress: Dictionary[StringName, StringName]) -> void:
	var who := "%d %s %s %d %s" % [boat.id, boat.kind, boat.name, boat.guns, boat.sun]
	if who != _shown:
		_shown = who
		_put_up(boat)
		look_at_slot(_slot, true)
	_planks.mesh = ShipPaint.hull(_look, boat.kind, boat.guns > 0, dress)
	ShipPaint.sails(_rig, dress.get(&"sails", &""), boat.blue_sails)
	ShipPaint.pennant(_rig, dress.get(&"pennant", &""))
	if _finery:
		_finery.queue_free()
	_finery = ShipPaint.things(_look, dress, _wood)
	_ship.add_child(_finery)
	if _sun:
		_sun.transform = FleetView.sun_place(_look, dress.has(&"figure"))


func _put_up(boat: Boat) -> void:
	if _ship:
		_ship.queue_free()
	_finery = null
	_sun = null
	_ship = Node3D.new()
	view.add_child(_ship)
	_look = ShipLook.look_of(boat)
	var parts := _look.ready_parts()
	for i: int in parts.size():
		var part := MeshInstance3D.new()
		part.mesh = parts[i]
		part.material_override = _wood
		_ship.add_child(part)
		if i == 0:
			_planks = part
	_rig = _look.rig()
	_ship.add_child(_rig)
	_rig.setup(_wood, -100.0)
	_rig.pose(1.0, 0.12)
	for side: int in [-1, 1]:
		_ship.add_child(FleetView.name_text(boat, _look, side))
	if boat.guns:
		var guns := ShipGuns.new()
		_ship.add_child(guns)
		guns.setup(_look, _wood, -100.0)
		guns.show_guns(1.0, 1.0, Vector2.ONE)
	if boat.sun:
		_sun = FleetView.amber_sun(_look, _wood)
		_ship.add_child(_sun)
	var box := parts[0].get_aabb().merge(parts[1].get_aabb())
	var cradle := _cradle(parts[0].get_aabb())
	_ship.add_child(cradle)
	box = box.merge(cradle.mesh.get_aabb())
	_middle = Vector3(0, box.get_center().y, box.get_center().z)
	_reach = maxf(box.size.y * 0.5, box.size.z * 0.5)


## Two feet and a board, as under a model on a shelf.
func _cradle(hull: AABB) -> MeshInstance3D:
	var m := MeshBuilder.new()
	var low := hull.position.y
	var long := hull.size.z
	var k := long / 12.0
	m.box(Vector3(-1.5 * k, low - 1.0 * k, -long * 0.33), Vector3(1.5 * k, low - 0.65 * k, long * 0.33), Color("#6b4527", 0.0), true)
	m.box(Vector3(-1.35 * k, low - 0.65 * k, -long * 0.31), Vector3(1.35 * k, low - 0.5 * k, long * 0.31), Color("#8a5a30", 0.0))
	for z: float in [-long * 0.2, long * 0.2]:
		m.box(Vector3(-0.3 * k, low - 0.5 * k, z - 0.14 * k), Vector3(0.3 * k, low + 0.05, z + 0.14 * k), Color("#6b4527", 0.0))
		for s: int in [-1, 1]:
			var y := low + 0.5 * k
			m.beam(Vector3(s * 0.2 * k, low - 0.4 * k, z), Vector3(s * (_look.side(y, z) + 0.1), y, z), 0.24 * k, Color("#6b4527", 0.0))
	var node := MeshInstance3D.new()
	node.mesh = m.build()
	node.material_override = _wood
	return node


## Comes nearer to what is being chosen; the whole ship for paint and sails.
func look_at_slot(slot: StringName, at_once := false) -> void:
	_slot = slot
	if _look == null:
		return
	_held = 1.2
	match slot:
		&"figure":
			_aim_at(_look.figure + Vector3(0, 0.5, -0.3) * _look.figure_size, _look.figure_size * 5.2 + 2.0, 0.75)
		&"lantern":
			_aim_at(_look.lamps[0] * Vector3(1.0 if _look.lamps.size() == 1 else 0.0, 1, 1) + Vector3(0, 0.3, 0), _look.lamp_size * 5.0 + 3.0, 1.0 if _look.lamps[0].z > 0.0 else 2.6)
		&"carving":
			_aim_at(Vector3(0, _look.board.x + 0.25 * _look.board.z, _look.board.y), _look.board.z * 3.0 + 3.0, 2.75)
		&"pennant":
			_aim_at(_rig.pennant.position + Vector3(0, 0, 0.5), _rig.pennant_size * 5.0 + 5.0, 1.7)
		_:
			_aim_at(_middle, _reach / tan(deg_to_rad(_camera.fov * 0.5)) * 1.1, INF)
	if at_once:
		_camera.position = _place()


func _aim_at(at: Vector3, far: float, yaw: float) -> void:
	_aim = at
	_far = far
	if yaw != INF:
		_yaw = yaw
		_pitch = 0.18
		_held = 4.0


func _place() -> Vector3:
	return _aim + Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * _far


func _gui_input(event: InputEvent) -> void:
	var drag := event as InputEventMouseMotion
	if drag and drag.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turn(drag.relative)
		accept_event()


func turn(by: Vector2) -> void:
	_yaw = wrapf(_yaw - by.x * 0.01, -PI, PI)
	_pitch = clampf(_pitch + by.y * 0.007, -0.25, 1.2)
	_held = 4.0


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _look == null:
		return
	_held -= delta
	if _held <= 0.0:
		_yaw = wrapf(_yaw + delta * TURNING, -PI, PI)
	_camera.position = _camera.position.lerp(_place(), minf(delta * ZOOM * 3.0, 1.0))
	var ahead := _aim - _camera.position
	var way := Vector3(-sin(_yaw) * cos(_pitch), -sin(_pitch), -cos(_yaw) * cos(_pitch))
	_camera.basis = Basis.looking_at(ahead.normalized().lerp(way, 0.3))
