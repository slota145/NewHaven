extends "res://tests/test_base.gd"
## The performance test of the sea battle: growing fleets that never stop fighting, a report like that of the other one.


func run() -> void:
	var file := "user://benchmark.txt"
	var before := FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""
	SaveFiles.folder = "user://test_battle_benchmark_saves"
	remove_tree(SaveFiles.folder)
	var bench: GDScript = load("res://src/game/benchmark.gd")
	bench.set("battle", true)
	bench.set("seconds", 0.4)
	(load("res://src/game/game_launch.gd") as GDScript).set("benchmark", true)
	change_scene_to_file("res://scenes/game.tscn")
	await wait_frames(4)
	var game: Node = current_scene
	check(game.benchmark != null and not game.saver.enabled, "the game scene runs the test")
	var reports: Array[String] = []
	game.benchmark.finished.connect(func(r: String) -> void: reports.append(r))
	var start := Time.get_ticks_msec()
	while reports.is_empty() and Time.get_ticks_msec() - start < 90000:
		await process_frame
	check(reports.size() == 1, "it ends")
	if reports.is_empty():
		return
	print(reports[0])
	var rows: Array[PackedStringArray] = []
	for line: String in reports[0].split("\n"):
		if line.contains("\t"):
			rows.append(line.split("\t"))
	var fleets: Array = bench.FLEETS
	check(rows.size() == fleets.size() + 1, "a row for each stage (%d)" % rows.size())
	for i: int in range(1, rows.size()):
		check(rows[i].size() == rows[0].size(), "every column")
		check(int(rows[i][0]) == (fleets[i - 1][0] as Array).size() and int(rows[i][1]) == (fleets[i - 1][1] as Array).size(), "stage %d: %s against %s" % [i, rows[i][0], rows[i][1]])
		check(int(rows[i][2]) >= 4 * (int(rows[i][0]) + int(rows[i][1])), "with their crews (%s)" % rows[i][2])
		check(float(rows[i][3]) > 0.0 and float(rows[i][5]) > 0.0, "both views are measured")
	check(reports[0].contains("bitwa morska") and reports[0].contains("załogi"), "it says what it was, and what takes long")
	await wait_frames(6)
	check(current_scene.get("_screen") != null and current_scene._screen.report == reports[0], "the menu shows the report")
	check(SaveFiles.list().is_empty(), "no game was saved")
	bench.set("battle", false)
	remove_tree(SaveFiles.folder)
	if before == "":
		DirAccess.remove_absolute(file)
	else:
		var f := FileAccess.open(file, FileAccess.WRITE)
		f.store_string(before)
