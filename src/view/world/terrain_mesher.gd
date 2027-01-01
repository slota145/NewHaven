class_name TerrainMesher
extends RefCounted
## Builds the meshes of one chunk of a region: ground (cell tops as terraces, sides where a neighbour is
## lower, a skirt at the region edge against gaps) and the surface of the water (coloured by its shader). Each 1 m cell is one quad on top; the 10 cm voxel look comes from the terrain shader.

const EARTH := Color("#6e4a2c")
const CLIFF := Color("#77726b")
const SNOW := Color("#eef2f4")
const MOSS := Color("#6f8a3e")
## Thickness of the layers seen in walls of rock (m).
const LAYER := 0.75
const BED := Color("#c49a64")
## Where people dug: fresh earth, and the bed of a moat.
const DUG := Color("#8a6240")
const MUD := Color("#7f6c4a")
## Surface of the water (m).
const WATER_Y := RegionShape.WATER_LEVEL_M - 0.1
## Bottom of the region block (metres).
const BOTTOM := -12.0
const NEIGHBOURS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## How far the sides at the edge of a chunk go on under the ground when its neighbour may be drawn in bigger blocks (m).
const SKIRT := 2.0
## Level ground is drawn in slabs as big as they get. They overlap by a hair, and walls reach a little into the ground:
## otherwise the sky would sparkle through where the corner of one lies on the edge of another (m).
const OVERLAP := 0.004
const SUNK := 0.02


## colors / vegetation: per terrain kind (RegionMap.TERRAIN_IDS order). skirts: the chunks around may be coarse ones.
## Returns {"ground": MeshBuilder, "water": MeshBuilder}.
static func build_chunk(map: RegionMap, x0: int, z0: int, n: int, colors: Array[Color],
		vegetation: PackedFloat32Array, skirts := false) -> Dictionary:
	var work := Near.new(map, x0, z0, n, colors, vegetation, skirts)
	while not work.rows(n):
		pass
	return {"ground": work.ground, "water": work.water}


## The same chunk seen from far away, in bigger blocks; trees: cells of trees drawn as simple blocks of leaves, by kind
## (none when somebody else draws them). Every side at its edge goes on under the ground, so that no gaps show towards
## chunks in blocks of another size.
static func build_coarse(map: RegionMap, x0: int, z0: int, n: int, block: int, colors: Array[Color],
		vegetation: PackedFloat32Array, trees: Array[PackedInt32Array] = []) -> Dictionary:
	var ground := MeshBuilder.new()
	var water := MeshBuilder.new()
	var step := RegionMap.HEIGHT_STEP
	var size := map.size
	var heights := map.heights
	var terrain := map.terrain
	@warning_ignore("integer_division")
	var wide := n / block
	var tops := PackedFloat32Array()
	tops.resize(wide * wide)
	var kinds := PackedByteArray()
	kinds.resize(wide * wide)
	var wet := false
	var many := PackedInt32Array()
	for j: int in wide:
		for i: int in wide:
			many.clear()
			many.resize(6)
			var land := 0
			var bed := 0
			for z: int in range(z0 + j * block, z0 + (j + 1) * block):
				for cell: int in range(z * size + x0 + i * block, z * size + x0 + (i + 1) * block):
					many[terrain[cell]] += 1
					if terrain[cell] == RegionMap.WATER:
						bed += heights[cell]
					else:
						land += heights[cell]
			var under := many[RegionMap.WATER]
			wet = wet or under > 0
			var kind := RegionMap.WATER
			if under * 2 < block * block:
				kind = RegionMap.MEADOW
				for k: int in RegionMap.WATER:
					if many[k] > many[kind]:
						kind = k
			kinds[j * wide + i] = kind
			tops[j * wide + i] = roundi(bed / float(under)) * step if kind == RegionMap.WATER else roundi(land / float(block * block - under)) * step
	var slabs := Slabs.new(ground, x0, z0, wide, block)
	for j: int in wide:
		for i: int in wide:
			var x := x0 + i * block
			var z := z0 + j * block
			var kind := kinds[j * wide + i]
			var top := tops[j * wide + i]
			var base := colors[kind]
			var look := roundi(top / step) * 8 + kind
			if kind == RegionMap.WATER:
				base = BED
			elif kind == RegionMap.ROCK:
				base = _stone_top(map, x, z, base)
				look += base.to_rgba32() << 24
			slabs.add(i, j, look, top, Color(base.r, base.g, base.b, vegetation[kind]))
			for k: int in 4:
				var d := NEIGHBOURS[k]
				var low := top
				if i + d.x >= 0 and i + d.x < wide and j + d.y >= 0 and j + d.y < wide:
					low = tops[(j + d.y) * wide + i + d.x]
				else:
					# the cells just beyond the edge
					for e: int in block:
						var bx := x + (block if d.x > 0 else -1 if d.x < 0 else e)
						var bz := z + (block if d.y > 0 else -1 if d.y < 0 else e)
						low = minf(low, heights[bz * size + bx] * step if map.in_bounds(bx, bz) else BOTTOM)
					low -= SKIRT
				if low >= top:
					continue
				var a := Vector3(x + (block if d.x > 0 else 0), low, z + (block if d.y > 0 else 0))
				var b := a + (Vector3(0, 0, block) if d.x != 0 else Vector3(block, 0, 0))
				var side := side_color(kind) if kind == RegionMap.ROCK or top - low > 0.6 else Color(base.r * 0.8, base.g * 0.8, base.b * 0.8, 0.0)
				ground.quad(a, b, Vector3(b.x, top, b.z), Vector3(a.x, top, a.z), Vector3(d.x, 0, d.y), side)
		slabs.end_row(j)
	slabs.finish()
	if wet:
		# (no blue: too big for waves)
		water.top(x0, WATER_Y, z0, n, Color(1, 1, 0))
	for kind: int in trees.size():
		var crowns: Dictionary[int, int] = {}
		for cell: int in trees[kind]:
			@warning_ignore("integer_division")
			var at := (cell / size - z0) / block * wide + (cell % size - x0) / block
			crowns[at] = crowns.get(at, 0) + 1
		for at: int in crowns:
			@warning_ignore("integer_division")
			Surroundings.crown(ground, map.world_seed, x0 + at % wide * block, z0 + at / wide * block, block, tops[at],
				kind == RegionMap.TREE_CONIFER, crowns[at] / float(block * block) * 3.0)
	return {"ground": ground, "water": water}


