class_name GovernorDocksCommand
extends SimCommand
## The governor gives the helm back: the ship sails to a pier by itself (GovernorHelm).


func apply(sim: Simulation) -> void:
	sim.governor.helm.dock()
