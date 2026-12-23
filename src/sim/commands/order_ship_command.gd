class_name OrderShipCommand
extends SimCommand
## The player orders a cutter in a shipyard and gives it a name, or calls the order off.

var building_id: int
var name: String
var cancel: bool


func _init(p_building_id: int, p_name: String, p_cancel := false) -> void:
	building_id = p_building_id
	name = p_name
	cancel = p_cancel


func apply(sim: Simulation) -> void:
	if cancel:
		sim.fleet.cancel(building_id)
	else:
		sim.fleet.order(building_id, name)
