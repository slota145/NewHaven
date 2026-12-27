extends "res://tests/test_tavern.gd"
## Life in the harbour: the lamplighter goes round and every lantern burns, with or without them; sailors mend a sail on the quay
## and are back before their ship sails, fishers mend nets; and whoever had a merry evening is a little faster on the next day.


func run() -> void:
	_layout_rules()
	_scrubbing()
	_rested()
	_brisk_work()
	var sim := _sim()
	_pier(sim)
	_quay(sim)
	var chores := sim.chores
	check(chores.spots(PortLayout.Prop.SAIL).size() == 1 and chores.spots(PortLayout.Prop.NETS).size() >= 1, "a sail and nets wait on the quay (%d, %d)" % [chores.spots(PortLayout.Prop.SAIL).size(), chores.spots(PortLayout.Prop.NETS).size()])
	_lamps(sim)
	_mending(sim)
	_fishers(sim)
	_nobody(sim)


func _quay(sim: Simulation) -> void:
	sim.setup.free_building = true
	var size := sim.region.size
	for dx: int in range(8, 60, 3):
		for way: int in [-1, 1]:
			var x := roundi(size * 0.5) + dx * way
			var z := size - 1
			while z > 0 and sim.region.is_water(x, z):
				z -= 1
			var plan := sim.roads.plan(Vector2i(x, z - 1), Vector2i(x + 25 * way, mini(z + 13, size - 2)), RoadSystem.Kind.QUAY_LOW)
			var home := sim.routine.home_cell(sim.population.citizens.values()[0])
			if plan.problem == RoadSystem.Problem.NONE and absi(plan.to.x - plan.from.x) >= 20 and sim.routine.dry_way(home, sim.region.index(x, z - 2)):
				sim.roads.build(plan.from, plan.to, RoadSystem.Kind.QUAY_LOW)
				if sim.harbour.layout.props.size() >= 3 and not sim.chores.spots(PortLayout.Prop.SAIL).is_empty() and sim.harbour.layout.lanterns.any(func(l: Vector4i) -> bool: return RoadSystem.is_quay(sim.roads.kinds[sim.region.index(l.x, l.y)])):
					return
	check(false, "a wide quay is built")


func _layout_rules() -> void:
	check(PortLayout.Prop.MONUMENT == 5 and PortLayout.Prop.SAIL == 6, "the old things keep their numbers")
	check(HarbourChores.SEATS == 2 and HarbourChores.FIRST < HarbourChores.LATEST and HarbourChores.LATEST < HarbourChores.READY, "never a crowd; the round begins before dark")


## Only to be seen: a mop for everybody, and never a crowd or a stool in the air.
func _scrubbing() -> void:
	var places: Array[Vector3] = [Vector3(0.45, 2, -4), Vector3(-0.8, 1, 2.7)]
	check(HarbourWork.suds(places).get_surface_count() == 1, "suds on the deck")
	for i: int in places.size():
		for t: int in 40:
			check(HarbourWork.mopping(i, t * 0.3) < HarbourWork.LAST and HarbourWork.mopping(i, t * 0.3) >= HarbourWork.MOP, "a stroke of the mop") if t % 20 == 0 else null
	check(HarbourWork.scrubber(places[0], 0, 0.0).basis.z.x < -0.9, "at the helm across the ship")
	check(HarbourWork.lighting(0.0) >= HarbourWork.LIGHT and HarbourWork.lighting(9.0) < HarbourWork.MOP, "the pole goes up once")
	check(PersonMeshes.has_hat(PersonMeshes.LAMPLIGHTER), "the lamplighter has a hat")


func _lamps(sim: Simulation) -> void:
	var chores := sim.chores
	check(_until(sim, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == HarbourChores.PLAN + 1 and not chores.tour.is_empty(), 4), "a round is planned")
	# those on the other side of the river light up by themselves
	var lamps := sim.harbour.layout.lanterns.filter(func(l: Vector4i) -> bool:
		return chores.foot(l) >= 0 and sim.routine.dry_way(sim.routine.home_cell(sim.population.citizens[chores.keeper]), chores.foot(l))).size()
	check(chores.keeper > 0, "somebody is the lamplighter")
	check(chores.tour.size() == mini(lamps, HarbourChores.MOST_LAMPS), "past all lanterns one can walk to (%d of %d)" % [chores.tour.size(), lamps])
	var who: Citizen = sim.population.citizens[chores.keeper]
	check(who.stage != Citizen.Stage.CHILD, "a grown-up")
	check(_until(sim, func() -> bool: return chores.lit >= 1, 1), "the first one burns")
	check(who.act == Citizen.Act.LAMPS, "because somebody was there")
	_same(sim, "during the round", 60)
	var copy := _new()
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(JSON.stringify(copy.chores.to_dict()) == JSON.stringify(chores.to_dict()), "the round is saved")
	var by_hand := chores.lit
	while sim.calendar.minute_of_day(sim.tick) < HarbourChores.ALL_LIT - 1:
		var before := chores.lit
		var cell := who.cell
		var stood := who.act == Citizen.Act.LAMPS and who.walk == null
		sim.step()
		if chores.lit > before:
			check(stood and cell == chores.foot(chores.tour[before]), "lantern %d is lit from beside it" % before)
			by_hand = chores.lit
	check(by_hand * 2 >= chores.tour.size(), "lit by hand before it is dark, but for those far away (%d of %d)" % [by_hand, chores.tour.size()])
	check(_until(sim, func() -> bool: return who.act != Citizen.Act.LAMPS, 1), "then the lamplighter goes home")
	check(sim.chronicle.entries.any(func(e: Dictionary) -> bool: return String(e["k"]) == "first_lamplighter"), "the first one is remembered")
	_until(sim, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == HarbourChores.PLAN + 1, 2)
	check(chores.keeper == who.id, "the same one the next day")


