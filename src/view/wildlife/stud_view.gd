class_name StudView
extends CowsView
## The horses of a stud as one sees them, as CowsView does it for the cows: they graze, drink in the yard, doze standing with
## a low head, roll in the grass with all four feet in the air and now and then gallop across the pasture for no reason, a
## few others with them. A foal on the long rope goes round the groom. At night they look out over the doors of the stable.

const HORSES: Array[AnimalMeshes.Model] = [AnimalMeshes.Model.HORSE_BROWN, AnimalMeshes.Model.HORSE_DARK, AnimalMeshes.Model.HORSE_LIGHT, AnimalMeshes.Model.HORSE_GREY,
	AnimalMeshes.Model.FOAL_BROWN, AnimalMeshes.Model.FOAL_DARK, AnimalMeshes.Model.FOAL_LIGHT, AnimalMeshes.Model.FOAL_GREY]
const FOAL := 4
const HORSE_STRIDE := 1.7
const FOAL_STRIDE := 1.0
const TROT := 2.6
const GALLOP := 4.6
## Of the stable: one behind each door, one in the corner.
const STALLS: Array[Vector3] = [Vector3(0.5, 0, 0), Vector3(2.5, 0, 0), Vector3(0.5, 1, 0), Vector3(2.5, 1, 0), Vector3(-2.35, 2, 0)]
const IN_STALL := -1.98
## Height of the middle of a body: standing, and on the back.
const MIDDLE := 1.1
const BACK := 0.4


func setup(sim: Simulation, clock: SimClock) -> void:
	super(sim, clock)
	_rng.seed = 83
	gap = 2.7
	space = 4.0


func _models() -> Array[AnimalMeshes.Model]:
	return HORSES


func _mine(node: PastureNode) -> bool:
	return node is StudNode


func _voice(_lamb: bool) -> StringName:
	return &""


## They stand higher in the yard than the ground is.
func _level(node: PastureNode, p: Vector2) -> float:
	return node.shed.origin.y + 0.03 if (node as StudNode)._in_yard(p) else _ground(p)


func _live(b: Building, node: PastureNode, h: FarmHerd, s: FarmHerd.Sheep, one: Beast, lamb: bool, passed: float) -> void:
	if one.in_bed:
		super(b, node, h, s, one, lamb, passed)
		return
	# they eat at the rack from further away than a sheep
	if _sim.calendar.season(_sim.tick) == 3 and h.fed_until > 0 and _sim.tick < h.fed_until - 22 * 60 + 90:
		one.wait -= passed
		if one.does == Does.EAT and one.way.is_empty():
			return
		if one.then != Does.EAT or one.way.is_empty():
			var r := Vector2(node.rack.origin.x, node.rack.origin.z)
			for i: int in 3:
				var at := r + Vector2.from_angle(s.id * 1.26 + i * 0.7) * (1.75 if not lamb else 1.25)
				if _room(node, at) and _go(node, one, at, WALK * 2.0, Does.EAT):
					return
		if not one.way.is_empty():
			return
	if one.way.is_empty() and one.wait - passed <= 0.0 and one.does != Does.EAT:
		if _wish(b, node, h, one, lamb):
			return
	super(b, node, h, s, one, lamb, passed)


