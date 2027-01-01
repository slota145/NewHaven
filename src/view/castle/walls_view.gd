class_name WallsView
extends Node3D
## Draws castle walls and palisades (WallSystem) in chunks. The outline of a wall is cut into straight pieces (`Edge`), also
## across the corners of a wall at half a right angle; every piece has its courses of stone, its foot (a broad slope in
## water) and, above, battlements on corbels that lean out over the wall. Towards the inside of a closed castle there is only a kerb.
## From afar a simpler mesh is drawn.

const CHUNK := RoadsView.CHUNK
const STONE: Array[Color] = [Color("#aeaba3"), Color("#a9a69e"), Color("#b3b0a8"), Color("#a5a29a"), Color("#afaca6")]
const DARK := Color("#918e87")
const COPING := Color("#c3c1b9")
const CORBEL := Color("#918f89")
const MOSS := Color("#77804f")
const WEED := Color("#4f5f3d")
const PAVING: Array[Color] = [Color("#b0aea7"), Color("#a5a39c"), Color("#bab7ae")]
const JOINT := Color("#807e78")
const LOGS: Array[Color] = [Color("#7a5433"), Color("#6b492c"), Color("#86603c")]
const TIP := Color("#c69a63")
const BEAM := Color("#5a3a22")
## How far the battlements lean out, how thick and how high they are (m).
const OUT := 0.5
const THICK := 0.38
const BREAST := 0.55
const MERLON := 1.25
const COURSE := 0.5
## From here on the simple mesh (m).
const FAR := 85.0
## The foot in water: how much broader for every metre down.
const BATTER := 0.42
## Height above the water where it begins (m).
const SPLASH := 2.3

## One straight piece of the outline, seen from outside from a to b. `na` and `nb` are the normals of the pieces beside it.
class Edge:
	var cell := 0
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var out := Vector2.ZERO
	var na := Vector2.ZERO
	var nb := Vector2.ZERO
	## Top of this wall, and what stands before it.
	var top := 0.0
	var foot := 0.0
	var other := -1
	## Counts the metres along the wall.
	var at := 0

	## The corner at the start or end, moved outwards; the pieces of a bend meet there.
	func corner(end: bool, far: float) -> Vector2:
		var n := nb if end else na
		var p := b if end else a
		var sum := out + n
		var d := 1.0 + out.dot(n)
		return p + (sum / d * far if d > 0.3 else out * far)

	func point(t: float, far: float) -> Vector2:
		return corner(false, far).lerp(corner(true, far), t)


var _sim: Simulation
var _region: RegionView
var _nodes: Dictionary[Vector2i, Array] = {}
var towers := TowersView.new()


func setup(sim: Simulation, region: RegionView) -> void:
	_sim = sim
	_region = region
	sim.events.roads_changed.connect(rebuild)
	_all()
	add_child(towers)
	towers.setup(sim, region, self)


func _all() -> void:
	rebuild(PackedInt32Array(_sim.walls.cells.keys()))


var _version := -1


## A wall changes how others look (the ring closes), so all chunks with walls are drawn again.
func rebuild(changed: PackedInt32Array) -> void:
	if _version == _sim.walls.version:
		return
	_version = _sim.walls.version
	var size := _sim.region.size
	var chunks: Dictionary[Vector2i, bool] = {}
	for cell: int in changed:
		for d: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
			@warning_ignore("integer_division")
			chunks[(Vector2i(cell % size, cell / size) + d).clamp(Vector2i.ZERO, Vector2i.ONE * (size - 1)) / CHUNK] = true
	var rings := _rings()
	if rings != _last_rings:
		_last_rings = rings
		for cell: int in _sim.walls.cells:
			@warning_ignore("integer_division")
			chunks[Vector2i(cell % size, cell / size) / CHUNK] = true
	for chunk: Vector2i in chunks:
		_build_chunk(chunk)
	if towers._sim:
		towers.rebuild()


