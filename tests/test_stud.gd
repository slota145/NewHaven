extends "res://tests/test_forge.gd"
## The stud: horses of the ordinary land, foals that are taught before they leave, a second horse for a cart that a driver
## fetches, one that goes across the sea; and nothing is any worse for sheds without them.


func run() -> void:
	_horse_defs()
	_herd()
	_team()
	_away()
	_everywhere()


func _horse_defs() -> void:
	var def: BuildingDef = defs.buildings[&"stud"]
	check(def.land == &"plain" and def.pasture and HorseKeeping.horses(def) and LandGifts.treasure_of(&"plain") == HorseKeeping.HORSE, "the treasure of the ordinary land")
	for land: StringName in GameSetup.LANDS:
		check(LandGifts.treasure_of(land) != &"", "every land has a treasure (%s)" % land)
	check(defs.buildings[&"cart_shed"].land == &"" and defs.goods.has(&"horse"), "cart sheds stand everywhere, as before")
	check(defs.letters.values().filter(func(l: LetterDef) -> bool: return l.wants.has(&"horse")).size() == 2, "a king and an admiral want one")
	var names: Dictionary[String, bool] = {}
	for look: int in HorseKeeping.LOOKS:
		names[HorseKeeping.name_of(look)] = true
	check(names.size() == HorseKeeping.LOOKS, "sixteen looks, sixteen names")


func _plain(families := 3) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	setup.starting_families = families
	setup.starting_children = 0
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.gifts.land = &"plain"
	sim.stockpile.add(&"bread", 9000)
	return sim


func _stud(sim: Simulation, size := Vector2i(17, 14)) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(14, 90, 3):
		for i: int in 16:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 16.0) * r).floor())
			var cells := FieldPlan.rect_cells(Rect2i(at, size), sim.region.size)
			if sim.buildings.plan_field(&"stud", cells).cells.size() == size.x * size.y:
				var n := sim.buildings.place_field(&"stud", cells)
				if n:
					var b: Building = sim.buildings.buildings[n]
					sim.scheduler.cancel(b.finish_event)
					sim.buildings._on_finished({"data": {"id": b.id}})
					return b
	check(false, "no place for a stud")
	return null


func _horses_home(sim: Simulation, b: Building) -> void:
	_until(sim, func() -> bool: return b.herd != null and b.herd.coming == FarmHerd.Coming.HOME, 4)


func _news(sim: Simulation, kind: StringName) -> int:
	return sim.chronicle.entries.filter(func(e: Dictionary) -> bool: return e["k"] == kind).size()


func _herd() -> void:
	var sim := _plain()
	var b := _stud(sim)
	if b == null:
		return
	_horses_home(sim, b)
	var keeping := sim.horse_keeping
	var h := b.herd
	check(h.count(sim.tick) == Vector3i(2, 1, 1), "a stallion, two mares and a foal: %s" % h.count(sim.tick))
	check(h.limit == 3 and keeping.most(b.cells.size()) == 7, "few are kept at first, there is room for %d" % keeping.most(b.cells.size()))
	check(_news(sim, &"first_horses") == 1 and _news(sim, &"horses_left") == 1, "the chronicle tells of them")
	var chores: Dictionary[FarmHerd.Chore, bool] = {}
	var before := sim.tick
	while sim.tick < before + 9 * DAY and sim.stockpile.amount(&"horse") == 0:
		sim.step()
		chores[h.chore] = true
	check(sim.stockpile.amount(&"horse") == 1 and keeping.waiting(h) == 1, "the first foal is grown and taught after %.1f days" % ((sim.tick - before) / float(DAY)))
	for chore: FarmHerd.Chore in [FarmHerd.Chore.LUNGE, FarmHerd.Chore.BRUSH, FarmHerd.Chore.TUG, FarmHerd.Chore.HOOF, FarmHerd.Chore.WATER]:
		check(chores.has(chore), "the groom does everything (%d)" % chore)
	check(_news(sim, &"first_foal") == 1 and _news(sim, &"first_trained") == 1, "a foal is born, and one is taught")
	var again := _again(sim)
	var other: Building = again.buildings.buildings[b.id]
	check(again.stockpile.amount(&"horse") == 1 and again.horse_keeping.waiting(other.herd) == 1, "that is saved")
	for i: int in 24 * DAY:
		sim.step()
	print("a year and more: %s, horses in the stores %d, meat %d" % [h.count(sim.tick), sim.stockpile.amount(&"horse"), sim.stockpile.amount(&"meat")])
	check(h.sheep.size() <= keeping.most(b.cells.size()) + Shepherding.SPARE, "there are never too many (%d)" % h.sheep.size())
	check(b.output.get(&"meat", 0) == 0 and b.output.is_empty(), "nobody makes meat of a horse")
	check(keeping.waiting(h) == sim.stockpile.amount(&"horse") and keeping.waiting(h) >= 3, "those who wait are in the stores")
	var size := h.sheep.size()
	sim.stockpile.add(&"horse", -1)
	for i: int in 11:
		sim.step()
	check(h.sheep.size() == size - 1, "one that was given away is gone")
	keeping.set_limit(b.id, 99)
	check(h.limit == 7, "the player decides how many stay")


