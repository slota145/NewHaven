class_name WatchView
extends Node3D
## The guards at the watch houses (NightWatch) as one sees them: the one at the striped box and the ceremony when somebody
## else takes over, wooden swords against straw, the bow, a shield that has to shine, hands over the fire, a look from the
## tower, the sergeant who knows better, and now and then somebody asleep on their halberd. Also what moves there: the
## dummies, the bell, the pennant and the fire, and the lanterns of the patrols at night. CitizensView asks look().

## Poses of citizen.gdshader.
const ATTENTION := 284.0
const MARCH := 286.0
const LAMP := 288.0
const LAMP_UP := 290.0
const SALUTE := 292.0
const DOZE := 294.0
const STROKE := 296.0
const STUCK := 298.0
const POLISH := 300.0
const FAR_LOOK := 302.0
const ORDERS := 304.0
const LAST := 306.0
const BELL := 148.0
const BOW := 62.0
const WARM := 134.0
const SITS := 11.0

const PACE := 1.35
const STEP := 1.3
const FAR := 170.0
## Seconds: a salute, two strokes, how long a sword is stuck, one arrow and its flight, a nap.
const SALUTES := 3.2
const STROKES := 2.4
const STUCKS := 5.0
const SHOT := 5.6
const LOOSE := 0.72
const FLIGHT := 0.45
const NAP := 15.0
const ROBIN_EVERY := 110.0
const ROBIN_FROM := 30.0
const ROBIN_STAYS := 34.0
const RINGS := 4.0
const LIGHTS := 3

enum Does { SENTRY, RELIEF, SWORD_A, SWORD_B, BOW, ORDERS, POLISH, WARM_A, WARM_B, TOWER, TOWER_B, TABLE_A, TABLE_B, BELL, LEAVE }

const GATE := Vector3(0.6, WatchHouseModels.SAND_Y, 5.95)
const HUB := Vector3(0.4, WatchHouseModels.SAND_Y, 4.25)
const YARD := Vector3(0.5, WatchHouseModels.SAND_Y, 1.7)
const IN := Vector3(3.1, WatchHouseModels.FLOOR, 1.6)
const HALL := Vector3(3.1, WatchHouseModels.FLOOR, -1.25)
const TOWER_IN := Vector3(-1.9, WatchHouseModels.FLOOR, -1.25)
const LADDER := Vector3(-4.95, WatchHouseModels.FLOOR, -2.3)
const ON_TOP := Vector3(-4.95, WatchHouseModels.LOOKOUT, -2.3)
## [place, direction] of each Does.
const PLACES: Dictionary[int, Array] = {
	Does.SENTRY: [Vector3(2.7, WatchHouseModels.SAND_Y + 0.02, 5.42), 0.0],
	Does.RELIEF: [Vector3(1.55, WatchHouseModels.SAND_Y, 5.45), PI * 0.5],
	Does.SWORD_A: [Vector3(-4.7, WatchHouseModels.SAND_Y, 3.86), PI],
	Does.SWORD_B: [Vector3(-1.9, WatchHouseModels.SAND_Y, 3.86), PI],
	Does.BOW: [Vector3(0.1, WatchHouseModels.SAND_Y, 0.6), -PI * 0.5],
	Does.ORDERS: [Vector3(-3.3, WatchHouseModels.SAND_Y, 4.35), -2.0],
	Does.POLISH: [Vector3(5.6, WatchHouseModels.SAND_Y, 3.0), 0.0],
	Does.WARM_A: [Vector3(1.42, WatchHouseModels.SAND_Y, 3.5), 1.8],
	Does.WARM_B: [Vector3(3.2, WatchHouseModels.SAND_Y, 3.3), -PI * 0.5],
	Does.TOWER: [Vector3(-4.95, WatchHouseModels.LOOKOUT, -1.0), -0.3],
	Does.TOWER_B: [Vector3(-3.1, WatchHouseModels.LOOKOUT, -1.0), 0.4],
	Does.TABLE_A: [Vector3(0.7, WatchHouseModels.FLOOR, -1.75), PI],
	Does.TABLE_B: [Vector3(0.7, WatchHouseModels.FLOOR, -3.45), 0.0],
	Does.BELL: [Vector3(-4.0, WatchHouseModels.LOOKOUT, -1.7), PI],
	Does.LEAVE: [GATE, 0.0],
}


