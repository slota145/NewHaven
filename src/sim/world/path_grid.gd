class_name PathGrid
extends RefCounted
## Ways across the region (M7, decision D8) and the marks people leave on the ground (D21).
## People walk everywhere except through buildings; forest, marsh, steep ground and trees are slower or avoided.
## Water can be crossed (by a small boat, until there are bridges), but only when the way around is long.
## Every walk wears the ground of its cells a little, each day some of it grows back. Worn cells become a
## path: faster, so others choose them too and paths grow by themselves.
## The path levels (used for choosing ways) and the trees cut or grown change once a day, at midnight, so the
## ways found in a day stay known; the wear itself changes at once.

## Wear needed for a trodden (1) and a beaten (2) path; the most a cell holds.
const LEVELS: Array[int] = [40, 110]
const MAX_WEAR := 200
## Time to cross a cell on a path of each level, against its ground.
const LEVEL_TIME: Array[float] = [1.0, 0.85, 0.7]
## The fastest ground (a road of planks), against which the search measures all others.
const FASTEST := 0.5
## In regions bigger than this (m) the search makes straight for its goal: twice as fast, and the way is at most a few percent
## longer than the best one.
const SMALL_REGION := 256
const EAGER := 0.65
## Metres a cart goes off the road to reach a door.
const CART_REACH := 5
const WATER_TIME := 1.5
const WATER_COST := 12.0
const TREE_COST := 4.0
## Climbing between two decks of the harbour without stairs.
const LADDER_COST := 10.0
## Squeezing past the things that stand on a pier or a quay.
const CLUTTER_COST := 8.0
## Walking through the crops: only when the way around is long.
const FIELD_COST := 6.0
## Climbing over the fence of a pasture: only when there is no other way.
const FENCE_COST := 40.0
## Over a wall with a ladder: only when there is no other way at all.
const WALL_COST := 60.0
const NEIGHBOURS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

## Wear per cell (only cells that have any).
var wear: Dictionary[int, int] = {}
## Path level per cell, 1 or 2 (only cells that are a path).
var levels: Dictionary[int, int] = {}
## Goes up with every change of the wear, so the view knows when to redraw.
var wear_version := 0

## Goes up when all known ways are forgotten because the ground has changed.
var forgotten := 0

## Cells walked on since midnight.
var walked: Dictionary[int, bool] = {}

## Trees cut or grown since midnight: the ways do not know about them yet.
var new_trees: Dictionary[int, bool] = {}

var _sim: Simulation
var _map: RegionMap
var _grid := AStarGrid2D.new()
var _ground_time := PackedFloat32Array()
var _routes: Dictionary[int, PackedInt32Array] = {}
## When each cell of a known way is reached (Walk.times).
var _times: Dictionary[int, PackedInt32Array] = {}
## Only the roads, for carts; and their ways found since the last change.
var _cart_grid: AStarGrid2D
var _eager := 1.0
var _cart_ways: Dictionary[int, PackedInt32Array] = {}


