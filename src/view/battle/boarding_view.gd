class_name BoardingView
extends Node3D
## What boarding looks like (Boarding): hooks on ropes, two ships that come together, the governor and three volunteers who
## swing over, and a duel with ladles on the deck of the ravens while everybody stands around and cheers.

const ROPES := 4
const MATES := 3
## Governor and captain stand so far apart (m), and the others so far from them.
const APART := 1.72
const RING := Vector2(2.05, 9.0)
## Nobody stands so near to the line from the player to the two.
const IN_VIEW := 1.35
const SHOULDERS := 0.85
## The player looks on from behind the governor: how far off, how steep, and from how much to a side (radians);
## near, and low enough to see under a boom.
const LOOKS := Vector3(3.2, 0.14, 0.85)
## Seconds of a swing on the rope, and how much later the next one comes.
const SWINGS := 1.5
const AFTER := 0.28
const STARS := 6
const BACK := 1.15
## As the shader counts them; by where they come from as the governor sees it (Boarding.From). Everybody has the ladle in the
## hand at +x, so what comes from there comes from the right of who stands opposite.
const GUARD := 342.0
const STROKES: Array[float] = [346.0, 348.0, 344.0]
const PARRIES: Array[float] = [352.0, 354.0, 350.0]
const BONKED := 356.0
const FLIES := 358.0

var board: Boarding
## Where the duel is on their deck (in the space of their hull), and the way from ours to theirs.
var middle := Vector3.ZERO
var facing := Vector3.BACK
## From which side: 1 = the side of the hand that holds the ladle, -1 = the other one.
var looks := 1.0
## The governor: where in the world, and doing what.
var place := Transform3D.IDENTITY
var pose := GUARD
## The ladle is in the hand.
var armed := false
var _fleet: FleetView
var _crews: Dictionary[int, BattleCrew] = {}
var _captain := MultiMesh.new()
var _captain_node := MultiMeshInstance3D.new()
var _gold := MultiMesh.new()
var _gold_node := MultiMeshInstance3D.new()
var _mates := MultiMesh.new()
var _mates_node := MultiMeshInstance3D.new()
var _ropes: Array[MeshInstance3D] = []
var _hooks: Array[MeshInstance3D] = []
var _lines: Array[MeshInstance3D] = []
var _stars := MultiMesh.new()
var _spots: Array[Vector2] = []
var _since := 0.0
## Seconds since the way back began (below 0 = not yet).
var _back := -1.0
var _clock := 0.0
## Our last stroke and parry: seconds ago, and which.
var _struck := 9.0
var _parried := 9.0
var _parry := 0
var _dizzy_us := 0.0
var _dizzy_them := 0.0
## Seconds since the last clack, for the hands that shake.
var clacked := 9.0


func setup(look: Material) -> void:
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color("#a5824f")
	hemp.roughness = 1.0
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#70767d")
	for i: int in ROPES + MATES + 1:
		var rope := MeshInstance3D.new()
		rope.mesh = BoxMesh.new()
		rope.material_override = hemp
		rope.hide()
		add_child(rope)
		(_ropes if i < ROPES else _lines).append(rope)
	for i: int in ROPES:
		var hook := MeshInstance3D.new()
		hook.mesh = _hook()
		hook.material_override = iron
		hook.hide()
		add_child(hook)
		_hooks.append(hook)
	for one: Array in [[_captain, _captain_node, PersonMeshes.whole(PersonMeshes.CORSAIR_CAPTAIN, false, true), 1], [_gold, _gold_node, PersonMeshes.tool(&"gold_ladle"), 1],
			[_mates, _mates_node, PersonMeshes.whole(PersonMeshes.SAILOR, false, true), MATES]]:
		var mm: MultiMesh = one[0]
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = one[2]
		mm.instance_count = one[3]
		var node: MultiMeshInstance3D = one[1]
		node.multimesh = mm
		node.material_override = look
		node.custom_aabb = AABB(Vector3(-4000, -10, -4000), Vector3(9000, 60, 9000))
		node.hide()
		add_child(node)
	_stars.transform_format = MultiMesh.TRANSFORM_3D
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.11
	_stars.mesh = cube
	_stars.instance_count = STARS * 2
	_stars.visible_instance_count = 0
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#ffd44a")
	gold.emission_enabled = true
	gold.emission = Color("#ffb820")
	gold.emission_energy_multiplier = 0.6
	var stars := MultiMeshInstance3D.new()
	stars.multimesh = _stars
	stars.material_override = gold
	stars.custom_aabb = _captain_node.custom_aabb
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stars)


