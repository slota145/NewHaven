class_name RegionGenerator
extends RefCounted
## Builds a RegionMap from a world_seed (a pure function: the same world_seed always gives the same region).
## The prototype region: rolling hills, a sea coast along the south edge with a sandy beach and a bay,
## a river flowing from the north edge into the sea, forests, marshes in wet lowlands, rocky hilltops,
## and trees. Later the continent map passes the biome and features of the region (ARCHITECTURE.md, 8).

const STEP := RegionMap.HEIGHT_STEP


## version: see RegionShape; games keep the one they started with.
static func generate(world_seed: int, size: int, version: int = RegionShape.LATEST) -> RegionMap:
	var map := RegionMap.new(world_seed, size)
	map.version = version
	map.water_level = roundi(RegionShape.WATER_LEVEL_M / STEP)
	var shape := RegionShape.new(world_seed, size, version)
	var forest := RegionShape.noise(world_seed + 2, 0.035, 3)
	var moisture := RegionShape.noise(world_seed + 3, 0.05, 2)
	var sea := PackedFloat32Array()  # > 0: how far into the sea (m)
	sea.resize(size * size)
	var stony := PackedByteArray()
	stony.resize(size * size)
	var by_rock := PackedByteArray()
	by_rock.resize(size * size)
	for z: int in size:
		var river := shape.river_x(z)
		var half := shape.river_half(z)
		for x: int in size:
			var i := z * size + x
			map.heights[i] = roundi(shape.height_m(x, z, river, half) / STEP)
			sea[i] = shape.sea
			stony[i] = 1 if shape.on_crag or shape.on_rubble else 0
			by_rock[i] = 1 if shape.by_rock else 0
			map.crags[i] = 1 if shape.on_crag and version >= 3 else 0

	# terrain kinds
	for z: int in size:
		for x: int in size:
			var i := z * size + x
			var h: int = map.heights[i]
			var kind := RegionMap.MEADOW
			if h < map.water_level:
				kind = RegionMap.WATER
			elif sea[i] == 0.0 and h <= map.water_level + 3 and _near_sea(map, sea, x, z, 4):
				kind = RegionMap.SAND
			elif stony[i] or h * STEP > 6.3 or _steepness(map, x, z) >= 4:
				kind = RegionMap.ROCK
			elif h <= map.water_level + 3 and moisture.get_noise_2d(x, z) > 0.2 and not _near_sea(map, sea, x, z, 10):
				kind = RegionMap.MARSH
			elif forest.get_noise_2d(x, z) > 0.12:
				kind = RegionMap.FOREST
			map.terrain[i] = kind

	# trees: dense in forests, a few on meadows; conifers on higher ground
	for z: int in size:
		for x: int in size:
			var kind: int = map.terrain[z * size + x]
			var chance := 0.0
			if kind == RegionMap.FOREST:
				chance = 0.32
			elif kind == RegionMap.MEADOW:
				chance = 0.012
			elif kind == RegionMap.MARSH:
				chance = 0.03
			if by_rock[z * size + x]:
				chance *= 0.15
			if chance > 0.0 and hash01(world_seed, x, z) < chance:
				map.tree_cells.append(z * size + x)
				var high := map.height(x, z) * STEP > 5.0
				var conifer := hash01(world_seed + 11, x, z) < (0.7 if high else 0.25)
				map.tree_kinds.append(RegionMap.TREE_CONIFER if conifer else RegionMap.TREE_LEAFY)
	return map


## Biggest height difference (in steps) to a neighbour.
static func _steepness(map: RegionMap, x: int, z: int) -> int:
	var h := map.height(x, z)
	var most := 0
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if map.in_bounds(x + d.x, z + d.y):
			most = maxi(most, absi(h - map.height(x + d.x, z + d.y)))
	return most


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
