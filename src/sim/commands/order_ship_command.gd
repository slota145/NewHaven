class_name OrderShipCommand
extends SimCommand
## The player orders a ship in a shipyard and gives it a name, or calls the order off.

var building_id: int
var name: String
var cancel: bool
var kind: StringName


func _init(p_building_id: int, p_name: String, p_cancel := false, p_kind: StringName = &"cutter") -> void:
	building_id = p_building_id
	name = p_name
	cancel = p_cancel
	kind = p_kind


func apply(sim: Simulation) -> void:
	if cancel:
		sim.fleet.cancel(building_id)
	else:
		sim.fleet.order(building_id, name, kind)