func _init(sim: Simulation) -> void:
	_sim = sim
	_map = sim.region
	_eager = EAGER if _map.size > SMALL_REGION else 1.0
	for id: StringName in RegionMap.TERRAIN_IDS:
		var def: TerrainDef = sim.terrain_defs.get(id)
		_ground_time.append(def.move_cost if def else 1.0)
	_ground_time[RegionMap.WATER] = WATER_TIME
	_grid.region = Rect2i(0, 0, _map.size, _map.size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	_read_all()


## Something changed inside the rectangle: a building, trees, the ground.
func update_rect(rect: Rect2i) -> void:
	var area := rect.grow(1).intersection(_grid.region)
	for cell: int in new_trees.keys():
		if area.has_point(_pos(cell)):
			new_trees.erase(cell)
	_read(area)


func _read(area: Rect2i) -> void:
	for z: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			_update_cell(x, z)
	_forget()


## The whole region at once: the bare ground quickly, then every cell where there is more to it one by one.
func _read_all() -> void:
	var size := _map.size
	var heights := _map.heights
	var terrain := _map.terrain
	var crags := _map.crags
	var trees := PackedByteArray()
	trees.resize(size * size)
	for cell: int in _map.tree_cells:
		trees[cell] = 1
	for cell: int in _map.removed_trees:
		trees[cell] = 0
	for cell: int in new_trees:
		trees[cell] = 1 - trees[cell]
	var grid := _grid
	var usual := maxf(_ground_time[RegionMap.MEADOW] / FASTEST, 1.0) * _eager
	var water := maxf((WATER_TIME + WATER_COST) / FASTEST, 1.0) * _eager
	grid.fill_solid_region(grid.region, false)
	grid.fill_weight_scale_region(grid.region, usual)
	for z: int in size:
		if z % 32 == 0:
			LoadProgress.part(0.75 + 0.2 * z / size, 0.75 + 0.2 * (z + 32) / size)
		for x: int in size:
			var cell := z * size + x
			var kind := terrain[cell]
			if crags[cell]:
				grid.set_point_solid(Vector2i(x, z))
			if kind == RegionMap.WATER:
				grid.set_point_weight_scale(Vector2i(x, z), water)
				continue
			var h := heights[cell]
			var steepest := 0
			if x < size - 1 and terrain[cell + 1] != RegionMap.WATER:
				steepest = maxi(steepest, absi(heights[cell + 1] - h))
			if x > 0 and terrain[cell - 1] != RegionMap.WATER:
				steepest = maxi(steepest, absi(heights[cell - 1] - h))
			if z < size - 1 and terrain[cell + size] != RegionMap.WATER:
				steepest = maxi(steepest, absi(heights[cell + size] - h))
			if z > 0 and terrain[cell - size] != RegionMap.WATER:
				steepest = maxi(steepest, absi(heights[cell - size] - h))
			if kind != RegionMap.MEADOW or steepest > 1 or trees[cell]:
				var cost := _ground_time[kind] + maxi(steepest - 1, 0) * 0.6 + (8.0 if steepest > 4 else 0.0) + (TREE_COST if trees[cell] else 0.0)
				grid.set_point_weight_scale(Vector2i(x, z), maxf(cost / FASTEST, 1.0) * _eager)
	var more: Dictionary[int, bool] = {}
	for cell: int in _sim.roads.kinds:
		var p := _pos(cell)
		more[cell] = true
		for d: Vector2i in NEIGHBOURS:
			if _map.in_bounds(p.x + d.x, p.y + d.y):
				more[_map.index(p.x + d.x, p.y + d.y)] = true
	for id: int in _sim.buildings.buildings:
		for cell: int in _sim.buildings.cells_of(_sim.buildings.buildings[id]):
			more[cell] = true
	if _sim.spring and _sim.spring.exists():
		for cell: int in FieldPlan.rect_cells(_sim.spring.rect(), size):
			more[cell] = true
	for cells: Dictionary in [_sim.buildings.decks, levels, _map.height_edits, _sim.walls.cells, _sim.moats.stakes] + ([_sim.gardens.cells] if _sim.gardens else []) \
			+ ([_sim.harbour.layout.blocked] if _sim.harbour else []):
		for cell: int in cells:
			more[cell] = true
	for cell: int in more:
		_update_cell(cell % size, floori(cell / float(size)))
	_forget()


func _forget() -> void:
	_routes.clear()
	_times.clear()
	_cart_ways.clear()
	forgotten += 1


func update_cells(cells: PackedInt32Array) -> void:
	for cell: int in cells:
		var p := _pos(cell)
		_update_cell(p.x, p.y)
	_forget()


## Things on the decks of the harbour were put elsewhere.
func clutter_changed(cells: PackedInt32Array) -> void:
	update_cells(cells)
	_cart_grid = null


## A tree was cut or has grown: the ways will know at midnight.
func tree_changed(cell: int) -> void:
	if not new_trees.erase(cell):  # twice in a day: as it was
		new_trees[cell] = true


## Roads were built or removed on these cells.
func on_roads_changed(cells: PackedInt32Array, trees: PackedInt32Array) -> void:
	for cell: int in cells:
		wear.erase(cell)
		levels.erase(cell)
		new_trees.erase(cell)
	for cell: int in trees:
		new_trees.erase(cell)
	update_cells(trees)
	var around: Dictionary[int, bool] = {}
	for cell: int in cells:
		around[cell] = true
		var p := _pos(cell)
		for d: Vector2i in NEIGHBOURS:
			if _map.in_bounds(p.x + d.x, p.y + d.y):
				around[_map.index(p.x + d.x, p.y + d.y)] = true
	update_cells(PackedInt32Array(around.keys()))
	_cart_grid = null
	wear_version += 1


func is_blocked(cell: int) -> bool:
	return _sim.buildings.occupancy[cell] != 0 and _sim.buildings.occupancy[cell] != WallSystem.MARK and _sim.buildings.fields[cell] == 0 or _map.is_crag(cell)


func is_water(cell: int) -> bool:
	return _map.terrain[cell] == RegionMap.WATER and not _sim.roads.has_deck(cell) and not _sim.buildings.decks.has(cell) \
		and not _sim.walls.has(cell)


## Free dry ground a person can stand on.
func can_stand(x: int, z: int) -> bool:
	return _map.in_bounds(x, z) and _sim.buildings.occupancy[_map.index(x, z)] == 0 and not is_water(_map.index(x, z)) \
		and not is_cluttered(_map.index(x, z)) and not _map.is_crag(_map.index(x, z))


func is_cluttered(cell: int) -> bool:
	return _sim.harbour != null and _sim.harbour.layout.blocked.has(cell) or _is_garden(cell)


## Nobody climbs over the fence of a garden: the way in is through its gate (HomeGardens.way_in).
func _is_garden(cell: int) -> bool:
	return _sim.gardens != null and _sim.gardens.cells.has(cell)


## The nearest cell one can stand on, the given one first (-1 = none around).
func nearest_free(x: int, z: int, radius: int = 12) -> int:
	for r: int in radius + 1:
		var best := -1
		var best_d := INF
		for dz: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) == r and dx * dx + dz * dz < best_d and can_stand(x + dx, z + dz):
					best = _map.index(x + dx, z + dz)
					best_d = dx * dx + dz * dz
		if best >= 0:
			return best
	return -1


