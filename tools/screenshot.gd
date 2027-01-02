extends SceneTree
## Screenshots of the menu and the game screen at chosen times (to check the look without a phone).
## Needs a window: tools/screenshot.sh (Linux, also in the cloud) or
## godot --path . --resolution 1280x720 -s res://tools/screenshot.gd -- <output folder> [seed] [part: village, farm, light, saves, carry, roads, sea, harbour, ship, port, boat, houses, workshops, workshops_near, rocks, crane, fishers, fields, interface, panels, menu, benchmark]

## [file name, day, hour, minute, show debug, camera yaw (degrees), camera distance]
const SHOTS: Array[Array] = [
	["game_overview", 8, 13, 0, false, -35.0, 170.0],
	["game_summer_noon", 8, 12, 0, false, -35.0, 95.0],
	["game_spring_morning", 1, 8, 30, false, 40.0, 55.0],
	["game_autumn_afternoon", 14, 15, 0, false, 160.0, 45.0],
	["game_winter_noon", 20, 11, 0, false, -120.0, 70.0],
	["game_summer_evening", 9, 18, 50, false, -60.0, 30.0],
	["game_night", 10, 23, 0, true, -35.0, 80.0],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 2 and args[2] == "benchmark":
		await _benchmark(args[0])
		quit()
		return
	var out := args[0] if args.size() > 0 else "user://screenshots"
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(10)
	_save(out, "menu")
	if args.size() > 2 and args[2] == "menu":
		await _menu(out)
		quit()
		return
	if args.size() > 2 and args[2].begins_with("trial"):
		await _trial(out, args[2])
		quit()
		return
	var screen: Node = current_scene.open_new_game()
	screen.set_seed(1234)
	await _frames(60)
	_save(out, "new_game")
	screen.open_map()
	await _frames(90)
	_save(out, "site_map")
	screen.close_map()
	var defs: Node = root.get_node("DefDatabase")
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = int(args[1]) if args.size() > 1 else 1234
	if args.size() > 2 and args[2] == "big_map":
		setup.region_size = int(args[3]) if args.size() > 3 else 512
		await _loading(out, setup)
		return
	(load("res://src/game/game_launch.gd") as GDScript).set("at_once", true)
	(load("res://src/game/game_launch.gd") as GDScript).set("setup", setup)
	change_scene_to_file("res://scenes/game.tscn")
	await _frames(10)
	var game: Node = current_scene
	var runner: SimRunner = game.runner
	var rig: CameraRig = game.rig
	runner.clock.set_paused(true)
	var part := args[2] if args.size() > 2 else ""
	if part == "" or part == "village":
		await _camp(game, out)
		await _village(game, out)
		await _people(game, out)
		await _inside(game, out)
	if part == "" or part == "farm":
		await _farm(game, out)
	if part == "harbour":
		await _harbour(game, out)
		quit()
		return
	if part == "workshops":
		await _workshops(game, out)
	if part == "sound":
		await _sound(game, out)
	if part == "panels":
		await _panels(game, out)
		quit()
		return
	if part == "interface":
		await _interface(game, out)
		quit()
		return
	if part == "talk":
		await _talk(game, out)
		quit()
		return
	if part == "rocks":
		await _rocks(game, out)
	if part == "fishers":
		await _fishers(game, out)
		quit()
		return
	if part == "crane":
		await _crane(game, out)
	if part == "workshops_near":
		await _workshops_near(game, out)
	if part == "settlers":
		await _settlers(game, out)
		quit()
		return
	if part.begins_with("wake"):
		await _wake(game, out, part)
		quit()
		return
	if part.begins_with("gates"):
		await _gates(game, out, part)
		quit()
		return
	if part.begins_with("towers"):
		await _towers(game, out, part)
		quit()
		return
	if part.begins_with("engines"):
		await _engines(game, out, part)
		quit()
		return
	if part.begins_with("garrison"):
		await _garrison(game, out, part)
		quit()
		return
	if part.begins_with("keep"):
		await _keep(game, out, part)
		quit()
		return
	if part.begins_with("moats"):
		await _moats(game, out, part)
		quit()
		return
	if part.begins_with("castle"):
		await _castle(game, out, part)
		quit()
		return
	if part.begins_with("stroll"):
		await _stroll(game, out, part)
		quit()
		return
	if part == "timber_ui":
		var sim: Simulation = game.runner.simulation
		var id := _place_apart(sim, &"sawmill")
		sim.stockpile.amounts[&"wood"] = 18
		for i: int in 300:
			sim.step()
		_arrive(game)
		_look(game, sim.region.index(floori(sim.buildings.buildings[id].middle().x), floori(sim.buildings.buildings[id].middle().y)), -28.0, 20.0)
		game.building_panel.show_building(id)
		await _frames(20)
		_save(out, "timber")
		quit()
		return
	if part.begins_with("park"):
		await _in_park(game, out, part)
		return
	if part.begins_with("forest"):
		await _forest(game, out, part)
		return
	if part == "felling":
		await _felling(game, out)
		quit()
		return
	if part.begins_with("gardens"):
		await _gardens(game, out, part)
		quit()
		return
	if part.begins_with("rain"):
		await _rain(game, out, part)
		quit()
		return
	if part.begins_with("homes"):
		await _homes(game, out, part)
		quit()
		return
	if part == "sharpening":
		await _sharpening(game, out)
		quit()
		return
	if part.begins_with("splitting"):
		await _splitting(game, out, part)
		quit()
		return
	if part.begins_with("stage"):
		await _stage(game, out, part)
	if part.begins_with("drying"):
		await _drying(game, out)
		quit()
		return
	if part.begins_with("sawing"):
		await _sawing(game, out, part)
		quit()
		return
	if part.begins_with("porters"):
		await _porters(game, out, part)
		quit()
		return
	if part.begins_with("extend_"):
		await _extending(game, out, part)
		quit()
		return
	if part.begins_with("annex_"):
		await _annexes(game, out, part)
		quit()
		return
	if part.begins_with("coop_"):
		await _coop(game, out, part)
		quit()
		return
	if part.begins_with("stud_") and part != "stud_team":
		await _stud(game, out, part)
		quit()
		return
	if part.begins_with("cows_"):
		await _cows(game, out, part)
		quit()
		return
	if part in ["tavern_day", "tavern_do", "tavern_evening", "tavern_parrot", "tavern_rain"]:
		await _tavern_people(game, out, part)
		quit()
		return
	if part in ["inn_day", "inn_evening", "inn_play", "inn_inside", "inn_close", "inn_mulled"]:
		await _inn_people(game, out, part)
		quit()
		return
	if part.begins_with("watch"):
		await _watch(game, out, part)
		quit()
		return
	if part.begins_with("office"):
		await _office(game, out, part)
		quit()
		return
	if part.begins_with("market"):
		await _market(game, out, part)
		quit()
		return
	if part.begins_with("chores_"):
		await _chores(game, out, part)
		quit()
		return
	if part.begins_with("tavern_") or part.begins_with("inn_"):
		await _tavern(game, out, part)
		quit()
		return
	if part.begins_with("town_"):
		await _town_houses(game, out, part)
		return
	if part == "stud_team":
		await _stud_team(game, out)
		quit()
		return
	if part == "forge_horse":
		await _forge_horse(game, out)
		quit()
		return
	if part == "fit_ship":
		game.runner.simulation.setup.free_building = true
		await _tar_ship(game, out, part)
		quit()
		return
	if part.begins_with("mine_") or part.begins_with("iron_") or part.begins_with("forge_"):
		await _ore(game, out, part)
		quit()
		return
	if part.begins_with("war_"):
		await _war(game, out, part)
		quit()
		return
	if part.begins_with("battery"):
		await _battery(game, out, part)
		quit()
		return
	if part.begins_with("powder_"):
		await _powder(game, out, part)
		quit()
		return
	if part.begins_with("tar_"):
		await _tar(game, out, part)
		quit()
		return
	if part.begins_with("vine_"):
		await _vines(game, out, part)
		quit()
		return
	if part == "olive_home":
		await _tiled_homes(game, out, true)
		quit()
		return
	if part.begins_with("spice_"):
		await _spice_garden(game, out, part)
		quit()
		return
	if part.begins_with("woad_"):
		await _woad_field(game, out, part)
		quit()
		return
	if part.begins_with("small_"):
		await _small(game, out, part)
		quit()
		return
	if part.begins_with("dress_"):
		await _dresses(game, out, part)
		quit()
		return
	if part.begins_with("blue_"):
		await _blue(game, out, part)
		quit()
		return
	if part.begins_with("dye_"):
		await _dye_house(game, out, part)
		quit()
		return
	if part.begins_with("dry_"):
		await _spice_house(game, out, part)
		quit()
		return
	if part.begins_with("olive_"):
		await _olives(game, out, part)
		quit()
		return
	if part.begins_with("bath_"):
		await _bath(game, out, part)
		quit()
		return
	if part.begins_with("wine_") or part.begins_with("oil_"):
		await _wine(game, out, part)
		quit()
		return
	if part.begins_with("pottery_"):
		await _pottery(game, out, part)
		return
	if part.begins_with("salt_"):
		await _salt(game, out, part)
		quit()
		return
	if part.begins_with("apiary_"):
		await _apiary(game, out, part)
		return
	if part.begins_with("brewery_"):
		await _brewery(game, out, part)
		quit()
		return
	if part.begins_with("dairy_"):
		await _dairy(game, out, part)
		quit()
		return
	if part.begins_with("storm_"):
		await _storm(game, out, part)
		quit()
		return
	if part.begins_with("truffles"):
		await _truffles(game, out, part)
		return
	if part.begins_with("pigs_"):
		await _pigs(game, out, part)
		quit()
		return
	if part.begins_with("sheep_"):
		await _sheep(game, out, part)
		quit()
		return
	if part.begins_with("granary_"):
		await _granary(game, out, part)
		quit()
		return
	if part.begins_with("garden_"):
		await _garden(game, out, part)
		quit()
		return
	if part.begins_with("orch_") or part.begins_with("hop_"):
		await _perennial(game, out, part)
		quit()
		return
	if part == "harvest":
		await _harvest(game, out)
		quit()
		return
	if part.begins_with("feast"):
		await _feast(game, out, part)
		quit()
		return
	if part == "seasons":
		await _seasons(game, out)
		quit()
		return
	if part.begins_with("trip"):
		await _trip(game, out, part)
		quit()
		return
	if part.begins_with("forage_"):
		await _forage(game, out, part)
		quit()
		return
	if part.begins_with("winter_"):
		await _winter_people(game, out, part)
		quit()
		return
	if part.begins_with("leather_"):
		await _leather(game, out, part)
		quit()
		return
	if part.begins_with("hunt_"):
		await _hunt(game, out, part)
		quit()
		return
	if part.get_slice("_", 0) in ["fri", "cor", "flu", "car", "lin"] or part in ["prize", "big_yard", "big_site", "big_work", "big_work2", "big_late", "big_launch", "brig", "brig_sea", "big_ui", "gal_work", "gal_work2", "gal_late", "gal_launch", "gal_port", "gal_sea", "gal_ui", "gal_night"]:
		await _big(game, out, part)
		quit()
		return
	if part.begins_with("dock"):
		await _docks(game, out, part)
		quit()
		return
	if part.begins_with("guest"):
		await _guest(game, out, part)
		quit()
		return
	if part in ["cog", "cog_sea", "cog_gold", "cog_yard", "cog_load", "cog_ui", "mail", "mail_sea", "mail_yard"]:
		await _cog(game, out, part)
		quit()
		return
	if part in ["shipyard", "shipyard_late", "launch", "shipyard_quay", "shipyard_ui"]:
		await _shipyard(game, out, part)
		quit()
		return
	if part == "masons":
		await _masons(game, out)
		quit()
		return
	if part == "baker" or part == "baker_hearts":
		await _baker(game, out, part == "baker_hearts")
		quit()
		return
	if part == "birds":
		await _birds(game, out)
		quit()
		return
	if part == "houses":
		await _houses(game, out)
		quit()
		return
	if part == "fields":
		await _fields(game, out)
		quit()
		return
	if part == "port_cats":
		await _port(game, out, false, true)
		quit()
		return
	if part == "port" or part == "boat":
		await _port(game, out, part == "boat")
		quit()
		return
	if part == "ship":
		await _ship(game, out)
		quit()
		return
	if part == "book_pictures":
		await _book_pictures(game, out)
		quit()
		return
	if part == "book":
		await _book(game, out)
		quit()
		return
	if part in ["letters", "letters_pile"]:
		await _letters(game, out, part == "letters_pile")
		quit()
		return
	if part == "sea":
		await _sea(game, out)
		quit()
		return
	if part == "roads":
		await _roads(game, out)
		quit()
		return
	if part == "carry":
		await _carry(game, out)
	if part == "saves":
		for i: int in 300:
			game.runner.simulation.step()
		await _saves(game, out)
	if part == "village" or part == "farm" or part == "saves" or part == "carry":
		quit()
		return
	for shot: Array in SHOTS:
		rig.yaw = deg_to_rad(shot[5])
		rig.distance = shot[6]
		rig.snap()
		runner.simulation.tick = int(shot[1]) * GameCalendar.MINUTES_PER_DAY + int(shot[2]) * 60 + int(shot[3])
		(game.get("_debug") as Label).visible = shot[4]
		await _frames(5)
		_save(out, shot[0])
	await _saves(game, out)
	quit()


## The first morning: the settlers' camp.
func _camp(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	for i: int in 200:
		sim.step()
	_look(game, sim.routine.campfire, -30.0, 26.0)
	await _frames(20)
	_save(out, "game_camp")
	game.rig.target = Vector3(sim.region.heart.x, 0.0, sim.region.heart.y)


## Morning way to work, paths after two weeks, a woodcutter at a tree, a boat on the river.
func _people(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	for i: int in 10 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
	while sim.calendar.minute_of_day(sim.tick) != 17 * 60:
		sim.step()
	var mill := 0
	for id: int in sim.buildings.buildings:
		if sim.buildings.buildings[id].def_id == &"sawmill":
			mill = sim.routine.door_cell(sim.buildings.buildings[id])
	_look(game, mill, -30.0, 50.0)
	await _frames(70)
	_save(out, "game_paths")
	_look(game, mill, 20.0, 18.0)
	await _frames(20)
	_save(out, "game_people")
	_send_across(sim)
	for want: String in ["boat", "chop"]:
		for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
			sim.step()
			var found := _find(sim, want)
			if found >= 0:
				_look(game, found, 20.0, 12.0)
				await _frames(20)
				_save(out, "game_" + want)
				break


## Work at the stations, and houses opened to look inside, by day and by night.
func _inside(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	while sim.calendar.minute_of_day(sim.tick) != 10 * 60:
		sim.step()
	for want: Array in [[&"sawmill", "sawmill", 17.0], [&"woodcutter", "hut", 12.0], [&"storehouse", "store", 17.0],
			[&"house_small", "house_day", 14.0], [&"house_small", "house_night", 14.0]]:
		if want[1] == "house_day":
			while sim.calendar.minute_of_day(sim.tick) != 20 * 60 + 50:
				sim.step()
		if want[1] == "house_night":
			while sim.calendar.minute_of_day(sim.tick) != 23 * 60:
				sim.step()
		for id: int in sim.buildings.buildings:
			var b: Building = sim.buildings.buildings[id]
			if b.def_id != want[0]:
				continue
			_look(game, sim.region.index(int(ProductionSystem.centre(b).x), int(ProductionSystem.centre(b).y)),
				b.rotation * 90.0 + 35.0, want[2])
			if want[0] == &"sawmill" or want[0] == &"woodcutter":
				# wait until enough people are at their stations
				for i: int in 1500:
					var busy := 0
					for c: Citizen in sim.workforce.workers_of(id):
						busy += 1 if c.walk == null and c.act == Citizen.Act.WORK else 0
					var hour := sim.calendar.hour(sim.tick)
					if hour > 7 and hour < 17 and busy >= (3 if want[0] == &"sawmill" else 1):
						break
					sim.step()
				await _frames(60)
				_save(out, "game_%s" % want[1])
			game.build_tool.selected.emit(id)
			await _frames(60)
			_save(out, "game_%s_open" % want[1])
			break
	game.build_tool.selected.emit(0)
	await _frames(40)


## The bread chain: a field through its stages, the mill and the bakery.
func _farm(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	var centre := Vector2i(floori(sim.region.size * 0.5) + 22, floori(sim.region.size * 0.55) - 8)
	for id: StringName in [&"field", &"mill", &"bakery", &"field"]:
		sim.stockpile.add(&"wood", 40)
		_place_near(sim, id, centre)
	for i: int in 3 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
	while sim.calendar.minute_of_day(sim.tick) != 15 * 60:
		sim.step()
	var at: Dictionary[StringName, Building] = {}
	for id: int in sim.buildings.buildings:
		var b: Building = sim.buildings.buildings[id]
		if not at.has(b.def_id):
			at[b.def_id] = b
	for want: Array in [[&"field", "field", 22.0, 30.0], [&"mill", "mill", 30.0, 30.0], [&"bakery", "bakery", 16.0, 35.0]]:
		if not at.has(want[0]):
			print("no place for ", want[0])
			continue
		var b := at[want[0]]
		var c := ProductionSystem.centre(b)
		_look(game, sim.region.index(int(c.x), int(c.y)), b.rotation * 90.0 + want[3], want[2])
		await _frames(50)
		_save(out, "game_" + want[1])
		if want[0] != &"field":
			game.build_tool.selected.emit(b.id)
			await _frames(50)
			_save(out, "game_%s_open" % want[1])
			game.build_tool.selected.emit(0)
			await _frames(40)


## Drawing fields on a slope and what becomes of them.
func _fields(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(24, 4)
	for i: int in 300:
		sim.step()
	var size := sim.region.size
	# hilly but arable land
	var best := Vector2i(-1, -1)
	var best_score := -1.0
	for z: int in range(50, size - 60, 5):
		for x: int in range(40, size - 60, 5):
			var p := sim.buildings.plan_field(&"field", FieldPlan.rect_cells(Rect2i(x, z, 40, 26), size))
			var h := sim.region.height_range(Rect2i(x, z, 40, 26))
			var trees := 0
			for cell: int in FieldPlan.rect_cells(Rect2i(x - 8, z - 4, 56, 44), size):
				trees += 1 if sim.region.has_tree(cell) else 0
			var camp := Vector2(sim.routine.campfire % size, sim.routine.campfire / size)
			var score := p.cells.size() / 1040.0 + minf(h.y - h.x, 14) * 0.03 - trees * 0.004 \
				- (1.0 if camp.distance_to(Vector2(x + 20, z + 13)) < 45.0 else 0.0)
			if score > best_score:
				best_score = score
				best = Vector2i(x, z)
	print("fields at ", best, " heights ", sim.region.height_range(Rect2i(best, Vector2i(40, 26))))
	var tool: FieldTool = game.field_tool
	var blob: Array[Vector2i] = []
	for i: int in 40:
		var a := i / 40.0 * TAU
		blob.append(best + Vector2i((Vector2(12, 12) + Vector2(cos(a) * 11.0, sin(a) * (7.0 + 2.5 * sin(a * 2.0 + 1.0)))).round()))
	sim.buildings.place(&"house_small", best + Vector2i(17, 15), 0)
	_look(game, sim.region.index(best.x + 19, best.y + 12), -25.0, 48.0)
	tool.start(&"field")
	await _frames(10)
	_save(out, "fields_start")
	tool.draw_stroke(blob)
	await _frames(20)
	_save(out, "fields_draw")
	tool.confirm()
	tool.draw_stroke([best + Vector2i(26, 1), best + Vector2i(38, 11)] as Array[Vector2i])
	tool.confirm()
	tool.draw_stroke([best + Vector2i(26, 14), best + Vector2i(33, 25)] as Array[Vector2i])
	tool.confirm()
	tool.cancel()
	for i: int in 200:
		sim.step()
	await _frames(20)
	_save(out, "fields_work")
	while sim.tick < 8 * GameCalendar.MINUTES_PER_DAY + 15 * 60:
		sim.step()
	var fields: Array[Building] = []
	for id: int in sim.buildings.buildings:
		if sim.buildings.buildings[id].def_id == &"field":
			fields.append(sim.buildings.buildings[id])
	print("fields: ", fields.size())
	for stage: Array in [["fields_growing", [0.35, 0.55, 0.12]], ["fields_ripe", [0.92, 0.84, 0.6]]]:
		for i: int in fields.size():
			fields[i].cycle_active = true
			fields[i].work = roundi(ProductionSystem.cycle_work(fields[i], sim.building_defs[&"field"]) * (stage[1][i] as float))
		_look(game, sim.region.index(best.x + 19, best.y + 12), -25.0, 48.0)
		await _frames(50)
		_save(out, stage[0])
	print("triangles near: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	_look(game, sim.region.index(best.x + 13, best.y + 12), 20.0, 20.0)
	await _frames(50)
	_save(out, "fields_close")
	_look(game, sim.region.index(best.x + 19, best.y + 12), -25.0, 95.0)
	await _frames(20)
	_save(out, "fields_far")
	print("triangles far: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	sim.tick = 20 * GameCalendar.MINUTES_PER_DAY + 13 * 60
	_look(game, sim.region.index(best.x + 19, best.y + 12), -25.0, 48.0)
	await _frames(20)
	_save(out, "fields_winter")
	game.build_tool.selected.emit(fields[0].id)
	await _frames(10)
	_save(out, "fields_panel")


## Sends somebody over the river, so there is a boat to look at.
func _send_across(sim: Simulation) -> void:
	while sim.calendar.minute_of_day(sim.tick) != 9 * 60:
		sim.step()
	for z: int in range(40, 90):
		for x: int in range(2, sim.region.size - 14):
			if sim.paths.can_stand(x, z) and sim.region.is_water(x + 2, z) and sim.paths.can_stand(x + 12, z):
				var c: Citizen = sim.population.citizens.values()[0]
				c.cell = sim.region.index(x, z)
				c.act = Citizen.Act.STROLL
				c.walk = sim.paths.walk(sim.paths.route(c.cell, sim.region.index(x + 12, z)), sim.tick)
				c.until_tick = c.walk.arrive_tick
				return


func _find(sim: Simulation, want: String) -> int:
	var minute := sim.calendar.minute_of_day(sim.tick)
	if minute < 8 * 60 or minute > 16 * 60:
		return -1
	for id: int in sim.population.citizens:
		var c: Citizen = sim.population.citizens[id]
		if want == "chop" and c.walk == null and c.act == Citizen.Act.CHOP:
			return c.cell
		if want == "boat" and c.walk:
			var cell := c.walk.cells[floori(c.walk.progress(sim.tick))]
			if sim.paths.is_water(cell) and sim.paths.is_water(c.walk.cells[maxi(floori(c.walk.progress(sim.tick)) - 2, 0)]):
				return cell
	return -1


func _look(game: Node, cell: int, yaw: float, distance: float) -> void:
	var sim: Simulation = game.runner.simulation
	var p := Walk.centre(cell, sim.region.size)
	game.rig.target = Vector3(p.x, 0.0, p.y)
	game.rig.yaw = deg_to_rad(yaw)
	game.rig.distance = distance
	game.rig.snap()


## Builds a small village near the camera target: finished buildings and two construction sites,
## then shows the build ghost and the info panel.
func _village(game: Node, out: String) -> void:
	var runner: SimRunner = game.runner
	var rig: CameraRig = game.rig
	var sim := runner.simulation
	sim.stockpile.add(&"wood", 100)
	sim.stockpile.add(&"planks", 60)
	var centre := Vector2i(floori(rig.target.x), floori(rig.target.z))
	for id: StringName in [&"sawmill", &"house_small", &"house_small", &"woodcutter", &"house_small", &"woodcutter"]:
		_place_near(sim, id, centre)
	for i: int in 500:
		sim.step()
	_place_near(sim, &"storehouse", centre)
	_place_near(sim, &"house_small", centre)
	for i: int in 150:
		sim.step()
	rig.yaw = deg_to_rad(-30.0)
	rig.distance = 60.0
	rig.snap()
	await _frames(5)
	_save(out, "game_village")
	var tool: BuildTool = game.build_tool
	tool.start(&"woodcutter")
	await _frames(5)
	_save(out, "game_build_blocked")
	var spot := _spot_near(sim, &"woodcutter", centre + Vector2i(6, 6))
	if spot.z >= 0:
		if spot.z == 1:
			tool.rotate_building()
		tool._set_origin(Vector2i(spot.x, spot.y))
	rig.distance = 60.0
	rig.target = Vector3(spot.x + 3, rig.target.y, spot.y + 3)
	rig.snap()
	await _frames(5)
	_save(out, "game_build_ghost")
	tool.cancel()
	for id: int in sim.buildings.buildings:
		if sim.buildings.buildings[id].def_id == &"sawmill":
			tool.selected.emit(id)
			break
	await _frames(5)
	_save(out, "game_building_panel")
	tool.selected.emit(0)
	for i: int in 3 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
	var people: PopulationPanel = game.population_panel
	people.toggle()
	await _frames(5)
	_save(out, "game_population")
	people.toggle()


func _place_near(sim: Simulation, id: StringName, centre: Vector2i) -> void:
	var spot := _spot_near(sim, id, centre)
	if spot.z >= 0:
		sim.buildings.place(id, Vector2i(spot.x, spot.y), spot.z)


## Free spot near the centre: (x, z, rotation), rotation -1 when none.
func _spot_near(sim: Simulation, id: StringName, centre: Vector2i) -> Vector3i:
	var def: BuildingDef = sim.building_defs[id]
	for r: int in range(0, 60, 2):
		for z: int in range(centre.y - r, centre.y + r + 1, 2):
			for x: int in range(centre.x - r, centre.x + r + 1, 2):
				if absi(x - centre.x) != r and absi(z - centre.y) != r:
					continue
				var rot := (x + z) % 2
				var size := BuildingSystem.rotated_size(def, rot)
				# keep a 2 m gap around (room for paths)
				var gap := Vector2i(x - 2, z - 2)
				if sim.buildings.check(id, gap, rot) == BuildingSystem.Problem.OUTSIDE:
					continue
				if not _free(sim, Rect2i(gap, size + Vector2i(4, 4))):
					continue
				if sim.buildings.check(id, Vector2i(x, z), rot) == BuildingSystem.Problem.NONE:
					return Vector3i(x, z, rot)
	return Vector3i(0, 0, -1)


func _free(sim: Simulation, rect: Rect2i) -> bool:
	for z: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if sim.buildings.at(Vector2i(x, z)) != 0:
				return false
	return true


## A big region: the loading screen with its times, then looks from near and far.
func _loading(out: String, setup: GameSetup) -> void:
	(load("res://src/game/game_launch.gd") as GDScript).set("setup", setup)
	var t := Time.get_ticks_msec()
	change_scene_to_file("res://scenes/game.tscn")
	await _frames(3)
	var worst := 0
	var shot := false
	while current_scene == null or not current_scene.get("loaded"):
		var f := Time.get_ticks_msec()
		await process_frame
		worst = maxi(worst, Time.get_ticks_msec() - f)
		if not shot and Time.get_ticks_msec() - t > 900:
			shot = true
			_save(out, "loading")
	print("loaded in %d ms, the longest wait %d ms" % [Time.get_ticks_msec() - t, worst])
	var game: Node = current_scene
	game.runner.clock.set_paused(true)
	game.runner.simulation.tick = 11 * 60
	await _frames(5)
	_save(out, "start")
	game._ui.visible = false
	var rig: CameraRig = game.rig
	for look: Array in [["near", 70.0], ["wide", 170.0], ["high", 240.0], ["highest", rig.farthest]]:
		rig.distance = look[1]
		rig.snap()
		game.region_view.settle()
		await _frames(4)
		_save(out, look[0])
		print("%s: %d k triangles, %d calls; region %d k" % [look[0], Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), game.region_view.triangles / 1000.0])
	# the sea and the far corner of the land
	for look: Array in [["bay", Vector2(0.5, 0.8), 2.6], ["corner", Vector2(0.15, 0.15), 0.6]]:
		rig.target = Vector3(look[1].x, 0, look[1].y) * game.runner.simulation.region.size
		rig.yaw = look[2]
		rig.distance = 200.0
		rig.snap()
		game.region_view.settle()
		await _frames(4)
		_save(out, look[0])
	quit()


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _save(out: String, file_name: String) -> void:
	var path := out.path_join(file_name + ".png")
	root.get_texture().get_image().save_png(path)
	print("saved ", path)


## The game menu, saving and the main menu with saves (in a folder of their own).
func _saves(game: Node, out: String) -> void:
	SaveFiles.folder = "user://screenshot_saves"
	for old: SaveFiles.Info in SaveFiles.list():
		SaveFiles.delete(old.path)
	_look(game, game.runner.simulation.routine.campfire, -30.0, 40.0)
	await _frames(20)
	game.open_menu()
	await _frames(5)
	_save(out, "game_menu")
	game.saver.autosave()
	game.open_saves(true)
	for title: String in ["Nowa Przystań", "Przed zimą", "Eksperyment z młynem"]:
		game._save(title, "")
	await _frames(5)
	_save(out, "save_screen")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(10)
	_save(out, "menu_saves")
	current_scene.open_saves()
	await _frames(5)
	_save(out, "load_screen")


## People carrying each kind of goods: first to the camp, then porters of a storehouse.
func _carry(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	for i: int in 60:
		sim.step()
	_look(game, sim.routine.campfire, 150.0, 18.0)
	await _frames(20)
	_save(out, "carry_camp")
	# one person with each kind of goods in a row by the river
	var row := sim.routine.campfire
	var i_good := 0
	var goods: Array[StringName] = [&"wood", &"planks", &"grain", &"flour", &"bread"]
	for id: int in sim.population.citizens:
		var c: Citizen = sim.population.citizens[id]
		if c.stage == Citizen.Stage.CHILD or i_good >= goods.size():
			continue
		var h := Haul.new()
		h.good = goods[i_good]
		h.count = 6
		h.loaded = true
		sim.logistics.hauls[id] = h
		c.walk = null
		c.act = Citizen.Act.HAUL
		c.cell = row + 13 + (i_good - 2) * 2 + 3 * sim.region.size
		c.appearance_seed = (c.appearance_seed & 0xfffff00) + 0x77
		i_good += 1
	_look(game, row + 13 + 3 * sim.region.size, 0.0, 13.0)
	await _frames(12)
	_save(out, "carry_goods")
	game.rig.target = Vector3(sim.region.heart.x, 0.0, sim.region.heart.y)
	var centre := Vector2i(floori(sim.region.size * 0.5) + 4, floori(sim.region.size * 0.55) - 6)
	for id: StringName in [&"storehouse", &"woodcutter", &"sawmill", &"field", &"mill", &"bakery"]:
		sim.stockpile.add(&"wood", 60)
		sim.stockpile.add(&"planks", 60)
		_place_near(sim, id, centre)
	sim.population.add_settlers(8, 4)
	sim.workforce.mark_changed()
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
	for id: int in sim.buildings.buildings:
		print("%s: %s" % [sim.buildings.buildings[id].def_id, ProductionSystem.STATUS_TEXT[sim.buildings.buildings[id].status]])
		if sim.buildings.buildings[id].def_id == &"storehouse":
			game.build_tool.selected.emit(id)
	_look(game, sim.logistics.store_near(0), 0.0, 32.0)
	await _frames(40)
	_save(out, "carry_store")


## The performance test (short), its report and the menu with its button.
## A village in the rain: near and far, the port, children in the puddles, the pigs, and after the rain.
func _rain(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.stockpile.add(&"bread", 900)
	sim.population.add_settlers(12, 16)
	sim.weather.forced = 0.0
	var at := Vector2i.ZERO
	var best := 999.0
	for z: int in range(20, sim.region.size - 30, 3):
		for x: int in range(12, sim.region.size - 50, 3):
			var high := sim.region.height_range(Rect2i(x, z - 12, 38, 22))
			var mark := (high.y - high.x) * 4.0 + Vector2(x, z).distance_to(Vector2.ONE * sim.region.size * 0.5) * 0.15
			if mark < best and sim.paths.can_stand(x, z) and sim.paths.can_stand(x + 18, z) and sim.paths.can_stand(x + 36, z) and sim.paths.can_stand(x + 18, z - 10):
				best = mark
				at = Vector2i(x, z)
	var middle := sim.region.index(at.x + 18, at.y)
	_clear_around(game, middle, 26.0)
	print("rain at ", at, " people ", sim.population.count(), " ", sim.region.height_range(Rect2i(at.x, at.y - 11, 46, 22)))
	var x := at.x
	for id: StringName in [&"house_medium", &"bakery", &"house_small", &"house_large"] as Array[StringName]:
		var foot: Vector2i = sim.building_defs[id].footprint
		print(id, " ", sim.buildings.place(id, Vector2i(x, at.y - foot.y - 2), 0))
		x += foot.x + 3
	sim.buildings.place(&"field", Vector2i(at.x, at.y + 4), 2)
	sim.buildings.place(&"garden", Vector2i(at.x + 14, at.y + 4), 2)
	sim.buildings.place(&"house_medium", Vector2i(at.x + 26, at.y + 4), 2)
	sim.roads.build(at, at + Vector2i(36, 0), RoadSystem.Kind.DIRT)
	for b: Building in sim.buildings.buildings.values():
		sim.scheduler.cancel(b.finish_event)
		sim.buildings._on_finished({"data": {"id": b.id}})
		if sim.building_defs[b.def_id].sown():
			Farming.put(b, sim.building_defs[b.def_id], 0.5, sim.tick)
	_hour(sim, 8)
	_hour(sim, 11 if part != "rain_dusk" else 18)
	if part == "rain_look":
		_look(game, middle, 25.0, 30.0)
		await _frames(20)
		_save(out, "dry")
	sim.weather.forced = 0.9
	sim.weather.level = 0.0
	for i: int in 40:
		sim.step()
	match part:
		"rain_look":
			for d: float in [14.0, 30.0, 70.0]:
				_look(game, middle, 25.0, d)
				await _frames(20)
				_save(out, "rain_%d" % roundi(d))
			var port := Vector2i(roundi(RegionShape.of(sim.region).bay_x), sim.region.size - 30)
			_look(game, sim.region.index(port.x, port.y), 25.0, 30.0)
			await _frames(20)
			_save(out, "sea")
			for b: Building in sim.buildings.buildings.values():
				if b.def_id == &"house_medium":
					game.buildings_view.open(b.id)
					_look(game, sim.region.index(b.door().x, b.door().y), 25.0, 14.0)
					break
			await _frames(40)
			_save(out, "inside")
		"rain_kids":
			game.runner.clock.set_paused(false)
			var n := 0
			for k: int in 900:
				await _frames(1)
				var kid: Citizen = null
				for c: Citizen in sim.population.citizens.values():
					if c.act == Citizen.Act.STROLL and c.walk == null and sim.routine.splashes(c) and c.until_tick > sim.tick + 5:
						kid = c
						break
				if kid == null:
					continue
				_look(game, kid.cell, rad_to_deg(game.citizens_view._yaw.get(kid.id, 0.0)) + 25.0, 7.0)
				await _frames(1)
				if game.rain._splashes.size() > 0 and game.rain._splashes[0][1] > 0.08:
					_save(out, "kid_%d" % n)
					n += 1
					await _frames(6)
				if n >= 4:
					break
			for c: Citizen in sim.population.citizens.values():
				if c.walk and c.stage == Citizen.Stage.ADULT and n < 8:
					var goes := c.walk.cells[clampi(floori(c.walk.progress(sim.tick)), 0, c.walk.cells.size() - 1)]
					_look(game, goes, 25.0, 8.0)
					await _frames(3)
					_save(out, "walk_%d" % n)
					n += 1
		"rain_dusk":
			_look(game, middle, 25.0, 26.0)
			await _frames(40)
			_save(out, "dusk")
	if part == "rain_look":
		game.buildings_view.open(0)
		game.region_view.set_rain(1.0, 0.0)
		game.rain.set_process(false)
		game.rain._node.visible = false
		sim.weather.forced = 0.0
		for d: float in [12.0, 30.0]:
			_look(game, middle, 25.0, d)
			await _frames(20)
			_save(out, "after_%d" % roundi(d))


func _benchmark(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var bench: GDScript = load("res://src/game/benchmark.gd")
	var few: Array[int] = [1]
	bench.set("stages", few)
	bench.set("seconds", 2.0)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(10)
	_save(out, "bench_menu")
	(load("res://src/game/game_launch.gd") as GDScript).set("benchmark", true)
	change_scene_to_file("res://scenes/game.tscn")
	await _frames(4)
	var game: Node = current_scene
	while is_instance_valid(game) and not (game.benchmark._label.text as String).ends_with("osób"):
		await process_frame
	await _frames(1)
	_save(out, "bench_run")
	while is_instance_valid(game) and game.rig.distance > 60.0:
		await process_frame
	await _frames(1)
	_save(out, "bench_near")
	while is_instance_valid(game) and game.rig.distance < 30.0:
		await process_frame
	await _frames(2)
	_save(out, "bench_port")
	while is_instance_valid(game) and game.runner.simulation.weather.forced < 0.5:
		await process_frame
	await _frames(2)
	if is_instance_valid(game):
		_save(out, "bench_rain")
	while is_instance_valid(game):
		await process_frame
	await _frames(10)
	_save(out, "bench_report")


## A street with a store, a cart shed and workshops, a bridge, a cart on the way, and drawing a road.
func _roads(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(8, 4)
	var size := sim.region.size
	var at := _street(sim)
	print("street at ", at)
	var trees := sim.region.remove_trees_in(Rect2i(at.x - 2, at.y - 14, 56, 30))
	sim.events.trees_removed.emit(trees)
	for i: int in 300:
		sim.step()
	var ids: Array[StringName] = [&"storehouse", &"cart_shed", &"mill", &"bakery", &"sawmill"]
	var x := at.x
	for id: StringName in ids:
		var foot: Vector2i = sim.building_defs[id].footprint
		if sim.buildings.place(id, Vector2i(x, at.y - foot.y - 1), 0) == 0:
			print("no room for ", id)
		x += foot.x + 2
	for i: int in 3:
		sim.buildings.place(&"field", Vector2i(at.x + i * 12, at.y + 3), 2)
	game.road_tool.start(RoadSystem.Kind.DIRT)
	game.road_tool.draw_line(at, at + Vector2i(x - at.x - 2, 0))
	_look(game, sim.region.index(at.x + 20, at.y), -25.0, 45.0)
	await _frames(20)
	_save(out, "roads_draw")
	game.road_tool.confirm()
	var banks := _crossing(sim, at + Vector2i(20, 0))
	print("bridge ", banks)
	game.road_tool.draw_line(banks[0], banks[1])
	_look(game, sim.region.index((banks[0].x + banks[1].x) >> 1, (banks[0].y + banks[1].y) >> 1), 30.0, 24.0)
	await _frames(20)
	_save(out, "roads_bridge_draw")
	game.road_tool.confirm()
	game.road_tool.cancel()
	sim.step()
	await _frames(20)
	_save(out, "roads_bridge")
	for i: int in 1440 + 300:
		sim.step()
	sim.roads.build(at, at + Vector2i(18, 0), RoadSystem.Kind.PLANKS)
	_look(game, sim.region.index(at.x + 20, at.y), -25.0, 45.0)
	await _frames(20)
	_save(out, "roads_street")
	_look(game, sim.region.index(at.x + 13, at.y - 4), 20.0, 17.0)
	await _frames(20)
	_save(out, "roads_shed")
	_look(game, sim.region.index(at.x + 24, at.y), 25.0, 14.0)
	await _frames(20)
	_save(out, "roads_dirt")
	_look(game, sim.region.index(at.x + 5, at.y), 25.0, 11.0)
	await _frames(20)
	_save(out, "roads_planks")
	for i: int in 400:
		sim.step()
		var found := -1
		for id: int in sim.logistics.carts:
			var c: Citizen = sim.population.citizens[id]
			var h: Haul = sim.logistics.hauls.get(id)
			if c.walk and h and h.loaded and c.walk.cells.size() > 12 and absf(c.walk.progress(sim.tick) - c.walk.cells.size() * 0.5) < 3.0:
				found = c.walk.cells[floori(c.walk.progress(sim.tick))]
		if found >= 0:
			_look(game, found, 25.0, 11.0)
			await _frames(20)
			_save(out, "roads_cart")
			break
	print("carts: ", sim.logistics.carts.size(), " stock ", sim.stockpile.amounts)


## Dry ground for a street 46 m long, nearest to the middle.
func _street(sim: Simulation) -> Vector2i:
	var best := Vector2i(10, 20)
	var best_d := INF
	for z: int in range(14, sim.region.size - 14, 2):
		for x: int in range(4, sim.region.size - 50, 2):
			var d := Vector2(x + 23, z).distance_to(Vector2.ONE * sim.region.size * 0.5)
			if d >= best_d:
				continue
			var ok := sim.region.height_range(Rect2i(x, z - 11, 46, 22))
			if ok.y - ok.x > 8:
				continue
			var dry := true
			for cx: int in range(x, x + 46, 3):
				for cz: int in range(z - 11, z + 11, 3):
					dry = dry and sim.paths.can_stand(cx, cz)
			if dry:
				best = Vector2i(x, z)
				best_d = d
	return best


func _crossing(sim: Simulation, near: Vector2i) -> Array[Vector2i]:
	var best: Array[Vector2i] = [near, near]
	var best_d := INF
	for z: int in range(10, sim.region.size - 10, 3):
		for x: int in range(10, sim.region.size - 30, 2):
			var d := Vector2(x, z).distance_to(near)
			for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				if d < best_d and x + step.x * 22 < sim.region.size - 3 and z + step.y * 22 < sim.region.size - 3:
					var p := sim.roads.plan(Vector2i(x, z), Vector2i(x, z) + step * 20, RoadSystem.Kind.DIRT)
					if p.problem == RoadSystem.Problem.NONE and p.bridge_length >= 6 and p.blocked.is_empty():
						best = [Vector2i(x, z), Vector2i(x, z) + step * 20]
						best_d = d
	return best


## The life of a harbour: things on the decks, gulls, people at the water, lanterns at night.
func _port(game: Node, out: String, boat_only := false, cats_only := false) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.stockpile.add(&"bread", 2000)
	sim.population.land_settlers(8, 14, sim.routine.camp(), sim.tick, 0)
	var shape := RegionShape.of(sim.region)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	sim.roads.build(at + Vector2i(-10, -1), at + Vector2i(9, 13), RoadSystem.Kind.QUAY_HIGH)
	sim.roads.build(at + Vector2i(-15, 3), at + Vector2i(-11, 11), RoadSystem.Kind.QUAY_LOW)
	sim.roads.build(at + Vector2i(13, -3), at + Vector2i(13, 10), RoadSystem.Kind.PIER_LOW)
	sim.roads.build(at + Vector2i(-15, 12), at + Vector2i(-11, 19), RoadSystem.Kind.QUAY_LOW)
	var foot := at
	while sim.roads.has_deck(sim.region.index(foot.x, foot.y - 1)):
		foot.y -= 1
	sim.roads.build(foot + Vector2i(0, -1), foot + Vector2i(0, -14), RoadSystem.Kind.DIRT)
	var centre := Vector2(at) + Vector2(0, 7)
	var shoot := func(name: String, target: Vector2, yaw: float, distance: float) -> void:
		game.rig.target = Vector3(target.x, 3.0, target.y)
		game.rig.yaw = deg_to_rad(yaw)
		game.rig.distance = distance
		game.rig.snap()
		await _frames(20)
		_save(out, name)
	while sim.calendar.minute_of_day(sim.tick) != 11 * 60:
		sim.step()
	var l := sim.harbour.layout
	print("lanterns %d, props %s, small %d, boats %d, views %d, berth %s" % [l.lanterns.size(), l.props, l.small.size(), l.boats.size(), l.views.size(), sim.harbour.berth() != null])
	await _frames(60)
	if not l.boats.is_empty() and not cats_only:
		var b := l.boats[0]
		await shoot.call("port_boat", Vector2(b.x + b.z * 1.5, b.y + b.w * 1.5 + 2), 12.0, 10.0)
		if boat_only:
			return
	if cats_only:
		var cats: Dictionary[int, Vector3] = {}
		for cat: Array in PortCats.new(sim).now(float(sim.tick), 0.0):
			cats[cat[0]] = (cat[2] as Transform3D).origin
		print("cats: ", cats)
		for id: int in cats.keys():
			var c: Vector3 = cats[id]
			await shoot.call("port_cat_%d" % (-id % 1000), Vector2(c.x, c.z), 150.0, 9.0)
		var one: int = cats.keys()[0]
		var where: Vector3 = cats[one]
		await shoot.call("port_cat_wide", Vector2(where.x, where.z), 25.0, 16.0)
		game.build_tool._tap(game.rig.camera.unproject_position(game.citizens_view.cats[one] - Vector3(0, 0.2, 0)))
		await _frames(20)
		_save(out, "port_cat_tapped")
		print("heard: ", game.sounds.heard.has(&"purr"))
		return
	await shoot.call("port_day", centre, 28.0, 45.0)
	await shoot.call("port_props", centre + Vector2(-3, -2), -30.0, 20.0)
	await shoot.call("port_boats", Vector2(at) + Vector2(13, 6), 50.0, 18.0)
	var sitting: Citizen = null
	for i: int in 3000:
		sim.step()
		for c: Citizen in sim.population.citizens.values():
			if c.act == Citizen.Act.WATCH and c.walk == null and c.id % 2 == 0 and game.citizens_view._at_low_edge(c):
				sitting = c
		if sitting:
			break
	if sitting:
		var sea := l.views[sitting.cell]
		await shoot.call("port_fishing", Walk.centre(sitting.cell, sim.region.size), rad_to_deg(atan2(sea.x, sea.y)) + 40.0, 12.0)
	var gull: PortLifeView.Gull = game.port_life.gulls[0]
	await shoot.call("port_gull", Vector2(gull.at.x, gull.at.z), 20.0, 14.0)
	if sim.harbour.berth() == null:
		return
	while not sim.harbour.moored() or sim.tick < sim.harbour.ship.moor_tick + 30:
		sim.step()
	var watching := 0
	for c: Citizen in sim.population.citizens.values():
		watching += 1 if c.act == Citizen.Act.WATCH else 0
	print("watching: %d of %d" % [watching, sim.population.count()])
	await shoot.call("port_crowd", Vector2(sim.harbour.ship.berth.foot) - Vector2(sim.harbour.ship.berth.out) * 3, 150.0, 26.0)
	while sim.calendar.minute_of_day(sim.tick) != 21 * 60:
		sim.step()
	await _frames(60)
	await shoot.call("port_night", centre, 150.0, 40.0)
	await shoot.call("port_night_sea", centre + Vector2(0, 4), 25.0, 36.0)


## Letters from the Old Continent: the board, porters bringing goods to the quay, sailors loading them, the reward.
## The pictures of the Book of Privileges, without the interface: saved here, cut and put into assets/ui/book by
## `python3 tools/cut_interface.py book <folder>`.
func _book_pictures(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.balance.harbour_depth = 20.0
	sim.privileges.grant(&"big_fields")
	var at := _bay(sim)
	sim.roads.build(at + Vector2i(-6, -1), at + Vector2i(5, 58), RoadSystem.Kind.QUAY_HIGH)
	while sim.harbour.ship == null or sim.harbour.ship.phase != Ship.Phase.MOORED:
		sim.step()
	while sim.calendar.minute_of_day(sim.tick) != 11 * 60:
		sim.step()
	game._ui.visible = false
	var b := sim.harbour.berth()
	var back := rad_to_deg(atan2(-b.out.x, -b.out.y))
	game.rig.target = Vector3(b.foot.x, 1.0, b.foot.y)
	game.rig.yaw = deg_to_rad(back + 130.0)
	game.rig.distance = 48.0
	game.rig.snap()
	await _frames(25)
	_save(out, "deep_harbour")
	# the largest flat piece of land for a field of 40 x 20
	var best := Vector2i.ZERO
	var most := 0
	for z: int in range(4, sim.region.size - 26, 6):
		for x: int in range(4, sim.region.size - 46, 6):
			var p := sim.buildings.plan_field(&"field", FieldPlan.rect_cells(Rect2i(x, z, 40, 20), sim.region.size))
			if p.cells.size() > most:
				most = p.cells.size()
				best = Vector2i(x, z)
	var id := sim.buildings.place_field(&"field", FieldPlan.rect_cells(Rect2i(best, Vector2i(40, 20)), sim.region.size))
	print("field: ", most, " id ", id)
	var field: Building = sim.buildings.buildings[id]
	sim.scheduler.cancel(field.finish_event)
	sim.buildings._on_finished({"data": {"id": id}})
	Farming.put(field, sim.building_defs[&"field"], 0.62, sim.tick)
	game.rig.target = Vector3(best.x + 20, sim.region.height_m(best.x + 20, best.y + 10), best.y + 10)
	game.rig.yaw = deg_to_rad(35.0)
	game.rig.distance = 38.0
	game.rig.snap()
	await _frames(25)
	_save(out, "big_fields")


func _bay(sim: Simulation) -> Vector2i:
	var shape := RegionShape.of(sim.region)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	return at


func _book(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	for good: StringName in [&"wood", &"planks", &"bread", &"stone", &"fish"]:
		sim.stockpile.add(good, 200)
	sim.population.add_settlers(8, 0)
	var free := sim.setup.free_building
	sim.setup.free_building = true
	var at := _bay(sim)
	sim.roads.build(at + Vector2i(-10, -1), at + Vector2i(9, 13), RoadSystem.Kind.QUAY_HIGH)
	sim.setup.free_building = free
	await _frames(40)
	_save(out, "book_0_button")
	game.book_panel.toggle()
	await _frames(5)
	_save(out, "book_1_port")
	sim.stockpile.add(Letters.GOLD, 20)
	sim.privileges.choose(&"deep_harbour")
	while sim.harbour.ship == null or sim.harbour.ship.phase != Ship.Phase.MOORED:
		sim.step()
	for i: int in 260:
		sim.step()
	await _frames(5)
	_save(out, "book_2_sending")
	game.book_panel.turn(&"fields")
	await _frames(5)
	_save(out, "book_3_fields")
	game.book_panel.turn(&"town")
	await _frames(5)
	_save(out, "book_4_town")
	sim.privileges.grant(&"deep_harbour")
	await _frames(5)
	game.book_panel.turn(&"port", &"deep_harbour")
	await _frames(5)
	_save(out, "book_5_granted")
	game.book_panel.turn(&"port", &"ship_plan")
	await _frames(5)
	_save(out, "book_6_ship")
	game.book_panel.hide()
	await _frames(5)
	_save(out, "book_7_message")


func _letters(game: Node, out: String, only_pile: bool) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(10, 0)
	for good: StringName in [&"wood", &"planks", &"bread", &"cheese", &"wool", &"stone", &"eggs", &"fish"]:
		sim.stockpile.add(good, 200)
	var shape := RegionShape.of(sim.region)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	sim.roads.build(at + Vector2i(-10, -1), at + Vector2i(9, 13), RoadSystem.Kind.QUAY_HIGH)
	while sim.letters.list.is_empty() and not only_pile:
		sim.step()
	var b := sim.harbour.berth()
	var pile := Walk.centre(sim.letters.pile_cell(), sim.region.size)
	var back := rad_to_deg(atan2(-b.out.x, -b.out.y))
	var shoot := func(name: String, target: Vector2, yaw: float, distance: float) -> void:
		game.rig.target = Vector3(target.x, 2.0, target.y)
		game.rig.yaw = deg_to_rad(yaw)
		game.rig.distance = distance
		game.rig.snap()
		await _frames(20)
		_save(out, name)
	if only_pile:
		sim.harbour.next_tick = sim.tick + 5000
		sim.letters.list.clear()
		for id: StringName in [&"king_feast", &"king_throne", &"cook_fish"]:
			sim.letters._write(sim.letter_defs[id])
		for l: Letter in sim.letters.list:
			sim.letters.accept(l.id)
		var lying := func() -> int:
			var n := 0
			for good: StringName in sim.letters.quay:
				n += sim.letters.quay[good]
			return n
		while lying.call() < 60 and sim.harbour.ship == null:
			sim.step()
		await shoot.call("letters_8_waiting", Vector2(b.foot) - Vector2(b.out) * 3, back + 20.0, 16.0)
		while lying.call() < 80 and sim.harbour.ship == null:
			sim.step()
		await shoot.call("letters_9_porters", Vector2(b.foot) - Vector2(b.out) * 3, back - 30.0, 14.0)
		return
	await shoot.call("letters_1_news", Vector2(b.foot), back + 30.0, 30.0)
	game.letters_panel.toggle()
	await shoot.call("letters_2_sealed", Vector2(b.foot), back + 30.0, 30.0)
	for l: Letter in sim.letters.list:
		sim.letters.open(l.id)
	await shoot.call("letters_3_open", Vector2(b.foot), back + 30.0, 30.0)
	sim.letters.list.clear()
	for id: StringName in [&"king_feast", &"aunt_wool", &"king_families"]:
		sim.letters._write(sim.letter_defs[id])
	for l: Letter in sim.letters.list:
		l.state = Letter.State.OPEN
	await shoot.call("letters_4_three", Vector2(b.foot), back + 30.0, 30.0)
	for l: Letter in sim.letters.list:
		sim.letters.accept(l.id)
	while sim.letters.quay.is_empty() and sim.letters.loading.is_empty():
		sim.step()
	for i: int in 40:
		sim.step()
	await shoot.call("letters_5_progress", Vector2(b.foot), back + 30.0, 30.0)
	game.letters_panel.hide()
	await shoot.call("letters_6_loading", Vector2(b.foot), back + 30.0, 22.0)
	await shoot.call("letters_7_close", (pile + Vector2(b.foot)) * 0.5, back - 35.0, 15.0)


## The visit of a ship: at sea, coming in, moored, settlers and goods going ashore, at night, leaving.
func _ship(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	var shape := RegionShape.of(sim.region)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	sim.roads.build(at + Vector2i(-10, -1), at + Vector2i(9, 13), RoadSystem.Kind.QUAY_HIGH)
	var foot := at
	while sim.roads.has_deck(sim.region.index(foot.x, foot.y - 1)):
		foot.y -= 1
	sim.roads.build(foot + Vector2i(0, -1), foot + Vector2i(0, -14), RoadSystem.Kind.DIRT)
	var h := sim.harbour
	while h.ship == null:
		sim.step()
	var b := h.ship.berth
	var c := b.place
	var shoot := func(name: String, target: Vector2, yaw: float, distance: float) -> void:
		game.rig.target = Vector3(target.x, 2.0, target.y)
		game.rig.yaw = deg_to_rad(yaw)
		game.rig.distance = distance
		game.rig.snap()
		await _frames(12)
		_save(out, name)
	var p := h.ship.pose(sim.tick)
	while p.y > sim.region.size + 20:
		sim.step()
		p = h.ship.pose(sim.tick)
	await shoot.call("ship_sea", Vector2(p.x, p.y), 60.0, 48.0)
	await shoot.call("ship_coming", Vector2(p.x, p.y - 30.0), 15.0, 95.0)
	while sim.tick < h.ship.sails_tick + 7:
		sim.step()
	p = h.ship.pose(sim.tick)
	await shoot.call("ship_furling", Vector2(p.x, p.y), 40.0, 45.0)
	while sim.tick < h.ship.sails_tick + 11:
		sim.step()
	p = h.ship.pose(sim.tick)
	await shoot.call("ship_furling_2", Vector2(p.x, p.y), 40.0, 45.0)
	while not h.moored() or sim.tick < h.ship.moor_tick + HarbourSystem.PLANK_TICKS + 18:
		sim.step()
	await shoot.call("ship_moored", c + Vector2(0, -3), 28.0, 48.0)
	await shoot.call("ship_landing", Vector2(b.foot) + Vector2(0, 1), -150.0, 20.0)
	await shoot.call("ship_deck", c, 60.0, 24.0)
	for i: int in 40:
		sim.step()
	game.port_panel.show()
	await shoot.call("ship_trade", c + Vector2(4, -6), -30.0, 40.0)
	game.port_panel.hide()
	while sim.calendar.minute_of_day(sim.tick) != 21 * 60 + 30:
		sim.step()
	await shoot.call("ship_night", c + Vector2(0, -2), 150.0 if b.yaw == 90 else -150.0, 38.0)
	while h.ship.phase != Ship.Phase.LEAVING or sim.tick < h.ship.sails_tick + 30:
		sim.step()
	p = h.ship.pose(sim.tick)
	await shoot.call("ship_leaving", Vector2(p.x, p.y), -30.0, 50.0)


## A small castle at the shore that goes out into the water, a fort in the bay, a palisade: walls of both heights, platforms,
## stairs, arches over roads. castle: from above; castle_walk: on top of it; castle_plan: while it is drawn.
func _castle(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	var shape := RegionShape.of(sim.region)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	var w := sim.walls
	var W := WallSystem.Kind
	# the castle: a ring with two corners cut off, its south side in the sea
	var ring: Array[Vector2i] = [Vector2i(-16, -24), Vector2i(8, -24), Vector2i(16, -16), Vector2i(16, 2), Vector2i(8, 10), Vector2i(-16, 10)]
	for i: int in ring.size():
		print("wall ", w.build(at + ring[i], at + ring[(i + 1) % ring.size()], W.HIGH))
	print("platform ", w.build(at + Vector2i(-15, 2), at + Vector2i(-7, 9), W.HIGH, true))
	print("low ", w.build(at + Vector2i(-46, -14), at + Vector2i(-18, -14), W.LOW))
	print("stairs ", w.build(at + Vector2i(-8, -21), at + Vector2i(0, -21), W.STAIRS), w.build(at + Vector2i(13, -6), at + Vector2i(13, 0), W.STAIRS),
		w.build(at + Vector2i(-34, -11), at + Vector2i(-28, -11), W.STAIRS))
	print("road ", sim.roads.build(at + Vector2i(2, -44), at + Vector2i(2, -6), RoadSystem.Kind.DIRT), sim.roads.build(at + Vector2i(-40, -30), at + Vector2i(-40, -4), RoadSystem.Kind.PLANKS))
	# a fort in the water
	var f := at + Vector2i(32, 24)
	for i: int in 8:
		var corners: Array[Vector2i] = [Vector2i(-4, -9), Vector2i(4, -9), Vector2i(9, -4), Vector2i(9, 4), Vector2i(4, 9), Vector2i(-4, 9), Vector2i(-9, 4), Vector2i(-9, -4)]
		w.build(f + corners[i], f + corners[(i + 1) % 8], W.LOW)
	w.build(f + Vector2i(-7, -7), f + Vector2i(7, 7), W.LOW, true)
	var p := at + Vector2i(26, -44)
	for side: Array in [[0, 0, 18, 0], [18, 0, 24, 6], [24, 6, 24, 16], [24, 16, 0, 16], [0, 16, 0, 0]]:
		w.build(p + Vector2i(side[0], side[1]), p + Vector2i(side[2], side[3]), W.PALISADE)
	sim.roads.build(p + Vector2i(8, 8), p + Vector2i(8, 26), RoadSystem.Kind.DIRT)
	while sim.tick < 660:
		sim.step()
	var c := Vector2(at)
	if part.begins_with("castle_walk"):
		await _castle_walk(game, out, at, f, Vector2(p), part.ends_with("2"))
		return
	if part == "castle_plan":
		game.build_bar.open(10)
		_look(game, sim.region.index(at.x - 30, at.y - 14), -20.0, 46.0)
		await _frames(14)
		_save(out, "castle_chest")
		game.build_bar.close()
		for one: Array in [["line", W.HIGH, Vector2i(-46, -34), Vector2i(-22, -34), false], ["block", W.LOW, Vector2i(-40, -12), Vector2i(-28, -6), true], ["stairs", W.STAIRS, Vector2i(-26, -16), Vector2i(-26, -16), false],
				["remove", W.REMOVE, Vector2i(-46, -14), Vector2i(-38, -14), false]]:
			game.road_tool.start(one[1])
			game.road_tool.block = one[4]
			game.road_tool.draw_line(at + one[2], at + one[3])
			await _frames(10)
			_save(out, "castle_plan_" + one[0])
		return
	if part == "castle_splash":
		for one: Array in [["a", c + Vector2(4, 12), 40.0, 22.0], ["b", Vector2(f) + Vector2(4, 9), 15.0, 20.0], ["c", Vector2(f), 60.0, 40.0]]:
			_look(game, sim.region.index(floori(one[1].x), floori(one[1].y)), one[2], one[3])
			await _frames(40)
			_save(out, "castle_splash_" + one[0])
		return
	if part == "castle_night":
		for when: Array in [["night", 1], ["winter", 20]]:
			sim.tick = 1440 * when[1] + (22 * 60 if when[1] == 1 else 13 * 60)
			_look(game, sim.region.index(at.x + 4, at.y - 2), 30.0, 62.0)
			await _frames(60)
			_save(out, "castle_" + when[0])
		return
	var shots: Dictionary[String, Array] = {
		"all": [c + Vector2(4, -6), 35.0, 75.0],
		"sea": [c + Vector2(4, 8), 20.0, 42.0],
		"splash": [c + Vector2(4, 12), 40.0, 15.0],
		"yard": [c + Vector2(0, -8), 200.0, 36.0],
		"gate": [c + Vector2(2, -25), 155.0, 26.0],
		"corner": [c + Vector2(13, -20), 130.0, 24.0],
		"low": [c + Vector2(-26, -13), -20.0, 24.0],
		"fort": [Vector2(f), 30.0, 42.0],
		"palisade": [Vector2(p) + Vector2(10, 10), 25.0, 34.0]}
	for name: String in shots:
		var s: Array = shots[name]
		_look(game, sim.region.index(floori(s[0].x), floori(s[0].y)), s[1], s[2])
		game.rig.target.y = 7.0
		game.rig.snap()
		await _frames(14)
		_save(out, "castle_" + name)


## Gates of every kind in a castle by the sea. gates1, gates2: from outside and inside; gates_night: shut, and opening for somebody;
## gates_walk: the governor below, in the room and at the windlass; gates_plan: while one is drawn.
func _gates(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	var region := RegionShape.of(sim.region)
	var at := Vector2i(roundi(region.bay_x), roundi(region.coast_z(region.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	var w := sim.walls
	var W := WallSystem.Kind
	var F := CastleTower.Form
	var T := CastleTower.Top
	sim.roads.build(at + Vector2i(-2, -56), at + Vector2i(-2, -10), RoadSystem.Kind.DIRT)
	var ring: Array[Vector2i] = [Vector2i(-40, -34), Vector2i(24, -34), Vector2i(40, -18), Vector2i(40, 12), Vector2i(-40, 12)]
	for i: int in ring.size():
		w.build(at + ring[i], at + ring[(i + 1) % ring.size()], W.HIGH if i != 4 else W.LOW)
	for t: Array in [[-40, -34, 0, 2, 1], [24, -34, 2, 1, 0], [40, -18, 0, 2, 0], [40, 12, 0, 3, 1], [-40, 12, 4, 1, 0]]:
		w.towers.build(at + Vector2i(t[0], t[1]), t[2], t[3], t[4])
	var list: Array[Array] = [[-1, -34, F.TWIN, 1, T.BATTLEMENTS, true], [32, -26, F.GATE, 2, T.CONE, false], [40, -3, F.GATE, 1, T.BATTLEMENTS, false], [6, 12, F.WATER, 1, T.CONE, false], [-24, -34, F.POSTERN, 1, 0, false], [0, -66, F.GATE, 1, T.GALLERY, true]]
	for g: Array in list:
		if not w.towers.build_gate(at + Vector2i(g[0], g[1]), g[2], g[3], g[4], g[5]):
			print("triangles no gate ", g, " ", RoadSystem.PROBLEM_TEXT.get(w.towers.plan_gate(at + Vector2i(g[0], g[1]), g[2], g[3], g[4], g[5]).problem, ""))
	while sim.tick < 660:
		sim.step()
	var c := Vector2(at)
	if part == "gates_plan":
		game.build_bar.open(10)
		_look(game, sim.region.index(at.x, at.y - 12), 20.0, 110.0)
		await _frames(30)
		_save(out, "gates_chest")
		game.build_bar.close()
		for one: Array in [["twin", F.TWIN, Vector2i(12, -34)], ["postern", F.POSTERN, Vector2i(-12, -33)], ["bad", F.WATER, Vector2i(0, -20)]]:
			_look(game, sim.region.index(at.x + one[2].x, at.y + one[2].y), 200.0, 46.0)
			game.road_tool.start(W.GATE)
			game.road_tool.choose_gate(one[1], 2, 0, one[1] == F.TWIN)
			game.road_tool.draw_line(at + one[2], at + one[2])
			await _frames(10)
			_save(out, "gates_plan_" + one[0])
		return
	if part == "gates_walk":
		await _gates_walk(game, out)
		return
	game._ui.visible = false
	var shots: Array[Array] = [["twin", -1, -38, 150.0, 30.0], ["twin_in", -1, -30, 20.0, 26.0], ["roof", 34, -28, 120.0, 30.0], ["single", 44, -3, 70.0, 26.0], ["water", 6, 14, 20.0, 46.0], ["postern", -24, -36, 160.0, 15.0], ["gallery", 0, -68, 200.0, 26.0], ["all", -4, -16, 160.0, 120.0]]
	if part == "gates_night":
		sim.tick = 1440 + 23 * 60
		shots = [["twin", -1, -38, 150.0, 30.0], ["single", 44, -3, 70.0, 22.0], ["water", 6, 14, 20.0, 46.0], ["postern", -24, -36, 160.0, 12.0]]
	if part == "gates_half":
		shots = [["twin", -1, -38, 150.0, 26.0], ["single", 44, -3, 70.0, 22.0], ["roof", 34, -28, 120.0, 46.0], ["postern", -24, -36, 190.0, 13.0]]
	for i: int in shots.size():
		var s := shots[i]
		if part.length() == 6 and i % 2 != int(part.ends_with("2")):
			continue
		var p := c + Vector2(s[1], s[2])
		_look_near(game, Vector3(p.x, maxf(sim.region.height_m(floori(p.x), floori(p.y)), sim.region.water_level_m()) + 3.5, p.y), s[3], s[4])
		await _frames(10)
		if part in ["gates_night", "gates_half"]:
			for g: GatesView.Gate in game.roads_view.walls.towers.gates._gates.values():
				g.open = 0.0
				if part == "gates_half":
					g.open = 0.5
				game.roads_view.walls.towers.gates._show(g)
		await _frames(3)
		_save(out, "%s_%s" % [part.trim_suffix("1").trim_suffix("2"), s[0]])


## engines = each close up from two sides; engines_work = crews up there at several moments; engines_sea = from afar with targets.
## The donjon and the courtyard alone: keep = from four sides, keep_inside, keep_small, keep_site.
func _near(sim: Simulation, what: StringName, at: Vector2i) -> Vector2i:
	for r: int in 30:
		for z: int in range(-r, r + 1):
			for x: int in range(-r, r + 1):
				if maxi(absi(x), absi(z)) == r and sim.buildings.check(what, at + Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
					return at + Vector2i(x, z)
	return at


func _keep(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	var size := sim.region.size
	var camp := Vector2i(size / 2, size / 2)
	var flattest := 999
	for z: int in range(70, size - 70, 6):
		for x: int in range(70, size - 70, 6):
			var h := sim.region.height_range(Rect2i(x - 17, z - 8, 44, 38))
			if h.x > sim.region.water_level + 1 and h.y - h.x < flattest and not sim.region.is_water(x, z):
				flattest = h.y - h.x
				camp = Vector2i(x, z)
	sim.region.remove_trees_in(Rect2i(camp - Vector2i(24, 18), Vector2i(60, 48)))
	var stand := {}
	for one: Array in [[&"castle_keep", 0, 0], [&"castle_well", 15, 9], [&"long_table", 15, 3], [&"campfire", 15, -5], [&"training_yard", -12, 4],
			[&"castle_barracks", -15, 16], [&"castle_kitchen", 2, 17], [&"castle_chapel", 17, 16]]:
		var id := sim.buildings.place(one[0], _near(sim, one[0], camp + Vector2i(one[1], one[2])), 0)
		print("triangles ", one[0], " ", id)
		stand[one[0]] = sim.buildings.buildings.get(id)
	while part != "keep_site" and (sim.calendar.minute_of_day(sim.tick) != 640 or sim.buildings.buildings.values().any(func(b: Building) -> bool: return not b.done)) or sim.calendar.minute_of_day(sim.tick) != 640:
		sim.step()
	game._ui.visible = false
	var keep: Building = stand[&"castle_keep"]
	var at := Vector3(keep.middle().x, keep.base_height * 0.25, keep.middle().y)
	if part == "keep":
		for i: int in 4:
			_look_near(game, at + Vector3(0, 5.5, 0), [25.0, 115.0, 205.0, 300.0][i], 27.0)
			await _frames(30)
			_save(out, "keep_%d" % i)
		_look_near(game, at + Vector3(-1, 2, 2.5), 20.0, 9.0)
		await _frames(20)
		_save(out, "keep_door")
	elif part == "keep_inside":
		game.buildings_view.open(keep.id)
		for i: int in 4:
			_look_near(game, at + [Vector3(3.5, 2.5, 0), Vector3(-2.5, 7.4, -2)][i % 2], 25.0 + 160.0 * (i / 2), 11.0)
			await _frames(60 if i == 0 else 20)
			_save(out, "keep_inside_%d" % i)
	elif part in ["keep_barracks", "keep_kitchen", "keep_chapel"]:
		# from four sides, inside from two, and the site
		var b: Building = stand[StringName("castle_" + part.trim_prefix("keep_"))]
		var middle := Vector3(b.middle().x, b.base_height * 0.25, b.middle().y)
		for i: int in 4:
			_look_near(game, middle + Vector3(0, 2.8, 0), [25.0, 115.0, 205.0, 300.0][i], 19.0)
			await _frames(25)
			_save(out, "%s_%d" % [part, i])
		b.started_tick = sim.tick - 10000
		game.buildings_view.open(b.id)
		for i: int in 2:
			_look_near(game, middle + Vector3(0, 1.0, 0), 20.0 + 180.0 * i, 13.0)
			await _frames(60 if i == 0 else 20)
			_save(out, "%s_inside_%d" % [part, i])
	elif part == "keep_small":
		var i := 0
		for id: StringName in [&"castle_well", &"long_table", &"campfire", &"training_yard"]:
			var b: Building = stand[id]
			for k: int in 2:
				_look_near(game, Vector3(b.middle().x, b.base_height * 0.25 + 0.7, b.middle().y), 30.0 + 150.0 * k, [5.0, 7.5, 6.0, 12.0][i])
				await _frames(20)
				_save(out, "keep_small_%d_%d" % [i, k])
			i += 1
	else:
		for i: int in 4:
			keep.started_tick = sim.tick - roundi([0.2, 0.5, 0.7, 0.93][i] * 10000)
			keep.finish_tick = keep.started_tick + 10000
			game.buildings_view._refresh(keep.id) if game.buildings_view.has_method("_refresh") else print("no refresh")
			_look_near(game, at + Vector3(0, 4, 0), 25.0, 26.0)
			await _frames(20)
			_save(out, "keep_site_%d" % i)


## The crew at work: garrison_<what>, every place of that kind, with the ranks one after the other, from two sides and at
## several moments.
## The tool that says where somebody stands guard, and those who do, from two sides, and one relieving the other.
func _guard_places(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	var g := sim.garrison
	var craft := 0
	for s: Garrison.Soldier in g.soldiers.values():
		s.gambeson = true
		s.arms = true
		s.craft = craft % 3
		s.bent = s.craft
		craft += 1
	g._find_sergeant()
	var keep := g.keeps()[0].middle()
	var spots: Array[Vector2] = []
	for cell: int in sim.walls.cells:
		@warning_ignore("integer_division")
		var at := Vector2(cell % sim.region.size + 0.5, cell / sim.region.size + 0.5)
		if sim.walls.cells[cell] == WallSystem.Kind.HIGH and g.places.plan(at).problem == "" and spots.all(func(o: Vector2) -> bool: return o.distance_to(at) > 9.0) and spots.size() < 2 and at.distance_to(keep) < 30.0:
			spots.append(at)
	for t: CastleTower in sim.walls.towers.list.values():
		if g.places.plan(t.middle() + t.front()).problem == "" and spots.size() < 4:
			spots.append(t.middle() + t.front())
	for d: Vector2 in [Vector2(7, 6), Vector2(-7, 7), Vector2(3, 9)]:
		if g.places.plan(keep + d).problem == "" and spots.size() < 5:
			spots.append(keep + d)
	for at: Vector2 in spots:
		g.places.add(at)
	print("places ", spots, " ", g.places.list.size())
	var far := Vector3(keep.x, sim.castle_ways.ground(sim.region.index(floori(spots[-1].x), floori(spots[-1].y))) + 2.0, keep.y)
	game._ui.visible = true
	game.guard_tool.open()
	_look_near(game, far + Vector3(0, 2, 0), 25.0, 30.0)
	await _frames(40)
	_save(out, "p_tool_0")
	game.guard_tool.put(spots[0] + Vector2(5, 0))
	await _frames(10)
	_save(out, "p_tool_1")
	game.guard_tool.chosen = g.places.list.keys()[0]
	game.guard_tool._refresh()
	for i: int in 200:
		sim.step()
	await _frames(40)
	_save(out, "p_tool_2")
	game.guard_tool.cancel()
	game.build_bar.open(11)
	await _frames(30)
	_save(out, "p_chest")
	game.build_bar.close()
	game.building_panel.show_building(g.keeps()[0].id)
	await _frames(30)
	_save(out, "p_panel")
	game.building_panel.show_building(0)
	game._ui.visible = false
	# who is there, and then one after the other at the first place
	g.posts.clear()
	var ids := g.soldiers.keys()
	var n := 0
	for id: int in g.places.list:
		for late: int in 2:
			var s: Garrison.Spot = g.spots()[Garrison.PLACES - id]
			if not g._reached(s) or n >= ids.size():
				continue
			var p := Garrison.Post.new()
			p.key = s.key
			p.does = Garrison.Does.POST
			p.lasts = 30 if late == 0 else 120
			p.came = sim.tick - g.travel(s) - (20 if late == 0 else -2)
			p.ends = p.came + g.travel(s) + g.back(s) + p.lasts
			g.posts[ids[n]] = p
			var c: Citizen = sim.population.citizens[ids[n]]
			c.walk = null
			c.act = Citizen.Act.SOLDIER
			c.cell = s.foot
			c.until_tick = sim.tick + 900
			n += 1
	var shown: Array = [g.places.list.values()[0], g.places.list.values()[-1]]
	for step: int in 9:
		if step == 4:
			for k: int in 34:
				sim.step()
		for one: GuardPlaces.Place in shown:
			var s: Garrison.Spot = g.spots()[Garrison.PLACES - one.id]
			_look_near(game, Vector3(s.at.x, s.height + 1.0, s.at.y), rad_to_deg(atan2(s.out.x, s.out.y)) + [60.0, -70.0, 140.0, 20.0][step % 4], 5.0)
			await _frames(24 if step == 0 else 8)
			_save(out, "p_%d_%d" % [one.id, step])
		for j: int in 2:
			sim.step()
			await _frames(3)


## Archers, gunners and the veteran of the king at all they do, from two sides and at several moments.
func _masters(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var g := sim.garrison
	var D := Garrison.Does
	var ids := g.soldiers.keys()
	for i: int in ids.size():
		var s: Garrison.Soldier = g.soldiers[ids[i]]
		s.gambeson = true
		s.arms = true
		s.bent = 1 + i % 2
		s.craft = s.bent
	g._find_sergeant()
	ids.erase(g._sergeant)
	var archers: Array = ids.filter(func(id: int) -> bool: return g.soldiers[id].craft == 1)
	var gunners: Array = ids.filter(func(id: int) -> bool: return g.soldiers[id].craft == 2)
	var old := sim.population.add_guest(4, sim.routine.door_cell(g.keeps()[0]))
	old.bundle = false
	g.veteran.id = old.id
	g.veteran.settled = true
	var cells := sim.walls.cells.keys()
	for kind: int in [CastleEngine.Kind.CANNON, CastleEngine.Kind.BALLISTA]:
		for cell: int in cells:
			@warning_ignore("integer_division")
			var spot := Vector2(cell % sim.region.size + 0.5, cell / sim.region.size + 0.5)
			if sim.walls.cells[cell] == WallSystem.Kind.HIGH and sim.engines.plan(spot, kind).problem == "" and sim.engines.build(spot, kind):
				break
	for e: CastleEngine in sim.engines.list.values():
		e.phase = CastleEngine.Phase.READY
		sim.engines.version += 1
	g.posts.clear()
	for id: int in g.soldiers:
		sim.population.citizens[id].walk = null
		sim.population.citizens[id].act = Citizen.Act.STROLL
	var all: Array = [[D.GUARD, archers[0]], [D.FLETCH, archers[1]], [D.BOW, archers[2]], [D.GUARD, gunners[0]], [D.TEND, gunners[1]], [D.TEND, gunners[2]], [D.DUMMY, gunners[3]]]
	if part.begins_with("garrison_veteran"):
		all = [[D.ROYAL if part.ends_with("_night") else D.TEACH, old.id], [D.DUMMY, archers[0]], [D.BOW, archers[1]]]
	for one: Array in all:
		for s: Garrison.Spot in g.spots().values():
			if s.does != one[0] or not g._reached(s) or g.posts.values().any(func(p: Garrison.Post) -> bool: return p.key == s.key):
				continue
			var p := Garrison.Post.new()
			p.key = s.key
			p.does = s.does
			p.lasts = 300
			p.came = sim.tick - g.travel(s) - 37
			p.ends = p.came + 2 * g.travel(s) + 300
			g.posts[one[1]] = p
			var c: Citizen = sim.population.citizens[one[1]]
			c.act = Citizen.Act.SOLDIER
			c.cell = s.foot
			c.until_tick = sim.tick + 900
			break
	if part == "garrison_veteran_night":
		game.buildings_view.open(g.keeps()[0].id)
	for one: Array in all.slice(0, 1) if part.begins_with("garrison_veteran") else all:
		if not g.posts.has(one[1]):
			print("nobody at ", one)
			continue
		for k: int in 5:
			var how: Array = game.garrison_view.look(sim.population.citizens[one[1]], float(sim.tick), 1.0)
			var place: Vector4 = how[0]
			_look_near(game, Vector3(place.x, place.y + 1.0, place.z), rad_to_deg(place.w) + [30.0, -50.0, 150.0, 15.0, 210.0][k], 4.2 if k < 3 else 6.0)
			await _frames(24 if k == 0 else 8)
			_save(out, "m_%d_%d_%d" % [one[0], one[1], k])
			for j: int in 5:
				sim.step()


## The drill, or the washing between two towers, moment by moment from two sides.
func _drill_and_washing(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var g := sim.garrison
	sim.weather.forced = 0.0
	for s: Garrison.Soldier in g.soldiers.values():
		s.gambeson = true
		s.arms = true
	g._find_sergeant()
	var until := func(minute: int) -> void:
		while sim.calendar.minute_of_day(sim.tick) != minute:
			sim.step()
	if part == "garrison_drill":
		until.call(4 * 60)
		until.call(GuardDrill.DRILL.x - 8)
		for id: int in g.drill.parts:
			if g.drill.parts[id] == GuardDrill.ODD:
				g.drill.odd = id
		print("drill ", g.relief.ground, " ", g.drill.parts, " odd ", g.drill.odd)
		var mid := g.relief.middle()
		var y := sim.castle_ways.ground(g.relief.cell(Vector2.ZERO))
		game.rig.set_process(false)
		game.rig.target = Vector3(mid.x, y, mid.y)
		var n := 0
		for t: float in [-1.0, 1.0, 3.5, 6.3, 9.0, 11.3, 12.3, 13.7, 15.8, 20.5, 25.0]:
			until.call(GuardDrill.DRILL.x + floori(t / DrillShow.SECOND))
			for side: int in 2:
				var eye := g.relief.place(Vector2(-5.6, 2.6) if side == 0 else Vector2(5.0, 4.4))
				await _frames(4)
				root.get_camera_3d().look_at_from_position(Vector3(eye.x, y + 3.6, eye.y), Vector3(mid.x, y + 0.7, mid.y))
				await _frames(6)
				_save(out, "d%02d_%s" % [n, "ab"[side]])
			n += 1
		return
	g.spots()
	print("ropes ", g.laundry.lines.size())
	# two towers in a wall that runs straight for long enough
	for cell: int in sim.walls.cells.keys():
		if not g.laundry.lines.is_empty():
			break
		@warning_ignore("integer_division")
		var at := Vector2i(cell % sim.region.size, cell / sim.region.size)
		for far: Vector2i in [Vector2i(18, 0), Vector2i(0, 18)]:
			if g.laundry.lines.is_empty() and sim.walls.cells.has(sim.region.index(at.x + far.x, at.y + far.y)) and sim.walls.cells.has(sim.region.index(at.x + far.x / 2, at.y + far.y / 2)):
				if sim.walls.towers.build(at, CastleTower.Shape.ROUND, 1, CastleTower.Top.BATTLEMENTS):
					sim.walls.towers.build(at + far, CastleTower.Shape.SQUARE, 1, CastleTower.Top.BATTLEMENTS)
				g.spots()
	print("ropes ", g.laundry.lines.size())
	if g.laundry.lines.is_empty():
		return
	var l := g.laundry.lines[0]
	var flat := Vector3(l.flat().x, 0, l.flat().y)
	var side_ := Vector3(flat.z, 0, -flat.x)
	var show := func(eye: Vector3, to: Vector3, name: String) -> void:
		game.rig.set_process(false)
		game.rig.target = to
		await _frames(5)
		root.get_camera_3d().look_at_from_position(eye, to)
		await _frames(7)
		_save(out, name)
	until.call(4 * 60)
	var until_share := func(share: float) -> void:
		for i: int in 900:
			if l.share >= share:
				return
			sim.step()
	var carried := false
	for i: int in 900:
		sim.step()
		for id: int in g.posts:
			var p := g.posts[id]
			if p.does == Garrison.Does.HANG and p.came >= 0 and sim.tick - p.came == g.travel(g.spots()[p.key]) - 7:
				var who: Vector4 = game.garrison_view.look(sim.population.citizens[id], float(sim.tick))[0]
				var at := Vector3(who.x, who.y + 0.9, who.z)
				await show.call(at + side_ * 2.6 + Vector3(0, 1.0, 0) + flat, at, "w0_way")
				carried = true
		if carried:
			break
	until_share.call(0.3)
	var stand := Vector3(l.stand.x, l.floor_ + 1.2, l.stand.y)
	for k: int in 6:
		await show.call(stand + side_ * (3.0 if k % 2 else -2.8) + Vector3(0, 1.1, 0) - flat * 0.6, stand + flat * 0.6, "w1_%d" % k)
		sim.step()
		sim.step()
	until_share.call(0.55)
	var mid := l.from.lerp(l.to, 0.5)
	await show.call(mid + side_ * 12.0 + Vector3(0, 3.0, 0), mid - Vector3(0, 1.0, 0), "w2_half")
	until_share.call(1.0)
	for i: int in 120:
		sim.step()
	for k: int in 2:
		var way := side_ * (1.0 if k else -1.0)
		await show.call(mid + way * 15.0 + Vector3(0, 4.0, 0) - flat * 5.0, mid - Vector3(0, 2.0, 0), "w3_all_%d" % k)
		await show.call(mid + way * 5.0 + Vector3(0, 0.6, 0), mid - Vector3(0, 0.5, 0), "w4_near_%d" % k)
	await show.call(l.from - flat * 3.0 + side_ * 1.6 + Vector3(0, 0.8, 0), l.from + flat * 3.0 - Vector3(0, 0.6, 0), "w5_near")
	await show.call(l.to + flat * 3.0 + side_ * 1.6 + Vector3(0, 0.8, 0), l.to - flat * 3.0 - Vector3(0, 0.6, 0), "w5_far")
	await show.call(mid + side_ * 42.0 + Vector3(0, 22.0, 0), mid - Vector3(0, 4.0, 0), "w6_castle")


## The changing of the guard moment by moment from two sides, or somebody with the pole and the castle after them.
func _by_torchlight(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var g := sim.garrison
	for s: Garrison.Soldier in g.soldiers.values():
		s.gambeson = true
		s.arms = true
	g._find_sergeant()
	# a gate in the first straight piece of wall that takes one
	var stones := sim.walls.cells.keys()
	stones.reverse()
	for cell: int in stones:
		if g.torches.list.any(func(t: CastleTorches.Torch) -> bool: return t.gate != 0):
			break
		if cell % 5 == 0 and sim.walls.cells[cell] == WallSystem.Kind.HIGH:
			@warning_ignore("integer_division")
			sim.walls.towers.build_gate(Vector2i(cell % sim.region.size, cell / sim.region.size), 0, 1, CastleTower.Top.BATTLEMENTS)
			g.spots()
	var until := func(minute: int) -> void:
		while sim.calendar.minute_of_day(sim.tick) != minute:
			sim.step()
	until.call(9 * 60)
	until.call(GuardRelief.PARADE.x - 8)
	if part == "garrison_relief":
		print("relief ", g.relief.ground, " ", g.relief.parts)
		var last := 0
		for t: float in [-1.5, 4.2, 6.5, 8.6, 9.8, 11.8, 16.0, 19.5]:
			until.call(GuardRelief.PARADE.x + floori(t / ReliefShow.SECOND))
			for side: int in 2:
				var mid := g.relief.place(Vector2(0, 0))
				var y := sim.castle_ways.ground(g.relief.cell(Vector2.ZERO))
				var eye := g.relief.place(Vector2(5.2, 3.6) if side == 0 else Vector2(-5.6, -3.4))
				game.rig.set_process(false)
				game.rig.target = Vector3(mid.x, y, mid.y)
				await _frames(4)
				root.get_camera_3d().look_at_from_position(Vector3(eye.x, y + 3.0, eye.y), Vector3(mid.x, y + 0.7, mid.y))
				await _frames(6)
				_save(out, "r%d_%s" % [last, "ab"[side]])
			last += 1
		return
	until.call(19 * 60)
	var n := 0
	while n < 3 and sim.calendar.minute_of_day(sim.tick) < CastleTorches.SELF:
		sim.step()
		for p: Garrison.Post in g.posts.values():
			var s: Garrison.Spot = g.spots().get(p.key)
			if n > 2 or p.does != Garrison.Does.TORCH or p.came < 0 or s == null:
				continue
			var gone := g.on_round(s, sim.tick - p.came)
			var wall: bool = g.torches.list[int(s.marks[0].y)].gate == 0
			if gone.y < 0.0 or gone.z < 0.5 or gone.z > 0.7 or not wall:
				continue
			var t := g.torches.list[int(s.marks[int(gone.y)].y)]
			var at: Vector3 = s.way.at(gone.x)[0]
			game.rig.set_process(false)
			game.rig.target = at
			for side: int in 2:
				var dir := Vector3(t.out.x, 0, t.out.y)
				var eye := at + dir * (1.2 if side == 0 else 0.3) + Vector3(dir.z, 0, -dir.x) * (3.0 if side == 0 else -3.2) + Vector3(0, 2.0, 0)
				await _frames(4)
				root.get_camera_3d().look_at_from_position(eye, at.lerp(t.at, 0.5) + Vector3(0, 0.5, 0))
				await _frames(8)
				_save(out, "t%d_%s" % [n, "ab"[side]])
			n += 1
			for i: int in 30:
				sim.step()
			break
	for s: Garrison.Spot in g.spots().values():
		if s.does == Garrison.Does.TORCH:
			print("round ", s.key, " torches ", s.marks.size(), " first ", roundi(s.marks[0].x), " ticks ", g.travel(s), " dry ", sim.routine.dry_way(sim.routine.door_cell(g.keeps()[0]), s.foot))
	print("lit ", g.torches.lit.size(), " of ", g.torches.list.size(), " at ", sim.calendar.minute_of_day(sim.tick))
	until.call(21 * 60 + 40)
	game.rig.set_process(true)
	await _frames(60)
	var gate := Vector3.ZERO
	for t: CastleTorches.Torch in g.torches.list:
		if t.gate and t.outside:
			gate = t.at
	for t: CastleTower in sim.walls.towers.list.values():
		if t.is_gate():
			for side: float in [1.0, -1.0]:
				var eye := t.place(Vector2(3.5, side * 9.0))
				game.rig.set_process(false)
				game.rig.target = gate
				await _frames(4)
				root.get_camera_3d().look_at_from_position(Vector3(eye.x, gate.y + 2.2, eye.y), Vector3(t.middle().x, gate.y + 0.4, t.middle().y))
				await _frames(10)
				_save(out, "n_gate" if side > 0.0 else "n_gate_in")
			game.rig.set_process(true)
	_look_near(game, g.relief.middle().x * Vector3.RIGHT + g.relief.middle().y * Vector3.BACK + Vector3(0, gate.y, 0), 30.0, 52.0)
	await _frames(40)
	_save(out, "n_all")
	_look_near(game, g.relief.middle().x * Vector3.RIGHT + g.relief.middle().y * Vector3.BACK + Vector3(0, gate.y, 0), 200.0, 80.0)
	await _frames(40)
	_save(out, "n_far")
	game.rig.set_process(false)
	for t: CastleTorches.Torch in g.torches.list:
		if t.gate == 0 and sim.walls.towers.list.values().all(func(o: CastleTower) -> bool: return o.middle().distance_to(Vector2(t.at.x, t.at.z)) > 10.0):
			game.rig.target = t.at
			await _frames(4)
			root.get_camera_3d().look_at_from_position(t.at + Vector3(t.out.x, 0.5, t.out.y) * 3.4 + Vector3(t.out.y, 0.4, -t.out.x) * 2.4, t.at + Vector3(0, -0.5, 0))
			await _frames(10)
			_save(out, "n_wall")
			root.get_camera_3d().look_at_from_position(t.at - Vector3(t.out.x, 0, t.out.y) * 11.0 + Vector3(t.out.y, 0.1, -t.out.x) * 8.0, t.at + Vector3(0, -1.0, 0))
			await _frames(10)
			_save(out, "n_outside")
			break


func _garrison(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	var size := sim.region.size
	var camp := Vector2i(size / 2, size / 2)
	var flattest := 999
	for z: int in range(70, size - 70, 6):
		for x: int in range(70, size - 70, 6):
			var h := sim.region.height_range(Rect2i(x - 22, z - 14, 54, 44))
			if h.x > sim.region.water_level + 1 and h.y - h.x < flattest and not sim.region.is_water(x, z):
				flattest = h.y - h.x
				camp = Vector2i(x, z)
	sim.region.remove_trees_in(Rect2i(camp - Vector2i(26, 18), Vector2i(64, 54)))
	sim.population.add_settlers(20, 2)
	sim.walls.build(camp + Vector2i(-20, -8), camp + Vector2i(30, -8), WallSystem.Kind.HIGH)
	sim.walls.build(camp + Vector2i(30, -8), camp + Vector2i(30, 4 if (part.contains("houses") or part.contains("cook")) else 24), WallSystem.Kind.HIGH)
	sim.walls.build(camp + Vector2i(-20, -8), camp + Vector2i(-20, 24), WallSystem.Kind.LOW)
	sim.walls.towers.build(camp + Vector2i(30, -8), CastleTower.Shape.ROUND, 1, CastleTower.Top.BATTLEMENTS)
	if not (part.contains("houses") or part.contains("cook")):
		sim.walls.build(camp + Vector2i(-20, 24), camp + Vector2i(30, 24), WallSystem.Kind.HIGH)
		sim.walls.towers.build_gate(camp + Vector2i(5, 24), 0, 1, CastleTower.Top.BATTLEMENTS)
	for one: Array in [[&"castle_keep", 0, 0]] if part == "garrison_drill" else [[&"castle_keep", 0, 0], [&"castle_well", 15, 9], [&"long_table", 15, 3], [&"campfire", 15, -4], [&"castle_armoury" if part.contains("armoury") else &"training_yard", -14, 2],
			[&"castle_barracks", -17, 13], [&"castle_kitchen", -3, 13], [&"castle_chapel", 22, 9]]:
		print("triangles ", one[0], " ", sim.buildings.place(one[0], _near(sim, one[0], camp + Vector2i(one[1], one[2])), 0))
	var G := sim.garrison
	var night := part.ends_with("_night") or part.contains("fire")
	G.call_for(14)
	var kitchen: Building = null
	if part.contains("armoury"):
		sim.stockpile.add(GearSystem.ARMS, 3)
	var until := 1440 * 2 + (21 * 60 if night else 640)
	while sim.tick < until:
		sim.step()
		if sim.tick % 60 == 0:
			for b: Building in sim.buildings.buildings.values():
				if b.def_id == Garrison.KITCHEN:
					kitchen = b
					b.input = {&"fish": 8, &"beans": 8, &"cabbages": 8, &"mushrooms": 8}
		if sim.tick == 1440 * 2 - 300:
			var n := 0
			for s: Garrison.Soldier in G.soldiers.values():
				s.gambeson = n % 4 >= 2
				s.arms = n % 4 == 1 or n % 4 == 3
				s.practice = n * 30
				n += 1
			G._find_sergeant()
	print("triangles soldiers ", G.soldiers.size(), " posts ", G.posts.size())
	game._ui.visible = false
	if part == "garrison" or part == "garrison_night":
		_look_near(game, Vector3(camp.x + 5, sim.region.height_range(Rect2i(camp, Vector2i(3, 3))).x * 0.25 + 2.0, camp.y + 6), 25.0, 46.0)
		await _frames(50)
		_save(out, part + "_all")
		_look_near(game, Vector3(camp.x + 8, sim.region.height_range(Rect2i(camp, Vector2i(3, 3))).x * 0.25 + 2.0, camp.y + 8), 200.0, 34.0)
		await _frames(30)
		_save(out, part + "_back")
		return
	if part == "garrison_relief" or part == "garrison_torch":
		await _by_torchlight(game, out, part)
		return
	if part == "garrison_drill" or part == "garrison_laundry":
		await _drill_and_washing(game, out, part)
		return
	if part == "garrison_panel":
		game._ui.visible = true
		for b: Building in sim.buildings.buildings.values():
			if b.def_id == Garrison.KEEP:
				game.building_panel.show_building(b.id)
		await _frames(30)
		_save(out, "g_panel")
		game.building_panel.show_building(0)
		game.build_bar.open(11)
		await _frames(40)
		_save(out, "g_bar")
		return
	if part.begins_with("garrison_crafts") or part.begins_with("garrison_veteran"):
		await _masters(game, out, part)
		return
	if part == "garrison_places" or part == "garrison_places_night":
		await _guard_places(game, out)
		return
	# everybody to their places
	var whats: Array = [part.trim_prefix("garrison_").trim_suffix("_night")]
	if whats == ["houses"]:
		whats = ["boots", "chapel"]
	for what: String in whats:
		var kinds: Array = {"walls": [1, 2, 3, 4], "yard": [6, 7, 8, 9, 10], "table": [13], "cards": [14], "fire": [15], "keep": [5, 11, 16, 18], "well": [12], "map": [17], "bunk": [20], "boots": [21, 22], "dinner": [19], "chapel": [23], "bell": [24], "cook": [], "armoury": Garrison.CARES, "armoury_work": [Garrison.Does.BALLS, Garrison.Does.SHAFT, Garrison.Does.DENTS]}[what]
		G.posts.clear()
		var ids := G.soldiers.keys()
		for id: int in ids:
			var c: Citizen = sim.population.citizens[id]
			c.walk = null
			c.act = Citizen.Act.STROLL
		var at := 0
		for kind: int in kinds:
			var many := 0
			for s: Garrison.Spot in G.spots().values():
				if s.does != kind or at >= ids.size() or not G._reached(s) or many >= (2 if what == "walls" else 8):
					continue
				many += 1
				var p := Garrison.Post.new()
				p.key = s.key
				p.does = s.does
				p.lasts = 200
				p.came = sim.tick - G.travel(s) - (37 if what != "way" else 0)
				p.ends = p.came + 2 * G.travel(s) + 200
				G.posts[ids[at]] = p
				var c: Citizen = sim.population.citizens[ids[at]]
				c.act = Citizen.Act.SOLDIER
				c.cell = s.foot
				c.until_tick = sim.tick + 900
				at += 1
		if what == "map":
			game.buildings_view.open(G.keeps()[0].id)
		if what == "dinner":
			kitchen.output[Garrison.THICK] = 9
		for b: Building in sim.buildings.buildings.values():
			if b.def_id == {"bunk": Garrison.BARRACKS, "boots": Garrison.BARRACKS, "chapel": Garrison.CHAPEL, "bell": Garrison.CHAPEL, "cook": Garrison.KITCHEN}.get(what, &"") and (what == "chapel" or not part.ends_with("_night")):
				if what != "bell":
					game.buildings_view.open(b.id)
				var middle := Vector3(b.middle().x, b.base_height * 0.25 + 1.0, b.middle().y)
				for k: int in 3:
					_look_near(game, middle + Vector3(0, 4.0 if what == "bell" and k == 0 else 0.0, 0), [25.0, 200.0, 290.0][k], 12.0)
					await _frames(40 if k == 0 else 10)
					_save(out, "g_%s_all_%d" % [what, k])
					sim.step()
		if what == "armoury":
			for b: Building in sim.buildings.buildings.values():
				if b.def_id == Garrison.ARMOURY:
					var middle := Vector3(b.middle().x, b.base_height * 0.25 + 1.0, b.middle().y)
					for k: int in 5:
						_look_near(game, middle, [20.0, -35.0, 200.0, 290.0, 60.0][k], [15.0, 15.0, 17.0, 17.0, 11.0][k])
						await _frames(40 if k == 0 else 12)
						_save(out, "g_armoury_all_%d" % k)
						sim.step()
					if part.ends_with("_night"):
						return
					game.buildings_view.open(b.id)
					_look_near(game, middle, 15.0, 14.0)
					await _frames(50)
					_save(out, "g_armoury_open")
					game.buildings_view.open(0)
					await _frames(30)
		if what == "armoury_work":
			for b: Building in sim.buildings.buildings.values():
				if b.def_id == Garrison.ARMOURY:
					game.buildings_view.open(b.id)
					await _frames(40)
					for p: Garrison.Post in G.posts.values():
						var s: Garrison.Spot = G.spots()[p.key]
						var how: Array = game.garrison_view.look(sim.population.citizens[G.posts.find_key(p)], float(sim.tick), 1.0)
						var place: Vector4 = how[0]
						for k: int in 6:
							_look_near(game, Vector3(place.x, place.y + 0.9, place.z), rad_to_deg(place.w) + [40.0, -50.0][k % 2], 4.2)
							await _frames(16 if k == 0 else 6)
							_save(out, "g_work_%d_%d" % [s.does, k])
							for j: int in 5:
								sim.step()
					game.buildings_view.open(0)
					G.posts.clear()
					while not ArmouryWork.broods(b.id, sim.tick, sim.watch.is_night()) or absi(sim.calendar.minute_of_day(sim.tick) - 780) > 180:
						sim.tick += 1
					_look_near(game, BuildingModels.within(b, Transform3D(Basis.IDENTITY, ArmouryModels.BALLS + Vector3(0, 0.6, 0))).origin, 25.0, 4.5)
					await _frames(40)
					_save(out, "g_work_gull")
			return
		if what == "cook":
			print("triangles cook ", kitchen.workers, " ", kitchen.status, " ", kitchen.input, kitchen.output)
			var middle := Vector3(kitchen.middle().x, kitchen.base_height * 0.25 + 1.2, kitchen.middle().y)
			for k: int in 12:
				kitchen.output.clear()
				_look_near(game, middle + Vector3(0.5, 0, -1.5), [20.0, 65.0, -25.0][k % 3], 5.0)
				await _frames(24 if k == 0 else 10)
				_save(out, "g_cook_%d" % k)
				for j: int in 5:
					sim.step()
		if what == "chapel":
			# six ships far away: a candle for each
			for n: int in 6:
				var boat := Boat.new()
				boat.id = 9000 + n
				boat.phase = Boat.Phase.VOYAGE
				sim.fleet.boats[boat.id] = boat
			for b: Building in sim.buildings.buildings.values():
				if b.def_id == Garrison.CHAPEL:
					var far := BuildingModels.within(b, Transform3D(Basis.IDENTITY, CastleHouseModels.CANDLES + Vector3(-0.6, 0.9, 0))).origin
					for k: int in 2:
						_look_near(game, far, [20.0, -35.0][k], 4.0)
						await _frames(20)
						_save(out, "g_chapel_candles_%d" % k)
			for n: int in 6:
				sim.fleet.boats.erase(9000 + n)
		if what == "bell":
			# up at the bell, from as low as the walk, at four moments of the swing
			for b: Building in sim.buildings.buildings.values():
				if b.def_id == Garrison.CHAPEL:
					game.rig.set_process(false)
					var bell := Vector3(b.middle().x, b.base_height * 0.25 + 6.4, b.middle().y + 3.6)
					for k: int in 4:
						root.get_camera_3d().look_at_from_position(bell + [Vector3(2.5, -2.5, 6.5), Vector3(-5.5, -1.0, 4.5)][k % 2], bell)
						await _frames(8)
						_save(out, "g_bell_top_%d" % k)
						sim.step()
					game.rig.set_process(true)
		if what == "bell":
			for b: Building in sim.buildings.buildings.values():
				if b.def_id == Garrison.CHAPEL:
					game.buildings_view.open(b.id)
		var shown := 0
		for id: int in G.posts:
			if whats.size() > 1 and shown >= 4:
				break
			shown += 1
			var p := G.posts[id]
			if p.does == 8 and G.spots()[p.key].index == 1 or p.does in [13, 15] and G.spots()[p.key].index % 3 > 0:
				continue
			var how: Array = game.garrison_view.look(sim.population.citizens[id], float(sim.tick), 1.0)
			var place: Vector4 = how[0]
			for k: int in 3:
				_look_near(game, Vector3(place.x, place.y + 1.0, place.z), rad_to_deg(place.w) + [35.0, -60.0, 150.0][k], 4.6 if what != "table" else 6.0)
				await _frames(24 if k == 0 else 8)
				_save(out, "g_%s_%d_%d_%d" % [what, p.does, id, k])
				for j: int in 2:
					sim.step()

func _engines(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	var region := RegionShape.of(sim.region)
	var at := Vector2i(roundi(region.bay_x), roundi(region.coast_z(region.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	var w := sim.walls
	var W := WallSystem.Kind
	w.build(at + Vector2i(-28, -6), at + Vector2i(28, -6), W.HIGH)
	w.build(at + Vector2i(-10, -13), at + Vector2i(-2, -5), W.LOW, true)
	w.build(at + Vector2i(3, -13), at + Vector2i(9, -7), W.LOW, true)
	w.towers.build(at + Vector2i(20, -6), CastleTower.Shape.SQUARE, 1, CastleTower.Top.BATTLEMENTS)
	w.towers.build(at + Vector2i(-28, -6), CastleTower.Shape.ROUND, 2, CastleTower.Top.BATTLEMENTS)
	var K := CastleEngine.Kind
	for one: Array in [[-20, -6, K.CANNON], [-6, -9, K.TREBUCHET], [6, -10, K.MANGONEL], [20, -6, K.BALLISTA], [13, -6, K.CANNON], [-28, -6, K.BALLISTA]]:
		print("triangles ", one, " ", sim.engines.build(Vector2(at) + Vector2(one[0], one[1]) + Vector2(0.5, 0.5), one[2]), " ", sim.engines.plan(Vector2(at) + Vector2(one[0], one[1]), one[2]).problem)
	var all: Array[CastleEngine] = []
	all.assign(sim.engines.list.values())
	game._ui.visible = false
	if not part.begins_with("engines_build"):
		for e: CastleEngine in all:
			e.phase = CastleEngine.Phase.READY
		sim.engines.version += 1
	while sim.tick < 1440 + 560:
		sim.step()
	for e: CastleEngine in all:
		print("triangles ", e.title(), " ", e.targets, " way ", sim.engines.way_of(e).long if sim.engines.way_of(e) else -1.0, " ", e.phase)
	if part == "engines":
		for i: int in mini(all.size(), 4):
			var e := all[i]
			for k: int in 2:
				_look_near(game, Vector3(e.at().x, e.height() + [0.6, 1.8, 0.9, 0.8][e.kind], e.at().y), rad_to_deg(e.yaw()) + [35.0, 215.0][k], [5.5, 5.0, 7.0, 12.0][e.kind])
				await _frames(40 if k == 0 else 12)
				_save(out, "engines_%d_%d" % [i, k])
		return
	if part == "engines_sea":
		for i: int in 4:
			var e := all[i]
			game.engines_view.chosen = e.id
			sim.engines.call_drill(e.id)
			for k: int in 12:
				sim.step()
				game.engines_view.step(float(sim.tick))
			var far := Vector2.ZERO
			for t: Array in e.targets:
				far += Vector2(t[0], t[1]) / e.targets.size()
			_look_near(game, Vector3(e.at().x, 5, e.at().y).lerp(Vector3(far.x, 0, far.y), 0.45), 200.0 + 25.0 * i, 62.0)
			await _frames(40)
			_save(out, "engines_sea_%d" % i)
			_look_near(game, Vector3(e.targets[0][0], sim.region.water_level_m() + 0.8, e.targets[0][1]), 20.0, 9.0)
			await _frames(20)
			_save(out, "engines_target_%d" % i)
		return
	if part == "engines_plan":
		game._ui.visible = true
		game.build_bar.open(10)
		_look(game, sim.region.index(at.x, at.y - 8), 200.0, 60.0)
		await _frames(30)
		_save(out, "engines_chest")
		game.build_bar.close()
		game.engine_tool.open()
		for i: int in 5:
			if i == 4:
				game.engine_tool.open(all[3].id)
			else:
				game.engine_tool.set_kind([1, 3, 0, 2][i])
				game.engine_tool.put(Vector2(at) + [Vector2(-14, -5.5), Vector2(1, -5.5), Vector2(-16, -5.5), Vector2(-12, 30)][i])
			await _frames(12)
			_save(out, "engines_plan_%d" % i)
		return
	if part.begins_with("engines_seat"):
		game._ui.visible = true
		var e := all[part.right(1).to_int()]
		game.stroll.enter(e.at() + e.way() * -2.0, true)
		var w_ := game.stroll.walker as Stroll
		w_.at = e.at() - e.way() * 1.5
		w_.height = e.height()
		game.stroll.step(0.05)
		await _frames(20)
		print("triangles near ", game.stroll.seat.near() != null, " ", w_.height, " ", e.height())
		_save(out, "%s_0" % part)
		game.stroll.seat.man(e)
		var goal := e.target(0) - e.at()
		game.stroll.rig.yaw = atan2(goal.x, goal.y) - PI
		game.stroll.controls.note("")
		for i: int in 6:
			game.stroll.seat.aim.y = goal.length()
			for k: int in ([1, 2, 1, 4, 6, 12][i] if i else 1):
				game.stroll.step(0.1)
				sim.step()
				game.engines_view.step(float(sim.tick))
			if i == 1:
				game.stroll.seat.fire()
				sim.step()
			await _frames(25 if i == 0 else 3)
			_save(out, "%s_%d" % [part, i + 1])
		print("triangles hits ", sim.engines.hits)
		return
	# one crew after the other
	var which := part.right(1).to_int() if part.right(1).is_valid_int() else 0
	var e := all[which]
	for o: CastleEngine in all:
		o.last_day = 1
		o.work = null
	if part.begins_with("engines_build"):
		sim.engines.list.clear()
		sim.engines.list[e.id] = e
		e.phase = CastleEngine.Phase.WAITS
		e.built = 0
		sim.engines.version += 1
	else:
		sim.engines.call_drill(e.id)
	for i: int in 10:
		var goal := 0
		if part.begins_with("engines_build") or i < 2:
			for k: int in [70, 25, 25, 30, 30, 30, 30, 30, 30, 30][i]:
				sim.step()
		else:
			while e.work and e.work.start < 0:
				sim.step()
			goal = [3, 7, 12, CastleEngine.ROUND[e.kind] - 15, CastleEngine.ROUND[e.kind] - CastleEngine.AFTER, CastleEngine.ROUND[e.kind] - CastleEngine.AFTER + 2, CastleEngine.ROUND[e.kind] - 3, CastleEngine.ROUND[e.kind] * 4 + 4][i - 2]
			while e.work and sim.tick - e.work.start < goal:
				sim.step()
				game.engines_view.step(float(sim.tick))
				await process_frame
		var people: Array = sim.engines.jobs.values().map(func(j: EngineSystem.Job) -> Array: return [j.rank, j.came, j.leaves])
		print("triangles ", i, " tick ", sim.tick, " phase ", e.phase, " built ", e.built, " jobs ", people, " start ", e.work.start if e.work else -9)
		var p := Vector3(e.at().x, e.height() + 1.0, e.at().y)
		_look_near(game, p, rad_to_deg(e.yaw()) + (150.0 if i % 2 else 225.0), [8.0, 7.0, 9.0, 14.0][e.kind])
		if i < 3:
			var way := sim.engines.way_of(e)
			_look_near(game, way.points[1].lerp(way.points[2], 0.5) if way.points.size() > 2 else p, rad_to_deg(e.yaw()) + 150.0, 13.0)
		await _frames(10)
		_save(out, "%s_%d" % [part, i])


func _moats(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	var region := RegionShape.of(sim.region)
	var at := Vector2i(roundi(region.bay_x), roundi(region.coast_z(region.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	var w := sim.walls
	var W := WallSystem.Kind
	var F := CastleTower.Form
	var c := Vector2(at)
	print("triangles coast ", at, " over water ", sim.region.height(at.x, at.y - 20) - sim.region.water_level, " ", sim.region.height(at.x, at.y - 40) - sim.region.water_level)
	if part == "moats_dig":
		while sim.tick < 1440 + 540:
			sim.step()
		sim.moats.order(at + Vector2i(-6, -22), at + Vector2i(-6, 4), W.MOAT, 5, false, false)
		sim.moats.order(at + Vector2i(-12, -18), at + Vector2i(-12, -8), W.STAKES, 1, false, false)
		game._ui.visible = false
		for i: int in 5:
			for k: int in [70, 60, 90, 120, 160][i]:
				sim.step()
			print("triangles jobs ", sim.moats.jobs.size(), " left ", sim.moats.waiting(), " dug ", sim.moats.dug.size(), " tick ", sim.tick)
			_look_near(game, Vector3(at.x - 6, sim.region.height_m(at.x - 6, at.y - 12), at.y - 12), 40.0 + 60.0 * i, 20.0)
			await _frames(45)
			_save(out, "moats_dig_%d" % i)
			if not sim.moats.jobs.is_empty():
				var j: MoatSystem.Job = sim.moats.jobs.values()[i % sim.moats.jobs.size()]
				var p := Walk.centre(j.stand, sim.region.size)
				_look_near(game, Vector3(p.x, sim.region.height_m(int(p.x), int(p.y)) + 0.6, p.y), 30.0 + 80.0 * i, 8.0)
				await _frames(12)
				_save(out, "moats_dig_near_%d" % i)
		return
	sim.roads.build(at + Vector2i(-2, -56), at + Vector2i(-2, -10), RoadSystem.Kind.DIRT)
	sim.roads.build(at + Vector2i(-2, -14), at + Vector2i(54, -14), RoadSystem.Kind.DIRT)
	for wall: Array in [[-28, -26, 24, -26], [24, -26, 24, 10], [-28, 10, -28, -26]]:
		w.build(at + Vector2i(wall[0], wall[1]), at + Vector2i(wall[2], wall[3]), W.HIGH)
	for t: Array in [[-28, -26, 0, 2, 1], [24, -26, 0, 2, 1], [24, 10, 2, 1, 0], [-28, 10, 2, 1, 0]]:
		w.towers.build(at + Vector2i(t[0], t[1]), t[2], t[3], t[4])
	w.towers.build_gate(at + Vector2i(-2, -26), F.TWIN, 1, CastleTower.Top.CONE, true)
	w.towers.build_gate(at + Vector2i(24, -14), F.GATE, 1, 0, false)
	if part == "moats_plan":
		game.build_bar.open(10)
		_look(game, sim.region.index(at.x, at.y - 20), 20.0, 90.0)
		await _frames(30)
		_save(out, "moats_chest")
		game.build_bar.close()
		for one: Array in [["wet", W.MOAT, Vector2i(-35, -33), Vector2i(-35, 8), false], ["dry", W.MOAT, Vector2i(-30, -42), Vector2i(20, -42), false], ["pond", W.MOAT, Vector2i(-16, -12), Vector2i(-4, 0), true], ["stakes", W.STAKES, Vector2i(-30, -48), Vector2i(20, -48), false]]:
			var mid: Vector2i = at + (one[2] + one[3]) / 2
			_look(game, sim.region.index(mid.x, mid.y), 200.0, 60.0)
			game.road_tool.start(one[1])
			game.road_tool.block = one[4]
			game.road_tool.draw_line(at + one[2], at + one[3])
			await _frames(10)
			_save(out, "moats_plan_" + one[0])
		return
	var m := sim.moats
	m.order(at + Vector2i(-36, -33), at + Vector2i(-36, 18), W.MOAT, 8, false, false)
	m.order(at + Vector2i(-36, -33), at + Vector2i(32, -33), W.MOAT, 8, false, false)
	m.order(at + Vector2i(32, -33), at + Vector2i(32, 18), W.MOAT, 5, false, false)
	m.order(at + Vector2i(-30, -44), at + Vector2i(-8, -44), W.MOAT, 5, false, false)
	m.order(at + Vector2i(-30, -44), at + Vector2i(-8, -44), W.STAKES, 1, false, false)
	m.order(at + Vector2i(2, -42), at + Vector2i(28, -42), W.STAKES, 1, false, false)
	m.order(at + Vector2i(-16, -14), at + Vector2i(-7, -5), W.MOAT, 5, true, false)
	m.finish_all()
	while sim.tick < 660:
		sim.step()
	game.moats_view.settle()
	game._ui.visible = false
	var shots: Array[Array] = [["all", -4, -20, 160.0, 105.0], ["gate", -2, -36, 150.0, 30.0], ["corner", -34, -32, 215.0, 30.0], ["side", 32, -12, 70.0, 26.0], ["dry", -14, -44, 20.0, 18.0], ["stakes", 14, -42, 200.0, 13.0], ["mouth", -36, 6, 300.0, 34.0], ["bank", -10, -33, 170.0, 12.0]]
	if part == "moats_ducks":
		for i: int in 6:
			var ducks: DucksView = game.ducks
			_look_near(game, Vector3(at.x - 36.0, sim.region.water_level_m(), at.y - 12.0), 30.0, 30.0)
			if i == 0:
				ducks.keep(Vector2(at.x - 36.0, at.y - 12.0), true)
				ducks.keep(Vector2(at.x - 36.0, at.y - 12.0), true)
			await _frames(60)
			print("triangles ducks ", ducks.ducks.size())
			for k: int in 40:
				ducks.step(0.1, 1.0, Vector2(at.x - 36.0, at.y - 12.0), 30.0)
			if ducks.ducks.is_empty():
				continue
			var d: DucksView.Duck = ducks.ducks[i % ducks.ducks.size()]
			for one: DucksView.Duck in ducks.ducks:
				if i < 2 and not one.little.is_empty():
					d = one
			if i == 2:
				ducks._do(d, DucksView.Does.TIP, 9.0)
				for k: int in 8:
					ducks.step(0.1, 1.0, d.at, 20.0)
			elif i == 3:
				ducks._do(d, DucksView.Does.FLAP, 9.0)
				for k: int in 3:
					ducks.step(0.1, 1.0, d.at, 20.0)
			elif i == 4:
				d.does = DucksView.Does.FLY
				d.goal = d.at
				d.at += Vector2(1, 5)
				ducks.step(0.1, 1.0, d.goal, 20.0)
			_look_near(game, Vector3(d.at.x, sim.region.water_level_m() + 0.2, d.at.y), 40.0 + 70.0 * i, 6.0)
			await _frames(8 if i != 4 else 3)
			_save(out, "moats_ducks_%d" % i)
		return
	for i: int in shots.size():
		var s := shots[i]
		if i % 2 != int(part.ends_with("2")):
			continue
		var p := c + Vector2(s[1], s[2])
		_look_near(game, Vector3(p.x, maxf(sim.region.height_m(floori(p.x), floori(p.y)), sim.region.water_level_m()) + 1.5, p.y), s[3], s[4])
		await _frames(25)
		_save(out, "moats_" + s[0])


func _gates_walk(game: Node, out: String) -> void:
	var mode: StrollMode = game.stroll
	mode.look = GovernorLook.new()
	mode.look.chosen = true
	mode.figure.dress(mode.look)
	var sim: Simulation = game.runner.simulation
	var gates: Array = sim.walls.towers.list.values().filter(func(t: CastleTower) -> bool: return t.is_gate())
	for one: Array in [["before", 0, Vector2(0, 11), 0.0], ["under", 1, Vector2(0.3, 3.8), 0.0], ["inside", 1, Vector2(0.3, -5.5), 3.14], ["room", 1, Vector2(0.4, -0.6), 0.5], ["windlass", 2, Vector2(0.2, 0.3), 2.7], ["mid", 0, Vector2(-0.5, 0.0), 0.4], ["over", 0, Vector2(-5.5, 0), 1.2]]:
		mode.leave()
		var t: CastleTower = gates[one[1]]
		if not mode.enter(t.place(one[2] if absf(one[2].y) > 3.0 else Vector2(0, 7))):
			print("triangles no place ", one[0])
			continue
		mode.walker.at = t.place(one[2])
		if absf(one[2].y) < 3.0:
			mode.walker.height = t.floor_cm / 100.0
			if one[0] == "windlass":
				t.shut = true
		game.rig.yaw = atan2(t.front().x, t.front().y) + one[3]
		mode.walker.yaw = game.rig.yaw + PI
		mode.controls.untouched = 0.0
		for i: int in 30:
			mode.step(0.05)
			game.rig._process(0.05)
		await _frames(30)
		_save(out, "gates_walk_" + one[0])


## Towers of every shape and roof: in the walls of a castle by the sea, and alone. towers: from above; towers_near: close up;
## towers_walk: the governor at the door, in the room and on top; towers_plan: while one is drawn.
func _towers(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	var region := RegionShape.of(sim.region)
	var at := Vector2i(roundi(region.bay_x), roundi(region.coast_z(region.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	var w := sim.walls
	var W := WallSystem.Kind
	var S := CastleTower.Shape
	var T := CastleTower.Top
	var ring: Array[Vector2i] = [Vector2i(-26, -34), Vector2i(10, -34), Vector2i(24, -20), Vector2i(24, 8), Vector2i(-26, 8)]
	for i: int in ring.size():
		w.build(at + ring[i], at + ring[(i + 1) % ring.size()], W.HIGH)
	w.build(at + Vector2i(-62, -16), at + Vector2i(-28, -16), W.LOW)
	sim.roads.build(at + Vector2i(-2, -50), at + Vector2i(-2, -10), RoadSystem.Kind.DIRT)
	w.build(at + Vector2i(14, -14), at + Vector2i(21, -2), W.STAIRS)
	var towers: Array[Array] = [[-26, -34, S.ROUND, 2, T.CONE], [10, -34, S.OCTAGON, 2, T.GALLERY], [24, -20, S.ROUND, 1, T.BATTLEMENTS], [24, 8, S.ROUND, 3, T.CONE], [-26, 8, S.BASTION, 1, T.BATTLEMENTS],
		[-10, -34, S.SQUARE, 2, T.BATTLEMENTS], [-26, -4, S.HALF, 1, T.BATTLEMENTS], [0, 8, S.SQUARE, 1, T.CONE], [-46, -16, S.OCTAGON, 1, T.BATTLEMENTS], [17, -27, S.SQUARE, 1, T.BATTLEMENTS],
		[40, 22, S.OCTAGON, 2, T.CONE], [44, -30, S.ROUND, 2, T.GALLERY]]
	for t: Array in towers:
		if not w.towers.build(at + Vector2i(t[0], t[1]), t[2], t[3], t[4]):
			print("triangles no room for ", t)
	while sim.tick < 660:
		sim.step()
	var c := Vector2(at)
	if part == "towers_walk":
		await _towers_walk(game, out)
		return
	if part == "towers_plan":
		game.build_bar.open(10)
		_look(game, sim.region.index(at.x, at.y - 12), 30.0, 95.0)
		await _frames(30)
		_save(out, "towers_chest")
		game.build_bar.close()
		for one: Array in [["round", S.ROUND, 2, T.CONE, Vector2i(-26, 20)], ["bastion", S.BASTION, 1, T.BATTLEMENTS, Vector2i(24, -6)], ["bad", S.SQUARE, 2, T.GALLERY, Vector2i(-2, -36)]]:
			_look(game, sim.region.index(at.x + one[4].x, at.y + one[4].y), 30.0, 46.0)
			game.road_tool.start(W.TOWER)
			game.road_tool.choose(one[1], one[2], one[3])
			game.road_tool.draw_line(at + one[4], at + one[4])
			await _frames(10)
			_save(out, "towers_plan_" + one[0])
		return
	var shots: Dictionary[String, Array] = {"all": [c + Vector2(0, -12), 30.0, 95.0], "back": [c + Vector2(0, -12), 205.0, 90.0], "low": [c + Vector2(0, -12), 60.0, 70.0], "alone": [c + Vector2(40, 0), 20.0, 70.0], "court": [c + Vector2(-4, -20), 170.0, 40.0], "night": [c + Vector2(0, -12), 30.0, 75.0]}
	game._ui.visible = false
	if part.begins_with("towers_near"):
		shots = {}
		for i: int in towers.size():
			if i % 2 == int(part.ends_with("2")):
				shots["%02d" % i] = [c + Vector2(towers[i][0], towers[i][1]), 20.0 + 75.0 * (i % 5), 30.0]
	for name: String in shots:
		var s: Array = shots[name]
		if name == "night":
			sim.tick = 1440 + 22 * 60
		_look_near(game, Vector3(s[0].x, 13.0, s[0].y), s[1], s[2])
		await _frames(10)
		_save(out, "towers_" + name)


## At the door of a tower, in its room, in the doorway and on top.
func _towers_walk(game: Node, out: String) -> void:
	var mode: StrollMode = game.stroll
	mode.look = GovernorLook.new()
	mode.look.chosen = true
	mode.figure.dress(mode.look)
	var sim: Simulation = game.runner.simulation
	var list: Array = sim.walls.towers.list.values()
	for one: Array in [["gate", 0, "gate", 0.0], ["room", 0, "room", 90.0], ["top", 1, "top", 30.0], ["door", 5, "door", 0.0], ["half", 6, "room", 120.0], ["high", 3, "top", 200.0]]:
		mode.leave()
		var t: CastleTower = list[one[1]]
		if not mode.enter(t.step_of_gate() if t.gate >= 0 else t.middle()):
			print("triangles no place ", one[0])
			continue
		if one[2] != "gate":
			mode.walker.at = t.middle()
			mode.walker.height = t.floor_cm / 100.0
			if one[2] == "top":
				mode._climb()
				mode.walker.at = t.middle() + t.front() * 2.6
			if one[2] == "door" and not t.doors.is_empty():
				mode.walker.at = t.pieces[t.doors[0]].mid() + t.pieces[t.doors[0]].out * 2.4
				game.rig.yaw = atan2(t.pieces[t.doors[0]].out.x, t.pieces[t.doors[0]].out.y) + 0.4
		if one[2] == "gate":
			game.rig.yaw = atan2(t.pieces[t.gate].out.x, t.pieces[t.gate].out.y)
		elif one[2] != "door":
			game.rig.yaw = deg_to_rad(one[3])
		mode.walker.yaw = game.rig.yaw + PI
		mode.controls.untouched = 0.0
		for i: int in 30:
			mode.step(0.05)
			game.rig._process(0.05)
		await _frames(10)
		_save(out, "towers_walk_" + one[0])


## The governor before the gate, on the walls and on the fort.
func _castle_walk(game: Node, out: String, at: Vector2i, fort: Vector2i, wood: Vector2, second: bool) -> void:
	var mode: StrollMode = game.stroll
	mode.look = GovernorLook.new()
	mode.look.chosen = true
	mode.figure.dress(mode.look)
	var c := Vector2(at)
	# [where, where to look (degrees), steps forward]
	var places: Array[Array] = [["gate", c + Vector2(3, -36), 180.0], ["under", c + Vector2(3, -28.5), 180.0], ["foot", c + Vector2(18.5, -13), 100.0], ["top", c + Vector2(-6, -24), -90.0], ["platform", c + Vector2(-11, 5), 180.0], ["down", c + Vector2(-2, -24), 60.0],
			["steps", c + Vector2(-22, -14), -90.0], ["flight", c + Vector2(-26, -8), 40.0], ["fort", Vector2(fort) + Vector2(0, -2), 200.0], ["wood", wood + Vector2(9, 22), 0.0]]
	for one: Array in places.slice(5) if second else places.slice(0, 5):
		mode.leave()
		_look(game, game.runner.simulation.region.index(floori(one[1].x), floori(one[1].y)), one[2], 20.0)
		if not mode.enter(one[1]):
			print("triangles no place ", one[0])
			continue
		mode.controls.untouched = 0.0
		for i: int in 30:
			mode.step(0.05)
			game.rig._process(0.05)
		await _frames(12)
		_save(out, "castle_walk_" + one[0])


## Quays of both heights with stairs, piers of both heights, a road onto the quay.
func _harbour(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	var shape := RegionShape.of(sim.region)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	var roads := sim.roads
	var K := RoadSystem.Kind
	print("high ", roads.build(at + Vector2i(-10, -1), at + Vector2i(9, 10), K.QUAY_HIGH),
		" low ", roads.build(at + Vector2i(-4, 11), at + Vector2i(5, 16), K.QUAY_LOW),
		" pier high ", roads.build(at + Vector2i(-9, 10), at + Vector2i(-9, 34), K.PIER_HIGH),
		" pier low ", roads.build(at + Vector2i(16, -1), at + Vector2i(16, 13), K.PIER_LOW),
		" arm ", roads.build(at + Vector2i(15, 12), at + Vector2i(24, 12), K.PIER_LOW),
		" T ", roads.build(at + Vector2i(-18, 22), at + Vector2i(0, 22), K.PIER_HIGH))
	var foot := at
	while roads.has_deck(sim.region.index(foot.x, foot.y - 1)):
		foot.y -= 1
	roads.build(foot + Vector2i(0, -1), foot + Vector2i(0, -14), K.DIRT)
	for i: int in 60:
		sim.step()
	var c := Vector2(at)
	var shots := {
		"port_all": [c + Vector2(-2, 14), 35.0, 66.0],
		"port_low": [c + Vector2(2, 12), -25.0, 24.0],
		"port_piers": [c + Vector2(17, 8), 35.0, 24.0],
		"port_wall": [c + Vector2(-8, 12), -50.0, 26.0],
		"port_ramp": [c + Vector2(0, -3), 150.0, 26.0],
		"port_deep": [c + Vector2(-9, 18), -35.0, 30.0],
	}
	for name: String in shots:
		var s: Array = shots[name]
		var p: Vector2 = s[0]
		game.rig.target = Vector3(p.x, 2.0, p.y)
		game.rig.yaw = deg_to_rad(s[1])
		game.rig.distance = s[2]
		game.rig.snap()
		await _frames(12)
		_save(out, name)
	game.rig.target = Vector3(at.x, 2.0, at.y + 11)
	game.rig.yaw = deg_to_rad(30.0)
	game.rig.distance = 40.0
	game.rig.snap()
	for when: Array in [["port_night", 1320], ["port_winter", 1440 * 20 + 660]]:
		sim.tick = when[1]
		await _frames(12)
		_save(out, when[0])
	sim.tick = 660
	# the same without stairs: first the preview, then built
	sim.roads.build(at + Vector2i(-4, 11), at + Vector2i(5, 16), K.NONE)
	game.rig.target = Vector3(at.x + 2, 2.0, at.y + 12)
	game.rig.yaw = deg_to_rad(-25.0)
	game.rig.distance = 24.0
	game.rig.snap()
	game.road_tool.start(K.QUAY_LOW)
	game.road_tool.draw_line(at + Vector2i(-4, 12), at + Vector2i(5, 17))
	await _frames(12)
	_save(out, "port_flush_plan")
	game.road_tool.next_stairs()
	await _frames(4)
	_save(out, "port_stairs_plan")
	game.road_tool.next_stairs()
	game.road_tool.next_stairs()
	sim.roads.build(at + Vector2i(-4, 12), at + Vector2i(5, 17), K.QUAY_LOW)
	sim.roads.build(at + Vector2i(-5, 24), at + Vector2i(4, 24), K.PIER_LOW)
	game.road_tool.cancel()
	await _frames(12)
	_save(out, "port_flush")
	game.road_tool.start(K.QUAY_LOW)
	game.road_tool.draw_line(at + Vector2i(-26, 0), at + Vector2i(-14, 9))
	game.rig.target = Vector3(at.x - 16, 2.0, at.y + 4)
	game.rig.yaw = deg_to_rad(20.0)
	game.rig.distance = 45.0
	game.rig.snap()
	await _frames(12)
	_save(out, "port_draw")


## A storm over the port (port), gulls on roofs (gulls), the beach the morning after and children there (beach), ships with
## a sun of amber on the bow (sun) and the panel where it is bought (panel).
func _storm(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var map := sim.region
	sim.setup.free_building = true
	sim.population.add_settlers(8, 8)
	sim.stockpile.add_all({&"bread": 3000, &"planks": 300} as Dictionary[StringName, int])
	sim.weather.forced = 0.0
	var shape := RegionShape.of(map)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not map.is_water(x, z + 1):
		z += 1
	if part != "storm_beach":
		for wide: int in [22, 18, 14]:
			if sim.roads.plan(Vector2i(x - wide, z - 1), Vector2i(x + wide, z + 19), RoadSystem.Kind.QUAY_HIGH).problem == RoadSystem.Problem.NONE:
				sim.roads.build(Vector2i(x - wide, z - 1), Vector2i(x + wide, z + 19), RoadSystem.Kind.QUAY_HIGH)
				break
		map.remove_trees_in(Rect2i(x - 18, z - 22, 36, 22))
		game.region_view.rebuild_trees(PackedInt32Array(range(map.size * map.size)))
		for k: int in 3:
			for dz: int in range(3, 24):
				var id := sim.buildings.place([&"house_medium", &"house_large", &"house_small"][k] as StringName, Vector2i(x - 16 + k * 12, z - dz - 8), 0)
				if id:
					_done_at_once(sim, sim.buildings.buildings[id])
					break
		var i := 0
		for kind: StringName in [&"cog", &"brig", &"galleon"]:
			var boat := Boat.new()
			boat.id = 70 + i
			boat.kind = kind
			boat.name = ["Pękata Berta", "Jaskółka", "Złota Rybka"][i]
			var at := Vector2(x - 17 + i * 17, z + 34 + i * 2)
			boat.add_key(0.0, at, 0.0)
			boat.place = Vector3i(roundi(at.x * 100), roundi(at.y * 100), 0)
			boat.has_place = true
			boat.phase = Boat.Phase.MOORED
			boat.out = Vector2i(0, 1)
			boat.sun = part == "storm_sun"
			sim.fleet.boats[boat.id] = boat
			i += 1
		sim.fleet.refresh()
	_hour(sim, 6)
	_hour(sim, 15)
	if part in ["storm_port", "storm_gulls"]:
		if part == "storm_port":
			_look(game, map.index(x, z + 14), 30.0, 52.0)
			await _frames(20)
			_save(out, "before")
		sim.weather.forced = 1.0
		sim.weather.forced_gale = 1.0
		sim.weather.level = 0.0
		for i: int in 60:
			sim.step()
		if part == "storm_port":
			for view: Array in [["storm", 30.0, 52.0, 14], ["low", -30.0, 26.0, 24], ["far", 10.0, 130.0, 20]]:
				_look(game, map.index(x, z + int(view[3])), view[1], view[2])
				await _frames(24)
				_save(out, view[0])
			return
		_look(game, map.index(x, z - 8), 25.0, 34.0)
		await _frames(12)
		for k: int in 900:
			game.port_life._process(0.05)
		await _frames(8)
		_save(out, "gulls")
		for g: PortLifeView.Gull in game.port_life.gulls:
			print("gull ", g.at, " ", g.state, " ", g.perch)
		_look(game, map.index(x - 2, z - 6), 25.0, 17.0)
		game.rig.target.y = 8.0
		await _frames(10)
		_save(out, "roof")
		return
	if part in ["storm_sun", "storm_panel"]:
		sim.stockpile.add(&"amber", 12)
		sim.amber.found = 12
		if part == "storm_panel":
			game.trade_panel.open()
			await _frames(30)
			_save(out, "panel")
			return
		for i: int in 3:
			await _frames(4)
			var sun: MeshInstance3D = game.fleet_view._nodes[70 + i].sun
			var to: Vector3 = sun.global_basis.z
			game.rig.target = sun.global_position
			game.rig.yaw = atan2(to.x, to.z) + 0.6
			game.rig.distance = 11.0 if i < 2 else 19.0
			game.rig.snap()
			game.rig.target.y = sun.global_position.y
			await _frames(24)
			_save(out, "sun_%d" % i)
		_hour(sim, 22)
		game.rig.distance = 22.0
		game.rig.snap()
		await _frames(24)
		_save(out, "sun_night")
		return
	# the beach
	_hour(sim, 5)
	sim.amber.wash_up()
	print("lumps ", sim.amber.lumps.size())
	var shown := 0
	for i: int in 700:
		sim.step()
		if i == 80:
			_look(game, sim.amber.lumps.keys()[0], 30.0, 14.0)
			await _frames(60)
			_save(out, "lumps")
		for c: Citizen in sim.population.citizens.values():
			var u := sim.amber.part(c, sim.tick)
			if u >= 0.0 and shown < 4 and (u > 0.7) == (shown % 2 == 1):
				_look(game, c.cell, 30.0 + shown * 40.0, 8.0)
				await _frames(30)
				_save(out, "seek_%d" % shown)
				shown += 1
			elif shown >= 4 and c.basket > 1 and c.basket_good == &"amber" and c.walk and c.outside():
				_arrive(game)
				_look(game, sim.routine.cell_now(c), rad_to_deg(game.citizens_view._yaw.get(c.id, 0.0)) + 20.0, 9.0)
				await _frames(20)
				_save(out, "carry")
				return


## The bay, the open sea, the edge of the region and a quarry on the crag.
func _sea(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	var size := sim.region.size
	var shape := RegionShape.of(sim.region)
	var spot := RockFace.nearest(sim, sim.building_defs[&"quarry"], Vector2i(shape.crag), 34)
	var best := Vector2i(spot.x, spot.y)
	print("bay at x ", shape.bay_x, ", quarry at ", best, " id ", sim.buildings.place(&"quarry", best, spot.z))
	for i: int in 1440 + 240:
		sim.step()
	var shots := {
		"sea_bay": [Vector2(shape.bay_x, shape.coast_z(shape.bay_x) + 4), 25.0, 60.0],
		"sea_shore": [Vector2(shape.bay_x - 4, shape.coast_z(shape.bay_x) + 2), -30.0, 22.0],
		"sea_far": [Vector2(size * 0.5, size * 0.8), 180.0, 170.0],
		"sea_open": [Vector2(shape.bay_x, size + 20), 150.0, 110.0],
		"sea_quarry": [Vector2(best) + Vector2(4, 4), spot.z * 90.0 + 25.0, 19.0],
		"sea_edge": [Vector2(4, size * 0.6), 60.0, 110.0],
	}
	for name: String in shots:
		var s: Array = shots[name]
		var p: Vector2 = s[0]
		game.rig.target = Vector3(p.x, 0.0, p.y)
		game.rig.yaw = deg_to_rad(s[1])
		game.rig.distance = s[2]
		game.rig.snap()
		await _frames(12)
		_save(out, name)
	# the same bay at night and in winter
	var bay := Vector2(shape.bay_x, shape.coast_z(shape.bay_x) + 4)
	game.rig.target = Vector3(bay.x, 0.0, bay.y)
	game.rig.yaw = deg_to_rad(25.0)
	game.rig.distance = 60.0
	game.rig.snap()
	for when: Array in [["sea_night", 1440 + 1350], ["sea_winter", 1440 * 20 + 660]]:
		sim.tick = when[1]
		await _frames(12)
		_save(out, when[0])
	print("stone ", sim.stockpile.amount(&"stone"), " triangles ", game.region_view.triangles)


## A quarter of workshops with people at work: from above, each from near and opened, in the evening, half built.
func _workshops(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(14, 20)
	var centre := Vector2i(floori(game.rig.target.x), floori(game.rig.target.z))
	for id: StringName in [&"storehouse", &"mill", &"bakery", &"sawmill", &"cart_shed", &"woodcutter", &"house_medium", &"house_small", &"house_large",
			&"mill", &"woodcutter", &"bakery", &"sawmill", &"cart_shed", &"storehouse"]:
		_place_near(sim, id, centre)
		var b: Building = sim.buildings.buildings[sim.buildings.next_id() - 1]
		sim.scheduler.cancel(b.finish_event)
		sim.buildings._on_finished({"data": {"id": b.id}})
	for good: StringName in [&"wood", &"grain", &"flour", &"bread"]:
		sim.stockpile.add(good, 60)
	_hour(sim, 6)
	_hour(sim, 10)
	_look(game, sim.region.index(centre.x, centre.y), 30.0, 48.0)
	await _frames(40)
	_save(out, "workshops_above")
	print("triangles %d k" % (Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0))
	game.rig.distance = 95.0
	game.rig.snap()
	await _frames(40)
	_save(out, "workshops_far")
	print("triangles %d k" % (Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0))
	_hour(sim, 19)
	_look(game, sim.region.index(centre.x, centre.y), 30.0, 42.0)
	await _frames(50)
	_save(out, "workshops_evening")


## A big rock with quarries around it: planned, being built, working, in the evening and in winter.
func _rocks(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	var rock: RegionShape.Rock = RegionShape.of(sim.region).rocks[0]
	var centre := Vector2i(rock.at)
	_hour(sim, 10)
	_look(game, sim.region.index(centre.x, centre.y), 25.0, 42.0)
	await _frames(20)
	_save(out, "rocks_before")
	game.build_tool.start(&"quarry")
	game.build_tool._move_to(centre + Vector2i(4, int(rock.radius) + 2))
	var ghost: BuildTool = game.build_tool
	_look(game, sim.region.index(ghost.origin.x + 4, ghost.origin.y + 4), ghost.rotation_q * 90.0 + 25.0, 24.0)
	await _frames(20)
	_save(out, "rocks_plan")
	game.build_tool.cancel()
	var made: Array[int] = []
	for i: int in 4:
		var spot := RockFace.nearest(sim, sim.building_defs[&"quarry"], centre + Vector2i(6, 14), 34)
		if spot.z < 0:
			break
		made.append(sim.buildings.place(&"quarry", Vector2i(spot.x, spot.y), spot.z))
		if i != 1:
			var b: Building = sim.buildings.buildings[made[-1]]
			sim.scheduler.cancel(b.finish_event)
			sim.buildings._on_finished({"data": {"id": b.id}})
	print("quarries: ", made.size(), " (triangles below)")
	_hour(sim, 6)
	_hour(sim, 8)
	await _frames(20)
	_save(out, "rocks_after")
	print("triangles %d k" % (Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0))
	_hour(sim, 11)
	for i: int in mini(made.size(), 3):
		var b: Building = sim.buildings.buildings[made[i]]
		var c := ProductionSystem.centre(b)
		_look(game, sim.region.index(int(c.x), int(c.y)), b.rotation * 90.0 + [28.0, -30.0, 20.0][i], 19.0)
		await _frames(20)
		_save(out, "rocks_near%d" % i)
	_look(game, sim.region.index(centre.x, centre.y), 60.0, 100.0)
	await _frames(20)
	_save(out, "rocks_far")
	sim.tick = 20 * 1440 + 11 * 60
	_look(game, sim.region.index(centre.x, centre.y), 25.0, 45.0)
	await _frames(20)
	_save(out, "rocks_winter")


## A fisher's hut with its people at the water: from the shore, rods, a boat rowing and one with a rod.
func _fishers(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	sim.step()
	var def: BuildingDef = sim.building_defs[&"fisher_hut"]
	var best := Vector3i(-1, -1, 0)
	var least := INF
	for z: int in range(20, sim.region.size - 30, 3):
		for x: int in range(20, sim.region.size - 30, 3):
			for turn: int in 4:
				var at := Vector2i(x, z)
				if sim.buildings.check(&"fisher_hut", at, turn) != BuildingSystem.Problem.NONE:
					continue
				var g := sim.buildings.grounds_at(def, at, turn)
				var far := Vector2(at + Vector2i(4, 4)).distance_to(Vector2(g.landing.x, g.landing.y)) \
					+ Vector2(at).distance_to(Vector2(sim.region.size, sim.region.size) * 0.5) * 0.15
				if g.boats == 2 and g.places.size() >= 5 and g.landing.w == 1 and far < least:
					least = far
					best = Vector3i(x, z, turn)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"fisher_hut", Vector2i(best.x, best.y), best.z)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	var g := sim.routine.grounds(b)
	print("hut ", best, " landing ", g.landing, " places ", g.places)
	sim.region.remove_trees_in(b.rect().grow(7))
	game.region_view.rebuild_trees(PackedInt32Array(range(sim.region.size * sim.region.size)))
	_hour(sim, 9)
	var landing := sim.region.index(g.landing.x, g.landing.y)
	_look(game, landing, 25.0, 30.0)
	await _frames(20)
	_save(out, "fishers_shore")
	var c := ProductionSystem.centre(b)
	_look(game, sim.region.index(int(c.x), int(c.y)), b.rotation * 90.0 + 25.0, 15.0)
	await _frames(20)
	_save(out, "fishers_hut")
	game.build_tool.selected.emit(b.id)
	await _frames(24)
	_save(out, "fishers_open")
	game.build_tool.selected.emit(0)
	# a fish pulled into the boat, the way home with the catch, unloading and the rod on the shore, tick by tick
	var done: Dictionary[String, int] = {}
	var first := 0
	for i: int in 900:
		for who: Citizen in sim.workforce.workers_of(b.id):
			var what := ""
			var rest := (1.0 - fmod(sim.routine.fished(who, def, sim.tick), 1.0)) * sim.routine.fish_ticks(who, def)
			if who.act == Citizen.Act.UNLOAD and first in [0, who.id]:
				first = who.id
				what = "unload"
			elif who.act == Citizen.Act.BOAT and who.fish_since >= 0 and rest <= 12.0:
				what = "bite"
			elif who.act == Citizen.Act.FISH and who.fish_since >= 0 and rest <= 8.0:
				what = "rod"
			elif who.act == Citizen.Act.BOAT and who.walk and who.fish and who.walk.arrive_tick - sim.tick in [3, 6]:
				what = "home"
			elif who.act == Citizen.Act.CATCH and who.walk and who.fish and sim.tick - who.walk.depart_tick == 3:
				what = "catch"
			var n: int = done.get(what, 0)
			if what == "" or n >= (20 if what == "unload" else 4 if what == "bite" else 2):
				continue
			done[what] = n + 1
			_look(game, who.walk.cells[floori(who.walk.progress(sim.tick))] if who.walk else who.cell, 35.0, 7.0 if what == "unload" else 8.0)
			for k: int in 2 if what == "unload" else 1:
				game.runner.clock.set("_accumulator", k / 2.0)
				await _frames(25 if n == 0 and k == 0 else 2)
				_save(out, "fishers_%s_%02d" % [what, n * 2 + k])
			break
		if first and sim.population.citizens[first].act != Citizen.Act.UNLOAD:
			break
		sim.step()


## One turn of a quarry's crane.
func _crane(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	var rock: RegionShape.Rock = RegionShape.of(sim.region).rocks[0]
	var spot := RockFace.nearest(sim, sim.building_defs[&"quarry"], Vector2i(rock.at) + Vector2i(-14, 0), 34)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"quarry", Vector2i(spot.x, spot.y), spot.z)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	_hour(sim, 11)
	var c := ProductionSystem.centre(b)
	sim.region.remove_trees_in(b.rect().grow(9))
	game.region_view.rebuild_trees(PackedInt32Array(range(sim.region.size * sim.region.size)))
	_look(game, sim.region.index(int(c.x), int(c.y)), b.rotation * 90.0 - 12.0, 17.0)
	b.output[&"stone"] = 4
	for i: int in 40:
		b.work = roundi(ProductionSystem.cycle_work(b, sim.building_defs[&"quarry"]) * i / 40.0)
		await _frames(3)
		_save(out, "crane%02d" % i)


## Each workshop alone in the open with its people, shut and opened.
func _workshops_near(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(10, 2)
	var built: Array[int] = []
	for id: StringName in WorkshopModels.IDS:
		built.append(_place_apart(sim, id))
	for good: StringName in [&"wood", &"grain", &"flour", &"bread"]:
		sim.stockpile.add(good, 60)
	_hour(sim, 6)
	_hour(sim, 10)
	for i: int in 6:
		var b: Building = sim.buildings.buildings[built[i]]
		for k: int in 900:
			var busy := 0
			for c: Citizen in sim.workforce.workers_of(b.id):
				busy += 1 if c.walk == null and c.act == Citizen.Act.WORK else 0
			var hour := sim.calendar.hour(sim.tick)
			if hour > 7 and hour < 16 and busy >= (1 if b.def_id == &"woodcutter" else mini(2, sim.building_defs[b.def_id].workers)):
				break
			sim.step()
		var c := ProductionSystem.centre(b)
		_look(game, sim.region.index(int(c.x), int(c.y)), b.rotation * 90.0 + 30.0, 25.0)
		await _frames(16)
		_save(out, "workshops_%s" % b.def_id)
		game.build_tool.selected.emit(b.id)
		await _frames(24)
		_save(out, "workshops_%s_open" % b.def_id)
		game.build_tool.selected.emit(0)


## Puts a finished building where it has room and few trees around; returns its ID.
func _place_apart(sim: Simulation, id: StringName, flip := false) -> int:
	var def: BuildingDef = sim.building_defs[id]
	var best := Vector2i(-1, -1)
	var least := 9999
	for z: int in range(20, sim.region.size - 40, 4):
		for x: int in range(20, sim.region.size - 40, 4):
			if sim.buildings.check(id, Vector2i(x, z), 0, flip) != BuildingSystem.Problem.NONE or not _free(sim, Rect2i(x - 6, z - 6, def.footprint.x + 12, def.footprint.y + 12)):
				continue
			var trees := absi(x - 64) + absi(z - 80)
			for cell: int in FieldPlan.rect_cells(Rect2i(x - 3, z - 3, def.footprint.x + 12, def.footprint.y + 14), sim.region.size):
				trees += 25 if sim.region.has_tree(cell) else 0
			if trees < least:
				least = trees
				best = Vector2i(x, z)
	sim.buildings.place(id, best, 0, flip)
	var last: Building = sim.buildings.buildings[sim.buildings.next_id() - 1]
	sim.scheduler.cancel(last.finish_event)
	sim.buildings._on_finished({"data": {"id": last.id}})
	return last.id


## Takes away the trees that would hide one of them from the camera.
func _clear_around(game: Node, tree: int, radius: float) -> void:
	var region: RegionMap = game.runner.simulation.region
	var gone := PackedInt32Array()
	for cell: int in region.tree_cells:
		if cell != tree and region.has_tree(cell) and Walk.centre(cell, region.size).distance_to(Walk.centre(tree, region.size)) < radius:
			region.removed_trees[cell] = true
			gone.append(cell)
	game.region_view.rebuild_trees(gone)


## One tree from the first stroke to the logs in front of the hut.
## The park: drawing it, and people on its benches after work.
## The sea is open in front of this place.
func _opens(sim: Simulation, p: Vector2) -> bool:
	for k: int in range(2, 9):
		if not Angling._wet(sim, p + Vector2(0, k)):
			return false
	return true


## Fishing from the quay, the basket carried away, children behind the governor.
func _stroll_fish(game: Node, out: String, go: Callable) -> void:
	var sim: Simulation = game.runner.simulation
	var mode: StrollMode = game.stroll
	await _port(game, out, true)
	_hour(sim, 11)
	_arrive(game)
	var shape := RegionShape.of(sim.region)
	mode.enter(Vector2(shape.bay_x, shape.coast_z(shape.bay_x) - 1.0))
	var spot := Vector2.INF
	for r: int in range(1, 40):
		for i: int in 48:
			var p := mode.walker.at + Vector2.from_angle(i * TAU / 48.0) * r
			if spot == Vector2.INF and mode.walker.free_at(p) and Angling.spot(sim, p, 0.0) != INF and _opens(sim, p) and sim.roads.has_deck(sim.region.index(floori(p.x), floori(p.y))):
				mode.walker.at = p
				if mode._water() != INF:
					spot = p
	mode.walker.at = spot
	await go.call(Vector2.ZERO, false, 1.0)
	print("triangles offered ", mode.controls.offered())
	_save(out, "fish_offer")
	mode.act()
	var seen: Dictionary[int, bool] = {}
	for i: int in 900:
		var a := mode.angling
		if a.state == Angling.State.BITE and a.part > 0.4:
			if not seen.has(1):
				seen[1] = true
				await _frames(4)
				_save(out, "fish_bite")
			mode.act()
		if a.state == Angling.State.LIFT and a.part > 0.6 and not seen.has(2):
			seen[2] = true
			await _frames(2)
			_save(out, "fish_lift")
		if a.fish == 3 and a.state == Angling.State.WAIT and mode.tackle.gull >= 1.0:
			break
		mode.step(0.05)
		game.rig._process(0.05)
	await _frames(4)
	_save(out, "fish_gull")
	game.rig.yaw += 2.4
	await go.call(Vector2.ZERO, false, 0.6)
	await _frames(2)
	_save(out, "fish_front")
	game.rig.yaw += PI
	await go.call(Vector2(0, 1), false, 2.0)
	await _frames(3)
	_save(out, "fish_carry")
	mode.walker.start(Walk.centre(mode._store, sim.region.size) + Vector2(2.2, 1.0))
	game.rig.yaw = mode.walker.yaw + 0.5
	game.rig.walk_pitch = 0.25
	await go.call(Vector2.ZERO, false, 0.6)
	await _frames(3)
	_save(out, "fish_store")
	mode.act()
	await go.call(Vector2.ZERO, false, 0.6)
	await _frames(3)
	_save(out, "fish_given")
	print("triangles carry ", mode._store_name, " ", mode.angling.fish)


## A ship that sails a bend in the bay: its wake and the waves (wake, wake_galleon, wake_gale, ...).
func _wake(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var size := sim.region.size
	var shape := RegionShape.of(sim.region)
	var storm := part == "wake_gale"
	_hour(sim, 11)
	if storm:
		sim.weather.forced_gale = 1.0
	var boat := Boat.new()
	boat.id = 1
	boat.kind = StringName(part.trim_prefix("wake_")) if part.length() > 5 and not storm else &"cog"
	boat.name = "Złota Mewa"
	boat.phase = Boat.Phase.HELM
	boat.add_key(sim.tick, Vector2(shape.bay_x, size - 6.0), 0.0)
	sim.fleet.boats[1] = boat
	var at := Vector2(shape.bay_x - 26.0, size - 42.0)
	var yaw := 0.4
	await _frames(3)
	game.fleet_view.set_process(false)
	game.wakes.set_process(false)
	for i: int in 300:
		yaw += 0.05 * (0.02 if i < 90 else 0.34)
		at += Vector2(sin(yaw), cos(yaw)) * 5.0 * 0.05
		game.fleet_view.show_aboard(1, Vector4(at.x, at.y, yaw, 5.0), 1.0)
		game.wakes._process(0.05)
	var middle := sim.region.index(clampi(int(at.x), 0, size - 1), clampi(int(at.y), 0, size - 1))
	for d: Array in [[60.0, 60.0], [24.0, 34.0], [150.0, 20.0]]:
		_look(game, middle, d[0], d[1])
		for i: int in 8:
			game.fleet_view.show_aboard(1, Vector4(at.x, at.y, yaw, 5.0), 1.0)
			await process_frame
		_save(out, "wake_%d" % int(d[1]))
	print("triangles voxels ", game.wakes.left(), " wave ", Waves.height(at.x, at.y))


func _stroll(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var size := sim.region.size
	SoundSettings.file = "user://stroll_pictures.cfg"
	var mode: StrollMode = game.stroll
	mode.look = GovernorLook.new()
	mode.look.chosen = true
	mode.figure.dress(mode.look)
	sim.setup.free_building = true
	sim.stockpile.add(&"bread", 2000)
	# somebody who walks this way for so many seconds
	var go := func(stick: Vector2, run: bool, seconds: float) -> void:
		mode.controls.stick = stick
		mode.controls.run = run
		for i: int in roundi(seconds * 20.0):
			mode.controls.untouched = 0.0
			mode.step(0.05)
			game.rig._process(0.05)
		game.region_view.settle()
	if part.begins_with("stroll_crate"):
		sim.setup.free_building = true
		var shape := RegionShape.of(sim.region)
		var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
		while not sim.region.is_water(at.x, at.y + 1):
			at.y += 1
		sim.roads.build(at + Vector2i(-10, -1), at + Vector2i(9, 13), RoadSystem.Kind.QUAY_HIGH)
		var foot := at
		while sim.roads.has_deck(sim.region.index(foot.x, foot.y - 1)):
			foot.y -= 1
		sim.roads.build(foot + Vector2i(0, -1), foot + Vector2i(0, -14), RoadSystem.Kind.DIRT)
		while sim.harbour.ship == null or sim.harbour.ship.phase != Ship.Phase.MOORED:
			sim.step()
		while not sim.harbour.ship.unloading.is_empty() or sim.tick < sim.harbour.ship.moor_tick + 20:
			sim.step()
		print("triangles quay ", sim.letters.quay, " day ", sim.calendar.minute_of_day(sim.tick) / 60)
		_arrive(game)
		var pile := Walk.centre(sim.letters.porter_cell(), size)
		_look(game, sim.letters.pile_cell(), 30.0, 22.0)
		await _frames(30)
		_save(out, "crate_above")
		mode.enter(pile)
		game.rig.yaw = PI
		await go.call(Vector2.ZERO, false, 1.0)
		print("triangles offered ", mode.controls.offered())
		await _frames(3)
		_save(out, "crate_offer")
		mode.act()
		sim.step()
		game.rig.yaw = deg_to_rad(30.0)
		await go.call(Vector2(0, 1), false, 2.6)
		var shots := 0
		for i: int in 24:
			await go.call(Vector2(0.35 if i % 2 else -0.35, 1.0 if i % 8 < 4 else -1.0), false, 0.5)
			var g := mode.crate.gull
			if g.does == StowawayGull.Does.COME and g.since > 1.2 and shots == 0:
				shots = 1
				await _frames(3)
				_save(out, "crate_comes")
			if g.rides() and shots < 4 and (g.since > 1.5 and shots < 2 or g.up == 1.0):
				shots = maxi(shots, 1)
				game.rig.yaw = mode.walker.yaw + [0.0, 0.9, PI, 2.4][shots]
				await go.call(Vector2.ZERO, false, 0.6)
				await _frames(3)
				_save(out, "crate_ride_%d" % shots)
				shots += 1
		print("triangles crate ", sim.governor.crate_good, " ", sim.governor.crate_count, " ", mode._store_name)
		return
	if part.begins_with("stroll_helm"):
		var dressed := part.contains("_dressed")
		part = part.replace("_dressed", "")
		var whole := part.ends_with("_fleet")
		part = part.replace("_fleet", "_sea")
		var open_sea := part.ends_with("_sea")
		part = part.replace("_sea", "_aim")
		var targets := part.ends_with("_barrels")
		part = part.replace("_barrels", "_aim")
		var aims := part.ends_with("_aim")
		part = part.replace("_aim", "_war")
		var war := part.ends_with("_war")
		part = part.trim_suffix("_war")
		var kind: StringName = StringName(part.trim_prefix("stroll_helm_")) if part.length() > 11 else &"cog"
		sim.setup.free_building = true
		var shape := RegionShape.of(sim.region)
		var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
		while not sim.region.is_water(at.x, at.y + 1):
			at.y += 1
		sim.roads.build(at + Vector2i(-10, -1), at + Vector2i(9, 13), RoadSystem.Kind.QUAY_HIGH)
		var z := roundi(shape.coast_z(shape.bay_x + 17)) - 4
		sim.roads.build(Vector2i(roundi(shape.bay_x) + 17, z), Vector2i(roundi(shape.bay_x) + 21, mini(z + 40, size - 2)), RoadSystem.Kind.QUAY_HIGH)
		var boat := Boat.new()
		boat.id = 1
		boat.kind = kind
		boat.name = "Złota Mewa"
		boat.phase = Boat.Phase.REST
		if dressed:
			boat.dress = ShipDress.clean({"paint": "plum", "sails": "sun", "figure": "gull", "lantern": "palace", "pennant": "band", "carving": "sun_board"})
			boat.wish = boat.dress.duplicate()
		if war:
			boat.guns = sim.gunnery.guns_of(boat)
			boat.powder = 3
		boat.add_key(sim.tick - 100, Vector2(shape.bay_x, size - 6.0), 0.0)
		sim.fleet.boats[1] = boat
		_hour(sim, 10)
		for i: int in 800:
			sim.step()
			if boat.phase == Boat.Phase.MOORED:
				break
		_arrive(game)
		mode.enter(Walk.centre(sim.governor.helm.gangway(boat), size))
		await go.call(Vector2.ZERO, false, 1.0)
		await _frames(3)
		print("triangles offered ", mode.controls.offered())
		_save(out, "helm_offer")
		mode.act()
		if kind in [&"galleon", &"frigate", &"carrack", &"liner"]:
			# no quay on this little map is long enough: it starts in the bay
			boat.track.clear()
			boat.add_key(sim.tick, Vector2(shape.bay_x, size - 6.0), 0.0)
			boat.phase = Boat.Phase.HELM
			sim.governor.helm.aboard = 1
			mode.ship._asked_for = 1
		sim.apply_commands()
		for i: int in 300:
			mode.step(0.05)
			game.rig._process(0.05)
			sim.step()
			if mode.ship.state == HelmMode.State.STEERING:
				break
		var ship := mode.ship.helm
		var shots := 0
		if open_sea:
			if whole:
				await _whole_fleet(game, mode, out)
			else:
				await _open_sea(game, mode, out)
			return
		for i: int in 1100:
			# towards the nearest crate, as a player would
			var goal := Vector2(shape.bay_x, size + 30.0)
			for c: Array in sim.governor.helm.drifting().values():
				if (c[0] as Vector2).distance_to(ship.at) < goal.distance_to(ship.at):
					goal = c[0]
			var off := wrapf(atan2(goal.x - ship.at.x, goal.y - ship.at.y) - ship.yaw, -PI, PI)
			mode.controls.stick = Vector2(clampf(-off * 2.0, -1, 1), 0)
			mode.controls.sails = 0.8 if absf(off) < 1.2 else 0.3
			mode.controls.untouched = 9.0
			mode.step(0.05)
			game.rig._process(0.05)
			if i % 6 == 0:
				sim.step()
			if shots == 0 and (i == 30 if aims else goal.distance_to(ship.at) < 17.0):
				shots = -1
				mode.controls._note_left = 0.0
				mode.controls.task(mode.controls._task, mode.controls._arrow)
				await _frames(2)
				_save(out, "helm_crate")
				if war:
					if aims:
						mode.controls.stick = Vector2.ZERO
						mode.controls.sails = 0.5
						if kind == &"gunboat":
							await _big_bang(game, mode, out)
							return
						if targets:
							await _barrels(game, mode, out)
							return
						for view: int in 3:
							# near, over the other side, far, and then the balls
							game.rig.yaw = ship.yaw + PI + (-PI * 0.5 if (view == 1) == (kind == &"brig") else PI * 0.5 - 0.15)
							game.rig.walk_pitch = 0.3 if view == 0 else 0.19
							for k: int in 40:
								mode.controls.untouched = 0.0
								mode.step(0.05)
								game.rig._process(0.05)
							await _frames(3)
							_save(out, "aim_%d" % view)
							if view < 2:
								continue
							mode.ship.fire()
							sim.apply_commands()
							var ticks := 0
							for until: int in [5, 9, 13, 17]:
								while ticks < until:
									sim.step()
									mode.controls.untouched = 0.0
									mode.step(0.05)
									game.rig._process(0.05)
									ticks += 1
								await _frames(3)
								_save(out, "aim_fire_%02d" % until)
						# and where nobody loads a ball
						for turn: int in 2:
							ship.yaw = PI * 0.5  # its left side to the land
							ship.speed = 0.0
							game.rig.yaw = 0.2 - turn * 0.4
							game.rig.walk_pitch = 0.07
							for k: int in 60:
								mode.controls.untouched = 0.0
								mode.step(0.05)
								game.rig._process(0.05)
							if mode.ship.side and not mode.ship.free:
								await _frames(3)
								_save(out, "aim_not_there")
								break
						return
					for shot: int in 2:
						if shot == 0:
							mode.ship.fire()
							sim.apply_commands()
						for k: int in 13 if shot == 0 else 8:
							mode.step(0.05)
							game.rig._process(0.05)
							sim.step()
						await _frames(3)
						_save(out, "helm_fire_%d" % shot)
					return
			if sim.governor.helm.fished == 1 and not aims:
				if sim.governor.helm.fished == 1 and not aims:
					shots = 1
				await _frames(2)
				_save(out, "helm_sea_%d" % i)
				print("triangles at ", ship.at, " speed ", ship.speed, " sail ", ship.sail, " fished ", sim.governor.helm.fished)
				if shots == 1:
					break
		mode.controls.stick = Vector2.ZERO
		if kind == &"yacht":
			await _yacht_trip(game, mode, out)
			return
		game.rig.yaw = ship.yaw + 0.6
		game.rig.walk_distance = 13.0
		game.rig.distance = 13.0
		game.rig.walk_pitch = 0.2
		await go.call(Vector2.ZERO, false, 0.8)
		await _frames(3)
		_save(out, "helm_face")
		return
	if part == "stroll_chop":
		var b: Building = sim.buildings.buildings[_place_apart(sim, &"woodcutter")]
		_clear_around(game, sim.region.index(floori(b.middle().x), floori(b.middle().y)), 14.0)
		_hour(sim, 11)
		_arrive(game)
		_look(game, sim.region.index(floori(b.middle().x), floori(b.middle().y)), -28.0, 16.0)
		await _frames(40)
		_save(out, "chop_above")
		var p := ChoppingView.stands(b)[0]
		mode.enter(Vector2(p.x, p.z) + Vector2(0.2, 0.5))
		await go.call(Vector2.ZERO, false, 1.5)
		print("triangles offered ", mode.controls.offered())
		await _frames(3)
		_save(out, "chop_offer")
		mode.act()
		var seen: Dictionary[int, bool] = {}
		for i: int in 900:
			var c := mode.chopping
			if c.state == Chopping.State.AIM and c.would() == Chopping.Hit.CLEAN:
				if not seen.has(1):
					seen[1] = true
					await _frames(3)
					_save(out, "chop_aim")
				mode.act()
			elif not c.busy() and mode._hut:
				if c.wood == 3:
					break
				mode.act()
				sim.step()
			if c.state == Chopping.State.SPLIT and c.part > 0.25 and not seen.has(2):
				seen[2] = true
				await _frames(3)
				_save(out, "chop_split")
			mode.step(0.04)
			game.rig._process(0.04)
		await _frames(3)
		_save(out, "chop_heap")
		mode.get_up()
		game.rig.yaw = mode.walker.yaw + 0.6
		await go.call(Vector2.ZERO, false, 0.8)
		await _frames(3)
		_save(out, "chop_carry")
		print("triangles wood ", mode.chopping.wood, " ", mode._store_name)
		return
	if part.begins_with("stroll_smith"):
		# part: stroll_smith<kind> (0 hook, 1 shoe, 2 axe, 3 sword), with _night: in the evening, with _flip: mirrored
		var forge: Building = sim.buildings.buildings[_place_apart(sim, &"forge", part.ends_with("_flip"))]
		sim.stockpile.add(&"iron", 9)
		_hour(sim, 21 if part.ends_with("_night") else 11)
		_arrive(game)
		game._message_left = 0.0
		game._message.hide()
		var a := BuildingModels.within(forge, Transform3D(Basis.IDENTITY, ForgeModels.ANVIL + Vector3(0.6, 0, 1.2))).origin
		mode.enter(Vector2(a.x, a.z))
		await go.call(Vector2.ZERO, false, 1.5)
		await _frames(3)
		_save(out, "a_offer")
		print("offered ", mode.controls.offered())
		mode.act()
		await go.call(Vector2.ZERO, false, 4.0)
		await _frames(3)
		_save(out, "b_choose")
		var w := mode.smith.work
		mode.smith._start(int(part.substr(12, 1)))
		var taken: Dictionary[String, bool] = {}
		var held := 0.0
		for i: int in 9000:
			var shot := ""
			if w.stage == Smithing.Stage.FIRE:
				if w.air >= 1.0:
					mode.act()
				if w.pull > 0.4 and w.pull < 0.5 and w.heat > 700.0:
					shot = "c_fire"
				if w.heat > (800.0 if w.shaped() else 1150.0):
					mode.smith.next()
			elif w.stage == Smithing.Stage.ANVIL:
				if w.shaped():
					shot = "g_shaped"
					if w.heat < 880.0:
						mode.smith.next()
				elif w.softness() < 0.2:
					mode.smith.next()
				elif not w.held and w.falling <= 0.0 and w.resting <= 0.0:
					if w.blows % 3 == 1 and mode.smith.panel.spots.size() > 2:
						# a finger on one of the dots
						var spot: Vector2 = mode.smith.panel.spots[2][0]
						mode.controls._down(3, spot)
						if not w.held or mode.smith.panel.aim.distance_to(spot) > 40.0 and mode.smith.panel.aim != Vector2.INF:
							print("the finger missed ", w.held, spot, mode.smith.panel.aim)
						mode.controls._up(3, spot, false)
						taken["finger"] = true
					else:
						mode.act()
					held = 0.0
				elif w.held:
					held += 0.02
					if held > 0.4:
						shot = "d_part%d_up" % w.piece.part
						mode.smith.let_up()
				elif w.resting > 0.08 and w.blows % 4 == 2:
					shot = "e_part%d_hit" % w.piece.part
			elif w.stage == Smithing.Stage.WATER:
				if w.sunk > 0.7:
					shot = "h_water"
			elif w.stage == Smithing.Stage.WHEEL:
				if not taken.has("i_wheel_rest") and w.touches < 0.0:
					shot = "i_wheel_rest"
				elif w.touches < 0.0:
					mode.act()
				elif w.piece.shine() > 0.45:
					shot = "j_wheel"
			else:
				if mode.smith._shown > 1.4:
					shot = "k_shown"
					if taken.has("k_shown"):
						break
			mode.step(0.02)
			game.rig._process(0.02)
			if i % 15 == 0 and w.stage != Smithing.Stage.SHOWN:
				sim.step()
			if shot != "" and not taken.has(shot):
				taken[shot] = true
				await _frames(2)
				_save(out, shot)
		print("finger ", taken.has("finger"), " marks ", w.marks(), " blows ", w.blows)
		sim.step()
		mode.act()
		await go.call(Vector2.ZERO, false, 1.5)
		await _frames(3)
		_save(out, "l_carried")
		mode.leave()
		game.region_view.settle()
		_look(game, sim.region.index(floori(forge.middle().x), floori(forge.middle().y)), 25.0, 14.0)
		await _frames(10)
		_save(out, "m_wall")
		sim.governor.smith.best = {0: 50, 1: 70, 2: 90, 3: 95}
		_look(game, sim.region.index(floori(forge.middle().x), floori(forge.middle().y)), 62.0, 9.0)
		await _frames(10)
		_save(out, "n_wall")
		return
	if part.begins_with("stroll_potter"):
		# part: stroll_potter<kind> (0 bowl, 1 jug, 2 vase, 3 own), with _night: in the evening, with _flip: mirrored
		sim.gifts.land = &"lakes"
		var works: Building = sim.buildings.buildings[_place_apart(sim, &"pottery", part.ends_with("_flip"))]
		sim.stockpile.add(&"clay", 9)
		for k: int in 4:
			if k != int(part.substr(13, 1)):
				var old := ThrownPot.new(k, k < 3)
				old.stamp(12, 12, ThrownPot.SHIP, 1 + k)
				sim.governor.potter.best[k] = 70
				sim.governor.potter.looks[k] = old.to_dict()
				sim.governor.potter.version += 1
		_hour(sim, 21 if part.ends_with("_night") else 11)
		_arrive(game)
		game._message_left = 0.0
		game._message.hide()
		var a := BuildingModels.within(works, Transform3D(Basis.IDENTITY, PotteryModels.WHEEL + Vector3(0.3, 0, 1.5))).origin
		mode.enter(Vector2(a.x, a.z))
		await go.call(Vector2.ZERO, false, 1.5)
		await _frames(3)
		_save(out, "a_offer")
		print("offered ", mode.controls.offered())
		mode.act()
		await go.call(Vector2.ZERO, false, 4.0)
		await _frames(3)
		_save(out, "b_choose")
		var craft: PotterWork = mode.potter
		var w := craft.work
		var kind := int(part.substr(13, 1))
		craft._start(kind)
		var pass_ := func(seconds: float, shot: String) -> void:
			for i: int in ceili(seconds / 0.02):
				mode.step(0.02)
				game.rig._process(0.02)
				if i % 15 == 0 and w.stage != Throwing.Stage.SHOWN:
					sim.step()
			if shot != "":
				await _frames(2)
				_save(out, shot)
		## A finger on the screen, from one place beside the wheel to another.
		var to_screen := func(p: Vector2, ahead: float) -> Vector2:
			var axis := craft._frame(PotterWork.WHEEL, 0.0).origin
			var front := craft._front()
			return game.rig.camera.unproject_position(axis + front * ahead + front.cross(Vector3.UP) * -p.x + Vector3(0, p.y, 0)) * craft.panel.size / root.get_visible_rect().size
		var drag := func(from: Vector2, to: Vector2, seconds: float, shot: String, ahead := 0.0) -> void:
			mode.controls._down(3, to_screen.call(from, ahead))
			var n := ceili(seconds / 0.02)
			for i: int in n:
				mode.controls._drag(3, to_screen.call(from.lerp(to, minf(i * 1.3 / n, 1.0)), ahead))
				await pass_.call(0.02, shot if i == roundi(n * 0.7) else "")
			mode.controls._up(3, to_screen.call(to, ahead), false)
		await pass_.call(1.5, "c_lump")
		await drag.call(Vector2(0.08, 0.06), Vector2(0.08, 0.06), 4.5, "d_centre")
		print("stage ", w.stage, " askew ", w.askew)
		var pot := w.pot
		for n: int in 7:
			if w.wet < 0.5:
				mode.act()
			var high := ThrownPot.HIGH[kind] if kind < 3 else 0.3
			var wide := func(t: float) -> float: return ThrownPot.goal(kind, t) if kind < 3 else 0.09 + 0.035 * sin(t * 18.0)
			await drag.call(Vector2(pot.radius(1.0), pot.high), Vector2(wide.call(1.0), high), 1.3, "e_rim%d" % n if n < 2 else "")
			for k: int in 6:
				var t := 0.08 + 0.16 * k
				await drag.call(Vector2(pot.radius(t), pot.high * t), Vector2(wide.call(t), pot.high * t), 0.5, "f_wall%d" % n if k == 3 and n in [1, 4] else "")
		print("like ", pot.likeness(), " slumps ", w.slumps, " high ", pot.high)
		await pass_.call(0.1, "g_formed")
		mode.controls.moved_on.emit()
		await pass_.call(1.5, "h_paint")
		for band: Array in [[2, 0.12], [2, 0.16], [1, 0.9], [4, 0.86]]:
			w.colour = band[0]
			var y: float = pot.high * band[1]
			await drag.call(Vector2(0, y), Vector2(0, y), 4.6, "i_brush%d" % band[0], pot.radius(band[1]))
		for s: int in 3:
			w.tool = (Throwing.Tool.SHIP if s != 1 else Throwing.Tool.GULL) as Throwing.Tool
			w.colour = 1 + s
			await drag.call(Vector2(0, pot.high * 0.5), Vector2(0, pot.high * 0.5), 0.1, "", pot.radius(0.5))
			await pass_.call(1.4, "j_stamp%d" % s)
		print("painted ", pot.painted())
		w.tool = Throwing.Tool.BRUSH
		mode.controls.moved_on.emit()
		await pass_.call(1.5, "k_kiln")
		for i: int in 200:
			if w.baked >= Throwing.BAKES:
				break
			if w.fuel < 0.42 and w.heat < 960.0:
				mode.act()
			await pass_.call(0.2, "l_bakes" if i == 30 else "")
		await pass_.call(0.1, "m_ready")
		mode.act()
		await pass_.call(0.4, "n_glows")
		await pass_.call(3.5, "o_shown")
		print("marks ", w.marks(), " ", w.all_marks())
		sim.step()
		mode.act()
		await go.call(Vector2.ZERO, false, 1.5)
		await _frames(3)
		_save(out, "p_carried")
		for c: PotBench in mode.citizens.get_parent().get_children().filter(func(n: Node) -> bool: return n is PotBench):
			c.refresh()
		var b := BuildingModels.within(works, Transform3D(Basis.IDENTITY, Vector3(PotBench.AT.get_center().x, 0.6, PotBench.AT.end.y))).origin
		var f := BuildingModels.within(works, Transform3D(Basis.IDENTITY, Vector3(PotBench.AT.get_center().x + 0.3, 1.7, PotBench.AT.end.y + 2.0))).origin
		game.rig.set_process(false)
		game.rig.camera.look_at_from_position(f, b)
		await _frames(3)
		_save(out, "q_bench")
		game.rig.camera.look_at_from_position(f + (f - b) * 2.2 + Vector3(0, 2.0, 0), b)
		await _frames(3)
		_save(out, "r_wide")
		return
	if part == "stroll_oven":
		# the baker at the oven: in with it, baking, out again
		var bakery: Building = sim.buildings.buildings[_place_apart(sim, &"bakery")]
		sim.stockpile.add(&"flour", 30)
		bakery.input[&"flour"] = 12
		_hour(sim, 9)
		_arrive(game)
		game.build_tool.selected.emit(bakery.id)
		var def := sim.building_defs[bakery.def_id]
		game.rig.set_process(false)
		for i: int in 240:
			bakery.input[&"flour"] = 12
			sim.step()
			if i % 8 == 0:
				await _frames(1)
		for p: float in [0.55, 0.57, 0.7, 0.82, 0.86] as Array[float]:
			for i: int in 3000:
				var now := ProductionSystem.smooth_progress(bakery, def, 0.0)
				if now >= p and now < p + 0.03 and bakery.status == ProductionSystem.Status.WORKING:
					break
				bakery.input[&"flour"] = 12
				bakery.output.clear()
				sim.step()
			var to := BuildingModels.within(bakery, Transform3D(Basis.IDENTITY, Vector3(0.7, 1.1, -1.55))).origin
			game.rig.camera.look_at_from_position(BuildingModels.within(bakery, Transform3D(Basis.IDENTITY, Vector3(-1.3, 2.7, 0.3))).origin, to)
			await _frames(25)
			_save(out, "p%d" % roundi(p * 100.0))
		return
	if part.begins_with("stroll_baker"):
		# part: stroll_baker<kind> (0 loaf, 1 braid, 2 pretzel, 3 own), with _night: in the evening, with _flip: mirrored
		var works: Building = sim.buildings.buildings[_place_apart(sim, &"bakery", part.ends_with("_flip"))]
		sim.stockpile.add(&"flour", 9)
		var anchor: Array[PackedVector2Array] = load("res://tools/make_bread_icons.gd").anchor()
		for k: int in 4:
			if k != int(part.substr(12, 1)):
				var old := BakedLoaf.new(k, k < 3)
				if k == 3:
					old.brown = Vector2.ONE
					for line: PackedVector2Array in anchor:
						old.begin_stroke()
						for p: Vector2 in line:
							old.extend(p)
				sim.governor.baker.best[k] = 70
				sim.governor.baker.looks[k] = old.to_dict()
				sim.governor.baker.version += 1
		_hour(sim, 21 if part.ends_with("_night") else 11)
		_arrive(game)
		game._message_left = 0.0
		game._message.hide()
		var a := BuildingModels.within(works, Transform3D(Basis.IDENTITY, Vector3(-0.6, 0, 4.6))).origin
		mode.enter(Vector2(a.x, a.z))
		await go.call(Vector2.ZERO, false, 1.5)
		await _frames(3)
		_save(out, "a_offer")
		print("offered ", mode.controls.offered())
		mode.act()
		await go.call(Vector2.ZERO, false, 2.0)
		await _frames(3)
		_save(out, "b_choose")
		var craft := mode.bakes
		var w := craft.work
		var kind := int(part.substr(12, 1))
		craft._start(kind)
		var pass_ := func(seconds: float, shot: String) -> void:
			for i: int in ceili(seconds / 0.02):
				mode.step(0.02)
				game.rig._process(0.02)
				if i % 15 == 0 and w.stage != Baking.Stage.SHOWN:
					sim.step()
			if shot != "":
				await _frames(2)
				_save(out, shot)
		## A finger on the screen along a line on the table.
		var along := func(line: PackedVector2Array, each: float, high: float, shot: String) -> void:
			mode.controls._down(3, craft.on_screen(line[0], high))
			for i: int in line.size():
				mode.controls._drag(3, craft.on_screen(line[i], high))
				@warning_ignore("integer_division")
				await pass_.call(each, shot if i == line.size() * 2 / 3 else "")
			mode.controls._up(3, craft.on_screen(line[-1], high), false)
		await pass_.call(1.2, "c_lump")
		for n: int in 12:
			if w.sticks > 0.6:
				mode.act()
			await along.call(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(n * 2.2) * 0.07, Vector2.from_angle(n * 2.2) * 0.13]), 0.16, 0.07, "d_knead%d" % n if n in [0, 1, 2, 8] else "")
			await pass_.call(0.2, "")
		print("smooth ", w.smooth, " sticks ", w.sticks)
		mode.controls.moved_on.emit()
		await pass_.call(2.0, "e_rises")
		while w.size < 1.85:
			await pass_.call(0.2, "")
		await pass_.call(0.02, "f_risen")
		mode.act()
		await pass_.call(1.2, "g_lines")
		var lines := BakedLoaf.goals(kind) if kind < 3 else anchor
		for i: int in lines.size():
			var wobbly := PackedVector2Array()
			for p: Vector2 in lines[i]:
				wobbly.append(p + Vector2(0.004 * sin(p.y * 60.0), 0.004 * sin(p.x * 50.0)))
			await along.call(wobbly, 0.06, w.loaf.surface(Vector2.ZERO) if kind == 0 else BakedLoaf.THICK, "h_shape%d" % i)
		print("strokes ", w.loaf.strokes.size(), " like ", w.loaf.likeness())
		await pass_.call(0.5, "i_shaped")
		mode.controls.moved_on.emit()
		await pass_.call(1.0, "")
		w.what = [2, 0, 1, 0][kind]
		await along.call(PackedVector2Array([Vector2(-0.15, 0), Vector2(-0.07, 0.03), Vector2(0, 0), Vector2(0.07, 0.03), Vector2(0.15, 0)]), 0.5, 0.05, "j_strewn")
		mode.controls.moved_on.emit()
		await pass_.call(0.5, "k_into")
		while maxf(w.loaf.brown.x, w.loaf.brown.y) < 0.68:
			await pass_.call(0.1, "")
		await pass_.call(0.02, "l_half")
		mode.act()
		await pass_.call(0.25, "m_turns")
		while minf(w.loaf.brown.x, w.loaf.brown.y) < 0.95:
			await pass_.call(0.1, "")
		await pass_.call(0.02, "n_golden")
		mode.controls.moved_on.emit()
		await pass_.call(1.5, "o_shown")
		print("marks ", w.marks(), " ", w.all_marks())
		sim.step()
		mode.act()
		await go.call(Vector2.ZERO, false, 1.5)
		await _frames(3)
		_save(out, "p_carried")
		for c: LoafStall in mode.citizens.get_parent().get_children().filter(func(n: Node) -> bool: return n is LoafStall):
			c.refresh()
		var b := BuildingModels.within(works, Transform3D(Basis.IDENTITY, LoafStall.AT)).origin
		var f := BuildingModels.within(works, Transform3D(Basis.IDENTITY, LoafStall.AT + Vector3(-0.4, 1.5, 2.0))).origin
		game.rig.set_process(false)
		game.rig.camera.look_at_from_position(f, b)
		await _frames(3)
		_save(out, "q_stall")
		game.rig.camera.look_at_from_position(f + (f - b) * 2.2 + Vector3(0, 2.0, 0), b)
		await _frames(3)
		_save(out, "r_wide")
		return
	if part.begins_with("stroll_lumber"):
		# part: stroll_lumber (leafy) or stroll_lumber_fir
		var hut: Building = sim.buildings.buildings[_place_apart(sim, &"woodcutter")]
		_hour(sim, 11)
		_arrive(game)
		game._message_left = 0.0
		var wanted := RegionMap.TREE_CONIFER if part.ends_with("fir") else RegionMap.TREE_LEAFY
		var cells := Array(sim.region.tree_cells).filter(func(c: int) -> bool: return sim.region.kind_of(c) == wanted and sim.region.terrain[c] == RegionMap.FOREST and sim.region.has_tree(c))
		cells.sort_custom(func(a: int, c: int) -> bool: return Walk.centre(a, sim.region.size).distance_to(hut.middle()) < Walk.centre(c, sim.region.size).distance_to(hut.middle()))
		var tree := -1
		for c: int in cells:
			if mode.on:
				mode.walker.start(Walk.centre(c, sim.region.size) + Vector2(0.9, 0.9))
			else:
				mode.enter(Walk.centre(c, sim.region.size) + Vector2(0.9, 0.9))
			tree = mode.trees.tree()
			if tree >= 0:
				break
		await go.call(Vector2.ZERO, false, 1.2)
		await _frames(3)
		_save(out, "a_offer")
		print("offered ", mode.controls.offered(), " tree ", tree)
		mode.act()
		sim.step()
		var seen: Dictionary[String, bool] = {}
		for i: int in 1500:
			var l := mode.trees.work
			if not mode.trees.on():
				break
			var shot := ""
			if l.state == Lumbering.State.AIM and l.would() == Chopping.Hit.CLEAN and mode.walker.speed == 0.0:
				shot = "b_aim" if l.stage == Lumbering.Stage.STANDS else "g_cut"
				if l.stage == Lumbering.Stage.STANDS and l.damage > 5:
					shot = "c_notch"
				if not seen.has(shot):
					seen[shot] = true
					await _frames(3)
					_save(out, shot)
				mode.act()
			elif l.state == Lumbering.State.FALL:
				shot = "d_falls" if l.part > 0.45 and l.part < 0.62 else "e_down" if l.part > 0.8 else ""
			elif l.state == Lumbering.State.LIMB and mode.walker.speed == 0.0:
				if l.gone >= 2:
					shot = "f_limbs"
				mode.act()
			if i % 8 == 0:
				sim.step()
			mode.step(0.04)
			game.rig._process(0.04)
			if shot != "" and not seen.has(shot):
				seen[shot] = true
				await _frames(3)
				_save(out, shot)
		await go.call(Vector2.ZERO, false, 0.5)
		await _frames(3)
		_save(out, "h_logs")
		print("offered ", mode.controls.offered(), " trunks ", sim.governor.trunks)
		mode.act()
		sim.step()
		await go.call(Vector2(0, 1), false, 1.0)
		await _frames(3)
		_save(out, "i_carry")
		var p := ChoppingView.stands(hut)[0]
		mode.walker.start(Vector2(p.x, p.z) + Vector2(0.2, 0.5))
		await go.call(Vector2.ZERO, false, 0.6)
		print("offered ", mode.controls.offered(), " logs ", sim.governor.logs)
		mode.act()
		sim.step()
		await go.call(Vector2.ZERO, false, 1.0)
		await _frames(3)
		_save(out, "j_laid")
		print("offered ", mode.controls.offered(), " laid ", sim.governor.laid)
		mode.act()
		for i: int in 900:
			var c := mode.chopping
			if c.state == Chopping.State.AIM and c.would() == Chopping.Hit.CLEAN:
				mode.act()
			elif not c.busy() and mode._hut:
				if c.wood >= 4:
					break
				mode.act()
			if i % 6 == 0:
				sim.step()
			if c.state == Chopping.State.SPLIT and c.part > 0.5 and not seen.has("k"):
				seen["k"] = true
				await _frames(3)
				_save(out, "k_split")
			mode.step(0.04)
			game.rig._process(0.04)
		await _frames(3)
		_save(out, "l_heap")
		return
	if part == "stroll_tail":
		_hour(sim, 11)
		for i: int in 4:
			var c: Citizen = sim.population.citizens.values()[i]
			c.stage = Citizen.Stage.CHILD
			c.birth_tick = sim.tick - 8 * GameCalendar.MINUTES_PER_DAY
			c.act = Citizen.Act.STROLL
			c.walk = null
			c.cell = sim.routine.camp()
			c.until_tick = sim.tick + 400
		_arrive(game)
		var from := Walk.centre(sim.routine.camp(), size)
		mode.enter(from + Vector2(3, 3))
		var k := 0
		for i: int in 4:
			var c: Citizen = sim.population.citizens.values()[i]
			while not mode.walker.free_at(from + Vector2.from_angle(k * 0.7) * 4.0):
				k += 1
			var p := from + Vector2.from_angle(k * 0.7) * 4.0
			c.cell = sim.region.index(floori(p.x), floori(p.y))
			k += 1
		game.runner.clock.set_paused(true)
		mode.tail._time = 1000.0
		for i: int in 12:
			await go.call(Vector2(0.25, 1), false, 0.7)
			await _frames(2)
			if mode.tail.followers.size() < 4:
				for c: Citizen in sim.population.citizens.values().slice(0, 4):
					var at := mode._place_of(c.id)
					if not mode.tail.has(c.id) and mode.walker.free_at(at):
						mode.tail.join(c.id, at)
		print("triangles tail ", mode.tail.followers.size())
		_save(out, "tail_1")
		game.rig.yaw += 1.2
		await go.call(Vector2(-0.9, 0.4), false, 1.5)
		await _frames(3)
		_save(out, "tail_2")
		return
	if part == "stroll_bench":
		await _in_park(game, out, "park_quick")
		var cell: int = sim.park.benches.keys()[0]
		var seat := mode._place_on(cell, 0)
		mode.enter(Vector2(seat.origin.x, seat.origin.z) + Vector2(seat.basis.z.x, seat.basis.z.z))
		await go.call(Vector2.ZERO, false, 0.5)
		print("triangles bench ", mode.controls.offered(), " ", mode.walker.at, seat.origin)
		_save(out, "bench_offer")
		mode.act()
		game.rig.yaw = atan2(seat.basis.z.x, seat.basis.z.z) + 0.5
		await go.call(Vector2.ZERO, false, 0.8)
		await _frames(10)
		_save(out, "bench_sits")
		return
	if part == "stroll_fish":
		await _stroll_fish(game, out, go)
		return
	if part.begins_with("stroll_port"):
		await _port(game, out, true)
		_hour(sim, 21 if part.ends_with("_night") else 11)
		_arrive(game)
		var shape := RegionShape.of(sim.region)
		var at := Vector2(shape.bay_x, shape.coast_z(shape.bay_x) - 1.0)
		game.rig.yaw = deg_to_rad(20.0)
		mode.enter(at)
		await go.call(Vector2.ZERO, false, 2.0)
		if part.ends_with("_night"):
			mode.rig.walk_pitch = 0.02
			for i: int in 3:
				game.rig.yaw = deg_to_rad(150.0 + i * 100.0)
				await go.call(Vector2(0, 1), false, 1.5)
				await _frames(20)
				_save(out, "night_%d" % i)
			return
		await _frames(30)
		_save(out, "quay_in")
		game.rig.yaw = PI
		await go.call(Vector2(0, 1), false, 3.0)
		await _frames(12)
		_save(out, "quay_walk")
		await go.call(Vector2(0.3, 1), true, 2.0)
		await _frames(12)
		_save(out, "quay_run")
		game.rig.yaw = deg_to_rad(-60.0)
		await go.call(Vector2.ZERO, false, 1.0)
		mode.wave()
		await _frames(25)
		_save(out, "quay_wave")
		return
	if part == "stroll_wood":
		_hour(sim, 11)
		var wood := -1
		var most := 0
		var camp := Vector2i(Walk.centre(sim.routine.camp(), size))
		for i: int in 3600:
			var c := (camp + Vector2i(i % 60 - 30, i / 60 - 30) * 2).clamp(Vector2i.ONE * 14, Vector2i.ONE * (size - 14))
			var n := 0
			for d: int in 121:
				var p := c + Vector2i(d % 11 - 5, d / 11 - 5)
				n += 1 if sim.region.in_bounds(p.x, p.y) and sim.region.has_tree(sim.region.index(p.x, p.y)) else 0
			if n > most and n < 26:
				most = n
				wood = sim.region.index(c.x, c.y)
		game.rig.yaw = 0.6
		mode.enter(Walk.centre(wood, size))
		await go.call(Vector2.ZERO, false, 2.0)
		await _frames(20)
		_save(out, "wood_1")
		for i: int in 4:
			await go.call(Vector2(0.2 * (i % 2), 1), i == 3, 1.7)
			await _frames(10)
			_save(out, "wood_%d" % (i + 2))
			print("triangles at ", mode.walker.at, " walked ", mode.walker.walked)
		return
	for id: StringName in [&"house_small", &"house_medium", &"bakery", &"house_small", &"sawmill", &"house_medium"]:
		_place_apart(sim, id)
	_hour(sim, 6)
	_hour(sim, 13)
	if part == "stroll_ui":
		_arrive(game)
		_look(game, sim.routine.camp(), 20.0, 40.0)
		await _frames(20)
		_save(out, "ui_before")
		mode.look.chosen = false
		mode.enter(Walk.centre(sim.routine.camp(), size))
		await go.call(Vector2.ZERO, false, 2.5)
		await _frames(30)
		_save(out, "ui_wardrobe")
		mode.look.female = true
		mode.look.coat = 2
		mode.look.hat = 4
		mode.look.hair = 3
		mode.look.style = 2
		mode.look.feather = 1
		mode.panel._changed()
		await _frames(20)
		_save(out, "ui_wardrobe_lady")
		mode.panel.close()
		await go.call(Vector2(0.4, 0.9), true, 2.0)
		await _frames(20)
		_save(out, "ui_walk")
		return
	_arrive(game)
	game.rig.yaw = deg_to_rad(20.0)
	var where := Walk.centre(sim.routine.camp(), size)
	for c: Citizen in sim.population.citizens.values():
		if c.outside() and c.walk == null and c.act == Citizen.Act.STROLL:
			where = Walk.centre(c.cell, size) + Vector2(1.5, 3.0)
	mode.enter(where)
	await go.call(Vector2.ZERO, false, 2.0)
	await _frames(20)
	_save(out, "village_1")
	mode.wave()
	await _frames(45)
	_save(out, "village_wave")
	for i: int in 5:
		game.rig.yaw += 1.1
		await go.call(Vector2(0, 1), i % 2 == 1, 1.6)
		await _frames(15)
		_save(out, "village_%d" % (i + 2))


func _in_park(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var size := sim.region.size
	var camp := Walk.centre(sim.routine.camp(), size)
	var best := Vector2i.ZERO
	var most := -INF
	for i: int in 900:
		var at := Vector2i(camp) + Vector2i((i % 30 - 15) * 2, (i / 30 - 15) * 2)
		var worth := -0.6 * (Vector2(at) + Vector2(6, 5)).distance_to(camp)
		for cell: int in FieldPlan.rect_cells(Rect2i(at, Vector2i(12, 10)), size):
			worth += float(sim.forestry.fits(cell) == "")
		if worth > most:
			most = worth
			best = at
	var area := FieldPlan.rect_cells(Rect2i(best, Vector2i(12, 10)), size)
	sim.forestry.order(Forestry.Kind.PLANT, area)
	for cell: int in sim.forestry.plant.keys():
		if hash(cell) % 2:
			sim.forestry.plant.erase(cell)
			continue
		sim.forestry._put_in(cell)
		sim.forestry._grown(cell)
	var middle := sim.region.index(best.x + 6, best.y + 5)
	_hour(sim, 11)
	_look(game, middle, 30.0, 24.0)
	game.build_bar.open(BuildBar.WOODS_GROUP)
	await _frames(20)
	_save(out, "cards")
	game.forest_tool.start(ForestTool.PARK)
	game.forest_tool.draw_stroke([best, best + Vector2i(11, 9)] as Array[Vector2i])
	await _frames(20)
	_save(out, "drawing")
	game.forest_tool.confirm()
	game.forest_tool.cancel()
	game.build_bar.close()
	await _frames(20)
	_save(out, "made")
	print("triangles benches ", sim.park.benches.size())
	if part == "park_quick":
		return
	var shots := 0
	for i: int in 900:
		sim.step()
		if i % 3 or shots > 2:
			continue
		for id: int in sim.park.visitors:
			var c := sim.population.citizens[id]
			if sim.park.seat_of(c) >= 0 and c.until_tick > sim.tick + 12:
				await _frames(15)
				var seat := ForestryView.bench_at(sim.region, c.cell, sim.park.benches[c.cell])
				_look_near(game, seat.origin + Vector3(0, 0.6, 0), rad_to_deg(atan2(seat.basis.z.x, seat.basis.z.z)) + 25.0, 6.5)
				await _frames(12)
				shots += 1
				_save(out, "bench_%d" % shots)
				for k: int in 25:
					sim.step()
				break
	print("triangles shots ", shots)


## Woods the player ordered: forest_mark (drawing, cards), forest_fell (people at work), forest_plant (planting and growing).
func _forest(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var size := sim.region.size
	var camp := Walk.centre(sim.routine.camp(), size)
	var plant := part.ends_with("plant")
	var best := Vector2i.ZERO
	var most := -INF
	for i: int in 900:
		var at := Vector2i(camp) + Vector2i((i % 30 - 15) * 4, (i / 30 - 15) * 4)
		var worth := -0.15 * Vector2(at).distance_to(camp)
		for cell: int in FieldPlan.rect_cells(Rect2i(at, Vector2i(12, 10)), size):
			worth += float(sim.forestry.fits(cell) == "" if plant else sim.region.has_tree(cell))
		if worth > most:
			most = worth
			best = at
	var middle := sim.region.index(best.x + 6, best.y + 5)
	var tool: ForestTool = game.forest_tool
	_hour(sim, 8)
	_look(game, middle, 30.0, 28.0)
	if part.ends_with("mark"):
		game.build_bar.open(BuildBar.WOODS_GROUP)
		await _frames(20)
		_save(out, "cards")
	if part.ends_with("fell"):
		# only a grove, so that one sees the people
		var others := PackedInt32Array()
		for cell: int in FieldPlan.rect_cells(Rect2i(best - Vector2i(25, 25), Vector2i(62, 60)), size):
			if not Rect2i(best, Vector2i(12, 10)).has_point(Vector2i(cell % size, cell / size)) or cell % size % 5 or hash(cell) % 2:
				others.append(cell)
		sim.events.trees_removed.emit(sim.region.remove_trees_on(others))
	tool.start(ForestTool.PLANT if plant else ForestTool.FELL)
	tool.draw_stroke([best, best + Vector2i(11, 9)] as Array[Vector2i])
	await _frames(20)
	_save(out, "drawing")
	print("triangles trees ", tool.order.trees.size())
	tool.confirm()
	await _frames(20)
	tool.cancel()
	await _frames(20)
	_save(out, "marked")
	if part.ends_with("mark"):
		return
	var want := 3
	for i: int in 1400:
		sim.step()
		if i % 4:
			continue
		for id: int in sim.forestry.jobs:
			var j := sim.forestry.jobs[id]
			var c := sim.population.citizens[id]
			var u := Forestry.part(j, sim.tick)
			var good := u > 0.2 if want == 3 else u > 0.72 if want == 2 else j.felled >= 0 and u > 0.3 or plant and c.walk != null and c.walk.progress(sim.tick) > 3.0
			if good and want and (j.kind == Forestry.Kind.PLANT) == plant:
				await _frames(8)
				var at: Vector3 = game.citizens_view.heads.get(id, Vector3.ZERO)
				if at == Vector3.ZERO:
					continue
				# from the side where the person stands, not through the crowns
				var trunk := Vector2(j.cell % size + 0.5, j.cell / size + 0.5)
				var out_of := Vector2(at.x, at.z) - trunk
				_look_near(game, at - Vector3(0, 0.8, 0), 30.0 if plant else rad_to_deg(atan2(out_of.x, out_of.y)) + 35.0, 6.5)
				await _frames(12)
				_save(out, "work_%d" % (4 - want))
				want -= 1
				break
		if want == 0 or sim.forestry.fell.is_empty() and sim.forestry.plant.is_empty():
			break
	_look(game, middle, 30.0, 28.0)
	if not plant:
		for i: int in 1500:
			if sim.forestry.fell.is_empty() and sim.forestry.jobs.is_empty():
				break
			sim.step()
		_hour(sim, 12)
		await _frames(12)
		_save(out, "later")
		return
	for cell: int in sim.forestry.plant.keys():
		sim.forestry._put_in(cell)
	for days: float in [0.0, 2.5, 4.6]:
		for cell: int in sim.forestry.saplings:
			sim.forestry.saplings[cell] = sim.tick - roundi((days + (cell % 7) * 0.05) * GameCalendar.MINUTES_PER_DAY)
		sim.forestry.version += 1
		await _frames(15)
		_save(out, "grows_%d" % roundi(days))


func _felling(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	var clock: SimClock = game.runner.clock
	sim.setup.free_building = true
	sim.stockpile.add(&"bread", 400)
	var hut: Building = sim.buildings.buildings[_place_apart(sim, &"woodcutter")]
	var def: BuildingDef = sim.building_defs[hut.def_id]
	_hour(sim, 6)
	_hour(sim, 8)
	for k: int in 2000:
		if hut.felled_tick < 0 and hut.target >= 0 and ProductionSystem.cut_share(hut, def) < 0.1:
			break
		sim.step()
	var tree := hut.target
	_clear_around(game, tree, 6.0)
	game.felling._ways.clear()
	var yaw := rad_to_deg(game.felling.way(tree)) + 100.0
	for part: String in ["notch", "falling", "down", "branches", "logs", "bring", "split"]:
		var act := -1
		for k: int in 3000:
			var share := ProductionSystem.cut_share(hut, def)
			var since := sim.tick - hut.felled_tick if hut.felled_tick >= 0 else -1
			var here := false
			for c: Citizen in sim.workforce.workers_of(hut.id):
				if part == "bring" and c.wood and c.walk and c.walk.progress(sim.tick) > 2.0:
					here = true
					act = c.walk.cells[floori(c.walk.progress(sim.tick))]
				if part == "split" and c.act == Citizen.Act.WORK and c.walk == null and game.citizens_view._station.get(c.id, 0) == 0:
					here = true
			match part:
				"notch":
					here = since < 0 and share > 0.6
				"falling":
					here = since == 4
				"down":
					here = since == 7
				"branches":
					here = since > 8 and share > 0.3
				"logs":
					here = since > 8 and share > 0.86
			if here:
				break
			sim.step()
		clock.set("_accumulator", 0.5)
		var at := tree if act < 0 else act
		if part == "split":
			at = sim.region.index(int(hut.door().x), int(hut.door().y))
			yaw = 30.0
		_look(game, at, yaw, 11.0 if part != "split" else 16.0)
		# strokes stand still while paused: show one just after the hit
		game.citizens_view.set("frozen", Vector2(0.2, 0.86) if part != "split" else Vector2(0.2, 0.9))
		await _frames(24)
		_save(out, "felling_%s" % part)


## Time stands still for pictures: people are at their places at once instead of walking there.
func _arrive(game: Node) -> void:
	game.citizens_view._places.clear()
	game.citizens_view._behind.clear()


## A field from sowing to the sheaves at the gate, with crows.
func _harvest(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	sim.stockpile.add(&"bread", 400)
	var b: Building = sim.buildings.buildings[_place_apart(sim, &"field")]
	var def: BuildingDef = sim.building_defs[b.def_id]
	b.wanted_workers = 2
	_hour(sim, 6)
	_hour(sim, 9)
	var c := ProductionSystem.centre(b)
	_clear_around(game, sim.region.index(int(c.x), int(c.y)), 14.0)
	for goal: Array in [["sow", 0.1], ["hoe", 0.4], ["mow", 0.72], ["sheaves", 0.87], ["gate", 0.97]]:
		Farming.put(b, def, goal[1], sim.tick)
		b.output[&"grain"] = b.gathered * Farming.SHEAF
		for k: int in 600:
			var ready := 0
			for w: Citizen in sim.workforce.workers_of(b.id):
				ready += 1 if w.walk == null and w.act == Citizen.Act.WORK else 0
			var minute := sim.calendar.minute_of_day(sim.tick)
			if ready >= 2 and minute > 500 and minute < 1000:
				break
			b.work -= b.workers if minute >= 360 and minute < 1200 else 0
			sim.step()
		if goal[0] == "sow":
			for i: int in 3:
				var crow := BirdsView.Bird.new()
				crow.kind = BirdMeshes.Kind.CROW
				crow.at = Vector3(c.x, 8, c.y)
				if game.birds._to_field(crow, 30.0):
					crow.at = crow.goal
					crow.state = BirdsView.State.PECK
					crow.wait = 60.0
					game.birds.birds.append(crow)
		for near: int in 2:
			var at := sim.region.index(int(c.x), int(c.y))
			if near:
				var j: FieldNode.Job = game.buildings_view.field(b.id).job(0, ProductionSystem.progress(b, def), 0)
				if goal[0] != "hoe":
					at = sim.region.index(floori(j.at.x), floori(j.at.z))
			_look(game, at, 35.0, 8.0 if near else 17.0)
			game.citizens_view.frozen = Vector2(0.2, 0.62)
			_arrive(game)
			await _frames(30)
			_save(out, "harvest_%s_%d" % [goal[0], near])


## The vegetable garden: how it grows, each vegetable, the work, and choosing what grows there.
## Six houses with what the families have by them: homes, homes_early, homes_evening, homes_winter, homes_autumn.
## Gardens by the houses: gardens (spring), gardens_1 .. gardens_3 = the other seasons, gardens_tend = somebody at work there.
func _gardens(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.stockpile.add(&"bread", 300)
	sim.population.add_settlers(8, 4)
	var kinds: Array[StringName] = [&"house_small", &"house_medium", &"house_large"]
	var list: Array[Building] = []
	for i: int in 6:
		@warning_ignore("integer_division")
		list.append(sim.buildings.buildings[_place_apart(sim, kinds[i / 2])])
	_hour(sim, 9)
	for i: int in 200:
		sim.step()
	for h: Household in sim.population.households.values():
		h.settled_tick = sim.tick - 5 * GameCalendar.MINUTES_PER_DAY
	for i: int in 200:
		sim.step()
	print("gardens ", sim.gardens.plots)
	var season := int(part.get_slice("_", 1)) if part.contains("_") else 0
	if part != "gardens_tend":
		sim.tick += (season * 6 + 4) * GameCalendar.MINUTES_PER_DAY
		for i: int in 90 if season == 3 else 0:
			sim.step()
	var n := 0
	for i: int in list.size():
		var b := list[i]
		if not sim.gardens.plots.has(b.id):
			print("no garden ", b.def_id)
			continue
		var p := sim.gardens.plots[b.id]
		var cell := sim.gardens.inside(p)
		if part == "gardens_tend":
			var found := false
			for k: int in 1500:
				sim.step()
				if sim.population.citizens.values().any(func(c: Citizen) -> bool: return c.act == Citizen.Act.TEND and c.cell == cell and c.walk == null):
					found = true
					break
			if not found:
				continue
		for k: int in 4:
			game.buildings_view._process(0.1)
			game.buildings_view.homes.update()
		_clear_around(game, cell, 14.0)
		_look(game, cell, rad_to_deg(atan2(p.z, p.w)) + 25.0, 6.5 if part == "gardens_tend" else 10.0)
		await _frames(18)
		_save(out, "g%d_%s" % [i, b.def_id])
		n += 1
		if n >= 3 and part == "gardens_tend":
			break


func _homes(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.stockpile.add(&"bread", 200)
	var kinds: Array[StringName] = [&"house_small", &"house_medium", &"house_large"]
	sim.population.add_settlers(8, 6)
	var list: Array[Building] = []
	for i: int in 6:
		@warning_ignore("integer_division")
		list.append(sim.buildings.buildings[_place_apart(sim, kinds[i / 2])])
	if part == "homes_winter" or part == "homes_autumn":
		for i: int in (18 if part == "homes_winter" else 12) * GameCalendar.MINUTES_PER_DAY:
			sim.tick += 1
	_hour(sim, 10 if part != "homes_evening" else 20)
	for h: Household in sim.population.households.values():
		h.settled_tick = sim.tick - 5 * GameCalendar.MINUTES_PER_DAY
	while part == "homes_early" and sim.calendar.minute_of_day(sim.tick) != 5 * 60 + 25 or part == "homes_evening" and sim.calendar.minute_of_day(sim.tick) < 20 * 60 + 40:
		sim.step()
	for i: int in list.size():
		var b := list[i]
		if HomeLife.family(sim, b) == null:
			print("empty ", b.def_id)
			continue
		print(b.def_id, " look ", HouseModels.look_of(b), " line ", game.buildings_view.homes.lines.has(b.id))
		if part == "homes_winter" and i < 4:
			continue
		while part in ["homes", "homes_winter"] and not HomeYard.wash_day(b.id, sim.calendar.day(sim.tick), part == "homes_winter"):
			sim.tick += GameCalendar.MINUTES_PER_DAY
		for k: int in 7:
			game.buildings_view.homes.update()
		var cell := sim.region.index(floori(b.middle().x), floori(b.middle().y) + 1)
		_clear_around(game, cell, 14.0)
		var yaw := 25.0
		if game.buildings_view.homes.lines.has(b.id):
			var l: HomeYard.Line = game.buildings_view.homes.lines[b.id]
			var side := l.to - l.from
			var off := (l.from + l.to) * 0.5 - Vector3(b.middle().x, 0.0, b.middle().y)
			var out_of := Vector2(side.z, -side.x)
			if out_of.dot(Vector2(off.x, off.z)) < 0.0:
				out_of = -out_of
			yaw = rad_to_deg(atan2(out_of.x, out_of.y)) + 25.0
			cell = sim.region.index(floori((l.from.x + l.to.x) * 0.5), floori((l.from.z + l.to.z) * 0.5))
			print("washing ", HomeYard.wash_day(b.id, sim.calendar.day(sim.tick), false))
		_look(game, cell, yaw, 10.0)
		await _frames(16)
		_save(out, "h%d_%s" % [i, b.def_id])


## No wood: the third sawyer sharpens.
func _sharpening(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.population.add_settlers(6, 0)
	sim.stockpile.add(&"bread", 60)
	sim.setup.free_building = true
	var b: Building = sim.buildings.buildings[_place_apart(sim, &"sawmill")]
	var stone := BuildingModels.within(b, Transform3D(Basis.IDENTITY, SawmillModels.STONE)).origin
	var middle := sim.region.index(floori(stone.x), floori(stone.z))
	_clear_around(game, middle, 18.0)
	sim.stockpile.amounts[&"wood"] = 0
	_hour(sim, 11)
	for i: int in 400:
		var c: Array = sim.workforce.workers_of(b.id).filter(func(x: Citizen) -> bool: return x.walk == null and x.act == Citizen.Act.WORK)
		if c.size() == 3:
			break
		sim.step()
	print("status ", b.status)
	game.buildings_view.open(b.id)
	for i: int in 4:
		_look(game, middle, [10.0, 60.0, -30.0, 10.0][i] as float, [7.0, 6.0, 7.0, 6.0][i] as float)
		await _frames(14)
		game.citizens_view._seconds = [1.3, 2.6, 4.1, 7.9][i] as float
		await _frames(2)
		_save(out, "s%d" % i)


## The woodcutters with the logs they brought: splitting, sawing, on the way to the stack.
func _splitting(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.population.add_settlers(1, 0)
	sim.stockpile.add(&"bread", 60)
	sim.setup.free_building = true
	var b: Building = sim.buildings.buildings[_place_apart(sim, &"woodcutter")]
	var middle := sim.region.index(floori(b.middle().x) + 1, floori(b.middle().y))
	_clear_around(game, middle, 11.0)
	_hour(sim, 9)
	var seen: Dictionary[String, bool] = {}
	for i: int in 9000:
		sim.step()
		b.output[&"wood"] = maxi(b.output.get(&"wood", 0) as int, 13)
		var hour := sim.calendar.minute_of_day(sim.tick) / 60.0
		for c: Citizen in sim.workforce.workers_of(b.id):
			if c.splits == 0 or c.act != Citizen.Act.WORK or c.walk or hour < 8.0 or hour > 16.0:
				continue
			var station := game.citizens_view._station.get(c.id, 0) as int
			var left := c.until_tick - sim.tick
			for want: int in [14, 12, 7, 1]:
				var what := "%d_%02d" % [station, want]
				if left != want or seen.has(what) or part == "splitting" and station == 1 and want == 7:
					continue
				seen[what] = true
				_look(game, middle, (50.0 if want < 12 else 20.0) + (55.0 if station == 1 and want == 14 else 0.0), 9.0)
				await _frames(3)
				game.citizens_view._behind.clear()
				await _frames(18)
				_save(out, "w" + what)
		if seen.size() >= 7:
			break


## Fishers at their hut: gutting, on the way to the racks, hanging up; then the hut from the front with gulls.
## A fishers' hut with its deck over the water: placed as the player does it, its boats, the way to them.
func _stage(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.population.add_settlers(2, 0)
	sim.stockpile.add(&"bread", 60)
	sim.setup.free_building = true
	var def: BuildingDef = sim.building_defs[&"fisher_hut"]
	var spots: Array[Vector3i] = []
	for z: int in range(20, sim.region.size - 20, 6):
		for x: int in range(20, sim.region.size - 20, 6):
			var spot := LandingStage.nearest(sim, def, Vector2i(x, z), 4, 0, false)
			if spot.z >= 0 and (spots.is_empty() or Vector2(spots[-1].x - spot.x, spots[-1].y - spot.y).length() > 14.0):
				spots.append(spot)
	print("spots %d: %s" % [spots.size(), spots])
	var pick := spots[(int(part.get_slice("_", 1)) if part.contains("_") else 0) % spots.size()]
	var tool: BuildTool = game.build_tool
	_hour(sim, 9)
	_clear_around(game, sim.region.index(pick.x + 4, pick.y + 4), 14.0)
	_look(game, sim.region.index(pick.x + 4, pick.y + 4), pick.z % 4 * 90.0 + (-40.0 if pick.z >= 4 else 40.0), 22.0)
	tool.start(&"fisher_hut")
	tool._move_to(Vector2i(pick.x + 5, pick.y + 5))
	var late := part.ends_with("unload")
	await _frames(2 if late else 24)
	_save(out, "placing")
	print("tool %s %d %s hint %s" % [tool.origin, tool.rotation_q, tool.flip, tool.hint])
	sim.buildings.place(&"fisher_hut", tool.origin, tool.rotation_q, tool.flip)
	tool.cancel()
	var b: Building = sim.buildings.buildings[sim.buildings.next_id() - 1]
	b.started_tick = sim.tick - 70
	b.finish_tick = sim.tick + 30
	game.buildings_view._refresh(b.id)
	await _frames(2 if late else 24)
	_save(out, "site")
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	b.output[&"fish"] = 14
	print("hut %s turn %d flip %s over %d stage %s boats %d" % [b.origin, b.rotation, b.flip, b.over_water, b.stage, sim.routine.grounds(b).boats])
	var g := sim.routine.grounds(b)
	var middle := sim.region.index(floori(b.middle().x) + 1, floori(b.middle().y) + 1)
	var side := -1.0 if b.flip else 1.0
	await _frames(20)
	for view: float in [40.0, 90.0, 140.0]:
		if late:
			break
		_look(game, middle, b.rotation * 90.0 + view * side, 17.0)
		await _frames(24)
		_save(out, "hut_%03d" % roundi(view))
	if part.ends_with("evening"):
		_hour(sim, 21)
		_look(game, middle, b.rotation * 90.0 + 60.0 * side, 14.0)
		await _frames(60)
		_save(out, "evening")
		_look(game, middle, b.rotation * 90.0 + 120.0 * side, 9.0)
		await _frames(40)
		_save(out, "evening_near")
		return
	var shore := sim.region.index(g.landing.x, g.landing.y)
	var done: Dictionary[String, int] = {}
	for i: int in 1600:
		sim.step()
		b.output[&"fish"] = maxi(b.output.get(&"fish", 0) as int, 14)
		for c: Citizen in sim.workforce.workers_of(b.id):
			var what := ""
			if c.act == Citizen.Act.UNLOAD and c.walk == null:
				what = "unload"
			elif c.act == Citizen.Act.BOAT and c.walk and c.walk.cells[-1] == shore and not sim.paths.is_water(c.walk.cells[0]) and c.walk.arrive_tick - sim.tick in [1, 2, 3, 4, 5]:
				what = "going"
			elif c.act == Citizen.Act.BOAT and c.walk and c.walk.cells[0] == shore and sim.tick - c.walk.depart_tick in [3, 7]:
				what = "leaving"
			var n: int = done.get(what, 0)
			if what == "" or n >= 4 or (late and what != "unload"):
				continue
			done[what] = n + 1
			_look(game, shore, b.rotation * 90.0 + 55.0 * side, 9.0)
			await _frames(16 if n == 0 else 5)
			_save(out, "%s_%d" % [what, n])
			if late:
				_look(game, shore, b.rotation * 90.0 - 20.0 * side, 9.0)
				await _frames(5)
				_save(out, "%s_%d_side" % [what, n])
		if late and done.get("unload", 0) >= 4:
			break
		if done.get("going", 0) >= 4:
			break


func _drying(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.population.add_settlers(2, 0)
	sim.stockpile.add(&"bread", 60)
	sim.setup.free_building = true
	var b: Building = sim.buildings.buildings[_place_apart(sim, &"fisher_hut")]
	var middle := sim.region.index(floori(b.middle().x) + 1, floori(b.middle().y) + 1)
	_clear_around(game, middle, 14.0)
	_hour(sim, 9)
	b.output[&"fish"] = 14
	await _frames(20)
	for view: float in [25.0, 140.0]:
		_look(game, middle, b.rotation * 90.0 + view, 16.0)
		await _frames(24)
		_save(out, "hut_%d" % roundi(view))
	var seen: Dictionary[String, bool] = {}
	for i: int in 3000:
		sim.step()
		b.output[&"fish"] = maxi(b.output.get(&"fish", 0) as int, 14)
		var hour := sim.calendar.minute_of_day(sim.tick) / 60.0
		for c: Citizen in sim.workforce.workers_of(b.id):
			var station := game.citizens_view._station.get(c.id, 0) as int
			if c.act != Citizen.Act.WORK or c.walk or hour < 8.0 or hour > 16.0 or c.building_id != b.id:
				continue
			for want: int in [20, 11, 4, 2]:
				var what := "%d_%02d" % [station, want] if want == 20 else "%02d" % want
				if c.splits == 0 or c.until_tick - sim.tick != want or seen.has(what):
					continue
				seen[what] = true
				_look(game, middle, b.rotation * 90.0 + (75.0 if want in [4, 20] else 20.0), 8.0)
				b.output[&"fish"] = 14 + c.splits
				await _frames(3)
				game.citizens_view._behind.clear()
				await _frames(18)
				_save(out, "fish" + what)
		if seen.size() >= 7:
			break


## One cycle at the sawmill: the crank, the boards, the way to the stack.
func _sawing(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.population.add_settlers(6, 0)
	sim.stockpile.add(&"bread", 60)
	sim.setup.free_building = true
	var b: Building = sim.buildings.buildings[_place_apart(sim, &"sawmill")]
	_clear_around(game, sim.region.index(floori(b.middle().x), floori(b.middle().y)), 18.0)
	b.input[&"wood"] = 22
	b.output[&"planks"] = 14
	_hour(sim, 10)
	b.input[&"wood"] = 18
	b.output[&"planks"] = 14
	if part == "sawing_open":
		game.buildings_view.open(b.id)
	var def: BuildingDef = sim.building_defs[b.def_id]
	var middle := sim.region.index(floori(b.middle().x) + 1, floori(b.middle().y))
	var last := -1.0
	for want: float in [0.25, 0.5, 0.66, 0.79, 0.95]:
		for i: int in 3000:
			var p := ProductionSystem.smooth_progress(b, def, 0.0)
			b.input[&"wood"] = maxi(b.input.get(&"wood", 0) as int, 18)
			var here := 0
			for c: Citizen in sim.workforce.workers_of(b.id):
				here += int(c.walk == null and c.act == Citizen.Act.WORK)
			var hour := sim.calendar.minute_of_day(sim.tick) / 60.0
			if here == 3 and hour > 9.0 and hour < 16.0 and p >= want and p < want + 0.05 and p != last:
				last = p
				break
			sim.step()
		_look(game, middle, 32.0 if part == "sawing_open" else 40.0, 17.0 if part == "sawing_open" else 13.0)
		await _frames(18)
		_save(out, "p%02d" % roundi(want * 100.0))


## The porters in the sheds of the storehouse and its cat: all four kinds of work.
func _porters(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.population.add_settlers(6, 0)
	for good: StringName in [&"bread", &"stone", &"planks", &"leather"]:
		sim.stockpile.add(good, {&"bread": 60, &"stone": 40, &"planks": 6, &"leather": 8}[good])
	sim.setup.free_building = true
	var b: Building = sim.buildings.buildings[_place_apart(sim, &"storehouse")]
	_clear_around(game, sim.region.index(floori(b.middle().x), floori(b.middle().y)), 18.0)
	_hour(sim, 10)
	if part.ends_with("_horses"):
		sim.stockpile.add(&"horse", 2)
		_look(game, sim.region.index(floori(b.middle().x), floori(b.middle().y)), 25.0, 17.0)
		await _frames(18)
		_save(out, "yard")
		return
	var right := part.ends_with("_right")
	var at := BuildingModels.place(b) * Vector3(4.6 if right else -4.6, 0, 4.4)
	var from := sim.tick
	if part == "porters_open":
		game.buildings_view.open(b.id)
	for i: int in 5:
		while sim.tick < from + i * 52:
			sim.step()
		_look(game, sim.region.index(floori(at.x), floori(at.z)), -28.0 if right else 22.0, 20.0 if part == "porters_open" else 10.0)
		await _frames(18)
		_save(out, "t%d" % i)


## An older building: the question in its panel, both sides, the work, and what comes of it; or choosing the side while placing.
func _extending(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.population.add_settlers(6, 0)
	sim.stockpile.add(&"bread", 40)
	sim.stockpile.add(&"stone", 20)
	sim.setup.free_building = true
	var what := StringName({"medium": "house_medium", "large": "house_large", "bakery": "bakery", "storehouse": "storehouse", "sawmill": "sawmill", "hut": "woodcutter", "fisher": "fisher_hut"}[part.get_slice("_", 1)])
	var b: Building = sim.buildings.buildings[_place_apart(sim, what)]
	sim.setup.free_building = false
	var middle := sim.region.index(floori(b.middle().x), floori(b.middle().y))
	_clear_around(game, middle, 18.0)
	_hour(sim, 10)
	if part.ends_with("_place"):
		game.build_tool.start(what)
		for flip: int in 2:
			game.build_tool._set_origin(b.origin + Vector2i(-1, -12))
			_look(game, sim.region.index(b.origin.x + 4, b.origin.y - 8), -28.0, 24.0)
			await _frames(20)
			_save(out, "place_%d" % flip)
			game.build_tool.flip_building()
		return
	# as an older save has it
	sim.buildings._fill(b, 0)
	b.origin = b.body.position
	b.size = b.body.size
	b.body = Rect2i()
	b.shape.clear()
	b.gate = Vector2i(-1, -1)
	sim.buildings._fill(b, b.id)
	game.buildings_view._on_changed(b.id)
	_look(game, middle, -28.0, 24.0)
	game.build_tool.selected.emit(b.id)
	await _frames(2)
	var panel: BuildingPanel = game.find_children("*", "BuildingPanel", true, false)[0]
	panel._ask_annex(true)
	await _frames(12)
	_save(out, "2_asked")
	panel._other_side.pressed.emit()
	await _frames(12)
	_save(out, "3_other")
	if panel._build_annex.disabled:
		panel._other_side.pressed.emit()
		await _frames(2)
	panel._build_annex.pressed.emit()
	sim.step()
	for k: int in 100:
		sim.step()
	panel.show_building(0)
	await _frames(40)
	_save(out, "5_work")
	while b.adding:
		sim.step()
	await _frames(20)
	_save(out, "6_done")
	game.build_tool.selected.emit(b.id)
	await _frames(25)
	_save(out, "7_inside")


## The houses with a wing and a tower and the bakery with its oven house, from all sides, inside, on the site and from far away.
func _annexes(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(6, 0)
	sim.stockpile.add(&"bread", 40)
	var what := StringName({"medium": "house_medium", "large": "house_large", "bakery": "bakery", "storehouse": "storehouse", "sawmill": "sawmill", "hut": "woodcutter", "fisher": "fisher_hut"}[part.get_slice("_", 1)])
	if what == &"storehouse":
		var some: Dictionary[StringName, int] = {&"planks": 34, &"stone": 46, &"hide": 14, &"leather": 9, &"shoes": 12, &"coat": 6, &"fish": 15, &"meat": 8, &"grain": 66, &"flour": 40,
			&"carrots": 18, &"cabbages": 12, &"onions": 9, &"pumpkins": 14, &"apples": 6, &"cannon": 2}
		for good: StringName in some:
			sim.stockpile.add(good, some[good])
	var b: Building = sim.buildings.buildings[_place_apart(sim, what)]
	var middle := sim.region.index(floori(b.middle().x), floori(b.middle().y))
	_clear_around(game, middle, 18.0)
	_hour(sim, 10)
	var site := part.ends_with("_site")
	var inner := part.ends_with("_in")
	for which: int in ([] if site or inner or what == &"storehouse" or what == &"sawmill" else [0, 1, 2]):
		while HouseModels.look_of(b) != which and what != &"woodcutter" or what == &"woodcutter" and WorkshopModels.look_of(sim.building_defs[what], b) != which % 2:
			sim.buildings.buildings.erase(b.id)
			game.buildings_view._remove(b.id)
			b.id += 1
			sim.buildings.buildings[b.id] = b
		sim.buildings.version += 1
		game.buildings_view._refresh(b.id)
		_look(game, middle, -28.0 if what != &"bakery" else 28.0, 22.0)
		await _frames(12)
		_save(out, "look_%d" % which)
	for yaw: float in ([] if site or inner else [35.0, 0.0] if what == &"storehouse" else [35.0, 140.0, 220.0]):
		_look(game, middle, yaw, 22.0)
		await _frames(12)
		_save(out, "around_%d" % roundi(yaw))
	if inner:
		game.buildings_view.open(b.id)
		for yaw: float in [-28.0, 150.0]:
			_look(game, middle, yaw, 17.0)
			await _frames(30)
			_save(out, "inside_%d" % roundi(yaw + 28.0))
	if not site:
		_look(game, middle, -28.0, 60.0)
		await _frames(12)
		_save(out, "far")
		return
	b.done = false
	game.buildings_view._remove(b.id)
	for p: float in [0.4, 0.65, 0.9]:
		b.started_tick = sim.tick - roundi(p * 1000.0)
		b.finish_tick = b.started_tick + 1000
		game.buildings_view._refresh(b.id)
		_look(game, middle, -28.0 if what != &"bakery" else 28.0, 22.0)
		await _frames(12)
		_save(out, "site_%d" % roundi(p * 100.0))


## So many seconds of the game for the hens, without drawing them.
func _run_hens(game: Node, seconds: float) -> void:
	var sim: Simulation = game.runner.simulation
	for i: int in roundi(seconds * 10.0):
		if i % 3 == 0:
			sim.step()
			game.citizens_view._process(0.0)
		game.hens.step(0.1, sim.tick + (i % 3) / 3.0, 1.0, Vector2(game.rig.target.x, game.rig.target.z), 10.0)


## The hen coop: its looks and stages (coop_look), a day of the hens (coop_day), the keeper's work (coop_work), chicks and
## the evening (coop_chicks), and the panel (coop_ui).
func _coop(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(4, 0)
	sim.stockpile.add(&"bread", 60)
	sim.stockpile.add(&"grain", 60)
	var b: Building = sim.buildings.buildings[_place_apart(sim, &"coop")]
	var def: BuildingDef = sim.building_defs[b.def_id]
	var middle := sim.region.index(floori(b.middle().x), floori(b.middle().y))
	_clear_around(game, middle, 14.0)
	var f := sim.poultry.flock(b)
	if part == "coop_look":
		_hour(sim, 10)
		for which: int in 2:
			while WorkshopModels.look_of(def, b) != which:
				sim.buildings.buildings.erase(b.id)
				game.buildings_view._remove(b.id)
				b.id += 1
				sim.buildings.buildings[b.id] = b
			sim.buildings.version += 1
			game.buildings_view._refresh(b.id)
			game.citizens_view._stations_old = true
			f.crate = Flock.Crate.NONE
			if f.hens.is_empty():
				sim.poultry._open_crate(f)
			f.eggs = 7
			_look(game, middle, 30.0, 14.0)
			await _frames(40)
			_save(out, "look_%d" % which)
		for yaw: float in [-40.0, 130.0, 215.0]:
			_look(game, middle, yaw, 13.0)
			await _frames(10)
			_save(out, "around_%d" % roundi(yaw + 40.0))
		_look(game, middle, 20.0, 6.5)
		await _frames(10)
		_save(out, "near")
		_look(game, middle, 30.0, 90.0)
		await _frames(10)
		_save(out, "far")
		game.buildings_view.open(b.id)
		_look(game, middle, 30.0, 9.0)
		await _frames(30)
		_save(out, "inside")
		game.buildings_view.open(0)
		b.done = false
		game.buildings_view._remove(b.id)
		for p: float in [0.1, 0.4, 0.65, 0.85]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 30.0, 14.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	if part == "coop_crate":
		_hour(sim, 7)
		for i: int in 1500:
			sim.step()
			if f.crate == Flock.Crate.WAITING:
				break
		_look(game, f.crate_cell, 210.0, 5.0)
		await _frames(20)
		_save(out, "waits")
		for i: int in 1500:
			sim.step()
			for w: Citizen in sim.workforce.workers_of(b.id):
				if w.basket_good == Poultry.CRATE and w.walk and w.walk.progress(sim.tick) > 12.0:
					_look(game, w.walk.cells[mini(12, w.walk.cells.size() - 1)], 200.0, 6.0)
					await _frames(12)
					_save(out, "carried")
					return
		return
	if part == "coop_bake":
		var bakery: Building = sim.buildings.buildings[_place_apart(sim, &"bakery")]
		var bakes: BuildingDef = sim.building_defs[&"bakery"]
		sim.stockpile.add(&"flour", 60)
		sim.stockpile.add(&"eggs", 60)
		_hour(sim, 9)
		game.buildings_view.open(bakery.id)
		_look(game, sim.region.index(floori(bakery.middle().x) - 1, floori(bakery.middle().y) - 2), 25.0, 6.5)
		for goal: float in [0.42, 0.56, 0.97]:
			for i: int in 3000:
				if bakery.second and bakery.cycle_active and absf(ProductionSystem.progress(bakery, bakes) - goal) < 0.012:
					break
				sim.step()
			await _frames(15)
			_save(out, "bake_%d" % roundi(goal * 100.0))
		return
	sim.poultry._open_crate(f)
	f.add(0, false, -90000)
	f.add(1, false, -90000)
	b.input[&"grain"] = 4
	if part == "coop_ui":
		_hour(sim, 11)
		f.eggs = 5
		game.build_tool.selected.emit(b.id)
		_look(game, middle, 30.0, 18.0)
		await _frames(40)
		_save(out, "panel")
		game.build_tool.selected.emit(0)
		game.build_bar.open(3)
		await _frames(20)
		_save(out, "cards")
		return
	if part == "coop_day":
		_hour(sim, 11)
		_look(game, middle, 30.0, 9.0)
		await _frames(3)
		for i: int in 6:
			_run_hens(game, 7.0)
			var at: Vector3 = game.hens.places(b.id)[i]
			if i % 2:
				_look(game, sim.region.index(floori(at.x), floori(at.z)), 30.0, 5.0)
			else:
				_look(game, middle, 30.0, 12.0)
			await _frames(6)
			_save(out, "day_%d" % i)
		return
	if part == "coop_chicks":
		_hour(sim, 11)
		for look: int in 5:
			f.add(look % 3, false, sim.tick - 900)
		f.brood = 3
		f.brood_until = sim.tick + 4000
		_look(game, middle, 30.0, 9.0)
		await _frames(3)
		for i: int in 4:
			_run_hens(game, 6.0)
			var at: Vector3 = game.hens.places(b.id)[-1]
			_look(game, sim.region.index(floori(at.x), floori(at.z)), 30.0 + 40.0 * i, 4.5)
			await _frames(6)
			_save(out, "chicks_%d" % i)
		var nest := BuildingModels.within(b, Transform3D(Basis.IDENTITY, CoopModels.NESTS[0])).origin
		_look(game, sim.region.index(floori(nest.x), floori(nest.z)), 20.0, 5.0)
		await _frames(6)
		_save(out, "broody")
		return
	if part == "coop_evening":
		_hour(sim, 18)
		for i: int in 25:
			sim.step()
		_look(game, middle, 25.0, 9.0)
		await _frames(3)
		for i: int in 6:
			_run_hens(game, 5.0)
			await _frames(5)
			_save(out, "evening_%d %d" % [i, sim.calendar.minute_of_day(sim.tick)])
		game.buildings_view.open(b.id)
		_look(game, middle, 30.0, 8.0)
		await _frames(30)
		_save(out, "night")
		return
	_hour(sim, 7)
	for chore: int in [Flock.Chore.FEED, Flock.Chore.COLLECT, Flock.Chore.TIDY, Flock.Chore.CLOSE]:
		if chore == Flock.Chore.COLLECT:
			f.eggs = 9
		for i: int in 1500:
			var here := sim.workforce.workers_of(b.id).any(func(w: Citizen) -> bool: return w.act == Citizen.Act.WORK and w.walk == null)
			if here and f.chore == chore and CoopWork.share(f, sim.tick) > (0.0 if chore == Flock.Chore.FEED else 0.35 if chore != Flock.Chore.CLOSE else 0.75):
				break
			sim.step()
		_look(game, middle, -30.0 if chore == Flock.Chore.FEED else 25.0, 8.5)
		await _frames(3)
		if chore == Flock.Chore.FEED:
			_run_hens(game, 4.0)
		await _frames(9)
		_save(out, "work_%d_a" % chore)
		await _frames(25)
		_save(out, "work_%d_b" % chore)


func _run_pigs(game: Node, seconds: float) -> void:
	var sim: Simulation = game.runner.simulation
	for i: int in roundi(seconds * 10.0):
		if i % 3 == 0:
			sim.step()
			game.citizens_view._process(0.0)
		game.pigs.step(0.1, sim.tick + (i % 3) / 3.0, 1.0, Vector2(game.rig.target.x, game.rig.target.z), 10.0)


## A pig pen: looks and stages (pigs_look), the mud and its guests (pigs_mud), the seasons (pigs_year), what the keeper does
## (pigs_work), night (pigs_night), the cards and the panel (pigs_ui).
## A walk with the sow on the leash: out of the pen, digging, hauling her away, the truffle, home again; and one she eats.
func _truffles(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(4, 0)
	sim.stockpile.add(&"bread", 900)
	sim.stockpile.add(&"carrots", 90)
	var size := sim.region.size
	var camp := Walk.centre(sim.routine.camp(), size)
	var best := PackedInt32Array()
	var most := 0
	for r: int in range(16, 90, 8):
		for i: int in 14:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 14.0) * r).floor())
			var cells := FieldPlan.rect_cells(Rect2i(at, Vector2i(13, 11)), size)
			var n := 0
			for tree: int in sim.region.tree_cells:
				if Walk.centre(tree, size).distance_to(Vector2(at)) < 32.0 and sim.truffles.grow_at(tree):
					n += 1
			if n > most and sim.buildings.plan_field(&"pig_pen", cells).cells.size() == 143:
				most = n
				best = cells
	var b: Building = sim.buildings.buildings[sim.buildings.place_field(&"pig_pen", best)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	sim.pig_keeping.settle(b)
	sim.tick = 13 * GameCalendar.MINUTES_PER_DAY + 6 * 60
	game.citizens_view._stations_old = true
	var done := {}
	var last := 0.0
	for i: int in 5000:
		sim.step()
		var o := sim.truffles.of_building(b.id)
		if o == null:
			if done.has("home"):
				break
			continue
		var c: Citizen = sim.workforce.workers_of(b.id)[0]
		game.pigs.step(0.29, sim.tick, 1.0, Walk.centre(sim.routine.cell_now(c), size), 10.0)
		var what := ""
		var u := TruffleWork.part(o, sim.tick)
		if c.walk:
			var p := c.walk.progress(sim.tick)
			if o.tree >= 0 and p > 2.0 and p < c.walk.cells.size() - 2:
				what = "out"
			elif o.tree < 0 and p > 5.0:
				what = "home"
		elif o.since >= 0 and o.tree >= 0:
			var kind := "eaten" if sim.truffles.gives(o.tree) == 0 else "found"
			what = "%s_%d" % [kind, [0, 1, 2, 3][3 if u > 0.8 else 2 if u > 0.66 else 1 if u > 0.48 else 0]] if u > 0.22 and u < 0.9 else ""
		if what == "" or done.has(what) or (what in ["out", "home"]) != (part == "truffles_walk"):
			continue
		done[what] = true
		game.citizens_view._process(0.0)
		if what == "out":
			game.build_tool.selected.emit(b.id)
			_look(game, c.walk.cells[floori(c.walk.progress(sim.tick))], 30.0, 12.0)
			await _frames(30)
			_save(out, "panel")
			game.build_tool.selected.emit(0)
		var at: Vector4 = game.citizens_view.position_of(c, sim.tick)
		var cell := sim.region.index(floori(at.x), floori(at.z))
		_clear_around(game, cell if c.walk else o.tree, 13.0)
		if o.tree >= 0 and c.walk == null:
			var sow := TruffleWork.sow_place(o, size, u)
			var hole := TruffleWork.hole(o, size)
			var out_ := (Walk.centre(o.cell, size) - Walk.centre(o.tree, size)).normalized()
			var from := out_ - (Vector2(sow.x, sow.y) - hole).normalized()
			at.w = atan2(from.x, from.y) - deg_to_rad(65.0)
			cell = sim.region.index(floori(hole.x), floori(hole.y))
		if c.walk:
			var way := c.walk.point(c.walk.progress(sim.tick) + 1.0, size) - c.walk.point(c.walk.progress(sim.tick) - 1.0, size)
			at.w = atan2(way.x, way.y) + PI * 0.55
			var ahead := c.walk.point(c.walk.progress(sim.tick) + 1.0, size)
			cell = sim.region.index(floori(ahead.x), floori(ahead.y))
		for k: int in 2:
			_look(game, cell, rad_to_deg(at.w) + (65.0 if k == 0 else 100.0), 6.0)
			await _frames(14)
			_save(out, "%s_%s" % [what, "ab"[k]])


func _pigs(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(4, 0)
	sim.stockpile.add(&"bread", 90)
	sim.stockpile.add(&"carrots", 60)
	var size := sim.region.size
	var o := Vector2i.ZERO
	var plot := Vector2i(15, 12)
	for x: int in range(20, size - 40, 3):
		for z: int in range(20, size - 40, 3):
			var rect := Rect2i(x - 2, z - 2, plot.x + 4, plot.y + 4)
			if o == Vector2i.ZERO and _free(sim, rect) and sim.buildings.plan_field(&"pig_pen", FieldPlan.rect_cells(Rect2i(Vector2i(x, z), plot), size)).cells.size() == plot.x * plot.y:
				o = Vector2i(x, z)
	var wanted := PackedInt32Array()
	for cell: int in FieldPlan.rect_cells(Rect2i(o, plot), size):
		@warning_ignore("integer_division")
		var c := Vector2i(cell % size, cell / size) - o
		if c.x + c.y > 2 and (plot.x - 1 - c.x) + c.y > 3 and c.x + (plot.y - 1 - c.y) > 1:
			wanted.append(cell)
	var b: Building = sim.buildings.buildings[sim.buildings.place_field(&"pig_pen", wanted)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * (o.y + (plot.y >> 1)) + o.x + (plot.x >> 1)
	_clear_around(game, middle, 20.0)
	if part == "pigs_look":
		_hour(sim, 10)
		for p: float in [0.5, 0.9]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 30.0, 22.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	var h := sim.pig_keeping.herd(b)
	sim.pig_keeping._buy(h)
	h.coming = FarmHerd.Coming.HOME
	for i: int in 4:
		h.add(false, sim.tick - PigKeeping.PIG_GROWS * 2)
	for i: int in 6:
		h.add(false, sim.tick - [300, 1500, 4000, 500, 2500, 5500][i]).mother = h.sheep[1 + i / 2].id
	_look(game, middle, 30.0, 20.0)
	await _frames(3)
	var node: PigPenNode = game.buildings_view.field(b.id)
	var cell_of := func(p: Vector2) -> int: return sim.region.index(floori(p.x), floori(p.y))
	var sty: int = cell_of.call(Vector2(node.shed.origin.x, node.shed.origin.z))
	var open := rad_to_deg(node.shed.basis.get_euler().y) + 45.0
	if part == "pigs_look":
		_run_pigs(game, 10.0)
		for yaw: float in [30.0, 120.0, 210.0, 300.0]:
			_look(game, middle, yaw, 20.0)
			await _frames(10)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, sty, open, 9.0)
		await _frames(10)
		_save(out, "sty")
		_look(game, middle, 30.0, 85.0)
		await _frames(10)
		_save(out, "far")
	elif part == "pigs_mud":
		_hour(sim, 13)
		for i: int in 6:
			_run_pigs(game, 12.0)
			_look(game, cell_of.call(node.wallow), open + 20.0 * i - 40.0, 6.5 if i % 2 == 0 else 10.0)
			await _frames(6)
			_save(out, "mud_%d" % i)
	elif part == "pigs_year":
		for season: int in 4:
			sim.tick = (season * 6 + 2) * GameCalendar.MINUTES_PER_DAY + 12 * 60
			node.mud = PigPenNode.SIZES[season]
			h.fed_until = sim.tick + 600
			_run_pigs(game, 14.0)
			_look(game, cell_of.call(node.wallow.lerp(Vector2(node.shed.origin.x, node.shed.origin.z), 0.3)), open, 14.0)
			await _frames(30)
			_save(out, "season_%d" % season)
	elif part == "pigs_night":
		_hour(sim, 18)
		for i: int in 4:
			_run_pigs(game, 13.0)
			_look(game, sty, open, 10.0)
			await _frames(6)
			_save(out, "night_%d" % i)
	elif part == "pigs_ui":
		_hour(sim, 11)
		game.build_tool.selected.emit(b.id)
		await _frames(40)
		_save(out, "panel")
		game.build_tool.selected.emit(0)
		game.build_bar.open(3)
		await _frames(20)
		_save(out, "cards")
		game.build_bar.open(game.build_bar.group)
		game.field_tool.start(&"pig_pen")
		await _frames(10)
		_save(out, "draw")
	elif part == "pigs_pail":
		_hour(sim, 7)
		var shots := 0
		for i: int in 1200:
			sim.step()
			game.citizens_view._process(0.0)
			var c: Citizen = sim.workforce.workers_of(b.id)[0]
			if c.basket_good == PigKeeping.SCRAPS and c.walk and c.walk.progress(sim.tick) > (3.0 if shots == 0 else 16.0) and (shots == 0 or c.basket > 1):
				var p: Vector4 = game.citizens_view.position_of(c, sim.tick)
				_look(game, cell_of.call(Vector2(p.x, p.z)), rad_to_deg(p.w) + 40.0, 5.0)
				await _frames(12)
				_save(out, "pail_%d" % shots)
				shots += 1
				if shots == 2:
					break
	else:
		_hour(sim, 8)
		for chore: int in [FarmHerd.Chore.FEED, FarmHerd.Chore.WET, FarmHerd.Chore.SCRATCH, FarmHerd.Chore.RAKE]:
			var c: Citizen = sim.workforce.workers_of(b.id)[0]
			for i: int in 900:
				if c.act == Citizen.Act.WORK and c.walk == null:
					break
				sim.step()
			h.chore = chore as FarmHerd.Chore
			h.pail = 5 if chore == FarmHerd.Chore.FEED else 0
			h.chore_from = sim.tick
			h.chore_until = sim.tick + 60
			c.until_tick = sim.tick + 60
			h.target = h.sheep[1].id if chore == FarmHerd.Chore.SCRATCH else 0
			_run_pigs(game, 8.0)
			var at := node.shepherd(h, sim.tick).at
			_look(game, cell_of.call(Vector2(at.x, at.z)), open + (30.0 if chore != FarmHerd.Chore.SCRATCH else 60.0), 6.0)
			for k: int in 2:
				await _frames(8)
				_save(out, "work_%d_%d" % [chore, k])
				_run_pigs(game, 0.8 if chore != FarmHerd.Chore.SCRATCH else 5.0)
			h.chore = FarmHerd.Chore.NONE
			h.fed_slot = -1


func _run_cows(game: Node, seconds: float) -> void:
	var sim: Simulation = game.runner.simulation
	for i: int in roundi(seconds * 10.0):
		if i % 3 == 0:
			sim.step()
			game.citizens_view._process(0.0)
		game.cows.step(0.1, sim.tick + (i % 3) / 3.0, 1.0, Vector2(game.rig.target.x, game.rig.target.z), 10.0)


## A cow pasture: looks and stages (cows_look), the animals near by (cows_herd), milking and the rope (cows_milk, cows_tug),
## night (cows_night), the cards and the panel (cows_ui).
func _cows(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(4, 0)
	sim.stockpile.add(&"bread", 90)
	var size := sim.region.size
	var o := Vector2i.ZERO
	var plot := Vector2i(19, 15)
	for x: int in range(20, size - 40, 3):
		for z: int in range(20, size - 40, 3):
			var rect := Rect2i(x - 2, z - 2, plot.x + 4, plot.y + 4)
			if o == Vector2i.ZERO and _free(sim, rect) and sim.buildings.plan_field(&"cow_pasture", FieldPlan.rect_cells(Rect2i(Vector2i(x, z), plot), size)).cells.size() == plot.x * plot.y:
				o = Vector2i(x, z)
	var wanted := PackedInt32Array()
	for cell: int in FieldPlan.rect_cells(Rect2i(o, plot), size):
		@warning_ignore("integer_division")
		var c := Vector2i(cell % size, cell / size) - o
		if c.x + c.y > 3 and (plot.x - 1 - c.x) + c.y > 4 and c.x + (plot.y - 1 - c.y) > 2:
			wanted.append(cell)
	var b: Building = sim.buildings.buildings[sim.buildings.place_field(&"cow_pasture", wanted)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * (o.y + (plot.y >> 1)) + o.x + (plot.x >> 1)
	_clear_around(game, middle, 24.0)
	if part == "cows_look":
		_hour(sim, 10)
		for p: float in [0.5, 0.9]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 30.0, 26.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	var h := sim.cow_keeping.herd(b)
	sim.cow_keeping._buy(h)
	h.coming = FarmHerd.Coming.HOME
	for i: int in 4:
		h.add(false, sim.tick - CowKeeping.COW_GROWS * 2)
	for i: int in 3:
		h.add(i == 1, sim.tick - [300, 5000, 13500][i]).mother = h.sheep[1 + i].id
	b.output[&"milk"] = 30
	_look(game, middle, 30.0, 20.0)
	await _frames(3)
	var node: CowPastureNode = game.buildings_view.field(b.id)
	var cell_of := func(p: Vector2) -> int: return sim.region.index(floori(p.x), floori(p.y))
	var barn: int = cell_of.call(Vector2(node.shed.origin.x, node.shed.origin.z))
	var open := rad_to_deg(node.shed.basis.get_euler().y) + 45.0
	if part == "cows_look":
		_run_cows(game, 10.0)
		for yaw: float in [30.0, 120.0, 210.0, 300.0]:
			_look(game, middle, yaw, 24.0)
			await _frames(10)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, barn, open, 10.0)
		await _frames(10)
		_save(out, "barn")
		_look(game, middle, 30.0, 85.0)
		await _frames(10)
		_save(out, "far")
	elif part == "cows_herd":
		_hour(sim, 13)
		for i: int in 6:
			_run_cows(game, 13.0)
			var s := h.sheep[[1, 0, 7, 2, 3, 8][i]]
			_look(game, cell_of.call(game.cows._all[Vector2i(b.id, s.id)].at), 25.0 + 50.0 * i, 5.0 if i % 2 == 0 else 8.0)
			await _frames(6)
			_save(out, "herd_%d" % i)
	elif part == "cows_night":
		_hour(sim, 18)
		for i: int in 4:
			_run_cows(game, 25.0)
			_look(game, barn, open, 12.0)
			await _frames(6)
			_save(out, "night_%d" % i)
	elif part == "cows_ui":
		_hour(sim, 11)
		game.build_tool.selected.emit(b.id)
		await _frames(40)
		_save(out, "panel")
		game.build_tool.selected.emit(0)
		game.build_bar.open(3)
		await _frames(20)
		_save(out, "cards")
		game.build_bar.open(game.build_bar.group)
		game.field_tool.start(&"cow_pasture")
		await _frames(10)
		_save(out, "draw")
	else:
		_hour(sim, 8)
		var c: Citizen = sim.workforce.workers_of(b.id)[0]
		for i: int in 900:
			if c.act == Citizen.Act.WORK and c.walk == null:
				break
			sim.step()
		var tug := part == "cows_tug"
		h.chore = FarmHerd.Chore.TUG if tug else FarmHerd.Chore.MILK
		h.target = h.sheep[1].id
		h.chore_from = sim.tick
		h.chore_until = sim.tick + 60
		c.until_tick = sim.tick + 60
		_run_cows(game, 0.3)
		var free := size * (o.y + 6) + o.x + 5
		var way := Vector2.ZERO
		for cell: int in node.open_cells:
			var p := Walk.centre(cell, size)
			if way == Vector2.ZERO or p.distance_to(node.inside) > way.distance_to(node.inside) and node.free_at(p + Vector2(3, 0)) and node.free_at(p - Vector2(3, 0)) and node.free_at(p + Vector2(0, 3)) and node.free_at(p - Vector2(0, 3)):
				way = p
				free = cell
		for s: FarmHerd.Sheep in h.sheep:
			var one: SheepView.Beast = game.cows._all[Vector2i(b.id, s.id)]
			if one.at.distance_to(way) < 4.0:
				one.at = node.shearing
			one.way.clear()
		var patient: SheepView.Beast = game.cows._all[Vector2i(b.id, h.target)]
		patient.at = way
		patient.in_bed = false
		node.cow = Vector3.INF
		for i: int in 6:
			_run_cows(game, 3.0 if tug else 1.0)
			var at := node.shepherd(h, sim.tick).at
			_look(game, free if not tug else cell_of.call(Vector2(at.x, at.z)), rad_to_deg(at.w) + (70.0 if tug else 60.0 * i), 8.0 if tug else 6.5)
			await _frames(8)
			_save(out, "%d" % i)


func _run_stud(game: Node, seconds: float) -> void:
	var sim: Simulation = game.runner.simulation
	for i: int in roundi(seconds * 10.0):
		if i % 3 == 0:
			sim.step()
			game.citizens_view._process(0.0)
		game.stud.step(0.1, sim.tick + (i % 3) / 3.0, 1.0, Vector2(game.rig.target.x, game.rig.target.z), 10.0)


## A stud: looks and stages (stud_look), the animals near by (stud_herd), the groom (stud_brush, stud_hoof, stud_lunge, stud_tug),
## night (stud_night), the cards and the panel (stud_ui).
func _stud(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.gifts.land = &"plain"
	sim.population.add_settlers(4, 0)
	sim.stockpile.add(&"bread", 90)
	var size := sim.region.size
	var o := Vector2i.ZERO
	var plot := Vector2i(22, 18)
	for x: int in range(20, size - 40, 3):
		for z: int in range(20, size - 40, 3):
			var rect := Rect2i(x - 2, z - 2, plot.x + 4, plot.y + 4)
			if o == Vector2i.ZERO and _free(sim, rect) and sim.buildings.plan_field(&"stud", FieldPlan.rect_cells(Rect2i(Vector2i(x, z), plot), size)).cells.size() == plot.x * plot.y:
				o = Vector2i(x, z)
	var wanted := PackedInt32Array()
	for cell: int in FieldPlan.rect_cells(Rect2i(o, plot), size):
		@warning_ignore("integer_division")
		var c := Vector2i(cell % size, cell / size) - o
		if c.x + c.y > 3 and (plot.x - 1 - c.x) + c.y > 4 and c.x + (plot.y - 1 - c.y) > 2:
			wanted.append(cell)
	var b: Building = sim.buildings.buildings[sim.buildings.place_field(&"stud", wanted)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * (o.y + (plot.y >> 1)) + o.x + (plot.x >> 1)
	_clear_around(game, middle, 24.0)
	if part == "stud_look":
		_hour(sim, 10)
		for p: float in [0.5, 0.9]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 30.0, 26.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	var h := sim.horse_keeping.herd(b)
	sim.horse_keeping._buy(h)
	h.coming = FarmHerd.Coming.HOME
	for i: int in 2:
		h.add(false, sim.tick - HorseKeeping.HORSE_GROWS * 2)
	for i: int in 2:
		h.add(i == 1, sim.tick - [300, 5000][i]).mother = h.sheep[1 + i].id
	_look(game, middle, 30.0, 20.0)
	await _frames(3)
	var node: StudNode = game.buildings_view.field(b.id)
	var cell_of := func(p: Vector2) -> int: return sim.region.index(floori(p.x), floori(p.y))
	var barn: int = cell_of.call(Vector2(node.shed.origin.x, node.shed.origin.z))
	var open := rad_to_deg(node.shed.basis.get_euler().y) + 45.0
	if part == "stud_look":
		_run_stud(game, 10.0)
		for yaw: float in [30.0, 120.0, 210.0, 300.0]:
			_look(game, middle, yaw, 24.0)
			await _frames(10)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, barn, open, 10.0)
		await _frames(10)
		_save(out, "barn")
		_look(game, middle, 30.0, 85.0)
		await _frames(10)
		_save(out, "far")
	elif part == "stud_herd":
		_hour(sim, 13)
		for i: int in 6:
			_run_stud(game, 13.0)
			var s := h.sheep[[1, 0, 6, 2, 3, 7][i]]
			_look(game, cell_of.call(game.stud._all[Vector2i(b.id, s.id)].at), 25.0 + 50.0 * i, 5.0 if i % 2 == 0 else 8.0)
			await _frames(6)
			_save(out, "herd_%d" % i)
	elif part == "stud_night":
		_hour(sim, 18)
		for i: int in 4:
			_run_stud(game, 25.0)
			_look(game, barn, open, 12.0)
			await _frames(6)
			_save(out, "night_%d" % i)
	elif part == "stud_ui":
		_hour(sim, 11)
		game.build_tool.selected.emit(b.id)
		await _frames(40)
		_save(out, "panel")
		game.build_tool.selected.emit(0)
		game.build_bar.open(4)
		await _frames(20)
		_save(out, "cards")
		game.build_bar.open(game.build_bar.group)
		game.field_tool.start(&"stud")
		await _frames(10)
		_save(out, "draw")
	else:
		_hour(sim, 8)
		var c: Citizen = sim.workforce.workers_of(b.id)[0]
		for i: int in 900:
			if c.act == Citizen.Act.WORK and c.walk == null:
				break
			sim.step()
		var tug := part == "stud_tug"
		h.chore = {"stud_tug": FarmHerd.Chore.TUG, "stud_brush": FarmHerd.Chore.BRUSH, "stud_hoof": FarmHerd.Chore.HOOF, "stud_lunge": FarmHerd.Chore.LUNGE}[part]
		h.target = h.sheep[1].id
		h.chore_from = sim.tick
		h.chore_until = sim.tick + 60
		c.until_tick = sim.tick + 60
		_run_stud(game, 0.3)
		var free := size * (o.y + 6) + o.x + 5
		var way := Vector2.ZERO
		for cell: int in node.open_cells:
			var p := Walk.centre(cell, size)
			if way == Vector2.ZERO or p.distance_to(node.inside) > way.distance_to(node.inside) and node.free_at(p + Vector2(4, 0)) and node.free_at(p - Vector2(4, 0)) and node.free_at(p + Vector2(0, 4)) and node.free_at(p - Vector2(0, 4)):
				way = p
				free = cell
		for s: FarmHerd.Sheep in h.sheep:
			var one: SheepView.Beast = game.stud._all[Vector2i(b.id, s.id)]
			if one.at.distance_to(way) < 4.0:
				one.at = node.shearing
			one.way.clear()
		var patient: SheepView.Beast = game.stud._all[Vector2i(b.id, h.target)]
		patient.at = way
		patient.in_bed = false
		node.cow = Vector3.INF
		for i: int in 6:
			_run_stud(game, 3.0 if tug else 2.0)
			var at := node.shepherd(h, sim.tick).at
			_look(game, free if part != "stud_lunge" and not tug else cell_of.call(Vector2(at.x, at.z)), rad_to_deg(at.w) + (70.0 if tug else 60.0 * i), 8.0 if tug else 11.0 if part == "stud_lunge" else 6.5)
			await _frames(8)
			_save(out, "%d" % i)


## The dairy: its two looks from all sides (dairy_look), stages (dairy_site), the work (dairy_work), opened (dairy_open).
func _dairy(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(3, 0)
	sim.stockpile.add(&"bread", 90)
	var size := sim.region.size
	var o := Vector2i.ZERO
	for x: int in range(20, size - 40, 3):
		for z: int in range(20, size - 40, 3):
			if o == Vector2i.ZERO and _free(sim, Rect2i(x - 3, z - 3, 15, 15)) and sim.buildings.check(&"dairy", Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				o = Vector2i(x, z)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"dairy", o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * (o.y + 4) + o.x + 4
	_clear_around(game, middle, 20.0)
	_hour(sim, 10)
	if part == "dairy_site":
		for p: float in [0.1, 0.35, 0.6, 0.72, 0.9]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 25.0, 15.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	b.output[&"cheese"] = 30
	b.input[&"milk"] = 24
	if part == "dairy_look":
		for yaw: float in [20.0, 65.0, 155.0, 290.0]:
			_look(game, middle, yaw, 15.0)
			await _frames(10)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, middle, 20.0, 60.0)
		await _frames(10)
		_save(out, "far")
		return
	if part == "dairy_open":
		game.build_tool.selected.emit(b.id)
		for yaw: float in [20.0, 330.0]:
			_look(game, middle, yaw, 13.0)
			await _frames(30)
			_save(out, "open_%d" % roundi(yaw))
		return
	b.output[&"cheese"] = 14
	_hour(sim, 8)
	b.output[&"cheese"] = 14
	b.input[&"milk"] = 24
	var def: BuildingDef = sim.building_defs[&"dairy"]
	var done: Dictionary[int, bool] = {}
	for i: int in 700:
		sim.step()
		game.citizens_view._process(0.0)
		b.output[&"cheese"] = mini(b.output.get(&"cheese", 0), 16)
		b.input[&"milk"] = 20
		var p := ProductionSystem.smooth_progress(b, def, 0.0)
		var n := [0.3, 0.5, 0.57, 0.75, 0.82, 0.94].find_custom(func(at: float) -> bool: return absf(p - at) < 0.012)
		if b.cycle_active and n >= 0 and not done.has(n) and not sim.workforce.workers_of(b.id).is_empty() and sim.workforce.workers_of(b.id)[0].act == Citizen.Act.WORK and sim.workforce.workers_of(b.id)[0].walk == null:
			done[n] = true
			var at := DairyWork.place(p)
			var w := BuildingModels.within(b, Transform3D(Basis.IDENTITY, Vector3(at.x, 0, at.y))).origin
			_look(game, sim.region.index(floori(w.x), floori(w.z)), -15.0 if n == 0 else -50.0, 6.0)
			_arrive(game)
			await _frames(6)
			_save(out, "work_%d" % n)
		if done.size() == 6:
			break


## People at the harbour tavern on a quay: by day (tavern_day), what they do (tavern_do), in the evening (tavern_evening),
## the parrot (tavern_parrot), inside in the rain (tavern_rain).
func _tavern_people(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var size := sim.region.size
	sim.setup.free_building = true
	sim.population.add_settlers(6, 0)
	sim.stockpile.add_all({&"bread": 400, &"beer": 60, &"cider": 40, &"fish": 60, &"cheese": 60} as Dictionary[StringName, int])
	var shape := RegionShape.of(sim.region)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	sim.roads.build(at + Vector2i(-12, -1), at + Vector2i(11, 15), RoadSystem.Kind.QUAY_HIGH)
	sim.roads.build(at + Vector2i(12, -1), at + Vector2i(32, 15), RoadSystem.Kind.QUAY_HIGH)
	sim.roads.build(at + Vector2i(-34, -1), at + Vector2i(-13, 15), RoadSystem.Kind.QUAY_HIGH)
	var o := Vector2i.ZERO
	for z: int in range(at.y + 6, at.y - 24, -1):
		for x: int in range(at.x - 36, at.x + 22):
			if o == Vector2i.ZERO and sim.buildings.check(&"tavern", Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				o = Vector2i(x, z)
	print("tavern at ", o - at)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"tavern", o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * (o.y + 7) + o.x + 7
	_clear_around(game, middle, 26.0)
	sim.buildings._on_finished({"data": {"id": b.id}})
	b.input.assign({&"beer": 9, &"cider": 9, &"fish": 5, &"cheese": 5})
	_hour(sim, 21 if part == "tavern_evening" else 13)
	while b.workers < 2 or sim.workforce.workers_of(b.id).any(func(c: Citizen) -> bool: return c.act != Citizen.Act.WORK or c.walk != null):
		if part == "tavern_evening":
			break
		sim.step()
	var goods: Array[StringName] = [&"beer", &"cider", &"beer", &"beer", &"fish", &"cheese"]
	for i: int in (6 if part != "tavern_evening" else 5):
		var g := TavernLife.Guest.new()
		g.building = b.id
		g.number = i
		g.seat = [2, 3, 6, 7, 0, 5][i]
		g.phase = TavernLife.Phase.SITTING
		g.cell = sim.routine.door_cell(b)
		g.since = sim.tick - 30
		g.until = sim.tick + 9999
		g.good = goods[i]
		sim.tavern.sailors.append(g)
	if part == "tavern_evening":
		sim.tavern.evening.clear()
		var place := [9, 10, 8, 1, 4]
		for c: Citizen in sim.population.citizens.values():
			if place.is_empty() or c.workplace_id == b.id:
				continue
			sim.tavern.evening[c.id] = [b.id, place.pop_front(), 0, 1440]
			sim.tavern.treated[c.id] = &"cider"
			c.walk = null
			c.act = Citizen.Act.TAVERN
			c.building_id = b.id
			c.cell = sim.routine.door_cell(b)
			game.tavern._since[c.id] = sim.tick - 50.0
	_arrive(game)
	game._ui.visible = false
	game.citizens_view._stations_old = true
	var views: Array = [[25.0, 38.0, 0.0], [20.0, 12.0, 6.0], [330.0, 10.0, 9.0], [160.0, 24.0, 5.0]]
	if part == "tavern_do":
		views = []
		for i: int in 4:
			views.append([-25.0, 7.0, 4.2])
	elif part == "tavern_parrot":
		views = []
		var parrot: Parrot = game.tavern._houses[b.id].parrot if game.tavern._houses.has(b.id) else null
		await _frames(4)
		parrot = game.tavern._houses[b.id].parrot
		for i: int in 9:
			_look_at(game, b, Vector3(-1.9, 1.5, 2.2) if i in [2, 3, 4, 5] else Vector3(0.3, 1.5, 1.6), 0.0, 7.5 if i in [2, 3, 4, 5] else 4.5)
			if i == 1:
				parrot.does = Parrot.Does.GO
				parrot.victim = 3
				parrot.goal = game.tavern._world(b, Vector4(TavernModels.TABLES[0].x, TavernModels.FLOOR + TavernModels.TABLE_TOP + 0.02, TavernModels.TABLES[0].y - 0.2, 0)).origin
				parrot.since = 0.0
			parrot.live(0.95 if i else 0.1, {}, false)
			await _frames(3)
			_save(out, "parrot_%d" % i)
		return
	elif part == "tavern_rain":
		game.build_tool.selected.emit(b.id)
		while not sim.tavern.indoors():
			sim.step()
		for g: TavernLife.Guest in sim.tavern.sailors:
			g.phase = TavernLife.Phase.SITTING
			g.walk = null
			g.until = sim.tick + 9999
		views = [[20.0, 14.0, 0.0], [330.0, 11.0, 5.0], [20.0, 11.0, 7.0]]
	var i := 0
	for v: Array in views:
		_look_at(game, b, Vector3(-1.0, 1.3, 2.6) if part != "tavern_rain" else Vector3(-1.0, 1.2, -2.0), v[0], v[1])
		game.citizens_view._seconds += v[2]
		game.tavern._seconds += v[2]
		await _frames(12)
		_save(out, "%s_%d" % [part.trim_prefix("tavern_"), i])
		i += 1


func _look_at(game: Node, b: Building, at: Vector3, yaw: float, distance: float) -> void:
	game.rig.target = BuildingModels.within(b, Transform3D(Basis(), at)).origin
	game.rig.yaw = deg_to_rad(yaw)
	game.rig.distance = distance
	game.rig.snap()
	game.rig.target.y = BuildingModels.within(b, Transform3D(Basis(), at)).origin.y
	game.rig._shown_target = game.rig.target
	game.rig._place()


## The harbour tavern: its looks (tavern_look), how it is built (tavern_site), looking in (tavern_open); the same of the inn (inn_look, ...).
func _tavern(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var what := StringName(part.get_slice("_", 0))
	part = part.trim_prefix(what + "_")
	sim.setup.free_building = true
	sim.population.add_settlers(4, 0)
	sim.stockpile.add(&"bread", 90)
	var size := sim.region.size
	var o := Vector2i.ZERO
	for x: int in range(20, size - 40, 3):
		for z: int in range(20, size - 40, 3):
			if o == Vector2i.ZERO and _free(sim, Rect2i(x - 3, z - 3, 21, 19)) and sim.buildings.check(what, Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				o = Vector2i(x, z)
	var b: Building = sim.buildings.buildings[sim.buildings.place(what, o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * (o.y + 6) + o.x + 7
	_clear_around(game, middle, 26.0)
	_hour(sim, 10)
	if part == "site":
		for p: float in [0.08, 0.25, 0.5, 0.65, 0.8, 0.95]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 25.0, 21.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	if part == "look":
		for yaw: float in [20.0, 330.0, 65.0, 155.0, 250.0]:
			_look(game, middle, yaw, 19.0)
			await _frames(10)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, middle, 20.0, 75.0)
		await _frames(10)
		_save(out, "far")
		game.build_bar.open(1)
		await _frames(10)
		_save(out, "cards")
		return
	if part == "roof":
		game._ui.visible = false
		_look_at(game, b, Vector3(3.0, 4.2, -2.0), 60.0, 11.0)
		await _frames(10)
		_save(out, "roof_a")
		_look_at(game, b, Vector3(3.0, 4.2, -2.0), 10.0, 11.0)
		await _frames(10)
		_save(out, "roof_b")
		return
	if part == "open":
		game.build_tool.selected.emit(b.id)
		for yaw: float in [20.0, 330.0, 200.0]:
			_look(game, middle, yaw, 14.0)
			await _frames(30)
			_save(out, "open_%d" % roundi(yaw))
		return


## The salt works: their looks (salt_look), how they are built (salt_site), looking in (salt_open), at work: salt (salt_work),
## fish (salt_fish) and cabbage (salt_cabbage).
func _salt(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.gifts.land = &"islands"
	sim.population.add_settlers(3, 0)
	sim.stockpile.add(&"bread", 90)
	var size := sim.region.size
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var o := Vector2i.ZERO
	var turn := 0
	for r: int in range(0, size / 2, 3):
		for x: int in range(-r, r + 1, 3):
			for z: int in range(-r, r + 1, 3 if absi(x) == r else maxi(r * 2, 1)):
				for q: int in 4:
					var at := camp + Vector2i(x, z)
					# the pans towards the sea
					if o == Vector2i.ZERO and sim.region.in_bounds(at.x - 8, at.y - 8) and sim.region.in_bounds(at.x + 30, at.y + 30) \
							and sim.buildings.check(&"salt_works", at, q) == BuildingSystem.Problem.NONE:
						var d := Vector2(0, 1).rotated(-q * PI * 0.5)
						var front := Vector2(at) + Vector2(BuildingSystem.rotated_size(sim.building_defs[&"salt_works"], q)) * 0.5 + d * 13.0
						if sim.region.is_water(int(front.x), int(front.y)):
							o = at
							turn = q
		if o != Vector2i.ZERO:
			break
	print("salt works at ", o, " turned ", turn)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"salt_works", o, turn)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * int(b.middle().y) + int(b.middle().x)
	var face := turn * 90.0
	_clear_around(game, middle, 14.0)
	_hour(sim, 10)
	if part == "salt_site":
		for p: float in [0.1, 0.3, 0.45, 0.6, 0.75, 0.93]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, face + 25.0, 19.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	_hour(sim, 9)
	var recipe := 1 if part == "salt_fish" else 2 if part == "salt_cabbage" else 0
	var stock := func() -> void:
		b.input.clear()
		b.input[&"wood"] = 12
		if recipe:
			b.input[[&"wood", &"fish", &"cabbages"][recipe]] = 12
			b.input[&"salt"] = 3
			b.input[&"wood"] = 0
		b.output[&"salt"] = 23
		b.output[&"salted_fish"] = 14
		b.output[&"sauerkraut"] = 14
	stock.call()
	if part == "salt_look":
		for yaw: float in [25.0, 335.0, 70.0, 180.0]:
			_look(game, middle, face + yaw, 18.0)
			await _frames(12)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, middle, face + 25.0, 60.0)
		await _frames(10)
		_save(out, "far")
		return
	if part == "salt_open":
		game.build_tool.selected.emit(b.id)
		_look(game, middle, face + 25.0, 15.0)
		await _frames(30)
		_save(out, "open")
		return
	var def: BuildingDef = sim.building_defs[&"salt_works"]
	var goals: Array[float] = [0.1, 0.42, 0.7, 0.88]
	if recipe:
		goals = [0.15, 0.5, 0.7, 0.9]
	elif part == "salt_yoke":
		goals = [0.5]
	for i: int in 400:
		sim.step()
		stock.call()
		var who := sim.workforce.workers_of(b.id)
		if who.size() > 1 and who.all(func(c: Citizen) -> bool: return c.act == Citizen.Act.WORK and c.walk == null) and b.status == ProductionSystem.Status.WORKING:
			break
	game.runner.clock.set_paused(true)
	b.cycle_active = true
	b.recipe = recipe
	if part == "salt_yoke":
		for at: float in [0.5, 0.58]:
			b.work = roundi(at * ProductionSystem.cycle_work(b, def))
			game.citizens_view._process(0.0)
			if at < 0.55:
				_arrive(game)
				await _frames(3)
		_look_at(game, b, Vector3(1.6, 0.8, 0.8), face + 35.0, 8.0)
		for k: int in 8:
			sim.step()
			b.work = roundi(0.58 * ProductionSystem.cycle_work(b, def))
			game.citizens_view._process(0.0)
			await _frames(1)
			_save(out, "yoke_%d" % k)
		return
	for n: int in goals.size():
		b.work = roundi(goals[n] * ProductionSystem.cycle_work(b, def))
		for one: int in 2:
			var at := SaltWork.place(one, goals[n], recipe)
			_look_at(game, b, Vector3(at.x, 0.8, at.y), face + ([75.0, 40.0, -35.0, 25.0][n] if one == 0 else 15.0), 6.0)
			game.citizens_view._process(0.0)
			_arrive(game)
			await _frames(6)
			_save(out, "work_%d_%d" % [n, one])
			if n == 3 and one == 0 and recipe == 0:
				for k: int in 3:
					game.citizens_view._seconds = floorf(game.citizens_view._seconds / 5.5) * 5.5 + [6.8, 8.3, 8.7][k]
					await _frames(1)
					_save(out, "taste_%d" % k)


## The apiary: its looks (apiary_look), how it is built (apiary_site), looking in (apiary_open), at work (apiary_work).
func _apiary(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.gifts.land = &"woods"
	sim.population.add_settlers(2, 0)
	sim.stockpile.add(&"bread", 90)
	var size := sim.region.size
	var o := Vector2i.ZERO
	for x: int in range(20, size - 40, 3):
		for z: int in range(20, size - 40, 3):
			if o == Vector2i.ZERO and _free(sim, Rect2i(x - 3, z - 3, 16, 15)) and sim.buildings.check(&"apiary", Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				o = Vector2i(x, z)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"apiary", o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * (o.y + 4) + o.x + 5
	_clear_around(game, middle, 18.0)
	_hour(sim, 10)
	if part == "apiary_site":
		for p: float in [0.1, 0.3, 0.5, 0.65, 0.82, 0.93]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 25.0, 15.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	_hour(sim, 9)
	b.output[&"honey"] = 13
	if part == "apiary_look":
		for yaw: float in [20.0, 330.0, 65.0, 155.0]:
			_look(game, middle, yaw, 14.0)
			await _frames(12)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, middle, 20.0, 60.0)
		await _frames(10)
		_save(out, "far")
		return
	if part == "apiary_open":
		game.build_tool.selected.emit(b.id)
		_look(game, middle, 20.0, 12.0)
		await _frames(30)
		_save(out, "open")
		return
	if part == "apiary_bear":
		b.output[&"honey"] = 14
		for i: int in 1500:
			b.output[&"honey"] = maxi(b.output.get(&"honey", 0), 9)
			sim.step()
			if sim.bear.here():
				break
		var bear := sim.bear
		for shot: Array in [["comes", BearVisits.Act.COMES, 0.8], ["eats", BearVisits.Act.EATS, 16 * 60], ["eats_b", BearVisits.Act.EATS, 16 * 60 + 35], ["goes", BearVisits.Act.GOES, 0.06]]:
			for i: int in 400:
				var part_ := float(sim.calendar.minute_of_day(sim.tick))
				if bear.walk:
					part_ = (sim.tick - bear.walk.depart_tick) / float(maxi(bear.walk.arrive_tick - bear.walk.depart_tick, 1))
				if bear.act == shot[1] and part_ >= shot[2]:
					break
				sim.step()
			print("bear ", shot[0], " act ", bear.act, " minute ", sim.calendar.minute_of_day(sim.tick))
			var at := bear.at(sim.tick)
			game.bear.step(3.0, sim.tick)
			for yaw: float in [35.0, 110.0]:
				_look(game, size * int(at.y) + int(at.x), yaw, 8.0)
				game.runner.clock.set_paused(true)
				await _frames(20)
				_save(out, "%s_%d" % [shot[0], roundi(yaw)])
		return
	var def: BuildingDef = sim.building_defs[&"apiary"]
	var done: Dictionary[int, bool] = {}
	for i: int in 700:
		sim.step()
		game.citizens_view._process(0.0)
		b.output[&"honey"] = clampi(b.output.get(&"honey", 0), 9, 13)
		var p := ProductionSystem.smooth_progress(b, def, 0.0)
		var n := [0.07, 0.23, 0.46, 0.64, 0.82, 0.94].find_custom(func(at: float) -> bool: return absf(p - at) < 0.012)
		var who := sim.workforce.workers_of(b.id)
		if b.cycle_active and n >= 0 and not done.has(n) and not who.is_empty() and who[0].act == Citizen.Act.WORK and who[0].walk == null:
			done[n] = true
			var at := ApiaryWork.place(p)
			_look_at(game, b, Vector3(at.x, 0.7, at.y), 130.0 if n == 0 else 80.0 if n < 3 else 50.0, 5.0)
			_arrive(game)
			await _frames(6)
			_save(out, "work_%d" % n)
		if done.size() == 6:
			break


## The house of cider and beer: its looks (brewery_look), how it is built (brewery_site), looking in (brewery_open), cider
## (brewery_cider) and beer (brewery_beer) being made.
func _brewery(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(3, 0)
	sim.stockpile.add(&"bread", 90)
	var size := sim.region.size
	var o := Vector2i.ZERO
	for x: int in range(20, size - 40, 3):
		for z: int in range(20, size - 40, 3):
			if o == Vector2i.ZERO and _free(sim, Rect2i(x - 3, z - 3, 19, 17)) and sim.buildings.check(&"brewery", Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				o = Vector2i(x, z)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"brewery", o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * (o.y + 5) + o.x + 6
	_clear_around(game, middle, 24.0)
	_hour(sim, 10)
	if part == "brewery_site":
		for p: float in [0.1, 0.3, 0.5, 0.65, 0.82, 0.93]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 25.0, 19.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	var stock := func() -> void:
		b.output[&"cider"] = 11
		b.output[&"beer"] = 9
		b.input[&"apples"] = 20
		b.input[&"grain"] = 6
		b.input[&"hops"] = 6
	stock.call()
	if part == "brewery_look":
		for yaw: float in [20.0, 330.0, 65.0, 155.0, 250.0]:
			_look(game, middle, yaw, 18.0)
			await _frames(10)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, middle, 20.0, 70.0)
		await _frames(10)
		_save(out, "far")
		game.build_bar.visible = false
		_look(game, middle - 3 * size, 15.0, 21.0)
		await _frames(10)
		_save(out, "whole")
		return
	if part == "brewery_open":
		game.build_tool.selected.emit(b.id)
		for yaw: float in [20.0, 200.0]:
			_look(game, middle, yaw, 15.0)
			await _frames(30)
			_save(out, "open_%d" % roundi(yaw))
		return
	var mead := part == "brewery_mead"
	var beer := part in ["brewery_mead", "brewery_beer", "brewery_stir", "brewery_taste"]
	_hour(sim, 8)
	var def: BuildingDef = sim.building_defs[&"brewery"]
	var done: Dictionary[int, bool] = {}
	var ats: Array[float] = [0.1, 0.3, 0.55, 0.72, 0.87, 0.94]
	if beer:
		ats = [0.15, 0.38, 0.52, 0.68, 0.86, 0.94]
	if part in ["brewery_stir", "brewery_taste", "brewery_press", "brewery_mill"]:
		# the same thing from close by, moment after moment
		ats = [{"brewery_stir": 0.15, "brewery_taste": 0.9, "brewery_press": 0.6, "brewery_mill": 0.15}[part]]
	for i: int in 900:
		stock.call()
		b.input.erase(&"apples" if beer else &"hops")
		if mead:
			b.input.erase(&"hops")
			b.input[&"honey"] = 9
			b.output[&"mead"] = 7
		sim.step()
		game.citizens_view._process(0.0)
		var p := ProductionSystem.smooth_progress(b, def, 0.0)
		var n := ats.find_custom(func(at: float) -> bool: return absf(p - at) < 0.014)
		var there := sim.workforce.workers_of(b.id).filter(func(c: Citizen) -> bool: return c.act == Citizen.Act.WORK and c.walk == null)
		if b.cycle_active and b.second == beer and n >= 0 and not done.has(n) and there.size() == 2:
			done[n] = true
			var a := BreweryWork.place(0, p, beer)
			var c := BreweryWork.place(1, p, beer)
			var at := a if n % 2 == 0 else c
			var w := BuildingModels.within(b, Transform3D(Basis.IDENTITY, Vector3(at.x, 0, at.y))).origin
			_arrive(game)
			if ats.size() == 1:
				for k: int in 9:
					_look(game, sim.region.index(floori(w.x), floori(w.z)), 60.0 if part == "brewery_stir" else -40.0 if part == "brewery_press" else 25.0, 5.0)
					if part == "brewery_taste":
						var t := BreweryWork.place(1, p, beer)
						var h := BuildingModels.within(b, Transform3D(Basis.IDENTITY, Vector3(t.x, 0, t.y))).origin
						_look(game, sim.region.index(floori(h.x), floori(h.z)), 20.0, 6.0)
					if part == "brewery_mill":
						sim.step()
					var away := Vector3(sin(game.rig.yaw), 0, cos(game.rig.yaw))
					game.rig.target -= away * 1.7
					game.rig.snap()
					game.citizens_view._seconds += 0.55
					game.citizens_view._process(0.0)
					await _frames(3)
					_save(out, "moment_%d" % k)
				break
			_look(game, sim.region.index(floori(w.x), floori(w.z)), 30.0 if n % 2 == 0 else -20.0, 7.0)
			await _frames(6)
			_save(out, "work_%d" % n)
			stock.call()
			_look(game, middle, 5.0, 13.0)
			await _frames(4)
			_save(out, "yard_%d" % n)
		if done.size() == ats.size():
			break


## So many seconds of the game for the sheep, without drawing them.
func _run_sheep(game: Node, seconds: float) -> void:
	var sim: Simulation = game.runner.simulation
	for i: int in roundi(seconds * 10.0):
		if i % 3 == 0:
			sim.step()
			game.citizens_view._process(0.0)
		game.sheep.step(0.1, sim.tick + (i % 3) / 3.0, 1.0, Vector2(game.rig.target.x, game.rig.target.z), 10.0)


## A pasture: looks and stages (sheep_look), a day of the herd (sheep_day), what the shepherd does (sheep_work), the night
## (sheep_night), the way home (sheep_led), dung for a field (sheep_dung), the cards and the panel (sheep_ui).
func _sheep(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(4, 0)
	sim.stockpile.add(&"bread", 90)
	var size := sim.region.size
	var o := Vector2i.ZERO
	var plot := Vector2i(16, 12)
	for x: int in range(20, size - 40, 3):
		for z: int in range(20, size - 40, 3):
			var rect := Rect2i(x - 2, z - 2, plot.x + 4, plot.y + 4)
			if o == Vector2i.ZERO and _free(sim, rect) and sim.buildings.plan_field(&"sheep_pasture", FieldPlan.rect_cells(Rect2i(Vector2i(x, z), plot), size)).cells.size() == plot.x * plot.y:
				o = Vector2i(x, z)
	var wanted := PackedInt32Array()
	for cell: int in FieldPlan.rect_cells(Rect2i(o, plot), size):
		# not a plain rectangle
		@warning_ignore("integer_division")
		var c := Vector2i(cell % size, cell / size) - o
		if c.x + c.y > 2 and (plot.x - 1 - c.x) + c.y > 3 and c.x + (plot.y - 1 - c.y) > 1:
			wanted.append(cell)
	var b: Building = sim.buildings.buildings[sim.buildings.place_field(&"sheep_pasture", wanted)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * (o.y + (plot.y >> 1)) + o.x + (plot.x >> 1)
	_clear_around(game, middle, 20.0)
	if part == "sheep_look":
		_hour(sim, 10)
		for p: float in [0.3, 0.7, 0.9]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 30.0, 24.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	var h := sim.shepherding.herd(b)
	if part not in ["sheep_led", "sheep_ship"]:
		sim.shepherding._buy(h)
		h.coming = FarmHerd.Coming.HOME
		for i: int in 4:
			var s := h.add(false, sim.tick - Shepherding.GROW_TICKS * 2, [Shepherding.FLEECE, 0, 8000, Shepherding.FLEECE][i])
			s.mother = 0
		for i: int in 3:
			h.add(false, sim.tick - [300, 4000, 8500][i], 0).mother = h.sheep[1 + i].id
	_look(game, middle, 30.0, 20.0)
	await _frames(3)
	var node: PastureNode = game.buildings_view.field(b.id)
	var cell_of := func(p: Vector2) -> int: return sim.region.index(floori(p.x), floori(p.y))
	if part == "sheep_look":
		b.output[&"wool"] = 14
		_run_sheep(game, 8.0)
		for yaw: float in [30.0, 120.0, 210.0]:
			_look(game, middle, yaw, 22.0)
			await _frames(10)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, cell_of.call(Vector2(node.shed.origin.x, node.shed.origin.z)), 30.0, 9.0)
		await _frames(10)
		_save(out, "shed")
		_look(game, cell_of.call(node.inside), 30.0, 7.0)
		await _frames(10)
		_save(out, "gate")
		_look(game, middle, 30.0, 85.0)
		await _frames(10)
		_save(out, "far")
	elif part == "sheep_day":
		_hour(sim, 11)
		h.sheep[0].wool = 0
		for i: int in 6:
			_run_sheep(game, 9.0)
			var at: Vector3 = game.sheep.places(b.id)[[0, 5, 9, 4, 8, 10][i]]
			_look(game, cell_of.call(Vector2(at.x, at.z)), 150.0 + 25.0 * i, 7.0 if i % 2 == 0 else 11.0)
			await _frames(6)
			_save(out, "day_%d" % i)
	elif part == "sheep_night":
		_hour(sim, 18)
		for i: int in 4:
			_run_sheep(game, 12.0)
			_look(game, cell_of.call(Vector2(node.shed.origin.x, node.shed.origin.z)), rad_to_deg(node.shed.basis.get_euler().y) + 45.0, 12.0)
			await _frames(6)
			_save(out, "night_%d %d" % [i, sim.calendar.minute_of_day(sim.tick)])
	elif part == "sheep_ship":
		var shape := RegionShape.of(sim.region)
		var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
		while not sim.region.is_water(at.x, at.y + 1):
			at.y += 1
		sim.roads.build(at + Vector2i(-10, -1), at + Vector2i(9, 13), RoadSystem.Kind.QUAY_HIGH)
		var foot := at
		while sim.roads.has_deck(sim.region.index(foot.x, foot.y - 1)):
			foot.y -= 1
		sim.roads.build(foot + Vector2i(0, -1), foot + Vector2i(0, -14), RoadSystem.Kind.DIRT)
		for i: int in 20000:
			if h.coming == FarmHerd.Coming.LANDING and sim.tick > h.land_tick - 4:
				break
			sim.step()
		var cell: int = cell_of.call((Vector2(sim.harbour.ship.berth.foot) + Vector2(sim.harbour.ship.berth.place)) * 0.5)
		for i: int in 5:
			_look(game, cell, -135.0, 9.0)
			_run_sheep(game, 1.8)
			await _frames(6)
			_save(out, "ship_%d" % i)
		_look(game, cell, -135.0, 20.0)
		await _frames(6)
		_save(out, "ship_wide")
	elif part == "sheep_winter":
		var tick := 18 * GameCalendar.MINUTES_PER_DAY + 9 * 60 + 40
		sim.tick = tick
		h.hay = 60
		h.fed_until = tick + 21 * 60
		h.watered_day = 18
		await _frames(30)
		_run_sheep(game, 14.0)
		for i: int in 2:
			_look(game, cell_of.call(Vector2(node.rack.origin.x, node.rack.origin.z)), 30.0 + 90.0 * i, 10.0)
			await _frames(20)
			_save(out, "winter_%d" % i)
	elif part == "sheep_dung":
		var field: Building = null
		for r: int in range(10, 40, 3):
			for i: int in 12:
				var q := Vector2i((b.middle() + Vector2.from_angle(i * TAU / 12.0) * r).floor())
				var cells := FieldPlan.rect_cells(Rect2i(q, Vector2i(9, 7)), size)
				if field == null and sim.buildings.plan_field(&"field", cells).cells.size() == 63:
					field = sim.buildings.buildings[sim.buildings.place_field(&"field", cells)]
					sim.scheduler.cancel(field.finish_event)
					sim.buildings._on_finished({"data": {"id": field.id}})
		_hour(sim, 9)
		h.dung = Shepherding.DUNG_LOAD
		var saved := false
		for i: int in 1500:
			sim.step()
			game.citizens_view._process(0.0)
			var c: Citizen = sim.workforce.workers_of(b.id)[0]
			if c.basket_good == Shepherding.DUNG and c.act == Citizen.Act.GATHER and (not saved and c.walk and c.walk.progress(sim.tick) > 4.0 or saved and c.basket == Shepherding.SPREADS and sim.tick % 4 == 0):
				var p: Vector4 = game.citizens_view.position_of(c, sim.tick)
				_look(game, cell_of.call(Vector2(p.x, p.z)), 30.0, 6.0)
				game.citizens_view._process(1.0)
				await _frames(25)
				_save(out, "dung_%d" % i)
				if saved:
					break
				saved = true
	elif part == "sheep_ui":
		_hour(sim, 11)
		game.build_tool.selected.emit(b.id)
		await _frames(40)
		_save(out, "panel")
		game.build_tool.selected.emit(0)
		game.build_bar.open(3)
		await _frames(20)
		_save(out, "cards")
		game.build_bar.open(game.build_bar.group)
		game.field_tool.start(&"sheep_pasture")
		await _frames(10)
		_save(out, "draw")
	elif part == "sheep_led":
		_hour(sim, 9)
		var from := node.outside + (node.outside - node.inside) * 14.0
		for i: int in 200:
			var cell: int = cell_of.call(from + Vector2.from_angle(i) * i * 0.1)
			if sim.region.is_walkable(cell) if sim.region.has_method("is_walkable") else true:
				h.cell = cell
				break
		sim.shepherding._buy(h)
		h.coming = FarmHerd.Coming.WAITING
		_look(game, h.cell, 30.0, 8.0)
		await _frames(6)
		_save(out, "waits")
		var last := -1
		for i: int in 900:
			_run_sheep(game, 0.3)
			if h.coming == FarmHerd.Coming.LED:
				last += 1
				if last % 22 == 14:
					var at: Vector3 = game.sheep.places(b.id)[0]
					_look(game, cell_of.call(Vector2(at.x, at.z)), 30.0, 9.0)
					await _frames(6)
					_save(out, "led_%03d" % last)
			elif h.coming == FarmHerd.Coming.HOME:
				for k: int in 3:
					_look(game, cell_of.call(node.inside), 30.0, 11.0)
					await _frames(6)
					_save(out, "home_%d" % k)
					_run_sheep(game, 2.5)
				break
	else:
		_hour(sim, 7)
		h.hay = 40
		for chore: int in [FarmHerd.Chore.WATER, FarmHerd.Chore.SHEAR, FarmHerd.Chore.MOW, FarmHerd.Chore.HAY, FarmHerd.Chore.WATCH, FarmHerd.Chore.RAKE]:
			var c: Citizen = sim.workforce.workers_of(b.id)[0]
			for i: int in 900:
				if c.act == Citizen.Act.WORK and c.walk == null and h.coming == FarmHerd.Coming.HOME:
					break
				sim.step()
			h.chore = chore as FarmHerd.Chore
			h.chore_from = sim.tick
			h.chore_until = sim.tick + 60
			c.until_tick = sim.tick + 60
			if chore == FarmHerd.Chore.HAY:
				h.fed_until = sim.tick + 22 * 60
			if chore == FarmHerd.Chore.SHEAR:
				h.target = h.sheep[2].id
			_run_sheep(game, 7.0)
			var at := node.shepherd(h, sim.tick).at
			_look(game, cell_of.call(Vector2(at.x, at.z)), 30.0 if chore != FarmHerd.Chore.SHEAR else 60.0, 6.0)
			for k: int in 2:
				await _frames(8)
				_save(out, "work_%d_%d" % [chore, k])
				_run_sheep(game, 0.8 if chore != FarmHerd.Chore.SHEAR else 6.5)
			h.chore = FarmHerd.Chore.NONE


func _granary(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(6, 0)
	sim.stockpile.add(&"bread", 40)
	var b: Building = sim.buildings.buildings[_place_apart(sim, &"granary")]
	var def: BuildingDef = sim.building_defs[b.def_id]
	var middle := sim.region.index(b.rect().get_center().x, b.rect().get_center().y)
	_clear_around(game, middle, 18.0)
	var goods: Dictionary[StringName, int] = {&"grain": 420, &"flour": 95, &"carrots": 46, &"onions": 38, &"beans": 20, &"pumpkins": 40, &"cabbages": 45, &"turnips": 14,
		&"fish": 40, &"meat": 25, &"berries": 8, &"mushrooms": 5, &"nuts": 6, &"apples": 9, &"herbs": 3}
	for good: StringName in goods:
		sim.stockpile.add(good, goods[good])
	if part == "granary_look":
		b.wanted_workers = 0
		_hour(sim, 10)
		for which: int in 3:
			while WorkshopModels.look_of(def, b) != which:
				sim.buildings.buildings.erase(b.id)
				game.buildings_view._remove(b.id)
				b.id += 1
				sim.buildings.buildings[b.id] = b
			sim.buildings.version += 1
			game.buildings_view._refresh(b.id)
			game.citizens_view._stations_old = true
			_look(game, middle, 30.0, 27.0)
			await _frames(12)
			_save(out, "look_%d" % which)
		for yaw: float in [-40.0, 130.0, 215.0]:
			_look(game, middle, yaw, 22.0)
			await _frames(12)
			_save(out, "around_%d" % roundi(yaw + 40.0))
		_look(game, middle, 25.0, 11.0)
		await _frames(12)
		_save(out, "near")
		_look(game, middle, 30.0, 90.0)
		await _frames(12)
		_save(out, "far")
		b.done = false
		game.buildings_view._remove(b.id)
		for p: float in [0.1, 0.4, 0.65, 0.85]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 30.0, 27.0)
			await _frames(12)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	if part == "granary_ui":
		game.build_bar.open(4)
		_look(game, middle, 30.0, 26.0)
		await _frames(20)
		_save(out, "cards")
		game.build_bar.open(game.build_bar.group)
		game.build_tool.start(&"granary")
		game.build_tool._set_origin(b.origin + Vector2i(5, 6))
		await _frames(20)
		_save(out, "nook_bad")
		game.build_tool._set_origin(b.origin + Vector2i(12, 1))
		await _frames(20)
		_save(out, "placing")
		game.build_tool.cancel()
		_hour(sim, 11)
		game.build_tool.selected.emit(b.id)
		await _frames(40)
		_save(out, "panel")
		return
	b.wanted_workers = 3
	_hour(sim, 6)
	_hour(sim, 10)
	if part == "granary_inside":
		game.buildings_view.open(b.id)
		for k: int in 1500:
			if GranaryWork.job(b, 0, sim.tick, 100) == GranaryWork.Job.POUR and sim.calendar.minute_of_day(sim.tick) in range(500, 1000):
				var first := sim.workforce.workers_of(b.id).filter(func(w: Citizen) -> bool: return w.walk == null and w.act == Citizen.Act.WORK and game.citizens_view._turn_of(w, b.id) == 0)
				if not first.is_empty():
					break
			sim.step()
		for t: float in [0.8, 3.0]:
			_look(game, sim.region.index(b.origin.x + 5, b.origin.y + 2), 215.0, 8.0)
			await _frames(30)
			game.citizens_view._seconds = t
			await _frames(1)
			_save(out, "pour_%d" % roundi(t))
		for yaw: float in [35.0, -20.0, 200.0]:
			_look(game, middle, yaw, 14.0)
			await _frames(40)
			_save(out, "inside_%d" % roundi(yaw + 20.0))
		_look(game, middle, 60.0, 9.0)
		await _frames(30)
		_save(out, "near")
		for good: StringName in goods:
			sim.stockpile.add(good, -sim.stockpile.amount(good))
		sim.stockpile.add(&"grain", 60)
		_look(game, middle, 35.0, 14.0)
		await _frames(30)
		_save(out, "nearly_empty")
		return
	if part == "granary_carry":
		var mill: Building = sim.buildings.buildings[_place_apart(sim, &"mill")]
		mill.paused = true
		var shots := 0
		for k: int in 4000:
			mill.output[&"flour"] = 40
			mill.output[&"grain"] = 40
			sim.step()
			if sim.calendar.minute_of_day(sim.tick) not in range(500, 1000):
				continue
			for w: Citizen in sim.workforce.workers_of(b.id):
				var h: Haul = sim.logistics.hauls.get(w.id)
				if h and h.loaded and w.walk and (h.good == &"grain") == (shots == 1) and shots < 2:
					await _frames(2)
					var p := game.citizens_view._place_of(w) as Vector3 if game.citizens_view.has_method("_place_of") else Vector3.ZERO
					_look(game, w.cell, 40.0 + 180.0 * shots, 9.0)
					if p != Vector3.ZERO:
						game.rig.target = p
						game.rig.snap()
					await _frames(12)
					_save(out, "carry_%d" % shots)
					shots += 1
			if shots == 2:
				return
		return
	# what a keeper does, exactly at some moments
	var view: CitizensView = game.citizens_view
	for goal: Array in [["hoist_a", 0, 2.2, 40.0], ["hoist_b", 0, 5.8, -30.0], ["turn_a", 1, 0.4, 60.0], ["turn_b", 1, 1.5, 60.0], ["pet_a", 2, 0.6, -30.0], ["pet_b", 2, 1.4, 40.0]]:
		for k: int in 2500:
			var ready := false
			for w: Citizen in sim.workforce.workers_of(b.id):
				ready = ready or (w.walk == null and w.act == Citizen.Act.WORK and view._turn_of(w, b.id) == 0)
			if ready and GranaryWork.job(b, 0, sim.tick, 100) == goal[1] and sim.tick % GranaryWork.SLOT > 25 and sim.calendar.minute_of_day(sim.tick) in range(500, 1000):
				break
			sim.step()
		view._process(0.0)
		await _frames(30)
		var place: Vector3 = GranaryWork.AT[goal[1]]
		var at := Transform3D(Basis(Vector3.UP, b.rotation * PI * 0.5), Vector3(ProductionSystem.centre(b).x, 0, ProductionSystem.centre(b).y)) * Vector3(place.x, 0, place.y)
		_look(game, sim.region.index(floori(at.x), floori(at.z)), goal[3], 9.0)
		game.rig.target -= Vector3(sin(game.rig.yaw), 0, cos(game.rig.yaw)) * 1.6
		game.rig.snap()
		view._seconds = goal[2]
		await _frames(3)
		view._seconds = goal[2]
		await _frames(1)
		_save(out, goal[0])


func _garden(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	sim.stockpile.add(&"bread", 400)
	var size := sim.region.size
	var o := Vector2i.ZERO
	for z: int in range(40, size - 50, 3):
		for x: int in range(40, size - 50, 3):
			var rect := Rect2i(x - 3, z - 3, 20, 17)
			if o == Vector2i.ZERO and _free(sim, rect) and sim.buildings.plan_field(&"garden", FieldPlan.rect_cells(Rect2i(x, z, 13, 10), size)).cells.size() == 130:
				o = Vector2i(x, z)
	var wanted := PackedInt32Array()
	for cell: int in FieldPlan.rect_cells(Rect2i(o, Vector2i(13, 10)), size):
		# rounded corners, as a finger draws
		@warning_ignore("integer_division")
		var q := Vector2(cell % size - o.x - 6.0, cell / size - o.y - 4.5) / Vector2(7.4, 5.6)
		if q.length() < 1.12:
			wanted.append(cell)
	var middle := sim.region.index(o.x + 6, o.y + 5)
	_clear_around(game, middle, 16.0)
	if part == "garden_ui":
		game.build_bar.open(2)
		_look(game, middle, 30.0, 26.0)
		await _frames(20)
		_save(out, "cards")
		game.field_tool.start(&"garden")
		game.field_tool.draw_stroke([o, o + Vector2i(12, 9)] as Array[Vector2i])
		game.field_tool.set_crop(&"pumpkins")
		await _frames(20)
		_save(out, "drawing")
		game.field_tool.cancel()
	var b: Building = sim.buildings.buildings[sim.buildings.place_field(&"garden", wanted, Crops.MIXED)]
	var def: BuildingDef = sim.building_defs[b.def_id]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	b.planted = &"carrots" if part == "garden_work" else Crops.MIXED
	b.crop = b.planted
	b.sown_tick = sim.tick
	var yaw := 30.0
	if part in ["garden_look", "garden_kinds"]:
		b.wanted_workers = 0
		_hour(sim, 10)
		await _frames(5)
		for goal: Array in ([["seedlings", 0.2], ["growing", 0.36], ["flowers", 0.46], ["ripe", 0.615], ["picked", 0.79]] if part == "garden_look" else [["carrots", 0.6], ["onions", 0.6], ["beans", 0.6], ["pumpkins", 0.6], ["cabbages", 0.6], ["turnips", 0.6]]):
			if part == "garden_kinds":
				b.planted = goal[0]
			Farming.put(b, def, goal[1], sim.tick)
			var near: bool = part == "garden_kinds" or goal[0] == "ripe"
			_look(game, middle, yaw, 9.0 if part == "garden_kinds" else 19.0)
			await _frames(12)
			_save(out, goal[0])
			if near and part == "garden_look":
				_look(game, middle, yaw + 150.0, 10.0)
				await _frames(12)
				_save(out, "ripe_near")
		return
	b.wanted_workers = 2
	b.sown_tick = -1
	_hour(sim, 6)
	_hour(sim, 9)
	var node: GardenNode = game.buildings_view.field(b.id)
	await _frames(5)
	if part == "garden_ui":
		b.previous = &"onions"
		b.planted = &"carrots"
		b.crop = &"pumpkins"
		Farming.put(b, def, 0.4, sim.tick)
		game.build_tool.selected.emit(b.id)
		_look(game, middle, yaw, 26.0)
		await _frames(20)
		_save(out, "panel")
		return
	for goal: Array in [["dig", 0.05, 0.1], ["take", 0.06, 0.4], ["put", 0.06, 0.55], ["wipe", 0.06, 0.93], ["water", 0.4, 0.0], ["pull", 0.7, 0.3], ["held", 0.7, 0.8],
			["fall_a", 0.7, 0.3], ["fall_b", 0.7, 0.54], ["fall_c", 0.7, 0.85], ["crate", 0.9, 0.0]]:
		Farming.put(b, def, goal[1], sim.tick)
		for k: int in 600:
			var ready := 0
			for w: Citizen in sim.workforce.workers_of(b.id):
				ready += 1 if w.walk == null and w.act == Citizen.Act.WORK else 0
			var minute := sim.calendar.minute_of_day(sim.tick)
			if ready >= 1 and minute > 500 and minute < 1000:
				break
			sim.step()
			Farming.put(b, def, goal[1], sim.tick)
		await _frames(3)
		var p: float = goal[1]
		if goal[2] > 0.0:
			# the first gardener exactly at that moment
			var from := 0.0 if p < Farming.SOWN else Farming.MOW_FROM
			var long := Farming.SOWN if p < Farming.SOWN else Farming.GATHER_FROM - Farming.MOW_FROM
			var n := node._strip(1)
			for i: int in range(floori(n * 0.4), n):
				if String(goal[0]).begins_with("fall") != (hash(Vector2i(b.id, i)) % GardenNode.STUBBORN == 0):
					continue
				p = from + long * (i + GardenNode.STEP + (1.0 - GardenNode.STEP) * (goal[2] as float)) / n
				break
			Farming.put(b, def, p, sim.tick)
		var who: Citizen = sim.workforce.workers_of(b.id)[0]
		for w: Citizen in sim.workforce.workers_of(b.id):
			who = w if game.citizens_view._station.get(w.id, 1) == 0 else who
		var j := node.job(0, ProductionSystem.progress(b, def), hash(Vector2i(who.id, (sim.tick + who.id * 13) / 45)) & 0xffffff)
		_look(game, sim.region.index(floori(j.at.x), floori(j.at.z)), rad_to_deg(j.at.w) + (-50.0 if String(goal[0]).begins_with("fall") else 60.0), 5.0)
		game.citizens_view.frozen = Vector2(0.2, 0.62)
		_arrive(game)
		await _frames(12)
		_save(out, "work_" + goal[0])


## An orchard or a hop garden: through the year (_look), at work (_work_a, _work_b), the interface (_ui).
func _perennial(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var what: StringName = &"orchard" if part.begins_with("orch") else &"hop_garden"
	var hops := what == &"hop_garden"
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	sim.stockpile.add(&"bread", 900)
	var size := sim.region.size
	var o := Vector2i.ZERO
	for z: int in range(40, size - 50, 3):
		for x: int in range(40, size - 50, 3):
			if o == Vector2i.ZERO and _free(sim, Rect2i(x - 3, z - 3, 24, 19)) and sim.buildings.plan_field(what, FieldPlan.rect_cells(Rect2i(x, z, 17, 12), size)).cells.size() == 204:
				o = Vector2i(x, z)
	var wanted := PackedInt32Array()
	for cell: int in FieldPlan.rect_cells(Rect2i(o, Vector2i(17, 12)), size):
		@warning_ignore("integer_division")
		var q := Vector2(cell % size - o.x - 8.0, cell / size - o.y - 5.5) / Vector2(9.8, 7.0)
		if q.length() < 1.12:
			wanted.append(cell)
	var middle := sim.region.index(o.x + 8, o.y + 6)
	_clear_around(game, middle, 20.0)
	if part.ends_with("_ui"):
		_hour(sim, 11)
		game.build_bar.open(3)
		_look(game, middle, 30.0, 30.0)
		await _frames(20)
		_save(out, "cards")
		game.field_tool.start(what)
		game.field_tool.draw_stroke([o, o + Vector2i(16, 11)] as Array[Vector2i])
		await _frames(20)
		_save(out, "drawing")
		game.field_tool.cancel()
	var b: Building = sim.buildings.buildings[sim.buildings.place_field(what, wanted, &"")]
	var def: BuildingDef = sim.building_defs[what]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	await _frames(3)
	var node: FieldNode = game.buildings_view.field(b.id)
	print("trees or vines ", node.crop.size())
	var yaw := 30.0
	if part.ends_with("_look"):
		b.wanted_workers = 0
		var looks: Array = [["planted", 3.2, 0.2, false], ["young", 26.0, 0.4, false], ["bloom", 28.0, 0.4, true], ["small", 34.0, 0.5, true], ["ripe", 39.2, 0.621, true], ["half", 39.6, 0.71, true], ["gold", 41.7, 0.2, true], ["winter", 45.0, 0.2, true]]
		if hops:
			looks = [["planted", 1.2, 0.2, false], ["shoots", 26.4, 0.3, true], ["half", 29.5, 0.4, true], ["cones", 34.0, 0.621, true], ["cut", 34.2, 0.71, true], ["heaps", 34.4, 0.85, true], ["winter", 45.0, 0.2, true]]
		for goal: Array in looks:
			sim.tick = roundi((goal[1] as float) * GameCalendar.MINUTES_PER_DAY)
			sim.tick += 660 - sim.calendar.minute_of_day(sim.tick)
			b.harvested = goal[3]
			Farming.put(b, def, goal[2], sim.tick)
			if goal[2] < 0.6 and goal[2] > 0.25:
				b.sown_tick = (24 if goal[3] else 3) * GameCalendar.MINUTES_PER_DAY
			_look(game, middle, yaw, 21.0)
			await _frames(45)
			_save(out, "a_" + goal[0])
			if goal[0] in ["ripe", "bloom", "cones", "cut"]:
				_look(game, middle, yaw + 140.0, 12.0)
				await _frames(20)
				_save(out, "b_" + goal[0])
		return
	if part == "orch_bees":
		# bees of an apiary near by in the blossom, and what the panels say about it
		sim.gifts.land = &"woods"
		var home: Building = null
		for i: int in 400:
			var at := o + Vector2i(-14 + (i % 20) * 2, -14 + i / 20 * 2)
			if sim.buildings.check(&"apiary", at, 0) == BuildingSystem.Problem.NONE:
				game.build_tool.selected.emit(b.id)
				home = sim.buildings.buildings[sim.buildings.place(&"apiary", at, 0)]
				sim.scheduler.cancel(home.finish_event)
				sim.buildings._on_finished({"data": {"id": home.id}})
				break
		sim.tick = 28 * GameCalendar.MINUTES_PER_DAY + 660
		b.harvested = true
		Farming.put(b, def, 0.4, sim.tick)
		b.sown_tick = 24 * GameCalendar.MINUTES_PER_DAY
		_look(game, middle, yaw, 18.0)
		await _frames(40)
		_save(out, "panel_orchard")
		game.build_tool.selected.emit(home.id)
		await _frames(20)
		_save(out, "panel_apiary")
		_look(game, middle, yaw, 11.0)
		await _frames(20)
		_save(out, "bloom")
		return
	b.wanted_workers = 2
	b.harvested = true
	sim.tick = (33 if hops else 38) * GameCalendar.MINUTES_PER_DAY
	if part.ends_with("_ui"):
		_hour(sim, 11)
		game.build_tool.selected.emit(b.id)
		for goal: Array in [["planting", 0.1, false], ["young", 0.3, false], ["grows", 0.4, true], ["picking", 0.7, true], ["carrying", 0.9, true]]:
			b.harvested = goal[2]
			Farming.put(b, def, goal[1], sim.tick)
			await _frames(20)
			_save(out, "panel_" + goal[0])
		return
	_hour(sim, 6)
	_hour(sim, 9)
	# rank, progress
	var goals: Array = [["plant", 0, 0.05], ["reach", 0, 0.0], ["empty", 0, 0.0], ["climb", 0, 0.0], ["ladder", 0, 0.0], ["carry", 0, 0.93]]
	if hops:
		goals = [["plant", 0, 0.05], ["cut", 0, 0.0], ["fall", 0, 0.0], ["stilts", 0, 0.0], ["hook", 1, 0.0], ["pluck", 0, 0.88], ["carry", 0, 0.0]]
	var n := 0
	for goal: Array in goals:
		n += 1
		if (n % 2 == 0) == part.ends_with("_a"):
			continue
		var p: float = goal[2]
		for k: int in 900:
			Farming.put(b, def, maxf(p, 0.7), sim.tick)
			var ready := 0
			for w: Citizen in sim.workforce.workers_of(b.id):
				ready += 1 if w.walk == null and w.act == Citizen.Act.WORK else 0
			var minute := sim.calendar.minute_of_day(sim.tick)
			if ready >= 2 and minute > 500 and minute < 1000:
				break
			sim.step()
		await _frames(3)
		if p == 0.0:
			# the moment at which the person does just that
			var does: StringName = {"empty": &"empty", "reach": &"reach", "climb": &"climb", "ladder": &"ladder_walk", "cut": &"tie", "fall": &"tie", "stilts": &"stilts", "hook": &"hook", "carry": &"carry"}[goal[0]]
			var from := 0.86 if goal[0] == "carry" else 0.68
			var seen := 0
			for i: int in 400:
				p = from + i * 0.0003
				if node.job(goal[1], p, 0).does == does:
					seen += 1
					if seen > (14 if goal[0] == "fall" else 5):
						break
		b.harvested = goal[0] != "plant"
		Farming.put(b, def, p, sim.tick)
		var j := node.job(goal[1], p, 0)
		print(goal[0], " ", j.does, " ", p)
		for near: int in 2:
			_look(game, sim.region.index(floori(j.at.x), floori(j.at.z)), rad_to_deg(j.at.w) + (100.0 if near else 180.0), 8.0 if j.at.y > sim.region.height_m(floori(j.at.x), floori(j.at.z)) + 0.5 else 6.0)
			game.citizens_view.frozen = Vector2(0.2, 0.62)
			_arrive(game)
			await _frames(25)
			_save(out, "%s_%d" % [goal[0], near])


## The stonecutters through one cycle.
func _masons(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	var rock: RegionShape.Rock = RegionShape.of(sim.region).rocks[0]
	var spot := RockFace.nearest(sim, sim.building_defs[&"quarry"], Vector2i(rock.at) + Vector2i(-14, 0), 34)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"quarry", Vector2i(spot.x, spot.y), spot.z)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	_hour(sim, 6)
	_hour(sim, 10)
	for k: int in 300:
		var ready := 0
		for w: Citizen in sim.workforce.workers_of(b.id):
			ready += 1 if w.walk == null and w.act == Citizen.Act.WORK else 0
		if ready == 3:
			break
		sim.step()
	var c := ProductionSystem.centre(b)
	sim.region.remove_trees_in(b.rect().grow(9))
	game.region_view.rebuild_trees(PackedInt32Array(range(sim.region.size * sim.region.size)))
	b.output[&"stone"] = 4
	for goal: Array in [["pick", 0.15], ["pry", 0.355], ["wave", 0.52], ["swing", 0.72], ["carry", 0.92]]:
		b.work = roundi(ProductionSystem.cycle_work(b, sim.building_defs[&"quarry"]) * goal[1])
		game.citizens_view.frozen = Vector2(0.2, 0.82)
		_arrive(game)
		for near: int in 2:
			_look(game, sim.region.index(int(c.x), int(c.y)), b.rotation * 90.0 + (-12.0 if near else 38.0), 10.0 if near else 13.0)
			await _frames(40)
			_save(out, "masons_%s_%d" % [goal[0], near])


## The baker's round with bread, or (baker_hearts) with gingerbread.
func _baker(game: Node, out: String, hearts := false) -> void:
	var sim: Simulation = game.runner.simulation
	var clock: SimClock = game.runner.clock
	sim.setup.free_building = true
	sim.stockpile.add(&"bread", 400)
	sim.stockpile.add(&"flour", 200)
	var b: Building = sim.buildings.buildings[_place_apart(sim, &"bakery")]
	var def: BuildingDef = sim.building_defs[b.def_id]
	b.input[&"flour"] = 24
	var give := func() -> void:
		b.input[&"flour"] = 0 if hearts else 24
		if hearts:
			for id: StringName in def.third_inputs:
				b.input[id] = 24
	give.call()
	_hour(sim, 6)
	_hour(sim, 9)
	var middle := ProductionSystem.centre(b)
	game.build_tool.selected.emit(b.id)
	for goal: Array in [["knead", 0.15], ["shape", 0.4], ["in", 0.54], ["wait", 0.7], ["out", 0.83], ["ready", 0.97]]:
		for k: int in 400:
			give.call()
			b.output.clear()
			if hearts and goal[0] == "ready":
				b.output[&"gingerbread"] = 8
			sim.step()
			if b.cycle_active and absf(ProductionSystem.smooth_progress(b, def, 0.0) - goal[1]) < 0.02:
				break
		clock.set("_accumulator", 0.0)
		for turn: int in 2:
			_look(game, sim.region.index(int(middle.x) - 1, int(middle.y) - 2), [165.0, -35.0][turn], 9.0)
			await _frames(24)
			_save(out, "baker_%s_%d" % [goal[0], turn])


## Birds: from close in a row of kinds, a flock out of a tree, some on the ground, and geese.
func _birds(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	_hour(sim, 6)
	_hour(sim, 10)
	var birds: BirdsView = game.birds
	var tree := sim.production.nearest_tree(Vector2(64, 75), 30)
	_clear_around(game, tree, 9.0)
	_look(game, tree, 40.0, 26.0)
	await _frames(20)
	birds.burst(tree, 10)
	for i: int in 3:
		await _frames(3 if i else 1)
		_save(out, "birds_burst_%d" % i)
	await _frames(40)
	# on the ground, where nobody walks: on the open side of the tree
	var meadow := Walk.centre(tree, sim.region.size)
	for i: int in 8:
		var p := meadow + Vector2.from_angle(i * PI / 4.0) * 5.0
		if birds._to_ground(BirdsView.Bird.new(), p, 1.0):
			meadow = p
			break
	for b: BirdsView.Bird in birds.birds:
		if b.state != BirdsView.State.AWAY and birds._to_ground(b, meadow, 2.0):
			b.at = b.goal
			b.speed = Vector3.ZERO
			b.state = BirdsView.State.PECK
			b.wait = 50.0
			b.folded = 1.0
	var on := sim.region.index(floori(meadow.x), floori(meadow.y))
	_look(game, on, 40.0, 6.0)
	await _frames(6)
	_save(out, "birds_ground")
	birds.call_geese(Vector2(game.rig.target.x, game.rig.target.z))
	_look(game, tree, 0.0, 45.0)
	var middle := Vector2(game.rig.target.x, game.rig.target.z)
	for i: int in 200:
		birds._pass_over(0.1, middle, 1.0)
		# high up, so near the camera they are in the middle of the picture
		if birds._geese[0].at.z < middle.y + 17.0:
			break
	await _frames(1)
	_save(out, "birds_geese")


## Settlers from close: a woodcutter at a tree, sawyers, a family at the table and in bed, winter scarves.
func _settlers(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.stockpile.add(&"bread", 400)
	var built: Array[int] = []
	for id: StringName in [&"woodcutter", &"sawmill", &"house_small", &"house_small", &"house_small"]:
		built.append(_place_apart(sim, id))
	sim.stockpile.add(&"wood", 60)
	_hour(sim, 6)
	_hour(sim, 10)
	for part: String in ["chop", "saw", "table", "bed", "winter"]:
		if part == "table" or part == "bed":
			_hour(sim, 20 if part == "table" else 23)
		if part == "winter":
			while sim.calendar.season(sim.tick) != 3:
				sim.step()
			_hour(sim, 11)
		var at := -1
		var room := built[1] if part == "saw" else built[2]
		var yaw := 60.0
		for k: int in 1200:
			var ready := 0
			for c: Citizen in sim.population.citizens.values():
				var here := false
				match part:
					"chop":
						here = c.walk == null and c.act == Citizen.Act.CHOP
						yaw = 60.0
					"saw":
						here = c.workplace_id == room and c.walk == null and c.act == Citizen.Act.WORK
					"table", "bed":
						here = c.building_id != 0 and not c.outside() and c.building_id in built
						room = c.building_id if here else room
					"winter":
						here = c.outside()
				if here:
					ready += 1
					at = c.cell
			if ready >= (3 if part == "saw" else 2 if part == "table" else 1):
				break
			sim.step()
			if part == "table":
				while sim.calendar.minute_of_day(sim.tick) != 20 * 60 + 50:
					sim.step()
		if part in ["saw", "table", "bed"]:
			var c := ProductionSystem.centre(sim.buildings.buildings[room])
			at = sim.region.index(int(c.x), int(c.y))
			game.build_tool.selected.emit(room)
		for turn: int in 3:
			_look(game, at, yaw + turn * 100.0, 13.0 if part in ["table", "bed", "saw"] else 9.0)
			await _frames(24)
			_save(out, "settlers_%s_%d" % [part, turn])
		game.build_tool.selected.emit(0)


## A street of dwelling houses of every size: by day, being built, in the evening, opened, in autumn and winter.
func _houses(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	var rig: CameraRig = game.rig
	sim.setup.free_building = true
	var centre := Vector2i(floori(rig.target.x), floori(rig.target.z))
	sim.population.add_settlers(14, 20)
	var built: Array[int] = []
	for i: int in 17:
		var id: StringName = [&"house_small", &"house_medium", &"house_large"][i % 3]
		if i < 2:
			# these stand alone, to look inside
			id = [&"house_large", &"house_small"][i]
		_place_near(sim, id, centre + ([Vector2i(38, -4), Vector2i(26, 30)][i] if i < 2 else Vector2i.ZERO))
		var last := sim.buildings.next_id() - 1
		if i < 15:
			var b: Building = sim.buildings.buildings[last]
			sim.scheduler.cancel(b.finish_event)
			sim.buildings._on_finished({"data": {"id": last}})
			built.append(last)
	var shoot := func(name: String, yaw: float, distance: float) -> void:
		rig.yaw = deg_to_rad(yaw)
		rig.distance = distance
		rig.snap()
		await _frames(30)
		_save(out, name)
		print("saved with %d k triangles, %d calls" % [Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		game.buildings_view.visible = false
		await _frames(3)
		print("saved, without buildings %d k" % (Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0))
		game.buildings_view.visible = true
	_hour(sim, 10)
	await shoot.call("houses_day", 30.0, 45.0)
	await shoot.call("houses_near", 20.0, 24.0)
	_hour(sim, 11)
	await shoot.call("houses_far", 30.0, 110.0)
	_hour(sim, 20)
	await shoot.call("houses_evening", 30.0, 45.0)
	for size: StringName in [&"house_large", &"house_small"]:
		_hour(sim, 23 if size == &"house_large" else 20)
		for id: int in built:
			var b: Building = sim.buildings.buildings[id]
			var w := sim.population.dwellings_of(id)[0]
			if b.def_id == size and w.household_id > 0:
				_look(game, sim.region.index(int(ProductionSystem.centre(b).x), int(ProductionSystem.centre(b).y)), b.rotation * 90.0 + 35.0, 15.0)
				game.build_tool.selected.emit(id)
				await _frames(60)
				_save(out, "%s_open" % size)
				break
		game.build_tool.selected.emit(0)
	# only the look of the seasons: time itself is moved, nothing is simulated
	rig.target = Vector3(centre.x, 0.0, centre.y)
	_hour(sim, 11)
	for day: int in [13, 19]:
		sim.tick = day * 1440 + 13 * 60
		await shoot.call("houses_autumn" if day == 13 else "houses_winter", 30.0, 45.0)


func _hour(sim: Simulation, hour: int) -> void:
	sim.step()
	while sim.calendar.minute_of_day(sim.tick) != hour * 60:
		sim.step()


## The shipyard with the cutter growing on it (at a stone quay too), or its launch and the way to the mooring.
func _shipyard(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(14, 24)
	sim.stockpile.add(&"bread", 900)
	var def: BuildingDef = sim.building_defs[&"shipyard"]
	var spot := ShoreFace.nearest(sim, def, Vector2i(roundi(sim.region.size * 0.5), sim.region.size - 40), 70)
	if part == "shipyard_quay":
		# a stone quay on the shore, and the yard right beside it
		sim.stockpile.add_all({&"stone": 9000} as Dictionary[StringName, int])
		var rect := Rect2i(Vector2i(spot.x, spot.y), BuildingSystem.rotated_size(def, spot.z))
		var p := ShoreFace.cell_at(rect, spot.z, 18, 8)
		var q := ShoreFace.cell_at(rect, spot.z, 24, 15)
		var from := Vector2i(mini(p.x, q.x), mini(p.y, q.y))
		sim.roads.build(from, Vector2i(maxi(p.x, q.x), maxi(p.y, q.y)), RoadSystem.Kind.QUAY_LOW)
		for i: int in 29 * 53:
			@warning_ignore("integer_division")
			var o := Vector2i(rect.position.x + i % 53 - 26, rect.position.y + i / 53 - 14)
			if sim.buildings.check(def.id, o, spot.z) == BuildingSystem.Problem.NONE and ShoreFace.survey(sim, Rect2i(o, rect.size), spot.z).paved:
				spot = Vector3i(o.x, o.y, spot.z)
				break
	if part == "shipyard_ui":
		_hour(sim, 10)
		game.build_tool.start(&"shipyard")
		game.build_tool._move_to(Vector2i(spot.x + 9, spot.y + 5))
		_look(game, sim.region.index(spot.x + 8, spot.y + 7), spot.z * 90.0 + 35.0, 32.0)
		await _frames(40)
		_save(out, "yard_place")
		game.build_tool.cancel()
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"shipyard", Vector2i(spot.x, spot.y), spot.z)]
	sim.region.remove_trees_in(b.rect().grow(12))
	game.region_view.rebuild_trees(PackedInt32Array(range(sim.region.size * sim.region.size)))
	var middle := ShoreFace.at(b, 0.0, 1.0)
	var c := sim.region.index(int(middle.x), int(middle.y))
	var yaw := b.rotation * 90.0
	if part == "shipyard":
		b.finish_tick = sim.tick + 40
		b.started_tick = sim.tick - 60
		_look(game, c, yaw + 40.0, 24.0)
		await _frames(30)
		_save(out, "yard_site")
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	if part == "shipyard_ui":
		game.build_tool.selected.emit(b.id)
		_look(game, c, yaw + 38.0, 24.0)
		await _frames(30)
		_save(out, "yard_order")
	sim.fleet.order(b.id, "Foka")
	b.input[&"wood"] = 40
	b.input[&"planks"] = 60
	_hour(sim, 6)
	_hour(sim, 10)
	for k: int in 300:
		var ready := 0
		for w: Citizen in sim.workforce.workers_of(b.id):
			ready += 1 if w.walk == null and w.act == Citizen.Act.WORK else 0
		if ready == 4:
			break
		sim.step()
	if part != "launch":
		for goal: Array in [[4, 0.6]] if part == "shipyard_quay" else [[3, 0.55]] if part == "shipyard_ui" else [[5, 0.4], [6, 0.5]] if part == "shipyard_late" else [[1, 0.3], [2, 0.8]]:
			b.order.stage = goal[0]
			b.cycle_active = true
			b.work = roundi(ProductionSystem.cycle_work(b, def) * goal[1])
			b.status = ProductionSystem.Status.WORKING
			game.citizens_view.frozen = Vector2(0.2, 0.78)
			_arrive(game)
			for near: int in 2:
				_look(game, c, yaw + (38.0 if near else -32.0), 11.0 if near else 21.0)
				await _frames(40)
				_save(out, "yard_%d_%d" % [goal[0], near])
		return
	b.order.stage = 7
	b.cycle_active = false
	b.work = 0
	while b.order and (b.order.launch_tick < 0 or sim.tick < b.order.launch_tick - 8):
		sim.step()
	_arrive(game)
	_look(game, c, yaw + 38.0, 24.0)
	await _frames(50)
	_save(out, "launch_before")
	print("watching: ", sim.population.citizens.values().filter(func(w: Citizen) -> bool: return w.act == Citizen.Act.WATCH and w.building_id == b.id).size())
	_look(game, c, yaw + 150.0, 26.0)
	await _frames(40)
	_save(out, "launch_crowd")
	while b.order:
		sim.step()
	var boat: Boat = sim.fleet.boats.values()[0]
	for goal: Array in [["slide", 5.0], ["splash", 8.5], ["float", 12.5], ["rest", 99.0]]:
		while boat.phase == Boat.Phase.SLIDE and ShoreFace.at(b, 0.0, goal[1]).distance_to(Vector2(boat.pose(sim.tick).x, boat.pose(sim.tick).y)) > 1.2:
			sim.step()
		_arrive(game)
		_look(game, sim.region.index(int(ShoreFace.at(b, 0.0, 6.0).x), int(ShoreFace.at(b, 0.0, 6.0).y)), yaw + 48.0, 22.0)
		await _frames(50)
		_save(out, "launch_" + str(goal[0]))
	for goal: Array in [["sail", 0.55], ["moored", 2.0]]:
		while boat.phase == Boat.Phase.REST or boat.phase == Boat.Phase.SAIL and sim.tick < lerpf(boat.track[0] / 100.0, boat.end_tick(), goal[1]) + 1:
			sim.step()
		var at := boat.pose(sim.tick)
		game.rig.target = Vector3(at.x, 0, at.y)
		_look(game, sim.region.index(clampi(int(at.x), 0, sim.region.size - 1), clampi(int(at.y), 0, sim.region.size - 1)), rad_to_deg(at.z) + 60.0, 15.0)
		game.rig.target = Vector3(at.x, 0, at.y)
		await _frames(40)
		_save(out, "launch_" + str(goal[0]))


## The big shipyard and its brig: empty and as a building site, at work, the launch, at the quay and at sea.
func _big(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var map := sim.region
	sim.setup.free_building = true
	sim.population.add_settlers(10, 6)
	sim.stockpile.add_all({&"bread": 1900, &"wood": 700, &"planks": 700, &"stone": 700, &"fish": 60, &"wool": 40, &"cheese": 90, &"shoes": 60} as Dictionary[StringName, int])
	var def: BuildingDef = sim.building_defs[&"big_shipyard"]
	var spot := ShoreFace.nearest(sim, def, Vector2i(roundi(map.size * 0.5), map.size - 40), 90)
	# gal_, fri_ (frigate), cor_ (corvette) , flu_ (fluyt) and car_ (carrack) are the same pictures with another ship
	var kind: StringName = {"gal": &"galleon", "fri": &"frigate", "cor": &"corvette", "flu": &"fluyt", "car": &"carrack", "lin": &"liner"}.get(part.get_slice("_", 0), &"brig")
	part = part.replace("fri_", "gal_").replace("cor_", "gal_").replace("flu_", "gal_").replace("car_", "gal_").replace("lin_", "gal_")
	var galleon := part.begins_with("gal_")
	var night := part == "gal_night"
	part = {"gal_port": "brig", "gal_night": "brig", "gal_sea": "brig_sea"}.get(part, part.replace("gal_", "big_"))
	map.remove_trees_in(Rect2i(spot.x, spot.y, 40, 40).grow(12))
	game.region_view.rebuild_trees(PackedInt32Array(range(map.size * map.size)))
	if part == "big_ui":
		_hour(sim, 10)
		game.build_tool.start(&"big_shipyard")
		game.build_tool.rotation_q = spot.z
		game.build_tool._set_origin(Vector2i(spot.x, spot.y))
		_look(game, map.index(spot.x + 14, spot.y + 18), 40.0, 60.0)
		await _frames(30)
		_save(out, "place")
		game.build_tool.cancel()
	var yard: Building = sim.buildings.buildings[sim.buildings.place(&"big_shipyard", Vector2i(spot.x, spot.y), spot.z)]
	var middle := ShoreFace.at(yard, 0.0, -1.0)
	var c := map.index(int(middle.x), int(middle.y))
	var yaw := yard.rotation * 90.0
	_hour(sim, 10)
	if part == "big_site":
		for k: float in [0.4, 0.75]:
			yard.started_tick = sim.tick - roundi(def.build_time * k)
			yard.finish_tick = yard.started_tick + def.build_time
			_look(game, c, yaw + 38.0, 52.0)
			await _frames(30)
			_save(out, "site_%d" % roundi(k * 100))
		return
	_done_at_once(sim, yard)
	if part == "big_yard":
		for view: Array in [["left", 38.0, 50.0], ["right", -38.0, 50.0], ["back", 160.0, 50.0], ["top", 0.0, 62.0]]:
			_look(game, c, yaw + view[1], view[2])
			await _frames(30)
			_save(out, str(view[0]))
		return
	if part == "prize":
		sim.weather.forced = 0.0
		_big_quay(sim, yard)
		for i: int in 60:
			sim.step()
		_hour(sim, 7)
		game.commissions_panel.open(false)
		await _frames(8)
		_save(out, "card")
		sim.commissions.wins[2] = 1
		sim.gunnery.prize.no_room = true
		game.commissions_panel.open(false)
		await _frames(8)
		_save(out, "waits")
		game.commissions_panel.hide()
		sim.gunnery.prize.name = "Letnia Herbata"
		while sim.gunnery.prize.boat_id == 0 and sim.tick < 9000:
			sim.step()
		var raven: Boat = sim.fleet.boats.get(sim.gunnery.prize.boat_id)
		if raven == null:
			print("no prize")
			return
		var seen := false
		while raven.phase != Boat.Phase.MOORED:
			sim.step()
			var pose := raven.pose(sim.tick)
			if not seen and Vector2(pose.x, pose.y).distance_to(Vector2(raven.place.x, raven.place.y) / 100.0) < 34.0:
				seen = true
				_arrive(game)
				_sail_look(game, raven, 130.0, 40.0)
				await _frames(40)
				_save(out, "comes")
		for view: Array in [["side", 80.0, 32.0], ["crowd", 250.0, 30.0], ["near", 40.0, 18.0]]:
			for i: int in 20:
				sim.step()
			_arrive(game)
			_sail_look(game, raven, view[1], view[2])
			await _frames(40)
			_save(out, str(view[0]))
		return
	yard.wanted_workers = 6
	sim.workforce.mark_changed()
	if part == "big_ui":
		game.build_tool.selected.emit(yard.id)
		await _frames(30)
		_save(out, "order")
	if galleon and part == "big_ui":
		var panel: Control = game.find_children("*", "BuildingPanel", true, false)[0]
		panel._choose_ship(sim.ship_defs[kind], panel._ship_cards[kind])
		await _frames(20)
		_save(out, "locked")
		sim.privileges.granted.append(&"ship_plan")
		await _frames(20)
		_save(out, "open")
	if galleon:
		sim.privileges.granted.append(&"ship_plan")
		sim.stockpile.add_all({&"gold": 300, &"wool": 200} as Dictionary[StringName, int])
	sim.fleet.order(yard.id, "Złoty Konik" if galleon else "Gruba Wanda", kind)
	if part == "big_ui":
		await _frames(30)
		_save(out, "ordered")
		return
	var goals: Array = {"big_work": [[1, 0.5], [2, 0.5]], "big_work2": [[3, 0.55], [4, 0.12]], "big_late": [[5, 0.9], [6, 0.15]]}.get(part, [])
	yard.input[&"wood"] = 40
	yard.input[&"planks"] = 60
	_hour(sim, 6)
	_hour(sim, 10)
	for k: int in 400 if not goals.is_empty() else 0:
		if sim.workforce.workers_of(yard.id).all(func(w: Citizen) -> bool: return w.walk == null and w.act == Citizen.Act.WORK):
			break
		sim.step()
	game.citizens_view.frozen = Vector2(0.2, 0.78)
	for goal: Array in goals:
		yard.order.stage = goal[0]
		yard.cycle_active = true
		yard.work = roundi(ProductionSystem.cycle_work(yard, def) * float(goal[1]))
		yard.status = ProductionSystem.Status.WORKING
		_arrive(game)
		_look(game, c, yaw + 38.0, 34.0)
		await _frames(40)
		_save(out, "stage_%d" % goal[0])
		var near := ShoreFace.at(yard, 7.5, -2.0)
		_look(game, map.index(int(near.x), int(near.y)), yaw + (62.0 if goal[0] % 2 else 118.0), 19.0)
		await _frames(30)
		_save(out, "stage_%d_near" % goal[0])
	if not goals.is_empty():
		return
	yard.order.stage = ShipOrder.STAGES
	if part == "big_launch":
		while sim.fleet.boats.is_empty():
			sim.step()
		var boat: Boat = sim.fleet.boats.values()[0]
		for z: float in [3.0, 15.0, 24.0]:
			while Vector2(boat.pose(sim.tick).x, boat.pose(sim.tick).y).distance_to(ShoreFace.at(yard, 0.0, -1.5)) < z + 1.5:
				sim.step()
			_look(game, map.index(int(ShoreFace.at(yard, 0.0, 10.0).x), int(ShoreFace.at(yard, 0.0, 10.0).y)), yaw + 50.0, 38.0)
			await _frames(30)
			_save(out, "launch_%d" % int(z))
		return
	_big_quay(sim, yard, kind)
	while sim.fleet.boats.is_empty() or sim.fleet.boats.values()[0].phase != Boat.Phase.MOORED:
		sim.step()
	var boat: Boat = sim.fleet.boats.values()[0]
	_hour(sim, 9)
	if part == "brig":
		for good: StringName in [&"stone", &"wool", &"cheese", &"shoes", &"planks"]:
			sim.fleet.trade.set_sale(good, true, 10)
		while sim.fleet.trade.loaded(boat) < 60:
			sim.step()
		if night:
			_hour(sim, 22)
		for view: Array in [["stern", 150.0, 34.0], ["nest", 40.0, 40.0]] if night else [["side", 80.0, 32.0], ["back", 215.0, 24.0], ["deck", 120.0, 17.0]]:
			_sail_look(game, boat, view[1], view[2])
			await _frames(40)
			_save(out, str(view[0]))
		return
	boat.cargo[&"stone"] = 140
	boat.leaving = true
	if galleon:
		_sail_look(game, boat, 70.0, 62.0)
		await _frames(40)
		_save(out, "moored")
		while boat.phase != Boat.Phase.VOYAGE:
			sim.step()
		while sim.tick < boat.set_tick - 8:
			sim.step()
		_sail_look(game, boat, 130.0, 20.0)
		await _frames(40)
		_save(out, "capstan")
	while boat.phase != Boat.Phase.VOYAGE or sim.tick < boat.set_tick + 16:
		sim.step()
	if galleon:
		_sail_look(game, boat, 125.0, 8.0)
		game.rig.target.y = 14.6
		await _frames(40)
		_save(out, "lookout")
	for view: Array in [["side", 80.0, 56.0], ["bow", 35.0, 50.0], ["back", 205.0, 46.0]] if galleon else [["side", 80.0, 34.0], ["bow", 35.0, 28.0], ["back", 205.0, 28.0]]:
		_sail_look(game, boat, view[1], view[2])
		await _frames(40)
		_save(out, str(view[0]))


## A high quay in deep water, not far from the yard. Returns its area.
func _big_quay(sim: Simulation, yard: Building, kind: StringName = &"brig") -> Rect2i:
	var map := sim.region
	var guest := Boat.new()
	guest.kind = kind
	guest.add_key(0.0, Vector2.ZERO, 0.0)
	for dx: int in [yard.size.x + 4, yard.size.x + 10, -36, -42, 50, -50]:
		var x := yard.origin.x + dx
		if x < 4 or x + 32 > map.size:
			continue
		var z := map.size - 1
		while z > 0 and map.is_water(x + 15, z):
			z -= 1
		for out: int in [8, 12, 16, 20, 24, 28]:
			var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + 30, mini(z + out, map.size - 2)), RoadSystem.Kind.QUAY_HIGH)
			if plan.problem != RoadSystem.Problem.NONE:
				break
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.QUAY_HIGH)
			if sim.fleet.has_pier(guest):
				return Rect2i(x, z, 31, out)
	print("no quay for the brig")
	return Rect2i()


## Merchants from far away. guest_<id>: the ship at sea and at the pier; guest_ui: the panel; guest_home: coloured glass
## and the fruit tree; guest_work: porters bring provisions.
func _guest(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var map := sim.region
	sim.setup.free_building = true
	sim.population.add_settlers(8, 8)
	sim.stockpile.add_all({&"bread": 900, &"wood": 300, &"planks": 300, &"fish": 160, &"meat": 90, &"wool": 60, &"cheese": 80, &"carrots": 90, &"shoes": 12} as Dictionary[StringName, int])
	if part == "guest_home":
		await _guest_home(game, out)
		return
	var shore := Vector2i.ZERO
	for dx: int in range(-60, 60, 5):
		var x := roundi(map.size * 0.5) + dx
		var z := map.size - 1
		while z > 0 and map.is_water(x, z):
			z -= 1
		if sim.roads.plan(Vector2i(x, z), Vector2i(x + 2, mini(z + 24, map.size - 2)), RoadSystem.Kind.PIER_LOW).problem == RoadSystem.Problem.NONE:
			sim.roads.build(Vector2i(x, z), Vector2i(x + 2, mini(z + 24, map.size - 2)), RoadSystem.Kind.PIER_LOW)
			shore = Vector2i(x, z)
			break
	map.remove_trees_in(Rect2i(shore - Vector2i(14, 16), Vector2i(28, 24)))
	game.region_view.rebuild_trees(PackedInt32Array(range(map.size * map.size)))
	var guests := sim.fleet.guests
	var id := StringName(part.trim_prefix("guest_"))
	for other: StringName in sim.merchant_defs:
		if other != (id if sim.merchant_defs.has(id) else &"spice"):
			guests._past.append(other)
	while guests.boat() == null:
		sim.step()
	var boat := guests.boat()
	if part in ["guest_ui", "guest_work"]:
		for i: int in guests.offers.size():
			guests.answer(SeaGuests.What.TAKE, i)
			if part == "guest_ui":
				break
	else:
		while boat.pose(sim.tick).y > map.size + 30:
			sim.step()
		_sail_look(game, boat, 60.0, 25.0)
		await _frames(40)
		_save(out, "sea")
	while not guests.moored():
		sim.step()
	if part in ["guest_ui", "guest_work"]:
		while guests.offers[0].loaded < 10:
			sim.step()
	elif sim.calendar.minute_of_day(sim.tick) > 15 * 60 or sim.calendar.minute_of_day(sim.tick) < 9 * 60:
		_hour(sim, 10)
	for view: Array in [["panel", 60.0, 24.0]] if part == "guest_ui" else [["work", 115.0, 15.0], ["work2", 230.0, 17.0]] if part == "guest_work" else [["side", 80.0, 25.0], ["deck", 130.0, 11.0], ["bow", 35.0, 13.0]]:
		if part == "guest_ui":
			game.guest_panel.show()
		_sail_look(game, boat, view[1], view[2])
		await _frames(40)
		_save(out, view[0])


func _guest_home(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	var day := GameCalendar.MINUTES_PER_DAY
	var list: Array[Building] = []
	for i: int in 5:
		list.append(sim.buildings.buildings[_place_apart(sim, [&"house_large", &"house_medium", &"house_small"][i % 3])])
	_hour(sim, 9)
	for i: int in 200:
		sim.step()
	for h: Household in sim.population.households.values():
		h.settled_tick = sim.tick - 5 * day
	for i: int in 200:
		sim.step()
	var houses := sim.gardens.plots.keys()
	# somebody brings a tree
	sim.stockpile.add_all({&"glass": 2, &"seedlings": 1} as Dictionary[StringName, int])
	var who: Citizen = null
	for i: int in 1500:
		sim.step()
		for c: Citizen in sim.population.citizens.values():
			if c.errand == &"seedlings" and c.errand_n and c.walk and i % 7 == 0:
				who = c
		if who:
			break
	if who:
		var at := floori(who.walk.progress(sim.tick))
		_look(game, who.walk.cells[at], 40.0, 8.0)
		await _frames(20)
		_save(out, "carried")
	for i: int in houses.size():
		sim.comforts.glazed[houses[i]] = true
		sim.comforts.trees[houses[i]] = sim.tick - [9, 0, 5][i % 3] * day
	for part: Array in [["spring", 0, 0], ["autumn", 12 * day, 0], ["evening", 0, 1]]:
		sim.tick += int(part[1])
		if part[2]:
			_hour(sim, 21)
		for k: int in 12:
			game.buildings_view._process(0.1)
			game.buildings_view.homes.update()
		for i: int in 2 if part[0] == "spring" else [1, 0] if part[0] == "evening" else [0]:
			var p: Vector4i = sim.gardens.plots[houses[i]]
			_clear_around(game, sim.gardens.inside(p), 14.0)
			_look(game, sim.gardens.inside(p), rad_to_deg(atan2(p.z, p.w)) + 25.0, 10.0)
			await _frames(25)
			_save(out, "%s_%d" % [part[0], i])


## The merchant cog. cog: at the pier and at sea; cog_yard: growing on the slipway; cog_load: porters and the hold;
## cog_ui: ordering it and the trade panel.
func _cog(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var map := sim.region
	sim.setup.free_building = true
	sim.population.add_settlers(8, 8)
	sim.stockpile.add_all({&"bread": 900, &"wood": 700, &"planks": 700, &"stone": 200, &"fish": 60, &"wool": 40, &"cheese": 30, &"shoes": 12} as Dictionary[StringName, int])
	var yard_def: BuildingDef = sim.building_defs[&"shipyard"]
	var spot := ShoreFace.nearest(sim, yard_def, Vector2i(roundi(map.size * 0.5), map.size - 40), 70)
	var yard: Building = sim.buildings.buildings[sim.buildings.place(&"shipyard", Vector2i(spot.x, spot.y), spot.z)]
	_done_at_once(sim, yard)
	map.remove_trees_in(yard.rect().grow(12))
	var c := map.index(int(ShoreFace.at(yard, 0.0, 1.0).x), int(ShoreFace.at(yard, 0.0, 1.0).y))
	var yaw := yard.rotation * 90.0
	if part == "cog_ui":
		_hour(sim, 10)
		game.build_tool.selected.emit(yard.id)
		_look(game, c, yaw + 38.0, 24.0)
		await _frames(30)
		_save(out, "cog_order")
		game.build_tool.selected.emit(0)
		sim.fleet.trade.hear(sim.fleet.trade.season() + 1)
	var post := part.begins_with("mail")
	sim.fleet.order(yard.id, "Jaskółka" if post else "Pękata Berta", &"caravel" if post else &"cog")
	if part in ["cog_yard", "mail_yard"]:
		game.region_view.rebuild_trees(PackedInt32Array(range(map.size * map.size)))
		_hour(sim, 10)
		for goal: Array in [[1, 0.95], [2, 0.95], [4, 0.5], [6, 0.9]]:
			yard.order.stage = goal[0]
			yard.cycle_active = true
			yard.work = roundi(ProductionSystem.cycle_work(yard, yard_def) * goal[1])
			yard.status = ProductionSystem.Status.WORKING
			_arrive(game)
			_look(game, c, yaw + 38.0, 15.0)
			await _frames(40)
			_save(out, "cog_stage_%d" % goal[0])
		return
	var shore := Vector2i.ZERO
	for dx: int in [-24, -30, 28, 34, 40]:
		var x := yard.origin.x + dx
		var z := map.size - 1
		while z > 0 and map.is_water(x, z):
			z -= 1
		var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + 2, mini(z + 22, map.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
			shore = Vector2i(x, z)
			break
	map.remove_trees_in(Rect2i(shore - Vector2i(14, 16), Vector2i(28, 24)))
	game.region_view.rebuild_trees(PackedInt32Array(range(map.size * map.size)))
	yard.order.stage = ShipOrder.STAGES
	while sim.fleet.boats.is_empty() or sim.fleet.boats.values()[0].phase != Boat.Phase.MOORED:
		sim.step()
	yard.wanted_workers = 0
	sim.workforce.mark_changed()
	var boat: Boat = sim.fleet.boats.values()[0]
	var trade := sim.fleet.trade
	_hour(sim, 8)
	if part == "cog_load" or part == "cog_ui":
		for good: StringName in [&"stone", &"wool", &"cheese", &"shoes", &"planks"]:
			trade.set_sale(good, true, 10)
		while trade.loaded(boat) < 34:
			sim.step()
		if part == "cog_ui":
			game.trade_panel.open()
			await _frames(20)
			_save(out, "cog_trade")
			game.trade_panel.choose(&"stone")
			await _frames(20)
			_save(out, "cog_trade_good")
			return
	if part == "mail":
		boat.mail = 1
	for view: Array in [["side", 80.0, 27.0], ["back", 215.0, 14.0], ["bow", 40.0, 14.0], ["deck", 120.0, 12.0]] if part == "mail" else [["side", 80.0, 27.0], ["back", 215.0, 15.0]] if part == "cog" else [["deck", 200.0, 11.0], ["bow", 35.0, 13.0]] if part == "cog_load" else []:
		_sail_look(game, boat, view[1], view[2])
		await _frames(40)
		_save(out, "cog_" + str(view[0]))
	if part in ["cog", "cog_load", "mail"]:
		return
	if part == "cog_gold":
		boat.cargo[&"stone"] = 40
		trade.send(boat.id)
		while boat.phase != Boat.Phase.AWAY:
			sim.step()
		while boat.phase != Boat.Phase.MOORED:
			sim.step()
		_sail_look(game, boat, 50.0, 11.0)
		await _frames(40)
		_save(out, "cog_gold")
		return
	if post:
		sim.fleet.voyage.sail(boat)
	else:
		boat.cargo[&"stone"] = 40
	boat.leaving = true
	while boat.phase != Boat.Phase.VOYAGE or sim.tick < boat.set_tick + 14:
		sim.step()
	for view: Array in [["sea_side", 80.0, 27.0], ["sea_bow", 35.0, 24.0], ["sea_back", 205.0, 24.0]]:
		_sail_look(game, boat, view[1], view[2])
		await _frames(40)
		_save(out, "cog_" + str(view[0]))


## The harbour's own buildings. dock_store, dock_crane: from all sides; dock_lift: one round of the crane; dock_work:
## dockers with their barrows; dock_site: both being built; dock_place: choosing the place.
func _docks(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var map := sim.region
	sim.setup.free_building = true
	sim.population.add_settlers(12, 4)
	sim.stockpile.add_all({&"bread": 3000, &"wood": 700, &"planks": 700, &"stone": 700, &"wool": 160, &"cheese": 120, &"shoes": 60, &"fish": 100} as Dictionary[StringName, int])
	var shape := RegionShape.of(sim.region)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not map.is_water(x, z + 1):
		z += 1
	for wide: int in [22, 18, 14]:
		if sim.roads.plan(Vector2i(x - wide, z - 1), Vector2i(x + wide, z + 19), RoadSystem.Kind.QUAY_HIGH).problem == RoadSystem.Problem.NONE:
			sim.roads.build(Vector2i(x - wide, z - 1), Vector2i(x + wide, z + 19), RoadSystem.Kind.QUAY_HIGH)
			break
	map.remove_trees_in(Rect2i(x - 40, z - 40, 80, 60))
	game.region_view.rebuild_trees(PackedInt32Array(range(map.size * map.size)))
	sim.harbour.next_tick = 4 * GameCalendar.MINUTES_PER_DAY
	if part == "dock_place":
		_hour(sim, 10)
		for id: StringName in [&"harbour_crane", &"harbour_store"]:
			game.build_tool.start(id)
			game.build_tool._move_to(Vector2i(x + 4, z + (15 if id == &"harbour_crane" else 6)))
			_look(game, map.index(x, z + 12), 32.0, 34.0)
			await _frames(30)
			_save(out, String(id))
		return
	var spot := HarbourCranes.nearest(sim, sim.building_defs[&"harbour_crane"], Vector2i(x + 14, z + 16), 14)
	var crane: Building = sim.buildings.buildings[sim.buildings.place(&"harbour_crane", Vector2i(spot.x, spot.y), spot.z)]
	var store: Building = null
	for dz: int in range(12, -30, -1):
		var id := sim.buildings.place(&"harbour_store", Vector2i(x - 6, z + dz - 9), 0)
		if id:
			store = sim.buildings.buildings[id]
			break
	print("crane ", crane.origin, " ", crane.rotation, " store ", store.origin, " ", store.quay)
	if part == "dock_site":
		for k: int in 3:
			for i: int in 130:
				sim.step()
			_look(game, map.index(x, z + 6), 28.0, 34.0)
			await _frames(30)
			_save(out, "site_%d" % k)
		return
	_done_at_once(sim, crane)
	_done_at_once(sim, store)
	for good: StringName in [&"stone", &"wool", &"cheese", &"shoes", &"planks", &"fish"]:
		sim.fleet.trade.set_sale(good, true, 10)
	_hour(sim, 6)
	_hour(sim, 9)
	var mid := map.index(int(crane.middle().x), int(crane.middle().y))
	var house := map.index(int(store.middle().x), int(store.middle().y))
	if part == "dock_store":
		for view: Array in [["front", 25.0, 34.0], ["left", -35.0, 30.0], ["back", 205.0, 32.0]]:
			_look(game, house, view[1], view[2])
			game.rig.target.y = 3.5
			await _frames(30)
			_save(out, "store_" + str(view[0]))
		return
	var boat := Boat.new()
	boat.id = 77
	boat.kind = &"cog"
	boat.name = "Pękata Berta"
	var ahead := Vector2(0, 1).rotated(-crane.rotation * PI * 0.5)
	var at := crane.middle() + ahead * (2.5 + sim.ship_defs[&"cog"].half_width + 0.3)
	boat.add_key(0.0, at, rad_to_deg(atan2(-ahead.y, ahead.x)))
	boat.place = Vector3i(roundi(at.x * 100), roundi(at.y * 100), 0)
	boat.has_place = true
	boat.phase = Boat.Phase.MOORED
	boat.out = Vector2i(ahead.round())
	sim.fleet.boats[77] = boat
	sim.fleet.refresh()
	if part == "dock_crane":
		for view: Array in [["front", 25.0, 30.0], ["side", 95.0, 28.0], ["back", 200.0, 28.0]]:
			_look(game, mid, crane.rotation * 90.0 + view[1], view[2])
			game.rig.target.y = 4.0
			await _frames(30)
			_save(out, "crane_" + str(view[0]))
		return
	if part == "dock_barrow":
		for i: int in 2000:
			sim.step()
			boat.cargo.clear()
			var found := 0
			for h: int in sim.logistics.hauls:
				var c: Citizen = sim.population.citizens[h]
				if sim.logistics.hauls[h].building_id < 0 and sim.logistics.hauls[h].loaded and c.workplace_id == store.id and c.walk and Walk.centre(sim.routine.cell_now(c), map.size).x > store.rect().end.x - 5:
					found = h
			if found == 0:
				continue
			for k: int in 2:
				_arrive(game)
				_look(game, sim.routine.cell_now(sim.population.citizens[found]), [-60.0, 75.0][k], 9.0)
				game.rig.target.y = 4.2
				await _frames(20)
				_save(out, "barrow_%d" % k)
			return
		return
	if part == "dock_work":
		for view: Array in [["wide", 30.0, 32.0], ["wheel", 120.0, 11.0]]:
			var where := -1
			for i: int in 13:
				sim.step()
			for i: int in 400:
				sim.step()
				boat.cargo.clear()
				for h: int in sim.logistics.hauls:
					var c: Citizen = sim.population.citizens[h]
					if sim.logistics.hauls[h].building_id < 0 and sim.logistics.hauls[h].loaded and c.workplace_id == store.id and c.walk:
						var cell := sim.routine.cell_now(c)
						if not Rect2(store.rect().grow(-1)).has_point(Walk.centre(cell, map.size)):
							where = cell
				if where >= 0:
					break
			print("docker ", where, " tick ", sim.tick, " on board ", sim.fleet.trade.loaded(boat))
			if view[0] in ["wide", "wheel"] or where < 0:
				where = mid
			_arrive(game)
			_look(game, where, view[1], view[2])
			game.rig.target.y = 3.2 if view[0] != "wide" else 1.0
			await _frames(30)
			_save(out, "work_" + str(view[0]))
			if view[0] == "wheel":
				var wheel: HarbourCraneView = game.buildings_view.lift(crane.id)
				wheel._t = 0.2
				wheel._pose()
				for k: int in 2:
					_arrive(game)
					_look(game, mid, [78.0, 188.0][k], 10.0)
					game.rig.target.y = 4.8
					await _frames(20)
					_save(out, "wheel_%d" % k)
		return
	var lift: HarbourCraneView = game.buildings_view.lift(crane.id)
	lift._t = -1.0
	sim.cranes.note(SeaTrade.place_id(77), &"wool")
	lift._begin()
	for t: float in [0.03, 0.24, 0.42, 0.66]:
		lift._t = t
		lift._pose()
		_arrive(game)
		_look(game, mid, crane.rotation * 90.0 + 50.0, 24.0)
		game.rig.target.y = 4.0
		await _frames(20)
		_save(out, "lift_%d" % roundi(t * 100.0))


func _sail_look(game: Node, boat: Boat, turn: float, far: float) -> void:
	var sim: Simulation = game.runner.simulation
	_arrive(game)
	var at := boat.pose(sim.tick)
	_look(game, sim.region.index(clampi(int(at.x), 0, sim.region.size - 1), clampi(int(at.y), 0, sim.region.size - 1)), rad_to_deg(at.z) + turn, far)
	game.rig.target = Vector3(at.x, 2.0, at.y)


## Sea fishers. trip_shore: the net house, going on board, carrying the catch; trip_net: laying the net and winding it
## in; trip_hold: emptying it, the way home.
func _trip(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var map := sim.region
	sim.setup.free_building = true
	sim.population.add_settlers(8, 8)
	sim.stockpile.add_all({&"bread": 900, &"wood": 900, &"planks": 900} as Dictionary[StringName, int])
	var yard_def: BuildingDef = sim.building_defs[&"shipyard"]
	var spot := ShoreFace.nearest(sim, yard_def, Vector2i(roundi(map.size * 0.5), map.size - 40), 70)
	var yard: Building = sim.buildings.buildings[sim.buildings.place(&"shipyard", Vector2i(spot.x, spot.y), spot.z)]
	_done_at_once(sim, yard)
	yard.wanted_workers = 0
	var shore := Vector2i.ZERO
	for dx: int in [-24, -30, 28, 34, 40]:
		var x := yard.origin.x + dx
		var z := map.size - 1
		while z > 0 and map.is_water(x, z):
			z -= 1
		var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + 2, mini(z + 22, map.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
			shore = Vector2i(x, z)
			break
	var b: Building = null
	for i: int in 1600:
		@warning_ignore("integer_division")
		var o := shore + Vector2i(i % 40 - 20, -10 - i / 40)
		if sim.buildings.check(&"net_house", o, 0) == BuildingSystem.Problem.NONE:
			b = sim.buildings.buildings[sim.buildings.place(&"net_house", o, 0)]
			break
	_done_at_once(sim, b)
	map.remove_trees_in(b.rect().grow(9))
	game.region_view.rebuild_trees(PackedInt32Array(range(map.size * map.size)))
	sim.fleet.order(yard.id, "Niezatapialny 2")
	yard.order.stage = ShipOrder.STAGES
	while sim.fleet.boats.is_empty() or sim.fleet.boats.values()[0].phase != Boat.Phase.MOORED:
		sim.step()
	var boat: Boat = sim.fleet.boats.values()[0]
	_hour(sim, 6)
	var house := map.index(b.rect().get_center().x, b.rect().get_center().y + 1)
	if part == "trip_shore":
		for near: int in 2:
			_look(game, house, 28.0 if near == 0 else -30.0, 13.0 if near == 0 else 20.0)
			await _frames(40)
			_save(out, "trip_house_%d" % near)
		game.build_tool.selected.emit(b.id)
		while boat.crew.size() < 3 and boat.phase == Boat.Phase.MOORED:
			sim.step()
		await _boat_shot(game, out, "trip_board", 60.0, 16.0)
	while boat.phase != Boat.Phase.OUT:
		sim.step()
	if part == "trip_net":
		while sim.tick < boat.casts[0] - 50:
			sim.step()
		await _boat_shot(game, out, "trip_sail", 130.0, 12.0)
		for goal: Array in [["cast", 0, 0.35, 60.0, 17.0], ["ring", 0, 0.9, 100.0, 22.0], ["haul", 1, 0.35, 100.0, 16.0], ["winch", 1, 0.65, 70.0, 14.0], ["lift", 1, 0.95, 60.0, 14.0]]:
			while sim.tick < lerpf(boat.casts[goal[1]], boat.casts[goal[1] + 1], goal[2]):
				sim.step()
			await _boat_shot(game, out, "trip_" + str(goal[0]), goal[3] * boat.side, goal[4])
	elif part == "trip_hold":
		for goal: Array in [["over", 0.3, 140.0, 14.0], ["pour", 0.6, 60.0, 13.0], ["poured", 0.75, 130.0, 12.0]]:
			while sim.tick < lerpf(boat.casts[2], boat.casts[3], goal[1]):
				sim.step()
			await _boat_shot(game, out, "trip_" + str(goal[0]), goal[2] * boat.side, goal[3])
		while boat.phase != Boat.Phase.SAIL:
			sim.step()
		for i: int in 40:
			sim.step()
		await _boat_shot(game, out, "trip_home", 60.0, 13.0)
	else:
		while boat.phase != Boat.Phase.MOORED:
			sim.step()
		for goal: int in [1, 2]:
			for i: int in 60:
				sim.step()
				var busy := 0
				for w: Citizen in sim.workforce.workers_of(b.id):
					busy += 1 if w.act == Citizen.Act.LOAD and w.until_tick - sim.tick < 12 else 0
				if busy >= goal:
					break
			await _boat_shot(game, out, "trip_unload_%d" % goal, 70.0 if goal == 1 else -60.0, 13.0)
		for i: int in 14:
			sim.step()
		await _boat_shot(game, out, "trip_carry", 150.0, 15.0)
		_hour(sim, 19)
		game.build_tool.selected.emit(0)
		_look(game, house, 28.0, 13.0)
		await _frames(30)
		_save(out, "trip_stock")


func _done_at_once(sim: Simulation, b: Building) -> void:
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})


func _boat_shot(game: Node, out: String, file_name: String, turn: float, distance: float) -> void:
	var sim: Simulation = game.runner.simulation
	var at: Vector3 = sim.fleet.boats.values()[0].pose(sim.tick)
	_arrive(game)
	_look(game, 0, rad_to_deg(at.z) + turn, distance)
	game.rig.target = Vector3(at.x, 1.0, at.y)
	game.rig.snap()
	await _frames(24)
	_save(out, file_name)


## Wild animals and hunters. hunt_herd: the herds; hunt_lodge: the lodge in the day; hunt_go: a hunt from sneaking to the shot;
## hunt_home: tying and carrying the game.
func _hunt(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(4, 2)
	sim.stockpile.add_all({&"bread": 900} as Dictionary[StringName, int])
	if part == "hunt_herd":
		_hour(sim, 8)
		for kind: int in Animal.Kind.size():
			for h: WildlifeSystem.Herd in sim.wildlife.herds.values():
				if h.kind == kind:
					for i: int in 200:
						if h.members.all(func(id: int) -> bool: return not sim.wildlife.animals[id].moving()):
							break
						sim.step()
					var middle := Vector2.ZERO
					for id: int in h.members:
						middle += sim.wildlife.animals[id].at(sim.tick) / h.members.size()
					_clear_around(game, sim.region.index(int(middle.x), int(middle.y)), 8.0)
					_look(game, sim.region.index(int(middle.x), int(middle.y)), 40.0, 17.0 if kind < 2 else 11.0)
					await _settle(game)
					_save(out, "herd_%d" % kind)
					var a := sim.wildlife.animals[h.members[0]]
					sim.wildlife.frighten_herd(h.id, middle + Vector2(3, 3))
					for i: int in 2:
						sim.step()
					_look(game, sim.region.index(int(a.at(sim.tick).x), int(a.at(sim.tick).y)), 60.0, 10.0)
					await _settle(game)
					_save(out, "herd_%d_run" % kind)
					break
		return
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	var b: Building = null
	for r: int in range(16, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if b == null and sim.buildings.check(&"hunter_lodge", at, 0) == BuildingSystem.Problem.NONE:
				b = sim.buildings.buildings[sim.buildings.place(&"hunter_lodge", at, 0)]
	_done_at_once(sim, b)
	sim.region.remove_trees_in(b.rect().grow(5))
	game.region_view.rebuild_trees(PackedInt32Array(range(sim.region.size * sim.region.size)))
	var house := sim.region.index(b.rect().get_center().x, b.rect().get_center().y + 1)
	if part == "hunt_lodge":
		_hour(sim, 9)
		for i: int in 3:
			sim.step()
		b.output = {&"meat": 14, &"hide": 2}
		sim.hunting.hunts.clear()
		sim.hunting._of.clear()
		game.citizens_view._stations_old = true
		sim.logistics.instant = false
		for id: int in sim.population.citizens:
			var c := sim.population.citizens[id]
			if c.workplace_id == b.id:
				c.cell = sim.routine.door_cell(b)
				c.walk = null
				c.act = Citizen.Act.WORK
				c.building_id = b.id
				c.until_tick = 1 << 30
		b.status = ProductionSystem.Status.WORKING
		game.runner.clock.set_paused(true)
		for i: int in 3:
			_look(game, house, [28.0, -35.0, 150.0][i], [15.0, 15.0, 22.0][i])
			await _settle(game)
			_save(out, "lodge_%d" % i)
		game.build_tool.selected.emit(b.id)
		_look(game, house, 10.0, 12.0)
		await _settle(game)
		_save(out, "lodge_panel")
		return
	var goals: Array = [[Hunt.Stage.STALK, 6, 11.0], [Hunt.Stage.AIM, 11, 6.0], [Hunt.Stage.SHOT, 1, 13.0]] if part == "hunt_go" \
		else [[Hunt.Stage.TIE, 8, 8.0], [Hunt.Stage.CARRY, 9, 9.0], [Hunt.Stage.CARRY, 30, 9.0]]
	var n := 0
	for g: Array in goals:
		var h: Hunt = null
		for i: int in 6000:
			h = sim.hunting.hunts.get(b.id)
			if h and h.stage == g[0] and sim.tick - h.since >= g[1] and (Hunt.big(h.kind) or part == "hunt_go"):
				break
			sim.step()
		var c: Citizen = sim.population.citizens[h.party[0]]
		var at := game.citizens_view.position_of(c, sim.tick) as Vector4
		var ahead := Vector2(at.x, at.z)
		var yaw := 60.0
		if sim.wildlife.animals.has(h.prey):
			var prey := sim.wildlife.animals[h.prey].at(sim.tick)
			yaw = rad_to_deg(atan2(prey.x - ahead.x, prey.y - ahead.y)) + 75.0
			ahead = ahead.lerp(prey, 1.0 if part == "hunt_home" else 0.1 if g[0] == Hunt.Stage.AIM else 0.5)
		else:
			yaw = rad_to_deg(at.w) + 70.0
		_clear_around(game, sim.region.index(int(ahead.x), int(ahead.y)), 9.0)
		_look(game, sim.region.index(int(ahead.x), int(ahead.y)), yaw, g[2])
		game.rig.target = Vector3(ahead.x, sim.region.surface_m(int(ahead.x), int(ahead.y)) + 0.6, ahead.y)
		game.rig.snap()
		await _settle(game)
		_save(out, "%s_%d" % [part, n])
		n += 1


## Hides, leather and shoes. leather_houses_tan, leather_houses_shoes: both looks, from far, opened;
## leather_tan, leather_shoes: the work, step by step; leather_carry: a hide from the beam to the vat; leather_people: old and new shoes, trying them on, clothes, loads.
func _leather(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(6, 1)
	sim.stockpile.add_all({&"bread": 900} as Dictionary[StringName, int])
	game.runner.clock.set_paused(true)
	var tan := part in ["leather_tan", "leather_carry"]
	if part.begins_with("leather_houses"):
		_hour(sim, 9)
		for id: StringName in [&"tannery" if part.ends_with("tan") else &"tailor" if part.ends_with("tailor") else &"shoemaker"]:
			for look: int in 2:
				# the look goes by the number of the building
				while posmod(sim.buildings.next_id(), 2) != look:
					sim.buildings.set("_next_id", sim.buildings.next_id() + 1)
				var b: Building = sim.buildings.buildings[_place_apart(sim, id)]
				b.input = {(&"hide" if id == &"tannery" else &"leather"): 5}
				b.output = {(&"leather" if id == &"tannery" else &"coat" if id == &"tailor" else &"shoes"): 6}
				if id == &"tailor":
					b.input[&"hide"] = 4
				game.citizens_view._stations_old = true
				var house := sim.region.index(b.rect().get_center().x, b.rect().get_center().y + 1)
				for i: int in 2 if look == 0 else 1:
					_look(game, house, [28.0, -35.0][i], 17.0)
					await _settle(game)
					_save(out, "%s_%d_%d" % [id, look, i])
				if look == 0:
					_look(game, house, 28.0, 60.0)
					await _settle(game)
					_save(out, "%s_far" % id)
					game.buildings_view.open(b.id)
					for i: int in 2:
						_look(game, sim.region.index(b.rect().get_center().x, b.rect().get_center().y - 1), [20.0, 200.0][i], 11.0)
						await _frames(40)
						_save(out, "%s_open_%d" % [id, i])
		game.build_bar.open(5)
		await _frames(20)
		_save(out, "cards")
		return
	var b: Building = sim.buildings.buildings[_place_apart(sim, &"tannery" if tan else &"tailor" if part == "leather_tailor" else &"shoemaker")]
	var def: BuildingDef = sim.building_defs[b.def_id]
	_hour(sim, 6)
	_hour(sim, 9)
	sim.region.remove_trees_in(b.rect().grow(5))
	game.region_view.rebuild_trees(PackedInt32Array(range(sim.region.size * sim.region.size)))
	var middle := ProductionSystem.centre(b)
	if part == "leather_people":
		var row := 0
		var meadow := sim.region.index(int(middle.x), b.rect().position.y - 11)
		_clear_around(game, meadow, 9.0)
		for c: Citizen in sim.population.citizens.values():
			if c.stage == Citizen.Stage.CHILD or row >= 6:
				continue
			c.walk = null
			c.act = Citizen.Act.SHOES
			c.building_id = 0
			c.cell = meadow + (row - 3) * 2
			c.until_tick = sim.tick + [10, 8, 5, 3, 2, 0][row]
			c.shoes_until = 0 if row in [0, 3] else sim.tick + 9000
			row += 1
		for i: int in 2:
			_look(game, meadow, [0.0, 40.0][i], [9.0, 6.0][i])
			await _settle(game)
			_save(out, "people_%d" % i)
		return
	if part.ends_with("_new"):
		for c: Citizen in sim.population.citizens.values():
			c.shoes_until = 1 << 30
	var tan_steps: Array = [0.1, 0.16, 0.22, 0.5, 0.56, 0.68, 0.8, 0.95]
	var steps := tan_steps if tan else [0.1, 0.2, 0.3, 0.4, 0.765, 0.8, 0.9] if part == "leather_tailor" else [0.05, 0.2, 0.24, 0.34, 0.45, 0.47]
	if part == "leather_carry":
		for k: int in 900:
			b.input[&"hide"] = 4
			b.output.clear()
			if b.cycle_active and b.workers == 2 and absf(ProductionSystem.smooth_progress(b, def, 0.0) - 0.41) < 0.012:
				break
			sim.step()
		_look(game, sim.region.index(int(middle.x), int(middle.y) + 1), 10.0, 9.0)
		await _settle(game)
		game.runner.clock.set_paused(false)
		for i: int in 6:
			await create_timer(0.45).timeout
			_save(out, "carry_%d" % i)
		return
	var n := 0
	for goal: float in steps:
		for k: int in 900:
			b.input[&"hide" if tan else &"leather"] = 4
			b.output = {(&"leather" if tan else &"coat" if part == "leather_tailor" else &"shoes"): 5}
			if part == "leather_tailor":
				b.input[&"leather"] = 4
				b.input[&"hide"] = 4
			if b.cycle_active and b.workers == 2 and absf(ProductionSystem.smooth_progress(b, def, 0.0) - goal) < 0.012:
				break
			sim.step()
		game.citizens_view.set("_seconds", n * 0.93 + 0.4)
		game.citizens_view._stations_old = true
		_look(game, sim.region.index(int(middle.x) + (0 if tan else 2), int(middle.y) + (1 if tan else -1)), ([10.0, 60.0, -30.0] if tan else [70.0, 110.0, 5.0])[n % 3], 9.0 if tan else 7.5)
		await _settle(game)
		_save(out, "%s_%d" % [part, n])
		n += 1


## The winter. winter_coats: every trade in a coat, from the front, the back, near and far; winter_cold: the gestures of those
## without one; winter_fire: around the campfire; winter_put_on: a new coat; winter_town: a day with and without coats.
func _winter_people(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(8, 2)
	sim.stockpile.add_all({&"bread": 1900} as Dictionary[StringName, int])
	game.runner.clock.set_paused(true)
	sim.tick = (sim.calendar.days_per_year() * (0 if part == "winter_first" else 1) + sim.calendar.days_per_season * 3 + 1) * 1440
	_hour(sim, 11)
	var fire := sim.routine.camp()
	if part == "winter_town":
		var shop: Building = sim.buildings.buildings[_place_apart(sim, &"tailor")]
		_place_apart(sim, &"sawmill")
		sim.stockpile.add_all({&"wood": 60, &"hide": 20, &"leather": 20} as Dictionary[StringName, int])
		for k: int in 300:
			sim.step()
		var n := 0
		for c: Citizen in sim.population.citizens.values():
			if c.stage != Citizen.Stage.CHILD and n < 9:
				c.coat_until = 1 << 30
				n += 1
		for k: int in 900:
			shop.input = {&"hide": 4, &"leather": 4}
			shop.output = {&"coat": 4}
			sim.step()
			if shop.status == ProductionSystem.Status.WORKING and shop.workers == 2 and sim.population.citizens.values().any(func(c: Citizen) -> bool: return c.act == Citizen.Act.COAT and c.walk == null):
				break
		game.citizens_view._stations_old = true
		var house := sim.region.index(shop.rect().get_center().x, shop.rect().get_center().y + 1)
		for i: int in 3:
			_look(game, house, [28.0, -20.0, 60.0][i], [13.0, 11.0, 40.0][i])
			await _settle(game)
			_save(out, "town_%d" % i)
		game.population_panel.toggle()
		await _frames(10)
		_save(out, "town_panel")
		game.population_panel.hide()
		game.build_bar.open(5)
		await _frames(20)
		_save(out, "town_cards")
		return
	if part == "winter_fire":
		var k := 0
		for c: Citizen in sim.population.citizens.values():
			if c.stage == Citizen.Stage.CHILD:
				continue
			c.stage = Citizen.Stage.ADULT
			c.walk = null
			c.building_id = 0
			c.act = Citizen.Act.WARM if k < 4 else Citizen.Act.STROLL
			c.cell = fire + [1, -1, sim.region.size, -sim.region.size][k] if k < 4 else fire + 4 + k * 2 * sim.region.size
			c.until_tick = sim.tick + 5000
			k += 1
		for i: int in 3:
			_look(game, fire, [20.0, 110.0, 60.0][i], [8.0, 8.0, 14.0][i])
			await _settle(game)
			_save(out, "fire_%d" % i)
		return
	var meadow := fire + 14
	_clear_around(game, meadow, 14.0)
	var people: Array[Citizen] = []
	for c: Citizen in sim.population.citizens.values():
		c.walk = null
		c.act = Citizen.Act.STROLL
		c.building_id = 0
		c.until_tick = 1 << 30
		c.coat_until = 1 << 30 if part == "winter_coats" else 0
		# the years have passed for them too
		c.stage = Citizen.Stage.CHILD if people.size() in [8, 19] else Citizen.Stage.ELDER if people.size() == 18 else Citizen.Stage.ADULT
		people.append(c)
	var trades := PersonMeshes.TRADES.duplicate()
	for i: int in people.size():
		var c := people[i]
		@warning_ignore("integer_division")
		c.cell = meadow + (i % 10 - 5) * 2 + (i / 10) * 3 * sim.region.size if part != "winter_put_on" else meadow + (i - 4) * 2 + (0 if i < 9 else 900)
		if part == "winter_coats" and c.stage == Citizen.Stage.ADULT:
			c.workplace_id = 0
			var l: CitizensView.Look = game.citizens_view._look(c, CitizensView.Indoors.NO)
			l.outfit = trades[i % trades.size()]
			l.number = PersonMeshes.OUTFITS.find(l.outfit) * 2 + (1 if c.female else 0)
			l.hair = CitizensView.hair_of(c, l.outfit)
		if part == "winter_put_on":
			c.act = Citizen.Act.COAT
			c.stage = Citizen.Stage.ADULT
			c.coat_until = 1 << 30
			c.until_tick = sim.tick + 14 - roundi([0.5, 2, 4, 6, 8, 10, 11, 12, 13][mini(i, 8)] as float)
		if part == "winter_cold":
			# far enough from each other not to talk; one gesture each
			@warning_ignore("integer_division")
			c.appearance_seed = c.appearance_seed / 628 * 628
			c.warm_until = 0
			c.cell = meadow + (i - 1) * 4 if i < 4 else meadow + 40 * sim.region.size + i * 3
	for i: int in 3 if part == "winter_put_on" else 4:
		if part == "winter_cold":
			game.citizens_view.chats.clear()
			_look(game, meadow + [2, 2, 0, 6][i] - sim.region.size, 6.0, [9.0, 9.0, 6.0, 6.0][i])
		elif part == "winter_put_on":
			_look(game, meadow + [-6, 0, 6][i], 5.0, 7.0)
		else:
			_look(game, meadow + 3 * sim.region.size, [0.0, 0.0, 180.0, 30.0][i], [15.0, 9.0, 12.0, 45.0][i])
		await _settle(game)
		for k: int in 4 if part == "winter_cold" else 0:
			var t := 0.0
			while absf(Idling.pose(people[k], t, 3, 11, true) - [Idling.SHIVER, Idling.BLOW, Idling.STAMP, Idling.COLD][k] - 0.4 - 0.1 * (i % 3)) > 0.02 and t < 900.0:
				t += 0.02
			game.citizens_view._still[people[k].id] = t
		await _frames(2)
		_save(out, "%s_%d" % [part, i])


## Paused, with everybody where they belong; the animals still finish lying down or lifting the head.
func _settle(game: Node) -> void:
	_arrive(game)
	game.wildlife._states.clear()
	for i: int in 14:
		game.wildlife.step(0.1, float(game.runner.simulation.tick) + 0.01, 1.0, Vector2(game.rig.target.x, game.rig.target.z), 20.0)
	await _frames(24)
	_arrive(game)
	await _frames(3)


## Gatherers. forage_hut: the hut and a basket on the way; forage_pick: people at every kind of plant; forage_year: the same
## place in four seasons.
func _forage(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(4, 2)
	sim.stockpile.add_all({&"bread": 9000} as Dictionary[StringName, int])
	var season := sim.calendar.days_per_season * GameCalendar.MINUTES_PER_DAY
	if part == "forage_year":
		var best := 0
		var most := -1
		for cell: int in sim.forage.plants:
			var kinds := {}
			for other: int in sim.forage.plants:
				if Walk.centre(cell, sim.region.size).distance_to(Walk.centre(other, sim.region.size)) < 9.0:
					kinds[sim.forage.plants[other].kind] = true
			if kinds.size() > most:
				most = kinds.size()
				best = cell
		_clear_around(game, best, 10.0)
		for i: int in 4:
			@warning_ignore("integer_division")
			sim.tick = roundi(season * [0.7, 1.5, 2.4, 3.4][i]) / 1440 * 1440 + 660
			_look(game, best, 30.0, 15.0)
			game.forage.refresh()
			await _frames(40)
			_save(out, "forage_year_%d" % i)
		return
	var b: Building = null
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(16, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if b == null and sim.buildings.check(&"gatherer_hut", at, 0) == BuildingSystem.Problem.NONE:
				b = sim.buildings.buildings[sim.buildings.place(&"gatherer_hut", at, 0)]
	_done_at_once(sim, b)
	sim.region.remove_trees_in(b.rect().grow(5))
	game.region_view.rebuild_trees(PackedInt32Array(range(sim.region.size * sim.region.size)))
	var house := sim.region.index(b.rect().get_center().x, b.rect().get_center().y + 1)
	if part == "forage_hut":
		_hour(sim, 9)
		b.output = {&"berries": 6, &"mushrooms": 4, &"herbs": 4, &"nuts": 3, &"apples": 6}
		for c: Citizen in sim.workforce.workers_of(b.id):
			c.cell = sim.routine.door_cell(b)
			c.walk = null
			c.act = Citizen.Act.WORK
			c.building_id = b.id
			c.until_tick = 1 << 30
		b.status = ProductionSystem.Status.WORKING
		game.citizens_view._stations_old = true
		for i: int in 3:
			_look(game, house, [28.0, -35.0, 150.0][i], [14.0, 14.0, 20.0][i])
			await _settle(game)
			_save(out, "gatherers_%d" % i)
		game.build_tool.selected.emit(b.id)
		_look(game, house, 10.0, 12.0)
		await _settle(game)
		_save(out, "gatherers_panel")
		return
	for goal: Array in [["herbs", 0.0, ForagePlant.Kind.HERBS], ["berries", 1.5, ForagePlant.Kind.BLUEBERRY], ["raspberries", 1.5, ForagePlant.Kind.RASPBERRY], ["mushrooms", 2.4, ForagePlant.Kind.MUSHROOM], ["nuts", 2.4, ForagePlant.Kind.HAZEL], ["apples", 2.4, ForagePlant.Kind.APPLE]]:
		@warning_ignore("integer_division")
		sim.tick = maxi(sim.tick, roundi(season * goal[1]) / 1440 * 1440 + 361)
		var found: Citizen = null
		for i: int in 1440 * 3:
			sim.step()
			for c: Citizen in sim.workforce.workers_of(b.id):
				if c.act == Citizen.Act.PICK and c.plant_since >= 0 and sim.tick - c.plant_since > 22 and sim.forage.plants[c.plant].kind == goal[2]:
					found = c
			if found:
				break
		if found == null:
			print("nobody at ", goal[0])
			continue
		_clear_around(game, found.plant, 6.0)
		var way := Walk.centre(found.plant, sim.region.size) - Walk.centre(found.cell, sim.region.size)
		_look(game, found.plant, rad_to_deg(atan2(way.x, way.y)) + 70.0, 6.5)
		game.forage.refresh()
		await _settle(game)
		_save(out, "pick_" + str(goal[0]))
	for i: int in 400:
		var carrier: Citizen = null
		for c: Citizen in sim.workforce.workers_of(b.id):
			if c.act == Citizen.Act.GATHER and c.walk and c.walk.progress(sim.tick) > 3.0:
				carrier = c
		if carrier:
			var at := game.citizens_view.position_of(carrier, sim.tick) as Vector4
			var cell := sim.region.index(int(at.x), int(at.z))
			_clear_around(game, cell, 6.0)
			_look(game, cell, rad_to_deg(at.w) + 40.0, 7.0)
			await _settle(game)
			_save(out, "pick_carry")
			break
		sim.step()


## The harvest festival: feast = setting up and the evening, feast_near = dancers, musicians and tables from near.
func _feast(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(16, 8)
	for good: StringName in [&"bread", &"fish", &"meat", &"apples", &"berries", &"cider", &"beer"]:
		sim.stockpile.add(good, 900)
	_place_apart(sim, &"storehouse")
	for i: int in 3:
		_place_apart(sim, &"house_medium")
	_hour(sim, 12)
	sim.farming.harvest_year = 0
	_hour(sim, 18)
	var feast := sim.feast
	print("feast at ", feast.place, " guests ", feast.guests.size())
	if feast.place < 0:
		return
	_clear_around(game, feast.place, 22.0)
	if part == "feast_drinks":
		# somebody on the way with a barrel, then the barrels and those who drink
		for i: int in 200:
			sim.step()
			var with := sim.population.citizens.values().filter(func(c: Citizen) -> bool: return c.errand in HarvestFeast.DRINKS and c.errand_n > 0 and c.walk != null)
			if not with.is_empty():
				for k: int in 6:
					for n: int in 11:
						sim.step()
					_look(game, sim.routine.cell_now(with[0]), 40.0, 11.0)
					await _frames(6)
					_save(out, "roll_%d" % k)
				break
		while not feast.begun or sim.calendar.minute_of_day(sim.tick) < 21 * 60:
			sim.step()
		print("barrels ", feast.barrels)
		for yaw: float in [0.0, 40.0, 320.0]:
			_look(game, feast.place - 3 * sim.region.size, yaw, 9.0)
			await _arrive(game)
			await _settle(game)
			_save(out, "barrels_%d" % yaw)
		return
	if part == "feast":
		while feast.ready < 90:
			sim.step()
		_look(game, feast.place, 30.0, 17.0)
		await _arrive(game)
		await _settle(game)
		_save(out, "feast_setup")
	while not feast.begun or sim.calendar.minute_of_day(sim.tick) < 21 * 60 + 30:
		sim.step()
	while FeastView.music(sim.tick).x == 0.0 or FeastView.music(sim.tick + 20).x == 0.0:
		sim.step()
	if part == "feast":
		for yaw: float in [30.0, 200.0]:
			_look(game, feast.place, yaw, 19.0)
			await _arrive(game)
			await _settle(game)
			_save(out, "feast_%d" % yaw)
		return
	var size := sim.region.size
	for spot: Array in [["dance", 0, 0, 20.0], ["music", 0, -4, 55.0], ["table", 5, 0, 290.0], ["table2", -5, 0, 160.0]]:
		_look(game, feast.place + int(spot[1]) + int(spot[2]) * size, spot[3], 7.5)
		await _arrive(game)
		await _settle(game)
		_save(out, "feast_%s" % spot[0])


## One field through its year.
func _sound(game: Node, out: String) -> void:
	game.open_menu()
	await _frames(6)
	_save(out, "sound_menu")
	game.open_volumes()
	await _frames(6)
	_save(out, "sound_sliders")


func _seasons(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(10, 0)
	sim.stockpile.add(&"bread", 9000)
	var b: Building = sim.buildings.buildings[_place_apart(sim, &"field")]
	var c := ProductionSystem.centre(b)
	var cell := sim.region.index(int(c.x), int(c.y))
	_clear_around(game, cell, 14.0)
	var length := sim.calendar.days_per_season
	Farming.put(b, sim.building_defs[b.def_id], Farming.SOWN, sim.tick)
	for moment: Array in [["spring", length * 0.45], ["ripe", length - 0.55], ["harvest", length + 0.34], ["sheaves", length + 0.5], ["sowing", length + 0.68], ["autumn", length * 2.0 + 1.5], ["winter", length * 3.0 + 2.5]]:
		while sim.tick < moment[1] * GameCalendar.MINUTES_PER_DAY:
			sim.step()
		print(moment[0], " ", ProductionSystem.progress(b, sim.building_defs[b.def_id]), " ", b.workers, " ", b.output)
		_look(game, cell, 35.0, 18.0)
		await _arrive(game)
		await _settle(game)
		_save(out, "season_%s" % moment[0])
		if moment[0] == "autumn":
			game.build_tool.selected.emit(b.id)
			await _frames(5)
			_save(out, "season_panel")
			game.build_tool.selected.emit(0)


## Idle people, two who chat, speech bubbles, a tap, the settings.
func _talk(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.stockpile.add(&"bread", 400)
	var built: Array[int] = []
	for id: StringName in [&"house_small", &"house_small", &"bakery", &"house_small"]:
		built.append(_place_apart(sim, id))
	_hour(sim, 6)
	_hour(sim, 13)
	var speech: SpeechBubbles = game.speech
	var view: CitizensView = game.citizens_view
	var pair: Array[int] = []
	for k: int in 900:
		pair.clear()
		for c: Citizen in sim.population.citizens.values():
			for o: Citizen in sim.population.citizens.values():
				if c.id < o.id and c.walk == null and o.walk == null and c.act == Citizen.Act.STROLL and o.act == Citizen.Act.STROLL and pair.is_empty():
					var d := Walk.centre(c.cell, sim.region.size).distance_to(Walk.centre(o.cell, sim.region.size))
					if d < 1.6 and mini(c.until_tick, o.until_tick) > sim.tick + 8:
						pair = [c.id, o.id]
		if not pair.is_empty():
			break
		sim.step()
	print("status pair ", pair)
	if pair.is_empty():
		return
	var a: Citizen = sim.population.citizens[pair[0]]
	var b: Citizen = sim.population.citizens[pair[1]]
	_clear_around(game, a.cell, 12.0)
	_look(game, a.cell, -25.0, 15.0)
	_arrive(game)
	await _frames(60)
	var words := speech.chatter.talk(a, b)
	speech.say(a.id, words[0])
	await _frames(25)
	_save(out, "talk_first")
	speech.say(b.id, words[1])
	await _frames(25)
	_save(out, "talk_both")
	speech.poke(a.id)
	await _frames(25)
	_save(out, "talk_tap")
	_look(game, a.cell, -25.0, 34.0)
	var n := 0
	for id: int in view.heads:
		if n < 3 and id != a.id:
			speech.say(id, speech.chatter.line(sim.population.citizens[id]))
			n += 1
	await _frames(25)
	_save(out, "talk_far")
	_hour(sim, 23)
	game.buildings_view.open(built[0])
	_look(game, sim.routine.door_cell(sim.buildings.buildings[built[0]]), -25.0, 15.0)
	_arrive(game)
	await _frames(40)
	for id: int in view.heads:
		if speech.chatter.situations(sim.population.citizens[id]).has(&"asleep"):
			game.rig.target = Vector3(view.heads[id].x, 0.0, view.heads[id].z)
			game.rig.move(0.0, 0.0)
			await _frames(30)
			speech.poke(id)
			break
	await _frames(25)
	_save(out, "talk_asleep")
	game.open_menu()
	game.open_volumes()
	await _frames(6)
	_save(out, "talk_settings")


## The bars, the chest with every group, the list of goods, placing, the panels.
func _interface(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	var centre := Vector2i(floori(game.rig.target.x), floori(game.rig.target.z))
	sim.stockpile.add(&"wood", 60)
	for id: StringName in [&"sawmill", &"house_small", &"house_medium"]:
		_place_near(sim, id, centre)
	for i: int in 500:
		sim.step()
	for good: StringName in game.get_node("/root/DefDatabase").goods:
		sim.stockpile.add(good, 7 + good.length() * 3)
	_hour(sim, 10)
	await _frames(30)
	_save(out, "ui_closed")
	for g: int in BuildBar.GROUPS.size():
		game.build_bar.open(g)
		await _frames(6)
		_save(out, "ui_chest_%d" % g)
	game.build_bar.close()
	game.stock_panel.toggle()
	await _frames(6)
	_save(out, "ui_goods")
	game.stock_panel.hide()
	game.build_tool.start(&"sawmill")
	await _frames(6)
	_save(out, "ui_placing")
	game.build_tool.cancel()
	game.road_tool.start(RoadSystem.Kind.QUAY_HIGH)
	await _frames(6)
	_save(out, "ui_quay")
	game.road_tool.cancel()
	game.build_tool.selected.emit(sim.buildings.buildings.keys()[0])
	await _frames(6)
	_save(out, "ui_building")
	game.build_tool.selected.emit(0)
	game.population_panel.toggle()
	await _frames(40)
	_save(out, "ui_people")
	game.population_panel.hide()
	game.open_menu()
	await _frames(6)
	_save(out, "ui_menu")
	game.close_menu()
	root.size = Vector2i(1600, 720)
	game.build_bar.open(2)
	await _frames(20)
	_save(out, "ui_wide")


## The main menu on other shapes of the screen and everything that opens from it.
func _menu(out: String) -> void:
	var menu: Node = current_scene
	menu._version.text = "Wersja 0.2.0 (kompilacja 70)"
	menu._continue.text = "Kontynuuj: Bursztynowo"
	menu._continue.visible = true
	menu._load.visible = true
	menu._update_note.visible = true
	menu._update_note.text = "Dostępna nowa wersja (kompilacja 71)."
	menu._update_button.visible = true
	menu._update_button.text = "Aktualizuj"
	menu._shine()
	menu._settle()
	for wide: int in [1600, 1280]:
		root.size = Vector2i(wide, 720)
		menu._gulls._time += 5.0
		await _frames(25)
		_save(out, "menu_%d" % wide)
	menu.open_sound()
	await _frames(5)
	_save(out, "menu_settings")
	menu._close_screen()
	menu.open_benchmark()
	await _frames(5)
	_save(out, "menu_test")
	menu._close_screen()
	menu.open_new_game()
	await _frames(30)
	_save(out, "menu_new")


## "Bitwa próbna": the board in the menu, every kind of ship against its raven sister, the board again, a trip without anybody.
func _trial(out: String, part: String) -> void:
	var board: Node = current_scene.open_trial()
	var plan: BattlePlan = board.plan
	plan.ours.assign([&"brig", &"schooner", &"gunboat"])
	plan.theirs.assign([&"brig", &"galleon", &"schooner"])
	board._refresh()
	for wide: int in [1600, 1280]:
		root.size = Vector2i(wide, 720)
		await _frames(6)
		_save(out, "trial_0_board_%d" % wide)
	var launch := load("res://src/game/game_launch.gd") as GDScript
	launch.set("at_once", true)
	if part.contains("_"):
		plan.ours.assign([StringName(part.get_slice("_", 1))])
	plan.theirs.assign(BattlePlan.kinds((root.get_node("DefDatabase")).ships, false))
	plan.ravens = BattlePlan.Ravens.TARGETS
	if part.ends_with("_board"):
		plan.theirs.assign([plan.ours[0]])
	if part.contains("_sky"):
		# trial_<kind>_sky<n>: the weather, with rocks
		plan.sky = int(part.get_slice("_sky", 1))
		plan.rocks = true
	launch.set("trial", plan)
	change_scene_to_file("res://scenes/game.tscn")
	await _frames(12)
	var game: Node = current_scene
	var mode: StrollMode = game.stroll
	var sea := mode.ship.sea
	mode.set_process(false)
	var run := func(seconds: float) -> void:
		for k: int in roundi(seconds / 0.05):
			mode.controls.untouched = 0.0
			mode.step(0.05)
			game._show_curtain()
			game.rig._process(0.05)
	run.call(4.0)
	if part.ends_with("_board"):
		await _battle_board(game, mode, sea, run, out)
		return
	if part.contains("_sky"):
		await _battle_sky(game, mode, sea, run, out)
		return
	if part.ends_with("_moves"):
		await _battle_moves(game, mode, sea, run, out)
		return
	if part.ends_with("_life") or part.ends_with("_keg"):
		await _battle_life(game, mode, sea, part, out)
		return
	if part.ends_with("_show"):
		await _battle_show(game, mode, sea, run, out)
		return
	await _frames(4)
	_save(out, "trial_1_sea")
	mode.controls.hide()
	for s: BattleShip in sea.battle.ships:
		if s.team == BattleShip.Team.RAVENS:
			await _around(game, s.at, s.yaw, out, "trial_2_%s" % s.boat.kind)
	for s: BattleShip in sea.battle.ships:
		if s.team == BattleShip.Team.RAVENS and s.boat.kind != &"brig":
			sea.battle._weaken(s, 9999)
			sea.view.show_at(0.0, 0.05, mode.ship.helm.at)
			mode.controls.show()
			(game.rig.camera as Camera3D).make_current()
			await _frames(1)
			run.call(4.0)
			mode.controls.hide()
			await _around(game, s.at, s.yaw, out, "trial_3_struck_%s" % s.boat.kind)
			break
	mode.controls.show()
	(game.rig.camera as Camera3D).make_current()
	run.call(1.0)
	sea.go_home()
	run.call(3.0)
	await _frames(4)
	_save(out, "trial_4_again")
	var again: Node = game.trial.panel
	(again.plan as BattlePlan).theirs.clear()
	again.start_pressed.emit(again.plan)
	mode.set_process(false)
	run.call(4.0)
	await _frames(4)
	_save(out, "trial_5_alone")
	mode.ship.fire()
	run.call(1.0)
	await _frames(3)
	_save(out, "trial_6_alone_fires")


## Boarding (trial_<kind>_board): hooks, over on the rope, strokes from three sides and parries, a bonk for everybody, the end; as
## the player sees it, and the duel from two other sides.
func _battle_board(game: Node, mode: StrollMode, sea: BattleMode, run: Callable, out: String) -> void:
	var b := sea.battle
	var them := b.ships[1]
	var helm := mode.ship.helm
	helm.speed = 2.0
	helm.sail = 0.3
	mode.controls.sails = 0.3
	var place := WarHull.out_of(Vector3(b.flagship().hull.half_width + them.hull.half_width + 7.0, 0, 3.0), helm.at, helm.yaw)
	them.at = Vector2(place.x, place.z)
	them.yaw = helm.yaw + 0.25
	them.speed = 2.0
	game.fleet_view._process(0.05)
	run.call(0.1)
	game.fleet_view._process(0.05)
	await _frames(2)
	_save(out, "board_00_offer")
	var cam := Camera3D.new()
	game.add_child(cam)
	cam.fov = 50.0
	var go := func(seconds: float) -> void:
		for k: int in roundi(seconds / 0.05):
			run.call(0.05)
			game.fleet_view._process(0.05)
	var shot := func(name: String) -> void:
		game.rig.camera.make_current()
		await _frames(2)
		_save(out, "board_" + name)
	sea.board()
	go.call(0.8)
	await shot.call("01_hooks_a")
	go.call(0.6)
	await shot.call("01_hooks_b")
	while b.boarding.phase == Boarding.Phase.HOOKS:
		go.call(0.05)
	go.call(0.6)
	await shot.call("02_rope")
	go.call(0.4)
	await shot.call("02_rope_b")
	while b.boarding.phase == Boarding.Phase.PULL:
		go.call(0.05)
	go.call(0.5)
	await shot.call("03_duel")
	var duel := sea.view.boarding
	for i: int in 3:
		var eye: Vector3 = [duel.facing.cross(Vector3.UP) * 4.0, duel.facing * 4.6 + duel.facing.cross(Vector3.UP), Vector3(0.1, 7.0, 0.1)][i]
		var hull: Transform3D = game.fleet_view.ship_node(them.id).hull.transform
		cam.look_at_from_position(hull * (duel.middle + eye + Vector3(0, 1.9, 0)), hull * (duel.middle + Vector3(0, 1.0, 0)))
		cam.make_current()
		await _frames(2)
		_save(out, "board_04_from_%d" % i)
	var seen: Dictionary[int, bool] = {}
	var side := 0
	for k: int in 1500:
		go.call(0.05)
		var d := b.boarding
		if d == null or d.phase != Boarding.Phase.DUEL:
			break
		if seen.size() < 3:
			d.hats = 3
			d.bonks = 0
		if d.move == Boarding.Move.SWING and d.age == int(d.length() * 0.66) and not seen.has(d.from):
			seen[d.from] = true
			await shot.call("05_swing_%d" % d.from)
			sea.parry(d.from)
			go.call(0.2)
			await shot.call("06_parry_%d" % d.from)
			var hull: Transform3D = game.fleet_view.ship_node(them.id).hull.transform
			cam.look_at_from_position(hull * (duel.middle + duel.facing.cross(Vector3.UP) * 2.3 + Vector3(0, 3.4, 0)), hull * (duel.middle + Vector3(0, 1.0, 0)))
			cam.make_current()
			mode.controls.hide()
			await _frames(2)
			mode.controls.show()
			_save(out, "board_07_side_%d" % d.from)
		elif d.move == Boarding.Move.SWING and d.age == d.length() - 4 and seen.size() >= 3 and side > 0:
			sea.parry(d.from)
		elif d.move == Boarding.Move.OUCH and d.age == 5:
			side = 1
			await shot.call("08_ouch")
		elif d.move == Boarding.Move.OPEN and d.age == 6:
			sea.strike()
			go.call(0.2)
			if d.bonks == 1:
				await shot.call("09_bonk")
	go.call(0.5)
	await shot.call("10_won")
	go.call(0.8)
	await shot.call("11_back")
	go.call(1.6)
	await shot.call("12_after")


## What the sea is like: from the helm, a look at the rocks from near, lightning, the captains' ships from the side.
func _battle_sky(game: Node, mode: StrollMode, sea: BattleMode, run: Callable, out: String) -> void:
	var b := sea.battle
	mode.controls.sails = 0.6
	run.call(5.0)
	await _frames(3)
	_save(out, "sky_0_helm")
	mode.controls.hide()
	mode.controls.untouched = 0.0
	for i: int in 3:
		game.rig.yaw += TAU / 4.0
		game.rig.walk_pitch = 0.1
		game.rig.snap()
		await _frames(2)
		_save(out, "sky_1_round_%d" % i)
	var cam := Camera3D.new()
	game.add_child(cam)
	cam.fov = 50.0
	var level: float = game.fleet_view.water()
	for i: int in mini(3, b.rocks.size()):
		var r := b.rocks[i]
		cam.look_at_from_position(Vector3(r.x + r.z * 2.2 + 5.0, level + 6.0 + i * 3.0, r.y + r.z * 1.4 + 4.0), Vector3(r.x, level + r.z * 0.4, r.y))
		cam.make_current()
		sea.view.show_at(0.0, 0.05, Vector2(r.x, r.y))
		await _frames(3)
		_save(out, "sky_2_rock_%d" % i)
	var me := b.flagship()
	cam.look_at_from_position(Vector3(me.at.x + 20.0, level + 8.0, me.at.y + 22.0), Vector3(me.at.x, level + 6.0, me.at.y))
	sea.view.show_at(0.0, 0.05, me.at)
	await _frames(3)
	_save(out, "sky_3_ship")
	if sea.view.storm.on:
		for i: int in 2:
			sea.view.storm.strike(cam)
			sea.view.show_at(0.0, 0.03, me.at)
			await _frames(1)
			_save(out, "sky_4_bolt_%d" % i)


## The manoeuvres (trial_<kind>_moves): a dash, a turn on the anchor, into a raven bow first, a broadside over its stern.
func _battle_moves(game: Node, mode: StrollMode, sea: BattleMode, run: Callable, out: String) -> void:
	var b := sea.battle
	var me := b.flagship()
	var them: BattleShip = b.ships[1]
	var helm := mode.ship.helm
	var cam := Camera3D.new()
	game.add_child(cam)
	cam.fov = 55.0
	var outside := func(name_: String, at: Vector2, off: Vector3) -> void:
		cam.look_at_from_position(Vector3(at.x, game.fleet_view.water(), at.y) + off, Vector3(at.x, game.fleet_view.water() + 4.0, at.y))
		cam.make_current()
		mode.controls.hide()
		await _frames(2)
		_save(out, name_)
		mode.controls.show()
		(game.rig.camera as Camera3D).make_current()
	mode.controls.sails = 1.0
	run.call(5.0)
	mode.controls.dashed.emit()
	run.call(2.5)
	await _frames(2)
	_save(out, "moves_0_dash")
	run.call(3.0)
	them.at = me.at + Vector2(me.ahead().y, -me.ahead().x) * 90.0
	var beside := me.at + me.ahead().rotated(-0.7) * 45.0
	mode.controls.anchored.emit()
	for i: int in 6:
		run.call(0.5)
		if i % 2:
			await _frames(2)
			_save(out, "moves_1_anchor_%d" % i)
		await outside.call("moves_1_anchor_%d_out" % i, me.at, Vector3(beside.x - me.at.x, 17.0, beside.y - me.at.y))
	run.call(3.0)
	them = b.ships[5]
	mode.ship.side = 0
	game.rig.yaw = helm.yaw + PI + 0.3
	game.rig.walk_pitch = 0.3
	helm.speed = 6.0
	them.at = helm.at + me.ahead() * 48.0
	them.yaw = helm.yaw + PI * 0.5
	them.speed = 0.0
	mode.controls.sails = 1.0
	mode.ship.sea.moves.begin()
	mode.controls.dashed.emit()
	while b.rammed == 0 and them.at.distance_to(helm.at) < 60.0 and b.steps < 2000:
		game.fleet_view._process(0.05)
		run.call(0.05)
	for i: int in 5:
		await outside.call("moves_2_ram_%d_out" % i, them.at, Vector3(24, 9, -12).rotated(Vector3.UP, helm.yaw))
		if i < 2:
			await _frames(2)
			_save(out, "moves_2_ram_%d" % i)
		run.call(0.3 + 0.4 * i)
	them = b.ships[2]
	b.ships[5].at = me.at + me.ahead() * 300.0
	helm.speed = 2.0
	mode.controls.sails = 0.0
	them.at = helm.at + Vector2(me.ahead().y, -me.ahead().x) * 38.0
	them.yaw = helm.yaw + PI * 0.5
	them.speed = 0.0
	game.rig.yaw = helm.yaw + PI * 0.5 + PI
	game.rig.walk_pitch = 0.09
	run.call(1.2)
	await _frames(2)
	game.rig.walk_pitch = atan(ShipLook.of(me.boat.kind).gun_eye.y / 38.0)
	run.call(0.3)
	await _frames(2)
	_save(out, "moves_3_stern")
	mode.controls.fired.emit()
	for i: int in 6:
		for k: int in 4:
			game.fleet_view._process(0.05)
			run.call(0.2)
		await outside.call("moves_3_stern_%d_out" % i, them.at, Vector3(-sin(them.yaw + 0.5), 0.5, -cos(them.yaw + 0.5)) * 21.0)


## The people in a fight (trial_<kind>_life): loading, the bang, a fire, the powder of the ravens, those in the water, the captains.
func _battle_life(game: Node, mode: StrollMode, sea: BattleMode, part: String, out: String) -> void:
	var b := sea.battle
	var me := b.flagship()
	var cam := Camera3D.new()
	game.add_child(cam)
	cam.fov = 42.0
	var go := func(seconds: float) -> void:
		for k: int in roundi(seconds / 0.05):
			mode.controls.untouched = 0.0
			mode.step(0.05)
			game.fleet_view._process(0.05)
			game._show_curtain()
			game.rig._process(0.05)
	var outside := func(name_: String, s: BattleShip, off: Vector3, look: Vector3) -> void:
		var hull: Transform3D = game.fleet_view.ship_node(s.id).hull.global_transform
		cam.look_at_from_position(hull * off, hull * look)
		cam.make_current()
		mode.controls.hide()
		await _frames(1)
		_save(out, name_)
		mode.controls.show()
		(game.rig.camera as Camera3D).make_current()
	var deck: float = sea.view.crews[me.id].plan.deck
	var them: BattleShip = b.ships[1]
	if part.ends_with("_keg"):
		for s: BattleShip in b.ships:
			if s != me and s.boat.kind == &"brig":
				them = s
	var beside := func() -> void:
		them.at = me.at + me.ahead() * 2.0 + Vector2(me.ahead().y, -me.ahead().x) * 27.0
		them.yaw = me.yaw
	if part.ends_with("_keg"):
		mode.controls.sails = 0.3
		beside.call()
		go.call(4.0)
		them.strength = roundi(them.hull.strength * 0.5)
		them.fuse = b.steps + SeaBattle.HISSES
		them.keg_gone = true
		b.events.append([&"fuse", them.id])
		deck = sea.view.crews[them.id].plan.deck
		for i: int in 3:
			go.call(0.8)
			beside.call()
			await outside.call("life_4_fuse_%d" % i, them, Vector3(-9.0, deck + 5.0, -4.0), Vector3(0, deck + 0.5, 0.5))
		for i: int in 9:
			go.call(0.25 if i < 6 else 1.5)
			beside.call()
			await outside.call("life_5_keg_%d" % i, them, Vector3(-19.0, deck + 7.0, 11.0), Vector3(0, deck + 1.0, 0.0))
			if i in [2, 5]:
				await _frames(2)
				_save(out, "life_5_keg_%d_helm" % i)
		go.call(3.0)
		if not sea.view.swimmers.all.is_empty():
			for i: int in 3:
				var s := sea.view.swimmers.all[i]
				var at := Vector3(s.to.x, game.fleet_view.water() + 0.6, s.to.y)
				cam.look_at_from_position(at + Vector3(sin(s.yaw + 0.5), 0.4, cos(s.yaw + 0.5)) * 4.5, at)
				cam.make_current()
				await _frames(1)
				_save(out, "life_6_swim_%d" % i)
				go.call(1.5)
		return
	mode.controls.sails = 0.3
	them.captain = Captain.new()
	them.captain.errs = 30.0
	beside.call()
	go.call(2.0)
	b.fire(me, 1, Cannonade.aim(me.at, me.yaw, 1, Cannonade.beam(me.yaw, 1), 45.0))
	for i: int in 7:
		go.call(0.7 if i < 2 else 1.3)
		beside.call()
		await outside.call("life_0_load_%d_a" % i, me, Vector3(-9.5, deck + 6.5, -3.0), Vector3(0.5, deck + 0.3, 0.6))
		await outside.call("life_0_load_%d_b" % i, me, Vector3(8.5, deck + 3.4, 5.0), Vector3(0.0, deck + 0.6, 0.0))
	await _frames(2)
	_save(out, "life_1_helm")
	me.fires.append(ShipFire.new(Vector2(1.0, 1.5), b.steps, 5))
	for i: int in 8:
		go.call(1.25)
		beside.call()
		await outside.call("life_2_fire_%d" % i, me, Vector3(-7.5, deck + 5.0, 6.0) if i % 2 else Vector3(7.5, deck + 4.0, -4.0), Vector3(0.3, deck + 0.5, 1.2))
		if i == 2:
			await _frames(2)
			_save(out, "life_2_fire_helm")
	game.rig.yaw = atan2(them.at.x - me.at.x, them.at.y - me.at.y) + PI
	game.rig.walk_pitch = 0.12
	mode.ship.side = 0
	mode.shouts.about(&"near", me.id, them.id, BattleMode._names(me, them))
	go.call(0.6)
	beside.call()
	await _frames(2)
	_save(out, "life_3_shout")
	go.call(3.6)
	await _frames(2)
	_save(out, "life_3_answer")



## What a fight looks like in motion (trial_<kind>_show): at full speed, in a turn, a broadside seen from the helm and from the water, a hit, the end.
func _battle_show(game: Node, mode: StrollMode, sea: BattleMode, run: Callable, out: String) -> void:
	var b := sea.battle
	var me := b.flagship()
	var cam := Camera3D.new()
	game.add_child(cam)
	cam.fov = 50.0
	var outside := func(name_: String, ahead: float, aside: float, high: float) -> void:
		var along := me.ahead()
		var eye := me.at + along * ahead + Vector2(along.y, -along.x) * aside
		cam.look_at_from_position(Vector3(eye.x, game.fleet_view.water() + high, eye.y), Vector3(me.at.x, 5.0, me.at.y))
		cam.make_current()
		mode.controls.hide()
		await _frames(2)
		_save(out, name_)
		mode.controls.show()
		(game.rig.camera as Camera3D).make_current()
	mode.controls.sails = 1.0
	run.call(6.0)
	await _frames(2)
	_save(out, "show_0_speed")
	for i: int in 9:
		run.call(0.4)
		await outside.call("show_1_bow_%d" % i, 24.0, 12.0, 4.0)
	mode.controls.stick = Vector2(1, 0)
	for k: int in 50:
		mode.ship.step(1.0, 0.05)
		mode.ship.place(0.05)
		game.rig._process(0.05)
	await _frames(2)
	_save(out, "show_2_turn")
	await outside.call("show_2_turn_out", -28.0, 4.0, 5.0)
	mode.controls.stick = Vector2.ZERO
	run.call(1.5)
	b.fire(me, 1, Cannonade.aim(me.at, me.yaw, 1, Cannonade.beam(me.yaw, 1), 45.0))
	for i: int in 5:
		run.call(0.8)
		await _frames(2)
		_save(out, "show_3_fire_%d" % i)
		await outside.call("show_3_fire_%d_out" % i, 34.0, -4.0, 6.0)
	var them: BattleShip = b.ships[1]
	sea.view._happened([&"hit", me.id, 1, Vector3(2.0, 2.0, 0.6), true, 1], me.at)
	run.call(0.15)
	await _frames(2)
	_save(out, "show_4_ouch")
	them.at = me.at + me.ahead() * 30.0 + Vector2(me.ahead().y, -me.ahead().x) * 16.0
	game.rig.yaw = atan2(them.at.x - me.at.x, them.at.y - me.at.y) + PI
	mode.ship.side = 0
	b._weaken(them, roundi(them.strength * 0.7))
	for i: int in 4:
		run.call(0.6)
		await _frames(2)
		_save(out, "show_5_mast_%d" % i)
	for s: BattleShip in b.ships:
		if s.team == BattleShip.Team.RAVENS:
			b._weaken(s, 9999)
	run.call(1.0)
	await _frames(2)
	_save(out, "show_6_won")


## The panels in the game: a workshop, a house, the harbour with a ship, people, the chronicle, saves.
func _panels(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	var centre := Vector2i(floori(game.rig.target.x), floori(game.rig.target.z))
	sim.stockpile.add(&"wood", 160)
	sim.stockpile.add(&"planks", 90)
	for id: StringName in [&"sawmill", &"house_small", &"house_medium", &"hunter_lodge"]:
		_place_near(sim, id, centre)
	for i: int in 600:
		sim.step()
	_hour(sim, 10)
	for id: int in sim.buildings.buildings:
		game.build_tool.selected.emit(id)
		await _frames(6)
		_save(out, "panel_%s" % sim.buildings.buildings[id].def_id)
	game.build_tool.selected.emit(0)
	for i: int in 2:
		game.population_panel.visible = true
		game.population_panel.show_tab(i)
		await _frames(6)
		_save(out, "panel_people_%d" % i)
	game.population_panel.hide()
	game.open_menu()
	await _frames(4)
	_save(out, "panel_break")
	game.open_volumes()
	await _frames(4)
	_save(out, "panel_settings")
	game._close_volumes()
	game.saver.save("Bursztynowo", "")
	game.open_saves(true)
	await _frames(4)
	_save(out, "panel_saves")
	game._close_saves()
	game.close_menu()
	var shape := RegionShape.of(sim.region)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	sim.setup.free_building = true
	sim.roads.build(at + Vector2i(-10, -1), at + Vector2i(9, 13), RoadSystem.Kind.QUAY_HIGH)
	for i: int in 20000:
		if sim.harbour.moored():
			break
		sim.step()
	game.port_panel.show()
	game.show_ship()
	await _frames(10)
	_save(out, "panel_port")


## The inn: an afternoon with draughts (inn_day), a dance (inn_evening), skittles (inn_play), a winter evening inside
## (inn_inside), everybody from close by (inn_close).
func _inn_people(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var size := sim.region.size
	sim.setup.free_building = true
	sim.population.add_settlers(9, 0)
	sim.stockpile.add_all({&"bread": 600, &"beer": 60, &"cider": 40, &"apples": 90, &"cheese": 60} as Dictionary[StringName, int])
	var o := Vector2i.ZERO
	for x: int in range(20, size - 40, 3):
		for z: int in range(20, size - 40, 3):
			if o == Vector2i.ZERO and _free(sim, Rect2i(x - 3, z - 3, 21, 19)) and sim.buildings.check(&"inn", Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				o = Vector2i(x, z)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"inn", o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * (o.y + 7) + o.x + 7
	_clear_around(game, middle, 26.0)
	sim.buildings._on_finished({"data": {"id": b.id}})
	b.input.assign({&"beer": 9, &"cider": 9, &"apples": 7, &"cheese": 5})
	if part == "inn_mulled":
		sim.tick += 13 * GameCalendar.MINUTES_PER_DAY
	if part == "inn_inside":
		sim.tick += 18 * GameCalendar.MINUTES_PER_DAY
	_hour(sim, 15 if part == "inn_day" else 20)
	var old: Array[int] = [4, 5, 13, 6]
	var young: Array[int] = [14, 15]
	var others: Array[int] = [9, 10, 8, 0, 1, 7]
	if part == "inn_play":
		others = [11, 12, 0, 1, 7]
	if part == "inn_day":
		others = []
		young = []
		old = [4, 5]
	var goods: Dictionary[int, StringName] = {0: &"beer", 1: &"apples", 4: &"cider", 5: &"beer", 6: &"cider", 7: &"beer", 14: &"apples", 15: &"apples"}
	sim.tavern.evening.clear()
	var n := 0
	for c: Citizen in sim.population.citizens.values():
		if c.workplace_id == b.id or c.stage == Citizen.Stage.CHILD:
			continue
		var place := -1
		if not old.is_empty():
			place = old.pop_front()
			c.stage = Citizen.Stage.ELDER
		elif not young.is_empty():
			place = young.pop_front()
			c.stage = Citizen.Stage.CHILD
			c.birth_tick = sim.tick - 1440 * 3
		elif not others.is_empty():
			place = others.pop_front()
		if place < 0:
			break
		n += 1
		sim.tavern.evening[c.id] = [b.id, place, 0, 1440]
		sim.tavern.treated[c.id] = goods.get(place, &"cider")
		c.walk = null
		c.act = Citizen.Act.TAVERN
		c.until_tick = sim.tick + 9999
		c.building_id = b.id
		c.cell = sim.routine.door_cell(b)
		game.tavern._since[c.id] = sim.tick - 50.0
	if part == "inn_mulled":
		for id: int in sim.tavern.treated:
			sim.tavern.treated[id] = TavernLife.MULLED
	print("guests ", n, " indoors ", sim.tavern.indoors())
	_arrive(game)
	game._ui.visible = false
	game.citizens_view._stations_old = true
	var views: Array = [[Vector3(0, 1.4, 3.0), 20.0, 22.0, 1.0], [Vector3(-1.0, 1.0, 4.5), 15.0, 10.0, 10.0], [Vector3(1.5, 1.0, 3.5), 330.0, 10.0, 3.0]]
	if part == "inn_play":
		views = []
		for t: float in [2.2, 2.9, 4.0, 4.9, 6.5, 9.0]:
			views.append([Vector3(1.6, 0.8, -5.6), 160.0, 10.0, t])
	elif part in ["inn_close", "inn_mulled"]:
		views = [[Vector3(-2.1, 0.9, 5.7), 20.0, 5.0, 2.0], [Vector3(2.75, 0.8, 2.9), 10.0, 5.0, 2.0], [Vector3(2.2, 0.8, 4.4), -60.0, 5.5, 14.0], [Vector3(-4.4, 0.9, 5.3), 25.0, 5.5, 3.0], [Vector3(-1.5, 1.2, 3.0), 15.0, 7.0, 3.0]]
	elif part == "inn_inside":
		game.build_tool.selected.emit(b.id)
		views = [[Vector3(-0.5, 1.0, -1.5), 20.0, 13.0, 1.0], [Vector3(-0.5, 1.0, -2.0), 330.0, 9.0, 12.0], [Vector3(0.5, 1.0, -2.0), 25.0, 7.0, 6.0]]
	var i := 0
	var was := 0.0
	game.tavern._seconds = 0.0
	for v: Array in views:
		_look_at(game, b, v[0], v[1], v[2])
		var more: float = v[3] - was if part == "inn_play" else v[3]
		was = v[3]
		game.citizens_view._seconds += more
		game.tavern._seconds += more
		await _frames(30 if part == "inn_inside" and i == 0 else 8)
		_save(out, "%s_%d" % [part.trim_prefix("inn_"), i])
		i += 1


## Small jobs of the harbour: a sail and nets being mended (chores_mend), decks scrubbed (chores_deck), the lamplighter (chores_lamps).
func _chores(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var map := sim.region
	sim.setup.free_building = true
	sim.population.add_settlers(8, 8)
	sim.stockpile.add_all({&"bread": 900, &"fish": 160, &"cheese": 80, &"meat": 90, &"wool": 60, &"carrots": 90, &"shoes": 12} as Dictionary[StringName, int])
	var shape := RegionShape.of(sim.region)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not map.is_water(at.x, at.y + 1):
		at.y += 1
	sim.roads.build(at + Vector2i(-26, -1), at + Vector2i(-5, 12), RoadSystem.Kind.QUAY_HIGH)
	if part == "chores_lamps":
		sim.roads.build(at + Vector2i(-4, -1), at + Vector2i(18, 12), RoadSystem.Kind.QUAY_HIGH)
	map.remove_trees_in(Rect2i(at - Vector2i(30, 16), Vector2i(56, 24)))
	game.region_view.rebuild_trees(PackedInt32Array(range(map.size * map.size)))
	for other: StringName in sim.merchant_defs:
		if other != &"spice":
			sim.fleet.guests._past.append(other)
	if part != "chores_lamps":
		sim.fleet.guests.next_tick = 1
		while not sim.fleet.guests.moored():
			sim.step()
	var boat := sim.fleet.guests.boat()
	game._ui.visible = false
	var chores := sim.chores
	print("props ", sim.harbour.layout.props, " lamps ", sim.harbour.layout.lanterns.size())
	if part == "chores_deck":
		_hour(sim, 8)
		_arrive(game)
		for v: Array in [["deck", 250.0, 11.0], ["deck2", 290.0, 8.0], ["side", 210.0, 15.0]]:
			_sail_look(game, boat, v[1], v[2])
			await _frames(12)
			_save(out, v[0])
		return
	if part == "chores_mend":
		while not chores.hands.any(func(h: HarbourChores.Hand) -> bool: return h.phase == HarbourChores.Phase.SITTING and sim.tick > h.since + 5):
			sim.step()
		var work := Building.new()
		var nets := chores.spots(PortLayout.Prop.NETS)[0]
		work.origin = Vector2i(nets.x, nets.y)
		work.size = Vector2i(2, 2)
		var sent := 0
		for c: Citizen in sim.population.citizens.values():
			if sent < 2 and c.stage == Citizen.Stage.ADULT and c.walk == null and chores.mends(c, work, 300):
				sent += 1
		while sent and sim.population.citizens.values().filter(func(c: Citizen) -> bool: return not chores.seat_of(c).is_empty()).size() < sent:
			sim.step()
		_arrive(game)
		for v: Array in [["sail", chores.spots(PortLayout.Prop.SAIL)[0], 30.0, 7.0], ["sail_far", chores.spots(PortLayout.Prop.SAIL)[0], -40.0, 16.0], ["nets", nets, 30.0, 7.0], ["nets_far", nets, 300.0, 16.0]]:
			var spot: Vector4i = v[1]
			_look(game, map.index(spot.x + 1, spot.y + 1), v[2] + spot.w * 90.0, v[3])
			_raise(game, spot.x, spot.y, 0.8)
			await _frames(12)
			_save(out, v[0])
		return
	while chores.lit < 2:
		sim.step()
	for i: int in 5:
		if chores.lit < chores.tour.size():
			while sim.population.citizens[chores.keeper].walk != null:
				sim.step()
			sim.step()
			sim.step()
		_arrive(game)
		var lamp := chores.tour[mini(chores.lit, chores.tour.size() - 1)]
		_look(game, map.index(lamp.x, lamp.y), 20.0 + 25.0 * i, 6.0 if i < 2 else 13.0 if i < 4 else 34.0)
		_raise(game, lamp.x, lamp.y, 1.4)
		await _frames(14)
		_save(out, "lamps_%d" % i)
		if i < 4:
			for k: int in 4:
				sim.step()


## Looks at something on a quay and not at the water below it.
func _raise(game: Node, x: int, z: int, up: float) -> void:
	game.rig.target.y = game.runner.simulation.roads.height_m(x, z) + up
	game.rig._shown_target = game.rig.target
	game.rig._place()


## A broad quay with enough of everything, and a place on it for this building.
func _on_quay(game: Node, id: StringName) -> Building:
	var sim: Simulation = game.runner.simulation
	var map := sim.region
	sim.setup.free_building = true
	sim.population.add_settlers(8, 8)
	sim.stockpile.add_all({&"bread": 900, &"fish": 260, &"cheese": 80, &"meat": 90, &"wool": 60} as Dictionary[StringName, int])
	var shape := RegionShape.of(sim.region)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not map.is_water(at.x, at.y + 1):
		at.y += 1
	sim.roads.build(at + Vector2i(-26, -1), at + Vector2i(-5, 20), RoadSystem.Kind.QUAY_HIGH)
	map.remove_trees_in(Rect2i(at - Vector2i(34, 20), Vector2i(60, 28)))
	game.region_view.rebuild_trees(PackedInt32Array(range(map.size * map.size)))
	var where := at + Vector2i(-21, -1)
	for dz: int in range(8, -1, -1):
		for dx: int in range(-5, 3):
			var p := at + Vector2i(-21 + dx, -2 + dz)
			var problem := sim.buildings.check(id, p, 0)
			if problem == BuildingSystem.Problem.NONE:
				where = p
			elif dx == 0:
				print("at ", p - at, " problem ", problem)
	return sim.buildings.buildings[sim.buildings.place(id, where, 0)]


## The fish market on the quay: before it opens, with people at the stalls, a gull at work, and the parts of its looks.
func _market(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var map := sim.region
	var b := _on_quay(game, &"fish_market")
	if part == "market_site":
		_look_at(game, b, Vector3(0, 1.5, 0), 25.0, 20.0)
		for share: float in [0.3, 0.75]:
			b.started_tick = sim.tick - roundi(share * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			await _frames(12)
			_save(out, "site_%d" % roundi(share * 100))
		return
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	b.input[&"fish"] = 24
	game._ui.visible = false
	var minute := func() -> int: return sim.calendar.minute_of_day(sim.tick)
	if part == "market_open":
		while minute.call() != 6 * 60 + 40 or not sim.tavern.attended(b):
			sim.step()
		_arrive(game)
		for v: Array in [["laying", Vector3(-1, 1.2, 1.5), 20.0, 13.0], ["front", Vector3(-0.5, 2.2, 0), 15.0, 21.0], ["behind", Vector3(0, 2.0, 0), 200.0, 20.0]]:
			_look_at(game, b, v[1], v[2], v[3])
			await _frames(12)
			_save(out, v[0])
		return
	if part == "market_panel":
		while sim.market.today < 2:
			sim.step()
		game._ui.visible = true
		_look_at(game, b, Vector3(0, 1.5, 0), 20.0, 24.0)
		game.find_children("*", "BuildingPanel", true, false)[0].show_building(b.id)
		await _frames(14)
		_save(out, "panel")
		game.build_bar.open(8)
		await _frames(30)
		_save(out, "group")
		return
	if part == "market_cook":
		sim.fleet.guests.next_tick = 1
		while sim.market.cooks.is_empty() or sim.market.cooks[0].phase != FishMarket.Phase.CHOOSING or sim.tick < sim.market.cooks[0].since + 8:
			sim.step()
			b.input[&"fish"] = maxi(b.input.get(&"fish", 0), 18)
		_arrive(game)
		_look_at(game, b, Vector3(2.5, 1.0, 1.0), 10.0, 8.0)
		await _frames(12)
		_save(out, "cook")
		while sim.market.cooks[0].phase != FishMarket.Phase.GOING or sim.tick < sim.market.cooks[0].walk.depart_tick + 5:
			sim.step()
		_arrive(game)
		_look_at(game, b, Vector3(0.0, 1.0, 6.0), 200.0, 12.0)
		await _frames(12)
		_save(out, "cook_goes")
		return
	if part == "market_shoo":
		while sim.population.citizens.values().filter(func(c: Citizen) -> bool: return c.errand == &"fish" and c.errand_n > 0 and c.walk != null and sim.tick > c.walk.depart_tick + 3).is_empty():
			sim.step()
		_arrive(game)
		for c: Citizen in sim.population.citizens.values():
			if c.errand == &"fish" and c.errand_n > 0 and c.walk:
				var p := c.walk.point(c.walk.progress(sim.tick), map.size)
				_look(game, map.index(floori(p.x), floori(p.y)), 200.0, 6.0)
				_raise(game, floori(p.x), floori(p.y), 0.8)
		await _frames(12)
		_save(out, "home")
		_look_at(game, b, Vector3(-2.6, 1.3, 2.8), 10.0, 6.0)
		var bird: MarketGull = game.market.gulls_of(b.id)[1]
		for i: int in 6000:
			game.market.update(0.05)
			if bird.does == MarketGull.Does.GRAB and FishMarketModels.counter_of(bird.slot) == 0:
				break
		await _frames(4)
		_save(out, "shoo")
		return
	if part == "market_gull":
		while minute.call() < 9 * 60 or not sim.tavern.attended(b):
			sim.step()
		_arrive(game)
		_look_at(game, b, Vector3(0.5, 1.4, 1.5), 20.0, 11.0)
		await _frames(8)
		var gull: MarketGull = game.market.gulls_of(b.id)[0]
		for i: int in 6000:
			game.market.update(0.05)
			if gull.does == MarketGull.Does.GRAB and gull.since > 0.2:
				break
		await _frames(3)
		_save(out, "grab")
		for i: int in 14:
			game.market.update(0.05)
		await _frames(3)
		_save(out, "off")
		for i: int in 60:
			game.market.update(0.05)
			if gull.does == MarketGull.Does.EAT and gull.since > 0.3:
				break
		await _frames(3)
		_save(out, "eats")
		return
	while sim.market.shoppers.values().filter(func(s: FishMarket.Shopper) -> bool: return s.place >= 0 and sim.tick > s.since + 4).size() < (2 if part == "market_people" else 1):
		sim.step()
		if minute.call() > 17 * 60:
			b.input[&"fish"] = 24
	_arrive(game)
	for v: Array in [["people", Vector3(-1, 1.2, 2.5), 25.0, 10.0], ["wide", Vector3(0, 2.0, 0), -28.0, 23.0]]:
		_look_at(game, b, v[1], v[2], v[3])
		await _frames(12)
		_save(out, v[0])


## The watch house: its looks (watch_look), being built (watch_site), one kind of work each (watch_<does>), the changing of
## the guard (watch_relief), a patrol at night (watch_night), looking inside (watch_inside), the interface (watch_ui).
func _watch(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(6, 8)
	sim.stockpile.add(&"bread", 900)
	var size := sim.region.size
	@warning_ignore("integer_division")
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var made: Array[Building] = []
	for id: StringName in [&"watch_house", &"house_medium", &"house_medium", &"house_small"]:
		var o := Vector2i.ZERO
		for r: int in range(0, 60, 3):
			for x: int in range(-r, r + 1, 3):
				for z: int in range(-r, r + 1, 3 if absi(x) == r else maxi(r * 2, 1)):
					if o == Vector2i.ZERO and _free(sim, Rect2i(camp.x + x - 1, camp.y + z - 1, 16, 14)) and sim.buildings.check(id, camp + Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
						o = camp + Vector2i(x, z)
			if o != Vector2i.ZERO:
				break
		var one: Building = sim.buildings.buildings[sim.buildings.place(id, o, 0)]
		made.append(one)
		_clear_around(game, size * int(one.middle().y) + int(one.middle().x), 13.0)
		if part == "watch_site":
			break
		sim.scheduler.cancel(one.finish_event)
		sim.buildings._on_finished({"data": {"id": one.id}})
	var b := made[0]
	if part == "watch_site":
		_look_at(game, b, Vector3(0, 2.5, 0), 25.0, 24.0)
		for share: float in [0.2, 0.5, 0.75, 0.9]:
			b.started_tick = sim.tick - roundi(share * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			await _frames(12)
			_save(out, "site_%d" % roundi(share * 100))
		return
	game._ui.visible = part == "watch_ui"
	var view: WatchView = game.guards
	_hour(sim, 6)
	if part.ends_with("_snow"):
		sim.tick += 19 * GameCalendar.MINUTES_PER_DAY
	if part.begins_with("watch_night"):
		_hour(sim, 21)
		while sim.population.citizens.values().all(func(c: Citizen) -> bool: return c.act != Citizen.Act.PATROL or c.walk != null):
			sim.step()
		_arrive(game)
		for c: Citizen in sim.population.citizens.values():
			if c.act == Citizen.Act.PATROL:
				_look(game, c.cell, 20.0, 9.0)
				await _frames(16)
				_save(out, "stop")
				_look(game, c.cell, -35.0, 4.0)
				await _frames(6)
				_save(out, "stop_close")
				while c.walk == null:
					sim.step()
				for i: int in 4:
					sim.step()
				_look(game, c.walk.cells[mini(5, c.walk.cells.size() - 1)], 20.0, 9.0)
				await _frames(12)
				_save(out, "walk")
		_look_at(game, b, Vector3(0, 2.5, 0), 25.0, 24.0)
		await _frames(20)
		_save(out, "house")
		return
	_hour(sim, 11 if part != "watch_doze" else 13)
	while sim.watch.present(b).size() < (3 if part.ends_with("_snow") or part == "watch_ui" else 2) or not sim.watch.posts.has(b.id) or part == "watch_orders" and not sim.watch.present(b).any(func(c: Citizen) -> bool: return sim.watch.is_sergeant(c) and c.id != sim.watch.posts[b.id]):
		sim.step()
	_arrive(game)
	sim.weather.forced = 0.0
	if part == "watch_ui":
		_look_at(game, b, Vector3(0, 3.0, 0), 25.0, 26.0)
		var panel: BuildingPanel = game.find_children("*", "BuildingPanel", true, false)[0]
		panel.show_building(b.id)
		await _frames(14)
		_save(out, "panel")
		panel.show_building(0)
		game.build_bar.open(game.build_bar.GROUPS.size() - 1)
		await _frames(14)
		_save(out, "bar")
		return
	view.update(1.0)
	await _frames(4)
	view.set_process(false)
	if part == "watch_inside":
		game.buildings_view.open(b.id)
		_look_at(game, b, Vector3(1.0, 1.0, -1.5), 20.0, 17.0)
		await _frames(14)
		_save(out, "inside")
		return
	if part.begins_with("watch_look"):
		for v: Array in [["front", 25.0, 26.0], ["left", -50.0, 26.0], ["behind", 205.0, 27.0], ["high", 0.0, 45.0]]:
			_look_at(game, b, Vector3(0, 3.0, 0), v[1], v[2])
			await _frames(16)
			_save(out, v[0])
		return
	var h: WatchView.House = view._houses[b.id]
	var put := func(id: int, does: WatchView.Does, since: float) -> void:
		if not h.guards.has(id):
			h.guards[id] = WatchView.Guard.new()
		var g := h.guards[id]
		g.does = does
		g.way.clear()
		g.at = WatchView.PLACES[does][0]
		g.yaw = WatchView.PLACES[does][1]
		g.since = since
		g.long = 9999.0
	var post: int = sim.watch.posts[b.id]
	var other := sim.watch.present(b).filter(func(c: Citizen) -> bool: return c.id != post)[0] as Citizen
	for c: Citizen in sim.watch.present(b):
		if part == "watch_orders" and sim.watch.is_sergeant(c):
			other = c
	var shots := {"watch_sentry": [WatchView.Does.SENTRY, [3.0, 40.0]], "watch_doze": [WatchView.Does.SENTRY, [16.0, 20.4]], "watch_relief": [WatchView.Does.RELIEF, [0.3, 1.4]],
		"watch_sword": [WatchView.Does.SWORD_A, [0.35, 0.62, 1.6, 1.85, 13.2]], "watch_bow": [WatchView.Does.BOW, [2.0, 3.6, 4.2, 16.0]], "watch_orders": [WatchView.Does.ORDERS, [1.0, 4.0]],
		"watch_polish": [WatchView.Does.POLISH, [2.0, 8.0]], "watch_warm": [WatchView.Does.WARM_A, [3.0]], "watch_tower": [WatchView.Does.TOWER, [3.0]], "watch_bell": [WatchView.Does.BELL, [0.5, 1.0]]}
	var which: Array = shots[part]
	var does: WatchView.Does = which[0]
	for t: float in which[1]:
		h.front = post
		put.call(post, WatchView.Does.SENTRY, t if does == WatchView.Does.SENTRY else 3.0)
		if does != WatchView.Does.SENTRY:
			put.call(other.id, does, t)
		if does == WatchView.Does.RELIEF:
			sim.watch.posts[b.id] = other.id
		view.update(0.0)
		_arrive(game)
		for turn: int in 2:
			var place := WatchView.PLACES[does]
			if does == WatchView.Does.RELIEF:
				place = [Vector3(2.2, 0.0, 5.45), deg_to_rad(-35.0 - 20.0 + turn * -20.0)]
			_look_at(game, b, (place[0] as Vector3) + Vector3(0, 1.1, 0), rad_to_deg(place[1]) + (35.0 if turn == 0 else 105.0), 5.0 if does != WatchView.Does.RELIEF else 6.5)
			await _frames(6)
			_save(out, "%s_%d_%d" % [part, roundi(t * 10), turn])


## The harbour master's office: its looks, the harbour master at work, the board on the wall and that of the interface.
func _office(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var b := _on_quay(game, &"harbour_office")
	if part == "office_site":
		_look_at(game, b, Vector3(0, 2.5, 0), 25.0, 22.0)
		for share: float in [0.3, 0.65, 0.88]:
			b.started_tick = sim.tick - roundi(share * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			await _frames(12)
			_save(out, "site_%d" % roundi(share * 100))
		return
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	game._ui.visible = false
	var map := sim.region
	for dx: int in range(0, 60, 4):
		var x := mini(b.origin.x + 24 + dx, map.size - 4)
		var z := map.size - 1
		while z > 0 and map.is_water(x, z):
			z -= 1
		var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + 2, mini(z + 24, map.size - 2)), RoadSystem.Kind.PIER_LOW)
		if part in ["office_board", "office_welcome"] and plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
			break
	sim.fleet.guests.next_tick = 1
	while sim.calendar.minute_of_day(sim.tick) != 6 * 60 + 40 or not sim.tavern.attended(b):
		sim.step()
	var view: OfficeView = game.office
	var until := func(does: OfficeView.Does, seconds: float) -> void:
		for i: int in 8000:
			view.update(0.05)
			var o: OfficeView.Office = view._offices.get(b.id)
			if o and o.does == does and o.way.is_empty() and o.since >= seconds:
				return
	if part == "office_ui":
		var named: Array[String] = ["Niezatapialny 2", "Złota Kura", "Szybka Kiełbasa"]
		var kinds: Array[StringName] = [&"cutter", &"cog", &"caravel"]
		var phases: Array[Boat.Phase] = [Boat.Phase.OUT, Boat.Phase.AWAY, Boat.Phase.MOORED]
		for i: int in 3:
			var boat := Boat.new()
			boat.id = 70 + i
			boat.kind = kinds[i]
			boat.name = named[i]
			boat.phase = phases[i]
			boat.back_tick = sim.tick + 3000
			boat.track = PackedInt32Array([sim.tick, 9000, 9000, 0, sim.tick + 9000, 9000, 9100, 0])
			sim.fleet.boats[boat.id] = boat
		game._ui.visible = true
		await _frames(8)
		game.board_panel.open()
		await _frames(10)
		_save(out, "board")
		game.board_panel.hide()
		_look_at(game, b, Vector3(0, 3.8, 0), 25.0, 30.0)
		var panel: BuildingPanel = game.find_children("*", "BuildingPanel", true, false)[0]
		panel.show_building(b.id)
		await _frames(10)
		_save(out, "panel")
		panel.show_building(0)
		game.port_panel.toggle()
		game.build_bar.open(8)
		await _frames(10)
		_save(out, "port")
		return
	if part == "office_welcome":
		while sim.population.citizens.values().all(func(c: Citizen) -> bool: return sim.office.welcomes(c) < 0):
			sim.step()
		_arrive(game)
		for c: Citizen in sim.population.citizens.values():
			if sim.office.welcomes(c) >= 0:
				@warning_ignore("integer_division")
				var at := Vector2i(c.cell % sim.region.size, c.cell / sim.region.size)
				_look(game, c.cell, -15.0, 3.2)
				_raise(game, at.x, at.y, 1.4)
				sim.step()
				sim.step()
				await _frames(12)
				_save(out, "welcome")
				_look(game, c.cell, 60.0, 26.0)
				_raise(game, at.x, at.y, 3.0)
				_look(game, c.cell, 45.0, 3.2)
				_raise(game, at.x, at.y, 1.2)
				for i: int in 5:
					sim.step()
				await _frames(12)
				_save(out, "note")
				return
		return
	if part == "office_board":
		view.set_process(false)
		view.update(0.05)
		view._offices[b.id].said = ""
		while sim.fleet.guests.boat() == null or sim.fleet.guests.boat().phase != Boat.Phase.MOORED:
			sim.step()
		while not sim.tavern.attended(b):
			sim.step()
		_arrive(game)
		view._offices[b.id].flies = &""
		until.call(OfficeView.Does.HOIST, 2.5)
		_look_at(game, b, HarbourOfficeModels.MAST + Vector3(1.0, 2.2, 0.0), -25.0, 14.0)
		await _frames(12)
		_save(out, "hoist")
		until.call(OfficeView.Does.WRITE, 3.2)
		_look_at(game, b, HarbourOfficeModels.BOARD + Vector3(0, 1.2, 0), 25.0, 6.5)
		await _frames(12)
		_save(out, "write")
		return
	if part == "office_inside":
		_arrive(game)
		game.buildings_view.open(b.id)
		_look_at(game, b, Vector3(0.5, 1.5, -1.5), 20.0, 16.0)
		await _frames(14)
		_save(out, "inside")
		return
	_arrive(game)
	view.update(0.05)
	until.call(OfficeView.Does.WATCH, 3.0)
	view.set_process(false)
	for i: int in 200:
		view.update(0.02)
		var o: OfficeView.Office = view._offices.get(b.id)
		if o and view.look(b)[1] >= OfficeView.SPYGLASS:
			break
	print("LOOK ", view.look(b), " ", view._offices[b.id].since, " ", b.status)
	for v: Array in [["front", Vector3(0, 3.8, 0), 25.0, 26.0], ["gallery", Vector3(-2.2, 6.4, -0.5), 40.0, 6.0], ["behind", Vector3(0, 3.8, 0), 205.0, 26.0]]:
		_look_at(game, b, v[1], v[2], v[3])
		await _frames(12)
		_save(out, v[0])


## The ore mine (mine_…) and the iron works (iron_…): from all sides, being built, open and at work.
func _ore(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.gifts.land = &"stony"
	sim.population.add_settlers(3, 0)
	sim.stockpile.add(&"bread", 90)
	var size := sim.region.size
	var id := ForgeModels.FORGE if part.begins_with("forge_") else MineModels.MINE if part.begins_with("mine_") else IronModels.WORKS
	var gives := &"tools" if id == ForgeModels.FORGE else &"ore" if id == MineModels.MINE else &"iron"
	var what := part.get_slice("_", 1)
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var o := Vector2i.ZERO
	for r: int in range(0, 60, 3):
		for x: int in range(-r, r + 1, 3):
			for z: int in range(-r, r + 1, 3 if absi(x) == r else maxi(r * 2, 1)):
				if o == Vector2i.ZERO and sim.buildings.check(id, camp + Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
					o = camp + Vector2i(x, z)
		if o != Vector2i.ZERO:
			break
	var b: Building = sim.buildings.buildings[sim.buildings.place(id, o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * int(b.middle().y) + int(b.middle().x)
	_clear_around(game, middle, 14.0)
	_hour(sim, 10)
	if what == "site":
		for p: float in [0.1, 0.3, 0.5, 0.65, 0.8, 0.95]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 25.0, 18.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	_hour(sim, 9)
	var fill := func() -> void:
		if id == IronModels.WORKS:
			b.input[&"wood"] = 6
			b.input[&"coal"] = 3
			b.input[&"ore"] = 17
		elif id == ForgeModels.FORGE:
			b.input[&"iron"] = 13
			b.input[&"wood"] = 3
			b.output[&"fittings"] = 7
	if what == "gun":
		sim.battery.reserve = true
		sim.privileges.grant(&"black_powder")
		b.output.clear()
	fill.call()
	b.output[gives] = 15
	if what == "gun":
		game.find_children("*", "BuildingPanel", true, false)[0].show_building(b.id)
	if what == "look":
		for yaw: float in [25.0, 335.0, 70.0, 180.0]:
			_look(game, middle, yaw, 17.0)
			await _frames(12)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, middle, 25.0, 60.0)
		await _frames(10)
		_save(out, "far")
		return
	var def: BuildingDef = sim.building_defs[id]
	for i: int in 400:
		sim.step()
		fill.call()
		var who := sim.workforce.workers_of(b.id)
		if who.size() > 1 and who.all(func(c: Citizen) -> bool: return c.act == Citizen.Act.WORK and c.walk == null) and b.status == ProductionSystem.Status.WORKING:
			break
	game.runner.clock.set_paused(true)
	b.cycle_active = true
	b.output[gives] = 15
	var shots: Array[Array] = [[0.15, 0, 60.0], [0.2, 1, 30.0], [0.55, 0, 40.0], [0.72, 0, 20.0], [0.9, 1, 60.0], [0.97, 1, 30.0]]
	if id == IronModels.WORKS:
		shots = [[0.1, 0, 20.0], [0.29, 0, 75.0], [0.4, 0, 60.0], [0.3, 1, 30.0], [0.62, 0, 40.0], [0.7, 0, 30.0], [0.85, 0, 160.0], [0.85, 1, -35.0], [0.94, 1, -75.0]]
	if what == "gun":
		b.recipe = 2
		b.output.clear()
		b.output[&"cannon"] = 0
		shots = [[0.54, 0, 30.0], [0.6, 1, 20.0], [0.7, 0, 30.0], [0.76, 0, 30.0], [0.82, 0, -30.0], [0.86, 0, 30.0], [0.96, 1, -30.0], [0.97, 0, 200.0]]
	if id == ForgeModels.FORGE:
		shots = [[0.05, 0, 40.0], [0.2, 0, 20.0], [0.3, 0, -30.0], [0.8, 0, 30.0], [0.93, 0, 20.0], [0.2, 1, -40.0], [0.7, 1, 0.0]]
	for shot: Array in shots:
		b.work = roundi((shot[0] as float) * ProductionSystem.cycle_work(b, def))
		var at := LeatherWork.place(id, shot[1], shot[0], false, b.recipe)
		_look_at(game, b, Vector3(at.x, 0.9 + (IronModels.floor_at(Vector2(at.x, at.y)) if id == IronModels.WORKS else 0.0), at.y), shot[2], 5.0 if id == ForgeModels.FORGE else 7.0)
		game.citizens_view._process(0.0)
		_arrive(game)
		await _frames(16)
		_save(out, "work_%d_%d" % [roundi((shot[0] as float) * 100.0), shot[1]])
	for yaw: float in [20.0, -25.0]:
		_look(game, middle, yaw, 21.0)
		await _frames(20)
		_save(out, "work_wide_%d" % roundi(yaw))


## A driver fetches a second horse from the stud and drives off with two of them (stud_team).
func _stud_team(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.gifts.land = &"plain"
	sim.population.add_settlers(5, 0)
	sim.stockpile.add(&"bread", 300)
	var size := sim.region.size
	var street := _street(sim)
	sim.events.trees_removed.emit(sim.region.remove_trees_in(Rect2i(street.x - 2, street.y - 18, 62, 24)))
	sim.roads.build(street, street + Vector2i(56, 0), RoadSystem.Kind.DIRT)
	var made: Array[Building] = []
	var x := street.x
	for id: StringName in [&"cart_shed", &"storehouse", &"stud", &"sawmill"]:
		var foot: Vector2i = sim.building_defs[id].footprint
		var o := Vector2i(x, street.y - foot.y - 1)
		var cells := FieldPlan.rect_cells(Rect2i(Vector2i(x, street.y - 15), Vector2i(18, 15)), size)
		var n := sim.buildings.place_field(id, cells) if id == &"stud" else sim.buildings.place(id, o, 0)
		if n == 0:
			print("no room for ", id)
			return
		var b: Building = sim.buildings.buildings[n]
		sim.scheduler.cancel(b.finish_event)
		sim.buildings._on_finished({"data": {"id": b.id}})
		made.append(b)
		x += (18 if id == &"stud" else foot.x) + 2
	var shed := made[0]
	var h := sim.horse_keeping.herd(made[2])
	sim.horse_keeping._buy(h)
	h.coming = FarmHerd.Coming.HOME
	_hour(sim, 8)
	game.citizens_view._stations_old = true
	sim.stockpile.add(&"horse", 2)
	var teams := sim.horse_teams
	var n := 0
	for i: int in 900:
		sim.step()
		game.citizens_view._process(0.05)
		if not teams.led.is_empty() and i % 12 == 0 and n < 3:
			var c: Citizen = sim.population.citizens[teams.led.keys()[0]]
			var at: Vector4 = game.citizens_view.position_of(c, sim.tick)
			_look_near(game, Vector3(at.x, at.y + 1.0, at.z), 20.0 + 120.0 * n, 7.0)
			await _frames(4)
			_save(out, "led_%d" % n)
			n += 1
		if teams.seconds.size() == 2:
			break
	print("teams: ", teams.seconds)
	sim.stockpile.add(&"stone", 200)
	for i: int in 12:
		sim.step()
		game.citizens_view._process(0.05)
	for i: int in 2:
		_look_at(game, shed, Vector3(0, 0.8, 3.0), -30.0 + 60.0 * i, 13.0)
		await _frames(12)
		_save(out, "shed_%d" % i)
	made[3].output[&"planks"] = 48
	n = 0
	for i: int in 900:
		sim.step()
		game.citizens_view._process(0.05)
		for who: int in sim.logistics.carts:
			var c: Citizen = sim.population.citizens[who]
			if c.walk and i % 9 == 0 and n < 6 and (n < 2 or sim.logistics.hauls.has(who) and sim.logistics.hauls[who].loaded):
				var at: Vector4 = game.citizens_view.position_of(c, sim.tick)
				_look_near(game, Vector3(at.x, at.y + 1.0, at.z), [20.0, -35.0, 50.0][n % 3], 10.0)
				await _frames(4)
				_save(out, "drive_%d" % n)
				n += 1
	for panel: Node in game.find_children("*", "BuildingPanel", true, false):
		(panel as BuildingPanel).show_building(shed.id)
	await _frames(12)
	_save(out, "panel_shed")


## A horse on its way to the forge, being shod, with and without a hat, and the carts at their shed.
func _forge_horse(game: Node, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(4, 0)
	sim.stockpile.add(&"bread", 300)
	var size := sim.region.size
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var made: Array[Building] = []
	for id: StringName in [ForgeModels.FORGE, &"cart_shed"]:
		var o := Vector2i.ZERO
		for r: int in range(0, 60, 3):
			for x: int in range(-r, r + 1, 3):
				for z: int in range(-r, r + 1, 3 if absi(x) == r else maxi(r * 2, 1)):
					if o == Vector2i.ZERO and sim.buildings.check(id, camp + Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
						o = camp + Vector2i(x, z)
			if o != Vector2i.ZERO:
				break
		var b: Building = sim.buildings.buildings[sim.buildings.place(id, o, 0)]
		sim.scheduler.cancel(b.finish_event)
		sim.buildings._on_finished({"data": {"id": b.id}})
		_clear_around(game, size * int(b.middle().y) + int(b.middle().x), 12.0)
		made.append(b)
	var forge := made[0]
	var shed := made[1]
	_hour(sim, 7)
	forge.input[&"iron"] = 12
	forge.input[&"wood"] = 4
	game.citizens_view._stations_old = true
	var shoes := sim.horse_shoes
	var before := false
	for i: int in 2400:
		sim.step()
		if not before and sim.calendar.minute_of_day(sim.tick) > 440 and sim.calendar.minute_of_day(sim.tick) < 460:
			before = true
			_look_at(game, shed, Vector3(0, 0.8, 3.0), 25.0, 14.0)
			await _frames(12)
			_save(out, "shed_before")
		if not shoes.visits.is_empty():
			break
	if shoes.visits.is_empty():
		print("nobody sets out")
		return
	var who: int = shoes.visits.keys()[0]
	var v := shoes.visits[who]
	var c: Citizen = sim.population.citizens[who]
	var n := 0
	for i: int in 900:
		sim.step()
		# the view goes along with the rope
		game.citizens_view._process(0.05)
		if c.walk and i % 11 == 0 and n < 3:
			var at: Vector4 = game.citizens_view.position_of(c, sim.tick)
			_look_near(game, Vector3(at.x, at.y + 1.0, at.z), 20.0 + 120.0 * n, 7.0)
			await _frames(4)
			_save(out, "lead_%d" % n)
			n += 1
		if v.since >= 0:
			break
	v.hat = true
	var begun := v.since
	for q: float in [0.05, 0.3, 0.45, 0.62, 0.79]:
		while sim.tick < begun + roundi(q * HorseShoes.WORK):
			sim.step()
			game.citizens_view._process(0.05)
		game.runner.clock.set_paused(true)
		for k: int in 60:
			game.citizens_view._process(0.05)
		_look_at(game, forge, Vector3(3.4, 1.0, 1.9), 60.0 if q == 0.3 else 25.0 if q != 0.45 else -50.0, 6.0)
		await _frames(14)
		_save(out, "shoe_%d" % roundi(q * 100.0))
	_look_at(game, forge, Vector3(0, 1.0, 0), 25.0, 20.0)
	await _frames(12)
	_save(out, "shoe_wide")
	_look_at(game, shed, Vector3(0, 0.8, 3.0), 25.0, 14.0)
	await _frames(12)
	_save(out, "shed_without")
	for b: Building in [shed, forge]:
		for panel: Node in game.find_children("*", "BuildingPanel", true, false):
			(panel as BuildingPanel).show_building(b.id)
		await _frames(12)
		_save(out, "panel_%s" % b.def_id)


## The pottery: from all sides, being built, open, at work by each recipe, and what becomes of its goods in the houses.
func _tar(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(3, 0)
	sim.stockpile.add(&"bread", 90)
	var size := sim.region.size
	if part == "tar_ship" or part == "tar_quay":
		await _tar_ship(game, out, part)
		return
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var o := Vector2i.ZERO
	for r: int in range(0, 60, 3):
		for x: int in range(-r, r + 1, 3):
			for z: int in range(-r, r + 1, 3 if absi(x) == r else maxi(r * 2, 1)):
				var at := camp + Vector2i(x, z)
				if o == Vector2i.ZERO and sim.buildings.check(&"tar_yard", at, 0) == BuildingSystem.Problem.NONE:
					o = at
		if o != Vector2i.ZERO:
			break
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"tar_yard", o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * int(b.middle().y) + int(b.middle().x)
	_clear_around(game, middle, 14.0)
	_hour(sim, 10)
	if part == "tar_site":
		for p: float in [0.1, 0.3, 0.45, 0.6, 0.75, 0.93]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 25.0, 17.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	_hour(sim, 9)
	b.input[&"wood"] = 6
	b.output[&"tar"] = 9
	if part == "tar_look":
		for yaw: float in [25.0, 335.0, 70.0, 180.0]:
			_look(game, middle, yaw, 16.0)
			await _frames(12)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, middle, 25.0, 60.0)
		await _frames(10)
		_save(out, "far")
		return
	if part == "tar_open":
		sim.stockpile.add(&"tar", 14)
		game.trade_panel.open()
		game.trade_panel.choose(&"tar")
		await _frames(12)
		_save(out, "trade")
		game.trade_panel.hide()
		game.build_tool.selected.emit(b.id)
		_look(game, middle, 25.0, 14.0)
		await _frames(30)
		_save(out, "open")
		return
	var def: BuildingDef = sim.building_defs[&"tar_yard"]
	for i: int in 400:
		sim.step()
		b.input[&"wood"] = 6
		var who := sim.workforce.workers_of(b.id)
		if who.size() > 1 and who.all(func(c: Citizen) -> bool: return c.act == Citizen.Act.WORK and c.walk == null) and b.status == ProductionSystem.Status.WORKING:
			break
	game.runner.clock.set_paused(true)
	b.cycle_active = true
	b.output[&"tar"] = 9
	for goal: float in [0.05, 0.27, 0.4, 0.7, 0.93]:
		b.work = roundi(goal * ProductionSystem.cycle_work(b, def))
		for one: int in 2:
			var at := TarWork.place(one, goal)
			_look_at(game, b, Vector3(at.x, 0.9, at.y), (110.0 if goal > 0.3 else 15.0) if one == 0 else -25.0, 6.5)
			game.citizens_view._process(0.0)
			_arrive(game)
			await _frames(20)
			_save(out, "work_%d_%d" % [roundi(goal * 100.0), one])
	b.work = roundi(0.7 * ProductionSystem.cycle_work(b, def))
	_look(game, middle, 20.0, 15.0)
	await _frames(40)
	_save(out, "work_wide")


## The battery on the quay: battery_look, _site, one kind of work each (battery_<does>), battery_salute for the king's ship
## (_drill: from close up), battery_haul: a gun on its way, battery_ui, battery_hat: the harbour master.
func _battery(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var map := sim.region
	sim.setup.free_building = true
	sim.weather.forced = 0.0
	sim.population.add_settlers(12, 4)
	sim.stockpile.add_all({&"bread": 3000, &"wood": 700, &"planks": 700, &"stone": 700} as Dictionary[StringName, int])
	var shape := RegionShape.of(map)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not map.is_water(x, z + 1):
		z += 1
	for wide: int in [26, 22, 18]:
		if sim.roads.plan(Vector2i(x - wide, z - 1), Vector2i(x + wide, z + 21), RoadSystem.Kind.QUAY_HIGH).problem == RoadSystem.Problem.NONE:
			sim.roads.build(Vector2i(x - wide, z - 1), Vector2i(x + wide, z + 21), RoadSystem.Kind.QUAY_HIGH)
			break
	map.remove_trees_in(Rect2i(x - 40, z - 40, 80, 60))
	game.region_view.rebuild_trees(PackedInt32Array(range(map.size * map.size)))
	sim.harbour.next_tick = 9 * GameCalendar.MINUTES_PER_DAY
	var near := Vector2i(x + 16, z + 18) if part != "battery_place" else Vector2i(x, z + 18)
	var spot := HarbourCranes.nearest(sim, sim.building_defs[&"battery"], near, 24)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"battery", Vector2i(spot.x, spot.y), spot.z)]
	print("saved? battery ", spot, " ", b.quay)
	var yaw := spot.z * 90.0
	game._ui.visible = part == "battery_ui"
	if part == "battery_site":
		for share: float in [0.15, 0.4, 0.65, 0.88]:
			b.started_tick = sim.tick - roundi(share * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look_at(game, b, Vector3(0, 1.0, 0), yaw + 25.0, 20.0)
			await _frames(12)
			_save(out, "site_%d" % roundi(share * 100))
		return
	_done_at_once(sim, b)
	var office: Building = null
	if part == "battery_hat":
		office = sim.buildings.buildings[sim.buildings.place(&"harbour_office", Vector2i(x - 14, z + 4), 0)]
		_done_at_once(sim, office)
	b.wanted_workers = 3
	if office:
		office.wanted_workers = 1
	sim.workforce.mark_changed()
	if part == "battery_haul":
		sim.stockpile.add(&"cannon", 3)
		_hour(sim, 7)
		var seen := 0
		for i: int in 3000:
			sim.step()
			for id: int in sim.logistics.hauls:
				var c: Citizen = sim.population.citizens[id]
				if sim.logistics.hauls[id].good == &"cannon" and sim.logistics.hauls[id].loaded and c.walk and i % 40 == 0:
					_arrive(game)
					_look(game, sim.routine.cell_now(c), 35.0 + 60.0 * seen, 9.0)
					await _frames(10)
					_save(out, "haul_%d_%s" % [seen, "cart" if sim.logistics.hauls[id].cart else "hand"])
					seen += 1
					if seen > 5:
						return
		return
	b.input[&"cannon"] = 3
	b.input[&"powder"] = 4
	_hour(sim, 9)
	while sim.battery.present(b).size() < 3:
		sim.step()
	while office and sim.population.citizens.values().all(func(c: Citizen) -> bool: return c.workplace_id != office.id or c.building_id != office.id or c.walk != null):
		sim.step()
	_arrive(game)
	if part == "battery_look":
		for view: Array in [["front", 25.0, 22.0], ["left", -50.0, 20.0], ["right", 80.0, 20.0], ["back", 200.0, 20.0], ["far", 30.0, 60.0]]:
			_look_at(game, b, Vector3(0, 1.5, 0), yaw + view[1], view[2])
			await _frames(20)
			_save(out, "look_" + str(view[0]))
		return
	if part == "battery_ui":
		game.find_children("*", "BuildingPanel", true, false)[0].show_building(b.id)
		await _frames(20)
		_save(out, "panel")
		return
	var view: BatteryView = game.gunners
	view.update(0.0)
	var f: BatteryView.Fort = view._forts[b.id]
	if part in ["battery_salute", "battery_drill", "battery_hat"]:
		if part == "battery_salute":
			sim.harbour.next_tick = sim.tick + 1
			while sim.battery.since(b) < 0:
				sim.step()
		else:
			for i: int in 120:
				if office:
					game.office.update(0.25)
			sim.battery.fire(b)
		var s := sim.battery.salutes[b.id]
		var goals: Array = [1, 10, 16, 25, 33, 40, 45, 47] if part == "battery_drill" else [49, 57, 66, 76, 88] if part == "battery_salute" else [48, 50, 53]
		for goal: int in goals:
			while sim.battery.since(b) >= 0 and sim.battery.since(b) < goal:
				sim.step()
				view.update(0.29)
			_arrive(game)
			view.update(0.0)
			if part == "battery_hat":
				var o: OfficeView.Office = game.office._offices[office.id]
				o.does = OfficeView.Does.WRITE
				o.way.clear()
				o.since = 1.0
				o.at = OfficeView._place_of(o.does, 0.0)
				o.yaw = PI
				var who: Array = game.office.look(office)
				_look_at(game, office, Vector3((who[0] as Vector4).x, (who[0] as Vector4).y + 1.0, (who[0] as Vector4).z), rad_to_deg((who[0] as Vector4).w) + 140.0, 6.0)
				await _frames(6)
				_save(out, "hat_%d" % goal)
				continue
			_look_at(game, b, Vector3(0, 1.2, 1.0), yaw + (205.0 if part == "battery_drill" else 60.0), 11.0 if part == "battery_drill" else 34.0)
			await _frames(6)
			_save(out, "%s_%d" % [part, goal])
			if part == "battery_salute":
				_look_at(game, b, Vector3(0, 1.5, 1.0), yaw - 30.0, 17.0)
				await _frames(6)
				_save(out, "near_%d" % goal)
		return
	var cases := {"battery_clean": [BatteryView.Does.CLEAN, 0, [1.0, 5.0, 11.0]], "battery_rub": [BatteryView.Does.RUB, 1, [3.0]], "battery_heap": [BatteryView.Does.HEAP, 0, [3.0]],
		"battery_glass": [BatteryView.Does.LOOK, 0, [3.0]], "battery_sit": [BatteryView.Does.SIT, 0, [3.0]], "battery_peek": [BatteryView.Does.PEEK, 0, [6.5, 13.0]]}
	var which: Array = cases[part]
	var ids := f.crew.keys()
	for t: float in which[2]:
		for i: int in ids.size():
			var g: BatteryView.Gunner = f.crew[ids[i]]
			g.does = which[0] if i == 0 else BatteryView.Does.RESCUE if i == 1 and part == "battery_peek" else BatteryView.Does.SIT if i == 1 else BatteryView.Does.WAIT
			g.gun = which[1]
			g.way.clear()
			g.since = (t if i == 0 or part != "battery_peek" else t - 3.0) - 0.8
			g.long = 99.0
			g.at = BatteryView.place_of(g.does, g.gun, i)
			g.yaw = BatteryView.yaw_of(g.does, g.gun)
		view.update(0.8)
		view.update(0.0)
		_arrive(game)
		var g: BatteryView.Gunner = f.crew[ids[0]]
		for turn: int in 2:
			_look_at(game, b, g.at + Vector3(0, 0.9, 0), yaw + rad_to_deg(g.yaw) + (60.0 if turn == 0 else 150.0), 6.0)
			await _frames(4)
			_save(out, "%s_%d_%d" % [part, roundi(t * 10), turn])
			print("saved? pose ", g.pose, " ", g.at, " ", BatteryView.Does.keys()[g.does])


## Black powder: the mill (powder_look, _site, _open, _work, _bed, _puff), a blast in the quarry (powder_blast, _near) and
## the fireworks of the feast (powder_show).
func _powder(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.privileges.grant(&"black_powder")
	sim.weather.forced = 0.0
	sim.population.add_settlers(16 if part == "powder_show" else 4, 8 if part == "powder_show" else 0)
	sim.stockpile.add(&"bread", 900)
	var size := sim.region.size
	if part == "powder_show":
		sim.stockpile.add(&"cider", 90)
		sim.stockpile.add(&"powder", 4)
		_place_apart(sim, &"storehouse")
		for i: int in 5:
			_place_apart(sim, &"house_medium")
		_hour(sim, 12)
		sim.farming.harvest_year = 0
		_hour(sim, 18)
		var feast := sim.feast
		_clear_around(game, feast.place, 22.0)
		for i: int in 200:
			sim.step()
			var with := sim.population.citizens.values().filter(func(c: Citizen) -> bool: return c.errand == &"powder" and c.errand_n > 0 and c.walk != null)
			if not with.is_empty() and with[0].walk.progress(sim.tick) > 6.0:
				_look(game, sim.routine.cell_now(with[0]), 40.0, 7.0)
				_arrive(game)
				await _frames(8)
				_save(out, "tiptoe")
				break
		while feast.show_since() < 0 and sim.calendar.minute_of_day(sim.tick) < 23 * 60:
			sim.step()
		print("ERROR? show ", feast.show_since(), " ", feast.barrels)
		for i: int in 5:
			for k: int in 8:
				sim.step()
			_look(game, feast.place, [30.0, 30.0, 200.0, 20.0, 110.0][i], [34.0, 48.0, 44.0, 15.0, 60.0][i])
			_arrive(game)
			await _frames(10)
			_save(out, "show_%d" % i)
		return
	if part in ["powder_blast", "powder_near"]:
		var rock: RegionShape.Rock = RegionShape.of(sim.region).rocks[0]
		var spot := RockFace.nearest(sim, sim.building_defs[&"quarry"], Vector2i(rock.at) + Vector2i(-14, 0), 34)
		var q: Building = sim.buildings.buildings[sim.buildings.place(&"quarry", Vector2i(spot.x, spot.y), spot.z)]
		sim.scheduler.cancel(q.finish_event)
		sim.buildings._on_finished({"data": {"id": q.id}})
		_clear_around(game, size * int(q.middle().y) + int(q.middle().x), 9.0)
		_hour(sim, 9)
		q.input[&"powder"] = 2
		while sim.powder.since(q) < 0 and sim.calendar.minute_of_day(sim.tick) < 17 * 60:
			sim.step()
		print("ERROR? since ", sim.powder.since(q), " workers ", q.workers)
		var turn := spot.z * 90.0 + 25.0 + (0.0 if part == "powder_blast" else 170.0)
		for goal: int in ([4, 12, 25, 34, 35] if part == "powder_blast" else [4, 20, 37, 47, 53]):
			while sim.powder.since(q) >= 0 and sim.powder.since(q) < goal:
				sim.step()
				await process_frame
			if goal > 20:
				_arrive(game)
			_look_at(game, q, Vector3(-0.5, 1.0, 1.0), turn, 12.0 if part == "powder_blast" else 8.0)
			await _frames(3)
			_save(out, "blast_%d" % goal)
		return
	@warning_ignore("integer_division")
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var o := Vector2i.ZERO
	for r: int in range(24, 80, 3):
		for x: int in range(-r, r + 1, 3):
			for z: int in range(-r, r + 1, 3 if absi(x) == r else maxi(r * 2, 1)):
				var at := camp + Vector2i(x, z)
				if o == Vector2i.ZERO and sim.buildings.check(&"powder_mill", at, 0) == BuildingSystem.Problem.NONE:
					o = at
		if o != Vector2i.ZERO:
			break
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"powder_mill", o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * int(b.middle().y) + int(b.middle().x)
	_clear_around(game, middle, 16.0)
	_hour(sim, 10)
	if part == "powder_site":
		for p: float in [0.1, 0.35, 0.6, 0.8, 0.95]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 25.0, 24.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	_hour(sim, 9)
	b.input = {&"coal": 4, &"saltpetre": 5, &"dung": 3}
	b.output[&"powder"] = 8
	if part == "powder_look":
		for yaw: float in [25.0, 335.0, 90.0, 200.0]:
			_look(game, middle, yaw, 23.0)
			await _frames(12)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, middle, 25.0, 70.0)
		await _frames(10)
		_save(out, "far")
		return
	var def: BuildingDef = sim.building_defs[&"powder_mill"]
	for i: int in 900:
		sim.step()
		b.input = {&"coal": 4, &"saltpetre": 5, &"dung": 3}
		b.output[&"powder"] = 8
		var who := sim.workforce.workers_of(b.id)
		if who.size() > 1 and who.all(func(c: Citizen) -> bool: return c.act == Citizen.Act.WORK and c.walk == null) and b.status == ProductionSystem.Status.WORKING:
			break
	game.runner.clock.set_paused(true)
	b.cycle_active = true
	if part == "powder_book":
		game._ui.visible = false
		b.work = roundi(0.88 * ProductionSystem.cycle_work(b, def))
		_look(game, middle, 25.0, 17.0)
		await _frames(25)
		_save(out, "black_powder")
		return
	b.recipe = 1 if part == "powder_bed" else 0
	if part == "powder_work2":
		game.buildings_view.open(b.id)
	if part == "powder_puff":
		b.work = roundi(0.05 * ProductionSystem.cycle_work(b, def))
		for one: Citizen in sim.workforce.workers_of(b.id):
			sim.powder.sooty[one.id] = sim.tick + BlackPowder.SOOTY
		for t: int in [1, 4, 9, 15]:
			sim.powder.puffs[b.id] = sim.tick - t
			_look(game, middle, 25.0, 17.0)
			game.citizens_view._process(0.0)
			_arrive(game)
			await _frames(8)
			_save(out, "puff_%d" % t)
		sim.powder.puffs.clear()
		for yaw: float in [20.0, 75.0]:
			_look_at(game, b, Vector3(-1.0, 0.9, -1.0), yaw, 6.0)
			await _frames(8)
			_save(out, "sooty_%d" % roundi(yaw))
		return
	if part == "powder_open":
		b.work = roundi(0.4 * ProductionSystem.cycle_work(b, def))
		game.build_tool.selected.emit(b.id)
		_look(game, middle, 25.0, 18.0)
		_arrive(game)
		await _frames(30)
		_save(out, "open")
		return
	for goal: float in ([0.05, 0.3, 0.68, 0.88] if part.begins_with("powder_work") else [0.2, 0.7]):
		b.work = roundi(goal * ProductionSystem.cycle_work(b, def))
		for one: int in ([0] if part == "powder_work2" else [1] if part == "powder_work" else [0, 1]):
			var at := PowderWork.place(one, goal, b.second)
			_look_at(game, b, Vector3(at.x, 0.9, at.y), 40.0 if one == 0 else (-35.0 if goal < 0.7 else -60.0), 6.5)
			game.citizens_view._process(0.0)
			_arrive(game)
			await _frames(8)
			_save(out, "work_%d_%d" % [roundi(goal * 100.0), one])


## A ship of ours at the quay of the harbour, and its sailors with tar.
func _tar_ship(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var big := part == "tar_quay"
	var job: HullTarring = sim.fitting if part == "fit_ship" else sim.tarring
	sim.stockpile.add(&"bread", 900)
	var size := sim.region.size
	for dx: int in range(0, 90, 4):
		var x := roundi(size * 0.5) + dx
		var z := size - 1
		while z > 0 and sim.region.is_water(x, z):
			z -= 1
		var kind := RoadSystem.Kind.QUAY_HIGH if big else RoadSystem.Kind.PIER_LOW
		var plan := sim.roads.plan(Vector2i(x, z - 1), Vector2i(x + (26 if big else 3), mini(z + (30 if big else 26), size - 2)), kind)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, kind)
			break
	sim.stockpile.add(job.good, 20)
	var boat := sim.fleet.appear(&"brig" if big else &"cog", "Duma Portu" if big else "Pękata Berta")
	if boat == null:
		print("no pier for the ship")
		return
	for i: int in 9000:
		sim.step()
		if job.hands.any(func(h: HullTarring.Hand) -> bool: return h.phase == HullTarring.Phase.BRING and h.walk.progress(sim.tick) > 6.0):
			break
	if not big:
		sim.fleet.trade.set_sale(job.good, true, 10)
		game.trade_panel.open()
		game.trade_panel.choose(job.good)
		await _frames(14)
		_save(out, "panel")
		game.trade_panel.hide()
	print("ship ", boat.phase, " foot ", sim.fleet.voyage.foot(boat), " tarring ", job.ship)
	game.runner.clock.set_paused(true)
	if job.ship:
		var h := job.hands[0]
		var c := h.walk.cells[roundi(h.walk.progress(sim.tick))] if h.walk else h.cell
		_look(game, c, 30.0, 8.0)
		await _frames(14)
		_save(out, "bring")
	for i: int in 3000:
		if job.since:
			break
		sim.step()
	var foot := sim.fleet.voyage.foot(boat)
	for share: float in [0.02, 0.4, 0.8]:
		for i: int in 600:
			if job.painted(boat.id, sim.tick) >= share or not job.since:
				break
			sim.step()
		var turn := rad_to_deg(atan2(float(boat.out.x), float(boat.out.y)))
		_look(game, foot, turn + 215.0, 9.0 if share < 0.1 else 15.0)
		await _frames(14)
		_save(out, "paint_%d" % roundi(share * 100.0))
		_look(game, foot, turn + 40.0, 17.0 if not big else 26.0)
		await _frames(14)
		_save(out, "hull_%d" % roundi(share * 100.0))


func _pottery(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.gifts.land = &"lakes"
	sim.population.add_settlers(3, 0)
	sim.stockpile.add(&"bread", 90)
	var size := sim.region.size
	if part == "pottery_home":
		await _tiled_homes(game, out)
		return
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var o := Vector2i.ZERO
	for r: int in range(0, 60, 3):
		for x: int in range(-r, r + 1, 3):
			for z: int in range(-r, r + 1, 3 if absi(x) == r else maxi(r * 2, 1)):
				var at := camp + Vector2i(x, z)
				if o == Vector2i.ZERO and sim.buildings.check(&"pottery", at, 0) == BuildingSystem.Problem.NONE:
					o = at
		if o != Vector2i.ZERO:
			break
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"pottery", o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * int(b.middle().y) + int(b.middle().x)
	_clear_around(game, middle, 14.0)
	_hour(sim, 10)
	if part == "pottery_site":
		for p: float in [0.1, 0.3, 0.45, 0.6, 0.75, 0.93]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 25.0, 17.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	_hour(sim, 9)
	var recipe := 1 if part == "pottery_jugs" else 2 if part == "pottery_bricks" else 0
	b.input[&"wood"] = 6
	b.input[&"clay"] = 5
	b.output[&"pots"] = 19
	b.output[&"bricks"] = 44
	if part == "pottery_look":
		for yaw: float in [25.0, 335.0, 70.0, 180.0]:
			_look(game, middle, yaw, 16.0)
			await _frames(12)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, middle, 25.0, 60.0)
		await _frames(10)
		_save(out, "far")
		return
	if part == "pottery_open":
		sim.stockpile.add(&"pots", 24)
		sim.stockpile.add(&"bricks", 40)
		sim.fleet.trade.set_sale(&"pots", true, 10)
		sim.fleet.trade.set_sale(&"stone", true, 10)
		game.trade_panel.open()
		game.trade_panel.choose(&"pots")
		await _frames(12)
		_save(out, "trade")
		game.trade_panel.hide()
		game.build_tool.selected.emit(b.id)
		_look(game, middle, 25.0, 14.0)
		await _frames(30)
		_save(out, "open")
		return
	var def: BuildingDef = sim.building_defs[&"pottery"]
	for i: int in 400:
		sim.step()
		b.input[&"wood"] = 6
		b.input[&"clay"] = 5
		var who := sim.workforce.workers_of(b.id)
		if who.size() > 1 and who.all(func(c: Citizen) -> bool: return c.act == Citizen.Act.WORK and c.walk == null) and b.status == ProductionSystem.Status.WORKING:
			break
	game.runner.clock.set_paused(true)
	b.cycle_active = true
	b.recipe = recipe
	b.output[&"pots"] = 19
	b.output[&"bricks"] = 44
	var goals: Array[float] = [0.2, 0.32, 0.75, 0.9]
	if recipe == 1:
		goals = [0.15, 0.55, 0.72, 0.92]
	for n: int in goals.size():
		b.work = roundi(goals[n] * ProductionSystem.cycle_work(b, def))
		for one: int in 2:
			var at := PotteryWork.place(one, goals[n], recipe)
			_look_at(game, b, Vector3(at.x, 0.7, at.y), 15.0 if one == 0 else -25.0, 6.5)
			game.citizens_view._process(0.0)
			_arrive(game)
			await _frames(20)
			_save(out, "work_%d_%d" % [n, one])


func _tiled_homes(game: Node, out: String, oily := false) -> void:
	var sim: Simulation = game.runner.simulation
	var homes: Array[int] = []
	var size := sim.region.size
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	for i: int in 4:
		for r: int in range(4, 60, 2):
			var found := false
			for x: int in range(-r, r + 1, 2):
				var at := camp + Vector2i(x, r)
				if oily:
					at = camp + Vector2i(i * 11 - 16, r + 2)
				if sim.buildings.check(&"house_small", at, 0) == BuildingSystem.Problem.NONE:
					var id := sim.buildings.place(&"house_small", at, 0)
					sim.scheduler.cancel((sim.buildings.buildings[id] as Building).finish_event)
					sim.buildings._on_finished({"data": {"id": id}})
					homes.append(id)
					found = true
					break
			if found:
				break
	if oily:
		# lamps by the door, and tubs of suds where they wash today
		for house: int in homes:
			sim.comforts.oils[house] = sim.tick + 30000
			sim.comforts.soaps[house] = sim.tick + 30000
			sim.comforts.dishes[house] = sim.tick + 30000
		var one: Building = sim.buildings.buildings[homes[0]]
		_clear_around(game, one.middle_cell(size) if one.has_method("middle_cell") else size * int(one.middle().y) + int(one.middle().x), 16.0)
		for hour: int in [10, 21]:
			_hour(sim, hour)
			game.runner.clock.set_paused(true)
			var lived := homes.filter(func(id: int) -> bool: return HomeLife.family(sim, sim.buildings.buildings[id]) != null)
			if hour == 10 and not HomeComforts.wash_day(lived[0], sim.calendar.day(sim.tick), false):
				sim.tick += GameCalendar.MINUTES_PER_DAY
			for house: int in homes:
				var h: Building = sim.buildings.buildings[house]
				if hour == 21 and house != lived[0] or hour == 10 and house != lived[0]:
					continue
				_look_near(game, Vector3(h.middle().x + (3.2 if hour == 10 else 0.0), h.base_height * 0.25 + 1.0, h.middle().y + (1.2 if hour == 10 else 2.0)), 50.0 if hour == 10 else 5.0, 6.5 if hour == 10 else 9.0)
				await _frames(40)
				_save(out, "home_%d" % hour)
				break
		return
	_hour(sim, 10)
	sim.stockpile.add(&"bricks", 30)
	for i: int in homes.size():
		sim.comforts.dishes[homes[i]] = sim.tick + 30000
		if i < 3:
			sim.comforts.roofs[homes[i]] = i
	sim.comforts.order_roof(homes[3], 1)
	sim.comforts.brought[homes[3]] = 8
	var b: Building = sim.buildings.buildings[homes[0]]
	var last: Building = sim.buildings.buildings[homes[3]]
	var middle := size * int((b.middle().y + last.middle().y) * 0.5) + int((b.middle().x + last.middle().x) * 0.5)
	_clear_around(game, middle, 20.0)
	for yaw: float in [325.0]:
		_look(game, middle, yaw, 24.0)
		await _frames(30)
		_save(out, "homes_%d" % roundi(yaw))
	game.build_tool.selected.emit(homes[3])
	await _frames(20)
	_save(out, "panel")


## A street of town houses built wall to wall, one of them opened, the stages of building, the yards behind.
func _town_houses(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.stockpile.add(&"bread", 200)
	var size := sim.region.size
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var many := 1 if part == "town_site" else 6
	var o := Vector2i.ZERO
	for r: int in range(8, 90, 3):
		for x: int in range(-r, r + 1, 3):
			for z: int in range(-r, r + 1, 3 if absi(x) == r else maxi(r * 2, 1)):
				var fits := o == Vector2i.ZERO
				for i: int in many:
					fits = fits and sim.buildings.check(&"town_house", camp + Vector2i(x + i * 7, z), 2) == BuildingSystem.Problem.NONE
				if fits:
					o = camp + Vector2i(x, z)
		if o != Vector2i.ZERO:
			break
	var row: Array[int] = []
	for i: int in many:
		row.append(sim.buildings.place(&"town_house", o + Vector2i(i * 7, 0), 2))
		sim.scheduler.cancel((sim.buildings.buildings[row[i]] as Building).finish_event)
	var middle := size * (o.y + 5) + o.x + many * 7 / 2
	_clear_around(game, middle, 32.0)
	_hour(sim, 10)
	if part == "town_site":
		var b: Building = sim.buildings.buildings[row[0]]
		for p: float in [0.1, 0.35, 0.5, 0.63, 0.75, 0.9]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 208.0, 24.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	for id: int in row:
		sim.buildings._on_finished({"data": {"id": id}})
	if part == "town_street":
		for shot: Array in [[180.0, 38.0], [215.0, 40.0], [150.0, 26.0], [0.0, 34.0], [200.0, 90.0]]:
			_look(game, middle, shot[0], shot[1])
			await _frames(12)
			_save(out, "street_%d_%d" % [shot[0], shot[1]])
		return
	sim.population.add_settlers(4, 1)
	for step: int in 8640:
		sim.step()
	_arrive(game)
	var home: Building = sim.buildings.buildings[row[2]]
	for w: Dwelling in sim.population.dwellings.values():
		if w.household_id and HomeLife.family(sim, sim.buildings.buildings[w.building_id]).dwelling_id != w.id:
			home = sim.buildings.buildings[w.building_id]
	print("families ", sim.population.dwellings.values().map(func(w: Dwelling) -> Array: return [w.building_id, w.household_id]))
	game.build_tool.selected.emit(home.id)
	await _frames(20)
	var at := size * int(home.middle().y) + int(home.middle().x)
	for shot: Array in [[7, 220.0], [23, 180.0], [23, 220.0], [23, 140.0], [2, 180.0]]:
		_hour(sim, shot[0])
		_look(game, at, shot[1], 19.0)
		await _frames(40)
		_save(out, "open_%d_%d" % [shot[0], shot[1]])


## A vineyard on the steepest place near by: through the year (_look), at work (_work), the interface (_ui).
func _vines(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.gifts.fertile = &"grapes"
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	sim.stockpile.add(&"bread", 900)
	var size := sim.region.size
	var def: BuildingDef = sim.building_defs[&"vineyard"]
	var best := -1.0
	var cells := PackedInt32Array()
	var o := Vector2i.ZERO
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	for z: int in range(maxi(camp.y - 110, 20), mini(camp.y + 110, size - 40), 4):
		for x: int in range(maxi(camp.x - 110, 20), mini(camp.x + 110, size - 40), 4):
			var low := 999
			var high := 0
			for i: int in 16:
				var h := sim.region.height(x + (i % 4) * 5, z + (i / 4) * 4)
				low = mini(low, h)
				high = maxi(high, h)
			if high - low <= best or high - low < 4:
				continue
			var plan := sim.buildings.plan_field(&"vineyard", FieldPlan.rect_cells(Rect2i(x, z, 17, 13), size))
			if plan.cells.size() < 200:
				continue
			best = high - low
			cells = plan.cells
			o = Vector2i(x, z)
	print("steps up and down ", best, " sunny ", sim.gifts.sunny(def, cells))
	var middle := sim.region.index(o.x + 8, o.y + 6)
	_clear_around(game, middle, 20.0)
	if part.ends_with("_ui"):
		_hour(sim, 11)
		game.build_bar.open(3)
		_look(game, middle, 30.0, 30.0)
		await _frames(20)
		_save(out, "cards")
		game.field_tool.start(&"vineyard")
		game.field_tool.draw_stroke([o, o + Vector2i(16, 12)] as Array[Vector2i])
		await _frames(20)
		_save(out, "drawing")
		game.field_tool.cancel()
	var b: Building = sim.buildings.buildings[sim.buildings.place_field(&"vineyard", cells, &"")]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	await _frames(3)
	var node: VineNode = game.buildings_view.field(b.id)
	print("vines ", node.crop.size(), " hut ", node.hut_at)
	if part.ends_with("_look"):
		b.wanted_workers = 0
		for goal: Array in [["shoots", 26.0, 0.4], ["bloom", 30.6, 0.4], ["ripe", 36.2, 0.621], ["half", 36.6, 0.72], ["gold", 39.5, 0.2], ["winter", 45.0, 0.2]]:
			sim.tick = roundi((goal[1] as float) * GameCalendar.MINUTES_PER_DAY)
			sim.tick += 660 - sim.calendar.minute_of_day(sim.tick)
			b.harvested = true
			Farming.put(b, def, goal[2], sim.tick)
			if goal[2] == 0.4:
				b.sown_tick = 24 * GameCalendar.MINUTES_PER_DAY
			_look(game, middle, 30.0, 21.0)
			await _frames(40)
			_save(out, "a_" + goal[0])
			if goal[0] in ["ripe", "half"]:
				_look(game, middle, 170.0, 12.0)
				await _frames(20)
				_save(out, "b_" + goal[0])
				if node.hut_at.x >= 0:
					_look(game, sim.region.index(node.hut_at.x + 1, node.hut_at.y + 1), 60.0, 9.0)
					await _frames(20)
					_save(out, "hut_" + goal[0])
		return
	b.wanted_workers = 2
	b.harvested = true
	sim.tick = 36 * GameCalendar.MINUTES_PER_DAY
	if part.ends_with("_ui"):
		_hour(sim, 11)
		game.build_tool.selected.emit(b.id)
		for goal: Array in [["grows", 0.4], ["picking", 0.7]]:
			Farming.put(b, def, goal[1], sim.tick)
			await _frames(20)
			_save(out, "panel_" + goal[0])
		return
	_hour(sim, 6)
	_hour(sim, 9)
	for k: int in 900:
		Farming.put(b, def, 0.7, sim.tick)
		var who := sim.workforce.workers_of(b.id)
		var minute := sim.calendar.minute_of_day(sim.tick)
		if who.size() >= 2 and who.all(func(c: Citizen) -> bool: return c.walk == null and c.act == Citizen.Act.WORK) and minute > 500 and minute < 1000:
			break
		sim.step()
	game.runner.clock.set_paused(true)
	var workers := sim.workforce.workers_of(b.id)
	for does: StringName in [&"gather", &"nibble", &"hod_walk", &"tip", &"carry", &"snip"]:
		var from := 0.4 if does == &"snip" else 0.87 if does == &"carry" else 0.66
		for i: int in 1500:
			if does == &"snip":
				node.now = i * 7.0
			else:
				Farming.put(b, def, from + i * 0.0001, sim.tick)
			node.grow(sim.farming.progress(b, def), 0)
			var j := node.job(game.citizens_view._station.get(workers[0].id, 0), from + i * 0.0001, 7)
			if j.does == does and (j.step > 0.25 or does == &"snip" or does == &"gather"):
				print(does, " at ", j.at, " step ", j.step)
				_look_near(game, Vector3(j.at.x, j.at.y + 0.9, j.at.z), rad_to_deg(j.at.w) + 60.0, 5.5)
				game.citizens_view._process(0.0)
				_arrive(game)
				await _frames(16)
				_save(out, "work_" + does)
				break


## The spice garden through the year (_look, _small), at work (_work), the interface (_ui).
func _spice_garden(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.gifts.fertile = &"spices"
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	sim.stockpile.add(&"bread", 900)
	var size := sim.region.size
	var def: BuildingDef = sim.building_defs[&"spice_garden"]
	var cells := PackedInt32Array()
	var o := Vector2i.ZERO
	var wide := Vector2i(9, 9) if part.ends_with("_small") else Vector2i(15, 13)
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	for i: int in 900:
		var at := camp + Vector2i((i % 30 - 15) * 4, (i / 30 - 15) * 4)
		var plan := sim.buildings.plan_field(&"spice_garden", FieldPlan.rect_cells(Rect2i(at, wide), size))
		if plan.cells.size() > cells.size():
			cells = plan.cells
			o = at
	var middle := sim.region.index(o.x + wide.x / 2, o.y + wide.y / 2)
	_clear_around(game, middle, 18.0)
	if part.ends_with("_ui"):
		_hour(sim, 11)
		game.build_bar.open(3)
		_look(game, middle, 30.0, 30.0)
		await _frames(20)
		_save(out, "cards")
		game.field_tool.start(&"spice_garden")
		game.field_tool.draw_stroke([o, o + wide - Vector2i.ONE] as Array[Vector2i])
		await _frames(20)
		_save(out, "drawing")
		game.field_tool.cancel()
	var b: Building = sim.buildings.buildings[sim.buildings.place_field(&"spice_garden", cells, &"")]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	await _frames(3)
	var node: SpiceNode = game.buildings_view.field(b.id)
	print("triangles spice plants ", node.crop.size(), " pond ", node.pond, " ", node.keep_off)
	b.wanted_workers = 0
	b.harvested = true
	if part.ends_with("_look") or part.ends_with("_small") or part.ends_with("_snow"):
		for goal: Array in ([["winter", 21.0, 0.3]] if part.ends_with("_snow") else [["ripe", 9.0, 0.6]] if part.ends_with("_small") else [["green", 6.5, 0.3], ["ripe", 9.0, 0.6]]):
			sim.tick = roundi((goal[1] as float) * GameCalendar.MINUTES_PER_DAY)
			sim.tick += 660 - sim.calendar.minute_of_day(sim.tick)
			Farming.put(b, def, goal[2], sim.tick)
			b.sown_tick = sim.tick - 3 * GameCalendar.MINUTES_PER_DAY
			_look(game, middle, 30.0, 17.0)
			await _frames(45)
			_save(out, "a_" + goal[0])
			if goal[0] == "ripe":
				_look(game, middle, 150.0, 8.0)
				await _frames(20)
				_save(out, "b_" + goal[0])
				_look(game, middle, 30.0, 70.0)
				await _frames(20)
				_save(out, "c_" + goal[0])
		return
	b.wanted_workers = 2
	b.harvests = 1
	sim.tick = 10 * GameCalendar.MINUTES_PER_DAY
	b.sown_tick = 5 * GameCalendar.MINUTES_PER_DAY
	if part.ends_with("_ui"):
		_hour(sim, 11)
		game.build_tool.selected.emit(b.id)
		for goal: Array in [["grows", 0.4], ["picking", 0.7]]:
			Farming.put(b, def, goal[1], sim.tick)
			await _frames(20)
			_save(out, "panel_" + goal[0])
		return
	_hour(sim, 6)
	_hour(sim, 9)
	for k: int in 900:
		Farming.put(b, def, 0.7, sim.tick)
		var who := sim.workforce.workers_of(b.id)
		var minute := sim.calendar.minute_of_day(sim.tick)
		if who.size() >= 2 and who.all(func(c: Citizen) -> bool: return c.walk == null and c.act == Citizen.Act.WORK) and minute > 500 and minute < 1000:
			break
		sim.step()
	game.runner.clock.set_paused(true)
	var workers := sim.workforce.workers_of(b.id)
	for does: StringName in [&"pick_low", &"pick_high", &"pull", &"carry"]:
		var from := 0.87 if does == &"carry" else 0.64
		for i: int in 1500:
			Farming.put(b, def, from + i * 0.0001, sim.tick)
			node.grow(sim.farming.progress(b, def), 0)
			var j := node.job(game.citizens_view._station.get(workers[0].id, 0), from + i * 0.0001, 7)
			if j.does == does and j.step > (0.7 if does == &"pull" else 0.3):
				_look_near(game, Vector3(j.at.x, j.at.y + 0.8, j.at.z), rad_to_deg(j.at.w) + 60.0, 6.0)
				game.citizens_view._process(0.0)
				_arrive(game)
				await _frames(20)
				_save(out, "work_" + does)
				break
	Farming.put(b, def, 0.7, sim.tick)
	_look(game, middle, 30.0, 14.0)
	await _frames(20)
	_save(out, "work_wide")


## The drying house: from all sides, being built, open, and at work by both recipes.
func _spice_house(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.gifts.fertile = &"spices"
	sim.setup.free_building = true
	sim.population.add_settlers(3, 0)
	sim.stockpile.add(&"bread", 90)
	if part.ends_with("_snow"):
		sim.tick += 20 * GameCalendar.MINUTES_PER_DAY
	var id := SpiceHouseModels.HOUSE
	var size := sim.region.size
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var o := Vector2i.ZERO
	for i: int in 900:
		var at := camp + Vector2i((i % 30 - 15) * 3, (i / 30 - 15) * 3)
		if o == Vector2i.ZERO and sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE:
			o = at
	var b: Building = sim.buildings.buildings[sim.buildings.place(id, o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * int(b.middle().y) + int(b.middle().x)
	_clear_around(game, middle, 14.0)
	_hour(sim, 10)
	if part.ends_with("_site"):
		for p: float in [0.05, 0.3, 0.45, 0.6, 0.75, 0.93]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 335.0, 24.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	_hour(sim, 9)
	b.input[&"fresh_spices"] = 20
	b.output[&"spices"] = 9
	b.output[&"sachets"] = 12
	if part.ends_with("_look") or part.ends_with("_snow"):
		for yaw: float in ([335.0] if part.ends_with("_snow") else [335.0, 25.0, 90.0, 180.0]):
			_look(game, middle, yaw, 24.0)
			await _frames(40 if part.ends_with("_snow") else 12)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, middle, 335.0, 60.0)
		await _frames(10)
		_save(out, "far")
		return
	if part.ends_with("_open"):
		game.build_tool.selected.emit(b.id)
		_look(game, middle, 335.0, 14.0)
		await _frames(30)
		_save(out, "open")
		return
	var def: BuildingDef = sim.building_defs[id]
	for i: int in 400:
		sim.step()
		b.input[&"fresh_spices"] = 20
		var who := sim.workforce.workers_of(b.id)
		if who.size() > 1 and who.all(func(c: Citizen) -> bool: return c.act == Citizen.Act.WORK and c.walk == null) and b.status == ProductionSystem.Status.WORKING:
			break
	game.runner.clock.set_paused(true)
	b.cycle_active = true
	b.input[&"fresh_spices"] = 20
	b.input[&"wool"] = 3
	b.output[&"spices"] = 9
	b.output[&"sachets"] = 12
	var bags := part.ends_with("_bags")
	b.recipe = int(bags)
	for goal: float in ([0.3] if bags else [0.15, 0.5, 0.78, 0.87, 0.915]):
		b.work = roundi(goal * ProductionSystem.cycle_work(b, def))
		for one: int in 2:
			if one == 1 and goal in [0.5, 0.78, 0.915]:
				continue
			var at := SpiceWork.place(one, goal, bags)
			_look_at(game, b, Vector3(at.x, 0.9, at.y), -28.0 if one == 0 else 30.0, 5.5)
			game.citizens_view._process(0.0)
			_arrive(game)
			await _frames(20)
			_save(out, "work_%d_%d" % [roundi(goal * 100.0), one])
	b.work = roundi(0.6 * ProductionSystem.cycle_work(b, def))
	_look(game, middle, 340.0, 14.0)
	await _frames(40)
	_save(out, "work_wide")


func _woad_field(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	sim.stockpile.add(&"bread", 900)
	var size := sim.region.size
	var def: BuildingDef = sim.building_defs[&"woad_field"]
	var cells := PackedInt32Array()
	var o := Vector2i.ZERO
	var wide := Vector2i(9, 9) if part.ends_with("_small") else Vector2i(15, 13)
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	for i: int in 900:
		var at := camp + Vector2i((i % 30 - 15) * 4, (i / 30 - 15) * 4)
		var plan := sim.buildings.plan_field(&"woad_field", FieldPlan.rect_cells(Rect2i(at, wide), size))
		if plan.cells.size() > cells.size():
			cells = plan.cells
			o = at
	var middle := sim.region.index(o.x + wide.x / 2, o.y + wide.y / 2)
	_clear_around(game, middle, 18.0)
	if part.ends_with("_ui"):
		_hour(sim, 11)
		_look(game, middle, 30.0, 30.0)
		for g: int in [6, 3]:
			game.build_bar.open(g)
			await _frames(20)
			_save(out, "cards_%d" % g)
		game.field_tool.start(&"woad_field")
		game.field_tool.draw_stroke([o, o + wide - Vector2i.ONE] as Array[Vector2i])
		await _frames(20)
		_save(out, "drawing")
		game.field_tool.cancel()
	var b: Building = sim.buildings.buildings[sim.buildings.place_field(&"woad_field", cells, &"")]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	await _frames(3)
	var node: WoadNode = game.buildings_view.field(b.id)
	print("triangles woad plants ", node.crop.size())
	b.wanted_workers = 0
	b.harvested = true
	if part.ends_with("_look") or part.ends_with("_small") or part.ends_with("_snow"):
		for goal: Array in ([["winter", 21.0, 0.3]] if part.ends_with("_snow") else [["ripe", 9.0, 0.6]] if part.ends_with("_small") else [["green", 6.5, 0.3], ["ripe", 9.0, 0.6]]):
			sim.tick = roundi((goal[1] as float) * GameCalendar.MINUTES_PER_DAY)
			sim.tick += 660 - sim.calendar.minute_of_day(sim.tick)
			Farming.put(b, def, goal[2], sim.tick)
			b.sown_tick = sim.tick - 3 * GameCalendar.MINUTES_PER_DAY
			_look(game, middle, 30.0, 17.0)
			await _frames(45)
			_save(out, "a_" + goal[0])
			if goal[0] == "ripe":
				_look(game, middle, 150.0, 8.0)
				await _frames(20)
				_save(out, "b_" + goal[0])
				_look(game, middle, 30.0, 70.0)
				await _frames(20)
				_save(out, "c_" + goal[0])
		return
	b.wanted_workers = 2
	b.harvests = 1
	sim.tick = 10 * GameCalendar.MINUTES_PER_DAY
	b.sown_tick = 5 * GameCalendar.MINUTES_PER_DAY
	if part.ends_with("_ui"):
		_hour(sim, 11)
		game.build_tool.selected.emit(b.id)
		for goal: Array in [["grows", 0.4], ["picking", 0.7]]:
			Farming.put(b, def, goal[1], sim.tick)
			await _frames(20)
			_save(out, "panel_" + goal[0])
		return
	_hour(sim, 6)
	_hour(sim, 9)
	for k: int in 900:
		Farming.put(b, def, 0.7, sim.tick)
		var who := sim.workforce.workers_of(b.id)
		var minute := sim.calendar.minute_of_day(sim.tick)
		if who.size() >= 2 and who.all(func(c: Citizen) -> bool: return c.walk == null and c.act == Citizen.Act.WORK) and minute > 500 and minute < 1000:
			break
		sim.step()
	game.runner.clock.set_paused(true)
	var workers := sim.workforce.workers_of(b.id)
	for does: StringName in [&"pick_low", &"pick_high", &"pull", &"carry"]:
		var from := 0.87 if does == &"carry" else 0.64
		for i: int in 1500:
			Farming.put(b, def, from + i * 0.0001, sim.tick)
			node.grow(sim.farming.progress(b, def), 0)
			var j := node.job(game.citizens_view._station.get(workers[0].id, 0), from + i * 0.0001, 7)
			if j.does == does and j.step > (0.7 if does == &"pull" else 0.3):
				_look_near(game, Vector3(j.at.x, j.at.y + 0.8, j.at.z), rad_to_deg(j.at.w) + 60.0, 6.0)
				game.citizens_view._process(0.0)
				_arrive(game)
				await _frames(20)
				_save(out, "work_" + does)
				break
	Farming.put(b, def, 0.7, sim.tick)
	_look(game, middle, 30.0, 14.0)
	await _frames(20)
	_save(out, "work_wide")


## Sailors at every part of a new dress: on a cog (dress_work), a galleon (dress_work_big) or another (dress_work_<kind>).
var _dressed: StringName


func _dress_work(game: Node, out: String, big: bool, later: bool) -> void:
	var sim: Simulation = game.runner.simulation
	var job := sim.dressing
	var size := sim.region.size
	sim.fleet.boats.clear()
	sim.setup.free_building = true
	sim.population.add_settlers(3, 0)
	for dx: int in range(0, 62, 4):
		var x := roundi(size * 0.5) + dx
		var z := size - 1
		while z > 0 and sim.region.is_water(x, z):
			z -= 1
		var plan := sim.roads.plan(Vector2i(x, z - 1), Vector2i(x + (26 if big else 3), mini(z + (30 if big else 26), size - 2)), RoadSystem.Kind.QUAY_HIGH if big else RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.QUAY_HIGH if big else RoadSystem.Kind.PIER_LOW)
			break
	sim.stockpile.add_all({&"gold": 90, &"wool": 90, &"planks": 90, &"bread": 900} as Dictionary[StringName, int])
	var boat := sim.fleet.appear(_dressed if _dressed != &"" else &"galleon" if big else &"cog", "Pękata Berta")
	if boat == null:
		print("no pier for the ship")
		return
	for slot: StringName in ShipDress.SLOTS:
		boat.wish[slot] = ShipDress.OPTIONS[slot][1 if slot != &"figure" else 0]
	for i: int in 4000:
		sim.step()
		if job.since:
			break
	print("dressing ", job.ship, " plan ", job.plan)
	game.runner.clock.set_paused(true)
	for slot: StringName in ShipDress.SLOTS.slice(3) if later else ShipDress.SLOTS.slice(0, 3):
		for i: int in 900:
			var now: Array = job.at_work(boat.id, sim.tick)
			if now[0] == slot and now[1] > 0.45:
				break
			sim.step()
		await _frames(3)
		var node: FleetView.Ship3D = game.fleet_view.ship_node(boat.id)
		var at := Vector3(0, 1.5, 0)
		if slot != &"paint":
			at = (DressingWork.at_ship(node.look, slot)[0][0] as Transform3D).origin
		var there := node.hull.transform * at
		for k: int in 2:
			var turn: float = rad_to_deg(atan2(float(boat.out.x), float(boat.out.y))) + ([215.0, 40.0] if slot != &"carving" else [150.0, 250.0])[k]
			_look(game, sim.region.index(clampi(floori(there.x), 0, size - 1), clampi(floori(there.z), 0, size - 1)), turn, (18.0 if slot == &"paint" else 8.0))
			game.rig.target.y = there.y
			await _frames(10)
			_save(out, "%s_%d" % [slot, k])


## The ship workshop: a kind of ship on its stand in ten dresses (dress_stand_<kind>[_war]), the panel (dress_ui).
func _dresses(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var panel: ShipWorkshopPanel = game.workshop_panel
	_hour(sim, 11)
	for i: int in 5:
		var boat := Boat.new()
		boat.id = 70 + i
		boat.kind = [&"cutter", &"caravel", &"cog", &"brig", &"galleon"][i]
		boat.name = ["Mewa", "Pliszka", "Pękata Berta", "Jaskółka", "Złota Rybka"][i]
		boat.phase = Boat.Phase.AWAY
		boat.guns = 8 if part.ends_with("_war") else 0
		boat.sun = i == 2
		sim.fleet.boats[boat.id] = boat
	if part.begins_with("dress_work"):
		_dressed = part.trim_suffix("_late").trim_prefix("dress_work").trim_prefix("_big").trim_prefix("_")
		await _dress_work(game, out, part.contains("big"), part.ends_with("late"))
		return
	if part == "dress_ui":
		sim.stockpile.add_all({&"gold": 60, &"wool": 40, &"planks": 40} as Dictionary[StringName, int])
		for i: int in 6:
			panel.open(70 + [2, 4, 1, 3, 4, 0][i])
			panel.show_slot(ShipDress.SLOTS[i])
			for slot: StringName in ShipDress.SLOTS:
				if i > 0:
					panel.trying[slot] = ShipDress.OPTIONS[slot][(i * 2 + 1) % (ShipDress.OPTIONS[slot] as Array).size()]
			panel._try()
			panel._stand.look_at_slot(ShipDress.SLOTS[i], true)
			await _frames(6)
			_save(out, "ui_%d" % i)
		return
	var kind := StringName(part.trim_prefix("dress_stand_").trim_suffix("_war"))
	var stand := ShipStand.new()
	panel.get_parent().add_child(stand)
	stand.size = Vector2(640, 360)
	var one: Boat
	for b: Boat in sim.fleet.boats.values():
		if b.kind == kind:
			one = b
	if one == null:
		one = Boat.new()
		one.id = 77
		one.kind = kind
		one.name = "Lekka Ręka"
		one.add_key(0, Vector2.ZERO, 0.0)
		one.guns = sim.gunnery.guns_of(one) if part.ends_with("_war") or kind == &"gunboat" else 0
	for i: int in 11:
		var dress: Dictionary[StringName, StringName] = {}
		if i < 10:
			for slot: StringName in ShipDress.SLOTS:
				dress[slot] = ShipDress.OPTIONS[slot][i % (ShipDress.OPTIONS[slot] as Array).size()]
		stand.show_ship(one, dress)
		for slot: StringName in [&"", &"figure", &"lantern", &"carving", &"pennant"]:
			stand._yaw = 0.8 if i % 2 else 2.5
			stand.look_at_slot(slot, true)
			await _frames(3)
			stand.view.get_texture().get_image().save_png(out.path_join("%s_%02d.png" % [slot if slot != &"" else &"all", i]))


## What blue is good for: painted doors (blue_doors), coats in winter (blue_coats), sails (blue_sails) and their button (blue_ui).
func _blue(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.stockpile.add(&"bread", 900)
	sim.population.add_settlers(8, 0)
	var map := sim.region
	var size := map.size
	if part == "blue_sails" or part == "blue_ui":
		var shape := RegionShape.of(map)
		var x := roundi(shape.bay_x)
		var z := roundi(shape.coast_z(x)) + 26
		var i := 0
		for kind: StringName in [&"cutter", &"caravel", &"cog", &"brig", &"galleon"]:
			var boat := Boat.new()
			boat.id = 70 + i
			boat.kind = kind
			boat.name = ["Mewa", "Pliszka", "Pękata Berta", "Jaskółka", "Złota Rybka"][i]
			var at := Vector2(x - 34 + i * 16, z + 6 * (i % 2) + i * 2)
			boat.add_key(0.0, at, 0.0)
			boat.place = Vector3i(roundi(at.x * 100), roundi(at.y * 100), 0)
			boat.has_place = true
			boat.phase = Boat.Phase.MOORED
			boat.out = Vector2i(0, 1)
			boat.blue_sails = part == "blue_sails"
			sim.fleet.boats[boat.id] = boat
			i += 1
		sim.fleet.refresh()
		_hour(sim, 11)
		if part == "blue_ui":
			sim.stockpile.add_all({&"blue_cloth": 7, &"amber": 9} as Dictionary[StringName, int])
			sim.amber.found = 9
			game.trade_panel.open()
			game.trade_panel.choose(&"blue_cloth")
			await _frames(30)
			_save(out, "panel")
			return
		_look(game, map.index(x - 2, z + 6), 130.0, 60.0)
		await _frames(20)
		_save(out, "furled")
		game.fleet_view.set_process(false)
		for id: int in game.fleet_view._nodes:
			(game.fleet_view._nodes[id].rig as ShipRig).pose(1.0, 0.25)
		await _frames(5)
		_save(out, "set")
		for k: int in 5:
			_look(game, map.index(x - 34 + k * 16, z + 6 * (k % 2) + k * 2), 120.0, [16.0, 24.0, 24.0, 32.0, 40.0][k])
			game.rig.target.y += [3.0, 5.0, 5.0, 8.0, 9.0][k]
			await _frames(4)
			_save(out, "ship_%d" % k)
		return
	if part == "blue_coats":
		sim.tick += 20 * GameCalendar.MINUTES_PER_DAY
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var last := 0
	for id: StringName in [&"house_small", &"house_medium", &"house_large", &"town_house"]:
		for i: int in 900:
			var at := camp + Vector2i((i % 30 - 15) * 3, (i / 30 - 15) * 3)
			if sim.buildings.check(id, at, 0) != BuildingSystem.Problem.NONE:
				continue
			var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, 0)]
			_done_at_once(sim, b)
			sim.comforts.painted[b.id] = true
			last = b.id
			if part == "blue_doors":
				var middle := size * int(b.middle().y) + int(b.middle().x)
				_clear_around(game, middle, 14.0)
				_hour(sim, 11)
				_look(game, middle, 335.0, 15.0)
				await _frames(20)
				_save(out, "doors_" + id)
			break
	if part == "blue_doors":
		game.build_tool.selected.emit(last)
		await _frames(20)
		_save(out, "panel")
		return
	_hour(sim, 11)
	for c: Citizen in sim.population.citizens.values():
		c.coat_until = sim.tick + 40 * GameCalendar.MINUTES_PER_DAY
		c.coat_blue = c.id % 3 != 0
	game.runner.clock.set_paused(true)
	_look(game, sim.routine.camp(), 335.0, 20.0)
	await _frames(40)
	_save(out, "coats")
	var seen := 0
	for c: Citizen in sim.population.citizens.values():
		if c.stage != Citizen.Stage.CHILD and c.coat_blue and game.citizens_view.heads.has(c.id) and seen < 3 and c.walk:
			seen += 1
			var at: Vector3 = game.citizens_view.heads[c.id]
			_look_near(game, at - Vector3(0, 0.8, 0), 40.0 * seen, 6.5)
			await _frames(15)
			_save(out, "coat_%d" % seen)


## The dye house: from all sides, being built, open, and at work by both recipes.
func _dye_house(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	sim.population.add_settlers(3, 0)
	sim.stockpile.add(&"bread", 90)
	if part.ends_with("_snow"):
		sim.tick += 20 * GameCalendar.MINUTES_PER_DAY
	var id := DyeHouseModels.HOUSE
	var size := sim.region.size
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var o := Vector2i.ZERO
	for i: int in 900:
		var at := camp + Vector2i((i % 30 - 15) * 3, (i / 30 - 15) * 3)
		if o == Vector2i.ZERO and sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE:
			o = at
	var b: Building = sim.buildings.buildings[sim.buildings.place(id, o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * int(b.middle().y) + int(b.middle().x)
	_clear_around(game, middle, 14.0)
	_hour(sim, 10)
	if part.ends_with("_site"):
		for p: float in [0.05, 0.3, 0.45, 0.6, 0.75, 0.93]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 335.0, 24.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	_hour(sim, 9)
	b.input[&"woad"] = 20
	b.output[&"blue_dye"] = 9
	b.output[&"blue_cloth"] = 12
	if part.ends_with("_look") or part.ends_with("_snow"):
		for yaw: float in ([335.0] if part.ends_with("_snow") else [335.0, 25.0, 90.0, 180.0]):
			_look(game, middle, yaw, 24.0)
			await _frames(40 if part.ends_with("_snow") else 12)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, middle, 335.0, 60.0)
		await _frames(10)
		_save(out, "far")
		return
	if part.ends_with("_open"):
		game.build_tool.selected.emit(b.id)
		_look(game, middle, 335.0, 14.0)
		await _frames(30)
		_save(out, "open")
		return
	var def: BuildingDef = sim.building_defs[id]
	for i: int in 400:
		sim.step()
		b.input[&"woad"] = 20
		var who := sim.workforce.workers_of(b.id)
		if who.size() > 1 and who.all(func(c: Citizen) -> bool: return c.act == Citizen.Act.WORK and c.walk == null) and b.status == ProductionSystem.Status.WORKING:
			break
	game.runner.clock.set_paused(true)
	b.cycle_active = true
	b.input[&"woad"] = 20
	b.input[&"wool"] = 3
	b.output[&"blue_dye"] = 9
	b.output[&"blue_cloth"] = 12
	var cloth := part.ends_with("_cloth")
	b.recipe = int(cloth)
	for goal: float in ([0.38, 0.44, 0.52, 0.57, 0.95] if cloth else [0.15, 0.5, 0.78, 0.95]):
		b.work = roundi(goal * ProductionSystem.cycle_work(b, def))
		for one: int in 2:
			if one == 1 and goal not in [0.15, 0.7]:
				continue
			var at := DyeWork.place(one, goal, cloth)
			_look_at(game, b, Vector3(at.x, 0.9, at.y), -28.0 if one == 0 else 30.0, 5.5)
			game.citizens_view._process(0.0)
			_arrive(game)
			await _frames(20)
			_save(out, "work_%d_%d" % [roundi(goal * 100.0), one])
	b.work = roundi(0.6 * ProductionSystem.cycle_work(b, def))
	_look(game, middle, 340.0, 14.0)
	await _frames(40)
	_save(out, "work_wide")



## An olive grove through the years (_look), at work (_work), the interface (_ui).
func _olives(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.gifts.fertile = &"olives"
	sim.setup.free_building = true
	sim.population.add_settlers(8, 0)
	sim.stockpile.add(&"bread", 900)
	var size := sim.region.size
	var def: BuildingDef = sim.building_defs[&"olive_grove"]
	var cells := PackedInt32Array()
	var o := Vector2i.ZERO
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	for i: int in 900:
		var at := camp + Vector2i((i % 30 - 15) * 4, (i / 30 - 15) * 4)
		var plan := sim.buildings.plan_field(&"olive_grove", FieldPlan.rect_cells(Rect2i(at.x, at.y, 17, 13), size))
		if plan.cells.size() > cells.size():
			cells = plan.cells
			o = at
	var middle := sim.region.index(o.x + 8, o.y + 6)
	_clear_around(game, middle, 20.0)
	if part.ends_with("_ui"):
		_hour(sim, 11)
		game.build_bar.open(3)
		_look(game, middle, 30.0, 30.0)
		await _frames(20)
		_save(out, "cards")
		game.field_tool.start(&"olive_grove")
		game.field_tool.draw_stroke([o, o + Vector2i(16, 12)] as Array[Vector2i])
		await _frames(20)
		_save(out, "drawing")
		game.field_tool.cancel()
	var b: Building = sim.buildings.buildings[sim.buildings.place_field(&"olive_grove", cells, &"")]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	await _frames(3)
	var node: OliveNode = game.buildings_view.field(b.id)
	print("olive trees ", node.crop.size())
	b.wanted_workers = 0
	if part.ends_with("_look"):
		for goal: Array in [["young", 6.0, 0.4, 0], ["bloom", 28.8, 0.4, 1], ["green", 33.0, 0.4, 1], ["ripe", 39.0, 0.4, 1], ["half", 40.2, 0.72, 6], ["old", 40.0, 0.4, 6], ["winter", 45.0, 0.4, 6]]:
			sim.tick = roundi((goal[1] as float) * GameCalendar.MINUTES_PER_DAY)
			sim.tick += 660 - sim.calendar.minute_of_day(sim.tick)
			b.harvests = goal[3]
			b.harvested = b.harvests > 0
			Farming.put(b, def, goal[2], sim.tick)
			b.sown_tick = (41 if goal[0] == "winter" else 17 if b.harvested else 1) * GameCalendar.MINUTES_PER_DAY
			_look(game, middle, 30.0, 21.0)
			await _frames(45)
			_save(out, "a_" + goal[0])
			if goal[0] in ["ripe", "old", "half"]:
				_look(game, middle, 170.0, 9.0)
				await _frames(20)
				_save(out, "b_" + goal[0])
		return
	b.wanted_workers = 2
	b.harvested = true
	b.harvests = 6
	sim.tick = 40 * GameCalendar.MINUTES_PER_DAY
	b.sown_tick = 17 * GameCalendar.MINUTES_PER_DAY
	if part.ends_with("_ui"):
		_hour(sim, 11)
		game.build_tool.selected.emit(b.id)
		for goal: Array in [["grows", 0.4], ["picking", 0.7]]:
			Farming.put(b, def, goal[1], sim.tick)
			await _frames(20)
			_save(out, "panel_" + goal[0])
		return
	_hour(sim, 6)
	_hour(sim, 9)
	for k: int in 900:
		Farming.put(b, def, 0.7, sim.tick)
		var who := sim.workforce.workers_of(b.id)
		var minute := sim.calendar.minute_of_day(sim.tick)
		if who.size() >= 2 and who.all(func(c: Citizen) -> bool: return c.walk == null and c.act == Citizen.Act.WORK) and minute > 500 and minute < 1000:
			break
		sim.step()
	game.runner.clock.set_paused(true)
	var workers := sim.workforce.workers_of(b.id)
	for does: StringName in [&"sheet_walk", &"comb", &"haul", &"bundle_walk", &"empty", &"carry", &"listen"]:
		var from := 0.4 if does == &"listen" else 0.87 if does == &"carry" else 0.66
		for i: int in 1500:
			if does == &"listen":
				node.now = i * 7.0
			else:
				Farming.put(b, def, from + i * 0.0001, sim.tick)
			node.grow(sim.farming.progress(b, def), 0)
			var j := node.job(game.citizens_view._station.get(workers[0].id, 0), from + i * 0.0001, 7)
			if j.does == does and (j.step > 0.35 or does == &"listen"):
				print(does, " at ", j.at, " step ", j.step)
				_look_near(game, Vector3(j.at.x, j.at.y + 1.0, j.at.z), rad_to_deg(j.at.w) + 100.0, 6.5)
				game.citizens_view._process(0.0)
				_arrive(game)
				await _frames(16)
				_save(out, "work_" + does)
				break
	Farming.put(b, def, 0.7, sim.tick)
	_look(game, middle, 30.0, 16.0)
	await _frames(20)
	_save(out, "work_wide")


## The hot spring in the wild (summer, snow), and the bathhouse over it: from all sides, being built, open, its keepers and guests.
func _bath(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	sim.setup.free_building = true
	var m := sim.spring.middle()
	var size := sim.region.size
	var cell := size * int(m.y) + int(m.x)
	print("triangles spring ", sim.spring.origin, " camp ", sim.routine.camp() % size, " ", sim.routine.camp() / size)
	if part.begins_with("bath_wild"):
		if part.ends_with("_snow"):
			sim.tick += 19 * GameCalendar.MINUTES_PER_DAY
		_hour(sim, 10)
		for how: Vector2 in [Vector2(335, 11), Vector2(200, 13), Vector2(335, 30), Vector2(20, 90)]:
			_look(game, cell, how.x, how.y)
			await _frames(60 if how.y < 12 else 14)
			_save(out, "wild_%d_%d" % [how.x, how.y])
		return
	if part.ends_with("_place"):
		_hour(sim, 10)
		sim.stockpile.add(&"stone", 300)
		game.build_tool.start(&"bathhouse")
		await _frames(40)
		_save(out, "place")
		game.build_tool.rotate_building()
		await _frames(10)
		_save(out, "place_turned")
		game.build_tool.cancel()
		game.build_bar.open(1)
		await _frames(30)
		_save(out, "card")
		game.build_bar.open(game.build_bar.group)
		game.rig.distance = 420.0
		await _frames(240)
		_save(out, "chart")
		return
	sim.population.add_settlers(5 if part.ends_with("_work") else 9, 1)
	for c: Citizen in sim.population.citizens.values():
		if c.stage == Citizen.Stage.CHILD:
			c.birth_tick = sim.tick - 3 * GameCalendar.MINUTES_PER_DAY
	sim.stockpile.add(&"bread", 90)
	var def: BuildingDef = sim.building_defs[&"bathhouse"]
	var b: Building = null
	for way: int in 8:
		var at := sim.spring.origin_for(def, way % 4, way > 3)
		if b == null and sim.buildings.check(def.id, at, way % 4, way > 3) == BuildingSystem.Problem.NONE:
			b = sim.buildings.buildings[sim.buildings.place(def.id, at, way % 4, way > 3)]
	sim.scheduler.cancel(b.finish_event)
	var turn := rad_to_deg(BuildingModels.place(b).basis.get_euler().y) + (180.0 if false else 0.0)
	var middle := size * int(b.middle().y) + int(b.middle().x)
	_clear_around(game, middle, 13.0)
	_hour(sim, 10)
	if part.ends_with("_site"):
		for p: float in [0.05, 0.2, 0.4, 0.6, 0.78, 0.93]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, turn + 335.0, 19.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	if part.ends_with("_look"):
		for how: Vector2 in [Vector2(335, 18), Vector2(25, 18), Vector2(90, 18), Vector2(200, 18), Vector2(335, 62)]:
			_look(game, middle, turn + how.x, how.y)
			await _frames(20)
			_save(out, "around_%d_%d" % [roundi(how.x), roundi(how.y)])
		return
	b.input[&"soap"] = 3
	if part.ends_with("_open"):
		game.build_tool.selected.emit(b.id)
		_look(game, middle, turn + 335.0, 16.0)
		await _frames(30)
		_save(out, "open")
		return
	if part.ends_with("_snow"):
		sim.tick += 19 * GameCalendar.MINUTES_PER_DAY
	_hour(sim, 14)
	for i: int in 600:
		sim.step()
		if sim.tavern.attended(b) and sim.workforce.workers_of(b.id).size() > 1:
			break
	if part.ends_with("_work"):
		game.runner.clock.set_paused(true)
		for one: int in 2:
			for goal: float in [0.12, 0.52, 0.8]:
				game.bath._seconds = goal * (BathWork.ROUND_2 if one else BathWork.ROUND)
				game.citizens_view._seconds = game.bath._seconds
				var at := BathWork.place(one, game.bath._seconds, false)
				_look_at(game, b, Vector3(at.x, 1.4, at.y), -20.0, 6.0)
				game.citizens_view._process(0.0)
				_arrive(game)
				await _frames(20)
				_save(out, "work_%d_%d" % [one, roundi(goal * 100.0)])
		return
	while sim.calendar.minute_of_day(sim.tick) < 19 * 60 + 25 or sim.bath.company() < sim.bath.guests.size() and sim.calendar.minute_of_day(sim.tick) < 20 * 60 + 50:
		sim.step()
	game.runner.clock.set_paused(true)
	for id: int in sim.bath.guests:
		var c: Citizen = sim.population.citizens[id]
		print("triangles ", id, " act ", Citizen.Act.keys()[c.act], " until ", c.until_tick - sim.tick, " walk ", c.walk != null)
	print("triangles guests ", sim.bath.guests, " there ", sim.bath.company(), " people ", sim.population.citizens.size(), " storm ", sim.weather.stormy(), " feast ", sim.feast.soon(), " workers ", b.workers)
	await _frames(20)
	_arrive(game)
	game.bath._since.clear()
	for id: int in sim.bath.guests:
		game.bath._since[id] = sim.tick - 16.0
	if part.ends_with("_panel"):  # what the building says
		_look_at(game, b, Vector3(0, 0.8, 1.5), -25.0, 15.0)
		game.build_tool.selected.emit(b.id)
		await _frames(20)
		_save(out, "panel")
		return
	for how: Array in [["wide", Vector3(-0.5, 0.8, 1.5), -25.0, 15.0], ["pool", Vector3(-3.3, 0.8, 3.0), -25.0, 8.0], ["edge", Vector3(-1.2, 1.0, 1.3), -100.0, 5.5], ["toe", Vector3(-3.4, 1.2, 4.6), 105.0, 5.5], ["back", Vector3(-3.6, 0.9, 2.4), 60.0, 7.0]]:
		_look_at(game, b, how[1], how[2], how[3])
		game.bath._seconds = 3.8
		game.citizens_view._process(0.0)
		_arrive(game)
		await _frames(24)
		_save(out, "guests_" + how[0])


## The press house: from all sides, being built, open, and at work by both recipes.
func _wine(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var oil := part.begins_with("oil_")
	var id: StringName = &"oil_mill" if oil else &"winery"
	var takes: StringName = &"olives" if oil else &"grapes"
	var gives: StringName = &"oil" if oil else &"wine"
	sim.gifts.fertile = takes
	sim.setup.free_building = true
	sim.population.add_settlers(3, 0)
	sim.stockpile.add(&"bread", 90)
	var size := sim.region.size
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var o := Vector2i.ZERO
	for r: int in range(0, 60, 3):
		for x: int in range(-r, r + 1, 3):
			for z: int in range(-r, r + 1, 3 if absi(x) == r else maxi(r * 2, 1)):
				var at := camp + Vector2i(x, z)
				if o == Vector2i.ZERO and sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE:
					o = at
		if o != Vector2i.ZERO:
			break
	var b: Building = sim.buildings.buildings[sim.buildings.place(id, o, 0)]
	sim.scheduler.cancel(b.finish_event)
	var middle := size * int(b.middle().y) + int(b.middle().x)
	_clear_around(game, middle, 14.0)
	_hour(sim, 10)
	if part.ends_with("_site"):
		for p: float in [0.1, 0.3, 0.45, 0.6, 0.75, 0.93]:
			b.started_tick = sim.tick - roundi(p * 1000.0)
			b.finish_tick = b.started_tick + 1000
			game.buildings_view._refresh(b.id)
			_look(game, middle, 335.0, 17.0)
			await _frames(10)
			_save(out, "site_%d" % roundi(p * 100.0))
		return
	sim.buildings._on_finished({"data": {"id": b.id}})
	game.citizens_view._stations_old = true
	_hour(sim, 9)
	b.input[takes] = 20
	b.output[gives] = 9
	if part.ends_with("_look"):
		for yaw: float in [335.0, 25.0, 70.0, 180.0]:
			_look(game, middle, yaw, 16.0)
			await _frames(12)
			_save(out, "around_%d" % roundi(yaw))
		_look(game, middle, 335.0, 60.0)
		await _frames(10)
		_save(out, "far")
		return
	if part.ends_with("_open"):
		game.build_tool.selected.emit(b.id)
		_look(game, middle, 335.0, 14.0)
		await _frames(30)
		_save(out, "open")
		return
	var def: BuildingDef = sim.building_defs[id]
	for i: int in 400:
		sim.step()
		b.input[takes] = 20
		var who := sim.workforce.workers_of(b.id)
		if who.size() > 1 and who.all(func(c: Citizen) -> bool: return c.act == Citizen.Act.WORK and c.walk == null) and b.status == ProductionSystem.Status.WORKING:
			break
	game.runner.clock.set_paused(true)
	b.cycle_active = true
	b.input[takes] = 20
	b.output[gives] = 9
	var raisins := part in ["wine_raisins", "oil_soap"]
	b.recipe = int(raisins)
	if raisins:
		b.output[&"soap" if oil else &"raisins"] = 17 if oil else 8
		if oil:
			b.input[&"olives"] = 12
			b.input[&"wood"] = 3
	for goal: float in ([0.05, 0.25, 0.7] if raisins else [0.05, 0.3, 0.6, 0.9] if oil else [0.03, 0.12, 0.3, 0.5, 0.7, 0.88]):
		b.work = roundi(goal * ProductionSystem.cycle_work(b, def))
		for one: int in 2:
			if not oil and one == 1 and goal in [0.03, 0.12, 0.7]:
				continue
			var at := OilWork.place(one, goal, raisins) if oil else WineWork.place(one, goal, raisins)
			_look_at(game, b, Vector3(at.x, 0.9, at.y), (75.0 if one == 0 else 100.0) if oil and not raisins and goal > 0.8 else -20.0 if one == 0 else 30.0, 6.0)
			game.citizens_view._process(0.0)
			_arrive(game)
			await _frames(20)
			_save(out, "work_%d_%d" % [roundi(goal * 100.0), one])
	b.work = roundi(0.35 * ProductionSystem.cycle_work(b, def))
	_look(game, middle, 340.0, 14.0)
	await _frames(40)
	_save(out, "work_wide")


func _look_near(game: Node, at: Vector3, yaw: float, distance: float) -> void:
	game.rig.target = at
	game.rig.yaw = deg_to_rad(yaw)
	game.rig.distance = distance
	game.rig.snap()
	game.rig.target.y = at.y
	game.rig._shown_target = game.rig.target
	game.rig._place()


## A warship: made in the big yard (war_yard, war_yard2, war_haul), at the pier, at sea, a broadside (war_fire); gal: a galleon.
func _war(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var map := sim.region
	var kind: StringName = &"galleon" if part.ends_with("_gal") else &"brig"
	part = part.trim_suffix("_gal")
	sim.setup.free_building = true
	sim.weather.forced = 0.0
	sim.population.add_settlers(10, 6)
	sim.stockpile.add_all({&"bread": 1900, &"wood": 300, &"planks": 700, &"iron": 200, &"fish": 60, &"cannon": 20, &"powder": 0} as Dictionary[StringName, int])
	var def: BuildingDef = sim.building_defs[&"big_shipyard"]
	var spot := ShoreFace.nearest(sim, def, Vector2i(roundi(map.size * 0.5), map.size - 40), 90)
	map.remove_trees_in(Rect2i(spot.x, spot.y, 40, 40).grow(12))
	game.region_view.rebuild_trees(PackedInt32Array(range(map.size * map.size)))
	var yard: Building = sim.buildings.buildings[sim.buildings.place(&"big_shipyard", Vector2i(spot.x, spot.y), spot.z)]
	var middle := ShoreFace.at(yard, 0.0, -1.0)
	var c := map.index(int(middle.x), int(middle.y))
	var yaw := yard.rotation * 90.0
	_done_at_once(sim, yard)
	yard.wanted_workers = 6
	sim.workforce.mark_changed()
	sim.privileges.granted.append_array([&"ship_plan", &"black_powder"] as Array[StringName])
	_big_quay(sim, yard, kind)
	var boat := Boat.new()
	boat.id = 1
	boat.kind = kind
	boat.name = "Postrach Śledzi"
	boat.phase = Boat.Phase.REST
	boat.yard = yard.id
	boat.add_key(sim.tick - 100, ShoreFace.at(yard, 0.0, 34.0), yaw + 180.0)
	sim.fleet.boats[1] = boat
	_hour(sim, 9)
	while boat.phase != Boat.Phase.MOORED:
		sim.step()
	if part.begins_with("war_yard") or part == "war_haul":
		sim.gunnery.order(yard.id, 1, true)
		while boat.phase != Boat.Phase.HAUL:
			sim.step()
		if part == "war_haul":
			for gone: float in [0.3, 0.75]:
				while sim.tick < lerpf(boat.start_tick(), boat.end_tick(), gone):
					sim.step()
				_arrive(game)
				_look(game, map.index(int(ShoreFace.at(yard, 2.0, 0.0).x), int(ShoreFace.at(yard, 2.0, 0.0).y)), yaw + 50.0, 44.0)
				await _frames(14)
				_save(out, "haul_%d" % roundi(gone * 100))
				var near := ShoreFace.at(yard, 5.0, -13.0)
				_look(game, map.index(int(near.x), int(near.y)), yaw + 38.0, 19.0)
				await _frames(14)
				_save(out, "capstan_%d" % roundi(gone * 100))
				_look(game, map.index(int(near.x), int(near.y)), yaw + 150.0, 19.0)
				await _frames(14)
				_save(out, "capstan_back_%d" % roundi(gone * 100))
			return
		while yard.order.waits:
			sim.step()
		yard.input[&"planks"] = 60
		yard.input[&"iron"] = 40
		yard.input[&"cannon"] = 12
		_hour(sim, 10)
		for k: int in 400:
			if sim.workforce.workers_of(yard.id).all(func(w: Citizen) -> bool: return w.walk == null and w.act == Citizen.Act.WORK):
				break
			sim.step()
		game.citizens_view.frozen = Vector2(0.2, 0.78)
		for goal: Array in {"war_yard": [[0, 0.75], [1, 0.52]], "war_yard2": [[2, 0.5], [3, 0.85]]}[part]:
			yard.order.stage = goal[0]
			yard.cycle_active = true
			yard.work = roundi(ProductionSystem.cycle_work(yard, def) * float(goal[1]))
			yard.status = ProductionSystem.Status.WORKING
			_arrive(game)
			_look(game, c, yaw + 38.0, 36.0)
			await _frames(14)
			_save(out, "stage_%d" % goal[0])
			var near := ShoreFace.at(yard, 3.0, -2.0)
			_look(game, map.index(int(near.x), int(near.y)), yaw + (-28.0 if goal[0] % 2 else 60.0), 17.0)
			await _frames(14)
			_save(out, "stage_%d_near" % goal[0])
		return
	if part == "war_ui":
		sim.stockpile.add(&"cannon", 8)
		game.build_tool.selected.emit(yard.id)
		await _frames(14)
		_save(out, "offer")
		sim.gunnery.order(yard.id, 1, true)
		await _frames(14)
		_save(out, "waits")
		return
	boat.guns = sim.gunnery.guns_of(boat)
	boat.powder = 3
	if part == "war_powder":
		boat.powder = 0
		sim.stockpile.add(&"powder", 6)
		for goal: int in [1, 2]:
			for i: int in 900:
				sim.step()
				if goal == 1 and boat.kegs == 1 and sim.stowing.hands.any(func(h: HullTarring.Hand) -> bool: return h.phase == HullTarring.Phase.BRING and h.walk.progress(sim.tick) > h.walk.cells.size() - 5) or goal == 2 and sim.stowing.since and sim.tick > sim.stowing.since + 3:
					break
			_arrive(game)
			_sail_look(game, boat, 280.0, 20.0)
			await _frames(14)
			_save(out, "powder_%d" % goal)
		return
	if part == "war_mend":
		await _mend(game, boat, out)
		return
	if part == "war_port":
		_hour(sim, 11)
		_arrive(game)
		for view: Array in [["wide", 60.0, 46.0], ["water", 100.0, 26.0], ["wall", 280.0, 26.0], ["near", 75.0, 13.0]]:
			_sail_look(game, boat, view[1], view[2])
			await _frames(14)
			_save(out, str(view[0]))
		return
	boat.cargo[&"stone"] = 40
	boat.leaving = true
	while boat.phase != Boat.Phase.VOYAGE or sim.tick < boat.set_tick + 16:
		sim.step()
	if part == "war_sea":
		for view: Array in [["side", 80.0, 40.0], ["bow", 35.0, 32.0], ["back", 205.0, 34.0], ["near", 70.0, 15.0]]:
			_sail_look(game, boat, view[1], view[2])
			await _frames(14)
			_save(out, str(view[0]))
		return
	_sail_look(game, boat, 70.0, 34.0)
	await _frames(14)
	sim.gunnery.fire(boat, 0)
	for t: int in [4, 8, 10, 14, 22, 32]:
		while sim.tick < boat.fired[1] + t:
			sim.step()
		_sail_look(game, boat, 70.0, 34.0)
		await _frames(12)
		_save(out, "fire_%02d" % t)


## At the helm beside a rope of barrels: from behind, aiming, and what the balls do to them.
func _barrels(game: Node, mode: StrollMode, out: String) -> void:
	var sim: Simulation = mode.sim
	var ship := mode.ship.helm
	var practice := sim.gunnery.practice
	var a := practice.place(0)
	var c := practice.place(2)
	print("triangles barrels ", practice.barrels)
	var along := (c - a).normalized()
	var middle := (a + c) * 0.5
	for s: float in [1.0, -1.0]:
		var at := middle + Vector2(-along.y, along.x) * 32.0 * s
		var shot := Cannonade.aim(at, atan2(along.x, along.y), 1, atan2(along.x, along.y) + PI * 0.5, 32.0)
		if SeaChart.free_water(sim, Vector2i(at.floor()), 1.5) and practice.under(shot, Gunnery.sides(mode.ship._boat), 1):
			ship.at = at
			break
		ship.at = at
	ship.yaw = atan2(along.x, along.y)
	ship.speed = 0.0
	mode.controls.sails = 0.0
	ship.sail = 0.0
	mode.ship._boat.track.clear()
	mode.ship._boat.add_key(sim.tick, ship.at, rad_to_deg(ship.yaw))
	var turn := func(ticks: int) -> void:
		for k: int in ticks:
			sim.step()
			for i: int in 5:
				mode.controls.untouched = 0.0
				ship.speed = 0.0
				mode.step(0.05)
				game.rig._process(0.05)
	game.rig.yaw = ship.yaw + PI + 0.55
	await turn.call(8)
	await _frames(3)
	_save(out, "barrels_behind")
	var to := middle - ship.at
	game.rig.yaw = atan2(to.x, to.y) + PI
	game.rig.walk_pitch = atan(ShipLook.of(mode.ship._boat.kind).gun_eye.y / to.length())
	await turn.call(4)
	await _frames(3)
	_save(out, "barrels_aim")
	mode.ship.fire()
	sim.apply_commands()
	for i: int in 7:
		await turn.call(4 if i == 0 else 1)
		await _frames(3)
		_save(out, "barrels_hit_%d" % i)
	await turn.call(14)
	await _frames(3)
	_save(out, "barrels_after")
	print("triangles hits ", practice.hits, " best ", practice.best)
	# one of them from close by
	var view := mode.ship._fleet.practice
	for i: int in 300:
		view.show_at(sim.tick, 0.05, mode.ship._fleet.water())
	for i: int in practice.barrels.size():
		if i == view._perch:
			var p := practice.place(i)
			print("triangles gull ", view._gone)
			mode.controls.visible = false
			game.rig.eye_part = 1.0
			mode.set_process(false)
			game.rig.set_process(false)
			game.rig.camera.global_position = Vector3(p.x + 4.5, 5.6, p.y + 5.5)
			game.rig.camera.look_at(Vector3(p.x, 3.6, p.y))
			await _frames(3)
			_save(out, "barrels_near")
			break


## Out to the open sea against the Raven Brotherhood: the meeting, broadsides, holes, a mast, and how they row home.
func _open_sea(game: Node, mode: StrollMode, out: String) -> void:
	var sea := mode.ship.sea
	var rig: Node = game.rig
	await _frames(3)
	_save(out, "sea_0_bay")
	sea.set_out(mode.sim.commissions.list[2])
	var run := func(seconds: float) -> void:
		for k: int in roundi(seconds / 0.05):
			mode.controls.untouched = 0.0
			mode.step(0.05)
			game._show_curtain()
			rig._process(0.05)
	run.call(1.2)
	await _frames(3)
	_save(out, "sea_1_curtain")
	run.call(2.2)
	await _frames(4)
	_save(out, "sea_2_meets")
	var them := sea.battle.ships[1]
	var me := sea.battle.flagship()
	var shot := 0
	var hits := 0
	for i: int in 2300:
		# side by side with it, as a player would
		var to := them.at - me.at
		var over := wrapf(atan2(to.x, to.y) - me.yaw, -PI, PI)
		var want := (PI * 0.5 if to.length() < 60.0 else 0.7) * signf(over)
		mode.controls.stick = Vector2(clampf(-(over - want) * 2.0, -1, 1), 0)
		mode.controls.sails = 0.7
		rig.yaw = atan2(to.x, to.y) + PI
		if Gunnery.bow_gun(me.boat):
			mode.controls.stick.x = clampf(-over * 2.0, -1, 1)
			mode.controls.sails = 0.7 if to.length() > 45.0 else 0.2
			rig.yaw = me.yaw + PI + HelmMode.BOW_ASIDE
		rig.walk_pitch = clampf(atan((HelmMode.BOW_EYE if Gunnery.bow_gun(me.boat) else 5.8) / maxf(to.length(), 8.0)), 0.07, 0.5)
		run.call(0.05)
		if sea.ship_ready():
			mode.ship.fire()
			run.call(0.4)
			if shot < 2:
				await _frames(3)
				_save(out, "sea_3_fire_%d" % shot)
			shot += 1
		if sea.battle.hits > hits:
			hits = sea.battle.hits
			if hits == 5:
				them.strength = mini(them.strength, 40)  # (pictures only: the rest goes faster)
			run.call(0.2)
			if hits < 6 or them.mast_down and not has_meta(&"mast"):
				if them.mast_down:
					set_meta(&"mast", true)
				await _frames(3)
				_save(out, "sea_4_hit_%d" % hits)
				if hits == 4 or them.mast_down:
					mode.controls.hide()
					await _around(game, them.at, them.yaw, out, "sea_4_near_%d" % hits)
					mode.controls.show()
					(rig.camera as Camera3D).make_current()
		if sea.state == BattleMode.State.OVER:
			break
	print("triangles battle ", sea.battle.state, " hits ", hits, " volleys ", shot, " ours ", me.health(), " steps ", sea.battle.steps)
	for i: int in 3:
		run.call(2.4)
		await _frames(3)
		_save(out, "sea_5_over_%d" % i)
	mode.controls.hide()
	await _around(game, them.at, them.yaw, out, "sea_6_loser")
	await _around(game, me.at, me.yaw, out, "sea_7_ours")
	var row: Node3D = sea.view._boats.get(them.id)
	if row:
		await _around(game, Vector2(row.position.x, row.position.z), row.rotation.y, out, "sea_8_row", 0.22)
	mode.controls.show()
	(rig.camera as Camera3D).make_current()
	sea.go_home()
	run.call(1.0)
	run.call(2.5)
	await _frames(4)
	_save(out, "sea_9_home")
	print("triangles home ", sea.state, " powder ", mode.ship._boat.powder, " won ", mode.sim.gunnery.won)


## Five ships of ours against six: the board, in line, at them, the boat to another ship, the end.
func _whole_fleet(game: Node, mode: StrollMode, out: String) -> void:
	var sim := mode.sim
	var sea := mode.ship.sea
	var rig: Node = game.rig
	var bay := RegionShape.of(sim.region).bay_x
	for i: int in 4:
		var mate := Boat.new()
		mate.id = 10 + i
		mate.kind = [&"brig", &"galleon", &"schooner", &"gunboat"][i]
		mate.name = ["Gruba Wanda", "Postrach Śledzi", "Kapitan Naleśnik", "Niezatapialny 2"][i]
		mate.guns = sim.gunnery.guns_of(mate)
		mate.powder = 3
		mate.phase = Boat.Phase.MOORED
		mate.add_key(sim.tick, Vector2(bay - 40.0 - 20.0 * i, sim.region.size - 6.0), 0.0)
		sim.fleet.boats[mate.id] = mate
	game.commissions_panel.open(true)
	await _frames(5)
	_save(out, "fleet_0_board")
	game.commissions_panel.chosen.emit(sim.commissions.list[2], game.commissions_panel._with.duplicate())
	game.commissions_panel.hide()
	var run := func(seconds: float, free := false) -> void:
		for k: int in roundi(seconds / 0.05):
			mode.controls.untouched = 9.0 if free else 0.0
			mode.step(0.05)
			game._show_curtain()
			rig._process(0.05)
	run.call(4.2)
	var b := sea.battle
	mode.controls.sails = 0.7
	await _frames(4)
	_save(out, "fleet_1_meets")
	var from_above := func(word: String) -> void:
		var middle := Vector2.ZERO
		for s: BattleShip in b.line():
			middle += s.at / b.line().size()
		var cam := Camera3D.new()
		game.add_child(cam)
		cam.look_at_from_position(Vector3(middle.x - 55, 70, middle.y - 75), Vector3(middle.x, 0, middle.y))
		cam.make_current()
		await _frames(4)
		_save(out, word)
		cam.queue_free()
		(rig.camera as Camera3D).make_current()
	run.call(9.0, true)
	rig.yaw = mode.ship.helm.yaw + 0.35
	run.call(0.2)
	await _frames(3)
	_save(out, "fleet_2_line")
	await from_above.call("fleet_2_line_above")
	mode.controls.order_given.emit(1)
	for i: int in 5:
		run.call(9.0, i % 2 == 0)
		await _frames(3)
		_save(out, "fleet_3_attack_%d" % i)
		await from_above.call("fleet_3_attack_above_%d" % i)
	print("triangles ", b.line().size(), " ravens ", b.ravens(), " draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " primitives ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	b._weaken(b.flagship(), 9999)
	run.call(1.0)
	await _frames(3)
	_save(out, "fleet_4_enough")
	run.call(2.4)
	await _frames(3)
	_save(out, "fleet_4_boat")
	run.call(3.0, true)
	await _frames(3)
	_save(out, "fleet_5_other")
	mode.controls.order_given.emit(2)
	run.call(12.0, true)
	await _frames(3)
	_save(out, "fleet_6_back")
	await from_above.call("fleet_6_back_above")


## Home from a battle: holes, two sailors on a stage before them, light planks, the mast that goes up again; the king's board.
func _mend(game: Node, boat: Boat, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	var long := WarHull.of(boat.kind).half_long
	for k: int in 2:
		var list: Array[Vector3] = []
		for i: int in 7:
			list.append(Vector3((i / 3.0 - 1.0) * long * 0.62, [1.6, 0.7, 2.3, 1.3][i % 4], 0.5 + 0.06 * (i % 4)))
		boat.holes[k] = list
	boat.torn = 5
	boat.mast_down = true
	sim.commissions.wins.assign([7, 2, 1])
	for i: int in 30:
		sim.step()
	_arrive(game)
	for view: Array in [["water", 100.0, 30.0], ["wall", 280.0, 30.0]]:
		_sail_look(game, boat, view[1], view[2])
		await _frames(14)
		_save(out, "hurt_%s" % view[0])
	sim.stockpile.add(&"planks", 30)
	var job := sim.mending
	print("triangles board ", sim.commissions.board_cell(), " berth ", sim.harbour.berth() != null)
	for goal: Array in [["bring", 0.0], ["first", 3.0], ["wall", 34.0], ["other", 84.0], ["last", 119.0], ["mast", 146.0], ["done", 400.0]]:
		for i: int in 1500:
			if goal[1] == 0.0 and job.hands.any(func(h: HullTarring.Hand) -> bool: return h.phase == HullTarring.Phase.BRING and h.walk.progress(sim.tick) > h.walk.cells.size() - 6) or goal[1] > 0.0 and job.since and sim.tick >= job.since + goal[1] or not HullMending.hurt(boat):
				break
			sim.step()
		_arrive(game)
		await _frames(8)
		var node: FleetView.Ship3D = game.fleet_view.ship_node(boat.id)
		var next := HullMending.next_hole(boat)
		print("triangles ", goal[0], " ", next, " since ", job.since, " tick ", sim.tick)
		if goal[1] == 0.0 or next.is_empty():
			for view: Array in [["a", 100.0, 26.0 if goal[0] != "mast" else 46.0], ["b", 280.0, 22.0 if goal[0] != "mast" else 40.0]]:
				_sail_look(game, boat, view[1], view[2])
				await _frames(12)
				_save(out, "%s_%s" % [goal[0], view[0]])
			continue
		var at := node.hull.transform * Vector3(int(next[0]) * 3.0, (next[1] as Vector3).y, (next[1] as Vector3).x)
		var away := node.hull.transform.basis.x * int(next[0])
		for turn: float in [-0.75, 0.5]:
			var cam := Camera3D.new()
			game.add_child(cam)
			cam.look_at_from_position(at + away.rotated(Vector3.UP, turn) * 6.5 + Vector3(0, 2.0, 0), at)
			cam.make_current()
			await _frames(4)
			_save(out, "%s_%d" % [goal[0], int(turn > 0.0)])
			cam.queue_free()
	if sim.commissions.board_cell() >= 0:
		var board: Transform3D = game.king_board.transform
		for view: Array in [["front", Vector3(0.3, 2.3, 4.6)], ["side", Vector3(6.0, 4.0, 8.0)], ["back", Vector3(-3.0, 2.4, -5.0)]]:
			var cam := Camera3D.new()
			game.add_child(cam)
			cam.look_at_from_position(board * (view[1] as Vector3), board * Vector3(0, 1.7, 0))
			cam.make_current()
			await _frames(5)
			_save(out, "board_%s" % view[0])
			cam.queue_free()
	(game.rig.camera as Camera3D).make_current()
	_look(game, sim.commissions.board_cell(), 0.0, 20.0)
	for id: String in ["", "quay", "helm", "won", "lost"]:
		if id == "quay" or id == "helm":
			game.commissions_panel.open(id == "helm")
		elif id != "":
			game.commissions_panel.hide()
			game.king_panel.show_letter(sim.commissions.def(&"tea" if id == "won" else &"treasure"), id == "won", id == "won")
		if id == "helm":
			sim.governor.helm.aboard = boat.id
			boat.phase = Boat.Phase.HELM
		await _frames(8)
		_save(out, "ui_%s" % id)


## A ship at sea from both sides, from further and nearer (scale 1 = as a brig needs it).
func _around(game: Node, at: Vector2, yaw: float, out: String, word: String, scale := 1.0) -> void:
	for i: int in 3:
		var a := yaw + PI * 0.5 * (1 if i == 1 else -1) + (0.0 if i < 2 else 0.7)
		var cam := Camera3D.new()
		game.add_child(cam)
		var far := (26.0 if i < 2 else 15.0) * scale
		var eye := at + Vector2(sin(a), cos(a)) * far
		cam.look_at_from_position(Vector3(eye.x, far * 0.35 + (3.0 if scale < 1.0 else 1.5), eye.y), Vector3(at.x, 5.5 * scale, at.y))
		cam.make_current()
		await _frames(3)
		_save(out, "%s_%d" % [word, i])
		cam.queue_free()


## On board the yacht: the hook pulls a crate out, the governor in the armchair, and with a rod.
func _yacht_trip(game: Node, mode: StrollMode, out: String) -> void:
	var sim: Simulation = game.runner.simulation
	var ship := mode.ship.helm
	var steps := func(n: int, still: bool) -> void:
		for k: int in n:
			mode.controls.untouched = 0.0
			if still:
				mode.controls.sails = 0.0
			mode.step(0.05)
			game.rig._process(0.05)
			if k % 6 == 5:
				sim.step()
	game.rig.walk_distance = 11.0
	game.rig.walk_pitch = 0.45
	game.rig.yaw = ship.yaw + (0.9 if mode.ship.hook._from.x * cos(ship.yaw) - mode.ship.hook._from.z * sin(ship.yaw) > ship.at.x * cos(ship.yaw) - ship.at.y * sin(ship.yaw) else -0.9)
	for i: int in 4:
		await steps.call(8 if i else 3, true)
		await _frames(3)
		_save(out, "hook_%d" % i)
	print("triangles hook ", mode.ship.hook.goods, " at ", mode.ship.hook.at)
	await steps.call(200, true)
	for view: Array in [["front", 0.5, 6.0, 0.3], ["side", -1.5, 6.0, 0.4], ["back", PI - 0.4, 8.0, 0.5]]:
		game.rig.yaw = ship.yaw + float(view[1])
		game.rig.walk_distance = view[2]
		game.rig.walk_pitch = view[3]
		await steps.call(30, true)
		await _frames(3)
		_save(out, "chair_%s" % view[0])
	mode.ship.fire()
	print("triangles fishing ", mode.ship.fishing)
	await steps.call(40, true)
	await _frames(3)
	_save(out, "rod_0")
	for k: int in 900:
		await steps.call(1, true)
		if mode.angling.state == Angling.State.BITE:
			mode.ship.act()
		if mode.angling.fish == 2:
			break
	await _frames(3)
	_save(out, "rod_1")
	mode.ship.fire()
	sim.apply_commands()
	print("triangles caught ", sim.governor.helm.hold, " fishing ", mode.ship.fishing)
	await steps.call(10, true)
	await _frames(3)
	_save(out, "rod_2")


## The schooner and the gunboat: small_look_<kind> (with sails), small_war_<kind> (the warship, sails furled).
func _small(game: Node, out: String, part: String) -> void:
	var sim: Simulation = game.runner.simulation
	var map := sim.region
	sim.setup.free_building = true
	sim.weather.forced = 0.0
	if part.begins_with("small_look_") or part.begins_with("small_war_"):
		var war := part.begins_with("small_war_")
		var kind := StringName(part.get_slice("_", 2))
		var shape := RegionShape.of(map)
		var at := Vector2(shape.bay_x, shape.coast_z(roundi(shape.bay_x)) + 30.0)
		var boat := Boat.new()
		boat.id = 70
		boat.kind = kind
		boat.name = "Smukła Zuzia" if kind == &"schooner" else "Mała Złośnica"
		boat.add_key(0.0, at, 0.0)
		boat.place = Vector3i(roundi(at.x * 100), roundi(at.y * 100), 0)
		boat.has_place = true
		boat.phase = Boat.Phase.MOORED
		boat.out = Vector2i(1, 0)
		boat.guns = sim.fleet.def_of(kind).guns if war or kind == &"gunboat" else 0
		sim.fleet.boats[boat.id] = boat
		sim.fleet.refresh()
		_hour(sim, 11)
		_look(game, map.index(roundi(at.x), roundi(at.y)), 60.0, 26.0)
		await _frames(20)
		game.fleet_view.set_process(false)
		var node: FleetView.Ship3D = game.fleet_view._nodes[70]
		node.rig.pose(0.0 if war else 1.0, 0.3)
		var far := maxf(sim.fleet.def_of(kind).half_long / 6.0, 0.8)
		for view: Array in [["front", 2.0, 16.0], ["side", 90.0, 24.0], ["bow", 28.0, 20.0], ["stern", 215.0, 20.0], ["deck", 60.0, 11.0], ["back", 160.0, 12.0], ["other", 300.0, 13.0]]:
			_look(game, map.index(roundi(at.x), roundi(at.y)), view[1], (view[2] as float) * far)
			game.rig.target.y += 3.5 if (view[2] as float) > 14.0 else 1.5
			await _frames(5)
			_save(out, str(view[0]))
		return
	sim.population.add_settlers(8, 4)
	sim.stockpile.add_all({&"bread": 1900, &"wood": 300, &"planks": 700, &"iron": 200, &"fish": 60, &"cannon": 20, &"powder": 12} as Dictionary[StringName, int])
	sim.privileges.granted.append(&"black_powder")
	var def: BuildingDef = sim.building_defs[&"shipyard"]
	var spot := ShoreFace.nearest(sim, def, Vector2i(roundi(map.size * 0.5), map.size - 40), 70)
	var yard: Building = sim.buildings.buildings[sim.buildings.place(&"shipyard", Vector2i(spot.x, spot.y), spot.z)]
	_done_at_once(sim, yard)
	map.remove_trees_in(yard.rect().grow(12))
	game.region_view.rebuild_trees(PackedInt32Array(range(map.size * map.size)))
	yard.wanted_workers = 4
	sim.workforce.mark_changed()
	var c := map.index(int(ShoreFace.at(yard, 0.0, 1.0).x), int(ShoreFace.at(yard, 0.0, 1.0).y))
	var yaw := yard.rotation * 90.0
	var kind := StringName(part.get_slice("_", 2))
	if part == "small_ui":
		_hour(sim, 10)
		game.build_tool.selected.emit(yard.id)
		for id: StringName in [&"schooner", &"gunboat", &"yacht"]:
			game.building_panel._choose_ship(sim.ship_defs[id], game.building_panel._ship_cards[id])
			await _frames(14)
			_save(out, "order_%s" % id)
		return
	if part.begins_with("small_yard_"):
		sim.fleet.order(yard.id, "", kind)
		_hour(sim, 10)
		for goal: Array in [[1, 0.95], [2, 0.95], [4, 0.5], [5, 0.9], [6, 0.8]]:
			yard.order.stage = goal[0]
			yard.cycle_active = true
			yard.work = roundi(ProductionSystem.cycle_work(yard, def) * float(goal[1]))
			yard.status = ProductionSystem.Status.WORKING
			_arrive(game)
			_look(game, c, yaw + (38.0 if goal[0] != 5 else -50.0), 17.0)
			await _frames(14)
			_save(out, "stage_%d" % goal[0])
		return
	var boat := Boat.new()
	boat.id = 1
	boat.kind = kind
	boat.name = "Smukła Zuzia"
	boat.phase = Boat.Phase.REST
	boat.yard = yard.id
	boat.add_key(sim.tick - 100, ShoreFace.at(yard, 0.0, float(sim.fleet.afloat(yard))), yaw + 180.0)
	for dx: int in [-24, -30, 28, 34, 40]:
		var x := yard.origin.x + dx
		var z := map.size - 1
		while z > 0 and map.is_water(x, z):
			z -= 1
		var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + 2, mini(z + 22, map.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
			break
	sim.fleet.boats[1] = boat
	_hour(sim, 9)
	while boat.phase != Boat.Phase.MOORED:
		sim.step()
	if part.begins_with("small_haul_") or part.begins_with("small_guns_"):
		sim.gunnery.order(yard.id, 1, true)
		while boat.phase != Boat.Phase.HAUL:
			sim.step()
		if part.begins_with("small_haul_"):
			for gone: float in [0.45, 0.95]:
				while sim.tick < lerpf(boat.start_tick(), boat.end_tick(), gone):
					sim.step()
				_arrive(game)
				for view: Array in [["wide", 50.0, 22.0], ["near", 150.0, 13.0], ["side", 250.0, 13.0]]:
					var at := ShoreFace.at(yard, 0.0, 2.0 if view[0] == "wide" else -4.5)
					_look(game, map.index(int(at.x), int(at.y)), yaw + float(view[1]), view[2])
					await _frames(14)
					_save(out, "haul_%d_%s" % [roundi(gone * 100), view[0]])
			return
		while yard.order.waits:
			sim.step()
		yard.input[&"planks"] = 60
		yard.input[&"cannon"] = 12
		_hour(sim, 10)
		for goal: Array in [[0, 0.6], [1, 0.2], [2, 0.7], [3, 0.8]]:
			yard.order.stage = goal[0]
			yard.cycle_active = true
			yard.work = roundi(ProductionSystem.cycle_work(yard, def) * float(goal[1]))
			yard.status = ProductionSystem.Status.WORKING
			_arrive(game)
			_look(game, c, yaw + (42.0 if goal[0] != 2 else -50.0), 16.0)
			await _frames(14)
			_save(out, "guns_%d" % goal[0])


## The gunboat fires: as the governor sees it, and from the side.
func _big_bang(game: Node, mode: StrollMode, out: String) -> void:
	var sim: Simulation = mode.sim
	var ship := mode.ship.helm
	ship.at.y -= 10.0
	mode.controls.sails = 0.6
	var tick := func(n: int) -> void:
		for i: int in n:
			sim.step()
			for k: int in 6:
				mode.controls.untouched = 9.0
				mode.step(0.05)
				game.rig._process(0.05)
	tick.call(14)
	await _frames(3)
	_save(out, "gun_0")
	mode.ship.fire()
	sim.apply_commands()
	tick.call(4)
	for i: int in 7:
		await _frames(2)
		_save(out, "gun_%d" % (i + 1))
		mode.controls.hide()
		var at := Vector3(ship.at.x, 3.2, ship.at.y)
		var camera := Camera3D.new()
		game.add_child(camera)
		camera.position = at + Vector3(cos(ship.yaw), 0.22, -sin(ship.yaw)) * 17.0
		camera.look_at(at)
		camera.make_current()
		await _frames(2)
		_save(out, "side_%d" % (i + 1))
		camera.queue_free()
		(game.rig.camera as Camera3D).make_current()
		mode.controls.show()
		tick.call(1 if i < 3 else 2)
		print("triangles speed ", ship.speed)
