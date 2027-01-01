class_name WallSystem
extends RefCounted
## Castle walls and palisades the player draws on the 1 m grid, on land and in shallow water. Building is immediate, like
## roads. Every cell of stone has a walkway on top; walls side by side are one platform. The walkway stands on the
## evened-out ground (`_even`), the same wherever a stroke starts, so everything joins level. Stairs go up along a wall
## where the player wants them, and by themselves where a low wall runs into a high one.
## A road through a wall leaves an arch in it (the cell then has a road and a wall); without one people get over by a ladder,
## unwillingly, so nobody is ever shut in.

## Stand beside RoadSystem.Kind, so the same tool can draw both.
enum Kind { PALISADE = 20, LOW, HIGH, STAIRS, REMOVE, TOWER, GATE, MOAT, STAKES }
const HEIGHT: Dictionary[int, int] = {Kind.PALISADE: 300, Kind.LOW: 400, Kind.HIGH: 700}
const WIDTH: Dictionary[int, int] = {Kind.PALISADE: 1, Kind.LOW: 2, Kind.HIGH: 3}
## Which takes the place of which.
const RANK: Dictionary[int, int] = {0: 0, Kind.PALISADE: 1, Kind.STAIRS: 1, Kind.LOW: 2, Kind.HIGH: 3, Kind.TOWER: 9}
## BuildingSystem.occupancy of a cell with a wall.
const MARK := -2
const PRIVILEGE := &"castle"
## Fall of the stairs (cm per metre), and of the walkway where the ground falls.
const STAIRS := 75
const SLOPE := 50
## The walkway is level over the highest ground so far around (cells), in whole metres.
const EVEN := 4
const SLOPE_REACH := 8
const LONGEST := 120
## A road may run this far inside a wall: across it, not along it.
const ARCH := 8
## Ground free for carts under an arch (cm).
const ARCH_HEIGHT := 320
## A gap of so many cells to another wall is closed.
const GAP := 2
## A low wall at most so wide gets stairs where it meets a high one; wider it is a platform beside it.
const END := 4
const PROBLEM := RoadSystem.Problem

## Kind per cell, and how high its walkway (or its tip) is, in centimetres above zero.
var cells: Dictionary[int, int] = {}
var tops: Dictionary[int, int] = {}
## The same without the stairs and half steps that join it to a higher part.
var bases: Dictionary[int, int] = {}
var towers: CastleTowers
## Goes up with every change.
var version := 0

var _sim: Simulation
var _rows: Dictionary[int, int] = {}
var _flat: Dictionary[int, int] = {}
var _slopes: Dictionary[int, int] = {}
var _levels: Dictionary[int, int] = {}
var _known_ground := -1
var _box := Rect2i()
var _inside := PackedByteArray()
var _inside_version := -1


func _init(sim: Simulation) -> void:
	_sim = sim
	towers = CastleTowers.new(sim, self)


static func is_wall(kind: int) -> bool:
	return kind >= Kind.PALISADE


func has(cell: int) -> bool:
	return cells.has(cell)


## Stone one can walk on top of.
func has_walkway(cell: int) -> bool:
	return cells.get(cell, 0) > Kind.PALISADE and not is_arch(cell)


## A road goes through under it.
func is_arch(cell: int) -> bool:
	return cells.has(cell) and _sim.roads.has(cell)


## The king has allowed it, or nobody asks him. A palisade needs no leave.
func allowed(kind: int) -> bool:
	return kind in [Kind.PALISADE, Kind.REMOVE, Kind.MOAT, Kind.STAKES] or _sim.setup.free_building or PRIVILEGE in _sim.privileges.granted or _sim.privileges.def(PRIVILEGE) == null


## Where the walkway of this cell goes up: to the next one that is a little higher. ZERO = it is level.
func rise(cell: int) -> Vector2i:
	if not tops.has(cell) or cells[cell] in [Kind.PALISADE, Kind.TOWER]:
		return Vector2i.ZERO
	var best := 101
	var way := Vector2i.ZERO
	for d: Vector2i in PathGrid.NEIGHBOURS:
		var next := _next(cell, d)
		if next < 0 or cells.get(next, 0) <= Kind.PALISADE:
			continue
		# a flight of stairs goes up along itself, not into the wall at its side
		if cells[cell] == Kind.STAIRS and cells[next] != Kind.STAIRS:
			continue
		var up: int = tops[next] - tops[cell]
		if up > 5 and up < best:
			best = up
			way = d
	return way