class Guard:
	extends RefCounted
	var at := GATE
	var yaw := PI
	var does := Does.LEAVE
	var way: Array[Vector3] = []
	var walked := 0.0
	var since := 0.0
	var long := 0.0
	var turns := 0


class House:
	extends RefCounted
	var dummies: Array[MeshInstance3D] = []
	var bell := MeshInstance3D.new()
	var pennant := MeshInstance3D.new()
	var robin := MeshInstance3D.new()
	var tongues: Array[MeshInstance3D] = []
	var fire := OmniLight3D.new()
	var guards: Dictionary[int, Guard] = {}
	## Who stands at the box for the eye; NightWatch.posts may already know the next one.
	var front := 0
	var ringing := 99.0
	var hits: Array[float] = [99.0, 99.0]
	## Arrows in the target or beside it, and how many of them are to be seen.
	var arrows: Array[MeshInstance3D] = []
	var shot := 0
	var burns := 0.0

	func parts() -> Array[Node3D]:
		var out: Array[Node3D] = [bell, pennant, robin, fire]
		out.append_array(dummies)
		out.append_array(tongues)
		out.append_array(arrows)
		return out


var rig: CameraRig
var citizens: CitizensView
var _sim: Simulation
var _clock: SimClock
var _wood: Material
var _glow: StandardMaterial3D
var _houses: Dictionary[int, House] = {}
var _lamps: Array[OmniLight3D] = []
var _seconds := 0.0


func setup(sim: Simulation, clock: SimClock, wood: Material) -> void:
	_sim = sim
	_clock = clock
	_wood = wood
	process_priority = -1
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.vertex_color_use_as_albedo = true
	_glow.vertex_color_is_srgb = true
	for i: int in LIGHTS:
		var light := OmniLight3D.new()
		light.light_color = Color("#ffd08c")
		light.omni_range = 7.5
		light.light_energy = 0.0
		light.visible = false
		add_child(light)
		_lamps.append(light)


func _process(delta: float) -> void:
	if _sim:
		update(delta if _clock == null or not _clock.paused else 0.0)


func update(delta: float) -> void:
	_seconds += delta
	var there: Dictionary[int, bool] = {}
	for b: Building in _sim.watch.houses():
		there[b.id] = true
		if not _houses.has(b.id):
			_houses[b.id] = _new_house()
		var h := _houses[b.id]
		_people(b, h, delta)
		var near := rig == null or b.middle().distance_to(Vector2(rig.target.x, rig.target.z)) < FAR
		_things(b, h, delta, near)
	for id: int in _houses.keys():
		if not there.has(id):
			for part: Node3D in _houses[id].parts():
				part.queue_free()
			_houses.erase(id)
	_carry_light(delta)


