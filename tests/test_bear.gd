extends "res://tests/test_farming.gd"
## The bear that comes for honey, and the bees that see to orchards and gardens near their apiary.


func run() -> void:
	_visits()
	_one_pot()
	_shy()
	_not_for_little()
	_blossom()
	_looks()


func _woods() -> Simulation:
	var sim := _sim(3, 0)
	sim.gifts.land = &"woods"
	return sim


## Runs until the bear does that; -1 when it does not within the days.
func _await(sim: Simulation, b: Building, act: BearVisits.Act, days: float, honey := 9) -> int:
	for i: int in roundi(days * DAY):
		if sim.bear.act == act:
			return sim.tick
		if not sim.bear.here():
			b.output[&"honey"] = honey
			sim.stockpile.add(&"bread", maxi(60 - sim.stockpile.amount(&"bread"), 0))
		sim.step()
	return -1


func _visits() -> void:
	for turn: int in 4:
		var sim := _woods()
		var def: BuildingDef = defs.buildings[&"apiary"]
		var b := _turned(sim, turn)
		var came := _await(sim, b, BearVisits.Act.COMES, 3.0)
		if not check_is(came >= 0, "%d: it comes in the afternoon" % turn):
			continue
		var minute := sim.calendar.minute_of_day(came)
		check(minute >= BearVisits.WAKES and minute < 16 * 60, "%d: in good time (%d)" % [turn, minute])
		var far := sim.bear.at(sim.tick).distance_to(ProductionSystem.centre(b))
		check(far > 15.0, "%d: out of the woods (%.0f m away)" % [turn, far])
		# it may walk into somebody; then it tries again the next day
		if not check_is(_await(sim, b, BearVisits.Act.EATS, 3.0) >= 0, "%d: it gets to the honey" % turn):
			continue
		var ate := sim.tick
		minute = sim.calendar.minute_of_day(ate)
		check(absi(minute - BearVisits.ARRIVES) < 20, "%d: it sits down in daylight (%d)" % [turn, minute])
		var at := Vector2i(sim.bear.at(sim.tick).floor())
		check(sim.buildings.at(at) == 0, "%d: it sits beside the apiary, not in it" % turn)
		check(Rect2i(b.origin, BuildingSystem.rotated_size(def, b.rotation)).grow(1).has_point(at), "%d: right at the hives" % turn)
		var copy := _copy(sim)
		check(copy.bear.to_dict() == sim.bear.to_dict(), "%d: kept in a save" % turn)
		check(_await(sim, b, BearVisits.Act.GOES, 0.2) >= 0 and sim.bear.has_pot, "%d: it goes with the pot" % turn)
		minute = sim.calendar.minute_of_day(sim.tick)
		check(minute <= 17 * 60 + 30, "%d: before it is dark (%d)" % [turn, minute])
		check(_await(sim, b, BearVisits.Act.AWAY, 0.4) >= 0, "%d: and is gone" % turn)
		var next := _await(sim, b, BearVisits.Act.COMES, 3.0)
		check(next < 0 or next - ate > DAY * 3.8, "%d: not again at once" % turn)


## An apiary that is turned.
func _turned(sim: Simulation, rotation: int) -> Building:
	var size := sim.region.size
	for x: int in range(20, size - 20, 2):
		for z: int in range(20, size - 20, 2):
			if sim.buildings.check(&"apiary", Vector2i(x, z), rotation) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(&"apiary", Vector2i(x, z), rotation)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func check_is(ok: bool, what: String) -> bool:
	check(ok, what)
	return ok


func _one_pot() -> void:
	var sim := _woods()
	var b := _build(sim, &"apiary")
	if _await(sim, b, BearVisits.Act.COMES, 3.0) < 0:
		check(false, "it comes")
		return
	b.output[&"honey"] = 9
	sim.bear._sit_down()
	check(b.output[&"honey"] == 8 and sim.bear.has_pot, "one pot, not more")
	b.output[&"honey"] = 0
	sim.bear._sit_down()
	check(b.output[&"honey"] == 0 and sim.bear.here(), "an empty shelf stays empty, not less")


