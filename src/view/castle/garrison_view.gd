class_name GarrisonView
extends Node3D
## Life in the castle as one sees it: where soldiers stand, climb and sit (Garrison says what they do), and everything there
## that moves: dummies that take their blows, arrows, the crank of the well, the kettle, the evening fire, the flag over the
## keep, and a gull with its own ideas about push-ups. All of it follows the ticks of the simulation.

const OUTFITS: Array[StringName] = [PersonMeshes.RECRUIT, PersonMeshes.RECRUIT_HELMET, PersonMeshes.PADDED, PersonMeshes.SOLDIER, PersonMeshes.CASTLE_SERGEANT]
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

var _sim: Simulation
var _clock: SimClock
var _lit: Material
var _many: Dictionary[StringName, MultiMesh] = {}
var _count: Dictionary[StringName, int] = {}
var _lamps: Array[OmniLight3D] = []
var _flags: Dictionary[int, MeshInstance3D] = {}
## Who does what in which building now: [building, what, number of the place] and since when (ticks).
var _here: Dictionary[Vector3i, float] = {}
var _people: Dictionary[Vector3i, int] = {}
var _burns: Dictionary[int, float] = {}
var _seconds := 0.0
var _last := -1.0


func setup(sim: Simulation, clock: SimClock, lit: Material) -> void:
	_sim = sim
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
	return pose >= SITS and pose < SITS + 1.0 or InnWork.sits(pose) or pose >= CARDS and pose < WHET + 2.0 or pose >= WatchView.POLISH and pose < WatchView.POLISH + 1.5


static func tool_of(outfit: StringName, pose: float) -> StringName:
	var wood := outfit in [PersonMeshes.RECRUIT, PersonMeshes.RECRUIT_HELMET, PersonMeshes.PADDED]
	match floori(pose / 2.0) * 2:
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
	if s.building:
		return _in_building(c, p, s, since, left, travel, tall)
	var way := s.way
	if way and minf(since, left) < travel:
		return _up_there(c, way, minf(since, left) * way.long / travel, left < since, p.does)
	var t := (since - travel) * SECOND
	if s.does == D.PATROL:
		# the far end of the round
		var end := way.points[-1]
		var on := end - way.points[-2]
		return [Vector4(end.x, end.y, end.z, atan2(on.x, on.z) + 0.5 * sin(t * 0.4)), _watch(c, p, s, t), Basis.IDENTITY]
	return [Vector4(s.at.x, s.height, s.at.y, atan2(s.out.x, s.out.y) + 0.25 * sin(t * 0.21 + c.id)), _watch(c, p, s, t), Basis.IDENTITY]


func _up_there(c: Citizen, way: CastleWay, gone: float, down: bool, does: int) -> Array:
	var at := way.at(gone)
	var p: Vector3 = at[0]
	var dir: Vector3 = at[1]
	var flat := Vector2(dir.x, dir.z)
	var armed := _sim.garrison.rank_of(c) >= 1
	if int(at[2]) > 0 and absf(dir.y) > 1.0:
		if int(at[2]) == 1:
			p -= Vector3(flat.normalized().x, 0, flat.normalized().y) * 0.22
		return [Vector4(p.x, p.y, p.z, atan2(flat.x, flat.y)), ON_LADDER + fposmod(gone / 0.7, 1.0) * 0.998, Basis.IDENTITY]
	if down:
		flat = -flat
	var steps := fposmod(gone / STRIDE, 1.0)
	var pose := WatchView.patrol(_sim.watch.is_night(), steps, 0.0) if armed or does == D.PATROL else 1.0 + steps * 0.998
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
	if s.does == D.GATE and dice < 35:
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
		D.ENLIST:
			points = [Vector3(-1.0, 0.05, 5.6)]
			yaw = PI
	return [points, yaw]


func _in_building(c: Citizen, p: Garrison.Post, s: Garrison.Spot, since: float, left: float, travel: int, tall: float) -> Array:
	var b: Building = _sim.buildings.buildings[s.building]
	var all := path(s.does, s.index)
	var points: Array[Vector3] = all[0]
	var size := _sim.region.size
	var door := Walk.centre(s.foot, size)
	var out := BuildingModels.place(b).affine_inverse() * Vector3(door.x, _sim.castle_ways.ground(s.foot), door.y)
	points.insert(0, BuildingModels.at(b, out))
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
	var out_ := _placed(b, to, float(all[1]), done[0])
	if s.does == D.PUSHUPS:
		out_[2] = Basis(Vector3.RIGHT, lowered(float(done[0]) - PUSHUP))
	elif s.does == D.NAP:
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
		D.DRUM:
			return [DRUM + fposmod(t * 1.6, 1.0) * 0.998, -1.0]
		D.MAP:
			return [InnWork.PONDER + fposmod(t / 11.0 + s.index * 0.5, 1.0) * 0.998, KeepModels.FLOOR + KeepModels.SEAT]
		D.TERRACE:
			return [_watch(c, p, s, t), -1.0]
	return [0.0, -1.0]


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
	for id: int in _flags.keys():
		if not _sim.buildings.buildings.has(id):
			_flags[id].queue_free()
			_flags.erase(id)
	_ladders()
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


## Up to four in the straw; one in five misses, and nobody has seen it.
func _arrows(b: Building, lane: int, t: float) -> void:
	if t < 0.0:
		return
	var shot := floori((t - SHOT * LOOSE) / SHOT) + 1
	var target := CourtyardModels.TARGETS[lane]
	for k: int in mini(shot, 5):
		var n := shot - 1 - k
		var misses := absi(hash(Vector3i(n, lane, b.id))) % 5 == 0
		var a := absf(hash(Vector2i(n, lane + 7)) % 628) * 0.01
		var r := 0.1 + 0.07 * (n % 5)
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
		if s == null or s.way == null or p.came < 0 or s.way.ladder() < 1 or shown.has(s.foot):
			continue
		shown[s.foot] = true
		var low := s.way.points[s.way.ladder() - 1]
		var high := s.way.points[s.way.ladder()]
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
		if what.begins_with("tongue") or what == &"spark":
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
	match what:
		&"dummy0":
			return WatchHouseModels.dummy(0)
		&"dummy1":
			return WatchHouseModels.dummy(1)
		&"tongue0", &"tongue1", &"tongue2":
			return WatchHouseModels.tongue(what.right(1).to_int())
		&"gull":
			return BatteryModels.gull(0)
		&"arrow":
			return CitizenMeshes.load_of(&"arrow")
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
