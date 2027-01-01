class_name BattleCrew
extends Node3D
## The hands on the main deck of a ship in a battle (SeaBattleView has one for each ship and hangs it into the hull). While the
## guns below are loaded, they run with powder and balls from the stack in the middle to the side where the enemy is and hand
## them down; then they wait at the rail, look out, and have their fingers in their ears in time. Where it burns they come
## with pails. They know every mast and every boat on their way (DeckPlan). Nothing here decides anything: SeaBattle does.

enum Job { LOOK, FETCH, BRING, TO_PAILS, TO_FIRE, THROW, BACK, FLEE, WAIT }
enum Load { NONE, KEG, BALL, PAIL }

const RUNS := 3.3
const CARRIES := 2.3
const WITH_PAIL := 2.9
## A whole step of both legs (m), running and with a load.
const STRIDE := 2.3
const PACES := 1.35
const TAKES := 0.55
const HANDS_DOWN := 0.8
const THROWS := 0.9
const WHEN_THROWN := 0.44
const DUCKS := 1.5
const CHEERS := 1.9
## Hands at the most, and at each fire.
const MOST := 12
const AT_FIRE := 4
## At the stack at once; the others wait for their turn.
const AT_STACK := 4
const APART := 0.95
## Nobody sees from farther away what they do (m).
const NEAR := 130.0
const SEEN := 230.0
## From here on people are simpler, and move in every other picture only.
const PLAIN := 46.0
## As PersonPose and the shader count them.
const RUN := 278.0
const WALKS_LOADED := 15.0
const PAIL_RUN := 334.0
const PAIL_THROW := 336.0
const BENDS := 21.0
const FAR_LOOK := 302.0
const ORDERS := 304.0
const WAVES := 17.0
const CARRY := Vector3(0, 0.98, 0.43)
const PAIL_AT := Vector3(0, 0.84, 0.42)


class Hand:
	extends RefCounted
	var at := Vector2.ZERO
	var yaw := 0.0
	var way := PackedVector2Array()
	var next := 0
	var job := Job.LOOK
	var load := Load.NONE
	## Its place at the rail of each side.
	var place := 0
	## Seconds in what it does now, and the phase of its steps.
	var since := 0.0
	var phase := 0.0
	var moves := false
	var ducks := 0.0
	var cheers := 0.0
	var fire: ShipFire
	var number := 0
	var thrown := false


var hands: Array[Hand] = []
## Water that has just left a pail: [from, to] in the ship's space.
var throws: Array[Array] = []
var plan: DeckPlan
## The stack of kegs and balls, and the pails beside it.
var stack := Vector2.INF
var side := 1
## A duel on this deck: everybody stands around it (Vector2.INF = there is none); and so many of ours have gone to one.
var duel := Vector2.INF
var away := 0
var board: Boarding
var _ring: Array[Vector2] = []
var _rails: Array = [[] as Array[Vector2], [] as Array[Vector2]]
var _people := MultiMesh.new()
var _node := MultiMeshInstance3D.new()
var _things: Dictionary[StringName, MultiMesh] = {}
var _ship: BattleShip
var _step := 0.0
var _rng := RandomNumberGenerator.new()
var _switch := 0.0
var _fine: Mesh
var _simple: Mesh
var _is_plain := false
## Seconds nobody has used yet.
var _saved := 0.0
var _turn := 0
## Where each fire is, by its number.
var _spots: Dictionary[int, Vector2] = {}


