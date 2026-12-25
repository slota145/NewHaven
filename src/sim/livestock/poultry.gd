class_name Poultry
extends RefCounted
## Hens: they live in a coop without a pen and find much of their food themselves, so nobody has to worry about them.
## With grain they lay more. The eggs lie in the nests until the keeper gathers them: only then they count. A hen hatches
## some of them, the chicks grow up in a few days, and only birds beyond what the player wants to keep (and roosters beyond
## the first one) become meat, in the evening and out of sight. A rooster and two hens always stay. They never starve.
## The first ones come in a crate that the keeper fetches: from a ship where one can moor, else from the settlers' own things.

const HARVEST := &"hens"
const EGGS := &"eggs"
const MEAT := &"meat"
const GRAIN := &"grain"
## What the keeper carries when fetching the first birds (not a good).
const CRATE := &"hen_crate"
const LEAST := 4
const MOST := 12
const GROW_TICKS := 6 * GameCalendar.MINUTES_PER_DAY
const BROOD_TICKS := 3 * GameCalendar.MINUTES_PER_DAY
## Birds beyond the wanted number that may still hatch.
const SPARE := 3
const NEST_ROOM := 12
const MEAT_PER_BIRD := 2
## One portion of grain (two a day) is for so many grown birds.
const BIRDS_PER_GRAIN := 12
## Grain that lies ready at a coop: enough for some days, the rest is for the mill.
const GRAIN_KEPT := 6
## How well hens lay, in eggs per hundred hens and day: with grain and without, and the same in winter.
const LAYING: Array[int] = [130, 65, 65, 15]
const EVERY := 10
const DAY_FROM := 6 * 60
const DAY_TO := 20 * 60
const NOON := 13 * 60
const CLOSING := 19 * 60 + 10
## From then on the keeper stays near.
const LAST_HAUL := 18 * 60 + 20
## Eggs that are worth a walk along the nests before the evening.
const ENOUGH_EGGS := 4

