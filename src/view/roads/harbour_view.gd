class_name HarbourView
extends Node3D
## Draws piers and quays (RoadSystem) in the same chunks as RoadsView: wooden decks on posts, and stone quays
## with arches in their walls. Everything stands on the sea bed and is seen through the water. Edges over
## shallow water have a railing; where a ship can lie there are bollards instead.

const CHUNK := RoadsView.CHUNK
const PAVING: Array[Color] = [Color("#a39c90"), Color("#968f84"), Color("#aea698"), Color("#9d978c")]
const WALL: Array[Color] = [Color("#8f887d"), Color("#857e74"), Color("#99917f"), Color("#8a8479")]
const JOINT := Color("#6f695f")
const COPING := Color("#c4bcab")
const ARCH := Color("#b5ad9c")
const DARK := Color("#4c4741")
const IRON := Color("#3d3c3e")
const BEAM := Color("#5a3a22")
const POST := Color("#6d4a2d")
const ROPE := Color("#cdb07a")
const MOSS := Color("#5d6b3c")
## A ship needs this much water at the edge (m).
const SHIP_DEPTH := 3.0
## An arch in the wall every so many metres.
const BAY := 4
const NEIGHBOURS := PathGrid.NEIGHBOURS

var _sim: Simulation
var _region: RegionView
var _nodes: Dictionary[Vector2i, MeshInstance3D] = {}
## Height of the corners of each cell (-x -z, +x -z, -x +z, +x +z), in metres.
var _tops: Dictionary[int, Vector4] = {}


func setup(sim: Simulation, region: RegionView) -> void:
	_sim = sim
	_region = region


func build_chunk(chunk: Vector2i) -> void:
	if _nodes.has(chunk):
		_nodes[chunk].free()
		_nodes.erase(chunk)
	var map := _sim.region
	var m := MeshBuilder.new()
	for z: int in range(chunk.y * CHUNK, mini((chunk.y + 1) * CHUNK, map.size)):
		for x: int in range(chunk.x * CHUNK, mini((chunk.x + 1) * CHUNK, map.size)):
			var cell := map.index(x, z)
			_tops.erase(cell)
			var kind: int = _sim.roads.kinds.get(cell, 0)
			if not RoadSystem.is_harbour(kind):
				continue
			var h := Vector4(_corner(x, z, 0, 0), _corner(x, z, 1, 0), _corner(x, z, 0, 1), _corner(x, z, 1, 1))
			_tops[cell] = h
			if RoadSystem.is_quay(kind):
				_quay(m, x, z, cell, h)
			else:
				_pier(m, x, z, cell, h)
	if m.is_empty():
		return
	for i: int in m.colors.size():
		m.colors[i].a = 0.0
	var node := MeshInstance3D.new()
	node.mesh = m.build()
	node.material_override = _region.ground_material
	add_child(node)
	_nodes[chunk] = node


## Height one walks at on a pier or a quay (m).
func surface(at: Vector2) -> float:
	var x := floori(at.x)
	var z := floori(at.y)
	var cell := _sim.region.index(x, z)
	if not _tops.has(cell) or _sim.roads.is_stairs(cell):
		return _sim.roads.height_m(x, z)
	return RoadsView._at(_tops[cell], at.x - x, at.y - z)


## A corner of the deck: ramps run smoothly from cell to cell and down to the ground they meet.
func _corner(x: int, z: int, dx: int, dz: int) -> float:
	var map := _sim.region
	var own := _sim.roads.height_m(x, z)
	if _sim.roads.is_stairs(map.index(x, z)):
		return own
	var sum := 0.0
	var n := 0
	var ground := -INF
	for cz: int in range(z + dz - 1, z + dz + 1):
		for cx: int in range(x + dx - 1, x + dx + 1):
			if not map.in_bounds(cx, cz):
				continue
			var cell := map.index(cx, cz)
			var h := _sim.roads.height_m(cx, cz)
			if RoadSystem.is_harbour(_sim.roads.kinds.get(cell, 0)):
				if absf(h - own) < 0.45 and not _sim.roads.is_stairs(cell):
					sum += h
					n += 1
			elif not map.is_water(cx, cz) and absf(h - own) < 0.35:
				ground = maxf(ground, h)
	return ground + 0.02 if ground > -INF else sum / maxi(n, 1)


