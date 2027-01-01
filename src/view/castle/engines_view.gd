class_name EnginesView
extends Node3D
## The guns and engines of the castle at work (EngineModels): arms are wound down, let go and swing out, bolts, stones and one
## cheese fly, barrels burst and straw ravens lose their pots. Also how the crew moves around an engine and the ladder they
## bring along. Everything follows the ticks of the simulation; only the last steps of people are smoothed.

const FAR := 210.0
const SMALL := 120.0
const SECOND := CastleEngine.SECOND
## Seconds from the word to the moment the shot leaves.
const SWING: Array[float] = [0.0, 0.05, 0.14, 0.5]
## A target goes down and comes up in so many ticks.
const RISE := 9.0
const DIVES := 20.0
const STRAW_RAVENS: Array[float] = [-1.3, 0.0, 1.3]
const WALKS := 1.35
## Of somebody walking up there.
const STRIDE := 1.3
const ON_LADDER := 176.0
const LOOKS_OUT := 302.0
const CRANKS := 228.0
const ROLLS := 178.0
const BENDS := 21.0
const JUMPS := 200.0
const EARTH := Color("#8a6a45", 0.0)
## Where people stand at home: [angle from the front, metres from the middle], by kind and rank.
const HOME: Array[Array] = [
	[Vector2(2.5, 1.3), Vector2(-2.3, 1.3), Vector2(3.1, 1.35)],
	[Vector2(2.6, 1.25), Vector2(-2.6, 1.25), Vector2(3.1, 1.3)],
	[Vector2(2.65, 1.6), Vector2(-2.65, 1.6), Vector2(-1.75, 1.6)],
	[Vector2(2.6, 1.85), Vector2(-2.6, 1.85), Vector2(-1.9, 2.0)]]

class Hand:
	extends RefCounted
	var spot := Vector2.ZERO
	var time := 0.0
	var gone := 0.0


var ears: SoundView
var rig: CameraRig
var people: CitizensView
var walls: WallsView
## Called with the id of a person and what they say.
var speak: Callable
## The governor at one: its id, where it is turned to and how far it would shoot, and whether it may.
var governor := -1
var aim := Vector2.ZERO
var clear := true
## Shown while the player looks for a place.
var ghost: CastleEngine
## Drawn with the ring of a chosen engine.
var chosen := -1

var _sim: Simulation
var _clock: SimClock
var _many: Dictionary[StringName, MultiMesh] = {}
var _count: Dictionary[StringName, int] = {}
var _lit: Material
var _ink: Dictionary[StringName, StandardMaterial3D] = {}
var _shots := CannonadeView.new()
var _hands: Dictionary[int, Hand] = {}
var _wound: Dictionary[int, float] = {}
var _faces: Dictionary[int, float] = {}
var _heard: Dictionary[int, int] = {}
var _landed: Dictionary[int, int] = {}
## How far its targets at sea are out of the water.
var _out: Dictionary[int, float] = {}
var _opened := 0
var _last := -1.0


func setup(sim: Simulation, clock: SimClock, lit: Material) -> void:
	_sim = sim
	_clock = clock
	_lit = lit
	add_child(_shots)
	_shots.setup(sim)
	for e: CastleEngine in sim.engines.list.values():
		_heard[e.id] = e.count
		_landed[e.id] = e.count
	refresh()


func now() -> float:
	return _sim.tick + (_clock.alpha() if _clock else 0.0)


func _process(_delta: float) -> void:
	if _sim:
		step(now())


## The battlements before guns.
func refresh() -> void:
	var places: Array[Vector2] = []
	var key := 0
	for e: CastleEngine in _sim.engines.list.values():
		if e.kind <= CastleEngine.Kind.BALLISTA and e.phase != CastleEngine.Phase.WAITS:
			key = hash([key, e.id, e.spot, e.turn])
			places.append(e.at())
	if key == _opened:
		return
	_opened = key
	if walls:
		walls.refresh_at(places + _were)
	_were = places


var _were: Array[Vector2] = []
var _version := -1


func step(time: float) -> void:
	if _version != _sim.engines.version:
		_version = _sim.engines.version
		refresh()
	for what: StringName in _count:
		_count[what] = 0
	_shots.begin()
	var passed := clampf((time - _last) * SECOND, 0.0, 0.5) if _last >= 0.0 else 0.0
	_last = time
	var eye := Vector2(rig.target.x, rig.target.z) if rig else Vector2.INF
	for e: CastleEngine in _sim.engines.list.values():
		var away := eye.distance_to(e.at()) if rig else 0.0
		if away < FAR + rig.distance * 0.3 if rig else true:
			_engine(e, time, passed, away < SMALL)
			_ladder(e)
		_out[e.id] = move_toward(_out.get(e.id, 0.0), 1.0 if governor == e.id or chosen == e.id or e.work and e.work.drill or since(e, time) < 9.0 else 0.0, passed * 0.6)
		_targets(e, time)
		_flight(e, time)
	if ghost:
		_draw_ghost()
	for what: StringName in _many:
		_many[what].visible_instance_count = _count.get(what, 0)
	_shots.finish()
	for id: int in _hands.keys():
		if not _sim.engines.jobs.has(id):
			_hands.erase(id)


