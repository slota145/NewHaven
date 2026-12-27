class_name Discovery
extends RefCounted
## A place somebody of the settlement has found; its name is on the map from then on.

var id := ""
var kind: StringName
var at := Vector2.ZERO
var radius := 20.0
var name := ""
## The player has given the name (or kept the one the explorers thought of).
var named := false
var tick := 0
## Something is still there for whoever can take it.
var full := false
var site := 0


func to_dict() -> Dictionary:
	return {"id": id, "kind": kind, "at": [roundi(at.x), roundi(at.y)], "r": roundi(radius), "name": name, "named": named, "t": tick, "full": full, "site": site}


static func from_dict(d: Dictionary) -> Discovery:
	var one := Discovery.new()
	one.id = String(d["id"])
	one.kind = StringName(d["kind"])
	one.at = Vector2(float(d["at"][0]), float(d["at"][1]))
	one.radius = float(d["r"])
	one.name = String(d["name"])
	one.named = bool(d["named"])
	one.tick = int(d["t"])
	one.full = bool(d["full"])
	one.site = int(d["site"])
	return one
