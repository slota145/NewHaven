class_name SetFlockCommand
extends SimCommand
## The player sets how many grown birds a coop keeps, or sheep or cows a pasture, or pigs a pen.

var building_id: int
var limit: int


func _init(p_building_id: int, p_limit: int) -> void:
	building_id = p_building_id
	limit = p_limit


func apply(sim: Simulation) -> void:
	var b: Building = sim.buildings.buildings.get(building_id)
	var herder := sim.herder(sim.building_defs.get(b.def_id)) if b else null
	if herder:
		herder.set_limit(building_id, limit)
	else:
		sim.poultry.set_limit(building_id, limit)
