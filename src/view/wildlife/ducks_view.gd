class_name DucksView
extends Node3D
## Ducks, only for the eye: they come flying in where there is calm water near the camera, moats and ponds first, and swim about,
## dip their heads, stand on them, flap their wings and sleep at night. In spring and summer ducklings follow one of them in a
## row. They keep out of the way of ships, quays and posts, but swim under the bridges of a moat. When their water goes, so do they.

const REACH := 62.0
const MAX_DISTANCE := 110.0
## Families at home in moats near the camera, and elsewhere.
const IN_MOATS := 2
const KEEPS := 0.42
const SWIM := 0.42
const FLIES := 7.5
const ROW := 0.34
const TRAIL := 64
const MODELS: Array[AnimalMeshes.Model] = [AnimalMeshes.Model.DRAKE, AnimalMeshes.Model.DUCK, AnimalMeshes.Model.DUCKLING]
const DUCKLING := 2
## How deep they lie in the water (m), by model.
const SINKS: Array[float] = [0.24, 0.24, 0.1]

enum Does { SWIM, DIP, TIP, FLAP, FLY, GO }

var rig: CameraRig
var citizens: CitizensView
var ears: SoundView
var moats: MoatsView
var shown := 0
var ducks: Array[Duck] = []
var _sim: Simulation
var _clock: SimClock
var _meshes: Array[MultiMesh] = []
var _counts := PackedInt32Array()
var _rng := RandomNumberGenerator.new()
var _next := 0.0
var _seconds := 0.0
var _families := 0


class Duck:
	extends RefCounted
	var model := 0
	var family := 0
	## In a moat or a pond.
	var moat := false
	var at := Vector2.ZERO
	var goal := Vector2.ZERO
	var y := 0.0
	var yaw := 0.0
	var does := Does.SWIM
	var wait := 1.0
	var since := 0.0
	var head := 0.0
	var tip := 0.0
	var from := Vector2.ZERO
	## Of the mother: where she swam, a point every few centimetres, and her ducklings.
	var trail: Array[Vector2] = []
	var little: Array[Duck] = []
	var size := 1.0


func setup(sim: Simulation, clock: SimClock) -> void:
	_sim = sim
	_clock = clock
	_rng.seed = 41
	for model: AnimalMeshes.Model in MODELS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = AnimalMeshes.mesh(model)
		mm.instance_count = 24
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = AnimalMeshes.material(model)
		node.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(sim.region.size + 10, 90, sim.region.size + 10))
		node.visible = false
		add_child(node)
		_meshes.append(mm)
	_counts.resize(_meshes.size())


func _process(delta: float) -> void:
	if _sim == null:
		return
	var pace: float = (0.0 if _clock.paused else _clock.speed()) if _clock else 1.0
	step(minf(delta, 0.1), pace, Vector2(rig.target.x, rig.target.z) if rig else Vector2.ONE * _sim.region.size * 0.5, rig.distance if rig else 40.0)


## One frame, as WildlifeView.step.
func step(delta: float, pace: float, around: Vector2, distance: float) -> void:
	_counts.fill(0)
	shown = 0
	var passed := delta * minf(pace, 3.0)
	_seconds += passed
	if distance < MAX_DISTANCE:
		_next -= delta
		if _next <= 0.0:
			_next = 0.6
			keep(around)
		for i: int in range(ducks.size() - 1, -1, -1):
			if _live(ducks[i], passed):
				_draw(ducks[i])
				for n: int in ducks[i].little.size():
					_follow(ducks[i], n, passed)
					_draw(ducks[i].little[n])
			else:
				ducks.remove_at(i)
	for i: int in _meshes.size():
		_meshes[i].visible_instance_count = _counts[i]
		(get_child(i) as MultiMeshInstance3D).visible = _counts[i] > 0


# --- who is there ------------------------------------------------------------------------------------------

