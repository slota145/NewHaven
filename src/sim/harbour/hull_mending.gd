class_name HullMending
extends HullTarring
## A ship that comes home from the open sea with holes in its planks is mended at its pier (assets/concepts/military/sea_damage_v01.jpg):
## two of its sailors fetch planks, are let down the side on a stage and close one hole after another; the top of the mast comes last.
## Nobody waits for that: a ship may sail with holes, and what was done so far stays done. Without planks in the stores
## the crew uses the ones the carpenter hid in the hold, so no ship keeps its holes for want of anything.

const PLANKS := &"planks"
## Holes one plank is enough for, planks for a mast, and the most that is ever fetched (each sailor goes twice).
const PER_PLANK := 4.0
const FOR_MAST := 1
const MOST_PLANKS := 4
## Ticks for a hole, for the sails and for a mast.
const EACH := 9
const SEW := 12
const RAISE := 36
## Light new planks can be told from the old ones for so long.
const NEW_FOR := 12 * GameCalendar.MINUTES_PER_DAY

## No planks in the stores: they do with what is on board.
var makes_do := false
## Holes there were when they began.
var _of := 0


func _init(sim: Simulation) -> void:
	super(sim)
	good = PLANKS
	until = 17 * 60
	late = 18 * 60


static func holes(boat: Boat) -> int:
	return (boat.holes[0] as Array).size() + (boat.holes[1] as Array).size()


## Hurt in any way.
static func hurt(boat: Boat) -> bool:
	return holes(boat) > 0 or boat.torn > 0 or boat.mast_down


func needs(boat: Boat) -> int:
	return 0 if makes_do else mini(ceili(holes(boat) / PER_PLANK) + (FOR_MAST if boat.mast_down else 0), MOST_PLANKS)


func on_board(boat: Boat) -> int:
	return 0 if makes_do else boat.boards


func _store(boat: Boat, n: int) -> void:
	boat.boards = maxi(boat.boards + n, 0)


func wants(boat: Boat) -> bool:
	if not hurt(boat) or _sim.fleet.def_of(boat.kind).foreign or boat.visitor or boat.leaving or _sim.gunnery.awaited(boat.id):
		return false
	makes_do = false
	makes_do = boat.boards + _sim.stockpile.amount(good) < needs(boat)
	return true


func paint_ticks(boat: Boat) -> int:
	return maxi(_of, holes(boat)) * EACH + (SEW if boat.torn or _sewn else 0) + (RAISE if boat.mast_down else 0)


## The sails were ragged when they began.
var _sewn := false


## Which hole is worked on at that time (counted from the first), how far that is (0..1), or -1 = none any more.
func at_hole(boat: Boat, time: float) -> Vector2:
	if boat.id != ship or since == 0:
		return Vector2(-1, 0)
	var k := (time - since) / EACH
	return Vector2(floorf(k), fposmod(k, 1.0)) if k < _of else Vector2(-1, 0)


## How far the top of the mast is up again (0..1).
func raised(boat: Boat, time: float) -> float:
	if boat.id != ship or since == 0 or not boat.mast_down:
		return 0.0
	return clampf((time - since - paint_ticks(boat) + RAISE) / RAISE, 0.0, 1.0)


## The hole that is mended next: first all of one side.
static func next_hole(boat: Boat) -> Array:
	for k: int in 2:
		var list: Array = boat.holes[k]
		if not list.is_empty():
			return [1 if k else -1, list[0]]
	return []


func step() -> void:
	super()
	if ship == 0 or since == 0:
		return
	var boat: Boat = _sim.fleet.boats.get(ship)
	if _of == 0 and holes(boat):
		_of = holes(boat)
		_sewn = boat.torn > 0
	var closed := mini(floori((_sim.tick - since) / float(EACH)), _of)
	while _of - holes(boat) < closed:
		_close(boat)
	if boat.torn and _sim.tick >= since + _of * EACH + SEW:
		boat.torn = 0


func _close(boat: Boat) -> void:
	var next := next_hole(boat)
	if next.is_empty():
		return
	var k := 1 if int(next[0]) > 0 else 0
	(boat.patches[k] as Array).append(next[1])
	(boat.holes[k] as Array).remove_at(0)
	boat.patched_until = _sim.tick + NEW_FOR


func _done(boat: Boat) -> void:
	while holes(boat):
		_close(boat)
	boat.torn = 0
	boat.mast_down = false
	_sim.chronicle.add(&"ship_mended", [boat.name])
	_end()
	_sim.events.fleet_changed.emit()


func _end() -> void:
	super()
	_of = 0
	_sewn = false
	makes_do = false


## Nobody waits for the hammers: who hangs at the side climbs up, and planks that were not used go back.
func recall(id: int) -> bool:
	if id and id == ship and since:
		_end()
		return false
	return super(id)


func to_dict() -> Dictionary:
	var d := super()
	d["of"] = [_of, _sewn, makes_do]
	return d


func from_dict(d: Dictionary) -> void:
	super(d)
	var of: Array = d.get("of", [0, false, false])
	_of = int(of[0])
	_sewn = bool(of[1])
	makes_do = bool(of[2])
