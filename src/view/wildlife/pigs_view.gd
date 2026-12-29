class_name PigsView
extends SheepView
## The pigs as one sees them, as SheepView does it for the sheep: they root about, run to the trough when the pail comes,
## flop into the mud, roll onto their backs with the legs in the air and come out brown; piglets run after their mother and,
## if they can, between the keeper's legs. In winter the mud is frozen: then they stay near the sty.

const PIGS: Array[AnimalMeshes.Model] = [AnimalMeshes.Model.PIG, AnimalMeshes.Model.PIG_MUDDY, AnimalMeshes.Model.HOG,
	AnimalMeshes.Model.HOG_MUDDY, AnimalMeshes.Model.PINK_PIGLET, AnimalMeshes.Model.PINK_PIGLET_MUDDY]
const PIGLET := 4
## Ticks they stand at the trough.
const MEAL := 80
## Height of the middle of the body: standing, and on the back.
const CORE := 0.47
const ON_BACK := 0.25
const DROP := 0.17
## Seconds until the mud has fallen off.
const DRIES := 150.0
## Under the roof: along the long side, then along the short one.
const BEDS := 11

## Where the collar of a sow on a leash is, by the keeper's id (Truffles).
var collars: Dictionary[int, Vector3] = {}
var _drops := MultiMesh.new()
var _drop_node := MultiMeshInstance3D.new()
var _drop_count := 0


func _models() -> Array[AnimalMeshes.Model]:
	return PIGS


func _mine(node: PastureNode) -> bool:
	return node is PigPenNode


func setup(sim: Simulation, clock: SimClock) -> void:
	super(sim, clock)
	_rng.seed = 47
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.mesh = CitizenMeshes.load_of(&"mud_drop")
	_drops.instance_count = 120
	_drops.visible_instance_count = 0
	_drop_node.multimesh = _drops
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	_drop_node.material_override = look
	_drop_node.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(sim.region.size + 10, 90, sim.region.size + 10))
	add_child(_drop_node)


func step(delta: float, time: float, pace: float, around: Vector2, distance: float) -> void:
	_drop_count = 0
	super(delta, time, pace, around, distance)
	_drops.visible_instance_count = _drop_count
	_drop_node.visible = _drop_count > 0


# --- on the leash -------------------------------------------------------------------------------------------

func _elsewhere(b: Building, s: FarmHerd.Sheep) -> bool:
	return not _sim.truffles.outings.is_empty() and _sim.truffles.is_out(b.id, s.id)


func _others(time: float, passed: float, around: Vector2) -> void:
	collars.clear()
	for who: int in _sim.truffles.outings:
		var o := _sim.truffles.outings[who]
		var c: Citizen = _sim.population.citizens.get(who)
		var b: Building = _sim.buildings.buildings.get(o.building)
		if c == null or b == null or b.herd == null or Walk.centre(_sim.routine.cell_now(c), _sim.region.size).distance_to(around) > REACH:
			continue
		var s := b.herd.find(o.pig)
		if s:
			_leashed(b, s, c, o, time, passed)


func _leashed(b: Building, s: FarmHerd.Sheep, c: Citizen, o: Truffles.Outing, time: float, passed: float) -> void:
	var size := _sim.region.size
	var one := _beast(b, s)
	one.away = true
	one.lie = 0.0
	one.roll = 0.0
	one.in_bed = false
	one.way.clear()
	one.does = Does.STAND
	one.moves = false
	var goal := Walk.centre(c.cell, size)
	var look := INF
	var head := 0.35
	if c.walk:
		goal = TruffleWork.sow_walk(c, o, time, size)
		# nose down on the way there, proud on the way home
		head = 0.55 + 0.3 * sin(_seconds * 1.7) if o.tree >= 0 else 0.0
	elif o.tree >= 0:
		var u := TruffleWork.part(o, time)
		var place := TruffleWork.sow_place(o, size, u)
		goal = Vector2(place.x, place.y)
		look = place.z
		var eats := _sim.truffles.gives(o.tree) == 0
		var digs := u > TruffleWork.DIGS and u < (0.72 if eats else TruffleWork.HAULS + 0.06)
		head = 0.85 + 0.15 * sin(_seconds * 11.0) if digs else 0.1
		if digs:
			_dirt(o, TruffleWork.hole(o, size))
	if one.at == Vector2.INF or one.at.distance_to(goal) > 7.0:
		one.at = goal
		one.y = _ground(goal)
	var step_ := (goal - one.at) * minf(passed * 5.0, 1.0)
	if step_.length() > 0.002:
		one.at += step_
		one.phase += step_.length()
		one.moves = true
		if look == INF or goal.distance_to(one.at) > 0.5:
			look = atan2(step_.x, step_.y)
	if look != INF:
		one.yaw = lerp_angle(one.yaw, look, minf(passed * 5.0, 1.0))
	one.head = move_toward(one.head, head, passed * 4.0)
	one.y = _smooth(one.y, _ground(one.at), passed)
	collars[c.id] = Vector3(one.at.x, one.y, one.at.y) + Basis(Vector3.UP, one.yaw) * TruffleWork.COLLAR
	_draw(b, b.herd, s, one, 0, time)


