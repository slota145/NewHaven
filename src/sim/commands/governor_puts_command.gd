class_name GovernorPutsCommand
extends SimCommand
## The governor puts a crate down: in a store, or somewhere else, and then porters finish the way (GovernorDeeds).

var in_store: bool


func _init(p_in_store: bool) -> void:
	in_store = p_in_store


func apply(sim: Simulation) -> void:
	sim.governor.put_down(in_store)
