class_name BatteryView
extends Node3D
## The gunners of the batteries as one sees them (Battery says when a salute is). Everybody has a gun of their own. On other
## days they clean it, rub the bronze, set the iron balls straight, look for ships or sit on the bench; now and then one has
## to know what it looks like inside, and a friend pulls them back by the belt. For a salute they pull the guns back, ram the
## powder in, push them out again, and then it is loud. In a salute everything follows its ticks, else the seconds of the view.
## The things (guns, smoke, kegs) are drawn by CitizensView from things().

## Poses of citizen.gdshader.
const HAT := 318.0
const RAM := 320.0
const PEEK := 322.0
const LIGHTS := 324.0
const RUB := 326.0
const PULL := 328.0
const LAST := 330.0
const EARS := 316.0
const PUSH := 164.0
const KNEEL := 60.0
const SITS := 11.0
const WAVES := 17.0
const SPYGLASS := 168.0
const CLAPS := 70.0

const PACE := 1.35
const STEP := 1.3
const FAR := 170.0
## How far from the wall the middle of a gun is when it looks out, how far it is pulled back, and how it jumps in a shot.
const AHEAD := 1.05
const ROLLS := 1.15
const JUMPS := 0.6
## Where people stand at a gun: [beside, away from the wall]. The side is that of LANE.
const REAR := 3.55
const FRONT := 0.4
const ASIDE := 1.0
const LANE: Array[float] = [1.0, 1.0, -1.0]
const AISLE := -1.1
## Seconds: cleaning a gun (with the ticks of a salute, only slower), looking into it, and until a friend sees that.
const CLEAN_PACE := 2.4
const RAM_PACE := 1.0
const PEEKS := 13.0
const SEEN := 3.0
const RUBS := 26.0
const SMOKE := 26.0
const SECOND := 0.29
const GULL_AWAY := 24.0

enum Does { CLEAN, PEEK, RESCUE, RUB, HEAP, LOOK, SIT, BRING, SALUTE, WAIT }

const LOOKOUT := Vector3(2.15, BatteryModels.DECK, 2.3)
const GATE := Vector3(0, 0, -3.95)


class Gunner:
	extends RefCounted
	var at := GATE
	var yaw := 0.0
	var does := Does.WAIT
	## The gun it is about.
	var gun := 0
	var way: Array[Vector3] = []
	var walked := 0.0
	var since := 0.0
	var long := 0.0
	var turns := 0
	## Where they were when a salute began.
	var from := GATE
	var pose := 0.0


class Fort:
	extends RefCounted
	var flag := MeshInstance3D.new()
	var gull := MeshInstance3D.new()
	var glass := MeshInstance3D.new()
	var crew: Dictionary[int, Gunner] = {}
	## How far each gun is pulled back (m), and how many stand there for the eye; the next one is on its way up.
	var back: Array[float] = [0.0, 0.0, 0.0]
	var guns := -1
	var rolls := -1.0
	var gull_gone := 99.0
	var bangs := 0.0
	var salute := -1

	func parts() -> Array[MeshInstance3D]:
		return [flag, gull, glass]


var rig: CameraRig
var citizens: CitizensView
var _sim: Simulation
var _clock: SimClock
var _forts: Dictionary[int, Fort] = {}
var _wood: Material
var _seconds := 0.0


func setup(sim: Simulation, clock: SimClock, wood: Material) -> void:
	_sim = sim
	_clock = clock
	_wood = wood
	process_priority = -1


func _process(delta: float) -> void:
	if _sim:
		update(delta if _clock == null or not _clock.paused else 0.0)


func update(delta: float) -> void:
	_seconds += delta
	var there: Dictionary[int, bool] = {}
	for b: Building in _sim.battery.batteries():
		there[b.id] = true
		if not _forts.has(b.id):
			_forts[b.id] = _new_fort()
		var f := _forts[b.id]
		_crew(b, f, delta)
		_guns(b, f, delta)
		_flag_and_gull(b, f, delta)
	for id: int in _forts.keys():
		if not there.has(id):
			for part: MeshInstance3D in _forts[id].parts():
				part.queue_free()
			_forts.erase(id)


func _new_fort() -> Fort:
	var f := Fort.new()
	f.flag.mesh = ShipMesh.flag()
	f.gull.mesh = BatteryModels.gull(0)
	f.glass.mesh = FleetView.spyglass()
	for part: MeshInstance3D in f.parts():
		part.material_override = ShipRig.cloth(-100.0, &"wave", 0.11) if part == f.flag else _wood
		add_child(part)
	return f


