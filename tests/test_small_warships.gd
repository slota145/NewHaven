extends "res://tests/test_big_shipyard.gd"
## The schooner and the gunboat, both from the small yard: a schooner is hauled up there for its four guns; a gunboat is
## built with its one big gun, which fires ahead, throws the boat back, costs half a barrel, breaks a whole rope of targets
## and holds its own in a battle.


func run() -> void:
	var sim := _sim()
	sim.weather.forced = 0.0
	sim.harbour.next_tick = 1 << 40
	var yard := _small_yard(sim)
	_small_pier(sim, yard)
	sim.population.add_settlers(12, 0)
	yard.wanted_workers = 4
	sim.workforce.mark_changed()
	_schooner(sim, yard)
	_gunboat(sim, yard)
	_looks()
	_battles()


func _small_yard(sim: Simulation) -> Building:
	sim.stockpile.add_all({&"bread": 3000, &"wood": 900, &"planks": 900, &"stone": 300} as Dictionary[StringName, int])
	var s := ShoreFace.nearest(sim, sim.building_defs[&"shipyard"], Vector2i(roundi(sim.region.size * 0.5), sim.region.size - 40), 70)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"shipyard", Vector2i(s.x, s.y), s.z)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	return b


func _small_pier(sim: Simulation, b: Building) -> void:
	for dx: int in [-24, -30, 28, 34, 40]:
		var x := b.origin.x + dx
		var z := sim.region.size - 1
		while z > 0 and sim.region.is_water(x, z):
			z -= 1
		var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + 2, mini(z + 30, sim.region.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
			return
	check(false, "a place for a pier")


func _moored(sim: Simulation, kind: StringName) -> Boat:
	for boat: Boat in sim.fleet.boats.values():
		if boat.kind == kind and boat.phase == Boat.Phase.MOORED:
			return boat
	return null


func _schooner(sim: Simulation, b: Building) -> void:
	var def: ShipDef = sim.ship_defs[&"schooner"]
	check(not def.big and def.speed > 1.2 and def.hold < (sim.ship_defs[&"cog"] as ShipDef).hold, "fast, with little room")
	check(def.stage_cost[&"wood"] + def.stage_cost[&"planks"] < (sim.ship_defs[&"cutter"] as ShipDef).stage_cost[&"wood"] + (sim.ship_defs[&"cutter"] as ShipDef).stage_cost[&"planks"] + 1, "and cheap")
	sim.fleet.order(b.id, "Smukła", &"schooner")
	b.order.stage = b.order.stages()
	check(_until(sim, func() -> bool: return _moored(sim, &"schooner") != null, 3), "a schooner at the pier")
	var boat := _moored(sim, &"schooner")
	if boat == null:
		return
	check(sim.fleet.trade.trades(boat) and not Gunnery.armed(boat) and sim.gunnery.suits(boat), "it trades, and may get guns")
	check(sim.gunnery.candidates(sim.building_defs[&"shipyard"]).has(boat) and sim.gunnery.candidates(sim.building_defs[&"big_shipyard"]).is_empty(), "in the small yard, not in the big one")
	sim.stockpile.add_all({&"cannon": 4, &"powder": 5} as Dictionary[StringName, int])
	sim.submit(ArmShipCommand.new(b.id, boat.id, true))
	sim.step()
	check(b.order != null and b.order.waits and sim.gunnery.short() == 4, "the yard waits for it, four guns are needed")
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.HAUL, 2), "it is hauled up")
	_same_small(sim, "on the ropes")
	check(_until(sim, func() -> bool: return b.order == null or b.order.stage >= 1, 5), "people cut the ports")
	_until(sim, func() -> bool: return b.order == null or b.order.ready(), 9)
	check(_until(sim, func() -> bool: return _moored(sim, &"schooner") != null, 3), "and it is back at the pier")
	boat = _moored(sim, &"schooner")
	check(boat != null and boat.guns == 4 and Gunnery.sides(boat) == 2 and Gunnery.ways(boat) == ([-1, 1] as Array[int]) and sim.stockpile.amount(&"cannon") == 0, "with two guns on each side")
	check(boat != null and _until(sim, func() -> bool: return boat.powder == 2, 3), "and powder")


func _same_small(sim: Simulation, what: String) -> void:
	_same(sim, what)