## Height of the walkway at a place inside the cell, without steps (m).
func surface(at: Vector2) -> float:
	var x := floori(at.x)
	var z := floori(at.y)
	var cell := _sim.region.index(x, z)
	var h: float = tops[cell] / 100.0
	var way := rise(cell)
	if way == Vector2i.ZERO:
		return h
	var up: float = (tops[_next(cell, way)] - tops[cell]) / 100.0
	var t := (at - Vector2(x, z) - Vector2(0.5, 0.5)).dot(Vector2(way)) + 0.5
	return h + up * t


## The cell lies within a closed ring of walls.
func inside(cell: int) -> bool:
	if cells.is_empty():
		return false
	if _inside_version != version:
		_look_inside()
	var p := _pos(cell)
	return _box.has_point(p) and _inside[(p.y - _box.position.y) * _box.size.x + p.x - _box.position.x] == 1


## Floods the country around the walls from outside; what stays dry is inside.
func _look_inside() -> void:
	_inside_version = version
	_box = Rect2i(_pos(cells.keys()[0]), Vector2i.ONE)
	for cell: int in cells:
		var p := _pos(cell)
		_box = _box.expand(p).expand(p + Vector2i.ONE)
	_box = _box.grow(1)
	var w := _box.size.x
	_inside = PackedByteArray()
	_inside.resize(w * _box.size.y)
	_inside.fill(1)
	for cell: int in cells:
		var p := _pos(cell) - _box.position
		_inside[p.y * w + p.x] = 2
	for cell: int in towers.opening:
		var p := _pos(cell)
		if _box.has_point(p):
			_inside[(p.y - _box.position.y) * w + p.x - _box.position.x] = 2  # the chain closes the ring
	var queue := PackedInt32Array([0])
	_inside[0] = 0
	while not queue.is_empty():
		var i := queue[-1]
		queue.resize(queue.size() - 1)
		var x := i % w
		if x > 0 and _inside[i - 1] == 1:
			_inside[i - 1] = 0
			queue.append(i - 1)
		if x < w - 1 and _inside[i + 1] == 1:
			_inside[i + 1] = 0
			queue.append(i + 1)
		if i >= w and _inside[i - w] == 1:
			_inside[i - w] = 0
			queue.append(i - w)
		if i + w < _inside.size() and _inside[i + w] == 1:
			_inside[i + w] = 0
			queue.append(i + w)


## Changes when something else lies within closed walls.
func ring_mark() -> int:
	if cells.is_empty():
		return 0
	if _inside_version != version:
		_look_inside()
	var n := _inside.count(1)
	return hash([n, _inside.find(1), _inside.rfind(1), _box.position]) if n else 0


## The outer corner of a cell that is a tooth of a slanting wall: it is cut off there, so the wall runs straight. ZERO = none.
func cut(cell: int) -> Vector2i:
	if not cells.get(cell, 0) in [Kind.LOW, Kind.HIGH] or _sim.roads.has(cell):
		return Vector2i.ZERO
	var out := _bare(cell)
	if out.x == 0 or out.y == 0:
		return Vector2i.ZERO
	for d: Vector2i in [Vector2i(out.x, -out.y), Vector2i(-out.x, out.y)]:
		var next := _next(cell, d)
		if next >= 0 and cells.get(next, 0) == cells[cell] and absi(tops[next] - tops[cell]) <= 100 and _bare(next) == out and not _sim.roads.has(next):
			return out
	return Vector2i.ZERO


## Where nothing of stone stands beside the cell: -1, 0 or 1 along each axis; only for a corner.
func _bare(cell: int) -> Vector2i:
	var out := Vector2i.ZERO
	for d: Vector2i in PathGrid.NEIGHBOURS:
		if cells.get(_next(cell, d), 0) <= Kind.PALISADE:
			if d.x and out.x or d.y and out.y:
				return Vector2i.ZERO
			out += d
	return out


## Somebody's house or work is behind a closed wall without an arch.
func shut_in() -> bool:
	if not towers.opening.is_empty():
		return false
	for cell: int in cells:
		if is_arch(cell):
			for d: Vector2i in PathGrid.NEIGHBOURS:
				var next := _next(cell, d)
				if next >= 0 and inside(next):
					return false
	for b: Building in _sim.buildings.buildings.values():
		if inside(_sim.region.index(b.origin.x, b.origin.y)):
			return true
	return false