func _part() -> float:
	return _clock.alpha() if _clock else 0.0


## Ticks since the last salute there began, also some time after it (-1 = long ago).
func _salute_time(b: Building) -> float:
	var s: Battery.Salute = _sim.battery.salutes.get(b.id)
	if s == null:
		return -1.0
	var t := _sim.tick - s.tick + _part()
	return t if t < Battery.length(s) + SMOKE else -1.0


# --- places ---------------------------------------------------------------------------------------------------

## A place at a gun, on the floor: so far to its side (towards the lane), so far from the wall.
static func at_gun(gun: int, beside: float, away: float) -> Vector3:
	return BatteryModels.port(gun) * Vector3(beside * LANE[gun], 0, -away)


static func facing(gun: int, turned := 0.0) -> float:
	return BatteryModels.AIM[gun] + turned


static func place_of(does: Does, gun: int, rank: int) -> Vector3:
	match does:
		Does.CLEAN, Does.PEEK, Does.BRING:
			return at_gun(gun, 0.0, REAR)
		Does.RESCUE:
			return at_gun(gun, ASIDE, 1.0)
		Does.RUB:
			return at_gun(gun, 0.72, 1.45)
		Does.HEAP:
			var s := signf(BatteryModels.HEAPS[gun % 2].x)
			return Vector3(s * 4.35, BatteryModels.DECK, -0.8)
		Does.LOOK:
			return LOOKOUT
		Does.SIT:
			return Vector3(BatteryModels.BENCH.position.x + 0.5 + 0.85 * (rank % 2), 0, BatteryModels.BENCH.get_center().y + 0.03)
	return Vector3([-0.9, 0.0, 0.9][rank % 3], BatteryModels.DECK, AISLE)


static func yaw_of(does: Does, gun: int) -> float:
	match does:
		Does.RESCUE:
			# towards whoever has their head in it
			var to := at_gun(gun, 0.0, FRONT) - at_gun(gun, ASIDE, 1.0)
			return atan2(to.x, to.z)
		Does.RUB:
			return facing(gun, -PI * 0.5 * LANE[gun])
		Does.HEAP:
			var to := BatteryModels.HEAPS[gun % 2] - place_of(Does.HEAP, gun, 0)
			return atan2(to.x, to.z)
		Does.SIT, Does.LOOK, Does.WAIT:
			return 0.0
	return facing(gun)


## From the aisle behind the guns to a place there.
static func _in(does: Does, gun: int) -> Array[Vector3]:
	var y := BatteryModels.DECK
	match does:
		Does.RESCUE, Does.RUB:
			var lane := at_gun(gun, ASIDE, 2.6)
			return [Vector3(lane.x, y, AISLE), lane]
		Does.LOOK:
			return [Vector3(1.55, y, AISLE), Vector3(1.55, y, 0.6)]
		Does.HEAP:
			return [Vector3(signf(BatteryModels.HEAPS[gun % 2].x) * 4.0, y, AISLE)]
		Does.SIT:
			return [Vector3(0, y, AISLE), Vector3(0, 0, -3.4), Vector3(1.4, 0, -2.2), Vector3(2.9, 0, -2.25)]
	return [Vector3(at_gun(gun, 0.0, REAR).x, y, AISLE)]