func _put(what: StringName, at: Transform3D) -> void:
	if not _many.has(what):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mesh(what)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = _ink.get(what, _lit)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if what in [&"mark", &"no", &"mark_dot", &"no_dot", &"smoke", &"dust", &"flash", &"rope"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var size := _sim.region.size
		node.custom_aabb = AABB(Vector3(-50, -5, -50), Vector3(size + 100, 90, size + 200))
		add_child(node)
		_many[what] = mm
	var n: int = _count.get(what, 0)
	var mm := _many[what]
	if n >= mm.instance_count:
		var old := mm.instance_count
		var kept: Array[Transform3D] = []
		for i: int in old:
			kept.append(mm.get_instance_transform(i))
		mm.instance_count = maxi(8, old * 2)
		for i: int in old:
			mm.set_instance_transform(i, kept[i])
	mm.set_instance_transform(n, at)
	_count[what] = n + 1


func _mesh(what: StringName) -> ArrayMesh:
	match what:
		&"gun":
			return BatteryModels.gun_mesh()
		&"barrel":
			return PracticeView.barrel()
		&"pennant":
			return PracticeView.pennant()
		&"smoke":
			return CitizenMeshes.load_of(&"smoke_white")
		&"flash", &"dust":
			var m := MeshBuilder.new()
			var c := Color("#ffd777", 0.0) if what == &"flash" else EARTH
			m.box(Vector3(-0.5, -0.35, -0.35), Vector3(0.5, 0.35, 0.35), c, true)
			m.box(Vector3(-0.35, -0.5, -0.35), Vector3(0.35, 0.5, 0.35), c, true)
			m.box(Vector3(-0.35, -0.35, -0.5), Vector3(0.35, 0.35, 0.5), c, true)
			return m.build()
		&"mark", &"no":
			_paint(what, Color(1.0, 0.86, 0.42, 0.95) if what == &"mark" else Color(0.93, 0.27, 0.2, 0.9))
			return EngineModels.mesh(&"ring")
		&"mark_dot", &"no_dot":
			_paint(what, Color(1.0, 0.86, 0.42, 0.8) if what == &"mark_dot" else Color(0.93, 0.27, 0.2, 0.7))
			var m := MeshBuilder.new()
			m.box(Vector3(-0.5, -0.5, -0.5), Vector3(0.5, 0.5, 0.5), Color.WHITE, true)
			return m.build()
		&"stave":
			var m := MeshBuilder.new()
			m.box(Vector3(-0.1, -0.5, -0.03), Vector3(0.1, 0.5, 0.03), Color("#9c6636", 0.0), true)
			return m.build()
		&"tuft":
			var m := MeshBuilder.new()
			m.box(Vector3(-0.13, -0.03, -0.03), Vector3(0.13, 0.03, 0.03), EngineModels.STRAW[0], true)
			return m.build()
	return EngineModels.mesh(what)


func _paint(what: StringName, c: Color) -> void:
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.albedo_color = c
	ink.no_depth_test = true
	ink.render_priority = 5
	_ink[what] = ink


# --- an engine ------------------------------------------------------------------------------------------------

## Its last shot that has gone off, or null.
static func last_shot(e: CastleEngine, time: float) -> CastleEngine.Shot:
	for i: int in range(e.shots.size() - 1, -1, -1):
		if e.shots[i].tick <= time:
			return e.shots[i]
	return null


static func since(e: CastleEngine, time: float) -> float:
	var s := last_shot(e, time)
	return (time - s.tick) * SECOND if s else 999.0


## [which round of a drill (-1 = none), share of it up to the shot, share of it after the shot].
static func round_of(e: CastleEngine, time: float) -> Vector3:
	if e.work == null or not e.work.drill or e.work.start < 0 or time < e.work.start:
		return Vector3(-1, 0, 0)
	var t := time - e.work.start
	var every := CastleEngine.ROUND[e.kind]
	var k := floori(t / every)
	if k >= CastleEngine.SHOTS:
		return Vector3(k, 0, 1)
	var v := t - k * every
	var till := float(every - CastleEngine.AFTER)
	return Vector3(k, clampf(v / till, 0.0, 1.0), clampf((v - till) / CastleEngine.AFTER, 0.0, 1.0))


## How far it is wound down, 1 = ready to go off.
func wound(e: CastleEngine, time: float) -> float:
	var s := since(e, time)
	if governor == e.id:
		return smoothstep(0.25, 0.85, s / CastleEngine.RELOAD[e.kind])
	var r := round_of(e, time)
	if r.x >= 0.0 and r.x < CastleEngine.SHOTS and r.z <= 0.0:
		return smoothstep(0.08, 0.55, r.y)
	return 0.0


## The governor has to wait for the next shot: 0 = just gone off, 1 = ready.
func loaded(e: CastleEngine) -> float:
	return clampf(since(e, now()) / CastleEngine.RELOAD[e.kind], 0.0, 1.0)


func _faces_to(e: CastleEngine, time: float) -> float:
	if governor == e.id:
		return aim.x
	var s := last_shot(e, time)
	var r := round_of(e, time)
	if r.x < 0.0 or r.x >= CastleEngine.SHOTS:
		return e.yaw()
	var to := Vector2.INF
	if r.z > 0.0 and s:
		to = s.to
	else:
		for i: int in e.targets.size():
			var j := (i + int(r.x)) % e.targets.size()
			if e.stands(j):
				to = e.target(j)
				break
	if to == Vector2.INF:
		return e.yaw()
	return e.within(atan2(to.x - e.at().x, to.y - e.at().y), 50.0).x


func _engine(e: CastleEngine, time: float, passed: float, near: bool) -> void:
	var turn := _faces_to(e, time)
	var was: float = _faces.get(e.id, turn)
	if absf(wrapf(turn - was, -PI, PI)) > 1.3:
		was = turn
	turn = was + clampf(wrapf(turn - was, -PI, PI), -passed * 0.5, passed * 0.5) if governor != e.id else turn
	_faces[e.id] = turn
	var ground := Transform3D(Basis(Vector3.UP, e.yaw()), Vector3(e.at().x, e.height(), e.at().y))
	var here := Transform3D(Basis(Vector3.UP, turn), ground.origin)
	if e.phase != CastleEngine.Phase.READY:
		var share := 0.0 if e.phase == CastleEngine.Phase.WAITS else e.built / (CastleEngine.BUILD[e.kind] * 2.0)
		if e.phase == CastleEngine.Phase.WAITS:
			_put(&"mark", ground * Transform3D(Basis.from_scale(Vector3.ONE * CastleEngine.ROOM[e.kind]), Vector3(0, 0.06, 0)))
		else:
			_unfinished(e, ground, share)
		return
	var w := wound(e, time)
	var was_wound: float = _wound.get(e.id, 0.0)
	# nobody lets it go without a shot
	w = maxf(w, was_wound - passed * 0.25) if since(e, time) > 2.0 else w
	_wound[e.id] = w
	_hear_shots(e, time, w, was_wound)
	_parts(e, here, ground, w, since(e, time), time)
	if near:
		_props(e, ground)
	if _sim.weather.raining() and e.work == null and governor != e.id:
		_put(StringName("cover_%d" % e.kind), here)
	if governor == e.id:
		_show_aim(e)
	if chosen == e.id:
		_put(&"mark", ground * Transform3D(Basis.from_scale(Vector3.ONE * (CastleEngine.ROOM[e.kind] + 0.3)), Vector3(0, 0.07, 0)))


## All that moves. s: seconds since the last shot.
func _parts(e: CastleEngine, here: Transform3D, ground: Transform3D, w: float, s: float, time: float) -> void:
	var shot := last_shot(e, time)
	match e.kind:
		CastleEngine.Kind.CANNON:
			var back := 0.42 * (1.0 - exp(-s * 16.0)) * (1.0 - smoothstep(0.7, 2.6, s)) if shot and not shot.dry else 0.0
			_put(&"gun", here * Transform3D(Basis(Vector3.RIGHT, -0.05 * back), Vector3(0, 0, -back)))
			if shot and not shot.dry:
				for thing: Array in BatteryView.shot(s / SECOND, shot.tick):
					_put(&"flash" if thing[0] == &"flash" else &"smoke", here * Transform3D(Basis.IDENTITY, Vector3(0, BatteryModels.AXIS + 0.07, BatteryModels.MUZZLE)) * (thing[1] as Transform3D))
		CastleEngine.Kind.BALLISTA:
			_put(&"ballista_foot", ground)
			var top := here * Transform3D(Basis(Vector3.RIGHT, -0.06), EngineModels.TOP)
			_put(&"ballista_top", top)
			var shakes := 0.16 * exp(-s * 6.0) * sin(s * 50.0)
			var a := lerpf(0.22, 0.86, w) + shakes
			for side: int in [-1, 1]:
				var root := Vector3(side * EngineModels.BOW.x, EngineModels.BOW.y, EngineModels.BOW.z)
				_put(&"bow", top * Transform3D(Basis(Vector3.UP, a if side > 0 else PI - a), root))
				var tip := root + Vector3(side * cos(a), 0, -sin(a)) * EngineModels.BOW_LONG
				_rope(top * tip, top * Vector3(0, 0.22, lerpf(tip.z, EngineModels.NUT, w)))
			_put(&"winch", top * Transform3D(Basis(Vector3.RIGHT, w * 14.0), Vector3(0, 0.2, -0.97)))
			if w > 0.05:
				_rope(top * Vector3(0, 0.22, lerpf(EngineModels.BOW.z - 0.2, EngineModels.NUT, w)), top * Vector3(0, 0.22, -0.92))
			if w > 0.93:
				_put(&"bolt", top * Transform3D(Basis.IDENTITY, Vector3(0, 0.23, 0.02)))
		CastleEngine.Kind.MANGONEL:
			_put(&"mangonel_frame", here)
			var a := lerpf(0.16, -1.34, w)
			if s < 2.4:
				var u := minf(s / SWING[e.kind], 1.0)
				a = lerpf(-1.34, 0.2, u * u) if u < 1.0 else 0.16 - 0.4 * exp(-(s - SWING[e.kind]) * 3.0) * absf(sin((s - SWING[e.kind]) * 9.0))
			var arm := here * Transform3D(Basis(Vector3.RIGHT, a), EngineModels.SPOON)
			_put(&"spoon", arm)
			var winch := here * Vector3(0, 0.6, -1.18)
			_put(&"winch", here * Transform3D(Basis(Vector3.RIGHT, w * 16.0).scaled(Vector3(1.5, 1, 1)), Vector3(0, 0.6, -1.18)))
			if w > 0.02 and s > 2.0:
				_rope(winch, arm * Vector3(0, 1.45, 0))
			if w > 0.93 or s < SWING[e.kind]:
				for i: int in CastleEngine.STONES[e.kind]:
					_put(&"stone", arm * Transform3D(Basis(Vector3.UP, i), Vector3(0.11 * cos(i * 1.3), EngineModels.SPOON_LONG + 0.1 + 0.11 * sin(i * 1.3), 0.05 + 0.03 * (i % 2))))
		_:
			_put(&"turntable", ground)
			_put(&"trebuchet_frame", here)
			_throws(e, here, w, s, shot)


func _throws(e: CastleEngine, here: Transform3D, w: float, s: float, shot: CastleEngine.Shot) -> void:
	var a := lerpf(0.06, -2.48, w)
	var hangs := lerpf(9.42, 7.95, smoothstep(0.55, 1.0, w))
	var full := w > 0.95
	var long := EngineModels.SLING
	if s < 9.0 and w < 0.02 or s < SWING[e.kind]:
		var u := minf(s / SWING[e.kind], 1.0)
		if u < 1.0:
			a = lerpf(-2.48, 0.0, u * u)
			hangs = lerpf(1.66, 6.0, pow(u, 1.7))
			full = true
		else:
			var q := s - SWING[e.kind]
			a = 0.06 + 0.42 * exp(-q * 0.55) * sin(q * 2.9)
			hangs = lerpf(6.0, 9.42, 1.0 - exp(-q * 2.2)) + 0.5 * exp(-q * 0.6) * sin(q * 3.3) * smoothstep(0.0, 1.0, q)
	var arm := here * Transform3D(Basis(Vector3.RIGHT, a), EngineModels.AXLE)
	_put(&"beam", arm)
	var end := here.affine_inverse() * (arm * Vector3(0, -EngineModels.SHORT, 0))
	_put(&"weight", here * Transform3D(Basis(Vector3.RIGHT, 0.2 * sin(s * 3.1) * exp(-s * 0.5)), end))
	var tip := here.affine_inverse() * (arm * Vector3(0, EngineModels.LONG + 0.1, 0))
	var pouch := tip + Vector3(0, cos(hangs), sin(hangs)) * long
	pouch.y = maxf(pouch.y, 0.4)
	for side: int in [-1, 1]:
		_rope(here * (tip + Vector3(side * 0.02, 0, 0)), here * (pouch + Vector3(side * 0.16, 0, 0)))
	_put(&"pouch", here * Transform3D(Basis(Vector3.RIGHT, hangs + PI), pouch))
	if full:
		var cheese := shot != null and shot.cheese if s < SWING[e.kind] else e.count % EngineSystem.EVERY_CHEESE == 4
		_put(&"cheese" if cheese else &"big_stone", here * Transform3D(Basis.IDENTITY, pouch + Vector3(0, 0.2, 0)))
		if cheese:
			_steam(here * (pouch + Vector3(0, 0.45, 0)), s)
	_put(&"winch", here * Transform3D(Basis(Vector3.RIGHT, w * 22.0).scaled(Vector3(2.3, 1.1, 1.1)), Vector3(0, 0.8, -1.25)))
	if w > 0.02 and s > SWING[e.kind]:
		_rope(here * Vector3(0, 0.8, -1.25), here * tip)


func _steam(at: Vector3, s: float) -> void:
	for i: int in 4:
		var u := fposmod(s * 0.5 + i * 0.25, 1.0)
		_put(&"smoke", Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * 0.22 * sin(u * PI)), at + Vector3(0.08 * sin(u * 5.0 + i), u * 0.8, 0.06 * cos(i * 2.0))))


