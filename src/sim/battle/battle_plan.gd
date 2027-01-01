class_name BattlePlan
extends RefCounted
## Who meets whom in a trial battle ("Bitwa próbna" in the main menu): the kinds of our ships, the first of them the
## governor's, those of the Raven Brotherhood (none is fine as well), and how good their captains are.

## How the ravens are: they only float there, or a captain as on the king's easy, middling and hard commissions.
enum Ravens { TARGETS, EASY, USUAL, HARD }

const ANY := -1
const OURS := 5
const THEIRS := 6
## How far off their shots fall (m), how long they load (ticks), how much sail they dare, share of the strength of their ship.
const SKILL: Dictionary[Ravens, Array] = {
	Ravens.TARGETS: [9.0, 50, 0.0, 1.0], Ravens.EASY: [9.0, 50, 0.68, 0.6], Ravens.USUAL: [7.6, 46, 0.72, 0.8], Ravens.HARD: [6.0, 40, 0.78, 0.95]}

var ours: Array[StringName] = [&"brig"]
var theirs: Array[StringName] = [&"brig"]
var ravens := Ravens.USUAL
## SeaSky.Kind, or ANY: nobody knows before.
var sky := 0
var rocks := false


## Everything that can fight, small ones first; prizes: also what the ravens have lost to us.
static func kinds(defs: Dictionary[StringName, ShipDef], prizes := true) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in defs:
		if (prizes or not defs[id].prize) and defs[id].guns > 0 and not defs[id].foreign:
			out.append(id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return WarHull.of(a).strength < WarHull.of(b).strength)
	return out


## Our ships, ready to sail: guns, powder, a name each.
func boats(defs: Dictionary[StringName, ShipDef]) -> Array[Boat]:
	var out: Array[Boat] = []
	var used: Dictionary[StringName, int] = {}
	for kind: StringName in ours:
		var b := Boat.new()
		b.id = out.size() + 1
		b.kind = kind
		var names := defs[kind].names
		var n: int = used.get(kind, 0)
		used[kind] = n + 1
		b.name = names[n % names.size()] if not names.is_empty() else defs[kind].display_name
		b.guns = defs[kind].guns
		b.powder = 3
		out.append(b)
	return out


func to_dict() -> Dictionary:
	return {"ours": ours, "theirs": theirs, "ravens": ravens, "sky": sky, "rocks": rocks}


## What is no longer known is left out; there is always a ship of ours.
static func from_dict(d: Dictionary, defs: Dictionary[StringName, ShipDef]) -> BattlePlan:
	var p := BattlePlan.new()
	var known := kinds(defs)
	p.ours.assign(_known(d.get("ours", []), known, OURS))
	p.theirs.assign(_known(d.get("theirs", []), kinds(defs, false), THEIRS))
	if p.ours.is_empty():
		p.ours.append(known[0])
	p.ravens = clampi(int(d.get("ravens", Ravens.USUAL)), 0, Ravens.size() - 1) as Ravens
	p.sky = clampi(int(d.get("sky", 0)), ANY, SeaSky.Kind.size() - 1)
	p.rocks = bool(d.get("rocks", false))
	return p


static func _known(list: Variant, known: Array[StringName], most: int) -> Array[StringName]:
	var out: Array[StringName] = []
	if list is Array:
		for id: Variant in list:
			if StringName(str(id)) in known and out.size() < most:
				out.append(StringName(str(id)))
	return out
