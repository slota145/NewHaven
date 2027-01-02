class_name RegionView
extends Node3D
## Draws a RegionMap: ground and water meshes in 32 × 32 m chunks and the trees as MultiMeshes per chunk. Small regions are
## drawn in full. In big ones only the land around the camera and the settlement is; further away it is made of bigger
## blocks (RegionChunk), and as the camera moves the chunks are worked out anew, a little in every frame. (Not on a thread:
## on phones scripts on two threads slow each other down several times.)

const CHUNK := 32
## Regions bigger than this (m) are drawn in full only around the camera.
const STREAM_FROM := 256
## Chunks nearer than this to the place the camera looks at are drawn NEAR (from close by, and from high above, where single
## cells are hardly seen) and MIDDLE (m, the same two); they are swapped back only when they are SLACK further away.
const NEAR_M := Vector2(125.0, 40.0)
const MIDDLE_M := Vector2(230.0, 300.0)
const SLACK := 24.0
## From further away than this trees throw the shadows of simpler ones (m); closer again by a tenth, whole ones.
const SIMPLE_SHADOWS_FROM := 70.0
## Time of a frame for working out chunks, and when many wait (us).
const BUDGET_USEC := 1500
const HURRY_USEC := 2500
const MANY := 16
## So many wait that coarse land would come close to the camera: then as much time as before.
const FLOOD := 120
const FLOOD_USEC := 4000
## Chunks looked over in one frame.
const SCAN := 160
## The camera went so far: time to look at the chunks again (m).
const LOOK_AGAIN := 8.0
## The water shader knows the way to the shore up to this far (m).
const SHORE_M := 8.0
## What it is told of the depth of moats: too little for waves and surf.
const CALM := 6
const TERRAIN_SHADER := preload("res://assets/shaders/terrain.gdshader")
const WATER_SHADER := preload("res://assets/shaders/water.gdshader")

## Shared materials (the environment view sets the season on them).
var ground_material := ShaderMaterial.new()
var tree_material := ShaderMaterial.new()
var _holes: Shader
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
var _simple_trees: Array[ArrayMesh] = []
var _shades: Array[ArrayMesh] = []
var _simple_shadows := false
var _colors: Array[Color] = []
var _vegetation := PackedFloat32Array()
## By their origin.
var _chunks: Dictionary[Vector2i, RegionChunk] = {}
var _stream := false
var rig: CameraRig
var _looked_at := Vector2.INF
var _near := NEAR_M.x
var _middle := MIDDLE_M.x
## Looking over the chunks for a new place of the camera goes on for a few frames: the next one (-1 = not now), and those
## found so far that have to be drawn another way.
var _scan := -1
var _found: Array[Array] = []
var _seen_from := Vector2.ZERO
var _all: Array[RegionChunk] = []
## Chunks to work out: [chunk, way], the nearest last; and the one being worked out now.
var _waiting: Array[Array] = []
var _job: RegionChunk.Job
## Where the ways to the shore are known from (show_sea).
var _shore := PackedFloat32Array()
var _sea := PackedByteArray()
var _dug := Rect2i()
var _dug_wait := 0.0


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
	begin(map, terrain_defs)
	var start := Vector2.ONE * map.size * 0.5
	for chunk: RegionChunk in _chunks.values():
		first_look(chunk, start)
	show_sea()
	if around:
		add_surroundings(Surroundings.new(map, _colors, _vegetation))


# The same in pieces, for the loading screen: begin, first_look for every chunk, show_sea, add_surroundings.

