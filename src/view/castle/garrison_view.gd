class_name GarrisonView
extends Node3D
## Life in the castle as one sees it: where soldiers stand, climb and sit (Garrison says what they do), and everything there
## that moves: dummies that take their blows, arrows, the crank of the well, the kettle, the evening fire, the flag over the
## keep, and a gull with its own ideas about push-ups. All of it follows the ticks of the simulation.

const OUTFITS: Array[StringName] = [PersonMeshes.RECRUIT, PersonMeshes.RECRUIT_HELMET, PersonMeshes.PADDED, PersonMeshes.SOLDIER, PersonMeshes.CASTLE_SERGEANT, PersonMeshes.ARCHER, PersonMeshes.GUNNER, PersonMeshes.VETERAN]
const D := Garrison.Does
const FAR := 190.0
## Seconds of a tick, as far as gestures are concerned.
const SECOND := 0.29
const STRIDE := 1.3
const ON_LADDER := 176.0
const PUSHUP := 360.0
const CARDS := 362.0
const SPOON := 364.0
const WHET := 366.0
const RINGS := 368.0
const SHINES := 370.0
const CARRIES := 15.0
const HANGS := 66.0
const BENDS := 21.0
## Seconds of one pull at the bell rope.
const PULL := 1.7
## The chapel bell is the one of the harbour, played slower.
const BELL_SOUND := &"chapel_bell"
const CRANKS := 228.0
const DRUM := 78.0
const FLAT := 23.0
const SITS := 11.0
## Fencing, as against the Ravens: two cuts, one from above, and how each is caught.
const CUTS: Array[float] = [344.0, 346.0, 348.0]
const CATCHES: Array[float] = [350.0, 352.0, 354.0]
const READY := 342.0
const BOUT := 1.5
const STROKE_TIME := 1.25
const SHOT := 5.6
const LOOSE := 0.72
const FLIGHT := 0.4
## One up and down, and how far the shoulders are from the feet (m).
const PUSH := 1.9
const SHOULDER := 1.1
const LIGHTS := 4
const T := CourtyardModels.TOP
const BUCKET_LOW := 0.25
const BUCKET_HIGH := 1.28

var rig: CameraRig
var people: CitizensView
var buildings: BuildingsView
var engines: EnginesView

var _sim: Simulation
var _clock: SimClock
var _lit: Material
var _many: Dictionary[StringName, MultiMesh] = {}
## Metres between two who hand over.
const ROOM := 1.05
## Who has come to a place where somebody still stands: how far behind them (1 = a step), and when that was.
var _aside: Dictionary[int, Vector2] = {}
var _count: Dictionary[StringName, int] = {}
var _lamps: Array[OmniLight3D] = []
var _flags: Dictionary[int, MeshInstance3D] = {}
## Who does what in which building now: [building, what, number of the place] and since when (ticks).
var _here: Dictionary[Vector3i, float] = {}
var _people: Dictionary[Vector3i, int] = {}
var _burns: Dictionary[int, float] = {}
## The stroke of each bell that was heard last.
var _rung: Dictionary[int, int] = {}
## What is in the bowl of each seat (kind of soup, ticks since it came): the kettle may hold another soup by now.
var _served: Dictionary[Vector2i, Vector2] = {}
var _seconds := 0.0
var torches := TorchesView.new()
var _drummed := false
var _marched := false
var _last := -1.0


func setup(sim: Simulation, clock: SimClock, lit: Material) -> void:
	_sim = sim
	add_child(torches)
	torches.setup(sim, lit)
	_clock = clock
	_lit = lit
	for i: int in LIGHTS:
		var light := OmniLight3D.new()
		light.light_color = Color("#ffae5a")
		light.omni_range = 9.0
		light.visible = false
		light.shadow_enabled = false
		add_child(light)
		_lamps.append(light)


func now() -> float:
	return _sim.tick + (_clock.alpha() if _clock else 0.0)


static func sits_on(pose: float) -> bool:
	return pose >= SITS and pose < SITS + 1.0 or InnWork.sits(pose) or pose >= CARDS and pose < WHET + 2.0 or pose >= SHINES and pose < SHINES + 2.0 or pose >= ArmouryWork.MIRROR and pose < ArmouryWork.MIRROR + 2.0 or pose >= WatchView.POLISH and pose < WatchView.POLISH + 1.5


static func tool_of(outfit: StringName, pose: float) -> StringName:
	var wood := outfit in [PersonMeshes.RECRUIT, PersonMeshes.RECRUIT_HELMET, PersonMeshes.PADDED]
	if outfit == PersonMeshes.ARCHER or outfit == PersonMeshes.GUNNER:
		var bow := outfit == PersonMeshes.ARCHER
		match floori(pose / 2.0) * 2:
			284, 286, 292:
				return &"bow_rest" if bow else &"sponge_rest"
			288, 290:
				return &"bow_lamp" if bow else &"sponge_lamp"
			294:
				return &"bow_rest" if bow else &"spear_lean"
			366:
				return &"fletch" if bow else &"sword_whet"
	if pose >= BatteryView.HAT and pose < BatteryView.LAST + 2.0:
		return BatteryView.tool_of(pose)
	match floori(pose / 2.0) * 2:
		208:
			return &"lamp_pole"
		284, 286, 292:
			return &"spear_wood" if wood else &"spear"
		288, 290:
			return &"spear_lamp"
		294:
			return &"spear_lean"
		296, 342, 344, 346, 348, 350, 352, 354:
			return &"wood_sword" if pose < 300.0 else &"wood_sword_only"
		298:
			return &"wood_sword_only"
		300:
			return &"shield_rag"
		362:
			return &"cards"
		364:
			return &"spoon"
		366:
			return &"sword_whet"
		370:
			return &"boot_rag"
		374:
			return &"helmet_rag"
		162:
			return &"smith_hammer"
		108:
			return &"scraper"
		186:
			return &"fiddle"
		62:
			return &"bow_arrow" if fposmod(pose, 2.0) < 0.995 else &"bow"
		78:
			return &"drum"
	if pose >= InnWork.PONDER and pose < InnWork.BOWL:
		return &"mug" if InnWork.lifts(pose) else &""
	if pose >= TavernWork.STORY and pose < TavernWork.STORY + 2.0:
		return &"mug" if TavernWork.lifts(pose) else &""
	return &""


## Somebody of the castle on a way over the ground: armed they march, at night with a lamp.
static func goes(g: Garrison, c: Citizen, steps: float) -> float:
	if not g.soldiers.has(c.id) or g.rank_of(c) < 1:
		return 1.0 + steps * 0.998
	return WatchView.patrol(g._sim.watch.is_night(), steps, 0.0)


## Already there, or on the way up or in; before that they walk like everybody.
func works(c: Citizen) -> bool:
	if c.act != Citizen.Act.SOLDIER or c.walk != null:
		return false
	var p: Garrison.Post = _sim.garrison.posts.get(c.id)
	return p != null and p.came >= 0 and _sim.garrison.spots().has(p.key)


## Nobody stands in the air where a roof has been taken away to look inside.
func hides(c: Citizen) -> bool:
	var p := _sim.garrison.posts[c.id]
	if p.does != D.TERRACE or buildings == null:
		return false
	return buildings.is_open(_sim.garrison.spots()[p.key].building)


## [where and which way, the pose, how they lie].
func look(c: Citizen, time: float, tall := 1.0) -> Array:
	var p := _sim.garrison.posts[c.id]
	var s := _sim.garrison.spots()[p.key]
	var travel := _sim.garrison.travel(s)
	var since := clampf(time - p.came, 0.0, p.ends - p.came)
	var left := p.ends - p.came - since
	if s.does == D.RELIEF or s.does == D.DRILL:
		return _on_parade(c, s, time)
	if s.does == D.TORCH:
		return _with_torches(s, p, time)
	if s.building:
		return _in_building(c, p, s, since, left, travel, tall)
	if s.does == D.TEND and engines and _sim.engines.list.has(s.engine):
		return engines.tending(_sim.engines.list[s.engine], s.way, since, left, travel)
	var way := s.way
	if way and minf(since, left) < travel:
		return _up_there(c, way, minf(since, left) * way.long / travel, left < since, p.does)
	if s.does == D.HANG or s.does == D.UNPEG:
		return _with_washing(s, p, time)
	var t := (since - travel) * SECOND
	if s.does == D.PATROL and way:
		# the far end of the round
		var end := way.points[-1]
		var on := end - way.points[-2]
		return [Vector4(end.x, end.y, end.z, atan2(on.x, on.z) + 0.5 * sin(t * 0.4)), _watch(c, p, s, t), Basis.IDENTITY]
	if s.does == D.POST:
		return _posted(c, p, s, time, t)
	return [Vector4(s.at.x, s.height, s.at.y, atan2(s.out.x, s.out.y) + 0.25 * sin(t * 0.21 + c.id)), _watch(c, p, s, t), Basis.IDENTITY]


## Where the next one waits: behind, or beside where there is no room behind.
func _step_aside(s: Garrison.Spot) -> Vector2:
	var out := s.out.normalized()
	if s.foot >= 0 and s.way == null:
		return -out * ROOM
	for way: Vector2 in [-out, out.orthogonal(), -out.orthogonal(), out]:
		if _sim.engines.stone(s.at + way * (ROOM + 0.25)) == roundi(s.height * 100.0):
			return way * ROOM
	return -out * 0.7


## Where the player wants somebody. When the next one comes, they stand behind the first, both salute, and then take the place.
func _posted(c: Citizen, p: Garrison.Post, s: Garrison.Spot, time: float, t: float) -> Array:
	var first := true
	var two := false
	var g := _sim.garrison
	for id: int in g.posts:
		var o := g.posts[id]
		if id != c.id and o.key == p.key and o.came >= 0 and time >= o.came + g.travel(s) and time < o.ends - g.back(s):
			two = true
			first = first and p.came < o.came
	var was: Vector2 = _aside.get(c.id, Vector2(0.0 if first else 1.0, time))
	var behind := move_toward(was.x, 0.0 if first else 1.0, clampf(time - was.y, 0.0, 2.0) * SECOND * 0.9)
	_aside[c.id] = Vector2(behind, time)
	var at := s.at + _step_aside(s) * behind
	var yaw := atan2(s.out.x, s.out.y)
	if two:
		var towards := _step_aside(s) * (1.0 if first else -1.0)
		return [Vector4(at.x, s.height, at.y, atan2(towards.x, towards.y)), WatchView.SALUTE + fposmod(t / 7.0, 1.0) * 0.998, Basis.IDENTITY]
	if behind > 0.02:
		return [Vector4(at.x, s.height, at.y, yaw), 1.0 + fposmod(behind, 1.0) * 0.998, Basis.IDENTITY]
	return [Vector4(at.x, s.height, at.y, yaw + 0.25 * sin(t * 0.21 + c.id)), _watch(c, p, s, t), Basis.IDENTITY]


