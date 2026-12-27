class_name NamePlaceCommand
extends SimCommand
## The player names a place that was found; an empty name keeps the one it has.

var id: String
var name: String


func _init(p_id: String, p_name: String) -> void:
	id = p_id
	name = p_name


func apply(sim: Simulation) -> void:
	sim.explorers.rename(id, name)