## Earth flies from under the snout.
func _dirt(o: Truffles.Outing, at: Vector2) -> void:
	var y := _ground(at)
	for k: int in 9:
		if _drop_count >= _drops.instance_count:
			return
		var turn := _seconds * 1.6 + k * 0.111
		var t := fposmod(turn, 1.0) * 0.62
		var dice := hash(Vector3i(o.tree, k, floori(turn)))
		var way := Vector2.from_angle((dice & 255) / 255.0 * TAU) * (0.3 + (dice >> 8 & 63) / 63.0 * 0.6)
		var up := 0.05 + (1.5 + (dice >> 14 & 31) / 31.0 * 0.8) * t - 4.6 * t * t
		if up > 0.0:
			_drops.set_instance_transform(_drop_count, Transform3D(Basis.IDENTITY, Vector3(at.x + way.x * t * 1.6, y + up, at.y + way.y * t * 1.6)))
			_drop_count += 1


## Somebody works in the pen: Vector2.INF when nobody does.
func _keeper(node: PastureNode) -> Vector2:
	for p: Vector3 in _people:
		if node.owns(Vector2(p.x, p.z)):
			return Vector2(p.x, p.z)
	return Vector2.INF


func _live(b: Building, node: PastureNode, h: FarmHerd, s: FarmHerd.Sheep, one: Beast, lamb: bool, passed: float) -> void:
	var pen := node as PigPenNode
	if one.in_bed:
		one.in_bed = false
		one.does = Does.STAND
		one.wait = 1.0
	one.wait -= passed
	one.mud = maxf(one.mud - passed / DRIES, 0.0)
	var pours := h.chore == FarmHerd.Chore.FEED and _sim.tick - h.chore_from > 5
	if pours or h.fed_slot >= 0 and _sim.tick < h.fed_until - 30 * 60 + MEAL:
		if one.does == Does.EAT and one.way.is_empty():
			return
		if one.then != Does.EAT or one.way.is_empty():
			var r := Vector2(node.rack.origin.x, node.rack.origin.z)
			for i: int in 4:
				var at := r + Vector2.from_angle(s.id * 2.4 + i * 0.9) * (1.12 if not lamb else 0.85)
				if _room(node, at) and _go(node, one, at, RUN * (1.0 if lamb else 0.85), Does.EAT):
					if _rng.randf() < 0.25:
						_call(&"piglet" if lamb else &"pig", one)
					return
	if not one.way.is_empty():
		return
	if one.does == Does.WALLOW and pen.frozen():
		one.does = Does.STAND
	if one.does == Does.WALLOW:
		one.mud = minf(one.mud + passed * 0.35, 1.0)
	if lamb:
		var mother: Beast = _all.get(Vector2i(b.id, s.mother))
		if mother and mother.at != Vector2.INF and one.at.distance_to(mother.at) > 3.0:
			var at := mother.at + Vector2.from_angle(_rng.randf() * TAU) * 0.8
			if _room(node, at) and _go(node, one, at, RUN, Does.STAND):
				return
	if one.wait > 0.0:
		return
	one.wait = _rng.randf_range(4.0, 12.0)
	var dice := _rng.randf()
	if lamb and dice < 0.45 and _between_legs(node, one):
		return
	if lamb and dice < 0.6:
		var at := one.at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.2, 2.6)
		if _room(node, at) and _clear(node, one.at, at):
			one.way = [at]
			one.speed = RUN * 1.2
			one.then = Does.STAND
			return
	# rain is the best thing there is
	if not pen.frozen() and dice < (0.72 if lamb or _sim.weather.raining() else 0.36):
		var spot := _mud_place(pen, one)
		if spot != Vector2.INF and _go(node, one, spot, WALK * 1.7, Does.WALLOW):
			one.wait = _rng.randf_range(12.0, 24.0)
			return
	if dice < 0.62:
		one.does = Does.GRAZE
	elif dice < 0.7:
		one.does = Does.REST
		one.wait += 10.0
	else:
		_go(node, one, _near_middle(b, node), WALK * _rng.randf_range(0.8, 1.2), Does.GRAZE)
	if _rng.randf() < 0.13:
		_call(&"piglet" if lamb else &"pig", one)


