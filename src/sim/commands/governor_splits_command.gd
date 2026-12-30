class_name GovernorSplitsCommand
extends SimCommand
## The governor has split one of the knotty logs at a woodcutters' hut (GovernorDeeds).

var building: int


func _init(p_building: int) -> void:
	building = p_building


func apply(sim: Simulation) -> void:
	sim.governor.split(building)
