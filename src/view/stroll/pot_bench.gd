class_name PotBench
extends Node3D
## The best pots of the governor on a bench before every pottery, each as it was made (GovernorPots.looks).

const AT := PotteryModels.BENCH
const EVERY := 0.7
const SEEN := 70.0

var _sim: Simulation
var _wood: Material
var _wait := 0.0
var _key := ""


func setup(sim: Simulation, wood: Material) -> void:
	name = "PotBench"
	_sim = sim
	_wood = wood


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	refresh()


func refresh() -> void:
	var has := _sim.governor.potter
	var all: Array[Building] = []
	var key := str(has.version)
	if not has.looks.is_empty():
		for b: Building in _sim.buildings.buildings.values():
			if b.def_id == GovernorPots.WORKS and b.done:
				all.append(b)
				key += "/%d %s %d %s" % [b.id, b.origin, b.rotation, b.flip]
	if key == _key:
		return
	_key = key
	for c: Node in get_children():
		c.queue_free()
	for b: Building in all:
		_fill(b, has.looks)


func _fill(b: Building, looks: Dictionary[int, Dictionary]) -> void:
	var bench := MeshInstance3D.new()
	var m := MeshBuilder.new()
	var y := BuildingModels.FLOOR_Y
	WorkshopModels._bench(m, Vector3(AT.position.x, y, AT.position.y), Vector3(AT.end.x, y + PotteryModels.BENCH_HIGH, AT.end.y))
	bench.mesh = m.build()
	bench.material_override = _wood
	bench.transform = BuildingModels.within(b, Transform3D.IDENTITY)
	bench.visibility_range_end = SEEN
	add_child(bench)
	for kind: int in looks:
		var pot := PotView.new()
		add_child(pot)
		pot.finished(ThrownPot.from_dict(looks[kind]))
		var at := Vector3(AT.position.x + (kind + 0.5) * AT.size.x / GovernorPots.KINDS, y + PotteryModels.BENCH_HIGH, AT.get_center().y)
		pot.transform = BuildingModels.within(b, Transform3D(Basis(Vector3.UP, 0.9 * kind), at))
		for node: GeometryInstance3D in [pot.node, pot._ear] as Array[GeometryInstance3D]:
			node.visibility_range_end = SEEN
