class_name RoadsView
extends Node3D
## Draws roads of planks and bridges as meshes in 32 m chunks. Dirt roads are part of the ground (terrain
## shader, RegionView.show_wear).

const CHUNK := 32
const BOARD: Array[Color] = [Color("#b98a58"), Color("#a87a4c"), Color("#c29766")]
const BEAM := Color("#5a3a22")
const RAIL := Color("#8a5f3b")
const RAIL_HEIGHT := 0.75

var _sim: Simulation
var _material: Material
var _nodes: Dictionary[Vector2i, MeshInstance3D] = {}


func setup(sim: Simulation, material: Material) -> void:
	_sim = sim
	_material = material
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


func _build_chunk(chunk: Vector2i) -> void:
	if _nodes.has(chunk):
		_nodes[chunk].free()
		_nodes.erase(chunk)
	var map := _sim.region
	var m := MeshBuilder.new()
	for z: int in range(chunk.y * CHUNK, mini((chunk.y + 1) * CHUNK, map.size)):
		for x: int in range(chunk.x * CHUNK, mini((chunk.x + 1) * CHUNK, map.size)):
			var kind: int = _sim.roads.kinds.get(map.index(x, z), RoadSystem.Kind.NONE)
			if kind == RoadSystem.Kind.PLANKS:
				_boards(m, x, z, map.height_m(x, z) - 0.02, map.height_m(x, z) + 0.06)
			elif kind == RoadSystem.Kind.BRIDGE:
				_bridge(m, x, z)
	if m.is_empty():
		return
	for i: int in m.colors.size():
		m.colors[i].a = 0.0  # not alive: snow lies on it in winter
	var node := MeshInstance3D.new()
	node.mesh = m.build()
	node.material_override = _material
	add_child(node)
	_nodes[chunk] = node


## Three boards across the road in one cell.
func _boards(m: MeshBuilder, x: int, z: int, low: float, top: float) -> void:
	var along := _sim.roads.along_x.has(_sim.region.index(x, z))
	for i: int in 3:
		_board(m, x, z, along, i, low, top)


func _board(m: MeshBuilder, x: int, z: int, along: bool, i: int, low: float, top: float) -> void:
	var r := RegionGenerator.hash01(31, (x if along else z) * 3 + i, 0)
	var c := BOARD[floori(r * 2.99)]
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
