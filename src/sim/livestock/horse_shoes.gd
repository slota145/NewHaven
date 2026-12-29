class_name HorseShoes
extends RefCounted
## The horses of the cart sheds and their shoes. When there is a forge with iron, a driver unhitches the horse in the morning
## and walks it there; a smith leaves the anvil and shoes it, and for half a year its cart is faster. One horse at a time goes
## from each shed and one to each forge, so goods are carried meanwhile and nobody queues. A horse without new shoes is as
## good as it always was.

const IRON := &"iron"
const FORGE := &"forge"
const FASTER := 1.25
## What the shoes of a second horse in front of the same cart add.
const SECOND_FASTER := 0.1
const LASTS := 12 * GameCalendar.MINUTES_PER_DAY
## The next shoes are due so long before the old ones are worn out.
const AHEAD := GameCalendar.MINUTES_PER_DAY
## They set out between these minutes of the day, not further than so many cells.
const FROM := 7 * 60 + 30
const TO := 14 * 60 + 30
const FAR := 320
## Ticks of the work, and how long they wait for a smith.
const WORK := 60
const PATIENCE := 90
## Of a hundred horses so many find the hat on the post.
const HATS := 30
## Four coats (as in cart.gdshader): brown, dark, light and grey, and names that suit them.
const NAMES: Array[Array] = [["Kasztanka", "Cynamon", "Piernik"], ["Kawka", "Borówka", "Węgielek"], ["Bułanka", "Biszkopt", "Herbatnik"], ["Siwek", "Obłoczek", "Owsianka"]]
const PLACES := 16


class Visit:
	extends RefCounted
	var shed := 0
	var horse := 0
	## The forge they go to (0 = home again), when they came there and since when the smith works (-1 = not yet).
	var forge := 0
	var came := -1
	var since := -1
	var smith := 0
	## The horse has new shoes; it ate the hat.
	var shod := false
	var hat := false


