class_name Berth
extends RefCounted
## A place where a ship can lie by a high deck, and the way to it: the ship sails in a straight line from the
## open sea to the turning point, turns there and is pulled sideways (or along) to the wall.
## Directions as angles: 0 = +z (the open sea), 90° = +x. Ships look along their angle.

## The deck cell the gangplank rests on, and the direction from it to the water.
var foot := Vector2i.ZERO
var out := Vector2i.ZERO
## The middle of the ship when moored (m) and where it looks (degrees).
var place := Vector2.ZERO
var yaw := 0
## Where it turns, and the direction from there to the open sea (degrees).
var turn := Vector2.ZERO
var bearing := 0


static func direction(degrees: float) -> Vector2:
	return Vector2(sin(deg_to_rad(degrees)), cos(deg_to_rad(degrees)))


func to_dict() -> Dictionary:
	return {"foot": [foot.x, foot.y], "out": [out.x, out.y], "place": [roundi(place.x * 100), roundi(place.y * 100)],
		"yaw": yaw, "turn": [roundi(turn.x * 100), roundi(turn.y * 100)], "sea": bearing}


static func from_dict(d: Dictionary) -> Berth:
	var b := Berth.new()
	b.foot = Vector2i(int(d["foot"][0]), int(d["foot"][1]))
	b.out = Vector2i(int(d["out"][0]), int(d["out"][1]))
	b.place = Vector2(int(d["place"][0]), int(d["place"][1])) / 100.0
	b.yaw = int(d["yaw"])
	b.turn = Vector2(int(d["turn"][0]), int(d["turn"][1])) / 100.0
	b.bearing = int(d["sea"])
	return b
