class_name Shepherding
extends RefCounted
## Sheep on a pasture the player draws: the more land, the more of them. In the warm seasons they live on grass, in winter on
## the hay the shepherd made in summer and autumn; without it they do not die, but give less wool and have no lambs.
## They are shorn in spring and in autumn, and the wool counts when it has been gathered. Lambs grow up in some days, and only
## sheep beyond what the player wants to keep become meat, in the evening and out of sight; a ram and two ewes always stay.
## The shepherd also carries dung to fields and gardens nearby, which then give more.
## The first ones come by ship, walk down the gangway and follow the shepherd home; without a harbour a wandering shepherd
## leaves them at the settlement.

const HARVEST := &"sheep"
const WOOL := &"wool"
const MEAT := &"meat"
## What the shepherd has "in the basket" while leading the first sheep, and on the way to a field (no goods).
const LEADS := &"sheep"
const DUNG := &"dung"
const DAY := GameCalendar.MINUTES_PER_DAY
const LEAST := 3
const MOST := 20
## Land for one sheep (m²).
const LAND := 12
const GROW_TICKS := 8 * DAY
## Lambs beyond the wanted number that may still be born.
const SPARE := 2
## A ewe has lambs again after so long; between two births in a herd.
const EWE_RESTS := 10 * DAY
const LAMB_GAP := 2 * DAY
## Wool is ready to be shorn; sooner only when the season for it is about to end.
const FLEECE := 10 * DAY
const SHORT_FLEECE := 6 * DAY
const WOOL_PER_SHEEP := 2
const MEAT_PER_SHEEP := 8
const HAY_PER_MOWING := 8
## Portions for each wanted sheep: the winter and a little more.
const HAY_DAYS := 7
## Citizen.basket while the dung is being spread.
const SPREADS := 2
const DUNG_LOAD := 1800
const DUNG_REACH := 45.0
## To a powder mill one goes further: it has to stand far from everything.
const MILL_REACH := 100.0
const EVERY := 10
const CLOSING := 19 * 60 + 10
const LAST_HAUL := 18 * 60 + 20
const NOON := 13 * 60
const TICKS: Dictionary[FarmHerd.Chore, int] = {FarmHerd.Chore.WATER: 20, FarmHerd.Chore.HAY: 26, FarmHerd.Chore.MOW: 46, FarmHerd.Chore.SHEAR: 36,
	FarmHerd.Chore.WATCH: 45, FarmHerd.Chore.RAKE: 18, FarmHerd.Chore.CLOSE: 24}
const SPREAD_TICKS := 14

