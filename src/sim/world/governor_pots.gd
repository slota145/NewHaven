class_name GovernorPots
extends RefCounted
## What the governor makes at the potter's wheel (GovernorDeeds.potter). A lump of clay, from the pottery or from a store, becomes
## a pot for the stores, a masterpiece counts twice. Without clay one practises. The best of each kind stands on the bench before
## every pottery exactly as it was made: shape and painting are kept, and the simulation does not look into them.

const WORKS := &"pottery"
const CLAY := &"clay"
const GOOD := &"pots"
const KINDS := 4

var made := 0
## kind -> marks, and kind -> how it looks.
var best: Dictionary[int, int] = {}
var looks: Dictionary[int, Dictionary] = {}
## The pot in their hands (-1 = none), how it looks, and how many pots it counts for.
var kind := -1
var look: Dictionary = {}
var count := 0
## Changes with every new pot on the bench.
var version := 0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func clay(building: int) -> int:
	var b: Building = _sim.buildings.buildings.get(building)
	return _sim.stockpile.amount(CLAY) + ((b.input.get(CLAY, 0) as int) + (b.output.get(CLAY, 0) as int) - _sim.logistics.claimed(building, CLAY) if b else 0)


func finish(building: int, p_kind: int, marks: int, p_look: Dictionary) -> void:
	var b: Building = _sim.buildings.buildings.get(building)
	if kind >= 0 or b == null or not b.done or b.def_id != WORKS or p_kind < 0 or p_kind >= KINDS:
		return
	marks = clampi(marks, 0, 100)
	if made == 0:
		_sim.chronicle.add(&"first_deed_pot", [])
	if GovernorForge.grade(marks) == 2 and GovernorForge.grade(best.get(p_kind, 0)) < 2:
		_sim.chronicle.add(&"master_pot", [str(p_kind)])
	made += 1
	if marks >= best.get(p_kind, 0):
		best[p_kind] = marks
		looks[p_kind] = p_look
		version += 1
	if clay(building) <= 0:
		return
	if b.output.get(CLAY, 0) - _sim.logistics.claimed(building, CLAY) > 0:
		b.output[CLAY] -= 1
	elif b.input.get(CLAY, 0) > 0:
		b.input[CLAY] -= 1
	else:
		_sim.stockpile.add(CLAY, -1)
	kind = p_kind
	look = p_look
	count = 2 if GovernorForge.grade(marks) == 2 else 1


## Only what stands in a store counts.
func store() -> void:
	if kind < 0:
		return
	_sim.stockpile.add(GOOD, count)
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
