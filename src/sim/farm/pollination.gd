class_name Pollination
extends RefCounted
## Bees of an apiary see to the blossom around it: orchards and vegetable gardens near by give more. Only ever more:
## without an apiary they give what they always gave.

const HELPS: Array[StringName] = [&"orchard", &"garden"]
## Percent more (one apiary is enough, a second one adds nothing).
const MORE := 20
## The cells of a plot that are looked at.
const LOOKS := 16


## Percent more for what grows on these cells.
static func percent(sim: Simulation, def: BuildingDef, cells: PackedInt32Array) -> int:
	if def.id not in HELPS or cells.is_empty():
		return 0
	for id: int in sim.buildings.buildings:
		var b: Building = sim.buildings.buildings[id]
		var from: BuildingDef = sim.building_defs[b.def_id]
		if from.harvest == ProductionSystem.BEES and b.done and reaches(ProductionSystem.centre(b), from.work_radius, cells, sim.region.size):
			return MORE
	return 0


static func reaches(centre: Vector2, radius: float, cells: PackedInt32Array, size: int) -> bool:
	@warning_ignore("integer_division")
	var step := maxi(cells.size() / LOOKS, 1)
	for i: int in range(0, cells.size(), step):
		if Walk.centre(cells[i], size).distance_to(centre) <= radius:
			return true
	return false


## Orchards and gardens the bees of an apiary there would help.
static func around(sim: Simulation, centre: Vector2, radius: float) -> int:
	var n := 0
	for id: int in sim.buildings.buildings:
		var b: Building = sim.buildings.buildings[id]
		n += 1 if b.def_id in HELPS and reaches(centre, radius, b.cells, sim.region.size) else 0
	return n
