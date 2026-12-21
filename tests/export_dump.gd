extends SceneTree
## Not a test itself: prints every definition as the running game sees it, one "DEF <path> <property> <value>"
## line each. test_export.gd runs it on the exported pack and compares it with the source data.


func _initialize() -> void:
	_print_all.call_deferred()


func _print_all() -> void:
	for line: String in dump():
		print(line)
	print("DUMP END")
	quit()


static func dump() -> PackedStringArray:
	var out := PackedStringArray()
	for folder: String in ResourceLoader.list_directory("res://data"):
		var dir := "res://data".path_join(folder.trim_suffix("/"))
		for file_name: String in ResourceLoader.list_directory(dir):
			var path := dir.path_join(file_name)
			var res: Resource = load(path)
			if res == null:
				out.append("DEF %s MISSING" % path)
				continue
			for p: Dictionary in res.get_property_list():
				if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(p["usage"]) & PROPERTY_USAGE_STORAGE:
					out.append("DEF %s %s %s" % [path, p["name"], var_to_str(res.get(p["name"])).replace("\n", " ")])
	out.sort()
	return out
