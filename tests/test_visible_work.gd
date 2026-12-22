extends "res://tests/test_base.gd"
## Watching people at work (D22): stations in yards and sheds, opening a building, the walls towards the
## camera, people seen inside only where one can look.


func run() -> void:
	_definitions()
	await _opening()
	await _people_inside()


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _build(sim: Simulation, def_id: StringName, rotation: int = 0) -> Building:
	for z: int in range(60, 110, 3):
		for x: int in range(20, 60, 3):
			if sim.buildings.check(def_id, Vector2i(x, z), rotation) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(def_id, Vector2i(x, z), rotation)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _until(sim: Simulation, minute: int) -> void:
	sim.step()
	while sim.calendar.minute_of_day(sim.tick) != minute:
		sim.step()


func _definitions() -> void:
	for id: StringName in defs.buildings:
		var def: BuildingDef = defs.building(id)
		var half := Vector2(def.footprint) * 0.5
		var ok := def.work_spots.size() == def.work_poses.size() and (def.workers == 0 or def.work_spots.size() >= def.workers)
		for i: int in def.work_spots.size():
			ok = ok and absf(def.work_spots[i].x) < half.x and absf(def.work_spots[i].y) < half.y
			# a closed building can be opened, but one with a yard has somebody in it
			ok = ok and (def.spot_in_open(i) or i > 0 or (def.yard == 0.0 and not def.open_walls))
		check(ok, "%s: a station for every worker, on its ground, where it can be seen" % id)


func _opening() -> void:
	var sim := _sim()
	var holder := Node3D.new()
	root.add_child(holder)
	var rig := CameraRig.new()
	holder.add_child(rig)
	var view := BuildingsView.new()
	holder.add_child(view)
	view.rig = rig
	view.setup(sim, StandardMaterial3D.new())
	for turn: int in 4:
		var b := _build(sim, &"house_small", turn)
		view.open(b.id)
		check(view.is_open(b.id) and not view._nodes[b.id].visible, "opened, rotation %d" % turn)
		var ok := true
		for step: int in 8:
			var yaw := step * PI / 4.0 + 0.4
			var to_camera := Vector2(sin(yaw), cos(yaw))
			view._opened[b.id]._face(to_camera)
			var hidden := view._opened[b.id].hidden_walls()
			ok = ok and hidden.count(true) == 2
			for i: int in 4:
				var d := BuildingModels.WALL_DIRS[i]
				var world := Vector3(d.x, 0, d.y).rotated(Vector3.UP, turn * PI * 0.5)
				# a hidden wall faces the camera, a standing one does not
				ok = ok and hidden[i] == (Vector2(world.x, world.z).dot(to_camera) > 0.0)
		check(ok, "the two walls towards the camera go, from every side")
		view.open(0)
		await create_timer(0.7).timeout
		check(not view.is_open(b.id) and view._nodes[b.id].visible, "and shut again")
	var gone := _build(sim, &"storehouse")
	view.open(gone.id)
	sim.buildings.demolish(gone.id)
	await wait_frames(2)
	check(not view.is_open(gone.id), "demolishing an opened building closes it")
	holder.queue_free()
	await wait_frames(1)


func _people_inside() -> void:
	var sim := _sim()
	var houses: Array[Building] = []
	for i: int in 3:
		houses.append(_build(sim, &"house_small"))
	var mill := _build(sim, &"sawmill")
	var cutter := _build(sim, &"woodcutter")
	var holder := Node3D.new()
	root.add_child(holder)
	var buildings := BuildingsView.new()
	holder.add_child(buildings)
	buildings.setup(sim, StandardMaterial3D.new())
	var view := CitizensView.new()
	holder.add_child(view)
	view.setup(sim, null, null)
	view.buildings = buildings
	# at 3:00 everyone sleeps: seen only in the opened house
	_until(sim, 3 * 60)
	await wait_frames(2)
	check(view.shown == 0, "asleep behind closed walls: nobody is seen")
	buildings.open(houses[0].id)
	await wait_frames(2)
	var family: Household = sim.population.households[sim.population.dwellings_of(houses[0].id)[0].household_id]
	check(view.shown == family.size(), "opened: the whole family (%d)" % family.size())
	var spots: Dictionary[Vector3, bool] = {}
	var ok := true
	for id: int in family.members():
		var c: Citizen = sim.population.citizens[id]
		ok = ok and view._indoors(c) == CitizensView.Indoors.BED
		var p: Vector4 = view._place_inside(c, CitizensView.Indoors.BED)
		spots[Vector3(p.x, p.y, p.z)] = true
		ok = ok and Rect2(houses[0].rect()).has_point(Vector2(p.x, p.z))
	check(ok and spots.size() == family.size(), "each in their own bed, inside the house")
	buildings.open(0)
	# sawyers at work are seen without opening anything
	var seen := 0
	var splitting := false
	_until(sim, 6 * 60 + 30)
	for i: int in 400:
		sim.step()
		seen = 0
		for c: Citizen in sim.workforce.workers_of(mill.id):
			if c.walk == null and c.act == Citizen.Act.WORK and view._indoors(c) == CitizensView.Indoors.WORK:
				seen += 1
		for c: Citizen in sim.workforce.workers_of(cutter.id):
			splitting = splitting or (c.walk == null and c.act == Citizen.Act.WORK and view._indoors(c) == CitizensView.Indoors.WORK)
		if seen == mill.workers and splitting:
			break
	check(seen > 0 and seen == mill.workers, "all sawyers at their stations (%d)" % seen)
	check(splitting, "woodcutters also work in front of the hut")
	# going in is walked, not jumped
	var from := Vector3(10, 0, 10)
	view._places.clear()
	view._behind.clear()
	view._follow(1, from, 0.1)
	var behind := view._follow(1, from + Vector3(3, 0, 0), 0.1)
	check(behind.length() > 2.8 and behind.length() < 3.0, "a figure starts from where it was")
	for i: int in 60:
		behind = view._follow(1, from + Vector3(3, 0, 0), 0.1)
	check(behind == Vector3.ZERO, "and gets to its place")
	holder.queue_free()
	await wait_frames(2)
