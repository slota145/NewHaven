class_name Forestry
extends RefCounted
## Woods as the player wants them: trees marked to go, and places where new ones shall stand. People without a trade see
## to it, and porters with nothing to carry; woodcutters take the marked trees in their range first. Whoever fells one
## brings its wood to a store, and only then it counts. Where trees were cleared none grow back. What was planted grows
## for some days, then it is a tree like any other.

## PARK: the trees stay for good (ParkLife).
enum Kind { FELL, PLANT, PARK }
## Which trees are planted.
enum Sort { MIXED, LEAFY, CONIFER }

## Ticks until a tree falls, and to cut it up then. Planting takes so long.
const FALL := 40
const CUT_UP := 32
const PLANTING := 34
## Days until a planted tree is grown.
const GROWS := 5
## The most who do this at once, and at least so many may if there are any.
const CREW := 8
const FEW := 2
## Nobody begins with another tree so long before the end of work.
const LAST := 20
## Planted woods are about as thick as wild ones.
const THICK := 0.5
const NOWHERE := -1


## One person and their tree.
class Job:
	extends RefCounted
	var cell := NOWHERE
	var kind := Kind.FELL
	## Where they stand.
	var stand := NOWHERE
	## Since when they work there, and when the tree fell (-1 = not yet).
	var since := -1
	var felled := -1


## What a stroke of the player would do.
class Plan:
	extends RefCounted
	var kind := Kind.FELL
	## All that was marked is there already: it is called off instead.
	var undo := false
	## Trees to mark, or places for new ones (cell -> RegionMap tree kind).
	var trees: Dictionary[int, int] = {}
	## Places given up again: saplings and marks of the other sort.
	var dropped := PackedInt32Array()


## Trees that shall go.
var fell: Dictionary[int, bool] = {}
## Places for new trees (cell -> RegionMap tree kind), and what grows already (cell -> tick when it was planted).
var plant: Dictionary[int, int] = {}
var saplings: Dictionary[int, int] = {}
## Here nothing grows back.
var cleared: Dictionary[int, bool] = {}
## By person.
var jobs: Dictionary[int, Job] = {}
## Goes up when any of it changes, for the view.
var version := 0
var _told := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func step() -> void:
	if _sim.tick % 10:
		return
	for id: int in jobs.keys():
		var c: Citizen = _sim.population.citizens.get(id)
		if c == null or c.act != Citizen.Act.FOREST:
			_give_up(id)
	for cell: int in fell.keys():
		if not _sim.region.has_tree(cell):  # something was built there
			fell.erase(cell)
			version += 1
	for cell: int in plant.keys():
		if _taken(cell) or _sim.region.has_tree(cell):
			plant.erase(cell)
			version += 1
	for cell: int in saplings.keys():
		if _taken(cell):
			saplings.erase(cell)
			version += 1
		elif _sim.tick >= saplings[cell] + GROWS * GameCalendar.MINUTES_PER_DAY and not _someone_at(cell):
			_grown(cell)


func _grown(cell: int) -> void:
	saplings.erase(cell)
	version += 1
	_sim.region.removed_trees.erase(cell)
	_sim.paths.tree_changed(cell)
	_sim.events.trees_grown.emit(PackedInt32Array([cell]))
	if not _told:
		_told = true
		_sim.chronicle.add(&"first_planted", [])


## Nobody shall find themselves inside a tree.
func _someone_at(cell: int) -> bool:
	for c: Citizen in _sim.population.citizens.values():
		if c.cell == cell and c.walk == null and c.outside():
			return true
	return false


# --- the player's wishes ----------------------------------------------------------------------------------------

