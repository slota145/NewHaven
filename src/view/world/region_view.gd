class_name RegionView
extends Node3D
## Draws a RegionMap: ground and water meshes in 32 × 32 m chunks and the trees as MultiMeshes per chunk.
## Built once when the region is shown (later: chunks around the camera only, with LOD, for big regions).

const CHUNK := 32
## The water shader knows the way to the shore up to this far (m).
const SHORE_M := 8.0
const TERRAIN_SHADER := preload("res://assets/shaders/terrain.gdshader")
const WATER_SHADER := preload("res://assets/shaders/water.gdshader")

## Shared materials (the environment view sets the season on them).
var ground_material := ShaderMaterial.new()
var tree_material := ShaderMaterial.new()
var water_material := ShaderMaterial.new()
## The ground's own material: like ground_material (used by buildings too), with the trodden paths.
var land_material := ShaderMaterial.new()
## Like ground_material, with shining windows: for buildings where somebody is up in the dark.
var lit_material := ShaderMaterial.new()
## Trees somebody else draws now (FellingView).
var left_out: Dictionary[int, bool] = {}
var triangles := 0
var chunks := 0
var _map: RegionMap
var _wear_texture: ImageTexture
## Of each cell: how readily water stands there (0 = never), as the blue of the wear map.
var _puddles := PackedByteArray()
var _wet := -1.0
var _rain := -1.0
var _sky := Color.BLACK
var _sea_texture: ImageTexture
var _trees: Node3D
var _tree_meshes: Array[ArrayMesh] = []
var _colors: Array[Color] = []
var _vegetation := PackedFloat32Array()
## Chunk origin -> its ground and water nodes (rebuilt when the ground changes).
var _chunk_nodes: Dictionary[Vector2i, Array] = {}
## Chunk origin -> node holding its tree MultiMeshes.
var _tree_chunks: Dictionary[Vector2i, Node3D] = {}


func _init() -> void:
	ground_material.shader = TERRAIN_SHADER
	tree_material.shader = TERRAIN_SHADER
	land_material.shader = TERRAIN_SHADER
	lit_material.shader = TERRAIN_SHADER
	lit_material.set_shader_parameter("glow", 1.0)
	tree_material.set_shader_parameter("use_instance_tint", true)
	water_material.shader = WATER_SHADER


## around: also the land and sea around the region.
func build(map: RegionMap, terrain_defs: Dictionary[StringName, TerrainDef], around := true) -> void:
	for child: Node in get_children():
		child.queue_free()
	_trees = null
	_tree_chunks.clear()
	_chunk_nodes.clear()
	triangles = 0
	chunks = 0
	_colors.clear()
	_vegetation = PackedFloat32Array()
	for id: StringName in RegionMap.TERRAIN_IDS:
		var def: TerrainDef = terrain_defs.get(id)
		_colors.append(def.color if def else Color.MAGENTA)
		_vegetation.append(def.vegetation if def else 0.0)
	_map = map
	_puddles.clear()
	for cz: int in range(0, map.size, CHUNK):
		for cx: int in range(0, map.size, CHUNK):
			_build_chunk(Vector2i(cx, cz))
			chunks += 1
	show_sea()
	if around:
		var far := Surroundings.new(map, _colors, _vegetation)
		_add_mesh(far.ground, ground_material, false)
		_add_mesh(far.water, water_material, false)
	_tree_meshes = [TreeMeshes.leafy(), TreeMeshes.conifer()]
	rebuild_trees()


## Builds again the chunks touching the rectangle of cells (and their neighbours' side faces).
func rebuild_area(rect: Rect2i) -> void:
	var grown := rect.grow(1)
	if not _puddles.is_empty():
		_find_puddles(grown)
	var c0 := Vector2i(floori(grown.position.x / float(CHUNK)), floori(grown.position.y / float(CHUNK))) * CHUNK
	for cz: int in range(maxi(c0.y, 0), mini(grown.end.y, _map.size), CHUNK):
		for cx: int in range(maxi(c0.x, 0), mini(grown.end.x, _map.size), CHUNK):
			_build_chunk(Vector2i(cx, cz))


func _build_chunk(key: Vector2i) -> void:
	for node: Node in _chunk_nodes.get(key, []):
		var mi := node as MeshInstance3D
		triangles -= mi.mesh.get_meta("triangles", 0)
		mi.free()
	var meshes := TerrainMesher.build_chunk(_map, key.x, key.y, CHUNK, _colors, _vegetation)
	var nodes: Array = []
	for mi: MeshInstance3D in [_add_mesh(meshes["ground"], land_material, true),
			_add_mesh(meshes["water"], water_material, false)]:
		if mi:
			nodes.append(mi)
	_chunk_nodes[key] = nodes