# --- planning ----------------------------------------------------------------------------------------------

## What drawing from one cell to another would do. block: the whole rectangle between them instead of a line.
func plan(from: Vector2i, to: Vector2i, kind: int, block := false) -> RoadPlan:
	var size := _sim.region.size
	from = from.clamp(Vector2i.ZERO, Vector2i.ONE * (size - 1))
	to = to.clamp(Vector2i.ZERO, Vector2i.ONE * (size - 1))
	if kind == Kind.STAIRS:
		return _plan_stairs(from, to)
	var p := RoadPlan.new()
	if not block:
		to = _straight(from, to)
	else:
		to = from + (to - from).clamp(Vector2i.ONE * -LONGEST, Vector2i.ONE * LONGEST)
	p.from = from
	p.to = to
	p.along_x = absi(to.x - from.x) >= absi(to.y - from.y)
	var width: int = WIDTH.get(kind, 3)
	var line := _stroke(from, to, width, block)
	p.area = Rect2i(from.min(to), (to - from).abs() + Vector2i.ONE)
	p.length = maxi(p.area.size.x, p.area.size.y)
	if kind == Kind.REMOVE:
		for cell: int in line:
			p.stroke[cell] = from != to or not towers.of.has(cell)
			if towers.of.has(cell) or from == to and towers.opening.has(cell):
				for t: CastleTower in towers.standing_on(cell):
					if t not in p.towers:
						p.towers.append(t)
			elif cells.has(cell):
				p.cells[cell] = 0
		if from == to and not p.towers.is_empty():
			p.cells.clear()  # a tap takes the tower out of its wall
		elif from == to and towers.postern_at(_sim.region.index(from.x, from.y)):
			p.postern = towers.postern_at(_sim.region.index(from.x, from.y))
			p.cells.clear()
			for cell: int in p.postern.cells:
				p.cells[cell] = 0
			p.cost = {&"planks": 2, &"stone": 1}
			return p
		var back := cost_of(p.cells.keys(), cells, tops)
		for good: StringName in back:
			@warning_ignore("integer_division")
			p.cost[good] = back[good] / 2
		for t: CastleTower in p.towers:
			for cell: int in t.cells:
				p.cells[cell] = 0
			var half := towers.refund(t)
			for good: StringName in half:
				p.cost[good] = p.cost.get(good, 0) + half[good]
		p.problem = PROBLEM.NOTHING if p.cells.is_empty() else PROBLEM.NONE
		return p
	var along := _runs_along(from, to, block)
	var flat := 0
	if block and kind != Kind.PALISADE:
		# a platform is level, also with the walls of the same kind it covers
		for cell: int in line:
			flat = maxi(flat, level(cell, kind))
			if cells.get(cell, 0) == kind:
				flat = maxi(flat, bases[cell])
	for cell: int in line:
		_take(p, cell, kind, along, flat)
	for cell: int in p.cells.keys():
		for d: Vector2i in PathGrid.NEIGHBOURS:
			_close_gap(p, cell, d, kind)
	for cell: int in p.cells:
		p.decks[cell] = maxi(flat, level(cell, kind))
	p.cost = cost_of(p.cells.keys(), p.cells, p.decks, true)
	if not allowed(kind):
		p.problem = PROBLEM.PRIVILEGE
	elif p.problem == PROBLEM.NONE:
		if p.cells.is_empty():
			p.problem = PROBLEM.TOO_DEEP if p.shortened else PROBLEM.ALONG if along else PROBLEM.NOTHING
		elif not _sim.setup.free_building and not _sim.stockpile.has_all(p.cost):
			p.problem = PROBLEM.COST
	return p


## Lines go along the grid or at half a right angle, unless they end at a wall.
func _straight(from: Vector2i, to: Vector2i) -> Vector2i:
	var d := to - from
	var far := maxi(absi(d.x), absi(d.y))
	if far > LONGEST:
		d = Vector2i(roundi(float(d.x) * LONGEST / far), roundi(float(d.y) * LONGEST / far))
		far = LONGEST
	elif cells.has(_sim.region.index(to.x, to.y)) and mini(absi(d.x), absi(d.y)) > RoadSystem.STRAIGHTEN:
		return to
	var near := mini(absi(d.x), absi(d.y))
	if near * 2 < far:
		return from + (Vector2i(d.x, 0) if absi(d.x) >= absi(d.y) else Vector2i(0, d.y))
	@warning_ignore("integer_division")
	var side := (far + near) / 2
	var size := _sim.region.size
	# not over the edge of the region
	side = mini(side, mini(from.x if d.x < 0 else size - 1 - from.x, from.y if d.y < 0 else size - 1 - from.y))
	return from + Vector2i(signi(d.x), signi(d.y)) * side