## At the changing of the guard; whoever has just come takes the last step to their place.
func _on_parade(c: Citizen, s: Garrison.Spot, time: float) -> Array:
	var relief := _sim.garrison.relief
	var drill := _sim.garrison.drill
	var how := ReliefShow.look(s.index, relief.clock(time) * ReliefShow.SECOND, c.id) if s.does == D.RELIEF else DrillShow.look(s.index, drill.clock(time) * SECOND, c.id, c.id == drill.odd)
	var at := relief.place(how[0])
	var came := clampf((time - _sim.garrison.posts[c.id].came) * SECOND / 1.2, 0.0, 1.0)
	if came < 1.0:
		at = Walk.centre(s.foot, _sim.region.size).lerp(at, came)
	var along := Vector2(GuardRelief.WAYS[relief.ground.z])
	var dir := (along * cos(how[1] as float) + Vector2(-along.y, along.x) * sin(how[1] as float))
	return [Vector4(at.x, _floor(at), at.y, atan2(dir.x, dir.y)), how[2], Basis.IDENTITY]


func _floor(at: Vector2) -> float:
	return people._smooth_ground(at) if people else _sim.castle_ways.ground(_sim.region.index(floori(at.x), floori(at.y)))


## Along the battlements with the pole: a stop at every torch, and at the end down by the nearest way.
func _with_torches(s: Garrison.Spot, p_: Garrison.Post, time: float) -> Array:
	var since := time - p_.came
	var left := maxf(p_.ends - time, 0.0)
	var gone := _sim.garrison.on_round(s, maxf(since, 0.0))
	var walk := s.way
	var back := left * CastleTorches.BRISK < gone.x and gone.y < 0.0
	if s.home and since >= _sim.garrison.travel(s) + p_.lasts:
		walk = s.home
		back = true
		gone.x = s.home.long
	if back:
		gone.x = minf(left * CastleTorches.BRISK, gone.x)
	var way := walk.at(gone.x)
	var p: Vector3 = way[0]
	var dir: Vector3 = way[1]
	var flat := Vector2(dir.x, dir.z)
	if gone.y >= 0.0:
		var torch := _sim.garrison.torches.list[int(s.marks[int(gone.y)].y)]
		var to := Vector2(torch.at.x - p.x, torch.at.z - p.z)
		# a step nearer, as far as the pole needs it, and back again
		var near := to.normalized() * maxf(to.length() - 0.72, 0.0) * smoothstep(0.0, 0.2, gone.z) * (1.0 - smoothstep(0.84, 1.0, gone.z))
		return [Vector4(p.x + near.x, p.y, p.z + near.y, atan2(to.x, to.y)), HarbourWork.lighting(gone.z), Basis.IDENTITY]
	if int(way[2]) > 0 and absf(dir.y) > 1.0:
		if int(way[2]) == 1:
			p -= Vector3(flat.normalized().x, 0, flat.normalized().y) * 0.22
		return [Vector4(p.x, p.y, p.z, atan2(flat.x, flat.y)), ON_LADDER + fposmod(gone.x / 0.7, 1.0) * 0.998, Basis.IDENTITY]
	if back:
		flat = -flat
	return [Vector4(p.x, p.y, p.z, atan2(flat.x, flat.y)), 1.0 + fposmod(gone.x / STRIDE, 1.0) * 0.998, Basis.IDENTITY]


## Pegging it out, or taking it in.
func _with_washing(s: Garrison.Spot, _p: Garrison.Post, time: float) -> Array:
	var l := _sim.garrison.laundry.of(s)
	var yaw := atan2(s.out.x, s.out.y)
	if l == null or l.n == 0:
		return [Vector4(s.at.x, s.height, s.at.y, yaw), 0.0, Basis.IDENTITY]
	return [Vector4(s.at.x, s.height, s.at.y, yaw), LaundryWork.pose(_out(l, time) * l.all(), l.n, s.does == D.UNPEG), Basis.IDENTITY]


## How much of a rope is out at this (not whole) tick.
func _out(l: CastleLaundry.Line, time: float) -> float:
	var g := _sim.garrison
	for p: Garrison.Post in g.posts.values():
		var s: Garrison.Spot = g.spots().get(p.key)
		if s and p.came >= 0 and p.does in [D.HANG, D.UNPEG] and s.index == l.key and l.n and _sim.tick >= p.came + g.travel(s) and _sim.tick < p.ends - g.back(s):
			return clampf(l.share + (time - _sim.tick) / (l.all() * CastleLaundry.TICKS) * (1.0 if p.does == D.HANG else -1.0), 0.0, 1.0)
	return l.share


func _washing(time: float) -> void:
	var g := _sim.garrison
	var frozen := _sim.calendar.season(_sim.tick) == 3
	for i: int in g.laundry.lines.size():
		var l := g.laundry.lines[i]
		if rig and rig.target.distance_to(l.from) > FAR * 1.4 + rig.distance * 0.3:
			continue
		var share := _out(l, time)
		var basket := share > 0.0
		var alone := true
		var at := Transform3D(Basis(Vector3.UP, atan2(l.flat().x, l.flat().y) + 0.12), Vector3(l.stand.x, l.floor_, l.stand.y) + Vector3(l.flat().y, 0, -l.flat().x) * 0.06 + Vector3(l.flat().x, 0, l.flat().y) * 0.56)
		for id: int in g.posts:
			var p := g.posts[id]
			var s: Garrison.Spot = g.spots().get(p.key)
			if s == null or p.came < 0 or not p.does in [D.HANG, D.UNPEG] or s.index != l.key:
				continue
			alone = false
			var travel := g.travel(s)
			var since := time - p.came
			var left := p.ends - time
			if since >= travel and left >= g.back(s):
				basket = true
			elif s.way and (p.does == D.HANG and since < travel or p.does == D.UNPEG and left < travel and share <= 0.0):
				# in the arms, on the head of the ladder it goes ahead
				var c: Citizen = _sim.population.citizens.get(id)
				var who: Vector4 = look(c, time)[0]
				var turn := Basis(Vector3.UP, who.w)
				_put(&"wash_basket", Transform3D(turn, Vector3(who.x, who.y + 0.86, who.z) + turn * Vector3(0, 0, 0.42)))
		if basket:
			_put(&"wash_basket", at)
		LaundryWork.draw(self, l, share, _seconds, i == 0, frozen, alone)


## The gull in the row, and the drum.
func _parade(time: float) -> void:
	var relief := _sim.garrison.relief
	var drum := false
	if relief.is_on():
		var t := relief.clock(time) * ReliefShow.SECOND
		if t > -6.0 and t < ReliefShow.LONG + 2.0 and (rig == null or rig.target.distance_to(Vector3(relief.middle().x, rig.target.y, relief.middle().y)) < FAR):
			var how := ReliefShow.gull(t)
			var at := relief.place(how[0])
			var along := Vector2(GuardRelief.WAYS[relief.ground.z])
			var dir := along * cos(how[1] as float) + Vector2(-along.y, along.x) * sin(how[1] as float)
			_put(&"gull", Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)) * Basis(Vector3.RIGHT, how[3] as float), Vector3(at.x, _floor(at) + float(how[2]), at.y)))
			for p: Garrison.Post in _sim.garrison.posts.values():
				var s: Garrison.Spot = _sim.garrison.spots().get(p.key)
				if p.came >= 0 and p.does == D.RELIEF and s and s.index == GuardRelief.DRUMMER:
					drum = ReliefShow.drums(t) and t < ReliefShow.LONG
		if drum and not _drummed and people and people.ears:
			var at := relief.place(GuardRelief.DRUMS)
			people.ears.play(&"guard_drum", Vector3(at.x, _floor(at) + 1.0, at.y), maxf(people.ears.work_volume(), 0.3))
	_drill(time)
	_drummed = drum


func _drill(time: float) -> void:
	var drill := _sim.garrison.drill
	var ground := _sim.garrison.relief
	if not drill.is_on() or not _sim.garrison.posts.values().any(func(p: Garrison.Post) -> bool: return p.does == D.DRILL and p.came >= 0):
		_marched = false
		return
	var t := drill.clock(time) * SECOND
	var mid := ground.middle()
	if t < -6.0 or t > DrillShow.LONG + 2.0 or rig and rig.target.distance_to(Vector3(mid.x, rig.target.y, mid.y)) > FAR:
		return
	var how := DrillShow.gull(t, not drill.has_odd())
	var at := ground.place(how[0])
	var along := Vector2(GuardRelief.WAYS[ground.ground.z])
	var dir := along * cos(how[1] as float) + Vector2(-along.y, along.x) * sin(how[1] as float)
	_put(&"gull", Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)) * Basis(Vector3.RIGHT, how[3] as float), Vector3(at.x, _floor(at) + float(how[2]), at.y)))
	var marches := DrillShow.drums(t)
	if marches and not _marched and people and people.ears:
		people.ears.play(&"guard_drum", Vector3(mid.x, _floor(mid) + 1.0, mid.y), maxf(people.ears.work_volume(), 0.3))
	_marched = marches


func _up_there(c: Citizen, way: CastleWay, gone: float, down: bool, does: int) -> Array:
	var at := way.at(gone)
	var p: Vector3 = at[0]
	var dir: Vector3 = at[1]
	var flat := Vector2(dir.x, dir.z)
	var washes := does == D.HANG or does == D.UNPEG
	var armed := _sim.garrison.rank_of(c) >= 1 and not washes
	if int(at[2]) > 0 and absf(dir.y) > 1.0:
		if int(at[2]) == 1:
			p -= Vector3(flat.normalized().x, 0, flat.normalized().y) * 0.22
		return [Vector4(p.x, p.y, p.z, atan2(flat.x, flat.y)), ON_LADDER + fposmod(gone / 0.7, 1.0) * 0.998, Basis.IDENTITY]
	if down:
		flat = -flat
	var steps := fposmod(gone / STRIDE, 1.0)
	var pose := WatchView.patrol(_sim.watch.is_night(), steps, 0.0) if armed or does == D.PATROL else 1.0 + steps * 0.998
	if does == D.HANG and not down or does == D.UNPEG and down:
		pose = CARRIES + steps * 0.998
	return [Vector4(p.x, p.y, p.z, atan2(flat.x, flat.y)), pose, Basis.IDENTITY]