func _rope(a: Vector3, b: Vector3) -> void:
	var d := b - a
	if d.length() < 0.02:
		return
	var up := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
	_put(&"rope", Transform3D(Basis.looking_at(-d.normalized(), up) * Basis.from_scale(Vector3(1, 1, d.length())), a))


## It grows part by part.
func _unfinished(e: CastleEngine, at: Transform3D, share: float) -> void:
	if share < 0.95:
		_put(&"timber", at * Transform3D(Basis.from_scale(Vector3.ONE * (1.0 - 0.45 * share)), Vector3(CastleEngine.ROOM[e.kind] * 0.35 * (1.0 if share > 0.2 else 0.0), 0, 0)))
	match e.kind:
		CastleEngine.Kind.CANNON:
			if share > 0.35:
				# it is lifted onto the wall and set down
				_put(&"gun", at * Transform3D(Basis.IDENTITY, Vector3(0, 0.9 * (1.0 - smoothstep(0.35, 0.6, share)), 0)))
		CastleEngine.Kind.BALLISTA:
			if share > 0.2:
				_put(&"ballista_foot", at)
			if share > 0.55:
				_put(&"ballista_top", at * Transform3D(Basis.IDENTITY, EngineModels.TOP))
			if share > 0.8:
				_put(&"bow", at * Transform3D(Basis(Vector3.UP, 0.22), EngineModels.TOP + EngineModels.BOW))
		CastleEngine.Kind.MANGONEL:
			if share > 0.25:
				_put(&"mangonel_frame", at)
			if share > 0.75:
				_put(&"spoon", at * Transform3D(Basis(Vector3.RIGHT, 0.16), EngineModels.SPOON))
		_:
			if share > 0.12:
				_put(&"turntable", at)
			if share > 0.4:
				_put(&"trebuchet_frame", at)
			if share > 0.7:
				_put(&"beam", at * Transform3D(Basis(Vector3.RIGHT, 0.06), EngineModels.AXLE))