func begin(map: RegionMap, terrain_defs: Dictionary[StringName, TerrainDef]) -> void:
	_job = null
	_scan = -1
	for child: Node in get_children():
		child.queue_free()
	_chunks.clear()
	_waiting.clear()
	triangles = 0
	chunks = 0
	_colors.clear()
	_vegetation = PackedFloat32Array()
	for id: StringName in RegionMap.TERRAIN_IDS:
		var def: TerrainDef = terrain_defs.get(id)
		_colors.append(def.color if def else Color.MAGENTA)
		_vegetation.append(def.vegetation if def else 0.0)
	_map = map
	Waves.begin(map.size)
	Waves.join(water_material)
	_stream = map.size > STREAM_FROM
	_puddles.clear()
	_shore.clear()
	_trees = Node3D.new()
	_trees.name = "Trees"
	add_child(_trees)
	_tree_meshes = [TreeMeshes.leafy(), TreeMeshes.conifer()]
	_simple_trees = [TreeMeshes.simple(RegionMap.TREE_LEAFY), TreeMeshes.simple(RegionMap.TREE_CONIFER)]
	_shades = [TreeMeshes.shade(RegionMap.TREE_LEAFY), TreeMeshes.shade(RegionMap.TREE_CONIFER)]
	for z: int in range(0, map.size, CHUNK):
		for x: int in range(0, map.size, CHUNK):
			var chunk := RegionChunk.new()
			chunk.key = Vector2i(x, z)
			_chunks[chunk.key] = chunk
			chunks += 1
	_all.assign(_chunks.values())
	for i: int in map.tree_cells.size():
		_chunks[_chunk_of(map.tree_cells[i])].planted[map.tree_kinds[i]].append(map.tree_cells[i])


func chunk_list() -> Array[RegionChunk]:
	return _chunks.values()


## Draws a chunk for the first time, as it is seen from the place.
func first_look(chunk: RegionChunk, from: Vector2) -> void:
	if _stream:
		# what is far is always there: something to show until the rest is worked out
		_make(chunk, RegionChunk.FAR)
	var way := _way_for(chunk, from)
	if chunk.nodes[way].is_empty():
		_make(chunk, way)
	_show(chunk, way)


func surroundings() -> Surroundings:
	return Surroundings.new(_map, _colors, _vegetation)


func add_surroundings(far: Surroundings) -> void:
	for square: Vector2i in far.grounds:
		_add_mesh(far.grounds[square], ground_material, false)
		_add_mesh(far.waters[square], water_material, false)


## Houses or roads stand on these cells: their chunks are always drawn in full.
func keep_near(cells: PackedInt32Array) -> void:
	if not _stream:
		return
	for cell: int in cells:
		var chunk := _chunks[_chunk_of(cell)]
		if not chunk.kept:
			chunk.kept = true
			_looked_at = Vector2.INF


func keep_near_rect(rect: Rect2i) -> void:
	for chunk: RegionChunk in _in_rect(rect):
		chunk.kept = true
	_looked_at = Vector2.INF


## Builds again the chunks touching the rectangle of cells (and their neighbours' side faces).
func rebuild_area(rect: Rect2i) -> void:
	var grown := rect.grow(1)
	if not _puddles.is_empty():
		_find_puddles(grown)
	for chunk: RegionChunk in _in_rect(grown):
		if _stream:
			chunk.kept = true
			_looked_at = Vector2.INF
		_refresh(chunk)


## People dig there: drawn soon, one chunk at a time.
func dig_area(rect: Rect2i) -> void:
	_dug = rect if _dug.size == Vector2i.ZERO else _dug.merge(rect)


func _show_dug(delta: float) -> void:
	_dug_wait -= delta
	if _dug.size == Vector2i.ZERO or _dug_wait > 0.0:
		return
	_dug_wait = 0.3
	var rect := _dug
	_dug = Rect2i()
	rebuild_area(rect)


func _in_rect(rect: Rect2i) -> Array[RegionChunk]:
	var out: Array[RegionChunk] = []
	var c0 := Vector2i(floori(rect.position.x / float(CHUNK)), floori(rect.position.y / float(CHUNK))) * CHUNK
	for z: int in range(maxi(c0.y, 0), mini(rect.end.y, _map.size), CHUNK):
		for x: int in range(maxi(c0.x, 0), mini(rect.end.x, _map.size), CHUNK):
			out.append(_chunks[Vector2i(x, z)])
	return out


## The ground of the chunk changed: what is shown is made again at once, the rest when it is needed.
func _refresh(chunk: RegionChunk) -> void:
	chunk.version += 1
	for way: int in chunk.nodes.size():
		if way != chunk.shown:
			_drop(chunk, way)
	if chunk.shown >= 0:
		_make(chunk, chunk.shown)


