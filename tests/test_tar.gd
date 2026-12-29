extends "res://tests/test_sea_trade.gd"
## Tar: a yard that makes it from wood in every land, sailors who fetch it barrel by barrel and tar their ship, and a tarred
## ship that sails faster and is back a day sooner. No ship is any worse without tar.


func run() -> void:
	_works()
	_work()
	var sim := _sim()
	var yard := _yard(sim)
	_pier(sim, yard)
	yard.order = null
	sim.submit(OrderShipCommand.new(yard.id, "Grosik", false, &"cog"))
	sim.step()
	var boat := _launch(sim, yard)
	_no_tar(sim, boat)
	_not_enough(sim, boat)
	_hull(sim, boat)
	_faster(sim, boat)
	_called_back(sim, boat)
	_too_late(sim, boat)


func _works() -> void:
	var def: BuildingDef = defs.buildings[&"tar_yard"]
	check(def.land == &"" and def.recipe_outputs.has(&"tar") and def.recipe_inputs.keys() == [&"wood"], "tar from wood, in every land")
	var sim := _sim()
	var size := sim.region.size
	@warning_ignore("integer_division")
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var b: Building = null
	for r: int in range(8, 60, 3):
		for x: int in range(-r, r + 1, 3):
			if b == null and sim.buildings.check(&"tar_yard", camp + Vector2i(x, -r), 0) == BuildingSystem.Problem.NONE:
				b = sim.buildings.buildings[sim.buildings.place(&"tar_yard", camp + Vector2i(x, -r), 0)]
	check(b != null, "there is a place for a tar yard")
	if b == null:
		return
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	for i: int in 3 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
	var made: int = sim.stockpile.amount(&"tar") + b.output.get(&"tar", 0)
	print("three days: %d barrels of tar" % made)
	check(made >= 6, "tar in three days (%d)" % made)


func _work() -> void:
	var lot := Rect2(-6.5, -5.5, 13.0, 11.0)
	for turn: int in 2:
		for i: int in 100:
			var p := i / 100.0
			var at := TarWork.place(turn, p)
			var pose := TarWork.pose(turn, p, i * 0.37)
			var from_kiln := Vector2(at.x, at.y).distance_to(TarModels.KILN)
			if not lot.has_point(Vector2(at.x, at.y)) or pose >= TarWork.LAST or from_kiln < TarModels.KILN_R:
				check(false, "%d at %.2f: %s, pose %.1f" % [turn, p, at, pose])


func _no_tar(sim: Simulation, boat: Boat) -> void:
	var def: ShipDef = defs.ships[&"cog"]
	for i: int in 600:
		sim.step()
	check(sim.tarring.ship == 0 and not sim.tarring.tarred(boat), "nobody goes for tar when there is none")
	check(is_equal_approx(sim.tarring.speed_of(boat), def.speed) and sim.tarring.days_away(boat, 2) == 2, "and the ship is as fast as ever")
	check(defs.ships[&"cutter"].tar == 0, "cutters have no sailors on board who could do it")


func _not_enough(sim: Simulation, boat: Boat) -> void:
	sim.stockpile.add(&"tar", sim.tarring.needs(boat) - 1)
	for i: int in GameCalendar.MINUTES_PER_DAY:
		sim.step()
	check(sim.tarring.ship == 0 and sim.stockpile.amount(&"tar") == sim.tarring.needs(boat) - 1, "half a hull is not begun")


func _tar_of(sim: Simulation, boat: Boat) -> int:
	return sim.stockpile.amount(&"tar") + boat.tar + sim.tarring.hands.filter(func(h: HullTarring.Hand) -> bool: return h.phase == HullTarring.Phase.BRING).size()


