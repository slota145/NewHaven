class_name TimberReserve
extends RefCounted
## Wood that stays in the stores for building: the sawmill and the tar yard, which would eat the whole forest, take only what
## is above it. The player says how much that is. Nobody else has to ask, they need too little.

const WOOD := &"wood"
const EATERS: Array[StringName] = [&"sawmill", &"tar_yard"]
const STEPS: Array[int] = [0, 20, 40, 80]
const USUAL := 20
## Logs a sawmill keeps in its yard: a morning's work, not half a wood.
const AT_MILL := 12

var kept := USUAL
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


static func eats(def: BuildingDef) -> bool:
	return def != null and def.id in EATERS


## What those may take out of the stores.
func spare() -> int:
	return maxi(_sim.stockpile.amount(WOOD) - kept, 0)


## The building stands only because the rest is for building.
func holds_back(def: BuildingDef) -> bool:
	return eats(def) and spare() == 0 and kept > 0


func next() -> int:
	return STEPS[(STEPS.find(kept) + 1) % STEPS.size()]


func to_dict() -> Dictionary:
	return {"kept": kept}


func from_dict(d: Dictionary) -> void:
	kept = int(d.get("kept", USUAL))
