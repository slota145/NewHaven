class_name RoadsView
extends Node3D
## Draws roads of planks and bridges as meshes in 32 m chunks. Dirt roads are part of the ground (terrain
## shader, RegionView.show_wear). Where the ground has a step, a road gets a ramp over it: the lower cell rises
## to the higher one, so no wall of the step is left to see.

const CHUNK := 32
const BOARD: Array[Color] = [Color("#b98a58"), Color("#a87a4c"), Color("#c29766")]
const BEAM := Color("#5a3a22")
const RAIL := Color("#8a5f3b")
const RAIL_HEIGHT := 0.75
## Thickness of the boards on the ground.
const BOARD_TOP := 0.06

var _sim: Simulation
var _region: RegionView
## Piers and quays.
var harbour := HarbourView.new()
var walls := WallsView.new()
## Chunk -> its meshes (planks and bridges; ramps of dirt roads).
var _nodes: Dictionary[Vector2i, Array] = {}
## Cells with a ramp -> height of the corners (-x -z, +x -z, -x +z, +x +z), in metres.
var _ramps: Dictionary[int, Vector4] = {}


func setup(sim: Simulation, region: RegionView) -> void:
	_sim = sim
	_region = region
	add_child(harbour)
	harbour.setup(sim, region)
	add_child(walls)
	walls.setup(sim, region)
	sim.events.roads_changed.connect(rebuild)
	rebuild(PackedInt32Array(sim.roads.kinds.keys()))


## Draws again the chunks holding these cells and their neighbours.
func rebuild(cells: PackedInt32Array) -> void:
	var size := _sim.region.size
	var chunks: Dictionary[Vector2i, bool] = {}
	for cell: int in cells:
		@warning_ignore("integer_division")
		var p := Vector2i(cell % size, cell / size)
		for d: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			chunks[(p + d).clamp(Vector2i.ZERO, Vector2i.ONE * (size - 1)) / CHUNK] = true
	for chunk: Vector2i in chunks:
		_build_chunk(chunk)
		harbour.build_chunk(chunk)


func _build_chunk(chunk: Vector2i) -> void:
	if _nodes.has(chunk):
		for node: MeshInstance3D in _nodes[chunk]:
			node.free()
		_nodes.erase(chunk)
	var map := _sim.region
	var m := MeshBuilder.new()
	var dirt := MeshBuilder.new()
	for z: int in range(chunk.y * CHUNK, mini((chunk.y + 1) * CHUNK, map.size)):
		for x: int in range(chunk.x * CHUNK, mini((chunk.x + 1) * CHUNK, map.size)):
			var kind: int = _sim.roads.kinds.get(map.index(x, z), RoadSystem.Kind.NONE)
			_ramps.erase(map.index(x, z))
			if kind == RoadSystem.Kind.PLANKS or kind == RoadSystem.Kind.DIRT:
				var ground := map.height_m(x, z)
				var h := Vector4(_corner(x, z, 0, 0), _corner(x, z, 1, 0), _corner(x, z, 0, 1), _corner(x, z, 1, 1))
				var ramp := h != Vector4.ONE * ground
				if ramp:
					_ramps[map.index(x, z)] = h
				if kind == RoadSystem.Kind.PLANKS:
					_boards(m, x, z, h, ground)
				elif ramp:
					_dirt_ramp(dirt, x, z, h, ground)
			elif kind == RoadSystem.Kind.BRIDGE and not _sim.walls.towers.spans.has(map.index(x, z)):
				_bridge(m, x, z)
	for i: int in m.colors.size():
		m.colors[i].a = 0.0  # not alive: snow lies on it in winter
	var nodes: Array = []
	for part: Array in [[m, _region.ground_material], [dirt, _region.land_material]]:
		var mesh: MeshBuilder = part[0]
		if mesh.is_empty():
			continue
		var node := MeshInstance3D.new()
		node.mesh = mesh.build()
		node.material_override = part[1]
		add_child(node)
		nodes.append(node)
	if not nodes.is_empty():
		_nodes[chunk] = nodes


