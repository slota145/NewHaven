class_name WildlifeView
extends Node3D
## Draws the wild animals of the simulation (WildlifeSystem) near the camera, and some that are only decoration: ducks on
## the water, a fox, squirrels, hedgehogs and owls at night. One MultiMesh per model; how they move: animal.gdshader.

const MAX_DISTANCE := 130.0
## Animals farther than this from what the camera looks at are not drawn (m).
const REACH := 95.0
## Metres one step or leap takes, by AnimalMeshes.Model.
const STRIDE: Array[float] = [1.5, 1.4, 1.0, 1.1, 1.05, 0.55, 0.7, 0.4, 0.4, 0.8, 0.35, 0.2, 1.0, 0.4, 0.4]
const LEAP: Array[float] = [3.2, 3.0, 2.2, 1.9, 1.9, 1.0, 1.3, 1.0, 1.0, 1.8, 0.7, 0.2, 1.0, 1.0, 1.0]
## A pheasant flies up from the ground so high (m).
const FLY_HIGH := 3.4
## Ticks an arrow is in the air; only then the animal falls.
const ARROW_TICKS := 1.3
const EXTRAS := 11

var rig: CameraRig
## Where people are seen (optional).
var citizens: CitizensView
var shown := 0
var _sim: Simulation
var _clock: SimClock
var _meshes: Array[MultiMesh] = []
var _counts := PackedInt32Array()
var _states: Dictionary[int, State] = {}
var _extras: Array[Extra] = []
var _rng := RandomNumberGenerator.new()
var _next_check := 0.0
## Game in the hands of hunters for this frame: [model, transform, data].
var _carried: Array[Array] = []


## How an animal looks now; follows what the simulation says smoothly.
class State:
	extends RefCounted
	var at := Vector2.ZERO
	var yaw := 0.0
	var phase := 0.0
	var head := 0.0
	var lie := 0.0
	var fall := 0.0
	var high := 0.0
	var seen := 0


## An animal that only the view knows.
class Extra:
	extends RefCounted
	var model := AnimalMeshes.Model.FOX
	var state := State.new()
	var goal := Vector2.ZERO
	var speed := 0.0
	var wait := 0.0
	## Height over the ground where it sits (an owl on a tree).
	var up := 0.0


func setup(sim: Simulation, clock: SimClock) -> void:
	_sim = sim
	_clock = clock
	_rng.seed = 11
	for model: int in STRIDE.size():  # the hens after them live in HensView
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = AnimalMeshes.mesh(model as AnimalMeshes.Model)
		mm.instance_count = 48 if model <= AnimalMeshes.Model.HEN else EXTRAS
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = AnimalMeshes.material(model as AnimalMeshes.Model)
		node.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(sim.region.size + 10, 90, sim.region.size + 10))
		node.visible = false
		add_child(node)
		_meshes.append(mm)
	_counts.resize(_meshes.size())


func _process(delta: float) -> void:
	if _sim == null:
		return
	var time := _sim.tick + _clock.alpha() if _clock else float(_sim.tick)
	var pace: float = (0.0 if _clock.paused else _clock.speed()) if _clock else 1.0
	step(minf(delta, 0.1), time, pace, Vector2(rig.target.x, rig.target.z) if rig else Vector2.ONE * _sim.region.size * 0.5, rig.distance if rig else 40.0)


## One frame. pace: how much faster than normal the game runs (0 = paused); around: what the camera looks at, from how far away.
func step(delta: float, time: float, pace: float, around: Vector2, distance: float) -> void:
	_counts.fill(0)
	shown = 0
	if distance < MAX_DISTANCE:
		for id: int in _sim.wildlife.animals:
			var a := _sim.wildlife.animals[id]
			var at := a.at(time)
			if at.distance_squared_to(around) > REACH * REACH:
				_states.erase(id)
				continue
			_animal(a, at, time, delta * pace)
		if Engine.get_process_frames() % 120 == 0:
			for id: int in _states.keys():
				if not _sim.wildlife.animals.has(id):
					_states.erase(id)
		_decorate(delta, pace, around)
	for c: Array in _carried:
		put(c[0], c[1], c[2])
	_carried.clear()
	for i: int in _meshes.size():
		_meshes[i].visible_instance_count = _counts[i]
		(get_child(i) as MultiMeshInstance3D).visible = _counts[i] > 0


