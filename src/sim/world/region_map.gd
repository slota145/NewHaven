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
## RegionShape version it was generated with.
var version := 0
## Which site of CoastSites it shows (since version 4; -1 = none).
var site := -1
## Where the settlers make their camp, or near it.
var heart := Vector2.ZERO
## Height in HEIGHT_STEP units, per cell; the deep sea bed is below 0.
var heights := PackedInt32Array()
## Index into TERRAIN_IDS, per cell.
var terrain := PackedByteArray()
## 1 where a big rock stands (regions since version 3): too steep to climb, but quarries can be cut into it.
var crags := PackedByteArray()
## Cells below this height (in steps) are under water.
var water_level: int
## Trees: cell index and kind (parallel arrays).
var tree_cells := PackedInt32Array()
var tree_kinds := PackedByteArray()
## Trees of the older, thicker woods that gave way to bigger ones (in order of the cells, like the trees).
var thinned_cells := PackedInt32Array()
var thinned_kinds := PackedByteArray()
## Trees cut down or cleared for buildings (cell index -> true). Saved with the game: the region itself is
## generated again from the seed, then these changes are applied.
var removed_trees: Dictionary[int, bool] = {}
## Ground changed by the game (cell index -> height in steps), e.g. dug out under buildings. Saved like
## removed_trees.
var height_edits: Dictionary[int, int] = {}
## Where people dug: no grass, only earth, and a muddy bed under water (kept by MoatSystem).
var bare: Dictionary[int, bool] = {}


func _init(p_world_seed: int = 0, p_size: int = 0) -> void:
	world_seed = p_world_seed
	size = p_size
	heights.resize(size * size)
	terrain.resize(size * size)
	crags.resize(size * size)


func index(x: int, z: int) -> int:
	return z * size + x


func in_bounds(x: int, z: int) -> bool:
	return x >= 0 and z >= 0 and x < size and z < size


func height(x: int, z: int) -> int:
	return heights[index(x, z)]


## Height of the ground top in metres (outside the map: the nearest edge cell).
func height_m(x: int, z: int) -> float:
	return heights[index(clampi(x, 0, size - 1), clampi(z, 0, size - 1))] * HEIGHT_STEP


## Height of the ground or of the water over it (m).
func surface_m(x: int, z: int) -> float:
	return maxf(height_m(x, z), water_level_m())


func terrain_at(x: int, z: int) -> int:
	return terrain[index(x, z)]


func terrain_id(x: int, z: int) -> StringName:
	return TERRAIN_IDS[terrain[index(x, z)]]


func is_water(x: int, z: int) -> bool:
	return terrain[index(x, z)] == WATER


func water_level_m() -> float:
	return water_level * HEIGHT_STEP


## A big rock still stands there (nobody has cut it away).
func is_crag(cell: int) -> bool:
	return crags[cell] != 0 and not height_edits.has(cell)


## How many cells of each terrain kind (for tests and the debug panel).
func terrain_counts() -> PackedInt32Array:
	var counts := PackedInt32Array()
	counts.resize(TERRAIN_IDS.size())
	for t: int in terrain:
		counts[t] += 1
	return counts


func has_tree(cell: int) -> bool:
	return _tree_lookup().has(cell) and not removed_trees.has(cell)


## Removes the trees inside a rectangle of cells; returns the cells that had a tree.
func remove_trees_in(rect: Rect2i) -> PackedInt32Array:
	return remove_trees_on(FieldPlan.rect_cells(rect, size))


func remove_trees_on(cells: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var lookup := _tree_lookup()
	for cell: int in cells:
		if lookup.has(cell) and not removed_trees.has(cell):
			removed_trees[cell] = true
			out.append(cell)
	return out


## Sets the ground height of a cell (and remembers it for the save).
func set_height(x: int, z: int, value: int) -> void:
	var cell := index(x, z)
	heights[cell] = value
	height_edits[cell] = heights[cell]


## Lowest and highest ground (in steps) inside a rectangle.
func height_range(rect: Rect2i) -> Vector2i:
	var lo := 1 << 20
	var hi := -lo
	for z: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var h := height(x, z)
			lo = mini(lo, h)
			hi = maxi(hi, h)
	return Vector2i(lo, hi)


var _lookup: Dictionary[int, int] = {}
## Trees people planted (cell -> kind), saved with the game, and what kind grew there before (-1 = none).
var added_trees: Dictionary[int, int] = {}
var _wild: Dictionary[int, int] = {}


## Kind of the tree in the cell, also of one that was cut.
func kind_of(cell: int) -> int:
	var t: int = _tree_lookup().get(cell, -1)
	return tree_kinds[t] if t >= 0 else TREE_LEAFY


## Somebody planted a tree there.
func set_tree(cell: int, kind: int) -> void:
	var t: int = _tree_lookup().get(cell, -1)
	if not _wild.has(cell):
		_wild[cell] = tree_kinds[t] if t >= 0 else -1
	if t >= 0:
		tree_kinds[t] = kind
	else:
		_lookup[cell] = tree_cells.size()
		tree_cells.append(cell)
		tree_kinds.append(kind)
	added_trees[cell] = kind


## Brings a tree of the old, thick woods back: somebody had grown fond of it.
func keep_old_tree(cell: int) -> void:
	var i := thinned_cells.bsearch(cell)
	if i < thinned_cells.size() and thinned_cells[i] == cell and not added_trees.has(cell):
		set_tree(cell, thinned_kinds[i])


## Only the trees nobody planted (before a saved game is read).
func forget_planted() -> void:
	var n := tree_cells.size()
	for cell: int in _wild:
		if _wild[cell] >= 0:
			tree_kinds[_tree_lookup()[cell]] = _wild[cell]
		else:
			n -= 1
	tree_cells.resize(n)  # the new ones are the last
	tree_kinds.resize(n)
	_wild.clear()
	added_trees.clear()
	_lookup.clear()


func _tree_lookup() -> Dictionary[int, int]:
	if _lookup.size() != tree_cells.size():
		_lookup.clear()
		for t: int in tree_cells.size():
			_lookup[tree_cells[t]] = t
	return _lookup


## The sea (or a lake as wide) is within r metres of a rectangle. A river is water only along two directions.
func sea_within(rect: Rect2i, r: int) -> bool:
	var all := rect.grow(r)
	for z: int in range(all.position.y, all.end.y, 2):
		for x: int in range(all.position.x, all.end.x, 2):
			if in_bounds(x, z) and is_water(x, z) and _wide_water(x, z):
				return true
	return false


func _wide_water(x: int, z: int) -> bool:
	var ways := 0
	for d: Vector2i in PathGrid.NEIGHBOURS:
		var wet := true
		for k: int in [6, 12, 20] as Array[int]:
			var p := Vector2i(x, z) + d * k
			# beyond the southern edge of the map there is nothing but the sea
			wet = wet and (p.y >= size or in_bounds(p.x, p.y) and is_water(p.x, p.y))
		ways += 1 if wet else 0
	return ways >= 3