## Guns and engines came or were turned: the battlements before them.
func refresh_at(places: Array[Vector2]) -> void:
	var chunks: Dictionary[Vector2i, bool] = {}
	for p: Vector2 in places:
		for d: Vector2 in [Vector2(-5, -5), Vector2(5, -5), Vector2(-5, 5), Vector2(5, 5)]:
			chunks[Vector2i((p + d).clamp(Vector2.ZERO, Vector2.ONE * (_sim.region.size - 1))) / CHUNK] = true
	for chunk: Vector2i in chunks:
		_build_chunk(chunk)
	towers.rebuild()


var _last_rings := 0


## Changes when something else lies within closed walls.
func _rings() -> int:
	return _sim.walls.ring_mark()


func _build_chunk(chunk: Vector2i) -> void:
	for node: MeshInstance3D in _nodes.get(chunk, []):
		node.free()
	_nodes.erase(chunk)
	var near := MeshBuilder.new()
	var far := MeshBuilder.new()
	draw(near, far, Rect2i(chunk * CHUNK, Vector2i.ONE * CHUNK))
	if near.is_empty():
		return
	var nodes: Array = []
	for m: MeshBuilder in [near, far]:
		for i: int in m.colors.size():
			m.colors[i].a = 0.0
		var node := MeshInstance3D.new()
		node.mesh = m.build()
		node.material_override = _region.ground_material
		if m == near:
			node.visibility_range_end = FAR + CHUNK * 0.7
		else:
			node.visibility_range_begin = FAR + CHUNK * 0.7
		add_child(node)
		nodes.append(node)
	_nodes[chunk] = nodes


## Everything of the walls inside the rectangle of cells.
func draw(near: MeshBuilder, far: MeshBuilder, area: Rect2i) -> void:
	var map := _sim.region
	area = area.intersection(Rect2i(0, 0, map.size, map.size))
	var edges: Array[Edge] = []
	var starts: Dictionary[Vector2i, Array] = {}
	var ends: Dictionary[Vector2i, Array] = {}
	var around := area.grow(2).intersection(Rect2i(0, 0, map.size, map.size))
	for z: int in range(around.position.y, around.end.y):
		for x: int in range(around.position.x, around.end.x):
			var cell := map.index(x, z)
			var kind: int = _sim.walls.cells.get(cell, 0)
			if kind == WallSystem.Kind.PALISADE:
				if area.has_point(Vector2i(x, z)):
					_palisade(near, x, z, cell, true)
					_palisade(far, x, z, cell, false)
			elif kind == WallSystem.Kind.TOWER and not _joint(cell):
				continue
			elif kind:
				_find_edges(x, z, cell, edges, starts, ends)
				if area.has_point(Vector2i(x, z)):
					_deck(near, x, z, cell, true)
					_deck(far, x, z, cell, false)
					if _sim.walls.is_arch(cell) and kind != WallSystem.Kind.TOWER:
						_arch(near, x, z, cell, true)
						_arch(far, x, z, cell, false)
	for e: Edge in edges:
		@warning_ignore("integer_division")
		if not area.has_point(Vector2i(e.cell % map.size, e.cell / map.size)):
			continue
		e.na = _beside(e, ends, Vector2i(e.a))
		e.nb = _beside(e, starts, Vector2i(e.b))
		_wall(near, e, true)
		_wall(far, e, false)


static func _beside(e: Edge, lists: Dictionary[Vector2i, Array], at: Vector2i) -> Vector2:
	var list: Array = lists.get(at, [])
	if list.size() == 1 and absf((list[0] as Edge).top - e.top) < 0.85:
		return (list[0] as Edge).out
	return e.out