static func model_of(kind: Animal.Kind, female: bool, grown: bool) -> AnimalMeshes.Model:
	match kind:
		Animal.Kind.DEER:
			return AnimalMeshes.Model.FAWN if not grown else AnimalMeshes.Model.DOE if female else AnimalMeshes.Model.STAG
		Animal.Kind.BOAR:
			return AnimalMeshes.Model.PIGLET if not grown else AnimalMeshes.Model.SOW if female else AnimalMeshes.Model.BOAR
		Animal.Kind.HARE:
			return AnimalMeshes.Model.HARE
	return AnimalMeshes.Model.HEN if female or not grown else AnimalMeshes.Model.COCK


func _animal(a: Animal, at: Vector2, time: float, passed: float) -> void:
	var s: State = _states.get(a.id)
	var fresh := s == null
	if fresh:
		s = State.new()
		s.at = at
		s.yaw = (a.id * 137 % 628) / 100.0
		_states[a.id] = s
	var model := model_of(a.kind, a.female, _sim.wildlife.grown(a))
	var size := 1.0
	if not _sim.wildlife.grown(a):
		size = lerpf(0.8, 1.25, _sim.wildlife.age(a, time)) if Hunt.big(a.kind) else lerpf(0.45, 0.95, _sim.wildlife.age(a, time))
	var fell := a.act == Animal.Act.DEAD and time - a.depart > ARROW_TICKS
	var gait := 0.0
	if a.moving() and time < a.until:
		var way := Vector2(a.to - a.from)
		var flees := a.act == Animal.Act.FLEE
		if way.length_squared() > 0.01:
			s.yaw = lerp_angle(s.yaw, atan2(way.x, way.y), minf(passed * (9.0 if flees else 4.0), 1.0))
		# steps go with the ground, wherever it is on the way
		var gone := way.length() * clampf((time - a.depart) / maxf(a.until - a.depart, 1.0), 0.0, 1.0)
		if a.kind == Animal.Kind.PHEASANT and flees:
			gait = 5.0 + fmod(Time.get_ticks_msec() / 1000.0 * 4.5 + a.id * 0.3, 1.0) * 0.999
			var k := clampf((time - a.depart) / maxf(a.until - a.depart, 1.0), 0.0, 1.0)
			s.high = FLY_HIGH * minf(minf(k * 4.0, (1.0 - k) * 3.0), 1.0)
		elif flees or a.kind == Animal.Kind.HARE:
			gait = 3.0 + fposmod(gone / LEAP[model] / size * (1.0 if flees else 1.6) + a.id * 0.21, 1.0) * 0.999
		else:
			gait = 1.0 + fposmod(gone / STRIDE[model] / size + a.id * 0.21, 1.0) * 0.999
	# a small gap (it turned round in the middle of a cell) closes while it goes on
	s.at = at if fresh or s.at.distance_to(at) > 4.0 else s.at.lerp(at, minf(passed * 14.0, 1.0))
	if gait < 5.0:
		s.high = move_toward(s.high, 0.0, passed * 5.0)
	var eats := false
	if a.act == Animal.Act.GRAZE:
		# head down most of the time, up now and then to look around
		eats = absi(hash(Vector2i(a.id, floori(time / 9.0)))) % 10 < 7
	s.head = move_toward(s.head, 1.0 if eats else 0.12 if a.moving() else 0.0, passed * 1.6)
	s.lie = move_toward(s.lie, 1.0 if a.act == Animal.Act.REST else 0.0, passed * (5.0 if a.act == Animal.Act.FLEE else 0.9))
	s.fall = move_toward(s.fall, 1.0 if fell else 0.0, passed * 2.2)
	if fell and fresh:
		s.fall = 1.0
	_draw(model, s, gait, size, s.high)


func _draw(model: AnimalMeshes.Model, s: State, gait: float, size: float, up: float) -> void:
	var at := Transform3D(Basis(Vector3.UP, s.yaw).scaled(Vector3.ONE * size), Vector3(s.at.x, ground(s.at) + up, s.at.y))
	put(model, at, Color(gait, s.head, s.lie, s.fall))


## Something hunters carry (CitizensView, every frame).
func carry(model: AnimalMeshes.Model, at: Transform3D, data: Color) -> void:
	_carried.append([model, at, data])


## Where an animal looks.
func yaw_of(id: int) -> float:
	return _states[id].yaw if _states.has(id) else 0.0


func put(model: AnimalMeshes.Model, at: Transform3D, data: Color) -> void:
	var n := _counts[model]
	var mm := _meshes[model]
	if n >= mm.instance_count:
		return
	mm.set_instance_transform(n, at)
	mm.set_instance_custom_data(n, data)
	_counts[model] = n + 1
	shown += 1


