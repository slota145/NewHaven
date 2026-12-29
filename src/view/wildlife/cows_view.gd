class_name CowsView
extends SheepView
## The cows as one sees them, as SheepView does it for the sheep: they graze slowly, lie about chewing, and each stands
## still where she is while the keeper sits down beside her. Calves run about and then remember their mother. Once a day one
## of them does not want to go where the rope goes; for a wisp of hay she does (CowPastureNode).

const COWS: Array[AnimalMeshes.Model] = [AnimalMeshes.Model.COW, AnimalMeshes.Model.COW_BLACK, AnimalMeshes.Model.BULL, AnimalMeshes.Model.CALF, AnimalMeshes.Model.CALF_BLACK]
const CALF := 3
const COW_STRIDE := 1.25
const CALF_STRIDE := 0.75
## Under the roof: along the long side, then along the short one.
const BEDS := 6

var _squirt := 0.0


func setup(sim: Simulation, clock: SimClock) -> void:
	super(sim, clock)
	_rng.seed = 59
	gap = 2.0
	space = 2.4
	lazy = 0.62


func _models() -> Array[AnimalMeshes.Model]:
	return COWS


func _mine(node: PastureNode) -> bool:
	return node is CowPastureNode and not node is StudNode


func _voice(lamb: bool) -> StringName:
	return &"calf" if lamb else &"cowbell" if _rng.randf() < 0.55 else &"cow"


func _graze(b: Building, node: PastureNode, time: float, passed: float) -> void:
	var h := b.herd
	if h.chore not in [FarmHerd.Chore.MILK, FarmHerd.Chore.TUG, FarmHerd.Chore.BRUSH, FarmHerd.Chore.HOOF, FarmHerd.Chore.LUNGE] or h.find(h.target) == null:
		(node as CowPastureNode).cow = Vector3.INF
	super(b, node, time, passed)


## She stands where she is and is milked, or does not go where she should.
func _shorn(node: PastureNode, h: FarmHerd, one: Beast, time: float, passed: float) -> void:
	var on := node as CowPastureNode
	var u := (time - h.chore_from) / maxf(h.chore_until - h.chore_from, 1.0)
	one.in_bed = false
	if h.chore == FarmHerd.Chore.MILK:
		if on.cow.x == INF:
			var side := _free_side(node, one)
			if side == 0.0:
				# no room for a stool here
				if one.way.is_empty() or one.way[-1] != node.shearing:
					_go(node, one, node.shearing, 1.5, Does.STAND)
				return
			one.way.clear()
			on.flank = side
			on.cow = Vector3(one.at.x, one.at.y, one.yaw)
		one.does = Does.STAND
		_squirt -= passed
		if u > 0.14 and u < 0.94 and _squirt <= 0.0:
			_squirt = 1.5
			_call(&"milking", one)
		return
	if on.cow.x == INF:
		if not one.way.is_empty() and u < 0.3 and _room_ahead(node, one).x < CowPastureNode.ROPE_LONG:
			return
		var best := _room_ahead(node, one)
		if best.x < CowPastureNode.ROPE_LONG or node.has_shed and _roofed(node, one.at):
			# out into the open first
			if u < 0.3 and one.way.is_empty() and one.at.distance_to(node.shearing) > 0.3:
				_go(node, one, node.shearing, 1.5, Does.STAND)
			return
		one.way.clear()
		on.lead = best.x
		on.cow = Vector3(one.at.x, one.at.y, best.y)
		_call(&"cow", one)
	one.does = Does.STAND
	one.yaw = lerp_angle(one.yaw, on.cow.z, minf(passed * 4.0, 1.0))
	if u > CowPastureNode.LURES:
		# first she thinks about it
		var goal := Vector2(on.cow.x, on.cow.y) + Vector2(sin(on.cow.z), cos(on.cow.z)) * maxf(on.lured(u) - 0.25, 0.0)
		if one.at.distance_to(goal) > 0.02:
			_towards(one, goal, 1.6, passed)


## The longest free way from a cow (m) and its direction: straight ahead rather than elsewhere.
func _room_ahead(node: PastureNode, one: Beast) -> Vector2:
	var best := Vector2.ZERO
	for i: int in 16:
		var turn := one.yaw + ((i + 1) >> 1) * (1.0 if i % 2 else -1.0) * TAU / 16.0
		var way := Vector2(sin(turn), cos(turn))
		var far := 0.0
		while far < CowPastureNode.ROPE_LONG + CowPastureNode.LURED and _room(node, one.at + way * (far + 0.4)) and _clear(node, one.at + way * far, one.at + way * (far + 0.4)):
			far += 0.4
		if far > best.x + 0.3:
			best = Vector2(far, turn)
	return best


## On which side somebody can sit beside her: 1 left, -1 right, 0 nowhere.
func _free_side(node: PastureNode, one: Beast) -> float:
	var ahead := Vector2(sin(one.yaw), cos(one.yaw))
	if node.has_shed and _roofed(node, one.at) or not _room(node, one.at):
		return 0.0
	for side: float in [1.0, -1.0]:
		var p := one.at - ahead * CowPastureNode.UDDER + Vector2(ahead.y, -ahead.x) * side * CowPastureNode.STOOL
		if node.free_at(p) and _to_wall(node, p) > 0.3 and absf(_ground(p) - _ground(one.at)) < 0.1:
			return side
	return 0.0