## What horses do and sheep do not. False = nothing of it now.
func _wish(b: Building, node: PastureNode, h: FarmHerd, one: Beast, lamb: bool) -> bool:
	var dice := _rng.randf()
	if dice < 0.07 or lamb and dice < 0.2:
		# off they go, as many as feel like it
		var goal := _near_middle(b, node)
		for i: int in 6:
			var p := Walk.centre(node.open_cells[_rng.randi() % node.open_cells.size()], _sim.region.size)
			if _room(node, p) and p.distance_to(one.at) > goal.distance_to(one.at) and not _roofed(node, p):
				goal = p
		if goal.distance_to(one.at) < 4.0 or not _go(node, one, goal, GALLOP, Does.STAND):
			return false
		one.wait = 3.0
		for s: FarmHerd.Sheep in h.sheep:
			var other: Beast = _all.get(Vector2i(b.id, s.id))
			if other and other != one and other.way.is_empty() and other.at != Vector2.INF and h.target != s.id and other.lie < 0.1 and other.roll < 0.05 and _rng.randf() < 0.5:
				var beside := goal + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(2.0, 3.0)
				if _room(node, beside):
					_go(node, other, beside, GALLOP * _rng.randf_range(0.85, 1.0), Does.STAND)
		return true
	if dice < 0.28 and _sim.calendar.season(_sim.tick) != 3:
		# a place in the grass for itself, and down
		for i: int in 12:
			var p := one.at if i == 0 else Walk.centre(node.open_cells[_rng.randi() % node.open_cells.size()], _sim.region.size)
			if not _room(node, p) or (node as StudNode)._in_yard(p) or not _alone_there(b, one, p):
				continue
			if i and not _go(node, one, p, WALK * 2.2, Does.WALLOW):
				continue
			one.does = Does.STAND if i else Does.WALLOW
			one.wait = _rng.randf_range(9.0, 14.0)
			return true
	if dice < 0.4 and node.has_shed:
		var pen := node as StudNode
		var at := pen._yard(_rng.randf_range(1.6, 3.2), 1.75)
		if _alone_there(b, one, at) and _go(node, one, at, WALK * 1.8, Does.DRINK):
			return true
	if dice < 0.52 and (node as StudNode).post.x != INF:
		var p := (node as StudNode).post
		var at := Vector2(p.x, p.z) + Vector2.from_angle(_rng.randf() * TAU) * 0.62
		if _alone_there(b, one, at) and node.free_at(at) and _go(node, one, at + (at - Vector2(p.x, p.z)) * 0.3, WALK * 1.8, Does.STAND):
			return true
	return false


func _alone_there(b: Building, one: Beast, at: Vector2) -> bool:
	for s: FarmHerd.Sheep in b.herd.sheep:
		var other: Beast = _all.get(Vector2i(b.id, s.id))
		if other == null or other == one:
			continue
		if other.at.distance_to(at) < 2.4 or not other.way.is_empty() and other.way[-1].distance_to(at) < 2.0:
			return false
	return true


# --- with the groom -----------------------------------------------------------------------------------------

func _shorn(node: PastureNode, h: FarmHerd, one: Beast, time: float, passed: float) -> void:
	var on := node as StudNode
	var u := (time - h.chore_from) / maxf(h.chore_until - h.chore_from, 1.0)
	match h.chore:
		FarmHerd.Chore.BRUSH, FarmHerd.Chore.HOOF:
			one.in_bed = false
			if on.cow.x == INF:
				var side := _free_side(node, one)
				if side == 0.0 or one.lie > 0.1 or one.roll > 0.05:
					one.does = Does.STAND
					if one.way.is_empty() and one.lie < 0.1 and one.roll < 0.05 or not one.way.is_empty() and one.way[-1] != node.shearing:
						_go(node, one, node.shearing, 1.5, Does.STAND)
					return
				one.way.clear()
				on.flank = side
				on.cow = Vector3(one.at.x, one.at.y, one.yaw)
			one.does = Does.STAND
			on.lift = smoothstep(0.12, 0.2, u) * (1.0 - smoothstep(0.86, 0.94, u)) if h.chore == FarmHerd.Chore.HOOF else 0.0
		FarmHerd.Chore.LUNGE:
			_lunge(on, one, u, passed)
		_:
			super(node, h, one, time, passed)


## Round and round, first slowly; then it has learned something.
func _lunge(on: StudNode, one: Beast, u: float, passed: float) -> void:
	one.in_bed = false
	if on.cow.x == INF:
		var middle := _ring(on, one)
		var out := (one.at - middle).normalized() if one.at.distance_to(middle) > 0.1 else Vector2.RIGHT
		on.cow = Vector3(middle.x, middle.y, out.angle())
		on.round_at = middle + out * StudNode.LUNGE
		if not _go(on, one, on.round_at, TROT, Does.STAND):
			one.at = on.round_at
	var centre := Vector2(on.cow.x, on.cow.y)
	if absf(one.at.distance_to(centre) - StudNode.LUNGE) > 0.3:
		if one.way.is_empty():
			one.at = one.at.move_toward(centre + (one.at - centre).normalized() * StudNode.LUNGE, passed * 2.0)
		on.round_at = one.at
		return
	one.way.clear()
	one.does = Does.STAND
	var pace := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.93, 1.0, u)) * TROT
	var a := (one.at - centre).angle() + pace * passed / StudNode.LUNGE
	one.at = centre + Vector2.from_angle(a) * StudNode.LUNGE
	one.yaw = lerp_angle(one.yaw, atan2(-sin(a), cos(a)), minf(passed * 6.0, 1.0))
	one.moves = pace > 0.05 and passed > 0.0
	one.phase += pace * passed
	one.head = move_toward(one.head, 0.1, passed)
	on.round_at = one.at


