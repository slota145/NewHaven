class_name CutterRig
extends Node3D
## Boom, gaff, sails and pennant of a cutter; they are set and taken in together (used at sea and in the shipyard).

static var _meshes: Array[ArrayMesh] = []

var _boom := MeshInstance3D.new()
var _gaff := MeshInstance3D.new()
var _main := MeshInstance3D.new()
var _staysail := MeshInstance3D.new()
var _jib := MeshInstance3D.new()
var _pennant := MeshInstance3D.new()
var _roll := MeshInstance3D.new()


## wood: the material of the hull; the sails get their own.
func setup(wood: Material, water_y: float) -> void:
	if _meshes.is_empty():
		_meshes = [CutterMesh.boom(), CutterMesh.gaff(), CutterMesh.mainsail(), CutterMesh.headsail(CutterMesh.STAYSAIL),
			CutterMesh.headsail(CutterMesh.JIB), CutterMesh.pennant(), CutterMesh.rolled_main()]
	var cloth := ShaderMaterial.new()
	var flag := ShaderMaterial.new()
	for m: ShaderMaterial in [cloth, flag]:
		m.shader = ShipView.SHADER
		m.set_shader_parameter("water_y", water_y)
	cloth.set_shader_parameter("swell", 0.05)
	flag.set_shader_parameter("wave", 0.09)
	var parts: Array[MeshInstance3D] = [_boom, _gaff, _main, _staysail, _jib, _pennant]
	for i: int in parts.size():
		parts[i].mesh = _meshes[i]
		parts[i].material_override = wood if i < 2 else cloth if i < 5 else flag
	_roll.mesh = _meshes[6]
	_roll.material_override = wood
	_boom.add_child(_roll)
	_boom.position = Vector3(0, CutterMesh.BOOM_Y, CutterMesh.MAST_Z - 0.2)
	_staysail.position = CutterMesh.STAYSAIL[0]
	_jib.position = CutterMesh.JIB[0]
	_pennant.position = Vector3(0, CutterMesh.MAST_TOP - 0.3, CutterMesh.MAST_Z - 0.1)
	for part: MeshInstance3D in [_boom, _staysail, _jib, _pennant]:
		add_child(part)
	for part: MeshInstance3D in [_main, _gaff]:
		_boom.add_child(part)


## k: 0 = furled, 1 = set. out: how far the boom swings to the side (radians).
func pose(k: float, out: float) -> void:
	_boom.rotation.y = out
	_main.basis = _between(CutterMesh.furled_main(), smoothstep(0.0, 0.75, k))
	# the cloth ends up in the roll
	var rolled := 1.0 - smoothstep(0.02, 0.4, k)
	_main.visible = k > 0.02
	_roll.visible = rolled > 0.01
	_roll.scale = Vector3(maxf(rolled, 0.01), maxf(rolled, 0.01), 1.0)
	var from := _main.transform * CutterMesh.THROAT
	var to := _main.transform * CutterMesh.PEAK
	# at the end the gaff lies on the folded sail
	var low := 1.0 - smoothstep(0.0, 0.75, k)
	_gaff.transform = Transform3D(Basis.looking_at(to - from), from + CutterMesh.GAFF_REST * low)
	_staysail.basis = _between(CutterMesh.furled_head(CutterMesh.STAYSAIL), smoothstep(0.35, 0.85, k))
	_jib.basis = _between(CutterMesh.furled_head(CutterMesh.JIB), smoothstep(0.5, 1.0, k))


static func _between(furled: Basis, k: float) -> Basis:
	return Basis(furled.x.lerp(Vector3.RIGHT, k), furled.y.lerp(Vector3.UP, k), furled.z.lerp(Vector3.BACK, k))
