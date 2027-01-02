extends "res://tests/test_base.gd"
## Sounds: every recording is there, tools sound when they hit, places sound like what lies around them, volumes are kept.


func run() -> void:
	var bad: Array[String] = []
	var bytes := 0
	for r: String in SoundBook.recordings():
		var s := SoundBook.stream(r)
		if s == null or s.get_length() < 0.2:
			bad.append(r)
	for f: String in DirAccess.get_files_at(SoundBook.FOLDER):
		if f.ends_with(".ogg"):
			bytes += FileAccess.get_file_as_bytes(SoundBook.FOLDER + f).size()
	check(bad.is_empty(), "every recording can be played %s" % str(bad))
	check(bytes < 15 * 1024 * 1024, "all sounds together stay small for the phone: %.1f MB" % (bytes / 1048576.0))
	_strikes()
	_places()
	_settings()
	await _in_game()


## One hit in every stroke, whatever the frame rate.
func _strikes() -> void:
	for kind: int in SoundBook.STRIKES:
		var row: Array = SoundBook.STRIKES[kind]
		check(SoundBook.SOUNDS.has(row[1]), "pose %d has a sound" % kind)
		for frames: int in [9, 37, 83]:
			var n := 0
			var before := kind + 0.0
			for i: int in range(1, frames * 4 + 1):
				var now := kind + fposmod(float(i) / frames, 1.0) * 0.999
				n += 1 if SoundBook.strike(before, now) == row[1] else 0
				before = now
			var each: int = (row[0] as Array).size()
			check(absi(n - 4 * each) <= 1, "pose %d at %d frames a stroke: %d hits in 4 strokes" % [kind, frames, n])
	check(SoundBook.strike(1.2, 24.9) == &"" and SoundBook.strike(1.7, 1.9) == &"" and SoundBook.strike(-1.0, 24.9) == &"", "no hit when somebody only takes up the axe")
	check(SoundBook.strike(58.97, 59.0) == &"bow" and SoundBook.strike(59.0, 59.0) == &"", "the bow sounds once, when the arrow goes")
	check(SoundBook.strike(24.5, 24.5) == &"", "nothing while the game is paused")


func _places() -> void:
	var a := Ambience.Around.new()
	a.sea = 0.6
	check(Ambience.mix(a)[&"sea"] > 0.8 and Ambience.mix(a)[&"forest"] == 0.0, "by the sea one hears the sea")
	a = Ambience.Around.new()
	a.trees = 0.2
	var wood := Ambience.mix(a)
	check(wood[&"forest"] > 0.8 and wood[&"sea"] == 0.0 and wood[&"night"] == 0.0, "in the wood the wood")
	a.night = 1.0
	check(Ambience.mix(a)[&"night"] > 0.8 and Ambience.mix(a)[&"forest"] == 0.0, "crickets at night, birds are silent")
	a.season = 3
	check(Ambience.mix(a)[&"night"] == 0.0 and Ambience.mix(a)[&"winter"] > 0.5, "no crickets in winter, only wind")
	var setup := GameSetup.new()
	setup.world_seed = 4242
	var sim := Simulation.new(defs.get("balance"), setup, defs.get("buildings"), defs.get("terrains"), defs.get("names"))
	var size := sim.region.size
	var coast := Ambience.look(sim, Vector2(size * 0.5, size - 3.0))
	check(coast.sea > 0.35, "the south edge lies at the sea: %.2f" % coast.sea)
	var seas := 0.0
	var rivers := 0.0
	for x: int in range(6, size, 6):
		var up := Ambience.look(sim, Vector2(x, size * 0.2))
		seas = maxf(seas, up.sea)
		rivers = maxf(rivers, up.river)
	check(rivers > 0.12 and seas < 0.08, "inland the water is a river, not the sea: %.2f %.2f" % [rivers, seas])


func _settings() -> void:
	SoundSettings.prepare()
	var before := SoundSettings.file
	SoundSettings.file = "user://test_settings.cfg"
	SoundSettings.set_volume(SoundSettings.MUSIC, 0)
	SoundSettings.set_volume(SoundSettings.WORK, 50)
	SoundSettings.save()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(SoundSettings.MUSIC)), "0% is silence")
	SoundSettings.volumes.clear()
	SoundSettings.prepare()
	check(SoundSettings.volume(SoundSettings.MUSIC) == 0 and SoundSettings.volume(SoundSettings.WORK) == 50 and SoundSettings.volume(SoundSettings.NATURE) == 80,
		"volumes are kept %s" % str(SoundSettings.volumes))
	check(AudioServer.bus_count == SoundSettings.BUSES.size(), "each bus is made once")
	DirAccess.remove_absolute(SoundSettings.file)
	SoundSettings.volumes.clear()
	SoundSettings.file = before
	SoundSettings.prepare()


## In a running game: hits near the camera are heard, far ones and those at 8× are not.
func _in_game() -> void:
	var game: Node = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var s: SoundView = game.get("sounds")
	var rig: CameraRig = game.get("rig")
	var runner: SimRunner = game.get("runner")
	rig.distance = 25.0
	rig.snap()
	await process_frame
	var near := rig.target
	s.heard.clear()
	s.hear(1, 24.7, near)
	s.hear(1, 24.85, near)
	check(s.heard.size() == 1 and s.heard[0] == &"axe", "an axe at work is heard %s" % str(s.heard))
	s.hear(2, 34.7, near + Vector3(90, 0, 0))
	s.hear(2, 34.85, near + Vector3(90, 0, 0))
	runner.clock.set_speed_index(3)
	s.hear(3, 40.7, near)
	s.hear(3, 40.85, near)
	check(s.heard.size() == 1, "nothing from far away nor at 8× %s" % str(s.heard))
	runner.clock.set_speed_index(0)
	s.tree(77, 0.2, near)
	s.tree(77, 3.0, near)
	s.tree(77, FellingView.FALL_TICKS - 0.5, near)
	s.tree(77, FellingView.FALL_TICKS + 1.0, near)
	check(s.heard.count(&"tree_falls") == 1 and s.heard.count(&"tree_lands") == 1, "a tree falls and lands once")
	for i: int in 60:
		s.play(StringName(SoundBook.SOUNDS.keys()[i % SoundBook.SOUNDS.size()]), near)
	var busy := 0
	for c: Node in s.get_children():
		busy += 1 if c is AudioStreamPlayer3D and (c as AudioStreamPlayer3D).playing else 0
	check(busy <= SoundView.VOICES + 9, "never too many voices: %d" % busy)
	# loops: they go to the nearest things that sound, two of a kind at most
	var fires: Dictionary[int, Vector3] = {5: near, 6: near + Vector3(4, 0, 0), 7: near + Vector3(9, 0, 0), 8: near + Vector3(300, 0, 0)}
	s._choose(&"mill", fires)
	var on: Array[int] = []
	for l: SoundView.Loop in s._loops:
		if l.what == &"mill":
			on.append(l.source)
	check(on == [5, 6] or on == [6, 5], "the two nearest mills are heard %s" % str(on))
	runner.clock.set_paused(false)
	await wait_frames(20)
	check(s.ambience.wanted.size() == Ambience.ORDER.size(), "the place has its sound")
	var screen := SoundScreen.new()
	root.add_child(screen)
	await process_frame
	check(screen.sliders.size() == 5, "a slider for everything")
	SoundSettings.file = "user://test_settings.cfg"
	screen.free()
	DirAccess.remove_absolute("user://test_settings.cfg")
	SoundSettings.file = "user://settings.cfg"
	game.free()
