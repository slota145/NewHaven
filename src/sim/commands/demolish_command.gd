class_name DemolishCommand
extends SimCommand
## The player removes a building or a construction site.

var building_id: int


func _init(p_building_id: int) -> void:
	building_id = p_building_id


func apply(sim: Simulation) -> void:
	sim.buildings.demolish(building_id)