func _hull(sim: Simulation, boat: Boat) -> void:
	var job := sim.tarring
	var need := job.needs(boat)
	sim.stockpile.add(&"tar", 3)
	var all := _tar_of(sim, boat)
	check(_until(sim, func() -> bool: return job.ship == boat.id, 4), "two sailors go for tar")
	check(job.hands.size() == HullTarring.HANDS, "two, not the whole crew")
	var lost := false
	var again: Simulation = null
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		if job.since:
			break
		lost = lost or _tar_of(sim, boat) != all
		if again == null and job.hands.any(func(h: HullTarring.Hand) -> bool: return h.phase == HullTarring.Phase.BRING):
			again = _again(sim)
		sim.step()
	check(not lost, "every barrel is somewhere")
	check(job.since > 0 and sim.stockpile.amount(&"tar") == all - need, "%d barrels are beside the ship, and it is painted" % need)
	check(again != null and _until(again, func() -> bool: return again.tarring.tarred(again.fleet.boats[boat.id]), 2), "a save in the middle of it goes on")
	check(job.painted(boat.id, job.since) == 0.0 and not job.tarred(boat), "not done yet")
	check(job.recall(boat.id) and job.since > 0, "what is begun is finished before the ship sails")
	check(_until(sim, func() -> bool: return job.tarred(boat), 1), "the hull is tarred")
	check(job.ship == 0 and job.hands.is_empty() and boat.tar == 0, "and the sailors are on board again")
	check(boat.tarred_until - sim.tick >= HullTarring.LASTS - 1, "for a year")
	check(_again(sim).fleet.boats[boat.id].tarred_until == boat.tarred_until, "that is saved")
	for i: int in GameCalendar.MINUTES_PER_DAY:
		sim.step()
	check(job.ship == 0 and sim.stockpile.amount(&"tar") == all - need, "once is enough")


func _faster(sim: Simulation, boat: Boat) -> void:
	var job := sim.tarring
	check(is_equal_approx(job.speed_of(boat), defs.ships[&"cog"].speed * HullTarring.FASTER), "it is faster")
	check(job.days_away(boat, SeaTrade.AWAY_DAYS) == SeaTrade.AWAY_DAYS - 1 and job.days_away(boat, 1) == 1, "and back a day sooner, but never before it was there")
	var path := PackedVector2Array([Vector2(0, 0), Vector2(200, 0)])
	var one := Boat.new()
	one.kind = &"cog"
	one.add_key(0.0, Vector2.ZERO, 90.0)
	var slow := sim.fleet.follow(one, 0.0, path)
	one.tarred_until = sim.tick + 10
	var fast := sim.fleet.follow(one, 0.0, path)
	check(fast < slow * 0.9, "200 m in %d ticks instead of %d" % [roundi(fast), roundi(slow)])


func _called_back(sim: Simulation, boat: Boat) -> void:
	var job := sim.tarring
	boat.tarred_until = sim.tick
	sim.stockpile.add(&"tar", 12)
	var all := _tar_of(sim, boat)
	check(_until(sim, func() -> bool: return job.ship == boat.id and job.hands.any(func(h: HullTarring.Hand) -> bool: return h.phase == HullTarring.Phase.BRING), 6), "next year again")
	for i: int in 600:
		if not job.recall(boat.id):
			break
		sim.step()
	check(job.ship == 0 and _tar_of(sim, boat) == all and boat.tar > 0, "called back with barrels in their arms: these wait on board (%d)" % boat.tar)
	check(not job.tarred(boat), "and the hull waits for the next time")


func _too_late(sim: Simulation, boat: Boat) -> void:
	var job := sim.tarring
	_until(sim, func() -> bool: return job.ship == 0 and sim.calendar.minute_of_day(sim.tick) == HullTarring.LATE, 3)
	boat.tarred_until = sim.tick
	boat.tar = job.needs(boat)
	job.ship = boat.id
	for i: int in HullTarring.HANDS:
		var h := HullTarring.Hand.new()
		h.number = i
		h.phase = HullTarring.Phase.READY
		h.cell = sim.tavern.gangway(boat.id)
		job.hands.append(h)
	sim.step()
	check(job.ship == 0 and job.since == 0 and boat.tar == job.needs(boat), "nobody begins to paint in the evening, the barrels stay")
	check(_until(sim, func() -> bool: return job.since > 0, 6) and sim.calendar.minute_of_day(sim.tick) < HullTarring.LATE, "they do it by daylight")