## Draws the trees again: all of them, or only the chunks holding the given cells (cut or grown trees).
func rebuild_trees(cells := PackedInt32Array()) -> void:
	if _trees == null or cells.is_empty():
		if _trees:
			for key: Vector2i in _tree_chunks:
				triangles -= int(_tree_chunks[key].get_meta("triangles", 0))
			_trees.free()
		_trees = Node3D.new()
		_trees.name = "Trees"
		add_child(_trees)
		_tree_chunks.clear()
	var only: Dictionary[Vector2i, bool] = {}
	for cell: int in cells:
		only[_chunk_of(cell)] = true
	for key: Vector2i in only:
		if _tree_chunks.has(key):
			triangles -= int(_tree_chunks[key].get_meta("triangles", 0))
			_tree_chunks[key].free()
			_tree_chunks.erase(key)
	var by_chunk := _trees_by_chunk(_map)
	for key: Vector2i in by_chunk:
		if not only.is_empty() and not only.has(key):
			continue
		var group := Node3D.new()
		_trees.add_child(group)
		_tree_chunks[key] = group
		var lists: Array = by_chunk[key]
		_add_trees(group, _map, lists[RegionMap.TREE_LEAFY], _tree_meshes[RegionMap.TREE_LEAFY])
		_add_trees(group, _map, lists[RegionMap.TREE_CONIFER], _tree_meshes[RegionMap.TREE_CONIFER])


@warning_ignore("integer_division")
func _chunk_of(cell: int) -> Vector2i:
	return Vector2i((cell % _map.size) / CHUNK * CHUNK, (cell / _map.size) / CHUNK * CHUNK)


func _add_mesh(b: MeshBuilder, material: Material, shadows: bool) -> MeshInstance3D:
	if b.is_empty():
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = b.build()
	mi.mesh.set_meta("triangles", b.triangle_count())
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	triangles += b.triangle_count()
	return mi


## {Vector2i chunk origin: [leafy cells, conifer cells]}
@warning_ignore("integer_division")
func _trees_by_chunk(map: RegionMap) -> Dictionary:
	var out := {}
	for t: int in map.tree_cells.size():
		var cell := map.tree_cells[t]
		if map.removed_trees.has(cell) or left_out.has(cell):
			continue
		var key := _chunk_of(cell)
		if not out.has(key):
			out[key] = [PackedInt32Array(), PackedInt32Array()]
		var lists: Array = out[key]
		var cells: PackedInt32Array = lists[map.tree_kinds[t]]
		cells.append(cell)
		lists[map.tree_kinds[t]] = cells  # packed arrays are copied on assignment: store it back
	return out


