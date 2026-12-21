extends SceneTree
## Screenshots of the menu and the game screen at chosen times (to check the look without a phone).
## Needs a window: tools/screenshot.sh (Linux, also in the cloud) or
## godot --path . --resolution 1280x720 -s res://tools/screenshot.gd -- <output folder>

## [file name, day, hour, minute, show debug]
const SHOTS: Array[Array] = [
	["game_spring_dawn", 1, 6, 30, false],
	["game_summer_noon", 8, 12, 0, false],
	["game_autumn_evening", 14, 18, 40, false],
	["game_winter_night", 20, 23, 0, true],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://screenshots"
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(10)
	_save(out, "menu")
	change_scene_to_file("res://scenes/game.tscn")
	await _frames(10)
	var game: Node = current_scene
	var runner: SimRunner = game.runner
	runner.clock.set_paused(true)
	for shot: Array in SHOTS:
		runner.simulation.tick = int(shot[1]) * GameCalendar.MINUTES_PER_DAY + int(shot[2]) * 60 + int(shot[3])
		(game.get("_debug") as Label).visible = shot[4]
		await _frames(5)
		_save(out, shot[0])
	quit()


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _save(out: String, file_name: String) -> void:
	var path := out.path_join(file_name + ".png")
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
