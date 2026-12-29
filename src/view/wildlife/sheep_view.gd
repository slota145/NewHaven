class_name SheepView
extends Node3D
## The sheep of the pastures as one sees them: who lives there says the simulation (FarmHerd), where they stand only this view
## knows. The first ones walk down the gangway behind the settlers and follow the shepherd home. On the pasture the herd
## drifts about grazing, lambs keep to their mothers and jump for joy, one after another lies down to be shorn and shakes
## itself afterwards, in winter they crowd around the rack, and at night they sleep in the shed. Drawn near the camera only.

const REACH := 90.0
const MAX_DISTANCE := 110.0
const WALK := 0.55
const RUN := 1.9
const STRIDE := 0.95
const LAMB_STRIDE := 0.55
## Between two sheep behind the shepherd (m).
const GAP := 1.15
## How far from the middle of the herd they graze.
const SPREAD := 4.2
const TO_BED := 19 * 60 + 15
const RISE := 6 * 60 + 5
## The wool is long again after so much of the time it needs.
const WOOLLY := 0.3
const MODELS: Array[AnimalMeshes.Model] = [AnimalMeshes.Model.SHEEP, AnimalMeshes.Model.SHEEP_SHORN, AnimalMeshes.Model.RAM,
	AnimalMeshes.Model.RAM_SHORN, AnimalMeshes.Model.LAMB]
const LAMB := 4

enum Does { STAND, GRAZE, REST, EAT, WALLOW, DRINK }

var rig: CameraRig
var citizens: CitizensView
var buildings: BuildingsView
var ships: ShipView
var ears: SoundView
var shown := 0
## Metres between two behind the shepherd; how near two may stand (squared); up to which throw of the dice one lies down.
var gap := GAP
var space := 0.9
var lazy := 0.58
var _sim: Simulation
var _clock: SimClock
var _meshes: Array[MultiMesh] = []
var _counts := PackedInt32Array()
var _all: Dictionary[Vector2i, Beast] = {}
## Where each herd grazes now, and for how long.
var _middles: Dictionary[int, Vector3] = {}
var _people: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
var _seconds := 0.0
## Until the shears are heard again.
var _snip := 0.0


class Beast:
	extends RefCounted
	var at := Vector2.ZERO
	var y := 0.0
	var yaw := 0.0
	var phase := 0.0
	var head := 0.0
	var lie := 0.0
	## Seconds of jumping (lambs) and of shaking that are left.
	var hop := 0.0
	var shake := 0.0
	var way: Array[Vector2] = []
	var speed := WALK
	var moves := false
	var does := Does.STAND
	var wait := 0.0
	var then := Does.STAND
	var in_bed := false
	## Outside the pasture: on the ship, waiting, or behind the shepherd.
	var away := false
	var shorn_seen := -1000
	## Pigs: how dirty (0..1), and how far it has rolled onto its back.
	var mud := 0.0
	var roll := 0.0
	var seen := 0


func setup(sim: Simulation, clock: SimClock) -> void:
	_sim = sim
	_clock = clock
	_rng.seed = 31
	for model: AnimalMeshes.Model in _models():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = AnimalMeshes.mesh(model)
		mm.instance_count = 96
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = AnimalMeshes.material(model)
		node.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(sim.region.size + 10, 90, sim.region.size + 10))
		node.visible = false
		add_child(node)
		_meshes.append(mm)
	_counts.resize(_meshes.size())


## Models in the order of _draw.
func _models() -> Array[AnimalMeshes.Model]:
	return MODELS


## Whether this view shows the herd that lives there.
func _mine(node: PastureNode) -> bool:
	return not node is PigPenNode and not node is CowPastureNode


## One that is not on the pasture now, and those who are somewhere else.
func _elsewhere(_b: Building, _s: FarmHerd.Sheep) -> bool:
	return false


func _others(_time: float, _passed: float, _around: Vector2) -> void:
	pass


func _voice(lamb: bool) -> StringName:
	return &"lamb" if lamb else &"sheep"


func _process(delta: float) -> void:
	if _sim == null:
		return
	var time := _sim.tick + _clock.alpha() if _clock else float(_sim.tick)
	var pace: float = (0.0 if _clock.paused else _clock.speed()) if _clock else 1.0
	step(minf(delta, 0.1), time, pace, Vector2(rig.target.x, rig.target.z) if rig else Vector2.ONE * _sim.region.size * 0.5, rig.distance if rig else 40.0)


