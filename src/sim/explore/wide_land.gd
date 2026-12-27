class_name WideLand
extends RefCounted
## The country far around the region: the coast with its neighbouring sites, exactly as a settlement there would find it
## (CoastShape), and what is worth finding in it. Places are in metres of the region (x east, y south). It keeps the state of
## the last place asked about, so every thread needs one of its own.

## Squares in which the mist lifts (m).
const CELL := 32
const COLS := 188
const ROWS := 168
## Where the land of one site passes into that of the next (m to each side).
const SEAM := 120.0
## Of the squares looked at for a way at most so many; land and water a way keeps clear of (m from the shore).
const MOST := 4000
const OFF_SHORE := 22.0
const ON_SHORE := 5.0

const HILL := 24.0


## Something to be found there.
class Sight:
	var id := ""
	## bay, island, lake, mountain, site; ruin, stones, oak, spring, waterfall, wreck, whirlpool.
	var kind: StringName
	var at: Vector2
	## How far it reaches (m).
	var radius := 20.0
	## A site: its number on the coast.
	var site := 0


## All the land there is to see.
var rect: Rect2
## Metres to the sea, metres to fresh water, height, wood: of the place looked at last.
var inland := 0.0
var fresh := 0.0
var height := 0.0
var wood := 0.0

var _seed: int
var _size: int
var _version: int
var _home: int
## Everything is counted from the first settlement, so all settlements of a game find the same things and lift the same squares.
var _first: int
var _origin: Vector2
var _shapes: Dictionary[int, CoastShape] = {}
var _sights: Array[Sight] = []


func _init(world_seed: int, size: int, version: int, site: int, first := GameSetup.NOWHERE) -> void:
	_seed = world_seed
	_size = size
	_version = version
	_home = site
	_first = site if first == GameSetup.NOWHERE else first
	_origin = Vector2(roundf(size * 0.5), roundf(size * CoastShape.COAST_AT))
	var corner := _origin + Vector2(COLS * -0.5, -88.0) * CELL
	var grid := corner + site_at(_first) - _origin
	rect = Rect2(grid + ((corner - grid) / CELL).round() * CELL, Vector2(COLS, ROWS) * CELL)


## Regions from before the coast had sites have nothing around them.
static func around(map: RegionMap) -> bool:
	return map.version >= 4


func shape(site: int) -> CoastShape:
	if not _shapes.has(site):
		_shapes[site] = CoastShape.new(_seed, _size, _version, site)
	return _shapes[site]


## Where a site lies, seen from the region.
func site_at(site: int) -> Vector2:
	return _origin + Vector2((site - _home) * CoastSites.SITE_STEP, CoastSites.level(_seed, site) - CoastSites.level(_seed, _home))


func look(at: Vector2) -> void:
	var along := (at.x - _origin.x) / CoastSites.SITE_STEP
	var near := roundi(along)
	_read(_home + near, at)
	var over := (absf(along - near) - 0.5) * CoastSites.SITE_STEP + SEAM
	if over > 0.0:
		var one := [inland, fresh, height, wood]
		_read(_home + near + (1 if along > near else -1), at)
		var k := 0.5 * over / SEAM
		inland = lerpf(one[0], inland, k)
		fresh = lerpf(one[1], fresh, k)
		height = lerpf(one[2], height, k)
		wood = lerpf(one[3], wood, k)


func _read(site: int, at: Vector2) -> void:
	var s := shape(site)
	var from := site_at(site)
	height = s.height_m(roundi(at.x - from.x + _origin.x), roundi(at.y - from.y + _origin.y))
	inland = s.inland
	fresh = s.fresh
	wood = s.wood


func cell_of(at: Vector2) -> Vector2i:
	return Vector2i(((at - rect.position) / CELL).floor())


func middle_of(cell: Vector2i) -> Vector2:
	return rect.position + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


static func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < COLS and cell.y < ROWS


# --- ways -----------------------------------------------------------------------------------------------------