func setup(ship: BattleShip, node: FleetView.Ship3D, look: Material, things: Material) -> void:
	_ship = ship
	_rng.seed = hash([ship.id, ship.boat.name])
	var meshes: Array[ArrayMesh] = [node.look.war_hull()]
	var parts := node.look.ready_parts()
	for i: int in range(1, parts.size()):
		meshes.append(parts[i])
	plan = DeckPlan.of(String(ship.boat.kind) + (" raven" if ship.boat.corsair else ""), node.look, meshes)
	if not node.look.rowers.is_empty():
		return  # a gunboat has no room for anybody who runs
	stack = _room_for_stack()
	if stack == Vector2.INF:
		return
	for s: int in [-1, 1]:
		_rails[1 if s > 0 else 0] = plan.rail(s, APART, stack + Vector2(0, 0.6))
	# two rows: some at the rail, some behind them
	var room := mini((_rails[0] as Array).size(), (_rails[1] as Array).size()) * 2
	var many := mini(clampi(Gunnery.row(ship.hull.guns) * 2, 4, MOST), room)
	if many < 2:
		stack = Vector2.INF
		return
	_people.transform_format = MultiMesh.TRANSFORM_3D
	_people.use_custom_data = true
	_people.mesh = node.crew.mesh
	_fine = node.crew.mesh
	if node.outfit != &"":
		_simple = PersonMeshes.whole(node.outfit, false, false)
	_people.instance_count = many
	_turn = ship.id
	_node.multimesh = _people
	_node.material_override = look
	_node.custom_aabb = AABB(Vector3(-8, -2, -18), Vector3(16, 14, 36))
	_node.visibility_range_end = SEEN
	add_child(_node)
	for thing: StringName in [&"powder_barrel", &"blast_stone", &"bath_pail"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ball_mesh() if thing == &"blast_stone" else CitizenMeshes.load_of(thing)
		mm.instance_count = many + 9
		mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = things
		n.custom_aabb = _node.custom_aabb
		n.visibility_range_end = NEAR
		add_child(n)
		_things[thing] = mm
	for i: int in many:
		var h := Hand.new()
		h.number = i
		@warning_ignore("integer_division")
		h.place = i if many > room / 2 else i * (room / 2) / many
		h.at = _rail_of(h)
		h.yaw = side * PI * 0.5
		h.since = _rng.randf() * 4.0
		hands.append(h)
	node.busy = true


static var _ball: ArrayMesh

## A cannonball for two arms, as they fly out there.
static func ball_mesh() -> ArrayMesh:
	if _ball == null:
		var m := MeshBuilder.new()
		BatteryModels._ball(m, Vector3.ZERO, 0.17, Color("#3a3d44", 0.0))
		_ball = m.build()
	return _ball


## In the middle of the deck, where there is still a way round it.
func _room_for_stack() -> Vector2:
	for far: float in [0.0, 0.6, 1.2, 1.8, 2.4, 3.0, 3.6]:
		for s: int in [1, -1]:
			for x: float in [0.0, 0.75, -0.75]:
				var p := Vector2(x, (plan.from + plan.to) * 0.5 + far * s)
				var free := true
				for dx: int in range(-3, 4):
					for dz: int in range(-2, 3):
						free = free and plan.is_free(p + Vector2(dx, dz) * DeckPlan.CELL)
				if free:
					return p
	# a small deck: at least somebody can stand before and behind it
	for x: float in [0.0, 0.6, -0.6]:
		var p := plan.near(Vector2(x, (plan.from + plan.to) * 0.5), 2.5)
		if p != Vector2.INF:
			return p
	return Vector2.INF


func _rail_of(h: Hand, which := 0) -> Vector2:
	var list: Array[Vector2] = _rails[1 if (which if which else side) > 0 else 0]
	if h.place < list.size():
		return list[h.place]
	var p := list[h.place % list.size()]
	var back := plan.near(p + Vector2(-signf(p.x) * 0.8, 0.45), 0.9)
	return back if back != Vector2.INF else p




## bang: ticks since its last broadside (-1 = none now), fires: from which side; loads: its guns are being loaded; enemy: on which side the nearest one is.
func step(delta: float, steps: float, bang: float, fires: int, loads: bool, enemy: int, away: float) -> void:
	throws.clear()
	visible = not hands.is_empty() and away < SEEN
	if not visible:
		return
	var plain := away > PLAIN
	if plain != _is_plain and _simple:
		_is_plain = plain
		_people.mesh = _simple if plain else _fine
	_saved += delta
	_turn += 1
	if plain and _turn % 2:
		return
	delta = _saved
	_saved = 0.0
	_step += delta
	# everybody over to the other side, but not for every little turn
	if bang >= 0.0 and bang < 4.0:
		side = fires
	_switch = _switch + delta if enemy != 0 and enemy != side else 0.0
	if _switch > 0.8:
		side = enemy
		_switch = 0.0
		for h: Hand in hands:
			if h.job in [Job.LOOK, Job.WAIT]:
				_send(h, _rail_of(h), Job.BACK)
	if duel != Vector2.INF:
		for h: Hand in hands:
			_look_on(h, delta)
		_show(steps, -1.0)
		return
	_fight_fires()
	for h: Hand in hands:
		_act(h, delta, steps, bang, loads)
	_show(steps, bang)


func _send(h: Hand, to: Vector2, job: Job) -> void:
	h.way = plan.way(h.at, to)
	h.next = 0
	h.job = job
	h.since = 0.0
	h.thrown = false
	if h.way.is_empty():
		h.way = PackedVector2Array([h.at])


## A ball has struck near there: down, both hands on the hat.
func duck(z: float) -> void:
	for h: Hand in hands:
		if absf(h.at.y - z) < 4.5 and h.load != Load.PAIL:
			h.ducks = DUCKS * _rng.randf_range(0.75, 1.15)


func cheer() -> void:
	for h: Hand in hands:
		if h.ducks <= 0.0 and h.load == Load.NONE and _rng.randf() < 0.65:
			h.cheers = CHEERS * _rng.randf_range(0.7, 1.2)


## Away from there, everybody.
func flee(z: float) -> void:
	for h: Hand in hands:
		h.load = Load.NONE
		h.fire = null
		h.ducks = 0.0
		var best := h.at
		for s: int in [-1, 1]:
			for p: Vector2 in _rails[1 if s > 0 else 0]:
				if _alone(p, h) > 0.7 and absf(p.y - z) - p.distance_to(h.at) * 0.3 > absf(best.y - z) - best.distance_to(h.at) * 0.3:
					best = p
		_send(h, best, Job.FLEE)


## Those who leave the deck before the others: where they stood. At most so many, and somebody always stays.
func leave(n: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	while out.size() < n and hands.size() > 2:
		out.append((hands.pop_back() as Hand).at)
	return out


## Where on this deck that fire is.
func spot(f: ShipFire) -> Vector2:
	if stack == Vector2.INF:
		return f.at
	if _spots.has(f.number):
		return _spots[f.number]
	# never beside the powder, and where one can get at it
	var best := stack + Vector2(0, 1.6)
	var least := INF
	for x: int in range(-8, 9):
		for z: int in range(roundi(plan.from / 0.6), roundi(plan.to / 0.6) + 1):
			var p := Vector2(x * 0.45, z * 0.6)
			var d := p.distance_squared_to(f.at)
			if d < least and plan.is_free(p) and p.distance_to(stack) > 1.9 and not plan.way(stack + Vector2(0, 0.6), p).is_empty():
				least = d
				best = p
	_spots[f.number] = best
	return best


## There is a duel: to those places (empty = it is over, back to the rail).
func watch(places: Array[Vector2], middle: Vector2) -> void:
	_ring = places
	duel = Vector2.INF if places.is_empty() else middle
	for i: int in hands.size():
		var h := hands[i]
		h.load = Load.NONE
		h.fire = null
		h.ducks = 0.0
		if i < places.size():
			_send(h, places[i], Job.BACK)
		else:
			_send(h, _rail_of(h), Job.BACK)


func _look_on(h: Hand, delta: float) -> void:
	h.since += delta
	h.moves = false
	if h.next < h.way.size():
		_walk(h, delta)
	else:
		_face_to(h, duel, delta)


func _fight_fires() -> void:
	for f: ShipFire in _ship.fires:
		var at_it := 0
		for h: Hand in hands:
			if h.fire == f:
				at_it += 1
		while at_it < mini(AT_FIRE, maxi(hands.size() - 2, 1)):
			var best: Hand = null
			for h: Hand in hands:
				if h.fire == null and h.job != Job.FLEE and (best == null or h.at.distance_squared_to(spot(f)) < best.at.distance_squared_to(spot(f))):
					best = h
			if best == null:
				break
			best.fire = f
			best.load = Load.NONE
			_send(best, _beside(best), Job.TO_PAILS)
			at_it += 1


func _at_stack() -> int:
	return hands.filter(func(h: Hand) -> bool: return h.job in [Job.FETCH, Job.TO_PAILS]).size()


## Around the stack, where nobody else is just now.
func _beside(h: Hand) -> Vector2:
	var best := h.at
	var most := -INF
	for i: int in 10:
		var a := i * TAU / 10.0
		var p := plan.near(stack + Vector2(cos(a), sin(a)) * 1.0, 0.5)
		if p == Vector2.INF or plan.way(h.at, p).is_empty():
			continue
		var good := _alone(p, h) * 3.0 - p.distance_to(h.at)
		if good > most:
			most = good
			best = p
	return best


## How far the next one is, or will be (up to a metre).
func _alone(p: Vector2, but: Hand) -> float:
	var out := 1.0
	for h: Hand in hands:
		if h != but:
			out = minf(out, p.distance_to(h.way[-1] if h.next < h.way.size() else h.at))
	return out


func _act(h: Hand, delta: float, steps: float, bang: float, loads: bool) -> void:
	h.since += delta
	h.moves = false
	h.cheers = maxf(h.cheers - delta, 0.0)
	if h.ducks > 0.0:
		h.ducks -= delta
		return
	if bang >= 0.0 and bang < _ship.hull.guns + 3.0 and h.load == Load.NONE and h.fire == null and h.job != Job.FLEE:
		_face(h, side * PI * 0.5, delta)
		return  # the ears come first
	if h.next < h.way.size():
		h.cheers = 0.0
		_walk(h, delta)
		if h.next < h.way.size():
			return
		h.since = 0.0
	match h.job:
		Job.LOOK, Job.WAIT:
			_face(h, side * PI * 0.5, delta)
			# while the guns are loaded everybody runs, two of three at a time
			if loads and h.cheers <= 0.0 and h.since > 0.4 + 0.35 * (h.number % 4) and _at_stack() < AT_STACK:
				_send(h, _beside(h), Job.FETCH)
		Job.BACK:
			h.job = Job.LOOK
			h.since = _rng.randf() * 0.5
		Job.FLEE:
			_face(h, side * PI * 0.5, delta)
			if h.since > 1.2:
				_send(h, _rail_of(h), Job.BACK)
		Job.FETCH:
			_face_to(h, stack, delta)
			if h.since > TAKES:
				h.load = Load.KEG if h.number % 2 == 0 else Load.BALL
				_send(h, _rail_of(h), Job.BRING)
		Job.BRING:
			_face(h, side * PI * 0.5, delta)
			if h.since > HANDS_DOWN * 0.45:
				h.load = Load.NONE
			if h.since > HANDS_DOWN:
				h.job = Job.LOOK
				h.since = 0.0
		Job.TO_PAILS:
			_face_to(h, stack, delta)
			if h.fire == null or h.fire.size(steps) <= 0.03 and h.fire.age(steps) > ShipFire.GROWS:
				_done(h)
			elif h.since > TAKES * 0.7:
				h.load = Load.PAIL
				_send(h, _before_fire(h), Job.TO_FIRE)
		Job.TO_FIRE:
			_face_to(h, spot(h.fire), delta * 2.0)
			if h.since > 0.12:
				h.job = Job.THROW
				h.since = 0.0
				h.thrown = false
		Job.THROW:
			_face_to(h, spot(h.fire), delta)
			if not h.thrown and h.since > THROWS * WHEN_THROWN:
				h.thrown = true
				throws.append([_hold(h) * (PAIL_AT + Vector3(0, 0.25, 0.3)), Vector3(spot(h.fire).x, plan.deck + 0.2, spot(h.fire).y)])
			if h.since > THROWS:
				h.load = Load.NONE
				_send(h, _beside(h), Job.TO_PAILS)


func _done(h: Hand) -> void:
	h.fire = null
	h.load = Load.NONE
	_send(h, _rail_of(h), Job.BACK)


func _before_fire(h: Hand) -> Vector2:
	var best := h.at
	var most := -INF
	for i: int in 10:
		var a := i * TAU / 10.0
		var p := plan.near(spot(h.fire) + Vector2(cos(a), sin(a)) * 1.5, 0.6)
		if p == Vector2.INF or plan.way(h.at, p).is_empty():
			continue
		var good := _alone(p, h) * 4.0 - p.distance_to(h.at)
		if good > most:
			most = good
			best = p
	return best


func _walk(h: Hand, delta: float) -> void:
	var pace := WITH_PAIL if h.load == Load.PAIL else CARRIES if h.load != Load.NONE else RUNS
	var left := pace * delta
	h.moves = true
	while left > 0.0 and h.next < h.way.size():
		var to := h.way[h.next]
		var d := h.at.distance_to(to)
		if d > 0.01:
			h.yaw = lerp_angle(h.yaw, atan2(to.x - h.at.x, to.y - h.at.y), 1.0 - exp(-delta * 11.0))
		if d <= left:
			h.at = to
			h.next += 1
			left -= d
		else:
			h.at += (to - h.at) * left / d
			left = 0.0
	h.phase = fposmod(h.phase + pace * delta / (STRIDE if h.load in [Load.NONE, Load.PAIL] else PACES), 1.0)


func _face(h: Hand, yaw: float, delta: float) -> void:
	h.yaw = lerp_angle(h.yaw, yaw, 1.0 - exp(-delta * 7.0))


func _face_to(h: Hand, p: Vector2, delta: float) -> void:
	if p.distance_squared_to(h.at) > 0.01:
		_face(h, atan2(p.x - h.at.x, p.y - h.at.y), delta)


func _hold(h: Hand) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, h.yaw), Vector3(h.at.x, plan.deck, h.at.y))


