class_name SetPausedCommand
extends SimCommand
## The player stops or restarts a building's work.

var building_id: int
var paused: bool


func _init(p_building_id: int, p_paused: bool) -> void:
	building_id = p_building_id
	paused = p_paused


func apply(sim: Simulation) -> void:
	var b: Building = sim.buildings.buildings.get(building_id)
	if b == null:
		sim.events.command_failed.emit("Nie ma takiego budynku")
		return
	b.paused = paused
	sim.workforce.mark_changed()
