class_name BrigRig
extends ShipRig
## The seven sails of a brig, set one after another, its gaff and two flags. As on the king's ship (ShipView).

static var _meshes: Array[Array] = []
static var _flag: ArrayMesh

## [node, basis when furled]
var _sails: Array[Array] = []
var _gaff: MeshInstance3D


func setup(wood: Material, water_y: float) -> void:
	if _meshes.is_empty():
		_meshes = ShipMesh.sails()
		for i: int in 4:  # the square ones
			_meshes[i][0] = BrigLook.striped(_meshes[i][0])
		_flag = ShipMesh.flag()
	var canvas := cloth(water_y, &"swell", 0.07)
	for s: Array in _meshes:
		_sails.append([_part(s[0], canvas, s[1]), s[2]])
	_gaff = _part(ShipMesh.gaff(), wood, Vector3.ZERO)
	var waving := cloth(water_y, &"wave", 0.09)
	_part(_flag, waving, Vector3(0, 19.7, ShipMesh.MAIN_MAST))
	_part(_flag, waving, Vector3(0, 7.3, -11.0)).scale = Vector3.ONE * 0.8
	pennant = _part(null, waving, Vector3(0, 15.0, ShipMesh.FORE_MAST))
	pennant_size = 1.7


func _part(mesh: ArrayMesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)
	return node


func pose(set_: float, _out: float) -> void:
	for i: int in _sails.size():
		var k := smoothstep(0.0, 1.0, clampf(set_ * 1.8 - i * 0.8 / _sails.size(), 0.0, 1.0))
		var sail: MeshInstance3D = _sails[i][0]
		var furled: Basis = _sails[i][1]
		sail.basis = Basis(furled.x.lerp(Vector3.RIGHT, k), furled.y.lerp(Vector3.UP, k), furled.z.lerp(Vector3.BACK, k))
		if i == ShipMesh.SPANKER:
			var from := sail.transform * ShipMesh.THROAT
			var to := sail.transform * ShipMesh.PEAK
			_gaff.transform = Transform3D(Basis.looking_at(to - from), from + Vector3(0, 0.15 * (1.0 - k), 0))
