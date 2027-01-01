class_name RoadTool
extends Node3D
## Drawing roads, bridges, piers, quays and castle walls with a finger or the mouse: drag from the start to the end, then tap the line
## (or press "Zbuduj"). An end of the drawn line can be dragged further; a line starting or ending by a road
## joins it. Two fingers move the camera meanwhile. The tool only submits commands.

signal changed

const TAP_MAX_MOVE := 14.0
const NONE := Vector2i(-1, -1)
## How near a road (cells) an end of the line jumps to it, and how near an end can be grabbed.
const SNAP := 2
const GRAB := 3

var runner: SimRunner
var camera: Camera3D
## RoadSystem.Kind or WallSystem.Kind to build; -1 = the tool is put away; NONE = removing.
var kind := -1
## Stairs between decks of the harbour (RoadSystem.Stairs); stays as chosen.
var stairs: int = RoadSystem.Stairs.AUTO
## Walls: a whole rectangle instead of a line.
var block := false
## The tower to be (CastleTower); turn -1 = as suits the place.
var shape := 0
var storeys := 2
var top := 0
var turn := -1
## The gate to be (CastleTower.Form), with the same height and top; whether it gets a drawbridge.
var form: int = CastleTower.Form.GATE
var bridge := false
## Moats: how broad (cells), and whether they, or stakes, shall go instead.
var wide := MoatSystem.WIDTHS[0]
var undo := false
var plan: RoadPlan
var _from := NONE
var _to := NONE
var _mesh := MeshInstance3D.new()
var _touch := -1
var _touches := Fingers.Held.new()
var _press_pos := Vector2.ZERO
var _press_cell := NONE
var _moved := false
var _before: Array[Vector2i] = []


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
	return kind >= 0


func start(p_kind: int) -> void:
	kind = p_kind
	block = false
	turn = -1
	undo = false
	_clear()


## A moat or stakes are drawn.
func digs() -> bool:
	return kind in [WallSystem.Kind.MOAT, WallSystem.Kind.STAKES]


func next_width() -> void:
	wide = MoatSystem.WIDTHS[(MoatSystem.WIDTHS.find(wide) + 1) % MoatSystem.WIDTHS.size()]
	_refresh()


func next_undo() -> void:
	undo = not undo
	_refresh()


func walls() -> bool:
	return WallSystem.is_wall(kind)


func cancel() -> void:
	kind = -1
	_clear()


func confirm() -> void:
	if active() and plan and plan.problem == RoadSystem.Problem.NONE:
		if kind == WallSystem.Kind.GATE:
			runner.simulation.submit(BuildGateCommand.new(_from, form, storeys, top, bridge, plan.tower.turn if plan.tower else -1))
			turn = -1
		elif kind == WallSystem.Kind.TOWER:
			runner.simulation.submit(BuildTowerCommand.new(_from, shape, storeys, top, plan.tower.turn))
			turn = -1
		elif digs():
			runner.simulation.submit(DigCommand.new(plan.from, plan.to, kind, wide, block, undo))
		elif walls():
			runner.simulation.submit(BuildWallCommand.new(plan.from, plan.to, kind, block))
		else:
			runner.simulation.submit(BuildRoadCommand.new(plan.from, plan.to, kind, stairs))
		UiSound.play(&"place", 250)
		_clear()


## Auto, yes, no, auto...
func next_stairs() -> void:
	stairs = (stairs + 1) % RoadSystem.Stairs.size()
	_refresh()


## The tower drawn or to be drawn gets another form.
func choose(p_shape: int, p_storeys: int, p_top: int) -> void:
	if p_shape != shape:
		turn = -1
	shape = p_shape
	storeys = p_storeys
	top = p_top
	_refresh()


func choose_gate(p_form: int, p_storeys: int, p_top: int, p_bridge: bool) -> void:
	if p_form != form:
		turn = -1
	form = p_form
	storeys = p_storeys
	top = p_top
	bridge = p_bridge
	_refresh()


func next_turn() -> void:
	if plan and plan.tower:
		turn = (plan.tower.turn + plan.turn_step) % 8
		_refresh()


