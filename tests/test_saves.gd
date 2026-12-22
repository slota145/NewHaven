extends "res://tests/test_base.gd"
## Saving and loading (M9): the same state after loading, many saves, autosaves taking turns, damaged and
## newer files, and the way through the menus.

const DAY := GameCalendar.MINUTES_PER_DAY
const FOLDER := "user://test_saves"


func run() -> void:
	remove_tree(FOLDER)
	SaveFiles.folder = FOLDER
	_same_state()
	_many()
	_autosaves()
	_bad_files()
	await _screens()
	remove_tree(FOLDER)


func _new_sim(p_seed: int) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = p_seed
	setup.settlement_name = "Żabie Łąki"
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _save(title: String, tick: int = 0, game: String = "ab") -> SaveFiles.Info:
	var i := SaveFiles.Info.new()
	i.title = title
	i.tick = tick
	i.game = game
	return i


func _text(sim: Simulation) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(sim.to_dict(), "", true, true)), "", true, true)


func _same_state() -> void:
	var a := _new_sim(1234)
	a.stockpile.add(&"wood", 300)
	a.stockpile.add(&"planks", 300)
	for id: StringName in [&"house_small", &"house_medium", &"woodcutter", &"sawmill", &"field", &"mill", &"bakery"]:
		var placed := false
		for z: int in range(20, 110, 3):
			for x: int in range(20, 110, 3):
				if not placed and a.buildings.check(id, Vector2i(x, z), 1) == BuildingSystem.Problem.NONE:
					a.buildings.place(id, Vector2i(x, z), 1)
					placed = true
	# in the middle of building, of a working day with people on their way, and at night
	for wait: int in [150, 2 * DAY + 300, 700]:
		for i: int in wait:
			a.step()
		var info := _save("stan", a.tick)
		var error := SaveFiles.write(info, {"sim": a.to_dict()}, PackedByteArray())
		var state: Dictionary = SaveFiles.read(info.path).get("sim", {})
		var b := Simulation.new(defs.balance, GameSetup.from_dict(state["setup"]), defs.buildings, defs.terrains, defs.names)
		b.from_dict(state)
		check(error == OK and _text(a) == _text(b), "tick %d: the loaded state is identical" % a.tick)
		check(a.region.heights == b.region.heights, "with the same ground")
		for i: int in DAY:
			a.step()
			b.step()
		check(_text(a) == _text(b), "and a day later still identical")
	var file := FileAccess.open(SaveFiles.newest().path, FileAccess.READ)
	print("size of a save: %d kB" % (file.get_length() / 1024.0))


func _many() -> void:
	remove_tree(FOLDER)
	check(SaveFiles.list().is_empty() and SaveFiles.newest() == null, "no saves at the start")
	for n: int in 12:
		SaveFiles.write(_save("Zapis %d" % n, n), {"n": n}, PackedByteArray())
	var all := SaveFiles.list()
	check(all.size() == 12 and all[0].title == "Zapis 11", "12 saves side by side, the newest first")
	SaveFiles.write(_save("Zapis 3", 99), {"n": 99}, PackedByteArray(), all[8].path)
	check(SaveFiles.list().size() == 12 and SaveFiles.read(all[8].path) == {"n": 99.0}, "overwriting replaces just that one")
	check(SaveFiles.read(all[7].path) == {"n": 4.0}, "the others stay")
	SaveFiles.delete(all[5].path)
	var kept := SaveFiles.list().size()
	SaveFiles.write(_save("Nowy"), {"n": 1}, PackedByteArray())
	check(kept == 11 and SaveFiles.list().size() == 12, "deleting one makes no other disappear")
	var image := Image.create(64, 36, false, Image.FORMAT_RGB8)
	var with_picture := _save("obrazek")
	SaveFiles.write(with_picture, {"n": 5}, image.save_jpg_to_buffer(0.8))
	var back := SaveFiles.picture(with_picture.path)
	check(back != null and back.get_width() == 64 and SaveFiles.read(with_picture.path) == {"n": 5.0}, "a save keeps its picture")


func _autosaves() -> void:
	remove_tree(FOLDER)
	SaveFiles.write(_save("mój", 1), {"n": -1}, PackedByteArray())
	for n: int in 7:
		SaveFiles.write_auto(_save("osada", n, "aa"), {"n": n}, PackedByteArray())
	SaveFiles.write_auto(_save("inna", 5, "bb"), {"n": 50}, PackedByteArray())
	var ticks: Array[int] = []
	var others := 0
	for i: SaveFiles.Info in SaveFiles.list():
		if i.auto and i.game == "aa":
			ticks.append(i.tick)
		else:
			others += 1
	check(ticks == [6, 5, 4], "the three latest autosaves stay %s" % str(ticks))
	check(others == 2, "the player's saves and other settlements are left alone")
	SaveFiles.write_auto(_save("osada", 6, "aa"), {"n": 6}, PackedByteArray())
	check(SaveFiles.list().filter(func(i: SaveFiles.Info) -> bool: return i.game == "aa" and i.auto and i.tick == 5).size() == 1,
		"saving twice at the same moment does not push older ones out")


