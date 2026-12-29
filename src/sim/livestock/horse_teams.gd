class_name HorseTeams
extends RefCounted
## Horses from a stud that go to a new home: whoever leads one now, and the carts that have a second horse in front of the
## first. A driver without one walks to the stud (or to the store, when the horse came over the sea) and brings it home on a
## rope. A cart with two horses takes half as much again; carts with one are as good as they always were.

const MORE := 1.5
## The number of a second horse is that of the first + SECOND (HorseShoes.key).
const SECOND := 8
const FROM := 7 * 60 + 30
const TO := 16 * 60
const FAR := 400

## Horse (HorseShoes.key of the first one) -> look of the second (HorseKeeping).
var seconds: Dictionary[int, int] = {}
## Person -> look of the horse on their rope.
var led: Dictionary[int, int] = {}
## Drivers on the way to fetch one, or home with it.
var fetching: Dictionary[int, bool] = {}
var _later: Dictionary[int, int] = {}
var _told: Dictionary[StringName, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func has(shed: int, horse: int) -> bool:
	return seconds.has(HorseShoes.key(shed, horse))


func look(shed: int, horse: int) -> int:
	return seconds.get(HorseShoes.key(shed, horse), 0)


## What the cart of this driver takes at once.
func capacity(c: Citizen) -> int:
	var h: Vector2i = _sim.horse_shoes.riders.get(c.id, Vector2i(0, -1))
	return roundi(_sim.balance.cart_capacity * (MORE if h.y >= 0 and has(h.x, h.y) else 1.0))


## Carts that could still have a second horse.
func wanting() -> int:
	var n := 0
	for shed: Building in _sim.logistics.sheds():
		for i: int in (_sim.building_defs[shed.def_id] as BuildingDef).workers:
			n += 0 if has(shed.id, i) else 1
	return n


## Horses nobody has asked for: not on a list of a letter, nor is another driver coming for one.
func unasked() -> int:
	var coming := 0
	for who: int in fetching:
		coming += 0 if led.has(who) else 1
	return _sim.stockpile.amount(HorseKeeping.HORSE) - coming - maxi(_sim.letters.short(HorseKeeping.HORSE), 0)


func step() -> void:
	if _sim.tick % 10 != 3:
		return
	for who: int in fetching.keys():
		var c: Citizen = _sim.population.citizens.get(who)
		var h: Vector2i = _sim.horse_shoes.riders.get(who, Vector2i(0, -1))
		if c == null or h.y < 0 or c.workplace_id != h.x or c.act != Citizen.Act.LEAD:
			_give_up(who)
	for who: int in led.keys():
		if not fetching.has(who) and not _sim.logistics.hauls.has(who):
			led.erase(who)
	for k: int in seconds.keys():
		@warning_ignore("integer_division")
		if not _sim.buildings.buildings.has(k / HorseShoes.PLACES):
			seconds.erase(k)
			_sim.stockpile.add(HorseKeeping.HORSE, 1)  # the shed is gone, the horse goes back


## A horse that was on the way already goes back by itself.
func _give_up(who: int) -> void:
	fetching.erase(who)
	if led.erase(who):
		_sim.stockpile.add(HorseKeeping.HORSE, 1)


## Off to the stud, if there is a horse for this driver.
func set_out(c: Citizen, shed: Building) -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var h: Vector2i = _sim.horse_shoes.riders.get(c.id, Vector2i(0, -1))
	var door := _sim.routine.door_cell(shed)
	if minute < FROM or minute > TO or h.y < 0 or h.y >= SECOND or c.cell != door or has(h.x, h.y) or unasked() <= 0 or _sim.tick < _later.get(shed.id, 0):
		return false
	_later[shed.id] = _sim.tick + 30
	var from := _sim.logistics.store_near(door, HorseKeeping.HORSE)
	if from < 0 or not _sim.routine.dry_way(door, from) or _sim.paths.route(door, from).size() > FAR:
		return false
	fetching[c.id] = true
	_sim.routine.stay(c, Citizen.Act.LEAD, from, 1, shed.id)
	return true


## What the driver does next; false when it is over.
func next(c: Citizen) -> bool:
	var h: Vector2i = _sim.horse_shoes.riders.get(c.id, Vector2i(0, -1))
	var shed: Building = _sim.buildings.buildings.get(h.x)
	if shed == null or c.workplace_id != h.x:
		_give_up(c.id)
		return false
	var home := _sim.routine.door_cell(shed)
	if not led.has(c.id):
		if c.cell != _sim.logistics.store_near(home, HorseKeeping.HORSE) or _sim.stockpile.amount(HorseKeeping.HORSE) <= 0:
			fetching.erase(c.id)
			return false
		take(c)
	if c.cell != home:
		_sim.routine.stay(c, Citizen.Act.LEAD, home, 1, shed.id)
		return true
	seconds[HorseShoes.key(h.x, h.y)] = led[c.id]
	if not _told.has(&"first_team"):
		_told[&"first_team"] = true
		_sim.chronicle.add(&"first_team", [HorseKeeping.name_of(led[c.id]), HorseShoes.name_of(h.x, h.y)])
	led.erase(c.id)
	fetching.erase(c.id)
	return false


## Out of the stores and onto the rope.
func take(c: Citizen) -> void:
	_sim.stockpile.add(HorseKeeping.HORSE, -1)
	led[c.id] = _sim.horse_keeping.leaves(c.cell)


## One that comes ashore.
func meet(c: Citizen) -> void:
	led[c.id] = absi(hash(Vector2i(c.id, _sim.tick))) % HorseKeeping.LOOKS


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var pairs: Array = []
	for k: int in seconds:
		pairs.append([k, seconds[k]])
	var ropes: Array = []
	for who: int in led:
		ropes.append([who, led[who]])
	return {"seconds": pairs, "led": ropes, "fetching": fetching.keys(), "told": _told.keys()}


func from_dict(d: Dictionary) -> void:
	seconds.clear()
	led.clear()
	fetching.clear()
	_later.clear()
	_told.clear()
	for a: Array in d.get("seconds", []):
		seconds[int(a[0])] = int(a[1])
	for a: Array in d.get("led", []):
		led[int(a[0])] = int(a[1])
	for who: Variant in d.get("fetching", []):
		fetching[int(who)] = true
	for kind: Variant in d.get("told", []):
		_told[StringName(kind)] = true
