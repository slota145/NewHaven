class_name GovernorTakesCommand
extends SimCommand
## The governor lifts a crate that is to go from a ship to the stores (GovernorDeeds).

var place: int


func _init(p_place: int) -> void:
	place = p_place


func apply(sim: Simulation) -> void:
	sim.governor.lift(place)
