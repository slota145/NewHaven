class_name LoafView
extends Node3D
## Dough or bread (BakedLoaf) as it can be seen: on the table, in the oven, in the hands, on the stall before a bakery. x is to the
## right, -z away from the one who looks at it.

const SHADER := preload("res://assets/shaders/dough.gdshader")
const RINGS := 14
const AROUND := 28
const SIDES := 8
const BITS: Array[Color] = [Color("#2b2a3a"), Color("#e9d9a6"), Color("#fbf7ec")]

static var _dome: ArrayMesh
var look := ShaderMaterial.new()
var dome := MeshInstance3D.new()
var _ropes: Array[MeshInstance3D] = []
## How many points each rope was built with.
var _built: Array[int] = []
var _strewn := MultiMesh.new()
var _bits := MultiMeshInstance3D.new()
var _dots := Image.create_empty(BakedLoaf.DOTS, BakedLoaf.DOTS, false, Image.FORMAT_R8)
var _texture: ImageTexture


func _init() -> void:
	look.shader = SHADER
	_texture = ImageTexture.create_from_image(_dots)
	look.set_shader_parameter("cuts", _texture)
	if _dome == null:
		_dome = _make()
	dome.mesh = _dome
	dome.material_override = look
	dome.custom_aabb = AABB(Vector3(-0.4, -0.05, -0.4), Vector3(0.8, 0.5, 0.8))
	add_child(dome)
	var bit := BoxMesh.new()
	bit.size = Vector3(0.0075, 0.004, 0.005)
	var plain := StandardMaterial3D.new()
	plain.vertex_color_use_as_albedo = true
	plain.vertex_color_is_srgb = true
	plain.roughness = 0.9
	_strewn.transform_format = MultiMesh.TRANSFORM_3D
	_strewn.use_colors = true
	_strewn.mesh = bit
	_strewn.instance_count = BakedLoaf.STREWN
	_strewn.visible_instance_count = 0
	_bits.multimesh = _strewn
	_bits.material_override = plain
	_bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bits.custom_aabb = dome.custom_aabb
	add_child(_bits)


static func _make() -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colours := PackedColorArray()
	var order := PackedInt32Array()
	for i: int in RINGS + 1:
		for k: int in AROUND + 1:
			var a := TAU * k / AROUND
			# closer to each other where it is steep
			var t := sin(float(i) / RINGS * PI * 0.5)
			points.append(Vector3(cos(a) * t, 0, sin(a) * t))
			normals.append(Vector3.UP)
			uvs.append(Vector2(float(k) / AROUND, t))
			colours.append(Color(1, 0, 0))
	for i: int in RINGS:
		for k: int in AROUND:
			var p := i * (AROUND + 1) + k
			for c: int in [p, p + 1, p + AROUND + 1, p + 1, p + AROUND + 2, p + AROUND + 1]:
				order.append(c)
	# the bottom
	var last := RINGS * (AROUND + 1)
	points.append(Vector3.ZERO)
	normals.append(Vector3.UP)
	uvs.append(Vector2(0, 1))
	colours.append(Color(1, 1, 0))
	for k: int in AROUND:
		for c: int in [points.size() - 1, last + k, last + k + 1]:
			order.append(c)
	return _mesh(points, normals, uvs, colours, order)


static func _mesh(points: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, colours: PackedColorArray, order: PackedInt32Array) -> ArrayMesh:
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


## A rope along a line, with round ends.
static func rope(line: PackedVector2Array, heights: PackedFloat32Array) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colours := PackedColorArray()
	var order := PackedInt32Array()
	var n := line.size()
	for i: int in n:
		var a := line[maxi(i - 1, 0)]
		var b := line[mini(i + 1, n - 1)]
		var c := (a + b + line[i]) / 3.0 if i > 0 and i < n - 1 else line[i]
		var way := (b - a).normalized() if a != b else Vector2.RIGHT
		var high := 0.0
		for k: int in range(-3, 4):
			high += heights[clampi(i + k, 0, n - 1)] / 7.0
		var edge := (minf(i, n - 1 - i) + 0.35) * BakedLoaf.STEP / BakedLoaf.THICK
		var r := BakedLoaf.THICK * (sqrt(1.0 - pow(1.0 - edge, 2.0)) if edge < 1.0 else 1.0)
		var side := Vector3(-way.y, 0, -way.x)
		for k: int in SIDES + 1:
			var t := TAU * k / SIDES
			var out := side * cos(t) + Vector3.UP * sin(t)
			points.append(Vector3(c.x, high, -c.y) + out * r)
			normals.append(out)
			uvs.append(Vector2(float(k) / SIDES, float(i)))
			colours.append(Color(0, 0, 0))
	for i: int in n - 1:
		for k: int in SIDES:
			var p := i * (SIDES + 1) + k
			for c: int in [p, p + 1, p + SIDES + 1, p + 1, p + SIDES + 2, p + SIDES + 1]:
				order.append(c)
	for end: int in [0, n - 1]:
		for k: int in range(1, SIDES - 1):
			for c: int in [end * (SIDES + 1), end * (SIDES + 1) + k, end * (SIDES + 1) + k + 1]:
				order.append(c)
	return _mesh(points, normals, uvs, colours, order)