## Draws the trees again: all of them, or only the chunks holding the given cells (cut or grown trees).
func rebuild_trees(cells := PackedInt32Array()) -> void:
	var some: Dictionary[Vector2i, bool] = {}
	for cell: int in cells:
		some[_chunk_of(cell)] = true
		if _map.added_trees.has(cell):
			# somebody planted it, perhaps another kind than grew there
			var kind := _map.added_trees[cell]
			var here := _chunks[_chunk_of(cell)]
			var other := here.planted[1 - kind].find(cell)
			if other >= 0:
				here.planted[1 - kind].remove_at(other)
			if not here.planted[kind].has(cell):
				here.planted[kind].append(cell)
	for key: Vector2i in (some if not some.is_empty() else _chunks):
		var chunk := _chunks[key]
		chunk.version += 1
		if chunk.shown == RegionChunk.FAR:
			_make(chunk, RegionChunk.FAR)
		else:
			_drop(chunk, RegionChunk.FAR)
			_plant(chunk, _buffers(chunk))


@warning_ignore("integer_division")
func _chunk_of(cell: int) -> Vector2i:
	return Vector2i((cell % _map.size) / CHUNK * CHUNK, (cell / _map.size) / CHUNK * CHUNK)


# --- near and far -------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	Waves.roll()
	_show_dug(delta)
	if rig == null:
		return
	_look_at_shadows()
	if not _stream:
		return
	var at := Vector2(rig.target.x, rig.target.z)
	if _scan < 0 and (at.distance_to(_looked_at) > LOOK_AGAIN or absf(_near_m() - _near) > LOOK_AGAIN):
		_look_from(at)
	var from := Time.get_ticks_usec()
	if _scan >= 0:
		_look_over(SCAN)
	if _job == null and _waiting.is_empty():
		return
	var until := from + (FLOOD_USEC if _waiting.size() > FLOOD else HURRY_USEC if _waiting.size() > MANY else BUDGET_USEC)
	while Time.get_ticks_usec() < until:
		if _job:
			if _job.step():
				# sending it to the graphics card takes its time as well: enough for this frame
				_finish_job()
				if _waiting.size() < FLOOD:
					break
		elif _waiting.is_empty():
			break
		else:
			var next: Array = _waiting.pop_back()
			var chunk: RegionChunk = next[0]
			var way: int = next[1]
			if chunk.nodes[way].is_empty():
				_job = _job_for(chunk, way)
			else:
				_show(chunk, way)


func _look_at_shadows() -> void:
	var simple := rig.distance > SIMPLE_SHADOWS_FROM * (0.9 if _simple_shadows else 1.0)
	if simple == _simple_shadows:
		return
	_simple_shadows = simple
	for chunk: RegionChunk in _chunks.values():
		_cast(chunk)


## While somebody walks through the wood the crowns between the camera and them get holes. Only then: leaving out pixels
## costs a phone much of its speed.
func see_through(on: bool) -> void:
	if on and _holes == null:
		_holes = Shader.new()
		_holes.code = TERRAIN_SHADER.code.replace("shader_type spatial;", "shader_type spatial;\n#define HOLES")
	tree_material.shader = _holes if on else TERRAIN_SHADER


func look_through(eye: Vector3, who: Vector3, room := 1.15) -> void:
	tree_material.set_shader_parameter("room", room)
	tree_material.set_shader_parameter("eye", eye)
	tree_material.set_shader_parameter("who", who)


## Works out everything that waits at once (pictures, tests, after loading).
func settle() -> void:
	if rig == null:
		return
	_look_at_shadows()
	if not _stream:
		return
	_job = null
	_look(Vector2(rig.target.x, rig.target.z))
	while not _waiting.is_empty():
		var next: Array = _waiting.pop_back()
		var chunk: RegionChunk = next[0]
		var way: int = next[1]
		if chunk.nodes[way].is_empty():
			_make(chunk, way)
		_show(chunk, way)


func _near_m() -> float:
	return lerpf(NEAR_M.x, NEAR_M.y, smoothstep(50.0, 200.0, rig.distance)) if rig else NEAR_M.x


func _look(at: Vector2) -> void:
	_look_from(at)
	_look_over(_all.size())


