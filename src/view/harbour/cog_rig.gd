class_name CogRig
extends ShipRig
## The one big striped sail of a cog on its yard, and the pennant.

static var _meshes: Array[ArrayMesh] = []

var _yard := Node3D.new()
var _sail := MeshInstance3D.new()
var _roll := MeshInstance3D.new()


func setup(wood: Material, water_y: float) -> void:
	if _meshes.is_empty():
		_meshes = [CogLook.yard(), CogLook.sail(), CogLook.rolled(), CogLook.pennant()]
	var beam := MeshInstance3D.new()
	var flag := MeshInstance3D.new()
	var parts: Array[MeshInstance3D] = [beam, _sail, _roll, flag]
	for i: int in parts.size():
		parts[i].mesh = _meshes[i]
		parts[i].material_override = cloth(water_y, &"swell", 0.05) if i == 1 else cloth(water_y, &"wave", 0.09) if i == 3 else wood
		if i < 3:
			_yard.add_child(parts[i])
	add_child(_yard)
	add_child(flag)
	pennant = flag
	_yard.position = Vector3(0, CogLook.YARD_Y, CogLook.MAST_Z + 0.32)
	flag.position = Vector3(0, CogLook.MAST_TOP - 0.45, CogLook.MAST_Z - 0.12)


func pose(k: float, out: float) -> void:
	_yard.rotation.y = out * 0.6
	var open := smoothstep(0.0, 1.0, k)
	_sail.basis = Basis(Vector3(lerpf(0.95, 1.0, open), 0, 0), Vector3(0, lerpf(0.05, 1.0, open), 0), Vector3(0, 0, lerpf(0.15, 1.0, open)))
	_sail.position.y = -0.08
	_sail.visible = k > 0.02
	var rolled := 1.0 - smoothstep(0.05, 0.6, k)
	_roll.visible = rolled > 0.01
	_roll.scale = Vector3(1.0, maxf(rolled, 0.01), maxf(rolled, 0.01))
