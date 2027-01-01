class_name Battery
extends RefCounted
## Batteries on the edge of a quay (BuildingDef.battery). Guns are cast at the iron works, or bought from the king's ship
## where there is no ore, and brought one by one: what lies in the building's input is what stands on its floor. When a big
## ship comes in by day, the crew salutes it with powder alone, one gun after another. Guests from far away like that: they
## give a tenth more for everything, and now and then they answer. Nothing is worse without a battery, or without powder.

const GUN := &"cannon"
const POWDER := &"powder"
const GUNS := 3
const RESERVE := 2
## People push a gun on its own wheels: how much slower than walking, and a cart with one.
const PUSHED := 0.55
const CARTED := 0.75
## A salute begins so many ticks before the ship is at its place, and not much later.
const FROM := 96
const UNTIL := 70
## Ticks since its beginning: they are at the guns, these are pulled back, everybody is before the muzzle, has rammed the
## powder in, is behind the gun again, it looks out, hands are on the ears, the first bang, from one to the next, the rest.
const THERE := 8
const PULLED := 13
const BEFORE := 19
const RAMMED := 30
const BEHIND := 37
const OUT := 42
const READY := 46
const FIRE := 48
const EACH := 7
const REST := 16
## The ship answers so long after our last gun, with two of its own.
const ANSWER := 9
const ANSWER_EACH := 5
const ANSWERS := 2
## Only in daylight.
const EARLY := 6 * 60
const LATE := 20 * 60
## Our own ships are saluted only when there is more powder than this.
const FOR_GUESTS := 2
const THANKS := 0.1
## Water before it that stays free (m), and what a pier there is worth less to a ship.
const FIELD := 7
const IN_THE_WAY := 60.0


class Salute:
	extends RefCounted
	var tick := 0
	var guns := 1
	## The boat it is for, 0 = the king's ship, -1 = nobody (the player only wanted to hear it).
	var ship := -1
	var answered := false


## Battery -> its last salute.
var salutes: Dictionary[int, Salute] = {}
## Ships that have had theirs on this visit: boat -> its end_tick, 0 = the king's ship.
var greeted: Dictionary[int, int] = {}
var count := 0
## The iron works cast some more than the batteries need: for our ships to sell, and for other settlements.
var reserve := false
var _told: Dictionary[StringName, bool] = {}
var _all: Array[Building] = []
var _version := -1
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func batteries() -> Array[Building]:
	if _version != _sim.buildings.version:
		_version = _sim.buildings.version
		_all = []
		for b: Building in _sim.buildings.buildings.values():
			var def: BuildingDef = _sim.building_defs.get(b.def_id)
			if b.done and def and def.battery:
				_all.append(b)
	return _all


static func guns(b: Building) -> int:
	return mini(b.input.get(GUN, 0), GUNS)


func status(b: Building) -> ProductionSystem.Status:
	b.cycle_active = false
	if guns(b) == 0:
		return ProductionSystem.Status.NO_INPUT
	return ProductionSystem.Status.WORKING if daylight() else ProductionSystem.Status.OFF_HOURS


func daylight() -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return minute >= EARLY and minute < LATE


## The crew that is there now, by their numbers.
func present(b: Building) -> Array[Citizen]:
	var out: Array[Citizen] = []
	for c: Citizen in _sim.workforce.workers_of(b.id):
		if c.act == Citizen.Act.WORK and c.walk == null and c.building_id == b.id:
			out.append(c)
	return out


# --- salutes ------------------------------------------------------------------------------------------------

static func length(s: Salute) -> int:
	return FIRE + EACH * (s.guns - 1) + (ANSWER + ANSWER_EACH if s.answered else 0) + REST


## Ticks since the salute there began (-1 = none now).
func since(b: Building) -> int:
	var s: Salute = salutes.get(b.id)
	if s == null or _sim.tick - s.tick >= length(s):
		return -1
	return _sim.tick - s.tick


## The tick of a gun's bang, counted from the beginning.
static func bang(gun: int) -> int:
	return FIRE + EACH * gun