## The pieces of the outline at this cell. A wall at half a right angle has its teeth cut off.
func _find_edges(x: int, z: int, cell: int, edges: Array[Edge], starts: Dictionary[Vector2i, Array], ends: Dictionary[Vector2i, Array]) -> void:
	var cut := _cut(cell)
	if cut != Vector2i.ZERO:
		var e := Edge.new()
		# from the corner on one side to the one on the other, with the outside on the left
		var mid := Vector2(x + 0.5, z + 0.5)
		var side := Vector2(-cut.y, cut.x) * 0.5
		e.a = mid - side
		e.b = mid + side
		e.out = Vector2(cut).normalized()
		_fill_edge(e, x, z, cell, Vector2i(cut.x, 0), edges, starts, ends)
		return
	for d: Vector2i in PathGrid.NEIGHBOURS:
		if not _open(cell, d):
			continue
		var e := Edge.new()
		var mid := Vector2(x + 0.5, z + 0.5) + Vector2(d) * 0.5
		var side := Vector2(-d.y, d.x) * 0.5
		e.a = mid - side
		e.b = mid + side
		e.out = d
		_fill_edge(e, x, z, cell, d, edges, starts, ends)


func _fill_edge(e: Edge, x: int, z: int, cell: int, d: Vector2i, edges: Array[Edge], starts: Dictionary[Vector2i, Array], ends: Dictionary[Vector2i, Array]) -> void:
	if not _sim.walls.towers.list.is_empty() and _swallowed(e):
		return
	var map := _sim.region
	e.cell = cell
	e.top = _sim.walls.tops[cell] / 100.0
	e.other = _next(cell, d)
	e.at = x + z if d.x == 0 or e.out.x * e.out.y != 0.0 else z + x
	e.foot = map.height_m(x, z)
	if e.other >= 0:
		if _stone_at(e.other) and not (_sim.walls.cells[cell] == WallSystem.Kind.TOWER and _sim.walls.cells[e.other] == WallSystem.Kind.TOWER):
			e.foot = _sim.walls.tops[e.other] / 100.0
		else:
			@warning_ignore("integer_division")
			e.foot = minf(e.foot, _sim.roads.height_m(x + d.x, z + d.y) if _sim.roads.has_deck(e.other) and not _sim.moats.dug.has(e.other) else _sim.moats.was_m(e.other))  # a wall by a moat stands on earth, not on its bottom
	edges.append(e)
	if e.top - e.foot < 0.85 and _sim.walls.has(e.other):
		return  # a step within the walkway, no part of the outline
	for pair: Array in [[starts, e.a], [ends, e.b]]:
		var lists: Dictionary[Vector2i, Array] = pair[0]
		var key := Vector2i((pair[1] as Vector2).round())
		if not lists.has(key):
			lists[key] = []
		lists[key].append(e)


## The cell of a tower where a wall runs in: the wall goes on to the round side of the tower.
func _joint(cell: int) -> bool:
	for d: Vector2i in PathGrid.NEIGHBOURS:
		if _sim.walls.cells.get(_next(cell, d), 0) in [WallSystem.Kind.LOW, WallSystem.Kind.HIGH]:
			return true
	return false


## Nobody sees this piece: it is inside a tower.
func _swallowed(e: Edge) -> bool:
	var t := _sim.walls.towers.at((e.a + e.b) * 0.5)
	return t != null and t.depth(e.a) > -0.05 and t.depth(e.b) > -0.05


## Kind of stone wall on a cell, towers left out (0 = none).
func _stone_at(cell: int) -> int:
	var kind: int = _sim.walls.cells.get(cell, 0)
	return kind if kind in [WallSystem.Kind.LOW, WallSystem.Kind.HIGH, WallSystem.Kind.STAIRS] else 0


## There is a face of stone to be seen on that side.
func _open(cell: int, d: Vector2i) -> bool:
	var next := _next(cell, d)
	if _sim.walls.cells[cell] == WallSystem.Kind.TOWER:
		return _stone_at(next) == 0  # as far as the outline of the tower leaves it to be seen
	return next < 0 or _sim.walls.cells.get(next, 0) <= WallSystem.Kind.PALISADE or _sim.walls.tops[next] < _sim.walls.tops[cell] - 1


