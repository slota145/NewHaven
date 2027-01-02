class_name PotView
extends Node3D
## One pot (ThrownPot) as it can be seen: on the wheel, in the hands, on the bench before a pottery.

const SHADER := preload("res://assets/shaders/pot.gdshader")
const SIDES := 24
const EAR := Color("#cf7350", 0.0)

static var _tube: ArrayMesh
var node := MeshInstance3D.new()
var look := ShaderMaterial.new()
var _ear := MeshInstance3D.new()
var _dots := Image.create_empty(ThrownPot.AROUND, ThrownPot.UP, false, Image.FORMAT_R8)
var _texture: ImageTexture


func _init() -> void:
	if _tube == null:
		_tube = _make()
	node.mesh = _tube
	node.custom_aabb = AABB(Vector3(-0.3, -0.05, -0.3), Vector3(0.6, 0.6, 0.6))
	look.shader = SHADER
	node.material_override = look
	_texture = ImageTexture.create_from_image(_dots)
	look.set_shader_parameter("dots", _texture)
	look.set_shader_parameter("paints", ThrownPot.PAINTS)
	add_child(node)
	var plain := StandardMaterial3D.new()
	plain.vertex_color_use_as_albedo = true
	plain.vertex_color_is_srgb = true
	plain.roughness = 0.8
	_ear.material_override = plain
	add_child(_ear)
	_ear.hide()


static func _make() -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colours := PackedColorArray()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	var n := ThrownPot.RINGS
	for side: int in 2:
		for i: int in n:
			for k: int in SIDES + 1:
				var a := TAU * k / SIDES
				points.append(Vector3(cos(a), i / (n - 1.0), sin(a)))
				normals.append(Vector3(cos(a), 0, sin(a)) * (1.0 if side == 0 else -1.0))
				uvs.append(Vector2(float(k) / SIDES, i / (n - 1.0)))
				colours.append(Color(side, 0, 0))
		var first := side * n * (SIDES + 1)
		for i: int in n - 1:
			for k: int in SIDES:
				var p := first + i * (SIDES + 1) + k
				for c: int in [p, p + 1, p + SIDES + 1, p + 1, p + SIDES + 2, p + SIDES + 1]:
					order.append(c)
	# the rim between outside and inside, and the bottom within
	var inner := n * (SIDES + 1)
	for k: int in SIDES:
		var p := (n - 1) * (SIDES + 1) + k
		for c: int in [p, p + 1, p + inner, p + 1, p + inner + 1, p + inner]:
			order.append(c)
	var middle := points.size()
	points.append(Vector3.ZERO)
	normals.append(Vector3.UP)
	uvs.append(Vector2.ZERO)
	colours.append(Color(1, 1, 0))
	for k: int in SIDES:
		for c: int in [middle, inner + k, inner + k + 1]:
			order.append(c)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = order
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


func shape(pot: ThrownPot) -> void:
	look.set_shader_parameter("radii", pot.radii)
	look.set_shader_parameter("high", pot.high)
	look.set_shader_parameter("wall", pot.wall())


func paint(pot: ThrownPot) -> void:
	_dots.set_data(ThrownPot.AROUND, ThrownPot.UP, false, Image.FORMAT_R8, pot.paint)
	_texture.update(_dots)


func state(wet: float, askew: float, fired: float, heat: float) -> void:
	look.set_shader_parameter("wet", wet)
	look.set_shader_parameter("askew", askew)
	look.set_shader_parameter("fired", fired)
	look.set_shader_parameter("heat", heat)


## A jug gets its ear when it is finished.
func ear(pot: ThrownPot, yes: bool) -> void:
	_ear.visible = yes and pot.kind == ThrownPot.JUG
	if not _ear.visible:
		return
	var m := MeshBuilder.new()
	var top := Vector3(pot.radius(0.88) - 0.006, pot.high * 0.88, 0)
	var low := Vector3(pot.radius(0.45) - 0.006, pot.high * 0.45, 0)
	var far := maxf(top.x, low.x) + 0.055
	var a := Vector3(far, top.y - 0.005, 0)
	var b := Vector3(far + 0.004, lerpf(top.y, low.y, 0.5), 0)
	m.beam(top, a, 0.02, EAR)
	m.beam(a, b, 0.02, WorkshopModels._tint(EAR, 0.95))
	m.beam(b, low, 0.02, WorkshopModels._tint(EAR, 0.9))
	_ear.mesh = m.build()


## Finished, as it was saved.
func finished(pot: ThrownPot) -> void:
	shape(pot)
	paint(pot)
	state(0.0, 0.0, 1.0, 20.0)
	ear(pot, true)
