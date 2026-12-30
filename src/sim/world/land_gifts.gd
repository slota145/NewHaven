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
	&"stony": [&"ore", &"ore_mine"],
	&"plain": [&"horse", &"stud"],
}

## What the earth of a place is good for, whatever the kind of its land: every three sites in a row have all three.
const FERTILE: Array[StringName] = [&"grapes", &"olives", &"spices"]
## Those somebody can already grow; the others are kept quiet about until then.
const GROWN: Array[StringName] = [&"grapes", &"olives", &"spices"]
## Vines like it warm: percent more where the vineyard climbs so many steps (0.25 m) from its lowest place to the highest.
const SUNNY := 20
const SLOPE := 6
## Olive trees live for a thousand years and get better at it: percent more after every harvest, and the most of it.
const OLDER := 5
const OLDEST := 25

## The kind of this land, and what its earth is good for.
var land: StringName
var fertile: StringName
var _sim: Simulation


func _init(map: RegionMap, sim: Simulation = null) -> void:
	_sim = sim
	# before there was a coast with sites all lands were alike
	land = land_at(map.world_seed, map.site) if map.version >= 4 else &"plain"
	fertile = fertile_at(map.world_seed, map.site) if map.version >= 4 else &"grapes"


static func land_at(world_seed: int, site: int) -> StringName:
	return GameSetup.LANDS[CoastSites.land_of(world_seed, site)]


static func fertile_at(world_seed: int, site: int) -> StringName:
	var three := floori(site / 3.0)
	var left := FERTILE.duplicate()
	var out := FERTILE[0]
	for i: int in posmod(site, 3) + 1:
		out = left.pop_at(floori(RegionGenerator.hash01(world_seed + 433, three, i) * left.size()))
	return out


static func percent_in(where: StringName, def_id: StringName) -> int:
	return (GIVES.get(where, {}) as Dictionary).get(def_id, 0)


## The treasure of a kind of land (&"" = none yet).
static func treasure_of(where: StringName) -> StringName:
	return TREASURE[where][0] if TREASURE.has(where) else &""


## The goods that stand for a kind of land on maps; the treasure, if there is one, is the last. Then what the earth is
## good for.
static func signs(where: StringName, earth := &"") -> Array[StringName]:
	var out: Array[StringName] = []
	for one: Array in KNOWN_FOR[where]:
		out.append(one[0])
	if TREASURE.has(where):
		out.append(TREASURE[where][0])
	if earth in GROWN:
		out.append(earth)
	return out


static func signs_at(world_seed: int, site: int) -> Array[StringName]:
	return signs(land_at(world_seed, site), fertile_at(world_seed, site))


func signs_here() -> Array[StringName]:
	return signs(land, fertile)


## Such a building can stand in this land.
func allows(def: BuildingDef) -> bool:
	return (def.land == &"" or def.land == land) and (def.fertile == &"" or def.fertile == fertile)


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


## Percent more for vines on a slope.
func sunny(def: BuildingDef, cells: PackedInt32Array) -> int:
	if _sim == null or not def.vines or cells.is_empty():
		return 0
	var heights := _sim.region.heights
	var low := heights[cells[0]]
	var high := low
	for cell: int in cells:
		low = mini(low, heights[cell])
		high = maxi(high, heights[cell])
	return SUNNY if high - low >= SLOPE else 0


## Percent more for old olive trees.
static func aged(b: Building, def: BuildingDef) -> int:
	return mini(b.harvests * OLDER, OLDEST) if def.olive_trees else 0


## A whole harvest, with what the land, the sun, the years and the bees near by add.
func harvest(b: Building, def: BuildingDef) -> Dictionary[StringName, int]:
	var out := ProductionSystem.outputs(b, def).duplicate()
	var more := percent(def.id) + sunny(def, b.cells) + aged(b, def) + (Pollination.percent(_sim, def, b.cells) if _sim else 0)
	for good: StringName in out:
		out[good] = roundi(out[good] * (100 + more) / 100.0)
	return out