## Bolts, stones and grease beside it, as far as there is stone to put them on.
func _props(e: CastleEngine, at: Transform3D) -> void:
	for thing: Array in props(e):
		_put(thing[0], at * Transform3D(Basis(Vector3.UP, thing[2]), thing[1]))


var _laid: Dictionary[int, Array] = {}
var _laid_for := -1


func props(e: CastleEngine) -> Array:
	var key := hash([_sim.engines.version, _sim.walls.version])
	if key != _laid_for:
		_laid_for = key
		_laid.clear()
	if _laid.has(e.id):
		return _laid[e.id]
	var out: Array = []
	var wants: Array[StringName] = _wants(e.kind)
	var taken: Array[float] = []
	for what: StringName in wants:
		for a: float in [1.35, -1.35, 1.8, -1.0, 1.0, -1.8]:
			if taken.any(func(b: float) -> bool: return absf(a - b) < 0.6):
				continue
			var r := CastleEngine.ROOM[e.kind] + 0.42
			var d := e.yaw() + a
			var p := e.at() + Vector2(sin(d), cos(d)) * r
			if _sim.engines.stone(p) != e.floor_cm or _sim.engines.stone(p + Vector2(sin(d), cos(d)) * 0.35) != e.floor_cm or not _free(e, p):
				continue
			taken.append(a)
			out.append([what, Vector3(sin(a) * r, 0, cos(a) * r), a + PI * 0.5])
			break
	_laid[e.id] = out
	return out


static func _wants(kind: int) -> Array[StringName]:
	match kind:
		CastleEngine.Kind.CANNON:
			return [&"basket", &"grease"]
		CastleEngine.Kind.BALLISTA:
			return [&"bolts", &"coil"]
		CastleEngine.Kind.MANGONEL:
			return [&"pile", &"grease"]
	return [&"pile", &"coil"]


func _free(e: CastleEngine, p: Vector2) -> bool:
	var t := _sim.walls.towers.at(e.at())
	if t and not t.solid() and t.place(t.trapdoor()).distance_to(p) < 0.95:
		return false
	for o: CastleEngine in _sim.engines.list.values():
		if o.id != e.id and o.at().distance_to(p) < CastleEngine.ROOM[o.kind] + 0.4:
			return false
	return true


func _ladder(e: CastleEngine) -> void:
	var used := e.work != null and not e.work.crew.is_empty()
	if not used:
		for j: EngineSystem.Job in _sim.engines.jobs.values():
			used = used or j.engine == e.id
	if not used:
		return
	var way := _sim.engines.way_of(e)
	if way == null or way.ladder() < 1:
		return
	var low := way.points[way.ladder() - 1]
	var high := way.points[way.ladder()]
	var flat := Vector3(high.x - low.x, 0, high.z - low.z).normalized()
	# it stands a little away from the wall and ends above it
	var d := high + Vector3(0, 0.7, 0) + flat * 0.05 - low
	var yaw := atan2(flat.x, flat.z)
	var n := maxi(1, roundi(d.length()))
	var tilt := atan2(Vector2(d.x, d.z).length(), d.y)
	var basis_ := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
	for i: int in n:
		_put(&"ladder", Transform3D(basis_ * Basis.from_scale(Vector3(1, d.length() / n, 1)), low + d * i / n))


func _draw_ghost() -> void:
	var at := Transform3D(Basis(Vector3.UP, ghost.yaw()), Vector3(ghost.at().x, ghost.height(), ghost.at().y))
	_parts(ghost, at, at, 0.0, 999.0, 0.0)


# --- shots ------------------------------------------------------------------------------------------------------

func _hear_shots(e: CastleEngine, time: float, w: float, was: float) -> void:
	var at := Vector3(e.at().x, e.height() + 1.0, e.at().y)
	if not _heard.has(e.id):
		_heard[e.id] = e.count
	if e.count != _heard[e.id] and last_shot(e, time) == e.shots[-1]:
		_heard[e.id] = e.count
		var s := e.shots[-1]
		if ears and since(e, time) < 2.0:
			if e.kind == CastleEngine.Kind.CANNON:
				if not s.dry and people:
					people.bangs.append(at)
			else:
				ears.play([&"", &"ballista", &"mangonel", &"trebuchet"][e.kind], at, 1.0 if s.governor else maxf(ears.work_volume(), 0.35))
		if s.dry and e.kind == CastleEngine.Kind.CANNON and speak.is_valid() and e.work and not e.work.crew.is_empty():
			speak.call(e.work.crew[0], "BUUUM!")
	if ears and e.kind != CastleEngine.Kind.CANNON and w > was and floori(w * 4.0) != floori(was * 4.0):
		ears.play(&"winch", at, maxf(ears.work_volume(), 0.3) * 0.8)


