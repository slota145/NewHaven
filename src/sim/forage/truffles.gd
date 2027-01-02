class_name Truffles
extends RefCounted
## Truffles under old trees of the forest, from autumn to the end of winter. Nobody can see them, but a pig smells them:
## once a day, when the pigs have been fed, the keeper takes the best nose of the pen (always the oldest sow) for a walk on a
## leash. She pulls ahead, digs under a tree, and the keeper has to be quicker than she is: now and then she eats what she has
## found. What is in the basket counts only at the pen. Every place gives truffles once a year, and only while its tree
## stands, so old woods near a pen are worth keeping.

const GOOD := &"truffles"
## What the keeper has "in the basket" on such a walk (no goods); Citizen.basket = 1 + truffles found.
const LEASH := &"leash"
const NAMES: Array[String] = ["Balbina", "Kluska", "Malwina", "Pyza", "Róża", "Fiołka", "Hrabina"]
## How far from the pen (m), and under how many trees of a hundred, usually and in the land of the woods.
const REACH := 60.0
const OF_HUNDRED := 20
const IN_WOODS := 31
## They set out between these minutes of the day and are back before the last one.
const FROM := 9 * 60 + 30
const TO := 14 * 60
const BACK_BY := 18 * 60
const DIG := 40
## Trees they look at on one walk.
const TREES := 3
## With so many waiting at the pen nobody looks for more.
const PLENTY := 16
## Ways looked for at a time, and after how many days a place that could not be reached is tried again.
const TRIES := 5
const BARRED := 5
const SEASONS: Array[int] = [2, 3]
## Of a hundred finds so many are eaten by the pig; one truffle, two; otherwise three.
const EATEN := 18
const ONE := 50
const TWO := 84


class Outing:
	extends RefCounted
	var building := 0
	## The sow (FarmHerd.Sheep.id).
	var pig := 0
	## The tree they go to (-1 = home again), where the keeper stands there, and since when the pig digs (-1 = not yet).
	var tree := -1
	var cell := -1
	var since := -1
	var trees := 0
	## What the last digging gave (-1 = nothing yet, 0 = she ate it).
	var last := -1