## The cells of a line of that width, or of a rectangle.
func _stroke(from: Vector2i, to: Vector2i, width: int, block: bool) -> PackedInt32Array:
	var out: Dictionary[int, bool] = {}
	var map := _sim.region
	var steps: Array[Vector2i] = []
	if block:
		for z: int in range(mini(from.y, to.y), maxi(from.y, to.y) + 1):
			for x: int in range(mini(from.x, to.x), maxi(from.x, to.x) + 1):
				steps.append(Vector2i(x, z))
	else:
		steps = RoadSystem._line(from, to)
	var before := steps[0]
	for at: Vector2i in steps:
		for dz: int in width:
			for dx: int in width:
				var q := at + Vector2i(dx, dz) - Vector2i.ONE * ((width - 1) >> 1)
				if map.in_bounds(q.x, q.y):
					out[map.index(q.x, q.y)] = true
		if width == 1 and not block and at.x != before.x and at.y != before.y:
			out[map.index(at.x, before.y)] = true  # nobody slips through a corner
		before = at
	return PackedInt32Array(out.keys())


## The line follows a road instead of crossing it.
func _runs_along(from: Vector2i, to: Vector2i, block: bool) -> bool:
	var roads := _sim.roads
	var map := _sim.region
	if block:
		var d := (to - from).abs()
		return mini(d.x, d.y) >= ARCH
	var run := 0
	for at: Vector2i in RoadSystem._line(from, to):
		run = run + 1 if roads.has(map.index(at.x, at.y)) else 0
		if run > ARCH:
			return true
	return false


## Adds a cell to the plan when a wall can stand there.
func _take(p: RoadPlan, cell: int, kind: int, along: bool, flat := 0) -> void:
	var map := _sim.region
	var at := _pos(cell)
	var old: int = cells.get(cell, 0)
	if towers.opening.has(cell):
		p.blocked.append(cell)
		return
	if p.cells.has(cell) or old and RANK[old] >= RANK[kind] and not (old == kind and flat > bases[cell]):
		return
	if not old and _sim.buildings.occupancy[cell] != 0 or cell == _sim.routine.campfire or map.is_crag(cell) or _sim.roads.has_deck(cell) \
			or along and _sim.roads.has(cell):
		p.blocked.append(cell)
		return
	if map.is_water(at.x, at.y):
		var deep := map.water_level_m() - map.height_m(at.x, at.y)
		if deep > _sim.roads.harbour_depth():
			p.blocked.append(cell)
			p.shortened = true
			return
		p.depth = maxf(p.depth, deep)
		if _sim.harbour.reserved.has(cell) or _sim.fleet.occupied.has(cell):
			p.problem = PROBLEM.SHIP
	p.cells[cell] = kind


func _close_gap(p: RoadPlan, cell: int, d: Vector2i, kind: int) -> void:
	if kind == Kind.PALISADE:
		return
	var gap: Array[int] = []
	var next := cell
	for far: int in GAP + 1:
		next = _next(next, d)
		if next < 0 or p.cells.has(next) or _sim.roads.has(next):
			return
		if cells.has(next):
			if cells[next] in [Kind.LOW, Kind.HIGH, Kind.TOWER]:
				for one: int in gap:
					_take(p, one, kind, false)
			return
		gap.append(next)