func pose_of(h: Hand, bang: float) -> float:
	if h.ducks > 0.0:
		return BatteryView.HAT + clampf(1.0 - h.ducks / DUCKS, 0.0, 1.0) * 0.99
	if bang >= 0.0 and bang < _ship.hull.guns + 3.0 and h.load == Load.NONE and h.fire == null and h.job != Job.FLEE:
		return BatteryView.EARS + fposmod(_step * 0.5 + h.number * 0.3, 1.0)
	if h.moves:
		return (RUN if h.load == Load.NONE else PAIL_RUN if h.load == Load.PAIL else WALKS_LOADED) + h.phase * 0.999
	if duel != Vector2.INF and board:
		return WatchPose.of(_step, h.number, board.move, board.over(), _ship == board.ours)
	if h.cheers > 0.0:
		return WAVES + fposmod(_step / 0.7 + h.number * 0.37, 1.0)
	match h.job:
		Job.FETCH:
			return BENDS + fposmod(0.5 + clampf(h.since / TAKES, 0.0, 0.99), 1.0)
		Job.TO_PAILS:
			return BENDS + fposmod(0.5 + clampf(h.since / TAKES, 0.0, 0.99), 1.0)
		Job.BRING:
			return BENDS + fposmod(0.5 + clampf(h.since / HANDS_DOWN, 0.0, 0.99), 1.0)
		Job.THROW:
			return PAIL_THROW + clampf(h.since / THROWS, 0.0, 0.99)
		Job.TO_FIRE:
			return PAIL_RUN
		Job.FLEE:
			return BatteryView.EARS + fposmod(_step * 0.5, 1.0)
	# at the rail: a hand above the eyes, a word to those below, or just so
	match (h.number + floori((_step + h.number * 1.7) / 5.0)) % 4:
		0:
			return FAR_LOOK + fposmod(_step / 5.0 + h.number * 0.34, 1.0) * 0.999
		1:
			return ORDERS + fposmod(_step / 2.8 + h.number * 0.2, 1.0) * 0.999
	return 0.0


