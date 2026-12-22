class_name SetWorkersCommand
extends SimCommand
## The player sets how many work places a building offers and how important it is for staffing.

var building_id: int
var places: int
var priority: int


func _init(p_building_id: int, p_places: int, p_priority: int) -> void:
	building_id = p_building_id
	places = p_places
	priority = p_priority


func apply(sim: Simulation) -> void:
	var b: Building = sim.buildings.buildings.get(building_id)
	var def: BuildingDef = sim.building_defs.get(b.def_id) if b else null
	if def == null:
		sim.events.command_failed.emit("Nie ma takiego budynku")
		return
	b.wanted_workers = clampi(places, 0, ProductionSystem.staff(b, def))
	b.priority = clampi(priority, WorkforceSystem.Priority.LOW, WorkforceSystem.Priority.HIGH)
	sim.workforce.mark_changed()
