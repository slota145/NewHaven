extends "res://tests/test_base.gd"
## Showers (Weather): the same in the same world, never in winter or on the first day nor during the feast; crops ripen
## sooner, pigs get their mud, people go under a roof while the work goes on, some children stay out in the puddles; the
## washing is taken in; and how all of it looks.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_calendar()
	_fields()
	_people()
	_washing()
	await _view()


func _sim(families := 8, children := 6, world := 1234) -> Simulation:
	var setup := (defs.setup(&"normal") as GameSetup).duplicate(true) as GameSetup
	setup.world_seed = world
	setup.free_building = true
	setup.starting_families = families
	setup.starting_children = children
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.stockpile.add(&"bread", 5000)
	return sim


func _build(sim: Simulation, id: StringName) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(8, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _calendar() -> void:
	var a := _sim(1, 0)
	var b := _sim(1, 0)
	var other := _sim(1, 0, 77)
	var days: Array[int] = [0, 0, 0, 0]
	var same := true
	var differs := false
	var fits := true
	for day: int in 240:
		var s := a.weather.shower_of(day)
		var t := b.weather.shower_of(day)
		same = same and (s == null) == (t == null) and (s == null or s.from == t.from and s.to == t.to and s.heavy == t.heavy)
		differs = differs or (s == null) != (other.weather.shower_of(day) == null)
		if s:
			days[a.calendar.season(day * DAY)] += 1
			fits = fits and s.from >= day * DAY + Weather.FROM and s.to < (day + 1) * DAY and s.heavy > 0.4 and s.heavy <= 1.0
	check(same and differs, "a world always has the same weather, another one has its own")
	check(days[3] == 0 and days[0] in range(20, 42) and days[1] in range(10, 32) and days[2] in range(22, 46), "showers by season: %s of 60 days" % str(days))
	check(a.weather.shower_of(0) == null and fits, "the first day is dry, and every shower ends before midnight")
	var day := 1
	while a.weather.shower_of(day) == null:
		day += 1
	var s := a.weather.shower_of(day)
	var w := a.weather
	check(w.clouds_at(s.from - 20.0) > 0.2 and w.rain_at(s.from - 20.0) == 0.0, "clouds come before the rain")
	check(is_equal_approx(w.rain_at((s.from + s.to) * 0.5), s.heavy) and w.rain_at(s.to + 1.0) == 0.0, "it rains and stops")
	check(w.wet_at(s.to + 60.0) > 0.3 and w.wet_at(s.to + Weather.DRIES + 5.0) == 0.0, "puddles stay for a while and dry")
	a.tick = s.from + 60
	w.step()
	check(w.raining() and w.left() == s.to - a.tick and w.starts_today() == s.from - day * DAY, "now it rains")
	check(a.chronicle.entries.filter(func(e: Dictionary) -> bool: return e["k"] == "first_rain").size() == 1 and ChronicleText.line({"k": "first_rain"}) != "", "the first rain is in the chronicle")
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())) as Dictionary)
	check(b.weather.raining() and b.weather.seen, "also after loading")
	a.feast.place = 100
	w.step()
	check(not w.raining() and w.clouds_at(a.tick) == 0.0, "it waits for the feast")


func _fields() -> void:
	var dry := _sim(4, 0)
	var wet := _sim(4, 0)
	var ripe: Array[int] = []
	var grown: Array[float] = []
	for sim: Simulation in [dry, wet]:
		sim.weather.forced = 0.0
		var b := _build(sim, &"field")
		var garden := _build(sim, &"garden")
		for f: Building in [b, garden]:
			Farming.put(f, sim.building_defs[f.def_id], 0.3, sim.tick)
		sim.weather.forced = 1.0 if sim == wet else 0.0
		for i: int in 400:
			sim.step()
		sim.weather.forced = 0.0
		for f: Building in [b, garden]:
			ripe.append(sim.farming.ripe_of(f, sim.building_defs[f.def_id]))
			grown.append(f.grown)
		if sim == wet:
			var copy := _sim(1, 0)
			copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())) as Dictionary)
			check((copy.buildings.buildings[b.id] as Building).rained == b.rained and b.rained == 400, "saved with the field")
			b.rained = 9000
			check(ripe[0] - sim.farming.ripe_tick(b) == Farming.RAIN_MOST, "never more than a day")
	check(ripe[0] - ripe[2] == 400 * Farming.RAIN_GROWS and ripe[1] - ripe[3] == ripe[0] - ripe[2], "400 minutes of rain bring the harvest %d minutes nearer" % (ripe[0] - ripe[2]))
	check(grown[2] > grown[0] and grown[3] > grown[1], "one can see it (%.3f > %.3f, %.3f > %.3f)" % [grown[2], grown[0], grown[3], grown[1]])


