extends "res://tests/test_big_shipyard.gd"
## A brig made a warship and an ordinary ship again: it sails to the big yard, is hauled up, gets its guns one stage after
## another and goes back into the water; its powder, its answer to a battery, broadsides in the bay, and what happens when the
## player changes their mind or tears the yard down.


func run() -> void:
	var sim := _sim()
	var yard := _yard(sim)
	sim.weather.forced = 0.0
	sim.harbour.next_tick = 1 << 40
	sim.fleet.order(yard.id, "Gruba Wanda", &"brig")
	_quay(sim, yard)
	sim.population.add_settlers(12, 0)
	yard.wanted_workers = 6
	sim.workforce.mark_changed()
	var boat := _brig(sim, yard)
	if boat == null:
		return
	_mind_changed(sim, yard, boat)
	boat = sim.fleet.boats[boat.id]
	boat = _armed(sim, yard, boat)
	if boat == null:
		return
	_powder(sim, boat)
	_helm(sim, boat)
	_answers(sim, boat)
	_undone(sim, yard, boat)


func _finish(b: Building) -> void:
	b.order.stage = b.order.stages()
	b.cycle_active = false
	b.work = 0


func _brig(sim: Simulation, b: Building) -> Boat:
	_finish(b)
	check(_until(sim, func() -> bool: return not sim.fleet.boats.is_empty() and sim.fleet.boats.values()[0].phase == Boat.Phase.MOORED, 3), "a brig at the quay")
	var boat: Boat = sim.fleet.boats.values()[0] if not sim.fleet.boats.is_empty() else null
	check(boat != null and not Gunnery.armed(boat) and sim.gunnery.suits(boat), "an ordinary one, which may become a warship")
	return boat


func _to_yard(sim: Simulation, b: Building, boat: Boat, arm: bool) -> void:
	sim.submit(ArmShipCommand.new(b.id, boat.id, arm))
	sim.step()
	check(b.order != null and b.order.refits() and b.order.waits, "the yard waits for it")


func _mind_changed(sim: Simulation, b: Building, boat: Boat) -> void:
	sim.stockpile.add_all({&"cannon": 8, &"powder": 1} as Dictionary[StringName, int])
	_to_yard(sim, b, boat, true)
	check(sim.gunnery.short() == 8, "it takes eight guns (%d)" % sim.gunnery.short())
	sim.submit(OrderShipCommand.new(b.id, "", true))
	sim.step()
	check(b.order == null, "called off before it has left")
	_to_yard(sim, b, boat, true)
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.TO_YARD, 1), "it sails to the yard")
	_same(sim, "on the way to the yard")
	var land := 0
	while boat.phase == Boat.Phase.TO_YARD:
		var at := boat.pose(sim.tick)
		land += 0 if SeaChart.free_water(sim, Vector2i(Vector2(at.x, at.y).floor()), SeaChart.BIG_DEPTH) else 1
		sim.step()
	check(boat.phase == Boat.Phase.HAUL and land == 0, "through deep water (%d)" % land)
	for i: int in 40:
		sim.step()
	sim.submit(OrderShipCommand.new(b.id, "", true))
	sim.step()
	check(b.order == null and _until(sim, func() -> bool: return boat.phase == Boat.Phase.MOORED, 1), "called off on the slipway: back to its place")
	check(boat.guns == 0 and _guns(sim, b) == 8, "no gun is lost (%d)" % _guns(sim, b))
	_to_yard(sim, b, boat, true)
	_until(sim, func() -> bool: return boat.phase == Boat.Phase.HAUL, 2)
	_same(sim, "on the ropes")
	_until(sim, func() -> bool: return b.cycle_active, 3)
	sim.submit(OrderShipCommand.new(b.id, "", true))
	sim.step()
	check(b.order and b.order.called_off and _guns(sim, b) == 8, "called off on the stocks, the guns go back (%d)" % _guns(sim, b))
	check(_until(sim, func() -> bool: return b.order == null, 2) and sim.fleet.boats.has(boat.id), "it is launched as it was")
	check(sim.fleet.boats[boat.id].guns == 0 and _guns(sim, b) == 8 and _until(sim, func() -> bool: return sim.fleet.boats[boat.id].phase == Boat.Phase.MOORED, 2), "and moors again")


