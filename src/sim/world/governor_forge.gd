class_name GovernorForge
extends RefCounted
## What the governor makes at the forge with their own hands (GovernorDeeds.smith). One bar of iron from the stores, or from the
## forge itself, becomes one thing for the store; what a master makes counts twice, because it lasts twice as long. Without
## iron one can still practise: then the piece goes back to the scrap, but the best of each kind hangs on the wall anyway.

const FORGE := &"forge"
const IRON := &"iron"
## By the kind of piece: 0.. = a hook, a horseshoe, an axe, a sword.
const GOODS: Array[StringName] = [&"fittings", &"fittings", &"tools", &"arms"]
## From so many marks of 100 on it is a fair piece, and a masterpiece.
const FAIR := 62
const MASTERLY := 84

## Pieces finished, and the best marks of each kind (kind -> marks).
var made := 0
var best: Dictionary[int, int] = {}
## The piece in their hands (-1 = none), its marks, and how much of its good it is.
var kind := -1
var marks := 0
var count := 0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


static func grade(p_marks: int) -> int:
	return 2 if p_marks >= MASTERLY else 1 if p_marks >= FAIR else 0


## Bars the governor could take for this forge.
func iron(building: int) -> int:
	var b: Building = _sim.buildings.buildings.get(building)
	return _sim.stockpile.amount(IRON) + (b.input.get(IRON, 0) as int if b else 0)


func finish(building: int, p_kind: int, p_marks: int) -> void:
	var b: Building = _sim.buildings.buildings.get(building)
	if kind >= 0 or b == null or not b.done or b.def_id != FORGE or p_kind < 0 or p_kind >= GOODS.size():
		return
	p_marks = clampi(p_marks, 0, 100)
	if made == 0:
		_sim.chronicle.add(&"first_deed_forge", [])
	if grade(p_marks) == 2 and grade(best.get(p_kind, 0)) < 2:
		_sim.chronicle.add(&"masterpiece", [str(p_kind)])
	made += 1
	best[p_kind] = maxi(best.get(p_kind, 0), p_marks)
	if iron(building) <= 0:
		return
	if _sim.stockpile.amount(IRON) > 0:
		_sim.stockpile.add(IRON, -1)
	else:
		b.input[IRON] -= 1
	kind = p_kind
	marks = p_marks
	count = 2 if grade(p_marks) == 2 else 1


## Only what lies in a store counts.
func store() -> void:
	if kind < 0:
		return
	_sim.stockpile.add(GOODS[kind], count)
	kind = -1
	count = 0


func to_dict() -> Dictionary:
	if made == 0:
		return {}
	var list: Array = []
	for k: int in best:
		list.append([k, best[k]])
	return {"n": made, "best": list, "has": [kind, marks, count]}


func from_dict(d: Dictionary) -> void:
	made = int(d.get("n", 0))
	best.clear()
	for one: Array in d.get("best", []):
		best[int(one[0])] = int(one[1])
	var has: Array = d.get("has", [-1, 0, 0])
	kind = int(has[0])
	marks = int(has[1])
	count = int(has[2])
