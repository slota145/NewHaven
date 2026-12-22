extends "res://tests/test_base.gd"
## Population (M5): settlers, names and families, growing up, couples only with free dwellings,
## births limited by room and the child limit, the camp, demolished homes, determinism and saving.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_settlers()
	_no_houses()
	_houses()
	_long_run()
	_save_load()


func _sim(families: int = 3, children: int = 2, seed: int = 1234) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = seed
	setup.region_size = 128
	setup.starting_families = families
	setup.starting_children = children
	setup.free_building = true
	setup.starting_goods[&"bread"] = 100000  # food is test_food.gd's subject
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


## Builds finished houses at free spots.
func _houses_of(sim: Simulation, def_id: StringName, count: int) -> Array[int]:
	var out: Array[int] = []
	for z: int in range(0, 120, 3):
		for x: int in range(0, 120, 3):
			if out.size() == count:
				return out
			if sim.buildings.check(def_id, Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				var id := sim.buildings.place(def_id, Vector2i(x, z), 0)
				var b: Building = sim.buildings.buildings[id]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": id}})
				out.append(id)
	return out


func _days(sim: Simulation, days: int) -> void:
	for i: int in days * DAY:
		sim.step()


## Things that must always hold.
func _consistent(sim: Simulation) -> bool:
	var pop := sim.population
	for id: int in pop.households:
		var h: Household = pop.households[id]
		for m: int in h.members():
			if not pop.citizens.has(m) or pop.citizens[m].household_id != h.id:
				return false
		if h.dwelling_id and pop.dwellings[h.dwelling_id].household_id != h.id:
			return false
		if h.born > sim.balance.max_children:
			return false
	var seen: Dictionary[int, bool] = {}
	for id: int in pop.dwellings:
		var w: Dwelling = pop.dwellings[id]
		if w.household_id:
			if seen.has(w.household_id) or pop.households[w.household_id].dwelling_id != w.id:
				return false
			seen[w.household_id] = true
	for id: int in pop.citizens:
		var c: Citizen = pop.citizens[id]
		if not pop.households.has(c.household_id):
			return false
		if c.partner_id and pop.citizens[c.partner_id].partner_id != c.id:
			return false
		if c.partner_id and pop.citizens[c.partner_id].female == c.female:
			return false
	return true


func _settlers() -> void:
	var sim := _sim(3, 2)
	var pop := sim.population
	check(pop.count() == 8 and pop.households.size() == 3, "3 couples and 2 children (%d people)" % pop.count())
	check(pop.count(Citizen.Stage.CHILD) == 2, "2 of them children")
	check(pop.homeless().size() == 3, "without houses they live in the camp")
	var ok := true
	for id: int in pop.citizens:
		var c: Citizen = pop.citizens[id]
		ok = ok and c.given_name != "" and c.family_name != ""
		if c.stage != Citizen.Stage.CHILD:
			ok = ok and c.partner_id != 0
	check(ok, "everyone has a name; the adults are couples")
	check(_consistent(sim), "families are consistent")
	check(not sim.chronicle.entries.is_empty() and sim.chronicle.entries[0]["k"] == "founded", "the chronicle starts")

	# a child grows up exactly after the childhood days
	var child: Citizen = null
	for id: int in pop.citizens:
		if pop.citizens[id].stage == Citizen.Stage.CHILD:
			child = pop.citizens[id]
			break
	var adult_at := child.birth_tick + sim.balance.childhood_days * DAY
	while sim.tick < adult_at - 1:
		sim.step()
	check(child.stage == Citizen.Stage.CHILD, "still a child a minute before")
	sim.step()
	check(child.stage == Citizen.Stage.ADULT, "an adult at the planned tick")
	check(child.household_id == pop.citizens[child.mother_id].household_id, "a grown child lives with the parents")


func _no_houses() -> void:
	var sim := _sim(4, 4)
	var pop := sim.population
	var families := pop.households.size()
	var people := pop.count()
	_days(sim, 30)
	check(pop.households.size() == families, "no free houses: the number of families stays (%d)" % pop.households.size())
	check(pop.count() == people, "and nobody is born in the camp")
	check(pop.count(Citizen.Stage.CHILD) == 0, "but the children grew up")


func _houses() -> void:
	var sim := _sim(2, 0)
	var pop := sim.population
	var houses := _houses_of(sim, &"house_small", 2)
	check(pop.dwellings.size() == 2 and pop.free_dwellings().size() == 2, "a finished house has its dwelling")
	for i: int in 60:
		sim.step()
	check(pop.homeless().is_empty() and pop.free_dwellings().is_empty(), "families move in within an hour")
	var born: Array[int] = []
	sim.events.citizen_born.connect(func(id: int) -> void: born.append(id))
	_days(sim, 12)
	check(not born.is_empty(), "children are born in a house (%d)" % born.size())
	var full := true
	for id: int in pop.households:
		var h: Household = pop.households[id]
		full = full and h.size() <= pop.dwellings[h.dwelling_id].capacity
	check(full, "never more people than places")
	check(_consistent(sim), "families stay consistent")

	# a small house: 4 places = at most 2 children
	_days(sim, 20)
	var most := 0
	for id: int in pop.households:
		most = maxi(most, pop.households[id].children.size())
	check(most <= 2, "a small house holds at most 2 children (%d)" % most)

	# demolishing a home sends its family to the camp; it moves into the next free dwelling
	var h0: Household = pop.households[pop.dwellings[pop.dwellings.keys()[0]].household_id]
	var home := pop.dwellings[h0.dwelling_id].building_id
	sim.buildings.demolish(home)
	check(h0.dwelling_id == 0 and pop.homeless().has(h0), "a demolished home: the family goes to the camp")
	_houses_of(sim, &"house_large", 1)
	for i: int in 60:
		sim.step()
	check(h0.dwelling_id != 0, "and moves into a new house")
	check(_consistent(sim), "still consistent")


func _long_run() -> void:
	var sim := _sim(4, 4)
	var pop := sim.population
	var couples: Array[int] = []
	sim.events.couple_formed.connect(func(id: int) -> void: couples.append(id))
	_houses_of(sim, &"house_large", 4)
	_days(sim, 20)  # the children grow up, but every dwelling is taken
	check(couples.is_empty(), "no free dwelling: no new couple")
	var extra := 3
	_houses_of(sim, &"house_medium", extra)
	_days(sim, 3)
	check(couples.size() > 0 and couples.size() <= extra, "new couples only for the free dwellings (%d)" % couples.size())
	var siblings := false
	for id: int in couples:
		var h: Household = pop.households[id]
		var m: Citizen = pop.citizens[h.man_id]
		var w: Citizen = pop.citizens[h.woman_id]
		siblings = siblings or (m.mother_id != 0 and m.mother_id == w.mother_id)
	check(not siblings, "never a brother and a sister")
	_houses_of(sim, &"house_large", 12)
	_days(sim, 60)
	var women := 0
	for id: int in pop.citizens:
		if pop.citizens[id].female:
			women += 1
	var share := float(women) / pop.count()
	print("after 83 days: %d people in %d families, %d%% women" % [pop.count(), pop.households.size(), roundi(share * 100)])
	check(pop.count() > 20 and pop.households.size() > 6, "with houses the settlement grows")
	check(share > 0.35 and share < 0.65, "women and men stay balanced")
	check(pop.count(Citizen.Stage.ELDER) > 0, "the first settlers became elders")
	check(_consistent(sim), "consistent after a long game")


func _save_load() -> void:
	var a := _sim(4, 3)
	_houses_of(a, &"house_medium", 8)
	_days(a, 10)
	var b := _sim(1, 0, 99)
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())) as Dictionary)
	check(b.population.count() == a.population.count() and _consistent(b), "loaded people and families")
	for i: int in 15 * DAY:
		a.step()
		b.step()
	check(JSON.stringify(a.population.to_dict()) == JSON.stringify(b.population.to_dict()),
		"a loaded game grows exactly the same (%d / %d)" % [a.population.count(), b.population.count()])
	check(a.chronicle.entries.size() == b.chronicle.entries.size(), "with the same chronicle")
