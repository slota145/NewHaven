class_name ArmShipCommand
extends SimCommand
## One of our big ships is made a warship in the big shipyard, or an ordinary ship again (Gunnery).

var building_id: int
var boat_id: int
var arm: bool


func _init(p_building_id: int, p_boat_id: int, p_arm: bool) -> void:
	building_id = p_building_id
	boat_id = p_boat_id
	arm = p_arm


func apply(sim: Simulation) -> void:
	sim.gunnery.order(building_id, boat_id, arm)
