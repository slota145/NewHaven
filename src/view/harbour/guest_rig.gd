class_name GuestRig
extends ShipRig
## The sails of one of our kinds of ships, dyed for a merchant from far away, and their own flag.

const STAFF := Vector3(0.85, CogLook.CASTLE, -5.7)

static var _plain: ArrayMesh = null

var _style: GuestStyle
var _rig: ShipRig


func _init(style: GuestStyle) -> void:
	_style = style
	_rig = CaravelRig.new() if style.three_masts else CogRig.new()


func setup(wood: Material, water_y: float) -> void:
	add_child(_rig)
	_rig.setup(wood, water_y)
	if _style.three_masts:
		# without the envelope of our post
		if _plain == null:
			_plain = CaravelRig._sail(CaravelRig.SAILS[0], false)
		(_rig as CaravelRig)._cloth[0].mesh = _plain
	for node: Node in _rig.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		part.mesh = _style.dyed(part.mesh)
	var top := _rig.get_child(-1) as MeshInstance3D
	top.mesh = _style.flag()
	# and once more on a staff at the stern, where one sees it from the pier
	var staff := MeshInstance3D.new()
	var m := MeshBuilder.new()
	m.box(Vector3(-0.05, 0, -0.05), Vector3(0.05, 3.0, 0.05), CutterMesh.RAIL)
	m.box(Vector3(-0.09, 3.0, -0.09), Vector3(0.09, 3.14, 0.09), ShipMesh.GOLD, true)
	staff.mesh = m.build()
	staff.material_override = wood
	staff.position = STAFF
	add_child(staff)
	var ensign := MeshInstance3D.new()
	ensign.mesh = top.mesh
	ensign.material_override = cloth(water_y, &"wave", 0.12)
	ensign.position = STAFF + Vector3(0, 2.35, -0.06)
	add_child(ensign)


func pose(k: float, out: float) -> void:
	_rig.pose(k, out)