## Standing guard: mostly still, now and then a look far out, a greeting, and at night the lamp goes up. One in six nods off.
func _watch(c: Citizen, p: Garrison.Post, s: Garrison.Spot, t: float) -> float:
	var night := _sim.watch.is_night()
	var slot := floori(t / 7.0)
	var u := fposmod(t / 7.0, 1.0) * 0.998
	var dice := absi(hash(Vector3i(c.id, slot, p.key))) % 100
	if absi(hash(Vector2i(c.id, p.came))) % 6 == 0 and slot >= 3 and slot < 6 and s.does != D.PATROL:
		return WatchView.DOZE + clampf((t - 21.0) / 21.0, 0.0, 0.998)
	if night and dice < 45:
		return WatchView.LAMP_UP + u
	if (s.does == D.GATE or s.does == D.POST and s.way == null) and dice < (35 if s.does == D.GATE else 18):
		return WatchView.SALUTE + u
	if dice < 62 and s.does != D.GATE and not night:
		return WatchView.FAR_LOOK + u
	return WatchView.ATTENTION + u


# --- within the buildings ----------------------------------------------------------------------------------

## The way from the door and the place, in the space of the building: [points, yaw at the end].
static func path(does: int, index: int) -> Array:
	var points: Array[Vector3] = []
	var yaw := 0.0
	match does:
		D.WELL:
			points = [Vector3(1.24, T, 1.2), Vector3(1.24, T, 0.62)]
			yaw = PI
		D.SOUP, D.CARDS:
			var x := -2.45 + (index % 4) * 0.95
			var back := index >= 4 if does == D.SOUP else index >= 2
			if does == D.CARDS:
				x = -2.45 + (index % 2) * 0.95
			else:
				points = [Vector3(2.45, T, 1.15)]
			if back:
				points.append_array([Vector3(1.5, T, 1.1), Vector3(1.5, T, -1.42), Vector3(x, T, -1.42), Vector3(x, T, -CourtyardModels.BENCHES + 0.02)] as Array[Vector3])
			else:
				points.append_array([Vector3(x, T, 1.45), Vector3(x, T, CourtyardModels.BENCHES - 0.02)] as Array[Vector3])
				yaw = PI
		D.FIRE:
			var log_ := CourtyardModels.log_at(index if index < 4 else 2)
			var along := Vector3(log_.z, 0, -log_.x).normalized()
			var seat := log_ + along * (0.0 if index in [0, 1, 3] else -0.42 if index == 2 else 0.42)
			points = [Vector3(0, T, 2.1), Vector3(0, T, 1.15)]
			var to := atan2(seat.x, seat.z)
			var n := maxi(1, ceili(absf(to) / 0.5))
			for i: int in range(1, n + 1):
				points.append(Vector3(sin(to * i / n) * 1.12, T, cos(to * i / n) * 1.12))
			points.append(Vector3(seat.x, T, seat.z))
			yaw = atan2(-seat.x, -seat.z)
		D.DUMMY:
			var d := CourtyardModels.DUMMIES[index]
			points = [Vector3(0.3, T, 3.4), Vector3(0.0, T, -0.2), d + Vector3(0.05, 0, 1.14)]
			yaw = PI
		D.BOW:
			var z := CourtyardModels.TARGETS[index].z
			points = [Vector3(0.3, T, 3.5), Vector3(-0.6, T, z), Vector3(-3.3, T, z)]
			yaw = PI * 0.5
		D.SPAR:
			points = [Vector3(0.3, T, 3.4), Vector3(0.9, T, 0.2), CourtyardModels.RING + Vector3(-0.72 if index == 0 else 0.72, 0, 0)]
			if index == 1:
				points.insert(2, CourtyardModels.RING + Vector3(0.1, 0, 1.3))
			yaw = PI * 0.5 if index == 0 else -PI * 0.5
		D.PUSHUPS:
			points = [Vector3(0.3, T, 3.4), Vector3(-0.1, T, 0.1)]
			yaw = PI
		D.SHARPEN:
			points = [Vector3(0.3, T, 3.4), Vector3(-3.4, T, 0.1), CourtyardModels.STONE_AT + Vector3(0.55, 0, -0.1), CourtyardModels.STONE_AT + Vector3(0.02, 0, -0.33)]
			yaw = 0.6
		D.FLETCH:
			points = [Vector3(0.3, T, 3.4), Vector3(-2.3, T, 2.05), CourtyardModels.FLETCHER + Vector3(0.45, 0, 0), CourtyardModels.FLETCHER + Vector3(0.06, 0, 0)]
			yaw = PI * 0.5
		D.TEACH:
			points = [Vector3(0.3, T, 3.4), Vector3(-0.9, T, 2.1), Vector3(-2.2, T, -0.25)]
			yaw = PI
		D.ROYAL:
			var f := KeepModels.FLOOR
			var up := KeepModels.ROYAL
			points = [Vector3(-1.0, 0.05, 5.6), Vector3(-1.0, f, 2.9), Vector3(-1.0, f, 0.55), Vector3(-4.3, f, 0.5), Vector3(-4.6, f, 0.8), Vector3(-4.6, up, 0.7), Vector3(-3.4, up, -0.4), Vector3(-2.7, up, -3.3)]
		D.DRUM:
			points = [Vector3(-1.0, 0.05, 5.6), Vector3(-1.0, KeepModels.FLOOR, 2.9), Vector3(0.35, KeepModels.FLOOR, 2.15)]
		D.POLISH:
			points = [Vector3(0.4, 0.05, 5.7), Vector3(0.62, 0.05, 3.5)]
		D.NAP:
			points = [Vector3(1.0, 0.05, 5.5), Vector3(3.0, 0.05, 5.5)]
			yaw = PI * 0.5
		D.TERRACE, D.MAP:
			var f := KeepModels.FLOOR
			points = [Vector3(-1.0, 0.05, 5.6), Vector3(-1.0, f, 2.9), Vector3(-1.0, f, 0.55), Vector3(1.9, f, 0.55)]
			if does == D.MAP:
				var t := KeepModels.TABLE
				if index == 0:
					points.append_array([Vector3(1.9, f, -0.8), Vector3(t.position.x - 0.32, f, -0.8)] as Array[Vector3])
					yaw = PI * 0.5
				else:
					points.append_array([Vector3(1.9, f, 2.2), Vector3(5.1, f, 2.0), Vector3(5.1, f, -0.9), Vector3(t.end.x + 0.32, f, -0.9)] as Array[Vector3])
					yaw = -PI * 0.5
			else:
				var h := KeepModels.HATCH
				var top := KeepModels.TERRACE
				points.append_array([Vector3(1.9, f, -3.2), Vector3(h.x, f, -3.75), Vector3(h.x, top, h.z + 0.3), Vector3(4.2, top, -2.6)] as Array[Vector3])
				if index == 0:
					points.append_array([Vector3(4.4, top, 1.6), Vector3(5.35, top, 2.6)] as Array[Vector3])
					yaw = PI * 0.5
				else:
					points.append_array([Vector3(3.2, top, 1.0), Vector3(2.9, top, 3.85)] as Array[Vector3])
		D.BUNK:
			# the lower beds fill first
			var f := CastleHouseModels.FLOOR
			var x := CastleHouseModels.BUNKS[index % 4] + 0.3
			points = [Vector3(-2.5, 0.14, 4.75), Vector3(-2.5, f, 3.6), Vector3(-2.5, f, -1.35), Vector3(x, f, -1.45), Vector3(x, f, -1.8)]
			if index >= 4:
				points.append(Vector3(x, f + CastleHouseModels.BEDS[1] - 0.2, -1.84))
			yaw = 0.0
		D.BOOTS:
			var f := CastleHouseModels.FLOOR
			var x := 2.9 + 1.15 * index
			points = [Vector3(-2.5, 0.14, 4.75), Vector3(-2.5, f, 3.6), Vector3(-2.5, f, -1.45), Vector3(1.7, f, -1.55), Vector3(2.0, f, -1.95), Vector3(x, f, -1.95), Vector3(x, f, CastleHouseModels.BENCH.position.y + 0.12)]
			yaw = PI
		D.WASH:
			points = [Vector3(1.1, T, 4.9), Vector3(1.25, T, 1.3), Vector3(2.1, T, CastleHouseModels.LINE_Z + 0.5)]
			yaw = PI
		D.DINNER:
			points = window_way()
			var x: float = CastleHouseModels.TABLES[1 - floori(index / 4.0)] + (-0.55 if index % 2 == 0 else 0.55)
			if index % 4 < 2:
				points.append_array([Vector3(1.7, T, 1.5), Vector3(x, T, 1.5), Vector3(x, T, CastleHouseModels.TABLE_Z - 0.73)] as Array[Vector3])
			else:
				points.append_array([Vector3(1.0, T, 2.3), Vector3(0.9, T, 4.2), Vector3(x, T, 4.25), Vector3(x, T, CastleHouseModels.TABLE_Z + 0.73)] as Array[Vector3])
				yaw = PI
		D.PEW:
			var f := CastleHouseModels.FLOOR
			@warning_ignore("integer_division")
			var z := CastleHouseModels.PEWS[index / 4]
			var x: float = [0.92, -0.92, 1.68, -1.68][index % 4]
			points = [Vector3(0.1, 0.14, 5.5), Vector3(0.35, f, 4.4), Vector3(0.3, f, 2.2), Vector3(0, f, 1.5), Vector3(0, f, z - 0.45), Vector3(x, f, z - 0.45), Vector3(x, f, z)]
			yaw = PI
		D.BELL:
			var f := CastleHouseModels.FLOOR
			points = [Vector3(0, 0.14, 5.5), Vector3(0, f, 4.4), Vector3(-0.45, f, 3.15)]
		D.GRIND, D.DENTS, D.MIRROR, D.SHAFT, D.BALLS:
			return ArmouryWork.way(does, index)
		D.ENLIST:
			points = [Vector3(-1.0, 0.05, 5.6)]
			yaw = PI
	return [points, yaw]