## A line or a whole rectangle.
func next_shape() -> void:
	block = not block
	_refresh()


func _plan() -> RoadPlan:
	var sim := runner.simulation
	if kind == WallSystem.Kind.GATE:
		return sim.walls.towers.plan_gate(_from, form, storeys, top, bridge, turn)
	if kind == WallSystem.Kind.TOWER:
		return sim.walls.towers.plan(_from, shape, storeys, top, turn)
	if digs():
		return sim.moats.plan(_from, _to, kind, wide, block, undo)
	return sim.walls.plan(_from, _to, kind, block) if walls() else sim.roads.plan(_from, _to, kind, stairs)


## For the camera input: while drawing, one finger draws.
func claims_touch(_screen_pos: Vector2) -> bool:
	return active()


## Draws a line (also used by the screenshot tool).
func draw_line(from: Vector2i, to: Vector2i) -> void:
	_from = from
	_to = to
	_refresh()


func _clear() -> void:
	_from = NONE
	_to = NONE
	_touch = -1
	_refresh()


func _process(_delta: float) -> void:
	# the stock may change while the line waits
	if active() and plan and _touch < 0:
		var now := _plan()
		if now.problem != plan.problem:
			_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not active():
		_touches.clear()
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if _touches.press(t.index) == 1:
				_press(t)
			elif _touch >= 0:
				# a second finger: this is for the camera, the line stays as it was
				_touch = -1
				_from = _before[0]
				_to = _before[1]
				_refresh()
		else:
			_touches.lift(t.index)
			if t.index == _touch:
				_touch = -1
				if not _moved and plan and _near_line(_press_cell):
					confirm()
				elif not _moved and kind in [WallSystem.Kind.STAIRS, WallSystem.Kind.TOWER, WallSystem.Kind.GATE, WallSystem.Kind.REMOVE]:
					turn = -1
					draw_line(_press_cell, _press_cell)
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


func _press(t: InputEventScreenTouch) -> void:
	_press_pos = t.position
	_press_cell = _cell_at(t.position)
	_before = [_from, _to]
	_moved = false
	_touch = t.index if _press_cell != NONE else -1


func _drag(at: Vector2) -> void:
	if not _moved:
		if at.distance_to(_press_pos) <= TAP_MAX_MOVE:
			return
		_moved = true
		if kind in [WallSystem.Kind.TOWER, WallSystem.Kind.GATE]:
			turn = -1
		elif _to != NONE and _far(_press_cell, _to) <= GRAB:
			pass  # goes on from the end
		elif _from != NONE and _far(_press_cell, _from) <= GRAB:
			var other := _to
			_to = _from
			_from = other
		else:
			_from = _snap(_press_cell)
	var cell := _cell_at(at)
	if cell != NONE:
		_to = _snap(cell)
		if kind in [WallSystem.Kind.TOWER, WallSystem.Kind.GATE]:
			_from = _to
		_refresh()


## The cell itself, or a road right by it. Not in the harbour: there one free cell means "no stairs".
func _snap(cell: Vector2i) -> Vector2i:
	if RoadSystem.is_harbour(kind) or kind in [WallSystem.Kind.STAIRS, WallSystem.Kind.REMOVE, WallSystem.Kind.TOWER, WallSystem.Kind.GATE] or block or digs():
		return cell
	var sim := runner.simulation
	var best := cell
	var best_d := SNAP * SNAP + 1.0
	for dz: int in range(-SNAP, SNAP + 1):
		for dx: int in range(-SNAP, SNAP + 1):
			var p := cell + Vector2i(dx, dz)
			if sim.region.in_bounds(p.x, p.y) and dx * dx + dz * dz < best_d \
					and (sim.walls if walls() else sim.roads).has(sim.region.index(p.x, p.y)):
				best = p
				best_d = dx * dx + dz * dz
	return best


