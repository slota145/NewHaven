class_name BlackPowder
extends RefCounted
## Black powder: made at the powder mill from charcoal and saltpetre, which grows in beds of dung the herders bring there.
## The mill stands far from homes and fires. A quarry that has a barrel blasts once a day: one of them lays it at the rock,
## all of them hide behind the shield, and there is a lot of stone at once. Now and then somebody comes out of the smoke
## all black; nothing worse ever happens, and at home there is soap. The feast has its fireworks from here too (HarvestFeast).

const GOOD := &"powder"
const DUNG := &"dung"
const MILL := &"powder_mill"
## Free metres between the mill and homes or anything with a fire in it.
const SAFE := 18
## A barrel always stays in the stores for the fireworks of the feast.
const KEPT := 1
## Loads of dung that wait in the beds.
const DUNG_KEPT := 4
## A blast can begin from ... to ... (minute of the day), when so little of the work on the next blocks is done.
const FIRST := 10 * 60
const LAST := 16 * 60
const FRESH := 0.2
## Ticks since its beginning: the barrel is laid, everybody is behind the shield, it goes off, back to work.
const LAID := 9
const HIDDEN := 20
const BANG := 34
const OVER := 58
const STONE := 8
## Soot stays on somebody for so long, or until they get home; one in so many batches of the mill goes "puff".
const SOOTY := 6 * 60
const PUFF_EVERY := 4

## Quarry -> the tick its last blast began, and who lights the fuse.
var blasts: Dictionary[int, int] = {}
var lighters: Dictionary[int, int] = {}
## Citizen -> until when they are black with soot.
var sooty: Dictionary[int, int] = {}
## Powder mill -> the tick of its last puff.
var puffs: Dictionary[int, int] = {}
## How many blasts there have been.
var count := 0
var _told: Dictionary[StringName, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func step() -> void:
	for id: int in blasts:
		if _sim.tick - blasts[id] == BANG:
			_bang(id)
	if _sim.tick % 10 == 7:
		for id: int in sooty.keys():
			var c: Citizen = _sim.population.citizens.get(id)
			if c == null or _sim.tick >= sooty[id] or c.act == Citizen.Act.HOME and c.walk == null:
				sooty.erase(id)
		for id: int in blasts.keys():
			if not _sim.buildings.buildings.has(id):
				blasts.erase(id)
				lighters.erase(id)
		for id: int in puffs.keys():
			if not _sim.buildings.buildings.has(id):
				puffs.erase(id)


# --- where the mill may stand ---------------------------------------------------------------------------------

## A home, or something with a fire in it.
static func afraid(def: BuildingDef) -> bool:
	return def.id != MILL and not def.slip and (def.chimney or not def.dwellings.is_empty())


## The mill would stand too near to somebody's home, or a home too near to the mill.
func too_near(def: BuildingDef, rect: Rect2i) -> bool:
	if def.id != MILL and not afraid(def):
		return false
	var around := rect.grow(SAFE)
	for b: Building in _sim.buildings.buildings.values():
		var other: BuildingDef = _sim.building_defs.get(b.def_id)
		if other and (afraid(other) if def.id == MILL else other.id == MILL) and around.intersects(b.rect()):
			return true
	return false


# --- the mill -------------------------------------------------------------------------------------------------

## The nearest mill within reach that needs dung for its beds.
func mill_near(from: Vector2i, reach: float) -> Building:
	var best: Building = null
	for b: Building in _sim.buildings.buildings.values():
		if b.def_id == MILL and b.done and not b.paused and b.wanted_workers > 0 and b.input.get(DUNG, 0) < DUNG_KEPT:
			var way := Vector2(b.door()).distance_to(from)
			if way < reach:
				reach = way
				best = b
	return best


func mill_at(cell: int) -> Building:
	for b: Building in _sim.buildings.buildings.values():
		if b.def_id == MILL and b.done and _sim.routine.door_cell(b) == cell:
			return b
	return null


func bring_dung(mill: Building) -> void:
	mill.input[DUNG] = mill.input.get(DUNG, 0) + 1
	_once(&"first_beds")


## A batch is ready there.
func made(b: Building) -> void:
	b.harvests += 1
	_once(&"first_powder")
	if b.harvests % PUFF_EVERY != 2:
		return
	var there := _present(b)
	if there.is_empty():
		return
	puffs[b.id] = _sim.tick
	_blacken(there[-1])
	_once(&"first_puff", [there[-1].given_name])


# --- blasting ------------------------------------------------------------------------------------------------

## Ticks since the blast there began (-1 = none now).
func since(b: Building) -> int:
	var t: int = _sim.tick - blasts.get(b.id, -OVER)
	return t if t < OVER else -1


## Whether the quarry is busy with a blast in this tick (it begins one when the time has come).
func blasting(b: Building, share: float) -> bool:
	if since(b) >= 0:
		return true
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	# not all quarries at the same time
	if b.input.get(GOOD, 0) <= 0 or share > FRESH or minute < FIRST + b.id % 5 * 20 or minute >= LAST:
		return false
	if blasts.has(b.id) and _sim.calendar.day(blasts[b.id]) == _sim.calendar.day(_sim.tick) or b.output.get(&"stone", 0) + STONE > ProductionSystem.MIN_BUFFER:
		return false
	var there := _present(b)
	if there.is_empty():
		return false
	b.input[GOOD] -= 1
	blasts[b.id] = _sim.tick
	lighters[b.id] = there[0].id
	for c: Citizen in there:
		c.until_tick = maxi(c.until_tick, _sim.tick + OVER)
	return true


## Everybody of the building who is at work in it now.
func _present(b: Building) -> Array[Citizen]:
	var out: Array[Citizen] = []
	for c: Citizen in _sim.workforce.workers_of(b.id):
		if c.act == Citizen.Act.WORK and c.walk == null and c.building_id == b.id:
			out.append(c)
	return out


func _bang(id: int) -> void:
	var b: Building = _sim.buildings.buildings.get(id)
	if b == null:
		return
	count += 1
	b.output[&"stone"] = b.output.get(&"stone", 0) + _sim.gifts.add(b, STONE)
	var who: Citizen = _sim.population.citizens.get(lighters.get(id, 0))
	if who:
		_blacken(who)
		_once(&"first_blast", [who.given_name])


func _blacken(c: Citizen) -> void:
	sooty[c.id] = _sim.tick + SOOTY


func is_sooty(c: Citizen) -> bool:
	return sooty.has(c.id)


func _once(kind: StringName, args: Array[String] = []) -> void:
	if not _told.has(kind):
		_told[kind] = true
		_sim.chronicle.add(kind, args)


# --- save ----------------------------------------------------------------------------------------------------

static func _pairs(of: Dictionary[int, int]) -> Array:
	var out: Array = []
	for id: int in of:
		out.append_array([id, of[id]])
	return out


static func _fill(of: Dictionary[int, int], from: Array) -> void:
	of.clear()
	for i: int in range(0, from.size() - 1, 2):
		of[int(from[i])] = int(from[i + 1])


func to_dict() -> Dictionary:
	return {"blasts": _pairs(blasts), "lighters": _pairs(lighters), "sooty": _pairs(sooty), "puffs": _pairs(puffs), "count": count, "told": _told.keys()}


func from_dict(d: Dictionary) -> void:
	_fill(blasts, d.get("blasts", []))
	_fill(lighters, d.get("lighters", []))
	_fill(sooty, d.get("sooty", []))
	_fill(puffs, d.get("puffs", []))
	count = int(d.get("count", 0))
	_told.clear()
	for kind: Variant in d.get("told", []):
		_told[StringName(kind)] = true
