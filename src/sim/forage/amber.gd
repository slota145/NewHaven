class_name Amber
extends RefCounted
## What a storm leaves behind (Weather): lumps on the beaches near the houses. In the morning children look for them, and
## grown-ups without a trade if there are few children; some of the lumps are only pretty pebbles. What is found counts
## when it has been brought to a store. After some days the sea takes back what nobody found.

const GOOD := &"amber"
## Lumps after one storm (and up to so many more), how far apart and how far from the houses (m).
const LUMPS := 9
const MORE := 6
const APART := 5.0
const REACH := 110.0
## The most who look for them at once, and how many of those are grown up.
const SEEKERS := 6
const GROWN := 2
## Ticks for one lump, how many somebody takes home at once, and how far the next one may be (m).
const DIG := 16
const HANDFUL := 3
const NEXT := 45.0
## Nobody sets out later than this. The sea takes the rest back after so many days.
const LAST_START := 17 * 60
const STAYS := 3
## So long a storm must have blown (ticks).
const LEAST_STORM := 120
## Of so many lumps one is a pebble; of so many others one is big.
const PEBBLE := 5
const BIG := 6


## Cells of the lumps that still lie there.
var lumps: Dictionary[int, bool] = {}
## Who looks for one: [its cell, since when they dig there (-1 = on the way)].
var seekers: Dictionary[int, PackedInt32Array] = {}
## Found so far, and the storms that brought any.
var found := 0
var storms := 0
## Goes up when lumps come or go, for the view.
var version := 0
var _gone_tick := 0
var _blew := 0
## In the morning somebody notices them.
var _news := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func step() -> void:
	if _sim.weather.stormy():
		_blew += 1
	elif _blew:
		if _blew >= LEAST_STORM:
			wash_up()
		_blew = 0
	if _sim.tick % 10 == 0:
		# whoever left the settlement or was called to something else
		for id: int in seekers.keys():
			var c: Citizen = _sim.population.citizens.get(id)
			if c == null or c.act != Citizen.Act.BEACH:
				seekers.erase(id)
	if not lumps.is_empty() and _sim.tick >= _gone_tick and seekers.is_empty():
		lumps.clear()
		version += 1
	if _news and _sim.calendar.minute_of_day(_sim.tick) == 6 * 60 + 30:
		_news = false
		_sim.chronicle.add(&"amber_shore", [])


## The sea throws lumps on the beaches.
func wash_up() -> void:
	var beach := _beach()
	var size := _sim.region.size
	var many := LUMPS + absi(hash(Vector2i(_sim.world_seed, _sim.tick))) % (MORE + 1)
	lumps.clear()
	for cell: int in beach:
		if lumps.size() >= many:
			break
		var at := Walk.centre(cell, size)
		if lumps.keys().all(func(other: int) -> bool: return Walk.centre(other, size).distance_to(at) >= APART) \
				and _sim.routine.dry_way(_sim.routine.camp(), cell):
			lumps[cell] = true
	version += 1
	if lumps.is_empty():
		return
	storms += 1
	_news = true
	_gone_tick = _sim.tick + STAYS * GameCalendar.MINUTES_PER_DAY


## Sand by the sea near where people live, in the order in which lumps come to lie there.
func _beach() -> Array[int]:
	var map := _sim.region
	var homes := PackedVector2Array([Walk.centre(_sim.routine.camp(), map.size)])
	for b: Building in _sim.buildings.buildings.values():
		if b.done and not (_sim.building_defs[b.def_id] as BuildingDef).dwellings.is_empty():
			homes.append(b.middle())
	var box := Rect2(homes[0], Vector2.ZERO)
	for at: Vector2 in homes:
		box = box.expand(at)
	var from := Vector2i((box.position - Vector2.ONE * REACH).max(Vector2.ZERO))
	var to := Vector2i((box.end + Vector2.ONE * REACH).min(Vector2.ONE * (map.size - 1)))
	var found_: Array[Array] = []
	# every second cell is enough
	for z: int in range(from.y, to.y, 2):
		for x: int in range(from.x, to.x, 2):
			var cell := map.index(x, z)
			if map.terrain[cell] != RegionMap.SAND or map.bare.has(cell) or not _by_the_sea(x, z) or map.has_tree(cell) \
					or _sim.buildings.occupancy[cell] or _sim.roads.has(cell) or not _sim.paths.can_stand(x, z):
				continue
			var at := Vector2(x + 0.5, z + 0.5)
			var near := INF
			for home: Vector2 in homes:
				near = minf(near, home.distance_squared_to(at))
			if near < REACH * REACH:
				found_.append([hash(Vector3i(cell, _sim.tick, 71)), cell])
	found_.sort()
	var out: Array[int] = []
	for one: Array in found_:
		out.append(one[1])
	return out