## What drawing over these cells would do; one: the player pointed at a single place.
func plan(kind: Kind, cells: PackedInt32Array, sort := Sort.MIXED, one := false) -> Plan:
	var p := Plan.new()
	p.kind = kind
	var map := _sim.region
	var before := PackedInt32Array()
	if kind == Kind.FELL:
		for cell: int in cells:
			if fell.has(cell):
				before.append(cell)
			elif map.has_tree(cell):
				p.trees[cell] = map.kind_of(cell)
			elif plant.has(cell) or saplings.has(cell):
				p.dropped.append(cell)
		if p.trees.is_empty() and p.dropped.is_empty():
			p.dropped.append_array(_stumps_in(cells))
	elif kind == Kind.PARK:
		for cell: int in cells:
			if _sim.park.has(cell):
				before.append(cell)
			elif map.has_tree(cell) or plant.has(cell) or saplings.has(cell):
				p.trees[cell] = map.kind_of(cell) if not plant.has(cell) else plant[cell]
	else:
		for cell: int in cells:
			if fell.has(cell):
				p.dropped.append(cell)
			elif plant.has(cell):
				before.append(cell)
		_find_places(p, cells, sort, one, before.is_empty())
	if p.trees.is_empty() and p.dropped.is_empty() and not before.is_empty():
		p.undo = true
		p.dropped = before
	return p


