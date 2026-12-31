class_name ShipOnStocks
extends Node3D
## The moving part of a shipyard: the ship as far as it is built with its props and boards, the crane that swings
## timber over to it, and pennants when a launch is near.

const FAR := 260.0
## The ship is drawn anew so many times in a stage.
const LOOKS := 6

var _sim: Simulation
var _b: Building
var _def: BuildingDef
var _high := 1.5
var _ship := Node3D.new()
var _hull := MeshInstance3D.new()
var _rigging := MeshInstance3D.new()
## What is being built, and its furled sails, once the mast stands.
var _kind: StringName
var _model: ShipLook
var _sails: ShipRig
var _staging := MeshInstance3D.new()
var _arm := MeshInstance3D.new()
var _drum := MeshInstance3D.new()
var _rope := MeshInstance3D.new()
var _hook := MeshInstance3D.new()
var _load := MeshInstance3D.new()
var _poles := MeshInstance3D.new()
var _cloth := MeshInstance3D.new()
var _wood := ShaderMaterial.new()
var _look := -1
var _alpha := 0.0
## A ship of ours that is being armed, or disarmed (Gunnery).
var _guns: ShipGuns
## Pennants from mast to mast, for the launch of a big ship.
var _dressing: Array[MeshInstance3D] = []
var _timber: ArrayMesh
var _barrel: ArrayMesh
## The ropes on which people haul a ship up, one on each side, in two pieces.
var _lines: Array[MeshInstance3D] = []


func setup(sim: Simulation, b: Building, def: BuildingDef, material: Material) -> void:
	_sim = sim
	_b = b
	_def = def
	_high = ShipyardModels.high_of(b)
	_wood.shader = ShipView.SHADER
	_wood.set_shader_parameter("water_y", sim.region.water_level_m() - 0.1)
	var flags := ShaderMaterial.new()
	flags.shader = ShipView.SHADER
	flags.set_shader_parameter("water_y", -100.0)
	flags.set_shader_parameter("wave", 0.05)
	add_child(_ship)
	for part: MeshInstance3D in [_hull, _rigging]:
		part.material_override = _wood
		_ship.add_child(part)
	_change(_first())
	_make_crane(material)
	for part: MeshInstance3D in [_staging, _arm, _drum, _rope, _hook, _load, _poles]:
		part.material_override = material
		add_child(part)
	for part: MeshInstance3D in [_arm, _drum, _rope, _hook, _load]:
		part.visibility_range_end = BuildingsView.FAR
		part.visibility_range_end_margin = 3.0
	var festive := _bunting()
	_poles.mesh = festive[0]
	_cloth.mesh = festive[1]
	_cloth.material_override = flags
	add_child(_cloth)
	advance(0.0)


# --- what the big yard has in other sizes (BigShipOnStocks)

func _first() -> StringName:
	return &"cutter"


func _make_crane(material: Material) -> void:
	_arm.mesh = ShipyardModels.arm_mesh()
	_drum.mesh = ShipyardModels.drum_mesh()
	_rope.mesh = ShipyardModels.rope_mesh()
	_hook.mesh = ShipyardModels.hook_mesh()
	_timber = ShipyardModels.sling_mesh()
	_barrel = BigYardModels.gun_sling()
	_load.mesh = _timber
	for i: int in 4:
		var line := MeshInstance3D.new()
		line.mesh = ShipyardModels.rope_mesh()
		line.material_override = material
		line.visible = false
		add_child(line)
		_lines.append(line)


func _bunting() -> Array[ArrayMesh]:
	return ShipyardModels.bunting(_high, _b.paved)


func _stocks() -> Transform3D:
	return ShipyardModels.stocks(_high, _model.foot)


func _scaffold(built: float) -> ArrayMesh:
	return ShipyardModels.staging(built, _high, _b.paved, _model)


