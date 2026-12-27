class_name Household
extends RefCounted
## A family: a couple (woman + man, decision D6) and the children living with them, adult ones included until
## they form their own couple. Lives in one dwelling, or in the camp when it has none.

var id: int
var man_id := 0
var woman_id := 0
## Children living at home (also grown-up ones), oldest first.
var children: Array[int] = []
var family_name: String
## Dwelling id, 0 = in the camp.
var dwelling_id := 0
var formed_tick := 0
## When they moved into the home they have now (HomeLife).
var settled_tick := 0
## Children born to this couple (for the limit) and when the last one came.
var born := 0
var last_birth_tick := -1000000
## Evenings in a row without enough to eat (FoodSystem); a hungry family has no children.
var hungry_days := 0
## Food fetched for the own supper, in half loaves (FishMarket).
var larder := 0


func size() -> int:
	return (1 if man_id else 0) + (1 if woman_id else 0) + children.size()


func members() -> Array[int]:
	var out: Array[int] = []
	if man_id:
		out.append(man_id)
	if woman_id:
		out.append(woman_id)
	out.append_array(children)
	return out


func to_dict() -> Dictionary:
	return {"id": id, "man": man_id, "woman": woman_id, "ch": children, "name": family_name, "dw": dwelling_id,
		"formed": formed_tick, "born": born, "last": last_birth_tick, "hungry": hungry_days, "in": settled_tick, "larder": larder}


static func from_dict(d: Dictionary) -> Household:
	var h := Household.new()
	h.id = int(d["id"])
	h.man_id = int(d.get("man", 0))
	h.woman_id = int(d.get("woman", 0))
	for c: Variant in d.get("ch", []):
		h.children.append(int(c))
	h.family_name = String(d.get("name", ""))
	h.dwelling_id = int(d.get("dw", 0))
	h.formed_tick = int(d.get("formed", 0))
	h.settled_tick = int(d.get("in", h.formed_tick))
	h.born = int(d.get("born", 0))
	h.last_birth_tick = int(d.get("last", -1000000))
	h.hungry_days = int(d.get("hungry", 0))
	h.larder = int(d.get("larder", 0))
	return h
