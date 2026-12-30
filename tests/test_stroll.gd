extends "res://tests/test_base.gd"
## The governor walks through the settlement: where one can go, what is in the way, what the camera sees, who greets.


func run() -> void:
	_roads()
	_walls()
	_trees()
	_sight()
	_looks()
	_words()
	await _game()


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.stockpile.add(&"bread", 900)
	return sim


func _walker(sim: Simulation) -> Stroll:
	var level := func(at: Vector2) -> float: return maxf(sim.roads.height_m(floori(at.x), floori(at.y)), sim.region.water_level_m() - 0.1)
	return Stroll.new(sim, level, level)


func _go(w: Stroll, way: Vector2, run_ := false, seconds := 2.0) -> void:
	for i: int in roundi(seconds * 30.0):
		w.step(way, run_, 1.0 / 30.0)


## A wide level piece of grass near the camp: its middle.
func _meadow(sim: Simulation, half: int) -> Vector2:
	var size := sim.region.size
	var camp := Walk.centre(sim.routine.camp(), size)
	var best := Vector2(-1, -1)
	for z: int in range(half + 2, size - half - 2, 2):
		for x: int in range(half + 2, size - half - 2, 2):
			var fits := Vector2(x, z).distance_to(camp) > half + 6.0
			for cell: int in FieldPlan.rect_cells(Rect2i(x - half, z - half, half * 2 + 1, half * 2 + 1), size) if fits else PackedInt32Array():
				fits = fits and not sim.region.has_tree(cell) and sim.paths.can_stand(cell % size, floori(float(cell) / size)) \
					and absf(sim.region.height_m(cell % size, floori(float(cell) / size)) - sim.region.height_m(x, z)) < 0.6
			if fits and (best.x < 0 or Vector2(x, z).distance_to(camp) < best.distance_to(camp)):
				best = Vector2(x + 0.5, z + 0.5)
	return best


func _roads() -> void:
	var sim := _sim()
	var before := JSON.stringify(sim.to_dict())
	var w := _walker(sim)
	var at := _meadow(sim, 6)
	check(w.start(at) and w.at.distance_to(at) < 1.0, "starts where the player looks")
	_go(w, Vector2(1, 0), false, 2.0)
	check(absf(w.at.x - at.x - Stroll.WALK * 2.0) < 0.6 and absf(w.at.y - at.y) < 0.1, "walks to the right (%s)" % (w.at - at))
	check(not w.running and absf(w.yaw - PI * 0.5) < 0.1, "and looks there")
	w.start(at)
	_go(w, Vector2(0, -1), true, 1.0)
	check(w.running and at.y - w.at.y > Stroll.WALK * 1.2, "runs (%.1f m)" % (at.y - w.at.y))
	_go(w, Vector2.ZERO, false, 0.5)
	check(w.speed == 0.0, "stands")
	_go(w, Vector2(0.3, 0), false, 1.0)
	check(w.speed < Stroll.WALK * 0.5 and w.speed > 0.0, "a little push: slowly")
	# in the middle of the sea: to the shore
	var shape := RegionShape.of(sim.region)
	check(w.start(Vector2(shape.bay_x, shape.coast_z(shape.bay_x) + 14.0)) and w.open(w.at), "from the water to the land")
	var dry := true
	for i: int in 40:
		_go(w, Vector2(sin(i * 1.7) * 0.4, 1), true, 0.5)
		dry = dry and w.open(w.at)
	check(dry, "never into the water")
	check(JSON.stringify(sim.to_dict()) == before, "the simulation knows nothing of it")


