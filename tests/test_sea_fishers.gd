extends "res://tests/test_base.gd"
## Sea fishers: a net house gets a cutter, its crew sails out, lays nets over deep water, comes back in time and carries
## the catch ashore; fish count only in the net house. Also what goes wrong: no cutter, no pier, a small crew.

const CARRY: Array[StringName] = [&"wood", &"planks", &"bread"]


func run() -> void:
	_day()
	_troubles()


func _sim(world_seed := 1234) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = world_seed
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	for good: StringName in CARRY:
		sim.stockpile.add(good, 900)
	return sim


func _finish(sim: Simulation, b: Building) -> void:
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})


func _build(sim: Simulation, id: StringName, near: Vector2i) -> Building:
	for reach: int in range(0, 60, 2):
		for z: int in range(-reach, reach + 1, 2):
			for x: int in range(-reach, reach + 1, 2):
				if maxi(absi(x), absi(z)) >= reach - 1 and sim.buildings.check(id, near + Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
					var b: Building = sim.buildings.buildings[sim.buildings.place(id, near + Vector2i(x, z), 0)]
					_finish(sim, b)
					return b
	return null


## A pier in deep water beside the yard; returns the cell where it begins.
func _pier(sim: Simulation, yard: Building) -> Vector2i:
	for dx: int in [-24, -30, 28, 34, 40]:
		var x := yard.origin.x + dx
		var z := sim.region.size - 1
		while z > 0 and (not sim.region.in_bounds(x, z) or sim.region.is_water(x, z)):
			z -= 1
		var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + 2, mini(z + 22, sim.region.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
			return Vector2i(x, z)
	return Vector2i(-1, -1)


func _yard(sim: Simulation) -> Building:
	var s := ShoreFace.nearest(sim, sim.building_defs[&"shipyard"], Vector2i(roundi(sim.region.size * 0.5), sim.region.size - 40), 70)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"shipyard", Vector2i(s.x, s.y), s.z)]
	_finish(sim, b)
	return b


func _hour(sim: Simulation, hour: int) -> void:
	sim.step()
	while sim.calendar.minute_of_day(sim.tick) != hour * 60:
		sim.step()


func _launch(sim: Simulation, yard: Building, name: String) -> Boat:
	sim.fleet.order(yard.id, name)
	yard.order.stage = ShipOrder.STAGES
	var n := sim.fleet.boats.size()
	for i: int in 3000:
		sim.step()
		if sim.fleet.boats.size() > n and sim.fleet.boats.values()[n].phase == Boat.Phase.MOORED:
			break
	return sim.fleet.boats.values()[n]


func _same_after_load(sim: Simulation, when: String) -> void:
	var text := JSON.stringify(sim.to_dict())
	var one := _sim(sim.world_seed)
	var two := _sim(sim.world_seed)
	one.from_dict(JSON.parse_string(text))
	two.from_dict(JSON.parse_string(text))
	check(JSON.stringify(one.fleet.to_dict()) == JSON.stringify(sim.fleet.to_dict()), "the boats are saved %s" % when)
	for i: int in 30:
		one.step()
		two.step()
	check(JSON.stringify(one.to_dict()) == JSON.stringify(two.to_dict()), "and go on alike %s" % when)


