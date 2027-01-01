class_name MoatSystem
extends RefCounted
## Moats, ponds and rows of stakes the player draws. People without a trade dig them with spades, piece by piece and layer by
## layer; they can also fill them in again. What lies low enough and is joined to the sea or a river fills with water, cell
## after cell; the rest stays dry. A road or an open gate in the way gets a bridge at once. Nothing is shut in: one can climb
## through a dry moat and wade through a wet one, only slowly.

enum Kind { DIG = 1, FILL, DRIVE, PULL }
## By width chosen.
const WIDTHS: Array[int] = [5, 8]
const LONGEST := 90
## Falls of the banks from one cell to the next, and how deep a dry moat gets (steps of RegionMap.HEIGHT_STEP).
const BANK := 3
const DEEP := 12
## Ground at most so high over the water can be dug down to it, and how deep the water is then.
const LOW := 14
const WET := 4
## A gap of so many cells to a wall, to water or another moat is dug as well.
const GAP := 2
## The side of the squares people take on, in how many layers, and ticks for a layer.
const PIECE := 4
const LAYERS := 3
const LAYER := 16
## Ticks to put up one stake, and how many somebody takes on.
const STAKE := 7
const ROW := 4
const CREW := 10
const FEW := 3
const LAST := 15
## Cost of crossing stakes (PathGrid).
const PRICKLY := 9.0
## Ticks until the water reaches the next cells; the ways are worked out again so often.
const FLOW := 2
const SETTLE := 20
## Pieces that hold back the water come last.
const DAM := 1000000.0
const PROBLEM := RoadSystem.Problem

class Job:
	extends RefCounted
	var kind := Kind.DIG
	var cells := PackedInt32Array()
	var stand := -1
	var since := -1
	var layer := 0


## What the player ordered: height to be dug or filled to, and stakes to put up or pull out (cell -> Kind).
var dig: Dictionary[int, int] = {}
var fill: Dictionary[int, int] = {}
var posts: Dictionary[int, int] = {}
## The ground before: cell -> [height, terrain, whether it had been changed before].
var dug: Dictionary[int, Array] = {}
var stakes: Dictionary[int, bool] = {}
## By person.
var jobs: Dictionary[int, Job] = {}
## Goes up with every change, for the view.
var version := 0
var _sim: Simulation
## Cells the water may reach next.
var _front: Dictionary[int, bool] = {}
var _stale: Dictionary[int, bool] = {}
var _levels: Dictionary[int, int] = {}
var _claimed: Dictionary[int, bool] = {}


func _init(sim: Simulation) -> void:
	_sim = sim


## A moat is there or ordered.
func has(cell: int) -> bool:
	return dug.has(cell) or dig.has(cell)


func is_empty() -> bool:
	return dug.is_empty() and dig.is_empty() and stakes.is_empty() and posts.is_empty()


func waiting() -> int:
	return dig.size() + fill.size() + posts.size()


# --- planning ----------------------------------------------------------------------------------------------