func _new_house() -> House:
	var h := House.new()
	for i: int in 2:
		var d := MeshInstance3D.new()
		d.mesh = WatchHouseModels.dummy(i)
		h.dummies.append(d)
	h.bell.mesh = WatchHouseModels.bell()
	h.pennant.mesh = WatchHouseModels.pennant()
	h.robin.mesh = WatchHouseModels.robin()
	h.robin.visible = false
	for i: int in 3:
		var t := MeshInstance3D.new()
		t.mesh = WatchHouseModels.tongue(i)
		h.tongues.append(t)
	for i: int in 4:
		var a := MeshInstance3D.new()
		a.mesh = CitizenMeshes.load_of(&"arrow")
		a.visible = false
		h.arrows.append(a)
	h.fire.light_color = Color("#ffb04a")
	h.fire.omni_range = 7.0
	var cloth := ShipRig.cloth(-100.0, &"wave", 0.1)
	for part: Node3D in h.parts():
		add_child(part)
		if part is MeshInstance3D:
			(part as MeshInstance3D).material_override = cloth if part == h.pennant else _glow if part in h.tongues else _wood
			if part in h.tongues:
				(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return h


# --- who does what ------------------------------------------------------------------------------------------

func _people(b: Building, h: House, delta: float) -> void:
	var here: Dictionary[int, bool] = {}
	var post: int = _sim.watch.posts.get(b.id, 0)
	for c: Citizen in _sim.watch.present(b):
		here[c.id] = true
		var g: Guard = h.guards.get(c.id)
		if g == null:
			g = Guard.new()
			h.guards[c.id] = g
			if delta == 0.0 or _seconds < 0.5:
				# a game that has just been loaded: everybody is at their place already
				_choose(b, h, c, g, post)
				g.at = PLACES[g.does][0]
				g.yaw = PLACES[g.does][1]
				g.way.clear()
			else:
				_choose(b, h, c, g, post)
	for id: int in h.guards.keys():
		if not here.has(id):
			h.guards.erase(id)
	if h.front and not h.guards.has(h.front):
		h.front = 0
	for c: Citizen in _sim.watch.present(b):
		var g := h.guards[c.id]
		if g.way.is_empty():
			g.since += delta
			_busy(b, h, c, g, post, delta)
		else:
			_walk(g, delta)


func _go(g: Guard, does: Does, long: float) -> void:
	g.way = path(g.at, g.does, does)
	g.does = does
	g.since = 0.0
	g.long = long
	g.turns += 1


func _taken(h: House, but: Guard, does: Does) -> bool:
	return h.guards.values().any(func(g: Guard) -> bool: return g != but and g.does == does)


static func night_time(minute: int) -> bool:
	return minute >= NightWatch.DUSK + 60 or minute < 6 * 60


## What a guard does next.
func _choose(b: Building, h: House, c: Citizen, g: Guard, post: int) -> void:
	if c.id == post:
		if h.front and h.front != c.id:
			_go(g, Does.RELIEF, 9999.0)
			# and somebody rings the bell for it
			if not night_time(_sim.calendar.minute_of_day(_sim.tick)):
				for other: Guard in h.guards.values():
					if other != g and other.does != Does.SENTRY:
						_go(other, Does.BELL, RINGS)
						break
		else:
			h.front = c.id
			_go(g, Does.SENTRY, 9999.0)
		return
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var night := night_time(minute)
	var winter := _sim.calendar.season(_sim.tick) == 3
	var order: Array[Does] = [Does.SWORD_A, Does.BOW, Does.SWORD_B, Does.POLISH, Does.SWORD_A, Does.TOWER, Does.SWORD_B, Does.BOW]
	if _sim.weather.raining():
		order = [Does.TABLE_A, Does.TABLE_B, Does.TOWER, Does.TABLE_A]
	elif night:
		order = [Does.WARM_A, Does.TOWER, Does.WARM_B, Does.TABLE_A]
	elif winter:
		order = [Does.SWORD_A, Does.WARM_A, Does.BOW, Does.WARM_B, Does.TOWER]
	if _sim.watch.is_sergeant(c) and not night and not _sim.weather.raining() \
			and h.guards.values().any(func(o: Guard) -> bool: return o != g and o.does in [Does.SWORD_A, Does.SWORD_B]):
		_go(g, Does.ORDERS, 22.0)
		return
	if g.does == Does.TOWER and not night and not _taken(h, g, Does.BELL):
		_go(g, Does.BELL, RINGS)
		return
	var first := absi(hash(Vector3i(c.id, g.turns, _sim.calendar.day(_sim.tick)))) % order.size()
	# whoever practises does not stay alone for long: the sergeant comes over
	if not night and not _sim.weather.raining() and g.turns % 3 != 2 and not _taken(h, g, Does.SWORD_A):
		for other: Citizen in _sim.watch.present(b):
			if other != c and other.id != post and _sim.watch.is_sergeant(other):
				_go(g, Does.SWORD_A, 46.0)
				return
	for i: int in order.size():
		var does := order[(first + i) % order.size()]
		if does != g.does and not _taken(h, g, does):
			var long := {Does.SWORD_A: 34.0, Does.SWORD_B: 34.0, Does.BOW: SHOT * 5.0, Does.POLISH: 32.0}.get(does, 24.0) as float
			_go(g, does, long + (c.id % 5))
			return
	_go(g, Does.WARM_B, 20.0)


func _busy(b: Building, h: House, c: Citizen, g: Guard, post: int, delta: float) -> void:
	var aim: float = PLACES[g.does][1]
	match g.does:
		Does.SENTRY:
			if post != c.id and (post == 0 or not h.guards.has(post)):
				# called away: nobody to take over
				h.front = 0
				_choose(b, h, c, g, post)
				return
			var other: Guard = h.guards.get(post)
			if post != c.id and other and other.does == Does.RELIEF and other.way.is_empty():
				aim = -PI * 0.5
				if other.since >= SALUTES:
					# the box changes hands
					h.front = post
					_choose(b, h, c, g, post)
					_go(other, Does.SENTRY, 9999.0)
					return
		Does.RELIEF:
			if post != c.id:
				_choose(b, h, c, g, post)
				return
			if h.front == 0 or h.front == c.id:
				h.front = c.id
				_go(g, Does.SENTRY, 9999.0)
				return
		Does.ORDERS:
			# towards whoever has to learn something
			if _taken(h, g, Does.SWORD_B) and not _taken(h, g, Does.SWORD_A):
				aim = -aim
			elif not _taken(h, g, Does.SWORD_A) and g.since > 4.0:
				g.since = maxf(g.since, g.long)
		Does.TOWER, Does.TOWER_B:
			# along the horizon
			aim += 0.8 * sin(g.since * 0.35)
		Does.BELL:
			h.ringing = 0.0
		Does.SWORD_A, Does.SWORD_B:
			var which := 0 if g.does == Does.SWORD_A else 1
			var t := _stroke(g)
			if t >= 0.0:
				var hit := fposmod(t * 2.0 - 0.43, 1.0) * STROKES * 0.5
				h.hits[which] = hit if g.since > 0.6 else 99.0
			else:
				h.hits[which] = 0.16 + 0.06 * sin(g.since * 18.0)
		Does.BOW:
			var t := fposmod(g.since, SHOT) / SHOT
			if t > LOOSE and h.shot != floori(g.since / SHOT) + 1:
				h.shot = floori(g.since / SHOT) + 1
	g.yaw = lerp_angle(g.yaw, aim, 1.0 - exp(-7.0 * delta))
	if post == c.id and g.does not in [Does.SENTRY, Does.RELIEF]:
		_choose(b, h, c, g, post)
	elif g.since >= g.long:
		_choose(b, h, c, g, post)


## Where in a stroke somebody is (0..1), or -1 while the sword is stuck in the straw.
static func _stroke(g: Guard) -> float:
	var all := STROKES * 5.0 + STUCKS
	var t := fposmod(g.since, all)
	return fposmod(t / STROKES, 1.0) if t < STROKES * 5.0 or g.turns % 3 == 1 else -1.0


func _walk(g: Guard, delta: float) -> void:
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


## The way between two places: from each of them to a point everybody passes, and between those.
static func path(at: Vector3, was: Does, does: Does) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var back := _from_hub(was)
	back.reverse()
	var on := _from_hub(does)
	# what both have in common need not be walked
	while not back.is_empty() and not on.is_empty() and back[-1] == on[0] and (back.size() > 1 and on.size() > 1 and back[-2] == on[1]):
		back.pop_back()
		on.pop_front()
	out.append_array(back)
	if not on.is_empty() and not back.is_empty() and back[-1] == on[0]:
		on.pop_front()
	out.append_array(on)
	out.append(PLACES[does][0])
	# the first ones only when one is not there already
	while out.size() > 1 and at.distance_to(out[0]) < 0.3:
		out.pop_front()
	return out


## The points between HUB (included) and a place (not included).
static func _from_hub(does: Does) -> Array[Vector3]:
	var y := WatchHouseModels.SAND_Y
	match does:
		Does.SENTRY:
			return [HUB, GATE, Vector3(1.6, y, 5.95), Vector3(2.7, y, 5.85)]
		Does.RELIEF:
			return [HUB, GATE]
		Does.LEAVE:
			return [HUB]
		Does.SWORD_A:
			return [HUB, Vector3(-1.6, y, 4.9), Vector3(-4.2, y, 4.9)]
		Does.SWORD_B:
			return [HUB]
		Does.ORDERS:
			return [HUB, Vector3(-1.6, y, 4.9)]
		Does.BOW:
			return [HUB, YARD]
		Does.POLISH:
			return [HUB, Vector3(2.4, y, 3.98), Vector3(3.3, y, 3.55), Vector3(5.4, y, 3.48)]
		Does.WARM_A:
			return [HUB]
		Does.WARM_B:
			return [HUB, Vector3(2.4, y, 3.98)]
		Does.TOWER:
			return [HUB, YARD, IN, HALL, TOWER_IN, LADDER, ON_TOP]
		Does.TOWER_B, Does.BELL:
			return [HUB, YARD, IN, HALL, TOWER_IN, LADDER, ON_TOP, Vector3(-4.95, WatchHouseModels.LOOKOUT, -1.0)]
		Does.TABLE_A:
			return [HUB, YARD, IN, HALL]
		Does.TABLE_B:
			return [HUB, YARD, IN, HALL, Vector3(2.4, WatchHouseModels.FLOOR, -3.45)]
	return [HUB]


# --- what moves ---------------------------------------------------------------------------------------------

static func _night(minute: float) -> float:
	return maxf(smoothstep(18.5 * 60.0, 20.0 * 60.0, minute), 1.0 - smoothstep(5.0 * 60.0, 6.5 * 60.0, minute))


func _things(b: Building, h: House, delta: float, near: bool) -> void:
	for part: Node3D in h.parts():
		part.visible = near
	h.ringing += delta
	if not near:
		return
	var there := _sim.watch.present(b)
	for i: int in 2:
		var hit := h.hits[i]
		var tilt := -0.17 * exp(-3.2 * hit) * cos(15.0 * hit) if hit < 2.0 else 0.0
		h.dummies[i].global_transform = BuildingModels.within(b, Transform3D(Basis(Vector3.RIGHT, tilt), WatchHouseModels.DUMMIES[i]))
		if not _taken(h, null, Does.SWORD_A if i == 0 else Does.SWORD_B):
			h.hits[i] = 99.0
	var swing := 0.5 * exp(-0.8 * h.ringing) * sin(5.2 * _seconds) if h.ringing < 6.0 else 0.0
	h.bell.global_transform = BuildingModels.within(b, Transform3D(Basis(Vector3.RIGHT, swing), WatchHouseModels.BELL))
	var top := TOWER_TOP + Vector3(0, WatchHouseModels.PEAK + 1.3, 0)
	h.pennant.global_transform = BuildingModels.within(b, Transform3D(Basis(Vector3.UP, deg_to_rad(-70.0)), top))
	# the fire burns while somebody is there to mind it: at night, in the cold and in the morning
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var night := _night(minute)
	var winter := _sim.calendar.season(_sim.tick) == 3
	var warm := h.guards.values().any(func(g: Guard) -> bool: return g.does in [Does.WARM_A, Does.WARM_B])
	var goal := 0.0 if _sim.weather.raining() or there.is_empty() and not _sim.workforce.workers_of(b.id).any(func(c: Citizen) -> bool: return _sim.watch.rounds.has(c.id)) else 1.0 if night > 0.3 or winter or warm else 0.0
	h.burns = move_toward(h.burns, goal, delta * 0.4) if delta > 0.0 and _seconds > 0.5 else goal
	for i: int in h.tongues.size():
		var t := h.tongues[i]
		t.visible = h.burns > 0.05
		var k := h.burns * (0.85 + 0.25 * sin(_seconds * (7.0 + i * 2.3) + i * 2.0))
		var d := Vector2.from_angle(i * TAU / 3.0) * (0.1 if i else 0.0)
		t.global_transform = BuildingModels.within(b, Transform3D(Basis(Vector3.UP, i * 0.7).scaled(Vector3(1.0, maxf(k, 0.05), 1.0) * (0.6 + 0.4 * h.burns)), WatchHouseModels.FIRE + Vector3(d.x, 0.74, d.y)))
	h.fire.position = BuildingModels.within(b, Transform3D(Basis.IDENTITY, WatchHouseModels.FIRE + Vector3(0, 1.5, 0))).origin
	h.fire.light_energy = h.burns * night * (1.5 + 0.15 * sin(_seconds * 9.0) + 0.1 * sin(_seconds * 14.3))
	h.fire.visible = h.fire.light_energy > 0.02
	_robin(b, h, night)
	_arrows(b, h)


const TOWER_TOP := Vector3(-4.0, 0.0, -2.3)


## A robin takes the helmet of whoever stands still for the best perch in the village.
func _robin(b: Building, h: House, night: float) -> void:
	h.robin.visible = false
	var g: Guard = h.guards.get(h.front)
	if g == null or g.does != Does.SENTRY or not g.way.is_empty() or night > 0.1 or _sim.weather.raining():
		return
	var t := fposmod(g.since, ROBIN_EVERY) - ROBIN_FROM
	if t < -1.4 or t > ROBIN_STAYS + 1.6 or _dozes(g) >= 0.0:
		return
	var c: Citizen = _sim.population.citizens[h.front]
	var tall := 0.95 + ((c.appearance_seed >> 8) & 15) / 150.0
	var up := 35.4 * PersonMeshes.CUBE if _sim.watch.is_sergeant(c) else 35.9 * PersonMeshes.CUBE
	var at := g.at + Vector3(0, up * tall, -0.03)
	var away := maxf(-t / 1.4, 0.0) if t < 0.0 else maxf((t - ROBIN_STAYS) / 1.6, 0.0)
	at += Vector3(2.2, 2.6, 1.0) * away * away + Vector3(0, 0.12 * absf(sin(_seconds * 22.0)), 0) * minf(away * 6.0, 1.0)
	var turn := 0.8 * signf(sin(_seconds * 1.3)) + (0.5 if fposmod(_seconds, 5.0) < 1.0 else 0.0)
	h.robin.visible = true
	h.robin.global_transform = BuildingModels.within(b, Transform3D(Basis(Vector3.UP, turn if away == 0.0 else 0.9), at))


## Four arrows stay until the next round begins; the third one misses, and the fence has it.
func _arrows(b: Building, h: House) -> void:
	var who: Guard = null
	for g: Guard in h.guards.values():
		if g.does == Does.BOW and g.way.is_empty():
			who = g
	if who == null:
		h.shot = mini(h.shot, 4)
	else:
		h.shot = floori((who.since - SHOT * LOOSE) / SHOT) + 1
	for i: int in h.arrows.size():
		var a := h.arrows[i]
		a.visible = h.shot > i
		if not a.visible:
			continue
		var off := [Vector3(0.0, 0.04, 0.07), Vector3(0.0, 0.2, -0.16), Vector3(-0.5, -0.25, 0.95), Vector3(0.0, -0.12, 0.2)][i] as Vector3
		var to := WatchHouseModels.TARGET + Vector3(0.18, WatchHouseModels.TARGET_HIGH, 0) + off
		var t := 1.0
		if who and i == h.shot - 1:
			t = clampf((who.since - SHOT * (i + LOOSE)) / FLIGHT, 0.0, 1.0)
		var from := (PLACES[Does.BOW][0] as Vector3) + Vector3(-0.7, 1.42, 0.0)
		a.global_transform = BuildingModels.within(b, HunterWork.fly(from, to, t))


## Real light for the lanterns nearest to the camera, whose guards are on a round.
func _carry_light(delta: float) -> void:
	var night := _night(_sim.calendar.minute_of_day(_sim.tick))
	var out: Array[Vector3] = []
	if night > 0.05 and citizens:
		for id: int in _sim.watch.rounds:
			if citizens.heads.has(id):
				var yaw: float = citizens._yaw.get(id, 0.0)
				out.append(citizens.heads[id] + Vector3(sin(yaw) * 0.6 - cos(yaw) * -0.35, -0.6, cos(yaw) * 0.6 + sin(yaw) * -0.35))
	if rig:
		out.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(rig.target) < b.distance_squared_to(rig.target))
	for i: int in LIGHTS:
		var light := _lamps[i]
		var on := i < out.size()
		if on:
			light.position = out[i]
		light.light_energy = move_toward(light.light_energy, 1.15 * night if on else 0.0, maxf(delta, 0.02) * 3.0)
		light.visible = light.light_energy > 0.02