func _people() -> void:
	var sim := _sim(10, 12)
	sim.weather.forced = 0.0
	var mill := _build(sim, &"woodcutter")
	var pigs := PackedInt32Array()
	while sim.calendar.minute_of_day(sim.tick) != 11 * 60:
		sim.step()
	var idle := func() -> int:
		var n := 0
		for c: Citizen in sim.population.citizens.values():
			n += 1 if sim.routine._in_the_sun(c) and not sim.routine.splashes(c) else 0
		return n
	var before: int = idle.call()
	sim.weather.forced = 0.8
	sim.weather.level = 0.0
	sim.weather.step()  # it begins
	for i: int in 45:
		sim.step()
	var splashing := 0
	var out := 0
	for i: int in 120:
		sim.step()
		out = maxi(out, idle.call())
		var now := 0
		for c: Citizen in sim.population.citizens.values():
			now += 1 if c.act == Citizen.Act.STROLL and c.stage == Citizen.Stage.CHILD else 0
		splashing = maxi(splashing, now)
	check(before > 1 and out == 0, "whoever only passes the time goes home (%d before, %d in the rain)" % [before, out])
	check(splashing > 0 and splashing <= 6, "some children stay in the puddles (%d)" % splashing)
	check(mill.workers > 0 and sim.population.citizens.values().any(func(c: Citizen) -> bool: return c.workplace_id == mill.id and c.act in [Citizen.Act.CHOP, Citizen.Act.BRING, Citizen.Act.WORK]), "the work goes on")
	sim.weather.forced = 0.0
	for i: int in 90:
		sim.step()
	check(idle.call() > 0, "afterwards they come out again (%d)" % idle.call())
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(14, 75, 3):
		for i: int in 12:
			if pigs.is_empty():
				var cells := FieldPlan.rect_cells(Rect2i(Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor()), Vector2i(14, 11)), sim.region.size)
				if sim.buildings.plan_field(&"pig_pen", cells).cells.size() == cells.size():
					pigs = cells
	var pen: Building = sim.buildings.buildings[sim.buildings.place_field(&"pig_pen", pigs)]
	sim.scheduler.cancel(pen.finish_event)
	sim.buildings._on_finished({"data": {"id": pen.id}})
	sim.pig_keeping.settle(pen)
	pen.herd.wet_until = 0
	sim.weather.forced = 1.0
	for i: int in 12:
		sim.step()
	check(pen.herd.wet_until > sim.tick + 1000, "the rain fills the wallow")


func _washing() -> void:
	var dry := HomeYard.washing(3, 720.0, 5, 6.0)
	check(dry.hung == 5 and HomeYard.washing(3, 720.0, 5, 6.0, 700).hung < 5, "the washing is taken in when it rains")
	check(HomeYard.washing(3, 780.0, 5, 6.0, 700).hung == 0, "all of it")
	check(HomeYard.washing(3, 500.0, 5, 6.0, 320).hung == 0, "nothing is hung out before a rainy morning")
	check(HomeYard.washing(3, 720.0, 5, 6.0, 1000).hung == 5, "but before a rainy evening it is")


func _view() -> void:
	SaveFiles.folder = "user://test_rain_saves"
	remove_tree(SaveFiles.folder)
	var setup := (defs.setup(&"normal") as GameSetup).duplicate(true) as GameSetup
	setup.world_seed = 1234
	(load("res://src/game/game_launch.gd") as GDScript).set("setup", setup)
	change_scene_to_file("res://scenes/game.tscn")
	await wait_frames(6)
	var game: Node = current_scene
	var sim: Simulation = game.runner.simulation
	var rain: RainView = game.rain
	game.runner.clock.set_paused(true)
	await wait_frames(2)
	check(rain.rain == 0.0 and not rain._node.visible, "a dry morning")
	sim.weather.forced = 1.0
	await wait_frames(3)
	check(rain._node.visible and rain.wet == 1.0 and game.region_view.land_material.get_shader_parameter("rain") == 1.0, "then it pours")
	check(game.citizens_view._rainy and game.sounds.ambience != null, "people know it")
	var a := Ambience.look(sim, Vector2(100, 100))
	check(Ambience.mix(a)[&"rain"] > 0.5, "one hears it")
	# puddles: nowhere beside a lower cell or in the water
	var map := sim.region
	var pools := 0
	var good := true
	var levels: PackedByteArray = game.region_view._puddles
	for z: int in range(1, map.size - 1):
		for x: int in range(1, map.size - 1):
			var i := z * map.size + x
			if levels[i * 3 + 2] < 150:
				continue
			pools += 1
			for n: int in [i - 1, i + 1, i - map.size, i + map.size]:
				good = good and map.heights[n] >= map.heights[i] and map.terrain[i] != RegionMap.WATER
	check(good and pools > map.size and pools < map.size * map.size / 4, "puddles lie on level ground (%d cells)" % pools)
	rain.splash(Vector3(50, 5, 50))
	await wait_frames(1)
	check(rain._drops.visible_instance_count == RainView.DROPS and rain._pools.visible_instance_count == 1, "a splash")
	for number: int in [CitizensView.RAIN_CAPE, CitizensView.RAIN_HOOD]:
		check(PersonMeshes.winter_piece(number).get_surface_count() == 1, "%s" % PersonMeshes.WINTER[number])
	check(UiTheme.symbol("rain") != null, "and a sign for it")
	game.saver.enabled = false
	remove_tree(SaveFiles.folder)
