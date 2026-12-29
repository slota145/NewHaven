class_name CartMesh
extends RefCounted
## A horse and its two-wheeled cart as one mesh, looking towards +z, the axle at z = 0.
## Vertex alpha says how a part moves (see cart.gdshader).

const FIXED := 1.0
## The neck and the head: the coat too, but they turn and nod.
const HEAD := 0.875
const COAT := 0.75
## White hair on the feet and the forehead, whatever the coat.
const PALE := 0.625
const LEG := 0.5
const WHEEL := 0.25
## Where the driver sits and the middle of the bed for goods.
const SEAT := Vector3(0.0, 0.58, 0.62)
const BED := Vector3(0.0, 0.95, -0.25)


## The middle of a horse in this mesh, where its neck turns, and the tip of its nose from there.
const HORSE := Vector3(0.0, 0.0, 2.1)
const NECK := Vector3(0.0, 1.25, 2.72)
const NOSE := Vector3(0.0, 0.32, 0.78)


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


## The same horse as on the pasture of a stud (AnimalMeshes), its coat left white for the shader.
static func _horse(b: MeshBuilder, harness: bool) -> void:
	var coat := Color(1, 1, 1, COAT)
	var mane := Color(0.45, 0.4, 0.4, COAT)
	var head := Color(1, 1, 1, HEAD)
	var dark := Color(0.45, 0.4, 0.4, HEAD)
	var muzzle := Color(0.75, 0.68, 0.66, HEAD)
	_v(b, coat, -5.2, 17.0, -13.4, 5.2, 28.4, -4.4)
	_v(b, coat, -5.4, 16.0, -4.4, 5.4, 27.2, 5.0)
	_v(b, coat, -5.2, 16.4, 5.0, 5.2, 28.2, 12.4)
	_v(b, coat, -4.4, 18.0, -14.6, 4.4, 27.2, -13.4)
	_v(b, coat, -4.2, 17.6, 12.4, 4.2, 26.6, 13.8)
	_v(b, mane, -1.1, 20.4, -16.4, 1.1, 27.4, -14.6)
	_v(b, mane, -1.5, 9.6, -17.2, 1.5, 21.4, -14.8)
	for i: int in 5:
		var half := 3.9 - i * 0.32
		_v(b, head, -half, 19.4 + i * 3.1, 9.4 + i * 1.5, half, 27.4 + i * 2.5, 15.4 + i * 1.1)
		_v(b, dark, -0.9, 26.6 + i * 2.5, 8.2 + i * 1.5, half + 0.4, 29.2 + i * 2.5, 11.4 + i * 1.5)
	_v(b, head, -2.8, 31.0, 15.4, 2.8, 38.2, 21.6)
	_v(b, head, -2.3, 30.2, 21.4, 2.3, 35.8, 26.2)
	_v(b, muzzle, -2.5, 29.4, 26.0, 2.5, 34.2, 28.6)
	_v(b, Color(0.96, 0.94, 0.89, PALE), -0.9, 33.6, 21.5, 0.9, 37.4, 21.85)
	_v(b, dark, -1.2, 38.0, 15.0, 1.2, 39.6, 19.4)
	_v(b, dark, -1.0, 36.4, 21.4, 1.0, 38.8, 22.2)
	# bridle
	_v(b, Color(0.35, 0.22, 0.12, HEAD), -2.45, 30.1, 23.6, 2.45, 35.95, 24.5)
	_v(b, Color(0.35, 0.22, 0.12, HEAD), -2.95, 31.0, 16.6, 2.95, 38.35, 17.4)
	for side: int in [-1, 1]:
		_v(b, head, side * 1.75 - 0.75, 38.0, 15.8, side * 1.75 + 0.75, 41.2, 17.0)
		_v(b, Color(0.05, 0.05, 0.05, HEAD), side * 2.87 - 0.08, 34.6, 19.4, side * 2.87 + 0.08, 36.2, 20.8)
		for z: float in [-11.0, 11.0]:
			# in two parts, for the knee
			var x := side * 3.3
			_v(b, Color(1, 1, 1, LEG), x - 1.7, 9.4, z - 2.2, x + 1.7, 18.4, z + 2.4)
			_v(b, Color(0.95, 0.95, 0.95, LEG), x - 1.4, 4.4, z - 1.5, x + 1.4, 9.4, z + 1.5)
			_v(b, Color(0.93, 0.88, 0.78, PALE), x - 1.9, 1.6, z - 2.2, x + 1.9, 4.8, z + 2.1)
			_v(b, Color(0.3, 0.3, 0.3, LEG), x - 1.7, 0, z - 1.9, x + 1.7, 1.8, z + 2.5)
	if harness:
		b.box(Vector3(-0.31, 0.78, 2.32), Vector3(0.31, 1.47, 2.5), Color(StudModels.HARNESS, FIXED), true)
		b.box(Vector3(-0.29, 0.8, 1.72), Vector3(0.29, 1.46, 1.84), Color(StudModels.HARNESS, FIXED), true)


## In twentieths of a metre from the feet of the horse.
static func _v(b: MeshBuilder, c: Color, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> void:
	b.box(Vector3(x0, y0, z0) * 0.05 + HORSE, Vector3(x1, y1, z1) * 0.05 + HORSE, c, true)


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
