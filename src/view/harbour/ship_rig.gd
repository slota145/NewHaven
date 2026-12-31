class_name ShipRig
extends Node3D
## Sails and whatever moves with them: set and taken in together, at sea and in the shipyard.


const DYED: Array[Color] = [Color("#2f58a8"), Color("#e0b340"), Color("#3a68bd")]
const STRIPE := Color("#5585cf")

## The small flag at a mast that the player can choose (ShipPaint.pennant), and how big that one is.
var pennant: MeshInstance3D
var pennant_size := 1.0

static var _dyed: Dictionary[Mesh, ArrayMesh] = {}


## wood: the material of the hull; the sails get their own.
func setup(_wood: Material, _water_y: float) -> void:
	pass


## k: 0 = furled, 1 = set. out: how far the sails are swung to the side (radians).
func pose(_k: float, _out: float) -> void:
	pass


## Blue sails for good, and the bands on them golden (SeaTrade.dye). Flags stay as they are.
func dye() -> void:
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh:
			if not _dyed.has(part.mesh):
				_dyed[part.mesh] = in_blue(part.mesh as ArrayMesh)
			part.mesh = _dyed[part.mesh]


static func in_blue(mesh: ArrayMesh) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var stripes: Array[Color] = [BrigLook.SAIL_GREEN, Color(CogLook.GREEN[0].lightened(0.12)), Color(CogLook.GREEN[1].lightened(0.12))]
	var changed := false
	for i: int in colors.size():
		var to := Color.BLACK
		for k: int in 3:
			if _near(colors[i], ShipMesh.CLOTH[k]):
				to = DYED[k]
			elif _near(colors[i], stripes[k]):
				to = STRIPE
		if to != Color.BLACK:
			colors[i] = Color(to, colors[i].a)
			changed = true
	if not changed:
		return mesh
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


static func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.02


static func cloth(water_y: float, what: StringName, much: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ShipView.SHADER
	m.set_shader_parameter("water_y", water_y)
	m.set_shader_parameter(what, much)
	return m