## Another kind of ship was ordered.
func _change(kind: StringName) -> void:
	if kind == _kind:
		return
	_kind = kind
	_model = ShipLook.of(kind)
	_look = -1
	_ship.transform = _stocks()
	if _sails:
		_sails.queue_free()
	_sails = _model.rig()
	_ship.add_child(_sails)
	_sails.setup(_wood, _sim.region.water_level_m() - 0.1)
	if _guns:
		_guns.queue_free()
		_guns = null
	if _sim.fleet.def_of(kind).guns:
		_guns = _model.guns()
		_ship.add_child(_guns)
		_guns.setup(_model, _wood, _sim.region.water_level_m() - 0.1)
	for old: MeshInstance3D in _dressing:
		old.queue_free()
	_dressing.clear()
	var lines := _model.dressing()
	for i: int in lines.size():
		var line := MeshInstance3D.new()
		line.mesh = lines[i]
		line.material_override = ShipRig.cloth(-100.0, &"wave", 0.05) if i else _wood
		_ship.add_child(line)
		_dressing.append(line)


func advance(alpha: float) -> void:
	_alpha = alpha
	if _b.order:
		_change(_b.order.kind)
	var built := ShipOrder.built(_b, _def, alpha)
	var look := ceili(built * LOOKS - 0.001) if _b.order else 0
	if _b.order and _b.order.refits():
		look = 1000 + ceili(built * 24.0) + (500 if _b.order.waits else 0) + (300 if _b.order.called_off else 0)
	if look != _look:
		_look = look
		_show(built if _b.order and _b.order.refits() else look / float(LOOKS))
	var festive := _sim.fleet.festive() == _b
	_poles.visible = festive
	_cloth.visible = festive
	for line: MeshInstance3D in _dressing:
		line.visible = festive and _b.order and _b.order.ready()
	_swing(built)


func _show(built: float) -> void:
	if _guns:
		# the only gun of a gunboat comes on board at the very end
		_guns.visible = _guns is BowGun and built > 6.6
	if _b.order and _b.order.refits():
		_refit(built)
		return
	_ship.visible = built > 0.0
	_staging.visible = built > 0.0
	_sails.visible = built > 6.8
	if built <= 0.0:
		return
	_hull.mesh = _model.hull(built)
	_staging.mesh = _scaffold(built)
	_rigging.mesh = _model.rigging(built - 6.0) if built > 6.0 else null
	_sails.pose(0.0, 0.0)


## Its masts come down first; ports are cut one after another, and the guns come from the crane into them. At last the masts
## stand again and the hull is painted. The other way round when the guns go.
func _refit(built: float) -> void:
	var o := _b.order
	_ship.visible = not o.waits
	_staging.visible = not o.waits and not o.ready()
	_sails.visible = false
	if o.waits:
		return
	var all := float(o.stages())
	var t := all if o.ready() else built
	if o.called_off:
		t = 0.0
	var masts := maxf(1.0 - t / 0.2, (t - all + 0.55) / 0.5)
	_rigging.mesh = _model.ready_parts()[1] if masts >= 1.0 else _model.rigging(masts) if masts > 0.0 else null
	_sails.visible = masts >= 1.0
	_sails.pose(0.0, 0.0)
	var painted := t > all - 0.35 if o.arm else t < 0.4
	if o.called_off:
		painted = not o.arm
	_hull.mesh = _model.war_hull() if painted else _model.ready_parts()[0]
	_staging.mesh = _scaffold(4.5 if t > all - 1.0 else 2.0)  # one floor, at the height of the ports, and two for the painters
	if _guns:
		_guns.visible = true
		var cut := clampf(t, 0.0, 1.0) if o.arm else clampf(2.0 - t, 0.0, 1.0)
		var there := clampf((t - 1.0) * 0.5, 0.0, 1.0) if o.arm else clampf(1.0 - t, 0.0, 1.0)
		_guns.show_guns(cut, there, Vector2.ONE * (0.0 if o.ready() else 1.0), Vector2(-1, -1), painted)


