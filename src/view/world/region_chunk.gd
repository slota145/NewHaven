class_name RegionChunk
extends RefCounted
## One 32 × 32 m piece of a region as RegionView draws it: close to the camera cell by cell with whole trees, further away
## in bigger blocks. Its meshes are worked out beside the main thread (Job).

## How it is drawn: NEAR = every cell, MIDDLE = blocks of 2 m with simple trees, FAR = blocks of 4 m, trees as crowns.
enum { NEAR, MIDDLE, FAR }
const BLOCKS: Array[int] = [1, 2, 4]

var key := Vector2i.ZERO
## Its trees as RegionGenerator planted them, by kind.
var planted: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
## The nodes of each way of drawing (empty = not made), and what is shown now (-1 = nothing yet).
var nodes: Array[Array] = [[], [], []]
var shown := -1
## A settlement stands here: always drawn in full, for its houses and roads lie on the real ground.
var kept := false
## Goes up when the ground or the trees change; what was worked out for an older one is thrown away.
var version := 0
## The trees of NEAR and MIDDLE, and the version they show.
var trees: Node3D
var trees_of := -1


## Meshes worked out for one chunk.
class Job:
	extends RefCounted
	var chunk: RegionChunk
	var way := NEAR
	var version := 0
	var map: RegionMap
	var colors: Array[Color]
	var vegetation: PackedFloat32Array
	var skirts := false
	## Trees that stand now, by kind (sorted out on the main thread: the lists of felled ones may change meanwhile).
	var standing: Array[PackedInt32Array] = []
	var with_trees := false
	var meshes := {}
	## For MultiMesh.buffer, by kind.
	var trees: Array[PackedFloat32Array] = []

	func run() -> void:
		if way == NEAR:
			meshes = TerrainMesher.build_chunk(map, chunk.key.x, chunk.key.y, RegionView.CHUNK, colors, vegetation, skirts)
		else:
			var crowns: Array[PackedInt32Array] = []
			if way == FAR:
				crowns = standing
			meshes = TerrainMesher.build_coarse(map, chunk.key.x, chunk.key.y, RegionView.CHUNK, BLOCKS[way], colors, vegetation, crowns)
		if with_trees:
			for cells: PackedInt32Array in standing:
				trees.append(RegionChunk.tree_buffer(map, cells))


## Where the trees stand and how they are tinted, as MultiMesh wants it.
static func tree_buffer(map: RegionMap, cells: PackedInt32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(cells.size() * 16)
	var i := 0
	for cell: int in cells:
		var t := FellingView.tree_at(map, cell)
		var b := t.basis
		var c := FellingView.tint_at(map, cell)
		for v: float in [b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, c.r, c.g, c.b, c.a]:
			out[i] = v
			i += 1
	return out


func distance_to(at: Vector2) -> float:
	return at.distance_to(at.clamp(Vector2(key), Vector2(key) + Vector2.ONE * RegionView.CHUNK))
