class_name WearSystem
extends RefCounted
## Something made in a workshop that every grown-up wears and comes for themselves when the old one is worn out: from the
## shelf of the workshop, or from the store when that is empty. ShoeSystem and CoatSystem say what it is and what for.

## Between these minutes of the day people go for it, at most so many at once, so that no crowd gathers.
const FROM := 7 * 60
const UNTIL := 19 * 60
const AT_ONCE := 3

var good: StringName
var act: Citizen.Act
## Ticks somebody spends putting it on and admiring it.
var try_on: int
## Kinds of entries in the chronicle: the first one (with _f or _m after it), and when everybody has one.
var first_kind: String
var all_kind: StringName
## What the chronicle has told already.
var first_told := false
var all_told := false

var _sim: Simulation
var _makers: Array[Building] = []
var _version := -1
## People on their way to each workshop (0 = the store), and all of them, counted once in a tick.
var _coming: Dictionary[int, int] = {}
var _all := 0
var _counted_at := -1


# --- what the systems say ---

## The tick when somebody's is worn out.
func until_of(_c: Citizen) -> int:
	return 0


func _wear(_c: Citizen, _until: int, _what: StringName) -> void:
	pass


func _days(_what: StringName) -> int:
	return 1


# --- the same for all of them ---

func wears(c: Citizen) -> bool:
	return until_of(c) > _sim.tick


## Children run about in what they have until they grow up.
func wants(c: Citizen) -> bool:
	return c.stage != Citizen.Stage.CHILD and not wears(c)


## (how many grown-ups have a good one, how many grown-ups there are)
func count() -> Vector2i:
	var out := Vector2i.ZERO
	for c: Citizen in _sim.population.citizens.values():
		if c.stage != Citizen.Stage.CHILD:
			out.y += 1
			out.x += 1 if wears(c) else 0
	return out


## How many porters leave in the workshop, because people will come for them.
func kept_back(b: Building) -> int:
	var n := count()
	return mini(b.output.get(good, 0), n.y - n.x)


## What somebody would come for now, the finest first (empty = nothing).
func choices(c: Citizen) -> Array[StringName]:
	return [good] if wants(c) else []


## Finished workshops that make it.
func makers() -> Array[Building]:
	if _version != _sim.buildings.version:
		_version = _sim.buildings.version
		_makers = []
		for b: Building in _sim.buildings.buildings.values():
			var def: BuildingDef = _sim.building_defs.get(b.def_id)
			if b.done and def and def.recipe_outputs.has(good):
				_makers.append(b)
	return _makers


## Nothing in the arms that has to be brought somewhere first.
func _free(c: Citizen) -> bool:
	return not (_sim.logistics.carts.has(c.id) or c.fish or c.fish_since >= 0 or c.basket or c.plant >= 0 or _sim.paths.is_water(c.cell))


## One lies in a workshop or in the store.
func _any_ready(what: StringName) -> bool:
	if _sim.stockpile.amount(what) > 0:
		return true
	for b: Building in makers():
		if b.output.get(what, 0) > 0:
			return true
	return false


## Sends somebody for a new one if they need it and there is one for them.
func fetch(c: Citizen, minute: int) -> bool:
	if minute < FROM or minute >= UNTIL:
		return false
	for what: StringName in choices(c):
		if _any_ready(what) and _free(c) and _go_for(c, what):
			return true
	return false


func _go_for(c: Citizen, what: StringName) -> bool:
	if _counted_at != _sim.tick:
		_counted_at = _sim.tick
		_coming.clear()
		_all = 0
		for o: Citizen in _sim.population.citizens.values():
			if o.act == act and o.walk:
				_count(o)
	if _all >= AT_ONCE:
		return false
	var goal := -1
	var place := 0
	var near := INF
	for b: Building in makers():
		if b.output.get(what, 0) - _sim.logistics.claimed(b.id, what) - _coming.get(b.id, 0) <= 0:
			continue
		var door := _sim.routine.door_cell(b)
		var far := _sim.logistics.metres(c.cell, door)
		if far < near and (c.cell == door or _sim.routine.dry_way(c.cell, door)):
			near = far
			goal = door
			place = b.id
	if goal < 0 and _sim.stockpile.amount(what) > _coming.get(0, 0):
		var store := _sim.logistics.store_near(c.cell)
		if c.cell == store or _sim.routine.dry_way(c.cell, store):
			goal = store
	if goal < 0:
		return false
	_sim.routine.stay(c, act, goal, try_on, place)
	if c.walk:
		_count(c)
	return c.walk != null or put_on(c)


func _count(c: Citizen) -> void:
	_coming[c.building_id] = _coming.get(c.building_id, 0) + 1
	_all += 1


## Somebody has come for theirs. False when it is gone meanwhile.
func put_on(c: Citizen) -> bool:
	var shop: Building = _sim.buildings.buildings.get(c.building_id)
	var got := &""
	for what: StringName in choices(c):
		if got == &"" and shop and shop.output.get(what, 0) > 0:
			shop.output[what] -= 1
			got = what
		elif got == &"" and shop == null and c.building_id == 0 and _sim.stockpile.amount(what) > 0:
			_sim.stockpile.add(what, -1)
			got = what
	if got == &"":
		return false
	# not everybody walks as much, so not all come back on the same day
	var days := maxi(_days(got) + posmod(hash(Vector2i(c.id, _sim.tick)), 7) - 3, 1)
	_wear(c, _sim.tick + days * GameCalendar.MINUTES_PER_DAY, got)
	c.until_tick = _sim.tick + try_on
	if not first_told:
		first_told = true
		_sim.chronicle.add(StringName(first_kind + ("_f" if c.female else "_m")), [c.given_name])
	var n := count()
	if not all_told and n.x == n.y:
		all_told = true
		_sim.chronicle.add(all_kind, [])
	return true


func to_dict() -> Dictionary:
	return {"first": first_told, "all": all_told}


func from_dict(d: Dictionary) -> void:
	first_told = bool(d.get("first", false))
	all_told = bool(d.get("all", false))