## Up to the window where the bowls are.
static func window_way() -> Array[Vector3]:
	return [Vector3(CastleHouseModels.HATCH_X, T, 3.9), Vector3(CastleHouseModels.HATCH_X, T, 1.95)]


## The whole way from the door of a building to a place in it, in the space of the building.
func _way_in(b: Building, s: Garrison.Spot) -> Array:
	var all := path(s.does, s.index)
	var points: Array[Vector3] = all[0]
	var door := Walk.centre(s.foot, _sim.region.size)
	var out := BuildingModels.place(b).affine_inverse() * Vector3(door.x, _sim.castle_ways.ground(s.foot), door.y)
	points.insert(0, BuildingModels.at(b, out))
	return all


## Somebody asleep, or in the chapel, has left helmet and apron at the door.
func undressed(c: Citizen) -> bool:
	if c.act != Citizen.Act.SOLDIER or c.walk:
		return false
	var p: Garrison.Post = _sim.garrison.posts.get(c.id)
	return p != null and p.came >= 0 and p.does in [D.BUNK, D.PEW, D.ROYAL, D.MIRROR] and now() > p.came + 6.0


func _in_building(c: Citizen, p: Garrison.Post, s: Garrison.Spot, since: float, left: float, travel: int, tall: float) -> Array:
	var b: Building = _sim.buildings.buildings[s.building]
	var all := _way_in(b, s)
	var points: Array[Vector3] = all[0]
	if minf(since, left) < travel:
		var way := CastleWay.new()
		for q: Vector3 in points:
			way.add(q)
		var gone := minf(since, left) * way.long / travel
		var at := way.at(gone)
		var q: Vector3 = at[0]
		var dir: Vector3 = at[1]
		if absf(dir.y) > 2.0 and Vector2(dir.x, dir.z).length() < 1.0:
			return _placed(b, q, atan2(dir.x, dir.z), ON_LADDER + fposmod(gone / 0.7, 1.0) * 0.998)
		if dir.y > 1.0 or dir.y < -1.0:
			# steps, not a slope
			q.y += 0.04
		if left < since:
			dir = -dir
		var steps := fposmod(gone / STRIDE, 1.0)
		if s.does == D.DINNER and left > since and gone > points[0].distance_to(points[1]) + points[1].distance_to(points[2]):
			return _placed(b, q, atan2(dir.x, dir.z), CARRIES + steps * 0.998)
		var armed := _sim.garrison.rank_of(c) >= 1 and s.does == D.TERRACE
		return _placed(b, q, atan2(dir.x, dir.z), WatchView.patrol(_sim.watch.is_night(), steps, 0.0) if armed else 1.0 + steps * 0.998)
	var t := (since - travel) * SECOND
	var done := _at_it(c, p, s, t, tall)
	var seat: float = done[1]
	var to := points[-1]
	if done.size() > 2:
		to += done[2] as Vector3
	if seat >= 0.0:
		to.y = seat - CitizensView.SITTING * tall
	var out_ := _placed(b, to, _looks_at(b, t, to) if s.does == D.TEACH else float(all[1]), done[0])
	if s.does == D.PUSHUPS:
		out_[2] = Basis(Vector3.RIGHT, lowered(float(done[0]) - PUSHUP))
	elif s.does in [D.NAP, D.BUNK, D.ROYAL]:
		out_[2] = Basis(Vector3.RIGHT, -PI * 0.5)
	return out_


static func _placed(b: Building, at: Vector3, yaw: float, pose: float) -> Array:
	var t := BuildingModels.within(b, Transform3D(Basis(Vector3.UP, yaw), at))
	return [Vector4(t.origin.x, t.origin.y, t.origin.z, t.basis.get_euler().y), pose, Basis.IDENTITY]


## How far somebody lies over in a push-up (radians): the hands stay on the ground.
static func lowered(u: float) -> float:
	var bent := 1.1 * (0.5 - 0.5 * cos(u * TAU))
	return PI * 0.5 - asin(clampf((0.52 * cos(bent) + 0.1) / SHOULDER, 0.0, 0.9))


## [the pose, the height of the seat or -1, a step aside].
func _at_it(c: Citizen, p: Garrison.Post, s: Garrison.Spot, t: float, _tall: float) -> Array:
	match s.does:
		D.WELL:
			# up it goes slower than down; then a rest over the rim
			var u := fposmod(t, 8.0)
			return [CRANKS + fposmod(well_turns(t), 1.0) * 0.998 if u < 6.6 else 0.0, -1.0]
		D.SOUP:
			return [SPOON + fposmod(t / 3.4 + c.id * 0.37, 1.0) * 0.998, CourtyardModels.SEAT]
		D.CARDS:
			return [CARDS + fposmod(t / 6.0 + s.index * 0.25, 1.0) * 0.998, CourtyardModels.SEAT]
		D.FIRE:
			return [_by_the_fire(c, s, t), CourtyardModels.LOG_Y]
		D.DUMMY:
			var round_ := fposmod(t, STROKE_TIME * 7.0)
			return [WatchView.STROKE + fposmod(round_ / STROKE_TIME, 1.0) * 0.998 if round_ < STROKE_TIME * 6.0 else READY + fposmod(round_ / STROKE_TIME, 1.0) * 0.998, -1.0]
		D.BOW:
			var u := fposmod(t, SHOT) / SHOT
			return [WatchView.BOW + (HunterWork.draw(u / LOOSE) if u < LOOSE else 0.997), -1.0]
		D.SPAR:
			return _spar(s, t)
		D.PUSHUPS:
			# eleven, and then a rest flat on the ground
			var u := fposmod(t, PUSH * 13.0)
			return [PUSHUP + (fposmod(u / PUSH, 1.0) * 0.998 if u < PUSH * 11.0 else 0.5), -1.0]
		D.SHARPEN:
			return [WHET + fposmod(t / 7.0, 1.0) * 0.998, CourtyardModels.SEAT]
		D.POLISH:
			return [WatchView.POLISH + fposmod(t / 9.0, 1.0) * 0.998, 0.05 + 0.02]
		D.NAP:
			return [FLAT, -1.0, Vector3(0.84, KeepModels.SEAT + 0.16 - 0.05, -0.58)]
		D.BUNK:
			var n := s.index % 4
			@warning_ignore("integer_division")
			var y := CastleHouseModels.FLOOR + CastleHouseModels.BEDS[s.index / 4] + 0.19
			var from: Vector3 = (path(s.does, s.index)[0] as Array[Vector3])[-1]
			return [FLAT, -1.0, Vector3(CastleHouseModels.BUNKS[n], y, CastleHouseModels.BUNK_Z.y - 0.1) - from]
		D.ROYAL:
			var from: Vector3 = (path(s.does, 0)[0] as Array[Vector3])[-1]
			return [FLAT, -1.0, Vector3(-4.62, KeepModels.ROYAL + 0.72, -3.5) - from]
		D.FLETCH:
			return [WHET + fposmod(t / 6.0, 1.0) * 0.998, CourtyardModels.SEAT]
		D.TEACH:
			return [_lesson(c, t), -1.0]
		D.BOOTS:
			return [SHINES + fposmod(t / 8.0 + s.index * 0.4, 1.0) * 0.998, CastleHouseModels.FLOOR + CastleHouseModels.SEAT]
		D.PEW:
			return [SITS, CastleHouseModels.FLOOR + CastleHouseModels.SEAT]
		D.BELL:
			return [RINGS + fposmod(t / PULL, 1.0) * 0.998, -1.0]
		D.WASH:
			# a few steps with the basket, down for something wet, and up with it
			var n := floori(t / 8.0)
			var u := fposmod(t, 8.0)
			var x := lerpf(_hung_at(n - 1), _hung_at(n), smoothstep(0.0, 1.1, u)) if n else _hung_at(0)
			return [1.0 + fposmod(u / 1.1, 1.0) * 0.998 if u < 1.1 and n else BENDS + clampf((u - 1.1) / 1.9, 0.0, 0.998) if u < 3.0 else HANGS + fposmod((u - 3.0) / 1.3, 1.0) * 0.998, -1.0, Vector3(x, 0, 0)]
		D.DINNER:
			return [SPOON + fposmod(t / 3.4 + c.id * 0.37, 1.0) * 0.998, CastleHouseModels.SEAT]
		D.GRIND, D.DENTS, D.MIRROR, D.SHAFT, D.BALLS:
			return ArmouryWork.look(s.does, s.index, t)
		D.DRUM:
			return [DRUM + fposmod(t * 1.6, 1.0) * 0.998, -1.0]
		D.MAP:
			return [InnWork.PONDER + fposmod(t / 11.0 + s.index * 0.5, 1.0) * 0.998, KeepModels.FLOOR + KeepModels.SEAT]
		D.TERRACE:
			return [_watch(c, p, s, t), -1.0]
	return [0.0, -1.0]


## Orders, hands on the hips, and now and then applause: nobody has died of a kind word yet.
static func _lesson(c: Citizen, t: float) -> float:
	var n := floori(t / 6.0)
	var u := fposmod(t / 6.0, 1.0) * 0.998
	match absi(hash(Vector2i(n, c.id))) % 5:
		0:
			return BatteryView.CLAPS + fposmod(t * 1.3, 1.0) * 0.998
		1, 2:
			return Idling.HIPS + u
	return WatchView.ORDERS + u


## Who the old one looks at just now (radians in the space of the yard): somebody who is practising.
func _looks_at(b: Building, t: float, from: Vector3) -> float:
	var at: Array[Vector3] = []
	for i: int in 2:
		if _here.has(Vector3i(b.id, D.DUMMY, i)):
			at.append(CourtyardModels.DUMMIES[i])
		if _here.has(Vector3i(b.id, D.BOW, i)):
			at.append(Vector3(-3.3, T, CourtyardModels.TARGETS[i].z))
		if _here.has(Vector3i(b.id, D.SPAR, i)):
			at.append(CourtyardModels.RING)
	if _here.has(Vector3i(b.id, D.PUSHUPS, 0)):
		at.append(Vector3(-0.1, T, 0.1))
	if at.is_empty():
		return PI * 0.5 + 0.4 * sin(t * 0.3)
	var to := at[posmod(floori(t / 12.0), at.size())] - from
	return atan2(to.x, to.z)


