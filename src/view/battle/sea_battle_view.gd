class_name SeaBattleView
extends Node3D
## The open sea with its big waves, and what a battle there looks like (SeaBattle): balls in the air, cubes that fly out of the
## planks, smoke, a mast top that goes overboard, and losers who row away. The ships themselves are drawn by FleetView.

const RINGS := 74
const PARTS := 168
const FARTHEST := 1150.0
const SMOKE := 900
const FLASHES := 30
## A mast top: seconds until it has toppled, and until the sea has taken it.
const TOPPLES := 1.5
const FLOATS := 9.0
## Seconds after a ship has given up: the boat is in the water.
const BOAT_AFTER := 3.0
const ROWERS := 4
const PUFFS := 13
## Panes of a stern window, ours and theirs.
const GLASS: Array[Color] = [Color("#ffe3a0"), Color("#a4f07a")]

var cannonade: CannonadeView
var ears: SoundView
## Bangs and hits near the player shake the picture a little (m, fades by itself).
var shake := 0.0
## The guns under one's feet, and hits, push the eye of the player (m, in the world); it comes back by itself.
var kick := Vector3.ZERO
## A mast has come down, or somebody has given up: [what, ship], for BattleMode, which looks at it more slowly.
var moments: Array[Array] = []
var _pushed := Vector3.ZERO
var _sim: Simulation
var _fleet: FleetView
var _battle: SeaBattle
var _sea := MeshInstance3D.new()
var _splinters := Splinters.new()
var _spray := BowSpray.new()
var _white := MultiMesh.new()
var _dark := MultiMesh.new()
var _flash := MultiMesh.new()
var _wounds: Dictionary[int, ShipWounds] = {}
## Of each ball that flies: where it has left its gun.
var _left: Dictionary[int, Vector3] = {}
## [place, tick, number], [place, seconds, number].
var _splashes: Array[Array] = []
var _dust: Array[Array] = []
var _masts: Array[MastTop] = []
var _gave_up: Dictionary[int, float] = {}
var _boats: Dictionary[int, RowBoat] = {}
var _now := 0.0
## The rope of the anchor: where that is (INF = on board), how much of it is out.
var _anchor := Vector2.INF
var _rope := MeshInstance3D.new()
var _rope_end := Vector3.ZERO
var _rope_out := 0.0
var _bitten := false


class MastTop:
	extends RefCounted
	var node: Node3D
	var ship := 0
	var side := 1.0
	var since := 0.0
	var falls := 0.0
	var free := false


class RowBoat:
	extends Node3D
	var from := Vector2.ZERO
	var yaw := 0.0
	var oars: Array[MeshInstance3D] = []
	var crew := MultiMesh.new()
	var since := 0.0


func setup(sim: Simulation, fleet: FleetView) -> void:
	_sim = sim
	_fleet = fleet
	cannonade = fleet.cannonade
	visible = false
	_sea.mesh = sheet()
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sea.custom_aabb = AABB(Vector3(-FARTHEST, -5, -FARTHEST), Vector3(FARTHEST * 2, 10, FARTHEST * 2))
	add_child(_sea)
	_splinters.setup()
	add_child(_splinters)
	_spray.setup()
	add_child(_spray)
	_rope.mesh = BoxMesh.new()
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color("#8d6f45")
	hemp.roughness = 1.0
	_rope.material_override = hemp
	_rope.hide()
	add_child(_rope)
	for one: Array in [[_white, &"smoke_white", SMOKE], [_dark, &"smoke_dark", 60], [_flash, &"flash", FLASHES]]:
		var mm: MultiMesh = one[0]
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = CitizenMeshes.load_of(one[1])
		mm.instance_count = one[2]
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = _splinters.custom_aabb
		add_child(node)
		node.set_meta(&"smoke", true)


## The material people and their things have, which knows how smoke and fire shine.
func dress(look: Material) -> void:
	for node: Node in get_children():
		if node.has_meta(&"smoke"):
			(node as MultiMeshInstance3D).material_override = look


