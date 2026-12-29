class_name ForageView
extends Node3D
## Bushes, herbs, mushrooms and apple trees of the region (ForageSystem), each in its present state: with flowers, with
## fruit, empty after somebody picked it, bare in winter. Redrawn only when some of them changed.

## The plants around are looked at in this time, one square after another (looking at all at once would hold up the game).
const ROUND_SECONDS := 0.8
## Plants are drawn by squares of so many metres, from NEAR on as a few blocks, beyond FAR not at all (m).
const CHUNK := 64
const NEAR := 80.0
const FAR := 150.0
## Squares whose middle is further from the camera are not drawn at all (m); they are made anew when it comes back.
const GONE := 260.0

## The season colours them like the trees.
var material: Material
var _sim: Simulation
var _timer := 0.0
## The cells with plants by square, and how each plant looks now.
var _squares: Dictionary[int, PackedInt32Array] = {}
var _order: Array[int] = []
## The squares of this round and the next one of them.
var _round: Array[int] = []
var _next := 0
var _known: Dictionary[int, Dictionary] = {}
## By kind, state and square: from close by and from afar.
var _nodes: Dictionary[Vector3i, Array] = {}


func setup(sim: Simulation, leaves: Material) -> void:
	_sim = sim
	material = leaves
	_squares.clear()
	for cell: int in sim.forage.plants:
		@warning_ignore("integer_division")
		var square := cell / sim.region.size / CHUNK * 100 + cell % sim.region.size / CHUNK
		if not _squares.has(square):
			_squares[square] = PackedInt32Array()
		_squares[square].append(cell)
	_order.assign(_squares.keys())
	refresh()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or _sim == null or _order.is_empty():
		return
	if _next >= _round.size():
		_next = 0
		_begin_round()
		if _round.is_empty():
			_timer = ROUND_SECONDS
			return
	_timer = ROUND_SECONDS / _round.size()
	_look_over(_round[_next])
	_next += 1


## Which squares are near enough to be seen; the others are forgotten.
func _begin_round() -> void:
	_round.clear()
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	for square: int in _order:
		@warning_ignore("integer_division")
		var middle := Vector3(square % 100 + 0.5, 0, square / 100 + 0.5) * CHUNK
		if camera == null or camera.global_position.distance_to(middle) < GONE:
			_round.append(square)
		elif _known.has(square):
			_known.erase(square)
			for kind: int in ForagePlant.Kind.size():
				for state: int in ForagePlant.State.size():
					var key := Vector3i(kind, state, square)
					for node: MultiMeshInstance3D in _nodes.get(key, []):
						node.queue_free()
					_nodes.erase(key)


## Draws the plants again if any of them looks different now.
func refresh() -> void:
	for square: int in _order:
		_look_over(square)


func _look_over(square: int) -> void:
	var now := {}
	var lists: Dictionary[Vector3i, PackedInt32Array] = {}
	for cell: int in _squares[square]:
		var p := _sim.forage.plants[cell]
		if not _sim.forage.grows(p):
			continue
		var key := Vector3i(p.kind, _sim.forage.state(p, _sim.tick), square)
		now[cell] = key.y
		if not lists.has(key):
			lists[key] = PackedInt32Array()
		lists[key].append(cell)
	if now == _known.get(square, {}):
		return
	_known[square] = now
	for kind: int in ForagePlant.Kind.size():
		for state: int in ForagePlant.State.size():
			var key := Vector3i(kind, state, square)
			if _nodes.has(key):
				for node: MultiMeshInstance3D in _nodes[key]:
					node.visible = lists.has(key)
			if lists.has(key):
				_draw(key, lists[key])


func _draw(key: Vector3i, cells: PackedInt32Array) -> void:
	if not _nodes.has(key):
		_nodes[key] = [_node(key, false), _node(key, true)]
	for node: MultiMeshInstance3D in _nodes[key]:
		var mm := node.multimesh
		mm.instance_count = cells.size()
		for i: int in cells.size():
			mm.set_instance_transform(i, at(_sim.region, cells[i]))
			mm.set_instance_custom_data(i, Color(1, 1, 1))


func _node(key: Vector3i, far: bool) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	var fresh := MultiMesh.new()
	var kind := key.x as ForagePlant.Kind
	var state := key.y as ForagePlant.State
	fresh.transform_format = MultiMesh.TRANSFORM_3D
	fresh.use_custom_data = true
	fresh.mesh = ForageMeshes.far(kind, state) if far else ForageMeshes.plant(kind, state)
	node.multimesh = fresh
	node.material_override = material
	@warning_ignore("integer_division")
	node.custom_aabb = AABB(Vector3(key.z % 100 * CHUNK, -2, key.z / 100 * CHUNK), Vector3(CHUNK, 60, CHUNK))
	if far:
		node.visibility_range_begin = NEAR
		node.visibility_range_begin_margin = 3.0
		node.visibility_range_end = FAR
	else:
		node.visibility_range_end = NEAR
		node.visibility_range_end_margin = 3.0
	if kind in [ForagePlant.Kind.HERBS, ForagePlant.Kind.MUSHROOM]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


static func at(map: RegionMap, cell: int) -> Transform3D:
	@warning_ignore("integer_division")
	var p := Vector2i(cell % map.size, cell / map.size)
	var h := absi(hash(Vector2i(cell, 77)))
	var size := 0.92 + (h % 100) * 0.0025
	return Transform3D(Basis(Vector3.UP, (h >> 8) % 628 * 0.01).scaled(Vector3.ONE * size), Vector3(p.x + 0.5, map.surface_m(p.x, p.y), p.y + 0.5))