static func _hook() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.05, 0, -0.05), Vector3(0.05, 0.42, 0.05), Color.WHITE)
	for i: int in 4:
		var way := Vector3(cos(i * PI * 0.5), 0, sin(i * PI * 0.5))
		m.beam(Vector3.ZERO, way * 0.24, 0.07, Color.WHITE)
		m.beam(way * 0.24, way * 0.28 + Vector3(0, 0.2, 0), 0.06, Color.WHITE)
	return m.build()


func on() -> bool:
	return board != null


func begin(with: Boarding, fleet: FleetView, crews: Dictionary[int, BattleCrew]) -> void:
	board = with
	_fleet = fleet
	_crews = crews
	_since = 0.0
	_back = -1.0
	_struck = 9.0
	_parried = 9.0
	_dizzy_us = 0.0
	_dizzy_them = 0.0
	_clock = 0.0
	var crew := crews[board.theirs.id]
	_choose_place(crew)
	_spots = _ring(crew)
	# ours first: the nearest places behind their governor are for them
	var mine: Array[Vector2] = []
	var toward := Vector2(-facing.x, -facing.z)
	_spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return (a - _flat()).dot(toward) > (b - _flat()).dot(toward))
	for i: int in mini(MATES, _spots.size()):
		mine.append(_spots[i])
	var rest: Array[Vector2] = _spots.slice(mine.size())
	crew.watch(rest, _flat())
	crew.away = maxi(crew.hands.size() - rest.size(), 0)  # no room: they listen from below
	_spots = mine
	crews[board.ours.id].away = mini(mine.size(), maxi(crews[board.ours.id].hands.size() - 2, 0))
	_captain_node.show()
	_gold_node.show()
	_mates_node.show()
	_mates.visible_instance_count = mine.size()
	# the one at the bow could stand right before our nose
	var bow := _fleet.ship_node(board.theirs.id).look.bow_hand
	var nose := Vector2(bow.x, bow.z)
	var eye := _eye(_flat(), Vector2(facing.x, facing.z), looks)
	if nose.distance_to(Geometry2D.get_closest_point_to_segment(nose, _flat(), eye + (eye - _flat()).normalized())) < IN_VIEW + 0.4:
		_fleet.cleared = board.theirs.id


func end() -> void:
	if board and _crews.has(board.theirs.id):
		_crews[board.theirs.id].watch([] as Array[Vector2], Vector2.ZERO)
		_crews[board.theirs.id].away = 0
	if board and _crews.has(board.ours.id):
		_crews[board.ours.id].away = 0
	board = null
	armed = false
	if _fleet:
		_fleet.cleared = 0
	for node: Node3D in [_captain_node, _gold_node, _mates_node] + _ropes + _hooks + _lines:
		node.hide()
	_stars.visible_instance_count = 0


func _flat() -> Vector2:
	return Vector2(middle.x, middle.z)


## Where two people with ladles have most room, and the one who watches over the shoulder of the governor no mast before them.
func _choose_place(crew: BattleCrew) -> void:
	var plan := crew.plan
	var best := -INF
	var look := _fleet.ship_node(board.theirs.id).look
	middle = Vector3(0, plan.deck, (plan.from + plan.to) * 0.5)
	facing = Vector3.BACK
	var z := plan.from + 1.4
	while z < plan.to - 1.4:
		for x: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
			for way: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(-board.their_side, 0), Vector2(-board.their_side * 0.7, 0.7), Vector2(-board.their_side * 0.7, -0.7)]:
				var c := Vector2(x, z)
				if not plan.is_free(c + way * APART * 0.5) or not plan.is_free(c - way * APART * 0.5) or not plan.is_free(c):
					continue
				var good := -absf(x) * 0.4 - absf(z) * 0.08
				for i: int in 12:
					var a := i * TAU / 12.0
					good += 0.35 if plan.is_free(c + Vector2(cos(a), sin(a)) * 2.4) else 0.0
				if crew.stack != Vector2.INF:
					good -= 6.0 * maxf(2.2 - c.distance_to(crew.stack), 0.0)
				for side: float in [1.0, -1.0]:
					var seen := good + _seen(plan, c, way, side)
					if seen > best:
						best = seen
						middle = Vector3(c.x, look.deck(c.y), c.y)
						facing = Vector3(way.x, 0, way.y)
						looks = side
		z += 0.3