## Stumps that would grow again.
func _stumps_in(cells: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var stumps: Dictionary[int, bool] = {}
	for cell: int in _sim.production.stumps():
		stumps[cell] = true
	for cell: int in cells:
		if stumps.has(cell):
			out.append(cell)
	return out


func _find_places(p: Plan, cells: PackedInt32Array, sort: Sort, one: bool, least_one: bool) -> void:
	var map := _sim.region
	var again: Dictionary[int, bool] = {}
	for cell: int in _sim.production.stumps():
		again[cell] = true
	var order: Array[Vector2i] = []
	for cell: int in cells:
		order.append(Vector2i(absi(hash(Vector3i(map.world_seed, cell, 83))) % 10000, cell))
	order.sort()
	for o: Vector2i in order:
		if o.x > THICK * 10000 and not one and not (least_one and p.trees.is_empty()):
			break
		var cell := o.y
		if fits(cell) != "" or again.has(cell) or plant.has(cell) or saplings.has(cell):
			continue
		var room := true
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var n := cell + d.y * map.size + d.x
			room = room and not p.trees.has(n) and (one or not (plant.has(n) or saplings.has(n) or map.has_tree(n) or again.has(n)))
		if not room:
			continue
		var conifer := RegionGenerator.hash01(map.world_seed + 31, cell % map.size, o.x) < 0.35
		p.trees[cell] = RegionMap.TREE_LEAFY if sort == Sort.LEAFY or sort == Sort.MIXED and not conifer else RegionMap.TREE_CONIFER


## Why no tree can be planted there ("" = it can).
func fits(cell: int) -> String:
	var map := _sim.region
	if cell < 0 or cell >= map.terrain.size() or map.is_water(cell % map.size, _row(cell)):
		return "na wodzie drzewa się nie przyjmą"
	if map.terrain[cell] == RegionMap.ROCK or map.is_crag(cell):
		return "na skale nic nie urośnie"
	if map.terrain[cell] == RegionMap.SAND:
		return "na piasku nic nie urośnie"
	if map.has_tree(cell):
		return "tu już rośnie drzewo"
	if _taken(cell) or _sim.paths.levels.has(cell) or _sim.forage.plants.has(cell):
		return "to miejsce jest zajęte"
	var p := Vector2i(cell % map.size, _row(cell))
	if not _sim.paths.can_stand(p.x, p.y):
		return "to miejsce jest zajęte"
	for dz: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if _sim.buildings.at(p + Vector2i(dx, dz)):
				return "za blisko budynku"
	var fire := _sim.routine.campfire
	if fire >= 0 and maxi(absi(fire % map.size - p.x), absi(_row(fire) - p.y)) <= 2:
		return "za blisko ogniska"
	for tent: int in _sim.routine.tents.values():
		if maxi(absi(tent % map.size - p.x), absi(_row(tent) - p.y)) <= 1:
			return "tu stoi namiot"
	return ""


@warning_ignore("integer_division")
func _row(cell: int) -> int:
	return cell / _sim.region.size


## Built over, or somebody's garden.
func _taken(cell: int) -> bool:
	return _sim.buildings.occupancy[cell] != 0 or _sim.roads.has(cell) or _sim.gardens.cells.has(cell) or _sim.moats.has(cell) or _sim.moats.stakes.has(cell) or _sim.moats.posts.has(cell)


## The player has decided (OrderTreesCommand).
func order(kind: Kind, cells: PackedInt32Array, sort := Sort.MIXED, one := false) -> void:
	var p := plan(kind, cells, sort, one)
	if kind == Kind.PARK:
		if p.undo:
			_sim.park.give_up(p.dropped)
		else:
			for cell: int in p.trees:
				fell.erase(cell)
			_sim.park.keep(PackedInt32Array(p.trees.keys()))
		version += 1
		return
	if kind == Kind.FELL:
		_sim.park.give_up(PackedInt32Array(p.trees.keys()))
	for cell: int in p.dropped:
		if fell.erase(cell):
			continue
		plant.erase(cell)
		saplings.erase(cell)
		_sim.park.cells.erase(cell)
		if kind == Kind.FELL and not p.undo:
			cleared[cell] = true
	for cell: int in p.trees:
		if kind == Kind.FELL:
			fell[cell] = true
		else:
			plant[cell] = p.trees[cell]
	if kind == Kind.FELL and not p.undo:
		# what the woodcutters left there does not come back either
		for cell: int in _stumps_in(cells):
			cleared[cell] = true
	version += 1


# --- those who do it ----------------------------------------------------------------------------------------------

func most() -> int:
	return clampi(ceili(_sim.workforce.unemployed() / 2.0), FEW, CREW)


## Somebody with time to spare goes to the next tree. False = not now.
func set_out(c: Citizen) -> bool:
	if fell.is_empty() and plant.is_empty() or jobs.has(c.id) or jobs.size() >= most() or not _sim.logistics.working_hours():
		return false
	if c.stage == Citizen.Stage.CHILD or c.wood or c.basket or c.bundle or c.errand != &"" \
			or _sim.calendar.minute_of_day(_sim.tick) > _sim.balance.work_end_minute - LAST:
		return false
	return _next(c)


func _next(c: Citizen) -> bool:
	var size := _sim.region.size
	var here := Walk.centre(c.cell, size)
	var free: Array[Array] = []
	for list: Dictionary in [fell, plant]:
		for cell: int in list:
			if not claimed(cell) and not _sim.production.is_reserved(cell):
				free.append([Walk.centre(cell, size).distance_squared_to(here), cell])
	free.sort()
	for i: int in mini(free.size(), 4):
		var cell: int = free[i][1]
		var stand := _sim.routine.beside(cell, c.id)
		if stand < 0 or stand != c.cell and _sim.paths.route(c.cell, stand).is_empty():
			continue
		var j := Job.new()
		j.cell = cell
		j.kind = Kind.FELL if fell.has(cell) else Kind.PLANT
		j.stand = stand
		jobs[c.id] = j
		version += 1
		return go_on(c)
	return false


## Somebody works there or goes there, the governor included.
func claimed(cell: int) -> bool:
	return cell == _sim.governor.tree or at_work(cell)


func at_work(cell: int) -> bool:
	for j: Job in jobs.values():
		if j.cell == cell:
			return true
	return false


## The next thing somebody does who works in the woods. False when they are done with it.
func go_on(c: Citizen) -> bool:
	var j := jobs[c.id]
	if c.wood:
		var store := _sim.logistics.store_near(c.cell, &"wood")
		if c.cell != store:
			_sim.routine.stay(c, Citizen.Act.FOREST, store, 1, 0)
			return true
		_sim.stockpile.add(&"wood", c.wood)
		c.wood = 0
		return _another(c)
	var there := j.felled >= 0 or (fell.has(j.cell) and _sim.region.has_tree(j.cell) if j.kind == Kind.FELL else plant.has(j.cell))
	if not there or _taken(j.cell):
		return _another(c)
	if c.cell != j.stand:
		_sim.routine.stay(c, Citizen.Act.FOREST, j.stand, 1, 0)
		if c.walk:
			return true
	if j.since < 0:
		j.since = _sim.tick
	var end := j.since + (PLANTING if j.kind == Kind.PLANT else FALL)
	if j.felled >= 0:
		end = j.felled + CUT_UP
	if _sim.tick >= end:
		if j.kind == Kind.PLANT:
			_put_in(j.cell)
			return _another(c)
		if j.felled >= 0:
			c.wood = _wood()
			version += 1
			return go_on(c)
		j.felled = _sim.tick
		end = j.felled + CUT_UP
		felled(j.cell)
		_sim.region.removed_trees[j.cell] = true
		_sim.paths.tree_changed(j.cell)
		_sim.events.trees_removed.emit(PackedInt32Array([j.cell]))
	_sim.routine.stay(c, Citizen.Act.FOREST, c.cell, end - _sim.tick, 0)
	return true


func _another(c: Citizen) -> bool:
	_give_up(c.id)
	return set_out(c)


func _give_up(id: int) -> void:
	jobs.erase(id)
	version += 1


## Wood of one tree, as much as the woodcutters get.
func _wood() -> int:
	var def: BuildingDef = _sim.building_defs.get(&"woodcutter")
	return def.recipe_outputs.get(&"wood", 1) if def else 1


## A tree goes down. True when the player wanted it away: then none grows back.
func felled(cell: int) -> bool:
	if not fell.erase(cell):
		return false
	cleared[cell] = true
	version += 1
	return true


func _put_in(cell: int) -> void:
	_sim.region.set_tree(cell, plant[cell])
	_sim.region.removed_trees[cell] = true  # not a tree yet
	plant.erase(cell)
	cleared.erase(cell)
	saplings[cell] = _sim.tick
	version += 1


## A stump there may become a tree again.
func may_regrow(cell: int) -> bool:
	return not cleared.has(cell) and not saplings.has(cell) and not plant.has(cell)


## The marked tree nearest to a point within a radius that nobody has taken on yet (-1 = none).
func nearest_marked(from: Vector2, radius: int) -> int:
	var best := NOWHERE
	var near := radius * radius + 0.001
	for cell: int in fell:
		var d := Walk.centre(cell, _sim.region.size).distance_squared_to(from)
		if d < near and _sim.region.has_tree(cell) and not claimed(cell) and not _sim.production.is_reserved(cell):
			near = d
			best = cell
	return best


## How far a sapling has grown (0..1).
func grown(cell: int, time: float) -> float:
	return clampf((time - saplings[cell]) / (GROWS * GameCalendar.MINUTES_PER_DAY), 0.0, 1.0)


## How far somebody is with planting, or with a tree that stands or lies (0..1; -1 = not there yet).
static func part(j: Job, time: float) -> float:
	if j.since < 0:
		return -1.0
	if j.felled >= 0:
		return clampf((time - j.felled) / CUT_UP, 0.0, 1.0)
	return clampf((time - j.since) / (PLANTING if j.kind == Kind.PLANT else FALL), 0.0, 1.0)


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var who: Array = []
	for id: int in jobs:
		var j := jobs[id]
		who.append([id, j.cell, j.kind, j.stand, j.since, j.felled])
	return {"fell": fell.keys(), "plant": _pairs(plant), "saplings": _pairs(saplings), "cleared": cleared.keys(), "who": who, "told": _told}


static func _pairs(of: Dictionary[int, int]) -> Array:
	var out: Array = []
	for cell: int in of:
		out.append_array([cell, of[cell]])
	return out


func from_dict(d: Dictionary) -> void:
	fell.clear()
	plant.clear()
	saplings.clear()
	cleared.clear()
	jobs.clear()
	for cell: Variant in d.get("fell", []):
		fell[int(cell)] = true
	for cell: Variant in d.get("cleared", []):
		cleared[int(cell)] = true
	var list: Array = d.get("plant", [])
	for i: int in range(0, list.size() - 1, 2):
		plant[int(list[i])] = int(list[i + 1])
	list = d.get("saplings", [])
	for i: int in range(0, list.size() - 1, 2):
		saplings[int(list[i])] = int(list[i + 1])
	for one: Array in d.get("who", []):
		if _sim.population.citizens.has(int(one[0])):
			var j := Job.new()
			j.cell = int(one[1])
			j.kind = int(one[2]) as Kind
			j.stand = int(one[3])
			j.since = int(one[4])
			j.felled = int(one[5])
			jobs[int(one[0])] = j
	_told = bool(d.get("told", false))
	version += 1