## What the chronicle has told already.
var _told: Dictionary[StringName, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


static func keeps(def: BuildingDef) -> bool:
	return def != null and def.harvest == HARVEST


func step() -> void:
	if _sim.tick % EVERY:
		return
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if b.done and keeps(_sim.building_defs.get(b.def_id)):
			_live(b, flock(b))


func flock(b: Building) -> Flock:
	if b.flock == null:
		b.flock = Flock.new()
	return b.flock


## As many hens as wanted, with a rooster and three chicks, at once (the performance test).
func settle(b: Building) -> void:
	var f := flock(b)
	while f.hens.size() < f.limit:
		f.add(f.hens.size() % 3, f.hens.is_empty(), _sim.tick - GROW_TICKS * 2)
	for i: int in 3:
		f.add(i, false, _sim.tick)
	f.crate = Flock.Crate.NONE


## Too many eggs wait at the coop.
static func full(b: Building) -> bool:
	return b.output.get(EGGS, 0) >= ProductionSystem.MIN_BUFFER * 2


## The player says how many grown birds to keep.
func set_limit(building_id: int, limit: int) -> void:
	var b: Building = _sim.buildings.buildings.get(building_id)
	if b == null or not keeps(_sim.building_defs.get(b.def_id)):
		_sim.events.command_failed.emit("Tu nie mieszkają kury")
		return
	flock(b).limit = clampi(limit, LEAST, MOST)


func has_grain(f: Flock) -> bool:
	return _sim.tick < f.fed_until


## Eggs per hundred hens and day now.
func laying(f: Flock) -> int:
	return LAYING[(0 if has_grain(f) else 1) + (2 if _sim.calendar.season(_sim.tick) == 3 else 0)]


# --- the birds ----------------------------------------------------------------------------------------------

func _live(b: Building, f: Flock) -> void:
	var tick := _sim.tick
	if f.chore != Flock.Chore.NONE and tick > f.chore_until + EVERY:
		f.chore = Flock.Chore.NONE  # whoever did it works somewhere else now
	if f.hens.is_empty():
		_first(f, _sim.routine.door_cell(b))
		return
	var n := f.count(tick)
	var minute := _sim.calendar.minute_of_day(tick)
	if minute >= DAY_FROM and minute < DAY_TO and f.eggs < NEST_ROOM:
		f.lay += n.x * laying(f)
		@warning_ignore("integer_division")
		var one := (DAY_TO - DAY_FROM) / EVERY * 100
		if f.lay >= one:
			f.lay -= one
			f.eggs += 1
	if f.brood and tick >= f.brood_until:
		_hatch(f)
	elif f.brood == 0 and tick >= f.next_brood and _sim.calendar.season(tick) != 3 and n.y and n.x > 1 and f.eggs >= 2:
		var room := f.limit + SPARE - f.hens.size()
		if room >= 2:
			f.brood = mini(mini(f.eggs, room), _sim.rng.randi_range(2, 4))
			f.eggs -= f.brood
			f.brood_until = tick + BROOD_TICKS


func _hatch(f: Flock) -> void:
	for i: int in f.brood:
		f.add(_sim.rng.randi_range(0, 2), _sim.rng.randi_range(0, 3) == 0, _sim.tick)
	f.brood = 0
	f.next_brood = _sim.tick + (1 if f.hens.size() < f.limit else 5) * GameCalendar.MINUTES_PER_DAY
	_once(&"first_chicks")


## Something the chronicle tells only once.
func _once(kind: StringName) -> void:
	if not _told.has(kind):
		_told[kind] = true
		_sim.chronicle.add(kind)


## Grown birds nobody wants to keep: roosters beyond the first one, then the oldest hens.
func surplus(f: Flock) -> Array[Flock.Hen]:
	var hens: Array[Flock.Hen] = []
	var roosters: Array[Flock.Hen] = []
	for h: Flock.Hen in f.hens:
		if f.grown(h, _sim.tick):
			(roosters if h.rooster else hens).append(h)
	var older := func(a: Flock.Hen, b: Flock.Hen) -> bool: return a.hatched < b.hatched or a.hatched == b.hatched and a.id < b.id
	hens.sort_custom(older)
	roosters.sort_custom(older)
	var out: Array[Flock.Hen] = []
	while roosters.size() > 1:
		out.append(roosters.pop_front())
	while hens.size() > 2 and hens.size() + roosters.size() > f.limit:
		out.append(hens.pop_front())
	return out


# --- the first ones -----------------------------------------------------------------------------------------

func _first(f: Flock, door: int) -> void:
	var harbour := _sim.harbour
	match f.crate:
		Flock.Crate.NONE:
			if harbour.berth():
				f.crate = Flock.Crate.AT_SEA
				harbour.hurry()
			else:
				_put_down(f, _sim.logistics.store_near(door))
		Flock.Crate.AT_SEA:
			if harbour.berth() == null:
				_put_down(f, _sim.logistics.store_near(door))
			elif harbour.moored() and _sim.tick >= harbour.ship.moor_tick + HarbourSystem.PLANK_TICKS + 20:
				_put_down(f, _sim.region.index(harbour.berth().foot.x, harbour.berth().foot.y))
				_sim.chronicle.add(&"hens_landed", [harbour.ship.name])
		Flock.Crate.CARRIED:
			for c: Citizen in _sim.population.citizens.values():
				if c.basket and c.basket_good == CRATE and c.workplace_id and _sim.buildings.buildings[c.workplace_id].flock == f:
					return
			f.crate = Flock.Crate.NONE  # whoever carried it works somewhere else now


func _put_down(f: Flock, cell: int) -> void:
	f.crate = Flock.Crate.WAITING
	f.crate_cell = cell
	if cell == _sim.routine.campfire:
		# beside the fire, not in it: nobody asked for broth
		var at := Walk.centre(cell, _sim.region.size)
		var near := _sim.paths.nearest_free(floori(at.x) + 2, floori(at.y) + 2, 4)
		f.crate_cell = near if near >= 0 else cell


func _open_crate(f: Flock) -> void:
	f.crate = Flock.Crate.NONE
	f.crate_cell = -1
	var long_ago := _sim.tick - GROW_TICKS - GameCalendar.MINUTES_PER_DAY
	f.add(1, true, long_ago)
	for look: int in [0, 1, 1, 2]:
		f.add(look, false, long_ago)
	f.next_brood = _sim.tick + GameCalendar.MINUTES_PER_DAY
	_once(&"first_hens")


# --- the keeper ---------------------------------------------------------------------------------------------

## The next thing the keeper does. False when there is nothing to do for the hens now.
func next(c: Citizen, coop: Building, left: int) -> bool:
	var f := flock(coop)
	var door := _sim.routine.door_cell(coop)
	if c.basket and c.basket_good == CRATE:
		if c.cell != door:
			_sim.routine.stay(c, Citizen.Act.GATHER, door, 1, coop.id)
			return true
		c.basket = 0
		c.basket_good = &""
		_open_crate(f)
	if f.crate == Flock.Crate.WAITING and left > 60:
		if c.cell != f.crate_cell:
			_sim.routine.stay(c, Citizen.Act.GATHER, f.crate_cell, 1, coop.id)
			return true
		f.crate = Flock.Crate.CARRIED
		c.basket = 1
		c.basket_good = CRATE
		_sim.routine.stay(c, Citizen.Act.GATHER, door, 1, coop.id)
		return true
	if c.cell == door and f.chore != Flock.Chore.NONE and _sim.tick >= f.chore_until:
		_done(coop, f)
	var chore := _due(coop, f)
	if chore == Flock.Chore.NONE:
		return false
	if c.cell != door:
		_sim.routine.stay(c, Citizen.Act.WORK, door, 1, coop.id)
		return true
	var ticks: int = {Flock.Chore.FEED: 22, Flock.Chore.COLLECT: 10 + 2 * f.eggs, Flock.Chore.TIDY: 35, Flock.Chore.CLOSE: 25}[chore]
	f.chore = chore
	f.chore_from = _sim.tick
	f.chore_until = _sim.tick + ticks
	_sim.routine.stay(c, Citizen.Act.WORK, door, ticks, coop.id)
	return true


func _slot() -> int:
	return _sim.calendar.day(_sim.tick) * 2 + (1 if _sim.calendar.minute_of_day(_sim.tick) >= NOON else 0)


func _due(coop: Building, f: Flock) -> Flock.Chore:
	if f.hens.is_empty() or coop.paused:
		return Flock.Chore.NONE
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var day := _sim.calendar.day(_sim.tick)
	if minute >= CLOSING:
		return Flock.Chore.COLLECT if f.eggs and not full(coop) else Flock.Chore.CLOSE if f.closed_day < day else Flock.Chore.NONE
	if f.fed_slot < _slot() and coop.input.get(GRAIN, 0) > 0:
		return Flock.Chore.FEED
	if f.eggs >= ENOUGH_EGGS and not full(coop):
		return Flock.Chore.COLLECT
	return Flock.Chore.TIDY if f.tidied_day < day and minute >= 8 * 60 else Flock.Chore.NONE


func _done(coop: Building, f: Flock) -> void:
	var day := _sim.calendar.day(_sim.tick)
	match f.chore:
		Flock.Chore.FEED:
			var n := f.count(_sim.tick)
			var grain := mini(ceili((n.x + n.y) / float(BIRDS_PER_GRAIN)), coop.input.get(GRAIN, 0))
			coop.input[GRAIN] = coop.input.get(GRAIN, 0) - grain
			f.fed_slot = _slot()
			f.fed_until = _sim.tick + 13 * 60
		Flock.Chore.COLLECT:
			coop.output[EGGS] = coop.output.get(EGGS, 0) + f.eggs
			if f.eggs:
				_once(&"first_eggs")
			f.eggs = 0
		Flock.Chore.TIDY:
			f.tidied_day = day
		Flock.Chore.CLOSE:
			f.closed_day = day
			for h: Flock.Hen in surplus(f):
				f.hens.erase(h)
				coop.output[MEAT] = coop.output.get(MEAT, 0) + MEAT_PER_BIRD
	f.chore = Flock.Chore.NONE


func to_dict() -> Dictionary:
	return {"told": _told.keys()}


func from_dict(d: Dictionary) -> void:
	_told.clear()
	for kind: Variant in d.get("told", []):
		_told[StringName(kind)] = true
