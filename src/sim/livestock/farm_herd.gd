class_name FarmHerd
extends RefCounted
## The sheep, cows or horses of one pasture, or the pigs of a pen, and how things stand there (data only; what happens:
## Shepherding, PigKeeping, CowKeeping).

## What the shepherd is doing on the pasture. RAKE: dung for the fields; CLOSE: counting the sheep in the evening.
## With pigs: emptying the pail into their trough, water for the mud, scratching a back. With cows: milking one,
## and tugging at one that does not want to go. With horses: brushing one, looking at a hoof, and letting a young one
## go around on a long rope.
enum Chore { NONE, WATER, HAY, MOW, SHEAR, WATCH, RAKE, CLOSE, FEED, WET, SCRATCH, MILK, TUG, BRUSH, HOOF, LUNGE }
## The first sheep: ordered with the next ship, walking down the gangway, waiting in a cell, behind the shepherd, here.
enum Coming { NONE, AT_SEA, LANDING, WAITING, LED, HOME }


class Sheep:
	extends RefCounted
	var id := 0
	var ram := false
	var born := 0
	## Ticks since it was shorn (or born); a cow: since she was milked.
	var wool := 0
	## It was hungry since then: there is less wool.
	var thin := false
	var mother := 0
	var last_lamb := 0


var sheep: Array[Sheep] = []
var next_id := 1
## Grown sheep the player wants to keep (0 = as many as there is room for).
var limit := 0
## Mouths beyond that number that want hay too (HorseKeeping).
var guests := 0
## Portions of hay on the stack: one is for one sheep and day.
var hay := 0
## Ticks until a young one is grown.
var grow := Shepherding.GROW_TICKS
var fed_until := 0
var fed_slot := -1
var next_lamb := 0
## Pigs: the full pail (PigKeeping.FULL + vegetables, 0 = none), what was in the last one, until when the mud is wet.
var pail := 0
var well_fed := false
var wet_until := 0
## What the shepherd can rake up (Shepherding.DUNG_LOAD = one basket).
var dung := 0
var watered_day := -1
var closed_day := -1
var watch_slot := -1
var chore := Chore.NONE
var chore_from := 0
var chore_until := 0
## The sheep that is being shorn (id).
var target := 0
## The one shorn last, and when: it shakes itself.
var shorn := 0
var shorn_tick := -1000
var coming := Coming.NONE
## When the first sheep steps on the gangway, and where they wait.
var land_tick := 0
var cell := -1


func grown(s: Sheep, tick: int) -> bool:
	return tick - s.born >= grow


## Ewes (x), rams (y) and lambs (z).
func count(tick: int) -> Vector3i:
	var n := Vector3i.ZERO
	for s: Sheep in sheep:
		if not grown(s, tick):
			n.z += 1
		elif s.ram:
			n.y += 1
		else:
			n.x += 1
	return n


func find(id: int) -> Sheep:
	for s: Sheep in sheep:
		if s.id == id:
			return s
	return null


func add(ram: bool, born: int, wool := 0, mother := 0) -> Sheep:
	var s := Sheep.new()
	s.id = next_id
	next_id += 1
	s.ram = ram
	s.born = born
	s.wool = wool
	s.mother = mother
	s.last_lamb = born
	sheep.append(s)
	return s


func to_dict() -> Dictionary:
	var list: Array = []
	for s: Sheep in sheep:
		list.append([s.id, s.ram, s.born, s.wool, s.thin, s.mother, s.last_lamb])
	return {"sheep": list, "next": next_id, "limit": limit, "hay": [hay, fed_until, fed_slot], "lamb": next_lamb, "dung": dung,
		"days": [watered_day, closed_day, watch_slot], "chore": [chore, chore_from, chore_until, target], "shorn": [shorn, shorn_tick], "guests": guests,
		"coming": [coming, land_tick, cell], "pigs": [grow, pail, int(well_fed), wet_until]}


static func from_dict(d: Dictionary) -> FarmHerd:
	var h := FarmHerd.new()
	for a: Array in d.get("sheep", []):
		var s := h.add(bool(a[1]), int(a[2]), int(a[3]), int(a[5]))
		s.id = int(a[0])
		s.thin = bool(a[4])
		s.last_lamb = int(a[6])
	h.next_id = int(d.get("next", h.next_id))
	h.limit = int(d.get("limit", 0))
	h.guests = int(d.get("guests", 0))
	h.next_lamb = int(d.get("lamb", 0))
	h.dung = int(d.get("dung", 0))
	var a: Array = d.get("hay", [0, 0, -1])
	h.hay = int(a[0])
	h.fed_until = int(a[1])
	h.fed_slot = int(a[2])
	a = d.get("days", [-1, -1, -1])
	h.watered_day = int(a[0])
	h.closed_day = int(a[1])
	h.watch_slot = int(a[2])
	a = d.get("chore", [0, 0, 0, 0])
	h.chore = int(a[0]) as Chore
	h.chore_from = int(a[1])
	h.chore_until = int(a[2])
	h.target = int(a[3])
	a = d.get("shorn", [0, -1000])
	h.shorn = int(a[0])
	h.shorn_tick = int(a[1])
	a = d.get("coming", [0, 0, -1])
	h.coming = int(a[0]) as Coming
	h.land_tick = int(a[1])
	h.cell = int(a[2])
	a = d.get("pigs", [Shepherding.GROW_TICKS, 0, 0, 0])
	h.grow = int(a[0])
	h.pail = int(a[1])
	h.well_fed = bool(int(a[2]))
	h.wet_until = int(a[3])
	return h
