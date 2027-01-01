class_name VeteranCommand
extends SimCommand
## The player asks the king for a veteran who teaches the garrison (KingsVeteran).


func apply(sim: Simulation) -> void:
	sim.garrison.veteran.invite()