## Room in the mud, not on top of somebody.
func _mud_place(pen: PigPenNode, one: Beast) -> Vector2:
	for i: int in 6:
		var p := pen.mud_spot(_rng.randf(), _rng.randf_range(0.1, 0.62))
		if not _room(pen, p):
			continue
		var taken := false
		for key: Vector2i in _all:
			var other := _all[key]
			var goal := other.at if other.way.is_empty() else other.way[-1]
			if other != one and goal.distance_to(p) < 0.95:
				taken = true
				break
		if not taken:
			return p
	return Vector2.INF


## Straight through under whoever stands there, and out again on the other side.
func _between_legs(node: PastureNode, one: Beast) -> bool:
	var who := _keeper(node)
	if who == Vector2.INF or one.at.distance_to(who) > 9.0 or one.at.distance_to(who) < 0.8:
		return false
	var beyond := who + (who - one.at).normalized() * 1.7
	if not _room(node, beyond) or not _clear(node, one.at, who) or not _clear(node, who, beyond):
		return false
	one.way = [who, beyond]
	one.speed = RUN * 1.35
	one.then = Does.STAND
	one.does = Does.STAND
	if _rng.randf() < 0.6:
		_call(&"piglet", one)
	return true


## Scratched behind the ear, until it lies down for joy.
func _shorn(node: PastureNode, h: FarmHerd, one: Beast, time: float, passed: float) -> void:
	var spot := node.shearing + Vector2(0, 0.42)
	one.in_bed = false
	if one.at.distance_to(spot) > 0.2:
		if one.way.is_empty() or one.way[-1] != spot:
			if not _go(node, one, spot, 1.5, Does.STAND):
				one.at = spot
		return
	one.way.clear()
	one.yaw = lerp_angle(one.yaw, PI * 0.5, minf(passed * 5.0, 1.0))
	one.does = Does.REST if (time - h.chore_from) / maxf(h.chore_until - h.chore_from, 1.0) > 0.45 else Does.STAND


## Side by side in the straw, the piglets snug by their mother; when it is full, before the sty, close together.
func _bed(node: PastureNode, i: int) -> Vector2:
	var at := own_bed(node, i)
	var n := at.x
	if node.has_shed and n < BEDS:
		var p := Vector3(-1.75 + n * 0.6, 0, -1.4) if n < 7 else Vector3(-1.4, 0, -0.1 + (n - 7) * 0.62)
		if at.y:
			p += Vector3(0.14 * (at.y - 2), 0, 0.5) if n < 7 else Vector3(0.5, 0, 0.14 * (at.y - 2))
		var there := node.shed * p
		return Vector2(there.x, there.z)
	n -= BEDS if node.has_shed else 0
	for cell: int in node.open_cells:
		var c := Walk.centre(cell, _sim.region.size)
		if _room(node, c) and (not node.has_shed or not _roofed(node, c)):
			if n == 0:
				return c + Vector2(0.3, 0.12 * at.y) * signf(at.y)
			n -= 1
	return node.shearing


func _bed_yaw(node: PastureNode, i: int) -> float:
	var n := own_bed(node, i).x
	return atan2(node.shed.basis.z.x, node.shed.basis.z.z) + (PI * 0.5 if n >= 7 and n < BEDS else 0.0) + 0.12 * (i % 3 - 1)


func _to_wall(node: PastureNode, p: Vector2) -> float:
	if not node.has_shed:
		return INF
	var at := node.shed.affine_inverse() * Vector3(p.x, node.shed.origin.y, p.y)
	return StyModels.to_wall(Vector2(at.x, at.z))


## A pig is as long as a wall is hard.
func _room(node: PastureNode, p: Vector2) -> bool:
	return super(node, p) and _to_wall(node, p) > 0.6