func _mending(sim: Simulation) -> void:
	var chores := sim.chores
	check(_until(sim, func() -> bool: return chores.hands.any(func(h: HarbourChores.Hand) -> bool: return h.phase == HarbourChores.Phase.SITTING), 9), "sailors sit down at the sail")
	check(chores.hands.size() <= 2, "only two")
	_same(sim, "while they mend", 60)
	var ship := chores.hands[0].ship if not chores.hands.is_empty() else 0
	check(chores.recall(ship), "a ship that wants to sail waits")
	check(_until(sim, func() -> bool: return not chores.recall(ship), 1), "until they are back")
	var alone := true
	var dry := true
	for i: int in 5 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		var used := {}
		for h: HarbourChores.Hand in chores.hands:
			if h.phase != HarbourChores.Phase.GOING:
				alone = alone and not used.has([h.spot, h.seat])
				used[[h.spot, h.seat]] = true
			dry = dry and (h.phase != HarbourChores.Phase.SITTING or chores.outdoors())
			var boat: Boat = sim.fleet.boats.get(h.ship)
			alone = alone and (h.ship == 0 or boat != null and boat.phase == Boat.Phase.MOORED)
	check(alone, "each on a seat of their own, no ship leaves anybody behind")
	check(dry, "nobody sits in the rain")


## A fisher of a net house, without a cutter: there is time for the nets.
func _fishers(sim: Simulation) -> void:
	var chores := sim.chores
	var spot := chores.spots(PortLayout.Prop.NETS)[0]
	var cell := chores.seat_cell(spot, 0)
	check(cell >= 0, "one can get to a net")
	var work := Building.new()
	work.id = 9999
	work.origin = Vector2i(spot.x, spot.y)
	work.size = Vector2i(4, 4)
	var c: Citizen = null
	for o: Citizen in sim.population.citizens.values():
		if o.stage == Citizen.Stage.ADULT and o.walk == null and sim.routine.dry_way(o.cell, cell):
			c = o
			break
	check(c != null, "somebody lives on this side of the water")
	_until(sim, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 10 * 60 and chores.outdoors() and c.walk == null, 9)
	check(chores.mends(c, work, 300), "a fisher goes to the nets")
	check(_until(sim, func() -> bool: return not chores.seat_of(c).is_empty(), 1), "and sits down there")
	check(chores._taken(chores.seat_of(c)[0], chores.seat_of(c)[1]), "that seat is taken")
	check(not chores.mends(c, work, 300), "not all day long")
	check(_until(sim, func() -> bool: return chores.menders.is_empty(), 1), "then they get up")


## Without anybody free the lanterns burn all the same.
func _nobody(sim: Simulation) -> void:
	var chores := sim.chores
	for c: Citizen in sim.population.citizens.values():
		c.stage = Citizen.Stage.CHILD
	chores._plan()
	check(chores.tour.is_empty() and chores.number_of(sim.harbour.layout.lanterns[0]) == -1, "nobody goes, the lanterns light up by themselves")


func _rested() -> void:
	var sim := _sim()
	for i: int in 700:
		sim.step()
	var c: Citizen = sim.population.citizens.values()[0]
	var before := sim.routine.pace(c)
	check(not sim.tavern.rested(c) and sim.tavern.count_rested() == 0, "nobody is rested yet")
	c.rested_until = sim.tick + 500
	check(sim.tavern.rested(c) and is_equal_approx(sim.routine.pace(c), before * defs.balance.rested_pace), "a merry evening makes light feet")
	var copy := _new()
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(copy.population.citizens[c.id].rested_until == c.rested_until, "that is saved")
	for i: int in 501:
		sim.step()
	check(not sim.tavern.rested(c) and is_equal_approx(sim.routine.pace(c), before), "it wears off, and then all is as before")


func _brisk_work() -> void:
	var sim := _sim()
	var b := Building.new()
	b.id = 4321
	b.workers = 2
	var two := sim.population.citizens.values().slice(0, 2)
	for c: Citizen in two:
		c.workplace_id = b.id
		c.rested_until = 1000000
	var def: BuildingDef = defs.buildings[&"sawmill"]
	var done := 0
	for i: int in 200:
		sim.tick += 1
		sim.tavern.cheer()
		done += sim.production._hands(b, def)
	check(done == 440, "two in good spirits do a tenth more (%d instead of 400)" % done)
	two[0].rested_until = 0
	two[1].rested_until = 0
	sim.tavern.cheer()
	check(sim.production._hands(b, def) == 2, "the others work as always")
