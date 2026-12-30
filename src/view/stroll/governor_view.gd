class_name GovernorView
extends Node3D
## The player's own figure: made and moved like the people (PersonMeshes, citizen.gdshader), but on its own.

const RUNS := 278.0
const WAVES_WALKING := 280.0
const HAT_OFF := 222.0
const STRIDE_RUN := 2.5
const WAVE := 2.2
const NOD := 1.3

var look: GovernorLook
var _mesh := MultiMesh.new()
var _wave := 0.0
var _nod := 0.0
var _pose := 0.0


func _init() -> void:
	name = "Governor"
	_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_mesh.use_custom_data = true
	_mesh.instance_count = 1
	var node := MultiMeshInstance3D.new()
	node.multimesh = _mesh
	var material := ShaderMaterial.new()
	material.shader = CitizensView.SHADER
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3, 3.5, 3))
	add_child(node)
	visible = false


func dress(with: GovernorLook) -> void:
	look = with
	_mesh.mesh = look.mesh()
	_mesh.set_instance_transform(0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.04), Vector3.ZERO))


func wave() -> void:
	_wave = WAVE


func waves() -> bool:
	return _wave > 0.0


## A hand to the hat.
func nod() -> void:
	if _wave <= 0.0 and _nod <= 0.0:
		_nod = NOD


func pose() -> float:
	return _pose


func show_at(who: Stroll, delta: float) -> void:
	position = Vector3(who.at.x, who.height, who.at.y)
	rotation.y = who.yaw
	_wave = maxf(_wave - delta, 0.0)
	_nod = maxf(_nod - delta, 0.0)
	var phase := fmod(_wave * 1.6, 1.0) * 0.98
	if who.running:
		_pose = RUNS + fmod(who.walked / STRIDE_RUN, 1.0) * 0.98
	elif who.speed > 0.25:
		var stride := fmod(who.walked / CitizensView.STEP_LENGTH, 1.0) * 0.98
		_pose = WAVES_WALKING + stride if _wave > 0.0 else 1.0 + stride
	elif _wave > 0.0:
		_pose = 17.0 + phase
	elif _nod > 0.0:
		_pose = HAT_OFF + clampf(1.0 - _nod / NOD, 0.0, 0.98)
	else:
		_pose = 0.0
	_mesh.set_instance_custom_data(0, look.colours(_pose))
