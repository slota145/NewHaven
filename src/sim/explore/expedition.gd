class_name Expedition
extends RefCounted
## People or a ship on the way to see what is behind the mist (Explorers).

## WAIT: till the morning, or till two people have their hands free. GATHER: on the way to the store. PACK: food and blankets into
## the bags. LEAVE: on foot to the edge of the region. A ship: LOAD at its pier, LEAVE for the horizon.
## OUT and BACK: far away. HOME: in the region again, on the way to the store or to the pier.
## With families for a new settlement: BOARD: they go on board. LAND: at the place, everything is carried ashore (Realm).
enum Stage { WAIT, GATHER, PACK, LOAD, LEAVE, OUT, BACK, HOME, BOARD, LAND }

var id := 0
## The ship (0 = two people on foot).
var boat_id := 0
var people: Array[int] = []
var stage := Stage.WAIT
var target := Vector2.ZERO
## Meals to take along.
var food := 0
## The way beyond the region (m), and how much of it is behind them.
var way := PackedVector2Array()
var along := 0.0
## The cell where they leave the region.
var gate := -1
var until := 0
## What they bring home.
var finds: Dictionary[StringName, int] = {}
## Names of the sights they saw first.
var seen := 0
## Families that are to stay there (households), what they take along besides food, and the site on the coast.
var families: Array[int] = []
var cargo: Dictionary[StringName, int] = {}
var site := GameSetup.NOWHERE
## The player wants them back.
var called := false


func on_foot() -> bool:
	return boat_id == 0


## Out of the region.
func far() -> bool:
	return stage == Stage.OUT or stage == Stage.BACK or stage == Stage.LAND


func settles() -> bool:
	return not families.is_empty()


func length() -> float:
	var sum := 0.0
	for i: int in range(1, way.size()):
		sum += way[i].distance_to(way[i - 1])
	return sum


## Where they are, and which way they look (towards the end of the way).
func place(metres := along) -> PackedVector2Array:
	var left := metres
	for i: int in range(1, way.size()):
		var step := way[i].distance_to(way[i - 1])
		if left <= step and step > 0.0:
			return PackedVector2Array([way[i - 1].lerp(way[i], left / step), (way[i] - way[i - 1]) / step])
		left -= step
	return PackedVector2Array([way[-1] if not way.is_empty() else target, Vector2.RIGHT])


func to_dict() -> Dictionary:
	var points: Array = []
	for p: Vector2 in way:
		points.append_array([roundi(p.x), roundi(p.y)])
	return {"id": id, "boat": boat_id, "people": people.duplicate(), "stage": stage, "to": [roundi(target.x), roundi(target.y)], "food": food,
		"way": points, "along": snappedf(along, 0.01), "gate": gate, "until": until, "finds": finds.duplicate(), "seen": seen, "called": called}.merged({"families": families.duplicate(), "cargo": cargo.duplicate(), "site": site} if settles() else {})


static func from_dict(d: Dictionary) -> Expedition:
	var e := Expedition.new()
	e.id = int(d["id"])
	e.boat_id = int(d["boat"])
	for one: Variant in d["people"]:
		e.people.append(int(one))
	e.stage = int(d["stage"]) as Stage
	e.target = Vector2(float(d["to"][0]), float(d["to"][1]))
	e.food = int(d["food"])
	var points: Array = d["way"]
	for i: int in range(0, points.size() - 1, 2):
		e.way.append(Vector2(float(points[i]), float(points[i + 1])))
	e.along = float(d["along"])
	e.gate = int(d["gate"])
	e.until = int(d["until"])
	for good: Variant in d["finds"]:
		e.finds[StringName(good)] = int(d["finds"][good])
	e.seen = int(d["seen"])
	e.called = bool(d["called"])
	for one: Variant in d.get("families", []):
		e.families.append(int(one))
	for good: Variant in d.get("cargo", {}):
		e.cargo[StringName(good)] = int(d["cargo"][good])
	e.site = int(d.get("site", GameSetup.NOWHERE))
	return e
