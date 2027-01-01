class_name SeaChart
extends RefCounted
## Where a ship can sail (one chart for small ships, one for big ones): points of the sea with room around them, joined with the open sea, and the ways between.
## Worked out from the ground, the decks and the buildings, so it is not saved (FleetSystem.chart()).

const STEP := 3.0
## Water kept free around the middle of the ship (m), and how far out into the open sea the chart goes.
const ROOM := 3.0
const OPEN_SEA := 60
## Ships keep so far from others that lie at anchor (m).
const APART := 9.0
## The same for ships from the big yard, and the water they need (m).
const BIG_ROOM := 5.0
const BIG_APART := 14.0
const BIG_DEPTH := 3.0

var _grid := AStarGrid2D.new()
var _room := ROOM
var _apart := APART
var _depth := ShoreFace.DEPTH


func _init(sim: Simulation, big := false) -> void:
	if big:
		_room = BIG_ROOM
		_apart = BIG_APART
		_depth = BIG_DEPTH
	var size := sim.region.size
	_grid.region = Rect2i(1, 1, floori(size / STEP) - 2, floori((size + OPEN_SEA) / STEP))
	_grid.cell_size = Vector2.ONE * STEP
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	_grid.fill_solid_region(_grid.region)
	_flood(sim, taken_water(sim))


## The cells of water where something was built; as long as they are the same, so is the chart.
static func taken_water(sim: Simulation) -> Dictionary[int, bool]:
	var map := sim.region
	var out: Dictionary[int, bool] = {}
	for cells: Array in [sim.roads.kinds.keys(), sim.walls.cells.keys()]:
		for cell: int in cells:
			if map.terrain[cell] == RegionMap.WATER:
				out[cell] = true
	for id: int in sim.buildings.buildings:
		for cell: int in sim.buildings.cells_of(sim.buildings.buildings[id]):
			if map.terrain[cell] == RegionMap.WATER and sim.buildings.occupancy[cell] != 0:
				out[cell] = true
	return out


## From the open sea inwards: a lake is no place for a shipyard.
func _flood(sim: Simulation, taken: Dictionary[int, bool]) -> void:
	var map := sim.region
	var size := map.size
	var heights := map.heights
	var terrain := map.terrain
	var deepest_bed := floori(map.water_level - _depth / RegionMap.HEIGHT_STEP + 0.001)
	var from := _grid.region.position
	var wide := _grid.region.size.x
	var many := wide * _grid.region.size.y
	# 1 = looked at already
	var seen := PackedByteArray()
	seen.resize(many)
	var start := Vector2i(floori(size / STEP * 0.5), _grid.region.end.y - 1) - from
	var queue := PackedInt32Array([start.y * wide + start.x])
	seen[queue[0]] = 1
	# how far the places looked at around a point are, along either axis (the middle first: it is the likeliest to be dry)
	var off := PackedFloat64Array([0.0, -_room, -_room * 0.5, _room * 0.5, _room])
	while not queue.is_empty():
		var last := queue.size() - 1
		var i := queue[last]
		queue.resize(last)
		var x := i % wide
		@warning_ignore("integer_division")
		var z := i / wide
		_grid.set_point_solid(Vector2i(x, z) + from, false)
		for k: int in 4:
			var j := i
			if k == 0:
				if x == wide - 1:
					continue
				j += 1
			elif k == 1:
				if x == 0:
					continue
				j -= 1
			elif k == 2:
				j += wide
			else:
				j -= wide
			if j < 0 or j >= many or seen[j]:
				continue
			seen[j] = 1
			var at_x := (j % wide + from.x) * STEP
			@warning_ignore("integer_division")
			var at_z := (j / wide + from.y) * STEP
			var free := true
			if at_z - _room < size:
				for dz: float in off:
					var cz := floori(at_z + dz)
					if cz >= size:
						continue
					for dx: float in off:
						var cx := floori(at_x + dx)
						if cx < 0 or cz < 0 or cx >= size:
							free = false
							break
						var cell := cz * size + cx
						if terrain[cell] != RegionMap.WATER or heights[cell] > deepest_bed or taken.has(cell):
							free = false
							break
					if not free:
						break
			if free:
				queue.append(j)


## Deep enough, with nothing built there.
static func free_water(sim: Simulation, p: Vector2i, depth := ShoreFace.DEPTH) -> bool:
	if p.y >= sim.region.size:
		return true
	if ShoreFace.depth_m(sim, p) < depth:
		return false
	var cell := sim.region.index(p.x, p.y)
	return not sim.roads.has(cell) and sim.buildings.occupancy[cell] == 0


## The free point nearest to a place, a few metres away at most ((-1, -1) = none).
func point_near(at: Vector2, reach := 3) -> Vector2i:
	var middle := Vector2i((at / STEP).round())
	var best := Vector2i(-1, -1)
	var best_d := INF
	for dz: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var p := middle + Vector2i(dx, dz)
			var d := (Vector2(p) * STEP).distance_to(at)
			if d < best_d and is_free(p):
				best = p
				best_d = d
	return best


func is_free(p: Vector2i) -> bool:
	return _grid.region.has_point(p) and not _grid.is_point_solid(p)


## The way over free water with its corners cut; both ends are exactly the given places. Empty when there is none.
## avoid: middles of ships lying in the water.
func way(from: Vector2, to: Vector2, avoid: Array[Vector2] = []) -> PackedVector2Array:
	var closed: Array[Vector2i] = []
	for other: Vector2 in avoid:
		var middle := Vector2i((other / STEP).round())
		for dz: int in range(-5, 6):
			for dx: int in range(-5, 6):
				var p := middle + Vector2i(dx, dz)
				if is_free(p) and (Vector2(p) * STEP).distance_to(other) < _apart:
					_grid.set_point_solid(p)
					closed.append(p)
	var out := _way(from, to)
	for p: Vector2i in closed:
		_grid.set_point_solid(p, false)
	return out


func _way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := point_near(from)
	var b := point_near(to)
	if a.x < 0 or b.x < 0:
		return PackedVector2Array()
	var path := _grid.get_point_path(a, b)
	if path.is_empty():
		return path
	path.insert(0, from)
	path.append(to)
	# straight wherever nothing is in between
	var out := PackedVector2Array([path[0]])
	var i := 0
	while i < path.size() - 1:
		var j := path.size() - 1
		while j > i + 1 and not _straight(path[i], path[j]):
			j -= 1
		if path[j].distance_to(out[out.size() - 1]) > 0.5:
			out.append(path[j])
		i = j
	return out


func _straight(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / STEP * 2.0)
	for k: int in range(1, n):
		if not is_free(Vector2i((a.lerp(b, k / float(n)) / STEP).round())):
			return false
	return true


## A way with rounded corners.
static func rounded(way_: PackedVector2Array) -> PackedVector2Array:
	var p := way_
	for again: int in 3:
		var q := PackedVector2Array([p[0]])
		for i: int in p.size() - 1:
			if i > 0:
				q.append(p[i].lerp(p[i + 1], 0.25))
			if i < p.size() - 2:
				q.append(p[i].lerp(p[i + 1], 0.75))
		q.append(p[p.size() - 1])
		p = q
	return p
