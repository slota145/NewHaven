class_name RegionMap
extends RefCounted
## The ground of one region on the 1 m grid (decisions D1, D2, D12): height and terrain kind per cell,
## the water level and the trees. Generated from a seed by RegionGenerator; read by the simulation
## (building, paths) and by the view. Cells are indexed i = z * size + x.

## Height unit: 0.25 m (terraces in the voxel style).
const HEIGHT_STEP := 0.25
## Terrain kinds stored per cell, as indices into this list (ids of TerrainDef).
const TERRAIN_IDS: Array[StringName] = [&"meadow", &"forest", &"sand", &"rock", &"marsh", &"water"]
enum { MEADOW, FOREST, SAND, ROCK, MARSH, WATER }
## Tree kinds.
enum { TREE_LEAFY, TREE_CONIFER }

var world_seed: int
var size: int
## Height in HEIGHT_STEP units, per cell.
var heights := PackedByteArray()
## Index into TERRAIN_IDS, per cell.
var terrain := PackedByteArray()
## Cells below this height (in steps) are under water.
var water_level: int
## Trees: cell index and kind (parallel arrays).
var tree_cells := PackedInt32Array()
var tree_kinds := PackedByteArray()


func _init(p_world_seed: int = 0, p_size: int = 0) -> void:
	world_seed = p_world_seed
	size = p_size
	heights.resize(size * size)
	terrain.resize(size * size)


func index(x: int, z: int) -> int:
	return z * size + x


func in_bounds(x: int, z: int) -> bool:
	return x >= 0 and z >= 0 and x < size and z < size


func height(x: int, z: int) -> int:
	return heights[index(x, z)]


## Height of the ground top in metres (outside the map: the nearest edge cell).
func height_m(x: int, z: int) -> float:
	return heights[index(clampi(x, 0, size - 1), clampi(z, 0, size - 1))] * HEIGHT_STEP


func terrain_at(x: int, z: int) -> int:
	return terrain[index(x, z)]


func terrain_id(x: int, z: int) -> StringName:
	return TERRAIN_IDS[terrain[index(x, z)]]


func is_water(x: int, z: int) -> bool:
	return terrain[index(x, z)] == WATER


func water_level_m() -> float:
	return water_level * HEIGHT_STEP


## How many cells of each terrain kind (for tests and the debug panel).
func terrain_counts() -> PackedInt32Array:
	var counts := PackedInt32Array()
	counts.resize(TERRAIN_IDS.size())
	for t: int in terrain:
		counts[t] += 1
	return counts
