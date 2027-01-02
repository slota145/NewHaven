class_name RegionGenerator
extends RefCounted
## Builds a RegionMap from a world_seed (a pure function: the same world_seed always gives the same region).
## The prototype region: rolling hills, a sea coast along the south edge with a sandy beach and a bay,
## a river flowing from the north edge into the sea, forests, marshes in wet lowlands, rocky hilltops,
## and trees. Later the continent map passes the biome and features of the region (ARCHITECTURE.md, 8).

const STEP := RegionMap.HEIGHT_STEP


## version: see RegionShape; games keep the one they started with.
static func generate(world_seed: int, size: int, version: int = RegionShape.LATEST, site: int = GameSetup.NOWHERE) -> RegionMap:
	var map := RegionMap.new(world_seed, size)
	map.version = version
	map.water_level = roundi(RegionShape.WATER_LEVEL_M / STEP)
	var shape := RegionShape.make(world_seed, size, version, site)
	map.heart = shape.camp()
	if shape is CoastShape:
		map.site = (shape as CoastShape).site
		_coast(map, shape as CoastShape)
		return map
	var forest := RegionShape.noise(world_seed + 2, 0.035, 3)
	var moisture := RegionShape.noise(world_seed + 3, 0.05, 2)
	# worked on as local arrays: much faster than reaching into the map for every cell
	var heights := PackedInt32Array()
	heights.resize(size * size)
	var crags := PackedByteArray()
	crags.resize(size * size)
	var sea := PackedFloat32Array()  # > 0: how far into the sea (m)
	sea.resize(size * size)
	var stony := PackedByteArray()
	stony.resize(size * size)
	var by_rock := PackedByteArray()
	by_rock.resize(size * size)
	for z: int in size:
		if z % 16 == 0:
			LoadProgress.part(0.5 * z / size, 0.5 * (z + 16) / size)
		shape.begin_row(z)
		for x: int in size:
			var i := z * size + x
			heights[i] = roundi(shape.height_in_row(x, z) / STEP)
			sea[i] = shape.sea
			if shape.on_crag:
				stony[i] = 1
				crags[i] = 1 if version >= 3 else 0
			elif shape.on_rubble:
				stony[i] = 1
			if shape.by_rock:
				by_rock[i] = 1
	map.heights = heights
	map.crags = crags

	# terrain kinds, and trees: dense in forests, a few on meadows; conifers on higher ground
	var terrain := PackedByteArray()
	terrain.resize(size * size)
	var water_level := map.water_level
	var rocky := floori(6.3 / STEP) + 1
	for z: int in size:
		if z % 16 == 0:
			LoadProgress.part(0.5 + 0.25 * z / size, 0.5 + 0.25 * (z + 16) / size)
		for x: int in size:
			var i := z * size + x
			var h := heights[i]
			if h < water_level:
				terrain[i] = RegionMap.WATER
				continue
			var kind := RegionMap.MEADOW
			var low := h <= water_level + 3
			if low and sea[i] == 0.0 and _near_sea(map, sea, x, z, 4):
				kind = RegionMap.SAND
			elif stony[i] or h >= rocky or x > 0 and absi(h - heights[i - 1]) >= 4 or x < size - 1 and absi(h - heights[i + 1]) >= 4 \
					or z > 0 and absi(h - heights[i - size]) >= 4 or z < size - 1 and absi(h - heights[i + size]) >= 4:
				kind = RegionMap.ROCK
			elif low and moisture.get_noise_2d(x, z) > 0.2 and not _near_sea(map, sea, x, z, 10):
				kind = RegionMap.MARSH
			elif forest.get_noise_2d(x, z) > 0.12:
				kind = RegionMap.FOREST
			terrain[i] = kind
			var chance := 0.0
			if kind == RegionMap.FOREST:
				chance = 0.32
			elif kind == RegionMap.MEADOW:
				chance = 0.012
			elif kind == RegionMap.MARSH:
				chance = 0.03
			if by_rock[i]:
				chance *= 0.15
			if chance > 0.0 and hash01(world_seed, x, z) < chance:
				map.tree_cells.append(i)
				var conifer := hash01(world_seed + 11, x, z) < (0.7 if h * STEP > 5.0 else 0.25)
				map.tree_kinds.append(RegionMap.TREE_CONIFER if conifer else RegionMap.TREE_LEAFY)
	map.terrain = terrain
	_thin(map)
	return map