## Only what changed since the last time is built.
func shape(loaf: BakedLoaf) -> void:
	dome.visible = loaf.kind == BakedLoaf.LOAF
	look.set_shader_parameter("cut", dome.visible)
	if dome.visible:
		look.set_shader_parameter("radius", BakedLoaf.ROUND)
		look.set_shader_parameter("high", BakedLoaf.HIGH)
		var dots := loaf.cuts()
		# the picture has its first row at -z
		var turned := PackedByteArray()
		for y: int in BakedLoaf.DOTS:
			turned.append_array(dots.slice((BakedLoaf.DOTS - 1 - y) * BakedLoaf.DOTS, (BakedLoaf.DOTS - y) * BakedLoaf.DOTS))
		_dots.set_data(BakedLoaf.DOTS, BakedLoaf.DOTS, false, Image.FORMAT_R8, turned)
		_texture.update(_dots)
	var n := 0 if dome.visible else loaf.strokes.size()
	while _ropes.size() < n:
		var node := MeshInstance3D.new()
		node.material_override = look
		node.visibility_range_end = dome.visibility_range_end
		add_child(node)
		_ropes.append(node)
		_built.append(0)
	for i: int in _ropes.size():
		var points := loaf.strokes[i].size() if i < n else 0
		_ropes[i].visible = points > 1
		if points > 1 and _built[i] != points:
			_ropes[i].mesh = rope(loaf.strokes[i], loaf.heights[i])
		_built[i] = points


func strew(loaf: BakedLoaf, swell := 0.0) -> void:
	_strewn.visible_instance_count = loaf.strewn.size()
	for i: int in loaf.strewn.size():
		var s := loaf.strewn[i]
		var top := loaf.surface(Vector2(s.x, s.y)) + swell + 0.001
		_strewn.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4), Vector3(s.x, top, -s.y)))
		_strewn.set_instance_color(i, BITS[roundi(s.z)])


## A lump of dough: how wide and how high it is, how even, and pushed to one side.
func lump(wide: float, high: float, lumps: float, pull: Vector2, squeeze := 0.0) -> void:
	dome.show()
	for r: MeshInstance3D in _ropes:
		r.hide()
	for i: int in _built.size():
		_built[i] = 0
	_strewn.visible_instance_count = 0
	look.set_shader_parameter("cut", false)
	look.set_shader_parameter("radius", wide)
	look.set_shader_parameter("high", high * (1.0 - squeeze))
	look.set_shader_parameter("lumps", lumps)
	var far := pull.length()
	var way := Basis(Vector3.UP, atan2(pull.y, pull.x)) if far > 0.001 else Basis.IDENTITY
	dome.transform = Transform3D(way * Basis.from_scale(Vector3(1.0 + far * 4.5, 1.0 - far * 1.6, 1.0 - far * 1.1)) * way.inverse(), Vector3(pull.x, 0, -pull.y) * 0.5)


func still() -> void:
	dome.transform = Transform3D.IDENTITY
	look.set_shader_parameter("lumps", 0.0)


func state(brown: Vector2, heat: float, floury: float) -> void:
	look.set_shader_parameter("brown", brown)
	look.set_shader_parameter("swell", swells(brown))
	look.set_shader_parameter("heat", heat)
	look.set_shader_parameter("floury", floury)


## It gets bigger in the oven.
static func swells(brown: Vector2) -> float:
	return 0.008 * smoothstep(0.05, 0.6, (brown.x + brown.y) * 0.5)


## Finished, as it was saved.
func finished(loaf: BakedLoaf) -> void:
	still()
	shape(loaf)
	state(loaf.brown, 0.0, 0.12)
	strew(loaf, swells(loaf.brown))


## Not to be seen from farther away than this.
func only_near(far: float) -> void:
	dome.visibility_range_end = far
	_bits.visibility_range_end = far * 0.5
	for r: MeshInstance3D in _ropes:
		r.visibility_range_end = far
