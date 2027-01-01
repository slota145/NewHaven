class_name Commissions
extends RefCounted
## The king's board: always three things to do on the open sea, an easy one, a middling one and a hard one. None has a date and
## nothing happens to anybody who leaves them there. Once one is done, well or not, another of its kind is pinned up. Whoever
## turns round halfway finds it still hanging. The board stands on the quay as soon as there is a warship, with the flags
## that were taken above it.

const LEVELS := 3
const LOOK_EVERY := 10
## The Brotherhood has good ears: of every ship that sails with the governor's, so many more of theirs come along, by level,
## and for each of those the king gives more gold.
const COME_ALONG: Array[float] = [0.6, 0.8, 1.0]
const MORE_GOLD: Array[int] = [5, 8, 10]

## What hangs there now, by level.
var list: Array[StringName] = []
## Battles won, by level.
var wins: Array[int] = [0, 0, 0]
var _drawn := 0
var _stands := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	_fill()


func def(id: StringName) -> CommissionDef:
	return _sim.commission_defs.get(id)


## Every place has one.
func _fill() -> void:
	list.resize(LEVELS)
	for i: int in LEVELS:
		if def(list[i]) == null or def(list[i]).level != i + 1:
			list[i] = _next(i + 1, &"")


## Another one of that level (the same one only if there is no other).
func _next(level: int, last: StringName) -> StringName:
	var fits: Array[StringName] = []
	for id: StringName in _sim.commission_defs:
		if def(id).level == level and id != last:
			fits.append(id)
	if fits.is_empty():
		return last
	fits.sort()
	_drawn += 1
	return fits[absi(hash(Vector3i(_sim.world_seed, _drawn, level))) % fits.size()]


## The ships one meets there with so many others beside the governor's, and the gold for it.
static func ships_of(one: CommissionDef, mates: int) -> Array[String]:
	var out: Array[String] = one.ships.duplicate()
	var more := roundi(mates * COME_ALONG[one.level - 1])
	for name: String in SeaBattle.NAMES:
		if out.size() >= one.ships.size() + more:
			break
		if name not in out:
			out.append(name)
	return out


## What is found in the cabin of a raven that was boarded.
const CABIN := 6

static func gold_of(one: CommissionDef, mates: int) -> int:
	return one.gold + MORE_GOLD[one.level - 1] * (ships_of(one, mates).size() - one.ships.size())


## It was tried to the end: the gold is in the hold of the ship, and something else hangs in its place.
func finish(id: StringName, won: bool) -> void:
	var one := def(id)
	if one == null:
		return
	if won:
		wins[one.level - 1] += 1
	var i := list.find(id)
	if i >= 0:
		list[i] = _next(one.level, id)
	_sim.events.fleet_changed.emit()


# --- the board on the quay ----------------------------------------------------------------------------------

## There is something to look at: a warship of ours, or trophies.
func open() -> bool:
	return not _sim.commission_defs.is_empty() and (wins.max() > 0 or _sim.gunnery.lost > 0
		or _sim.fleet.boats.values().any(func(b: Boat) -> bool: return Gunnery.armed(b) and not b.visitor))


func step() -> void:
	if _sim.tick % LOOK_EVERY == 3 and open() != _stands:
		_stands = not _stands
		_sim.harbour.on_fleet_changed()


## The middle of the three cells it stands on (-1 = it does not, or there is no room).
func board_cell() -> int:
	return _sim.letters.free_place([6, -6, 7, -7, 8, -8]) if _stands else -1


func cells() -> Array[int]:
	var middle := board_cell()
	var b := _sim.harbour.berth()
	if middle < 0 or b == null:
		return []
	var along := absi(b.out.y) + absi(b.out.x) * _sim.region.size
	return [middle, middle - along, middle + along]


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"list": list.duplicate(), "wins": wins.duplicate(), "drawn": _drawn, "stands": _stands}


func from_dict(d: Dictionary) -> void:
	list.clear()
	for id: Variant in d.get("list", []):
		list.append(StringName(id))
	var won: Array = d.get("wins", [0, 0, 0])
	for i: int in LEVELS:
		wins[i] = int(won[i])
	_drawn = int(d.get("drawn", 0))
	_stands = bool(d.get("stands", false))
	_fill()