## What drawing would do. undo: fills in or pulls out what is there.
func plan(from: Vector2i, to: Vector2i, kind: int, wide: int, block: bool, undo: bool) -> RoadPlan:
	var map := _sim.region
	var walls := _sim.walls
	var edge := Vector2i.ONE * (map.size - 1)
	from = from.clamp(Vector2i.ZERO, edge)
	to = to.clamp(Vector2i.ZERO, edge)
	to = from + (to - from).clamp(Vector2i.ONE * -LONGEST, Vector2i.ONE * LONGEST)
	var p := RoadPlan.new()
	p.from = from
	p.to = to
	p.area = Rect2i(from.min(to), (to - from).abs() + Vector2i.ONE)
	p.length = maxi(p.area.size.x, p.area.size.y)
	p.along_x = p.area.size.x >= p.area.size.y
	var ditch := kind == WallSystem.Kind.MOAT
	if not ditch:
		wide = 3 if undo else 1
	var line := walls._stroke(from, to, 1 if block else wide, block)
	if undo:
		for cell: int in line:
			if has(cell) if ditch else stakes.has(cell) or posts.has(cell):
				p.cells[cell] = kind
		p.problem = PROBLEM.NOTHING if p.cells.is_empty() else PROBLEM.NONE
		return p
	for cell: int in line:
		_take(p, cell, kind)
	if ditch:
		for cell: int in p.cells.keys():
			for d: Vector2i in PathGrid.NEIGHBOURS:
				_close_gap(p, cell, d)
		_profile(p)
		_bridges(p)
		p.water = _will_fill(p)
	else:
		if not p.cells.is_empty():
			p.cost[&"wood"] = ceili(p.cells.size() / 2.0)
	if p.cells.is_empty():
		p.problem = PROBLEM.NO_DIGGING if not p.blocked.is_empty() else PROBLEM.NOTHING
	elif not _sim.setup.free_building and not _sim.stockpile.has_all(p.cost):
		p.problem = PROBLEM.COST
	return p


func _take(p: RoadPlan, cell: int, kind: int) -> bool:
	if p.cells.has(cell) or has(cell) and kind == WallSystem.Kind.MOAT or stakes.has(cell) or posts.has(cell) or _sim.walls.has(cell):
		return false
	var map := _sim.region
	if map.terrain[cell] == RegionMap.WATER and not dug.has(cell):
		return false
	var at := _pos(cell)
	if kind == WallSystem.Kind.MOAT and _under_tower(at):
		return false
	if at.x < 2 or at.y < 2 or at.x > map.size - 3 or at.y > map.size - 3 or not _free(cell, kind):
		p.blocked.append(cell)
		return false
	p.cells[cell] = kind
	return true


## The broad foot of a tower stands on a ledge of earth, a metre around it.
func _under_tower(at: Vector2i) -> bool:
	if _sim.walls.towers.list.is_empty():
		return false
	for z: int in range(maxi(at.y - 1, 0), mini(at.y + 2, _sim.region.size)):
		for x: int in range(maxi(at.x - 1, 0), mini(at.x + 2, _sim.region.size)):
			if _sim.walls.cells.get(_sim.region.index(x, z), 0) == WallSystem.Kind.TOWER:
				return true
	return false


## How high the ground was before anybody dug there (metres).
func was_m(cell: int) -> float:
	return (dug[cell][0] if dug.has(cell) else _sim.region.heights[cell]) * RegionMap.HEIGHT_STEP


func _free(cell: int, kind: int) -> bool:
	var at := _pos(cell)
	var fire := _sim.routine.campfire
	if _sim.region.is_crag(cell) or fire >= 0 and _far(_pos(fire), at) <= 2 or _sim.gardens.cells.has(cell):
		return false
	for tent: int in _sim.routine.tents.values():
		if _far(_pos(tent), at) <= 1:
			return false
	var road: int = _sim.roads.kinds.get(cell, 0)
	if kind != WallSystem.Kind.MOAT:
		return road == 0 and _sim.buildings.occupancy[cell] == 0
	if RoadSystem.is_harbour(road):
		return false
	for z: int in range(-1, 2):
		for x: int in range(-1, 2):
			# nobody undermines a house
			var there: int = _sim.buildings.occupancy[_sim.region.index(at.x + x, at.y + z)]
			if there != 0 and there != WallSystem.MARK:
				return false
	return true


