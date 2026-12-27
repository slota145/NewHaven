extends "res://tests/test_base.gd"
## Two settlements on the screen: the ship lands while the player watches, the map shows both, the view goes over to the
## other one and back while time goes on in both, and a save keeps them all.


func run() -> void:
	SaveFiles.folder = "user://test_two_towns"
	_clean()
	var launch: GDScript = load("res://src/game/game_launch.gd")
	launch.set("at_once", true)
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.starting_families = 6
	setup.settlement_name = "Stary Port"
	launch.set("setup", setup)
	change_scene_to_file("res://scenes/game.tscn")
	await wait_frames(4)
	var game: Node = current_scene
	var realm: Realm = game.runner.realm
	var sim: Simulation = game.runner.simulation
	var home := sim.region.site
	check(realm.all.size() == 1 and realm.to_dict().is_empty(), "one settlement in the beginning")
	game.show_town()
	check(not game.rig.on_map(), "nowhere to go")
	# a ship with families is almost there
	realm.beside = false
	game.runner.clock.set_paused(true)
	var ex := sim.explorers
	var sight: WideLand.Sight = null
	for s: WideLand.Sight in ex.land().sights():
		if s.kind == &"site":
			sight = s
	ex._find(Expedition.new(), sight)
	ex.rename(sight.id, "Mewi Brzeg")
	var boat := Boat.new()
	boat.id = 1
	boat.kind = &"cog"
	boat.name = "Berta"
	boat.phase = Boat.Phase.AWAY
	boat.back_tick = 1 << 40
	boat.cargo = {&"wood": 40, &"bread": 30}
	boat.add_key(0.0, Vector2(60, 400), 0.0)
	sim.fleet.boats[1] = boat
	var e := Expedition.new()
	e.id = 7
	e.boat_id = 1
	e.site = sight.site
	e.target = sight.at
	e.way = PackedVector2Array([sim.region.heart, sight.at])
	e.along = e.length()
	e.stage = Expedition.Stage.LAND
	for h: Household in ex.volunteers(3):
		e.families.append(h.id)
		for id: int in h.members():
			e.people.append(id)
			sim.population.citizens[id].act = Citizen.Act.AWAY
	ex.parties.append(e)
	var people := sim.population.count()
	realm.step()
	check(realm.all.size() == 2 and game._message.text.contains("Mewi Brzeg"), "the news of the landing come at once")
	await wait_frames(4)
	game.show_town()
	game.rig.snap()
	await wait_frames(3)
	var panel: TownPanel = game.town_panel
	check(panel.visible and panel.site == sight.site and game.rig.on_map(), "the map shows the other one")
	game._back()
	check(not panel.visible and game.rig.on_map(), "back closes only the card")
	game.parchment._drawn = 1.0
	for i: int in 1500:
		await wait_frames(1)
		if game.parchment.is_drawn():
			break
	await wait_frames(3)
	# (nothing is drawn without a screen, so the place it would be drawn at is given here)
	game.parchment._spots.append([Rect2(100, 300, 90, 60), game.parchment.town_tapped, sight.site])
	game.parchment.tap(Vector2(140, 330))
	check(panel.visible, "a tap on it asks as well")
	# voyages between them
	ex.parties.clear()
	boat.phase = Boat.Phase.MOORED
	boat.has_place = true
	boat.cargo.clear()
	panel.voyages.emit(realm.at(sight.site), 0, null)
	var ferry: FerryPanel = game.ferry_panel
	check(ferry.visible and not panel.visible and ferry._boat == 1 and ferry._go.disabled, "the orders for a ship")
	ferry.choose(&"planks")
	ferry._to.changed.emit(45)
	ferry.choose(&"bread")
	ferry._to.changed.emit(ferry._to.max_value)
	ferry.choose(&"wood")
	ferry._from.changed.emit(20)
	ferry._movers.set_value(1)
	ferry._show()
	check(ferry._there == ({&"planks": 45, &"bread": 15} as Dictionary[StringName, int]) and ferry._to.max_value == 0 and not ferry._go.disabled, "no more than the hold takes")
	ferry._go.pressed.emit()
	sim.apply_commands()
	var line := sim.fleet.ferries.line_of(1)
	check(line != null and line.load == ferry._there and line.back == ferry._here and line.families == 1 and not ferry.visible, "are given to it")
	panel.show_town(sight.site)
	check(panel._lines.get_child_count() == 1, "the card of the other settlement tells of it")
	ferry.open(realm.at(sight.site), 1, sim)
	ferry.hide()
	game.build_tool.boat_tapped.emit(1)
	check(ferry.visible, "a tap on the ship opens them as well")
	check(ferry._there[&"planks"] == 45 and ferry._stop.visible, "they can be changed")
	game._back()
	check(not ferry.visible, "back closes them")
	line.stage = FerryLine.Stage.OUT
	line.families = 0
	line.until = sim.tick + 400
	boat.phase = Boat.Phase.AWAY
	for one: String in ["ferry_here", "ferry_back", "ferry_turned", "movers_left", "movers_came"]:
		check(ChronicleText.line({"k": one, "a": ["A", "B", "C"], "t": 0}).length() > 20, "a word about " + one)
	game.runner.clock.set_speed_index(2)
	game.runner.clock.set_paused(true)
	game.rig.fly_to(Vector2(40, 50), 60.0)
	game.rig.snap()
	await wait_frames(2)
	game.go_to_settlement(sight.site)
	await wait_frames(5)
	check(current_scene != game and current_scene.runner.realm == realm, "over the sea")
	game = current_scene
	var colony: Simulation = game.runner.simulation
	check(colony.setup.settlement_name == "Mewi Brzeg" and realm.active == colony, "to the new settlement")
	check(game.runner.clock.speed_index == 2 and game.runner.clock.paused, "time goes as it went")
	check(colony.population.count() + sim.population.count() == people, "with everybody in one of them")
	var before := [colony.tick, sim.tick]
	game.runner.clock.set_paused(false)
	for i: int in 30:
		game.runner._process(0.1)
	check(colony.tick > before[0] and colony.tick - int(before[0]) == sim.tick - int(before[1]), "both live on")
	colony.submit(NamePlaceCommand.new("", ""))
	check(game.saver.save("Dwie osady") == OK, "saved")
	var path: String = SaveFiles.newest().path
	check(SaveFiles.info(path).people == people, "with all people of the game")
	var ticks := [colony.tick, sim.tick]
	# back home
	game.go_to_settlement(home)
	await wait_frames(5)
	game = current_scene
	check(game.runner.simulation == sim and Vector2(game.rig.target.x, game.rig.target.z).distance_to(Vector2(40, 50)) < 1.0, "back home, where the player was looking")
	game.town_panel.show_town(sight.site)
	game.town_panel.close()
	check(launch.call("open_save", path), "the save opens")
	change_scene_to_file("res://scenes/game.tscn")
	await wait_frames(5)
	game = current_scene
	var again: Realm = game.runner.realm
	check(again != realm and again.all.size() == 2 and again.active.setup.settlement_name == "Mewi Brzeg", "with both settlements")
	check(again.all[0].region.site == home and again.active.tick >= int(ticks[0]) and again.all[0].tick == again.active.tick, "in the same order and minute")
	check(again.all[0].fleet.ferries.has(1), "and the ship between them")
	game.ferry_panel.open(again.all[0], 1, again.all[0])
	check(game.ferry_panel._here.get(&"planks", 0) == 45 and game.ferry_panel._there.get(&"wood", 0) == 20, "seen from the other side")
	check(again.active.explorers.neighbours.get(home) == "Stary Port", "they know each other")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await wait_frames(4)
	_clean()


func _clean() -> void:
	if DirAccess.dir_exists_absolute(SaveFiles.folder):
		for file: String in DirAccess.get_files_at(SaveFiles.folder):
			DirAccess.remove_absolute(SaveFiles.folder.path_join(file))