func _clear(node: PastureNode, from: Vector2, to: Vector2) -> bool:
	if not super(node, from, to):
		return false
	var n := ceili(from.distance_to(to) / 0.2)
	for i: int in range(1, n + 1):
		if _to_wall(node, from.lerp(to, float(i) / n)) < 0.15:
			return false
	return true


func _move(node: PastureNode, one: Beast, passed: float) -> void:
	# on its feet first
	var way := one.way
	var rolls := one.roll > 0.12 and not way.is_empty()
	if rolls:
		one.way = []
	super(node, one, passed)
	if rolls:
		one.way = way
	var there := one.does == Does.WALLOW and one.way.is_empty()
	var was := one.roll
	# down first, then over
	if there:
		one.lie = move_toward(one.lie, 1.0 if one.roll < 0.05 else 0.0, passed * 2.8)
	# over, a while on the back, and up before it goes on
	var over := there and one.lie > 0.8 or there and one.roll > 0.05 and one.wait > 2.0
	one.roll = move_toward(one.roll, 1.0 if over and one.wait > 2.0 else 0.0, passed * 1.1)
	if was <= 0.05 and one.roll > 0.05:
		_call(&"mud", one)


func _draw(b: Building, h: FarmHerd, s: FarmHerd.Sheep, one: Beast, i: int, time: float) -> void:
	if one.at == Vector2.INF:
		return
	var size := 1.12 if s.ram else 0.98 + 0.02 * (s.id % 4)
	var model := 2 if s.ram else 0
	var core := CORE
	var back := ON_BACK
	var drop := DROP
	if not h.grown(s, _sim.tick):
		var age := clampf((time - s.born) / h.grow, 0.0, 1.0)
		if age < 0.6:
			model = PIGLET
			size = lerpf(0.85, 1.55, age / 0.6)
			core *= 0.51
			back *= 0.45
			drop *= 0.6
		else:
			model = 0
			size = lerpf(0.66, 0.95, (age - 0.6) / 0.4)
	if one.mud > 0.35:
		model += 1
	var n := _counts[model]
	if n >= _meshes[model].instance_count:
		return
	var gait := 0.0
	if one.moves:
		gait = 1.0 + fposmod(one.phase / ((0.42 if model >= PIGLET else 0.8) * size), 1.0) * 0.999
	var turn := Basis(Vector3.UP, one.yaw)
	var at := Vector3(one.at.x, one.y, one.at.y)
	var place := Transform3D(turn.scaled_local(Vector3.ONE * size), at)
	if one.roll > 0.0:
		var u := smoothstep(0.0, 1.0, one.roll)
		var middle := core - one.lie * drop
		var side := 1.0 if s.id % 2 else -1.0
		var wiggle := 0.22 * sin(_seconds * 5.0 + s.id) * u
		var tilt := Basis(Vector3.BACK, (PI * 0.93 * u + wiggle) * side)
		place = Transform3D(turn * tilt * Basis.from_scale(Vector3.ONE * size), at + Vector3.UP * lerpf(middle, back, u) * size) * Transform3D(Basis.IDENTITY, Vector3(0, -middle, 0))
		_splash(s.id, at, one.roll)
		if one.roll > 0.6:
			gait = 1.0 + fposmod(_seconds * 0.8 + s.id * 0.37, 1.0) * 0.999  # kicks
	_meshes[model].set_instance_transform(n, place)
	_meshes[model].set_instance_custom_data(n, Color(gait, one.head, one.lie, 0.0))
	_counts[model] = n + 1
	shown += 1


## Mud flies while one rolls about.
func _splash(who: int, at: Vector3, roll: float) -> void:
	for k: int in 7:
		if _drop_count >= _drops.instance_count:
			return
		var turn := _seconds * (0.9 if roll > 0.98 else 1.8) + k * 0.143 + who * 0.31
		var t := fposmod(turn, 1.0) * 0.62
		var dice := hash(Vector3i(who, k, floori(turn)))
		var way := Vector2.from_angle((dice & 255) / 255.0 * TAU) * (0.35 + (dice >> 8 & 63) / 63.0 * 0.7)
		var y := 0.12 + (1.3 + (dice >> 14 & 31) / 31.0 * 0.7) * t - 4.6 * t * t
		if y < 0.0:
			continue
		_drops.set_instance_transform(_drop_count, Transform3D(Basis.IDENTITY, at + Vector3(way.x * (0.4 + t), y, way.y * (0.4 + t))))
		_drop_count += 1