## All guns there are, wherever they are.
func _guns(sim: Simulation, b: Building) -> int:
	var n: int = sim.stockpile.amount(&"cannon") + b.input.get(&"cannon", 0) + sim.logistics.carried().get(&"cannon", 0)
	for boat: Boat in sim.fleet.boats.values():
		n += boat.guns
	if b.order and b.order.refits() and not b.order.called_off:
		n += int(b.order.boat.get("guns", [0])[0]) + b.order.cost.get(&"cannon", 0) * (b.order.stage + (1 if b.cycle_active else 0))
	return n


func _armed(sim: Simulation, b: Building, boat: Boat) -> Boat:
	var id := boat.id
	var hold := sim.fleet.trade.hold_of(boat)
	var renown := sim.fleet.trade.renown_of(boat)
	_to_yard(sim, b, boat, true)
	check(_until(sim, func() -> bool: return not b.order.waits, 2), "it stands on the slipway")
	check(sim.fleet.boats.is_empty() and b.order.boat["name"] == "Gruba Wanda", "and is not in the water any more")
	_same(sim, "on the stocks")
	var before := _guns(sim, b)
	check(_until(sim, func() -> bool: return b.order == null or b.order.stage >= 1, 4), "people do the first stage")
	check(before == 8 and _guns(sim, b) == 8, "each gun is somewhere (%d)" % _guns(sim, b))
	_until(sim, func() -> bool: return b.order == null or b.order.stage >= 4, 9)
	check(b.order == null or b.order.ready(), "and the others")
	check(_until(sim, func() -> bool: return not sim.fleet.boats.is_empty() and sim.fleet.boats.values()[0].phase == Boat.Phase.MOORED, 3), "it is launched and sails to the quay")
	var war: Boat = sim.fleet.boats.get(id)
	check(war != null and war.guns == 8 and war.name == "Gruba Wanda" and war.id == id, "the same ship, with eight guns")
	if war == null:
		return null
	check(sim.fleet.trade.hold_of(war) == roundi(hold * Gunnery.ROOM), "less room on board (%d of %d)" % [sim.fleet.trade.hold_of(war), hold])
	check(sim.fleet.trade.renown_of(war) > renown, "its goods are thought to be safe")
	return war


func _powder(sim: Simulation, boat: Boat) -> void:
	sim.stockpile.add(&"powder", -sim.stockpile.amount(&"powder"))
	check(not sim.gunnery.fire(boat, 0), "without powder it is silent")
	sim.stockpile.add(&"powder", 5)
	check(_until(sim, func() -> bool: return boat.powder == 3, 3), "sailors fetch the powder (%d)" % boat.powder)
	check(sim.stockpile.amount(&"powder") == 2 and boat.kegs == 0, "three barrels of it")
	_same(sim, "with powder")


func _helm(sim: Simulation, boat: Boat) -> void:
	var helm := sim.governor.helm
	sim.submit(GovernorFiresCommand.new())
	sim.step()
	check(boat.powder == 3, "nobody fires at the pier")
	check(_until(sim, func() -> bool:
		if helm.aboard == 0:
			sim.submit(GovernorBoardsCommand.new(boat.id))
		return helm.afloat(), 2), "the governor takes the helm")
	sim.submit(GovernorFiresCommand.new())
	sim.step()
	check(boat.powder == 2 and sim.gunnery.since(boat) >= 0, "a broadside costs a barrel")
	sim.submit(GovernorFiresCommand.new())
	sim.step()
	check(boat.powder == 2, "the next one only when the smoke is gone")
	for i: int in Gunnery.length(boat):
		sim.step()
	sim.submit(GovernorFiresCommand.new())
	sim.step()
	check(boat.powder == 1 and sim.gunnery.count == 2, "and then it goes off")
	_aimed(sim, boat)
	_practice(sim, boat)
	sim.submit(GovernorDocksCommand.new())
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.MOORED, 1), "home again")
	check(sim.gunnery.practice.barrels.is_empty() and sim.gunnery.practice.hits > 0, "the barrels are taken in, the hits are remembered")