static func _eye(c: Vector2, way: Vector2, side: float) -> Vector2:
	return c - way.rotated(-LOOKS.z * side) * LOOKS.x


## How well the two are seen from there: nothing tall between them and the player, and not from outside the rail, through all
## the ropes there.
func _seen(plan: DeckPlan, c: Vector2, way: Vector2, side: float) -> float:
	var eye := _eye(c, way, side)
	# (from the other side a stroke is not seen quite as well)
	var good := (0.0 if side > 0.0 else -2.5) - 3.0 * maxf(absf(eye.x) - board.theirs.hull.half_width + 0.7, 0.0)
	for i: int in 9:
		for one: float in [-0.5, 0.5]:
			var p := (c + way * APART * one).lerp(eye, i / 9.0)
			good += -3.0 if plan.is_tall(p) else 0.5 if plan.is_free(p) else -1.6 + i * 0.1
	return good


## Places to watch from: around the two, never in the way of the player's look.
func _ring(crew: BattleCrew) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var c := _flat()
	var way := Vector2(facing.x, facing.z)
	var eye := _eye(c, way, looks)
	eye += (eye - c).normalized() * 2.0
	var r := RING.x
	while r <= RING.y:
		var n := floori(r * TAU / SHOULDERS)
		for i: int in n:
			var a := (i + 0.5 * out.size()) * TAU / n
			var to := Vector2(cos(a), sin(a))
			var p := crew.plan.near(c + to * r, 0.3)
			if p == Vector2.INF or p.distance_to(c) < RING.x - 0.25 or crew.stack != Vector2.INF and p.distance_to(crew.stack) < 0.9:
				continue
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, c, eye)) < IN_VIEW + 0.12 * p.distance_to(c):
				continue
			if out.all(func(o: Vector2) -> bool: return o.distance_to(p) >= SHOULDERS):
				out.append(p)
		r += 0.8
	return out


func _hull(id: int) -> Transform3D:
	return _fleet.ship_node(id).hull.transform.orthonormalized()


## What the player does is seen at once.
func struck() -> void:
	_struck = 0.0


func parried(which: int) -> void:
	_parried = 0.0
	_parry = which


func bonk(us: bool) -> void:
	if us:
		_dizzy_us = 1.0
	else:
		_dizzy_them = 1.0


## Head of one of the two, in the world.
func head(us: bool) -> Vector3:
	return (place.origin if us else _hull(board.theirs.id) * (middle + facing * APART * 0.5)) + Vector3(0, 1.75, 0)


func _stand(at: Vector3, way: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), at)