## How far along the line somebody hangs up the piece of this number.
static func _hung_at(n: int) -> float:
	return 0.45 * posmod(n, 7)


## The one who sat down first has brought a fiddle, the next one a story.
func _by_the_fire(c: Citizen, s: Garrison.Spot, t: float) -> float:
	if s.index == 0:
		return TavernWork.FIDDLE + fposmod(t * 0.55, 1.0) * 0.998
	if s.index == 2:
		return TavernWork.STORY + fposmod(t / 5.2, 1.0) * 0.998
	return InnWork.PONDER + fposmod(t / 11.0 + c.id * 0.31, 1.0) * 0.998 if s.index == 3 else SITS


## Two with wooden swords: one strikes, the other one parries, then the other way round. Alone one waits, politely.
func _spar(s: Garrison.Spot, _t: float) -> Array:
	var clock := now() * SECOND
	var other := Vector3i(s.building, D.SPAR, 1 - s.index)
	if not _here.has(other) or now() - _here[other] < 0.0:
		return [READY + fposmod(clock / 2.0, 1.0) * 0.998, -1.0]
	var n := floori(clock / BOUT)
	var u := fposmod(clock / BOUT, 1.0) * 0.998
	var kind := absi(hash(Vector2i(n, s.building))) % 3
	var strikes := n % 2 == s.index
	var step := Vector3((0.16 if strikes else -0.1) * sin(u * PI) * (1.0 if s.index == 0 else -1.0), 0, 0)
	return [(CUTS[kind] if strikes else CATCHES[kind]) + u, -1.0, step]


## Turns of the crank after so many seconds: six turns up, and down again by itself while nobody turns.
static func well_turns(t: float) -> float:
	return minf(fposmod(t, 8.0), 6.6) / 1.1


# --- what moves --------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _sim:
		step(now(), delta)


func step(time: float, delta := 0.016) -> void:
	_seconds = time * SECOND
	for what: StringName in _count:
		_count[what] = 0
	_who(time)
	var fires: Array[Array] = []
	_pegs(time, fires)
	for b: Building in _sim.buildings.buildings.values():
		if not b.done or not Garrison.OFFERS.has(b.def_id):
			continue
		var at := Vector3(b.middle().x, b.base_height * RegionMap.HEIGHT_STEP, b.middle().y)
		if b.def_id == Garrison.KEEP:
			_flag(b)
		if rig and rig.target.distance_to(at) > FAR + rig.distance * 0.3:
			continue
		match b.def_id:
			Garrison.WELL:
				_well(b, time)
			Garrison.TABLE:
				_kettle(b, time, fires, delta)
			Garrison.FIRE:
				_fire(b, fires, delta)
			Garrison.YARD:
				_yard(b, time)
			Garrison.BARRACKS:
				_barracks(b, time)
			Garrison.KITCHEN:
				_kitchen(b, time, fires, delta)
			Garrison.CHAPEL:
				_chapel(b, time, fires)
			Garrison.ARMOURY:
				_armoury(b, time, fires, delta)
	for id: int in _flags.keys():
		if not _sim.buildings.buildings.has(id):
			_flags[id].queue_free()
			_flags.erase(id)
	_ladders()
	_parade(time)
	_washing(time)
	torches.ears = people.ears if people else null
	torches.step(time, delta, rig.target if rig else Vector3.ZERO, fires)
	_shine(fires)
	for what: StringName in _many:
		_many[what].visible_instance_count = _count.get(what, 0)


func _who(time: float) -> void:
	_here.clear()
	_people.clear()
	var g := _sim.garrison
	for id: int in g.posts:
		var p := g.posts[id]
		if p.came < 0 or not g.spots().has(p.key):
			continue
		var s := g.spots()[p.key]
		var travel := g.travel(s)
		if s.building and time >= p.came + travel and time < p.ends - travel:
			_here[Vector3i(s.building, s.does, s.index)] = p.came + travel
			_people[Vector3i(s.building, s.does, s.index)] = id


## Beside every place the player has chosen: a peg with our colours, so that everybody knows where to stand.
func _pegs(time: float, fires: Array[Array]) -> void:
	var night := TorchesView.night_at(fposmod(_sim.calendar.minute_of_day(_sim.tick) + time - floorf(time), 1440.0))
	for id: int in _aside.keys():
		if not _sim.garrison.posts.has(id) or _sim.garrison.posts[id].does != D.POST:
			_aside.erase(id)
	for p: GuardPlaces.Place in _sim.garrison.places.list.values():
		var s: Garrison.Spot = _sim.garrison.spots().get(Garrison.PLACES - p.id)
		if s == null or p.gone or rig and rig.target.distance_to(Vector3(s.at.x, s.height, s.at.y)) > FAR * 2.0 + rig.distance:
			continue
		var yaw := atan2(s.out.x, s.out.y)
		var peg := Transform3D(Basis(Vector3.UP, yaw), Vector3(s.at.x, s.height, s.at.y)) * Transform3D(Basis.IDENTITY, Vector3(-0.6, 0, 0.0))
		_put(&"guard_peg", peg)
		# they light its little lantern for the night, whoever comes by
		if night > 0.3:
			_put(&"peg_glow", peg)
			fires.append([peg * Vector3(0.1, 1.3, 0.35), 0.5 * night])


## Seconds somebody has been at it there, or -1.
func _since(b: Building, does: int, index: int, time: float) -> float:
	var key := Vector3i(b.id, does, index)
	return (time - _here[key]) * SECOND if _here.has(key) else -1.0


func _well(b: Building, time: float) -> void:
	var t := _since(b, D.WELL, 0, time)
	var up := 0.0
	var turn := 0.4
	if t >= 0.0:
		var u := fposmod(t, 8.0)
		up = smoothstep(0.0, 1.0, u / 6.6) if u < 6.6 else 1.0 - smoothstep(0.35, 1.0, (u - 6.6) / 1.4)
		turn = well_turns(t) * TAU
	var y := lerpf(BUCKET_LOW, BUCKET_HIGH, up)
	_put(&"roller", BuildingModels.within(b, Transform3D(Basis(Vector3.RIGHT, turn), Vector3(0, 1.3, 0))))
	_put(&"bucket", BuildingModels.within(b, Transform3D(Basis(Vector3.UP, sin(_seconds * 1.1) * 0.3), Vector3(0, y - 0.35, 0))))
	_put(&"rope", BuildingModels.within(b, Transform3D(Basis.from_scale(Vector3(1, maxf(1.3 - y, 0.02), 1)), Vector3(0, y, 0))))


func _kettle(b: Building, time: float, fires: Array[Array], delta: float) -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var cooks := minute > Garrison.NOON.x - 60 and minute < Garrison.NOON.y + 30 and not _sim.weather.raining() and not _sim.garrison.soldiers.is_empty()
	_put(&"kettle", BuildingModels.within(b, Transform3D(Basis(Vector3.BACK, 0.03 * sin(_seconds * 1.3)), CourtyardModels.KETTLE)))
	_flames(b, CourtyardModels.KETTLE * Vector3(1, 0, 1) + Vector3(0, T + 0.1, 0), cooks, 0.55, fires, delta)
	for i: int in 8:
		# a bowl before everybody, steam over it
		var t := _since(b, D.SOUP, i, time)
		if t < 0.0:
			continue
		var at := Vector3(-2.45 + (i % 4) * 0.95, CourtyardModels.TABLE_Y, 0.25 if i < 4 else -0.25)
		_put(&"bowl", BuildingModels.within(b, Transform3D(Basis.IDENTITY, at)))
		for k: int in 2:
			var u := fposmod(_seconds * 0.5 + k * 0.5 + i * 0.23, 1.0)
			_put(&"steam", BuildingModels.within(b, Transform3D(Basis.from_scale(Vector3.ONE * sin(u * PI)), at + Vector3(0.05 * sin(u * 6.0 + i), 0.12 + u * 0.4, 0.0))))
	# a card falls into the middle whenever somebody plays one
	for i: int in 4:
		var t := _since(b, D.CARDS, i, time)
		if t < 0.0:
			continue
		var n := floori(t / 6.0 + i * 0.25)
		for k: int in mini(n, 3):
			var turn := absf(hash(Vector2i(i, n - k)) % 100) * 0.06
			_put(&"card", BuildingModels.within(b, Transform3D(Basis(Vector3.UP, turn), Vector3(-1.98 + 0.1 * (i % 2) + 0.05 * k, CourtyardModels.TABLE_Y + 0.008 * (i + k * 4 + 1), 0.06 * (i - 1.5)))))


func _fire(b: Building, fires: Array[Array], delta: float) -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var burns := minute >= Garrison.EVENING.x - 10 and minute < Garrison.EVENING.y + 30 and not _sim.weather.raining()
	_flames(b, Vector3(0, T + 0.08, 0), burns, 1.35, fires, delta)


func _barracks(b: Building, time: float) -> void:
	# nobody hangs out washing when it rains
	var wash := _since(b, D.WASH, 0, time)
	var n := 7
	if wash >= 0.0:
		n = mini(floori((wash + 4.0) / 8.0), 7)
		_put(&"wash_basket", BuildingModels.within(b, Transform3D(Basis.IDENTITY, Vector3(2.1 + _hung_at(floori(wash / 8.0)) + 0.5, T, CastleHouseModels.LINE_Z + 0.45))))
	elif _sim.weather.raining():
		n = 0
	for i: int in n:
		var sway := 0.13 * sin(_seconds * 1.7 + i * 0.9) + 0.06 * sin(_seconds * 3.1 + i)
		_put(&"blue_washing" if i in [0, 3, 6] else &"striped_sock", BuildingModels.within(b, Transform3D(Basis(Vector3.RIGHT, sway), Vector3(1.95 + i * 0.47, CastleHouseModels.LINE_Y - 0.01, CastleHouseModels.LINE_Z))))
	for i: int in 8:
		if _since(b, D.BUNK, i, time) < 0.0:
			continue
		# a blanket that goes up and down
		@warning_ignore("integer_division")
		var y := CastleHouseModels.FLOOR + CastleHouseModels.BEDS[i / 4] + 0.05
		var breath := 1.0 + 0.07 * sin(_seconds * 1.5 + i * 1.3)
		_put(&"blanket_%d" % (i % 2), BuildingModels.within(b, Transform3D(Basis.from_scale(Vector3(1, breath, 1)), Vector3(CastleHouseModels.BUNKS[i % 4], y, CastleHouseModels.BUNK_Z.y))))