## Where the shot leaves it.
func _leaves(e: CastleEngine, to: Vector2) -> Vector3:
	var way := (to - e.at()).normalized()
	var ahead: float = [1.4, 1.0, 0.7, -0.2][e.kind]
	return Vector3(e.at().x + way.x * ahead, e.height() + [0.8, 1.3, 2.3, 7.9][e.kind], e.at().y + way.y * ahead)


func _level(p: Vector2) -> float:
	var x := floori(p.x)
	var z := floori(p.y)
	if _wet(p):
		return CannonadeView.height(p, _sim.region.water_level_m())
	return _sim.region.height_m(clampi(x, 0, _sim.region.size - 1), clampi(z, 0, _sim.region.size - 1))


func _wet(p: Vector2) -> bool:
	var x := floori(p.x)
	var z := floori(p.y)
	return not _sim.region.in_bounds(x, z) or _sim.region.is_water(x, z)


static func arc(kind: int, from: Vector3, to: Vector3, u: float) -> Vector3:
	return from.lerp(to, u) + Vector3(0, 4.0 * Vector2(from.x - to.x, from.z - to.z).length() * CastleEngine.ARCH[kind] * u * (1.0 - u), 0)


func _flight(e: CastleEngine, time: float) -> void:
	for s: CastleEngine.Shot in e.shots:
		if s.dry or s.tick > time:
			continue
		var t := (time - s.tick) * SECOND - SWING[e.kind]
		var falls := e.falls(s)
		for i: int in falls.size():
			var from := _leaves(e, s.to)
			var to := Vector3(falls[i].x, _level(falls[i]), falls[i].y)
			var takes := maxf((e.lands(s) - s.tick) * SECOND - SWING[e.kind], 0.1)
			if t < 0.0:
				continue
			if t < takes:
				var p := arc(e.kind, from, to, t / takes)
				var ahead := arc(e.kind, from, to, minf(t / takes + 0.02, 1.02)) - p
				match e.kind:
					CastleEngine.Kind.CANNON:
						_put(&"ball", Transform3D(Basis.from_scale(Vector3.ONE * 1.7), p))
					CastleEngine.Kind.BALLISTA:
						_put(&"bolt", Transform3D(Basis.looking_at(-ahead.normalized()).scaled(Vector3.ONE * 1.25), p))
					CastleEngine.Kind.MANGONEL:
						_put(&"stone", Transform3D(Basis(Vector3(1, 0.4, 0).normalized(), t * 9.0 + i).scaled(Vector3.ONE * 1.5), p))
					_:
						_put(&"cheese" if s.cheese else &"big_stone", Transform3D(Basis(Vector3.RIGHT.rotated(Vector3.UP, e.yaw()), t * 5.0).scaled(Vector3.ONE * 1.35), p))
						if s.cheese:
							_steam(p + Vector3(0, 0.3, 0), t)
				continue
			_lands(e, s, i, to, t - takes, falls[i])


func _lands(e: CastleEngine, s: CastleEngine.Shot, i: int, to: Vector3, q: float, p: Vector2) -> void:
	if i == 0 and _landed.get(e.id, -1) != s.tick:
		_landed[e.id] = s.tick
		if ears and q < 1.0:
			var hit := e.targets.any(func(t: Array) -> bool: return int(t[3]) >= 0 and absi(int(t[3]) - e.lands(s)) < 2)
			ears.play(&"hull_hit" if hit else &"ball_splash" if _wet(p) else &"thud", to, 0.45 if not s.governor else 0.8)
	if _wet(p):
		_shots.splash(Vector3(to.x, _sim.region.water_level_m(), to.z), q / SECOND, s.tick + i, [0.8, 0.45, 0.5, 1.15][e.kind])
		return
	# earth flies up
	if q < 1.5:
		for k: int in (12 if e.kind != CastleEngine.Kind.BALLISTA else 5):
			var a := RegionGenerator.hash01(61, k, s.tick + i) * TAU
			var v := lerpf(0.6, 2.3, RegionGenerator.hash01(62, k, s.tick + i))
			var y := (2.0 + 2.6 * RegionGenerator.hash01(63, k, s.tick)) * q - 4.9 * q * q * 0.5
			if y > -0.1:
				_put(&"dust", Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * 0.34 * (1.0 - q / 1.6)), to + Vector3(cos(a) * v * q, y, sin(a) * v * q)))
	# and what flew stays there for a while
	var stays := 1.0 - smoothstep(9.0, 10.0, q)
	if stays > 0.0:
		var what: StringName = [&"ball", &"bolt", &"stone", &"cheese" if s.cheese else &"big_stone"][e.kind]
		var lies := Basis.looking_at(-(to - _leaves(e, s.to)).slide(Vector3.UP).normalized()) * Basis(Vector3.RIGHT, 0.55) if e.kind == CastleEngine.Kind.BALLISTA else Basis.IDENTITY
		_put(what, Transform3D(lies.scaled(Vector3.ONE * 1.2 * stays), to + Vector3(0, 0.25 if e.kind == CastleEngine.Kind.BALLISTA else 0.08, 0)))


# --- targets ------------------------------------------------------------------------------------------------------