## The sea around a point: rings that grow with the distance, so near waves are smooth and far ones cheap.
static func sheet() -> ArrayMesh:
	var points := PackedVector3Array([Vector3.ZERO])
	var colors := PackedColorArray([Color.WHITE])
	var normals := PackedVector3Array([Vector3.UP])
	var index := PackedInt32Array()
	for r: int in RINGS:
		var k := r / (RINGS - 1.0)
		# evenly at first, then faster and faster
		var far := 1.6 * (r + 1) + (FARTHEST - 1.6 * RINGS) * pow(k, 4.6)
		for p: int in PARTS:
			var a := (p + 0.5 * (r % 2)) * TAU / PARTS
			points.append(Vector3(cos(a) * far, 0, sin(a) * far))
			colors.append(Color.WHITE)
			normals.append(Vector3.UP)
	for p: int in PARTS:
		index.append_array([0, 1 + p, 1 + (p + 1) % PARTS])
	for r: int in RINGS - 1:
		for p: int in PARTS:
			var a := 1 + r * PARTS + p
			var b := 1 + r * PARTS + (p + 1) % PARTS
			var c := a + PARTS
			var d := b + PARTS
			if r % 2:
				index.append_array([a, c, d, a, d, b])
			else:
				index.append_array([a, c, b, b, c, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func begin(battle: SeaBattle) -> void:
	_battle = battle
	visible = true
	if _sea.material_override == null:
		var look := ShaderMaterial.new()
		look.shader = RegionView.WATER_SHADER
		Waves.join(look)
		_sea.material_override = look
	Waves.open(true)
	_fleet.go_to(battle)
	for s: BattleShip in battle.ships:
		var w := ShipWounds.new(_fleet.ship_node(s.id))
		_wounds[s.id] = w
		if _fleet.ship_node(s.id).look is not RavenLook:
			w.paint = ShipPaint.RAVEN if s.boat.corsair else s.boat.dress.get(&"paint", &"")
		_fleet.ship_node(s.id).sway = ShipSway.new(s.hull.half_long)
		# nobody has mended it since the last time
		if s.holes != [[], []]:
			w.dress(s.holes, [[], []])
		w.ragged(s.torn)
		if s.mast_down:
			w.take_top().hide()


func end() -> void:
	_battle = null
	visible = false
	Waves.open(false)
	_fleet.go_to(null)
	_splinters.clear()
	_spray.clear()
	moments.clear()
	_anchor = Vector2.INF
	_rope_out = 0.0
	_rope.hide()
	kick = Vector3.ZERO
	_pushed = Vector3.ZERO
	_wounds.clear()
	_left.clear()
	_splashes.clear()
	_dust.clear()
	_gave_up.clear()
	for m: MastTop in _masts:
		m.node.queue_free()
	_masts.clear()
	for id: int in _boats:
		_boats[id].queue_free()
	_boats.clear()
	shake = 0.0
	cannonade.begin()
	cannonade.finish()
	for mm: MultiMesh in [_white, _dark, _flash]:
		mm.visible_instance_count = 0


## part: how much of the next step is over; middle: where the player is.
func show_at(part: float, delta: float, middle: Vector2) -> void:
	_now += delta
	Waves.roll()
	var level := _fleet.water()
	_sea.position = Vector3(middle.x, level, middle.y)
	shake = maxf(shake - delta * 0.35, 0.0) * exp(-delta * 3.6)
	_pushed += (-kick * 90.0 - _pushed * 11.0) * minf(delta, 0.03)
	kick += _pushed * minf(delta, 0.03)
	for e: Array in _battle.events:
		_happened(e, middle)
	_battle.events.clear()
	cannonade.begin()
	var step := _battle.steps + part
	for b: SeaBattle.Ball in _battle.balls:
		if not b.flies:
			continue
		var from: Vector3 = _left.get(b.id, b.from + Vector3(0, level, 0))
		cannonade.fly(from, Vector3(b.to.x, CannonadeView.height(b.to, level), b.to.y), (step - b.starts) / SeaBattle.STEPS, float(b.takes) / SeaBattle.STEPS, CannonadeView.BIG if b.side == Cannonade.AHEAD else 1.0)
	var time := step / SeaBattle.STEPS
	for i: int in range(_splashes.size() - 1, -1, -1):
		var s := _splashes[i]
		if time - float(s[1]) > Cannonade.SPLASH:
			_splashes.remove_at(i)
		else:
			cannonade.splash(s[0], time - float(s[1]), s[2], s[3])
	for s: BattleShip in _battle.ships:
		if s.hull.bow_gun:
			var wet := _fleet.bow_splash(s.boat, time)
			if wet.w >= 0.0:
				cannonade.splash(Vector3(wet.x, wet.y, wet.z), wet.w / BatteryView.SECOND, 1, CannonadeView.BOW)
	_splinters.step(delta, level)
	for s: BattleShip in _battle.ships:
		var node := _fleet.ship_node(s.id)
		var open := (s.holes[1] as Array).size() - (s.holes[0] as Array).size()
		node.sway.step(delta, s.speed, s.turning, clampf(open / float(BattleShip.HOLES), -1.0, 1.0) * (1.0 - s.health()))
		if s.at.distance_squared_to(middle) < BowSpray.NEAR * BowSpray.NEAR:
			_spray.plough(s.id, node.hull.transform, s.hull.half_long * 0.84, s.hull.half_width, s.speed, level, delta, 1.0 if s == _battle.flagship() else 0.4)
	_spray.step(delta, level)
	_show_rope(delta, level)
	for plop: Array in _splinters.plops:
		_dust.append([plop[0], 0.0, -1])
	_splinters.plops.clear()
	_smoke(delta)
	cannonade.finish()
	for i: int in range(_masts.size() - 1, -1, -1):
		if _masts[i].node.visible and _topple(_masts[i], delta, level):
			_masts[i].node.hide()  # (the rig still knows its sail and its flag)
	for id: int in _gave_up:
		_give_up(id, delta, level)


func _hull(id: int) -> Transform3D:
	return _fleet.ship_node(id).hull.transform


func _hear(what: StringName, at: Vector3, strength := 1.0) -> void:
	if ears:
		ears.play(what, at, strength)


func _happened(e: Array, middle: Vector2) -> void:
	var id: int = e[1]
	match e[0]:
		&"bang":
			var node := _fleet.ship_node(id)
			var gun: int = e[2]
			var side: int = e[3]
			var at := node.hull.transform * node.guns.muzzle(gun, side).origin
			for b: SeaBattle.Ball in _battle.balls:
				if b.from_ship == id and b.gun == gun and b.side == side and b.flies and not _left.has(b.id):
					_left[b.id] = at
			_hear(&"big_boom" if side == Cannonade.AHEAD else &"boom", at)
			if side != Cannonade.AHEAD:
				node.sway.bang(side, node.look.gun_ports().size())
			if id == _battle.flagship().id:
				shake = minf(shake + (0.3 if side == Cannonade.AHEAD else 0.09), 0.42)
				_pushed += (-node.hull.basis.z if side == Cannonade.AHEAD else -node.hull.basis.x * side) * (5.0 if side == Cannonade.AHEAD else 1.1)
		&"splash":
			var to: Vector2 = e[2]
			var at := Vector3(to.x, CannonadeView.height(to, _fleet.water()), to.y)
			_splashes.append([at, _battle.time(), e[3], CannonadeView.BIG if e[4] else 1.0])
			_left.erase(e[3])
			_hear(&"ball_splash", at)
		&"hit":
			_hit(id, e[2], e[3], e[4], e[5], middle)
		&"sail":
			_wounds[id].ragged(_battle.ship(id).torn)
			_hear(&"sail_torn", _hull(id) * (e[2] as Vector3))
		&"mast":
			_break(id)
			moments.append([&"mast", id])
		&"raked":
			var hull := _hull(id)
			var behind := -hull.basis.z.normalized()
			var ship := _battle.ship(id)
			var stern := hull * Vector3((e[2] as Vector3).x * 0.6, ship.hull.stern_rail * 0.62, -ship.hull.half_long)
			_splinters.boards(stern, 7, behind, _way_of(ship), GLASS[1] if ship.boat.corsair else GLASS[0])
			_splinters.boards(stern, 8, behind, _way_of(ship), RavenLook.BONE if ship.boat.corsair else ShipMesh.HULL[1])
		&"ram":
			_crash(id, e[2], e[3], e[4], middle)
		&"struck":
			_gave_up[id] = 0.0
			moments.append([&"struck", id])


func _hit(id: int, side: int, hole: Vector3, opens: bool, ball: int, middle: Vector2) -> void:
	_left.erase(ball)
	var ship := _battle.ship(id)
	var hull := _hull(id)
	var look := _fleet.ship_node(id).look
	var at := hull * Vector3(side * maxf(look.side(hole.y, hole.x), 0.5), hole.y, hole.x)
	var out := (hull.basis.x * side).normalized()
	var way := ship.way()
	var speed := Vector3(way.x, 0, way.y)
	_fleet.ship_node(id).sway.hit(side, hole.x / ship.hull.half_long, hole.z > 0.9)
	if opens:
		_splinters.burst(_wounds[id].open(side, hole), hull, out, speed)
	_splinters.boards(at, 11 if opens else 7, out, speed, RavenLook.WOOD[1] if ship.boat.corsair else ShipMesh.HULL[1])
	_dust.append([at + out * 0.3, 0.0, ball])
	_hear(&"hull_hit", at, 1.0 if opens else 0.7)
	if id == _battle.flagship().id:
		shake = minf(shake + 0.34, 0.75)
		_pushed -= out * 3.2
	elif Vector2(at.x, at.z).distance_to(middle) < 40.0:
		shake = minf(shake + 0.04, 0.3)


static func _way_of(ship: BattleShip) -> Vector3:
	var way := ship.way() + ship.shoved
	return Vector3(way.x, 0, way.y)


## Bow into planks: whatever is there flies, and both ships feel it to the top of their masts.
func _crash(id: int, other: int, side: int, z: float, middle: Vector2) -> void:
	var ship := _battle.ship(other)
	var hull := _hull(other)
	var out := (hull.basis.x * side).normalized()
	var at := hull * Vector3(side * _fleet.ship_node(other).look.side(1.6, z), 1.6, z)
	for i: int in 3:
		_splinters.boards(at + Vector3.UP * (i - 0.5), 14, (out + Vector3.UP * 0.5 * i).normalized(), _way_of(ship) * 0.5, RavenLook.WOOD[i] if ship.boat.corsair else ShipMesh.HULL[1])
		_dust.append([at + Vector3.UP * i * 0.9, 0.0, 77 + i])
		_splashes.append([Vector3(at.x, _fleet.water(), at.z) + out.cross(Vector3.UP) * (i - 1) * 1.6, _battle.time(), i, 1.0])
	_fleet.ship_node(other).sway.hit(side, z / ship.hull.half_long, true)
	_fleet.ship_node(other).sway.hit(side, z / ship.hull.half_long, true)
	_fleet.ship_node(id).sway.hit(side, 1.0, true)
	_hear(&"ram", at)
	moments.append([&"ram", other])
	if id == _battle.flag:
		shake = 0.8
		_pushed += _hull(id).basis.z.normalized() * 6.0


# --- the anchor -------------------------------------------------------------------------------------------------

## It bites there, and the ship of the governor hangs on it by a rope.
func drop_anchor(at: Vector2) -> void:
	_anchor = at
	_rope_out = 0.0
	_bitten = false
	_hear(&"anchor", Vector3(at.x, _fleet.water(), at.y))


func weigh_anchor() -> void:
	_anchor = Vector2.INF


func _show_rope(delta: float, level: float) -> void:
	_rope_out = move_toward(_rope_out, 1.0 if _anchor != Vector2.INF else 0.0, delta * 3.2)
	_rope.visible = _rope_out > 0.02
	if not _rope.visible:
		return
	if _anchor != Vector2.INF:
		_rope_end = Vector3(_anchor.x, level + Waves.height(_anchor.x, _anchor.y) - 0.2, _anchor.y)
	var ship := _battle.flagship()
	var hull := _hull(ship.id)
	var side := 1.0 if (hull.affine_inverse() * _rope_end).x > 0.0 else -1.0
	var from := hull * Vector3(side * _fleet.ship_node(ship.id).look.side(ship.hull.bow_rail * 0.62, ship.hull.half_long * 0.72), ship.hull.bow_rail * 0.62, ship.hull.half_long * 0.72)
	var to := from.lerp(_rope_end, _rope_out)
	if _rope_out >= 1.0 and not _bitten:
		_bitten = true
		for i: int in 2:
			_splashes.append([_rope_end, _battle.time(), 90 + i, CannonadeView.BIG])
	_rope.transform = Transform3D(Basis.looking_at(to - from, Vector3.UP), (from + to) * 0.5) * Transform3D(Basis.from_scale(Vector3(0.17, 0.17, from.distance_to(to))), Vector3.ZERO)


# --- smoke ----------------------------------------------------------------------------------------------------

func _smoke(delta: float) -> void:
	var white := 0
	var dark := 0
	var flashes := 0
	for thing: Array in _fleet.smoke():
		if thing[0] == &"flash":
			if flashes < FLASHES:
				_flash.set_instance_transform(flashes, thing[1])
				flashes += 1
		elif white < SMOKE:
			_white.set_instance_transform(white, thing[1])
			white += 1
	for i: int in range(_dust.size() - 1, -1, -1):
		var d := _dust[i]
		d[1] = float(d[1]) + delta
		var s: float = d[1]
		var small: bool = d[2] == -1
		if s > (0.5 if small else 1.3):
			_dust.remove_at(i)
			continue
		if small:
			for k: int in 5:
				var a := k * TAU / 5.0
				cannonade._drop((d[0] as Vector3) + Vector3(cos(a) * s * 1.1, 2.6 * s - 6.0 * s * s, sin(a) * s * 1.1), 0.16, k)
			continue
		for k: int in 6:
			if white >= SMOKE:
				break
			var a := RegionGenerator.hash01(621, k, d[2]) * TAU
			var far := (1.0 - exp(-s * 3.5)) * lerpf(0.4, 1.7, RegionGenerator.hash01(622, k, d[2]))
			_white.set_instance_transform(white, Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * (0.4 + 0.9 * far) * (1.0 - smoothstep(0.4, 1.3, s))),
				(d[0] as Vector3) + Vector3(cos(a) * far, 0.4 * far + 0.5 * s, sin(a) * far)))
			white += 1
	# a ship that has had a lot smokes a little from its worst hole
	for ship: BattleShip in _battle.ships:
		if ship.health() > 0.62 or _holes(ship).is_empty():
			continue
		var hull := _hull(ship.id)
		var much := 1.0 - ship.health() / 0.62
		for i: int in ceili(PUFFS * (0.4 + 0.6 * much)):
			if dark >= 60:
				break
			var list := _holes(ship)
			var hole: Vector3 = list[i % mini(list.size(), 3)]
			var u := fposmod(_now * 0.24 + i / float(PUFFS) + RegionGenerator.hash01(623, i, ship.id) * 0.05, 1.0)
			var way := ship.way() * u * 3.6
			var from := hull * Vector3(0.0, 2.6, hole.x)
			_dark.set_instance_transform(dark, Transform3D(Basis(Vector3.UP, i * 1.7 + _now * 0.2).scaled(Vector3.ONE * (0.35 + 1.0 * u) * (1.0 - smoothstep(0.55, 1.0, u)) * smoothstep(0.0, 0.1, u)),
				from + Vector3(sin(i * 2.4) * (0.4 + u) - way.x, 6.5 * u, cos(i * 2.4) * (0.4 + u) - way.y)))
			dark += 1
	_white.visible_instance_count = white
	_dark.visible_instance_count = dark
	_flash.visible_instance_count = flashes