## Lets those go who are far away or lost their water, and others come.
func keep(around: Vector2, at_once := false) -> void:
	var homes: Dictionary[int, bool] = {}
	for i: int in range(ducks.size() - 1, -1, -1):
		var d := ducks[i]
		if d.at.distance_to(around) > REACH + 25.0:
			ducks.remove_at(i)
			continue
		if d.does != Does.GO and d.does != Does.FLY and not swims(d.at):
			_leave(d)
		if d.does != Does.GO:
			homes[d.family] = d.moat
	var in_moats := 0
	for home: bool in homes.values():
		in_moats += int(home)
	var night := PortLifeView.night_of(_sim)
	if night > 0.6 and not at_once:
		return
	if in_moats < IN_MOATS and not _sim.moats.dug.is_empty():
		var cells := _sim.moats.dug.keys()
		for i: int in 14:
			var p := Walk.centre(cells[_rng.randi() % cells.size()], _sim.region.size)
			if p.distance_to(around) < REACH - 12.0 and swims(p) and _roomy(p) and not _taken(p, 9.0):
				_family(p, true, around, at_once)
				break
	if homes.size() - in_moats < 1:
		for i: int in 10:
			var p := (around + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(6.0, 42.0)).floor() + Vector2(0.5, 0.5)
			if swims(p) and _roomy(p) and not _taken(p, 14.0) and not _sim.moats.dug.has(_sim.region.index(int(p.x), int(p.y))):
				_family(p, false, around, at_once)
				break


func _taken(p: Vector2, far: float) -> bool:
	for d: Duck in ducks:
		if d.at.distance_to(p) < far:
			return true
	return false


## Room to swim about, not just a puddle.
func _roomy(p: Vector2) -> bool:
	var free := 0
	for i: int in 8:
		free += int(swims(p + Vector2.from_angle(i * TAU / 8.0) * 1.6))
	return free >= 2


func _family(p: Vector2, moat: bool, around: Vector2, at_once: bool) -> void:
	_families += 1
	var season := _sim.calendar.season(_sim.tick)
	for i: int in 2 + _rng.randi() % 2 + int(not moat):
		var d := Duck.new()
		d.model = i % 2
		d.family = _families
		d.moat = moat
		d.goal = p
		for k: int in 12:
			var q := p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.7, 2.6)
			if swims(q) and not _close(q, 0.6, d):
				d.goal = q
				break
		d.size = _rng.randf_range(0.94, 1.04)
		if d.model == 1 and i == 1 and season in [0, 1]:
			# those that hatched in spring have grown a little by summer
			for n: int in _rng.randi_range(4, 6):
				var small := Duck.new()
				small.model = DUCKLING
				small.size = _rng.randf_range(0.9, 1.05) * (1.35 if season == 1 else 1.0)
				small.family = _families
				d.little.append(small)
		if at_once or not d.little.is_empty():
			# (ducklings do not fly: they were there all the time)
			d.at = d.goal
			d.does = Does.SWIM
			# the little ones are behind her, where there is room for a row
			for k: int in 10:
				d.yaw = _rng.randf() * TAU
				if d.little.is_empty() or _clear_way(d.at, d.at - Vector2(sin(d.yaw), cos(d.yaw)) * (ROW * d.little.size() + 0.3)):
					break
			for n: int in TRAIL:
				var back := d.at - Vector2(sin(d.yaw), cos(d.yaw)) * 0.07 * n
				d.trail.append(back if swims(back) else d.at)
			for small: Duck in d.little:
				small.yaw = d.yaw
				small.at = d.at
			for n: int in d.little.size():
				_follow(d, n, 4.0)
		else:
			var side := (p - around).normalized() if p.distance_to(around) > 2.0 else Vector2.from_angle(_rng.randf() * TAU)
			d.at = d.goal + side.rotated(_rng.randf_range(-0.3, 0.3)) * (26.0 + i * 2.0)
			d.from = d.at
			d.does = Does.FLY
			d.yaw = atan2(-side.x, -side.y)
		d.wait = _rng.randf_range(0.5, 5.0)
		ducks.append(d)


# --- the water ---------------------------------------------------------------------------------------------

## Open water there: not under a quay or a ship, not in a wall or among stakes. Bridges over a moat are no hindrance.
func swims(p: Vector2) -> bool:
	for d: Vector2 in [Vector2(KEEPS, KEEPS), Vector2(-KEEPS, KEEPS), Vector2(KEEPS, -KEEPS), Vector2(-KEEPS, -KEEPS)]:
		if not _open(Vector2i((p + d).floor())):
			return false
	if moats:
		for boat: Vector2 in moats.boats:
			if boat.distance_to(p) < 1.5:
				return false
	for boat: Boat in _sim.fleet.boats.values():
		var pose := boat.pose(_sim.tick)
		if Vector2(pose.x, pose.y).distance_to(p) < 9.0:
			return false
	if _sim.harbour.ship:
		var pose := _sim.harbour.ship.pose(_sim.tick)
		return Vector2(pose.x, pose.y).distance_to(p) > 17.0
	return true