## One frame, as WildlifeView.step.
func step(delta: float, time: float, pace: float, around: Vector2, distance: float) -> void:
	_counts.fill(0)
	shown = 0
	var passed := delta * pace
	_seconds += passed
	if distance < MAX_DISTANCE and buildings:
		if citizens:
			_people = citizens.places()
		for id: int in _sim.buildings.buildings:
			var b: Building = _sim.buildings.buildings[id]
			if b.herd == null or b.herd.sheep.is_empty() or not b.done:
				continue
			var node := buildings.field(id) as PastureNode
			if node == null or not _mine(node):
				continue
			if b.herd.coming != FarmHerd.Coming.HOME:
				_on_the_way(b, node, time, passed)
			elif b.middle().distance_to(around) < REACH:
				_graze(b, node, time, passed)
		_others(time, passed, around)
	if Engine.get_process_frames() % 60 == 0:
		for key: Vector2i in _all.keys():
			if Engine.get_process_frames() - _all[key].seen > 60:
				_all.erase(key)
	for i: int in _meshes.size():
		_meshes[i].visible_instance_count = _counts[i]
		(get_child(i) as MultiMeshInstance3D).visible = _counts[i] > 0


## Where the sheep of a pasture are that can be seen.
func places(building_id: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for key: Vector2i in _all:
		if key.x == building_id:
			out.append(Vector3(_all[key].at.x, _all[key].y, _all[key].at.y))
	return out


func _beast(b: Building, s: FarmHerd.Sheep) -> Beast:
	var key := Vector2i(b.id, s.id)
	var one: Beast = _all.get(key)
	if one == null:
		one = Beast.new()
		one.yaw = _rng.randf() * TAU
		one.phase = _rng.randf() * 10.0
		one.wait = _rng.randf_range(0.0, 5.0)
		one.at = Vector2.INF
		_all[key] = one
	one.seen = Engine.get_process_frames()
	return one


# --- the way home -------------------------------------------------------------------------------------------

func _on_the_way(b: Building, node: PastureNode, time: float, passed: float) -> void:
	var h := b.herd
	var leader: Citizen = null
	if h.coming == FarmHerd.Coming.LED:
		for c: Citizen in _sim.workforce.workers_of(b.id):
			if c.basket and c.basket_good == Shepherding.LEADS:
				leader = c
	var ahead := Vector2.INF
	if leader and citizens:
		var p := citizens.position_of(leader, time)
		ahead = Vector2(p.x, p.z)
		if ahead.distance_to(node.outside) < 2.5:
			node.gate_wanted = true
	var middle := Walk.centre(h.cell, _sim.region.size) if h.cell >= 0 else node.outside
	for i: int in h.sheep.size():
		var s := h.sheep[i]
		var one := _beast(b, s)
		one.moves = false
		one.away = true
		one.lie = 0.0
		if h.coming == FarmHerd.Coming.LANDING:
			var left := h.land_tick + (i + 1) * HarbourSystem.PERSON_TICKS - time
			if left > 0.0 and ships:
				var p := ships.boarding(left)
				one.at = Vector2(p.x, p.z)
				one.y = p.y - 0.05
				one.yaw = lerp_angle(one.yaw, p.w, minf(passed * 8.0, 1.0)) if passed > 0.0 else p.w
				one.moves = left <= ShipView.PLANK_WALK and passed > 0.0
				one.phase += passed * 1.1 if one.moves else 0.0
				_draw(b, h, s, one, i, time)
				continue
		if ahead != Vector2.INF:
			if one.at == Vector2.INF:
				one.at = ahead - Vector2.from_angle(i) * gap * (i + 1)
			_follow(one, ahead, passed)
			ahead = one.at
		else:
			var goal := middle + Vector2.from_angle(i * TAU / h.sheep.size() + 0.4) * 0.95
			if one.at == Vector2.INF or one.at.distance_to(goal) > 12.0:
				one.at = goal
			if one.at.distance_to(goal) > 0.15:
				_towards(one, goal, WALK * 1.6, passed)
			else:
				one.head = move_toward(one.head, 0.0 if _sim.roads.has_deck(h.cell) else 0.8, passed)
		one.y = _smooth(one.y, _ground(one.at), passed)
		_draw(b, h, s, one, i, time)


func _follow(one: Beast, ahead: Vector2, passed: float) -> void:
	var way := ahead - one.at
	var far := way.length()
	if far > 14.0:
		one.at = ahead - way / far * gap
		return
	if far > gap:
		_towards(one, ahead, clampf((far - gap) * 3.0, 0.4, 5.0), passed, far - gap)
	one.head = move_toward(one.head, 0.0, passed * 2.0)


func _towards(one: Beast, goal: Vector2, speed: float, passed: float, most := INF) -> void:
	var way := goal - one.at
	var step_ := minf(speed * passed, minf(way.length(), most))
	if step_ <= 0.0:
		return
	one.at += way.normalized() * step_
	one.phase += step_
	one.moves = true
	one.yaw = lerp_angle(one.yaw, atan2(way.x, way.y), minf(passed * 5.0, 1.0))


static func _smooth(from: float, to: float, passed: float) -> float:
	return lerpf(from, to, minf(passed * 8.0, 1.0)) if passed > 0.0 and absf(from - to) < 2.0 else to


# --- on the pasture -----------------------------------------------------------------------------------------

func _graze(b: Building, node: PastureNode, time: float, passed: float) -> void:
	var h := b.herd
	var minute := fposmod(time, GameCalendar.MINUTES_PER_DAY)
	_drift(b, node, passed)
	for p: Vector3 in _people:
		if Vector2(p.x, p.z).distance_squared_to(node.inside.lerp(node.outside, 0.5)) < 2.2:
			node.gate_wanted = true
	for i: int in h.sheep.size():
		var s := h.sheep[i]
		if _elsewhere(b, s):
			continue
		var one := _beast(b, s)
		var lamb := not h.grown(s, _sim.tick)
		var bed := minute >= TO_BED + i * 2 or minute < RISE + i * 3
		if one.at == Vector2.INF:
			_new(b, node, s, one, i, bed)
		if one.away:
			# through the gate
			one.away = false
			if not node.owns(one.at):
				one.way = [node.outside, node.inside]
				one.speed = 1.3
				if one.at.distance_to(node.outside) > 9.0:
					one.at = node.outside
		if not node.owns(one.at):
			node.gate_wanted = true
		one.moves = false
		if passed > 0.0:
			if h.chore in [FarmHerd.Chore.SHEAR, FarmHerd.Chore.SCRATCH, FarmHerd.Chore.MILK, FarmHerd.Chore.TUG, FarmHerd.Chore.BRUSH, FarmHerd.Chore.HOOF, FarmHerd.Chore.LUNGE] and h.target == s.id:
				_shorn(node, h, one, time, passed)
			elif bed:
				_to_bed(b, node, one, i)
			else:
				_live(b, node, h, s, one, lamb, passed)
			_move(node, one, passed)
		_draw(b, h, s, one, i, time)
	if passed > 0.0:
		_apart(b, node, passed)


func _new(b: Building, node: PastureNode, s: FarmHerd.Sheep, one: Beast, i: int, bed: bool) -> void:
	var mother: Beast = _all.get(Vector2i(b.id, s.mother))
	if bed:
		one.at = _bed(node, i)
		one.in_bed = true
		one.lie = 1.0
		one.yaw = _bed_yaw(node, i)
	elif mother and mother.at != Vector2.INF:
		one.at = mother.at + Vector2.from_angle(_rng.randf() * TAU) * 0.5
	else:
		one.at = _near_middle(b, node)
	one.y = _level(node, one.at)


## The herd moves on slowly, all over the pasture; in winter it stays by the rack.
func _drift(b: Building, node: PastureNode, passed: float) -> void:
	var m: Vector3 = _middles.get(b.id, Vector3(0, 0, -1))
	m.z -= passed
	if m.z <= 0.0:
		var p := node.shearing
		for i: int in 8:
			var cell := node.open_cells[_rng.randi() % node.open_cells.size()]
			var c := Walk.centre(cell, _sim.region.size)
			if node.free_at(c) and (_sim.calendar.season(_sim.tick) != 3 or c.distance_to(node.shearing) < 5.0):
				p = c
				break
		m = Vector3(p.x, p.y, _rng.randf_range(22.0, 45.0))
	_middles[b.id] = m


func _near_middle(b: Building, node: PastureNode) -> Vector2:
	var m := _middles[b.id]
	for i: int in 10:
		var p := Vector2(m.x, m.y) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.5, SPREAD + i * 0.3)
		if _room(node, p):
			return p
	return node.shearing


