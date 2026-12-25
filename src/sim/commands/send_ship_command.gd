class_name SendShipCommand
extends SimCommand
## A merchant ship is to sail with what it has on board, without waiting for more.

var boat_id: int


func _init(p_boat_id: int) -> void:
	boat_id = p_boat_id


func apply(sim: Simulation) -> void:
	sim.fleet.trade.send(boat_id)
