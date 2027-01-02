class_name TreeMeshes
extends RefCounted
## Blocky voxel trees in the style of the concepts (docs/STYLE_GUIDE.md): a leafy tree with a round
## block crown and a conifer of stacked blocks. Vertex alpha tells the season shader what is foliage.

const TRUNK := Color("#5a3a22")
const LEAFY := Color("#5c7f2c")
const CONIFER := Color("#2f4a2c")


## Half the thickness of a trunk, and how high the crowns begin: people walk about under the leaves.
const THICK := 0.2
const LEAVES := 2.3
const NEEDLES := 1.25
## Tops of the crowns before scaling, by kind.
const TOPS: Array[float] = [5.1, 6.7]
## Boxes of the crowns [low corner, high corner], from the lowest up.
const LEAFY_CROWN: Array[Array] = [
	[Vector3(-1.3, LEAVES, -1.25), Vector3(-0.2, 3.3, -0.2)], [Vector3(0.2, LEAVES + 0.05, 0.2), Vector3(1.25, 3.4, 1.3)],
	[Vector3(0.6, 2.65, -1.05), Vector3(1.65, 3.75, 0.55)], [Vector3(-0.85, 2.7, 0.6), Vector3(0.75, 3.85, 1.65)],
	[Vector3(-1.65, 2.85, -0.7), Vector3(-0.6, 3.95, 0.85)], [Vector3(-0.6, 3.0, -1.65), Vector3(0.95, 4.1, -0.6)],
	[Vector3(-1.05, 2.5, -1.05), Vector3(1.05, 4.5, 1.05)], [Vector3(-0.95, 4.0, -0.6), Vector3(0.55, 4.85, 0.95)],
	[Vector3(-0.35, 4.4, -0.85), Vector3(0.85, 5.1, 0.35)]]
## Some lumps of leaves are lighter, from below to the top.
const LIGHT: Array[float] = [0.86, 0.9, 1.03, 0.95, 1.0, 0.92, 0.97, 1.06, 1.12]
const CONIFER_WIDTHS: Array[float] = [1.45, 1.2, 0.95, 0.7, 0.45, 0.2]
const LAYER := 0.9
const WOOD := Color("#ddb98a", 0.0)


static func leafy() -> ArrayMesh:
	var b := MeshBuilder.new()
	_trunk(b, LEAVES + 0.2)
	for i: int in LEAFY_CROWN.size():
		b.box(LEAFY_CROWN[i][0], LEAFY_CROWN[i][1], _leaves(RegionMap.TREE_LEAFY, i), LEAFY_CROWN[i][0].y < 4.0)
	return b.build()


static func _trunk(b: MeshBuilder, high: float) -> void:
	b.box(Vector3(-THICK, 0.0, -THICK), Vector3(THICK, high, THICK), Color(TRUNK, 0.0))
	# roots
	b.box(Vector3(-THICK - 0.07, 0.0, -0.12), Vector3(THICK + 0.07, 0.16, 0.12), Color(TRUNK, 0.0))
	b.box(Vector3(-0.12, 0.0, -THICK - 0.07), Vector3(0.12, 0.16, THICK + 0.07), Color(TRUNK, 0.0))


static func conifer() -> ArrayMesh:
	var b := MeshBuilder.new()
	_trunk(b, NEEDLES + 0.2)
	for i: int in CONIFER_WIDTHS.size():
		var box := _crown_box(RegionMap.TREE_CONIFER, i)
		b.box(box[0], box[1], _leaves(RegionMap.TREE_CONIFER, i), true)
	return b.build()


static func _leaves(kind: int, i: int) -> Color:
	var c := LEAFY if kind == RegionMap.TREE_LEAFY else CONIFER
	var light := LIGHT[i] if kind == RegionMap.TREE_LEAFY else 0.94 + 0.04 * i
	return Color(c.r * light, c.g * light, c.b * light, 1.0 if kind == RegionMap.TREE_LEAFY else 0.5)


