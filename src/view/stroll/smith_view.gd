class_name SmithView
extends Node3D
## What the governor works at in the forge (Smithing): the glowing iron in the tongs, its light on everything around, sparks
## that fly from the hammer and from the stone, steam over the barrel, and the finished piece in their hands.

const SHADER := preload("res://assets/shaders/hot_iron.gdshader")
const SPARKS := 72
const STEAM := 16
const GRAVITY := 7.0

var iron := MeshInstance3D.new()
var material := ShaderMaterial.new()
var _extras := MeshInstance3D.new()
var _tongs := MeshInstance3D.new()
var _carried := MeshInstance3D.new()
var _light := OmniLight3D.new()
## A lantern somebody holds up when it is dark.
var lamp := OmniLight3D.new()
var _sparks := MultiMesh.new()
var _steam := MultiMesh.new()
## [place, speed, age, how long it lives] of each.
var _fly: Array[Array] = []
var _clouds: Array[Array] = []
var _next_spark := 0
var _next_cloud := 0
var _drawn := -1
var _carried_kind := -1
var _rng := RandomNumberGenerator.new()


func setup(wood: Material) -> void:
	name = "Smith"
	material.shader = SHADER
	iron.material_override = material
	add_child(iron)
	for node: MeshInstance3D in [_extras, _tongs, _carried] as Array[MeshInstance3D]:
		node.material_override = wood
		add_child(node)
	var m := MeshBuilder.new()
	# along z, 1 m long, its jaws at the end
	for x: float in [-0.016, 0.006]:
		m.box(Vector3(x, -0.008, 0.0), Vector3(x + 0.01, 0.008, 1.0), HouseModels.IRON, true)
	m.box(Vector3(-0.014, -0.014, 0.72), Vector3(0.014, 0.014, 0.77), HouseModels.IRON, true)
	_tongs.mesh = m.build()
	_light.light_color = Color(1.0, 0.55, 0.22)
	_light.omni_range = 2.6
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	add_child(_light)
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.omni_range = 5.0
	lamp.shadow_enabled = false
	add_child(lamp)
	var spark := MeshBuilder.new()
	spark.box(Vector3(-0.5, -0.5, -1.0), Vector3(0.5, 0.5, 1.0), Color("#ffd673"), true, 1.0)
	_many(_sparks, spark.build(), _bright(Color("#ffcf66"), 2.2, 1.0), SPARKS)
	var cloud := MeshBuilder.new()
	cloud.box(Vector3.ONE * -0.5, Vector3.ONE * 0.5, Color.WHITE, true)
	_many(_steam, cloud.build(), _bright(Color("#eef2f4"), 0.15, 0.3), STEAM)
	for i: int in SPARKS:
		_fly.append([Vector3.ZERO, Vector3.ZERO, 1.0, 1.0])
	for i: int in STEAM:
		_clouds.append([Vector3.ZERO, Vector3.ZERO, 1.0, 1.0])
	hide_all()


static func _bright(c: Color, glow: float, alpha: float) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(c, alpha)
	s.emission_enabled = true
	s.emission = c
	s.emission_energy_multiplier = glow
	if alpha < 1.0:
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return s


func _many(multi: MultiMesh, mesh: Mesh, look: Material, most: int) -> void:
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = most
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	add_child(node)


func hide_all() -> void:
	for node: Node3D in [iron, _extras, _tongs, _light, lamp] as Array[Node3D]:
		node.hide()
	for one: Array in _fly + _clouds:
		one[2] = one[3]
	_lay_out()
	_drawn = -1


## The colour of iron that hot, as in the shader.
static func colour(heat: float) -> Color:
	var c := Color(0.2, 0.2, 0.22)
	for one: Array in [[480.0, 640.0, Color(0.42, 0.1, 0.05)], [640.0, 800.0, Color(0.78, 0.16, 0.06)], [800.0, 950.0, Color(1.0, 0.42, 0.1)], [950.0, 1100.0, Color(1.0, 0.68, 0.22)], [1100.0, 1220.0, Color(1.0, 0.88, 0.55)], [1220.0, 1330.0, Color(1.0, 0.98, 0.9)]]:
		c = c.lerp(one[2], smoothstep(one[0], one[1], heat))
	return c