## The way of a ship or of people on foot from one place to another, or to the nearest one they can reach. Ends included.
func way(from: Vector2, to: Vector2, by_sea: bool) -> PackedVector2Array:
	var start := cell_of(from).clamp(Vector2i.ZERO, Vector2i(COLS - 1, ROWS - 1))
	var goal := cell_of(to).clamp(Vector2i.ZERO, Vector2i(COLS - 1, ROWS - 1))
	var came: Dictionary[Vector2i, Vector2i] = {}
	var cost: Dictionary[Vector2i, float] = {start: 0.0}
	var toll: Dictionary[Vector2i, float] = {}
	var done: Dictionary[Vector2i, bool] = {}
	var open: Array[Array] = [[0.0, start]]
	var best := start
	var best_left := Vector2(start).distance_to(goal)
	while not open.is_empty() and done.size() < MOST:
		var cell: Vector2i = _pop(open)
		if done.has(cell):
			continue
		done[cell] = true
		var left := Vector2(cell).distance_to(goal)
		if left < best_left:
			best_left = left
			best = cell
		if cell == goal:
			break
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var next := cell + Vector2i(dx, dy)
				if next == cell or done.has(next) or not inside(next):
					continue
				if not toll.has(next):
					toll[next] = _toll(next, by_sea)
				if toll[next] <= 0.0:
					continue
				var c := cost[cell] + (1.0 if dx == 0 or dy == 0 else 1.414) * toll[next]
				if c < cost.get(next, INF):
					cost[next] = c
					came[next] = cell
					_push(open, [c + Vector2(next).distance_to(goal) * 1.15, next])
	var cells: Array[Vector2i] = [best]
	while came.has(cells[-1]):
		cells.append(came[cells[-1]])
	cells.reverse()
	var out := PackedVector2Array([from])
	for i: int in range(1, cells.size()):
		out.append(middle_of(cells[i]))
	if best == goal and out.size() > 1 and _toll_at(to, by_sea) > 0.0:
		out[-1] = to
	return _softened(out)


func _toll(cell: Vector2i, by_sea: bool) -> float:
	return _toll_at(middle_of(cell), by_sea)


## How much harder than a meadow (or open water) it is to cross; 0 = nobody can.
func _toll_at(at: Vector2, by_sea: bool) -> float:
	look(at)
	if by_sea:
		# along the coast, where there is something to see
		return 0.0 if inland > -OFF_SHORE else 1.3 if inland > -50.0 else 1.0 if inland > -170.0 else 1.8
	if inland < ON_SHORE:
		return 0.0
	return 3.0 if fresh <= 0.0 else 1.7 if height > HILL else 1.0


static func _softened(path: PackedVector2Array) -> PackedVector2Array:
	for turn: int in 2:
		var out := path.duplicate()
		for i: int in range(1, path.size() - 1):
			out[i] = (path[i - 1] + path[i] * 2.0 + path[i + 1]) * 0.25
		path = out
	return path


static func _push(heap: Array[Array], item: Array) -> void:
	heap.append(item)
	var i := heap.size() - 1
	while i > 0:
		@warning_ignore("integer_division")
		var up := (i - 1) / 2
		if heap[up][0] <= heap[i][0]:
			break
		var kept := heap[up]
		heap[up] = heap[i]
		heap[i] = kept
		i = up


static func _pop(heap: Array[Array]) -> Vector2i:
	var top: Vector2i = heap[0][1]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return top
	heap[0] = last
	var i := 0
	while true:
		var low := i
		for down: int in [i * 2 + 1, i * 2 + 2]:
			if down < heap.size() and heap[down][0] < heap[low][0]:
				low = down
		if low == i:
			return top
		var kept := heap[low]
		heap[low] = heap[i]
		heap[i] = kept
		i = low
	return top


# --- sights ---------------------------------------------------------------------------------------------------

## Everything worth finding, the same for everybody on this coast; what is seen from the region is left out.
func sights() -> Array[Sight]:
	if _sights.is_empty():
		if _home == _first:
			for site: int in range(_home - 1, _home + 2):
				_find(site)
			return _sights
		# as those see it who come there first: from the first settlement, or from the site on its side
		for site: int in range(_home - 1, _home + 2):
			var from := _first if absi(site - _first) <= 1 else site - signi(site - _first)
			var eyes := WideLand.new(_seed, _size, _version, from)
			var away := site_at(from) - _origin
			for s: Sight in eyes.sights():
				s.at += away
				if s.id.begins_with("%d:" % site) and rect.has_point(s.at) and near_home(s.at) >= 40.0:
					_sights.append(s)
	return _sights