func _live(b: Building, node: PastureNode, h: FarmHerd, s: FarmHerd.Sheep, one: Beast, lamb: bool, passed: float) -> void:
	if one.in_bed:
		one.in_bed = false
		one.does = Does.STAND
		one.wait = 1.0
	if h.shorn == s.id and h.shorn_tick != one.shorn_seen:
		if one.shorn_seen > -1000 or _sim.tick < h.shorn_tick + 6:
			one.shake = 2.4
			one.does = Does.STAND
			one.wait = 2.6
		one.shorn_seen = h.shorn_tick
	one.wait -= passed
	# hay in the rack
	var r := Vector2(node.rack.origin.x, node.rack.origin.z)
	if _sim.calendar.season(_sim.tick) == 3 and h.fed_until > 0 and _sim.tick < h.fed_until - 22 * 60 + 90:
		if one.does == Does.EAT and one.way.is_empty():
			return
		if one.then != Does.EAT or one.way.is_empty():
			var at := r + Vector2.from_angle(s.id * 2.4) * (1.15 if not lamb else 0.9)
			if _room(node, at) and _go(node, one, at, WALK * 1.5, Does.EAT):
				return
	if not one.way.is_empty():
		return
	if lamb:
		var mother: Beast = _all.get(Vector2i(b.id, s.mother))
		if mother and mother.at != Vector2.INF and one.at.distance_to(mother.at) > 2.4:
			var at := mother.at + Vector2.from_angle(_rng.randf() * TAU) * 0.8
			if _room(node, at) and _go(node, one, at, RUN, Does.STAND):
				one.hop = 0.9 if _rng.randf() < 0.5 else 0.0
				return
	if one.wait > 0.0:
		return
	one.wait = _rng.randf_range(4.0, 13.0)
	var dice := _rng.randf()
	if lamb and dice < 0.3:
		# round in a circle, for no reason at all
		var at := one.at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.2, 2.5)
		if _room(node, at) and _clear(node, one.at, at):
			one.way = [at]
			one.speed = RUN * 1.2
			one.then = Does.STAND
			one.hop = 1.6
			return
	if dice < 0.5:
		one.does = Does.GRAZE
	elif dice < lazy and _sim.calendar.season(_sim.tick) != 3:
		one.does = Does.REST
		one.wait += 12.0
	elif dice < lazy + 0.08:
		one.does = Does.STAND
		one.wait *= 0.5
	else:
		_go(node, one, _near_middle(b, node), WALK * _rng.randf_range(0.8, 1.15), Does.GRAZE)
	if _rng.randf() < 0.1:
		_call(_voice(lamb), one)