## The arm with what hangs from it.
func _swing(built: float) -> void:
	var gun := false
	if _b.order and _b.order.refits():
		gun = _b.order.arm and floori(built) in range(1, _b.order.stages() - 1) or not _b.order.arm and floori(built) == 0
		built = BigYardWork.like(_b.order, built)
	elif _b.order:
		gun = not _b.order.last_cost.is_empty() and floori(built) == ShipOrder.STAGES - 1
	_load.mesh = _barrel if gun else _timber
	_haul_in()
	var stage := floori(built)
	var part := built - stage
	var busy := _b.cycle_active and ShipWork.lifts(stage)
	var t := ShipWork.lift_of(part) if busy else 0.0
	var turn := ShipWork.arm(part) if busy else ShipWork.arm(0.0)
	var foot := Vector3(ShipyardModels.CRANE.x, ShipyardModels.floor_y(_high, _b.paved, ShipyardModels.CRANE.x, ShipyardModels.CRANE.z), ShipyardModels.CRANE.z)
	var tip := foot + Vector3(sin(turn) * ShipyardModels.ARM_REACH, ShipyardModels.ARM_Y, cos(turn) * ShipyardModels.ARM_REACH)
	# down for the load, up, over, down into the ship, up and back
	var ground := ShipyardModels.floor_y(_high, _b.paved, ShipyardModels.PICK.x, ShipyardModels.PICK.z) + 1.1
	var up := tip.y - 0.45
	var into := minf(ShipyardModels.rail_y(_high, 0.0) + 3.1, up)
	var y := ground if t < 0.08 else lerpf(ground, up, smoothstep(0.08, 0.24, t))
	if t > 0.42:
		y = lerpf(up, into, smoothstep(0.42, 0.52, t) - smoothstep(0.58, 0.68, t))
	if t > 0.88:
		y = lerpf(up, ground, smoothstep(0.88, 0.99, t))
	if not busy:
		y = up - 0.6
	_arm.transform = Transform3D(Basis(Vector3.UP, turn), foot)
	_drum.transform = _arm.transform * Transform3D(Basis(Vector3.RIGHT, y * 5.0), Vector3(0, 1.05, -0.6))
	_rope.transform = Transform3D(Basis.from_scale(Vector3(1, maxf(tip.y - y, 0.05), 1)), tip)
	_hook.position = Vector3(tip.x, y, tip.z)
	_load.visible = busy and t > 0.02 and t < 0.56
	# it hangs along the ship
	_load.transform = Transform3D(Basis(Vector3.UP, 0.12 * sin(Time.get_ticks_msec() / 900.0)), Vector3(tip.x, y - 0.1, tip.z))


## Ropes from the hands of the people at the head of the slip to both sides of the bow.
func _haul_in() -> void:
	var boat: Boat = _sim.fleet.boats.get(_b.order.ship) if _b.order and _b.order.waits else null
	var tied := boat != null and boat.phase == Boat.Phase.HAUL
	for line: MeshInstance3D in _lines:
		line.visible = tied
	if not tied:
		return
	var z := BigShipOnStocks.far_out(_b, boat, _sim.tick + _alpha)
	var ship := ShipyardModels.on_slip(_high, z, _model.foot)
	for i: int in 2:
		var side := 1 if i == 0 else -1
		var near := _hands(i * 2)
		# the ship looks at the land: its other side is on this one
		var ring := ship * Vector3(-side * (_model.side(1.2, _model.tie_ends.x - 0.6) + 0.05), 1.25, _model.tie_ends.x - 0.6)
		BigShipOnStocks._stretch(_lines[i * 2], _hands(i * 2 + 1), near)
		BigShipOnStocks._stretch(_lines[i * 2 + 1], near, ring)


func _hands(spot: int) -> Vector3:
	var at := ShipWork.PULLERS[spot]
	return Vector3(at.x, ShipyardModels.floor_y(_high, _b.paved, at.x, at.y) + 1.12, at.y + 0.5)
