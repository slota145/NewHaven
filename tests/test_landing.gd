extends "res://tests/test_base.gd"
## Fishers' huts at the very shore: the deck in the water, the low stage with both boats, the way of people to them,
## adding a deck to an older hut there, saves.

const HUT := &"fisher_hut"
const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_places()
	_day()
	_older()
	_taken_down()
	await _lantern()
	await _tool()


func _sim(seed := 1234) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = seed
	setup.region_size = 192
	setup.starting_families = 4
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.step()
	return sim


## Places with a stage, in steps over the region.
func _spots(sim: Simulation, most: int, ways: Array[int] = []) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for z: int in range(16, sim.region.size - 16, 8):
		for x: int in range(16, sim.region.size - 16, 8):
			if out.size() < most:
				var spot := LandingStage.nearest(sim, defs.building(HUT), Vector2i(x, z), 4, 0, false, ways)
				if spot.z >= 0 and spot not in out:
					out.append(spot)
	return out


func _build(sim: Simulation, spot: Vector3i) -> Building:
	var id := sim.buildings.place(HUT, Vector2i(spot.x, spot.y), spot.z % 4, spot.z >= 4)
	var b: Building = sim.buildings.buildings.get(id)
	if b:
		sim.scheduler.cancel(b.finish_event)
		sim.buildings._on_finished({"data": {"id": b.id}})
	return b


func _places() -> void:
	var sim := _sim()
	var turns := 0
	for way: int in 8:
		var ways: Array[int] = [way]
		var spots := _spots(sim, 1, ways)
		if spots.is_empty():
			continue
		turns += 1
		var b := _build(sim, spots[0])
		var g := sim.routine.grounds(b)
		var what := "turn %d%s" % [way % 4, " mirrored" if way >= 4 else ""]
		check(b != null and b.pier and b.stage.size() == 4 and g.stage and g.boats == 2 and g.enough(), what + ": a stage with two boats, and places for rods")
		var size := sim.region.size
		var ok := true
		for cell: int in b.stage:
			ok = ok and sim.region.terrain[cell] == RegionMap.WATER and sim.buildings.occupancy[cell] == b.id and not sim.paths.is_water(cell)
		for cell: int in b.shape:
			@warning_ignore("integer_division")
			ok = ok and not (b.body.has_point(Vector2i(cell % size, cell / size)) and sim.region.terrain[cell] == RegionMap.WATER)
		check(ok, what + ": the hut is on dry land, the stage over the water")
		# every step of the way is next to the last one and belongs to the hut
		ok = g.walkway[-1] in b.stage and b.stage.has(sim.region.index(g.landing.x, g.landing.y))
		for i: int in range(1, g.walkway.size()):
			var step := Walk.centre(g.walkway[i], size) - Walk.centre(g.walkway[i - 1], size)
			ok = ok and maxf(absf(step.x), absf(step.y)) <= 1.0 and sim.buildings.occupancy[g.walkway[i]] == b.id
		check(ok, what + ": people go through the yard and over the deck")
		# boats lie on free water before the stage, bow towards it
		ok = true
		for i: int in 2:
			var at := g.berth(i)
			var bow := Vector2(at.x, at.y) + Vector2(sin(at.z), cos(at.z)) * 1.9
			var near := INF
			for cell: int in b.stage:
				near = minf(near, Walk.centre(cell, size).distance_to(bow))
			ok = ok and near < 0.9 and near > 0.5 and sim.buildings.at(Vector2i(Vector2(at.x, at.y).floor())) == 0
		check(ok, what + ": both bows are at the stage")
		sim.buildings.demolish(b.id)
	check(turns >= 4, "it turns to the shore in many ways (%d)" % turns)
	# on land a hut has none
	var def: BuildingDef = defs.building(HUT)
	var plain := 0
	for z: int in range(4, sim.region.size - 12, 6):
		for x: int in range(4, sim.region.size - 12, 6):
			if sim.buildings.check(HUT, Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				var b := sim.buildings.planned(def, Vector2i(x, z), 0)
				plain += 1 if b.stage.is_empty() and not b.pier else 0
	check(plain > 5, "away from the shore it stands as before (%d places)" % plain)


func _day() -> void:
	var sim := _sim()
	var b := _build(sim, _spots(sim, 1)[0])
	var g := sim.routine.grounds(b)
	var shore := sim.region.index(g.landing.x, g.landing.y)
	var over := 0
	var away := 0
	var unloads := 0
	var rows := 0
	var ok := true
	var brought := 0
	var other: Simulation
	for i: int in DAY * 2:
		var before: int = b.output.get(&"fish", 0)
		sim.step()
		if other:
			other.step()
		brought += maxi((b.output.get(&"fish", 0) as int) - before, 0)
		for c: Citizen in sim.workforce.workers_of(b.id):
			if c.walk and c.walk.depart_tick == sim.tick:
				var cells := c.walk.cells
				if cells[-1] == shore and not sim.paths.is_water(cells[0]):
					over += 1
					ok = ok and cells.slice(-g.walkway.size()) == g.walkway
				elif cells[0] == shore and not sim.paths.is_water(cells[1]):
					away += 1
					ok = ok and sim.buildings.at(Vector2i(Walk.centre(cells[1], sim.region.size))) == b.id
				elif cells[0] == shore:
					rows += 1
			if c.act == Citizen.Act.UNLOAD and c.walk == null:
				ok = ok and c.cell == shore
				unloads += 1
				if other == null:
					# saved while somebody unloads a boat at the stage
					other = _sim()
					other.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())) as Dictionary)
	check(ok and over > 1 and away > 1 and rows > 1, "over the deck to the boats and back (%d, %d, %d out)" % [over, away, rows])
	check(unloads > 5 and brought > 5, "they unload there, and it gets to the hut (%d fish)" % brought)
	check(other != null and JSON.stringify(JSON.parse_string(JSON.stringify(sim.to_dict()))) == JSON.stringify(JSON.parse_string(JSON.stringify(other.to_dict()))), "a saved game goes on the same")
	while sim.calendar.minute_of_day(sim.tick) != 23 * 60:
		sim.step()
	ok = true
	for c: Citizen in sim.workforce.workers_of(b.id):
		ok = ok and not c.outside() and not sim.buildings.decks.has(c.cell)
	check(ok, "at night nobody is left on the deck")


