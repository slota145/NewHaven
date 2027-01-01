extends "res://tests/test_garrison.gd"
## Barracks, kitchen and chapel: thick soup for those who train and what is left for the neighbours, beds for those who have no
## quiet one at home, a bell at noon and in the evening, and candles for the ships far away.

const SIGHT: Array[StringName] = [&"castle_barracks", &"castle_kitchen", &"castle_chapel"]


func run() -> void:
	_houses()
	_ways()
	_days()
	_at_sea()
	_kept()


func _full(yard := true) -> Simulation:
	var sim := _castle(yard)
	var at := Vector2i(sim.region.heart) + Vector2i(-10, 14)
	for one: Array in [[&"castle_barracks", -16, 4], [&"castle_kitchen", -16, 17], [&"castle_chapel", -12, 28]]:
		check(sim.buildings.place(one[0], at + Vector2i(one[1], one[2]), 0) > 0, "%s has its place" % one[0])
	sim.stockpile.add(&"beans", 300)
	sim.stockpile.add(&"cabbages", 300)
	check(_until(sim, 2000, func() -> bool: return sim.buildings.buildings.values().all(func(b: Building) -> bool: return b.done)), "all three are built")
	return sim


func _one(sim: Simulation, id: StringName) -> Building:
	for b: Building in sim.buildings.buildings.values():
		if b.def_id == id:
			return b
	return null


func _houses() -> void:
	for id: StringName in SIGHT:
		var def: BuildingDef = defs.buildings[id]
		check(def.gaps.size() > 0, "%s is no plain rectangle" % id)
		check(CastleHouseModels.has(def) and CastleHouseModels.finished(def, Building.new(), true) != null, "%s can be seen" % id)
	check(defs.buildings[Garrison.CHAPEL].privilege == &"", "every village may have a chapel")
	var kitchen: BuildingDef = defs.buildings[Garrison.KITCHEN]
	check(kitchen.workers == 1 and kitchen.recipe_outputs.has(Garrison.THICK) and Garrison.THICK in kitchen.inner_goods, "one cook, and the soup stays in the kitchen")
	check(KitchenWork.INTO.all(func(good: StringName) -> bool: return defs.goods.has(good)), "from goods there are")


## Nobody walks through a wall: each way ends where the place is, and goes on from the door.
func _ways() -> void:
	for does: int in [D.BUNK, D.BOOTS, D.WASH, D.DINNER, D.PEW, D.BELL]:
		var many := 0
		for id: StringName in Garrison.OFFERS:
			for offer: Array in Garrison.OFFERS[id]:
				many = offer[1] if offer[0] == does else many
		var ends: Dictionary[Vector3i, bool] = {}
		for i: int in many:
			var points: Array[Vector3] = GarrisonView.path(does, i)[0]
			ends[Vector3i((points[-1] * 10.0).round())] = true
			for k: int in range(1, points.size()):
				check(points[k].distance_to(points[k - 1]) < 9.0 and points[k].is_finite(), "%s %d walks on" % [D.keys()[does], i])
		check(ends.size() == many, "%s: %d places for %d people" % [D.keys()[does], ends.size(), many])