## The land since version 4: the shape itself knows how far the shore and the woods are.
static func _coast(map: RegionMap, shape: CoastShape) -> void:
	var size := map.size
	var world_seed := map.world_seed
	var moisture := RegionShape.noise(world_seed + 3, 0.05, 2)
	var heights := PackedInt32Array()
	heights.resize(size * size)
	var crags := PackedByteArray()
	crags.resize(size * size)
	var terrain := PackedByteArray()
	terrain.resize(size * size)
	var chances := PackedFloat32Array()
	chances.resize(size * size)
	var water_level := map.water_level
	for z: int in size:
		if z % 16 == 0:
			LoadProgress.part(0.6 * z / size, 0.6 * (z + 16) / size)
		shape.begin_row(z)
		for x: int in size:
			var i := z * size + x
			var h := roundi(shape.height_in_row(x, z) / STEP)
			heights[i] = h
			if h < water_level:
				terrain[i] = RegionMap.WATER
				continue
			var kind := RegionMap.MEADOW
			var low := h <= water_level + 3
			if shape.on_crag or shape.on_rubble:
				kind = RegionMap.ROCK
				crags[i] = 1 if shape.on_crag else 0
			elif low and shape.inland < 4.5 and shape.cliff < 0.5:
				kind = RegionMap.SAND
			elif low and shape.inland > 12.0 and (shape.fresh < 60.0 and moisture.get_noise_2d(x, z) > 0.26 or shape.fresh < 6.0 and moisture.get_noise_2d(x, z) > 0.05):
				kind = RegionMap.MARSH
			elif shape.wood > 0.12:
				kind = RegionMap.FOREST
			terrain[i] = kind
			var chance := 0.0
			if kind == RegionMap.FOREST:
				# thick in the middle, loose at the edge
				chance = 0.2 + minf((shape.wood - 0.12) * 0.8, 0.16)
			elif kind == RegionMap.MEADOW:
				chance = 0.012
			elif kind == RegionMap.MARSH:
				chance = 0.03
			if shape.by_rock:
				chance *= 0.15
			chances[i] = chance
	map.heights = heights
	map.crags = crags
	var rocky := roundi(CoastShape.ROCK_FROM / STEP)
	for z: int in size:
		if z % 16 == 0:
			LoadProgress.part(0.6 + 0.15 * z / size, 0.6 + 0.15 * (z + 16) / size)
		for x: int in size:
			var i := z * size + x
			var h := heights[i]
			if terrain[i] == RegionMap.WATER or terrain[i] == RegionMap.ROCK:
				continue
			# steep ground and mountain tops are bare
			if h >= rocky + (hash01(world_seed + 12, floori(x / 2.0), floori(z / 2.0)) - 0.5) * 12.0 or x > 0 and absi(h - heights[i - 1]) >= 4 or x < size - 1 and absi(h - heights[i + 1]) >= 4 \
					or z > 0 and absi(h - heights[i - size]) >= 4 or z < size - 1 and absi(h - heights[i + size]) >= 4:
				terrain[i] = RegionMap.ROCK
				continue
			if chances[i] > 0.0 and hash01(world_seed, x, z) < chances[i]:
				map.tree_cells.append(i)
				var conifer := hash01(world_seed + 11, x, z) < clampf(0.12 + (h * STEP - 3.5) * 0.16, 0.12, 0.95)
				map.tree_kinds.append(RegionMap.TREE_CONIFER if conifer else RegionMap.TREE_LEAFY)
	map.terrain = terrain
	_thin(map)


## Trees have grown big, so fewer of them make a wood: of neighbours only one stays. So no two stand side by side, and one
## can walk everywhere between them. This goes for old games too; what was there once: RegionMap.thinned_cells.
static func _thin(map: RegionMap) -> void:
	var size := map.size
	var marks := PackedByteArray()
	marks.resize(size * size)
	var n := map.tree_cells.size()
	for i: int in n:
		var cell := map.tree_cells[i]
		marks[cell] = 1 + ((cell * 40503 + (cell ^ map.world_seed) * 30011) >> 4) % 255
	var cells := PackedInt32Array()
	var kinds := PackedByteArray()
	var last := size - 1
	for i: int in n:
		var cell := map.tree_cells[i]
		var own := marks[cell]
		var x := cell % size
		# before it in the list only a greater mark wins, behind it an equal one does too
		if x > 0 and marks[cell - 1] > own or x < last and marks[cell + 1] >= own \
				or cell >= size and (marks[cell - size] > own or x > 0 and marks[cell - size - 1] > own or x < last and marks[cell - size + 1] > own) \
				or cell < size * last and (marks[cell + size] >= own or x > 0 and marks[cell + size - 1] >= own or x < last and marks[cell + size + 1] >= own):
			map.thinned_cells.append(cell)
			map.thinned_kinds.append(map.tree_kinds[i])
		else:
			cells.append(cell)
			kinds.append(map.tree_kinds[i])
	map.tree_cells = cells
	map.tree_kinds = kinds


## Whether the sea is within r cells: straight south, in newer regions (with bays) also to the sides.
static func _near_sea(map: RegionMap, sea: PackedFloat32Array, x: int, z: int, r: int) -> bool:
	for d: int in range(1, r + 1):
		if z + d < map.size and map.height(x, z + d) < map.water_level \
				and (z + d > map.size * 0.6 if map.version < 2 else sea[map.index(x, z + d)] > 0.0):
			return true
		if map.version >= 2:
			if x + d < map.size and sea[map.index(x + d, z)] > 0.0:
				return true
			if x >= d and sea[map.index(x - d, z)] > 0.0:
				return true
	return false


## Deterministic 0..1 value for a cell (no shared RNG state, so order of calls does not matter).
static func hash01(world_seed: int, x: int, z: int) -> float:
	var h := (world_seed * 374761393 + x * 668265263 + z * 2147483647) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	h = h ^ (h >> 16)
	return float(h & 0xffffff) / float(0x1000000)