static func answer(s: Salute, shot: int) -> int:
	return bang(s.guns - 1) + ANSWER + ANSWER_EACH * shot


func ready(b: Building) -> bool:
	return guns(b) > 0 and b.input.get(POWDER, 0) > 0 and since(b) < 0 and not b.paused and not present(b).is_empty()


## The player would like to hear it. False = it is not possible now.
func fire(b: Building) -> bool:
	if not ready(b):
		_sim.events.command_failed.emit("Bateria nie jest teraz gotowa do salutu")
		return false
	_begin(b, -1, false)
	return true


func step() -> void:
	if _sim.tick % 10 == 3:
		_call_founders()
	if batteries().is_empty():
		return
	for b: Building in _all:
		var t := since(b)
		if t < 0:
			continue
		for c: Citizen in present(b):
			c.until_tick = maxi(c.until_tick, _sim.tick + 2)
		var s := salutes[b.id]
		if t == bang(0) and s.ship >= 0:
			_thank(s.ship)
		if t == bang(s.guns - 1) + ANSWER and s.ship > 0 and _sim.fleet.boats.has(s.ship):
			# a warship of ours answers with a whole broadside
			_sim.gunnery.fire(_sim.fleet.boats[s.ship], _sim.gunnery.side_to(_sim.fleet.boats[s.ship], b.middle()))
	if _sim.tick % 4 == 1 and daylight():
		_look_out()


func _look_out() -> void:
	var king := _sim.harbour.ship
	if king and king.phase == Ship.Phase.ARRIVING:
		_greet(0, king.end_tick(), true)
	elif king == null:
		greeted.erase(0)
	for id: int in greeted.keys():
		if id and not _sim.fleet.boats.has(id):
			greeted.erase(id)
	for id: int in _sim.fleet.boats:
		var boat: Boat = _sim.fleet.boats[id]
		var def := _sim.fleet.def_of(boat.kind)
		if boat.phase == Boat.Phase.SAIL and (def.big or Gunnery.armed(boat) or id == _sim.fleet.guests.boat_id):
			_greet(id, boat.end_tick(), id == _sim.fleet.guests.boat_id, Gunnery.EARLIER if _sim.gunnery.ready(boat) else 0)


## One of the batteries welcomes it, if it is the right moment.
func _greet(ship: int, there: int, guest: bool, earlier := 0) -> void:
	var left := there - _sim.tick - earlier
	if left > FROM or left < UNTIL or greeted.get(ship, 0) == there:
		return
	var best: Building = null
	for b: Building in _all:
		if ready(b) and (guest or b.input[POWDER] > FOR_GUESTS) and (best == null or guns(b) > guns(best)):
			best = b
	if best == null:
		return
	greeted[ship] = there
	# every second guest has a gun on board, the king's ship always
	_begin(best, ship, guest and (ship == 0 or count % 2 == 0))


## The governor has fired in the bay: the nearest battery with powder to spare answers. False = none can.
func echo(at: Vector2, far: float) -> bool:
	var best: Building = null
	for b: Building in batteries():
		if ready(b) and daylight() and b.input[POWDER] > FOR_GUESTS and b.middle().distance_to(at) < (best.middle().distance_to(at) if best else far):
			best = b
	if best:
		_begin(best, -1, false)
	return best != null


func _begin(b: Building, ship: int, answered: bool) -> void:
	b.input[POWDER] -= 1
	var s := Salute.new()
	s.tick = _sim.tick
	s.guns = guns(b)
	s.ship = ship
	s.answered = answered
	salutes[b.id] = s
	count += 1
	_once(&"first_salute")


## Guests in a good mood give a tenth more for everything.
func _thank(ship: int) -> void:
	if ship == 0:
		if _sim.harbour.ship:
			for o: Dictionary in _sim.harbour.ship.offers:
				o["m"] = _more(o["m"])
			_sim.events.harbour_changed.emit()
		return
	var guests := _sim.fleet.guests
	var boat := guests.boat()
	if boat == null or guests.boat_id != ship:
		return
	for o: SeaGuests.Offer in guests.offers:
		if o.taken:
			continue
		var more := _more(o.m) - o.m
		o.m += more
		boat.cargo[o.get_good] = boat.cargo.get(o.get_good, 0) + more
	_sim.events.fleet_changed.emit()


