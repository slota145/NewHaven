class_name CartMesh
extends RefCounted
## A horse and its two-wheeled cart as one mesh, looking towards +z, the axle at z = 0.
## Vertex alpha says how a part moves (see cart.gdshader).

const FIXED := 1.0
const COAT := 0.75
const LEG := 0.5
const WHEEL := 0.25
## Where the driver sits and the middle of the bed for goods.
const SEAT := Vector3(0.0, 0.58, 0.62)
const BED := Vector3(0.0, 0.95, -0.25)


static func build() -> ArrayMesh:
	var b := MeshBuilder.new()
	var wood := Color("#7a5232", FIXED)
	var light := Color("#a87a4c", FIXED)
	var iron := Color("#5f5b55", FIXED)
	var coat := Color(1, 1, 1, COAT)
	var mane := Color(0.45, 0.4, 0.4, COAT)
	# the bed with its sides, the bench, the shafts
	b.box(Vector3(-0.55, 0.6, -1.15), Vector3(0.55, 0.72, 0.75), wood, true)
	for side: int in [-1, 1]:
		b.box(Vector3(side * 0.55 - 0.05, 0.72, -1.15), Vector3(side * 0.55 + 0.05, 1.05, 0.75), light, true)
		b.box(Vector3(side * 0.4 - 0.05, 0.7, 0.75), Vector3(side * 0.4 + 0.05, 0.8, 2.75), light, true)
		_wheel(b, side * 0.68)
	b.box(Vector3(-0.5, 0.72, -1.2), Vector3(0.5, 1.05, -1.1), light, true)
	b.box(Vector3(-0.5, 0.95, 0.42), Vector3(0.5, 1.05, 0.78), light, true)
	b.box(Vector3(-0.75, 0.37, -0.05), Vector3(0.75, 0.47, 0.05), iron, true)
	# the horse
	b.box(Vector3(-0.28, 0.8, 1.4), Vector3(0.28, 1.4, 2.8), coat, true)
	b.box(Vector3(-0.3, 0.95, 2.35), Vector3(0.3, 1.45, 2.5), iron, true)
	b.box(Vector3(-0.15, 1.2, 2.65), Vector3(0.15, 1.95, 3.0), coat, true)
	b.box(Vector3(-0.15, 1.6, 2.95), Vector3(0.15, 1.95, 3.45), coat, true)
	b.box(Vector3(-0.06, 1.35, 2.52), Vector3(0.06, 2.05, 2.7), mane, true)
	for side: int in [-1, 1]:
		b.box(Vector3(side * 0.1 - 0.04, 1.95, 2.92), Vector3(side * 0.1 + 0.04, 2.1, 3.02), coat, true)
		for z: float in [1.55, 2.65]:
			b.box(Vector3(side * 0.18 - 0.09, 0.1, z - 0.1), Vector3(side * 0.18 + 0.09, 0.85, z + 0.1), Color(0.95, 0.95, 0.95, LEG), true)
			b.box(Vector3(side * 0.18 - 0.1, 0.0, z - 0.11), Vector3(side * 0.18 + 0.1, 0.1, z + 0.12), Color(0.3, 0.3, 0.3, LEG), true)
	b.box(Vector3(-0.07, 0.65, 1.28), Vector3(0.07, 1.35, 1.42), mane, true)
	return b.build()


## An eight-sided rim with four spokes.
static func _wheel(b: MeshBuilder, x: float) -> void:
	var rim := Color("#5a3a22", WHEEL)
	var spoke := Color("#9c6e45", WHEEL)
	const R := 0.42
	const C := Vector3(0.0, 0.42, 0.0)
	for i: int in 8:
		var from := b.vertices.size()
		b.box(Vector3(x - 0.05, -0.18, R - 0.1), Vector3(x + 0.05, 0.18, R), rim, true)
		_turn(b, from, i * TAU / 8.0, C)
	for i: int in 4:
		var from := b.vertices.size()
		b.box(Vector3(x - 0.03, -0.035, -R + 0.08), Vector3(x + 0.03, 0.035, R - 0.08), spoke, true)
		_turn(b, from, i * TAU / 8.0, C)


## Turns what was added since `from` around the x axis and moves it.
static func _turn(b: MeshBuilder, from: int, angle: float, to: Vector3) -> void:
	for i: int in range(from, b.vertices.size()):
		b.vertices[i] = b.vertices[i].rotated(Vector3.RIGHT, angle) + to
		b.normals[i] = b.normals[i].rotated(Vector3.RIGHT, angle)
