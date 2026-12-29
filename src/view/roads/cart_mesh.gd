class_name CartMesh
extends RefCounted
## A horse and its two-wheeled cart as one mesh, looking towards +z, the axle at z = 0.
## Vertex alpha says how a part moves (see cart.gdshader).

const FIXED := 1.0
## The neck and the head: the coat too, but they turn and nod.
const HEAD := 0.875
const COAT := 0.75
const LEG := 0.5
const WHEEL := 0.25
## Where the driver sits and the middle of the bed for goods.
const SEAT := Vector3(0.0, 0.58, 0.62)
const BED := Vector3(0.0, 0.95, -0.25)


## The middle of a horse in this mesh, where its neck turns, and the tip of its nose from there.
const HORSE := Vector3(0.0, 0.0, 2.1)
const NECK := Vector3(0.0, 1.3, 2.75)
const NOSE := Vector3(0.0, 0.42, 0.72)


## Together, or one without the other when the horse is taken to the forge.
static func build(with_horse := true, with_cart := true) -> ArrayMesh:
	var b := MeshBuilder.new()
	if with_cart:
		_cart(b)
	if with_horse:
		_horse(b, with_cart)
	return b.build()


## The tip of the nose of a horse, from its feet (HORSE), when the head is turned (x) and lowered (y).
static func nose(head: Vector2) -> Vector3:
	return Basis(Vector3.UP, head.x) * Basis(Vector3.RIGHT, head.y) * NOSE + NECK - HORSE


static func _cart(b: MeshBuilder) -> void:
	var wood := Color("#7a5232", FIXED)
	var light := Color("#a87a4c", FIXED)
	var iron := Color("#5f5b55", FIXED)
	# the bed with its sides, the bench, the shafts
	b.box(Vector3(-0.55, 0.6, -1.15), Vector3(0.55, 0.72, 0.75), wood, true)
	for side: int in [-1, 1]:
		b.box(Vector3(side * 0.55 - 0.05, 0.72, -1.15), Vector3(side * 0.55 + 0.05, 1.05, 0.75), light, true)
		b.box(Vector3(side * 0.4 - 0.05, 0.7, 0.75), Vector3(side * 0.4 + 0.05, 0.8, 2.75), light, true)
		_wheel(b, side * 0.68)
	b.box(Vector3(-0.5, 0.72, -1.2), Vector3(0.5, 1.05, -1.1), light, true)
	b.box(Vector3(-0.5, 0.95, 0.42), Vector3(0.5, 1.05, 0.78), light, true)
	b.box(Vector3(-0.75, 0.37, -0.05), Vector3(0.75, 0.47, 0.05), iron, true)


static func _horse(b: MeshBuilder, harness: bool) -> void:
	var iron := Color("#5f5b55", FIXED)
	var coat := Color(1, 1, 1, COAT)
	var mane := Color(0.45, 0.4, 0.4, COAT)
	var head := Color(1, 1, 1, HEAD)
	var dark := Color(0.45, 0.4, 0.4, HEAD)
	b.box(Vector3(-0.28, 0.8, 1.4), Vector3(0.28, 1.4, 2.8), coat, true)
	if harness:
		b.box(Vector3(-0.3, 0.95, 2.35), Vector3(0.3, 1.45, 2.5), iron, true)
	b.box(Vector3(-0.15, 1.2, 2.65), Vector3(0.15, 1.95, 3.0), head, true)
	b.box(Vector3(-0.15, 1.6, 2.95), Vector3(0.15, 1.95, 3.45), head, true)
	b.box(Vector3(-0.155, 1.58, 3.32), Vector3(0.155, 1.8, 3.47), Color(0.62, 0.58, 0.56, HEAD), true)
	b.box(Vector3(-0.165, 1.57, 3.2), Vector3(0.165, 1.97, 3.25), Color(0.35, 0.22, 0.12, HEAD), true)
	b.box(Vector3(-0.06, 1.35, 2.52), Vector3(0.06, 2.05, 2.7), dark, true)
	for side: int in [-1, 1]:
		b.box(Vector3(side * 0.1 - 0.04, 1.95, 2.92), Vector3(side * 0.1 + 0.04, 2.1, 3.02), head, true)
		b.box(Vector3(side * 0.152 - 0.008, 1.8, 3.06), Vector3(side * 0.152 + 0.008, 1.87, 3.13), Color(0.05, 0.05, 0.05, HEAD), true)
		for z: float in [1.55, 2.65]:
			# in two parts, for the knee
			b.box(Vector3(side * 0.18 - 0.09, 0.47, z - 0.1), Vector3(side * 0.18 + 0.09, 0.85, z + 0.1), Color(0.95, 0.95, 0.95, LEG), true)
			b.box(Vector3(side * 0.18 - 0.085, 0.1, z - 0.095), Vector3(side * 0.18 + 0.085, 0.47, z + 0.095), Color(0.95, 0.95, 0.95, LEG), true)
			b.box(Vector3(side * 0.18 - 0.1, 0.0, z - 0.11), Vector3(side * 0.18 + 0.1, 0.1, z + 0.12), Color(0.3, 0.3, 0.3, LEG), true)
	b.box(Vector3(-0.07, 0.65, 1.28), Vector3(0.07, 1.35, 1.42), mane, true)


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