## Height of the road's surface at a place (metres), or -INF where there is no road on the ground.
func surface(at: Vector2) -> float:
	var x := floori(at.x)
	var z := floori(at.y)
	var map := _sim.region
	if not map.in_bounds(x, z):
		return -INF
	var cell := map.index(x, z)
	var kind: int = _sim.roads.kinds.get(cell, RoadSystem.Kind.NONE)
	if kind == RoadSystem.Kind.NONE and _sim.walls.has(cell):
		return _sim.walls.surface(at)
	if RoadSystem.is_harbour(kind):
		return harbour.surface(at)
	if kind != RoadSystem.Kind.DIRT and kind != RoadSystem.Kind.PLANKS:
		return -INF
	var up := BOARD_TOP if kind == RoadSystem.Kind.PLANKS else 0.0
	return up + (_at(_ramps[cell], at.x - x, at.y - z) if _ramps.has(cell) else map.height_m(x, z))


## A corner of the cell is as high as the highest road cell around it (towards a bridge: halfway to its deck).
func _corner(x: int, z: int, dx: int, dz: int) -> float:
	var map := _sim.region
	var own := map.height_m(x, z)
	var top := own
	for cz: int in range(z + dz - 1, z + dz + 1):
		for cx: int in range(x + dx - 1, x + dx + 1):
			if not map.in_bounds(cx, cz) or not _sim.roads.has(map.index(cx, cz)):
				continue
			var h := _sim.roads.height_m(cx, cz)
			if h - own > 0.4 and RoadSystem.is_harbour(_sim.roads.kinds[map.index(cx, cz)]):
				continue  # the wall of a quay
			top = maxf(top, (own + h) * 0.5 if _is_bridge(cx, cz) else h)
	return top


## Height inside a cell (0..1, 0..1) between its corners.
static func _at(h: Vector4, x: float, z: float) -> float:
	return lerpf(lerpf(h.x, h.y, x), lerpf(h.z, h.w, x), z)


## A sloping block from the ground up to the corners' heights.
static func _slab(m: MeshBuilder, x0: float, z0: float, x1: float, z1: float, low: float, h: Vector4, top: Color, side: Color) -> void:
	var a := Vector3(x0, h.x, z0)
	var b := Vector3(x1, h.y, z0)
	var c := Vector3(x0, h.z, z1)
	var d := Vector3(x1, h.w, z1)
	var normal := (c - b).cross(d - a).normalized()
	m.quad(a, b, d, c, normal if normal.y > 0.0 else -normal, top)
	for edge: Array in [[a, b, Vector3.FORWARD], [c, d, Vector3.BACK], [a, c, Vector3.LEFT], [b, d, Vector3.RIGHT]]:
		var p: Vector3 = edge[0]
		var q: Vector3 = edge[1]
		if maxf(p.y, q.y) > low + 0.001:
			m.quad(Vector3(p.x, low, p.z), Vector3(q.x, low, q.z), q, p, edge[2], side)


## The ground of a dirt road raised to a ramp; the terrain shader paints the gravel on it.
func _dirt_ramp(m: MeshBuilder, x: int, z: int, h: Vector4, ground: float) -> void:
	var earth := TerrainMesher.EARTH
	_slab(m, x, z, x + 1, z + 1, ground, h + Vector4.ONE * 0.01, _region.ground_color(x, z), Color(earth.r, earth.g, earth.b, 0.0))


