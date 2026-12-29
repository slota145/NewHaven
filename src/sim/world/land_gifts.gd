class_name LandGifts
extends RefCounted
## What a land is known for: every kind of land (GameSetup.LANDS) gives more to some trades than the others do, so
## a second settlement elsewhere, and ships between them, are worth it. Only ever more, never less than usual: whoever
## settled in some land before there were gifts has lost nothing.

## Percent more, by the building of the trade.
const GIVES: Dictionary[StringName, Dictionary] = {
	&"plain": {&"field": 25, &"garden": 25, &"orchard": 25, &"hop_garden": 25, &"cow_pasture": 25, &"sheep_pasture": 25},
	&"stony": {&"quarry": 100},
	&"lakes": {&"fisher_hut": 75, &"net_house": 25},
	&"islands": {&"net_house": 60, &"fisher_hut": 40},
	&"woods": {&"woodcutter": 50, &"hunter_lodge": 50, &"gatherer_hut": 50, &"pig_pen": 25},
}
## The goods that say it on the map and on the cards: [good, building it comes from].
const KNOWN_FOR: Dictionary[StringName, Array] = {
	&"plain": [[&"grain", &"field"], [&"milk", &"cow_pasture"]],
	&"stony": [[&"stone", &"quarry"]],
	&"lakes": [[&"fish", &"fisher_hut"]],
	&"islands": [[&"fish", &"net_house"]],
	&"woods": [[&"wood", &"woodcutter"], [&"mushrooms", &"gatherer_hut"], [&"meat", &"hunter_lodge"]],
}

## What is found in this kind of land and nowhere else: [good, the building it comes from]. Only new buildings are bound to a
## land (BuildingDef.land), so nothing anybody already had is taken away.
const TREASURE: Dictionary[StringName, Array] = {
	&"woods": [&"honey", &"apiary"],
	&"islands": [&"salt", &"salt_works"],
	&"lakes": [&"clay", &"pottery"],
}

## The kind of this land.
var land: StringName
var _sim: Simulation


func _init(map: RegionMap, sim: Simulation = null) -> void:
	_sim = sim
	# before there was a coast with sites all lands were alike
	land = land_at(map.world_seed, map.site) if map.version >= 4 else &"plain"


static func land_at(world_seed: int, site: int) -> StringName:
	return GameSetup.LANDS[CoastSites.land_of(world_seed, site)]


static func percent_in(where: StringName, def_id: StringName) -> int:
	return (GIVES.get(where, {}) as Dictionary).get(def_id, 0)


## The treasure of a kind of land (&"" = none yet).
static func treasure_of(where: StringName) -> StringName:
	return TREASURE[where][0] if TREASURE.has(where) else &""


## The goods that stand for a kind of land on maps; the treasure, if there is one, is the last.
static func signs(where: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for one: Array in KNOWN_FOR[where]:
		out.append(one[0])
	if TREASURE.has(where):
		out.append(TREASURE[where][0])
	return out


## Such a building can stand in this land.
func allows(def: BuildingDef) -> bool:
	return def.land == &"" or def.land == land


## Percent more this land gives there (0 = as everywhere).
func percent(def_id: StringName) -> int:
	return percent_in(land, def_id)


## So many goods of the trade, with what the land adds. Parts of one good wait for the next time (Building.spare).
func add(b: Building, n: int) -> int:
	b.spare += n * percent(b.def_id)
	@warning_ignore("integer_division")
	var more := b.spare / 100
	b.spare %= 100
	return n + more


## A whole harvest, with what the land and the bees near by add.
func harvest(b: Building, def: BuildingDef) -> Dictionary[StringName, int]:
	var out := ProductionSystem.outputs(b, def).duplicate()
	var more := percent(def.id) + (Pollination.percent(_sim, def, b.cells) if _sim else 0)
	for good: StringName in out:
		out[good] = roundi(out[good] * (100 + more) / 100.0)
	return out