func _shorn(node: PastureNode, h: FarmHerd, one: Beast, time: float, passed: float) -> void:
	var spot := node.shearing + Vector2(0, 0.42)
	one.in_bed = false
	if one.at.distance_to(spot) > 0.2:
		if one.way.is_empty() or one.way[-1] != spot:
			if not _go(node, one, spot, 1.5, Does.STAND):
				one.at = spot
		return
	one.way.clear()
	one.yaw = lerp_angle(one.yaw, PI * 0.5, 0.2)
	_snip -= passed
	if _snip <= 0.0:
		_snip = 1.6
		_call(&"shears", one)
	one.does = Does.REST if (time - h.chore_from) / maxf(h.chore_until - h.chore_from, 1.0) < 0.62 else Does.STAND


func _to_bed(_b: Building, node: PastureNode, one: Beast, i: int) -> void:
	if one.in_bed:
		if one.way.is_empty():
			one.does = Does.REST
			one.yaw = lerp_angle(one.yaw, _bed_yaw(node, i), 0.1)
		return
	one.in_bed = true
	if not _go(node, one, _bed(node, i), WALK * 1.5, Does.REST):
		one.way = [_bed(node, i)]
		one.does = Does.STAND
		one.then = Does.REST
		one.speed = WALK


## Side by side under the roof, looking out over the nook; when it is full, before it.
func _bed(node: PastureNode, i: int) -> Vector2:
	if node.has_shed and i < 10:
		var p := Vector3(-2.0 + i * 0.72, 0, -1.45) if i < 6 else Vector3(-1.45, 0, 0.0 + (i - 6) * 0.68)
		var at := node.shed * p
		return Vector2(at.x, at.z)
	var n := i - (10 if node.has_shed else 0)
	for cell: int in node.open_cells:
		var c := Walk.centre(cell, _sim.region.size)
		if _room(node, c) and (not node.has_shed or not _roofed(node, c)):
			if n == 0:
				return c
			n -= 1
	return node.shearing


func _bed_yaw(node: PastureNode, i: int) -> float:
	var base := atan2(node.shed.basis.z.x, node.shed.basis.z.z)
	return base + (PI * 0.5 if i >= 6 and i < 10 else 0.0) + 0.12 * (i % 3 - 1)


