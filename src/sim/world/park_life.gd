class_name ParkLife
extends RefCounted
## Trees the player wants to keep: woodcutters leave them alone. Where a few of them stand together there are benches, and
## people come by in their free time, only so many at once. Whoever was there is in good spirits until noon on the next day.

## So many trees for one bench, the most benches, and how far they are from each other (cells).
const TREES := 5
const MOST_BENCHES := 8
const APART := 4
## Two sit on one bench.
const SEATS := 2
const STANDS := -1
## Trees for one visitor, and the most at once.
const SHADE := 3
const CROWD := 8
## How far from home it may be (m).
const FAR := 70.0
## Of so many people with a free moment one thinks of the park.
const TURNS := 3
const NOON := 12 * 60

## The trees (also young ones, and places where one shall be planted).
var cells: Dictionary[int, bool] = {}
## Where a bench is (cell) -> the tree behind it.
var benches: Dictionary[int, int] = {}
## Who is there or on the way -> the seat on the bench at their cell (STANDS = walks about).
var visitors: Dictionary[int, int] = {}
## Goes up when trees or benches change, for the view.
var version := 0
var _told := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func has(cell: int) -> bool:
	return cells.has(cell)


func keep(some: PackedInt32Array) -> void:
	for cell: int in some:
		cells[cell] = true
	if not some.is_empty() and not _told:
		_told = true
		_sim.chronicle.add(&"first_park", [])
	_place_benches()


func give_up(some: PackedInt32Array) -> void:
	for cell: int in some:
		cells.erase(cell)
	_place_benches()


func step() -> void:
	if cells.is_empty() and visitors.is_empty():
		return
	if _sim.tick % 10 == 0:
		for id: int in visitors.keys():
			var c: Citizen = _sim.population.citizens.get(id)
			if c == null or c.act != Citizen.Act.PARK:
				visitors.erase(id)
			elif c.walk == null and c.stage != Citizen.Stage.CHILD:
				@warning_ignore("integer_division")
				c.rested_until = maxi(c.rested_until, (_sim.tick / GameCalendar.MINUTES_PER_DAY + 1) * GameCalendar.MINUTES_PER_DAY + NOON)
	if _sim.tick % 60 == 0:
		var woods := _sim.forestry
		for cell: int in cells.keys():
			if not _sim.region.has_tree(cell) and not woods.saplings.has(cell) and not woods.plant.has(cell):
				cells.erase(cell)  # something was built there
				version += 1
		_place_benches()


# --- benches --------------------------------------------------------------------------------------------------

## The trees that stand and are grown.
func trees() -> Array[int]:
	var out: Array[int] = []
	for cell: int in cells:
		if _sim.region.has_tree(cell):
			out.append(cell)
	return out


## Benches stay where they are while there is room for them; new ones are put beside other trees.
func _place_benches() -> void:
	version += 1
	var all := trees()
	@warning_ignore("integer_division")
	var many := mini(all.size() / TREES, MOST_BENCHES)
	for seat: int in benches.keys():
		if benches.size() > many or not cells.has(benches[seat]) or not _room(seat, benches[seat]):
			benches.erase(seat)
	if benches.size() >= many:
		return
	var order: Array[Vector2i] = []
	for tree: int in all:
		order.append(Vector2i(absi(hash(Vector3i(_sim.region.world_seed, tree, 57))) % 10000, tree))
	order.sort()
	for o: Vector2i in order:
		for i: int in 4:
			var d: Vector2i = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP][(i + o.x) % 4]
			var seat := o.y + d.y * _sim.region.size + d.x
			if benches.size() < many and not benches.has(seat) and _room(seat, o.y) and _apart(seat):
				benches[seat] = o.y


func _apart(seat: int) -> bool:
	for other: int in benches:
		var d := _pos(other) - _pos(seat)
		if maxi(absi(d.x), absi(d.y)) < APART:
			return false
	return true


func _room(seat: int, tree: int) -> bool:
	var map := _sim.region
	var p := _pos(seat)
	if not map.in_bounds(p.x, p.y) or not map.has_tree(tree) or map.has_tree(seat) or map.is_water(p.x, p.y) or map.height_m(p.x, p.y) != map.height_m(_pos(tree).x, _pos(tree).y):
		return false
	return _sim.paths.can_stand(p.x, p.y) and not _sim.roads.has(seat) and not _sim.paths.levels.has(seat) and _sim.buildings.occupancy[seat] == 0 \
		and not _sim.gardens.cells.has(seat) and not _sim.forage.plants.has(seat) and not _sim.forestry.saplings.has(seat) and not _sim.forestry.plant.has(seat)


@warning_ignore("integer_division")
func _pos(cell: int) -> Vector2i:
	return Vector2i(cell % _sim.region.size, cell / _sim.region.size)


# --- visitors ---------------------------------------------------------------------------------------------------

## How many may be there at once.
func most(of: int) -> int:
	@warning_ignore("integer_division")
	return mini(of / SHADE, CROWD)


## A place in the park for somebody with a free moment (-1 = none): a bench for the grown-ups, or somewhere under the trees.
func place_for(c: Citizen, home: int) -> int:
	if cells.is_empty():
		return -1
	var all := trees()
	visitors.erase(c.id)
	if visitors.size() >= most(all.size()):
		return -1
	var size := _sim.region.size
	var here := Walk.centre(home, size)
	if c.stage != Citizen.Stage.CHILD and not _sim.coats.winter():
		for i: int in benches.size():
			var seat: int = benches.keys()[(i + c.id) % benches.size()]
			var side := _free_side(seat)
			if side >= 0 and Walk.centre(seat, size).distance_to(here) <= FAR and _sim.routine.dry_way(c.cell, seat):
				visitors[c.id] = side
				return seat
	for i: int in 4:
		var tree: int = all[absi(hash(Vector3i(c.id, _sim.tick, 140 + i))) % all.size()]
		if Walk.centre(tree, size).distance_to(here) > FAR:
			continue
		var spot := _sim.routine.beside(tree, c.id + i)
		if spot >= 0 and spot != c.cell and not benches.has(spot) and _sim.routine.dry_way(c.cell, spot):
			visitors[c.id] = STANDS
			return spot
	return -1


func _free_side(seat: int) -> int:
	var taken: Array[int] = []
	for id: int in visitors:
		var c: Citizen = _sim.population.citizens.get(id)
		if c and visitors[id] >= 0 and (c.walk.cells[-1] if c.walk else c.cell) == seat:
			taken.append(visitors[id])
	for side: int in SEATS:
		if not side in taken:
			return side
	return -1


## Whether they sit now, and on which side of the bench (STANDS = not).
func seat_of(c: Citizen) -> int:
	if c.act != Citizen.Act.PARK or c.walk or not benches.has(c.cell):
		return STANDS
	return visitors.get(c.id, STANDS)


# --- save -------------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"cells": cells.keys(), "benches": Forestry._pairs(benches), "who": Forestry._pairs(visitors), "told": _told}


func from_dict(d: Dictionary) -> void:
	cells.clear()
	benches.clear()
	visitors.clear()
	for cell: Variant in d.get("cells", []):
		cells[int(cell)] = true
	var list: Array = d.get("benches", [])
	for i: int in range(0, list.size() - 1, 2):
		benches[int(list[i])] = int(list[i + 1])
	list = d.get("who", [])
	for i: int in range(0, list.size() - 1, 2):
		visitors[int(list[i])] = int(list[i + 1])
	_told = bool(d.get("told", false))
	version += 1
