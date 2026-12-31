class_name SaluteCommand
extends SimCommand
## The player lets a battery fire its guns once, just for joy.

var building_id: int


func _init(p_building_id: int) -> void:
	building_id = p_building_id


func apply(sim: Simulation) -> void:
	var b: Building = sim.buildings.buildings.get(building_id)
	if b:
		sim.battery.fire(b)
