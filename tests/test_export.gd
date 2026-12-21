extends "res://tests/test_base.gd"
## The game as players get it: exports the update pack, runs the game from it and checks that all data is the
## same as in the project, and that a village lives (names, dwellings). The other tests only see source files.


func run() -> void:
	var dir := OS.get_temp_dir().path_join("newhaven_export_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	for preset: String in ["Android", "Linux"]:
		var pack := dir.path_join(preset + ".pck")
		var log: Array = []
		OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--export-pack", preset, pack], log, true)
		check(FileAccess.file_exists(pack), "%s: the pack is exported" % preset)
		_compare(preset, pack)
	remove_tree(dir)
	_village()


func _compare(preset: String, pack: String) -> void:
	var log: Array = []
	# --path to a folder without a project: everything has to come from the pack
	OS.execute(OS.get_executable_path(), ["--headless", "--path", pack.get_base_dir(), "--main-pack", pack,
		"-s", ProjectSettings.globalize_path("res://tests/export_dump.gd")], log, true)
	var text := "" if log.is_empty() else String(log[0])
	check("DUMP END" in text, "%s: the game starts from the pack" % preset)
	var seen: Dictionary[String, bool] = {}
	for line: String in text.split("\n"):
		seen[line.strip_edges()] = true
	var source: PackedStringArray = (load("res://tests/export_dump.gd") as GDScript).call("dump")
	var lost: Array[String] = []
	for line: String in source:
		if not seen.has(line.strip_edges()):
			lost.append(line.left(110))
	check(source.size() > 100 and lost.is_empty(), "%s: all %d values are in the pack %s" % [preset, source.size(), lost.slice(0, 5)])
	check(not "DefDatabase: " in text, "%s: no data problems reported" % preset)


## The data itself: people have names, houses have room.
func _village() -> void:
	check(defs.names.female.size() > 10 and defs.names.male.size() > 10 and defs.names.family.size() > 10, "names to choose from")
	for id: StringName in [&"house_small", &"house_medium", &"house_large"]:
		check(defs.building(id).dwellings.size() == 1 and defs.building(id).dwellings[0] >= 4, "%s has a dwelling" % id)