## The bed of a grown one (x: which), or the place of a little one beside its mother (y: 1, 2...).
func own_bed(node: PastureNode, i: int) -> Vector2i:
	var h := node.herd()
	var one := h.sheep[i]
	var bed := 0
	var place := 0
	var mother := 0 if h.grown(one, _sim.tick) else one.mother
	for s: FarmHerd.Sheep in h.sheep:
		if s.id == (mother if mother else one.id) and h.grown(s, _sim.tick):
			break
		bed += 1 if h.grown(s, _sim.tick) else 0
	if not h.grown(one, _sim.tick):
		for s: FarmHerd.Sheep in h.sheep:
			place += 1 if s.mother == one.mother and not h.grown(s, _sim.tick) else 0
			if s == one:
				break
	return Vector2i(bed, place)


# --- ways ---------------------------------------------------------------------------------------------------

func _roofed(node: PastureNode, p: Vector2) -> bool:
	var at := node.shed.affine_inverse() * Vector3(p.x, node.shed.origin.y, p.y)
	return absf(at.x) < node.half and absf(at.z) < node.half and (at.x < node.nook_from or at.z < node.nook_from)


func _room(node: PastureNode, p: Vector2) -> bool:
	return node.free_at(p) and node.free_at(p + Vector2(0.45, 0)) and node.free_at(p - Vector2(0.45, 0)) \
		and node.free_at(p + Vector2(0, 0.45)) and node.free_at(p - Vector2(0, 0.45))


## Straight from one place to the other without the fence, things that stand there, walls of the shed or high steps.
func _clear(node: PastureNode, from: Vector2, to: Vector2) -> bool:
	var n := ceili(from.distance_to(to) / 0.25)
	var last := _level(node, from)
	var under := node.has_shed and _roofed(node, from)
	for i: int in range(1, n + 1):
		var p := from.lerp(to, float(i) / n)
		if not node.free_at(p):
			return false
		var y := _level(node, p)
		if absf(y - last) > 0.6:
			return false
		last = y
		if node.has_shed:
			var now := _roofed(node, p)
			if now != under:
				# in and out on the side of the nook only
				var at := node.shed.affine_inverse() * Vector3(p.x, node.shed.origin.y, p.y)
				var rim := node.half - 0.3
				if at.x < -rim or at.z < -rim or at.x > rim and at.z < node.nook_from or at.z > rim and at.x < node.nook_from:
					return false
			under = now
	return true


## Finds a way over the pasture. False = there is none.
func _go(node: PastureNode, one: Beast, goal: Vector2, speed: float, then: Does) -> bool:
	one.way.clear()
	if _clear(node, one.at, goal):
		one.way = [goal]
	else:
		var size := _sim.region.size
		var start := _sim.region.index(floori(one.at.x), floori(one.at.y))
		var end := _sim.region.index(floori(goal.x), floori(goal.y))
		var from: Dictionary[int, int] = {start: start}
		var line := PackedInt32Array([start])
		var i := 0
		while i < line.size() and not from.has(end):
			var cell := line[i]
			i += 1
			for next: int in [cell - size, cell + size, cell - 1, cell + 1]:
				if not from.has(next) and _clear(node, Walk.centre(cell, size), Walk.centre(next, size)):
					from[next] = cell
					line.append(next)
		if not from.has(end):
			return false
		var points: Array[Vector2] = [goal]
		var cell := end
		while cell != start:
			cell = from[cell]
			if cell != start:
				points.push_front(Walk.centre(cell, size))
		# straight on wherever one can
		var at := one.at
		while not points.is_empty():
			var k := points.size() - 1
			while k > 0 and not _clear(node, at, points[k]):
				k -= 1
			at = points[k]
			one.way.append(at)
			points = points.slice(k + 1)
	one.speed = speed
	one.then = then
	one.does = Does.STAND
	return true


## Sheep that stand do not stand in each other.
func _apart(b: Building, node: PastureNode, passed: float) -> void:
	for s: FarmHerd.Sheep in b.herd.sheep:
		var one: Beast = _all.get(Vector2i(b.id, s.id))
		if one == null or not one.way.is_empty() or one.in_bed or one.does == Does.WALLOW or b.herd.target == s.id:
			continue
		for other_s: FarmHerd.Sheep in b.herd.sheep:
			var other: Beast = _all.get(Vector2i(b.id, other_s.id))
			if other == null or other == one:
				continue
			var d := one.at - other.at
			if d.length_squared() > space:
				continue
			var way := d.normalized() if d.length_squared() > 0.0001 else Vector2.from_angle(s.id * 2.4)
			var next := one.at + way * minf(0.6 * passed, 0.06)
			if _room(node, next) and _clear(node, one.at, next):
				one.at = next


