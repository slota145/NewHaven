class_name RegionGenerator
extends RefCounted
## Builds a RegionMap from a world_seed (a pure function: the same world_seed always gives the same region).
## The prototype region: rolling hills, a sea coast along the south edge with a sandy beach,
## a river flowing from the north edge into the sea, forests, marshes in wet lowlands, rocky hilltops,
## and trees. Later the continent map passes the biome and features of the region (ARCHITECTURE.md, 8).

const WATER_LEVEL_M := 2.0
const STEP := RegionMap.HEIGHT_STEP


static func generate(world_seed: int, size: int) -> RegionMap:
	var map := RegionMap.new(world_seed, size)
	map.water_level = roundi(WATER_LEVEL_M / STEP)
	var hills := _noise(world_seed, 0.018, 4)
	var detail := _noise(world_seed + 1, 0.08, 2)
	var forest := _noise(world_seed + 2, 0.035, 3)
	var moisture := _noise(world_seed + 3, 0.05, 2)
	var shore := _noise(world_seed + 4, 0.03, 2)
	var meander := _noise(world_seed + 5, 0.02, 2)
	var phase := hash01(world_seed, 7, 7) * TAU
	var n := float(size)

	# heights in metres
	var h_m := PackedFloat32Array()
	h_m.resize(size * size)
	var sea_depth := PackedFloat32Array()  # > 0: how far into the sea (m)
	sea_depth.resize(size * size)
	for z: int in size:
		var river_x := n * 0.55 + n * 0.12 * sin(z * 0.045 + phase) + 10.0 * meander.get_noise_1d(z)
		var river_w := 2.5 + 1.5 * (0.5 + 0.5 * meander.get_noise_1d(z + 500.0))
		for x: int in size:
			var i := z * size + x
			var hill := 0.5 + 0.5 * hills.get_noise_2d(x, z)
			var h := 2.6 + 5.5 * pow(hill, 1.6) + 0.35 * detail.get_noise_2d(x, z)
			# coast: the south edge is the sea
			var coast_z := n * (0.80 + 0.06 * shore.get_noise_1d(x))
			var inland := coast_z - z  # > 0 on land
			if inland < 0.0:
				sea_depth[i] = -inland
				h = WATER_LEVEL_M - clampf(0.4 - inland * 0.18, 0.4, 3.5)
			elif inland < 10.0:
				h = lerpf(WATER_LEVEL_M + 0.25, h, smoothstep(0.0, 10.0, inland))
			# river, with banks sloping down to it
			var d := absf(x - river_x)
			if inland > -2.0:
				if d < river_w:
					h = minf(h, WATER_LEVEL_M - 0.6 - 0.3 * (1.0 - d / river_w))
				elif d < river_w + 5.0:
					h = minf(h, lerpf(WATER_LEVEL_M + 0.25, h, (d - river_w) / 5.0))
			h_m[i] = h

	for i: int in size * size:
		map.heights[i] = clampi(roundi(h_m[i] / STEP), 0, 255)

	# terrain kinds
	for z: int in size:
		for x: int in size:
			var i := z * size + x
			var h: int = map.heights[i]
			var kind := RegionMap.MEADOW
			if h < map.water_level:
				kind = RegionMap.WATER
			elif sea_depth[i] == 0.0 and _near_sea(map, x, z, 4) and h <= map.water_level + 3:
				kind = RegionMap.SAND
			elif h * STEP > 6.3 or _steepness(map, x, z) >= 4:
				kind = RegionMap.ROCK
			elif h <= map.water_level + 3 and moisture.get_noise_2d(x, z) > 0.2 and not _near_sea(map, x, z, 10):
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
			if chance > 0.0 and hash01(world_seed, x, z) < chance:
				map.tree_cells.append(z * size + x)
				var high := map.height(x, z) * STEP > 5.0
				var conifer := hash01(world_seed + 11, x, z) < (0.7 if high else 0.25)
				map.tree_kinds.append(RegionMap.TREE_CONIFER if conifer else RegionMap.TREE_LEAFY)
	return map


static func _noise(world_seed: int, frequency: float, octaves: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = world_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = octaves
	return noise


## Biggest height difference (in steps) to a neighbour.
static func _steepness(map: RegionMap, x: int, z: int) -> int:
	var h := map.height(x, z)
	var most := 0
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if map.in_bounds(x + d.x, z + d.y):
			most = maxi(most, absi(h - map.height(x + d.x, z + d.y)))
	return most


## Whether the sea (water at the south) is within r cells straight south.
static func _near_sea(map: RegionMap, x: int, z: int, r: int) -> bool:
	for dz: int in range(1, r + 1):
		if z + dz >= map.size:
			return false
		if map.height(x, z + dz) < map.water_level and z + dz > map.size * 0.6:
			return true
	return false


## Deterministic 0..1 value for a cell (no shared RNG state, so order of calls does not matter).
static func hash01(world_seed: int, x: int, z: int) -> float:
	var h := (world_seed * 374761393 + x * 668265263 + z * 2147483647) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	h = h ^ (h >> 16)
	return float(h & 0xffffff) / float(0x1000000)