## What the wall on side d stands before: the height to draw it down to, or INF when there is no wall.
func _wall_foot(x: int, z: int, d: Vector2i, top: float) -> float:
	var map := _sim.region
	var nx := x + d.x
	var nz := z + d.y
	if not map.in_bounds(nx, nz):
		return map.height_m(x, z)
	var next := map.index(nx, nz)
	var kind: int = _sim.roads.kinds.get(next, 0)
	if RoadSystem.is_quay(kind) or (kind > 0 and not RoadSystem.is_harbour(kind) and not _sim.roads.has_deck(next)):
		var h := _sim.roads.height_m(nx, nz)
		return h if h < top - 0.01 else INF
	var ground := map.height_m(nx, nz)
	return minf(ground, map.height_m(x, z)) if ground < top - 0.01 else INF


## Water deep enough for a ship lies at that side.
func _ship_side(x: int, z: int, d: Vector2i) -> bool:
	var map := _sim.region
	var p := Vector2i(x, z) + d
	return map.in_bounds(p.x, p.y) and _sim.paths.is_water(map.index(p.x, p.y)) \
		and map.water_level_m() - map.height_m(p.x, p.y) >= SHIP_DEPTH


## Nothing to step onto at that side: water below, or ground much lower.
func _open_side(x: int, z: int, d: Vector2i, top: float) -> bool:
	var map := _sim.region
	var p := Vector2i(x, z) + d
	if not map.in_bounds(p.x, p.y):
		return true
	return _sim.paths.is_water(map.index(p.x, p.y)) or _sim.roads.height_m(p.x, p.y) < top - 0.7


## A box given along an edge: from a to b along it (0..1 of the cell), from `out` to `deep` inwards of the edge.
static func _edge_box(m: MeshBuilder, x: int, z: int, d: Vector2i, a: float, b: float, out: float, deep: float,
		low: float, high: float, color: Color) -> void:
	var lo := Vector3(x, low, z)
	var hi := Vector3(x, high, z)
	if d.x != 0:
		var edge := 1.0 if d.x > 0 else 0.0
		lo += Vector3(minf(edge + d.x * out, edge - d.x * deep), 0, a)
		hi += Vector3(maxf(edge + d.x * out, edge - d.x * deep), 0, b)
	else:
		var edge := 1.0 if d.y > 0 else 0.0
		lo += Vector3(a, 0, minf(edge + d.y * out, edge - d.y * deep))
		hi += Vector3(b, 0, maxf(edge + d.y * out, edge - d.y * deep))
	m.box(lo, hi, color, true)


## A flat piece of wall on side d, `deep` behind the edge.
static func _face(m: MeshBuilder, x: int, z: int, d: Vector2i, a: float, b: float, deep: float, low: float,
		high: float, color: Color) -> void:
	var normal := Vector3(d.x, 0, d.y)
	if d.x != 0:
		var fx := x + (1.0 if d.x > 0 else 0.0) - d.x * deep
		m.quad(Vector3(fx, low, z + a), Vector3(fx, low, z + b), Vector3(fx, high, z + b), Vector3(fx, high, z + a), normal, color)
	else:
		var fz := z + (1.0 if d.y > 0 else 0.0) - d.y * deep
		m.quad(Vector3(x + a, low, fz), Vector3(x + b, low, fz), Vector3(x + b, high, fz), Vector3(x + a, high, fz), normal, color)


# --- stone -------------------------------------------------------------------------------------------------

