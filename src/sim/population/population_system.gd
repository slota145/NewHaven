class_name PopulationSystem
extends RefCounted
## People and families (docs/ARCHITECTURE.md, section 6; decisions D5, D6, D21).
## - Growing up is planned in the scheduler, not checked daily: child -> adult -> elder. Nobody dies.
## - Every hour families from the camp move into free dwellings.
## - Every evening free adults (a woman and a man from different families) may form a couple, but only when
##   a free dwelling waits for them: no free dwellings = no new families. The couple moves out of their
##   parents' homes.
## - Every evening a family with room in its dwelling may get a child (at most max_children, with a gap), unless
##   it is hungry (FoodSystem).
##   The sex of a newborn leans slightly towards the rarer one, so couples keep forming.
## All randomness comes from the simulation's seeded generator: the same game plays out the same.

const GROW_EVENT := &"citizen_grows"
## Minute of the day when couples form and children are born (21:00, everyone at home).
const EVENING := 21 * 60

var citizens: Dictionary[int, Citizen] = {}
var households: Dictionary[int, Household] = {}
var dwellings: Dictionary[int, Dwelling] = {}
var names: NameList

var _sim: Simulation
var _next_id := 1


func _init(sim: Simulation, p_names: NameList) -> void:
	_sim = sim
	names = p_names if p_names != null else NameList.new()
	sim.on_event(GROW_EVENT, _on_grow)


# --- start of a game ---------------------------------------------------------------------------------

## The settlers of a new game: couples with children, in the camp until houses stand.
func add_settlers(families: int, children: int) -> void:
	_make_families(families, children)
	_sim.chronicle.add(&"founded", [str(families), str(citizens.size()), _sim.setup.settlement_name])


## Settlers from a ship: they go ashore one by one at the cell, from the tick on, and walk to the camp with their
## bundles. Returns how many people came.
func land_settlers(families: int, children: int, cell: int, tick: int, gap: int) -> int:
	var n := 0
	for h: Household in _make_families(families, children):
		for id: int in h.members():
			var c: Citizen = citizens[id]
			c.cell = cell
			c.act = Citizen.Act.ABOARD
			c.bundle = true
			c.until_tick = tick + n * gap
			n += 1
		_sim.events.household_moved.emit(h.id)
	_sim.workforce.mark_changed()
	return n


## One old person without a family, who goes ashore at the cell and lives somewhere else than in a house (KingsVeteran).
func add_guest(older_days: int, cell: int) -> Citizen:
	var b := _sim.balance
	var c := _new_citizen(_sim.rng.randf() < 0.5, _new_family_name(), _sim.tick - (b.childhood_days + b.adulthood_days + older_days) * GameCalendar.MINUTES_PER_DAY)
	c.cell = cell
	c.act = Citizen.Act.ABOARD
	c.bundle = true
	c.until_tick = _sim.tick + 4
	return c


## A family leaves for good, with everything about it as data.
func take_family(id: int) -> Dictionary:
	var h: Household = households.get(id)
	if h == null:
		return {}
	var people: Array = []
	for one: int in h.members():
		people.append(citizens[one].to_dict())
		citizens.erase(one)
		_sim.feast.guests.erase(one)
	if h.dwelling_id and dwellings.has(h.dwelling_id):
		dwellings[h.dwelling_id].household_id = 0
	households.erase(id)
	_sim.routine.tents.erase(id)
	_sim.workforce.mark_changed()
	_sim.events.household_moved.emit(id)
	return {"family": h.to_dict(), "people": people}


