extends "res://tests/test_big_shipyard.gd"
## The captured raven: nobody can order one, the first hard commission won brings it, it comes in when there is room, people wave,
## and the other ravens do not notice anything until it fires.


func run() -> void:
	var def: ShipDef = defs.ships[RavenPrize.KIND]
	check(def.prize and def.stage_cost.is_empty() and def.guns == WarHull.of(RavenPrize.KIND).guns * 2, "a prize, and no price")
	_look_at_it(def)
	_fooled()
	_comes()


func _look_at_it(def: ShipDef) -> void:
	var look := ShipLook.of(RavenPrize.KIND)
	check(look is PrizeLook and look.gun_ports().size() * 2 == def.guns, "it has a look of its own")
	check(look.ready_parts()[0].get_faces().size() / 3 < 40000, "not too heavy (%d)" % (look.ready_parts()[0].get_faces().size() / 3))
	var one := Boat.new()
	one.kind = RavenPrize.KIND
	one.corsair = true
	check(ShipLook.look_of(one) is RavenLook and not ShipLook.look_of(one) is PrizeLook, "theirs look as they always did")
	var rig := look.rig()
	root.add_child(rig)
	rig.setup(ShaderMaterial.new(), 0.0)
	rig.pose(1.0, 0.2)
	check(rig.pennant != null and rig.find_children("*", "MeshInstance3D", true, false).size() > 11, "sails, flags and the washing")
	rig.queue_free()
	check(RavenPrize.KIND in BattlePlan.kinds(defs.ships) and RavenPrize.KIND not in BattlePlan.kinds(defs.ships, false), "in a trial battle only we have it")


func _fooled() -> void:
	var p := BattlePlan.new()
	p.ours.assign([RavenPrize.KIND])
	p.theirs.assign([&"brig", &"brig"])
	p.ravens = BattlePlan.Ravens.HARD
	var b := SeaBattle.trial(12, p, p.boats(defs.ships), Vector3.ZERO)
	var me := b.flagship()
	check(me.trusted, "one of them, surely")
	for i: int in 20 * 90:
		b.steer(me.at + Vector2(0, 1.5) * SeaBattle.STEP_SECONDS, 0.0, 1.5, 0.0, 0.3)
		b.step()
	check(b.balls.is_empty() and me.health() == 1.0 and not b.events.any(func(e: Array) -> bool: return e[0] == &"bang"), "nobody shoots at it")
	b.events.clear()
	check(b.fire(me, 1, Cannonade.aim(me.at, me.yaw, 1, Cannonade.beam(me.yaw, 1), 40.0)) and not me.trusted and b.events.any(func(e: Array) -> bool: return e[0] == &"known"), "its first broadside tells them")
	var shots := 0
	for i: int in 20 * 120:
		b.steer(me.at + Vector2(0, 1.5) * SeaBattle.STEP_SECONDS, 0.0, 1.5, 0.0, 0.3)
		b.step()
		shots += b.events.filter(func(e: Array) -> bool: return e[0] == &"bang" and e[1] != me.id).size()
		b.events.clear()
	check(shots > 8, "and now they do shoot (%d)" % shots)


func _comes() -> void:
	var sim := _sim()
	sim.weather.forced = 0.0
	sim.harbour.next_tick = 1 << 40
	var yard := _yard(sim)
	sim.fleet.order(yard.id, "", RavenPrize.KIND)
	check(yard.order == null, "no yard builds it")
	var prize := sim.gunnery.prize
	check(prize.to_win() and not prize.owed() and prize.arriving() == null, "it can be won")
	sim.population.add_settlers(24, 6)
	sim.commissions.wins[2] = 1
	prize.name = "Letnia Herbata"
	check(prize.owed() and not prize.to_win(), "won")
	_until(sim, func() -> bool: return prize.boat_id > 0, 1.2)
	check(prize.boat_id == 0 and prize.no_room, "without a quay it waits at sea")
	_quay(sim, yard)
	var most := [0]
	check(_until(sim, func() -> bool: return prize.boat_id > 0, 1.2), "there is room, it comes")
	var boat: Boat = sim.fleet.boats.get(prize.boat_id)
	if boat == null:
		return
	check(boat.name == "Letnia Herbata" and Gunnery.armed(boat) and boat.powder > 0 and not boat.visitor, "with its name and its guns")
	check(_until(sim, func() -> bool:
		most[0] = maxi(most[0], _crowd(sim))
		return boat.phase == Boat.Phase.MOORED and prize.moored >= 0, 1.0), "it is moored")
	for i: int in 120:
		sim.step()
		most[0] = maxi(most[0], _crowd(sim))
	check(most[0] >= 3 and most[0] <= RavenPrize.CROWD, "people look on, not everybody (%d)" % most[0])
	check(not prize.owed() and not prize.to_win(), "there is only the one")
	check(not sim.gunnery.suits(boat) and not sim.dressing.may(boat), "nobody takes its guns or paints it over")
	check(sim.fleet.trade.trades(boat), "it carries goods")
	var copy := RavenPrize.new(sim)
	copy.from_dict(JSON.parse_string(JSON.stringify(prize.to_dict())))
	check(copy.boat_id == prize.boat_id and copy.moored == prize.moored and copy.name == prize.name, "saved")
	_same(sim, "with the prize")
	for i: int in 300:
		sim.step()
	check(prize.arriving() == null and sim.fleet.boats.size() == 1, "then everybody goes back to work")


func _crowd(sim: Simulation) -> int:
	return sim.population.citizens.values().filter(func(c: Citizen) -> bool: return c.act == Citizen.Act.WATCH and c.walk == null and c.cell in sim.gunnery.prize.stands()).size()
