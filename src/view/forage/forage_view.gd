class_name ForageView
extends Node3D
## Bushes, herbs, mushrooms and apple trees of the region (ForageSystem), each in its present state: with flowers, with
## fruit, empty after somebody picked it, bare in winter. Redrawn only when some of them changed.

const CHECK_SECONDS := 0.4
## Plants are drawn by squares of so many metres, beyond this distance not at all (m).
const CHUNK := 64
const FAR := 150.0

## The season colours them like the trees.
var material: Material
var _sim: Simulation
var _timer := 0.0
var _known := {}
## By kind, state and square.
var _nodes: Dictionary[Vector3i, MultiMeshInstance3D] = {}


func setup(sim: Simulation, leaves: Material) -> void:
	_sim = sim
	material = leaves
	refresh()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or _sim == null:
		return
	_timer = CHECK_SECONDS
	refresh()


## Draws the plants again if any of them looks different now.
func refresh() -> void:
	var now := {}
	var lists: Dictionary[Vector3i, Array] = {}
	for cell: int in _sim.forage.plants:
		var p := _sim.forage.plants[cell]
		if not _sim.forage.grows(p):
			continue
		@warning_ignore("integer_division")
		var square := cell / _sim.region.size / CHUNK * 100 + cell % _sim.region.size / CHUNK
		var key := Vector3i(p.kind, _sim.forage.state(p, _sim.tick), square)
		now[cell] = key.y
		if not lists.has(key):
			lists[key] = []
		lists[key].append(cell)
	if now == _known:
		return
	_known = now
	for key: Vector3i in _nodes:
		_nodes[key].visible = lists.has(key)
	for key: Vector3i in lists:
		if not _nodes.has(key):
			var node := MultiMeshInstance3D.new()
			var fresh := MultiMesh.new()
			fresh.transform_format = MultiMesh.TRANSFORM_3D
			fresh.use_custom_data = true
			fresh.mesh = ForageMeshes.plant(key.x as ForagePlant.Kind, key.y as ForagePlant.State)
			node.multimesh = fresh
			node.material_override = material
			@warning_ignore("integer_division")
			node.custom_aabb = AABB(Vector3(key.z % 100 * CHUNK, -2, key.z / 100 * CHUNK), Vector3(CHUNK, 60, CHUNK))
			node.visibility_range_end = FAR
			if key.x in [ForagePlant.Kind.HERBS, ForagePlant.Kind.MUSHROOM]:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			_nodes[key] = node
		var mm := _nodes[key].multimesh
		var cells: Array = lists[key]
		mm.instance_count = cells.size()
		for i: int in cells.size():
			mm.set_instance_transform(i, at(_sim.region, cells[i]))
			mm.set_instance_custom_data(i, Color(1, 1, 1))


static func at(map: RegionMap, cell: int) -> Transform3D:
	@warning_ignore("integer_division")
	var p := Vector2i(cell % map.size, cell / map.size)
	var h := absi(hash(Vector2i(cell, 77)))
	var size := 0.92 + (h % 100) * 0.0025
	return Transform3D(Basis(Vector3.UP, (h >> 8) % 628 * 0.01).scaled(Vector3.ONE * size), Vector3(p.x + 0.5, map.surface_m(p.x, p.y), p.y + 0.5))
