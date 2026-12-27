extends "res://tests/test_sea_guests.gd"
## The harbour tavern: sailors come from a ship, sit, pay for what was really carried in, and are back on board before it
## sails; a few settlers in the evening who pay nothing; what happens without drinks and in the rain; and how it all looks.


func run() -> void:
	_rules()
	var sim := _sim()
	_pier(sim)
	var b := _tavern(sim)
	if b == null:
		return
	_sailors(sim, b)
	_evening(sim, b)
	_empty(sim, b)
	_places()
	_parrot()


func _tavern(sim: Simulation) -> Building:
	sim.stockpile.add_all({&"beer": 60, &"cider": 60, &"stone": 200} as Dictionary[StringName, int])
	sim.setup.free_building = true
	var foot := Vector2i(roundi(sim.region.size * 0.5), sim.region.size - 40)
	for cell: int in sim.roads.kinds:
		if sim.roads.kinds[cell] == RoadSystem.Kind.PIER_LOW:
			@warning_ignore("integer_division")
			foot = Vector2i(cell % sim.region.size, cell / sim.region.size)
			break
	var best := Vector2i(-1, -1)
	var home := sim.routine.home_cell(sim.population.citizens.values()[0])
	var def: BuildingDef = defs.buildings[&"tavern"]
	for dx: int in range(-70, 70, 2):
		for dz: int in range(-60, 10, 2):
			var at := foot + Vector2i(dx, dz)
			if sim.buildings.check(&"tavern", at, 0) == BuildingSystem.Problem.NONE and (best.x < 0 or (at - foot).length_squared() < (best - foot).length_squared()):
				# its door on the side of the town, not of the sea
				if not sim.region.is_water(at.x + def.door.x, at.y + def.door.y + 2) and sim.routine.dry_way(home, (at.y + def.door.y) * sim.region.size + at.x + def.door.x):
					best = at
	check(best.x >= 0, "there is room for a tavern at the harbour")
	if best.x < 0:
		return null
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"tavern", best, 0)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	for i: int in 3:
		var store := sim.buildings.buildings.values().any(func(x: Building) -> bool: return x.def_id == &"storehouse")
		if store:
			break
		for r: int in range(18, 60, 3):
			var at := best + Vector2i(-r, 0)
			if sim.buildings.check(&"storehouse", at, 0) == BuildingSystem.Problem.NONE:
				var s: Building = sim.buildings.buildings[sim.buildings.place(&"storehouse", at, 0)]
				sim.scheduler.cancel(s.finish_event)
				sim.buildings._on_finished({"data": {"id": s.id}})
				break
	return b


func _rules() -> void:
	var def: BuildingDef = defs.buildings[&"tavern"]
	check(def.tavern and def.on_quay and def.workers == 2, "it may stand on a quay, two innkeepers")
	check(def.gaps.size() > 0, "it is no plain rectangle")
	check(TavernLife.EVENING <= 5 and TavernLife.SAILORS <= 6, "never a crowd")


func _sailors(sim: Simulation, b: Building) -> void:
	var tavern := sim.tavern
	var guests := sim.fleet.guests
	check(_until(sim, func() -> bool: return b.input.get(&"beer", 0) > 0 and b.input.get(&"cider", 0) > 0, 3), "drinks are carried in")
	check(b.input.get(&"beer", 0) <= TavernLife.KEEP_DRINKS, "not the whole store")
	check(_until(sim, func() -> bool: return guests.moored(), 8), "a merchant comes")
	check(_until(sim, func() -> bool: return tavern.sailors.any(func(g: TavernLife.Guest) -> bool: return g.ship == guests.boat_id), 2), "a sailor of the ship sets out")
	_same(sim, "while a sailor is on the way", 90)
	var copy := _new()
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(JSON.stringify(copy.tavern.to_dict()) == JSON.stringify(sim.tavern.to_dict()), "the tavern is saved")
	check(_until(sim, func() -> bool: return tavern.served > 0, 1), "somebody is served")
	var most := 0
	var seats := true
	var waits := false
	var gone := guests.boat_id
	while guests.boat_id == gone and guests.merchant != &"":
		sim.step()
		most = maxi(most, tavern.sailors.size())
		var used := {}
		for g: TavernLife.Guest in tavern.sailors:
			seats = seats and not used.has(g.seat) and g.seat < TavernLife.SEATS
			used[g.seat] = true
			var boat: Boat = sim.fleet.boats.get(g.ship)
			waits = waits or boat != null and boat.phase == Boat.Phase.VOYAGE
	check(most >= 1 and most <= TavernLife.SAILORS, "a few at a time (%d)" % most)
	check(seats, "each has a seat of their own")
	check(not waits, "no ship leaves a sailor behind")
	check(tavern.earned >= 1, "they leave gold (%d for %d servings)" % [tavern.earned, tavern.served])
	check(sim.chronicle.entries.any(func(e: Dictionary) -> bool: return String(e["k"]) == "tavern_gold"), "the first coin is remembered")
	check(_until(sim, func() -> bool: return b.output.get(Letters.GOLD, 0) == 0 and sim.stockpile.amount(Letters.GOLD) > 0, 2), "a porter takes the gold to a store")