func _show(steps: float, bang: float) -> void:
	_people.visible_instance_count = maxi(hands.size() - away, 0)
	var n: Dictionary[StringName, int] = {&"powder_barrel": 0, &"blast_stone": 0, &"bath_pail": 0}
	var base := Vector3(stack.x, plan.deck, stack.y)
	for i: int in 3:
		_put(n, &"powder_barrel", Transform3D(Basis(Vector3.UP, i * 0.9), base + [Vector3(-0.2, 0, -0.2), Vector3(0.22, 0, -0.16), Vector3(0.0, 0.0, 0.24)][i]))
	for i: int in 4:
		_put(n, &"blast_stone", Transform3D(Basis.IDENTITY, base + [Vector3(0.42, 0.17, 0.3), Vector3(0.42, 0.17, 0.62), Vector3(0.14, 0.17, 0.62), Vector3(0.33, 0.42, 0.5)][i]))
	for i: int in 2:
		_put(n, &"bath_pail", Transform3D(Basis.IDENTITY, base + Vector3(-0.45, 0.16, 0.25 + 0.36 * i)))
	for i: int in maxi(hands.size() - away, 0):
		var h := hands[i]
		var at := _hold(h)
		var look := Color(3 if i % 3 else 1, 1 + (i % 3) * 16 if i % 4 == 1 else 1 + i % 2, i % 6, 0)
		look.a = pose_of(h, bang)
		_people.set_instance_transform(i, at)
		_people.set_instance_custom_data(i, look)
		match h.load:
			Load.KEG:
				_put(n, &"powder_barrel", at * Transform3D(Basis.IDENTITY, CARRY - Vector3(0, 0.1, 0)))
			Load.BALL:
				_put(n, &"blast_stone", at * Transform3D(Basis.IDENTITY, CARRY))
			Load.PAIL:
				_put(n, &"bath_pail", at * pail(clampf(h.since / THROWS, 0.0, 1.0) if h.job == Job.THROW else 0.0))
	for thing: StringName in _things:
		_things[thing].visible_instance_count = n[thing]


## The pail between the two hands of pose 336.
static func pail(t: float) -> Transform3D:
	var back := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.34, 0.5, t))
	var forth := smoothstep(0.34, 0.5, t) * (1.0 - smoothstep(0.75, 1.0, t))
	return Transform3D(Basis(Vector3.RIGHT, 1.5 * forth - 0.3 * back), PAIL_AT + Vector3(0, -0.12 * back + 0.5 * forth, -0.3 * back + 0.22 * forth))


func _put(n: Dictionary[StringName, int], thing: StringName, at: Transform3D) -> void:
	var mm := _things[thing]
	if n[thing] < mm.instance_count:
		mm.set_instance_transform(n[thing], at)
		n[thing] += 1
