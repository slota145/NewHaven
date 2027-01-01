extends "res://tests/test_small_warships.gd"
## The governor's yacht from the small yard: fast, without a hold or guns, at home at a small pier; its hook reaches
## farther, fish from its deck come ashore, and everything on deck has its place.


func run() -> void:
	var sim := _sim()
	sim.weather.forced = 0.0
	sim.harbour.next_tick = 1 << 40
	_look_at_it()
	var yard := _small_yard(sim)
	_small_pier(sim, yard)
	sim.stockpile.add(&"gold", 20)
	sim.population.add_settlers(12, 0)
	yard.wanted_workers = 4
	sim.workforce.mark_changed()
	var def: ShipDef = sim.ship_defs[&"yacht"]
	check(not def.big and def.hold == 0 and def.guns == 0 and def.privilege == &"", "a toy: no goods, no guns, no book")
	for other: ShipDef in sim.ship_defs.values():
		check(other == def or other.speed < def.speed or other.nimble < def.nimble, "quicker than %s" % other.display_name)
	sim.fleet.order(yard.id, "Druga Herbata", &"yacht")
	check(_until(sim, func() -> bool: return _moored(sim, &"yacht") != null, 14), "built by four people with gold (stage %s, %s, %s)" % [yard.order.stage if yard.order else "-", [yard.input, sim.stockpile.amount(&"gold")], sim.fleet.boats.values().map(func(b: Boat) -> int: return b.phase)])
	check(sim.stockpile.amount(&"gold") < 20, "for a little gold")
	var boat := _moored(sim, &"yacht")
	if boat == null:
		return
	check(not Gunnery.armed(boat), "nobody puts a gun on it")
	check(not sim.gunnery.suits(boat) and not sim.fleet.trade.trades(boat), "nor goods")
	_sails(sim, boat)


func _sails(sim: Simulation, boat: Boat) -> void:
	var helm := sim.governor.helm
	helm.stow_fish(3)
	check(helm.hold.is_empty(), "no fish from a pier")
	helm.board(boat.id)
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.HELM, 1), "the governor is on board")
	check(_until(sim, func() -> bool: return helm.afloat(), 1), "and out")
	sim.submit(GovernorCatchesCommand.new(3))
	sim.submit(GovernorCatchesCommand.new(-2))
	sim.apply_commands()
	check(helm.hold.get(&"fish", 0) == 3, "three fish below")
	# a crate six metres away is near enough for the hook, but not for other ships
	var crates := helm.drifting()
	check(not crates.is_empty(), "something drifts by")
	if crates.is_empty():
		return
	var there: Vector2 = crates.values()[0][0]
	var def := sim.fleet.def_of(&"yacht")
	check(6.0 > def.half_width + GovernorHelm.REACH and 6.0 < def.half_width + GovernorHelm.REACH + def.hook, "the hook makes the difference")
	boat.track.clear()
	boat.add_key(sim.tick, there + Vector2(6.0, 0.0), 0.0)
	boat.add_key(sim.tick + 100, there + Vector2(6.0, 0.0), 0.0)
	helm._fish(boat, there + Vector2(6.0, 0.0), 0.0)
	check(helm.fished == 1 and helm.latest.size() == 2 and (helm.latest[0] as Vector2).distance_to(there) < 1.5, "caught: %s" % [helm.latest])


func _look_at_it() -> void:
	var look := ShipLook.of(&"yacht") as YachtLook
	check(look != null, "it has a look of its own")
	var hull := look.hull(1.0)
	var box := hull.get_aabb()
	check(hull.get_faces().size() / 3 < 40000, "%d triangles" % (hull.get_faces().size() / 3))
	check(box.size.z > 9.0 and box.size.z < 11.5 and box.size.x < 2.0 * 1.85, "about 9 x 3 m: %s" % box)
	for at: Vector3 in [look.helm, look.angler, look.hooker]:
		check(is_equal_approx(at.y, look.deck(at.z)) and absf(at.x) < look.half_width(at.y + 0.3, at.z), "%s stands on deck" % at)
	check(look.helm.distance_to(Vector3(look.armchair.x, look.helm.y, look.armchair.z)) > 0.55, "nobody stands in the armchair")
	for at: Vector3 in look.crates:
		check(absf(at.x) + 0.3 < look.half_width(1.2, at.z), "a crate at %s fits" % at)
	var cloth := look.awning().get_aabb()
	check(cloth.position.y > YachtLook.DECK - 0.1 and cloth.end.y < YachtLook.BOOM, "the awning is between the deck and the boom")
	var steered := 0
	for kind: StringName in defs.ships:
		if kind == &"yacht":
			continue
		steered += 1 if ShipLook.of(kind).armchair != Vector3.INF else 0
	check(steered == 0, "others stand at the wheel")
