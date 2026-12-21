class_name Dwelling
extends RefCounted
## A flat in a residential building (decision D6): one household at most.

var id: int
var building_id: int
var capacity: int
## 0 = free.
var household_id := 0


func to_dict() -> Dictionary:
	return {"id": id, "b": building_id, "cap": capacity, "hh": household_id}


static func from_dict(d: Dictionary) -> Dwelling:
	var w := Dwelling.new()
	w.id = int(d["id"])
	w.building_id = int(d["b"])
	w.capacity = int(d["cap"])
	w.household_id = int(d.get("hh", 0))
	return w
