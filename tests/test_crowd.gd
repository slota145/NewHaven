extends "res://tests/test_base.gd"
## Many people at little cost: only those in the picture are worked out, those far away in every third frame, ways are
## found ahead of time. None of it may change what one sees or how anybody lives.


func run() -> void:
	_ways()
	_teams()
	await _picture()


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.weather.forced = 0.0
	return sim


func _build(sim: Simulation, def_id: StringName) -> Building:
	for z: int in range(60, 130, 3):
		for x: int in range(20, 110, 3):
			if sim.buildings.check(def_id, Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(def_id, Vector2i(x, z), 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _village(families: int) -> Simulation:
	var sim := _sim()
	for i: int in 8:
		_build(sim, &"house_medium")
	for id: StringName in [&"sawmill", &"woodcutter", &"woodcutter", &"mill", &"storehouse"]:
		_build(sim, id)
	sim.population.add_settlers(families, 6)
	sim.workforce.mark_changed()
	return sim


func _until(sim: Simulation, minute: int) -> void:
	sim.step()
	while sim.calendar.minute_of_day(sim.tick) != minute:
		sim.step()


func _ways() -> void:
	var sim := _village(12)
	var a := sim.routine.camp()
	var b := sim.routine.door_cell(sim.logistics.stores()[0])
	var there := sim.paths.route(a, b)
	var back := sim.paths.route(b, a)
	var turned := back.duplicate()
	turned.reverse()
	check(there.size() > 2 and there[0] == a and there[-1] == b and turned == there, "the way back is the way there")
	var other := _village(12)
	check(other.paths.route(b, a) == back, "and the same whoever asks first")
	for pace: float in [1.0, 0.8, 1.3]:
		check(sim.paths.walk_ticks(there, pace) == sim.paths.walk(there, 0, pace).arrive_tick, "the time of a walk without walking it, pace %.1f" % pace)
	_until(sim, 0)
	_until(sim, 4 * 60)
	var known := 0
	var workers := 0
	for c: Citizen in sim.population.citizens.values():
		var work: Building = sim.buildings.buildings.get(c.workplace_id)
		var home := sim.population.home_of(c)
		if work and home:
			workers += 1
			known += 1 if sim.paths.knows(sim.routine.door_cell(home), sim.routine.door_cell(work)) else 0
	check(workers > 5 and known == workers, "before the morning every way to work is known (%d of %d)" % [known, workers])


func _teams() -> void:
	var sim := _village(12)
	var ok := true
	for i: int in 2000:
		sim.step()
		if i == 700:
			for b: Building in sim.buildings.buildings.values():
				if b.def_id == &"woodcutter":
					sim.buildings.demolish(b.id)
					break
		if i % 9 == 0 or i > 695 and i < 710:
			for b: Building in sim.buildings.buildings.values():
				var team: Array[int] = []
				for c: Citizen in sim.population.citizens.values():
					if c.workplace_id == b.id:
						team.append(c.id)
				var found: Array[int] = []
				for c: Citizen in sim.workforce.workers_of(b.id):
					found.append(c.id)
				ok = ok and team == found
	check(ok, "the people of a building are always the right ones")


func _picture() -> void:
	var sim := _village(30)
	_until(sim, 6 * 60)
	while sim.population.citizens.values().filter(func(c: Citizen) -> bool: return c.walk != null).size() < 15:
		sim.step()
	var holder := Node3D.new()
	root.add_child(holder)
	var rig := CameraRig.new()
	holder.add_child(rig)
	var clock := SimClock.new(420.0)
	clock.set_paused(true)
	var view := CitizensView.new()
	holder.add_child(view)
	view.rig = rig
	view.setup(sim, clock, StandardMaterial3D.new())
	var middle := Vector3.ZERO
	var walkers := 0
	for c: Citizen in sim.population.citizens.values():
		if c.walk:
			var at := view.position_of(c, sim.tick)
			middle += Vector3(at.x, at.y, at.z)
			walkers += 1
	middle /= maxi(walkers, 1)
	for distance: float in [14.0, 30.0, 120.0]:
		rig.distance = distance
		rig.target = middle
		rig.snap()
		await wait_frames(2)
		var camera := view.get_viewport().get_camera_3d()
		var missing := 0
		var seen := 0
		var wrong := 0.0
		var steps := 0
		for k: int in 12:
			sim.step()
			view._process(0.03)
			for c: Citizen in sim.population.citizens.values():
				if c.walk == null or c.act == Citizen.Act.ABOARD or sim.logistics.carts.has(c.id):
					continue
				var at := view.position_of(c, sim.tick)
				var head := Vector3(at.x, at.y + 1.0, at.z)
				if camera.is_position_in_frustum(head):
					seen += 1
					if not view.heads.has(c.id):
						missing += 1
					elif view._places.has(c.id) and not view._behind.has(c.id):
						var there := view.heads[c.id]
						wrong = maxf(wrong, Vector2(there.x - at.x, there.z - at.z).length())
						steps += 1
		check(seen > 0 and missing == 0, "from %d m everybody in the picture is there (%d looked for)" % [distance, seen])
		# a step or two when they turn a corner; from up there nobody can tell
		check(steps > 0 and wrong < (2.0 if distance > 100.0 else 0.05), "and where they should be (at most %.2f m off)" % wrong)
		if distance < 20.0:
			check(view.shown < sim.population.count(), "the others are not worked out (%d of %d drawn)" % [view.shown, sim.population.count()])
		if distance > 100.0:
			check(view._drawn.size() > 0, "from far away people are moved on between two looks")
	holder.queue_free()
	await wait_frames(1)