static func _far(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _near_line(cell: Vector2i) -> bool:
	for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]:
		var p := cell + d
		if runner.simulation.region.in_bounds(p.x, p.y) and (plan.cells.has(runner.simulation.region.index(p.x, p.y))
				or plan.walls.has(runner.simulation.region.index(p.x, p.y)) or plan.stairs.has(runner.simulation.region.index(p.x, p.y))):
			return true
	return false


func _refresh() -> void:
	plan = null
	_mesh.mesh = null
	if active() and _from != NONE and _to != NONE:
		plan = _plan()
		_mesh.mesh = _line_mesh()
	changed.emit()


## The cells of the line: green, brown where a bridge or stairs will be, blue against a wall, red where it cannot go or cannot be built.
func _line_mesh() -> ArrayMesh:
	var sim := runner.simulation
	var size := sim.region.size
	var m := MeshBuilder.new()
	var bad := plan.problem != RoadSystem.Problem.NONE and plan.problem != RoadSystem.Problem.NOTHING
	if plan.postern:
		var out := plan.postern.out
		for cell: int in [plan.postern.cell, plan.postern.cells[-1]] as Array[int]:
			var s := 1.0 if cell == plan.postern.cell else -1.0
			@warning_ignore("integer_division")
			var at := Vector2(cell % size + 0.5, cell / size + 0.5) + Vector2(out) * 0.56 * s
			var side := Vector2(out).orthogonal() * 0.75
			var low := sim.region.height_m(floori(at.x), floori(at.y)) + 0.05
			m.quad(Vector3(at.x - side.x, low, at.y - side.y), Vector3(at.x + side.x, low, at.y + side.y), Vector3(at.x + side.x, low + 2.7, at.y + side.y), Vector3(at.x - side.x, low + 2.7, at.y - side.y), Vector3(out.x, 0, out.y) * s, Color(0.35, 0.95, 0.45, 0.75))
			_square(m, floori(at.x), floori(at.y), low, Color(0.95, 0.72, 0.35, 0.85))
	if plan.tower:
		var tint := Color(1.0, 0.3, 0.25, 0.4) if bad else Color(0.35, 0.95, 0.45, 0.4)
		for t: CastleTower in (plan.parts if not plan.parts.is_empty() else [plan.tower] as Array[CastleTower]):
			if t.shape != CastleTower.Shape.CHAIN:
				_ghost(m, t, tint)
		if not plan.parts.is_empty():
			for cell: int in plan.cells:
				@warning_ignore("integer_division")
				var z := cell / size
				var at := Walk.centre(cell, size)
				var t := plan.tower
				# the way through or under, and the bridge before it
				if plan.cells[cell] == RoadSystem.Kind.BRIDGE or t.in_way(at, CastleTower.WALKED) or t.shape == CastleTower.Shape.CHAIN and cell in t.cells:
					_square(m, cell % size, z, maxf(sim.region.height_m(cell % size, z), sim.region.water_level_m()) + 0.1, Color(0.95, 0.72, 0.35, 0.85))
		for cell: int in plan.blocked:
			@warning_ignore("integer_division")
			_square(m, cell % size, cell / size, plan.tower.top_cm() / 100.0 + 0.05, Color(1.0, 0.2, 0.15, 0.6))
		return m.build()
	var shown: Dictionary[int, bool] = {}
	for cells: Dictionary in [plan.cells, plan.stairs, plan.walls]:
		for cell: int in cells:
			shown[cell] = true
	for cell: int in shown:
		var color := Color(0.35, 0.95, 0.45, 0.5)
		if bad or undo or kind in [RoadSystem.Kind.NONE, WallSystem.Kind.REMOVE]:
			color = Color(1.0, 0.3, 0.25, 0.5)
		elif kind == WallSystem.Kind.MOAT and not plan.crossing.has(cell):
			color = Color(0.3, 0.65, 1.0, 0.6) if plan.water >= 2 and plan.levels.get(cell, 999) < sim.region.water_level else Color(0.85, 0.62, 0.36, 0.6)
		elif plan.walls.has(cell):
			color = Color(0.35, 0.65, 1.0, 0.75)
		elif plan.stairs.has(cell) or plan.cells[cell] == RoadSystem.Kind.BRIDGE or walls() and sim.roads.has(cell):  # an arch
			color = Color(0.95, 0.72, 0.35, 0.75)
		@warning_ignore("integer_division")
		var z := cell / size
		var x := cell % size
		_square(m, x, z, plan.decks[cell] / 100.0 if plan.decks.has(cell) else maxf(sim.roads.height_m(x, z), sim.region.water_level_m()), color)
		if walls() and not digs() and plan.decks.has(cell):
			_rise(m, x, z, maxf(sim.region.surface_m(x, z), sim.region.water_level_m()), plan.decks[cell] / 100.0, Color(color, 0.16))
	for cell: int in plan.blocked:
		@warning_ignore("integer_division")
		_square(m, cell % size, cell / size, maxf(sim.roads.height_m(cell % size, cell / size), sim.region.water_level_m()) + 0.3, Color(1.0, 0.3, 0.25, 0.5))
	return m.build()