## By the keeper's id.
var outings: Dictionary[int, Outing] = {}
## Tree -> the year it gave truffles.
var dug: Dictionary[int, int] = {}
## Tree -> the last day nobody could get there in time (a river, a cliff, too far around).
var _barred: Dictionary[int, int] = {}
## Building -> the day of its last walk.
var _walked: Dictionary[int, int] = {}
## What there is around a building: [tick, places, places left this year], worked out now and then.
var _around: Dictionary[int, Array] = {}
var _told: Dictionary[StringName, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func season() -> bool:
	return _sim.calendar.season(_sim.tick) in SEASONS


func _year() -> int:
	return _sim.calendar.year(_sim.tick)


## Truffles grow under this tree, whether they have been dug up or not.
func grow_at(tree: int) -> bool:
	var map := _sim.region
	return map.terrain[tree] == RegionMap.FOREST \
		and absi(hash(Vector3i(map.world_seed, tree, 911))) % 100 < (IN_WOODS if _sim.gifts.land == &"woods" else OF_HUNDRED) and map.has_tree(tree)


func left_at(tree: int) -> bool:
	return dug.get(tree, -1) != _year()


## Places around a pen (x), and those that still have truffles this year (y).
func around(b: Building) -> Vector2i:
	var known: Array = _around.get(b.id, [])
	if known.is_empty() or _sim.tick - int(known[0]) >= 120 or _sim.tick < int(known[0]):
		var n := Vector2i.ZERO
		for tree: int in _places(b):
			n += Vector2i(1, 1 if left_at(tree) else 0)
		known = [_sim.tick, n]
		_around[b.id] = known
	return known[1]


func _places(b: Building) -> Array[int]:
	var out: Array[int] = []
	var from := b.middle()
	for tree: int in _sim.region.tree_cells:
		if Walk.centre(tree, _sim.region.size).distance_squared_to(from) <= REACH * REACH and grow_at(tree):
			out.append(tree)
	return out


## The best nose of a pen: the oldest grown sow (null = none).
func nose(h: FarmHerd) -> FarmHerd.Sheep:
	for s: FarmHerd.Sheep in h.sheep:
		if not s.ram and h.grown(s, _sim.tick):
			return s
	return null


static func name_of(building: int, pig: int) -> String:
	return NAMES[(building + pig) % NAMES.size()]


## The walk somebody of this building is on (null = none).
func of_building(id: int) -> Outing:
	for who: int in outings:
		if outings[who].building == id:
			return outings[who]
	return null


## A pig that is not in its pen now.
func is_out(building: int, pig: int) -> bool:
	var o := of_building(building)
	return o != null and o.pig == pig


## Forgets the walks of those who do something else for good.
func step() -> void:
	if _sim.tick % 10 or outings.is_empty():
		return
	for who: int in outings.keys():
		var c: Citizen = _sim.population.citizens.get(who)
		if c == null or c.basket_good != LEASH or c.workplace_id != outings[who].building:
			outings.erase(who)


# --- the walk -----------------------------------------------------------------------------------------------

## Off to the woods, if it is a day for that.
func set_out(c: Citizen, b: Building, h: FarmHerd) -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var day := _sim.calendar.day(_sim.tick)
	if not season() or minute < FROM or minute > TO or _walked.get(b.id, -1) == day or b.output.get(GOOD, 0) >= PLENTY:
		return false
	var pig := nose(h)
	if pig == null:
		return false
	var o := Outing.new()
	o.building = b.id
	o.pig = pig.id
	if not _next_tree(c, b, o):
		return false  # the next time others are tried
	_walked[b.id] = day
	c.basket = 1
	c.basket_good = LEASH
	outings[c.id] = o
	_go(c, o)
	return true


## What the two do next; at the pen the walk is over (false).
func next(c: Citizen, b: Building) -> bool:
	var o: Outing = outings.get(c.id)
	if o == null:
		_let_go(c)
		return false
	if o.tree >= 0 and not _sim.region.has_tree(o.tree):
		o.tree = -1  # it was felled meanwhile
		o.since = -1
		if _next_tree(c, b, o):
			_go(c, o)
			return true
	if o.tree >= 0:
		if c.cell != o.cell:
			_go(c, o)
			return true
		if o.since < 0:
			o.since = _sim.tick
			_sim.routine.stay(c, Citizen.Act.GATHER, c.cell, DIG, b.id)
			return true
		_find(c, b, o)
		if _next_tree(c, b, o):
			_go(c, o)
			return true
	var door := _sim.routine.door_cell(b)
	if c.cell != door:
		_sim.routine.stay(c, Citizen.Act.GATHER, door, 1, b.id)
		return true
	if c.basket > 1:
		b.output[GOOD] = b.output.get(GOOD, 0) + c.basket - 1
	outings.erase(c.id)
	_let_go(c)
	return false


func _go(c: Citizen, o: Outing) -> void:
	_sim.routine.stay(c, Citizen.Act.GATHER, o.cell, 1, o.building)


func _let_go(c: Citizen) -> void:
	c.basket = 0
	c.basket_good = &""


## What this place will give (0 = the pig is quicker).
func gives(tree: int) -> int:
	var dice := absi(hash(Vector4i(_sim.region.world_seed, tree, _year(), 912))) % 100
	return 0 if dice < EATEN else 1 if dice < ONE else 2 if dice < TWO else 3


func _find(c: Citizen, b: Building, o: Outing) -> void:
	o.last = gives(o.tree)
	dug[o.tree] = _year()
	_around.erase(b.id)
	c.basket += o.last
	if o.last:
		_once(&"first_truffles", b, o)
	else:
		_once(&"truffle_eaten", b, o)


func _once(kind: StringName, b: Building, o: Outing) -> void:
	if not _told.has(kind):
		_told[kind] = true
		_sim.chronicle.add(kind, [name_of(b.id, o.pig)])


## The nearest place that still has some, if there is time to dig there and to walk home.
func _next_tree(c: Citizen, b: Building, o: Outing) -> bool:
	o.tree = -1
	o.since = -1
	if o.trees >= TREES:
		return false
	var size := _sim.region.size
	var here := Walk.centre(c.cell, size)
	var day := _sim.calendar.day(_sim.tick)
	var home := b.middle()
	var found: Array[Array] = []
	for tree: int in _places(b):
		if left_at(tree) and day - _barred.get(tree, -BARRED) >= BARRED:
			var at := Walk.centre(tree, size)
			found.append([at.distance_to(here) + at.distance_to(home) * 0.3, tree])
	found.sort()
	var left := BACK_BY - _sim.calendar.minute_of_day(_sim.tick)
	var pace := _sim.routine.pace(c)
	for i: int in mini(found.size(), TRIES):
		var tree: int = found[i][1]
		var cell := _beside(tree)
		if cell < 0:
			_barred[tree] = day
			continue
		if cell != c.cell and not _sim.routine.dry_way(c.cell, cell):
			_barred[tree] = day
			continue
		var there := _sim.paths.walk_ticks(_sim.paths.route(c.cell, cell), pace) if cell != c.cell else 0
		var back := _sim.paths.walk_ticks(_sim.paths.route(cell, _sim.routine.door_cell(b)), pace)
		if there + DIG + back > left:
			if there > back * 3 or o.trees == 0:
				_barred[tree] = day
			continue
		o.tree = tree
		o.cell = cell
		o.trees += 1
		return true
	return false


## Where the keeper stands: next to the tree, with level, dry ground for both of them (-1 = nowhere).
func _beside(tree: int) -> int:
	var map := _sim.region
	@warning_ignore("integer_division")
	var at := Vector2i(tree % map.size, tree / map.size)
	for i: int in 4:
		var d := PathGrid.NEIGHBOURS[(tree + i) % 4]
		var near := at + d
		var fine := true
		for p: Vector2i in [near, near + d, near + Vector2i(d.y, d.x), near - Vector2i(d.y, d.x)]:
			if not _sim.paths.can_stand(p.x, p.y) or _sim.paths.is_water(map.index(p.x, p.y)) or map.has_tree(map.index(p.x, p.y)) \
					or absi(map.height(p.x, p.y) - map.height(near.x, near.y)) > 1:
				fine = false
				break
		if fine:
			return map.index(near.x, near.y)
	return -1


func to_dict() -> Dictionary:
	var walks: Array = []
	for who: int in outings:
		var o := outings[who]
		walks.append([who, o.building, o.pig, o.tree, o.cell, o.since, o.trees, o.last])
	var places: Array = []
	for tree: int in dug:
		if not left_at(tree):
			places.append(tree)
	var walked: Array = []
	for id: int in _walked:
		walked.append([id, _walked[id]])
	return {"walks": walks, "dug": places, "walked": walked, "told": _told.keys()}


func from_dict(d: Dictionary) -> void:
	outings.clear()
	dug.clear()
	_walked.clear()
	_told.clear()
	_around.clear()
	for a: Array in d.get("walks", []):
		var o := Outing.new()
		o.building = int(a[1])
		o.pig = int(a[2])
		o.tree = int(a[3])
		o.cell = int(a[4])
		o.since = int(a[5])
		o.trees = int(a[6])
		o.last = int(a[7])
		outings[int(a[0])] = o
	for tree: Variant in d.get("dug", []):
		dug[int(tree)] = _year()
	for a: Array in d.get("walked", []):
		_walked[int(a[0])] = int(a[1])
	for kind: Variant in d.get("told", []):
		_told[StringName(kind)] = true