## part: of the next step of the battle.
func step(delta: float, part: float) -> void:
	_since += delta
	_clock += delta
	_struck += delta
	_parried += delta
	clacked += delta
	_dizzy_us = maxf(_dizzy_us - delta, 0.0)
	_dizzy_them = maxf(_dizzy_them - delta, 0.0)
	var ours := _hull(board.ours.id)
	var theirs := _hull(board.theirs.id)
	var look := _fleet.ship_node(board.ours.id).look
	if board.over() and _back < 0.0 and board.since > (14 if board.phase == Boarding.Phase.WON else 2):
		_back = 0.0
	elif _back >= 0.0:
		_back += delta
	_throw_hooks(ours, theirs, look, part)
	# the governor: at the wheel, through the air, on the deck of the ravens, and home the same way
	var wheel := ours * Transform3D(Basis.IDENTITY, look.helm)
	var there := theirs * _stand(middle - facing * APART * 0.5, facing)
	var gone := clampf((board.since + part) * SeaBattle.STEP_SECONDS / SWINGS, 0.0, 1.0) if board.phase == Boarding.Phase.PULL else 0.0 if board.phase == Boarding.Phase.HOOKS else 1.0
	if board.phase == Boarding.Phase.CUT and _since < 3.4:
		gone = 0.0
	var back := smoothstep(0.0, 1.0, _back / BACK) if _back >= 0.0 else 0.0
	armed = gone >= 1.0 and back <= 0.0
	_lines[0].hide()
	if gone <= 0.0 or back >= 1.0:
		place = wheel
		pose = -1.0
	elif gone < 1.0 or back > 0.0:
		var u := gone if back <= 0.0 else 1.0 - back
		place = _through_air(wheel, there, u, _lines[0], back > 0.0)
		pose = FLIES + fposmod(_clock * 0.9, 1.0) * 0.99
	else:
		place = there
		pose = _our_pose()
		if board.phase == Boarding.Phase.DUEL:
			place = _step_about(place, board.move == Boarding.Move.OUCH, 0.35)
	# the others
	for i: int in _spots.size():
		var spot := Vector3(_spots[i].x, middle.y, _spots[i].y)
		var to := middle - spot
		var stands := theirs * _stand(spot, Vector3(to.x, 0, to.z))
		var from := ours * Transform3D(Basis.IDENTITY, Vector3(board.side * (board.ours.hull.half_width - 1.0), look.deck(-1.0), -1.5 + i * 1.5))
		var late := AFTER * (i + 1)
		var w := clampf(((board.since + part) * SeaBattle.STEP_SECONDS - late) / SWINGS, 0.0, 1.0) if board.phase == Boarding.Phase.PULL else 0.0 if board.phase == Boarding.Phase.HOOKS else clampf(1.0 - late / SWINGS + _after_pull(), 0.0, 1.0)
		if board.phase == Boarding.Phase.CUT and _since < 3.4:
			w = 0.0
		var b := smoothstep(0.0, 1.0, (_back - late * 0.5) / BACK) if _back >= 0.0 else 0.0
		var at := stands
		var does := WatchPose.of(_clock, i + 3, board.move, board.over(), true)
		_lines[i + 1].hide()
		if w < 1.0 or b > 0.0:
			var u := w if b <= 0.0 else 1.0 - b
			at = from if u <= 0.0 else _through_air(from, stands, u, _lines[i + 1], b > 0.0) if u < 1.0 else stands
			does = BattleCrew.WAVES + fposmod(_clock * 1.4 + i * 0.3, 1.0) * 0.99 if u <= 0.0 or u >= 1.0 else FLIES + fposmod(_clock * 0.9 + i * 0.3, 1.0) * 0.99
		_mates.set_instance_transform(i, at)
		_mates.set_instance_custom_data(i, Color(1 if i % 2 else 3, 1 + i % 2, i * 2, does))
	# the captain
	var them := theirs * _stand(middle + facing * APART * 0.5, -facing)
	if board.phase == Boarding.Phase.DUEL:
		them = _step_about(them, board.move == Boarding.Move.BONK, 0.4)
	var their_pose := _their_pose(part)
	_captain.set_instance_transform(0, them)
	_captain.set_instance_custom_data(0, Color(1, 1, 4, their_pose))
	_gold.set_instance_transform(0, them)
	_gold.set_instance_custom_data(0, Color(1, 1, 4, their_pose))
	_gold_node.visible = board.phase != Boarding.Phase.WON
	_twinkle()


func _after_pull() -> float:
	return (board.clock * SeaBattle.STEP_SECONDS / SWINGS) if board.phase == Boarding.Phase.DUEL else 1.0


## Nobody stands like a post: a little round each other, and who was hit goes a step back.
func _step_about(at: Transform3D, hit: bool, far: float) -> Transform3D:
	var back := far * sin(board.part() * PI) if hit else 0.0
	at.origin -= at.basis.z * back
	return at


## On the end of a long rope: up over both rails and down on the other deck.
func _through_air(from: Transform3D, to: Transform3D, u: float, line: MeshInstance3D, home: bool) -> Transform3D:
	var e := smoothstep(0.0, 1.0, u)
	var at := from.origin.lerp(to.origin, e) + Vector3(0, 2.3 * sin(u * PI), 0)
	var way := (from.origin - to.origin) if home else (to.origin - from.origin)
	way.y = 0.0
	var high := from.origin.lerp(to.origin, 0.5) + Vector3(0, 15.0, 0)
	line.show()
	_stretch(line, at + Vector3(0, 1.72, 0), high, 0.07)
	return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, 0.5 * cos(u * PI)), at)


static func _stretch(line: MeshInstance3D, a: Vector3, b: Vector3, thick: float) -> void:
	var to := b - a
	if to.length() < 0.05:
		line.hide()
		return
	line.transform = Transform3D(Basis.looking_at(to, Vector3.UP if absf(to.normalized().y) < 0.98 else Vector3.RIGHT), (a + b) * 0.5) * Transform3D(Basis.from_scale(Vector3(thick, thick, to.length())), Vector3.ZERO)