func _find(site: int) -> void:
	var s := shape(site)
	var from := site_at(site)
	if site != _home:
		var spot := _add(site, &"site", s.camp() - s.origin() + from, 0, 40.0)
		if spot:
			spot.site = site
	var k := 0
	for bay: CoastShape.Spot in _biggest(s.bays.slice(1), 30.0, 3):
		_add(site, &"bay", bay.at + from, k, bay.radius)
		k += 1
	for island: CoastShape.Spot in _biggest(s.islands, 15.0, 3):
		_add(site, &"island", island.at + from, k, island.radius)
		k += 1
	for lake: CoastShape.Spot in _biggest(s.lakes, 14.0, 2):
		_add(site, &"lake", lake.at + from, k, lake.radius)
		k += 1
	_find_mountains(site, from)
	var kinds: Array[StringName] = [&"ruin", &"stones", &"oak", &"spring"]
	var first := floori(_roll(site, 1) * kinds.size())
	for i: int in 3:
		_place(site, kinds[(first + i) % kinds.size()], from, i)
	if s.river:
		_place(site, &"waterfall", from, 3)
	_place(site, &"wreck", from, 4)
	if _roll(site, 2) < 0.5:
		_place(site, &"whirlpool", from, 5)


func _biggest(spots: Array[CoastShape.Spot], least: float, most: int) -> Array[CoastShape.Spot]:
	var out := spots.filter(func(a: CoastShape.Spot) -> bool: return a.radius >= least and absf(a.at.x) < 960.0)
	out.sort_custom(func(a: CoastShape.Spot, b: CoastShape.Spot) -> bool: return a.radius > b.radius)
	return out.slice(0, most)


func _find_mountains(site: int, from: Vector2) -> void:
	var tops: Array[Array] = []
	for row: int in 12:
		for col: int in 25:
			var at := from + Vector2((col - 12) * 75.0, -320.0 - row * 85.0)
			look(at)
			if inland > 60.0 and height > HILL:
				tops.append([height, at])
	tops.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var kept: Array[Vector2] = []
	for top: Array in tops:
		var at: Vector2 = top[1]
		if kept.size() < 2 and kept.all(func(other: Vector2) -> bool: return other.distance_to(at) > 600.0):
			if _add(site, &"mountain", at, kept.size(), 60.0):
				kept.append(at)


## A curiosity at the first good place of forty.
func _place(site: int, kind: StringName, from: Vector2, k: int) -> void:
	for i: int in 40:
		var n := 100 + k * 100 + i * 2
		var at := from + Vector2((_roll(site, n) - 0.5) * 1840.0, 0.0)
		var deep := _roll(site, n + 1)
		if kind == &"waterfall":
			var v := -lerpf(320.0, 900.0, deep)
			at = from + Vector2(shape(site).river_at(v), v)
		else:
			var coast := shape(site).line_at(at.x - from.x)
			at.y = from.y + coast + (lerpf(45.0, 120.0, deep) if kind == &"wreck" else lerpf(220.0, 420.0, deep) if kind == &"whirlpool" else -lerpf(60.0, 750.0, deep))
		look(at)
		var good := false
		match kind:
			&"wreck":
				good = inland < -14.0 and inland > -70.0
			&"whirlpool":
				good = inland < -120.0
			&"waterfall":
				good = inland > 40.0 and height > 4.0 or i > 20
			&"spring":
				good = inland > 40.0 and fresh > 14.0 and height > 7.0
			_:
				good = inland > 30.0 and fresh > 12.0 and height < HILL
		if good and _sights.all(func(other: Sight) -> bool: return other.at.distance_to(at) > 110.0) and _add(site, kind, at, k, 20.0):
			return


func _add(site: int, kind: StringName, at: Vector2, k: int, radius: float) -> Sight:
	if not rect.grow(-CELL * 2.0).has_point(at) or near_home(at) < 40.0:
		return null
	var sight := Sight.new()
	sight.id = "%d:%s:%d" % [site, kind, k]
	sight.kind = kind
	sight.at = at.round()
	sight.radius = radius
	_sights.append(sight)
	return sight


## Metres beyond what everybody knows from the beginning.
func near_home(at: Vector2) -> float:
	var q := (at - Vector2.ONE * _size * 0.5).abs() - Vector2.ONE * (_size * 0.5 + Explorers.HOME_REACH)
	return maxf(q.x, q.y)


func _roll(site: int, n: int) -> float:
	return RegionGenerator.hash01(_seed + 5011, site * 131 + 7, n)