## A hut from before decks, at the shore: the deck is added over the water, and then the boats move to it.
func _older() -> void:
	var sim := _sim()
	var ways: Array[int] = [0, 1, 2, 3]
	var b := _build(sim, _spots(sim, 1, ways)[0])
	var stage := b.stage.duplicate()
	sim.buildings._fill(b, 0)
	b.origin = b.body.position
	b.size = b.body.size
	b.shape = PackedInt32Array()
	b.body = Rect2i()
	b.stage = PackedInt32Array()
	b.pier = false
	sim.buildings._fill(b, b.id)
	sim.paths.update_rect(b.rect().grow(5))
	sim.routine.on_landing_changed()
	check(sim.buildings.can_extend(b) and sim.buildings.extend_problem(b.id, false) == BuildingSystem.Problem.NONE and not sim.routine.grounds(b).stage, "an older hut can get its deck over the water")
	sim.buildings.extend(b.id, false)
	check(b.adding and b.stage == stage and not sim.routine.grounds(b).stage, "while it is being built the boats stay on the shore")
	for i: int in 400:
		sim.step()
	check(not b.adding and sim.routine.grounds(b).stage, "then they are moored at it")


func _taken_down() -> void:
	var sim := _sim()
	var b := _build(sim, _spots(sim, 1)[0])
	var shore := b.stage[1]
	var there: Citizen
	for i: int in DAY:
		sim.step()
		for c: Citizen in sim.workforce.workers_of(b.id):
			if c.act == Citizen.Act.UNLOAD and c.walk == null:
				there = c
		if there:
			break
	sim.buildings.demolish(b.id)
	check(there != null and sim.buildings.decks.is_empty() and sim.paths.is_water(shore), "taken down, there is only water")
	for i: int in DAY:
		sim.step()
	check(not sim.paths.is_water(there.cell) or there.walk != null, "and whoever was on it is ashore")


## A lantern at the end of the stage, also where there is no port.
func _lantern() -> void:
	var sim := _sim()
	var life := PortLifeView.new()
	root.add_child(life)
	life.setup(sim, null)
	await wait_frames(2)
	check(life._lamps.is_empty(), "no hut, no lantern")
	for way: int in 8:
		var ways: Array[int] = [way]
		var spots := _spots(sim, 1, ways)
		if spots.is_empty():
			continue
		var b := _build(sim, spots[0])
		await wait_frames(2)
		check(life._lamps.size() == 1, "a lantern on the landing stage (turn %d)" % way)
		if life._lamps.size() == 1:
			var foot := FisherModels.lantern(b).origin
			var size := sim.region.size
			var under := func(at: Vector3) -> bool: return b.stage.has(floori(at.z) * size + floori(at.x))
			check(under.call(foot) and under.call(life._lamps[0]), "its foot and its light over the boards")
			check(life._perches.any(func(p: Vector3) -> bool: return p.y > foot.y + 2.5 and Vector2(p.x - foot.x, p.z - foot.z).length() < 0.2), "a gull can sit on it")
			var middle := ProductionSystem.centre(b)
			check(life.how_near(Vector3(middle.x, 0, middle.y)) == 0.0, "still no port")
		sim.buildings.demolish(b.id)
		await wait_frames(2)
		check(life._lamps.is_empty(), "gone with the hut")
	life.queue_free()
	await wait_frames(1)


## The build tool finds such a place by itself.
func _tool() -> void:
	var sim := _sim()
	var spot := _spots(sim, 1)[0]
	var runner := SimRunner.new()
	runner.simulation = sim
	var tool := BuildTool.new()
	tool.runner = runner
	root.add_child(tool)
	tool.def_id = HUT
	var slowest := 0
	for dz: int in range(-3, 14):
		for dx: int in range(-3, 14, 2):
			var from := Time.get_ticks_usec()
			tool._move_to(Vector2i(spot.x + dx, spot.y + dz))
			slowest = maxi(slowest, Time.get_ticks_usec() - from)
	print("     slowest move of the preview %.1f ms" % (slowest / 1000.0))
	tool.rotation_q = 0
	tool.flip = false
	tool._move_to(Vector2i(spot.x + 4, spot.y + 4))
	check(tool.problem == BuildingSystem.Problem.NONE and tool.hint.contains("łódki przy pomoście: 2"), "near the shore the hut turns its deck to the water: " + tool.hint)
	var was := [tool.rotation_q, tool.flip]
	tool.rotate_building()
	check([tool.rotation_q, tool.flip] != was, "the player can turn it all the same")
	var mirrored := tool.flip
	tool.flip_building()
	check(tool.flip != mirrored, "and mirror it")
	tool.free()
	runner.free()
	await wait_frames(1)