## The tower to be: its sides, its top and its roof, seen through.
func _ghost(m: MeshBuilder, t: CastleTower, c: Color) -> void:
	var map := runner.simulation.region
	var high := t.top_cm() / 100.0
	var mid := t.middle()
	var tip := Vector3(mid.x, high + {CastleTower.Top.CONE: TowerModels.CONE, CastleTower.Top.GALLERY: 4.6}.get(t.top if not t.solid() else 0, 0.0), mid.y)
	for piece: CastleTower.Piece in t.pieces:
		var p := piece.mid()
		var low := high - 4.0
		if map.in_bounds(floori(p.x), floori(p.y)):
			low = maxf(map.surface_m(floori(p.x), floori(p.y)), map.water_level_m())
		var a := piece.a
		var b := piece.b
		var shade := c.darkened(0.2 * absf(piece.out.x))
		m.quad(Vector3(a.x, low, a.y), Vector3(b.x, low, b.y), Vector3(b.x, high + 1.0, b.y), Vector3(a.x, high + 1.0, a.y), Vector3(piece.out.x, 0, piece.out.y), Color(shade, 0.3))
		m.quad(Vector3(a.x, high, a.y), Vector3(b.x, high, b.y), tip, tip, Vector3.UP, c)
	if t.group == 0 and t.form == CastleTower.Form.TOWER and not t.shape in [CastleTower.Shape.ROUND, CastleTower.Shape.OCTAGON] or t.is_gate():
		# where the front looks
		var f := t.front()
		var from := mid + f * 6.4
		for s: float in [-1.0, 1.0]:
			var side := from + f.orthogonal() * s * 1.1
			m.quad(Vector3(from.x, high, from.y), Vector3(side.x, high, side.y), Vector3(from.x + f.x * 1.6, high, from.y + f.y * 1.6), Vector3(from.x + f.x * 1.6, high, from.y + f.y * 1.6), Vector3.UP, Color(1.0, 0.85, 0.3, 0.8))


## The sides of a wall to be: how high it will stand.
func _rise(m: MeshBuilder, x: int, z: int, low: float, top: float, color: Color) -> void:
	for d: Vector2i in PathGrid.NEIGHBOURS:
		if runner.simulation.region.in_bounds(x + d.x, z + d.y) and not plan.cells.has(runner.simulation.region.index(x + d.x, z + d.y)):
			HarbourView._face(m, x, z, d, 0.0, 1.0, 0.0, low, top, color)


static func _square(m: MeshBuilder, x: int, z: int, y: float, color: Color) -> void:
	y += 0.09
	m.quad(Vector3(x + 0.03, y, z + 0.03), Vector3(x + 0.97, y, z + 0.03), Vector3(x + 0.97, y, z + 0.97),
		Vector3(x + 0.03, y, z + 0.97), Vector3.UP, color)


func _cell_at(screen_pos: Vector2) -> Vector2i:
	if camera == null:
		return NONE
	var p := TerrainPicker.pick(camera, screen_pos, runner.simulation.region, runner.simulation.roads)
	return NONE if p == Vector3.INF else Vector2i(floori(p.x), floori(p.z))