## Height of the ground between the middles of cells, without steps.
func ground(at: Vector2) -> float:
	var p := at - Vector2(0.5, 0.5)
	var a := Vector2i(p.floor())
	var t := p - Vector2(a)
	t = Vector2(smoothstep(0.15, 0.85, t.x), smoothstep(0.15, 0.85, t.y))
	return lerpf(lerpf(_high(a.x, a.y), _high(a.x + 1, a.y), t.x), lerpf(_high(a.x, a.y + 1), _high(a.x + 1, a.y + 1), t.x), t.y)


func _high(x: int, z: int) -> float:
	var last := _sim.region.size - 1
	return _sim.roads.height_m(clampi(x, 0, last), clampi(z, 0, last))


# --- only decoration ----------------------------------------------------------------------------------------

func _decorate(delta: float, pace: float, around: Vector2) -> void:
	_next_check -= delta
	if _next_check <= 0.0:
		_next_check = 0.5
		_keep(around)
	for e: Extra in _extras:
		_live(e, delta, pace)


## So many of each kind near the camera, as the time of the day allows.
func _keep(around: Vector2) -> void:
	var night := PortLifeView.night_of(_sim)
	for i: int in range(_extras.size() - 1, -1, -1):
		var e := _extras[i]
		var gone := e.state.at.distance_to(around) > 60.0
		if e.model == AnimalMeshes.Model.OWL and not _sim.region.has_tree(_sim.region.index(int(e.state.at.x), int(e.state.at.y))):
			gone = true  # its tree was cut
		elif e.model == AnimalMeshes.Model.OWL or e.model == AnimalMeshes.Model.HEDGEHOG:
			gone = gone or night < 0.3
		elif e.model == AnimalMeshes.Model.SQUIRREL:
			gone = gone or night > 0.8
		if gone:
			_extras.remove_at(i)
	var wanted: Dictionary[AnimalMeshes.Model, int] = {
		AnimalMeshes.Model.FOX: 1, AnimalMeshes.Model.SQUIRREL: 3 if night < 0.5 else 0, AnimalMeshes.Model.HEDGEHOG: 2 if night > 0.6 else 0,
		AnimalMeshes.Model.OWL: 2 if night > 0.6 else 0, AnimalMeshes.Model.DRAKE: 2, AnimalMeshes.Model.DUCK: 3}
	for model: AnimalMeshes.Model in wanted:
		var have := 0
		for e: Extra in _extras:
			have += 1 if e.model == model else 0
		if have < wanted[model]:
			_appear(model, around)


func _appear(model: AnimalMeshes.Model, around: Vector2) -> void:
	for i: int in 12:
		var p := around + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(8.0, 42.0)
		var cell := Vector2i(p.floor())
		if not _sim.region.in_bounds(cell.x, cell.y):
			continue
		var tree := _sim.region.has_tree(_sim.region.index(cell.x, cell.y))
		var e := Extra.new()
		e.model = model
		e.wait = _rng.randf_range(1.0, 8.0)
		e.state.at = Vector2(cell) + Vector2(0.5, 0.5)
		match model:
			AnimalMeshes.Model.OWL:
				if not tree:
					continue
				e.up = 3.1
			AnimalMeshes.Model.SQUIRREL:
				if not tree:
					continue
				e.state.at = _foot_of(cell)
			AnimalMeshes.Model.DRAKE, AnimalMeshes.Model.DUCK:
				# together with those already there
				for other: Extra in _extras:
					if other.model == AnimalMeshes.Model.DRAKE or other.model == AnimalMeshes.Model.DUCK:
						e.state.at = other.state.at + Vector2.from_angle(_rng.randf() * TAU) * 1.2
				if not _swims(e.state.at):
					continue
			_:
				if tree or not _sim.paths.can_stand(cell.x, cell.y) or _near_people(p, 12.0):
					continue
		e.goal = e.state.at
		e.state.yaw = _rng.randf() * TAU
		_extras.append(e)
		return


func _foot_of(tree: Vector2i) -> Vector2:
	return Vector2(tree) + Vector2(0.5, 0.5) + Vector2.from_angle(_rng.randf() * TAU) * 0.6


## Open water, not under a quay or a ship.
func _swims(p: Vector2) -> bool:
	for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var c := Vector2i(p.floor()) + d
		if not _sim.region.in_bounds(c.x, c.y) or not _sim.paths.is_water(_sim.region.index(c.x, c.y)) or _sim.buildings.at(c) != 0 \
				or _sim.roads.has(_sim.region.index(c.x, c.y)):
			return false
	for boat: Boat in _sim.fleet.boats.values():
		var pose := boat.pose(_sim.tick)
		if Vector2(pose.x, pose.y).distance_to(p) < 9.0:
			return false
	if _sim.harbour.ship:
		var pose := _sim.harbour.ship.pose(_sim.tick)
		return Vector2(pose.x, pose.y).distance_to(p) > 17.0
	return true