func _add_trees(parent: Node3D, map: RegionMap, cells: PackedInt32Array, mesh: ArrayMesh) -> void:
	if cells.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = cells.size()
	for i: int in cells.size():
		mm.set_instance_transform(i, FellingView.tree_at(map, cells[i]))
		mm.set_instance_custom_data(i, FellingView.tint_at(map, cells[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = tree_material
	parent.add_child(mmi)
	@warning_ignore("integer_division")
	var tris := cells.size() * mesh.surface_get_array_index_len(0) / 3
	triangles += tris
	parent.set_meta("triangles", int(parent.get_meta("triangles", 0)) + tris)


## Tells the water shader how deep every cell is and how far from the shore or a quay (RoadSystem.kinds).
func show_sea(roads: Dictionary[int, int] = {}) -> void:
	var size := _map.size
	const FAR := 1000.0
	var way := PackedFloat32Array()
	way.resize(size * size)
	for i: int in size * size:
		way[i] = FAR if _map.terrain[i] == RegionMap.WATER else 0.0
	for cell: int in roads:
		if RoadSystem.is_quay(roads[cell]):
			way[cell] = 0.0
	# two sweeps over the map: the way through the neighbours already known
	for z: int in size:
		for x: int in size:
			var i := z * size + x
			if way[i] == 0.0:
				continue
			var best := way[i]
			if x > 0:
				best = minf(best, way[i - 1] + 1.0)
			if z > 0:
				best = minf(best, way[i - size] + 1.0)
				if x > 0:
					best = minf(best, way[i - size - 1] + 1.41)
				if x < size - 1:
					best = minf(best, way[i - size + 1] + 1.41)
			way[i] = best
	for z: int in range(size - 1, -1, -1):
		for x: int in range(size - 1, -1, -1):
			var i := z * size + x
			if way[i] == 0.0:
				continue
			var best := way[i]
			if x < size - 1:
				best = minf(best, way[i + 1] + 1.0)
			if z < size - 1:
				best = minf(best, way[i + size] + 1.0)
				if x < size - 1:
					best = minf(best, way[i + size + 1] + 1.41)
				if x > 0:
					best = minf(best, way[i + size - 1] + 1.41)
			way[i] = best
	var data := PackedByteArray()
	data.resize(size * size * 2)
	for i: int in size * size:
		var depth := (_map.water_level - _map.heights[i]) * RegionMap.HEIGHT_STEP
		data[i * 2] = clampi(roundi(depth / RegionShape.DEEPEST * 255.0), 0, 255)
		data[i * 2 + 1] = clampi(roundi(way[i] / SHORE_M * 255.0), 0, 255)
	_sea_texture = ImageTexture.create_from_image(Image.create_from_data(size, size, false, Image.FORMAT_RG8, data))
	water_material.set_shader_parameter("sea_map", _sea_texture)
	water_material.set_shader_parameter("region_size", float(size))


## Water gathers on level ground: nowhere beside a lower cell, most of all in hollows.
func _find_puddles(rect: Rect2i) -> void:
	var size := _map.size
	if _puddles.is_empty():
		_puddles.resize(size * size * 3)
	var noise := FastNoiseLite.new()
	noise.seed = _map.world_seed + 31
	noise.frequency = 0.11
	for z: int in range(maxi(rect.position.y, 1), mini(rect.end.y, size - 1)):
		for x: int in range(maxi(rect.position.x, 1), mini(rect.end.x, size - 1)):
			var i := z * size + x
			var much := 0.5 + 0.75 * noise.get_noise_2d(x, z)
			if much > 0.35 and _map.terrain[i] != RegionMap.WATER:
				var high := _map.heights[i]
				for n: int in [i - size - 1, i - size, i - size + 1, i - 1, i + 1, i + size - 1, i + size, i + size + 1]:
					if _map.heights[n] < high or _map.terrain[n] == RegionMap.WATER:
						much = 0.0
						break
					if _map.heights[n] > high:
						much += 0.02
			else:
				much = 0.0
			_puddles[i * 3 + 2] = clampi(roundi(much * 255.0), 0, 255)


## How wet everything is and how hard it rains, 0..1.
func set_rain(wet: float, rain: float) -> void:
	if wet == _wet and rain == _rain:
		return
	_wet = wet
	_rain = rain
	for m: ShaderMaterial in [land_material, lit_material, ground_material, tree_material]:
		m.set_shader_parameter("wet", wet)
		m.set_shader_parameter("rain", rain)
	water_material.set_shader_parameter("rain", rain)
	FieldNode.crop_material().set_shader_parameter("wet", wet)
	GardenNode.garden_material().set_shader_parameter("wet", wet)


## What puddles mirror.
func set_sky(color: Color) -> void:
	if _wet > 0.0 and color != _sky:
		_sky = color
		land_material.set_shader_parameter("sky", Vector3(color.r, color.g, color.b))


## Shows how much walking has worn the ground (PathGrid.wear) and the dirt roads (RoadSystem.kinds).
func show_wear(wear: Dictionary[int, int], roads: Dictionary[int, int] = {}) -> void:
	if _puddles.is_empty():
		_find_puddles(Rect2i(0, 0, _map.size, _map.size))
	var data := _puddles.duplicate()
	for cell: int in wear:
		@warning_ignore("integer_division")
		data[cell * 3] = mini(wear[cell] * 255 / PathGrid.MAX_WEAR, 255)
	for cell: int in roads:
		data[cell * 3 + 1] = 255 if roads[cell] == RoadSystem.Kind.DIRT else 0
	var image := Image.create_from_data(_map.size, _map.size, false, Image.FORMAT_RGB8, data)
	if _wear_texture == null or _wear_texture.get_width() != _map.size:
		_wear_texture = ImageTexture.create_from_image(image)
		land_material.set_shader_parameter("wear_map", _wear_texture)
		land_material.set_shader_parameter("region_size", float(_map.size))
	else:
		_wear_texture.update(image)


## Colour of the ground's top in a cell (as TerrainMesher paints it).
func ground_color(x: int, z: int) -> Color:
	var kind := _map.terrain_at(x, z)
	var c := _colors[kind]
	var jitter := 0.95 + 0.1 * RegionGenerator.hash01(_map.world_seed + 99, x, z)
	return Color(c.r * jitter, c.g * jitter, c.b * jitter, _vegetation[kind])


func set_season(value: float) -> void:
	land_material.set_shader_parameter("season", value)
	lit_material.set_shader_parameter("season", value)
	ground_material.set_shader_parameter("season", value)
	tree_material.set_shader_parameter("season", value)
	FieldNode.crop_material().set_shader_parameter("season", value)
	GardenNode.garden_material().set_shader_parameter("season", value)