## Stairs beside the wall nearest to the first cell, going down towards the second.
func _plan_stairs(from: Vector2i, to: Vector2i) -> RoadPlan:
	var map := _sim.region
	var p := RoadPlan.new()
	p.from = from
	p.to = to
	p.problem = PROBLEM.NO_WALL
	var best := INF
	for dz: int in range(-4, 5):
		for dx: int in range(-4, 5):
			var at := from + Vector2i(dx, dz)
			if not map.in_bounds(at.x, at.y) or not _stairs_fit(map.index(at.x, at.y)):
				continue
			for side: Vector2i in PathGrid.NEIGHBOURS:
				var wall := _next(map.index(at.x, at.y), side)
				if wall < 0 or not cells.get(wall, 0) in [Kind.LOW, Kind.HIGH] or is_arch(wall):
					continue
				for way: Vector2i in [Vector2i(side.y, side.x), Vector2i(-side.y, -side.x)]:
					var flight := _flight(at, side, way)
					if flight.is_empty():
						continue
					# near the finger, towards where it was drawn, rather within the castle
					var score := Vector2(dx, dz).length() + (0.0 if inside(map.index(at.x, at.y)) else 1.5)
					score -= Vector2(way).dot(Vector2(to - from).limit_length(6.0)) * 0.5
					if score < best:
						best = score
						p.cells.clear()
						p.decks = flight
						for cell: int in flight:
							p.cells[cell] = Kind.STAIRS
						p.along_x = way.x != 0
						p.problem = PROBLEM.NONE
	p.length = p.cells.size()
	p.area = Rect2i(from, Vector2i.ONE)
	p.cost = cost_of(p.cells.keys(), p.cells, p.decks)
	if not allowed(Kind.STAIRS):
		p.problem = PROBLEM.PRIVILEGE
	elif p.problem == PROBLEM.NONE and not _sim.setup.free_building and not _sim.stockpile.has_all(p.cost):
		p.problem = PROBLEM.COST
	return p


func _stairs_fit(cell: int) -> bool:
	var at := _pos(cell)
	return _sim.paths.can_stand(at.x, at.y) and not _sim.region.is_water(at.x, at.y) and not _sim.roads.has(cell) and cell != _sim.routine.campfire


## Cells and heights of stairs that start level with the wall at `side` and go down that way until the ground; empty = no room.
func _flight(at: Vector2i, side: Vector2i, way: Vector2i) -> Dictionary[int, int]:
	var map := _sim.region
	var out: Dictionary[int, int] = {}
	var none: Dictionary[int, int] = {}
	var top: int = tops[map.index(at.x + side.x, at.y + side.y)]
	for k: int in 20:
		if not map.in_bounds(at.x, at.y):
			return none
		var cell := map.index(at.x, at.y)
		if top <= _ground(cell) + 5:
			return out if k > 1 else none
		if not _stairs_fit(cell):
			return none
		out[cell] = top
		at += way
		top -= STAIRS
	return none


## Stone by the volume and wood for scaffolds; logs for a palisade. more: only what is added to the walls that stand there.
func cost_of(list: Array[int], kinds: Dictionary[int, int], heights: Dictionary[int, int], more := false) -> Dictionary[StringName, int]:
	var cubic := 0.0
	var logs := 0
	var stones := 0
	for cell: int in list:
		if kinds[cell] == Kind.PALISADE:
			logs += 1
		else:
			# what stands there already is built upon
			var from: int = bases[cell] if more and cells.get(cell, 0) > Kind.PALISADE else _ground(cell)
			stones += 1
			cubic += maxi(heights[cell] - from, 0) / 100.0
	var out: Dictionary[StringName, int] = {}
	if stones:
		out[&"stone"] = ceili(cubic / 10.0)
	if stones or logs:
		out[&"wood"] = ceili(stones / 8.0) + logs
	return out


# --- heights -----------------------------------------------------------------------------------------------

## Height of the walkway (or the tip of a palisade) of a wall there, in centimetres.
func level(cell: int, kind: int) -> int:
	if kind == Kind.PALISADE:
		return _ground(cell) + HEIGHT[kind]
	return _even(cell) + HEIGHT[kind]


func _ground(cell: int) -> int:
	return roundi(_sim.region.heights[cell] * RegionMap.HEIGHT_STEP * 100.0)


## The ground, or the water over it, as a wall sees it: the highest around, in whole metres, and between two levels a gentle slope.
func _even(cell: int) -> int:
	if _known_ground != _sim.buildings.version:
		_known_ground = _sim.buildings.version
		for known: Dictionary in [_rows, _flat, _slopes, _levels]:
			known.clear()
	if _levels.has(cell):
		return _levels[cell]
	var out := _over(cell, Vector2i(0, 1), SLOPE_REACH, func(one: int) -> int:
		return _known(_slopes, one, Vector2i(1, 0), SLOPE_REACH, func(two: int) -> int:
			return ceili((_known(_flat, two, Vector2i(0, 1), EVEN, func(three: int) -> int:
				return _known(_rows, three, Vector2i(1, 0), EVEN, func(four: int) -> int:
					return maxi(_ground(four), roundi(_sim.region.water_level_m() * 100.0)), 0), 0) - _base()) / 100.0) * 100 + _base(), SLOPE), SLOPE)
	_levels[cell] = out
	return out


