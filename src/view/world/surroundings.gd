class_name Surroundings
extends RefCounted
## The land and sea around the region, only to look at: the same shape of the ground in bigger blocks the
## further it is, trees as simple blocks. Ships come from there.

## [size of a block, how far from the region this ring reaches] (m).
const RINGS: Array[Vector2i] = [Vector2i(4, 64), Vector2i(8, 256)]
## One more around big regions, where the camera goes higher.
const FAR_RING := Vector2i(16, 768)
## Around big regions since version 4, whose mountains go on beyond the edge: smaller blocks first.
const FINE_RINGS: Array[Vector2i] = [Vector2i(2, 24), Vector2i(4, 64), Vector2i(8, 256)]
const LEAFY := Color("#5f8f35")
const CONIFER := Color("#3c6340")

## In squares of so many metres, so that what is behind the camera need not be drawn.
const SQUARE := 256.0

## By square.
var grounds: Dictionary[Vector2i, MeshBuilder] = {}
var waters: Dictionary[Vector2i, MeshBuilder] = {}
# those of the block being drawn
var ground: MeshBuilder
var water: MeshBuilder
var _shape: RegionShape
var _colors: Array[Color]
var _vegetation: PackedFloat32Array
var _size: int
var _snow := false


func _init(map: RegionMap, colors: Array[Color], vegetation: PackedFloat32Array) -> void:
	_shape = RegionShape.of(map)
	_colors = colors
	_vegetation = vegetation
	_size = map.size
	_snow = map.version >= 4
	var inner := Rect2i(0, 0, _size, _size)
	var near := FINE_RINGS if _snow and _size > RegionView.STREAM_FROM else RINGS
	for ring: Vector2i in near + ([FAR_RING] if _size > RegionView.STREAM_FROM else []):
		var outer := Rect2i(0, 0, _size, _size).grow(ring.y)
		_ring(ring.x, inner, outer)
		inner = outer


func _ring(block: int, inner: Rect2i, outer: Rect2i) -> void:
	# heights of all blocks first (one more around), then their tops and sides
	@warning_ignore("integer_division")
	var n := outer.size.x / block + 2
	var tops := PackedFloat32Array()
	tops.resize(n * n)
	var seas := PackedFloat32Array()
	seas.resize(n * n)
	var inland := PackedFloat32Array()
	inland.resize(n * n)
	var woods := PackedByteArray()
	woods.resize(n * n)
	@warning_ignore("integer_division")
	var half := block / 2
	var hole := inner.grow(-block)
	for j: int in n:
		for i: int in n:
			var x := outer.position.x + (i - 1) * block
			var z := outer.position.y + (j - 1) * block
			if hole.has_point(Vector2i(x, z)):
				continue
			tops[j * n + i] = snappedf(_shape.height_m(x + half, z + half), RegionMap.HEIGHT_STEP)
			seas[j * n + i] = _shape.sea
			inland[j * n + i] = _shape.inland + half
			woods[j * n + i] = 1 if _shape.wooded(x + half, z + half) else 0
	for j: int in range(1, n - 1):
		for i: int in range(1, n - 1):
			var x := outer.position.x + (i - 1) * block
			var z := outer.position.y + (j - 1) * block
			if inner.has_point(Vector2i(x, z)):
				continue
			_block(x, z, block, tops[j * n + i], seas[j * n + i], inland[j * n + i], woods[j * n + i] == 1,
				[tops[j * n + i + 1], tops[j * n + i - 1], tops[(j + 1) * n + i], tops[(j - 1) * n + i]], inner, outer)