func _bad_files() -> void:
	remove_tree(FOLDER)
	var good := _save("dobry")
	SaveFiles.write(good, {"n": 1}, PackedByteArray())
	var bytes := FileAccess.get_file_as_bytes(good.path)
	var cases: Dictionary[String, PackedByteArray] = {"pusty": PackedByteArray(), "uciety": bytes.slice(0, bytes.size() - 5),
		"smieci": "to nie jest zapis".to_utf8_buffer()}
	var changed := bytes.duplicate()
	changed[-3] = changed[-3] ^ 255
	cases["zmieniony"] = changed
	for name: String in cases:
		var path := FOLDER.path_join(name + "." + SaveFiles.EXTENSION)
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(cases[name])
		f.close()
		check(SaveFiles.read(path).is_empty(), "a damaged file is refused (%s)" % name)
	var newer := bytes.get_string_from_ascii()
	var f := FileAccess.open(FOLDER.path_join("nowszy." + SaveFiles.EXTENSION), FileAccess.WRITE)
	f.store_buffer(newer.left(newer.find("}") + 2).replace('"version":1', '"version":999').to_utf8_buffer())
	f.close()
	check(SaveFiles.info(FOLDER.path_join("nowszy." + SaveFiles.EXTENSION)).problem == SaveFiles.Problem.TOO_NEW,
		"a save of a newer game is recognised")
	SaveFiles.folder = "res://project.godot/nie_ma"
	check(SaveFiles.write(_save("x"), {"n": 1}, PackedByteArray()) != OK, "a failed save is reported")
	SaveFiles.folder = FOLDER


## The whole way: play, save, load from the game menu, leave, continue from the main menu.
func _screens() -> void:
	remove_tree(FOLDER)
	var launch: GDScript = load("res://src/game/game_launch.gd")
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 77
	setup.settlement_name = "Bursztynowo"
	launch.set("setup", setup)
	change_scene_to_file("res://scenes/game.tscn")
	await wait_frames(4)
	var game: Node = current_scene
	var sim: Simulation = game.runner.simulation
	for i: int in 400:
		sim.step()
	game.rig.target = Vector3(40, 0, 50)
	game.rig.distance = 33.0
	game._back()
	check(game.menu != null and game.runner.clock.paused, "back opens the menu and the game waits")
	game.open_saves(true)
	game._save("Pierwszy", "")
	game._save("Drugi", "")
	check(game.saves.shown() == 2, "two saves on the list")
	var saved_tick := sim.tick
	var saved := _text(sim)
	game._back()
	game._back()
	check(game.menu == null and not game.runner.clock.paused, "back twice returns to the game, which goes on")
	game.runner.clock.set_paused(true)
	for i: int in 300:
		sim.step()
	game.open_menu()
	game.open_saves(false)
	game.saves.load_pressed.emit(SaveFiles.list()[0].path)
	await wait_frames(4)
	var loaded: Node = current_scene
	loaded.runner.clock.set_paused(true)
	var again: Simulation = loaded.runner.simulation
	check(loaded != game and again.setup.settlement_name == "Bursztynowo" and again.tick - saved_tick < 5,
		"loading brings the saved moment back (%d / %d)" % [again.tick, saved_tick])
	check(again.world_seed == 77 and saved != "" and again.population.count() == sim.population.count(), "the same settlement")
	check(is_equal_approx(loaded.rig.distance, 33.0) and loaded.rig.target.distance_to(Vector3(40, loaded.rig.target.y, 50)) < 0.1,
		"and the camera where it was")
	var autos := SaveFiles.list().filter(func(i: SaveFiles.Info) -> bool: return i.auto)
	check(autos.size() == 1 and autos[0].tick >= saved_tick + 300, "the game left behind was autosaved")
	for i: int in 50:
		again.step()
	loaded.open_menu()
	loaded._leave()
	await wait_frames(4)
	var menu: Node = current_scene
	check(menu.get_node("%Continue").visible and menu.get_node("%Continue").text.contains("Bursztynowo"), "the main menu offers to continue")
	var left_at := SaveFiles.newest().tick
	menu._on_continue()
	await wait_frames(4)
	check(current_scene.get("runner") != null and current_scene.runner.simulation.tick - left_at < 5, "and goes on from the last moment")
	remove_tree(FOLDER)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await wait_frames(4)
	check(not current_scene.get_node("%Continue").visible and not current_scene.get_node("%Load").visible, "without saves there is nothing to continue")
