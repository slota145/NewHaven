class_name TreeMeshes
extends RefCounted
## Blocky voxel trees in the style of the concepts (docs/STYLE_GUIDE.md): a leafy tree with a round
## block crown and a conifer of stacked blocks. Vertex alpha tells the season shader what is foliage.

const TRUNK := Color("#5a3a22")
const LEAFY := Color("#5c7f2c")
const CONIFER := Color("#2f4a2c")


static func leafy() -> ArrayMesh:
	var b := MeshBuilder.new()
	var trunk := Color(TRUNK.r, TRUNK.g, TRUNK.b, 0.0)
	var crown := Color(LEAFY.r, LEAFY.g, LEAFY.b, 1.0)
	b.box(Vector3(-0.15, 0.0, -0.15), Vector3(0.15, 1.5, 0.15), trunk)
	b.box(Vector3(-0.9, 1.3, -0.9), Vector3(0.9, 2.7, 0.9), crown, true)
	b.box(Vector3(-1.2, 1.6, -0.6), Vector3(1.2, 2.4, 0.6), crown, true)
	b.box(Vector3(-0.6, 1.6, -1.2), Vector3(0.6, 2.4, 1.2), crown, true)
	b.box(Vector3(-0.6, 2.7, -0.6), Vector3(0.6, 3.2, 0.6), crown)
	return b.build()


static func conifer() -> ArrayMesh:
	var b := MeshBuilder.new()
	var trunk := Color(TRUNK.r, TRUNK.g, TRUNK.b, 0.0)
	var crown := Color(CONIFER.r, CONIFER.g, CONIFER.b, 0.5)
	b.box(Vector3(-0.15, 0.0, -0.15), Vector3(0.15, 1.0, 0.15), trunk)
	var widths: Array[float] = [1.1, 0.85, 0.6, 0.35, 0.15]
	for i: int in widths.size():
		var w := widths[i]
		var y := 0.8 + i * 0.75
		b.box(Vector3(-w, y, -w), Vector3(w, y + 0.8, w), crown, true)
	return b.build()