## around: the neighbours' tops in the order of TerrainMesher.NEIGHBOURS.
func _block(x: int, z: int, block: int, top: float, sea: float, inland: float, wooded: bool, around: Array[float], inner: Rect2i, outer: Rect2i) -> void:
	var square := Vector2i(floori(x / SQUARE), floori(z / SQUARE))
	if not grounds.has(square):
		grounds[square] = MeshBuilder.new()
		waters[square] = MeshBuilder.new()
	ground = grounds[square]
	water = waters[square]
	var level := RegionShape.WATER_LEVEL_M
	var kind := RegionMap.MEADOW
	if top < level:
		kind = RegionMap.WATER
	elif top > _shape.rock_from():
		kind = RegionMap.ROCK
	elif inland < 4.0 + block * 0.5 and top < level + 2.5:
		kind = RegionMap.SAND
	elif wooded:
		kind = RegionMap.FOREST
	var r := RegionGenerator.hash01(_shape.world_seed + 99, x, z)
	var base := TerrainMesher.BED if kind == RegionMap.WATER else TerrainMesher.SNOW if _snow and top > CoastShape.SNOW_FROM + 1.5 * r else _colors[kind]
	var jitter := 0.95 + 0.1 * r
	ground.quad(Vector3(x, top, z), Vector3(x + block, top, z), Vector3(x + block, top, z + block), Vector3(x, top, z + block),
		Vector3.UP, Color(base.r * jitter, base.g * jitter, base.b * jitter, _vegetation[kind]))
	var side := TerrainMesher.side_color(kind)
	for k: int in 4:
		var d := TerrainMesher.NEIGHBOURS[k]
		var low := around[k]
		var next := Vector2i(x, z) + d * block
		if inner.has_point(next) or not outer.has_point(next):
			low -= 1.5  # the blocks beyond are of another size: no gaps
		if low >= top:
			continue
		var a := Vector3(x + (block if d.x > 0 else 0), low, z + (block if d.y > 0 else 0))
		var b := a + (Vector3(0, 0, block) if d.x != 0 else Vector3(block, 0, 0))
		ground.quad(a, b, Vector3(b.x, top, b.z), Vector3(a.x, top, a.z), Vector3(d.x, 0, d.y), side)
	if kind == RegionMap.WATER:
		_water(x, z, block, sea)
	elif kind == RegionMap.FOREST and block == 2:
		# as many trees as on the bigger blocks
		if r < 0.25:
			_trees(x, z, 4, top, r * 4.0)
	elif kind == RegionMap.FOREST or (kind == RegionMap.MEADOW and r < 0.06):
		_trees(x, z, block, top, r)


func _water(x: int, z: int, block: int, sea: float) -> void:
	var y := TerrainMesher.WATER_Y
	var from := water.colors.size()
	var corners: Array[Vector2i] = [Vector2i(x, z), Vector2i(x + block, z), Vector2i(x + block, z + block), Vector2i(x, z + block)]
	water.quad(Vector3(x, y, z), Vector3(x + block, y, z), Vector3(x + block, y, z + block), Vector3(x, y, z + block), Vector3.UP, Color.BLACK)
	for i: int in 4:
		# the same values the water shader reads from the map inside the region
		var depth := RegionShape.DEEPEST * 0.95
		var shore := 1.0
		if sea < 40.0:
			depth = RegionShape.WATER_LEVEL_M - _shape.height_m(corners[i].x, corners[i].y)
			shore = 1.0 if sea == 0.0 else _shape.sea / RegionView.SHORE_M
		water.colors[from + i] = Color(clampf(depth / RegionShape.DEEPEST, 0.0, 1.0), clampf(shore, 0.0, 1.0), 0.0, 1.0)


func _trees(x: int, z: int, block: int, top: float, r: float) -> void:
	var conifer := RegionGenerator.hash01(_shape.world_seed + 11, x, z) < 0.3
	crown(ground, _shape.world_seed, x, z, block, top, conifer, 1.0, r)


## The trees of one block of land as two boxes of leaves; full: how much of the block they cover (1 = nearly all).
static func crown(b: MeshBuilder, world_seed: int, x: int, z: int, block: int, top: float, conifer: bool, full := 1.0, r := -1.0) -> void:
	if r < 0.0:
		r = RegionGenerator.hash01(world_seed + 99, x, z)
	var color := CONIFER if conifer else LEAFY
	var shade := 0.85 + 0.3 * RegionGenerator.hash01(world_seed + 23, x, z)
	color = Color(color.r * shade, color.g * shade, color.b * shade, 0.5 if conifer else 1.0)
	var mid := Vector3(x + block * (0.3 + 0.4 * r), top, z + block * (0.3 + 0.4 * RegionGenerator.hash01(world_seed + 25, x, z)))
	# no two alike, or a forest would look like a chessboard
	var other := RegionGenerator.hash01(world_seed + 24, x, z)
	var w := block * lerpf(0.3, 0.46, other) * clampf(sqrt(full), 0.5, 1.0)
	var h := 3.4 + 3.2 * r
	b.box(mid + Vector3(-w, 1.3, -w), mid + Vector3(w, h, w), color)
	b.box(mid + Vector3(-w * 0.6, h, -w * 0.6), mid + Vector3(w * 0.6, h + (3.2 if conifer else 1.5), w * 0.6), color)