## Trees of every kind (RegionMap.TREE_LEAFY, TREE_CONIFER) seen from far away: two blocks.
static func simple(kind: int) -> ArrayMesh:
	var b := MeshBuilder.new()
	if kind == RegionMap.TREE_LEAFY:
		b.box(Vector3(-1.27, 2.0, -1.27), Vector3(1.27, 4.2, 1.27), Color(LEAFY, 1.0))
		b.box(Vector3(-0.8, 4.2, -0.8), Vector3(0.8, 5.1, 0.8), Color(LEAFY, 1.0))
	else:
		b.box(Vector3(-1.25, 1.1, -1.25), Vector3(1.25, 3.3, 1.25), Color(CONIFER, 0.5))
		b.box(Vector3(-0.66, 3.3, -0.66), Vector3(0.66, 6.4, 0.66), Color(CONIFER, 0.5))
	return b.build()


## What throws the shadow of a tree when one looks from high above: a few blocks hidden inside its crown.
static func shade(kind: int) -> ArrayMesh:
	var b := MeshBuilder.new()
	if kind == RegionMap.TREE_LEAFY:
		b.box(Vector3(-1.15, 2.4, -1.15), Vector3(1.15, 4.25, 1.15), Color.BLACK)
		b.box(Vector3(-0.75, 4.25, -0.75), Vector3(0.75, 5.03, 0.75), Color.BLACK)
	else:
		b.box(Vector3(-1.4, 1.3, -1.4), Vector3(1.4, 2.15, 1.4), Color.BLACK)
		b.box(Vector3(-1.1, 2.15, -1.1), Vector3(1.1, 3.1, 1.1), Color.BLACK)
		b.box(Vector3(-0.6, 3.1, -0.6), Vector3(0.6, 4.8, 0.6), Color.BLACK)
	return b.build()


# --- a tree in pieces (FellingView): everything is measured from the top of the stump ------------------------------

static func crown_count(kind: int) -> int:
	return LEAFY_CROWN.size() if kind == RegionMap.TREE_LEAFY else CONIFER_WIDTHS.size()


static func _crown_box(kind: int, i: int) -> Array:
	if kind == RegionMap.TREE_LEAFY:
		return LEAFY_CROWN[i]
	var w := CONIFER_WIDTHS[i]
	var y := NEEDLES + i * LAYER
	return [Vector3(-w, y, -w), Vector3(w, y + LAYER + 0.05, w)]


static func crown_middle(kind: int, i: int) -> Vector3:
	var box := _crown_box(kind, i)
	return ((box[0] as Vector3) + (box[1] as Vector3)) * 0.5 - Vector3(0, FellingView.STUMP, 0)


## One box of a crown around its middle.
static func crown(kind: int, i: int) -> ArrayMesh:
	var b := MeshBuilder.new()
	var box := _crown_box(kind, i)
	var half := ((box[1] as Vector3) - (box[0] as Vector3)) * 0.5
	b.box(-half, half, _leaves(kind, i), true)
	return b.build()


## A piece of the trunk upwards from its lower end, pale where it is cut.
static func log_piece(long: float) -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(Vector3(-THICK, 0.0, -THICK), Vector3(THICK, long, THICK), Color(TRUNK, 0.0), true)
	b.box(Vector3(-0.16, -0.012, -0.16), Vector3(0.16, long + 0.012, 0.16), WOOD, true)
	return b.build()


static func stump() -> ArrayMesh:
	var b := MeshBuilder.new()
	_trunk(b, FellingView.STUMP - 0.05)
	b.box(Vector3(-0.16, 0.0, -0.16), Vector3(0.16, FellingView.STUMP - 0.03, 0.16), WOOD)
	b.box(Vector3(-0.07, 0.0, -0.07), Vector3(0.07, FellingView.STUMP - 0.025, 0.07), Color("#caa070", 0.0))
	b.box(Vector3(-0.05, 0.0, -0.05), Vector3(0.05, FellingView.STUMP - 0.022, 0.05), Color("#b98f5e", 0.0))
	return b.build()


static func notch() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(Vector3.ONE * -0.5, Vector3.ONE * 0.5, Color("#efd3a4", 0.0), true)
	return b.build()