## The middle of a round place where nothing is in the way, near the stable.
func _ring(on: StudNode, one: Beast) -> Vector2:
	var best := on.shearing
	var least := INF
	for cell: int in on.open_cells:
		var c := Walk.centre(cell, _sim.region.size)
		var far := c.distance_to(on.shearing) + 0.3 * c.distance_to(one.at)
		if far >= least or on._in_yard(c):
			continue
		var fits := true
		for i: int in 14:
			var p := c + Vector2.from_angle(i * TAU / 14.0) * StudNode.LUNGE
			if not _room(on, p) or on._in_yard(p) or absf(_ground(p) - _ground(c)) > 0.8:
				fits = false
				break
		if fits:
			least = far
			best = c
	return best


# --- the stable ---------------------------------------------------------------------------------------------

func _bed(node: PastureNode, i: int) -> Vector2:
	var at := own_bed(node, i)
	if node.has_shed and at.x < STALLS.size():
		var s := STALLS[at.x]
		var p := Vector2(s.x, IN_STALL)
		if at.y:
			# snug beside its mother, more of them behind her
			var hand := 1.0 if at.x % 2 else -1.0
			p += Vector2(0.6 * hand, -0.05) if at.y == 1 else Vector2(-0.3 * hand if at.y == 2 else 0.3 * hand, -1.1)
		if s.y == 1.0:
			p = Vector2(p.y, p.x)
		elif s.y == 2.0:
			p = Vector2(-2.5, -2.4) + Vector2(0.5, 0.1) * at.y
		return (node as StudNode)._yard(p.x, p.y)
	# as the cows do it, under the stars
	var n := at.x - (STALLS.size() if node.has_shed else 0)
	var taken: Array[Vector2] = []
	for cell: int in node.open_cells:
		var c := Walk.centre(cell, _sim.region.size)
		if not _room(node, c) or (node as StudNode)._in_yard(c) or c.distance_to(node.inside) < 2.5 or c.distance_to(Vector2(node.rack.origin.x, node.rack.origin.z)) < 2.6:
			continue
		if taken.any(func(p: Vector2) -> bool: return p.distance_to(c) < 2.4):
			continue
		if n == 0:
			return c + Vector2(0.95, 0.1 * at.y) * signf(at.y)
		taken.append(c)
		n -= 1
	return node.shearing


func _bed_yaw(node: PastureNode, i: int) -> float:
	var n := own_bed(node, i).x
	var base := atan2(node.shed.basis.z.x, node.shed.basis.z.z)
	if not node.has_shed or n >= STALLS.size():
		return base + 0.7 * (i % 3 - 1)
	return base + [0.0, PI * 0.5, PI * 0.25][roundi(STALLS[n].y)] + 0.08 * (i % 3 - 1)


func _to_wall(node: PastureNode, p: Vector2) -> float:
	if not node.has_shed:
		return INF
	var at := node.shed.affine_inverse() * Vector3(p.x, node.shed.origin.y, p.y)
	return StudModels.to_wall(Vector2(at.x, at.z))