func _look_from(at: Vector2) -> void:
	_looked_at = at
	_near = _near_m()
	_middle = lerpf(MIDDLE_M.x, MIDDLE_M.y, smoothstep(120.0, 250.0, rig.distance)) if rig else MIDDLE_M.y
	_scan = 0
	_seen_from = at
	_found.clear()


## Looks over so many more chunks; after the last one the new list counts.
func _look_over(many: int) -> void:
	var end := mini(_scan + many, _all.size())
	for i: int in range(_scan, end):
		var chunk := _all[i]
		var way := _way_for(chunk, _seen_from)
		if way != chunk.shown:
			_found.append([chunk, way, chunk.distance_to(_seen_from)])
	_scan = end
	if end < _all.size():
		return
	_scan = -1
	_found.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	_waiting = _found
	_found = []


func _way_for(chunk: RegionChunk, at: Vector2) -> int:
	if not _stream or chunk.kept:
		return RegionChunk.NEAR
	var d := chunk.distance_to(at)
	if d < _near + (SLACK if chunk.shown == RegionChunk.NEAR else 0.0):
		return RegionChunk.NEAR
	if d < _middle + (SLACK if chunk.shown == RegionChunk.MIDDLE else 0.0):
		return RegionChunk.MIDDLE
	return RegionChunk.FAR


func _job_for(chunk: RegionChunk, way: int) -> RegionChunk.Job:
	var job := RegionChunk.Job.new()
	job.chunk = chunk
	job.way = way
	job.version = chunk.version
	job.map = _map
	job.colors = _colors
	job.vegetation = _vegetation
	job.skirts = _stream
	job.with_trees = way != RegionChunk.FAR and (chunk.trees == null or chunk.trees_of != chunk.version)
	if way == RegionChunk.FAR or job.with_trees:
		job.standing = _standing(chunk)
	return job


func _finish_job() -> void:
	var job := _job
	_job = null
	if job.version != job.chunk.version:  # the ground changed meanwhile: once more
		_looked_at = Vector2.INF
	elif job.way == _way_for(job.chunk, _looked_at):  # and the camera is not elsewhere by now
		_put(job)
		_show(job.chunk, job.way)


## Works out the chunk now.
func _make(chunk: RegionChunk, way: int) -> void:
	var job := _job_for(chunk, way)
	job.run()
	_put(job)


func _put(job: RegionChunk.Job) -> void:
	var chunk := job.chunk
	_drop(chunk, job.way)
	for node: MeshInstance3D in [_add_mesh(job.meshes["ground"], land_material, job.way != RegionChunk.FAR),
			_add_mesh(job.meshes["water"], water_material, false)]:
		if node:
			node.visible = chunk.shown == job.way
			chunk.nodes[job.way].append(node)
	if job.with_trees:
		_plant(chunk, job.trees)


## Shows the chunk that way. What it does not need any more is let go, but for the far one.
func _show(chunk: RegionChunk, way: int) -> void:
	chunk.shown = way
	for w: int in chunk.nodes.size():
		if w == way:
			for node: Node3D in chunk.nodes[w]:
				node.visible = true
		elif w == RegionChunk.FAR or w == RegionChunk.MIDDLE and way == RegionChunk.NEAR:
			for node: Node3D in chunk.nodes[w]:
				node.visible = false
		else:
			_drop(chunk, w)
	if way == RegionChunk.FAR:
		_drop_trees(chunk)
	else:
		_dress(chunk)


func _drop(chunk: RegionChunk, way: int) -> void:
	for node: MeshInstance3D in chunk.nodes[way]:
		triangles -= int(node.mesh.get_meta("triangles", 0))
		node.free()
	chunk.nodes[way].clear()


# --- trees --------------------------------------------------------------------------------------------------

## The trees of the chunk nobody has felled and nobody else draws, by kind.
func _standing(chunk: RegionChunk) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	for cells: PackedInt32Array in chunk.planted:
		var left := PackedInt32Array()
		for cell: int in cells:
			if not _map.removed_trees.has(cell) and not left_out.has(cell):
				left.append(cell)
		out.append(left)
	return out


