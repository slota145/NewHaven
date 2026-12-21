class_name Chronicle
extends RefCounted
## The settlement's chronicle (decision D21): what happened and when — births, couples, moving in,
## growing up, finished buildings. Entries are data ({tick, kind, names}); the UI writes the sentences.
## Names are stored as they were at that moment (a later marriage does not rewrite history).

const LIMIT := 1000

var entries: Array[Dictionary] = []
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func add(kind: StringName, names: Array[String] = []) -> void:
	var entry := {"t": _sim.tick, "k": String(kind), "p": names}
	entries.append(entry)
	if entries.size() > LIMIT:
		entries.pop_front()
	_sim.events.chronicle_added.emit(entry)


## The newest entries first.
func latest(count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(entries.size() - 1, maxi(entries.size() - 1 - count, -1), -1):
		out.append(entries[i])
	return out


func to_dict() -> Array:
	return entries.duplicate(true)


func from_dict(list: Array) -> void:
	entries.clear()
	for e: Variant in list:
		entries.append(e as Dictionary)