static func _holes(ship: BattleShip) -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.append_array(ship.holes[0])
	out.append_array(ship.holes[1])
	return out


# --- a mast -----------------------------------------------------------------------------------------------------

func _break(id: int) -> void:
	var node := _fleet.ship_node(id)
	var top := MastTop.new()
	top.ship = id
	top.side = -1.0 if id % 2 else 1.0
	top.node = _wounds[id].take_top()
	_masts.append(top)
	var at := node.hull.transform * top.node.position
	_splinters.boards(at, 14, Vector3.UP * 0.2, Vector3.ZERO, ShipMesh.MAST)
	_hear(&"mast_breaks", at)


## Over the side, into the water, and after a while under it; true = it is gone.
func _topple(m: MastTop, delta: float, level: float) -> bool:
	m.since += delta
	if not m.free:
		var u := clampf(m.since / TOPPLES, 0.0, 1.0)
		m.node.rotation.z = -m.side * 1.75 * u * u
		m.node.rotation.x = 0.25 * u
		if u >= 1.0:
			m.free = true
			m.node.reparent(self)
		return false
	var at := m.node.position
	var water := level + Waves.height(at.x, at.z)
	if at.y > water + 0.1:
		m.falls += 9.8 * delta
		m.node.position.y = maxf(at.y - m.falls * delta, water)
		if m.node.position.y <= water + 0.1:
			_splashes.append([Vector3(at.x, water, at.z), _battle.time(), 1, 1.0])
			_hear(&"tree_lands", at)
			m.since = 0.0
	else:
		m.node.position.y = water - maxf(m.since - FLOATS * 0.5, 0.0) * 0.45
	m.node.rotation.z = lerp_angle(m.node.rotation.z, -m.side * PI * 0.5, 1.0 - exp(-delta * 2.0))
	return m.since > FLOATS