## Side by side in the straw, calves beside their mothers; the others lie under the stars, not on top of each other.
func _bed(node: PastureNode, i: int) -> Vector2:
	var at := own_bed(node, i)
	var n := at.x
	if node.has_shed and n < BEDS:
		var p := Vector3(-1.62 + n * 1.1, 0, -1.5) if n < 4 else Vector3(-1.55, 0, 0.55 + (n - 4) * 1.05)
		if at.y:
			p += Vector3(0.0, 0, 1.05) if n == 3 else Vector3(0.55, 0, 0.4) if n < 4 else Vector3(0.4, 0, 0.52)
		var there := node.shed * p
		return Vector2(there.x, there.z)
	n -= BEDS if node.has_shed else 0
	var taken: Array[Vector2] = []
	for cell: int in node.open_cells:
		var c := Walk.centre(cell, _sim.region.size)
		if not _room(node, c) or node.has_shed and _roofed(node, c) or c.distance_to(node.inside) < 2.0 or c.distance_to(Vector2(node.rack.origin.x, node.rack.origin.z)) < 2.2:
			continue
		if taken.any(func(p: Vector2) -> bool: return p.distance_to(c) < 1.9):
			continue
		if n == 0:
			return c + Vector2(0.75, 0.1 * at.y) * signf(at.y)
		taken.append(c)
		n -= 1
	return node.shearing


func _bed_yaw(node: PastureNode, i: int) -> float:
	var n := own_bed(node, i).x
	return atan2(node.shed.basis.z.x, node.shed.basis.z.z) + (PI * 0.5 if n >= 4 and n < BEDS else 0.0) + (0.12 if n < BEDS else 0.7) * (i % 3 - 1)


func _to_wall(node: PastureNode, p: Vector2) -> float:
	if not node.has_shed:
		return INF
	var at := node.shed.affine_inverse() * Vector3(p.x, node.shed.origin.y, p.y)
	return CowModels.to_wall(Vector2(at.x, at.z))


## Not along a wall either: she is wider than a sheep.
func _clear(node: PastureNode, from: Vector2, to: Vector2) -> bool:
	if not super(node, from, to):
		return false
	var n := ceili(from.distance_to(to) / 0.25)
	for i: int in range(1, n + 1):
		if _to_wall(node, from.lerp(to, float(i) / n)) < 0.3:
			return false
	return true


## A cow is long: neither her head nor her tail hangs over the fence.
func _room(node: PastureNode, p: Vector2) -> bool:
	return super(node, p) and node.free_at(p + Vector2(0.75, 0)) and node.free_at(p - Vector2(0.75, 0)) \
		and node.free_at(p + Vector2(0, 0.75)) and node.free_at(p - Vector2(0, 0.75)) and _to_wall(node, p) > 0.75


## Whoever stands or lies with the head in the fence or in a wall turns around.
func _move(node: PastureNode, one: Beast, passed: float) -> void:
	super(node, one, passed)
	if not one.way.is_empty() or one.in_bed or (node as CowPastureNode).cow.x != INF and Vector2((node as CowPastureNode).cow.x, (node as CowPastureNode).cow.y).distance_to(one.at) < 0.1:
		return
	if _head_free(node, one.at, one.yaw):
		return
	for i: int in range(1, 9):
		for side: float in [1.0, -1.0]:
			if _head_free(node, one.at, one.yaw + side * i * PI / 8.0):
				one.yaw += side * minf(passed * 1.2, 0.2)
				return


func _head_free(node: PastureNode, at: Vector2, yaw: float) -> bool:
	for far: float in [0.8, 1.35]:
		var p := at + Vector2(sin(yaw), cos(yaw)) * far
		if not node.free_at(p) or _to_wall(node, p) < 0.2:
			return false
	return true


func _draw(_b: Building, h: FarmHerd, s: FarmHerd.Sheep, one: Beast, i: int, time: float) -> void:
	if one.at == Vector2.INF:
		return
	var black := s.id % 3 == 1
	var model := 2 if s.ram else 1 if black else 0
	var size := 1.12 if s.ram else 0.97 + 0.02 * (s.id % 4)
	if not h.grown(s, _sim.tick):
		var age := clampf((time - s.born) / h.grow, 0.0, 1.0)
		if age < 0.6:
			model = CALF + (1 if black and not s.ram else 0)
			size = lerpf(0.9, 1.35, age / 0.6)
		else:
			size = lerpf(0.72, 0.94, (age - 0.6) / 0.4)
	var n := _counts[model]
	if n >= _meshes[model].instance_count:
		return
	var gait := 0.0
	var stride := (CALF_STRIDE if model >= CALF else COW_STRIDE) * size
	if one.hop > 0.0:
		gait = 3.0 + fposmod(one.phase / stride / 1.6 + i * 0.3 + (0.0 if one.moves else _seconds * 1.5), 1.0) * 0.999
	elif one.moves:
		gait = 1.0 + fposmod(one.phase / stride, 1.0) * 0.999
	var turn := Basis(Vector3.UP, one.yaw)
	var u := (time - h.chore_from) / maxf(h.chore_until - h.chore_from, 1.0)
	if h.chore == FarmHerd.Chore.TUG and h.target == s.id and u > 0.08 and u < CowPastureNode.GIVES_UP:
		# leans back a little, on all four feet
		turn = turn * Basis(Vector3.RIGHT, -0.05 - 0.02 * sin(_seconds * 5.0))
	_meshes[model].set_instance_transform(n, Transform3D(turn.scaled_local(Vector3.ONE * size), Vector3(one.at.x, one.y, one.at.y)))
	_meshes[model].set_instance_custom_data(n, Color(gait, one.head, one.lie, 0.0))
	_counts[model] = n + 1
	shown += 1