func _quay(m: MeshBuilder, x: int, z: int, cell: int, h: Vector4) -> void:
	var stairs := _sim.roads.is_stairs(cell)
	if stairs:
		_stairs(m, x, z)
	else:
		_paving(m, x, z, h)
	var top := minf(minf(h.x, h.y), minf(h.z, h.w))
	var flat := h == Vector4.ONE * h.x and not stairs
	for d: Vector2i in NEIGHBOURS:
		var foot := _wall_foot(x, z, d, maxf(maxf(h.x, h.y), maxf(h.z, h.w)))
		if foot == INF:
			continue
		if not flat:
			_plain_wall(m, x, z, d, foot, h if not stairs else Vector4.ONE * top)
			continue
		var at := z if d.x != 0 else x
		if _arch_here(x, z, d, top):
			_arch(m, x, z, d, foot, top, at % BAY == 1)
		else:
			_courses(m, x, z, d, 0.0, 1.0, foot, top)
			if at % BAY == 0:  # a buttress between the arches
				_edge_box(m, x, z, d, 0.2, 0.8, 0.14, 0.0, foot, top - 0.2, WALL[2])
				if top - LOW_LEVEL > 0.5 and at % (BAY * 2) == 0:
					_edge_box(m, x, z, d, 0.38, 0.62, 0.2, 0.0, top - 0.95, top - 0.7, IRON)
		if foot < top - 0.4:
			_edge_box(m, x, z, d, 0.0, 1.0, 0.12, 0.34, top - 0.2, top + 0.05, COPING)
			_edge_things(m, x, z, d, at, top)


## Decks lower than this are low quays (m).
const LOW_LEVEL := RegionShape.WATER_LEVEL_M + 1.0


func _edge_things(m: MeshBuilder, x: int, z: int, d: Vector2i, at: int, top: float) -> void:
	if not _open_side(x, z, d, top):
		return
	if _ship_side(x, z, d):
		var side := Vector2i(0, 1) if d.x != 0 else Vector2i(1, 0)
		if at % BAY == 2 and not _ship_side(x, z, side) and not _ship_side(x, z, -side):  # a bollard
			_edge_box(m, x, z, d, 0.33, 0.67, -0.4, 0.74, top + 0.0, top + 0.12, IRON)
			_edge_box(m, x, z, d, 0.39, 0.61, -0.46, 0.68, top + 0.1, top + 0.5, IRON)
			_edge_box(m, x, z, d, 0.33, 0.67, -0.4, 0.74, top + 0.45, top + 0.58, IRON)
	elif _ladder_here(x, z, d, at, top):
		_ladder(m, x, z, d, _sim.roads.height_m(x + d.x, z + d.y), top)
	elif top > LOW_LEVEL:
		# a stone balustrade
		_edge_box(m, x, z, d, 0.0, 1.0, 0.02, 0.24, top + 0.05, top + 0.17, COPING)
		_edge_box(m, x, z, d, 0.0, 1.0, 0.04, 0.26, top + 0.72, top + 0.86, COPING)
		for i: int in 3:
			_edge_box(m, x, z, d, 0.1 + i * 0.33, 0.24 + i * 0.33, -0.04, 0.18, top + 0.15, top + 0.74, ARCH)
		if at % BAY == 0:
			_edge_box(m, x, z, d, 0.3, 0.7, 0.08, 0.32, top + 0.05, top + 1.0, ARCH)
			_edge_box(m, x, z, d, 0.26, 0.74, 0.12, 0.36, top + 0.98, top + 1.08, COPING)


## A ladder up the wall from a low deck.
func _ladder_here(x: int, z: int, d: Vector2i, at: int, top: float) -> bool:
	var map := _sim.region
	return at % BAY == 1 and map.in_bounds(x + d.x, z + d.y) \
		and RoadSystem.is_harbour(_sim.roads.kinds.get(map.index(x + d.x, z + d.y), 0)) and _sim.roads.height_m(x + d.x, z + d.y) < top - 0.7