func _walls() -> void:
	var sim := _sim()
	var at := _meadow(sim, 7)
	var id := sim.buildings.place(&"house_small", Vector2i(at.floor()) + Vector2i(-2, -2), 0)
	check(id > 0, "a house stands there")
	if id <= 0:
		return
	var b: Building = sim.buildings.buildings[id]
	var rect := Rect2(b.rect())
	var w := _walker(sim)
	for way: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 0.7), Vector2(-0.6, 1)]:
		w.start(rect.get_center() - way * (rect.size.length() * 0.5 + 1.5))
		var from := w.at
		var inside := false
		for i: int in 40:
			w.step(way, true, 0.1)  # at ten pictures a second
			inside = inside or not w.open(w.at)
		check(not inside and w.at.distance_to(from) > 0.3, "not through the house (%s)" % way)
	# along a wall: slides
	w.start(Vector2(rect.position.x - 1.0, rect.get_center().y))
	var before := w.at
	_go(w, Vector2(0.8, 0.6), false, 1.5)
	check(w.at.y - before.y > 1.0, "slides along the wall (%s)" % (w.at - before))
	# a quay is climbed over the ramp, not over its wall
	var port := _sim()
	var shape := RegionShape.of(port.region)
	var o := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not port.region.is_water(o.x, o.y + 1):
		o.y += 1
	port.roads.build(o + Vector2i(-6, -1), o + Vector2i(6, 9), RoadSystem.Kind.QUAY_HIGH)
	var q := _walker(port)
	q.start(Vector2(o.x, o.y - 8))
	_go(q, Vector2(0, 1), true, 5.0)
	check(port.roads.has_deck(port.region.index(floori(q.at.x), floori(q.at.y))) and q.at.y > o.y + 2, "up onto the quay (%s of %s)" % [q.at, o])
	_go(q, Vector2(0, 1), true, 5.0)
	_go(q, Vector2(1, 0), true, 5.0)
	check(port.roads.has_deck(port.region.index(floori(q.at.x), floori(q.at.y))), "and not over its edge into the sea")
	check(absf(q.height - port.roads.height_m(floori(q.at.x), floori(q.at.y))) < 0.1, "stands on it")


func _trees() -> void:
	var sim := _sim()
	var w := _walker(sim)
	var bumped := 0
	for i: int in range(0, sim.region.tree_cells.size(), 23):
		var tree: int = sim.region.tree_cells[i]
		if not sim.region.has_tree(tree):
			continue
		var root3 := FellingView.tree_at(sim.region, tree).origin
		var root2 := Vector2(root3.x, root3.z)
		w.start(root2 + Vector2(1.6, 0.05))
		var near := INF
		for k: int in 40:
			w.step(root2 - w.at, false, 0.05)
			near = minf(near, w.at.distance_to(root2))
		bumped += 1 if near < Stroll.TRUNK - 0.05 else 0
	check(bumped == 0, "round every trunk (%d)" % bumped)


func _sight() -> void:
	var sim := _sim()
	var at := _meadow(sim, 7)
	var w := _walker(sim)
	var ground := sim.region.height_m(floori(at.x), floori(at.y))
	var eyes := Vector3(at.x, ground + 1.5, at.y)
	check(w.sight(eyes, eyes + Vector3(0, 2, 5)) == 1.0, "a free look over the grass")
	check(w.sight(eyes, eyes + Vector3(0, -3, 5)) < 0.7, "not through the ground")
	sim.buildings.place(&"house_small", Vector2i(at.floor()) + Vector2i(-2, 2), 0)
	var part := w.sight(eyes, eyes + Vector3(0, 1.5, 6))
	check(part < 0.6 and part > 0.1, "the wall of a house is in the way (%.2f)" % part)


func _looks() -> void:
	SoundSettings.file = "user://test_stroll.cfg"
	DirAccess.remove_absolute(SoundSettings.file)
	var g := GovernorLook.read()
	check(not g.chosen and g.coat == 0, "at first as he comes")
	g.female = true
	g.coat = 2
	g.feather = 4
	g.keep()
	var again := GovernorLook.read()
	check(again.chosen and again.female and again.coat == 2 and again.feather == 4, "the clothes are remembered")
	var config := ConfigFile.new()
	config.load(SoundSettings.file)
	config.set_value(GovernorLook.SECTION, "hat", 99)
	config.set_value(GovernorLook.SECTION, "skin", "?")
	config.save(SoundSettings.file)
	again = GovernorLook.read()
	check(again.hat < GovernorLook.HATS.size() and again.skin == 0, "a spoilt file does no harm")
	DirAccess.remove_absolute(SoundSettings.file)
	SoundSettings.file = "user://settings.cfg"
	for female: bool in [false, true]:
		again.female = female
		for i: int in 3:
			again.style = i
			again.beard = i
			var box := again.mesh().get_aabb()
			check(box.position.y > -0.05 and box.end.y > 1.8 and box.end.y < 2.2, "stands on the ground, hat on (%s)" % box)


