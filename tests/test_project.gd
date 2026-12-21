extends "res://tests/test_base.gd"
## Project rules from docs/ARCHITECTURE.md that a machine can check:
## - the simulation (src/sim) and the definitions (src/defs, src/core) never reach the view or the UI,
## - every script under src/ is statically typed (the project turns untyped declarations into errors).


func run() -> void:
	var bad: Array[String] = []
	for dir: String in ["res://src/sim", "res://src/defs", "res://src/core"]:
		for path: String in scripts_in(dir):
			var text := FileAccess.get_file_as_string(path)
			if text.contains("res://src/view") or text.contains("res://src/ui") or text.contains("res://scenes"):
				bad.append(path)
	check(bad.is_empty(), "sim/defs/core do not depend on view or UI %s" % str(bad))
	check(int(ProjectSettings.get_setting("debug/gdscript/warnings/untyped_declaration")) == 2,
		"untyped declarations are errors")
	check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "mobile", "Mobile renderer")
	var version := str(ProjectSettings.get_setting("application/config/version"))
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	check(presets.contains('version/name="%s"' % version), "Android version name matches project version")


static func scripts_in(dir: String) -> Array[String]:
	var out: Array[String] = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(scripts_in(dir.path_join(sub)))
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			out.append(dir.path_join(file))
	return out
