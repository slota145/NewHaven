class_name MeshBuilder
extends RefCounted
## Collects flat-shaded quads and boxes with vertex colours into an ArrayMesh.
## Winding is fixed automatically from the face normal, so callers only give corners and a normal.

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color) -> void:
	var start := vertices.size()
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	vertices.append(d)
	for i: int in 4:
		normals.append(normal)
		colors.append(color)
	# Godot draws clockwise triangles as front faces: (b - a) x (c - a) must point away from the normal
	if (b - a).cross(c - a).dot(normal) > 0.0:
		indices.append(start)
		indices.append(start + 2)
		indices.append(start + 1)
		indices.append(start)
		indices.append(start + 3)
		indices.append(start + 2)
	else:
		indices.append(start)
		indices.append(start + 1)
		indices.append(start + 2)
		indices.append(start)
		indices.append(start + 2)
		indices.append(start + 3)


## A level square seen from above, its corner of the lowest x and z at (x, z).
func top(x: float, y: float, z: float, side: float, color: Color) -> void:
	level(Vector2(x, z), Vector2(x + side, z + side), y, color)


## A level rectangle seen from above, between two corners (x, z).
func level(from: Vector2, to: Vector2, y: float, color: Color) -> void:
	var start := vertices.size()
	vertices.append(Vector3(from.x, y, from.y))
	vertices.append(Vector3(to.x, y, from.y))
	vertices.append(Vector3(to.x, y, to.y))
	vertices.append(Vector3(from.x, y, to.y))
	for i: int in 4:
		normals.append(Vector3.UP)
		colors.append(color)
	indices.append(start)
	indices.append(start + 1)
	indices.append(start + 2)
	indices.append(start)
	indices.append(start + 2)
	indices.append(start + 3)


## An axis-aligned box from lo to hi (all six faces, or without the bottom).
func box(lo: Vector3, hi: Vector3, color: Color, bottom := false, side_shade := 0.88) -> void:
	var side := Color(color.r * side_shade, color.g * side_shade, color.b * side_shade, color.a)
	quad(Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3.UP, color)
	if bottom:
		quad(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3.DOWN, side)
	quad(Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3.BACK, side)
	quad(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3.FORWARD, side)
	quad(Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3.RIGHT, side)
	quad(Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, hi.y, lo.z), Vector3.LEFT, side)


## A square bar between two points.
func beam(a: Vector3, b: Vector3, thick: float, color: Color) -> void:
	var ahead := (b - a).normalized()
	var side := ahead.cross(Vector3.UP if absf(ahead.y) < 0.95 else Vector3.RIGHT).normalized() * thick * 0.5
	var up := side.cross(ahead).normalized() * thick * 0.5
	var dark := Color(color.r * 0.88, color.g * 0.88, color.b * 0.88, color.a)
	for f: Array in [[side + up, side - up, side, dark], [-side + up, -side - up, -side, dark], [side + up, -side + up, up, color], [side - up, -side - up, -up, dark]]:
		quad(a + f[0], b + f[0], b + f[1], a + f[1], (f[2] as Vector3).normalized(), f[3])
	quad(a + side + up, a - side + up, a - side - up, a + side - up, -ahead, dark)
	quad(b + side + up, b - side + up, b - side - up, b + side - up, ahead, dark)


## Adds another builder's faces, moved and turned (or mirrored).
func append(other: MeshBuilder, at: Transform3D) -> void:
	var start := vertices.size()
	for v: Vector3 in other.vertices:
		vertices.append(at * v)
	for n: Vector3 in other.normals:
		normals.append(at.basis * n)
	colors.append_array(other.colors)
	if at.basis.determinant() < 0.0:
		# seen from the other side: every triangle the other way round
		for i: int in other.indices.size():
			indices.append(start + other.indices[i - i % 3 + 2 - i % 3])
		return
	for i: int in other.indices:
		indices.append(start + i)


func is_empty() -> bool:
	return vertices.is_empty()


func triangle_count() -> int:
	@warning_ignore("integer_division")
	return indices.size() / 3


func build() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	if not vertices.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