## Driver -> the visit they are on.
var visits: Dictionary[int, Visit] = {}
## Driver -> their horse: the shed (x) and its number there (y).
var riders: Dictionary[int, Vector2i] = {}
## Horse (key) -> until when its shoes last.
var until: Dictionary[int, int] = {}
## Shed -> the tick before which nobody tries again.
var _later: Dictionary[int, int] = {}
var _told: Dictionary[StringName, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


static func key(shed: int, horse: int) -> int:
	return shed * PLACES + horse


## 0..3, as in the shader.
static func coat(shed: int, horse: int) -> int:
	return (shed + horse) % NAMES.size()


static func name_of(shed: int, horse: int) -> String:
	var list: Array = NAMES[coat(shed, horse)]
	@warning_ignore("integer_division")
	return list[(shed / 4 + horse / 4 + shed) % list.size()]


## Of any horse of a shed, the second one of a cart too (HorseTeams.SECOND).
func look_at(shed: int, horse: int) -> int:
	return HorseKeeping.coat(_sim.horse_teams.look(shed, horse - HorseTeams.SECOND)) if horse >= HorseTeams.SECOND else coat(shed, horse)


func called(shed: int, horse: int) -> String:
	return HorseKeeping.name_of(_sim.horse_teams.look(shed, horse - HorseTeams.SECOND)) if horse >= HorseTeams.SECOND else name_of(shed, horse)


func shod(shed: int, horse: int) -> bool:
	return until.get(key(shed, horse), 0) > _sim.tick


func days_left(shed: int, horse: int) -> int:
	return ceili((until.get(key(shed, horse), 0) - _sim.tick) / float(GameCalendar.MINUTES_PER_DAY))


## How fast the cart of this driver is against the others.
func pace(c: Citizen) -> float:
	var h: Vector2i = riders.get(c.id, Vector2i(0, -1))
	if h.y < 0:
		return 1.0
	return (FASTER if shod(h.x, h.y) else 1.0) + (SECOND_FASTER if shod(h.x, h.y + HorseTeams.SECOND) else 0.0)


## Smiths of this forge who are at a horse now.
func busy(forge: int) -> int:
	var v := at_forge(forge)
	return 1 if v and v.since >= 0 and not v.shod else 0


## The visit to this forge (null = none), from the moment they set out until they leave it.
func at_forge(forge: int) -> Visit:
	for who: int in visits:
		if visits[who].forge == forge:
			return visits[who]
	return null


## The horse this smith has to finish (null = none).
func job_of(smith: int) -> Visit:
	for who: int in visits:
		var v := visits[who]
		if v.smith == smith and v.since >= 0 and not v.shod and v.forge:
			return v
	return null


## A smith at a horse does not go away from it.
func holds(c: Citizen) -> bool:
	if visits.is_empty():
		return false
	var v := job_of(c.id)
	if v == null:
		return false
	var b: Building = _sim.buildings.buildings.get(v.forge)
	if b == null:
		return false
	_sim.routine.stay(c, Citizen.Act.WORK, _sim.routine.door_cell(b), maxi(v.since + WORK - _sim.tick, 1), b.id)
	return true


func step() -> void:
	if _sim.tick % 10 != 1:
		return
	for who: int in visits.keys():
		var c: Citizen = _sim.population.citizens.get(who)
		if c == null or c.workplace_id != visits[who].shed or not _sim.buildings.buildings.has(visits[who].shed) \
				or c.act != Citizen.Act.LEAD and c.walk == null:
			visits.erase(who)
	for who: int in riders.keys():
		var c: Citizen = _sim.population.citizens.get(who)
		if c == null or c.workplace_id != riders[who].x or not _sim.buildings.buildings.has(riders[who].x):
			riders.erase(who)
	for shed: Building in _sim.logistics.sheds():
		for c: Citizen in _sim.workforce.workers_of(shed.id):
			if not riders.has(c.id):
				riders[c.id] = Vector2i(shed.id, _free(shed.id))
	for k: int in until.keys():
		@warning_ignore("integer_division")
		if until[k] <= _sim.tick or not _sim.buildings.buildings.has(k / PLACES):
			until.erase(k)


## The lowest number no driver of the shed has.
func _free(shed: int) -> int:
	var taken := riders.values()
	for n: int in PLACES:
		if Vector2i(shed, n) not in taken:
			return n
	return PLACES - 1


# --- the walk -----------------------------------------------------------------------------------------------

## Off to the forge, if the horse needs shoes and there is somebody to make them.
func set_out(c: Citizen, shed: Building) -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute < FROM or minute > TO or not riders.has(c.id) or _sim.tick < _later.get(shed.id, 0) or c.cell != _sim.routine.door_cell(shed):
		return false
	var h := riders[c.id]
	if until.get(key(h.x, h.y), 0) - _sim.tick > AHEAD:
		h.y += HorseTeams.SECOND
		if not _sim.horse_teams.has(h.x, h.y - HorseTeams.SECOND) or until.get(key(h.x, h.y), 0) - _sim.tick > AHEAD:
			return false
	for who: int in visits:
		if visits[who].shed == shed.id:
			return false
	_later[shed.id] = _sim.tick + 30
	var forge := _forge_for(c)
	if forge == null:
		return false
	var v := Visit.new()
	v.shed = h.x
	v.horse = h.y
	v.forge = forge.id
	visits[c.id] = v
	_sim.routine.stay(c, Citizen.Act.LEAD, _sim.routine.door_cell(forge), 1, forge.id)
	return true


## The nearest forge that is open, has iron and no other horse.
func _forge_for(c: Citizen) -> Building:
	var best: Building = null
	var least := FAR
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if b.def_id != FORGE or not b.done or b.paused or b.workers == 0 or b.input.get(IRON, 0) == 0 or at_forge(id):
			continue
		var door := _sim.routine.door_cell(b)
		if not _sim.routine.dry_way(c.cell, door):
			continue
		var long := _sim.paths.route(c.cell, door).size()
		if long and long < least:
			least = long
			best = b
	return best


## What driver and horse do next; at their shed the visit is over (false).
func next(c: Citizen) -> bool:
	var v := visits[c.id]
	var shed: Building = _sim.buildings.buildings.get(v.shed)
	if shed == null or c.workplace_id != v.shed:
		visits.erase(c.id)
		return false
	var b: Building = _sim.buildings.buildings.get(v.forge)
	if b and not v.shod:
		var door := _sim.routine.door_cell(b)
		if c.cell != door:
			_sim.routine.stay(c, Citizen.Act.LEAD, door, 1, b.id)
			return true
		if v.came < 0:
			v.came = _sim.tick
		if v.since < 0 and _begin(v, b):
			_sim.routine.stay(c, Citizen.Act.LEAD, door, WORK, b.id)
			return true
		if v.since < 0 and _sim.tick - v.came < PATIENCE:
			_sim.routine.stay(c, Citizen.Act.LEAD, door, 5, b.id)
			return true
		if v.since >= 0:
			_done(v)
	v.forge = 0
	var home := _sim.routine.door_cell(shed)
	if c.cell != home:
		_sim.routine.stay(c, Citizen.Act.LEAD, home, 1, shed.id)
		return true
	visits.erase(c.id)
	return false


## A smith comes with hot shoes, if one is at work there.
func _begin(v: Visit, b: Building) -> bool:
	if b.input.get(IRON, 0) == 0 or b.paused:
		return false
	for s: Citizen in _sim.workforce.workers_of(b.id):
		if s.act == Citizen.Act.WORK and s.walk == null and s.building_id == b.id and not _sim.logistics.hauls.has(s.id):
			b.input[IRON] -= 1
			v.smith = s.id
			v.since = _sim.tick
			v.hat = absi(hash(Vector3i(_sim.region.world_seed, v.horse + v.shed * PLACES, _sim.calendar.day(_sim.tick)))) % 100 < HATS
			s.until_tick = maxi(s.until_tick, _sim.tick + WORK)
			return true
	return false


func _done(v: Visit) -> void:
	v.shod = true
	until[key(v.shed, v.horse)] = _sim.tick + LASTS
	_once(&"first_shod", v)
	if v.hat:
		_once(&"hat_eaten", v)


func _once(kind: StringName, v: Visit) -> void:
	if not _told.has(kind):
		_told[kind] = true
		_sim.chronicle.add(kind, [called(v.shed, v.horse)])


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var out: Array = []
	for who: int in visits:
		var v := visits[who]
		out.append([who, v.shed, v.horse, v.forge, v.came, v.since, v.smith, v.shod, v.hat])
	var pairs: Array = []
	for who: int in riders:
		pairs.append([who, riders[who].x, riders[who].y])
	var shoes: Array = []
	for k: int in until:
		shoes.append([k, until[k]])
	return {"visits": out, "riders": pairs, "until": shoes, "told": _told.keys()}


func from_dict(d: Dictionary) -> void:
	visits.clear()
	riders.clear()
	until.clear()
	_later.clear()
	_told.clear()
	for a: Array in d.get("visits", []):
		var v := Visit.new()
		v.shed = int(a[1])
		v.horse = int(a[2])
		v.forge = int(a[3])
		v.came = int(a[4])
		v.since = int(a[5])
		v.smith = int(a[6])
		v.shod = bool(a[7])
		v.hat = bool(a[8])
		visits[int(a[0])] = v
	for a: Array in d.get("riders", []):
		riders[int(a[0])] = Vector2i(int(a[1]), int(a[2]))
	for a: Array in d.get("until", []):
		until[int(a[0])] = int(a[1])
	for kind: Variant in d.get("told", []):
		_told[StringName(kind)] = true
