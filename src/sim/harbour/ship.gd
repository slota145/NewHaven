class_name Ship
extends RefCounted
## A ship on its visit (data only). Its movement is planned as a whole, like a walk: times and places; the view
## works out where it is in between.

enum Phase { ARRIVING, MOORED, LEAVING }

var name := ""
var phase := Phase.ARRIVING
var berth: Berth
## The planned movement: [tick × 100, x cm, z cm, angle in 1/100 degree (not wrapped), ...].
var track := PackedInt32Array()
## Tick when the sails are taken in (arriving) or set (leaving).
var sails_tick := 0
var moor_tick := 0
var leave_tick := 0
## Settlers still on board: families and children among them.
var families := 0
var children := 0
## Families among them that a letter has promised.
var invited := 0
## What the merchant offers: {give, n, get, m, left} = for n of `give` you get m of `get`, `left` more times.
var offers: Array[Dictionary] = []
## Goods being carried ashore: {good, n, at} (tick when they are in the stock).
var unloading: Array[Dictionary] = []


func add_key(time: float, at: Vector2, degrees: float) -> void:
	track.append_array([roundi(time * 100.0), roundi(at.x * 100.0), roundi(at.y * 100.0), roundi(degrees * 100.0)])


func end_tick() -> int:
	return ceili(track[track.size() - 4] / 100.0)


## Place (x, z in metres) and angle (radians) at the time.
func pose(time: float) -> Vector3:
	return pose_on(track, time)


static func pose_on(track: PackedInt32Array, time: float) -> Vector3:
	var t := time * 100.0
	@warning_ignore("integer_division")
	var last := track.size() / 4 - 1
	var lo := 0
	var hi := last
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if track[mid * 4] <= t:
			lo = mid
		else:
			hi = mid
	var a := lo * 4
	var b := hi * 4
	var k := clampf((t - track[a]) / maxf(track[b] - track[a], 1.0), 0.0, 1.0)
	return Vector3(lerpf(track[a + 1], track[b + 1], k) / 100.0, lerpf(track[a + 2], track[b + 2], k) / 100.0,
		deg_to_rad(lerpf(track[a + 3], track[b + 3], k) / 100.0))


## 0 = the sails are furled, 1 = set.
func sails(time: float) -> float:
	if phase == Phase.MOORED:
		return 0.0
	var k := smoothstep(0.0, 14.0, time - sails_tick)
	return 1.0 - k if phase == Phase.ARRIVING else k


func to_dict() -> Dictionary:
	return {"name": name, "phase": phase, "berth": berth.to_dict(), "track": Array(track), "sails": sails_tick,
		"moor": moor_tick, "leave": leave_tick, "families": families, "children": children, "invited": invited,
		"offers": offers.duplicate(true), "unloading": unloading.duplicate(true)}


static func from_dict(d: Dictionary) -> Ship:
	var s := Ship.new()
	s.name = str(d["name"])
	s.phase = int(d["phase"]) as Phase
	s.berth = Berth.from_dict(d["berth"])
	for v: Variant in d["track"]:
		s.track.append(int(v))
	s.sails_tick = int(d["sails"])
	s.moor_tick = int(d["moor"])
	s.leave_tick = int(d["leave"])
	s.families = int(d["families"])
	s.children = int(d["children"])
	s.invited = int(d.get("invited", 0))
	for o: Dictionary in d["offers"]:
		s.offers.append({"give": StringName(o["give"]), "n": int(o["n"]), "get": StringName(o["get"]), "m": int(o["m"]), "left": int(o["left"])})
	for o: Dictionary in d["unloading"]:
		s.unloading.append({"good": StringName(o["good"]), "n": int(o["n"]), "at": int(o["at"])})
	return s