func _next(cell: int, d: Vector2i) -> int:
	return _sim.walls._next(cell, d)


## The corner of a cell that is cut off, because it is a tooth of a slanting wall (ZERO = none).
func _cut(cell: int) -> Vector2i:
	return _sim.walls.cut(cell)


# --- walls -------------------------------------------------------------------------------------------------

func _wall(m: MeshBuilder, e: Edge, fine: bool) -> void:
	var map := _sim.region
	var kind: int = _sim.walls.cells[e.cell]
	var level := _sim.walls.rise(e.cell) == Vector2i.ZERO
	var below := _stone_at(e.other)
	var on_wall := below > WallSystem.Kind.PALISADE
	var arch := _sim.walls.is_arch(e.cell) and kind != WallSystem.Kind.TOWER
	var inner := kind == WallSystem.Kind.STAIRS or on_wall or e.other >= 0 and _sim.walls.inside(e.other)
	var water := map.water_level_m()
	var foot := e.foot
	if arch:
		foot = map.height_m(e.cell % map.size, floori(float(e.cell) / map.size)) + _arch_height(e.cell)
	var high := e.top - e.foot
	if high <= 0.02:
		return
	# under the battlements the wall ends a little lower
	var under := e.top if inner else e.top - 0.12
	_courses(m, e, foot, under, 0.0, fine)
	if not arch and not on_wall:
		if map.is_water(floori(e.a.lerp(e.b, 0.5).x + e.out.x * 0.5), floori(e.a.lerp(e.b, 0.5).y + e.out.y * 0.5)) and e.foot < water - 0.2:
			_sea_foot(m, e, water, fine)
		elif kind != WallSystem.Kind.STAIRS:
			# a low plinth
			_band(m, e, 0.14, 0.0, e.foot - 0.1, e.foot + 0.55, DARK.lerp(MOSS, 0.25 + 0.4 * _hash(e.at, 3, 5)))
	if kind == WallSystem.Kind.STAIRS:
		return
	if inner:
		if not on_wall or high > 0.8:
			if not _stairs_beside(e):
				_band(m, e, 0.1, 0.28, e.top - 0.16, e.top + 0.24, COPING)
		return
	_battlements(m, e, level, fine)


## Nothing to fall over: somebody comes up the stairs there.
func _stairs_beside(e: Edge) -> bool:
	return e.other >= 0 and _sim.walls.cells.get(e.other, 0) == WallSystem.Kind.STAIRS and absi(_sim.walls.tops[e.other] - _sim.walls.tops[e.cell]) < 90


func _battlements(m: MeshBuilder, e: Edge, level: bool, fine: bool) -> void:
	var t := e.top
	var c := _stone(e.at, 91)
	if fine:
		for i: int in (2 if e.a.distance_to(e.b) < 1.2 else 3):
			var mid := (i + 0.5) / (2.0 if e.a.distance_to(e.b) < 1.2 else 3.0)
			_block(m, e, mid - 0.13, mid + 0.13, 0.2, 0.0, t - 0.92, t - 0.5, CORBEL)
			_block(m, e, mid - 0.13, mid + 0.13, 0.4, 0.0, t - 0.55, t - 0.1, CORBEL.lightened(0.06))
	# the breastwork
	_band(m, e, OUT, OUT - THICK, t - 0.14, t + BREAST, c, true)
	# the floor behind it, over the corbels
	_strip(m, e, 0.0, OUT - THICK + 0.02, t + 0.005, PAVING[0])
	var short := e.a.distance_to(e.b) < 1.2
	var solid_a := e.na != e.out and e.out.cross(e.na) > 0.1
	var solid_b := e.nb != e.out and e.out.cross(e.nb) < -0.1
	var parts: Array[Vector2] = []
	if not short:
		parts.append(Vector2(0.18, 0.82))
	elif e.at % 2 == 0:
		parts.append(Vector2(0.0, 1.0))
	if solid_a:
		parts.append(Vector2(0.0, 0.5))
	if solid_b:
		parts.append(Vector2(0.5, 1.0))
	if parts.size() > 1 and parts[0] == Vector2(0.0, 1.0):
		parts = [parts[0]]
	parts = parts.filter(func(part: Vector2) -> bool: return not _sim.engines.opens(e.point((part.x + part.y) * 0.5, OUT), e.out))
	for part: Vector2 in parts:
		var low := t + BREAST
		_block(m, e, part.x, part.y, OUT, OUT - THICK, low, t + MERLON, _stone(e.at, 92))
		if fine:
			_block(m, e, part.x - 0.02, part.y + 0.02, OUT + 0.04, OUT - THICK - 0.04, t + MERLON, t + MERLON + 0.09, COPING)
	if fine and level:
		for part: Vector2 in [Vector2(0.0, 1.0)]:
			if parts.is_empty():
				_block(m, e, part.x, part.y, OUT + 0.03, OUT - THICK - 0.03, t + BREAST, t + BREAST + 0.06, COPING)