func _targets(e: CastleEngine, time: float) -> void:
	if e.phase != CastleEngine.Phase.READY:
		return
	for i: int in e.targets.size():
		var p := e.target(i)
		if rig and p.distance_to(Vector2(rig.target.x, rig.target.z)) > FAR + rig.distance * 0.3:
			continue
		var what: int = e.targets[i][2]
		var hit: int = e.targets[i][3]
		var t := (time - hit) * SECOND if hit >= 0 and hit <= time else -1.0
		var back := smoothstep(EngineSystem.BACK - RISE, EngineSystem.BACK, time - hit) if t >= 0.0 else 1.0
		var yaw := atan2(p.x - e.at().x, p.y - e.at().y)
		if what == CastleEngine.Target.DUMMY:
			_dummy(Transform3D(Basis(Vector3.UP, yaw + 0.3 * sin(i * 2.0)), Vector3(p.x, _level(p), p.y)), t, back, e.id * 7 + i, false)
			continue
		if _out[e.id] <= 0.0:
			continue
		var deep := 3.4 * (1.0 - smoothstep(0.0, 1.0, _out[e.id])) + 2.9 * (1.0 - smoothstep(DIVES * 0.5, DIVES, _ship_near(p)))
		var level := _level(p) - deep
		var rock := Basis(Vector3.RIGHT, 0.07 * sin(time * SECOND * 1.3 + i)) * Basis(Vector3.FORWARD, 0.06 * sin(time * SECOND * 1.05 + i * 2.0))
		if what == CastleEngine.Target.BARREL:
			if t >= 0.0 and t < 2.2:
				_bursts(Vector3(p.x, level, p.y), t, hit + i)
			if t < 0.0 or back > 0.0:
				var at := Transform3D(rock.scaled(Vector3.ONE * 0.8), Vector3(p.x, level - 2.9 * (1.0 - back), p.y))
				_put(&"barrel", at)
				_put(&"pennant", at * Transform3D(Basis(Vector3.UP, 0.5 + 0.2 * sin(time * 0.7 + i)), Vector3(0, PracticeView.POLE - 0.4, 0)))
			continue
		var tips := 0.35 * exp(-t * 0.7) * sin(t * 4.0) if t >= 0.0 else 0.0
		var raft := Transform3D(Basis(Vector3.UP, yaw) * rock * Basis(Vector3.RIGHT, tips), Vector3(p.x, level, p.y))
		_put(&"raft", raft)
		if e.id % 3 == 0:
			if t < 0.0 or t < 1.6 or back > 0.0:
				var falls := smoothstep(0.0, 0.7, t) * 1.5 * (1.0 - back) if t >= 0.0 else 0.0
				_put(&"cut_ship", raft * Transform3D(Basis(Vector3.RIGHT, falls), Vector3(0, -2.5 * (1.0 - back) if t > 1.6 else 0.0, 0.1)))
			continue
		for k: int in 3:
			_dummy(raft * Transform3D(Basis(Vector3.UP, [-0.25, 0.0, 0.2][k]), Vector3(STRAW_RAVENS[k], 0.12, 0.15 * (k % 2))), t, back, e.id * 11 + k, true)


## A straw raven; t: seconds since it was hit, -1 = it stands. At sea it flies into the water.
func _dummy(at: Transform3D, t: float, back: float, id: int, sea: bool) -> void:
	var r := RegionGenerator.hash01(51, id, 3)
	if t < 0.0:
		_put(&"straw_raven", at)
		_put(&"pot", at * Transform3D(Basis(Vector3.UP, r * TAU) * Basis(Vector3.FORWARD, 0.12), Vector3(0, 1.74, 0)))
		return
	# straw everywhere
	if t < 1.6:
		for k: int in 9:
			var a := RegionGenerator.hash01(52, k, id) * TAU
			var v := lerpf(0.8, 2.6, RegionGenerator.hash01(53, k, id))
			_put(&"tuft", Transform3D(Basis(Vector3.UP, a + t * 4.0) * Basis(Vector3.FORWARD, t * 6.0), at.origin + Vector3(cos(a) * v * t, 1.2 + 2.6 * t - 3.2 * t * t, sin(a) * v * t)))
	if back > 0.0:
		_put(&"straw_raven", at * Transform3D(Basis(Vector3.RIGHT, (1.0 - back) * 1.5), Vector3(0, -2.0 * (1.0 - back) if sea else 0.0, 0)))
		if back > 0.9:
			_put(&"pot", at * Transform3D(Basis(Vector3.UP, r * TAU), Vector3(0, 1.74, 0)))
		return
	var side := (r - 0.5) * 2.0
	if sea:
		var y := 0.6 + 4.2 * t - 4.9 * t * t
		if y > -1.2:
			_put(&"straw_raven", at * Transform3D(Basis(Vector3.RIGHT, t * (3.0 + r)) * Basis(Vector3.FORWARD, side * t), Vector3(side * 1.6 * t, y - 0.6, 2.4 * t)))
	else:
		_put(&"straw_raven", at * Transform3D(Basis(Vector3.RIGHT, smoothstep(0.0, 0.55, t) * 1.45), Vector3.ZERO))
	# the pot takes its own way
	var high := 1.75 + 5.0 * t - 4.9 * t * t
	var floor_ := -1.5 if sea else 0.03
	if high > floor_ or not sea:
		var flies := minf(t, 1.3)
		_put(&"pot", at * Transform3D(Basis(Vector3.RIGHT, flies * 9.0 if high > floor_ else 2.9), Vector3(side * 1.1 * flies, maxf(high, floor_), 1.9 * flies)))


func _bursts(at: Vector3, t: float, id: int) -> void:
	for k: int in 12:
		var a := k * TAU / 12.0 + RegionGenerator.hash01(91, k, id)
		var out := lerpf(1.2, 3.4, RegionGenerator.hash01(92, k, id)) * t
		var y := 0.4 + lerpf(3.5, 7.0, RegionGenerator.hash01(93, k, id)) * t - 4.9 * t * t
		_put(&"stave", Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, t * (5.0 + k % 4) if y > 0.0 else PI * 0.5), at + Vector3(cos(a) * out, maxf(y, 0.0) - maxf(t - 1.5, 0.0) * 2.0, sin(a) * out)))


func _ship_near(p: Vector2) -> float:
	var best := 999.0
	if _sim.harbour.ship:
		var pose := _sim.harbour.ship.pose(_sim.tick)
		best = Vector2(pose.x, pose.y).distance_to(p)
	for boat: Boat in _sim.fleet.boats.values():
		if boat.phase != Boat.Phase.AWAY and boat.phase != Boat.Phase.MOORED:
			var pose := boat.pose(_sim.tick)
			best = minf(best, Vector2(pose.x, pose.y).distance_to(p) - _sim.fleet.def_of(boat.kind).half_long)
	return best


# --- the governor aims ----------------------------------------------------------------------------------------------

