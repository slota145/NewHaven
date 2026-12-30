class_name DyeSailsCommand
extends SimCommand
## One of our ships gets sails of blue cloth (SeaTrade).

var boat_id: int


func _init(p_boat_id: int) -> void:
	boat_id = p_boat_id


func apply(sim: Simulation) -> void:
	sim.fleet.trade.dye(boat_id)