## One side after the other, with balls that only ever fall into the water.
func _aimed(sim: Simulation, boat: Boat) -> void:
	for i: int in Gunnery.length(boat):
		sim.step()
	var size := float(sim.region.size)
	boat.track.clear()
	boat.add_key(sim.tick, Vector2(size * 0.5, size + 30.0), 90.0)  # its bow to +x: the +x side looks at the land
	var sea := Cannonade.beam(PI * 0.5, -1)
	boat.powder = 1
	sim.submit(GovernorFiresCommand.new(-1, sea, 60.0))
	sim.step()
	check(boat.powder == 0 and boat.open_keg and sim.gunnery.since(boat, -1) >= 0 and sim.gunnery.since(boat, 1) < 0, "one side fires with half a barrel")
	var shot: Array[float] = boat.shots[Gunnery.at(-1)]
	check(shot.size() == 4 and is_equal_approx(shot[3], 60.0), "with balls")
	var dry := 0
	for gun: int in 4:
		var at := Cannonade.fall(shot, gun, 4, -1, sim.tick)
		dry += 0 if at.y > size and absf(at.y - (size + 90.0)) < 2.0 else 1
		dry += 0 if gun == 0 or at.x > Cannonade.fall(shot, gun - 1, 4, -1, sim.tick).x else 1
	check(dry == 0, "into the sea, in the order of the guns (%d)" % dry)
	sim.submit(GovernorFiresCommand.new(-1, sea, 60.0))
	sim.step()
	check(boat.open_keg, "that side has to be loaded first")
	sim.submit(GovernorFiresCommand.new(1, Cannonade.beam(PI * 0.5, 1) + 1.5, 90.0))
	sim.step()
	check(not boat.open_keg and sim.gunnery.since(boat, 1) >= 0, "the other side is ready at once")
	_same(sim, "while balls fly")
	var home: Array[float] = Cannonade.aim(Vector2(size * 0.5, size + 30.0), PI * 0.5, 1, 9.0, 500.0)
	check(home[3] == Cannonade.FAR and absf(wrapf(home[2] - Cannonade.beam(PI * 0.5, 1), -PI, PI)) <= Cannonade.TRAVERSE + 0.001, "guns turn only a little, and shoot only so far")
	var other := Boat.new()
	other.id = 99
	other.kind = &"cog"
	other.phase = Boat.Phase.REST
	other.add_key(sim.tick, Vector2(size * 0.5 + 6.0, size + 75.0), 0.0)
	check(Cannonade.clear(sim, shot, 4, -1, boat.id), "free water")
	sim.fleet.boats[99] = other
	check(not Cannonade.clear(sim, shot, 4, -1, boat.id), "nobody shoots at a ship")
	sim.fleet.boats.erase(99)
	var land := true
	for d: float in [30.0, 60.0, 90.0]:
		land = land and not Cannonade.clear(sim, Cannonade.aim(Vector2(size * 0.5, size - 30.0), PI * 0.5, 1, PI, d), 4, 1, boat.id) or SeaChart.free_water(sim, Vector2i(roundi(size * 0.5), roundi(size - 30.0 - d)), 0.3)
	check(land, "nor at the land")
	boat.powder = 2
	for i: int in Gunnery.length(boat):
		sim.step()


## Barrels to shoot at: a ship straight beside a rope hits all three.
func _practice(sim: Simulation, boat: Boat) -> void:
	var practice := sim.gunnery.practice
	var floating := range(practice.barrels.size()).filter(func(i: int) -> bool: return practice.floats(i)).size()
	check(floating >= Practice.EACH, "barrels float in the bay (%d)" % floating)
	var wet := 0
	for i: int in practice.barrels.size():
		wet += 1 if not practice.floats(i) or SeaChart.free_water(sim, Vector2i(practice.place(i).floor()), 1.0) else 0
	check(wet == practice.barrels.size(), "in the water")
	var size := float(sim.region.size)
	var middle := Vector2(size * 0.5, size + 35.0)
	for i: int in practice.barrels.size():  # one rope where it is easy to hit, the others far away
		var p := middle + Vector2((i - 1) * Practice.GAP, 0.0) if i < 3 else Vector2(size * 0.5 + 300.0 + i * 5.0, size + 400.0)
		practice.barrels[i] = [p.x, p.y, -1, sim.tick]
	boat.powder = 3
	boat.open_keg = false
	boat.track.clear()
	boat.add_key(sim.tick, middle + Vector2(Practice.GAP * 0.5, -45.0), 90.0)
	var shot := Cannonade.aim(middle + Vector2(Practice.GAP * 0.5, -45.0), PI * 0.5, -1, 0.0, 45.0)
	check(practice.under(shot, 4, -1) == 3, "three under the marks (%d)" % practice.under(shot, 4, -1))
	check(practice.under(Cannonade.aim(middle + Vector2(0, -45.0), PI * 0.5, -1, 0.0, 60.0), 4, -1) == 0, "none if one shoots too far")
	var ok := sim.gunnery.fire(boat, -1, shot)
	sim.step()
	check(ok and practice.waits() and practice.hits == 0, "the balls fly")
	_same(sim, "with balls over the barrels")
	for i: int in 30:
		sim.step()
	check(practice.hits == 3 and practice.best == 3 and not practice.waits(), "all three (%d)" % practice.hits)
	var told := sim.chronicle.entries.filter(func(e: Dictionary) -> bool: return e["k"] in ["first_target", "target_row"]).size()
	check(told == 2, "the chronicle knows (%d)" % told)
	for i: int in Practice.NEXT:
		sim.step()
	check(practice.floats(0) or practice.place(0).x < 0.0, "another rope is put out")
	var others := practice.ran_over()  # another ship may have been there before
	practice.barrels[0] = [size * 0.5, size + 20.0, -1, sim.tick]
	boat.track.clear()
	boat.add_key(sim.tick, Vector2(size * 0.5, size + 20.0), 0.0)
	sim.step()
	check(not practice.floats(0) and practice.hits == 3 and practice.ran_over() == others + 1, "sailing over one does not count")
	boat.powder = 2
	for i: int in Gunnery.length(boat):
		sim.step()


