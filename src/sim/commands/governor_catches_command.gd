class_name GovernorCatchesCommand
extends SimCommand
## Fish the governor has caught from the deck of a ship go below (GovernorHelm).

var count: int


func _init(p_count: int) -> void:
	count = p_count


func apply(sim: Simulation) -> void:
	sim.governor.helm.stow_fish(count)