static func _ladder(m: MeshBuilder, x: int, z: int, d: Vector2i, foot: float, top: float) -> void:
	for a: float in [0.26, 0.7]:
		_edge_box(m, x, z, d, a, a + 0.05, 0.2, -0.13, foot, top + 0.75, IRON)
	for i: int in floori((top - foot) / 0.3):
		_edge_box(m, x, z, d, 0.26, 0.75, 0.19, -0.14, foot + 0.25 + i * 0.3, foot + 0.3 + i * 0.3, IRON)


## Stones of the pavement: two rows of two in a cell, not quite in line, over dark joints.
func _paving(m: MeshBuilder, x: int, z: int, h: Vector4) -> void:
	const GAP := 0.025
	var low := h - Vector4.ONE * 0.02
	m.quad(Vector3(x, low.x, z), Vector3(x + 1, low.y, z), Vector3(x + 1, low.w, z + 1), Vector3(x, low.z, z + 1), Vector3.UP, JOINT)
	for j: int in 2:
		var cut := 0.35 + 0.3 * RegionGenerator.hash01(61, x, z * 2 + j)
		for i: int in 2:
			var a := GAP if i == 0 else cut + GAP
			var b := cut - GAP if i == 0 else 1.0 - GAP
			var c := PAVING[floori(RegionGenerator.hash01(62, x * 2 + i, z * 2 + j) * 3.99)]
			var z0 := j * 0.5 + GAP
			var z1 := j * 0.5 + 0.5 - GAP
			var p := Vector3(x + a, RoadsView._at(h, a, z0), z + z0)
			var q := Vector3(x + b, RoadsView._at(h, b, z0), z + z0)
			var r := Vector3(x + b, RoadsView._at(h, b, z1), z + z1)
			var s := Vector3(x + a, RoadsView._at(h, a, z1), z + z1)
			var normal := (s - q).cross(r - p).normalized()
			m.quad(p, q, r, s, normal if normal.y > 0.0 else -normal, c)


## Two steps in a cell, going up towards the higher neighbour.
func _stairs(m: MeshBuilder, x: int, z: int) -> void:
	var map := _sim.region
	var here := _sim.roads.height_m(x, z)
	var up := Vector2i.ZERO
	var best := here + 0.1
	for d: Vector2i in NEIGHBOURS:
		if map.in_bounds(x + d.x, z + d.y) and RoadSystem.is_harbour(_sim.roads.kinds.get(map.index(x + d.x, z + d.y), 0)):
			var h := _sim.roads.height_m(x + d.x, z + d.y)
			if h > best:
				best = h
				up = d
	var low := here - 0.6
	if up == Vector2i.ZERO:
		m.box(Vector3(x, low, z), Vector3(x + 1, here, z + 1), COPING)
		return
	for i: int in 2:
		var c := COPING if i else ARCH
		_edge_box(m, x, z, up, 0.0, 1.0, -0.5 * (1 - i), 0.5 * (2 - i), low, here - 0.12 + 0.25 * i, c)


## Courses of stone blocks; mossy at the water, bigger and plain below it.
func _courses(m: MeshBuilder, x: int, z: int, d: Vector2i, a: float, b: float, foot: float, top: float) -> void:
	var y := top
	var row := 0
	while y > foot + 0.001:
		var low := maxf(y - (0.45 if y > 0.9 else 1.6), foot)
		var c := WALL[floori(RegionGenerator.hash01(63, x * 7 + d.x + z * 3, row * 5 + d.y + z) * 3.99)]
		if low < 2.15 and y > 1.6:
			c = c.lerp(MOSS, 0.55)
		_face(m, x, z, d, a, b, 0.0, low, y, c)
		y = low
		row += 1