static func path(at: Vector3, was: Does, was_gun: int, does: Does, gun: int, rank: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if at.distance_to(GATE) < 0.6:
		out.append(Vector3(0, 0, -3.4))
		out.append(Vector3(0, BatteryModels.DECK, AISLE))
	elif was in [Does.CLEAN, Does.PEEK, Does.SALUTE] and at.distance_to(at_gun(was_gun, 0.0, REAR)) > 0.8:
		out.append(at_gun(was_gun, ASIDE, 2.6))
		out.append(Vector3(at_gun(was_gun, ASIDE, 2.6).x, BatteryModels.DECK, AISLE))
	else:
		out = _in(was, was_gun)
		out.reverse()
	if does == Does.BRING:
		out.append(Vector3(0, BatteryModels.DECK, AISLE))
		out.append(Vector3(0, 0, -3.4))
		out.append(GATE)
		return out
	out.append_array(_in(does, gun))
	out.append(place_of(does, gun, rank))
	return out


# --- who does what --------------------------------------------------------------------------------------------

func _crew(b: Building, f: Fort, delta: float) -> void:
	var present := _sim.battery.present(b)
	var here: Dictionary[int, bool] = {}
	for c: Citizen in present:
		here[c.id] = true
	for id: int in f.crew.keys():
		if not here.has(id):
			f.crew.erase(id)
	var fresh := delta == 0.0 or _seconds < 0.5
	var t := _sim.battery.since(b) + _part() if _sim.battery.since(b) >= 0 else -1.0
	for i: int in present.size():
		var c := present[i]
		var g: Gunner = f.crew.get(c.id)
		if g == null:
			g = Gunner.new()
			f.crew[c.id] = g
			_choose(b, f, c, g, i)
			if fresh:
				g.at = place_of(g.does, g.gun, i)
				g.yaw = yaw_of(g.does, g.gun)
				g.way.clear()
		if t >= 0.0:
			_drill(b, f, g, i, t, delta)
			continue
		if g.does == Does.SALUTE:
			_choose(b, f, c, g, i)
		if g.way.is_empty():
			g.since += delta
			_busy(b, f, c, g, i, delta)
		else:
			g.pose = 1.0 + fposmod(g.walked / STEP, 1.0) * 0.998
			_walk(g, delta)


func _go(g: Gunner, does: Does, gun: int, long: float, rank: int) -> void:
	g.way = path(g.at, g.does, g.gun, does, gun, rank)
	g.does = does
	g.gun = gun
	g.since = 0.0
	g.long = long
	g.turns += 1


func _taken(f: Fort, but: Gunner, does: Does, gun := -1) -> bool:
	return f.crew.values().any(func(g: Gunner) -> bool: return g != but and g.does == does and (gun < 0 or g.gun == gun))


## Somebody is at the gun, or it is not there.
func _busy_gun(f: Fort, but: Gunner, gun: int) -> bool:
	return gun >= f.guns or f.crew.values().any(func(g: Gunner) -> bool: return g != but and g.gun == gun and g.does in [Does.CLEAN, Does.PEEK, Does.RESCUE, Does.RUB])


func _choose(b: Building, f: Fort, c: Citizen, g: Gunner, rank: int) -> void:
	if f.guns >= 0 and f.guns < Battery.guns(b) and not _taken(f, g, Does.BRING):
		_go(g, Does.BRING, f.guns, 99.0, rank)
		f.rolls = -1.0
		return
	# somebody has their head in a gun
	for other: Gunner in f.crew.values():
		if other != g and other.does == Does.PEEK and other.way.is_empty() and other.since < 9.0 and not _taken(f, g, Does.RESCUE):
			_go(g, Does.RESCUE, other.gun, 99.0, rank)
			return
	var h := absi(hash(Vector3i(c.id, g.turns, _sim.calendar.day(_sim.tick))))
	var order: Array[Does] = [Does.CLEAN, Does.LOOK, Does.RUB, Does.HEAP, Does.PEEK, Does.SIT, Does.RUB, Does.CLEAN]
	if _sim.weather.raining():
		order = [Does.LOOK, Does.RUB, Does.HEAP]
	for i: int in order.size():
		var does := order[(h + i) % order.size()]
		var gun := rank % Battery.GUNS
		if does == g.does and does != Does.RUB:
			continue
		if does in [Does.CLEAN, Does.PEEK, Does.RUB]:
			if _busy_gun(f, g, gun):
				gun = (gun + 1) % Battery.GUNS
			if _busy_gun(f, g, gun):
				continue
			# who looks into a gun wants to be seen
			if does == Does.PEEK and f.crew.size() < 2:
				continue
		elif does == Does.HEAP:
			gun = h / 8 % 2
			if _taken(f, g, does, gun):
				continue
		elif does == Does.LOOK and _taken(f, g, does):
			continue
		_go(g, does, gun, {Does.RUB: RUBS, Does.HEAP: 18.0, Does.LOOK: 16.0, Does.SIT: 22.0}.get(does, 99.0) as float + c.id % 5, rank)
		return
	_go(g, Does.WAIT, rank % 3, 8.0, rank)


## Ticks of the drill after so many seconds of cleaning: slow while the sponge is in.
static func clean_time(since: float, rams := RAM_PACE) -> float:
	var t := Battery.THERE + since * CLEAN_PACE
	if t <= Battery.BEFORE:
		return t
	t = Battery.BEFORE + (since - (Battery.BEFORE - Battery.THERE) / CLEAN_PACE) * rams
	if t <= Battery.RAMMED:
		return t
	return Battery.RAMMED + (since - (Battery.BEFORE - Battery.THERE) / CLEAN_PACE - (Battery.RAMMED - Battery.BEFORE) / rams) * CLEAN_PACE


func _busy(b: Building, f: Fort, c: Citizen, g: Gunner, rank: int, delta: float) -> void:
	var turn := 1.0 - exp(-7.0 * delta)
	var aim := yaw_of(g.does, g.gun)
	var beat := func(seconds: float) -> float: return fposmod(g.since / seconds, 1.0) * 0.998
	match g.does:
		Does.CLEAN, Does.PEEK:
			var peeks := g.does == Does.PEEK
			var t := clean_time(g.since, (Battery.RAMMED - Battery.BEFORE) / PEEKS if peeks else RAM_PACE)
			f.back[g.gun] = pulled(t) * ROLLS
			var where := drill(g.gun, t)
			g.at = Vector3(where.x, BatteryModels.DECK, where.y)
			g.yaw = lerp_angle(g.yaw, where.z, turn)
			g.pose = drill_pose(t, g.since)
			if peeks and t >= Battery.BEFORE and t < Battery.RAMMED:
				g.pose = PEEK + clampf((t - Battery.BEFORE) / (Battery.RAMMED - Battery.BEFORE), 0.0, 1.0) * 0.998
			if t >= Battery.OUT:
				g.does = Does.CLEAN
				_choose(b, f, c, g, rank)
			return
		Does.RESCUE:
			var friend: Gunner = null
			for other: Gunner in f.crew.values():
				if other != g and other.does == Does.PEEK and other.gun == g.gun:
					friend = other
			if friend == null or friend.pose < PEEK or friend.pose >= PEEK + 2.0:
				g.pose = 0.0
				if friend == null or g.since > 5.0:
					_choose(b, f, c, g, rank)
					return
			else:
				g.pose = WAVES + beat.call(0.7) if g.since < SEEN * 0.5 else PULL + beat.call(1.1)
		Does.RUB:
			g.pose = RUB + beat.call(1.5)
		Does.HEAP:
			g.pose = KNEEL + beat.call(2.2)
		Does.LOOK:
			aim += 0.7 * sin(g.since * 0.4)
			g.pose = SPYGLASS + 0.5 if g.since > 0.6 else 0.0
		Does.SIT:
			g.pose = SITS
		Does.BRING:
			# behind the gun, all the way up
			if f.guns >= Battery.guns(b):
				_choose(b, f, c, g, rank)
				return
			if f.rolls < 0.0:
				f.rolls = 0.0
			f.rolls += delta * 0.55
			var gun := rolling(f.guns, f.rolls)
			var dir := gun.basis.z
			g.at = gun.origin - dir * 1.55
			g.at.y = BatteryModels.floor_at(Vector2(g.at.x, g.at.z))
			g.yaw = lerp_angle(g.yaw, atan2(dir.x, dir.z), turn)
			g.pose = PUSH + fposmod(f.rolls / STEP, 1.0) * 0.998
			if f.rolls >= roll_length(f.guns):
				f.guns += 1
				f.rolls = -1.0
				g.does = Does.CLEAN
				g.gun = f.guns - 1
				_choose(b, f, c, g, rank)
			return
		_:
			g.pose = 0.0
	g.yaw = lerp_angle(g.yaw, aim, turn)
	if f.guns >= 0 and f.guns < Battery.guns(b) and not _taken(f, g, Does.BRING) and g.does not in [Does.PEEK, Does.RESCUE] or g.since >= g.long:
		_choose(b, f, c, g, rank)


func _walk(g: Gunner, delta: float) -> void:
	var left := delta
	while left > 0.0 and not g.way.is_empty():
		var to := g.way[0]
		var far := g.at.distance_to(to)
		var flat := Vector2(to.x - g.at.x, to.z - g.at.z)
		if flat.length() > 0.05:
			g.yaw = lerp_angle(g.yaw, atan2(flat.x, flat.y), 1.0 - exp(-9.0 * delta))
		if PACE * left >= far:
			g.at = to
			g.walked += far
			left -= far / PACE
			g.way.pop_front()
		else:
			g.at = g.at.move_toward(to, PACE * left)
			g.walked += PACE * left
			left = 0.0


# --- a new gun ------------------------------------------------------------------------------------------------

## From the way in to its place, pulled back.
static func _roll_way(gun: int) -> Array[Vector2]:
	var to := at_gun(gun, 0.0, AHEAD + ROLLS)
	if gun == 1:
		return [Vector2(0, -3.2), Vector2(0, -1.4), Vector2(to.x, to.z)]
	return [Vector2(0, -3.2), Vector2(0, -1.4), Vector2(signf(to.x) * 0.9, -0.75), Vector2(to.x, to.z)]


static func roll_length(gun: int) -> float:
	var way := _roll_way(gun)
	var all := 0.0
	for i: int in range(1, way.size()):
		all += way[i].distance_to(way[i - 1])
	return all


static func rolling(gun: int, gone: float) -> Transform3D:
	var way := _roll_way(gun)
	var on := func(s: float) -> Vector2:
		for i: int in range(1, way.size()):
			var far := way[i].distance_to(way[i - 1])
			if s <= far:
				return way[i - 1].lerp(way[i], s / far)
			s -= far
		return way[-1]
	var at: Vector2 = on.call(clampf(gone, 0.0, roll_length(gun)))
	var all := roll_length(gun)
	var before: Vector2 = on.call(maxf(gone - 0.6, 0.0))
	var after: Vector2 = on.call(minf(gone + 0.4, all))
	var dir := after - before
	var yaw := lerp_angle(atan2(dir.x, dir.y), BatteryModels.AIM[gun], smoothstep(all - 1.0, all, gone))
	var rise := (BatteryModels.floor_at(after) - BatteryModels.floor_at(before)) / maxf(dir.length(), 0.2)
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan(rise)), Vector3(at.x, BatteryModels.floor_at(at), at.y))


