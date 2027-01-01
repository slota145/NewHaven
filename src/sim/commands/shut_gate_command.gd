class_name ShutGateCommand
extends SimCommand
## The governor turns the windlass: the gate stays shut by day as well, or opens again. People are let through all the same.

var id: int
var shut: bool


func _init(p_id: int, p_shut: bool) -> void:
	id = p_id
	shut = p_shut


func apply(sim: Simulation) -> void:
	var t: CastleTower = sim.walls.towers.list.get(id)
	if t:
		t.shut = shut