## Rows of stones, every second one shifted by half; a few are darker, and moss grows near the ground.
func _courses(m: MeshBuilder, e: Edge, foot: float, top: float, far: float, fine: bool) -> void:
	if top <= foot + 0.01:
		return
	var n := Vector3(e.out.x, 0, e.out.y)
	var a := e.corner(false, far)
	var b := e.corner(true, far)
	if not fine:
		m.quad(Vector3(a.x, foot, a.y), Vector3(b.x, foot, b.y), Vector3(b.x, top, b.y), Vector3(a.x, top, a.y), n, STONE[0])
		return
	var row := floori(foot / COURSE)
	while row * COURSE < top - 0.001:
		var low := maxf(row * COURSE, foot)
		var high := minf((row + 1) * COURSE, top)
		var halves := 2 if posmod(row, 2) else 1
		for i: int in halves:
			var p := a.lerp(b, float(i) / halves)
			var q := a.lerp(b, float(i + 1) / halves)
			# both halves of a shifted stone have the same colour
			var along := p.lerp(q, 0.5) if halves == 1 else (p if i == 0 else q)
			var c := _stone(roundi(along.x * 2.0) * 131 + roundi(along.y * 2.0), row)
			if low - e.foot < 1.3:
				c = c.lerp(MOSS, 0.35 * _hash(roundi(along.x * 2.0), roundi(along.y * 2.0), row + 7))
			m.quad(Vector3(p.x, low, p.y), Vector3(q.x, low, q.y), Vector3(q.x, high, q.y), Vector3(p.x, high, p.y), n, c)
		row += 1


static func _stone(at: int, row: int) -> Color:
	var h := _hash(at, row, 1)
	return DARK if h > 0.93 else STONE[floori(h / 0.94 * 4.99)]


static func _hash(a: int, b: int, c: int) -> float:
	return RegionGenerator.hash01(400 + c, a, b)


## In water the wall stands on a broad slope down to the bed: wet and mossy at the waves, weeds below.
func _sea_foot(m: MeshBuilder, e: Edge, water: float, fine: bool) -> void:
	var y := water + SPLASH
	var rows := 0
	while y > e.foot - 0.3 and rows < 30:
		var low := y - (0.45 if y > water - 0.7 else 1.5)
		if not fine:
			low = e.foot - 0.3
		var c := _stone(e.at, rows + 40)
		if y < water + 0.75:
			c = DARK.darkened(0.12).lerp(MOSS, 0.45 + 0.4 * _hash(e.at, rows, 9))
		if y < water - 0.2:
			c = c.lerp(WEED, 0.6)
		_slope(m, e, _batter(water, y), _batter(water, low), low, y, c)
		y = low
		rows += 1
	# a step where the slope begins
	_strip(m, e, 0.0, _batter(water, water + SPLASH), water + SPLASH, COPING.darkened(0.1))