# --- the drill ------------------------------------------------------------------------------------------------

## How far a gun is pulled back at a tick of the drill (0..1).
static func pulled(t: float) -> float:
	return smoothstep(Battery.THERE, Battery.PULLED, t) * (1.0 - smoothstep(Battery.BEHIND, Battery.OUT, t))


## Where its gunner is then (x, z, direction).
static func drill(gun: int, t: float) -> Vector3:
	var rear := func(k: float) -> Vector3: return at_gun(gun, 0.0, REAR - (1.0 - k) * ROLLS)
	var way: Array[Vector3] = [at_gun(gun, 0.0, REAR), at_gun(gun, ASIDE, REAR - 0.5), at_gun(gun, ASIDE, 0.75), at_gun(gun, 0.0, FRONT)]
	var at: Vector3
	var yaw := facing(gun)
	if t < Battery.PULLED:
		at = rear.call(pulled(t))
	elif t < Battery.BEFORE:
		var s := _along(way, (t - Battery.PULLED) / (Battery.BEFORE - Battery.PULLED))
		at = s[0]
		yaw = s[1]
	elif t < Battery.RAMMED:
		at = way[-1]
		yaw = facing(gun, PI)
	elif t < Battery.BEHIND:
		way.reverse()
		var s := _along(way, (t - Battery.RAMMED) / (Battery.BEHIND - Battery.RAMMED))
		at = s[0]
		yaw = s[1]
	elif t < Battery.OUT:
		at = rear.call(pulled(t))
	else:
		var side := at_gun(gun, ASIDE, 2.15)
		var behind: Vector3 = rear.call(0.0)
		at = behind.lerp(side, smoothstep(Battery.OUT, Battery.READY - 1.0, t))
		if t < Battery.READY - 1.5:
			var to := side - behind
			yaw = atan2(to.x, to.z)
	return Vector3(at.x, at.z, yaw)


