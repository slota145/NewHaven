class_name BearView
extends Node3D
## The bear that comes for honey (BearVisits): it walks out of the woods, sits down beside the hives with a pot between
## its paws, puts its whole head into it, and goes home with the pot on its nose.

const MODELS: Array[AnimalMeshes.Model] = [AnimalMeshes.Model.BEAR, AnimalMeshes.Model.BEAR_POT, AnimalMeshes.Model.BEAR_SITS]
const SIZE := 1.12
const STRIDE := 1.5
const LEAP := 2.4
const REACH := 140.0

var rig: CameraRig
## For the height of the ground.
var wildlife: WildlifeView
## Where it is now (INF = away), for tests and pictures.
var place := Vector3.INF
var _sim: Simulation
var _clock: SimClock
var _meshes: Array[MultiMeshInstance3D] = []
var _yaw := 0.0
var _head := 0.0
var _seconds := 0.0


func setup(sim: Simulation, clock: SimClock) -> void:
	_sim = sim
	_clock = clock
	for model: AnimalMeshes.Model in MODELS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = AnimalMeshes.mesh(model)
		mm.instance_count = 1
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = AnimalMeshes.material(model)
		node.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(sim.region.size + 10, 90, sim.region.size + 10))
		node.visible = false
		add_child(node)
		_meshes.append(node)


func _process(delta: float) -> void:
	if _sim == null:
		return
	var pace: float = (0.0 if _clock.paused else _clock.speed()) if _clock else 1.0
	step(minf(delta, 0.1) * pace, _sim.tick + (_clock.alpha() if _clock else 0.0))


func step(passed: float, time: float) -> void:
	var bear := _sim.bear
	var at := bear.at(time) if bear.here() else Vector2.INF
	if not bear.here() or rig and Vector2(rig.target.x, rig.target.z).distance_to(at) > REACH:
		place = Vector3.INF
		for node: MultiMeshInstance3D in _meshes:
			node.visible = false
		return
	var fresh := place == Vector3.INF
	_seconds += passed
	var size := _sim.region.size
	var eats := bear.act == BearVisits.Act.EATS
	var gait := 0.0
	# its back to the hives: it has not seen the beekeeper, and the beekeeper has not seen it
	var look := at - Walk.centre(bear.hive, size)
	if bear.walk:
		var p := bear.walk.progress(time)
		look = bear.walk.point(p + 1.2, size) - bear.walk.point(p - 0.6 if p > 0.6 else 0.0, size)
		if bear.runs:
			gait = 3.0 + fposmod(p / LEAP, 1.0) * 0.999
		else:
			gait = 1.0 + fposmod(p / STRIDE, 1.0) * 0.999
	if look.length_squared() > 0.001:
		var goal := atan2(look.x, look.y)
		_yaw = goal if fresh else lerp_angle(_yaw, goal, minf(passed * 5.0, 1.0))
	# into the pot, a look around, a lick, into the pot again
	var dips := eats and fmod(_seconds, 5.2) < 3.4
	_head = move_toward(_head, 1.0 if dips else 0.0, passed * 2.2)
	place = Vector3(at.x, wildlife.ground(at) if wildlife else _sim.region.surface_m(floori(at.x), floori(at.y)), at.y)
	var which := 2 if eats else 1 if bear.has_pot else 0
	for i: int in _meshes.size():
		_meshes[i].visible = i == which
	var mm := _meshes[which].multimesh
	mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, _yaw).scaled(Vector3.ONE * SIZE), place))
	mm.set_instance_custom_data(0, Color(gait, _head if eats else 0.12, 0.0, 0.0))
