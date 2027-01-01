class_name ForageSystem
extends RefCounted
## The gifts of the forest and the people who gather them. Plants ripen by the seasons: herbs in spring, berries in summer,
## mushrooms, nuts and apples in autumn, nothing in winter. A gatherer walks to a real plant, picks it (it stays empty for
## some days), fills a basket and carries it to the hut: only there it counts.

const HARVEST := &"forage"
## By ForagePlant.Kind.
const GOODS: Array[StringName] = [&"berries", &"berries", &"mushrooms", &"herbs", &"nuts", &"apples"]
## When it flowers and when it is ripe, in seasons since the beginning of the year [flowers from, ripe from, ripe until].
const TIMES: Array[Vector3] = [Vector3(0.4, 1.05, 2.0), Vector3(0.6, 1.25, 2.15), Vector3(1.6, 1.95, 2.98), Vector3(-1.0, 0.0, 1.6), Vector3(0.1, 2.1, 2.98), Vector3(0.35, 1.95, 2.9)]
## What one picking gives, how long it takes, and after how many days there is more (0 = only next year).
const YIELD: Array[int] = [2, 2, 2, 2, 3, 6]
const PICK_TICKS: Array[int] = [45, 45, 35, 35, 55, 70]
const AGAIN_DAYS: Array[int] = [3, 3, 2, 3, 0, 0]
const BASKET := 6
## Ticks at the hut after a basket: sorting, drying, hanging up.
const SORT_TICKS := 45
## With less of the day left nobody starts at another plant.
const LEAST_LEFT := 110
## One place for a plant in each square of so many metres.
const SQUARE := 5
const CAMP := 5.0

var plants: Dictionary[int, ForagePlant] = {}
## When a plant was picked last (cell -> tick).
var gathered: Dictionary[int, int] = {}
## Goes up when a plant was picked, for the view.
var version := 0
## The first basket has been brought.
var _begun := false
## Plants somebody is at or on the way to (cell -> person).
var _taken: Dictionary[int, int] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	_grow()


static func gathers(def: BuildingDef) -> bool:
	return def != null and def.harvest == HARVEST


func _grow() -> void:
	var map := _sim.region
	var trees: Dictionary[int, bool] = {}
	for cell: int in map.tree_cells:
		trees[cell] = true
	@warning_ignore("integer_division")
	var n := map.size / SQUARE
	for gz: int in n:
		for gx: int in n:
			var h := absi(hash(Vector4i(map.world_seed, gx, gz, 505)))
			var x := gx * SQUARE + h % SQUARE
			var z := gz * SQUARE + (h >> 6) % SQUARE
			if x < 3 or z < 3 or x >= map.size - 3 or z >= map.size - 3:
				continue
			var cell := map.index(x, z)
			var ground := map.terrain[cell]
			var many := (80 if _sim.gifts.percent(&"gatherer_hut") else 60) if ground == RegionMap.FOREST else 34 if ground == RegionMap.MEADOW else 0
			if (h >> 12) % 100 >= many or trees.has(cell) or map.is_crag(cell):
				continue
			# the same kinds grow together
			@warning_ignore("integer_division")
			var patch := absi(hash(Vector4i(map.world_seed, gx / 3, gz / 3, 506))) % 100
			if (h >> 20) % 4 == 0:
				patch = (h >> 22) % 100
			var p := ForagePlant.new()
			p.cell = cell
			p.early = ((h >> 16) % 16) * 0.01
			if ground == RegionMap.FOREST:
				p.kind = ForagePlant.Kind.BLUEBERRY if patch < 28 else ForagePlant.Kind.MUSHROOM if patch < 60 else ForagePlant.Kind.HAZEL if patch < 75 \
					else ForagePlant.Kind.RASPBERRY if patch < 87 else ForagePlant.Kind.HERBS
			else:
				p.kind = ForagePlant.Kind.HERBS if patch < 42 else ForagePlant.Kind.RASPBERRY if patch < 65 else ForagePlant.Kind.APPLE if patch < 82 \
					else ForagePlant.Kind.BLUEBERRY
			plants[cell] = p


## Nothing was built where it grows, and no tent stands there.
func grows(p: ForagePlant) -> bool:
	@warning_ignore("integer_division")
	var at := Vector2i(p.cell % _sim.region.size, p.cell / _sim.region.size)
	if _sim.buildings.occupancy[p.cell] != 0 or _sim.roads.has(p.cell) or _sim.moats.has(p.cell) or not _sim.paths.can_stand(at.x, at.y) or _sim.paths.levels.has(p.cell):
		return false
	for tent: int in _sim.routine.tents.values():
		@warning_ignore("integer_division")
		if absi(tent % _sim.region.size - at.x) < 4 and absi(tent / _sim.region.size - at.y) < 4:
			return false
	var fire := _sim.routine.campfire
	return fire < 0 or Walk.centre(fire, _sim.region.size).distance_to(Vector2(at)) > CAMP


func state(p: ForagePlant, tick: int) -> ForagePlant.State:
	var cal := _sim.calendar
	var time := cal.season(tick) + cal.season_progress(tick)
	var times := TIMES[p.kind]
	if time >= 3.0:
		return ForagePlant.State.WINTER
	time += p.early
	if time >= times.z:
		return ForagePlant.State.GATHERED
	if time >= times.y:
		var last: int = gathered.get(p.cell, -1)
		var again := AGAIN_DAYS[p.kind] if AGAIN_DAYS[p.kind] else cal.days_per_season * 2
		var wait := again * GameCalendar.MINUTES_PER_DAY + (p.cell % 5 - 2) * 360  # not all on the same day
		return ForagePlant.State.GATHERED if last >= 0 and tick - last < wait else ForagePlant.State.RIPE
	return ForagePlant.State.FLOWER if time >= times.x else ForagePlant.State.YOUNG


