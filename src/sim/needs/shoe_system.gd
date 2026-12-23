class_name ShoeSystem
extends RefCounted
## Shoes: hides from the hunters become leather at the tannery and shoes at the shoemaker's, and grown-ups come for a new
## pair themselves when theirs has worn out. They take it from the shoemaker's shelf, or from the store when it is empty.
## In good shoes people walk a little faster; without them nothing bad happens to anybody (they only grumble).

const SHOES := &"shoes"
## Between these minutes of the day people go for shoes, at most so many at once, so that no crowd gathers.
const FROM := 7 * 60
const UNTIL := 19 * 60
const AT_ONCE := 3
## Ticks somebody spends putting the new pair on and admiring it.
const TRY_ON := 12

## What the chronicle has told already.
var first_told := false
var all_told := false

var _sim: Simulation
var _makers: Array[Building] = []
var _version := -1


func _init(sim: Simulation) -> void:
	_sim = sim


func wears(c: Citizen) -> bool:
	return c.shoes_until > _sim.tick


## Children run about in what they have until they grow up.
func wants(c: Citizen) -> bool:
	return c.stage != Citizen.Stage.CHILD and not wears(c)


func pace(c: Citizen) -> float:
	return _sim.balance.shoe_pace if wears(c) else 1.0


## (how many grown-ups have good shoes, how many grown-ups there are)
func count() -> Vector2i:
	var out := Vector2i.ZERO
	for c: Citizen in _sim.population.citizens.values():
		if c.stage != Citizen.Stage.CHILD:
			out.y += 1
			out.x += 1 if wears(c) else 0
	return out


## Pairs at a shoemaker's that porters leave there, because people will come for them.
func kept_back(b: Building) -> int:
	var n := count()
	return mini(b.output.get(SHOES, 0), n.y - n.x)


## Finished workshops that make shoes.
func makers() -> Array[Building]:
	if _version != _sim.buildings.version:
		_version = _sim.buildings.version
		_makers = []
		for b: Building in _sim.buildings.buildings.values():
			var def: BuildingDef = _sim.building_defs.get(b.def_id)
			if b.done and def and def.recipe_outputs.has(SHOES):
				_makers.append(b)
	return _makers


## Sends somebody for a new pair if they need one and there is one for them.
func fetch(c: Citizen, minute: int) -> bool:
	if not wants(c) or minute < FROM or minute >= UNTIL or (makers().is_empty() and _sim.stockpile.amount(SHOES) <= 0):
		return false
	if _sim.logistics.carts.has(c.id) or c.fish or c.fish_since >= 0 or c.basket or c.plant >= 0 or _sim.paths.is_water(c.cell):
		return false
	var coming: Dictionary[int, int] = {}
	var all := 0
	for o: Citizen in _sim.population.citizens.values():
		if o.act == Citizen.Act.SHOES and o.walk:
			coming[o.building_id] = coming.get(o.building_id, 0) + 1
			all += 1
	if all >= AT_ONCE:
		return false
	var goal := -1
	var place := 0
	var near := INF
	for b: Building in makers():
		if b.output.get(SHOES, 0) - _sim.logistics.claimed(b.id, SHOES) - (coming.get(b.id, 0) as int) <= 0:
			continue
		var door := _sim.routine.door_cell(b)
		var far := _sim.logistics.metres(c.cell, door)
		if far < near and (c.cell == door or _sim.routine.dry_way(c.cell, door)):
			near = far
			goal = door
			place = b.id
	if goal < 0 and _sim.stockpile.amount(SHOES) > (coming.get(0, 0) as int):
		var store := _sim.logistics.store_near(c.cell)
		if c.cell == store or _sim.routine.dry_way(c.cell, store):
			goal = store
	if goal < 0:
		return false
	_sim.routine.stay(c, Citizen.Act.SHOES, goal, TRY_ON, place)
	return c.walk != null or put_on(c)


## Somebody has come for their pair. False when it is gone meanwhile.
func put_on(c: Citizen) -> bool:
	var shop: Building = _sim.buildings.buildings.get(c.building_id)
	if shop and shop.output.get(SHOES, 0) > 0:
		shop.output[SHOES] -= 1
	elif shop == null and c.building_id == 0 and _sim.stockpile.amount(SHOES) > 0:
		_sim.stockpile.add(SHOES, -1)
	else:
		return false
	# not everybody walks as much, so not all come back on the same day
	var days := maxi(_sim.balance.shoe_days + posmod(hash(Vector2i(c.id, _sim.tick)), 7) - 3, 1)
	c.shoes_until = _sim.tick + days * GameCalendar.MINUTES_PER_DAY
	c.until_tick = _sim.tick + TRY_ON
	if not first_told:
		first_told = true
		_sim.chronicle.add(&"first_shoes_f" if c.female else &"first_shoes_m", [c.given_name])
	var n := count()
	if not all_told and n.x == n.y:
		all_told = true
		_sim.chronicle.add(&"all_shod", [])
	return true


func to_dict() -> Dictionary:
	return {"first": first_told, "all": all_told}


func from_dict(d: Dictionary) -> void:
	first_told = bool(d.get("first", false))
	all_told = bool(d.get("all", false))
