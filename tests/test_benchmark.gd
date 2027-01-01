extends "res://tests/test_base.gd"
## The performance test from the menu: runs its stages, reports them, keeps the report, never saves a game.


func run() -> void:
	var file := "user://benchmark.txt"
	var before := FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""
	SaveFiles.folder = "user://test_benchmark_saves"
	remove_tree(SaveFiles.folder)
	var bench: GDScript = load("res://src/game/benchmark.gd")
	var few: Array[int] = [1, 2]
	bench.set("stages", few)
	bench.set("seconds", 0.2)
	(load("res://src/game/game_launch.gd") as GDScript).set("benchmark", true)
	change_scene_to_file("res://scenes/game.tscn")
	await wait_frames(4)
	var game: Node = current_scene
	check(game.benchmark != null and not game.saver.enabled, "the game scene runs the test")
	var reports: Array[String] = []
	var walls: Array[int] = [0]
	var towers: Array[int] = [0]
	game.benchmark.finished.connect(func(r: String) -> void:
		towers[0] = game.runner.simulation.walls.towers.list.size()
		walls[0] = game.runner.simulation.walls.cells.size()
		reports.append(r))
	var start := Time.get_ticks_msec()
	while reports.is_empty() and Time.get_ticks_msec() - start < 90000:
		await process_frame
	check(reports.size() == 1, "it ends")
	if reports.is_empty():
		return
	print(reports[0])
	check(walls[0] > 500 and towers[0] >= 8, "with a castle (%d, %d towers)" % [walls[0], towers[0]])
	var rows: Array[PackedStringArray] = []
	for line: String in reports[0].split("\n"):
		if line.contains("\t"):
			rows.append(line.split("\t"))
	check(rows.size() == 3 and rows[1].size() == rows[0].size(), "a row for each stage")
	check(int(rows[1][0]) >= 40 and int(rows[2][0]) >= 80, "with more people each time (%s, %s)" % [rows[1][0], rows[2][0]])
	var unit: int = bench.UNIT.size()
	var first: int = unit + bench.PORT.size() + bench.COURT.size() + bench.MORE[0].size()
	check(int(rows[1][1]) == first and int(rows[2][1]) == first + unit + bench.MORE[1].size(), "every building found its place (%s, %s)" % [rows[1][1], rows[2][1]])
	check(int(rows[1][2]) > 15 and int(rows[2][2]) > int(rows[1][2]), "with their animals (%s, %s)" % [rows[1][2], rows[2][2]])
	var all: Array = bench.UNIT + bench.PORT + bench.COURT.keys()
	for more: Array in bench.MORE:
		all.append_array(more)
	var missing: Array = root.get_node("DefDatabase").buildings.keys().filter(func(id: StringName) -> bool: return id not in all)
	check(missing.is_empty(), "every kind of building is in it %s" % str(missing))
	await wait_frames(6)
	check(current_scene.get("_screen") != null and current_scene._screen.report == reports[0], "the menu shows the report")
	current_scene._close_screen()
	check(current_scene.open_benchmark().report == reports[0], "and keeps it for later")
	check(SaveFiles.list().is_empty(), "no game was saved")
	remove_tree(SaveFiles.folder)
	if before == "":
		DirAccess.remove_absolute(file)
	else:
		var f := FileAccess.open(file, FileAccess.WRITE)
		f.store_string(before)
