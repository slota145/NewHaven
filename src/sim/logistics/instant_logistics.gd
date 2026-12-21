class_name InstantLogistics
extends RefCounted
## Placeholder logistics until M10: goods move between building buffers and the settlement stock at once,
## with no carriers and no distance. Outputs go to the stock; inputs are refilled from it up to the buffer
## size. M10 replaces this with storehouses, building buffers and carrying jobs; production does not change.

var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func step() -> void:
	var stock := _sim.stockpile
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if not b.done or (b.input.is_empty() and b.output.is_empty() and b.workers == 0):
			continue
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if def == null or not def.produces():
			continue
		for good: StringName in b.output:
			if b.output[good] > 0:
				stock.add(good, b.output[good])
				b.output[good] = 0
		if b.paused:
			continue
		for good: StringName in def.recipe_inputs:
			var want: int = ProductionSystem.buffer_limit(def, def.recipe_inputs, good) - b.input.get(good, 0)
			var take := mini(want, stock.amount(good))
			if take > 0:
				stock.add(good, -take)
				b.input[good] = b.input.get(good, 0) + take
