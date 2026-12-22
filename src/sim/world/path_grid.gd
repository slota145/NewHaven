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
const WATER_TIME := 1.5
const WATER_COST := 12.0
const TREE_COST := 4.0
const NEIGHBOURS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

## Wear per cell (only cells that have any).
var wear: Dictionary[int, int] = {}
## Path level per cell, 1 or 2 (only cells that are a path).
var levels: Dictionary[int, int] = {}
## Goes up with every change of the wear, so the view knows when to redraw.
var wear_version := 0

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


func _init(sim: Simulation) -> void:
	_sim = sim
	_map = sim.region
	for id: StringName in RegionMap.TERRAIN_IDS:
		var def: TerrainDef = sim.terrain_defs.get(id)
		_ground_time.append(def.move_cost if def else 1.0)
	_ground_time[RegionMap.WATER] = WATER_TIME
	_grid.region = Rect2i(0, 0, _map.size, _map.size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	update_rect(_grid.region)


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
	_routes.clear()
	_times.clear()


func update_cells(cells: PackedInt32Array) -> void:
	for cell: int in cells:
		var p := _pos(cell)
		_update_cell(p.x, p.y)
	_routes.clear()
	_times.clear()


## A tree was cut or has grown: the ways will know at midnight.
func tree_changed(cell: int) -> void:
	if not new_trees.erase(cell):  # twice in a day: as it was
		new_trees[cell] = true


func is_blocked(cell: int) -> bool:
	return _sim.buildings.occupancy[cell] != 0


func is_water(cell: int) -> bool:
	return _map.terrain[cell] == RegionMap.WATER


## Free dry ground a person can stand on.
func can_stand(x: int, z: int) -> bool:
	return _map.in_bounds(x, z) and not is_blocked(_map.index(x, z)) and not _map.is_water(x, z)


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


## The cheapest way as cell indices, both ends included; empty when there is none.
func route(from: int, to: int) -> PackedInt32Array:
	if from == to or is_blocked(to) or is_blocked(from):
		return PackedInt32Array()
	var key := from * _map.size * _map.size + to
	if _routes.has(key):
		return _routes[key]
	var out := PackedInt32Array()
	for p: Vector2i in _grid.get_id_path(_pos(from), _pos(to)):
		out.append(_map.index(p.x, p.y))
	_routes[key] = out
	return out


## Makes a walk along the way that starts at the tick.
func walk(way: PackedInt32Array, tick: int) -> Walk:
	var w := Walk.new()
	w.cells = way
	w.depart_tick = tick
	var key := way[0] * _map.size * _map.size + way[-1]
	var known: bool = _times.has(key) and _routes.get(key, PackedInt32Array()) == way
	w.times = _times[key] if known else _times_of(way)
	if not known and _routes.has(key) and _routes[key] == way:
		_times[key] = w.times
	w.arrive_tick = tick + maxi(1, ceili(float(w.times[-1]) / Walk.UNITS))
	return w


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
	return _ground_time[_map.terrain[cell]] * LEVEL_TIME[levels.get(cell, 0)]


## Someone walked there: the ground wears.
func tread(cells: PackedInt32Array) -> void:
	for cell: int in cells:
		if not is_water(cell) and not is_blocked(cell):
			wear[cell] = mini(wear.get(cell, 0) + _sim.balance.wear_per_walk, MAX_WEAR)
			walked[cell] = true
	wear_version += 1


## Once a day: some grass grows back (more where nobody walked), and the path levels follow the wear.
func on_midnight() -> void:
	var changed := PackedInt32Array(new_trees.keys())
	new_trees.clear()
	for cell: int in wear.keys():
		var left := wear[cell] - (_sim.balance.wear_regrow_per_day if walked.has(cell) else _sim.balance.wear_regrow_unused)
		if left > 0:
			wear[cell] = left
		else:
			wear.erase(cell)
		var level := 0
		for limit: int in LEVELS:
			if left >= limit:
				level += 1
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
func clear_wear(rect: Rect2i) -> void:
	for z: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			wear.erase(_map.index(x, z))
			levels.erase(_map.index(x, z))
	wear_version += 1


func _update_cell(x: int, z: int) -> void:
	var p := Vector2i(x, z)
	var cell := _map.index(x, z)
	_grid.set_point_solid(p, is_blocked(cell))
	var cost := cell_time(cell)
	if _map.terrain[cell] == RegionMap.WATER:
		cost += WATER_COST
	else:
		var h := _map.heights[cell]
		var steepest := 0
		for d: Vector2i in NEIGHBOURS:
			if _map.in_bounds(x + d.x, z + d.y) and not _map.is_water(x + d.x, z + d.y):
				steepest = maxi(steepest, absi(_map.height(x + d.x, z + d.y) - h))
		cost += maxi(steepest - 1, 0) * 0.6 + (8.0 if steepest > 4 else 0.0)
		if _map.has_tree(cell) != new_trees.has(cell):
			cost += TREE_COST
	# at least 1 everywhere, or the search would not find the best way
	_grid.set_point_weight_scale(p, maxf(cost / LEVEL_TIME[-1], 1.0))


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
	_read(_grid.region)
	wear_version += 1