## The wall under a ramp or beside stairs.
func _plain_wall(m: MeshBuilder, x: int, z: int, d: Vector2i, foot: float, h: Vector4) -> void:
	var p: Vector2
	var q: Vector2
	if d.x != 0:
		p = Vector2(1.0 if d.x > 0 else 0.0, 0.0)
		q = Vector2(p.x, 1.0)
	else:
		p = Vector2(0.0, 1.0 if d.y > 0 else 0.0)
		q = Vector2(1.0, p.y)
	var hp := RoadsView._at(h, p.x, p.y)
	var hq := RoadsView._at(h, q.x, q.y)
	if maxf(hp, hq) <= foot + 0.01:
		return
	m.quad(Vector3(x + p.x, minf(foot, hp), z + p.y), Vector3(x + q.x, minf(foot, hq), z + q.y), Vector3(x + q.x, hq, z + q.y), Vector3(x + p.x, hp, z + p.y),
		Vector3(d.x, 0, d.y), WALL[(x + z) % 4])


## This cell and its partner make an arch: both walls straight, in water, between two buttresses.
func _arch_here(x: int, z: int, d: Vector2i, top: float) -> bool:
	var at := z if d.x != 0 else x
	var i := at % BAY
	if i != 1 and i != 2:
		return false
	var along := Vector2i(0, 1) if d.x != 0 else Vector2i(1, 0)
	var map := _sim.region
	for k: int in range(-i, BAY - i):
		var p := Vector2i(x, z) + along * k
		var n := p + d
		if not map.in_bounds(p.x, p.y) or not map.in_bounds(n.x, n.y):
			return false
		if not RoadSystem.is_quay(_sim.roads.kinds.get(map.index(p.x, p.y), 0)) or _sim.roads.height_m(p.x, p.y) != top \
				or not _sim.paths.is_water(map.index(n.x, n.y)):
			return false
	return true


func _arch(m: MeshBuilder, x: int, z: int, d: Vector2i, foot: float, top: float, first: bool) -> void:
	const DEEP := 0.6
	const SLICES := 5
	var crown := top - 0.42
	var spring := maxf(crown - 1.0, 1.35)
	var at := z if d.x != 0 else x
	for i: int in SLICES:
		var a := i / float(SLICES)
		var b := (i + 1) / float(SLICES)
		# u: 0 at the side of the arch, 1 in its middle
		var u := (a + b) * 0.5 if first else 1.0 - (a + b) * 0.5
		var open := snappedf(lerpf(spring, crown, sqrt(maxf(1.0 - (1.0 - u) * (1.0 - u), 0.0))), 0.1)
		_courses(m, x, z, d, a, b, minf(open + 0.2, top), top)
		_edge_box(m, x, z, d, a, b, 0.05, DEEP, open, open + 0.22, ARCH)
		_face(m, x, z, d, a, b, DEEP, foot, open, DARK if open > 2.0 else DARK.lerp(MOSS, 0.3))
	# the side of the opening
	var edge := 0.0 if first else 1.0
	_edge_box(m, x, z, d, minf(edge, absf(edge - 0.08)), maxf(edge, absf(edge - 0.08)), 0.0, DEEP, foot, spring + 0.3, WALL[1])
	@warning_ignore("integer_division")
	if first and top > LOW_LEVEL and (at / BAY) % 3 == 1:
		# a ladder down to the water in the middle of the arch
		for x0: float in [0.72, 0.94]:
			_edge_box(m, x, z, d, x0, x0 + 0.05, 0.14, -0.08, 1.2, top + 0.05, IRON)
		for i: int in floori((top - 1.3) / 0.35):
			_edge_box(m, x, z, d, 0.72, 0.99, 0.13, -0.09, 1.4 + i * 0.35, 1.45 + i * 0.35, IRON)


# --- wood --------------------------------------------------------------------------------------------------