# --- losers -----------------------------------------------------------------------------------------------------

func gave_up_for(id: int) -> float:
	return _gave_up.get(id, -1.0)


func _give_up(id: int, delta: float, level: float) -> void:
	_gave_up[id] += delta
	var since := _gave_up[id]
	var node := _fleet.ship_node(id)
	var ship := _battle.ship(id)
	if not ship.boat.corsair:
		return
	node.rig.give_up(since)
	# the crew has something better to do than to work the ropes
	node.deserted = since >= BOAT_AFTER
	if since < BOAT_AFTER:
		return
	if not _boats.has(id):
		_boats[id] = _launch(ship)
	var b := _boats[id]
	b.since += delta
	# away from the ship at first, then away from everybody
	var gone := b.since * 1.35 - 1.6 * (1.0 - exp(-b.since))
	var p := b.from + Vector2(sin(b.yaw), cos(b.yaw)) * gone
	var at := Transform3D(Basis(Vector3.UP, b.yaw), Vector3(p.x, level + PortLifeView.BOAT_ABOVE, p.y))
	b.transform = at * PortLifeView.boat_on_waves(at, _now, id)
	var stroke := _now / 1.9 * TAU
	for i: int in b.oars.size():
		var side := -1 if i % 2 else 1
		var oar := Basis(Vector3.UP, (PI if side < 0 else 0.0) - 0.42 * sin(stroke) * side) * Basis(Vector3.BACK, -0.3 - 0.13 * cos(stroke))
		b.oars[i].transform = Transform3D(oar, Vector3(PortMeshes.OAR_AT.x * side, PortMeshes.OAR_AT.y, PortMeshes.OAR_AT.z))
	for i: int in ROWERS:
		var look := Color(3, 1, i, 0) if i else Color(1, 3, 2, 0)
		# one rows, the captain sits at the bow and says nothing, one waves his fist, one explains how it really was
		look.a = [19.0 + fposmod(_now / 1.9, 1.0), 11.0, 17.0 + fposmod(_now / 0.7, 1.0), 188.0 + fposmod(_now / 3.1, 1.0)][i]
		b.crew.set_instance_transform(i, Transform3D(Basis(Vector3.UP, [PI, 0.0, PI + 0.3, 0.6][i]), [PortMeshes.BOAT_SEAT, Vector3(0, 0.33, 0.8), Vector3(0.27, 0.33, -1.1), Vector3(-0.27, 0.33, -1.1)][i]))
		b.crew.set_instance_custom_data(i, look)
	if _fleet.wakes:
		_fleet.wakes.sail(-50 - id, Vector3(p.x, p.y, b.yaw), Vector2(0.6, 1.6), 3.0)


