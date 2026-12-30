class_name GovernorBoardsCommand
extends SimCommand
## The governor takes the helm of one of our moored ships (GovernorHelm).

var boat_id: int


func _init(p_boat: int) -> void:
	boat_id = p_boat


func apply(sim: Simulation) -> void:
	sim.governor.helm.board(boat_id)