# --- for CitizensView ---------------------------------------------------------------------------------------

## Asleep at the box (0..1), or -1: in the heat of the early afternoon and in the dead of night.
func _dozes(g: Guard) -> float:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if not (minute >= 12 * 60 + 30 and minute < 15 * 60 or minute >= 23 * 60 or minute < 4 * 60) or _sim.weather.raining():
		return -1.0
	var t := fposmod(g.since - 7.0, NAP + 9.0)
	return t / NAP if g.since > 7.0 and t < NAP else -1.0


## Where a guard is (in the building; direction in w) and the pose.
func look(b: Building, c: Citizen) -> Array:
	var h: House = _houses.get(b.id)
	var g: Guard = h.guards.get(c.id) if h else null
	if g == null:
		return [Vector4(GATE.x, GATE.y, GATE.z, 0.0), 0.0]
	var pose := 0.0
	var at := g.at
	if not g.way.is_empty():
		pose = (MARCH if g.does in [Does.SENTRY, Does.RELIEF] else 1.0) + fposmod(g.walked / STEP, 1.0) * 0.998
		return [Vector4(at.x, at.y, at.z, g.yaw), pose]
	var post: int = _sim.watch.posts.get(b.id, 0)
	match g.does:
		Does.SENTRY:
			var other: Guard = h.guards.get(post)
			if post != c.id and other and other.does == Does.RELIEF and other.way.is_empty():
				pose = SALUTE + clampf(other.since / SALUTES, 0.0, 0.998)
			else:
				var nap := _dozes(g)
				pose = DOZE + clampf(nap, 0.0, 0.998) if nap >= 0.0 else ATTENTION + fposmod(g.since / 14.0, 1.0) * 0.998
		Does.RELIEF:
			pose = SALUTE + clampf(g.since / SALUTES, 0.0, 0.998)
		Does.SWORD_A, Does.SWORD_B:
			var t := _stroke(g)
			pose = STROKE + t * 0.998 if t >= 0.0 else STUCK + fposmod(g.since, STROKES * 5.0 + STUCKS) / STUCKS * 0.998 - STROKES * 5.0 / STUCKS * 0.998
			if t < 0.0:
				at.z -= 0.12
		Does.BOW:
			var t := fposmod(g.since, SHOT) / SHOT
			pose = BOW + (HunterWork.draw(t / LOOSE) if t < LOOSE else 0.997)
		Does.ORDERS:
			pose = ORDERS + fposmod(g.since / 6.0, 1.0) * 0.998
		Does.POLISH:
			pose = POLISH + fposmod(g.since / 9.0, 1.0) * 0.998
			at.y += 0.46
		Does.WARM_A, Does.WARM_B:
			pose = WARM
		Does.BELL:
			pose = BELL + fposmod(g.since / 1.3, 1.0) * 0.998
		Does.TOWER, Does.TOWER_B:
			pose = FAR_LOOK + fposmod(g.since / 7.0, 1.0) * 0.998
		Does.TABLE_A, Does.TABLE_B:
			pose = SITS
			at.y += 0.44
	return [Vector4(at.x, at.y, at.z, g.yaw), pose]


## Whether a pose is one on a seat.
static func sits(pose: float) -> bool:
	return pose >= POLISH and pose < POLISH + 1.5 or pose >= SITS and pose < SITS + 1.0


static func tool_of(pose: float) -> StringName:
	match floori(pose / 2.0) * 2:
		284, 286, 292:
			return &"halberd"
		288, 290:
			return &"halberd_lamp"
		294:
			return &"halberd_lean"
		296:
			return &"wood_sword"
		298:
			return &"wood_sword_only"
		300:
			return &"shield_rag"
	return &""


## On a round: marching, at night with a lantern that is lifted at every stop. steps: 0..1 of a step, -1 = stands;
## share: how much of a stop is over.
static func patrol(night: bool, steps: float, share: float) -> float:
	if steps >= 0.0:
		return (LAMP if night else MARCH) + steps * 0.998
	return (LAMP_UP if night else ATTENTION if share < 0.55 else SALUTE) + clampf(share if night or share < 0.55 else (share - 0.55) / 0.45, 0.0, 0.998)
