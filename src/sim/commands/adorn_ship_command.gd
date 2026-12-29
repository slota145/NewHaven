class_name AdornShipCommand
extends SimCommand
## One of our merchant ships gets a sun of amber on its bow (SeaTrade).

var boat_id: int


func _init(p_boat_id: int) -> void:
	boat_id = p_boat_id


func apply(sim: Simulation) -> void:
	sim.fleet.trade.adorn(boat_id)
