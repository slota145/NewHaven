class_name PotBench
extends WaresShow
## The best pots of the governor on a bench before every pottery, each as it was made.

const AT := PotteryModels.BENCH


func wares() -> GovernorWares:
	return _sim.governor.potter


func _fill(b: Building, looks: Dictionary[int, Dictionary]) -> void:
	var m := MeshBuilder.new()
	var y := BuildingModels.FLOOR_Y
	WorkshopModels._bench(m, Vector3(AT.position.x, y, AT.position.y), Vector3(AT.end.x, y + PotteryModels.BENCH_HIGH, AT.end.y))
	_stand(b, m)
	for kind: int in looks:
		var pot := PotView.new()
		add_child(pot)
		pot.finished(ThrownPot.from_dict(looks[kind]))
		var at := Vector3(AT.position.x + (kind + 0.5) * AT.size.x / GovernorWares.KINDS, y + PotteryModels.BENCH_HIGH, AT.get_center().y)
		pot.transform = BuildingModels.within(b, Transform3D(Basis(Vector3.UP, 0.9 * kind), at))
		for node: GeometryInstance3D in [pot.node, pot._ear] as Array[GeometryInstance3D]:
			node.visibility_range_end = SEEN
