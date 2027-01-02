class_name GovernorView
extends Node3D
## The player's own figure: made and moved like the people (PersonMeshes, citizen.gdshader), but on its own.

const RUNS := 278.0
const WAVES_WALKING := 280.0
## 282 = the axe is in the log, 282.98 = over the head.
const CHOPS := 282.0
const HAT_OFF := 222.0
## At a tree that stands, and at one that lies.
const FELLS := 24.0
const CUTS := 3.0
const STRIDE_RUN := 2.5
const WAVE := 2.2
const NOD := 1.3

var look: GovernorLook
## A pose that work asks for (below 0 = none), and the tool in the hands.
var work := -1.0
## How wide what they carry is, when both hands go around it (m from the middle; 0 = it lies on the arms).
var around := 0.0
var _tool := MultiMesh.new()
var _tool_node: MultiMeshInstance3D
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
	_tool.transform_format = MultiMesh.TRANSFORM_3D
	_tool.use_custom_data = true
	_tool.mesh = PersonMeshes.tool(&"axe")
	_tool.instance_count = 1
	_tool.set_instance_transform(0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.04), Vector3.ZERO))
	_tool_node = MultiMeshInstance3D.new()
	_tool_node.multimesh = _tool
	_tool_node.material_override = material
	_tool_node.custom_aabb = node.custom_aabb
	add_child(_tool_node)
	visible = false


## What is in the hand for that work (an axe, unless somebody has other plans).
func hold(what: StringName) -> void:
	_tool.mesh = PersonMeshes.tool(what)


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


## Only what the work asks for; the place is somebody else's business.
func show_pose() -> void:
	_pose = work
	_tool_node.visible = work >= BoardingView.GUARD and work < BoardingView.FLIES
	_mesh.set_instance_custom_data(0, look.colours(_pose))
	_tool.set_instance_custom_data(0, look.colours(_pose))


func pose() -> float:
	return _pose


## seat: where they sit (null: they stand). holds: something is in both hands.
func show_at(who: Stroll, delta: float, seat: Variant = null, holds := false) -> void:
	position = Vector3(who.at.x, who.height, who.at.y)
	rotation = Vector3(0, who.yaw, 0)
	_wave = maxf(_wave - delta, 0.0)
	_nod = maxf(_nod - delta, 0.0)
	var phase := fmod(_wave * 1.6, 1.0) * 0.98
	_tool_node.visible = work >= CHOPS and work < CHOPS + 1.0 or work >= FELLS and work < FELLS + 1.0 or work >= CUTS and work < CUTS + 1.0 or work >= BoardingView.GUARD and work < BoardingView.FLIES \
			or work >= ForgeWork.STRIKE and work < ForgeWork.STRIKE + 1.0
	if work >= 0.0:
		_pose = work
	elif seat != null:
		var at := seat as Transform3D
		position = at.origin + Vector3(0, HomeYard.SEAT - CitizensView.SITTING * 1.04, 0)
		rotation.y = atan2(at.basis.z.x, at.basis.z.z)
		_pose = 11.0
	elif holds and around > 0.0:
		_pose = PersonPose.around(PersonPose.AROUND_WALKS, fmod(who.walked / CitizensView.STEP_LENGTH, 1.0), around) if who.speed > 0.25 else PersonPose.around(PersonPose.AROUND_STANDS, PersonPose.high(PersonPose.AROUND_HIGH), around)
	elif holds and (who.speed > 0.25 or _wave <= 0.0):
		_pose = 15.0 + (fmod(who.walked / CitizensView.STEP_LENGTH, 1.0) * 0.98 if who.speed > 0.25 else 0.0)
	elif who.running:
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
	if _tool_node.visible:
		_tool.set_instance_custom_data(0, look.colours(_pose))