func _day() -> void:
	var sim := _sim()
	var yard := _yard(sim)
	var shore := _pier(sim, yard)
	check(shore.x >= 0, "there is a pier")
	var boat := _launch(sim, yard, "Niezatapialny 2")
	yard.wanted_workers = 0
	sim.workforce.mark_changed()
	var b := _build(sim, &"net_house", shore - Vector2i(4, 14))
	check(b != null, "a net house stands near it")
	if b == null:
		return
	_hour(sim, 5)
	check(boat.home == b.id, "it gets the cutter")
	check(not sim.fleet.fishing.gangway(boat, b).is_empty(), "which lies where its crew can reach it")
	var def: BuildingDef = sim.building_defs[&"net_house"]
	var seen: Dictionary[int, bool] = {}
	var aboard := 0
	var dry := 0
	var nets := 0
	var landed := 0
	var before := 0
	var away_from_ship := true
	var early := true
	var saves: Dictionary[String, bool] = {}
	var back := -1
	var out := -1
	var step_max := 0
	while sim.calendar.minute_of_day(sim.tick) != 21 * 60:
		var t := Time.get_ticks_usec()
		sim.step()
		step_max = maxi(step_max, Time.get_ticks_usec() - t)
		seen[boat.phase] = true
		var minute := sim.calendar.minute_of_day(sim.tick)
		if boat.phase == Boat.Phase.OUT:
			if out < 0:
				out = minute
				aboard = boat.crew.size()
				nets = boat.casts_planned()
			if boat.hauled == 0 and b.output.get(&"fish", 0) + boat.hold > 0:
				early = false
			if boat.net_at(sim.tick) == 0 and not saves.has("n"):
				saves["n"] = true
				_same_after_load(sim, "with a net out")
		if boat.phase >= Boat.Phase.SAIL and boat.phase != Boat.Phase.MOORED:
			var at := boat.pose(sim.tick)
			if not SeaChart.free_water(sim, Vector2i(Vector2(at.x, at.y).floor())):
				dry += 1
			for id: int in boat.crew:
				away_from_ship = away_from_ship and sim.population.citizens[id].act == Citizen.Act.CREW
		if boat.phase == Boat.Phase.MOORED and out >= 0 and back < 0:
			back = minute
			before = boat.hold
			_same_after_load(sim, "back at the pier")
		var now: int = b.output.get(&"fish", 0)
		landed = maxi(landed, now)
	print("     out %s back %s, %d nets, %d fish, slowest step %.1f ms" % [_clock(out), _clock(back), nets, before, step_max / 1000.0])
	check(out > 0 and aboard == def.workers, "the whole crew goes out (%d)" % aboard)
	check(early, "no fish before the first net is in")
	check(dry == 0, "it stays over deep water")
	check(away_from_ship, "all stay on board")
	check(nets >= 2 and before >= nets * 10 and before <= SeaFishing.HOLD, "a good catch")
	check(back > 0 and back <= sim.balance.work_end_minute - 40, "back in good time")
	check(boat.hold == 0, "all is carried ashore")
	check(sim.population.citizens.values().all(func(c: Citizen) -> bool: return c.fish == 0), "nobody keeps a basket")
	_hour(sim, 23)
	var home := true
	for c: Citizen in sim.workforce.workers_of(b.id):
		home = home and c.act == Citizen.Act.HOME  # (or on the long way to the camp)
	check(home and boat.crew.is_empty(), "at night they are at home")
	# the house is pulled down while they are out
	_hour(sim, 6)
	for i: int in 700:
		sim.step()
		if boat.phase == Boat.Phase.OUT:
			break
	check(boat.phase == Boat.Phase.OUT, "the next day they go again")
	var crew := boat.crew.duplicate()
	sim.buildings.demolish(b.id)
	for i: int in 900:
		sim.step()
		if boat.phase == Boat.Phase.MOORED:
			break
	check(boat.phase == Boat.Phase.MOORED and boat.crew.is_empty() and boat.home == 0, "without a net house the boat comes home")
	_hour(sim, 23)
	for id: int in crew:
		home = home and sim.population.citizens[id].act == Citizen.Act.HOME
	check(home, "and its crew too")


func _clock(minute: int) -> String:
	return "%d:%02d" % [floori(minute / 60.0), minute % 60]


func _troubles() -> void:
	var sim := _sim()
	var yard := _yard(sim)
	var shore := Vector2i(yard.origin.x - 24, yard.origin.y - 4)
	var b := _build(sim, &"net_house", shore)
	_hour(sim, 10)
	check(b.status == ProductionSystem.Status.NO_CUTTER, "without a cutter it says so")
	var boat := _launch(sim, yard, "Foka")
	sim.step()
	_hour(sim, 10)
	check(boat.home == b.id and boat.out == Vector2i.ZERO and b.status == ProductionSystem.Status.NO_PIER, "at anchor nobody can go on board")
	_pier(sim, yard)
	for i: int in 500:
		sim.step()
		if boat.out != Vector2i.ZERO and boat.phase == Boat.Phase.MOORED:
			break
	check(boat.out != Vector2i.ZERO, "it moves to the pier once there is one")
	b.wanted_workers = 1
	sim.workforce.mark_changed()
	_hour(sim, 10)
	check(b.status == ProductionSystem.Status.SMALL_CREW and boat.phase == Boat.Phase.MOORED, "nobody sails alone")
