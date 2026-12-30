class_name GovernorDeeds
extends RefCounted
## What the governor has brought to the settlement with their own hands, for fun: nobody waits for it or counts on it.

## Nobody carries more at once.
const LOAD := 5
const GOODS: Array[StringName] = [&"fish"]

var brought: Dictionary[StringName, int] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func bring(good: StringName, count: int) -> void:
	if not good in GOODS or count <= 0:
		return
	if brought.is_empty():
		_sim.chronicle.add(&"first_deed", [])
	var n := mini(count, LOAD)
	brought[good] = brought.get(good, 0) + n
	_sim.stockpile.add(good, n)


func to_dict() -> Dictionary:
	var out := {}
	for good: StringName in brought:
		out[String(good)] = brought[good]
	return out


func from_dict(d: Dictionary) -> void:
	brought.clear()
	for good: String in d:
		brought[StringName(good)] = int(d[good])