## Water close by that is much wider than the river.
func _by_the_sea(x: int, z: int) -> bool:
	var map := _sim.region
	for d: Vector2i in PathGrid.NEIGHBOURS:
		var p := Vector2i(x, z) + d * 3
		if not map.in_bounds(p.x, p.y) or not map.is_water(p.x, p.y):
			continue
		var out := p + d * 22
		if d.y > 0 and out.y >= map.size or map.in_bounds(out.x, out.y) and map.is_water(out.x, out.y) and map.is_water(p.x + d.x * 11, p.y + d.y * 11):
			return true
	return false


## What a lump is worth: 0 = a pebble, 2 = a big one.
static func worth(cell: int) -> int:
	var h := absi(hash(Vector2i(cell, 72)))
	@warning_ignore("integer_division")
	return 0 if h % PEBBLE == 0 else 2 if h / PEBBLE % BIG == 0 else 1


# --- those who look for it --------------------------------------------------------------------------------------

## Somebody with time to spare goes to the beach. False = not now.
func set_out(c: Citizen) -> bool:
	if lumps.is_empty() or seekers.size() >= SEEKERS or _sim.weather.raining() or c.basket or c.bundle \
			or _sim.calendar.minute_of_day(_sim.tick) >= LAST_START:
		return false
	if c.stage != Citizen.Stage.CHILD:
		var grown := 0
		for id: int in seekers:
			var other: Citizen = _sim.population.citizens.get(id)
			grown += 1 if other and other.stage != Citizen.Stage.CHILD else 0
		if grown >= GROWN:
			return false
	return _next(c, REACH * 1.5)


## To the nearest lump nobody goes to.
func _next(c: Citizen, within: float) -> bool:
	var size := _sim.region.size
	var here := Walk.centre(c.cell, size)
	var free: Array[Array] = []
	for cell: int in lumps:
		var far := Walk.centre(cell, size).distance_to(here)
		if far <= within and not seekers.values().any(func(s: PackedInt32Array) -> bool: return s[0] == cell):
			free.append([far, cell])
	free.sort()
	for i: int in mini(free.size(), 3):
		var cell: int = free[i][1]
		if cell == c.cell or _sim.routine.dry_way(c.cell, cell):
			c.basket_good = GOOD
			seekers[c.id] = PackedInt32Array([cell, -1])
			_sim.routine.stay(c, Citizen.Act.BEACH, cell, DIG, 0)
			if c.walk == null:
				seekers[c.id][1] = _sim.tick
			return true
	return false


## The next thing somebody does who is out for amber. False when they are done with it.
func go_on(c: Citizen) -> bool:
	if seekers.has(c.id):
		var s := seekers[c.id]
		if c.cell == s[0] and lumps.has(s[0]):
			if s[1] < 0:
				s[1] = _sim.tick
				seekers[c.id] = s
			if _sim.tick < s[1] + DIG:
				_sim.routine.stay(c, Citizen.Act.BEACH, c.cell, s[1] + DIG - _sim.tick, 0)
				return true
			_pick_up(c, s[0])
		seekers.erase(c.id)
		if c.basket < HANDFUL and not _sim.weather.raining() and _sim.calendar.minute_of_day(_sim.tick) < LAST_START and _next(c, NEXT):
			return true
	if c.basket:
		var store := _sim.logistics.store_near(c.cell, GOOD)
		if c.cell != store:
			_sim.routine.stay(c, Citizen.Act.BEACH, store, 1, 0)
			return true
		_sim.stockpile.add(GOOD, c.basket)
		if found == 0:
			_sim.chronicle.add(&"first_amber", [c.given_name])
		found += c.basket
	c.basket = 0
	c.basket_good = &""
	return false


func _pick_up(c: Citizen, cell: int) -> void:
	c.basket += worth(cell)
	lumps.erase(cell)
	version += 1


## Is somebody digging here now, and how far are they (0..1)?
func part(c: Citizen, time: float) -> float:
	var s: PackedInt32Array = seekers.get(c.id, PackedInt32Array())
	return clampf((time - s[1]) / DIG, 0.0, 1.0) if s.size() and s[1] >= 0 else -1.0


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var who: Array = []
	for id: int in seekers:
		who.append([id, seekers[id][0], seekers[id][1]])
	return {"lumps": lumps.keys(), "who": who, "found": found, "storms": storms, "gone": _gone_tick, "blew": _blew, "news": _news}


func from_dict(d: Dictionary) -> void:
	lumps.clear()
	seekers.clear()
	for cell: Variant in d.get("lumps", []):
		lumps[int(cell)] = true
	for one: Array in d.get("who", []):
		if _sim.population.citizens.has(int(one[0])):
			seekers[int(one[0])] = PackedInt32Array([int(one[1]), int(one[2])])
	found = int(d.get("found", 0))
	storms = int(d.get("storms", 0))
	_gone_tick = int(d.get("gone", 0))
	_blew = int(d.get("blew", 0))
	_news = bool(d.get("news", false))
	version += 1
