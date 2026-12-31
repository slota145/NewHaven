class_name ShipRig
extends Node3D
## Sails and whatever moves with them: set and taken in together, at sea and in the shipyard.


const DYED: Array[Color] = [Color("#2f58a8"), Color("#e0b340"), Color("#3a68bd")]
const STRIPE := Color("#5585cf")

## The small flag at a mast that the player can choose (ShipPaint.pennant), and how big that one is.
var pennant: MeshInstance3D
var pennant_size := 1.0

## How long a flag takes to come down (s), [flag, where it hung], and what goes up instead.
const LOWERS := 2.4
var _flags: Array[Array] = []
var _shirt: MeshInstance3D

static var _dyed: Dictionary[Mesh, ArrayMesh] = {}


## wood: the material of the hull; the sails get their own.
func setup(_wood: Material, _water_y: float) -> void:
	pass


## k: 0 = furled, 1 = set. out: how far the sails are swung to the side (radians).
func pose(_k: float, _out: float) -> void:
	pass


## Another flag than ours, on every pole (a ship of the Raven Brotherhood that was built like one of ours).
func hoist(flag: Mesh, shirt: Mesh) -> void:
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		var look := part.material_override as ShaderMaterial
		var waves: Variant = look.get_shader_parameter("wave") if look else null
		if waves == null or float(waves) <= 0.0 or part.mesh == null and part != pennant:
			continue
		part.mesh = flag
		part.scale = Vector3.ONE * clampf(pennant_size / 1.7, 0.6, 1.0)
		_flags.append([part, part.position.y])
	if _flags.is_empty():
		return
	var pole: MeshInstance3D = pennant if pennant else _flags[0][0]
	_shirt = MeshInstance3D.new()
	_shirt.mesh = shirt
	_shirt.material_override = pole.material_override
	_shirt.position = pole.position
	_shirt.visible = false
	add_child(_shirt)


## Its flags come down and the cook's shirt goes up; since: seconds since it gave up.
func give_up(since: float) -> void:
	var k := clampf(since / LOWERS, 0.0, 1.0)
	for f: Array in _flags:
		var part: MeshInstance3D = f[0]
		if not is_ancestor_of(part):
			continue  # that one went over the side with its mast
		part.position.y = (f[1] as float) * (1.0 - 0.6 * k)
		part.visible = k < 1.0
	if _shirt:
		var up := clampf(since / LOWERS - 1.0, 0.0, 1.0)
		_shirt.visible = k >= 1.0
		# not on a mast that is no longer there
		var pole: MeshInstance3D = pennant if pennant else _flags[0][0]
		_shirt.position.y = pennant_top() * lerpf(0.3, 1.0 if is_ancestor_of(pole) else 0.5, up)


func pennant_top() -> float:
	for f: Array in _flags:
		if f[0] == pennant:
			return f[1]
	return _flags[0][1]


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
