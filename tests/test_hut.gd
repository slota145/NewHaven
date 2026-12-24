extends "res://tests/test_base.gd"
## The woodcutters at their hut: the wood they bring is split and laid on a stack that is as high as what is really there.


func run() -> void:
	_ways()
	_stack()
	_wood()
	_brought()
	await _seen()


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _hut(sim: Simulation) -> Building:
	var best := Vector2i(-1, -1)
	var most := 0
	for z: int in range(40, 120, 5):
		for x: int in range(20, 110, 5):
			var at := Vector2i(x, z)
			if sim.buildings.check(HutModels.HUT, at, 0) != BuildingSystem.Problem.NONE:
				continue
			var trees := 0
			for i: int in 26 * 26:
				@warning_ignore("integer_division")
				var p := at + Vector2i(i % 26 - 13, i / 26 - 13)
				trees += int(sim.region.has_tree(sim.region.index(p.x, p.y)))
			if trees > most:
				most = trees
				best = at
	var b: Building = sim.buildings.buildings[sim.buildings.place(HutModels.HUT, best, 0)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	return b


func _ways() -> void:
	var def: BuildingDef = defs.building(HutModels.HUT)
	check(def.build_cost.is_empty() and def.annex_cost.keys() == [&"wood"], "a hut costs nothing, and nobody needs boards for its lean-to")
	var body := Rect2(Vector2(def.plot()) * -0.5, def.plot())
	var walls := BuildingModels.covered(def)
	for station: int in 2:
		check(HutWork.STANDS[station] == Vector2(def.work_spots[station].x, def.work_spots[station].y), "station %d is the one of the definition" % station)
		for slot: int in [0, 2, 4, 13, 24]:
			var ok := true
			var smooth := true
			var last := HutWork.place(station, 32.0, slot)
			for i: int in 3200:
				var at := HutWork.place(station, 32.0 - i * 0.01, slot)
				var p := Vector2(at.x, at.y)
				ok = ok and (body.has_point(p) or HutModels.PLOT.has_point(p) or p.distance_to(Vector2(2.5, 0.5)) < 0.08) and not walls.has_point(p)
				smooth = smooth and p.distance_to(Vector2(last.x, last.y)) < 0.05
				last = at
			check(ok, "station %d, place %d: on their own ground, around the corner of the hut" % [station, slot])
			check(smooth, "without jumps")
	var before := HutWork.held(HutWork.GATHER) or HutWork.laid(HutWork.THERE)
	check(not before and HutWork.held(HutWork.GO) and HutWork.held(HutWork.THERE) and HutWork.laid(HutWork.DONE), "picked up, carried all the way, laid down")
	check(HutWork.GATHER < RoutineSystem.SPLIT_TICKS, "there is always time to split it first")


func _stack() -> void:
	var ok := true
	for i: int in HutWork.MOST:
		var at := HutWork.unit(i).origin
		ok = ok and HutModels.PLOT.has_point(Vector2(at.x, at.z)) and at.y + HutWork.UNIT_Y < HutModels.LOW
	check(ok, "all of it finds room under the roof")
	check(HutWork.MOST >= ProductionSystem.MIN_BUFFER, "also when nobody fetches it")
	check(HutWork.stack(5, 2) == 3 and HutWork.stack(0, 1) == 0 and HutWork.stack(99, 0) == HutWork.MOST, "what is still being split is not on it")


func _wood() -> void:
	for station: int in 2:
		var names := func(left: float, on_way: bool) -> Array:
			return HutWork.things(station, left, on_way).map(func(t: Array) -> StringName: return t[0])
		var early: Array = names.call(25.0, false)
		check(early.has(&"wood") or early.has(&"mill_log"), "station %d: a log waits" % station)
		check((names.call(25.0, true) as Array).is_empty(), "not while it is still in their arms")
		check((names.call(HutWork.GATHER, false) as Array).count(&"billet") == 4, "then it is split")
		check((names.call(5.0, false) as Array).is_empty(), "and carried away")


func _brought() -> void:
	var sim := _sim()
	var hut := _hut(sim)
	var ok := true
	var times := 0
	var who: Dictionary[int, bool] = {}
	var saved := false
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		for c: Citizen in sim.population.citizens.values():
			if c.splits == 0:
				continue
			ok = ok and c.act == Citizen.Act.WORK and c.walk == null and c.building_id == hut.id and c.wood == 0
			if c.until_tick - sim.tick >= RoutineSystem.SPLIT_TICKS:
				times += 1
				who[c.id] = true
			if not saved:
				saved = Citizen.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))).splits == c.splits
	check(ok and times > 0, "they split only at the hut and only what they brought (%d)" % times)
	check(who.size() == 2, "both of them bring wood, by turns")
	check(saved, "saved in the middle of it")
	var old := Citizen.new()
	old.splits = 1
	var d := old.to_dict()
	d.erase("splits")
	check(Citizen.from_dict(d).splits == 0, "older saves: nothing to split")


func _seen() -> void:
	var sim := _sim()
	var hut := _hut(sim)
	var view := CitizensView.new()
	root.add_child(view)
	view.setup(sim, null, null)
	var parts: Dictionary[int, bool] = {}
	var right := true
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		if view._splitting(hut.id).is_empty() and i % 40:
			continue
		view._process(0.05)
		var wood: int = hut.output.get(&"wood", 0)
		var drawn: int = view._load_counts.get(&"split_wood", 0)
		right = right and drawn <= maxi(wood, view._splitting(hut.id).size())
		if view._splitting(hut.id).is_empty():
			right = right and drawn == mini(wood, HutWork.MOST)
		for c: Citizen in view._splitting(hut.id):
			parts[HutWork.part(view._left(c))] = true
	check(right, "never more wood on the stack than there is")
	check(parts.size() >= 4, "all of the work is seen (%s)" % [parts.keys()])
	# an old hut has no lean-to and no stack
	hut.shape = PackedInt32Array()
	hut.body = Rect2i()
	view._process(0.05)
	check(view._load_counts.get(&"split_wood", 0) == 0, "an old hut stays as it was")
	view.queue_free()
	await wait_frames(1)