## Plants around: how many there are and how many are ripe now.
func around(from: Vector2, radius: int) -> Vector2i:
	var n := Vector2i.ZERO
	for cell: int in plants:
		if Walk.centre(cell, _sim.region.size).distance_to(from) <= radius and grows(plants[cell]):
			n += Vector2i(1, 1 if state(plants[cell], _sim.tick) == ForagePlant.State.RIPE else 0)
	return n


func full(b: Building) -> bool:
	var all := 0
	for good: StringName in b.output:
		all += b.output[good]
	return all >= ProductionSystem.MIN_BUFFER * 2


## Something can be picked near this hut now (worked out now and then, for its status).
func anything(b: Building) -> bool:
	return around(ProductionSystem.centre(b), (_sim.building_defs[b.def_id] as BuildingDef).work_radius).y > 0


# --- gatherers ----------------------------------------------------------------------------------------------

## The next thing a gatherer does. False when there is nothing to gather or to carry now.
func next(c: Citizen, hut: Building, left: int) -> bool:
	_pick(c)
	var door := _sim.routine.door_cell(hut)
	if c.basket and c.cell == door:
		land(c, hut)
		_sim.routine.stay(c, Citizen.Act.WORK, door, SORT_TICKS, hut.id)
		return true
	if left >= LEAST_LEFT and not hut.paused and not full(hut):
		var p := _choose(c, hut)
		if p:
			_taken[p.cell] = c.id
			c.plant = p.cell
			c.plant_since = -1
			_sim.routine.stay(c, Citizen.Act.PICK, _sim.routine.beside(p.cell, c.id), PICK_TICKS[p.kind], hut.id)
			if c.walk == null:
				c.plant_since = _sim.tick
			return true
	if c.basket:
		_sim.routine.stay(c, Citizen.Act.GATHER, door, 1, hut.id)
		return true
	return false


## At the plant: begins to pick it.
func arrive(c: Citizen) -> void:
	c.plant_since = _sim.tick
	c.until_tick = _sim.tick + (PICK_TICKS[plants[c.plant].kind] if plants.has(c.plant) else 1)


## The basket is at the hut: only now there is more food.
func land(c: Citizen, hut: Building) -> void:
	hut.output[c.basket_good] = hut.output.get(c.basket_good, 0) + _sim.gifts.add(hut, c.basket)
	c.basket = 0
	if not _begun:
		_begun = true
		_sim.chronicle.add(&"first_forage", [])


## Somebody does something else from now on.
func drop(c: Citizen) -> void:
	_pick(c)
	c.basket = 0
	c.basket_good = &""


## Ends the work at a plant: what was picked goes into the basket, if it took long enough.
func _pick(c: Citizen) -> void:
	if c.plant < 0:
		return
	var p: ForagePlant = plants.get(c.plant)
	if p and c.plant_since >= 0 and _sim.tick - c.plant_since >= PICK_TICKS[p.kind] and grows(p) and state(p, _sim.tick) == ForagePlant.State.RIPE:
		c.basket_good = GOODS[p.kind]
		c.basket += YIELD[p.kind]
		gathered[p.cell] = _sim.tick
		version += 1
	if _taken.get(c.plant, 0) == c.id:
		_taken.erase(c.plant)
	c.plant = -1
	c.plant_since = -1


## The nearest ripe plant nobody goes to; one basket is for one kind of goods.
func _choose(c: Citizen, hut: Building) -> ForagePlant:
	var from := ProductionSystem.centre(hut)
	var here := Walk.centre(c.cell, _sim.region.size)
	var radius := (_sim.building_defs[hut.def_id] as BuildingDef).work_radius
	var found: Array[Array] = []
	for cell: int in plants:
		var p := plants[cell]
		if c.basket and (GOODS[p.kind] != c.basket_good or c.basket + YIELD[p.kind] > BASKET):
			continue
		var at := Walk.centre(cell, _sim.region.size)
		var far := at.distance_to(from)
		if far > radius or _taken.has(cell):
			continue
		var d := at.distance_to(here)
		if c.basket and d > maxf(here.distance_to(from), 14.0):
			continue  # it is nearer to the hut
		if state(p, _sim.tick) == ForagePlant.State.RIPE and grows(p):
			found.append([d + far * 0.3, cell])
	found.sort()
	for i: int in mini(found.size(), 4):
		var p := plants[found[i][1]]
		var beside := _sim.routine.beside(p.cell, c.id)
		if beside >= 0 and _sim.fleet.fishing.dry_way(c.cell, beside):
			return p
	return null


func to_dict() -> Dictionary:
	var list: Array = []
	var old := _sim.tick - _sim.calendar.days_per_year() * GameCalendar.MINUTES_PER_DAY
	for cell: int in gathered:
		if gathered[cell] > old:
			list.append([cell, gathered[cell]])
	return {"gathered": list, "begun": _begun}


func from_dict(d: Dictionary) -> void:
	gathered.clear()
	_begun = bool(d.get("begun", false))
	_taken.clear()
	for g: Array in d.get("gathered", []):
		gathered[int(g[0])] = int(g[1])
	for id: int in _sim.population.citizens:
		var c := _sim.population.citizens[id]
		if c.plant >= 0:
			_taken[c.plant] = id
	version += 1