static func _along(way: Array[Vector3], share: float) -> Array:
	var all := 0.0
	for i: int in range(1, way.size()):
		all += way[i].distance_to(way[i - 1])
	var s := share * all
	for i: int in range(1, way.size()):
		var far := way[i].distance_to(way[i - 1])
		if s <= far or i == way.size() - 1:
			var dir := way[i] - way[i - 1]
			return [way[i - 1].lerp(way[i], clampf(s / far, 0.0, 1.0)), atan2(dir.x, dir.z)]
		s -= far
	return [way[-1], 0.0]


static func drill_pose(t: float, time: float) -> float:
	if t < Battery.PULLED:
		return PULL + fposmod(time / 1.1, 1.0) * 0.998 if t > Battery.THERE else 0.0
	if t < Battery.BEFORE or t >= Battery.RAMMED and t < Battery.BEHIND:
		return 1.0 + fposmod(time * 1.7, 1.0) * 0.998
	if t < Battery.RAMMED:
		return RAM + fposmod(time / 1.25, 1.0) * 0.998
	if t < Battery.OUT:
		return PUSH + fposmod(time * 1.1, 1.0) * 0.998
	return 1.0 + fposmod(time * 1.7, 1.0) * 0.998 if t < Battery.READY - 1.0 else 0.0