## A battery greets it when it comes home, and it answers with the right side before it lies at the wall.
func _answers(sim: Simulation, boat: Boat) -> void:
	var def: BuildingDef = sim.building_defs[&"battery"]
	var at := Vector2i(roundi(boat.place.x / 100.0), roundi(boat.place.y / 100.0))
	var spot := Vector3i(-1, -1, -1)
	for turn: int in 4:
		spot = HarbourCranes.nearest(sim, def, at, 40, turn)
		if spot.z >= 0:
			break
	if spot.z < 0:
		check(false, "a place for a battery")
		return
	var b: Building = sim.buildings.buildings[sim.buildings.place(def.id, Vector2i(spot.x, spot.y), spot.z)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	b.input = {&"cannon": 3, &"powder": 4}
	b.wanted_workers = 3
	b.priority = 2
	sim.population.add_settlers(4, 0)
	sim.workforce.mark_changed()
	boat.powder = 3
	sim.stockpile.add(&"stone", 200)
	sim.submit(SetSaleCommand.new(&"stone", true, sim.stockpile.amount(&"stone") - 40))
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.VOYAGE, 4), "it trades like the others")
	var fired := sim.gunnery.count
	var where := [-1]
	_until(sim, func() -> bool:
		b.input[&"powder"] = 4
		if sim.gunnery.count > fired and where[0] < 0:
			where[0] = boat.phase
			where.append(boat.fired[Gunnery.at(sim.gunnery.side_to(boat, b.middle()))] == sim.tick - 1 or boat.fired[Gunnery.at(sim.gunnery.side_to(boat, b.middle()))] == sim.tick)
			where.append(boat.end_tick() - sim.tick)
		return boat.phase == Boat.Phase.MOORED, 6)
	check(sim.gunnery.count == fired + 1 and where[0] == Boat.Phase.SAIL and where[1], "it answers the battery on its way in, with the side that looks there (%s)" % str(where))


## The guns come out again, and a yard that is torn down gives the ship back.
func _undone(sim: Simulation, b: Building, boat: Boat) -> void:
	var id := boat.id
	var all := _guns(sim, b)
	_until(sim, func() -> bool: return boat.phase == Boat.Phase.MOORED and boat.cargo.is_empty(), 3)
	sim.submit(SetSaleCommand.new(&"stone", false, 0))
	_to_yard(sim, b, boat, false)
	check(_until(sim, func() -> bool: return b.order == null, 12), "its guns are taken out")
	var plain: Boat = sim.fleet.boats.get(id)
	check(plain != null and plain.guns == 0 and plain.powder == 0 and _guns(sim, b) == all, "an ordinary ship, and the guns are in the stores")
	if plain == null:
		return
	_until(sim, func() -> bool: return plain.phase == Boat.Phase.MOORED, 3)
	_to_yard(sim, b, plain, true)
	_until(sim, func() -> bool: return not b.order.waits, 3)
	check(sim.fleet.boats.is_empty(), "on the stocks once more")
	sim.buildings.demolish(b.id)
	var back: Boat = sim.fleet.boats.get(id)
	check(back != null and _guns(sim, b) >= all, "the yard is torn down, the ship is saved")
	check(back != null and _until(sim, func() -> bool: return back.phase == Boat.Phase.MOORED, 2), "and finds a place")