func _days() -> void:
	var sim := _full()
	GarrisonCommand.new(6).apply(sim)
	check(_until(sim, 1440 * 2, func() -> bool: return sim.garrison.soldiers.size() == 6), "six of them")
	var kitchen := _one(sim, Garrison.KITCHEN)
	var soldiers := 0
	var others := 0
	var bells: Array[int] = []
	var seen: Dictionary[int, int] = {}
	var beds: Dictionary[int, bool] = {}
	var quiet: Dictionary[int, bool] = {}
	var never_more := true
	var out := true
	for i: int in 1440 * 4:
		sim.step()
		never_more = never_more and kitchen.output.get(Garrison.THICK, 0) >= 0
		out = out and sim.stockpile.amount(Garrison.THICK) == 0
		for id: int in sim.garrison.posts:
			var p := sim.garrison.posts[id]
			if p.came != sim.tick:
				continue
			seen[p.does] = seen.get(p.does, 0) + 1
			match p.does:
				D.DINNER:
					soldiers += 1 if sim.garrison.soldiers.has(id) else 0
					others += 0 if sim.garrison.soldiers.has(id) else 1
				D.BELL:
					bells.append(sim.calendar.minute_of_day(sim.tick))
				D.BUNK:
					beds[id] = true
				D.PEW:
					quiet[id] = true
	print("    done: ", seen, " bowls %d + %d, bells %s, in the barracks %d" % [soldiers, others, bells, beds.size()])
	check(soldiers >= 6 and others >= 4, "soldiers eat there, and neighbours after them (%d, %d)" % [soldiers, others])
	check(never_more and out, "no bowl out of nothing, and none in the store")
	check(bells.size() in range(4, 10) and bells.all(func(m: int) -> bool: return m + 12 >= 12 * 60 and m < 13 * 60 or m + 12 >= 18 * 60 and m < 19 * 60), "the bell rings at noon and in the evening (%s)" % [bells])
	check(seen.has(D.PEW) and quiet.keys().any(func(id: int) -> bool: return sim.population.citizens[id].rested_until > sim.tick - 1440), "who has sat in the chapel is rested")
	check(seen.has(D.BOOTS) or seen.has(D.WASH), "boots and washing")
	check(beds.size() > 0 and beds.keys().all(func(id: int) -> bool: return sim.garrison.soldiers.has(id)), "the beds are for volunteers (%d)" % beds.size())
	# nothing of it is left behind when the kitchen goes
	kitchen.output[Garrison.THICK] = 5
	sim.buildings.demolish(kitchen.id)
	check(sim.stockpile.amount(Garrison.THICK) == 0, "no forgotten soup in the store")
	sim.step()
	# a full stomach learns faster
	var c: Citizen = sim.population.citizens[sim.garrison.soldiers.keys()[0]]
	var s := sim.garrison.soldiers[c.id]
	var gained: Array[int] = []
	for full: bool in [false, true]:
		sim.garrison.fed.clear()
		if full:
			sim.garrison.fed[c.id] = sim.tick
		var p := Garrison.Post.new()
		p.does = D.DUMMY
		p.lasts = 40
		var before := s.practice
		sim.garrison._done(c, p)
		gained.append(s.practice - before)
	check(gained[0] == 40 and gained[1] == 60, "half as fast again after soup (%s)" % [gained])


func _at_sea() -> void:
	var sim := _full(false)
	check(sim.garrison.far_away() == 0, "no ship, no candle")
	var boat := Boat.new()
	boat.id = 9001
	boat.phase = Boat.Phase.VOYAGE
	sim.fleet.boats[boat.id] = boat
	check(sim.garrison.far_away() == 1, "a candle for a ship far away")
	boat.visitor = true
	check(sim.garrison.far_away() == 0, "not for guests")
	sim.fleet.boats.erase(boat.id)
	sim.garrison._out = 1
	sim.garrison.rung = sim.calendar.day(sim.tick) * 2 + 1
	check(_until(sim, 8, func() -> bool: return sim.garrison.greets), "one has come back")
	check(_until(sim, 1440, func() -> bool: return not sim.garrison.greets), "and somebody rings for it")


func _kept() -> void:
	var sim := _full()
	GarrisonCommand.new(4).apply(sim)
	_until(sim, 1440 * 2, func() -> bool: return sim.garrison.posts.values().any(func(p: Garrison.Post) -> bool: return p.does == D.DINNER and p.came > 0))
	check(not sim.garrison.fed.is_empty(), "somebody is eating")
	var other := _flat()
	other.from_dict(bytes_to_var(var_to_bytes(sim.to_dict())))
	check(other.garrison.fed.keys() == sim.garrison.fed.keys() and other.garrison.rung == sim.garrison.rung, "soup and bell are remembered")
	for i: int in 400:
		sim.step()
		other.step()
	check(other.garrison.to_dict() == sim.garrison.to_dict(), "and they go on in the same way")
