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
	# from the open sea inwards: a lake is no place for a shipyard
	var start := Vector2i(floori(size / STEP * 0.5), _grid.region.end.y - 1)
	var seen: Dictionary[Vector2i, bool] = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var p: Vector2i = queue.pop_back()
		_grid.set_point_solid(p, false)
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var q := p + d
			if _grid.region.has_point(q) and not seen.has(q):
				seen[q] = true
				if _clear(sim, Vector2(q) * STEP):
					queue.append(q)


func _clear(sim: Simulation, at: Vector2) -> bool:
	if at.y - _room >= sim.region.size:
		return true
	if not free_water(sim, Vector2i(at.floor()), _depth):
		return false
	for dz: int in range(-2, 3):
		for dx: int in range(-2, 3):
			if not free_water(sim, Vector2i((at + Vector2(dx, dz) * _room * 0.5).floor()), _depth):
				return false
	return true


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
