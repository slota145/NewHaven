class_name EngineTool
extends FieldTool
## Choosing a place on a wall, a tower or a platform for a gun or an engine (EngineSystem), or one that stands there, to turn
## it, to see it practise or to take it away. A finger points at the stone itself, not at the ground behind it.

const ENGINES := &"engines"
const REACHES := Color(1.0, 0.86, 0.42, 0.75)
const NOT_HERE := Color(1.0, 0.35, 0.25, 0.75)
const GOAL := Color(0.45, 1.0, 0.5, 0.9)

var kind := CastleEngine.Kind.CANNON
## -1 = by itself towards the best targets.
var turn := -1
var spot: EngineSystem.Plan
## One that stands there already.
var chosen := -1
var view: EnginesView
var _finger := Vector2.INF
var _old := -1


func open(id := -1) -> void:
	start(ENGINES)
	chosen = id
	_refresh()


func set_kind(k: int) -> void:
	kind = k as CastleEngine.Kind
	chosen = -1
	turn = -1
	_refresh()


func engine() -> CastleEngine:
	return runner.simulation.engines.list.get(chosen)


func turn_on() -> void:
	var e := engine()
	if e:
		runner.simulation.submit(EngineCommand.new(EngineCommand.What.TURN, chosen, (e.turn + 1) % CastleEngine.TURNS))
	elif spot:
		turn = (spot.engine.turn + 1) % CastleEngine.TURNS
		_refresh()


func drill() -> void:
	if engine():
		runner.simulation.submit(EngineCommand.new(EngineCommand.What.DRILL, chosen))


func take_away() -> void:
	if engine():
		runner.simulation.submit(EngineCommand.new(EngineCommand.What.REMOVE, chosen))
		UiSound.play(&"place", 250)
		chosen = -1
		_refresh()


func confirm() -> void:
	if active() and ready_to_go():
		runner.simulation.submit(EngineCommand.new(EngineCommand.What.BUILD, kind, spot.engine.turn, _finger))
		UiSound.play(&"place", 250)
		_finger = Vector2.INF
		turn = -1
		_refresh()


func ready_to_go() -> bool:
	return chosen < 0 and spot != null and spot.problem == ""


## The stone under the finger, else the ground. INF = neither.
static func point_at(sim: Simulation, from: Camera3D, screen_pos: Vector2) -> Vector2:
	var origin := from.project_ray_origin(screen_pos)
	var way := from.project_ray_normal(screen_pos)
	if way.y > -0.02:
		return Vector2.INF
	var top := sim.region.height_m(0, 0) + 200.0
	var p := origin + way * maxf((top - origin.y) / way.y, 0.0)
	var low := sim.region.water_level_m()
	while p.y > low:
		var high := sim.engines.stone(Vector2(p.x, p.z))
		if high >= 0 and p.y <= high / 100.0 + 0.05 and p.y > high / 100.0 - 1.6:
			return Vector2(p.x, p.z)
		p += way * 0.3
	var ground := TerrainPicker.pick(from, screen_pos, sim.region)
	return Vector2.INF if ground == Vector3.INF else Vector2(ground.x, ground.z)


## The engine under a finger (-1 = none): its frame counts, not only its foot.
static func engine_at(sim: Simulation, from: Camera3D, screen_pos: Vector2) -> int:
	var best := 1.0
	var out := -1
	var origin := from.project_ray_origin(screen_pos)
	var way := from.project_ray_normal(screen_pos)
	for e: CastleEngine in sim.engines.list.values():
		var mid := Vector3(e.at().x, e.height() + [0.6, 0.8, 0.8, 1.9][e.kind], e.at().y)
		var along := (mid - origin).dot(way)
		if along > 0.0:
			var miss: float = (origin + way * along).distance_to(mid) / [1.15, 1.05, 1.6, 2.3][e.kind]
			if miss < best:
				best = miss
				out = e.id
	return out


func _tap(_cell: Vector2i) -> void:
	var sim := runner.simulation
	var id := engine_at(sim, camera, _press_pos)
	if id >= 0:
		chosen = id
		_finger = Vector2.INF
		_refresh()
		return
	_point(_press_pos)


func _point(screen_pos: Vector2) -> void:
	var p := point_at(runner.simulation, camera, screen_pos)
	if p != Vector2.INF:
		put(p)


## As if the finger was there.
func put(p: Vector2) -> void:
	_finger = p
	chosen = -1
	_refresh()


func _in_plan(_cell_: Vector2i) -> bool:
	if spot == null or chosen >= 0 or camera == null:
		return false
	var p := point_at(runner.simulation, camera, _press_pos)
	return p != Vector2.INF and p.distance_to(spot.engine.at()) < CastleEngine.ROOM[kind] and engine_at(runner.simulation, camera, _press_pos) < 0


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
		_check_in = 0.5
		var key := hash([runner.simulation.engines.version, runner.simulation.walls.version, engine().work != null if engine() else false, engine().built if engine() else 0])
		if _old != key:
			_old = key
			_refresh()


func _refresh() -> void:
	plan = null
	spot = null
	_mesh.mesh = null
	if active():
		if chosen >= 0 and engine() == null:
			chosen = -1
		if chosen < 0 and _finger != Vector2.INF:
			spot = runner.simulation.engines.plan(_finger, kind, turn)
		_mesh.mesh = _picture()
	if view:
		view.ghost = spot.engine if spot else null
		view.chosen = chosen if active() else -1
	changed.emit()


func _high(p: Vector2) -> float:
	var map := runner.simulation.region
	return maxf(map.height_m(clampi(floori(p.x), 0, map.size - 1), clampi(floori(p.y), 0, map.size - 1)), map.water_level_m()) + 0.3


## What it can reach, and its targets.
func _picture() -> ArrayMesh:
	var m := MeshBuilder.new()
	var e := engine() if chosen >= 0 else spot.engine if spot else null
	if e == null:
		return null
	var color := NOT_HERE if spot and spot.problem != "" else REACHES
	var line := func(a: Vector2, b: Vector2) -> void:
		var side := (b - a).normalized().orthogonal() * 0.16
		var y := maxf(_high(a), _high(b))
		m.quad(Vector3(a.x - side.x, y, a.y - side.y), Vector3(a.x + side.x, y, a.y + side.y), Vector3(b.x + side.x, y, b.y + side.y), Vector3(b.x - side.x, y, b.y - side.y), Vector3.UP, color)
	var aside := CastleEngine.ASIDE[e.kind]
	var at := func(a: float, far: float) -> Vector2: return e.at() + Vector2(sin(e.yaw() + a), cos(e.yaw() + a)) * far
	for far: float in [CastleEngine.NEAR[e.kind], CastleEngine.FAR[e.kind]]:
		var n := 24
		for i: int in range(0, n, 2):
			line.call(at.call(lerpf(-aside, aside, float(i) / n), far), at.call(lerpf(-aside, aside, (i + 1.3) / n), far))
	for s: int in [-1, 1]:
		var n := 14
		for i: int in range(0, n, 2):
			line.call(at.call(s * aside, lerpf(CastleEngine.NEAR[e.kind], CastleEngine.FAR[e.kind], float(i) / n)), at.call(s * aside, lerpf(CastleEngine.NEAR[e.kind], CastleEngine.FAR[e.kind], (i + 1.2) / n)))
	color = GOAL
	for i: int in e.targets.size():
		var p := e.target(i)
		for k: int in 10:
			line.call(p + Vector2.from_angle(k * TAU / 10.0) * 2.4, p + Vector2.from_angle((k + 0.7) * TAU / 10.0) * 2.4)
	return m.build()
