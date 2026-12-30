class_name CoatSystem
extends WearSystem
## Winter coats from the tailor, and the cold. A grown-up without a coat walks a little slower in winter and works a
## little slower where the work is outdoors; warming up at the campfire helps for some hours. In the first winter everybody
## still has the old cloak from the voyage, children are always dressed warmly, and nobody falls ill.
## Coats of blue cloth last longer and are everybody's favourite: who still has a good plain one changes it only when nobody
## in the settlement is without a coat, and wears the old one on dirty days, so that the new one lasts so much longer.

const COATS := &"coat"
const BLUE := &"blue_coat"
const TRY_ON := 14
const WINTER := 3
## At the fire: at most so many people at once, only from this near (m), for so long; it helps for so long.
const AT_FIRE := 4
const FIRE_REACH := 45.0
const FIRE_TICKS := 18
const WARM_TICKS := 240
## One of so many looks at what to do next ends at the fire.
const FIRE_CHANCE := 3

## Workers whose hands are too cold in this tick, per building.
var _numb: Dictionary[int, int] = {}
var _blue_told := false
var _all_have := false
var _asked_at := -1


func _init(sim: Simulation) -> void:
	_sim = sim
	good = COATS
	act = Citizen.Act.COAT
	try_on = TRY_ON
	first_kind = "first_coat"
	all_kind = &"all_warm"


func until_of(c: Citizen) -> int:
	return c.coat_until


func _wear(c: Citizen, until: int, what: StringName) -> void:
	c.coat_until = until + (maxi(c.coat_until - _sim.tick, 0) if what == BLUE else 0)
	c.coat_blue = what == BLUE
	if what == BLUE and not _blue_told:
		_blue_told = true
		_sim.chronicle.add(&"first_blue_coat_f" if c.female else &"first_blue_coat_m", [c.given_name])


func _days(what: StringName) -> int:
	return _sim.balance.blue_coat_days if what == BLUE else _sim.balance.coat_days


func in_blue(c: Citizen) -> bool:
	return c.coat_blue and wears(c)


func choices(c: Citizen) -> Array[StringName]:
	if c.stage == Citizen.Stage.CHILD:
		return []
	if not wears(c):
		return [BLUE, COATS]
	return [BLUE] if not c.coat_blue and _any_ready(BLUE) and everybody() else []


## Nobody is without a coat (counted once in a while).
func everybody() -> bool:
	if _asked_at < 0 or absi(_sim.tick - _asked_at) >= 30:
		_asked_at = _sim.tick
		var n := count()
		_all_have = n.x == n.y
	return _all_have


## How many of the blue ones porters leave at the tailor's.
func blue_kept(b: Building) -> int:
	var there: int = b.output.get(BLUE, 0)
	if there == 0:
		return 0
	var without := 0
	for c: Citizen in _sim.population.citizens.values():
		without += int(c.stage != Citizen.Stage.CHILD and not in_blue(c))
	return mini(there, without)


func to_dict() -> Dictionary:
	return super().merged({"blue": _blue_told})


func from_dict(d: Dictionary) -> void:
	super(d)
	_blue_told = bool(d.get("blue", false))
	_asked_at = -1


func winter() -> bool:
	return _sim.calendar.season(_sim.tick) == WINTER


## The first winter: the cloaks of the voyage are still good.
func old_cloaks() -> bool:
	return _sim.calendar.year(_sim.tick) == _sim.calendar.year(_sim.setup.founded)


## Somebody is cold when outdoors.
func cold(c: Citizen) -> bool:
	return winter() and not old_cloaks() and wants(c) and c.warm_until <= _sim.tick and not _sim.comforts.warm(c)


func pace(c: Citizen) -> float:
	return _sim.balance.cold_pace if cold(c) else 1.0


## Work under the open sky; at the workshops people have a stove, or at least a roof and a wall behind them.
static func outdoors(def: BuildingDef) -> bool:
	return def.harvest == &"tree" or def.open_walls or def.pit or def.slip or def.field


## How many of a building's workers do nothing in this tick, for the cold.
func numb(b: Building, def: BuildingDef) -> int:
	return _numb.get(b.id, 0) if not _numb.is_empty() and outdoors(def) else 0


func step() -> void:
	_numb.clear()
	if not winter():
		return
	if _sim.calendar.day_of_season(_sim.tick) == 0 and _sim.calendar.minute_of_day(_sim.tick) == FROM:
		var n := count()
		if old_cloaks():
			_sim.chronicle.add(&"first_winter", [])
		elif n.x < n.y:
			_sim.chronicle.add(&"cold_winter", [str(n.y - n.x)])
	if old_cloaks():
		return
	for c: Citizen in _sim.population.citizens.values():
		if c.workplace_id and (_sim.tick + c.id) % _sim.balance.cold_rest_every == 0 and cold(c):
			_numb[c.workplace_id] = _numb.get(c.workplace_id, 0) + 1


## Sends somebody who is cold to the campfire now and then, if there is room.
func warm_up(c: Citizen, minute: int) -> bool:
	if minute < FROM or minute >= UNTIL or not cold(c) or not _free(c):
		return false
	if posmod(hash(Vector3i(c.id, _sim.tick, 90)), FIRE_CHANCE) != 0:
		return false
	var fire := _sim.routine.camp()
	if _sim.logistics.metres(c.cell, fire) > FIRE_REACH:
		return false
	var taken: Array[int] = []
	for o: Citizen in _sim.population.citizens.values():
		if o.act == Citizen.Act.WARM:
			taken.append(o.walk.cells[-1] if o.walk else o.cell)
	if taken.size() >= AT_FIRE:
		return false
	var size := _sim.region.size
	@warning_ignore("integer_division")
	var at := Vector2i(fire % size, fire / size)
	for i: int in 8:
		# first the four sides, then the corners
		var k := (i + c.id) % 4 * 2 + (1 if i > 3 else 0)
		var p := at + Vector2i(roundi(cos(k * PI / 4.0)), roundi(sin(k * PI / 4.0)))
		if not _sim.paths.can_stand(p.x, p.y):
			continue
		var cell := _sim.region.index(p.x, p.y)
		if cell in taken or _sim.region.has_tree(cell) or (cell != c.cell and not _sim.routine.dry_way(c.cell, cell)):
			continue
		_sim.routine.stay(c, Citizen.Act.WARM, cell, FIRE_TICKS, 0)
		if c.walk == null:
			at_fire(c)
		return true
	return false


## Somebody stands at the fire.
func at_fire(c: Citizen) -> void:
	c.until_tick = _sim.tick + FIRE_TICKS
	c.warm_until = c.until_tick + WARM_TICKS
