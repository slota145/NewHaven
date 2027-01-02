class_name OpenedBuilding
extends Node3D
## A building one can look into (decision D22): the roof lifts away, and the two walls between the camera
## and the inside sink down to a low stub. Turning the camera swaps the walls. Closing puts all back.

signal closed

const SECONDS := 0.3
## The camera must be this far past a corner before the walls swap, so they do not flicker.
const TURN_MARGIN := 0.12

var rig: CameraRig
## 0 = shut, 1 = open.
var amount := 0.0
var closing := false
var light: OmniLight3D
## Less of it while somebody looks from very near (BakerWork).
var dim := 1.0
var _roof: MeshInstance3D
var _walls: Array[MeshInstance3D] = []
var _wall_down: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _hidden: Array[bool] = [false, false, false, false]


func setup(def: BuildingDef, b: Building, material: Material, p_rig: CameraRig) -> void:
	rig = p_rig
	var parts := BuildingModels.parts(def, b)
	_add(parts["base"], material)
	for mesh: ArrayMesh in parts["walls"]:
		_walls.append(_add(mesh, material))
	_roof = _add(parts["roof"], material)
	if def.chimney:
		light = OmniLight3D.new()
		light.light_color = Color("#ffb84a")
		light.omni_range = 8.0 + HouseModels.bed_level(def)
		# above the gallery where there is one, so it reaches the beds too
		light.position = BuildingModels.at(b, BuildingModels.hearth(def) + Vector3(-0.8, 1.4 + HouseModels.bed_level(def), 0.0))
		add_child(light)


## Which walls stand between the camera and the inside, as BuildingModels.WALL_DIRS.
func hidden_walls() -> Array[bool]:
	return _hidden


func _process(delta: float) -> void:
	amount = move_toward(amount, 0.0 if closing else 1.0, delta / SECONDS)
	if rig:
		_face(Vector2(sin(rig.yaw), cos(rig.yaw)))
	var busy := amount > 0.0
	for i: int in _walls.size():
		_wall_down[i] = move_toward(_wall_down[i], 1.0 if _hidden[i] and not closing else 0.0, delta / SECONDS)
		var s := 1.0 - _ease(_wall_down[i])
		_walls[i].visible = s > 0.02
		_walls[i].transform = Transform3D(Basis.from_scale(Vector3(1.0, maxf(s, 0.02), 1.0)),
			Vector3(0.0, BuildingModels.FLOOR_Y * (1.0 - s), 0.0))
		busy = busy or _wall_down[i] > 0.0
	var up := _ease(amount)
	_roof.visible = up < 0.98
	_roof.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(1.0 - up, 0.02)), Vector3(0.0, up * 6.0, 0.0))
	if closing and not busy:
		closed.emit()


## Picks the walls to hide for a camera standing in this direction (x, z in the world).
func _face(to_camera: Vector2) -> void:
	var turn := rotation.y
	var local := Vector2(to_camera.x * cos(turn) - to_camera.y * sin(turn), to_camera.x * sin(turn) + to_camera.y * cos(turn))
	for axis: int in 2:
		var side := local[axis]
		if absf(side) < TURN_MARGIN and (_hidden[axis * 2] or _hidden[axis * 2 + 1]):
			continue
		_hidden[axis * 2] = side >= 0.0
		_hidden[axis * 2 + 1] = side < 0.0


func _add(mesh: ArrayMesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	add_child(node)
	return node


static func _ease(t: float) -> float:
	return smoothstep(0.0, 1.0, t)