func _open(c: Vector2i) -> bool:
	var map := _sim.region
	if not map.in_bounds(c.x, c.y):
		return false
	var cell := map.index(c.x, c.y)
	if map.terrain[cell] != RegionMap.WATER or _sim.buildings.occupancy[cell] != 0 or _sim.moats.stakes.has(cell):
		return false
	if not _sim.roads.has(cell):
		return true
	return _sim.moats.dug.has(cell) and _sim.roads.is_bridge(cell) and _sim.roads.decks.get(cell, 0) / 100.0 > map.water_level_m() + 0.9


func _clear_way(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.4)
	for i: int in range(1, n + 1):
		if not swims(a.lerp(b, i / float(n))):
			return false
	return true


func _close(p: Vector2, far: float, but: Duck) -> bool:
	for d: Duck in ducks:
		if d != but and d.at.distance_to(p) < far:
			return true
	return false


# --- what they do ------------------------------------------------------------------------------------------

## False = gone for good.
func _live(d: Duck, passed: float) -> bool:
	d.since += passed
	match d.does:
		Does.FLY:
			var left := d.goal - d.at
			var step_ := minf(FLIES * (0.45 + 0.55 * smoothstep(0.0, 9.0, left.length())) * passed, left.length())
			d.at += left.normalized() * step_
			var share := clampf(left.length() / 26.0, 0.0, 1.0)
			d.y = 9.0 * share * share + 2.6 * share
			if left.length() > 0.3:
				d.yaw = lerp_angle(d.yaw, atan2(left.x, left.y), minf(passed * 5.0, 1.0))
			if left.length() < 0.06 and passed > 0.0:
				d.y = 0.0
				if not swims(d.at):
					_leave(d)
					return true
				_do(d, Does.FLAP, 0.7)
				_hear(&"splash_small", d)
		Does.GO:
			d.at += Vector2(sin(d.yaw), cos(d.yaw)) * FLIES * minf(d.since * 1.2, 1.0) * passed
			d.y += passed * 3.2
			return d.y < 24.0
		Does.DIP, Does.TIP, Does.FLAP:
			d.wait -= passed
			if d.wait <= 0.0:
				_do(d, Does.SWIM, _rng.randf_range(0.6, 3.5))
		_:
			_paddle(d, passed)
	d.head = move_toward(d.head, 1.0 if d.does == Does.DIP else 0.0, passed * 3.2)
	d.tip = move_toward(d.tip, 1.0 if d.does == Does.TIP else 0.0, passed * 2.6)
	return true


func _do(d: Duck, what: Does, wait: float) -> void:
	d.does = what
	d.wait = wait
	d.since = 0.0


func _paddle(d: Duck, passed: float) -> void:
	var left := d.goal - d.at
	if left.length() > 0.08:
		var to := d.at + left.normalized() * minf(SWIM * passed * (1.25 if d.model == 0 else 1.0), left.length())
		if passed > 0.0 and (not swims(to) or _close(to, 0.5, d) and not _close(d.at, 0.5, d)):
			d.goal = d.at  # somebody is in the way, or a ship comes
		else:
			d.at = to
			d.yaw = lerp_angle(d.yaw, atan2(left.x, left.y), minf(passed * 3.0, 1.0))
		if not d.trail.is_empty() and d.trail[0].distance_to(d.at) > 0.07:
			d.trail.push_front(d.at)
			d.trail.resize(TRAIL)
		return
	d.wait -= passed
	if d.wait > 0.0:
		return
	if PortLifeView.night_of(_sim) > 0.6:
		d.wait = _rng.randf_range(6.0, 20.0)  # asleep
		return
	var luck := _rng.randf()
	if luck < 0.22:
		_do(d, Does.DIP, _rng.randf_range(1.2, 2.8))
	elif luck < 0.34:
		_do(d, Does.TIP, _rng.randf_range(2.0, 4.0))
	elif luck < 0.4:
		_do(d, Does.FLAP, 1.3)
	else:
		if luck > 0.9:
			_hear(&"quack", d)
		d.wait = _rng.randf_range(0.5, 4.5)
		_wander(d)


