class_name TreeMeshes
extends RefCounted
## Blocky voxel trees in the style of the concepts (docs/STYLE_GUIDE.md): a leafy tree with a round
## block crown and a conifer of stacked blocks. Vertex alpha tells the season shader what is foliage.

const TRUNK := Color("#5a3a22")
const LEAFY := Color("#5c7f2c")
const CONIFER := Color("#2f4a2c")


## Boxes of the crowns [low corner, high corner], from the lowest up.
const LEAFY_CROWN: Array[Array] = [
	[Vector3(-0.9, 1.3, -0.9), Vector3(0.9, 2.7, 0.9)], [Vector3(-1.2, 1.6, -0.6), Vector3(1.2, 2.4, 0.6)],
	[Vector3(-0.6, 1.6, -1.2), Vector3(0.6, 2.4, 1.2)], [Vector3(-0.6, 2.7, -0.6), Vector3(0.6, 3.2, 0.6)]]
const CONIFER_WIDTHS: Array[float] = [1.1, 0.85, 0.6, 0.35, 0.15]
const WOOD := Color("#ddb98a", 0.0)


static func leafy() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(Vector3(-0.15, 0.0, -0.15), Vector3(0.15, 1.5, 0.15), Color(TRUNK, 0.0))
	for box: Array in LEAFY_CROWN:
		b.box(box[0], box[1], Color(LEAFY, 1.0), box[1].y < 3.0)
	return b.build()


static func conifer() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(Vector3(-0.15, 0.0, -0.15), Vector3(0.15, 1.0, 0.15), Color(TRUNK, 0.0))
	for i: int in CONIFER_WIDTHS.size():
		var box := _crown_box(RegionMap.TREE_CONIFER, i)
		b.box(box[0], box[1], Color(CONIFER, 0.5), true)
	return b.build()


## Trees of every kind (RegionMap.TREE_LEAFY, TREE_CONIFER) seen from far away: two blocks.
static func simple(kind: int) -> ArrayMesh:
	var b := MeshBuilder.new()
	if kind == RegionMap.TREE_LEAFY:
		b.box(Vector3(-0.95, 1.2, -0.95), Vector3(0.95, 2.6, 0.95), Color(LEAFY, 1.0))
		b.box(Vector3(-0.6, 2.6, -0.6), Vector3(0.6, 3.2, 0.6), Color(LEAFY, 1.0))
	else:
		b.box(Vector3(-0.95, 0.8, -0.95), Vector3(0.95, 2.3, 0.95), Color(CONIFER, 0.5))
		b.box(Vector3(-0.5, 2.3, -0.5), Vector3(0.5, 4.4, 0.5), Color(CONIFER, 0.5))
	return b.build()


## What throws the shadow of a tree when one looks from high above: a few blocks hidden inside its crown.
static func shade(kind: int) -> ArrayMesh:
	var b := MeshBuilder.new()
	if kind == RegionMap.TREE_LEAFY:
		b.box(Vector3(-0.86, 1.36, -0.86), Vector3(0.86, 2.66, 0.86), Color.BLACK)
		b.box(Vector3(-0.56, 2.66, -0.56), Vector3(0.56, 3.14, 0.56), Color.BLACK)
	else:
		b.box(Vector3(-1.05, 0.85, -1.05), Vector3(1.05, 1.55, 1.05), Color.BLACK)
		b.box(Vector3(-0.8, 1.55, -0.8), Vector3(0.8, 2.3, 0.8), Color.BLACK)
		b.box(Vector3(-0.32, 2.3, -0.32), Vector3(0.32, 3.8, 0.32), Color.BLACK)
	return b.build()


# --- a tree in pieces (FellingView): everything is measured from the top of the stump ------------------------------

static func crown_count(kind: int) -> int:
	return LEAFY_CROWN.size() if kind == RegionMap.TREE_LEAFY else CONIFER_WIDTHS.size()


static func _crown_box(kind: int, i: int) -> Array:
	if kind == RegionMap.TREE_LEAFY:
		return LEAFY_CROWN[i]
	var w := CONIFER_WIDTHS[i]
	var y := 0.8 + i * 0.75
	return [Vector3(-w, y, -w), Vector3(w, y + 0.8, w)]


static func crown_middle(kind: int, i: int) -> Vector3:
	var box := _crown_box(kind, i)
	return ((box[0] as Vector3) + (box[1] as Vector3)) * 0.5 - Vector3(0, FellingView.STUMP, 0)


## One box of a crown around its middle.
static func crown(kind: int, i: int) -> ArrayMesh:
	var b := MeshBuilder.new()
	var box := _crown_box(kind, i)
	var half := ((box[1] as Vector3) - (box[0] as Vector3)) * 0.5
	b.box(-half, half, Color(LEAFY, 1.0) if kind == RegionMap.TREE_LEAFY else Color(CONIFER, 0.5), true)
	return b.build()


## A piece of the trunk upwards from its lower end, pale where it is cut.
static func log_piece(long: float) -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(Vector3(-0.15, 0.0, -0.15), Vector3(0.15, long, 0.15), Color(TRUNK, 0.0), true)
	b.box(Vector3(-0.12, -0.012, -0.12), Vector3(0.12, long + 0.012, 0.12), WOOD, true)
	return b.build()


static func stump() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(Vector3(-0.15, 0.0, -0.15), Vector3(0.15, FellingView.STUMP - 0.05, 0.15), Color(TRUNK, 0.0))
	b.box(Vector3(-0.19, 0.0, -0.12), Vector3(0.19, 0.12, 0.12), Color(TRUNK, 0.0))
	b.box(Vector3(-0.12, 0.0, -0.12), Vector3(0.12, FellingView.STUMP - 0.03, 0.12), WOOD)
	b.box(Vector3(-0.05, 0.0, -0.05), Vector3(0.05, FellingView.STUMP - 0.022, 0.05), Color("#b98f5e", 0.0))
	return b.build()


static func notch() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(Vector3.ONE * -0.5, Vector3.ONE * 0.5, Color("#efd3a4", 0.0), true)
	return b.build()
