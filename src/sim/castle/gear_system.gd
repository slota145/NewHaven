class_name GearSystem
extends WearSystem
## What a soldier of the castle needs: a padded coat from the tailor, a helmet and a spear from the forge. Both are only made
## when somebody waits for them, and two more to keep. Soldiers come for them by themselves; until then a bucket will do.

const GAMBESON := &"gambeson"
const ARMS := &"arms"
const GOODS: Array[StringName] = [GAMBESON, ARMS]
const TRY_ON := 14
## So many of each are kept ready once there is a castle with people in it.
const SPARE := 2
const SPARE_SHED := 4


func _init(sim: Simulation) -> void:
	_sim = sim
	good = GAMBESON
	act = Citizen.Act.GEAR
	try_on = TRY_ON


func wants(c: Citizen) -> bool:
	return not choices(c).is_empty()


func choices(c: Citizen) -> Array[StringName]:
	var out: Array[StringName] = []
	var s: Garrison.Soldier = _sim.garrison.soldiers.get(c.id)
	if s and not s.gambeson:
		out.append(GAMBESON)
	if s and not s.arms:
		out.append(ARMS)
	return out


func makers() -> Array[Building]:
	if _version != _sim.buildings.version:
		_version = _sim.buildings.version
		_makers = []
		for b: Building in _sim.buildings.buildings.values():
			var def: BuildingDef = _sim.building_defs.get(b.def_id)
			if b.done and def and made_by(def) != &"":
				_makers.append(b)
	return _makers


## Which of the two comes from such a workshop (empty = none).
static func made_by(def: BuildingDef) -> StringName:
	return GAMBESON if def.fourth_outputs.has(GAMBESON) else ARMS if def.third_outputs.has(ARMS) else &""


## How many are missing.
func lacks(what: StringName) -> int:
	var n := 0
	for s: Garrison.Soldier in _sim.garrison.soldiers.values():
		n += 1 if not (s.gambeson if what == GAMBESON else s.arms) else 0
	return n


func kept_back(b: Building) -> int:
	var what := made_by(_sim.building_defs[b.def_id])
	return mini(b.output.get(what, 0), lacks(what))


func put_on(c: Citizen) -> bool:
	var shop: Building = _sim.buildings.buildings.get(c.building_id)
	for what: StringName in choices(c):
		if shop and shop.output.get(what, 0) > 0:
			shop.output[what] -= 1
		elif shop == null and c.building_id == 0 and _sim.stockpile.amount(what) > 0:
			_sim.stockpile.add(what, -1)
		else:
			continue
		c.until_tick = _sim.tick + try_on
		_sim.garrison.dressed(c, what)
		return true
	return false


## Which workshops make them now. One who waits is enough, and a few are always kept.
func step() -> void:
	if _sim.tick % 10 != 6:
		return
	var spare := 0 if _sim.garrison.soldiers.is_empty() else SPARE_SHED if _sim.garrison.has_armoury() else SPARE
	for what: StringName in GOODS:
		var short := lacks(what) + spare - _sim.stockpile.amount(what)
		for b: Building in makers():
			if made_by(_sim.building_defs[b.def_id]) == what:
				short -= b.output.get(what, 0)
		for b: Building in makers():
			if made_by(_sim.building_defs[b.def_id]) == what:
				b.arming = short > 0


## Somebody waits for arms, and there is no forge: the king's ship brings some for gold.
func wants_to_buy() -> bool:
	return lacks(ARMS) > _sim.stockpile.amount(ARMS) and not makers().any(func(b: Building) -> bool: return made_by(_sim.building_defs[b.def_id]) == ARMS)