## Somewhere else, not too far from the others of the family.
func _wander(d: Duck) -> void:
	var mate := d
	for other: Duck in ducks:
		if other.family == d.family and other != d:
			mate = other
			break
	for i: int in 9:
		var p := d.at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.0, 7.0)
		if p.distance_to(mate.at) < 6.0 + i and _clear_way(d.at, p) and not _close(p, 0.7, d):
			d.goal = p
			return


func _leave(d: Duck) -> void:
	_do(d, Does.GO, 0.0)
	d.little.clear()
	_hear(&"quack", d)


## The n-th duckling swims where its mother swam.
func _follow(mother: Duck, n: int, passed: float) -> void:
	var d := mother.little[n]
	var far := ROW * (n + 1) + 0.12
	var goal := mother.at
	var before := mother.at
	for p: Vector2 in mother.trail:
		var step_ := before.distance_to(p)
		if step_ >= far:
			goal = before.lerp(p, far / maxf(step_, 0.001))
			break
		far -= step_
		goal = p
		before = p
	# before there is a trail they crowd around her
	if mother.trail[-1].distance_to(mother.at) < ROW * 3.0 and goal.distance_to(mother.at) < ROW * (n + 1) * 0.8:
		var around := mother.at + Vector2.from_angle(n * TAU / mother.little.size() + 0.4) * 0.5
		if swims(around):
			goal = around
	var way := goal - d.at
	# one is always late
	var pace := SWIM * (1.9 if way.length() > ROW else 1.1) * (0.8 if n == mother.little.size() - 1 and sin(_seconds * 0.5) > 0.2 else 1.0)
	if way.length() > 0.03:
		d.at += way.normalized() * minf(pace * passed, way.length())
		if passed > 0.0 and not swims(d.at):
			d.at = mother.at  # not through a corner of the bank: under her wing
		d.yaw = lerp_angle(d.yaw, atan2(way.x, way.y), minf(passed * 5.0, 1.0))
	d.head = move_toward(d.head, 1.0 if sin(_seconds * 0.7 + n * 1.9) > 0.86 else 0.0, passed * 4.0)


func _hear(what: StringName, d: Duck) -> void:
	if ears:
		ears.play(what, Vector3(d.at.x, _sim.region.water_level_m(), d.at.y))


func _draw(d: Duck) -> void:
	var n := _counts[d.model]
	var mm := _meshes[d.model]
	if n >= mm.instance_count:
		return
	var gait := 0.0
	var up := d.y
	var flies := d.does in [Does.FLY, Does.GO]
	if flies:
		gait = 5.0 + fposmod(_seconds * 4.2 + n * 0.37, 1.0) * 0.999
	elif d.does == Does.FLAP:
		gait = 5.0 + fposmod(_seconds * 4.6, 1.0) * 0.999
	var basis_ := Basis(Vector3.UP, d.yaw)
	if d.does == Does.FLAP:
		# rises out of the water, breast first
		basis_ = basis_ * Basis(Vector3.RIGHT, -0.55)
		up += 0.1
	if d.tip > 0.0:
		# head down, tail up, and the feet go on
		var s := smoothstep(0.0, 1.0, d.tip)
		basis_ = basis_ * Basis(Vector3.RIGHT, 1.45 * s + 0.06 * sin(_seconds * 7.0) * s)
		up += 0.13 * s
		gait = 1.0 + fposmod(_seconds * 2.6, 1.0) * 0.999
	var sleeps := not flies and d.tip <= 0.0 and PortLifeView.night_of(_sim) > 0.6
	var bob := 0.015 * sin(_seconds * 1.7 + d.at.x * 3.0)
	var y := _sim.region.water_level_m() - 0.1 + up + (0.0 if flies else -SINKS[d.model] * d.size + 0.1 + Waves.height(d.at.x, d.at.y) + bob)
	mm.set_instance_transform(n, Transform3D(basis_.scaled(Vector3.ONE * d.size), Vector3(d.at.x, y, d.at.y)))
	mm.set_instance_custom_data(n, Color(gait, 0.45 if sleeps else d.head, 0.0, 0.0))
	_counts[d.model] = n + 1
	shown += 1