func _pier(m: MeshBuilder, x: int, z: int, cell: int, h: Vector4) -> void:
	var map := _sim.region
	var along := _sim.roads.along_x.has(cell)
	if _sim.roads.is_stairs(cell):
		_stairs_of_wood(m, x, z)
	else:
		for i: int in 3:
			var c := RoadsView._board_color(x, z, along, i)
			var a := i / 3.0 + 0.01
			var b := (i + 1) / 3.0 - 0.02
			var lo := Vector2(a, 0.0) if along else Vector2(0.0, a)
			var hi := Vector2(b, 1.0) if along else Vector2(1.0, b)
			var t := Vector4(RoadsView._at(h, lo.x, lo.y), RoadsView._at(h, hi.x, lo.y), RoadsView._at(h, lo.x, hi.y), RoadsView._at(h, hi.x, hi.y))
			RoadsView._slab(m, x + lo.x, z + lo.y, x + hi.x, z + hi.y, minf(minf(t.x, t.y), minf(t.z, t.w)) - 0.12, t, c,
				Color(c.r * 0.85, c.g * 0.85, c.b * 0.85))
	var top := _sim.roads.height_m(x, z)
	var high := _sim.roads.kinds[cell] == RoadSystem.Kind.PIER_HIGH
	var thick := 0.17 if high else 0.12
	var bed := map.height_m(x, z) - 0.2
	for d: Vector2i in NEIGHBOURS:
		var p := Vector2i(x, z) + d
		if map.in_bounds(p.x, p.y) and RoadSystem.is_harbour(_sim.roads.kinds.get(map.index(p.x, p.y), 0)) \
				and _sim.roads.height_m(p.x, p.y) > top - 0.7:
			continue
		if not _open_side(x, z, d, top) and map.height_m(p.x, p.y) > top - 0.4:
			continue
		var at := z if d.x != 0 else x
		_edge_box(m, x, z, d, 0.0, 1.0, 0.02, 0.18, top - 0.36, top - 0.11, BEAM)
		var ship := _ship_side(x, z, d)
		var side := Vector2i(0, 1) if d.x != 0 else Vector2i(1, 0)
		if at % 2 == 0:
			var tall := 0.45 if ship else 0.95
			_edge_box(m, x, z, d, 0.5 - thick, 0.5 + thick, 0.06, thick * 2.0 - 0.06, bed, top + tall, POST)
			_edge_box(m, x, z, d, 0.46 - thick, 0.54 + thick, 0.1, thick * 2.0 - 0.02, top + tall - 0.02, top + tall + 0.07, BEAM)
			if ship:  # a turn of rope: ships are tied here
				_edge_box(m, x, z, d, 0.45 - thick, 0.55 + thick, 0.11, thick * 2.0 - 0.01, top + 0.16, top + 0.3, ROPE)
			# braces to the next post
			var next := Vector2i(x, z) + side * 2
			if high and top - 2.0 > 1.0 and map.in_bounds(next.x, next.y) \
					and RoadSystem.is_harbour(_sim.roads.kinds.get(map.index(next.x, next.y), 0)):
				var low := maxf(1.5, bed + 0.3)
				for i: int in 8:
					var y := lerpf(low, top - 0.5, i / 7.0)
					_edge_box(m, x, z, d, 0.5 + i * 0.25, 0.76 + i * 0.25, 0.0, 0.1, y - 0.12, y + 0.14, BEAM)
					_edge_box(m, x, z, d, 0.5 + (7 - i) * 0.25, 0.76 + (7 - i) * 0.25, -0.1, 0.2, y - 0.12, y + 0.14, BEAM)
		if _ladder_here(x, z, d, at, top):
			_ladder(m, x, z, d, _sim.roads.height_m(p.x, p.y), top)
		elif not ship:
			# the rope of the railing hangs between the posts
			for i: int in 4:
				var t := (i + 0.5) / 8.0 + (0.5 if at % 2 != 0 else 0.0)  # 0..1 from post to post
				t = fposmod(t - 0.25, 1.0)
				var y := top + 0.82 - 0.9 * t * (1.0 - t)
				_edge_box(m, x, z, d, i * 0.25, i * 0.25 + 0.26, 0.0, 0.06, y - 0.04, y + 0.03, ROPE)


func _stairs_of_wood(m: MeshBuilder, x: int, z: int) -> void:
	var from := m.colors.size()
	_stairs(m, x, z)
	for i: int in range(from, m.colors.size()):
		m.colors[i] = m.colors[i] * Color(0.92, 0.68, 0.46)
