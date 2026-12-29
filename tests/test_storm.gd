extends "res://tests/test_base.gd"
## Storms and amber: when they come, ships that wait for the end, lumps on the beaches, children who find them and bring
## them to a store, and the sun of amber on the bow of a ship.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_calendar()
	_port()
	_beach()
	_grown()
	_nobody()
	_sun()


func _sim(children := 4, seed_ := 1234) -> Simulation:
	var setup: GameSetup = defs.setup(&"peaceful")
	setup.world_seed = seed_
	setup.starting_families = 3
	setup.starting_children = children
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, {}, {}, defs.ships)
	sim.stockpile.add(&"bread", 5000)
	return sim


## The first day with a storm.
func _storm_day(sim: Simulation) -> int:
	for day: int in 40:
		var s := sim.weather.shower_of(day)
		if s and s.gale:
			return day
	return -1


func _calendar() -> void:
	var sim := _sim()
	var count: Array[int] = [0, 0, 0, 0]
	var fits := true
	for day: int in 480:
		var s := sim.weather.shower_of(day)
		if s and s.gale:
			count[sim.calendar.season(day * DAY)] += 1
			fits = fits and s.from >= day * DAY + 13 * 60 and s.to + Weather.CALMS <= (day + 1) * DAY and s.heavy == 1.0
	check(count[2] == 20 and count[3] == 0 and count[0] in range(4, 17) and count[1] in range(2, 14), "storms in 20 years by season: %s" % str(count))
	check(fits, "they come in the afternoon and are gone by midnight")
	var day := _storm_day(sim)
	var s := sim.weather.shower_of(day)
	var w := sim.weather
	check(w.gale_at(s.from - Weather.BLOWS_UP - 1.0) == 0.0 and w.gale_at(s.from - 20.0) > 0.2 and w.gale_at(s.from + 60.0) == 1.0 and w.gale_at(s.to + Weather.CALMS) == 0.0, "the wind rises, blows and calms down")
	sim.tick = s.from - Weather.BLOWS_UP
	w.step()
	check(sim.chronicle.entries.any(func(e: Dictionary) -> bool: return e["k"] == &"storm") and ChronicleText.line({"k": "storm"}) != "storm", "it is announced")
	w.forced = 0.0
	check(w.gale_at(s.from + 60.0) == 0.0 and not w.rough(), "none when the weather is held dry")


func _port() -> void:
	var sim := _sim()
	var day := _storm_day(sim)
	var s := sim.weather.shower_of(day)
	var sails: Array[bool] = []
	for tick: int in [s.from - Weather.RISES - 10, s.from - 60, s.from + 60, s.to + 30, (day + 1) * DAY + 30, (day + 1) * DAY + 6 * 60 + 5]:
		sim.tick = tick
		sails.append(sim.fleet.voyage.may_sail())
	check(sails == ([true, false, false, false, false, true] as Array[bool]), "ships sail before the storm and the morning after: %s" % str(sails))
	sim.tick = day * DAY + 7 * 60
	check(sim.fleet.fishing._time_left() == s.from - 20 - sim.tick, "the cutter is back before it")
	sim.tick = s.from + 30
	check(sim.fleet.fishing._time_left() < 0, "and does not go out in it")
	sim.tick = day * DAY + HarbourSystem.LEAVE_MINUTE
	check(not sim.harbour._may_leave(), "the king's ship stays")
	sim.tick = (day + 1) * DAY + 60
	check(not sim.harbour._may_leave(), "also in the night after it")
	sim.tick = (day + 1) * DAY + 6 * 60
	check(sim.harbour._may_leave(), "and leaves in the morning")


## All the amber there is, wherever it is.
func _all(sim: Simulation) -> int:
	var n := sim.stockpile.amount(&"amber")
	for cell: int in sim.amber.lumps:
		n += Amber.worth(cell)
	for c: Citizen in sim.population.citizens.values():
		n += c.basket if c.basket_good == &"amber" else 0
	return n