## Bare rock is lighter or darker by whole blocks, and here and there moss grows on it.
static func _stone_top(map: RegionMap, x: int, z: int, c: Color) -> Color:
	var block := RegionGenerator.hash01(map.world_seed + 71, floori(x / 2.0), floori(z / 2.0))
	# high mountains wear snow all year
	if map.version >= 4 and map.height_m(x, z) > CoastShape.SNOW_FROM + 2.0 * block - 1.0:
		return SNOW * (0.95 + 0.05 * block)
	if map.crags[map.index(x, z)] and RegionGenerator.hash01(map.world_seed + 72, floori(x / 2.0), floori(z / 3.0)) < 0.22 and block > 0.2:
		return c.lerp(MOSS, 0.45 + 0.3 * block)
	return c * (0.92 + 0.2 * block)


## A high wall of rock: layers in several greys, broken into blocks.
static func _rock_wall(b: MeshBuilder, map: RegionMap, x: int, z: int, d: Vector2i, low: float, top: float) -> void:
	var y := top
	while y > low + 0.01:
		var layer := floori((y - 0.01) / LAYER)
		var to := maxf(low, layer * LAYER)
		var shade := 0.86 + 0.16 * RegionGenerator.hash01(map.world_seed + 73, layer, 3) \
			+ 0.14 * RegionGenerator.hash01(map.world_seed + 74 + layer, floori(x / 2.0), floori(z / 2.0))
		_side_quad(b, x, z, d, to, y, Color(CLIFF.r * shade, CLIFF.g * shade, CLIFF.b * shade, 0.0))
		y = to


## A vertical face on the d side of cell (x, z) and the next ones, `long` in all, from low to top: a strip of the top
## colour, then earth (or bare rock).
static func _side(b: MeshBuilder, x: int, z: int, d: Vector2i, low: float, top: float, top_color: Color,
		below: Color, long := 1) -> void:
	var strip := maxf(low, top - 0.25)
	var grass := Color(top_color.r * 0.8, top_color.g * 0.8, top_color.b * 0.8, 0.0)
	if strip > low:
		_side_quad(b, x, z, d, strip, top, grass, long)
		_side_quad(b, x, z, d, low - SUNK, strip, below, long)
	else:
		_side_quad(b, x, z, d, low - SUNK, top, grass, long)