## A dotted line through the air and a ring where it falls.
func _show_aim(e: CastleEngine) -> void:
	var to := e.at() + Vector2(sin(aim.x), cos(aim.x)) * aim.y
	var from := _leaves(e, to)
	var end := Vector3(to.x, _level(to) + 0.25, to.y)
	for i: int in range(1, 22):
		_put(&"mark_dot" if clear else &"no_dot", Transform3D(Basis.from_scale(Vector3.ONE * 0.16), arc(e.kind, from, end, i / 22.0)))
	_put(&"mark" if clear else &"no", Transform3D(Basis.from_scale(Vector3.ONE * (CastleEngine.REACH[e.kind] + CastleEngine.SPREAD[e.kind] * 0.7)), end))


# --- the crew ----------------------------------------------------------------------------------------------------------

func works(c: Citizen) -> bool:
	return c.act == Citizen.Act.ENGINE and c.walk == null and _sim.engines.jobs.has(c.id) and _sim.engines.jobs[c.id].came >= 0 and _sim.engines.list.has(_sim.engines.jobs[c.id].engine)


## [place and direction, pose] of somebody on the way up, at an engine, or on the way down.
func look(c: Citizen, time: float) -> Array:
	var j := _sim.engines.jobs[c.id]
	var e := _sim.engines.list[j.engine]
	var h: Hand = _hands.get(c.id)
	if h == null:
		h = Hand.new()
		h.spot = HOME[e.kind][mini(j.rank, 2)]
		h.time = time
		_hands[c.id] = h
	var way := _sim.engines.way_of(e)
	if way == null:
		return [Vector4(e.at().x, e.height(), e.at().y, e.yaw()), 0.0]
	var gone := _sim.engines.climbed(j, way, time)
	if gone < way.long - 0.02:
		h.time = time
		return _on_the_way(e, h, way, gone, j.leaves >= 0)
	return _at_it(c, e, j, h, time)


## Somebody with a rag and grease (Garrison.Does.TEND): up, round the engine from place to place, and down again.
func tending(e: CastleEngine, way: CastleWay, since: float, left: float, travel: int) -> Array:
	var r := (HOME[e.kind][0] as Vector2).y
	# [where, what, which way]
	var behind := r + (0.55 if e.kind == CastleEngine.Kind.CANNON else 0.2)
	var places: Array[Array] = [[HOME[e.kind][0], BatteryView.RUB, INF], [Vector2(PI, behind), BatteryView.KNEEL, INF], [HOME[e.kind][1], BatteryView.RUB, INF], [Vector2(-1.9, r), BatteryView.KNEEL, INF]]
	if e.kind == CastleEngine.Kind.CANNON:
		places.append([Vector2(1.0, 1.2), BatteryView.RAM, 0.0])
	# who kneels needs room for their boots: no place with a breastwork right behind it
	places = places.filter(func(a: Array) -> bool:
		var d := e.yaw() + (a[0] as Vector2).x
		var boots := e.at() + Vector2(sin(d), cos(d)) * ((a[0] as Vector2).y + 0.6)
		return float(a[1]) != BatteryView.KNEEL or _sim.engines.stone(boots) == e.floor_cm)
	if minf(since, left) < travel:
		var h := Hand.new()
		h.spot = HOME[e.kind][0]
		return _on_the_way(e, h, way, minf(since, left) * way.long / travel, left < since) + [Basis.IDENTITY]
	const STAYS := 7.0
	const GOES := 2.2
	var t := (since - travel) * SECOND
	var last := (left - travel) * SECOND
	var n := floori(t / STAYS)
	var u := clampf((fposmod(t, STAYS) - STAYS + GOES) / GOES, 0.0, 1.0)
	var here := places[n % places.size()]
	var next := places[(n + 1) % places.size()]
	if last < GOES:
		# back to where the way down begins
		if u > 0.0:
			here = next
		next = places[0]
		u = 1.0 - last / GOES
	elif last < GOES * 2.0:
		u = 0.0
	var a: Vector2 = here[0]
	var b: Vector2 = next[0]
	var turn := wrapf(b.x - a.x, -PI, PI)
	var far := Vector2(turn * r, b.y - a.y).length()
	if u > 0.0 and far > 0.1:
		var at := _world(e, Vector2(a.x + turn * u, lerpf(a.y, b.y, u)))
		return [Vector4(at.x, at.y, at.z, e.yaw() + a.x + turn * u + signf(turn) * PI * 0.5), 1.0 + fposmod(far * u / STRIDE, 1.0) * 0.998, Basis.IDENTITY]
	var at := _world(e, a)
	return [Vector4(at.x, at.y, at.z, e.yaw() + (a.x + PI if float(here[2]) == INF else float(here[2]))), float(here[1]) + fposmod(t * 0.5, 1.0) * 0.998, Basis.IDENTITY]


func _world(e: CastleEngine, spot: Vector2) -> Vector3:
	var a := e.yaw() + spot.x
	# a trebuchet has a floor of its own
	var up := EngineModels.FLOOR if e.kind == CastleEngine.Kind.TREBUCHET and spot.y < 2.1 and (e.phase == CastleEngine.Phase.READY or e.built > CastleEngine.BUILD[e.kind] * 0.25) else 0.0
	return Vector3(e.at().x + sin(a) * spot.y, e.height() + up, e.at().y + cos(a) * spot.y)


func _on_the_way(e: CastleEngine, h: Hand, way: CastleWay, gone: float, down: bool) -> Array:
	var left := gone
	for i: int in range(1, way.points.size()):
		var a := way.points[i - 1]
		var b := way.points[i]
		var long := a.distance_to(b)
		if left > long and i < way.points.size() - 1:
			left -= long
			continue
		var u := clampf(left / maxf(long, 0.01), 0.0, 1.0)
		if i == way.points.size() - 1:
			b = _world(e, h.spot)
		var p := a.lerp(b, u)
		var flat := Vector2(b.x - a.x, b.z - a.z)
		if way.parts[i] > 0 and absf(b.y - a.y) > 1.0:
			if way.parts[i] == 1:
				p -= Vector3(flat.normalized().x, 0, flat.normalized().y) * 0.22
			return [Vector4(p.x, p.y, p.z, atan2(flat.x, flat.y) if flat.length() > 0.1 else e.yaw()), ON_LADDER + fposmod(gone / 0.7, 1.0) * 0.998]
		if down:
			flat = -flat
		return [Vector4(p.x, p.y, p.z, atan2(flat.x, flat.y)), 1.0 + fposmod(gone / STRIDE, 1.0) * 0.998]
	return [Vector4(way.points[-1].x, way.points[-1].y, way.points[-1].z, 0.0), 0.0]


