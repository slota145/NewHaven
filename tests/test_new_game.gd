extends "res://tests/test_base.gd"
## New game (M5b, decision D18): the screen's choices all reach the simulation, the same set and seed give
## the same game, and the setup is saved with the game.


func run() -> void:
	_setup_data()
	_simulation()
	await _screen()


func _game(setup: GameSetup) -> Simulation:
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _setup_data() -> void:
	check(GameSetup.seed_from_text(" 4321 ") == 4321, "a number is the seed itself")
	var word := GameSetup.seed_from_text("smok")
	check(word >= 1 and word <= GameSetup.MAX_SEED and word == GameSetup.seed_from_text("smok")
		and word != GameSetup.seed_from_text("smoki"), "a word gives its own seed (%d)" % word)
	check(GameSetup.seed_from_text("  ") == 0, "an empty text gives none")
	for id: StringName in [&"normal", &"peaceful", &"sandbox"]:
		var s: GameSetup = defs.setup(id)
		var copy := GameSetup.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())) as Dictionary)
		check(copy.to_dict() == s.to_dict(), "setup %s survives saving" % id)


func _simulation() -> void:
	var setup: GameSetup = defs.setup(&"peaceful")
	setup.world_seed = 77
	setup.settlement_name = "Bursztynowo"
	setup.starting_families = 5
	setup.starting_children = 7
	setup.starting_goods[&"wood"] = 123
	setup.region_size = 192
	setup.growth_time_multiplier = 0.5
	setup.day_length_multiplier = 2.0
	var a := _game(setup)
	check(a.region.size == 192 and a.world_seed == 77, "region size and seed")
	check(a.population.households.size() == 5 and a.population.count(Citizen.Stage.CHILD) == 7, "families and children")
	check(a.stockpile.amount(&"wood") == 123, "goods")
	check(a.balance.childhood_days == 4 and defs.balance.childhood_days == 8, "growing up twice as fast, only in this game")
	check(is_equal_approx(a.balance.day_real_seconds, 840.0), "a day twice as long")
	var b := _game(setup.duplicate(true) as GameSetup)
	for i: int in 3000:
		a.step()
		b.step()
	check(JSON.stringify(a.to_dict()) == JSON.stringify(b.to_dict()), "the same setup and seed give the same game")

	var loaded := _game(defs.setup(&"normal"))
	loaded.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())) as Dictionary)
	check(loaded.setup.settlement_name == "Bursztynowo" and loaded.setup.build_time_multiplier == 0.5
		and loaded.balance.childhood_days == 4, "a loaded game keeps its setup")


func _screen() -> void:
	# loaded here: test scripts compile before the autoloads these scripts use
	var screen: Control = (load("res://src/ui/new_game_screen.gd") as GDScript).new()
	root.add_child(screen)
	await wait_frames(2)
	check(screen.setup.world_seed > 0 and screen.setup.starting_families == 3, "opens with the normal set and a random map")
	check(screen._preset_buttons[&"normal"].button_pressed, "the normal set is marked")
	screen.set_seed(555)
	screen._name_edit.text_changed.emit("Miodowo")
	screen.choose_preset(&"sandbox")
	check(screen.setup.free_building and screen.setup.starting_families == 6 and screen.setup.world_seed == 555
		and screen.setup.settlement_name == "Miodowo", "a set changes the rules, not the name and the map")
	screen._families.change(1)
	check(screen.setup.starting_families == 7 and not screen._preset_buttons[&"sandbox"].button_pressed, "any change makes it the player's own")
	screen._goods[&"wood"].change(-1)
	check(screen.setup.starting_goods[&"wood"] == 990, "999 steps down to 990")
	screen._size.change(1)
	screen._build.change(-1)
	screen._growth.change(1)
	screen._day.change(1)
	screen._free.button_pressed = false
	check(screen.setup.region_size == 192 and is_equal_approx(screen.setup.build_time_multiplier, 0.25)
		and is_equal_approx(screen.setup.growth_time_multiplier, 0.5)
		and is_equal_approx(screen.setup.day_length_multiplier, 1.5) and not screen.setup.free_building,
		"size, speeds and free building reach the setup")
	for i: int in 20:
		screen._children.change(1)
	for i: int in 20:
		screen._families.change(-1)
	check(screen.setup.starting_families == 1 and screen.setup.starting_children == 3, "at most 3 children per family")
	screen._seed_edit.text_changed.emit("")
	check(screen._start.disabled, "no seed, no start")
	screen._seed_edit.text_changed.emit("smok")
	check(not screen._start.disabled and screen.setup.world_seed == GameSetup.seed_from_text("smok"), "a word as the seed")
	for i: int in 600:
		if screen.preview.is_current():
			break
		await wait_frames(1)
	check(screen.preview.is_current() and screen.preview.texture.get_width() == 192, "the preview shows the region")
	check(defs.setup(&"sandbox").starting_families == 6, "the ready set itself did not change")
	var launch: GDScript = load("res://src/game/game_launch.gd")
	launch.set("setup", screen.setup)
	check(launch.call("take") == screen.setup and launch.call("take") != screen.setup, "the game takes the setup once")
	screen.queue_free()
	await wait_frames(2)