## A foot lies on somebody's knees, or a head hangs over the door of the stable: nobody turns around for that.
func _move(node: PastureNode, one: Beast, passed: float) -> void:
	var way := one.way
	var rolls := one.roll > 0.12 and not way.is_empty()
	if rolls:
		one.way = []
	var yaw := one.yaw
	super(node, one, passed)
	if one.does == Does.DRINK and one.way.is_empty():
		one.yaw = lerp_angle(yaw, atan2(node.shed.basis.z.x, node.shed.basis.z.z), minf(passed * 3.0, 1.0))
		one.head = move_toward(one.head, 0.6, passed * 2.6)
	if rolls:
		one.way = way
	# asleep on its feet; only foals lie down for the night
	if one.in_bed and one.way.is_empty():
		one.lie = move_toward(one.lie, 0.0, passed * 1.4 * 2.0)
		one.head = move_toward(one.head, 0.26, passed * 2.6)
	var there := one.does == Does.WALLOW and one.way.is_empty()
	if there:
		one.lie = move_toward(one.lie, 1.0 if one.roll < 0.05 else 0.0, passed * 2.2)
	var over := there and one.lie > 0.8 or there and one.roll > 0.05 and one.wait > 2.5
	one.roll = move_toward(one.roll, 1.0 if over and one.wait > 2.5 else 0.0, passed * 0.9)
	if there and one.wait <= 0.4 and one.roll <= 0.0:
		one.does = Does.STAND
		one.shake = 1.6


func _draw(b: Building, h: FarmHerd, s: FarmHerd.Sheep, one: Beast, i: int, time: float) -> void:
	if one.at == Vector2.INF:
		return
	var coat := HorseKeeping.coat(HorseKeeping.look_of(b.id, s.id))
	var model := coat
	var size := 1.05 if s.ram else 0.96 + 0.015 * (s.id % 4)
	var foal := false
	if not h.grown(s, _sim.tick):
		var age := clampf((time - s.born) / h.grow, 0.0, 1.0)
		foal = age < 0.55
		if foal:
			model += FOAL
			size = lerpf(0.85, 1.2, age / 0.55)
		else:
			size = lerpf(0.72, 0.94, (age - 0.55) / 0.45)
	var n := _counts[model]
	if n >= _meshes[model].instance_count:
		return
	var stride := (FOAL_STRIDE if foal else HORSE_STRIDE) * size
	var gait := 0.0
	if one.hop > 0.0:
		gait = 3.0 + fposmod(one.phase / stride / 1.6 + i * 0.3 + (0.0 if one.moves else _seconds * 1.5), 1.0) * 0.999
	elif one.moves:
		var gallops := not one.way.is_empty() and one.speed > TROT + 0.6
		gait = (3.0 if gallops else 1.0) + fposmod(one.phase / (stride * (1.9 if gallops else 1.0)), 1.0) * 0.999
	var node := buildings.field(b.id) as StudNode if buildings else null
	if node and h.target == s.id and h.chore == FarmHerd.Chore.HOOF and node.lift > 0.0 and node.cow.x != INF:
		gait = (7.0 if node.flank > 0.0 else 9.0) + node.lift * 0.99
	var turn := Basis(Vector3.UP, one.yaw)
	var at := Vector3(one.at.x, one.y, one.at.y)
	if one.shake > 0.0:
		turn = turn * Basis(Vector3.BACK, 0.08 * sin(_seconds * 30.0) * minf(one.shake, 1.0))
	var u := (time - h.chore_from) / maxf(h.chore_until - h.chore_from, 1.0)
	if h.chore == FarmHerd.Chore.TUG and h.target == s.id and u > 0.08 and u < CowPastureNode.GIVES_UP:
		turn = turn * Basis(Vector3.RIGHT, -0.05 - 0.02 * sin(_seconds * 5.0))
	var place := Transform3D(turn.scaled_local(Vector3.ONE * size), at)
	if one.roll > 0.0:
		var k := smoothstep(0.0, 1.0, one.roll)
		var tall := 0.6 if foal else 1.0
		var middle := (MIDDLE - one.lie * 0.68) * tall
		var side := 1.0 if s.id % 2 else -1.0
		var tilt := Basis(Vector3.BACK, (PI * 0.95 * k + 0.3 * sin(_seconds * 4.2 + s.id) * k) * side)
		place = Transform3D(turn * tilt * Basis.from_scale(Vector3.ONE * size), at + Vector3.UP * lerpf(middle, BACK * tall, k) * size) * Transform3D(Basis.IDENTITY, Vector3(0, -middle, 0))
		if one.roll > 0.6:
			gait = 1.0 + fposmod(_seconds * 0.9 + s.id * 0.37, 1.0) * 0.999
	_meshes[model].set_instance_transform(n, place)
	_meshes[model].set_instance_custom_data(n, Color(gait, one.head, one.lie, 0.0))
	_counts[model] = n + 1
	shown += 1
