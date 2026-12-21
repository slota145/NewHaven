extends SceneTree
## Screenshots of the menu and the game screen at chosen times (to check the look without a phone).
## Needs a window: tools/screenshot.sh (Linux, also in the cloud) or
## godot --path . --resolution 1280x720 -s res://tools/screenshot.gd -- <output folder>

## [file name, day, hour, minute, show debug, camera yaw (degrees), camera distance]
const SHOTS: Array[Array] = [
	["game_overview", 8, 13, 0, false, -35.0, 170.0],
	["game_summer_noon", 8, 12, 0, false, -35.0, 95.0],
	["game_spring_morning", 1, 8, 30, false, 40.0, 55.0],
	["game_autumn_afternoon", 14, 15, 0, false, 160.0, 45.0],
	["game_winter_noon", 20, 11, 0, false, -120.0, 70.0],
	["game_summer_evening", 9, 18, 50, false, -60.0, 30.0],
	["game_night", 10, 23, 0, true, -35.0, 80.0],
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
	var game_script: GDScript = load("res://src/game/game_scene.gd")
	game_script.set("world_seed", int(args[1]) if args.size() > 1 else 1234)
	change_scene_to_file("res://scenes/game.tscn")
	await _frames(10)
	var game: Node = current_scene
	var runner: SimRunner = game.runner
	var rig: CameraRig = game.rig
	runner.clock.set_paused(true)
	for shot: Array in SHOTS:
		rig.yaw = deg_to_rad(shot[5])
		rig.distance = shot[6]
		rig.snap()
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