func _launch(ship: BattleShip) -> RowBoat:
	var b := RowBoat.new()
	var away := ship.at - _battle.flagship().at
	var side := 1.0 if WarHull.within(Vector3(ship.at.x + away.x, 0, ship.at.y + away.y), ship.at, ship.yaw).x > 0.0 else -1.0
	var out := Vector2(cos(ship.yaw), -sin(ship.yaw)) * side
	b.from = ship.at + out * (ship.hull.half_width + 1.6)
	b.yaw = atan2(out.x, out.y) + 0.35 * side
	add_child(b)
	var wood := ShaderMaterial.new()
	wood.shader = ShipView.SHADER
	wood.set_shader_parameter("water_y", -50.0)
	var body := MeshInstance3D.new()
	body.mesh = RavenLook.exchanged(PortMeshes.rowboat(false).build(), [[PortMeshes.BLUE, RavenLook.MOSS]])
	body.material_override = wood
	b.add_child(body)
	for i: int in 2:
		var oar := MeshInstance3D.new()
		oar.mesh = PortMeshes.oar()
		oar.material_override = wood
		b.add_child(oar)
		b.oars.append(oar)
	b.crew.transform_format = MultiMesh.TRANSFORM_3D
	b.crew.use_custom_data = true
	b.crew.mesh = PersonMeshes.whole(PersonMeshes.CORSAIR, false, true)
	b.crew.instance_count = ROWERS
	var people := MultiMeshInstance3D.new()
	people.multimesh = b.crew
	var look := ShaderMaterial.new()
	look.shader = CitizensView.SHADER
	people.material_override = look
	people.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6))
	b.add_child(people)
	return b