# --- every frame --------------------------------------------------------------------------------------------

func _move(node: PastureNode, one: Beast, passed: float) -> void:
	one.hop = maxf(one.hop - passed, 0.0)
	one.shake = maxf(one.shake - passed, 0.0)
	if not one.way.is_empty() and one.lie < 0.35:
		_towards(one, one.way[0], one.speed, passed)
		if one.at.distance_to(one.way[0]) < 0.08:
			one.way.pop_front()
			if one.way.is_empty():
				one.does = one.then
				one.wait = maxf(one.wait, _rng.randf_range(3.0, 9.0))
	var down := 0.0
	if one.way.is_empty():
		if one.does == Does.GRAZE:
			down = 1.0 if fmod(_seconds + one.phase, 11.0) < 9.0 else 0.1
		elif one.does == Does.EAT:
			down = 0.32
			var r := Vector2(node.rack.origin.x, node.rack.origin.z) - one.at
			one.yaw = lerp_angle(one.yaw, atan2(r.x, r.y), minf(passed * 3.0, 1.0))
	one.head = move_toward(one.head, down, passed * 1.8)
	one.lie = move_toward(one.lie, 1.0 if one.does == Does.REST and one.way.is_empty() else 0.0, passed * 1.4)
	one.y = _smooth(one.y, _level(node, one.at) + (0.05 if node.has_shed and _roofed(node, one.at) else 0.0), passed)


func _ground(p: Vector2) -> float:
	return citizens.ground_at(p) if citizens else _sim.region.surface_m(floori(p.x), floori(p.y))


## The ground of the pasture, or the floor of what stands there.
func _level(_node: PastureNode, p: Vector2) -> float:
	return _ground(p)


func _call(what: StringName, one: Beast) -> void:
	if ears and SoundBook.SOUNDS.has(what):
		ears.play(what, Vector3(one.at.x, one.y + 0.8, one.at.y))


func _draw(_b: Building, h: FarmHerd, s: FarmHerd.Sheep, one: Beast, i: int, time: float) -> void:
	var size := Vector3.ONE
	var model := 2 if s.ram else 0
	if not h.grown(s, _sim.tick):
		var age := clampf((time - s.born) / h.grow, 0.0, 1.0)
		if age < 0.6:
			model = LAMB
			size *= lerpf(0.85, 1.3, age / 0.6)
		else:
			model = 1
			size *= lerpf(0.72, 0.95, (age - 0.6) / 0.4)
	else:
		var wool := float(s.wool) / Shepherding.FLEECE
		if h.chore == FarmHerd.Chore.SHEAR and h.target == s.id and time - h.chore_from > (h.chore_until - h.chore_from) * 0.6:
			wool = 0.0
		if wool < WOOLLY:
			model += 1
		else:
			var k := lerpf(0.8, 1.0, (wool - WOOLLY) / (1.0 - WOOLLY))
			size = Vector3(k, lerpf(0.95, 1.0, wool), lerpf(0.95, 1.0, wool))
		size *= 1.07 if s.ram else 0.96 + 0.02 * (s.id % 4)
	var gait := 0.0
	var stride := (LAMB_STRIDE if model == LAMB else STRIDE) * size.z
	if one.hop > 0.0:
		gait = 3.0 + fposmod(one.phase / stride / 1.6 + i * 0.3 + (0.0 if one.moves else _seconds * 1.6), 1.0) * 0.999
	elif one.moves:
		gait = 1.0 + fposmod(one.phase / stride, 1.0) * 0.999
	var basis_ := Basis(Vector3.UP, one.yaw)
	if one.shake > 0.0:
		basis_ = basis_ * Basis(Vector3.BACK, 0.2 * sin(_seconds * 34.0) * minf(one.shake, 1.0))
	var n := _counts[model]
	if n >= _meshes[model].instance_count or one.at == Vector2.INF:
		return
	_meshes[model].set_instance_transform(n, Transform3D(basis_.scaled_local(size), Vector3(one.at.x, one.y, one.at.y)))
	_meshes[model].set_instance_custom_data(n, Color(gait, one.head, one.lie, 0.0))
	_counts[model] = n + 1
	shown += 1
