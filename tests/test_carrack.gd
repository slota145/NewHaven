extends "res://tests/test_galleon.gd"
## The carrack: a castle that swims. Slow, hard to hurt, in no mood to turn, and the only ship that leaves in a storm.


func run() -> void:
	_kind = &"carrack"
	_tip = 16.3
	# two castles have more walls
	_most = 45000
	var sim := _sim()
	sim.privilege_defs = defs.privileges
	var yard := _yard(sim)
	sim.stockpile.add_all({&"gold": 200, &"wool": 200} as Dictionary[StringName, int])
	sim.submit(OrderShipCommand.new(yard.id, "Śpiący Niedźwiedź", false, _kind))
	sim.step()
	check(yard.order != null and yard.order.kind == _kind, "ordered without a privilege")
	if yard.order == null:
		return
	_shape(yard)
	_galleon_life(sim, yard)
	_old_castle()
	_storm(sim)


func _old_castle() -> void:
	var look := ShipLook.of(_kind) as CarrackLook
	check(look.bow_at(5.0) > look.bow_at(2.0) + 1.2, "the castle leans out over the water (%.1f, %.1f)" % [look.bow_at(5.0), look.bow_at(2.0)])
	check(look.deck(9.0) > look.deck(0.0) + 3.0 and look.deck(-10.0) > look.deck(9.0), "high at the bow, higher at the stern")
	var h := WarHull.of(_kind)
	for other: StringName in defs.ships:
		var d: ShipDef = defs.ships[other]
		if other == _kind or d.guns == 0:
			continue
		check(WarHull.of(other).strength < h.strength, "it stands more than: %s" % other)
		check(d.nimble >= (defs.ships[_kind] as ShipDef).nimble and WarHull.of(other).quick >= h.quick, "%s is no slower" % other)
	check(is_equal_approx(h.nimble, (defs.ships[_kind] as ShipDef).nimble), "the same helm in the bay and in a battle")
	check(look.war_hull().get_faces().size() > look.ready_parts()[0].get_faces().size(), "small guns on the castles of the warship only")


func _storm(sim: Simulation) -> void:
	if sim.fleet.boats.is_empty():
		return
	var boat: Boat = sim.fleet.boats.values()[0]
	var cog := Boat.new()
	cog.kind = &"cog"
	sim.weather.forced = -1.0
	var day := 1
	while day < 400:
		var s := sim.weather.shower_of(day)
		var minute := (s.from + 60) % GameCalendar.MINUTES_PER_DAY if s else 0
		if s and s.gale and minute > SeaVoyage.OUT_FROM and minute < SeaVoyage.OUT_TO:
			sim.tick = s.from + 60
			break
		day += 1
	check(sim.weather.rough(), "a storm on day %d" % day)
	check(not sim.fleet.voyage.may_sail() and not sim.fleet.voyage.may_sail(cog) and sim.fleet.voyage.may_sail(boat), "everybody stays in the harbour, only the carrack does not")
	boat.phase = Boat.Phase.MOORED
	check(sim.governor.helm.refuses(boat) != GovernorHelm.No.STORM, "nor does the governor on board of it")
