class_name BigShipOnStocks
extends ShipOnStocks
## The same for the big shipyard: a brig between its scaffolds, the crane whose hook rises as somebody walks in its
## wheel, and the flag on the balcony.

var _wheel := MeshInstance3D.new()
var _mast: ArrayMesh
var _planks: ArrayMesh


func _first() -> StringName:
	return &"brig"


func _make_crane(material: Material) -> void:
	_arm.mesh = BigYardModels.arm_mesh()
	_wheel.mesh = BigYardModels.wheel()
	_wheel.material_override = material
	_wheel.position = Vector3(BigYardModels.WHEEL.x, BuildingModels.FLOOR_Y + BigYardModels.WHEEL.y, BigYardModels.WHEEL.z)
	add_child(_wheel)
	_planks = BigYardModels.sling_mesh(false)
	_mast = BigYardModels.sling_mesh(true)
	_load.mesh = _planks
	_rope.mesh = ShipyardModels.rope_mesh()
	_hook.mesh = ShipyardModels.hook_mesh()
	_hook.scale = Vector3.ONE * 2.0
	var cloth := ShipRig.cloth(-100.0, &"wave", 0.07)
	var flag := MeshInstance3D.new()
	flag.mesh = ShipMesh.flag()
	flag.material_override = cloth
	flag.position = BigYardModels.flag_place()
	flag.rotation.y = PI * 0.75
	flag.visibility_range_end = FAR
	add_child(flag)


func _bunting() -> Array[ArrayMesh]:
	return BigYardModels.bunting()


func _stocks() -> Transform3D:
	return BigYardModels.stocks(_high, _model.foot, _model.seaward)


func _scaffold(built: float) -> ArrayMesh:
	return BigYardModels.staging(built, _high, _model)


func _swing(built: float) -> void:
	var stage := floori(built)
	var t := BigYardWork.lift_of(built - stage) if _b.cycle_active else 0.0
	var turn := BigYardWork.arm(t)
	var up := BigYardWork.rope(t)
	var foot := Vector3(BigYardModels.CRANE.x, BuildingModels.FLOOR_Y, BigYardModels.CRANE.z)
	var tip := foot + Vector3(sin(turn) * BigYardModels.REACH, BigYardModels.ARM_Y, cos(turn) * BigYardModels.REACH)
	var y := lerpf(foot.y + 2.5, tip.y - 0.6, up)
	_arm.transform = Transform3D(Basis(Vector3.UP, turn), foot)
	_wheel.rotation.x = -up * BigYardWork.TURNS
	_rope.transform = Transform3D(Basis.from_scale(Vector3(1.6, maxf(tip.y - y, 0.05), 1.6)), tip)
	_hook.position = Vector3(tip.x, y, tip.z)
	_load.visible = _b.cycle_active and t > 0.03 and t < 0.62
	_load.mesh = _mast if stage == 6 else _planks
	_load.transform = Transform3D(Basis(Vector3.UP, 0.08 * sin(Time.get_ticks_msec() / 1100.0)), Vector3(tip.x, y - 0.15, tip.z))