## What this one keeps, and what the chronicle says when they step off the ship, are left here by somebody, are at home.
var kind := HARVEST
var tells: Array[StringName] = [&"sheep_landed", &"sheep_left", &"first_sheep"]
## The status of the building until they are at home.
var awaited := ProductionSystem.Status.NO_SHEEP
## What the chronicle has told already.
var _told: Dictionary[StringName, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


static func keeps(def: BuildingDef) -> bool:
	return def != null and def.harvest == HARVEST


## Sheep there is land for (any herd: most).
@warning_ignore("integer_division")
static func room(cells: int) -> int:
	return clampi(cells / LAND, LEAST, MOST)


func most(cells: int) -> int:
	return room(cells)


func grow_ticks() -> int:
	return GROW_TICKS


func step() -> void:
	if _sim.tick % EVERY:
		return
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if b.done and def and def.harvest == kind:
			_live(b, herd(b))


func herd(b: Building) -> FarmHerd:
	if b.herd == null:
		b.herd = FarmHerd.new()
		b.herd.limit = most(b.cells.size())
		b.herd.grow = grow_ticks()
	return b.herd


static func full(b: Building) -> bool:
	return b.output.get(WOOL, 0) >= ProductionSystem.MIN_BUFFER * 2


## So much waits to be fetched that the work stops.
func stuffed(b: Building) -> bool:
	return full(b)


## Portions of hay from one mowing.
func _mown() -> int:
	return HAY_PER_MOWING


func set_limit(building_id: int, limit: int) -> void:
	var b: Building = _sim.buildings.buildings[building_id]
	herd(b).limit = clampi(limit, LEAST, most(b.cells.size()))


func _season() -> int:
	return _sim.calendar.season(_sim.tick)


## In winter, with nothing in the rack.
func hungry(h: FarmHerd) -> bool:
	return _season() == 3 and _sim.tick >= h.fed_until and _sim.calendar.minute_of_day(_sim.tick) >= 10 * 60


static func hay_wanted(h: FarmHerd) -> int:
	return (h.limit + h.guests) * HAY_DAYS


# --- the sheep ----------------------------------------------------------------------------------------------

func _live(b: Building, h: FarmHerd) -> void:
	var tick := _sim.tick
	if h.chore != FarmHerd.Chore.NONE and tick > h.chore_until + EVERY:
		h.chore = FarmHerd.Chore.NONE  # whoever did it works somewhere else now
	if h.coming != FarmHerd.Coming.HOME:
		_first(b, h)
		return
	_grow(b, h)


func _grow(_b: Building, h: FarmHerd) -> void:
	var tick := _sim.tick
	var hunger := hungry(h)
	var n := h.count(tick)
	for s: FarmHerd.Sheep in h.sheep:
		s.wool = mini(s.wool + EVERY, FLEECE)
		s.thin = s.thin or hunger
	h.dung = mini(h.dung + n.x + n.y, DUNG_LOAD)
	if tick >= h.next_lamb and _season() != 3 and n.y and h.sheep.size() < h.limit + SPARE:
		_lamb(h)


func _lamb(h: FarmHerd) -> void:
	for s: FarmHerd.Sheep in h.sheep:
		if s.ram or not h.grown(s, _sim.tick) or _sim.tick - s.last_lamb < EWE_RESTS:
			continue
		s.last_lamb = _sim.tick
		h.next_lamb = _sim.tick + LAMB_GAP
		for i: int in 2 if _sim.rng.randi_range(0, 3) == 0 else 1:
			h.add(_sim.rng.randi_range(0, 2) == 0, _sim.tick, 0, s.id)
		_once(&"first_lamb")
		return


## Something the chronicle tells only once.
func _once(kind: StringName) -> void:
	if not _told.has(kind):
		_told[kind] = true
		_sim.chronicle.add(kind)


## Grown sheep nobody wants to keep: rams beyond the first one, then the oldest ewes.
func surplus(h: FarmHerd) -> Array[FarmHerd.Sheep]:
	var ewes: Array[FarmHerd.Sheep] = []
	var rams: Array[FarmHerd.Sheep] = []
	for s: FarmHerd.Sheep in h.sheep:
		if h.grown(s, _sim.tick):
			(rams if s.ram else ewes).append(s)
	var older := func(a: FarmHerd.Sheep, b: FarmHerd.Sheep) -> bool: return a.born < b.born or a.born == b.born and a.id < b.id
	ewes.sort_custom(older)
	rams.sort_custom(older)
	var out: Array[FarmHerd.Sheep] = []
	while rams.size() > 1:
		out.append(rams.pop_front())
	while ewes.size() > 2 and ewes.size() + rams.size() > h.limit:
		out.append(ewes.pop_front())
	return out


## The next sheep to shear, the one with the longest wool (null = none now).
func to_shear(h: FarmHerd) -> FarmHerd.Sheep:
	if _season() not in [0, 2]:
		return null
	var ends := _sim.calendar.day_of_season(_sim.tick) >= _sim.calendar.days_per_season - 2
	var best: FarmHerd.Sheep = null
	for s: FarmHerd.Sheep in h.sheep:
		if h.grown(s, _sim.tick) and s.wool >= (SHORT_FLEECE if ends else FLEECE) and (best == null or s.wool > best.wool):
			best = s
	return best


# --- the first ones -----------------------------------------------------------------------------------------

func _first(b: Building, h: FarmHerd) -> void:
	var harbour := _sim.harbour
	match h.coming:
		FarmHerd.Coming.NONE:
			if harbour.berth():
				h.coming = FarmHerd.Coming.AT_SEA
				harbour.hurry()
			else:
				_stray(b, h)
		FarmHerd.Coming.AT_SEA:
			if harbour.berth() == null:
				_stray(b, h)
			elif _others(h, FarmHerd.Coming.LANDING):
				return  # one herd after the other
			elif harbour.moored() and _sim.tick >= harbour.ship.moor_tick + HarbourSystem.PLANK_TICKS + EVERY:
				h.land_tick = _sim.tick + HarbourSystem.PERSON_TICKS * 2
				for c: Citizen in _sim.population.citizens.values():
					if c.act == Citizen.Act.ABOARD:
						h.land_tick = maxi(h.land_tick, c.until_tick + HarbourSystem.PERSON_TICKS * 2)  # people first
				h.cell = _sim.region.index(harbour.berth().foot.x, harbour.berth().foot.y)
				if _others(h, FarmHerd.Coming.WAITING):
					var beside := _sim.paths.nearest_free(harbour.berth().foot.x + 3, harbour.berth().foot.y, 5)
					h.cell = beside if beside >= 0 else h.cell
				h.coming = FarmHerd.Coming.LANDING
				_buy(h)
				_sim.chronicle.add(tells[0], [harbour.ship.name])
		FarmHerd.Coming.LANDING:
			if _sim.tick >= h.land_tick + h.sheep.size() * HarbourSystem.PERSON_TICKS:
				h.coming = FarmHerd.Coming.WAITING
		FarmHerd.Coming.LED:
			for c: Citizen in _sim.population.citizens.values():
				if c.basket and c.basket_good == LEADS and c.workplace_id == b.id:
					h.cell = _sim.routine.cell_now(c)
					return
			h.coming = FarmHerd.Coming.WAITING  # the shepherd works somewhere else now: they stay where they are


## Whether another herd is just at this.
func _others(h: FarmHerd, coming: FarmHerd.Coming) -> bool:
	for b: Building in _sim.buildings.buildings.values():
		if b.herd and b.herd != h and b.herd.coming == coming:
			return true
	return false


## No ship can come: somebody passing by leaves them near the store.
func _stray(b: Building, h: FarmHerd) -> void:
	h.coming = FarmHerd.Coming.WAITING
	var at := Walk.centre(_sim.logistics.store_near(_sim.routine.door_cell(b)), _sim.region.size)
	var near := _sim.paths.nearest_free(floori(at.x) + 3, floori(at.y) + 3, 5)
	h.cell = near if near >= 0 else _sim.routine.door_cell(b)
	_buy(h)
	_sim.chronicle.add(tells[1])


func _buy(h: FarmHerd) -> void:
	h.add(true, _sim.tick - GROW_TICKS * 2, FLEECE)
	for i: int in 3:
		h.add(false, _sim.tick - GROW_TICKS * 2, FLEECE)
	h.next_lamb = _sim.tick + 36 * 60
	h.hay = 4 * HAY_DAYS  # for the first winter, in case it is near


## The whole herd is here at once, grown and with two young ones (the performance test and the screenshots).
func settle(b: Building) -> void:
	var h := herd(b)
	if h.sheep.is_empty():
		_buy(h)
	var old := _sim.tick - h.grow * 2
	while h.count(_sim.tick).x + h.count(_sim.tick).y < h.limit:
		h.add(false, old, FLEECE)
	for i: int in SPARE:
		h.add(i == 0, _sim.tick, 0, h.sheep[mini(1 + i, h.sheep.size() - 1)].id)
	h.next_lamb = _sim.tick + h.grow
	h.hay = maxi(h.hay, hay_wanted(h))
	h.coming = FarmHerd.Coming.HOME


# --- the shepherd -------------------------------------------------------------------------------------------

## The next thing the shepherd does. False when there is nothing to do for the sheep now.
func next(c: Citizen, b: Building, left: int) -> bool:
	var h := herd(b)
	var door := _sim.routine.door_cell(b)
	if c.basket and c.basket_good == LEADS:
		if c.cell != door:
			_sim.routine.stay(c, Citizen.Act.GATHER, door, 1, b.id)
			return true
		_empty_hands(c)
		h.coming = FarmHerd.Coming.HOME
		h.cell = -1
		_once(tells[2])
	elif c.basket and c.basket_good == DUNG:
		var mill := _sim.powder.mill_at(c.cell)
		if mill:
			_sim.powder.bring_dung(mill)
		var field := field_at(c.cell)
		if field and c.basket == 1:
			c.basket = SPREADS
			_sim.routine.stay(c, Citizen.Act.GATHER, c.cell, SPREAD_TICKS, b.id)
			return true
		if field:
			field.manured = true
			_once(&"first_dung")
		_empty_hands(c)
	if h.coming == FarmHerd.Coming.WAITING and left > 60:
		if c.cell != h.cell:
			_sim.routine.stay(c, Citizen.Act.GATHER, h.cell, 6, b.id)
			return true
		h.coming = FarmHerd.Coming.LED
		c.basket = 1
		c.basket_good = LEADS
		_sim.routine.stay(c, Citizen.Act.GATHER, door, 1, b.id)
		return true
	if c.cell == door and h.chore != FarmHerd.Chore.NONE and _sim.tick >= h.chore_until:
		var was := h.chore
		_done(b, h)
		if was == FarmHerd.Chore.RAKE and _carry_dung(c, b, h):
			return true
	if _errand(c, b, h, left):
		return true
	var chore := _due(b, h, left)
	if chore == FarmHerd.Chore.NONE:
		return false
	if c.cell != door:
		_sim.routine.stay(c, Citizen.Act.WORK, door, 1, b.id)
		return true
	h.chore = chore
	h.chore_from = _sim.tick
	h.chore_until = _sim.tick + _ticks(chore)
	h.target = _target(h, chore)
	_sim.routine.stay(c, Citizen.Act.WORK, door, _ticks(chore), b.id)
	return true


## Something to fetch first.
func _errand(_c: Citizen, _b: Building, _h: FarmHerd, _left: int) -> bool:
	return false


## The animal this is done to (id).
func _target(h: FarmHerd, chore: FarmHerd.Chore) -> int:
	return to_shear(h).id if chore == FarmHerd.Chore.SHEAR else 0


func _ticks(chore: FarmHerd.Chore) -> int:
	return TICKS[chore]


func _empty_hands(c: Citizen) -> void:
	c.basket = 0
	c.basket_good = &""


func _due(b: Building, h: FarmHerd, left: int) -> FarmHerd.Chore:
	if h.coming != FarmHerd.Coming.HOME or b.paused:
		return FarmHerd.Chore.NONE
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var day := _sim.calendar.day(_sim.tick)
	if minute >= CLOSING:
		return FarmHerd.Chore.CLOSE if h.closed_day < day else FarmHerd.Chore.NONE
	if _season() == 3 and h.hay > 0 and h.fed_slot < _slot():
		return FarmHerd.Chore.HAY
	if h.watered_day < day:
		return FarmHerd.Chore.WATER
	if left > 90 and minute >= 8 * 60 and not full(b) and to_shear(h):
		return FarmHerd.Chore.SHEAR
	if left > 150 and h.dung >= DUNG_LOAD and _field_near(b):
		return FarmHerd.Chore.RAKE
	if left > 90 and minute >= 9 * 60 and _season() in [1, 2] and h.hay < hay_wanted(h):
		return FarmHerd.Chore.MOW
	@warning_ignore("integer_division")
	if h.watch_slot < _sim.tick / 180 and minute >= 9 * 60:
		return FarmHerd.Chore.WATCH
	return FarmHerd.Chore.NONE


func _slot() -> int:
	return _sim.calendar.day(_sim.tick) * 2 + (1 if _sim.calendar.minute_of_day(_sim.tick) >= NOON else 0)


func _done(b: Building, h: FarmHerd) -> void:
	var day := _sim.calendar.day(_sim.tick)
	match h.chore:
		FarmHerd.Chore.WATER:
			h.watered_day = day
		FarmHerd.Chore.HAY:
			var n := h.count(_sim.tick)
			h.hay = maxi(h.hay - ceili((n.x + n.y + n.z * 0.5) * 0.5), 0)
			h.fed_slot = _slot()
			h.fed_until = _sim.tick + 22 * 60
		FarmHerd.Chore.MOW:
			h.hay = mini(h.hay + _mown(), hay_wanted(h))
		FarmHerd.Chore.SHEAR:
			var s := h.find(h.target)
			if s:
				b.output[WOOL] = b.output.get(WOOL, 0) + _sim.gifts.add(b, WOOL_PER_SHEEP if s.wool >= FLEECE and not s.thin else 1)
				s.wool = 0
				s.thin = false
				h.shorn = s.id
				h.shorn_tick = _sim.tick
				_once(&"first_wool")
			h.target = 0
		FarmHerd.Chore.WATCH:
			@warning_ignore("integer_division")
			h.watch_slot = _sim.tick / 180
		FarmHerd.Chore.CLOSE:
			h.closed_day = day
			_butcher(b, h)
	h.chore = FarmHerd.Chore.NONE


func _butcher(b: Building, h: FarmHerd) -> void:
	for s: FarmHerd.Sheep in surplus(h):
		h.sheep.erase(s)
		b.output[MEAT] = b.output.get(MEAT, 0) + _sim.gifts.add(b, MEAT_PER_SHEEP)


# --- dung for the fields ------------------------------------------------------------------------------------

func _carry_dung(c: Citizen, b: Building, h: FarmHerd) -> bool:
	var field := _field_near(b)
	if field == null:
		return false
	h.dung = 0
	c.basket = 1
	c.basket_good = DUNG
	_sim.routine.stay(c, Citizen.Act.GATHER, _sim.routine.door_cell(field), 1, b.id)
	return true


## A powder mill whose beds need it, or the nearest field or garden not far away that has had none since its last harvest.
func _field_near(b: Building) -> Building:
	var best := _sim.powder.mill_near(b.door(), MILL_REACH)
	if best:
		return best
	var best_way := DUNG_REACH
	for other: Building in _sim.buildings.buildings.values():
		var def: BuildingDef = _sim.building_defs.get(other.def_id)
		if def == null or not def.sown() or not other.done or other.manured:
			continue
		var way := Vector2(other.door()).distance_to(b.door())
		if way < best_way:
			best_way = way
			best = other
	return best


func field_at(cell: int) -> Building:
	for other: Building in _sim.buildings.buildings.values():
		var def: BuildingDef = _sim.building_defs.get(other.def_id)
		if def and def.sown() and other.done and not other.manured and _sim.routine.door_cell(other) == cell:
			return other
	return null


func to_dict() -> Dictionary:
	return {"told": _told.keys()}


func from_dict(d: Dictionary) -> void:
	_told.clear()
	for kind: Variant in d.get("told", []):
		_told[StringName(kind)] = true