## The cheapest way as cell indices, both ends included; empty when there is none. The way back is the same one:
## the search is the slowest thing in the whole simulation.
func route(from: int, to: int) -> PackedInt32Array:
	if from == to or is_blocked(to) or is_blocked(from):
		return PackedInt32Array()
	var key := _key(from, to)
	if _routes.has(key):
		return _routes[key]
	if _is_garden(from) or _is_garden(to):
		return _over_fence(from, to)
	# always searched from the lower number, so it does not matter who asks first
	var way := _search(mini(from, to), maxi(from, to))
	var back := way.duplicate()
	back.reverse()
	_routes[_key(mini(from, to), maxi(from, to))] = way
	_routes[_key(maxi(from, to), mini(from, to))] = back
	return _routes[key]


## Whether the way needs no search.
func knows(from: int, to: int) -> bool:
	return from == to or _routes.has(_key(from, to)) or is_blocked(from) or is_blocked(to)


func _key(from: int, to: int) -> int:
	return from * _map.size * _map.size + to


func _search(from: int, to: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for p: Vector2i in _grid.get_id_path(_pos(from), _pos(to)):
		out.append(_map.index(p.x, p.y))
	if out.size() == 1:
		out.clear()
	return out


## The fence of a garden was put up around somebody: over it, once.
func _over_fence(from: int, to: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var start := from
	if _is_garden(from):
		start = nearest_free(_pos(from).x, _pos(from).y, 4)
		if start < 0:
			return out
		out.append(from)
		if start == to:
			out.append(to)
			return out
	out.append_array(_search(start, to))
	if out.size() == 1:
		out.clear()
	_routes[_key(from, to)] = out
	return out


## The way of a cart: along roads only, but for a few metres at the doors. Empty when no road joins the two.
func cart_way(from: int, to: int) -> PackedInt32Array:
	if _sim.roads.kinds.is_empty():
		return PackedInt32Array()
	var key := from * _map.size * _map.size + to
	if not _cart_ways.has(key):
		_cart_ways[key] = _find_cart_way(from, to)
	return _cart_ways[key]


func _find_cart_way(from: int, to: int) -> PackedInt32Array:
	var a := _road_near(from)
	var b := _road_near(to)
	if a < 0 or b < 0:
		return PackedInt32Array()
	if from == to:
		return PackedInt32Array([from])
	if _cart_grid == null:
		_cart_grid = AStarGrid2D.new()
		var around := Rect2i(_pos(_sim.roads.kinds.keys()[0]), Vector2i.ONE)
		for cell: int in _sim.roads.kinds:
			around = around.expand(_pos(cell)).expand(_pos(cell) + Vector2i.ONE)
		_cart_grid.region = around
		_cart_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_cart_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		_cart_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		_cart_grid.update()
		_cart_grid.fill_solid_region(around, true)
		for cell: int in _sim.roads.kinds:
			if _sim.roads.is_stairs(cell) or _sim.roads.is_wall_foot(cell) or _sim.walls.towers.narrow.has(cell):
				continue
			_cart_grid.set_point_solid(_pos(cell), false)
			_cart_grid.set_point_weight_scale(_pos(cell), (cell_time(cell) + (CLUTTER_COST if is_cluttered(cell) else 0.0)) / FASTEST)
	var out := PackedInt32Array([from])
	if from != a:
		out = route(from, a).duplicate()
	var road := PackedInt32Array()
	for p: Vector2i in _cart_grid.get_id_path(_pos(a), _pos(b)):
		road.append(_map.index(p.x, p.y))
	if road.is_empty():
		return PackedInt32Array()
	out.append_array(road.slice(1))
	if b != to:
		out.append_array(route(b, to).slice(1))
	return out


## The nearest road cell a door can be reached from (-1 = none).
func _road_near(cell: int) -> int:
	if _sim.roads.has(cell):
		return cell
	var p := _pos(cell)
	var best := -1
	var best_d := INF
	for dz: int in range(-CART_REACH, CART_REACH + 1):
		for dx: int in range(-CART_REACH, CART_REACH + 1):
			var d := float(dx * dx + dz * dz)
			if d < best_d and _map.in_bounds(p.x + dx, p.y + dz):
				var near := _map.index(p.x + dx, p.y + dz)
				if _sim.roads.has(near) and not _sim.roads.is_bridge(near):
					var way := route(cell, near)
					if not way.is_empty() and way.size() <= CART_REACH * 2 and _dry(way):
						best = near
						best_d = d
	return best


func _dry(way: PackedInt32Array) -> bool:
	for cell: int in way:
		if is_water(cell):
			return false
	return true


## Makes a walk along the way that starts at the tick.
func walk(way: PackedInt32Array, tick: int, pace := 1.0) -> Walk:
	var w := Walk.new()
	w.cells = way
	w.depart_tick = tick
	var key := way[0] * _map.size * _map.size + way[-1]
	var known: bool = _times.has(key) and _routes.get(key, PackedInt32Array()) == way
	w.times = _times[key] if known else _times_of(way)
	if not known and _routes.has(key) and _routes[key] == way:
		_times[key] = w.times
	if pace != 1.0:
		w.times = w.times.duplicate()
		for i: int in w.times.size():
			w.times[i] = roundi(w.times[i] / pace)
	w.arrive_tick = tick + maxi(1, ceili(float(w.times[-1]) / Walk.UNITS))
	return w


## How many ticks such a walk takes.
func walk_ticks(way: PackedInt32Array, pace := 1.0) -> int:
	var key := _key(way[0], way[-1])
	if not _times.has(key):
		return walk(way, 0, pace).arrive_tick
	return maxi(1, ceili(float(roundi(_times[key][-1] / pace)) / Walk.UNITS))


func _times_of(way: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array([0])
	var time := 0.0
	for i: int in range(1, way.size()):
		var a := _pos(way[i - 1])
		var b := _pos(way[i])
		var length := Vector2(b - a).length()
		time += length * (cell_time(way[i - 1]) + cell_time(way[i])) * 0.5 / maxf(_sim.balance.walk_speed, 0.01)
		out.append(roundi(time * Walk.UNITS))
	return out


## How much longer than on a meadow one walks through the cell.
func cell_time(cell: int) -> float:
	if _sim.roads.kinds.has(cell):
		return RoadSystem.TIME[_sim.roads.kinds[cell]]
	if _sim.buildings.decks.has(cell):
		return 1.0
	return _ground_time[_map.terrain[cell]] * LEVEL_TIME[levels.get(cell, 0)]


## Someone walked there: the ground wears.
func tread(cells: PackedInt32Array) -> void:
	var occupied := _sim.buildings.occupancy
	var roads := _sim.roads.kinds
	var more := _sim.balance.wear_per_walk
	for cell: int in cells:
		if occupied[cell] == 0 and not roads.has(cell) and _map.terrain[cell] != RegionMap.WATER:
			wear[cell] = mini(wear.get(cell, 0) + more, MAX_WEAR)
			walked[cell] = true
	wear_version += 1


## Once a day: some grass grows back (more where nobody walked), and the path levels follow the wear.
func on_midnight() -> void:
	var changed := PackedInt32Array(new_trees.keys())
	new_trees.clear()
	var little := _sim.balance.wear_regrow_per_day
	var much := _sim.balance.wear_regrow_unused
	for cell: int in wear.keys():
		var left := wear[cell] - (little if walked.has(cell) else much)
		if left > 0:
			wear[cell] = left
		else:
			wear.erase(cell)
		var level := 0 if left < LEVELS[0] else 1 if left < LEVELS[1] else 2
		if level != levels.get(cell, 0):
			if level:
				levels[cell] = level
			else:
				levels.erase(cell)
			changed.append(cell)
	walked.clear()
	if not changed.is_empty():
		update_cells(changed)
	wear_version += 1


## A building covers the ground: the marks under it are gone.
func clear_wear(cells: PackedInt32Array) -> void:
	for cell: int in cells:
		wear.erase(cell)
		levels.erase(cell)
	wear_version += 1


func _update_cell(x: int, z: int) -> void:
	var p := Vector2i(x, z)
	var cell := _map.index(x, z)
	_grid.set_point_solid(p, is_blocked(cell) or _is_garden(cell))
	var cost := cell_time(cell)
	if is_water(cell):
		cost += WATER_COST
	elif not _sim.roads.has_deck(cell):
		var h := _map.heights[cell]
		var steepest := 0
		for d: Vector2i in NEIGHBOURS:
			if _map.in_bounds(x + d.x, z + d.y) and not _map.is_water(x + d.x, z + d.y):
				if _sim.walls.has(_map.index(x + d.x, z + d.y)):
					continue
				# the foot of a quay is a wall as well
				steepest = maxi(steepest, absi(roundi(_sim.roads.height_m(x + d.x, z + d.y) / RegionMap.HEIGHT_STEP) - h))
		var road := _sim.roads.has(cell)
		cost += (0.0 if road else maxi(steepest - 1, 0) * 0.6) + (8.0 if steepest > 4 else 0.0)
		if not road and _map.has_tree(cell) != new_trees.has(cell):
			cost += TREE_COST
	elif _sim.roads.is_wall_foot(cell):
		cost += LADDER_COST
	if _sim.walls.has(cell) and not _sim.roads.has(cell):
		cost = WALL_COST
	if is_cluttered(cell):
		cost += CLUTTER_COST
	if _sim.moats.stakes.has(cell):
		cost += MoatSystem.PRICKLY
	if _sim.buildings.fields[cell]:
		cost += FIELD_COST if _sim.buildings.fields[cell] == 1 else FENCE_COST
	# at least 1 everywhere, or the search would not find the best way
	_grid.set_point_weight_scale(p, maxf(cost / FASTEST, 1.0) * _eager)


@warning_ignore("integer_division")
func _pos(cell: int) -> Vector2i:
	return Vector2i(cell % _map.size, cell / _map.size)


## [cell, wear, level, cell, wear, level, ...]
func to_dict() -> Array:
	var out: Array = []
	for cell: int in wear:
		out.append_array([cell, wear[cell], levels.get(cell, 0)])
	return out


## Called when the buildings and trees are loaded: also reads the whole grid again.
func from_dict(list: Array, trees: Array = []) -> void:
	new_trees.clear()
	for cell: Variant in trees:
		new_trees[int(cell)] = true
	wear.clear()
	levels.clear()
	walked.clear()
	for i: int in range(0, list.size() - 2, 3):
		var cell := int(list[i])
		wear[cell] = int(list[i + 1])
		if int(list[i + 2]) > 0:
			levels[cell] = int(list[i + 2])
	_read_all()
	wear_version += 1