## Whole metres are counted from the water.
func _base() -> int:
	return roundi(_sim.region.water_level_m() * 100.0)


func _known(known: Dictionary[int, int], cell: int, way: Vector2i, reach: int, of: Callable, fall: int) -> int:
	if not known.has(cell):
		known[cell] = _over(cell, way, reach, of, fall)
	return known[cell]


## The most of a row of cells on both sides, less `fall` for every step away.
func _over(cell: int, way: Vector2i, reach: int, of: Callable, fall: int) -> int:
	var map := _sim.region
	var at := _pos(cell)
	var best := -100000
	for k: int in range(-reach, reach + 1):
		var q := at + way * k
		if map.in_bounds(q.x, q.y):
			best = maxi(best, int(of.call(map.index(q.x, q.y))) - absi(k) * fall)
	return best


# --- building ----------------------------------------------------------------------------------------------

## Builds or removes. False when it cannot be done (the player is told why).
func build(from: Vector2i, to: Vector2i, kind: int, block := false) -> bool:
	var p := plan(from, to, kind, block)
	if p.problem != PROBLEM.NONE:
		_sim.events.command_failed.emit(RoadSystem.PROBLEM_TEXT[p.problem])
		return false
	if kind == Kind.REMOVE:
		_sim.stockpile.add_all(p.cost)
	elif not _sim.setup.free_building:
		_sim.stockpile.take_all(p.cost)
	var size := _sim.region.size
	var trees := PackedInt32Array()
	var changed: Dictionary[int, bool] = {}
	if p.postern:
		towers.drop_postern(p.postern, changed)
		p.cells.clear()
	if kind == Kind.REMOVE:
		for t: CastleTower in p.towers:
			var without: Dictionary[int, bool] = {}
			if from != to:
				without = p.stroke
			towers.take_down(t, changed, without)
			for cell: int in t.cells:
				p.cells.erase(cell)
	for cell: int in p.cells:
		changed[cell] = true
		if p.cells[cell] == 0:
			cells.erase(cell)
			tops.erase(cell)
			bases.erase(cell)
		else:
			var at := _pos(cell)
			trees.append_array(_sim.region.remove_trees_in(Rect2i(at - Vector2i.ONE, Vector2i.ONE * 3).intersection(Rect2i(0, 0, size, size))))
			cells[cell] = p.cells[cell]
			tops[cell] = p.decks[cell]
			bases[cell] = p.decks[cell]
		mark(cell)
	finish(changed, trees)
	if kind != Kind.REMOVE and shut_in():
		_sim.events.command_failed.emit("Mur jest zamknięty! Wstaw w niego bramę albo furtkę, ewentualnie poprowadź przez niego drogę. Na razie ludzie chodzą po drabinie.")
	return true


## After walls or towers changed: what joins them, and everybody who cares is told.
func finish(changed: Dictionary[int, bool], trees: PackedInt32Array) -> void:
	towers.settle_posterns(changed)
	towers.settle(changed)
	_settle(changed)
	_drop_stairs(changed)
	version += 1
	towers.open_doors()
	var now: Dictionary[int, int] = {}
	for cell: int in changed:
		now[cell] = cells.get(cell, 0)
	_sim.routine.on_roads_changed(now)
	_sim.roads.ground_taken(PackedInt32Array(changed.keys()), trees)


## Nothing else can stand where a wall is, but under an arch the ground is free.
func mark(cell: int) -> void:
	if cells.has(cell):
		_sim.buildings.occupancy[cell] = 0 if is_arch(cell) else MARK
	elif _sim.buildings.occupancy[cell] == MARK:
		_sim.buildings.occupancy[cell] = 0


## A road that goes straight across may pass through this wall.
func may_pass(cell: int) -> bool:
	return cells.has(cell) and cells[cell] not in [Kind.STAIRS, Kind.TOWER] and _sim.region.terrain[cell] != RegionMap.WATER


