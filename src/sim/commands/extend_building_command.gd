class_name ExtendBuildingCommand
extends SimCommand
## The player lets add to an older building what new ones of its kind have (a wing, a tower, …), on this or the other side.

var building_id: int
var flip: bool


func _init(p_building_id: int, p_flip := false) -> void:
	building_id = p_building_id
	flip = p_flip


func apply(sim: Simulation) -> void:
	sim.buildings.extend(building_id, flip)