func _kitchen(b: Building, time: float, fires: Array[Array], delta: float) -> void:
	var cooks := b.status == ProductionSystem.Status.WORKING
	var at := CastleHouseModels.KETTLE
	_put(&"kettle", BuildingModels.within(b, Transform3D(Basis(Vector3.BACK, 0.02 * sin(_seconds * 1.3)).scaled(Vector3.ONE * 0.8), at)))
	_flames(b, Vector3(at.x, CastleHouseModels.FLOOR + 0.26, at.z), cooks, 0.5, fires, delta)
	if cooks:
		for k: int in 3:
			var u := fposmod(_seconds * 0.4 + k * 0.33, 1.0)
			_put(&"steam", BuildingModels.within(b, Transform3D(Basis.from_scale(Vector3.ONE * sin(u * PI) * 2.2), at + Vector3(0.12 * sin(u * 5.0 + k * 2.0), 0.4 + u * 0.6, 0.1 * cos(k * 2.0)))))
	var bowl := StringName("soup_bowl_%d" % b.recipe)
	for i: int in 8:
		var t := _since(b, D.DINNER, i, time)
		if t < 0.0:
			continue
		var x: float = CastleHouseModels.TABLES[1 - floori(i / 4.0)] + (-0.55 if i % 2 == 0 else 0.55)
		var p := Vector3(x, CastleHouseModels.TABLE_Y, CastleHouseModels.TABLE_Z + (-0.24 if i % 4 < 2 else 0.24))
		var seat := Vector2i(b.id, i)
		if not _served.has(seat) or _served[seat].y > t:
			_served[seat] = Vector2(b.recipe, t)
		_served[seat].y = t
		_put(StringName("soup_bowl_%d" % int(_served[seat].x)), BuildingModels.within(b, Transform3D(Basis.IDENTITY, p)))
		for k: int in 2:
			var u := fposmod(_seconds * 0.5 + k * 0.5 + i * 0.23, 1.0)
			_put(&"steam", BuildingModels.within(b, Transform3D(Basis.from_scale(Vector3.ONE * sin(u * PI)), p + Vector3(0.05 * sin(u * 6.0 + i), 0.12 + u * 0.4, 0.0))))
	# a full bowl on the way from the window to the table
	var g := _sim.garrison
	for id: int in g.posts:
		var p := g.posts[id]
		if p.does != D.DINNER or p.came < 0 or not g.spots().has(p.key) or g.spots()[p.key].building != b.id:
			continue
		var s := g.spots()[p.key]
		var travel := g.travel(s)
		if time - p.came >= travel:
			continue
		var points: Array[Vector3] = _way_in(b, s)[0]
		var way := CastleWay.new()
		for q: Vector3 in points:
			way.add(q)
		var gone := (time - p.came) * way.long / travel
		if gone > points[0].distance_to(points[1]) + points[1].distance_to(points[2]):
			var here := way.at(gone)
			var dir := (here[1] as Vector3) * Vector3(1, 0, 1)
			_put(bowl, BuildingModels.within(b, Transform3D(Basis.IDENTITY, (here[0] as Vector3) + dir.normalized() * 0.4 + Vector3(0, 0.98, 0))))


func _armoury(b: Building, time: float, fires: Array[Array], delta: float) -> void:
	var since: Dictionary[int, float] = {}
	for does: int in [D.GRIND, D.DENTS, D.SHAFT]:
		since[does] = _since(b, does, 0, time)
	for one: Array in ArmouryWork.things(since, _seconds, _sim.garrison.in_racks()):
		_put(one[0], BuildingModels.within(b, one[1]))
	_flames(b, ArmouryModels.FIRE + Vector3(0, 0.08, 0), _sim.garrison.has_at(b.id, D.DENTS), 0.6, fires, delta)
	var night := TorchesView.night_at(fposmod(_sim.calendar.minute_of_day(_sim.tick) + time - floorf(time), 1440.0))
	if night > 0.3 and _sim.calendar.minute_of_day(_sim.tick) >= 12 * 60:
		fires.append([BuildingModels.within(b, Transform3D(Basis.IDENTITY, Vector3(0.6, 2.0, 0.6))).origin, 0.55 * night])
	if not _sim.garrison.has_at(b.id, D.BALLS) and ArmouryWork.broods(b.id, _sim.tick, _sim.watch.is_night()):
		var top := ArmouryModels.BALLS + Vector3(0, 0.07 + ArmouryModels.BALL * 4.6, 0)
		_put(&"gull", BuildingModels.within(b, Transform3D(Basis(Vector3.UP, 0.7 + 0.5 * signf(sin(_seconds * 0.6))), top)))


func _chapel(b: Building, time: float, fires: Array[Array]) -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var open := buildings != null and buildings.is_open(b.id)
	var t := _since(b, D.BELL, 0, time)
	var swing := 0.0
	var pull := 0.0
	if t >= 0.0:
		var u := t / PULL
		swing = 0.62 * smoothstep(0.0, 4.0, u) * sin(u * TAU)
		pull = 0.5 - 0.5 * cos(u * TAU)
		if floori(u * 2.0) != floori((t - 0.05) / PULL * 2.0) or floori(u * 2.0) != int(_rung.get(b.id, -1)):
			if floori(u * 2.0) != int(_rung.get(b.id, -1)) and u > 1.0 and people and people.ears:
				people.ears.play(BELL_SOUND, BuildingModels.within(b, Transform3D(Basis.IDENTITY, CastleHouseModels.BELL)).origin, maxf(people.ears.work_volume(), 0.3) * (1.0 if floori(u * 2.0) % 2 else 0.7))
			_rung[b.id] = floori(u * 2.0)
	if not open:
		_put(&"chapel_bell", BuildingModels.within(b, Transform3D(Basis(Vector3.BACK, swing), CastleHouseModels.BELL)))
	# the rope, with the bar the hands hold
	var high := CastleHouseModels.FLOOR + 1.0 + 0.72 * (1.0 - pull) if t >= 0.0 else CastleHouseModels.FLOOR + 1.35
	_put(&"bell_grip", BuildingModels.within(b, Transform3D(Basis.IDENTITY, Vector3(-0.45, high, 3.5))))
	_put(&"rope", BuildingModels.within(b, Transform3D(Basis.from_scale(Vector3(0.8, (2.6 if open else CastleHouseModels.BELFRY) - high, 0.8)), Vector3(-0.45, high, 3.5))))
	# one candle for each of our ships far away, day and night; those on the altar in the evening
	for i: int in mini(_sim.garrison.far_away(), 12):
		@warning_ignore("integer_division")
		_candle(b, CastleHouseModels.CANDLES + Vector3(-0.3 + 0.2 * (i % 4), 0.78 + 0.14 * (i / 4), 0.23 - 0.2 * (i / 4)), i, true)
	var evening := minute >= Garrison.EVENING.x - 30 and minute < Garrison.CANDLES
	if evening or t >= 0.0:
		for s: int in [-1, 1]:
			_candle(b, CastleHouseModels.ALTAR + Vector3(s * 0.65, 1.36, 0), 20 + s, false)
	if evening:
		fires.append([BuildingModels.within(b, Transform3D(Basis.IDENTITY, CastleHouseModels.ALTAR + Vector3(0, 1.9, 0.9))).origin, 0.7])
	for i: int in 2:
		var at := Vector3(1.1 if i else -1.1, 2.9 - 0.95 * 0.95, 0.15 if i else -2.55)
		_put(&"votive", BuildingModels.within(b, Transform3D(Basis(Vector3.UP, 0.6 * sin(_seconds * 0.21 + i * 2.0) + i * PI).scaled(Vector3.ONE * 0.95), at)))


func _candle(b: Building, at: Vector3, n: int, whole: bool) -> void:
	if whole:
		_put(&"candle", BuildingModels.within(b, Transform3D(Basis.IDENTITY, at)))
		at.y += 0.16
	var k := 0.85 + 0.22 * sin(_seconds * 7.0 + n * 1.9) * sin(_seconds * 3.3 + n)
	_put(&"tongue_candle", BuildingModels.within(b, Transform3D(Basis.from_scale(Vector3(1, k, 1)), at)))


func _flames(b: Building, at: Vector3, burns: bool, size: float, fires: Array[Array], delta: float) -> void:
	var before: float = _burns.get(b.id, 1.0 if burns else 0.0)
	var k := move_toward(before, 1.0 if burns else 0.0, delta * 0.3)
	_burns[b.id] = k
	if k < 0.04:
		return
	for i: int in 5:
		var h := k * (0.85 + 0.3 * sin(_seconds * (7.0 + i * 2.3) + i * 2.0))
		var d := Vector2.from_angle(i * TAU / 4.0 + 0.5) * (0.15 * size if i else 0.0)
		_put([&"tongue0", &"tongue1", &"tongue2"][i % 3] as StringName, BuildingModels.within(b, Transform3D(Basis(Vector3.UP, i * 0.7).scaled(Vector3(size, size * (1.25 if i == 0 else 0.85) * h, size)), at + Vector3(d.x, 0, d.y))))
	for i: int in 4:
		# sparks go up and are gone
		var u := fposmod(_seconds * 0.45 + i * 0.27, 1.0)
		_put(&"spark", BuildingModels.within(b, Transform3D(Basis.from_scale(Vector3.ONE * (1.0 - u) * k), at + Vector3(0.14 * sin(u * 9.0 + i), 0.4 * size + u * 1.3 * size, 0.14 * cos(u * 7.0 + i * 2)))))
	fires.append([BuildingModels.within(b, Transform3D(Basis.IDENTITY, at + Vector3(0, 0.9, 0))).origin, k * size])