func _buffers(chunk: RegionChunk) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	for cells: PackedInt32Array in _standing(chunk):
		out.append(RegionChunk.tree_buffer(_map, cells))
	return out


func _plant(chunk: RegionChunk, buffers: Array[PackedFloat32Array]) -> void:
	_drop_trees(chunk)
	chunk.trees = Node3D.new()
	chunk.trees_of = chunk.version
	_trees.add_child(chunk.trees)
	for kind: int in buffers.size():
		if buffers[kind].is_empty():
			continue
		for shade: bool in [false, true]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = _shades[kind] if shade else _tree_meshes[kind]
			@warning_ignore("integer_division")
			mm.instance_count = buffers[kind].size() / 16
			mm.buffer = buffers[kind]
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.material_override = tree_material
			node.set_meta("kind", kind)
			node.set_meta("shade", shade)
			chunk.trees.add_child(node)
	_dress(chunk)


## Who throws the shadows of the chunk's trees: they themselves, or simpler ones nobody sees.
func _cast(chunk: RegionChunk) -> void:
	if chunk.trees == null:
		return
	var simple := _simple_shadows and chunk.shown != RegionChunk.MIDDLE
	for node: MultiMeshInstance3D in chunk.trees.get_children():
		if node.get_meta("shade"):
			node.visible = simple
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		else:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if simple else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Whole trees close by, simple ones further away.
func _dress(chunk: RegionChunk) -> void:
	if chunk.trees == null:
		return
	triangles -= int(chunk.trees.get_meta("triangles", 0))
	var sum := 0
	for node: MultiMeshInstance3D in chunk.trees.get_children():
		if node.get_meta("shade"):
			continue
		var kind: int = node.get_meta("kind")
		var mesh := _simple_trees[kind] if chunk.shown == RegionChunk.MIDDLE else _tree_meshes[kind]
		if node.multimesh.mesh != mesh:
			node.multimesh.mesh = mesh
		@warning_ignore("integer_division")
		sum += node.multimesh.instance_count * mesh.surface_get_array_index_len(0) / 3
	chunk.trees.set_meta("triangles", sum)
	triangles += sum
	_cast(chunk)


func _drop_trees(chunk: RegionChunk) -> void:
	if chunk.trees:
		triangles -= int(chunk.trees.get_meta("triangles", 0))
		chunk.trees.free()
		chunk.trees = null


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


# --- water, puddles, paths ----------------------------------------------------------------------------------

## Tells the water shader how deep every cell is and how far from the shore or a quay (RoadSystem.kinds).
## cells: only quays on these were built or removed.
func show_sea(roads: Dictionary[int, int] = {}, cells := PackedInt32Array()) -> void:
	work_out_sea(roads, cells)
	put_sea()