func _beach() -> void:
	var sim := _sim()
	var day := _storm_day(sim)
	sim.tick = day * DAY + 12 * 60
	for i: int in 12 * 60:
		sim.step()
	var lumps := sim.amber.lumps.size()
	check(lumps >= 5 and sim.amber.storms == 1, "the storm leaves lumps on the beach (%d)" % lumps)
	check(sim.amber.lumps.keys().all(func(cell: int) -> bool: return sim.region.terrain[cell] == RegionMap.SAND), "on the sand")
	var all := _all(sim)
	var most := 0
	var crowd := 0
	var early := false
	var saved := false
	for i: int in 19 * 60:
		sim.step()
		most = maxi(most, sim.amber.seekers.size())
		crowd = 0
		for c: Citizen in sim.population.citizens.values():
			crowd += 1 if c.act == Citizen.Act.BEACH and c.walk == null else 0
			early = early or c.act == Citizen.Act.BEACH and sim.calendar.minute_of_day(sim.tick) < 6 * 60
		if not saved and crowd > 0 and sim.amber.lumps.size() < lumps:
			saved = true
			var again := _sim()
			again.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())) as Dictionary)
			check(JSON.stringify(again.amber.to_dict()) == JSON.stringify(sim.amber.to_dict()) and _all(again) == _all(sim), "all of it is saved in the middle")
			for k: int in 300:
				again.step()
			check(again.stockpile.amount(&"amber") > 0, "and goes on after loading")
	check(saved and most in range(1, Amber.SEEKERS + 1) and not early, "some go to look for it in the morning (%d at once)" % most)
	check(_all(sim) == all and sim.stockpile.amount(&"amber") > 0 and sim.amber.found == sim.stockpile.amount(&"amber"), "what is found counts in the store: %d of %d" % [sim.stockpile.amount(&"amber"), all])
	check(sim.chronicle.entries.any(func(e: Dictionary) -> bool: return e["k"] == &"first_amber"), "and the chronicle knows it")
	for k: String in ["amber_shore", "first_amber", "ship_sun"]:
		check(ChronicleText.line({"k": k, "a": ["Ola"]}) != k, "there is a line for %s" % k)


## Without children those who have no trade go, two at most.
func _grown() -> void:
	var sim := _sim(0)
	sim.tick = 13 * DAY + 5 * 60
	sim.weather.forced = 0.0
	sim.amber.wash_up()
	var most := 0
	for i: int in 13 * 60:
		sim.step()
		most = maxi(most, sim.amber.seekers.size())
	check(most in [1, 2] and sim.stockpile.amount(&"amber") > 0, "grown-ups find it too (%d at once, %d found)" % [most, sim.stockpile.amount(&"amber")])


func _nobody() -> void:
	var sim := _sim()
	sim.tick = 13 * DAY + 20 * 60
	sim.weather.forced = 0.0
	sim.amber.wash_up()
	check(not sim.amber.lumps.is_empty(), "there are lumps")
	sim.tick += Amber.STAYS * DAY
	sim.amber.step()
	check(sim.amber.lumps.is_empty(), "the sea takes back what nobody found")


func _sun() -> void:
	var sim := _sim()
	var boat := Boat.new()
	boat.id = 5
	boat.name = "Grosik"
	boat.kind = &"cog"
	boat.phase = Boat.Phase.MOORED
	boat.add_key(0, Vector2(10, 10), 0.0)
	sim.fleet.boats[5] = boat
	var trade := sim.fleet.trade
	var cargo: Dictionary[StringName, int] = {&"cheese": 40}
	var plain := trade.worth(cargo, trade.renown_of(boat))
	sim.amber.found = 1
	check(not trade.adorn(5), "without amber there is no sun")
	sim.stockpile.add(&"amber", 20)
	AdornShipCommand.new(5).apply(sim)
	check(boat.sun and sim.stockpile.amount(&"amber") == 12, "the ship has its sun, paid once")
	check(not trade.adorn(5) and sim.stockpile.amount(&"amber") == 12, "and only one")
	check(trade.worth(cargo, trade.renown_of(boat)) > plain, "they pay more over there")
	check(Boat.from_dict(JSON.parse_string(JSON.stringify(boat.to_dict())) as Dictionary).sun, "it is saved")