## Where a wall runs into a higher one it goes up by stairs; beside one that is a metre higher there is half a step between.
func _settle(changed: Dictionary[int, bool]) -> void:
	var now: Dictionary[int, int] = {}
	for cell: int in cells:
		if cells[cell] in [Kind.LOW, Kind.HIGH]:
			now[cell] = bases[cell]
			for d: Vector2i in PathGrid.NEIGHBOURS:
				var at := cell
				for far: int in range(1, 5):
					var next := _next(at, d)
					if not cells.get(next, 0) in [Kind.LOW, Kind.HIGH, Kind.TOWER]:
						break
					var up: int = bases[next] - bases[cell]
					if up > 50:
						if far == 1 and up <= 100:
							now[cell] = maxi(now[cell], bases[next] - SLOPE)
						elif _front(at, d) <= END:
							now[cell] = maxi(now[cell], bases[next] - STAIRS * far)
						break
					at = next
	for cell: int in now:
		if now[cell] != tops[cell]:
			tops[cell] = now[cell]
			changed[cell] = true


## How wide the wall is where it runs into a higher one.
func _front(cell: int, d: Vector2i) -> int:
	var n := 1
	for side: Vector2i in [Vector2i(d.y, d.x), Vector2i(-d.y, -d.x)]:
		var at := _next(cell, side)
		while at >= 0 and n <= END and cells.get(at, 0) in [Kind.LOW, Kind.HIGH] and absi(bases[at] - bases[cell]) <= 50 \
				and cells.get(_next(at, d), 0) in [Kind.LOW, Kind.HIGH, Kind.TOWER] and bases[_next(at, d)] - bases[at] > 50:
			n += 1
			at = _next(at, side)
	return n


## Stairs beside a changed wall that lead nowhere any more go with it.
func _drop_stairs(changed: Dictionary[int, bool]) -> void:
	var seen: Dictionary[int, bool] = {}
	for start: int in changed.keys():
		for d: Vector2i in [Vector2i.ZERO] + PathGrid.NEIGHBOURS:
			var first := _next(start, d)
			if first < 0 or seen.has(first) or cells.get(first, 0) != Kind.STAIRS:
				continue
			var flight: Array[int] = [first]
			seen[first] = true
			var leads := false
			var i := 0
			while i < flight.size():
				for way: Vector2i in PathGrid.NEIGHBOURS:
					var next := _next(flight[i], way)
					var other: int = cells.get(next, 0)
					if other == Kind.STAIRS and not seen.has(next):
						seen[next] = true
						flight.append(next)
					elif other in [Kind.LOW, Kind.HIGH] and absi(tops[next] - tops[flight[i]]) < 10:
						leads = true
				i += 1
			if not leads:
				for cell: int in flight:
					cells.erase(cell)
					tops.erase(cell)
					bases.erase(cell)
					mark(cell)
					changed[cell] = true


func _next(cell: int, d: Vector2i) -> int:
	if cell < 0:
		return -1
	var at := _pos(cell) + d
	return _sim.region.index(at.x, at.y) if _sim.region.in_bounds(at.x, at.y) else -1


@warning_ignore("integer_division")
func _pos(cell: int) -> Vector2i:
	return Vector2i(cell % _sim.region.size, cell / _sim.region.size)


## [cell, kind, top, base, cell, ...]
func to_dict() -> Array:
	var out: Array = []
	for cell: int in cells:
		out.append_array([cell, cells[cell], tops[cell], bases[cell]])
	return out


## After the buildings and roads.
func from_dict(list: Array) -> void:
	version += 1
	cells.clear()
	tops.clear()
	bases.clear()
	for i: int in range(0, list.size() - 3, 4):
		cells[int(list[i])] = int(list[i + 1])
		tops[int(list[i])] = int(list[i + 2])
		bases[int(list[i])] = int(list[i + 3])
	for cell: int in cells:
		mark(cell)


## Everything the sea breaks on: the roads and quays (RoadSystem.kinds), and the walls as if they were quays.
func shore() -> Dictionary[int, int]:
	if cells.is_empty():
		return _sim.roads.kinds
	var out := _sim.roads.kinds.duplicate()
	for cell: int in cells:
		if _sim.region.terrain[cell] == RegionMap.WATER:
			# the sloping foot reaches a metre out
			for d: Vector2i in PathGrid.NEIGHBOURS:
				var next := _next(cell, d)
				if next >= 0 and _sim.region.terrain[next] == RegionMap.WATER:
					out[next] = RoadSystem.Kind.QUAY_HIGH
			out[cell] = RoadSystem.Kind.QUAY_HIGH
	return out


## Somebody has dug or filled in: what is known of the ground no longer holds.
func ground_changed() -> void:
	_known_ground = -1