static func _batter(water: float, y: float) -> float:
	return minf(0.14 + (water + SPLASH - y) * BATTER, 3.0)


func _slope(m: MeshBuilder, e: Edge, near_top: float, near_low: float, low: float, high: float, c: Color) -> void:
	var p := e.corner(false, near_low)
	var q := e.corner(true, near_low)
	var r := e.corner(true, near_top)
	var s := e.corner(false, near_top)
	var n := Vector3(e.out.x, (near_low - near_top) / maxf(high - low, 0.01), e.out.y).normalized()
	m.quad(Vector3(p.x, low, p.y), Vector3(q.x, low, q.y), Vector3(r.x, high, r.y), Vector3(s.x, high, s.y), n, c)


## A level strip along the piece, between two distances from the wall.
func _strip(m: MeshBuilder, e: Edge, from: float, to: float, y: float, c: Color) -> void:
	var p := e.corner(false, from)
	var q := e.corner(true, from)
	var r := e.corner(true, to)
	var s := e.corner(false, to)
	m.quad(Vector3(p.x, y, p.y), Vector3(q.x, y, q.y), Vector3(r.x, y, r.y), Vector3(s.x, y, s.y), Vector3.UP, c)


## A bar along the whole piece, joined to the next ones round the bend. `far` outside, `deep` inside (negative = within the wall).
func _band(m: MeshBuilder, e: Edge, far: float, deep: float, low: float, high: float, c: Color, above := false) -> void:
	_bar(m, e, 0.0, 1.0, far, deep if above else -deep, low, high, c, e.na == e.out, e.nb == e.out)


func _block(m: MeshBuilder, e: Edge, t0: float, t1: float, far: float, deep: float, low: float, high: float, c: Color) -> void:
	_bar(m, e, t0, t1, far, deep, low, high, c, true, true)


func _bar(m: MeshBuilder, e: Edge, t0: float, t1: float, far: float, deep: float, low: float, high: float, c: Color, close_a: bool, close_b: bool) -> void:
	var p := e.point(t0, far)
	var q := e.point(t1, far)
	var r := e.point(t1, deep)
	var s := e.point(t0, deep)
	var side := Color(c.r * 0.9, c.g * 0.9, c.b * 0.9)
	var n := Vector3(e.out.x, 0, e.out.y)
	m.quad(Vector3(p.x, high, p.y), Vector3(q.x, high, q.y), Vector3(r.x, high, r.y), Vector3(s.x, high, s.y), Vector3.UP, c)
	m.quad(Vector3(p.x, low, p.y), Vector3(q.x, low, q.y), Vector3(r.x, low, r.y), Vector3(s.x, low, s.y), Vector3.DOWN, side)
	m.quad(Vector3(p.x, low, p.y), Vector3(q.x, low, q.y), Vector3(q.x, high, q.y), Vector3(p.x, high, p.y), n, side)
	m.quad(Vector3(s.x, low, s.y), Vector3(r.x, low, r.y), Vector3(r.x, high, r.y), Vector3(s.x, high, s.y), -n, side)
	var along := (e.b - e.a).normalized()
	if close_a:
		m.quad(Vector3(p.x, low, p.y), Vector3(s.x, low, s.y), Vector3(s.x, high, s.y), Vector3(p.x, high, p.y), Vector3(-along.x, 0, -along.y), side)
	if close_b:
		m.quad(Vector3(q.x, low, q.y), Vector3(r.x, low, r.y), Vector3(r.x, high, r.y), Vector3(q.x, high, q.y), Vector3(along.x, 0, along.y), side)


# --- on top ------------------------------------------------------------------------------------------------

