class_name ToolKits
extends RefCounted
## Good tools from the forge. Whoever works with axes, saws, picks and shovels gets a set, carried there like any other good,
## and for half a year the work goes faster. When it is worn out, a new set comes, if there is one in the stores. Without
## tools from the forge people work with their old ones, as fast as ever.

const GOOD := &"tools"
const SET := 2
const LASTS := 12 * GameCalendar.MINUTES_PER_DAY
## Every so many ticks the work of one more tick is done.
const EXTRA_EVERY := 5
## The next set is ordered so long before the old one is worn out.
const AHEAD := GameCalendar.MINUTES_PER_DAY
const USERS: Array[StringName] = [&"woodcutter", &"sawmill", &"quarry", &"shipyard", &"big_shipyard", &"ore_mine", &"pottery", &"tar_yard"]

## Building -> until when its tools are good.
var until: Dictionary[int, int] = {}
var _told := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


static func uses(def: BuildingDef) -> bool:
	return def.id in USERS


func sharp(id: int) -> bool:
	return until.get(id, 0) > _sim.tick


## Tools to be brought there (0 = none).
func wanted(b: Building) -> int:
	return SET if b.def_id in USERS and until.get(b.id, 0) - _sim.tick < AHEAD else 0


## Hands more than there are, in this tick.
func extra(b: Building, hands: int) -> int:
	return hands if _sim.tick % EXTRA_EVERY == 0 and sharp(b.id) else 0


func days_left(id: int) -> int:
	return ceili((until.get(id, 0) - _sim.tick) / float(GameCalendar.MINUTES_PER_DAY))


func step() -> void:
	if _sim.tick % 10 != 3:
		return
	for id: int in until.keys():
		if not _sim.buildings.buildings.has(id):
			until.erase(id)
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if b.done and b.input.get(GOOD, 0) >= SET and not sharp(id):
			b.input.erase(GOOD)
			until[id] = _sim.tick + LASTS
			if not _told:
				_told = true
				_sim.chronicle.add(&"first_tools", [(_sim.building_defs[b.def_id] as BuildingDef).display_name])


func to_dict() -> Dictionary:
	var list: Array = []
	for id: int in until:
		list.append([id, until[id]])
	return {"until": list, "told": _told}


func from_dict(d: Dictionary) -> void:
	until.clear()
	_told = bool(d.get("told", false))
	for a: Array in d.get("until", []):
		until[int(a[0])] = int(a[1])