## The slow part, which may run beside the main thread.
func work_out_sea(roads: Dictionary[int, int] = {}, cells := PackedInt32Array()) -> void:
	var size := _map.size
	var area := Rect2i(0, 0, size, size)
	var first := _shore.is_empty() or cells.is_empty()
	# what is further from them than the shader looks stays as it is
	var reach := ceili(SHORE_M) + 1
	if first:
		_shore.resize(size * size)
		_sea.resize(size * size * 2)
	else:
		@warning_ignore("integer_division")
		area = Rect2i(Vector2i(cells[0] % size, cells[0] / size), Vector2i.ONE)
		for cell: int in cells:
			@warning_ignore("integer_division")
			var p := Vector2i(cell % size, cell / size)
			area = area.expand(p).expand(p + Vector2i.ONE)
		area = area.grow(reach).intersection(Rect2i(0, 0, size, size))
	# (works on a local array: much faster)
	var way := _shore
	_shore = PackedFloat32Array()
	var terrain := _map.terrain
	var far := SHORE_M + 2.0
	for z: int in range(area.position.y, area.end.y):
		for i: int in range(z * size + area.position.x, z * size + area.end.x):
			way[i] = far if terrain[i] == RegionMap.WATER else 0.0
	for cell: int in roads:
		@warning_ignore("integer_division")
		if RoadSystem.is_quay(roads[cell]) and (first or area.has_point(Vector2i(cell % size, cell / size))):
			way[cell] = 0.0
	# two sweeps: the way through the neighbours already known (those around the area count as well)
	for z: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var i := z * size + x
			var best := way[i]
			if best == 0.0:
				continue
			if x > 0:
				best = minf(best, way[i - 1] + 1.0)
			if z > 0:
				best = minf(best, way[i - size] + 1.0)
				if x > 0:
					best = minf(best, way[i - size - 1] + 1.41)
				if x < size - 1:
					best = minf(best, way[i - size + 1] + 1.41)
			way[i] = best
	for z: int in range(area.end.y - 1, area.position.y - 1, -1):
		for x: int in range(area.end.x - 1, area.position.x - 1, -1):
			var i := z * size + x
			var best := way[i]
			if best == 0.0:
				continue
			if x < size - 1:
				best = minf(best, way[i + 1] + 1.0)
			if z < size - 1:
				best = minf(best, way[i + size] + 1.0)
				if x < size - 1:
					best = minf(best, way[i + size + 1] + 1.41)
				if x > 0:
					best = minf(best, way[i + size - 1] + 1.41)
			way[i] = best
	_shore = way
	var data := _sea
	_sea = PackedByteArray()
	var heights := _map.heights
	var calm := _map.bare
	for z: int in range(area.position.y, area.end.y):
		for i: int in range(z * size + area.position.x, z * size + area.end.x):
			var depth := (_map.water_level - heights[i]) * RegionMap.HEIGHT_STEP
			data[i * 2] = clampi(roundi(depth / RegionShape.DEEPEST * 255.0), 0, 255)
			data[i * 2 + 1] = clampi(roundi(way[i] / SHORE_M * 255.0), 0, 255)
			if calm.has(i) and depth > 0.0:
				# no surf and no waves in a moat, only a thin edge
				data[i * 2] = CALM
				data[i * 2 + 1] = clampi(roundi((way[i] + 0.3) / SHORE_M * 255.0), 0, 255)
	_sea = data


func put_sea() -> void:
	var image := Image.create_from_data(_map.size, _map.size, false, Image.FORMAT_RG8, _sea)
	if _sea_texture and _sea_texture.get_width() == _map.size:
		_sea_texture.update(image)
	else:
		_sea_texture = ImageTexture.create_from_image(image)
	Waves.know(_sea, _map.size, _sea_texture)


## The slow part of the first show_wear, ahead of time; may run beside the main thread.
func work_out_puddles() -> void:
	_find_puddles(Rect2i(0, 0, _map.size, _map.size))


## Water gathers on level ground: nowhere beside a lower cell, most of all in hollows.
func _find_puddles(rect: Rect2i) -> void:
	var size := _map.size
	if _puddles.is_empty():
		_puddles.resize(size * size * 3)
	var out := _puddles
	_puddles = PackedByteArray()
	var heights := _map.heights
	var terrain := _map.terrain
	var noise := FastNoiseLite.new()
	noise.seed = _map.world_seed + 31
	noise.frequency = 0.11
	for z: int in range(maxi(rect.position.y, 1), mini(rect.end.y, size - 1)):
		for x: int in range(maxi(rect.position.x, 1), mini(rect.end.x, size - 1)):
			var i := z * size + x
			var much := 0.5 + 0.75 * noise.get_noise_2d(x, z)
			if much > 0.35 and terrain[i] != RegionMap.WATER:
				var high := heights[i]
				for n: int in [i - size - 1, i - size, i - size + 1, i - 1, i + 1, i + size - 1, i + size, i + size + 1]:
					if heights[n] < high or terrain[n] == RegionMap.WATER:
						much = 0.0
						break
					if heights[n] > high:
						much += 0.02
			else:
				much = 0.0
			out[i * 3 + 2] = clampi(roundi(much * 255.0), 0, 255)
	_puddles = out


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


## How hard a storm blows, 0..1.
func set_gale(gale: float) -> void:
	Waves.blow(gale)
	for m: ShaderMaterial in [tree_material, FieldNode.crop_material()]:
		m.set_shader_parameter("gale", gale)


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


## Colour of the ground's top in a cell (as the shader shows it, more or less).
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