## A family from another settlement goes ashore at the cell and carries its bundles to the camp.
func add_family(d: Dictionary, cell: int, tick: int, gap: int) -> Household:
	var h := Household.from_dict(d["family"])
	h.id = _take_id()
	h.dwelling_id = 0
	h.larder = 0
	h.hungry_days = 0
	var ids: Dictionary[int, int] = {0: 0}
	var people: Array[Citizen] = []
	for one: Dictionary in d["people"]:
		var c := Citizen.from_dict(one)
		ids[c.id] = _take_id()
		people.append(c)
	for c: Citizen in people:
		c.id = ids[c.id]
		c.mother_id = ids.get(c.mother_id, 0)
		c.father_id = ids.get(c.father_id, 0)
		c.partner_id = ids.get(c.partner_id, 0)
		c.household_id = h.id
		c.workplace_id = 0
		c.building_id = 0
		c.walk = null
		c.cell = cell
		c.act = Citizen.Act.STROLL
		c.bundle = true
		c.until_tick = tick + people.find(c) * gap
		citizens[c.id] = c
		_plan_growth(c)
	h.man_id = ids.get(h.man_id, 0)
	h.woman_id = ids.get(h.woman_id, 0)
	for i: int in h.children.size():
		h.children[i] = ids[h.children[i]]
	households[h.id] = h
	_sim.workforce.mark_changed()
	_sim.events.household_moved.emit(h.id)
	return h


func _make_families(families: int, children: int) -> Array[Household]:
	var day := GameCalendar.MINUTES_PER_DAY
	var b := _sim.balance
	var list: Array[Household] = []
	for i: int in families:
		var family := _new_family_name()
		var man := _new_citizen(false, family, _sim.tick - _rand_range((b.childhood_days + 3) * day,
			(b.childhood_days + 14) * day))
		var woman := _new_citizen(true, family, _sim.tick - _rand_range((b.childhood_days + 2) * day,
			(b.childhood_days + 12) * day))
		woman.maiden_name = _new_family_name()
		var h := _new_household(man, woman)
		list.append(h)
	for i: int in children:
		if list.is_empty():
			break
		var h := list[i % list.size()]
		_new_child(h, _sim.tick - _rand_range(0, (b.childhood_days - 1) * day))
	return list


# --- each tick -------------------------------------------------------------------------------------------

func step() -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute % 60 == 0:
		_move_in_homeless()
	if minute == EVENING:
		_form_couples()
		_births()


# --- dwellings (called by the building system) -------------------------------------------------------

func on_building_completed(b: Building, def: BuildingDef) -> void:
	for capacity: int in def.dwellings:
		var w := Dwelling.new()
		w.id = _take_id()
		w.building_id = b.id
		w.capacity = capacity
		dwellings[w.id] = w
	if def.bricks and not _sim.buildings.buildings.values().any(func(o: Building) -> bool: return o != b and o.done and o.def_id == b.def_id):
		_sim.chronicle.add(&"first_town_house", [])


func on_building_removed(b: Building) -> void:
	for id: int in dwellings.keys():
		var w: Dwelling = dwellings[id]
		if w.building_id != b.id:
			continue
		if w.household_id:
			var h: Household = households[w.household_id]
			h.dwelling_id = 0
			_sim.routine.on_household_moved(h)
			_sim.chronicle.add(&"to_camp", [h.family_name])
			_sim.events.household_moved.emit(h.id)
		dwellings.erase(id)


## Dwellings of a building (for the info panel).
func dwellings_of(building_id: int) -> Array[Dwelling]:
	var out: Array[Dwelling] = []
	for id: int in dwellings:
		if dwellings[id].building_id == building_id:
			out.append(dwellings[id])
	return out


# --- numbers for the UI and tests --------------------------------------------------------------------

func count(stage: int = -1) -> int:
	if stage < 0:
		return citizens.size()
	var n := 0
	for id: int in citizens:
		if citizens[id].stage == stage:
			n += 1
	return n


func homeless() -> Array[Household]:
	var out: Array[Household] = []
	for id: int in households:
		if households[id].dwelling_id == 0:
			out.append(households[id])
	return out


func free_dwellings() -> Array[Dwelling]:
	var out: Array[Dwelling] = []
	for id: int in dwellings:
		if dwellings[id].household_id == 0:
			out.append(dwellings[id])
	return out


## The building a person lives in (null = the camp).
func home_of(c: Citizen) -> Building:
	var h: Household = households.get(c.household_id)
	if h == null or h.dwelling_id == 0:
		return null
	return _sim.buildings.buildings.get(dwellings[h.dwelling_id].building_id)


## Places in all dwellings and how many are taken.
func places() -> Vector2i:
	var total := 0
	var used := 0
	for id: int in dwellings:
		total += dwellings[id].capacity
		if dwellings[id].household_id:
			used += households[dwellings[id].household_id].size()
	return Vector2i(used, total)


