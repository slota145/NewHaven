class_name GovernorWares
extends RefCounted
## What the governor makes in a workshop out of one piece of something: a pot (GovernorPots), a loaf (GovernorLoaves). It counts in
## a store only, a masterpiece twice. With nothing to make it from one practises. The best of each kind is shown at the workshop
## just as it was made: how it looks is kept, and the simulation does not look into that.

const KINDS := 4

var works: StringName
var raw: StringName
var good: StringName
## For the chronicle.
var first_deed: StringName
var master_deed: StringName

var made := 0
## kind -> marks, and kind -> how it looks.
var best: Dictionary[int, int] = {}
var looks: Dictionary[int, Dictionary] = {}
## What is in their hands (-1 = none), how it looks, and how many pieces it counts for.
var kind := -1
var look: Dictionary = {}
var count := 0
## Changes with every new one that is shown.
var version := 0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func stock(building: int) -> int:
	var b: Building = _sim.buildings.buildings.get(building)
	return _sim.stockpile.amount(raw) + ((b.input.get(raw, 0) as int) + (b.output.get(raw, 0) as int) - _sim.logistics.claimed(building, raw) if b else 0)


func finish(building: int, p_kind: int, marks: int, p_look: Dictionary) -> void:
	var b: Building = _sim.buildings.buildings.get(building)
	if kind >= 0 or b == null or not b.done or b.def_id != works or p_kind < 0 or p_kind >= KINDS:
		return
	marks = clampi(marks, 0, 100)
	if made == 0:
		_sim.chronicle.add(first_deed, [])
	if GovernorForge.grade(marks) == 2 and GovernorForge.grade(best.get(p_kind, 0)) < 2:
		_sim.chronicle.add(master_deed, [str(p_kind)])
	made += 1
	if marks >= best.get(p_kind, 0):
		best[p_kind] = marks
		looks[p_kind] = p_look
		version += 1
	if stock(building) <= 0:
		return
	if b.output.get(raw, 0) - _sim.logistics.claimed(building, raw) > 0:
		b.output[raw] -= 1
	elif b.input.get(raw, 0) > 0:
		b.input[raw] -= 1
	else:
		_sim.stockpile.add(raw, -1)
	kind = p_kind
	look = p_look
	count = 2 if GovernorForge.grade(marks) == 2 else 1


## Only what stands in a store counts.
func store() -> void:
	if kind < 0:
		return
	_sim.stockpile.add(good, count)
	kind = -1
	count = 0
	look = {}


func to_dict() -> Dictionary:
	if made == 0:
		return {}
	var list: Array = []
	for k: int in best:
		list.append([k, best[k], looks[k]])
	return {"n": made, "best": list, "has": [kind, count, look]}


func from_dict(d: Dictionary) -> void:
	made = int(d.get("n", 0))
	version += 1
	best.clear()
	looks.clear()
	for one: Array in d.get("best", []):
		best[int(one[0])] = int(one[1])
		looks[int(one[0])] = one[2]
	var has: Array = d.get("has", [-1, 0, {}])
	kind = int(has[0])
	count = int(has[1])
	look = has[2]