func _near_people(p: Vector2, distance: float) -> bool:
	if citizens == null:
		return false
	for at: Vector3 in citizens.places():
		if Vector2(at.x, at.z).distance_squared_to(p) < distance * distance:
			return true
	return false


func _live(e: Extra, delta: float, pace: float) -> void:
	var s := e.state
	var passed := delta * minf(pace, 3.0)
	var swims := e.model == AnimalMeshes.Model.DRAKE or e.model == AnimalMeshes.Model.DUCK
	var gait := 0.0
	var left := e.goal - s.at
	if left.length() > 0.08:
		var step_ := minf(e.speed * passed, left.length())
		s.at += left.normalized() * step_
		s.yaw = lerp_angle(s.yaw, atan2(left.x, left.y), minf(passed * 5.0, 1.0))
		s.phase += step_
		s.head = move_toward(s.head, 0.1, passed * 3.0)
		if not swims:
			gait = (3.0 + fposmod(s.phase / LEAP[e.model], 1.0) * 0.999) if e.speed > 1.6 else 1.0 + fposmod(s.phase / STRIDE[e.model], 1.0) * 0.999
	else:
		e.wait -= passed
		if e.model != AnimalMeshes.Model.OWL:
			s.head = move_toward(s.head, 1.0 if fmod(e.wait, 5.0) < 1.9 else 0.0, passed * 2.5)
		if e.wait <= 0.0:
			e.wait = _rng.randf_range(2.0, 9.0)
			_wander(e, swims)
	if e.model == AnimalMeshes.Model.FOX and e.speed < 3.0 and pace > 0.0 and _near_people(s.at, 6.0):
		e.speed = 5.0
		e.goal = _walkable(s.at, 14.0, s.at)
	var size := 1.0 if e.model != AnimalMeshes.Model.SQUIRREL else 0.9
	var at := Transform3D(Basis(Vector3.UP, s.yaw).scaled(Vector3.ONE * size), Vector3(s.at.x, 0.0, s.at.y))
	if swims:
		at.origin.y = _sim.region.water_level_m() - 0.24 + Waves.height(s.at.x, s.at.y) + 0.02 * sin(Time.get_ticks_msec() / 600.0 + s.at.x)
	else:
		at.origin.y = ground(s.at) + e.up
	put(e.model, at, Color(gait, s.head, 0.0, 0.0))


func _wander(e: Extra, swims: bool) -> void:
	var here := e.state.at
	match e.model:
		AnimalMeshes.Model.OWL:
			e.state.yaw += _rng.randf_range(-0.8, 0.8)
		AnimalMeshes.Model.SQUIRREL:
			# to the foot of another tree
			e.speed = 2.6
			for i: int in 10:
				var c := Vector2i((here + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.0, 7.0)).floor())
				if _sim.region.in_bounds(c.x, c.y) and _sim.region.has_tree(_sim.region.index(c.x, c.y)):
					var p := _foot_of(c)
					if _dry(here, p):
						e.goal = p
						return
		_:
			e.speed = {AnimalMeshes.Model.FOX: 1.1, AnimalMeshes.Model.HEDGEHOG: 0.22}.get(e.model, 0.4)
			if swims:
				var p := here + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.0, 5.0)
				if _swims(p) and _swims(here.lerp(p, 0.5)):
					e.goal = p
			else:
				e.goal = _walkable(here, 9.0 if e.model == AnimalMeshes.Model.FOX else 3.0, here)


func _walkable(here: Vector2, far: float, otherwise: Vector2) -> Vector2:
	for i: int in 8:
		var p := here + Vector2.from_angle(_rng.randf() * TAU) * far * _rng.randf_range(0.5, 1.0)
		if _dry(here, p) and not _near_people(p, 7.0):
			return p
	return otherwise


## Nothing in the way: no water, no buildings, no trees and no steep steps.
func _dry(from: Vector2, to: Vector2) -> bool:
	var n := ceili(from.distance_to(to) / 0.7)
	var before := Vector2i(from.floor())
	for i: int in range(1, n + 1):
		var c := Vector2i(from.lerp(to, i / float(n)).floor())
		if c != before:
			if not _sim.paths.can_stand(c.x, c.y) or (_sim.region.has_tree(_sim.region.index(c.x, c.y)) and i < n) or absf(_high(c.x, c.y) - _high(before.x, before.y)) > 0.8:
				return false
		before = c
	return true
