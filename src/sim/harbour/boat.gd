class_name Boat
extends RefCounted
## One of the settlement's own ships (data only; for now fishing cutters). Moves along a planned track like Ship.

## SLIDE: down the slipway. REST: afloat, before its way is planned. SAIL: under way. MOORED: at a deck or at anchor.
enum Phase { SLIDE, REST, SAIL, MOORED }

var id := 0
var name := ""
var phase := Phase.SLIDE
## The shipyard it was built in.
var yard := 0
## As in Ship; its last place is where the ship is once it has stopped.
var track := PackedInt32Array()
## When the sails are set and taken in.
var set_tick := 0
var furl_tick := 0
## Where it lies: [x cm, z cm, direction in degrees], and the direction from its deck to the water
## (zero = at anchor, away from any deck).
var place := Vector3i.ZERO
var out := Vector2i.ZERO
var has_place := false


func pose(time: float) -> Vector3:
	return Ship.pose_on(track, time)


func end_tick() -> int:
	return ceili(track[track.size() - 4] / 100.0)


func add_key(time: float, at: Vector2, degrees: float) -> void:
	track.append_array([roundi(time * 100.0), roundi(at.x * 100.0), roundi(at.y * 100.0), roundi(degrees * 100.0)])


## 0 = the sails are furled, 1 = set.
func sails(time: float) -> float:
	if phase != Phase.SAIL:
		return 0.0
	return smoothstep(0.0, 12.0, time - set_tick) * (1.0 - smoothstep(0.0, 12.0, time - furl_tick))


func to_dict() -> Dictionary:
	return {"id": id, "name": name, "phase": phase, "yard": yard, "track": Array(track), "set": set_tick, "furl": furl_tick,
		"place": [place.x, place.y, place.z], "out": [out.x, out.y], "has": has_place}


static func from_dict(d: Dictionary) -> Boat:
	var b := Boat.new()
	b.id = int(d["id"])
	b.name = str(d["name"])
	b.phase = int(d["phase"]) as Phase
	b.yard = int(d["yard"])
	for v: Variant in d["track"]:
		b.track.append(int(v))
	b.set_tick = int(d["set"])
	b.furl_tick = int(d["furl"])
	b.place = Vector3i(int(d["place"][0]), int(d["place"][1]), int(d["place"][2]))
	b.out = Vector2i(int(d["out"][0]), int(d["out"][1]))
	b.has_place = bool(d["has"])
	return b