func _team() -> void:
	var sim := _plain(8)
	var b := _stud(sim)
	var shed := _build(sim, &"cart_shed")
	if b == null or shed == null:
		return
	_horses_home(sim, b)
	for i: int in DAY:
		sim.step()
	var teams := sim.horse_teams
	var drivers := sim.workforce.workers_of(shed.id)
	check(drivers.size() == 2 and teams.seconds.is_empty() and teams.capacity(drivers[0]) == defs.balance.cart_capacity, "carts are as good as ever")
	check(teams.wanting() == 2, "both could have a second horse")
	sim.stockpile.add(&"horse", 1)
	check(_until(sim, func() -> bool: return not teams.led.is_empty(), 2), "a driver comes for a horse")
	if teams.led.is_empty():
		return
	var who: int = teams.led.keys()[0]
	check(sim.stockpile.amount(&"horse") == 0 and sim.horse_keeping.waiting(b.herd) == 0, "it has left the pasture")
	var again := _again(sim)
	check(_until(again, func() -> bool: return again.horse_teams.seconds.size() == 1, 1), "a save on the way goes on")
	check(_until(sim, func() -> bool: return teams.seconds.size() == 1, 1) and teams.led.is_empty(), "and stands in front of a cart")
	check(teams.capacity(sim.population.citizens[who]) == roundi(defs.balance.cart_capacity * HorseTeams.MORE), "which takes half as much again")
	check(_news(sim, &"first_team") == 1 and teams.wanting() == 1, "the other cart still waits")
	# shoes for the second one too
	var forge := _build(sim, &"forge")
	if forge == null:
		return
	sim.stockpile.add(&"iron", 60)
	sim.stockpile.add(&"wood", 60)
	var key: int = teams.seconds.keys()[0]
	check(_until(sim, func() -> bool: return sim.horse_shoes.until.has(key + HorseTeams.SECOND), 8), "the second horse is shod as well")
	check(is_equal_approx(sim.horse_shoes.pace(sim.population.citizens[who]), HorseShoes.FASTER + HorseShoes.SECOND_FASTER), "and the cart is faster still (%.2f)" % sim.horse_shoes.pace(sim.population.citizens[who]))
	sim.buildings.demolish(shed.id)
	for i: int in 21:
		sim.step()
	check(teams.seconds.is_empty() and sim.stockpile.amount(&"horse") == 1, "without its shed it goes back to the pasture")


## Led one by one to a ship, and home from another land where there is no stud.
func _away() -> void:
	var sim := _sim()
	sim.gifts.land = &"plain"
	var yard := _yard(sim)
	_pier(sim, yard)
	yard.order = null
	sim.submit(OrderShipCommand.new(yard.id, "Końska Dola", false, &"cog"))
	sim.step()
	var boat := _launch(sim, yard)
	sim.stockpile.add(&"horse", 2)
	sim.stockpile.add(&"stone", 40)
	sim.fleet.trade.set_sale(&"horse", true, 0)
	var most := 0
	var one_each := true
	for i: int in 2 * DAY:
		sim.step()
		for h: Haul in sim.logistics.hauls.values():
			if h.good == &"horse":
				one_each = one_each and h.count == 1
		most = maxi(most, sim.horse_teams.led.size())
		if boat.cargo.get(&"horse", 0) == 2:
			break
	check(boat.cargo.get(&"horse", 0) == 2 and one_each and most > 0, "two horses are led on board, one on each rope")
	check(sim.fleet.trade.worth(boat.cargo) >= 15, "they are worth a fortune (%d)" % sim.fleet.trade.worth(boat.cargo))
	for i: int in 11:
		sim.step()
	check(sim.horse_teams.led.is_empty() and sim.stockpile.amount(&"horse") == 0, "and nobody holds a rope without one")
	sim.fleet.trade.set_sale(&"horse", false, 0)
	check(_until(sim, func() -> bool: return sim.stockpile.amount(&"horse") == 2, 2), "taken off the list they walk ashore again")


## In other lands there is no stud, but a horse from over the sea may pull a cart there.
func _everywhere() -> void:
	var sim := _sim()
	sim.gifts.land = &"woods"
	check(not sim.gifts.allows(defs.buildings[&"stud"]) and sim.gifts.allows(defs.buildings[&"cart_shed"]), "the stud belongs to its land")
	var shed := _build(sim, &"cart_shed")
	if shed == null:
		return
	for i: int in DAY:
		sim.step()
	sim.stockpile.add(&"horse", 1)
	check(_until(sim, func() -> bool: return sim.horse_teams.seconds.size() == 1, 3), "a driver finds one at the store")