func _gunboat(sim: Simulation, b: Building) -> void:
	var def: ShipDef = sim.ship_defs[&"gunboat"]
	sim.fleet.order(b.id, "Wróbelek", &"gunboat")
	check(b.order != null, "ordered")
	check(not ProductionSystem.needs(b, sim.building_defs[b.def_id]).has(&"cannon"), "the first stages are of wood")
	b.order.stage = ShipOrder.STAGES - 1
	check(ProductionSystem.needs(b, sim.building_defs[b.def_id])[&"cannon"] == def.last_cost[&"cannon"] and sim.gunnery.short() == 3, "the last one takes the iron of three guns")
	sim.stockpile.add(&"cannon", 3)
	check(_until(sim, func() -> bool: return b.cycle_active, 3), "they are brought")
	var before: int = sim.stockpile.amount(&"cannon")
	sim.submit(OrderShipCommand.new(b.id, "", true))
	sim.step()
	check(b.order == null and before == 0 and sim.stockpile.amount(&"cannon") == 3, "called off: none is lost (%d)" % sim.stockpile.amount(&"cannon"))
	sim.fleet.order(b.id, "Wróbelek", &"gunboat")
	b.order.stage = ShipOrder.STAGES
	check(_until(sim, func() -> bool: return _moored(sim, &"gunboat") != null, 3), "a gunboat at the pier")
	var boat := _moored(sim, &"gunboat")
	if boat == null:
		return
	check(boat.guns == 1 and Gunnery.bow_gun(boat) and Gunnery.sides(boat) == 1 and Gunnery.ways(boat) == ([Cannonade.AHEAD] as Array[int]), "with one gun that looks ahead")
	check(not sim.gunnery.suits(boat) and not sim.fleet.trade.trades(boat), "nobody takes that away, and it does not trade")
	sim.stockpile.add(&"powder", 5)
	check(_until(sim, func() -> bool: return boat.powder == 3, 3), "its sailors fetch powder (%d)" % boat.powder)
	var size := float(sim.region.size)
	boat.phase = Boat.Phase.HELM
	boat.track.clear()
	var at := Vector2(size * 0.5, size + 20.0)
	boat.add_key(sim.tick, at, 0.0)
	check(not sim.gunnery.fire(boat, 1), "it has no sides")
	var shot := Cannonade.aim(at, 0.0, Cannonade.AHEAD, 0.1, 50.0)
	check(absf(shot[2] - 0.1) < 0.001 and Cannonade.mark(shot, 0, 1, Cannonade.AHEAD).y > at.y + 45.0, "it shoots ahead")
	var practice := sim.gunnery.practice
	while practice.barrels.size() < Practice.ROPES * Practice.EACH:
		practice.barrels.append([0.0, 0.0, -1, sim.tick])
	for i: int in practice.barrels.size():
		var p := Cannonade.mark(shot, 0, 1, Cannonade.AHEAD) + Vector2((i - 1) * 2.4, 0.0) if i < 3 else Vector2(size * 0.5 + 300.0 + i * 5.0, size + 400.0)
		practice.barrels[i] = [p.x, p.y, -1, sim.tick]
	sim.submit(GovernorFiresCommand.new(Cannonade.AHEAD, shot[2], shot[3]))
	sim.governor.helm.aboard = boat.id
	sim.step()
	check(sim.gunnery.since(boat, Cannonade.AHEAD) >= 0 and boat.powder == 2 and boat.open_keg, "a shot costs half a barrel")
	var hits := practice.hits
	for i: int in 30:
		sim.step()
	check(practice.hits - hits >= 2, "one splash takes more than one barrel (%d)" % (practice.hits - hits))
	sim.governor.helm.aboard = 0


func _looks() -> void:
	for kind: StringName in [&"schooner", &"gunboat"]:
		var look := ShipLook.of(kind)
		var faces := 0
		for part: ArrayMesh in look.ready_parts():
			faces += part.get_faces().size() / 3
		check(faces < 22000, "%s is not too heavy (%d)" % [kind, faces])
		for place: Vector3 in [look.helm, look.bow_hand]:
			check(look.side(place.y + 0.3, place.z) > absf(place.x) + 0.25, "%s: people stand on deck" % kind)
	check(BowGun.back_by(-1.0) == 0.0 and BowGun.back_by(2.0) > 1.0 and BowGun.back_by(30.0) == 0.0, "the gun runs back and is hauled forward")
	check(BowGun.AT.z - BowGun.RUNS - 1.02 * BowGun.BIG > GunboatLook.MAST_Z + 0.2, "but never into the mast")
	for i: int in 4:
		for j: int in i:
			check(ShipWork.PULLERS[i].distance_to(ShipWork.PULLERS[j]) > 0.9, "nobody pulls inside another")


func _boat(kind: StringName) -> Boat:
	var b := Boat.new()
	b.kind = kind
	b.name = "Wróbelek"
	b.guns = (defs.ships[kind] as ShipDef).guns
	return b


## A captain on our side against one of the Ravens.
func _battles() -> void:
	var back := BattleShip.thrown_back(0.0)
	check(back < -2.0 and BattleShip.thrown_back(9.0) < 0.0, "it is thrown back, whatever its speed")
	for kind: StringName in [&"schooner", &"gunboat"]:
		var wins := 0
		var fired := 0
		var hit := 0
		var kicks := 0
		for n: int in 6:
			var b := SeaBattle.meeting(n * 17 + 3, _boat(kind), Vector3(100, 100, 0.4))
			var me := b.flagship()
			me.captain = Captain.new()
			me.captain.errs = 4.0
			me.captain.loads = SeaBattle.LOADS + 6
			while b.state == SeaBattle.State.FIGHT and b.steps < 20 * 900:
				b.step()
				kicks += int(me.kicked)
				me.kicked = false
				b.events.clear()
			check(b.state != SeaBattle.State.FIGHT, "%s: it comes to an end (%d s, %s, %d fired, %d hit)" % [kind, roundi(b.steps * SeaBattle.STEP_SECONDS), "won" if b.state == SeaBattle.State.WON else "lost", b.fired, b.hits])
			wins += int(b.state == SeaBattle.State.WON)
			fired += b.fired
			hit += b.hits
		check(wins >= 2 and wins <= 6 and hit > 0, "%s wins some battles even alone (%d of 6, %d fired, %d hit)" % [kind, wins, fired, hit])
		check((kicks > 0) == (kind == &"gunboat") and (kicks <= fired), "only the big gun throws the ship back (%d)" % kicks)