## Three boards across the road in one cell.
func _boards(m: MeshBuilder, x: int, z: int, h: Vector4, ground: float) -> void:
	var along := _sim.roads.along_x.has(_sim.region.index(x, z))
	for i: int in 3:
		var c := _board_color(x, z, along, i)
		var a := i / 3.0 + 0.01
		var b := (i + 1) / 3.0 - 0.02
		var lo := Vector2(a, 0.0) if along else Vector2(0.0, a)
		var hi := Vector2(b, 1.0) if along else Vector2(1.0, b)
		var corners := Vector4(_at(h, lo.x, lo.y), _at(h, hi.x, lo.y), _at(h, lo.x, hi.y), _at(h, hi.x, hi.y))
		_slab(m, x + lo.x, z + lo.y, x + hi.x, z + hi.y, ground - 0.02, corners + Vector4.ONE * BOARD_TOP, c,
			Color(c.r * 0.88, c.g * 0.88, c.b * 0.88))


static func _board_color(x: int, z: int, along: bool, i: int) -> Color:
	return BOARD[floori(RegionGenerator.hash01(31, (x if along else z) * 3 + i, 0) * 2.99)]


func _board(m: MeshBuilder, x: int, z: int, along: bool, i: int, low: float, top: float) -> void:
	var c := _board_color(x, z, along, i)
	var a := i / 3.0 + 0.01
	var b := (i + 1) / 3.0 - 0.02
	if along:
		m.box(Vector3(x + a, low, z), Vector3(x + b, top, z + 1), c)
	else:
		m.box(Vector3(x, low, z + a), Vector3(x + 1, top, z + b), c)


func _bridge(m: MeshBuilder, x: int, z: int) -> void:
	var map := _sim.region
	var along := _sim.roads.along_x.has(map.index(x, z))
	var step := Vector2i(1, 0) if along else Vector2i(0, 1)
	var side := Vector2i(0, 1) if along else Vector2i(1, 0)
	var here := _sim.roads.height_m(x, z)
	var before := (here + _end(x, z, -step)) * 0.5
	var after := (here + _end(x, z, step)) * 0.5
	for i: int in 3:
		var t := (i + 0.5) / 3.0
		var y := lerpf(before, here, t * 2.0) if t < 0.5 else lerpf(here, after, t * 2.0 - 1.0)
		var from := i / 3.0
		var to := (i + 1) / 3.0
		_board(m, x, z, along, i, y - 0.1, y)
		for s: int in [-1, 1]:
			if _is_bridge(x + side.x * s, z + side.y * s):
				continue
			# the edge: a beam under the boards, a rail over them
			var across := 0.08 if s < 0 else 0.92
			_bar(m, x, z, along, from, to, across, y - 0.32, y - 0.1, 0.08, BEAM)
			_bar(m, x, z, along, from, to, across, y + RAIL_HEIGHT - 0.09, y + RAIL_HEIGHT, 0.05, RAIL)
			_bar(m, x, z, along, from, to, across, y + RAIL_HEIGHT * 0.5 - 0.06, y + RAIL_HEIGHT * 0.5, 0.035, RAIL)
			if i == 1 and (x if along else z) % 2 == 0:
				# a post of the rail; every other one goes down to the river bed
				var deep := map.height_m(x, z) - 0.2 if (x if along else z) % 4 == 0 else y - 0.3
				_bar(m, x, z, along, 0.42, 0.58, across, deep, y + RAIL_HEIGHT + 0.06, 0.08, BEAM)


## Height of the next cell along the road: another piece of the bridge or the bank.
func _end(x: int, z: int, d: Vector2i) -> float:
	return _sim.roads.height_m(x + d.x, z + d.y)


func _is_bridge(x: int, z: int) -> bool:
	return _sim.region.in_bounds(x, z) and _sim.roads.is_bridge(_sim.region.index(x, z))


## A bar along the road from `from` to `to` (0..1 of the cell), at `across` of its width.
func _bar(m: MeshBuilder, x: int, z: int, along: bool, from: float, to: float, across: float, low: float,
		top: float, half: float, color: Color) -> void:
	if along:
		m.box(Vector3(x + from, low, z + across - half), Vector3(x + to, top, z + across + half), color, true)
	else:
		m.box(Vector3(x + across - half, low, z + from), Vector3(x + across + half, top, z + to), color, true)
