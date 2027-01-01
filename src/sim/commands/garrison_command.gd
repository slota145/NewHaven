class_name GarrisonCommand
extends SimCommand
## How many soldiers the player would like in the castle (Garrison): more = volunteers come forward, fewer = the newest go back
## to their work.

var wanted: int


func _init(p_wanted: int) -> void:
	wanted = p_wanted


func apply(sim: Simulation) -> void:
	if wanted > sim.garrison.wanted and sim.garrison.keeps().is_empty():
		sim.events.command_failed.emit("Najpierw zbuduj donżon: tam zgłaszają się ochotnicy")
		return
	sim.garrison.call_for(wanted)