func _deck(m: MeshBuilder, x: int, z: int, cell: int, fine: bool) -> void:
	var y: float = _sim.walls.tops[cell] / 100.0
	var way := _sim.walls.rise(cell)
	if way != Vector2i.ZERO and _cut(cell) == Vector2i.ZERO:
		var up: float = (_sim.walls.tops[_next(cell, way)]) / 100.0 - y
		var steps := 3 if fine else 1
		for i: int in steps:
			var c := COPING if i % 2 else COPING.darkened(0.07)
			HarbourView._edge_box(m, x, z, way, 0.0, 1.0, -float(steps - 1 - i) / steps, float(steps - i) / steps, y - 0.3, y + up * i / steps, c)
		return
	var cut := _cut(cell)
	if cut != Vector2i.ZERO:
		# the half of the cell that is left
		var mid := Vector2(x + 0.5, z + 0.5)
		var side := Vector2(-cut.y, cut.x) * 0.5
		var back := mid - Vector2(cut) * 0.5
		m.quad(Vector3(mid.x - side.x, y, mid.y - side.y), Vector3(mid.x + side.x, y, mid.y + side.y), Vector3(back.x, y, back.y), Vector3(back.x, y, back.y), Vector3.UP, PAVING[0])
		return
	if not fine:
		m.top(x, y, z, 1.0, PAVING[0])
		return
	m.top(x, y - 0.015, z, 1.0, JOINT)
	for j: int in 2:
		var at := 0.3 + 0.4 * _hash(x, z * 2 + j, 11)
		for i: int in 2:
			var from := Vector2(0.02 if i == 0 else at + 0.02, j * 0.5 + 0.02)
			var to := Vector2(at - 0.02 if i == 0 else 0.98, j * 0.5 + 0.48)
			m.level(Vector2(x, z) + from, Vector2(x, z) + to, y, PAVING[floori(_hash(x * 2 + i, z * 2 + j, 12) * 2.99)])


func _arch_height(cell: int) -> float:
	return GatesView.POSTERN if _sim.walls.towers.narrow.has(cell) else WallSystem.ARCH_HEIGHT / 100.0


## The cell is part of a way through: a vault above, and walls where the stone stands beside it.
func _arch(m: MeshBuilder, x: int, z: int, cell: int, fine: bool) -> void:
	var ground := _sim.region.height_m(x, z)
	var top := ground + _arch_height(cell)
	m.quad(Vector3(x, top, z), Vector3(x + 1, top, z), Vector3(x + 1, top, z + 1), Vector3(x, top, z + 1), Vector3.DOWN, DARK)
	for d: Vector2i in PathGrid.NEIGHBOURS:
		var next := _next(cell, d)
		if next < 0 or not _sim.walls.has(next):
			if fine and next >= 0:
				# light stones round the opening
				HarbourView._edge_box(m, x, z, d, 0.0, 1.0, 0.07, 0.3, top - 0.28, top + 0.16, COPING)
			continue
		if _sim.walls.is_arch(next):
			continue
		var small := _sim.walls.towers.narrow.has(cell)
		var low := ground - 0.3
		var y := low
		var row := 0
		while y < top:
			var high := minf(y + (COURSE if fine else 9.0), top)
			# facing the way through
			var c := _stone(x * 7 + z, row + 60)
			var fx := x + (1.0 if d.x > 0 else 0.0)
			var fz := z + (1.0 if d.y > 0 else 0.0)
			if d.x:
				m.quad(Vector3(fx, y, z), Vector3(fx, y, z + 1), Vector3(fx, high, z + 1), Vector3(fx, high, z), Vector3(-d.x, 0, 0), c)
			else:
				m.quad(Vector3(x, y, fz), Vector3(x + 1, y, fz), Vector3(x + 1, high, fz), Vector3(x, high, fz), Vector3(0, 0, -d.y), c)
			y = high
			row += 1
		if small:
			HarbourView._edge_box(m, x, z, d, 0.0, 1.0, 0.0, 0.14, top - 0.3, top, COPING.darkened(0.08))
			continue
		# the shoulders of the vault
		HarbourView._edge_box(m, x, z, d, 0.0, 1.0, 0.0, 0.18, top - 0.85, top, COPING.darkened(0.08))
		if fine:
			HarbourView._edge_box(m, x, z, d, 0.0, 1.0, 0.0, 0.42, top - 0.5, top, COPING.darkened(0.08))
			HarbourView._edge_box(m, x, z, d, 0.0, 1.0, 0.0, 0.72, top - 0.22, top, COPING.darkened(0.08))


