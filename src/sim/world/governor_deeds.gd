class_name GovernorDeeds
extends RefCounted
## What the governor has brought to the settlement with their own hands, for fun: nobody waits for it or counts on it.
## Fish come from the water; wood from the knotty logs that woodcutters leave lying at every hut, a few new ones each day.

## Nobody carries more at once.
const LOAD := 5
const GOODS: Array[StringName] = [&"fish", &"wood"]
const HUT := &"woodcutter"
## Knotty logs at a hut in the morning.
const KNOTS := 5

var brought: Dictionary[StringName, int] = {}
## Split by the governor and not brought to a store yet.
var split_wood := 0
## Logs split today at each hut, and which day that was.
var _used: Dictionary[int, int] = {}
var _day := -1
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## Knotty logs that still lie at this hut.
func knots(building: int) -> int:
	var b: Building = _sim.buildings.buildings.get(building)
	if b == null or not b.done or b.def_id != HUT:
		return 0
	return KNOTS - (_used.get(building, 0) if _day == _sim.calendar.day(_sim.tick) else 0)


func split(building: int) -> void:
	if knots(building) <= 0:
		return
	var today := _sim.calendar.day(_sim.tick)
	if _day != today:
		_day = today
		_used.clear()
	_used[building] = _used.get(building, 0) + 1
	split_wood += 1


func bring(good: StringName, count: int) -> void:
	var n := mini(count, LOAD)
	if good == &"wood":
		n = mini(n, split_wood)
	if not good in GOODS or n <= 0:
		return
	if not brought.has(good):
		_sim.chronicle.add(&"first_deed" if good == &"fish" else &"first_deed_wood", [])
	if good == &"wood":
		split_wood -= n
	brought[good] = brought.get(good, 0) + n
	_sim.stockpile.add(good, n)


func to_dict() -> Dictionary:
	var out := {}
	for good: StringName in brought:
		out[String(good)] = brought[good]
	if _day >= 0:
		var used := {}
		for id: int in _used:
			used[str(id)] = _used[id]
		out["_split"] = {"day": _day, "used": used, "ready": split_wood}
	return out


func from_dict(d: Dictionary) -> void:
	brought.clear()
	_used.clear()
	_day = -1
	split_wood = 0
	for key: String in d:
		if key != "_split":
			brought[StringName(key)] = int(d[key])
			continue
		_day = int(d[key]["day"])
		split_wood = int(d[key]["ready"])
		for id: String in d[key]["used"]:
			_used[int(id)] = int(d[key]["used"][id])