# --- the rules -------------------------------------------------------------------------------------------

func _move_in_homeless() -> void:
	for h: Household in homeless():
		var best: Dwelling = null
		for w: Dwelling in free_dwellings():
			# the smallest dwelling the family fits in; if none fits, the biggest one
			var fits := w.capacity >= h.size()
			var best_fits := best != null and best.capacity >= h.size()
			if best == null or (fits and not best_fits) or (fits and w.capacity < best.capacity) \
					or (not fits and not best_fits and w.capacity > best.capacity):
				best = w
		if best == null:
			return
		_move(h, best)
		_sim.chronicle.add(&"moved_in", [h.family_name])


func _form_couples() -> void:
	var b := _sim.balance
	var women: Array[Citizen] = []
	var men: Array[Citizen] = []
	for id: int in citizens:
		var c: Citizen = citizens[id]
		if c.stage != Citizen.Stage.CHILD and c.partner_id == 0 and not _sim.explorers.moving(c) and not _sim.garrison.veteran.is_one(c):
			(women if c.female else men).append(c)
	for woman: Citizen in women:
		var free := free_dwellings().size() - homeless().size()
		if free <= 0 or men.is_empty():
			return
		if _sim.rng.randf() >= b.pairing_chance:
			continue
		var candidates: Array[Citizen] = []
		for man: Citizen in men:
			if man.household_id != woman.household_id:  # never brother and sister
				candidates.append(man)
		if candidates.is_empty():
			continue
		var man: Citizen = candidates[_sim.rng.randi_range(0, candidates.size() - 1)]
		men.erase(man)
		_leave_home(man)
		_leave_home(woman)
		woman.maiden_name = woman.family_name
		woman.family_name = man.family_name
		var h := _new_household(man, woman)
		_sim.chronicle.add(&"couple", [man.full_name(), "%s (z d. %s)" % [woman.given_name, woman.maiden_name]])
		_sim.events.couple_formed.emit(h.id)
		var best: Dwelling = null
		for w: Dwelling in free_dwellings():
			if best == null or w.capacity > best.capacity:
				best = w
		_move(h, best)


func _births() -> void:
	var b := _sim.balance
	var min_gap := b.birth_gap_days * GameCalendar.MINUTES_PER_DAY
	for id: int in households.keys():
		var h: Household = households[id]
		if h.dwelling_id == 0 or not h.man_id or not h.woman_id or h.born >= b.max_children \
				or h.hungry_days > 0 or _sim.explorers.moving(citizens[h.woman_id]):
			continue
		var w: Dwelling = dwellings[h.dwelling_id]
		if h.size() >= w.capacity or _sim.tick - h.last_birth_tick < min_gap:
			continue
		if _sim.rng.randf() >= b.birth_chance:
			continue
		var child := _new_child(h, _sim.tick)
		_sim.chronicle.add(&"born_girl" if child.female else &"born_boy",
			[child.full_name(), citizens[h.woman_id].given_name, citizens[h.man_id].given_name])
		_sim.events.citizen_born.emit(child.id)


func _on_grow(event: Dictionary) -> void:
	var c: Citizen = citizens.get(int(event["data"]["id"]))
	if c == null:
		return
	if c.stage == Citizen.Stage.CHILD:
		c.stage = Citizen.Stage.ADULT
		_sim.scheduler.schedule(c.birth_tick + (_sim.balance.childhood_days + _sim.balance.adulthood_days)
			* GameCalendar.MINUTES_PER_DAY, GROW_EVENT, {"id": c.id})
		_sim.chronicle.add(&"grew_up_f" if c.female else &"grew_up_m", [c.full_name()])
		_sim.workforce.mark_changed()
		_sim.events.citizen_grew_up.emit(c.id)
	elif c.stage == Citizen.Stage.ADULT:
		c.stage = Citizen.Stage.ELDER


# --- helpers ----------------------------------------------------------------------------------------------