func _words() -> void:
	var sim := _sim()
	sim.population.land_settlers(4, 7, sim.routine.camp(), sim.tick, 0)
	for i: int in 9 * 60:
		sim.step()
	var chatter := Chatter.new(sim)
	chatter.among = true
	var greeted := 0
	for lady: bool in [false, true]:
		chatter.lady = lady
		for c: Citizen in sim.population.citizens.values():
			for waved: bool in [false, true]:
				var text := chatter.hail(c, waved)
				if text == "":
					continue
				greeted += 1
				check(not text.contains("{") and not text.contains("[") and not text.contains("gubernatorze" if lady else "ani gubernator"), "to the right person: " + text)
			for poke: int in 6:
				check(not chatter.line(c, poke) in SpeechLines.LINES[&"poked"], "no word of a finger from the sky")
	check(greeted > 6, "people greet (%d)" % greeted)
	for tag: StringName in [&"hail", &"hail_wave", &"hail_child", &"hail_harbour", &"hail_rain", &"hail_winter"]:
		check(SpeechLines.LINES.has(tag) and not SpeechLines.LINES[tag].is_empty(), "words for %s" % tag)


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _game() -> void:
	SoundSettings.file = "user://test_stroll.cfg"
	var look := GovernorLook.new()
	look.keep()
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	(load("res://src/game/game_launch.gd") as GDScript).set("setup", setup)
	var game: Node = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.saver.enabled = false
	var sim: Simulation = game.runner.simulation
	var rig: CameraRig = game.rig
	var mode: StrollMode = game.stroll
	game.runner.clock.set_speed_index(2)
	rig.distance = 50.0
	rig.snap()
	await _frames(2)
	var high := rig.camera.global_position.y
	game.start_stroll()
	check(mode.on and mode.figure.visible and not mode.panel.visible and game.runner.clock.speed_index == 0, "down among the people, at the pace of the people")
	check(is_equal_approx(game.saver.view()["distance"], 50.0), "a save keeps the view from above")
	for i: int in 60:
		mode.step(0.05)
		rig._process(0.05)
	check(rig.walk_part() == 1.0 and rig.camera.global_position.distance_to(mode.figure.position) < 9.0 and rig.camera.global_position.y < high - 15.0, "the camera is behind the figure")
	var from := mode.walker.at
	var ahead := -rig.camera.global_basis.z
	mode.controls.stick = Vector2(0, 1)
	for i: int in 30:
		mode.step(0.05)
		rig._process(0.05)
	mode.controls.stick = Vector2.ZERO
	var gone := mode.walker.at - from
	check(gone.length() > 0.5 and gone.normalized().dot(Vector2(ahead.x, ahead.z).normalized()) > 0.3, "up on the stick is away from the camera (%s)" % gone)
	check(rig.target.distance_to(mode.figure.position) < 0.01, "everything near the figure is drawn in detail")
	# somebody stands near by
	var said := 0
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		var hour := sim.calendar.hour(sim.tick)
		if i % 5 or hour < 8 or hour > 19:
			continue
		for c: Citizen in sim.population.citizens.values():
			if said == 0 and c.outside() and c.walk == null and c.cell >= 0 and c.until_tick > sim.tick + 5:
				mode.walker.start(Walk.centre(c.cell, sim.region.size) + Vector2(1.5, 0))
				mode.step(0.05)
				await _frames(3)
				mode.wave()
				for k: int in 30:
					mode.step(0.05)
				said = game.speech.bubbles.size()
		if said:
			break
	check(said > 0, "somebody answers the wave (%d)" % said)
	# the menu over it, and up again
	game.open_menu()
	check(not mode.controls.visible, "the menu takes the thumbs")
	game.close_menu()
	check(mode.controls.visible and mode.on, "and gives them back")
	game._back()
	check(not mode.on and not rig.walking and game.runner.clock.speed_index == 2 and not mode.figure.visible, "up again, as fast as before")
	for i: int in 60:
		rig._process(0.05)
	check(is_equal_approx(rig.camera.fov, CameraRig.FOV) and rig.walk_part() == 0.0 and rig.camera.global_position.y > mode.figure.position.y + 12.0, "the old view")
	check(is_equal_approx(rig.camera.h_offset, 0.0), "straight again")
	game.free()
	DirAccess.remove_absolute(SoundSettings.file)
	SoundSettings.file = "user://settings.cfg"