static func _far(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _close_gap(p: RoadPlan, cell: int, d: Vector2i) -> void:
	var gap: Array[int] = []
	var next := cell
	for far: int in GAP + 1:
		next = _sim.walls._next(next, d)
		if next < 0 or p.cells.has(next):
			return
		if has(next) or _sim.region.terrain[next] == RegionMap.WATER or _sim.walls.cells.get(next, 0) > WallSystem.Kind.PALISADE:
			for one: int in gap:
				_take(p, one, WallSystem.Kind.MOAT)
			return
		gap.append(next)


## The ground as it was around a cell, on average (steps).
func _ground(cell: int) -> int:
	if _levels.has(cell):
		return _levels[cell]
	if _levels.size() > 20000:
		_levels.clear()
	var map := _sim.region
	var at := _pos(cell)
	var sum := 0
	var n := 0
	for z: int in range(at.y - 4, at.y + 5, 2):
		for x: int in range(at.x - 4, at.x + 5, 2):
			if map.in_bounds(x, z):
				var i := map.index(x, z)
				if dug.has(i) or map.terrain[i] != RegionMap.WATER:
					sum += int(dug[i][0]) if dug.has(i) else map.heights[i]
					n += 1
	_levels[cell] = roundi(sum / float(n)) if n else map.heights[cell]
	return _levels[cell]


## The ground there is low enough to let water in.
func _can_fill(cell: int) -> bool:
	return _ground(cell) - _sim.region.water_level <= LOW


## Heights to dig to: banks in steps, deeper in the middle; straight down at a wall and into the water. Older parts beside get deeper as well.
func _profile(p: RoadPlan) -> void:
	var map := _sim.region
	var ring: Dictionary[int, int] = {}
	var queue: Array[int] = []
	var near: Dictionary[int, bool] = {}
	for cell: int in p.cells:
		near[cell] = true
		var at := _pos(cell)
		for z: int in range(at.y - 3, at.y + 4):
			for x: int in range(at.x - 3, at.x + 4):
				if map.in_bounds(x, z) and has(map.index(x, z)) and not _sim.walls.has(map.index(x, z)):
					near[map.index(x, z)] = true
	for cell: int in near:
		if _bank_beside(cell, p):
			ring[cell] = 1
			queue.append(cell)
	var i := 0
	while i < queue.size():
		var cell := queue[i]
		i += 1
		if ring[cell] >= 4:
			continue
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var next := _sim.walls._next(cell, d)
			if near.has(next) and not ring.has(next):
				ring[next] = ring[cell] + 1
				queue.append(next)
	for cell: int in near:
		var ground := _ground(cell)
		var r: int = ring.get(cell, 4)
		var to := ground - mini(r * BANK, DEEP)
		if _can_fill(cell):
			to = maxi(to, map.water_level) if r == 1 else map.water_level - WET
		to = mini(to, map.heights[cell] if not dig.has(cell) else dig[cell])
		if p.cells.has(cell) or to < (dig[cell] if dig.has(cell) else map.heights[cell]):
			p.levels[cell] = to


## Solid ground goes on beside it.
func _bank_beside(cell: int, p: RoadPlan) -> bool:
	for z: int in range(-1, 2):
		for x: int in range(-1, 2):
			var next := _sim.walls._next(cell, Vector2i(x, z))
			if next < 0 or not p.cells.has(next) and not has(next) and _sim.region.terrain[next] != RegionMap.WATER \
					and _sim.walls.cells.get(next, 0) <= WallSystem.Kind.PALISADE and not _under_tower(_pos(next)):
				return true
	return false


## Roads the moat cuts get planks, and so does the way out of a gate that has no bridge of its own.
func _bridges(p: RoadPlan) -> void:
	var way: Dictionary[int, bool] = {}
	for t: CastleTower in _sim.walls.towers.list.values():
		if not t.is_gate() or t.bridge:
			continue
		for s: float in [1.0, -1.0]:
			var open := 0
			for k: int in 30:
				var q := t.place(Vector2(0, s * (t.deep_m() + 0.5 + k)))
				var cell := _sim.region.index(floori(q.x), floori(q.y)) if _sim.region.in_bounds(floori(q.x), floori(q.y)) else -1
				if cell < 0:
					break
				if not p.cells.has(cell):
					open += 1
					if open > 2:
						break
					continue
				for side: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
					var one := t.place(Vector2(side, s * (t.deep_m() + 0.5 + k)))
					var i := _sim.region.index(floori(one.x), floori(one.y))
					if p.cells.has(i):
						way[i] = absf(t.front().x) > absf(t.front().y)
	for cell: int in p.cells:
		var road: int = _sim.roads.kinds.get(cell, 0)
		if road in [RoadSystem.Kind.DIRT, RoadSystem.Kind.PLANKS]:
			way[cell] = _sim.roads.along_x.has(cell)
	for cell: int in way:
		if _sim.roads.has_deck(cell):
			continue
		p.crossing[cell] = way[cell]
		p.decks[cell] = _ground(cell) * roundi(RegionMap.HEIGHT_STEP * 100.0) + 12
	if not way.is_empty():
		p.cost[&"planks"] = way.size()
		p.cost[&"wood"] = ceili(way.size() / 2.0)


## 0 = the ground is too high, 1 = low enough, but no water near, 2 = it fills, 3 = a part of it.
func _will_fill(p: RoadPlan) -> int:
	var map := _sim.region
	var low := 0
	var bed := 0
	var seen: Dictionary[int, bool] = {}
	var queue: Array[int] = []
	for cell: int in p.levels:
		if not p.cells.has(cell):
			continue
		bed += 1
		if p.levels[cell] < map.water_level:
			low += 1
	if low == 0:
		return 0
	# through the new parts and the old ones, from wherever there is water
	for cell: int in p.cells:
		if p.levels[cell] < map.water_level and _by_water(cell):
			seen[cell] = true
			queue.append(cell)
	for cell: int in dug:
		if map.terrain[cell] == RegionMap.WATER:
			continue
		if (p.levels[cell] if p.levels.has(cell) else map.heights[cell]) < map.water_level and not seen.has(cell) and _by_water(cell):
			seen[cell] = true
			queue.append(cell)
	for cell: int in dig:
		if dig[cell] < map.water_level and not seen.has(cell) and _by_water(cell):
			seen[cell] = true
			queue.append(cell)
	var wet := 0
	while not queue.is_empty():
		var cell: int = queue.pop_back()
		wet += 1 if p.cells.has(cell) else 0
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var next := _sim.walls._next(cell, d)
			if next < 0 or seen.has(next):
				continue
			var h: int = p.levels[next] if p.levels.has(next) else dig[next] if dig.has(next) else map.heights[next] if dug.has(next) else 1000
			if h < map.water_level:
				seen[next] = true
				queue.append(next)
	if wet == 0:
		return 1
	# (about a third of a narrow moat is its banks)
	return 2 if wet >= low * 0.9 and low > bed * 0.35 else 3


func _by_water(cell: int) -> bool:
	for d: Vector2i in PathGrid.NEIGHBOURS:
		var next := _sim.walls._next(cell, d)
		if next >= 0 and _sim.region.terrain[next] == RegionMap.WATER:
			return true
	return false


# --- the player's wishes -----------------------------------------------------------------------------------

func order(from: Vector2i, to: Vector2i, kind: int, wide: int, block: bool, undo: bool) -> bool:
	var p := plan(from, to, kind, wide, block, undo)
	if p.problem != PROBLEM.NONE:
		_sim.events.command_failed.emit(RoadSystem.PROBLEM_TEXT[p.problem])
		return false
	if undo:
		_undo(p, kind)
	else:
		if not _sim.setup.free_building:
			_sim.stockpile.take_all(p.cost)
		var trees := PackedInt32Array()
		var size := _sim.region.size
		for cell: int in p.cells:
			trees.append_array(_sim.region.remove_trees_in(Rect2i(_pos(cell) - Vector2i.ONE, Vector2i.ONE * 3).intersection(Rect2i(0, 0, size, size))))
			if kind == WallSystem.Kind.STAKES:
				posts[cell] = Kind.DRIVE
		for cell: int in p.levels:
			fill.erase(cell)
			dig[cell] = p.levels[cell]
		var bridged: Dictionary[int, int] = {}
		for cell: int in p.crossing:
			_sim.roads.put(cell, RoadSystem.Kind.BRIDGE, p.crossing[cell], p.decks[cell])
			bridged[cell] = RoadSystem.Kind.BRIDGE
		_sim.routine.on_roads_changed(bridged)
		_sim.roads.ground_taken(PackedInt32Array(p.cells.keys()), trees)
	version += 1
	return true


## What was only ordered is called off; what is there goes again.
func _undo(p: RoadPlan, kind: int) -> void:
	for cell: int in p.cells:
		if kind == WallSystem.Kind.STAKES:
			if posts.get(cell, 0) == Kind.DRIVE and not stakes.has(cell):
				posts.erase(cell)
				_sim.stockpile.add(&"wood", 1 if cell % 2 and not _sim.setup.free_building else 0)
			elif stakes.has(cell):
				posts[cell] = Kind.PULL
			continue
		dig.erase(cell)
		if dug.has(cell):
			fill[cell] = dug[cell][0]
			if stakes.has(cell):
				posts[cell] = Kind.PULL


## Walls and roads were built there: nobody digs under them any more.
func on_ground_taken(cells: PackedInt32Array) -> void:
	if is_empty():
		return
	var any := false
	for cell: int in cells:
		if _sim.walls.has(cell):
			any = dig.erase(cell) or any
			any = fill.erase(cell) or any
			any = stakes.erase(cell) or any
		if _sim.walls.has(cell) or _sim.roads.has(cell):
			any = posts.erase(cell) or any
			any = stakes.erase(cell) or any
	if any:
		version += 1


# --- every tick --------------------------------------------------------------------------------------------

func step() -> void:
	if not _front.is_empty() and _sim.tick % FLOW == 0:
		_flow()
	if _sim.tick % 10 == 0:
		for id: int in jobs.keys():
			var c: Citizen = _sim.population.citizens.get(id)
			if c == null or c.act != Citizen.Act.DIG:
				_give_up(id)
	if _sim.tick % SETTLE == 0:
		_settle()


## The ways know of the new ground.
func _settle() -> void:
	if _stale.is_empty():
		return
	var around: Dictionary[int, bool] = {}
	for cell: int in _stale:
		around[cell] = true
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var next := _sim.walls._next(cell, d)
			if next >= 0:
				around[next] = true
	_stale.clear()
	_sim.walls.ground_changed()
	_sim.paths.update_cells(PackedInt32Array(around.keys()))


## The water goes on into the cells beside it.
func _flow() -> void:
	var people: Dictionary[int, bool] = {}
	for j: Job in jobs.values():
		people[j.stand] = true
	var wet := PackedInt32Array()
	var next_front: Dictionary[int, bool] = {}
	for cell: int in _front:
		if not _thirsty(cell) or not _by_water(cell):
			continue
		if people.has(cell):
			next_front[cell] = true
			continue
		wet.append(cell)
	for cell: int in wet:
		_sim.region.terrain[cell] = RegionMap.WATER
		_stale[cell] = true
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var next := _sim.walls._next(cell, d)
			if next >= 0 and _thirsty(next):
				next_front[next] = true
	_front = next_front
	if not wet.is_empty():
		version += 1
		_sim.events.moat_filled.emit(wet)


func _thirsty(cell: int) -> bool:
	return dug.has(cell) and not fill.has(cell) and _sim.region.terrain[cell] != RegionMap.WATER and _sim.region.heights[cell] < _sim.region.water_level \
		and not (dig.has(cell) and _claimed.has(cell))


# --- those who do it ---------------------------------------------------------------------------------------

func most() -> int:
	return clampi(ceili(_sim.workforce.unemployed() * 0.6), FEW, CREW)


## Somebody with time to spare takes a spade. False = not now.
func set_out(c: Citizen) -> bool:
	if waiting() == 0 or jobs.has(c.id) or jobs.size() >= most() or not _sim.logistics.working_hours() or c.stage == Citizen.Stage.CHILD:
		return false
	if c.wood or c.basket or c.bundle or c.errand != &"" or _sim.calendar.minute_of_day(_sim.tick) > _sim.balance.work_end_minute - LAST:
		return false
	return _next(c)


func _next(c: Citizen) -> bool:
	var size := _sim.region.size
	var here := Walk.centre(c.cell, size)
	var best: Array[Array] = []
	for list: Dictionary in [dig, fill, posts]:
		for cell: int in list:
			if _claimed.has(cell) or is_same(list, posts) and (dig.has(cell) or posts[cell] == Kind.DRIVE and fill.has(cell)) or is_same(list, fill) and stakes.has(cell):
				continue
			var d := Walk.centre(cell, size).distance_squared_to(here)
			if is_same(list, dig) and dig[cell] < _sim.region.water_level and _sim.region.terrain[cell] != RegionMap.WATER and _by_water(cell):
				d += DAM
			if best.size() < 4:
				best.append([d, cell, list])
				best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			elif d < best[3][0]:
				best[3] = [d, cell, list]
				best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for one: Array in best:
		var cell: int = one[1]
		var j := Job.new()
		j.kind = Kind.DIG if is_same(one[2], dig) else Kind.FILL if is_same(one[2], fill) else posts[cell] as Kind
		_gather(j, cell)
		j.stand = _stand(j, c)
		if j.stand < 0 or j.stand != c.cell and _sim.paths.route(c.cell, j.stand).is_empty():
			continue
		jobs[c.id] = j
		for taken: int in j.cells:
			_claimed[taken] = true
		version += 1
		return go_on(c)
	return false


## What belongs to one piece of work.
func _gather(j: Job, first: int) -> void:
	var at := _pos(first)
	var list := dig if j.kind == Kind.DIG else fill if j.kind == Kind.FILL else posts
	if j.kind in [Kind.DRIVE, Kind.PULL]:
		var queue: Array[int] = [first]
		j.cells.append(first)
		while not queue.is_empty() and j.cells.size() < ROW:
			var cell: int = queue.pop_front()
			for z: int in range(-1, 2):
				for x: int in range(-1, 2):
					var next := _sim.walls._next(cell, Vector2i(x, z))
					if j.cells.size() < ROW and next >= 0 and posts.get(next, 0) == j.kind and not _claimed.has(next) and not dig.has(next) and not next in j.cells:
						j.cells.append(next)
						queue.append(next)
		return
	@warning_ignore("integer_division")
	var corner := at / PIECE * PIECE
	for z: int in PIECE:
		for x: int in PIECE:
			var p := corner + Vector2i(x, z)
			if _sim.region.in_bounds(p.x, p.y):
				var cell := _sim.region.index(p.x, p.y)
				if list.has(cell) and not _claimed.has(cell) and not (j.kind == Kind.FILL and stakes.has(cell)):
					j.cells.append(cell)


## In the middle of the piece, or dry beside it.
func _stand(j: Job, c: Citizen) -> int:
	var mid := Vector2.ZERO
	for cell: int in j.cells:
		mid += Walk.centre(cell, _sim.region.size) / j.cells.size()
	if j.kind == Kind.DIG:
		var best := -1
		var near := INF
		for cell: int in j.cells:
			var at := _pos(cell)
			var d := Walk.centre(cell, _sim.region.size).distance_squared_to(mid)
			if d < near and _sim.paths.can_stand(at.x, at.y) and not _sim.roads.has_deck(cell):
				near = d
				best = cell
		if best >= 0:
			return best
	elif j.kind in [Kind.DRIVE, Kind.PULL]:
		var by := _sim.routine.beside(j.cells[0], c.id)
		if by >= 0:
			return by
	return _sim.paths.nearest_free(floori(mid.x), floori(mid.y), 9)


## The next thing somebody does who digs. False when they are done with it.
func go_on(c: Citizen) -> bool:
	var j := jobs[c.id]
	var left := PackedInt32Array()
	var list := dig if j.kind == Kind.DIG else fill if j.kind == Kind.FILL else posts
	for cell: int in j.cells:
		if list.has(cell) and (j.kind in [Kind.DIG, Kind.FILL] or posts[cell] == j.kind):
			left.append(cell)
		else:
			_claimed.erase(cell)
	j.cells = left
	if left.is_empty() or not _sim.logistics.working_hours():
		return _another(c)
	if c.cell != j.stand:
		_sim.routine.stay(c, Citizen.Act.DIG, j.stand, 1, 0)
		if c.walk:
			return true
	if j.since < 0:
		j.since = _sim.tick
	var takes := ticks_of(j)
	if _sim.tick >= j.since + takes:
		j.since = _sim.tick
		if j.kind in [Kind.DIG, Kind.FILL]:
			_layer(j)
			if j.layer >= LAYERS:
				return _another(c)
		else:
			_post(j)
			if j.cells.is_empty():
				return _another(c)
	_sim.routine.stay(c, Citizen.Act.DIG, c.cell, maxi(j.since + takes - _sim.tick, 1), 0)
	return true


static func ticks_of(j: Job) -> int:
	return LAYER if j.kind in [Kind.DIG, Kind.FILL] else STAKE


## The ground of the piece goes down, or up again.
func _layer(j: Job) -> void:
	j.layer += 1
	var box := Rect2i(_pos(j.cells[0]), Vector2i.ONE)
	var wet := PackedInt32Array()
	for cell: int in j.cells:
		box = box.expand(_pos(cell)).expand(_pos(cell) + Vector2i.ONE)
		if _move(cell, dig[cell] if j.kind == Kind.DIG else fill[cell], j.layer, j.kind == Kind.DIG):
			wet.append(cell)
	if j.layer >= LAYERS:
		for cell: int in j.cells:
			_finish(cell, j.kind == Kind.DIG)
			_claimed.erase(cell)
	version += 1
	_sim.events.ground_dug.emit(box)
	if not wet.is_empty():
		_sim.events.moat_filled.emit(wet)


## One layer. True = it is no longer water there.
func _move(cell: int, to: int, layer: int, down: bool) -> bool:
	var map := _sim.region
	var at := _pos(cell)
	if down and not dug.has(cell):
		dug[cell] = [map.heights[cell], map.terrain[cell], int(map.height_edits.has(cell))]
		map.bare[cell] = true
	var h := map.heights[cell]
	var left := LAYERS - layer + 1
	map.set_height(at.x, at.y, h + roundi((to - h) / float(left)) if left > 1 else to)
	_stale[cell] = true
	if down:
		if map.terrain[cell] not in [RegionMap.WATER, RegionMap.SAND, RegionMap.ROCK] and map.heights[cell] < int(dug[cell][0]) - BANK:
			map.terrain[cell] = RegionMap.SAND  # bare earth
	elif map.terrain[cell] == RegionMap.WATER and map.heights[cell] >= map.water_level:
		map.terrain[cell] = dug[cell][1]
		return true
	return false


func _finish(cell: int, down: bool) -> void:
	var map := _sim.region
	if down:
		dig.erase(cell)
		if map.heights[cell] < map.water_level:
			_front[cell] = true
		return
	fill.erase(cell)
	map.terrain[cell] = dug[cell][1]
	if dug[cell][2] == 0:
		map.height_edits.erase(cell)
	map.bare.erase(cell)
	dug.erase(cell)


func _post(j: Job) -> void:
	var cell := j.cells[0]
	posts.erase(cell)
	_claimed.erase(cell)
	j.cells.remove_at(0)
	if j.kind == Kind.DRIVE:
		stakes[cell] = true
	else:
		stakes.erase(cell)
		if not _sim.setup.free_building and cell % 4 == 0:
			_sim.stockpile.add(&"wood", 1)
	_stale[cell] = true
	version += 1


func _another(c: Citizen) -> bool:
	_give_up(c.id)
	return set_out(c)


func _give_up(id: int) -> void:
	for cell: int in jobs[id].cells:
		_claimed.erase(cell)
	jobs.erase(id)
	version += 1


## How far somebody is with this layer or stake (0..1; -1 = not there yet).
static func part(j: Job, time: float) -> float:
	return clampf((time - j.since) / ticks_of(j), 0.0, 1.0) if j.since >= 0 else -1.0


## Everything ordered is done at once (tests, pictures, the speed test).
func finish_all() -> void:
	for id: int in jobs.keys():
		_give_up(id)
	var changed := Rect2i()
	for down: bool in [true, false]:
		var list := dig if down else fill
		for cell: int in list.keys():
			_move(cell, list[cell], LAYERS, down)
			_finish(cell, down)
			var one := Rect2i(_pos(cell), Vector2i.ONE)
			changed = one if changed.size == Vector2i.ZERO else changed.merge(one)
	for cell: int in posts.keys():
		if posts[cell] == Kind.DRIVE:
			stakes[cell] = true
		else:
			stakes.erase(cell)
		_stale[cell] = true
	posts.clear()
	while not _front.is_empty():
		var before := _front.size()
		_flow()
		if _front.size() == before and not _front.keys().any(_by_water):
			break
	_settle()
	version += 1
	if changed.size != Vector2i.ZERO:
		_sim.events.ground_dug.emit(changed)


@warning_ignore("integer_division")
func _pos(cell: int) -> Vector2i:
	return Vector2i(cell % _sim.region.size, cell / _sim.region.size)


# --- save --------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var before: Array = []
	for cell: int in dug:
		before.append_array([cell, dug[cell][0], dug[cell][1], dug[cell][2], _sim.region.terrain[cell]])
	var who: Array = []
	for id: int in jobs:
		var j := jobs[id]
		who.append([id, j.kind, Array(j.cells), j.stand, j.since, j.layer])
	return {"dig": Forestry._pairs(dig), "fill": Forestry._pairs(fill), "posts": Forestry._pairs(posts), "dug": before, "stakes": stakes.keys(),
		"who": who, "front": _front.keys(), "stale": _stale.keys()}


## Before the ways are read again: the water of the moats comes with them.
func from_dict(d: Dictionary) -> void:
	for list: Dictionary in [dig, fill, posts, dug, stakes, jobs, _front, _stale, _levels, _claimed]:
		list.clear()
	_sim.region.bare.clear()
	for name: String in ["dig", "fill", "posts"]:
		var into := dig if name == "dig" else fill if name == "fill" else posts
		var list: Array = d.get(name, [])
		for i: int in range(0, list.size() - 1, 2):
			into[int(list[i])] = int(list[i + 1])
	var before: Array = d.get("dug", [])
	for i: int in range(0, before.size() - 4, 5):
		dug[int(before[i])] = [int(before[i + 1]), int(before[i + 2]), int(before[i + 3])]
		_sim.region.terrain[int(before[i])] = int(before[i + 4])
		_sim.region.bare[int(before[i])] = true
	for cell: Variant in d.get("stakes", []):
		stakes[int(cell)] = true
	for cell: Variant in d.get("front", []):
		_front[int(cell)] = true
	for cell: Variant in d.get("stale", []):
		_stale[int(cell)] = true
	for one: Array in d.get("who", []):
		var j := Job.new()
		j.kind = int(one[1]) as Kind
		for cell: Variant in one[2]:
			j.cells.append(int(cell))
			_claimed[int(cell)] = true
		j.stand = int(one[3])
		j.since = int(one[4])
		j.layer = int(one[5])
		jobs[int(one[0])] = j
	version += 1
