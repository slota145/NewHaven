class_name BigShipOnStocks
extends ShipOnStocks
## The same for the big shipyard: a brig between its scaffolds, the crane whose hook rises as somebody walks in its
## wheel, and the flag on the balcony.

var _wheel := MeshInstance3D.new()
var _mast: ArrayMesh
var _planks: ArrayMesh
var _gun: ArrayMesh
## The capstan that hauls a ship up, set up only for that: the block at the head of the slip and the rope in two pieces.
var _capstan := MeshInstance3D.new()
var _block := MeshInstance3D.new()
var _hawsers: Array[MeshInstance3D] = [MeshInstance3D.new(), MeshInstance3D.new()]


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
	_gun = BigYardModels.gun_sling()
	_load.mesh = _planks
	_capstan.mesh = GalleonLook.capstan_mesh()
	_block.mesh = BigYardModels.block_mesh()
	_block.position = BigYardModels.HEAD_BLOCK
	for part: MeshInstance3D in _hawsers:
		part.mesh = ShipyardModels.rope_mesh()
	for part: MeshInstance3D in [_capstan, _block, _hawsers[0], _hawsers[1]] as Array[MeshInstance3D]:
		part.material_override = _wood if part == _capstan else material
		part.visibility_range_end = BuildingsView.FAR
		add_child(part)
	_capstan.position = BigYardModels.CAPSTAN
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
	if _b.order and _b.order.refits():
		var last := stage >= _b.order.stages() - 1
		_load.mesh = _planks if stage == 0 and _b.order.arm else _mast if last else _gun
		if not _b.order.arm:
			_load.visible = _b.cycle_active and (t > 0.52 and t < 0.97 if stage == 0 else t > 0.03 and t < 0.62)
	_haul()
	_load.transform = Transform3D(Basis(Vector3.UP, 0.08 * sin(Time.get_ticks_msec() / 1100.0)), Vector3(tip.x, y - 0.15, tip.z))


## The rope goes from the capstan round the block at the head of the slip to the bow.
func _haul() -> void:
	var boat: Boat = _sim.fleet.boats.get(_b.order.ship) if _b.order and _b.order.waits else null
	var on := boat != null and boat.phase in [Boat.Phase.TO_YARD, Boat.Phase.HAUL]
	var tied := on and boat.phase == Boat.Phase.HAUL
	_capstan.visible = on
	_block.visible = on
	for part: MeshInstance3D in _hawsers:
		part.visible = tied
	if not tied:
		return
	var time := _sim.tick + _alpha
	var z := far_out(_b, boat, time)
	_capstan.rotation.y = -BigYardWork.turned(_b, boat, time)
	var ship := BigYardModels.on_slip(_high, z, _model.foot)
	var bow := ship * Vector3(0, 1.3, _bow())
	var pulley := BigYardModels.HEAD_BLOCK + Vector3(0, 0.55, 0)
	_stretch(_hawsers[0], BigYardModels.CAPSTAN + Vector3(0, 0.5, 0.25), pulley)
	_stretch(_hawsers[1], pulley, bow)


## Where the hull ends in front, at the height of the hawse holes.
func _bow() -> float:
	var z := 4.0
	while z < 20.0 and _model.side(1.3, z + 0.1) > 0.0:
		z += 0.1
	return z


static func _stretch(rope: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var down := to - from
	var y := -down.normalized()
	var x := y.cross(Vector3.UP).normalized()
	rope.transform = Transform3D(Basis(x * 1.8, -down, x.cross(y) * 1.8), from)


## How far the ship is down the slip (z of the yard).
static func far_out(b: Building, boat: Boat, time: float) -> float:
	var at := boat.pose(time)
	return (Transform3D(Basis(Vector3.UP, b.rotation * PI * 0.5), Vector3(ProductionSystem.centre(b).x, 0, ProductionSystem.centre(b).y)).affine_inverse() * Vector3(at.x, 0, at.y)).z