## The iron at a place; changed: it got another shape or shine since.
func show_iron(s: Smithing, at: Transform3D, changed: bool) -> void:
	iron.show()
	if changed or _drawn != s.piece.kind:
		_drawn = s.piece.kind
		iron.mesh = s.piece.mesh()
	iron.transform = at
	material.set_shader_parameter("heat", s.heat)
	var glow := smoothstep(560.0, 1150.0, s.heat)
	_light.visible = glow > 0.02
	_light.light_energy = 0.75 * glow
	_light.light_color = colour(s.heat).lerp(Color(1.0, 0.5, 0.2), 0.5)
	_light.position = at.origin + Vector3(0, 0.22, 0)


func light_up(at: Vector3, night: float) -> void:
	lamp.visible = night > 0.02
	lamp.light_energy = night * 1.1
	lamp.position = at


func show_tongs(from: Vector3, to: Vector3) -> void:
	_tongs.show()
	var way := to - from
	_tongs.transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT, true).scaled_local(Vector3(1, 1, way.length())), from)


func no_tongs() -> void:
	_tongs.hide()


func show_extras(piece: ForgedPiece) -> void:
	var m := MeshBuilder.new()
	piece.extras(m)
	_extras.visible = not m.is_empty()
	if _extras.visible:
		_extras.mesh = m.build()


func move_extras(at: Transform3D) -> void:
	_extras.transform = at


func carry(kind: int, at: Transform3D) -> void:
	_carried.visible = kind >= 0
	if kind < 0:
		return
	if _carried_kind != kind:
		_carried_kind = kind
		_carried.mesh = ForgedPiece.finished(kind).build()
	_carried.transform = at


## Sparks from a place, most of them that way.
func burst(at: Vector3, n: int, fast: float, way := Vector3.UP, wide := 1.0) -> void:
	for i: int in n:
		var to := (way + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.35, 0.8), _rng.randf_range(-1, 1)) * wide).normalized()
		_fly[_next_spark] = [at, to * fast * _rng.randf_range(0.35, 1.0), 0.0, _rng.randf_range(0.25, 0.75)]
		_next_spark = (_next_spark + 1) % SPARKS


func puff(at: Vector3, n: int) -> void:
	for i: int in n:
		_clouds[_next_cloud] = [at + Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.12, 0.12)), Vector3(_rng.randf_range(-0.15, 0.15), _rng.randf_range(0.6, 1.1), _rng.randf_range(-0.15, 0.15)), 0.0, _rng.randf_range(0.9, 1.6)]
		_next_cloud = (_next_cloud + 1) % STEAM


func step(delta: float) -> void:
	for one: Array in _fly:
		if one[2] < one[3]:
			one[2] += delta
			one[1] += Vector3(0, -GRAVITY * delta, 0)
			one[0] += one[1] * delta
	for one: Array in _clouds:
		if one[2] < one[3]:
			one[2] += delta
			one[0] += one[1] * delta
	_lay_out()


func _lay_out() -> void:
	const AWAY := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
	for i: int in _fly.size():
		var one := _fly[i]
		var left := 1.0 - float(one[2]) / float(one[3])
		var way: Vector3 = one[1]
		_sparks.set_instance_transform(i, AWAY if left <= 0.0 or way.length() < 0.01 else
				Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.normalized().y) < 0.99 else Vector3.RIGHT).scaled_local(Vector3(0.011, 0.011, 0.011 + 0.008 * way.length()) * (0.4 + 0.6 * left)), one[0]))
	for i: int in _clouds.size():
		var one := _clouds[i]
		var t := float(one[2]) / float(one[3])
		_steam.set_instance_transform(i, AWAY if t >= 1.0 else
				Transform3D(Basis(Vector3.UP, i * 1.3 + t).scaled(Vector3.ONE * (0.07 + 0.2 * t) * (1.0 - smoothstep(0.6, 1.0, t))), one[0]))