func _shy() -> void:
	var sim := _woods()
	var b := _build(sim, &"apiary")
	if _await(sim, b, BearVisits.Act.COMES, 3.0) < 0:
		check(false, "it comes")
		return
	var who: Citizen = sim.population.citizens.values()[0]
	who.building_id = 0
	who.walk = null
	who.cell = sim.region.index(int(sim.bear.at(sim.tick).x) + 1, int(sim.bear.at(sim.tick).y))
	who.act = Citizen.Act.STROLL
	var honey: int = b.output[&"honey"]
	for i: int in 4:
		sim.step()
		if sim.bear.act == BearVisits.Act.GOES or not sim.bear.here():
			break
	check(sim.bear.act != BearVisits.Act.COMES and sim.bear.runs, "it runs away from people")
	check(b.output[&"honey"] >= honey and not sim.bear.has_pot, "and has taken nothing")


func _not_for_little() -> void:
	var sim := _woods()
	var b := _build(sim, &"apiary")
	check(_await(sim, b, BearVisits.Act.COMES, 2.5, 0) < 0, "it leaves the last pots alone")
	var winter := _woods()
	b = _build(winter, &"apiary")
	winter.tick = (winter.calendar.days_per_year() - 1) * DAY + 600
	check(winter.calendar.season(winter.tick) == 3, "in winter")
	b.output[&"honey"] = 9
	winter.tick = winter.tick - winter.tick % DAY + BearVisits.WAKES
	winter.bear.step()
	check(not winter.bear.here(), "bears sleep")


func _blossom() -> void:
	var sim := _woods()
	sim.gifts.land = &"none"
	var orchard := _build(sim, &"orchard")
	var def: BuildingDef = defs.buildings[&"orchard"]
	var field := _build(sim, &"field")
	var alone: int = sim.gifts.harvest(orchard, def)[&"apples"]
	var grain: int = sim.gifts.harvest(field, defs.buildings[&"field"])[&"grain"]
	sim.gifts.land = &"woods"
	var b := _build(sim, &"apiary")
	sim.gifts.land = &"none"
	var near := ProductionSystem.centre(b).distance_to(ProductionSystem.centre(orchard))
	b.origin += Vector2i(200, 200)
	check(sim.gifts.harvest(orchard, def)[&"apples"] == alone, "far bees do not help")
	b.origin -= Vector2i(200, 200)
	check(near < 40.0, "an apiary near by (%.0f m)" % near)
	var more: int = sim.gifts.harvest(orchard, def)[&"apples"]
	check(more == roundi(alone * 1.2), "bees near by: more apples (%d, alone %d)" % [more, alone])
	check(sim.gifts.harvest(field, defs.buildings[&"field"])[&"grain"] == grain, "the wind sees to the grain")
	check(Pollination.around(sim, ProductionSystem.centre(b), defs.buildings[&"apiary"].work_radius) == 1, "the panel counts it")
	b.done = false
	check(sim.gifts.harvest(orchard, def)[&"apples"] == alone, "not before it is built")


func _looks() -> void:
	for model: AnimalMeshes.Model in BearView.MODELS:
		var mesh := AnimalMeshes.mesh(model)
		var box := mesh.get_aabb()
		check(box.position.y > -0.01 and box.size.y > 0.9 and box.size.y < 1.4, "%d: a large bear on the ground (%.2f m)" % [model, box.size.y])
		var triangles := 0
		for i: int in mesh.get_surface_count():
			triangles += (mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] else (mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		check(triangles < 1300, "%d: %d triangles" % [model, triangles])
	for key: String in ["first_bear", "bear"]:
		check(ChronicleText.line({"t": 0, "k": key, "p": []}).length() > 10, "a sentence for %s" % key)