func _evening(sim: Simulation, b: Building) -> void:
	var tavern := sim.tavern
	var good := func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 21 * 60 + 30 and not tavern.indoors() and not tavern.evening.is_empty()
	check(_until(sim, good, 6), "a dry evening")
	var here := 0
	for id: int in tavern.evening:
		here += 1 if tavern.is_here(sim.population.citizens[id]) else 0
	check(here >= 1 and tavern.evening.size() <= TavernLife.EVENING, "settlers come (%d of %d)" % [here, tavern.evening.size()])
	check(tavern.at_place(b.id, TavernLife.STOOL) is Citizen == tavern.music(b.id), "one of them plays")
	var kids := tavern.evening.keys().any(func(id: int) -> bool: return sim.population.citizens[id].stage == Citizen.Stage.CHILD)
	check(not kids, "no children")
	var guests := tavern.sailors.filter(func(g: TavernLife.Guest) -> bool: return not tavern._ours(g.ship)).size()
	check(not tavern.treated.is_empty(), "and are given something")
	if guests == 0:
		var paid: int = tavern.till.get(b.id, 0) + tavern.earned * 100
		for i: int in 40:
			sim.step()
		check(tavern.till.get(b.id, 0) + tavern.earned * 100 == paid, "for which they pay nothing")
	check(_until(sim, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 23 * 60 + 40, 1), "night falls")
	check(not sim.population.citizens.values().any(func(c: Citizen) -> bool: return c.act == Citizen.Act.TAVERN), "everybody has gone home")


func _empty(sim: Simulation, b: Building) -> void:
	for good: StringName in [&"beer", &"cider"]:
		b.input.erase(good)
		sim.stockpile.add(good, -sim.stockpile.amount(good))
	b.input.erase(&"cheese")
	b.input[&"fish"] = 3
	check(TavernLife.anything(b) and not TavernLife.has_drinks(b), "without drinks there is fish")
	check(sim.tavern._pour(b, 0) == &"fish" and b.input[&"fish"] == 2, "and that is what one gets")
	b.input.clear()
	check(sim.tavern._pour(b, 0) == &"", "nothing comes from nowhere")


func _places() -> void:
	var def: BuildingDef = defs.buildings[&"tavern"]
	var floor_ := TavernModels.TERRACE
	for inside: bool in [false, true]:
		var room := TavernModels.MAIN if inside else floor_
		var at: Array[Vector2] = []
		for place: int in TavernLife.PLACES:
			var s := TavernWork.seat(place, inside)
			var p := Vector2(s.x, s.z)
			check(room.grow(-0.3).has_point(p), "place %d is on the floor (%s)" % [place, inside])
			for q: Vector2 in at:
				check(p.distance_to(q) > 0.6, "place %d is free of others" % place)
			at.append(p)
			var way := TavernWork.way(place, inside)
			check(way[0] == TavernWork.DOOR_CELL and way[-1].distance_to(p) < 0.01, "one can walk to place %d" % place)
			check(TavernWork.length(way) < 22.0, "not too far to place %d" % place)
	check(absf(TavernWork.DOOR_CELL.x - (def.door.x + 0.5 - def.footprint.x * 0.5)) < 0.01, "the steps are before the door")


func _parrot() -> void:
	var p := Parrot.new()
	p.setup(null, Vector3.ZERO, 0.0, 3)
	var seen := {}
	var far := 0.0
	for i: int in 4000:
		p.live(0.05, {2: Vector3(4, 0, 1)}, false)
		seen[p.does] = true
		far = maxf(far, p.position.length())
	check(seen.has(Parrot.Does.GRAB) and seen.has(Parrot.Does.EAT) and far > 4.0, "the parrot steals bread")
	for i: int in 400:
		p.live(0.05, {}, true)
	check(p.does == Parrot.Does.SLEEP, "and sleeps at night")
	check(p.position.length() < 0.2, "on its perch")
	p.free()
