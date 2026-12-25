class_name SetFlockCommand
extends SimCommand
## The player sets how many grown birds a coop keeps, or sheep a pasture.

var building_id: int
var limit: int


func _init(p_building_id: int, p_limit: int) -> void:
	building_id = p_building_id
	limit = p_limit


func apply(sim: Simulation) -> void:
	var b: Building = sim.buildings.buildings.get(building_id)
	if b and Shepherding.keeps(sim.building_defs.get(b.def_id)):
		sim.shepherding.set_limit(building_id, limit)
	else:
		sim.poultry.set_limit(building_id, limit)