func _move(h: Household, w: Dwelling) -> void:
	if h.dwelling_id and dwellings.has(h.dwelling_id):
		dwellings[h.dwelling_id].household_id = 0
	h.dwelling_id = w.id
	h.settled_tick = _sim.tick
	w.household_id = h.id
	_sim.routine.on_household_moved(h)
	_sim.events.household_moved.emit(h.id)


## A grown child leaves the parents' household (to form a couple).
func _leave_home(c: Citizen) -> void:
	var home: Household = households.get(c.household_id)
	if home:
		home.children.erase(c.id)


func _new_household(man: Citizen, woman: Citizen) -> Household:
	var h := Household.new()
	h.id = _take_id()
	h.man_id = man.id
	h.woman_id = woman.id
	h.family_name = man.family_name
	h.formed_tick = _sim.tick
	man.partner_id = woman.id
	woman.partner_id = man.id
	man.household_id = h.id
	woman.household_id = h.id
	households[h.id] = h
	return h


func _new_child(h: Household, birth_tick: int) -> Citizen:
	var female := _sim.rng.randf() < _female_share()
	var c := _new_citizen(female, h.family_name, birth_tick)
	c.mother_id = h.woman_id
	c.father_id = h.man_id
	c.household_id = h.id
	h.children.append(c.id)
	h.born += 1
	h.last_birth_tick = maxi(h.last_birth_tick, birth_tick)
	# avoid two siblings with the same name
	for other: int in h.children:
		if other != c.id and citizens[other].given_name == c.given_name:
			c.given_name = _pick(names.female if female else names.male)
	return c


## Creates a person; adults and elders get their stage at once, the next step is planned.
func _new_citizen(female: bool, family: String, birth_tick: int) -> Citizen:
	var c := Citizen.new()
	c.id = _take_id()
	c.female = female
	c.given_name = _pick(names.female if female else names.male)
	c.family_name = family
	c.birth_tick = birth_tick
	c.appearance_seed = _sim.rng.randi()
	citizens[c.id] = c
	_plan_growth(c)
	return c


func _plan_growth(c: Citizen) -> void:
	var birth_tick := c.birth_tick
	var day := GameCalendar.MINUTES_PER_DAY
	var adult_at := birth_tick + _sim.balance.childhood_days * day
	var elder_at := adult_at + _sim.balance.adulthood_days * day
	if _sim.tick >= elder_at:
		c.stage = Citizen.Stage.ELDER
	elif _sim.tick >= adult_at:
		c.stage = Citizen.Stage.ADULT
		_sim.scheduler.schedule(elder_at, GROW_EVENT, {"id": c.id})
	else:
		_sim.scheduler.schedule(adult_at, GROW_EVENT, {"id": c.id})


func _female_share() -> float:
	var women := 0
	for id: int in citizens:
		if citizens[id].female:
			women += 1
	var men := citizens.size() - women
	return clampf(0.5 + 0.1 * (men - women), 0.2, 0.8)


func _new_family_name() -> String:
	return _pick(names.family) if not names.family.is_empty() else "Nowak"


func _pick(list: Array[String]) -> String:
	return list[_sim.rng.randi_range(0, list.size() - 1)] if not list.is_empty() else "?"


func _rand_range(lo: int, hi: int) -> int:
	return _sim.rng.randi_range(lo, maxi(lo, hi))


func _take_id() -> int:
	_next_id += 1
	return _next_id - 1


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var c: Array = []
	for id: int in citizens:
		c.append(citizens[id].to_dict())
	var h: Array = []
	for id: int in households:
		h.append(households[id].to_dict())
	var w: Array = []
	for id: int in dwellings:
		w.append(dwellings[id].to_dict())
	return {"next_id": _next_id, "citizens": c, "households": h, "dwellings": w}


func from_dict(d: Dictionary) -> void:
	citizens.clear()
	households.clear()
	dwellings.clear()
	_next_id = int(d.get("next_id", 1))
	for e: Dictionary in d.get("citizens", []):
		var c := Citizen.from_dict(e)
		citizens[c.id] = c
	for e: Dictionary in d.get("households", []):
		var h := Household.from_dict(e)
		households[h.id] = h
	for e: Dictionary in d.get("dwellings", []):
		var w := Dwelling.from_dict(e)
		dwellings[w.id] = w