## A tick of a salute for one of them; rank also says which gun is theirs.
func _drill(b: Building, f: Fort, g: Gunner, rank: int, t: float, delta: float) -> void:
	var s := _sim.battery.salutes[b.id]
	var gun := rank % Battery.GUNS
	if g.does != Does.SALUTE:
		g.way = path(g.at, g.does, g.gun, Does.CLEAN, gun, rank)
		g.way.push_front(g.at)
		g.does = Does.SALUTE
		g.gun = gun
		g.since = 0.0
	g.since += delta
	var turn := 1.0 - exp(-10.0 * delta) if delta > 0.0 else 1.0
	if t < Battery.THERE and g.way.size() > 1:
		var where := _along(g.way, t / Battery.THERE)
		g.at = where[0]
		g.yaw = lerp_angle(g.yaw, where[1], turn)
		g.pose = 1.0 + fposmod(_seconds * 1.9, 1.0) * 0.998
		return
	g.way.clear()
	if gun >= s.guns:
		# without a gun: at the back, with the fingers in the ears
		g.at = place_of(Does.WAIT, 0, rank)
		g.yaw = lerp_angle(g.yaw, 0.0, turn)
		g.pose = EARS + fposmod(_seconds / 1.7, 1.0) * 0.998
		return
	var spot := drill(gun, t)
	g.at = Vector3(spot.x, BatteryModels.DECK, spot.y)
	g.pose = drill_pose(t, _seconds)
	var aim := spot.z
	if t >= Battery.READY - 1.0:
		var mine := Battery.bang(gun)
		var last := Battery.bang(s.guns - 1)
		if t > mine - 5.0 and t < mine + 1.5:
			# the match goes to the gun, with the other hand on the ear
			aim = facing(gun, -PI * 0.5 * LANE[gun])
			g.pose = LIGHTS + clampf((t - mine + 5.0) / 6.5, 0.0, 1.0) * 0.998
		elif t < last + 2.5 or s.answered and t >= Battery.answer(s, 0) - 2.0 and t < Battery.answer(s, 1) + 2.0:
			g.pose = EARS + fposmod(_seconds / 1.7 + rank * 0.3, 1.0) * 0.998
		else:
			g.pose = (WAVES if rank % 2 else CLAPS) + fposmod(_seconds * 1.4 + rank * 0.4, 1.0) * 0.998
	g.yaw = lerp_angle(g.yaw, aim, turn)


# --- guns, smoke, kegs ----------------------------------------------------------------------------------------

func _guns(b: Building, f: Fort, delta: float) -> void:
	var have := Battery.guns(b)
	if f.guns < 0 or f.guns > have or f.crew.is_empty() or delta == 0.0 and f.rolls < 0.0:
		f.guns = have
		f.rolls = -1.0
	var t := _sim.battery.since(b) + _part() if _sim.battery.since(b) >= 0 else -1.0
	if t < 0.0:
		for i: int in Battery.GUNS:
			var held := f.crew.values().any(func(g: Gunner) -> bool: return g.gun == i and g.does in [Does.CLEAN, Does.PEEK] and g.way.is_empty())
			if not held:
				f.back[i] = move_toward(f.back[i], 0.0, delta * 0.5)
	else:
		f.guns = have
		for i: int in Battery.GUNS:
			var shot := t - Battery.bang(i)
			var jump := JUMPS * (1.0 - exp(-shot * 2.4)) * (1.0 - smoothstep(4.0, 11.0, shot)) if shot >= 0.0 else 0.0
			f.back[i] = (pulled(t) * ROLLS if f.crew.size() > i else 0.0) + jump
	# what is heard: each bang once
	var s: Battery.Salute = _sim.battery.salutes.get(b.id)
	var heard := _salute_time(b)
	if s and heard >= 0.0:
		var before := f.bangs if f.salute == s.tick else heard
		for i: int in s.guns:
			_heard(before, heard, Battery.bang(i), BuildingModels.within(b, _muzzle(i)).origin)
		if s.answered:
			for i: int in Battery.ANSWERS:
				_heard(before, heard, Battery.answer(s, i), _ship_side(b, s, i).origin)
		f.salute = s.tick
		f.bangs = heard


func _heard(before: float, now: float, bang: float, at: Vector3) -> void:
	if citizens and before < bang and now >= bang and now < bang + 4.0:
		citizens.bangs.append(at)


static func _muzzle(gun: int) -> Transform3D:
	return BatteryModels.port(gun) * Transform3D(Basis.IDENTITY, Vector3(0, BatteryModels.AXIS + 0.06, BatteryModels.MUZZLE - AHEAD + 0.15))