# --- wood --------------------------------------------------------------------------------------------------

## Pointed logs in a row towards the palisades and walls beside, and two rails; where a road goes through, a beam between posts.
func _palisade(m: MeshBuilder, x: int, z: int, cell: int, fine: bool) -> void:
	var map := _sim.region
	var ground := map.height_m(x, z)
	var top: float = _sim.walls.tops[cell] / 100.0
	var mid := Vector2(x + 0.5, z + 0.5)
	var ways: Array[Vector2i] = []
	for d: Vector2i in PathGrid.NEIGHBOURS:
		if _sim.walls.has(_next(cell, d)):
			ways.append(d)
	if _sim.walls.is_arch(cell):
		for d: Vector2i in ways:
			if not _sim.walls.is_arch(_next(cell, d)):
				var post := mid + Vector2(d) * 0.36
				m.box(Vector3(post.x - 0.17, ground - 0.3, post.y - 0.17), Vector3(post.x + 0.17, ground + 3.7, post.y + 0.17), LOGS[1])
				m.box(Vector3(post.x - 0.22, ground + 3.7, post.y - 0.22), Vector3(post.x + 0.22, ground + 3.82, post.y + 0.22), BEAM)
			var end := mid + Vector2(d) * 0.5
			var side := Vector2(absi(d.y), absi(d.x)) * 0.14
			var lo := mid.min(end) - side
			var hi := mid.max(end) + side
			m.box(Vector3(lo.x, ground + 3.2, lo.y), Vector3(hi.x, ground + 3.5, hi.y), BEAM, true)
		return
	var spots: Array[Vector2] = [Vector2.ZERO]
	for d: Vector2i in ways:
		spots.append(Vector2(d) / 3.0)
	for i: int in spots.size():
		var p := mid + spots[i]
		var seed_at := roundi(p.x * 3.0)
		var tall := top + 0.22 * (_hash(seed_at, roundi(p.y * 3.0), 21) - 0.5)
		var c := LOGS[floori(_hash(seed_at, roundi(p.y * 3.0), 22) * 2.99)]
		var r := 0.165
		m.box(Vector3(p.x - r, ground - 0.3, p.y - r), Vector3(p.x + r, tall - 0.4, p.y + r), c)
		_tip(m, p, r, tall - 0.4, tall)
	if fine:
		for d: Vector2i in ways:
			var side := Vector2(d.y, d.x) * 0.22
			for s: float in [-1.0, 1.0]:
				var from := mid + side * s
				var to := from + Vector2(d) * 0.5
				var thick := Vector2(absi(d.y), absi(d.x)) * 0.05
				var lo := from.min(to) - thick
				var hi := from.max(to) + thick
				for y: float in [0.7, 2.0]:
					m.box(Vector3(lo.x, ground + y, lo.y), Vector3(hi.x, ground + y + 0.14, hi.y), BEAM, true)


static func _tip(m: MeshBuilder, p: Vector2, r: float, low: float, high: float) -> void:
	var tip := Vector3(p.x, high, p.y)
	var corners: Array[Vector3] = [Vector3(p.x - r, low, p.y - r), Vector3(p.x + r, low, p.y - r), Vector3(p.x + r, low, p.y + r), Vector3(p.x - r, low, p.y + r)]
	for i: int in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var out := (a + b) * 0.5 - Vector3(p.x, low, p.y)
		m.quad(a, b, tip, tip, Vector3(out.x, r * 0.6, out.z).normalized(), TIP if i % 2 else TIP.darkened(0.08))
