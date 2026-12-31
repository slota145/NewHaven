class_name Boat
extends RefCounted
## One of the settlement's own ships (data only): fishing cutters, sent out by SeaFishing, merchant ships (SeaTrade) and mail ships (SeaMail). Moves along a planned track like Ship.

## SLIDE: down the slipway. REST: afloat, before its way is planned. SAIL: under way. MOORED: at a deck or at anchor.
## OUT: on a fishing trip, until it turns for home. VOYAGE: outward bound for the Old CoastSites. AWAY: out of sight.
## HELM: the governor steers it (GovernorHelm). TO_YARD: on its way to the slipway, HAUL: up on it (Gunnery).
enum Phase { SLIDE, REST, SAIL, MOORED, OUT, VOYAGE, AWAY, HELM, TO_YARD, HAUL }

var id := 0
## ShipDef.
var kind: StringName = &"cutter"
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
## A merchant ship: goods (or gold) on board, what it will bring back, when the last load came, when it is due, and
## whether the player has told it to leave.
var cargo: Dictionary[StringName, int] = {}
var earned := 0
var load_tick := 0
var back_tick := 0
var leaving := false
## Letters in its bag.
var mail := 0
## A sun of amber shines on its bow (SeaTrade).
var sun := false
## Its sails are of blue cloth with a golden edge.
var blue_sails := false
## Until when tar on its hull lasts (HullTarring; 0 = never had any), and barrels of it on board that wait to be used.
var tarred_until := 0
var tar := 0
## It has iron fittings (HullFitting), and pieces on board that wait to be nailed on.
var fitted := false
var fittings := 0
## A warship (Gunnery): its guns, barrels of powder in the magazine, and others that wait to be stowed; when each side
## last fired (first the one of its -x, then +x).
var guns := 0
var powder := 0
var kegs := 0
var fired: Array[int] = [-1, -1]
## Where the balls of those broadsides went (Cannonade.aim), or nothing.
var shots: Array = [[] as Array[float], [] as Array[float]]
## A barrel is open, with powder for one more side.
var open_keg := false
## What a battle on the open sea has left (BattleShip): holes of the -x and the +x side ([z, y, radius] in m), balls that went
## through the sails, and whether the top of its main mast is gone. New planks (HullMending), as long as one can tell them
## from the old ones, and planks on board that wait to be used.
var holes: Array = [[] as Array[Vector3], [] as Array[Vector3]]
var torn := 0
var mast_down := false
var patches: Array = [[] as Array[Vector3], [] as Array[Vector3]]
var patched_until := 0
var boards := 0
## How it is adorned (ShipDress), how the player wishes it to be, and loads of paint and carvings that wait on board (HullDressing).
var dress: Dictionary[StringName, StringName] = {}
var wish: Dictionary[StringName, StringName] = {}
var gear := 0
## It belongs to another of our settlements (Ferries).
var visitor := false
## Of the Raven Brotherhood (only in a SeaBattle, never saved).
var corsair := false


func pose(time: float) -> Vector3:
	return Ship.pose_on(track, time)


func start_tick() -> float:
	return track[0] / 100.0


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
	if phase == Phase.VOYAGE:
		return smoothstep(0.0, 12.0, time - set_tick)
	if phase != Phase.SAIL and phase != Phase.TO_YARD:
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
	var d := {"id": id, "name": name, "kind": kind, "phase": phase, "yard": yard, "track": Array(track), "set": set_tick, "furl": furl_tick,
		"place": [place.x, place.y, place.z], "out": [out.x, out.y], "has": has_place}
	if home or hold or not crew.is_empty():
		d["fishing"] = {"home": home, "crew": crew.duplicate(), "wait": wait_tick, "idle": idle_until, "hold": hold,
			"casts": Array(casts), "hauled": hauled, "side": side}
	if earned or mail or load_tick or back_tick or not cargo.is_empty():
		d["trade"] = {"cargo": cargo.duplicate(), "earned": earned, "load": load_tick, "back": back_tick, "leaving": leaving, "mail": mail}
	if visitor:
		d["visitor"] = true
	if sun:
		d["sun"] = true
	if blue_sails:
		d["blue"] = true
	if tarred_until or tar:
		d["tar"] = [tarred_until, tar]
	if fitted or fittings:
		d["fit"] = [fitted, fittings]
	if not dress.is_empty() or not wish.is_empty():
		d["dress"] = [_words(dress), _words(wish), gear]
	if guns:
		d["guns"] = [guns, powder, kegs, fired.duplicate(), shots.duplicate(true), open_keg]
	if torn or mast_down or boards or patched_until or not (holes[0] as Array).is_empty() or not (holes[1] as Array).is_empty():
		d["hurt"] = [_plain(holes[0]), _plain(holes[1]), torn, mast_down, boards, _plain(patches[0]), _plain(patches[1]), patched_until]
	return d


static func _words(of: Dictionary[StringName, StringName]) -> Dictionary:
	var out := {}
	for slot: StringName in of:
		out[String(slot)] = String(of[slot])
	return out


static func _plain(list: Array[Vector3]) -> Array[float]:
	var out: Array[float] = []
	for h: Vector3 in list:
		out.append_array([snappedf(h.x, 0.01), snappedf(h.y, 0.01), snappedf(h.z, 0.01)])
	return out


static func _spots(list: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i: int in range(0, list.size() - 2, 3):
		out.append(Vector3(float(list[i]), float(list[i + 1]), float(list[i + 2])))
	return out


static func from_dict(d: Dictionary) -> Boat:
	var b := Boat.new()
	b.id = int(d["id"])
	b.name = str(d["name"])
	b.kind = StringName(d.get("kind", "cutter"))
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
	var t: Dictionary = d.get("trade", {})
	for good: Variant in t.get("cargo", {}):
		b.cargo[StringName(good)] = int(t["cargo"][good])
	b.earned = int(t.get("earned", 0))
	b.load_tick = int(t.get("load", 0))
	b.back_tick = int(t.get("back", 0))
	b.leaving = bool(t.get("leaving", false))
	b.mail = int(t.get("mail", 0))
	b.visitor = bool(d.get("visitor", false))
	b.sun = bool(d.get("sun", false))
	b.blue_sails = bool(d.get("blue", false))
	var tarred: Array = d.get("tar", [0, 0])
	b.tarred_until = int(tarred[0])
	b.tar = int(tarred[1])
	var fit: Array = d.get("fit", [false, 0])
	b.fitted = bool(fit[0])
	b.fittings = int(fit[1])
	var looks: Array = d.get("dress", [])
	if not looks.is_empty():
		b.dress = ShipDress.clean(looks[0])
		b.wish = ShipDress.clean(looks[1])
		b.gear = int(looks[2])
	var war: Array = d.get("guns", [])
	if not war.is_empty():
		b.guns = int(war[0])
		b.powder = int(war[1])
		b.kegs = int(war[2])
		if war[3] is Array:  # build 161 had one number for both sides
			for i: int in 2:
				b.fired[i] = int(war[3][i])
				var shot: Array[float] = []
				for v: Variant in war[4][i]:
					shot.append(float(v))
				b.shots[i] = shot
			b.open_keg = bool(war[5])
	var hurt: Array = d.get("hurt", [])
	if not hurt.is_empty():
		b.holes = [_spots(hurt[0]), _spots(hurt[1])]
		b.torn = int(hurt[2])
		b.mast_down = bool(hurt[3])
		b.boards = int(hurt[4])
		b.patches = [_spots(hurt[5]), _spots(hurt[6])]
		b.patched_until = int(hurt[7])
	return b