static func _more(m: int) -> int:
	return m + floori(m * THANKS + 0.5)


# --- guns ---------------------------------------------------------------------------------------------------

## Guns are wanted, and nobody here casts any: the king's ship brings one for gold.
func wants_to_buy() -> bool:
	var short := false
	for b: Building in _sim.buildings.buildings.values():
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if def == null:
			continue
		if def.third_outputs.has(GUN) or def.recipe_outputs.has(GUN):
			return false
		short = short or def.battery and guns(b) < GUNS
	short = short or _sim.gunnery.short() + _sim.engines.short() > 0
	return short and _sim.stockpile.amount(GUN) == 0


## How fast somebody goes with this: a gun is no loaf of bread.
func burden(c: Citizen, cart: bool) -> float:
	var h: Haul = _sim.logistics.hauls.get(c.id)
	if h == null or not h.loaded or h.good != GUN:
		return 1.0
	return CARTED if cart else PUSHED


## Whether each iron works should cast a gun: only for a battery that waits, or for the reserve the player asked for.
func _call_founders() -> void:
	var works: Array[Building] = []
	var short := (RESERVE if reserve else 0) + _sim.gunnery.short() + _sim.engines.short()
	short -= _sim.stockpile.amount(GUN)
	for h: Haul in _sim.logistics.hauls.values():
		if h.good == GUN and h.loaded:
			short -= 1
	for b: Building in _sim.buildings.buildings.values():
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if not b.done or def == null:
			continue
		if def.battery:
			short += GUNS - guns(b)
		elif def.third_outputs.has(GUN):
			works.append(b)
			short -= b.output.get(GUN, 0) + (1 if b.cycle_active and b.recipe == 2 else 0)
	for b: Building in works:
		b.casting = short > 0
		short -= 1


func cast() -> void:
	_once(&"first_cannon")


func brought(b: Building) -> void:
	_once(&"first_battery_gun")
	if guns(b) == GUNS:
		_once(&"battery_full")


# --- the water before it ------------------------------------------------------------------------------------

## Cells of water before a battery there, which should stay free of ships.
static func field_of(rect: Rect2i, rotation: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var wide := rect.size.y if rotation % 2 else rect.size.x
	var deep := rect.size.x if rotation % 2 else rect.size.y
	for u: int in range(1, wide - 1):
		for row: int in range(deep, deep + FIELD):
			out.append(ShoreFace.cell_at(rect, rotation, u, row))
	return out


## Whether a ship lying there would look into the guns.
func before(middle: Vector2) -> bool:
	for b: Building in batteries():
		var at := (middle - b.middle()).rotated(b.rotation * PI * 0.5)
		if at.y > 0.0 and at.y < 16.0 and absf(at.x) < 12.0:
			return true
	return false


func _once(kind: StringName, args: Array[String] = []) -> void:
	if not _told.has(kind):
		_told[kind] = true
		_sim.chronicle.add(kind, args)


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var list: Array = []
	for id: int in salutes:
		var s := salutes[id]
		list.append([id, s.tick, s.guns, s.ship, s.answered])
	var known: Array = []
	for id: int in greeted:
		known.append([id, greeted[id]])
	return {"reserve": reserve, "salutes": list, "greeted": known, "count": count, "told": _told.keys()}


func from_dict(d: Dictionary) -> void:
	salutes.clear()
	for v: Array in d.get("salutes", []):
		var s := Salute.new()
		s.tick = int(v[1])
		s.guns = int(v[2])
		s.ship = int(v[3])
		s.answered = bool(v[4])
		salutes[int(v[0])] = s
	greeted.clear()
	for v: Array in d.get("greeted", []):
		greeted[int(v[0])] = int(v[1])
	reserve = bool(d.get("reserve", false))
	count = int(d.get("count", 0))
	_told.clear()
	for kind: Variant in d.get("told", []):
		_told[StringName(kind)] = true
