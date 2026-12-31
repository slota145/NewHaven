extends "res://tests/test_dockers.gd"
## The battery on the quay: where it may stand, how guns get there one by one, salutes for ships that come in by day and what
## guests think of them, guns cast only when somebody waits for one, and the king's ship that sells them where there is no ore.


func run() -> void:
	var sim := _new()
	sim.stockpile.add_all({&"wood": 900, &"planks": 900, &"bread": 5000, &"stone": 600} as Dictionary[StringName, int])
	sim.weather.forced = 0.0
	var quay := _quay(sim)
	if quay.size.x == 0:
		return
	var b := _battery(sim, quay)
	if b == null:
		return
	_guns(sim, b)
	_king_comes(sim, b)
	_for_fun(sim, b)
	_guest(sim, b)
	_night(sim, b)
	_saved_game(sim)
	_founders()
	_for_gold()


func _new() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, defs.letters, defs.privileges, defs.ships, defs.merchants, defs.commissions)


func _battery(sim: Simulation, r: Rect2i) -> Building:
	var def: BuildingDef = sim.building_defs[&"battery"]
	check(def.battery and def.at_edge() and def.works() and def.workers == 3 and def.privilege == &"black_powder", "a battery with a crew of three, allowed by the page about powder")
	check(sim.buildings.check(def.id, r.position + Vector2i(10, -40), 0) == BuildingSystem.Problem.NO_QUAY, "not on the grass")
	var turns := 0
	var id := 0
	for only: int in 4:
		var spot := HarbourCranes.nearest(sim, def, r.get_center(), 24, only)
		if spot.z < 0:
			continue
		turns += 1
		var size := Vector2i(def.footprint.y, def.footprint.x) if only % 2 else def.footprint
		check(HarbourCranes.faces_water(sim, Rect2i(Vector2i(spot.x, spot.y), size), only), "its guns look at the water (%d)" % only)
		if id == 0:
			id = sim.buildings.place(def.id, Vector2i(spot.x, spot.y), only)
	check(turns >= 2, "it can stand at %d sides of the quay" % turns)
	var b := _ready(sim, id)
	check(b != null and b.quay and sim.routine.door_cell(b) >= 0, "with a way to it")
	check(sim.harbour.berth() != null, "and the king's ship still has its place")
	return b


## Nobody carries two of them, and everybody is slow with one.
func _guns(sim: Simulation, b: Building) -> void:
	b.wanted_workers = 3
	sim.workforce.mark_changed()
	for i: int in 700:
		sim.step()
	check(b.workers == 3 and b.status == ProductionSystem.Status.NO_INPUT, "a crew without guns waits")
	sim.stockpile.add(&"cannon", 4)
	sim.stockpile.add(&"powder", 12)
	var most := 0
	var slowest := INF
	var last := 0
	var steps := 0
	for i: int in 3 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		for id: int in sim.logistics.hauls:
			var h: Haul = sim.logistics.hauls[id]
			if h.good == Battery.GUN and h.loaded:
				most = maxi(most, h.count)
				var c: Citizen = sim.population.citizens[id]
				if c.walk:
					slowest = minf(slowest, sim.battery.burden(c, false))
		if Battery.guns(b) > last:
			last = Battery.guns(b)
			steps += 1
	check(most == 1 and slowest == Battery.PUSHED, "guns come one at a time, slowly (%d, %.2f)" % [most, slowest])
	check(Battery.guns(b) == 3 and steps == 3, "until there are three (%d in %d steps)" % [Battery.guns(b), steps])
	check(sim.stockpile.amount(&"cannon") == 1, "the fourth stays in the store")
	check(b.input.get(&"powder", 0) >= 3 and b.input[&"powder"] + sim.stockpile.amount(&"powder") + sim.logistics.carried().get(&"powder", 0) == 12 - sim.battery.count, "and barrels of powder with them")
	check(b.status in [ProductionSystem.Status.WORKING, ProductionSystem.Status.OFF_HOURS], "it is ready")


func _king_comes(sim: Simulation, b: Building) -> void:
	sim.battery.count = 0
	var h := sim.harbour
	while h.ship:
		sim.step()
	h.next_tick = 0
	while h.ship == null and sim.tick < 40 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
	check(h.ship != null, "the king's ship comes")
	if h.ship == null:
		return
	var before := h.ship.offers.duplicate(true)
	var fired := -1
	while h.ship.phase == Ship.Phase.ARRIVING:
		sim.step()
		if fired < 0 and sim.battery.since(b) >= 0:
			fired = h.ship.end_tick() - sim.tick
	check(fired >= Battery.UNTIL - 4 and fired <= Battery.FROM, "a salute while it comes in (%d ticks before it is there)" % fired)
	check(sim.battery.count == 1 and b.input.get(&"powder", 0) >= 3, "one salute, one barrel")
	var s: Battery.Salute = sim.battery.salutes[b.id]
	check(s.guns == 3 and s.ship == 0 and s.answered, "three guns, and the king's ship answers")
	check(Battery.answer(s, 1) < Battery.length(s), "before everybody goes back to work")
	var more := 0
	for i: int in before.size():
		more += int(h.ship.offers[i]["m"]) - int(before[i]["m"])
		check(int(h.ship.offers[i]["m"]) >= int(before[i]["m"]) and int(h.ship.offers[i]["m"]) <= ceili(int(before[i]["m"]) * 1.2), "nothing gets dearer")
	check(more > 0, "the merchant on board gives a little more (%d)" % more)