func _at_it(c: Citizen, e: CastleEngine, j: EngineSystem.Job, h: Hand, time: float) -> Array:
	var what := _does(e, j.rank, time, c.id)
	var to: Vector2 = what[0]
	var passed := clampf((time - h.time) * SECOND, 0.0, 1.0)
	h.time = time
	# round it, never through it
	var turn := wrapf(to.x - h.spot.x, -PI, PI)
	var far := Vector2(turn * h.spot.y, to.y - h.spot.y).length()
	if far > 0.12:
		var part := minf(passed * WALKS * (1.0 if far < 2.5 else 1.5) / far, 1.0)
		h.spot += Vector2(turn, to.y - h.spot.y) * part
		h.gone += far * part
		if far * (1.0 - part) > 0.1:
			var p := _world(e, h.spot)
			var yaw := e.yaw() + h.spot.x + signf(turn) * PI * 0.5
			return [Vector4(p.x, p.y, p.z, yaw), (15.0 if what.size() > 3 else 1.0) + fposmod(h.gone / STRIDE, 1.0) * 0.998]
	var at := _world(e, h.spot)
	var looks: float = what[2]
	return [Vector4(at.x, at.y, at.z, e.yaw() + (h.spot.x + PI if looks == INF else looks)), what[1]]


## [where (HOME), pose, direction from the front (INF = to the engine), anything more = with a load in the arms].
func _does(e: CastleEngine, rank: int, time: float, id: int) -> Array:
	var home: Vector2 = HOME[e.kind][mini(rank, 2)]
	var sec := time * SECOND
	var beat := func(pose: float, rate: float) -> float: return pose + fposmod(sec * rate + id * 0.37, 1.0) * 0.998
	if e.work == null:
		return [home, 0.0, 0.0]
	if not e.work.drill:
		var turn := floori((time + id * 9) / 26.0)
		var spot := Vector2([1.9, -1.9, 2.7, -2.5, 1.5][(turn + rank * 2) % 5], home.y)
		return [spot, beat.call(CitizensView.SLEDGE, 0.66) if turn % 3 else beat.call(BatteryView.KNEEL, 0.5), INF]
	var r := round_of(e, time)
	if r.x < 0.0:
		return [home, beat.call(BatteryView.RUB, 0.5) if rank == 0 else beat.call(float(Idling.HIPS), 0.2), INF]
	if r.x >= CastleEngine.SHOTS:
		return [home, beat.call(JUMPS if (rank + e.drills) % 2 else BatteryView.CLAPS, 1.2), INF]
	if r.z > 0.0:
		var s := last_shot(e, time)
		if s and time > e.lands(s) + 1.0 and e.targets.any(func(t: Array) -> bool: return int(t[3]) >= 0 and absi(int(t[3]) - e.lands(s)) < 2):
			return [home, beat.call(JUMPS if rank == 1 else BatteryView.CLAPS, 1.4), 0.0]
		if e.kind == CastleEngine.Kind.CANNON and rank == 0 and r.z < 0.5 and s and not s.dry:
			return [home, beat.call(BatteryView.HAT, 0.8), 0.0]
		return [home, beat.call(BatteryView.SPYGLASS if rank == 0 else LOOKS_OUT, 0.25), 0.0]
	var q := r.y
	match e.kind:
		CastleEngine.Kind.CANNON:
			if rank == 0:
				if q < 0.16:
					return [Vector2(1.9, 0.95), beat.call(BatteryView.RUB, 0.6), INF]
				if q < 0.52:
					return [Vector2(1.0, 1.2), beat.call(BatteryView.RAM, 0.6), 0.0]
				if q < 0.74:
					return [Vector2(2.95, 1.35), beat.call(BatteryView.PEEK, 0.3), INF]
				return [Vector2(2.35, 1.25), beat.call(BatteryView.LIGHTS, 0.4), INF]
			if q < 0.3:
				return [Vector2(-1.5, 1.15), beat.call(BENDS, 0.45), INF]
			if q < 0.72:
				return [Vector2(-2.0, 1.1), beat.call(BatteryView.PULL, 0.5), INF]
			return [Vector2(-2.5, 1.4), beat.call(BatteryView.EARS, 0.5), 0.0]
		CastleEngine.Kind.BALLISTA:
			if q < 0.57:
				return [Vector2(2.72 if rank == 0 else -2.72, 1.12), CRANKS + fposmod(sec * 0.9, 1.0) * 0.998, INF]
			if rank == 1:
				return [Vector2(-1.9, 0.95), beat.call(BENDS, 0.5) if q < 0.75 else beat.call(LOOKS_OUT, 0.25), INF if q < 0.75 else 0.0]
			return [Vector2(PI, 1.3), beat.call(BatteryView.PEEK, 0.3), 0.0]
		CastleEngine.Kind.MANGONEL:
			if q < 0.57 and rank < 2:
				return [Vector2(2.56 if rank == 0 else -2.56, 1.42), CRANKS + fposmod(sec * 0.8, 1.0) * 0.998, INF]
			if rank == 2:
				if q < 0.52:
					return [Vector2(-1.55, 1.5), beat.call(BENDS, 0.4), 1.5]
				if q < 0.78:
					return [Vector2(-2.75, 1.75), beat.call(BENDS, 0.4), INF, 1]
				return [Vector2(-2.1, 1.65), beat.call(BatteryView.EARS, 0.5), 0.0]
			if rank == 0:
				return [Vector2(2.3, 1.7), beat.call(BatteryView.PULL, 0.25), INF]
			return [Vector2(-2.6, 1.7), beat.call(BatteryView.EARS, 0.5), 0.0]
	if q < 0.57 and rank < 2:
		return [Vector2(2.52 if rank == 0 else -2.52, 1.6), CRANKS + fposmod(sec * 0.7, 1.0) * 0.998, INF]
	if rank == 2:
		if q < 0.7:
			return [Vector2(lerpf(-1.5, -2.35, smoothstep(0.25, 0.65, q)), 1.75), beat.call(ROLLS, 0.5), INF]
		return [Vector2(-1.9, 2.1), beat.call(BatteryView.EARS, 0.5), 0.0]
	if rank == 0:
		return [Vector2(2.3, 2.05), beat.call(BatteryView.PULL, 0.25), INF]
	return [Vector2(-2.6, 2.05), beat.call(LOOKS_OUT, 0.25), 0.0]
