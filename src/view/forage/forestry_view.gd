class_name ForestryView
extends Node3D
## What the player ordered in the woods (Forestry): a ribbon and a pennant above the crown of each tree that shall go, a stake with a flag where one
## shall stand, and the young trees, which grow a little every hour.

const RIBBON := Color("#e2602f", 0.0)
const STAKE := Color("#b98d5a", 0.0)
const FLAG := Color("#2f6fc4", 0.0)
const PETALS: Array[Color] = [Color("#f3efe2", 0.0), Color("#f0c33c", 0.0), Color("#d9708f", 0.0), Color("#7f8fe0", 0.0)]
const STALK := Color("#4f8a35", 0.0)
## Flowers around a tree of the park.
const FLOWERS := 7
const SOIL := Color("#6b4a2e", 0.0)
## Tops of the crowns (leafy, conifer) before scaling.
const TOPS: Array[float] = [3.2, 4.6]
## A sapling is so tall against a grown tree.
const SMALLEST := 0.2
## The young trees are drawn again after so many ticks.
const EVERY := 60

var _sim: Simulation
var _clock: SimClock
var _marks := MeshInstance3D.new()
var _young: Array[MultiMesh] = []
## Benches and flowers of the park.
var _benches := MeshInstance3D.new()
var _flowers := MeshInstance3D.new()
var _shown := -1
var _park_shown := -1
var _grown_at := -EVERY


func setup(sim: Simulation, clock: SimClock, ground: Material, tree_material: Material) -> void:
	_sim = sim
	_clock = clock
	_marks.material_override = ground
	_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_marks)
	for part: MeshInstance3D in [_benches, _flowers] as Array[MeshInstance3D]:
		part.material_override = ground
		add_child(part)
	_flowers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for mesh: ArrayMesh in [TreeMeshes.leafy(), TreeMeshes.conifer()] as Array[ArrayMesh]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = tree_material
		node.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(sim.region.size + 10, 80, sim.region.size + 10))
		add_child(node)
		_young.append(mm)


func _process(_delta: float) -> void:
	if _sim == null:
		return
	var woods := _sim.forestry
	if _shown != woods.version:
		_shown = woods.version
		_grown_at = -EVERY
		_draw_marks()
	if _park_shown != _sim.park.version:
		_park_shown = _sim.park.version
		_draw_park()
	_flowers.visible = not _sim.coats.winter()
	if absi(_sim.tick - _grown_at) >= EVERY:
		_grown_at = _sim.tick
		_draw_young()


## How large a tree is that has grown so far (0..1).
static func size_of(grown: float) -> float:
	return lerpf(SMALLEST, 1.0, pow(grown, 1.15))


## A bench with its back to the tree, looking away from it.
@warning_ignore("integer_division")
static func bench_at(map: RegionMap, seat: int, tree: int) -> Transform3D:
	var at := Vector2i(seat % map.size, seat / map.size)
	var away := at - Vector2i(tree % map.size, tree / map.size)
	return Transform3D(Basis(Vector3.UP, atan2(away.x, away.y)), Vector3(at.x + 0.5 - away.x * 0.12, map.height_m(at.x, at.y), at.y + 0.5 - away.y * 0.12))


func _draw_park() -> void:
	var map := _sim.region
	var wood := MeshBuilder.new()
	for seat: int in _sim.park.benches:
		HomeYard.put_bench(wood, bench_at(map, seat, _sim.park.benches[seat]))
	_benches.mesh = null if wood.is_empty() else wood.build()
	var m := MeshBuilder.new()
	for cell: int in _sim.park.trees():
		var root := FellingView.tree_at(map, cell).origin
		for i: int in FLOWERS:
			var luck := absi(hash(Vector3i(cell, i, 19)))
			var turn := (i + (luck % 100) * 0.007) * TAU / FLOWERS
			var at := root + Vector3(cos(turn), 0, sin(turn)) * (0.42 + (luck / 100 % 100) * 0.0045)
			var spot := map.index(floori(at.x), floori(at.z))
			if _sim.park.benches.has(spot) or _sim.roads.has(spot) or not is_equal_approx(map.height_m(floori(at.x), floori(at.z)), root.y):
				continue
			var high := 0.13 + (luck / 7 % 10) * 0.012
			m.box(at + Vector3(-0.015, 0, -0.015), at + Vector3(0.015, high, 0.015), STALK)
			m.box(at + Vector3(-0.055, high, -0.055), at + Vector3(0.055, high + 0.06, 0.055), PETALS[(luck / 3 + cell) % PETALS.size()], true)
	_flowers.mesh = null if m.is_empty() else m.build()


func _draw_young() -> void:
	var map := _sim.region
	var by_kind: Array[Array] = [[], []]
	for cell: int in _sim.forestry.saplings:
		by_kind[map.kind_of(cell)].append(cell)
	for kind: int in 2:
		var mm := _young[kind]
		mm.instance_count = by_kind[kind].size()
		for i: int in by_kind[kind].size():
			var cell: int = by_kind[kind][i]
			var tree := FellingView.tree_at(map, cell)
			tree.basis = tree.basis.scaled(Vector3.ONE * size_of(_sim.forestry.grown(cell, _sim.tick)))
			mm.set_instance_transform(i, tree)
			mm.set_instance_custom_data(i, FellingView.tint_at(map, cell))


func _draw_marks() -> void:
	var m := MeshBuilder.new()
	var map := _sim.region
	for cell: int in _sim.forestry.fell:
		var tree := FellingView.tree_at(map, cell)
		var wide := 0.15 * tree.basis.x.length() + 0.025
		var y := 0.72 * tree.basis.y.length()
		var one := MeshBuilder.new()
		one.box(Vector3(-wide, y, -wide), Vector3(wide, y + 0.14, wide), RIBBON, true)
		one.box(Vector3(wide - 0.02, y - 0.24, -0.09), Vector3(wide + 0.03, y + 0.02, -0.01), RIBBON, true)
		one.box(Vector3(wide - 0.02, y - 0.17, 0.02), Vector3(wide + 0.03, y + 0.02, 0.1), RIBBON.darkened(0.12), true)
		# in a thick wood nobody sees the trunks
		var top := TOPS[map.kind_of(cell)] * tree.basis.y.length()
		one.box(Vector3(-0.035, top - 0.1, -0.035), Vector3(0.035, top + 0.85, 0.035), STAKE)
		one.box(Vector3(0.035, top + 0.45, -0.02), Vector3(0.4, top + 0.83, 0.02), RIBBON, true)
		one.box(Vector3(0.4, top + 0.55, -0.02), Vector3(0.6, top + 0.73, 0.02), RIBBON.darkened(0.08), true)
		m.append(one, Transform3D(tree.basis.orthonormalized(), tree.origin))
	for cell: int in _sim.forestry.plant:
		var tree := FellingView.tree_at(map, cell)
		var one := MeshBuilder.new()
		one.box(Vector3(-0.2, 0.0, -0.2), Vector3(0.2, 0.05, 0.2), SOIL)
		one.box(Vector3(-0.03, 0.0, -0.03), Vector3(0.03, 0.75, 0.03), STAKE)
		one.box(Vector3(0.03, 0.52, -0.012), Vector3(0.32, 0.73, 0.012), FLAG, true)
		m.append(one, Transform3D(tree.basis.orthonormalized(), tree.origin))
	_marks.mesh = null if m.is_empty() else m.build()
