class_name GuardTool
extends FieldTool
## Choosing where somebody stands guard (GuardPlaces): a tap on stone or ground for a new place, a tap on one that is there to
## turn it, to change its hours or to take it away. All places are shown meanwhile, each with the way it looks.

const GUARDS := &"guard_places"
const NEW := Color(0.45, 1.0, 0.5, 0.9)
const NOT_HERE := Color(1.0, 0.35, 0.25, 0.85)
const THERE := Color(1.0, 0.82, 0.3, 0.85)
const CHOSEN := Color(0.55, 0.85, 1.0, 0.95)
const ROUND := 18
## A finger this close to a guard means them (m).
const FINGER := 0.95

var turn := -1
var hours := 0
var spot: GuardPlaces.Plan
var chosen := -1
var _finger := Vector2.INF
var _old := 0


func open() -> void:
	start(GUARDS)


func places() -> GuardPlaces:
	return runner.simulation.garrison.places


func place() -> GuardPlaces.Place:
	return places().list.get(chosen)


func ready_to_go() -> bool:
	return chosen < 0 and spot != null and spot.problem == ""


func turn_on() -> void:
	var p := place()
	if p:
		runner.simulation.submit(GuardPlaceCommand.new(GuardPlaceCommand.What.TURN, chosen, (p.turn + 1) % GuardPlaces.TURNS))
	elif spot:
		turn = (spot.turn + 1) % GuardPlaces.TURNS
		_refresh()


func next_hours() -> void:
	var p := place()
	if p:
		runner.simulation.submit(GuardPlaceCommand.new(GuardPlaceCommand.What.HOURS, chosen, (p.hours + 1) % GuardPlaces.HOURS.size()))
	else:
		hours = (hours + 1) % GuardPlaces.HOURS.size()
		_refresh()


func take_away() -> void:
	if place():
		runner.simulation.submit(GuardPlaceCommand.new(GuardPlaceCommand.What.REMOVE, chosen))
		UiSound.play(&"place", 250)
		chosen = -1
		_refresh()


func confirm() -> void:
	if active() and ready_to_go():
		runner.simulation.submit(GuardPlaceCommand.new(GuardPlaceCommand.What.ADD, -1, spot.turn, _finger, hours))
		UiSound.play(&"place", 250)
		_finger = Vector2.INF
		turn = -1
		_refresh()


## As if the finger was there.
func put(p: Vector2) -> void:
	_finger = p
	chosen = -1
	turn = -1
	_refresh()


func _high(p: GuardPlaces.Place) -> float:
	var stone := runner.simulation.engines.stone(p.at)
	return stone / 100.0 if stone >= 0 else runner.simulation.castle_ways.ground(runner.simulation.region.index(floori(p.at.x), floori(p.at.y)))


## The place under a finger, somebody standing there counts too. -1 = none.
func _place_at(screen_pos: Vector2) -> int:
	var origin := camera.project_ray_origin(screen_pos)
	var way := camera.project_ray_normal(screen_pos)
	var least := FINGER
	var out := -1
	for p: GuardPlaces.Place in places().list.values():
		for high: float in [0.1, 0.9, 1.6]:
			var mid := Vector3(p.at.x, _high(p) + high, p.at.y)
			var along := (mid - origin).dot(way)
			var miss := (origin + way * along).distance_to(mid)
			if along > 0.0 and miss < least and not p.gone:
				least = miss
				out = p.id
	return out


func _tap(_cell: Vector2i) -> void:
	var id := _place_at(_press_pos)
	if id >= 0:
		chosen = id
		_finger = Vector2.INF
		_refresh()
		return
	_point(_press_pos)


func _point(screen_pos: Vector2) -> void:
	var p := EngineTool.point_at(runner.simulation, camera, screen_pos)
	if p != Vector2.INF:
		put(p)


func _in_plan(_cell_: Vector2i) -> bool:
	if spot == null or chosen >= 0 or camera == null:
		return false
	var p := EngineTool.point_at(runner.simulation, camera, _press_pos)
	return p != Vector2.INF and p.distance_to(spot.at) < FINGER and _place_at(_press_pos) < 0


func _drag(at: Vector2) -> void:
	if not _moved and at.distance_to(_press_pos) <= TAP_MAX_MOVE:
		return
	_moved = true
	_point(at)


func _clear() -> void:
	_finger = Vector2.INF
	chosen = -1
	turn = -1
	super()


func _process(delta: float) -> void:
	_check_in -= delta
	if active() and _touch < 0 and _check_in <= 0.0:
		_check_in = 0.4
		var sim := runner.simulation
		var p := place()
		var now := hash([places().version, sim.walls.version, sim.engines.version, sim.buildings.version, p.hours if p else -1,
			sim.garrison.guard_at(chosen) != null if p else false, sim.garrison.awaited_at(chosen) if p else false])
		if now != _old:
			_old = now
			_refresh()


func _refresh() -> void:
	plan = null
	spot = null
	_mesh.mesh = null
	if active():
		if chosen >= 0 and (place() == null or place().gone):
			chosen = -1
		if chosen < 0 and _finger != Vector2.INF:
			spot = places().plan(_finger, turn)
		_mesh.mesh = _picture()
	changed.emit()


## A ring under everybody's feet and an arrow the way they look.
func _picture() -> ArrayMesh:
	var m := MeshBuilder.new()
	var any := false
	for p: GuardPlaces.Place in places().list.values():
		if not p.gone:
			any = true
			_mark(m, p.at, _high(p), p.turn, CHOSEN if p.id == chosen else THERE)
	if spot:
		any = true
		_mark(m, spot.at, spot.height, spot.turn, NEW if spot.problem == "" else NOT_HERE)
	return m.build() if any else null


## With a dark edge, or nobody would see it on sand and light stone.
static func _mark(m: MeshBuilder, at: Vector2, height: float, turn_: int, color: Color) -> void:
	_shape(m, at, height + 0.05, turn_, Color(0.16, 0.1, 0.06, 0.9), 0.07)
	_shape(m, at, height + 0.08, turn_, color, 0.0)


static func _shape(m: MeshBuilder, at: Vector2, y: float, turn_: int, color: Color, more: float) -> void:
	var near_ := 0.5 - more
	var far_ := 0.68 + more
	for i: int in ROUND:
		var a := Vector2.from_angle(i * TAU / ROUND)
		var b := Vector2.from_angle((i + 1) * TAU / ROUND)
		m.quad(Vector3(at.x + a.x * near_, y, at.y + a.y * near_), Vector3(at.x + b.x * near_, y, at.y + b.y * near_), Vector3(at.x + b.x * far_, y, at.y + b.y * far_), Vector3(at.x + a.x * far_, y, at.y + a.y * far_), Vector3.UP, color)
	var out := Vector2(sin(turn_ * TAU / GuardPlaces.TURNS), cos(turn_ * TAU / GuardPlaces.TURNS))
	var side := out.orthogonal()
	var put := func(p: Vector2) -> Vector3: return Vector3(at.x + p.x, y, at.y + p.y)
	var w := 0.14 + more
	m.quad(put.call(out * (0.82 - more) - side * w), put.call(out * (0.82 - more) + side * w), put.call(out * 1.36 + side * w), put.call(out * 1.36 - side * w), Vector3.UP, color)
	var wide := 0.44 + more * 2.0
	m.quad(put.call(out * (1.35 - more) - side * wide), put.call(out * (1.35 - more) + side * wide), put.call(out * (1.95 + more * 1.6) + side * 0.02), put.call(out * (1.95 + more * 1.6) - side * 0.02), Vector3.UP, color)