func _yard(b: Building, time: float) -> void:
	for i: int in 2:
		var t := _since(b, D.DUMMY, i, time)
		var tilt := 0.0
		if t >= 0.0:
			var round_ := fposmod(t, STROKE_TIME * 7.0)
			var hit := fposmod(round_ - STROKE_TIME * 0.62, STROKE_TIME)
			if round_ > STROKE_TIME * 0.62 and round_ < STROKE_TIME * 6.9:
				tilt = -0.17 * exp(-3.2 * hit) * cos(15.0 * hit)
		_put(&"dummy0" if i == 0 else &"dummy1", BuildingModels.within(b, Transform3D(Basis(Vector3.RIGHT, tilt), CourtyardModels.DUMMIES[i])))
		_arrows(b, i, _since(b, D.BOW, i, time))
	var t := _since(b, D.PUSHUPS, 0, time)
	if t >= 0.0 and fposmod(t, PUSH * 26.0) > PUSH * 3.0 and not _sim.watch.is_night():
		# it counts along, and it does not count well
		var u := fposmod(t, PUSH * 13.0)
		var tilt := lowered(fposmod(u / PUSH, 1.0) if u < PUSH * 11.0 else 0.5)
		var at: Vector3 = (path(D.PUSHUPS, 0)[0] as Array[Vector3])[-1]
		var back := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, tilt) * Vector3(0, 0.95, -0.17)
		_put(&"gull", BuildingModels.within(b, Transform3D(Basis(Vector3.UP, PI + 0.5 * signf(sin(_seconds * 0.9))), at + back)))


## Up to four in the straw; one in five misses, and nobody has seen it. An archer does not miss, and the gull knows it.
func _arrows(b: Building, lane: int, t: float) -> void:
	if t < 0.0:
		return
	var shot := floori((t - SHOT * LOOSE) / SHOT) + 1
	var target := CourtyardModels.TARGETS[lane]
	var who: Garrison.Soldier = _sim.garrison.soldiers.get(_people.get(Vector3i(b.id, D.BOW, lane), 0))
	var master := who != null and who.craft == SoldierCrafts.Craft.ARCHER
	if master and t > 9.0 and not _sim.watch.is_night():
		_put(&"gull", BuildingModels.within(b, Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.5 * signf(sin(_seconds * 0.7))), target + Vector3(0.02, CourtyardModels.TARGET_HIGH + 0.55, 0))))
	for k: int in mini(shot, 5):
		var n := shot - 1 - k
		var misses := not master and absi(hash(Vector3i(n, lane, b.id))) % 5 == 0
		var a := absf(hash(Vector2i(n, lane + 7)) % 628) * 0.01
		var r := 0.03 + 0.022 * (n % 5) if master else 0.1 + 0.07 * (n % 5)
		var to := target + Vector3(-0.14, CourtyardModels.TARGET_HIGH + sin(a) * r, cos(a) * r)
		if misses:
			to = target + Vector3(-1.2, 0.05, 0.75 * signf(cos(a)))
		var u := clampf((t - SHOT * (n + LOOSE)) / FLIGHT, 0.0, 1.0) if k == 0 else 1.0
		_put(&"arrow", BuildingModels.within(b, HunterWork.fly(Vector3(-2.7, T + 1.36, target.z), to, u)))


func _flag(b: Building) -> void:
	if _flags.has(b.id):
		return
	var f := MeshInstance3D.new()
	f.mesh = ShipMesh.flag()
	f.material_override = ShipRig.cloth(-100.0, &"wave", 0.11)
	var top := BuildingModels.within(b, Transform3D(Basis.IDENTITY, KeepModels.FLAG)).origin
	f.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-60.0)).scaled(Vector3.ONE * 0.95), top + Vector3(0, 2.7, 0))
	f.visibility_range_end = 260.0
	var pole := MeshInstance3D.new()
	var m := MeshBuilder.new()
	m.box(Vector3(-0.05, 0, -0.05), Vector3(0.05, 2.9, 0.05), HouseModels.WOOD_LIGHT)
	m.box(Vector3(-0.1, 2.9, -0.1), Vector3(0.1, 3.08, 0.1), KeepModels.GOLD, true)
	pole.mesh = m.build()
	pole.material_override = _lit
	pole.top_level = true
	pole.position = top
	f.add_child(pole)
	add_child(f)
	_flags[b.id] = f


## Whoever goes up by a ladder has brought one.
func _ladders() -> void:
	var g := _sim.garrison
	var shown: Dictionary[int, bool] = {}
	for p: Garrison.Post in g.posts.values():
		var s: Garrison.Spot = g.spots().get(p.key)
		if s == null or s.way == null or p.came < 0:
			continue
		var way := s.way
		if s.home and _sim.tick >= p.came + g.travel(s) + p.lasts:
			way = s.home
		if way.ladder() < 1 or shown.has(way.foot):
			continue
		shown[way.foot] = true
		var low := way.points[way.ladder() - 1]
		var high := way.points[way.ladder()]
		var flat := Vector3(high.x - low.x, 0, high.z - low.z).normalized()
		var d := high + Vector3(0, 0.7, 0) + flat * 0.05 - low
		var n := maxi(1, roundi(d.length()))
		var basis_ := Basis(Vector3.UP, atan2(flat.x, flat.z)) * Basis(Vector3.RIGHT, atan2(Vector2(d.x, d.z).length(), d.y))
		for i: int in n:
			_put(&"ladder", Transform3D(basis_ * Basis.from_scale(Vector3(1, d.length() / n, 1)), low + d * i / n))


func _shine(fires: Array[Array]) -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var night := smoothstep(18.5 * 60, 20.5 * 60, minute) if minute > 720 else 1.0 - smoothstep(4.5 * 60, 6.0 * 60, minute)
	if rig:
		fires.sort_custom(func(a: Array, b: Array) -> bool: return rig.target.distance_squared_to(a[0]) < rig.target.distance_squared_to(b[0]))
	for i: int in LIGHTS:
		var on := i < fires.size() and night > 0.02
		_lamps[i].visible = on
		if on:
			_lamps[i].position = fires[i][0]
			_lamps[i].light_energy = float(fires[i][1]) * night * (1.6 + 0.16 * sin(_seconds * 9.0) + 0.1 * sin(_seconds * 14.3))


func _put(what: StringName, at: Transform3D) -> void:
	if not _many.has(what):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mesh(what)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = _lit
		if what.begins_with("tongue") or what == &"spark" or what == &"peg_glow":
			var ink := StandardMaterial3D.new()
			ink.vertex_color_use_as_albedo = true
			ink.albedo_color = Color(0.82, 0.7, 0.6)
			ink.vertex_color_is_srgb = true
			ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			node.material_override = ink
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var size := _sim.region.size
		node.custom_aabb = AABB(Vector3(-50, -5, -50), Vector3(size + 100, 90, size + 100))
		add_child(node)
		_many[what] = mm
	var n: int = _count.get(what, 0)
	var mm := _many[what]
	if n >= mm.instance_count:
		var kept: Array[Transform3D] = []
		for i: int in mm.instance_count:
			kept.append(mm.get_instance_transform(i))
		mm.instance_count = maxi(8, mm.instance_count * 2)
		for i: int in kept.size():
			mm.set_instance_transform(i, kept[i])
	mm.set_instance_transform(n, at)
	_count[what] = n + 1