## The side of the saluted ship that looks at the battery; +z = towards it.
func _ship_side(b: Building, s: Battery.Salute, shot: int) -> Transform3D:
	var pose := Vector3.INF
	if s.ship == 0 and _sim.harbour.ship:
		pose = _sim.harbour.ship.pose(_sim.tick + _part())
	elif s.ship > 0 and _sim.fleet.boats.has(s.ship):
		pose = _sim.fleet.boats[s.ship].pose(_sim.tick + _part())
	if pose == Vector3.INF:
		return Transform3D(Basis.IDENTITY, Vector3(0, -50, 0))
	var here := Vector2(pose.x, pose.y)
	var along := Vector2(sin(pose.z), cos(pose.z))
	var out := Vector2(along.y, -along.x)
	if out.dot(b.middle() - here) < 0.0:
		out = -out
	var at := here + along * (2.5 - 3.0 * shot) + out * 3.0
	return Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(at.x, _sim.region.water_level_m() + 2.1, at.y))


## [name of CitizenMeshes.load_of, place in the world] of everything that is there now.
func things(b: Building) -> Array[Array]:
	var out: Array[Array] = []
	var f: Fort = _forts.get(b.id)
	if f == null or rig and b.middle().distance_to(Vector2(rig.target.x, rig.target.z)) > FAR * 1.6:
		return out
	for i: int in f.guns:
		out.append([&"cannon_gun", BuildingModels.within(b, BatteryModels.port(i) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -AHEAD - f.back[i])))])
	if f.guns < Battery.guns(b):
		out.append([&"cannon_gun", BuildingModels.within(b, rolling(f.guns, maxf(f.rolls, 0.0)))])
	for i: int in mini(b.input.get(Battery.POWDER, 0), 4):
		@warning_ignore("integer_division")
		out.append([&"powder_barrel", BuildingModels.within(b, Transform3D(Basis(Vector3.UP, i * 0.8), BatteryModels.KEGS + Vector3(0.05 + 0.5 * (i % 2), 0, 0.04 + 0.5 * (i / 2))))])
	var t := _salute_time(b)
	if t >= 0.0:
		var s := _sim.battery.salutes[b.id]
		for i: int in s.guns:
			for thing: Array in shot(t - Battery.bang(i), s.tick + i):
				out.append([thing[0], BuildingModels.within(b, _muzzle(i) * (thing[1] as Transform3D))])
			# a spark at the touch hole
			var burns := t - Battery.bang(i)
			if burns > -1.6 and burns < 0.4:
				for k: int in 4:
					var a := t * 7.0 + k * 1.7
					out.append([&"forge_spark", BuildingModels.within(b, BatteryModels.port(i) * Transform3D(Basis(Vector3.UP, a), Vector3(0.08 * cos(a), BatteryModels.AXIS + 0.3 + 0.1 * fposmod(a, 1.0), -AHEAD - 0.7 + 0.08 * sin(a))))])
		if s.answered:
			for i: int in Battery.ANSWERS:
				var u := t - Battery.answer(s, i)
				if u >= 0.0:
					var side := _ship_side(b, s, i)
					for thing: Array in shot(u, s.tick + 10 + i):
						out.append([thing[0], side * (thing[1] as Transform3D)])
	return out


## A shot from a muzzle at 0 along +z, so many ticks ago: a flash, a ring, and a long white cloud that stays over the water.
static func shot(t: float, id: int) -> Array[Array]:
	var out: Array[Array] = []
	if t < 0.0 or t > SMOKE:
		return out
	var s := t * SECOND
	if s < 0.2:
		out.append([&"flash", Transform3D(Basis.from_scale(Vector3(0.7, 0.7, 1.6) * (0.5 + 4.0 * s)), Vector3(0, 0, 0.5 + 2.0 * s))])
	var over := SMOKE * SECOND
	for i: int in 30:
		var far := RegionGenerator.hash01(71, i, id)
		var a := RegionGenerator.hash01(72, i, id) * TAU
		var out_of := 1.0 - exp(-s * lerpf(2.4, 4.4, RegionGenerator.hash01(73, i, id)))
		var life := lerpf(0.5, 1.0, RegionGenerator.hash01(74, i, id)) * over
		var fades := 1.0 - smoothstep(0.35, 1.0, s / life)
		if fades <= 0.02:
			continue
		var z := lerpf(0.2, 4.6, far) * out_of
		var wide := (0.15 + 0.85 * far) * out_of * (1.0 + 0.12 * s)
		var at := Vector3(cos(a) * wide, sin(a) * wide * 0.7 + 0.32 * s * (0.6 + far), z + 0.1 * s)
		out.append([&"smoke_white", Transform3D(Basis(Vector3.UP, a * 2.0 + s * 0.3).scaled(Vector3.ONE * (0.35 + 1.15 * out_of * (0.6 + 0.6 * far)) * fades), at)])
	return out