func _throw_hooks(ours: Transform3D, theirs: Transform3D, look: ShipLook, part: float) -> void:
	var fly := clampf((board.since + part) / float(Boarding.FLY), 0.0, 1.0) if board.phase == Boarding.Phase.HOOKS else 1.0
	var holds := not board.over() or board.phase == Boarding.Phase.WON and _back < BACK
	var their_look := _fleet.ship_node(board.theirs.id).look
	for i: int in ROPES:
		_ropes[i].visible = holds
		_hooks[i].visible = holds
		if not holds:
			continue
		var share := (i + 0.5) / ROPES - 0.5
		var z := share * board.ours.hull.half_long * 1.1
		var tz := (share if board.same_way else -share) * board.theirs.hull.half_long * 1.1
		var high: float = look.deck(z) + 1.0
		var their_high: float = their_look.deck(tz) + 0.95
		var from := ours * Vector3(board.side * look.side(high, z), high, z)
		var to := theirs * Vector3(board.their_side * their_look.side(their_high, tz), their_high, tz)
		var u := clampf(fly * 1.35 - 0.11 * i, 0.0, 1.0)
		var at := from.lerp(to, u) + Vector3(0, 3.2 * u * (1.0 - u) * 1.4, 0)
		_ropes[i].show()
		_stretch(_ropes[i], from, at, 0.08)
		_hooks[i].transform = Transform3D(Basis(Vector3.UP, i) * Basis(Vector3.RIGHT, 14.0 * u if u < 1.0 else 0.5), at)


func _our_pose() -> float:
	var rest := GUARD + fposmod(_clock * 0.8, 1.0) * 0.99
	if board.phase == Boarding.Phase.WON:
		return BattleCrew.WAVES + fposmod(_clock * 1.6, 1.0) * 0.99
	if _dizzy_us > 0.0:
		return BONKED + clampf(1.0 - _dizzy_us, 0.0, 0.99)
	if _struck < 0.42:
		return STROKES[1] + lerpf(0.66, 0.99, _struck / 0.42)
	if _parried < 0.8:
		return PARRIES[_parry] + lerpf(0.05, 0.99, _parried / 0.8)
	return rest


func _their_pose(part: float) -> float:
	if board.phase == Boarding.Phase.WON:
		return BONKED + fposmod(board.since * 0.018, 0.8)
	if board.phase == Boarding.Phase.LOST:
		return BattleCrew.WAVES + fposmod(_clock * 1.4, 1.0) * 0.99
	if _dizzy_them > 0.0:
		return BONKED + clampf(1.0 - _dizzy_them, 0.0, 0.99)
	if board.phase != Boarding.Phase.DUEL:
		return GUARD + fposmod(_clock * 0.7, 1.0) * 0.99
	match board.move:
		Boarding.Move.SWING:
			var u := clampf((board.age + part) / board.length(), 0.0, 1.0)
			return STROKES[board.from] + clampf(u * 0.9, 0.0, 0.99)
		Boarding.Move.OPEN:
			# nothing but air before the nose, and the ladle far away
			return BONKED + 0.14 + 0.1 * sin(_clock * 9.0)
		Boarding.Move.WAIT:
			if board.age >= 0 and board.age < 4:
				return STROKES[board.from] + lerpf(0.9, 0.99, board.age / 4.0)
	return GUARD + fposmod(_clock * 0.9, 1.0) * 0.99


func _twinkle() -> void:
	var n := 0
	var won := board.phase == Boarding.Phase.WON
	for us: bool in [true, false]:
		var left := _dizzy_us if us else maxf(_dizzy_them, 0.9 if won else 0.0)
		if left <= 0.0:
			continue
		var at := head(us) + Vector3(0, 0.12, 0)
		for i: int in STARS:
			var a := _clock * 5.0 + i * TAU / STARS
			_stars.set_instance_transform(n, Transform3D(Basis(Vector3.UP, a * 2.0) * Basis(Vector3.RIGHT, 0.8), at + Vector3(cos(a) * 0.42, 0.07 * sin(a * 2.0), sin(a) * 0.42)).scaled_local(Vector3.ONE * minf(left * 2.5, 1.0)))
			n += 1
	_stars.visible_instance_count = n