static func _mesh(what: StringName) -> ArrayMesh:
	var m := MeshBuilder.new()
	if what.begins_with("wash_") and what != &"wash_basket":
		LaundryWork.garment(m, what)
		return m.build()
	if what.begins_with("soup_"):
		KitchenWork.thing(m, what)
		return m.build()
	match what:
		&"dummy0":
			return WatchHouseModels.dummy(0)
		&"dummy1":
			return WatchHouseModels.dummy(1)
		&"chapel_bell":
			CastleHouseModels.bell(m, Vector3.ZERO)
		&"votive":
			CastleHouseModels.votive(m)
		&"guard_peg":
			m.box(Vector3(-0.1, 0, -0.1), Vector3(0.1, 0.07, 0.1), Color("#8f9498", 0.0), true)
			m.box(Vector3(-0.03, 0, -0.03), Vector3(0.03, 1.02, 0.03), HouseModels.WOOD_LIGHT, true)
			m.box(Vector3(-0.3, 0.74, -0.012), Vector3(-0.03, 0.98, 0.012), CastleHouseModels.BLUE)
			m.box(Vector3(-0.38, 0.8, -0.01), Vector3(-0.3, 0.92, 0.01), CastleHouseModels.BLUE)
			m.box(Vector3(-0.22, 0.81, -0.018), Vector3(-0.11, 0.91, 0.018), Color("#e3b23f", 0.0))
			# the lantern on top
			m.box(Vector3(-0.085, 1.02, -0.085), Vector3(0.085, 1.05, 0.085), TorchesView.IRON)
			m.box(Vector3(-0.06, 1.05, -0.06), Vector3(0.06, 1.2, 0.06), Color("#e9dcae", 0.0))
			for x: float in [-0.085, 0.06]:
				for z: float in [-0.085, 0.06]:
					m.box(Vector3(x, 1.05, z), Vector3(x + 0.025, 1.2, z + 0.025), TorchesView.IRON)
			m.box(Vector3(-0.095, 1.2, -0.095), Vector3(0.095, 1.235, 0.095), TorchesView.IRON)
			m.box(Vector3(-0.04, 1.235, -0.04), Vector3(0.04, 1.28, 0.04), Color("#e3b23f", 0.0))
		&"peg_glow":
			m.box(Vector3(-0.066, 1.052, -0.066), Vector3(0.066, 1.198, 0.066), Color("#ffe08a", 0.0))
		&"candle":
			m.box(Vector3(-0.028, 0, -0.028), Vector3(0.028, 0.16, 0.028), Color("#f2e6c4", 0.0))
		&"tongue_candle":
			m.box(Vector3(-0.022, 0, -0.022), Vector3(0.022, 0.06, 0.022), Color("#ffb347", 0.0))
			m.box(Vector3(-0.013, 0.05, -0.013), Vector3(0.013, 0.1, 0.013), Color("#ffe08a", 0.0))
		&"bell_grip":
			# a wooden bar for both hands at the end of the rope
			m.box(Vector3(-0.4, -0.035, -0.035), Vector3(0.4, 0.035, 0.035), HouseModels.WOOD_LIGHT, true)
			for s: int in [-1, 1]:
				m.box(Vector3(s * 0.43 - 0.05, -0.05, -0.05), Vector3(s * 0.43 + 0.05, 0.05, 0.05), CastleHouseModels.BLUE, true)
			m.box(Vector3(-0.06, -0.06, -0.06), Vector3(0.06, 0.08, 0.06), HouseModels.ROPE, true)
		&"wash_basket":
			m.box(Vector3(-0.28, 0, -0.2), Vector3(0.28, 0.24, 0.2), Color("#c79a58", 0.0))
			m.box(Vector3(-0.31, 0.2, -0.23), Vector3(0.31, 0.27, 0.23), Color("#b0823f", 0.0))
			m.box(Vector3(-0.2, 0.27, -0.13), Vector3(0.05, 0.34, 0.12), CastleHouseModels.BLUE)
			m.box(Vector3(0.02, 0.27, -0.1), Vector3(0.2, 0.32, 0.1), CastleHouseModels.WHITE)
		&"blue_washing":
			# a coat by its shoulders, with a golden hem
			m.box(Vector3(-0.2, -0.62, -0.03), Vector3(0.2, 0.0, 0.03), YardParts.tint(CastleHouseModels.BLUE, 1.15))
			for s: int in [-1, 1]:
				m.box(Vector3(minf(s * 0.2, s * 0.31), -0.4, -0.025), Vector3(maxf(s * 0.2, s * 0.31), 0.0, 0.025), CastleHouseModels.BLUE)
				m.box(Vector3(s * 0.17 - 0.02, -0.02, -0.045), Vector3(s * 0.17 + 0.02, 0.05, 0.045), HouseModels.WOOD_LIGHT)
			m.box(Vector3(-0.205, -0.66, -0.035), Vector3(0.205, -0.6, 0.035), CastleHouseModels.GOLD)
		&"striped_sock":
			for i: int in 5:
				m.box(Vector3(-0.065, -0.1 - i * 0.08, -0.03), Vector3(0.065, -0.02 - i * 0.08, 0.03), CastleHouseModels.RED if i % 2 else CastleHouseModels.WHITE)
			m.box(Vector3(-0.065, -0.47, -0.03), Vector3(0.17, -0.38, 0.03), CastleHouseModels.RED)
			m.box(Vector3(-0.02, -0.03, -0.045), Vector3(0.02, 0.05, 0.045), HouseModels.WOOD_LIGHT)
		&"blanket_0", &"blanket_1":
			var c := YardParts.tint(CastleHouseModels.BLUE, 1.25) if what == &"blanket_0" else Color("#8c3a34", 0.0)
			m.box(Vector3(-0.43, 0.0, -1.3), Vector3(0.43, 0.3, -0.03), c)
			m.box(Vector3(-0.44, 0.02, -1.36), Vector3(0.44, 0.33, -1.22), CastleHouseModels.WHITE)
			for i: int in 3:
				m.box(Vector3(-0.435, 0.0, -0.95 + i * 0.35), Vector3(0.435, 0.305, -0.89 + i * 0.35), CastleHouseModels.GOLD)
		&"tongue0", &"tongue1", &"tongue2":
			return WatchHouseModels.tongue(what.right(1).to_int())
		&"gull":
			return BatteryModels.gull(0)
		&"arrow", &"mill_stone":
			return CitizenMeshes.load_of(what)
		&"rack_spear", &"rack_helmet", &"ground_sword", &"shaved_shaft", &"raw_shaft", &"curl":
			ArmouryModels.thing(m, what)
		&"bowl":
			m.box(Vector3(-0.11, 0, -0.11), Vector3(0.11, 0.08, 0.11), YardParts.tint(HouseModels.WOOD, 1.1))
			m.box(Vector3(-0.08, 0.08, -0.08), Vector3(0.08, 0.085, 0.08), Color("#c98c3a", 0.0))
		&"steam":
			m.box(Vector3(-0.02, -0.02, -0.02), Vector3(0.02, 0.02, 0.02), Color("#f2efe8", 0.0), true)
		&"spark":
			m.box(Vector3(-0.03, -0.03, -0.03), Vector3(0.03, 0.03, 0.03), Color("#ffcf6a", 0.0), true)
		&"card":
			m.box(Vector3(-0.045, 0, -0.065), Vector3(0.045, 0.006, 0.065), Color("#f4f0e6", 0.0))
			m.box(Vector3(-0.015, 0.006, -0.02), Vector3(0.015, 0.008, 0.02), Color("#24407e", 0.0))
		&"rope":
			m.box(Vector3(-0.02, 0, -0.02), Vector3(0.02, 1.0, 0.02), HouseModels.ROPE)
		&"bucket":
			m.box(Vector3(-0.17, 0, -0.17), Vector3(0.17, 0.3, 0.17), HouseModels.WOOD_LIGHT, true)
			m.box(Vector3(-0.14, 0.3, -0.14), Vector3(0.14, 0.305, 0.14), Color("#5aa0bd", 0.0))
			for y: float in [0.05, 0.22]:
				m.box(Vector3(-0.185, y, -0.185), Vector3(0.185, y + 0.04, 0.185), HouseModels.IRON, true)
			m.beam(Vector3(-0.17, 0.28, 0), Vector3(0, 0.36, 0), 0.025, HouseModels.IRON)
			m.beam(Vector3(0.17, 0.28, 0), Vector3(0, 0.36, 0), 0.025, HouseModels.IRON)
		&"roller":
			m.box(Vector3(-0.98, -0.09, -0.09), Vector3(0.98, 0.09, 0.09), HouseModels.WOOD_LIGHT, true)
			m.box(Vector3(-0.2, -0.13, -0.13), Vector3(0.2, 0.13, 0.13), HouseModels.ROPE, true)
			m.box(Vector3(0.98, -0.035, -0.035), Vector3(1.14, 0.035, 0.035), HouseModels.IRON, true)
			m.box(Vector3(1.08, -0.035, -0.035), Vector3(1.14, 0.3, 0.035), HouseModels.IRON, true)
			m.box(Vector3(1.08, 0.24, -0.04), Vector3(1.42, 0.32, 0.04), HouseModels.WOOD, true)
		&"kettle":
			var iron := Color("#3b3e44", 0.0)
			m.box(Vector3(-0.26, 0.0, -0.26), Vector3(0.26, 0.08, 0.26), iron, true)
			m.box(Vector3(-0.34, 0.08, -0.34), Vector3(0.34, 0.34, 0.34), iron, true)
			m.box(Vector3(-0.37, 0.34, -0.37), Vector3(0.37, 0.4, 0.37), YardParts.tint(iron, 1.3), true)
			m.box(Vector3(-0.3, 0.4, -0.3), Vector3(0.3, 0.405, 0.3), Color("#c98c3a", 0.0))
			for i: int in 5:
				var a := i * 2.4
				m.box(Vector3(cos(a) * 0.17 - 0.04, 0.4, sin(a) * 0.17 - 0.04), Vector3(cos(a) * 0.17 + 0.04, 0.43, sin(a) * 0.17 + 0.04), [Color("#e07b35", 0.0), Color("#8fae4a", 0.0), Color("#f0e2b8", 0.0)][i % 3])
			for s: int in [-1, 1]:
				m.beam(Vector3(s * 0.33, 0.38, 0), Vector3(0, 0.85, 0), 0.03, HouseModels.IRON)
			m.beam(Vector3(0, 0.85, 0), Vector3(0, 1.1, 0), 0.03, HouseModels.IRON)
			m.beam(Vector3(0.2, 0.3, 0.1), Vector3(0.42, 0.85, 0.22), 0.035, HouseModels.WOOD_LIGHT)
		&"ladder":
			for x: float in [-0.24, 0.24]:
				m.box(Vector3(x - 0.035, 0, -0.04), Vector3(x + 0.035, 1.0, 0.04), HouseModels.WOOD_LIGHT, true)
			for i: int in 3:
				m.box(Vector3(-0.24, 0.14 + i * 0.333, -0.025), Vector3(0.24, 0.2 + i * 0.333, 0.025), HouseModels.WOOD, true)
	return m.build()


## A folded padded coat, and a helmet on a bundle of spears.
static func thing(m: MeshBuilder, what: StringName) -> void:
	if what == &"gambeson":
		var cloth := Color(PersonMeshes.PADDING, 0.0)
		for k: int in 2:
			var y := -0.14 + k * 0.15
			m.box(Vector3(-0.29 + k * 0.02, y, -0.21), Vector3(0.29 - k * 0.02, y + 0.14, 0.21), YardParts.tint(cloth, 0.95 + 0.08 * k), true)
			for i: int in 5:
				m.box(Vector3(-0.235 + i * 0.11, y - 0.005, -0.215), Vector3(-0.215 + i * 0.11, y + 0.145, 0.215), YardParts.tint(cloth, 0.8), true)
		m.box(Vector3(-0.3, -0.02, -0.03), Vector3(0.3, 0.02, 0.03), HouseModels.WOOD, true)
		m.box(Vector3(-0.06, 0.15, -0.17), Vector3(0.06, 0.18, -0.05), KeepModels.BLUE)
		return
	var steel := Color("#9aa4ad", 0.0)
	for i: int in 3:
		var z := -0.13 + i * 0.13
		m.beam(Vector3(-0.5, -0.1, z), Vector3(0.27, -0.1, z), 0.05, HouseModels.WOOD_LIGHT)
		m.box(Vector3(0.25, -0.13, z - 0.04), Vector3(0.4, -0.07, z + 0.04), steel, true)
		m.box(Vector3(0.4, -0.12, z - 0.02), Vector3(0.49, -0.08, z + 0.02), YardParts.tint(steel, 1.15), true)
	for x: float in [-0.42, 0.18]:
		m.box(Vector3(x, -0.14, -0.18), Vector3(x + 0.05, -0.06, 0.18), HouseModels.ROPE, true)
	m.box(Vector3(-0.33, -0.06, -0.26), Vector3(0.19, -0.02, 0.26), YardParts.tint(steel, 0.85), true)
	m.box(Vector3(-0.27, -0.02, -0.2), Vector3(0.13, 0.12, 0.2), steel, true)
	m.box(Vector3(-0.21, 0.12, -0.14), Vector3(0.07, 0.18, 0.14), YardParts.tint(steel, 1.12), true)
	m.box(Vector3(-0.28, 0.0, -0.015), Vector3(0.14, 0.2, 0.015), YardParts.tint(steel, 1.2), true)