static func _side_quad(b: MeshBuilder, x: int, z: int, d: Vector2i, y0: float, y1: float, color: Color, long := 1) -> void:
	var normal := Vector3(d.x, 0, d.y)
	if d.x != 0:
		var fx := x + (1 if d.x > 0 else 0)
		b.quad(Vector3(fx, y0, z), Vector3(fx, y0, z + long), Vector3(fx, y1, z + long), Vector3(fx, y1, z), normal, color)
	else:
		var fz := z + (1 if d.y > 0 else 0)
		b.quad(Vector3(x, y0, fz), Vector3(x + long, y0, fz), Vector3(x + long, y1, fz), Vector3(x, y1, fz), normal, color)


## Colour of the ground's side under the top layer.
static func side_color(kind: int) -> Color:
	var c := CLIFF if kind == RegionMap.ROCK else EARTH
	return Color(c.r * 0.9, c.g * 0.9, c.b * 0.9, 0.0)


## Joins squares of the same height and look, given row by row, into slabs.
class Slabs:
	extends RefCounted
	var _to: MeshBuilder
	var _corner: Vector2
	var _side: float
	# the run being read
	var _from := -1
	var _end := -1
	var _look := 0
	var _y := 0.0
	var _color := Color.BLACK
	# slabs that may still grow, by the square they start at: end of the run, first row, row after the last one
	var _ends := PackedInt32Array()
	var _first := PackedInt32Array()
	var _after := PackedInt32Array()
	var _looks := PackedInt64Array()
	var _ys := PackedFloat32Array()
	var _colors := PackedColorArray()

	func _init(to: MeshBuilder, x0: int, z0: int, n: int, side: float) -> void:
		_to = to
		_corner = Vector2(x0, z0)
		_side = side
		_ends.resize(n)
		_first.resize(n)
		_after.resize(n)
		_looks.resize(n)
		_ys.resize(n)
		_colors.resize(n)

	func add(i: int, row: int, look: int, y: float, color: Color) -> void:
		if _from >= 0 and look == _look:
			_end = i + 1
			return
		if _from >= 0:
			_close(row)
		_from = i
		_end = i + 1
		_look = look
		_y = y
		_color = color

	func end_row(row: int) -> void:
		if _from >= 0:
			_close(row)
		_from = -1

	func _close(row: int) -> void:
		var i := _from
		if _ends[i] == _end and _after[i] == row and _looks[i] == _look:
			_after[i] = row + 1
			return
		_draw(i)
		_ends[i] = _end
		_first[i] = row
		_after[i] = row + 1
		_looks[i] = _look
		_ys[i] = _y
		_colors[i] = _color

	func _draw(i: int) -> void:
		if _ends[i] > 0:
			var hair := Vector2.ONE * OVERLAP
			_to.level(_corner + Vector2(i, _first[i]) * _side - hair, _corner + Vector2(_ends[i], _after[i]) * _side + hair, _ys[i], _colors[i])
			_ends[i] = 0

	func finish() -> void:
		for i: int in _ends.size():
			_draw(i)


## Joins the sides of neighbouring cells of the same height into long walls.
class Walls:
	extends RefCounted
	var _to: MeshBuilder
	var _x0: int
	var _n: int
	var _tops: Array[Color] = []
	var _below: Array[Color] = []
	# growing walls: those facing east and west by direction and column, then one each facing south and north
	var _at := PackedInt32Array()
	var _long := PackedInt32Array()
	var _row := PackedInt32Array()
	var _low := PackedFloat32Array()
	var _top := PackedFloat32Array()
	var _kind := PackedByteArray()

	func _init(to: MeshBuilder, x0: int, n: int, colors: Array[Color]) -> void:
		_to = to
		_x0 = x0
		_n = n
		for kind: int in colors.size():
			_tops.append(BED if kind == RegionMap.WATER else colors[kind])
			_below.append(TerrainMesher.side_color(kind))
		_at.resize(n * 2 + 2)
		_long.resize(n * 2 + 2)
		_row.resize(n * 2 + 2)
		_low.resize(n * 2 + 2)
		_top.resize(n * 2 + 2)
		_kind.resize(n * 2 + 2)

	## k: which of NEIGHBOURS the side faces.
	func add(k: int, x: int, z: int, low: float, top: float, kind: int) -> void:
		var i := k * _n + x - _x0 if k < 2 else _n * 2 + k - 2
		var at := z if k < 2 else x
		if _long[i] > 0:
			if _at[i] + _long[i] == at and _low[i] == low and _top[i] == top and _kind[i] == kind:
				_long[i] += 1
				return
			_draw(i)
		_at[i] = at
		_long[i] = 1
		_row[i] = x if k < 2 else z
		_low[i] = low
		_top[i] = top
		_kind[i] = kind

	func _draw(i: int) -> void:
		if _long[i] == 0:
			return
		@warning_ignore("integer_division")
		var k := i / _n if i < _n * 2 else 2 + i - _n * 2
		TerrainMesher._side(_to, _row[i] if k < 2 else _at[i], _at[i] if k < 2 else _row[i], NEIGHBOURS[k], _low[i], _top[i],
			_tops[_kind[i]], _below[_kind[i]], _long[i])
		_long[i] = 0

	func end_row() -> void:
		_draw(_n * 2)
		_draw(_n * 2 + 1)

	func finish() -> void:
		for i: int in _long.size():
			_draw(i)


