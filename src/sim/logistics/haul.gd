class_name Haul
extends RefCounted
## One trip of someone carrying goods between a building and a store (data only, see LogisticsSystem).

var good: StringName
var count := 0
## The building the goods come from or go to (0 = gone meanwhile: the load goes to a store; less than 0: a Quayside, Letters.QUAY = the quay).
var building_id := 0
## True: from a store into the building's input. False: from the building's output to a store.
var deliver := false
## The goods are in the person's hands (before that `count` is only a promise).
var loaded := false
## Carried on a cart, not in the arms.
var cart := false


func to_dict() -> Dictionary:
	return {"good": good, "n": count, "at": building_id, "in": deliver, "has": loaded, "cart": cart}


static func from_dict(d: Dictionary) -> Haul:
	var h := Haul.new()
	h.good = StringName(d["good"])
	h.count = int(d["n"])
	h.building_id = int(d["at"])
	h.deliver = bool(d["in"])
	h.loaded = bool(d["has"])
	h.cart = bool(d.get("cart", false))
	return h