# --- the flag, the gull, the glass -----------------------------------------------------------------------------

func _flag_and_gull(b: Building, f: Fort, delta: float) -> void:
	var near := rig == null or b.middle().distance_to(Vector2(rig.target.x, rig.target.z)) < FAR
	f.flag.visible = near
	f.flag.global_transform = BuildingModels.within(b, Transform3D(Basis(Vector3.UP, deg_to_rad(-60.0)).scaled(Vector3.ONE * 0.85), BatteryModels.MAST + Vector3(0, BatteryModels.MAST_TOP - 0.1, 0)))
	f.glass.visible = false
	# the gull likes the gun in the middle, as long as nobody wants anything from it
	var t := _salute_time(b)
	var scared := t >= 0.0 or f.back[1] > 0.02 or f.crew.values().any(func(g: Gunner) -> bool: return g.gun == 1 and g.does in [Does.CLEAN, Does.PEEK, Does.RUB, Does.RESCUE] or g.does == Does.LOOK and g.way.is_empty())
	if delta == 0.0 and not scared:
		f.gull_gone = 99.0
	if scared:
		if f.gull_gone > GULL_AWAY:
			f.gull_gone = 0.0
		f.gull_gone = minf(f.gull_gone + delta, 4.0)
	else:
		f.gull_gone += delta
	var sits := f.gull_gone > GULL_AWAY and f.guns > 1
	var flies := f.gull_gone < 2.6 and f.guns > 1
	f.gull.visible = near and (sits or flies) and _sim.battery.daylight()
	if not f.gull.visible:
		return
	var perch := BatteryModels.port(1) * Vector3(0, BatteryModels.AXIS + 0.22, -0.65)
	if sits:
		f.gull.mesh = BatteryModels.gull(0)
		var turn := 0.5 * signf(sin(_seconds * 0.9)) + (0.4 if fposmod(_seconds, 6.0) < 1.2 else 0.0)
		f.gull.global_transform = BuildingModels.within(b, Transform3D(Basis(Vector3.UP, turn), perch))
	else:
		var u := f.gull_gone
		f.gull.mesh = BatteryModels.gull(1 + int(fposmod(u * 7.0, 1.0) > 0.5))
		f.gull.global_transform = BuildingModels.within(b, Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -0.35), perch + Vector3(1.6 * u, 1.9 * u, 3.4 * u)))


# --- for CitizensView -----------------------------------------------------------------------------------------

## Where somebody of the crew is (in the building; direction in w) and the pose.
func look(b: Building, c: Citizen) -> Array:
	var f: Fort = _forts.get(b.id)
	var g: Gunner = f.crew.get(c.id) if f else null
	if g == null:
		return [Vector4(0, BatteryModels.DECK, AISLE, 0.0), 0.0]
	return [Vector4(g.at.x, g.at.y, g.at.z, g.yaw), g.pose]


## The spyglass, once their place in the world is known.
func hold(b: Building, body: Transform3D, pose: float) -> void:
	var f: Fort = _forts.get(b.id)
	if f and pose >= SPYGLASS and pose < SPYGLASS + 1.5:
		f.glass.visible = true
		f.glass.global_transform = body * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.47, 0.2))


static func sits(pose: float) -> bool:
	return pose == SITS


static func tool_of(pose: float) -> StringName:
	return &"rammer" if pose >= RAM and pose < RAM + 2.0 else &"linstock" if pose >= LIGHTS and pose < LIGHTS + 2.0 else &"rag" if pose >= RUB and pose < RUB + 2.0 else &""


## How a gun and whoever pushes it go along the street: the gun is before them.
static func before(gone: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, 0.012 * sin(gone * 5.0)), Vector3(0, 0, 1.55))


## A bang was here not long ago (ticks since the last one, -1 = none).
func since_bang() -> float:
	var best := -1.0
	for b: Building in _sim.battery.batteries():
		var t := _salute_time(b)
		if t < 0.0:
			continue
		var s := _sim.battery.salutes[b.id]
		for i: int in s.guns:
			var u := t - Battery.bang(i)
			if u >= -0.3 and (best < 0.0 or u < best):
				best = maxf(u, 0.0)
	return best