## A chunk drawn cell by cell, some rows at a time.
class Near:
	extends RefCounted
	var ground := MeshBuilder.new()
	var water := MeshBuilder.new()
	var _map: RegionMap
	var _x0: int
	var _z0: int
	var _n: int
	var _next: int
	var _colors: Array[Color]
	var _vegetation: PackedFloat32Array
	var _skirts: bool
	var _slabs: Slabs
	var _walls: Walls

	func _init(map: RegionMap, x0: int, z0: int, n: int, colors: Array[Color], vegetation: PackedFloat32Array, skirts: bool) -> void:
		_map = map
		_x0 = x0
		_z0 = z0
		_n = n
		_next = z0
		_colors = colors
		_vegetation = vegetation
		_skirts = skirts
		_slabs = Slabs.new(ground, x0, z0, n, 1)
		_walls = Walls.new(ground, x0, n, colors)

	## Works out so many more rows. True when all are done.
	func rows(many: int) -> bool:
		# (locals are much faster)
		var map := _map
		var x0 := _x0
		var z0 := _z0
		var colors := _colors
		var vegetation := _vegetation
		var skirts := _skirts
		var slabs := _slabs
		var walls := _walls
		var step := RegionMap.HEIGHT_STEP
		var size := map.size
		var heights := map.heights
		var terrain := map.terrain
		var x1 := mini(x0 + _n, size)
		var z1 := mini(z0 + _n, size)
		var from := _next
		_next = mini(from + many, z1)
		for z: int in range(from, _next):
			for x: int in range(x0, x1):
				var cell := z * size + x
				var kind := terrain[cell]
				var h := heights[cell]
				var top := h * step
				var base := colors[kind]
				# (the shader makes every cell a little lighter or darker)
				var look := h * 8 + kind
				if kind == RegionMap.WATER:
					base = MUD if map.bare.has(cell) else BED
					look += int(base == MUD) << 24
					water.top(x, WATER_Y, z, 1.0, Color.WHITE)
				elif kind == RegionMap.SAND and map.bare.has(cell):
					base = DUG
					look += 1 << 24
				elif kind == RegionMap.ROCK:
					base = TerrainMesher._stone_top(map, x, z, base)
					look += base.to_rgba32() << 24
				slabs.add(x - x0, z - z0, look, top, Color(base.r, base.g, base.b, vegetation[kind]))
				# in the order of NEIGHBOURS
				for k: int in 4:
					var edge := false
					var outside := false
					var next := cell
					if k == 0:
						edge = x == x1 - 1
						outside = x == size - 1
						next += 1
					elif k == 1:
						edge = x == x0
						outside = x == 0
						next -= 1
					elif k == 2:
						edge = z == z1 - 1
						outside = z == size - 1
						next += size
					else:
						edge = z == z0
						outside = z == 0
						next -= size
					var low := BOTTOM
					if not outside:
						if edge and skirts:
							low = mini(heights[next], h) * step - SKIRT
						elif heights[next] >= h:
							continue
						else:
							low = heights[next] * step
					if low < top:
						if kind == RegionMap.ROCK:
							if top - low > 1.0:
								TerrainMesher._rock_wall(ground, map, x, z, NEIGHBOURS[k], low, top)
							else:
								TerrainMesher._side(ground, x, z, NEIGHBOURS[k], low, top, base, TerrainMesher.side_color(kind))
						elif base == DUG or base == MUD:
							TerrainMesher._side(ground, x, z, NEIGHBOURS[k], low, top, base, TerrainMesher.side_color(kind))
						else:
							walls.add(k, x, z, low, top, kind)
			slabs.end_row(z - z0)
			walls.end_row()
		if _next < z1:
			return false
		slabs.finish()
		walls.finish()
		return true
