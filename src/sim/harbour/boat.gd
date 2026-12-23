class_name Boat
extends RefCounted
## One of the settlement's own ships (data only; for now fishing cutters, sent out by SeaFishing). Moves along a planned track like Ship.

## SLIDE: down the slipway. REST: afloat, before its way is planned. SAIL: under way. MOORED: at a deck or at anchor.
## OUT: on a fishing trip, until it turns for home.
enum Phase { SLIDE, REST, SAIL, MOORED, OUT }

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
## The net house whose crew sails it (0 = none), who is on board, since when the first of them waits, and until when
## there is no use in trying again.
var home := 0
var crew: Array[int] = []
var wait_tick := 0
var idle_until := 0
## Fish on board.
var hold := 0
## The nets of this trip, four ticks for each: the boat begins its circle, it is closed, the net is up, the fish are in
## the hold. How many are in already, and on which side of the boat (1: its +x) the circle lies.
var casts := PackedInt32Array()
var hauled := 0
var side := 1


func pose(time: float) -> Vector3:
	return Ship.pose_on(track, time)


func end_tick() -> int:
	return ceili(track[track.size() - 4] / 100.0)


func add_key(time: float, at: Vector2, degrees: float) -> void:
	track.append_array([roundi(time * 100.0), roundi(at.x * 100.0), roundi(at.y * 100.0), roundi(degrees * 100.0)])


## 0 = the sails are furled, 1 = set.
func sails(time: float) -> float:
	if phase == Phase.OUT:
		var k := smoothstep(0.0, 12.0, time - set_tick)
		for i: int in casts_planned():
			# taken in when the circle is closed, set again for the next one (after the last: for the way home)
			k *= 1.0 - smoothstep(-10.0, 0.0, time - casts[i * 4 + 1]) * (1.0 - smoothstep(-6.0, 3.0, time - casts[i * 4 + 3]) * (0.0 if i == casts_planned() - 1 else 1.0))
		return k
	if phase != Phase.SAIL:
		return 0.0
	return smoothstep(0.0, 12.0, time - set_tick) * (1.0 - smoothstep(0.0, 12.0, time - furl_tick))


func casts_planned() -> int:
	@warning_ignore("integer_division")
	return casts.size() / 4


## The net that is in the water or on its way into the hold (-1 = none).
func net_at(time: float) -> int:
	if phase == Phase.OUT:
		for i: int in casts_planned():
			if time >= casts[i * 4] and time < casts[i * 4 + 3]:
				return i
	return -1


func to_dict() -> Dictionary:
	var d := {"id": id, "name": name, "phase": phase, "yard": yard, "track": Array(track), "set": set_tick, "furl": furl_tick,
		"place": [place.x, place.y, place.z], "out": [out.x, out.y], "has": has_place}
	if home or hold or not crew.is_empty():
		d["fishing"] = {"home": home, "crew": crew.duplicate(), "wait": wait_tick, "idle": idle_until, "hold": hold,
			"casts": Array(casts), "hauled": hauled, "side": side}
	return d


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
	var f: Dictionary = d.get("fishing", {})
	b.home = int(f.get("home", 0))
	for id: Variant in f.get("crew", []):
		b.crew.append(int(id))
	b.wait_tick = int(f.get("wait", 0))
	b.idle_until = int(f.get("idle", 0))
	b.hold = int(f.get("hold", 0))
	for v: Variant in f.get("casts", []):
		b.casts.append(int(v))
	b.hauled = int(f.get("hauled", 0))
	b.side = int(f.get("side", 1))
	return b
