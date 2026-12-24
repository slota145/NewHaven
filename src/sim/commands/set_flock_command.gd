class_name SetFlockCommand
extends SimCommand
## The player sets how many grown birds a coop keeps.

var building_id: int
var limit: int


func _init(p_building_id: int, p_limit: int) -> void:
	building_id = p_building_id
	limit = p_limit


func apply(sim: Simulation) -> void:
	sim.poultry.set_limit(building_id, limit)