func _for_fun(sim: Simulation, b: Building) -> void:
	while sim.calendar.minute_of_day(sim.tick) != 11 * 60:
		sim.step()
	while not sim.battery.ready(b) and sim.calendar.minute_of_day(sim.tick) < 16 * 60:
		sim.step()
	var there: int = b.input[&"powder"]
	SaluteCommand.new(b.id).apply(sim)
	check(sim.battery.since(b) == 0 and b.input[&"powder"] == there - 1, "the player may hear it whenever they like")
	SaluteCommand.new(b.id).apply(sim)
	check(b.input[&"powder"] == there - 1, "but not twice at once")
	var all_there := true
	for i: int in Battery.length(sim.battery.salutes[b.id]) - 2:
		sim.step()
		all_there = all_there and not sim.battery.present(b).is_empty()
	check(all_there, "nobody walks off in the middle of it")


## A merchant from far away gives a tenth more, and brings it too.
func _guest(sim: Simulation, b: Building) -> void:
	var g := sim.fleet.guests
	var boat := g.boat()
	if boat == null:
		_pier(sim)
		sim.stockpile.add_all({&"cheese": 200, &"fish": 200, &"planks": 600, &"wool": 200} as Dictionary[StringName, int])
		g.next_tick = 1
		for i: int in 4 * GameCalendar.MINUTES_PER_DAY:
			sim.step()
			boat = g.boat()
			if boat:
				break
	check(boat != null, "a merchant comes")
	if boat == null:
		return
	b.input[&"powder"] = 4
	var before: Dictionary[SeaGuests.Offer, int] = {}
	for o: SeaGuests.Offer in g.offers:
		before[o] = o.m
	while boat.phase == Boat.Phase.SAIL:
		sim.step()
	var s: Battery.Salute = sim.battery.salutes[b.id]
	check(s.ship == boat.id, "saluted as well")
	var brought: Dictionary[StringName, int] = {}
	for o: SeaGuests.Offer in g.offers:
		check(o.m == Battery._more(before[o]), "a tenth more: %d instead of %d" % [o.m, before[o]])
		brought[o.get_good] = brought.get(o.get_good, 0) + o.m
	for good: StringName in brought:
		check(boat.cargo.get(good, 0) == brought[good], "what they promise is on board")


func _night(sim: Simulation, b: Building) -> void:
	while sim.calendar.minute_of_day(sim.tick) != 23 * 60:
		sim.step()
	check(not sim.battery.daylight() and not sim.battery.ready(b), "nobody shoots at night")
	check(sim.battery.before(b.middle() + Vector2(0, 8).rotated(-b.rotation * PI * 0.5)) and not sim.battery.before(b.middle() - Vector2(0, 8).rotated(-b.rotation * PI * 0.5)), "ships would rather not lie before the guns")


func _saved_game(sim: Simulation) -> void:
	var other := _new()
	other.weather.forced = 0.0
	other.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())) as Dictionary)
	for i: int in 900:
		sim.step()
		other.step()
	var x: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var y: Dictionary = JSON.parse_string(JSON.stringify(other.to_dict()))
	for key: String in x:
		if x[key] != y.get(key):
			print("differs: %s" % key)
	check(x == y, "a saved game goes on the same")


## The iron works cast a gun only when one is needed, and otherwise keep their hands off the iron.
func _founders() -> void:
	var sim := _new()
	sim.weather.forced = 0.0
	sim.gifts.land = &"stony"
	sim.stockpile.add_all({&"wood": 300, &"planks": 300, &"bread": 3000, &"stone": 600, &"iron": 40} as Dictionary[StringName, int])
	var size := sim.region.size
	@warning_ignore("integer_division")
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var works: Building = null
	for r: int in range(8, 60, 3):
		for x: int in range(-r, r + 1, 3):
			if works == null and sim.buildings.check(&"iron_works", camp + Vector2i(x, -r), 0) == BuildingSystem.Problem.NONE:
				works = _ready(sim, sim.buildings.place(&"iron_works", camp + Vector2i(x, -r), 0))
	check(works != null, "there are iron works")
	if works == null:
		return
	for i: int in GameCalendar.MINUTES_PER_DAY:
		sim.step()
	check(not works.casting and sim.stockpile.amount(&"iron") == 40 and works.input.get(&"iron", 0) == 0, "without a battery the iron stays where it is")
	ReserveCommand.new(true).apply(sim)
	for i: int in 3 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
	var there: int = sim.stockpile.amount(&"cannon") + works.output.get(&"cannon", 0)
	check(there == Battery.RESERVE, "the player asks for a reserve of two (%d)" % there)
	check(not works.casting, "and then it is enough")


func _for_gold() -> void:
	var sim := _new()
	check(not sim.battery.wants_to_buy(), "nobody sells guns to those who want none")
	sim.stockpile.add_all({&"wood": 900, &"planks": 900, &"stone": 600} as Dictionary[StringName, int])
	var r := _quay(sim)
	var spot := HarbourCranes.nearest(sim, sim.building_defs[&"battery"], r.get_center(), 24)
	_ready(sim, sim.buildings.place(&"battery", Vector2i(spot.x, spot.y), spot.z))
	check(sim.battery.wants_to_buy(), "a battery without guns or ore buys them")
	var values: Dictionary[StringName, int] = defs.balance.trade_values
	check(values[&"cannon"] > 12 * values[&"iron"], "a gun is worth more than its iron")


## Somewhere for a small merchant to moor.
func _pier(sim: Simulation, wide := 3) -> void:
	for dx: int in range(-60, 60, 4):
		var x := roundi(sim.region.size * 0.5) + dx
		var z := sim.region.size - 1
		while z > 0 and (not sim.region.in_bounds(x, z) or sim.region.is_water(x, z)):
			z -= 1
		var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + wide - 1, mini(z + 24, sim.region.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE and plan.to.y - z > 18:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
			return
	check(false, "a pier is built")
