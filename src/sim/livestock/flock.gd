class_name Flock
extends RefCounted
## The hens of one coop and how things stand there (data only; what happens: Poultry).

## What the keeper is doing at the coop. CLOSE: inside, counting the birds in the evening.
enum Chore { NONE, FEED, COLLECT, TIDY, CLOSE }
## The first birds come in a crate: on a ship, or waiting in a cell, or in the keeper's arms.
enum Crate { NONE, AT_SEA, WAITING, CARRIED }


class Hen:
	extends RefCounted
	var id := 0
	## 0 white, 1 rust-brown, 2 speckled.
	var look := 0
	var rooster := false
	var hatched := 0


var hens: Array[Hen] = []
var next_id := 1
## Grown birds the player wants to keep.
var limit := 8
## Eggs in the nests, and the part of the next one.
var eggs := 0
var lay := 0
## Until when they have grain, and the last feeding (two a day).
var fed_until := 0
var fed_slot := -1
## A hen sits on so many eggs until brood_until (0 = none does); not before next_brood does another one.
var brood := 0
var brood_until := 0
var next_brood := 0
var tidied_day := -1
var closed_day := -1
var chore := Chore.NONE
var chore_from := 0
var chore_until := 0
var crate := Crate.NONE
var crate_cell := -1


func grown(h: Hen, tick: int) -> bool:
	return tick - h.hatched >= Poultry.GROW_TICKS


## Hens (x), roosters (y) and chicks (z).
func count(tick: int) -> Vector3i:
	var n := Vector3i.ZERO
	for h: Hen in hens:
		if not grown(h, tick):
			n.z += 1
		elif h.rooster:
			n.y += 1
		else:
			n.x += 1
	return n


func add(look: int, rooster: bool, hatched: int) -> Hen:
	var h := Hen.new()
	h.id = next_id
	next_id += 1
	h.look = look
	h.rooster = rooster
	h.hatched = hatched
	hens.append(h)
	return h


func to_dict() -> Dictionary:
	var list: Array = []
	for h: Hen in hens:
		list.append([h.id, h.look, h.rooster, h.hatched])
	return {"hens": list, "next": next_id, "limit": limit, "eggs": [eggs, lay], "fed": [fed_until, fed_slot],
		"brood": [brood, brood_until, next_brood], "days": [tidied_day, closed_day],
		"chore": [chore, chore_from, chore_until], "crate": [crate, crate_cell]}


static func from_dict(d: Dictionary) -> Flock:
	var f := Flock.new()
	for h: Array in d.get("hens", []):
		var hen := f.add(int(h[1]), bool(h[2]), int(h[3]))
		hen.id = int(h[0])
	f.next_id = int(d.get("next", f.next_id))
	f.limit = int(d.get("limit", f.limit))
	var a: Array = d.get("eggs", [0, 0])
	f.eggs = int(a[0])
	f.lay = int(a[1])
	a = d.get("fed", [0, -1])
	f.fed_until = int(a[0])
	f.fed_slot = int(a[1])
	a = d.get("brood", [0, 0, 0])
	f.brood = int(a[0])
	f.brood_until = int(a[1])
	f.next_brood = int(a[2])
	a = d.get("days", [-1, -1])
	f.tidied_day = int(a[0])
	f.closed_day = int(a[1])
	a = d.get("chore", [0, 0, 0])
	f.chore = int(a[0]) as Chore
	f.chore_from = int(a[1])
	f.chore_until = int(a[2])
	a = d.get("crate", [0, -1])
	f.crate = int(a[0]) as Crate
	f.crate_cell = int(a[1])
	return f
