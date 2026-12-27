extends "res://tests/test_base.gd"
## Rising above the land turns it into a map: the camera goes there only when it is asked twice and never stays halfway, the
## drawing lies exactly over the land, shows the trees that stand and knows older regions, and a tap goes back down.


func run() -> void:
	_camera()
	_chart()
	_old_region()
	await _game()


func _rig() -> CameraRig:
	var rig := CameraRig.new()
	root.add_child(rig)
	rig.set_process(false)
	rig.bounds = Rect2(0, 0, 128, 168)
	rig.highest = 1700.0
	rig.roam = 400.0
	rig.target = Vector3(64, 0, 64)
	rig.distance = 150.0
	rig.snap()
	return rig


func _pass(rig: CameraRig, seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		rig._process(1.0 / 60.0)


func _camera() -> void:
	var rig := _rig()
	rig.zoom(1.0 / 0.88)
	rig.zoom(1.05)
	check(rig.distance == rig.farthest and not rig.on_map(), "the view stops at the top of the land")
	_pass(rig, 1.0)
	rig.zoom(1.0 / 0.88)
	check(not rig.on_map(), "one turn of the wheel is not enough")
	rig.zoom(1.0 / 0.88)
	check(rig.on_map(), "a second one lifts it onto the map")
	_pass(rig, 3.0)
	check(is_equal_approx(rig.distance, rig.farthest * CameraRig.MAP_ALL) and rig.map_part() > 0.99, "and there it goes all the way (%.2f)" % rig.map_part())
	rig.zoom(0.9)
	_pass(rig, 3.0)
	check(is_equal_approx(rig.distance, rig.farthest) and rig.map_part() == 0.0, "a turn back leads all the way down")
	rig.yaw = 1.0
	rig.zoom(100.0)
	_pass(rig, 4.0)
	check(is_equal_approx(rig.distance, rig.highest) and rig.camera.global_basis.y.dot(Vector3.FORWARD) > 0.99, "high up the north is at the top")
	rig.rotate_by(0.5)
	check(rig.yaw == 1.0, "and nothing turns the map")
	rig.move(-300.0, 0.0)
	check(rig.target.x == 0.0 and is_equal_approx(rig.drift.x, -236.0), "the look goes beyond the region, the target does not")
	rig.move(-3000.0, 0.0)
	check(rig.drift.x > -401.0, "but not into the middle of nowhere")
	rig.move(500.0, 0.0)
	check(rig.drift.x == 0.0 and rig.target.x > 0.0, "and comes back the same way")
	rig.move(-400.0, 0.0)
	rig.zoom(0.0001)
	_pass(rig, 3.0)
	check(rig.drift == Vector2.ZERO and rig._shown_target.x >= -0.01 and rig.yaw == 1.0, "down on the land all is as it was")
	rig.free()


func _sim(s: int, size: int, land: StringName) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = s
	setup.region_size = size
	setup.land = land
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _chart() -> void:
	var sim := _sim(77, 128, &"woods")
	var map := sim.region
	var chart := LandChart.of(sim, 0.25)
	chart.draw()
	var wrong := 0
	for z: int in range(2, 128, 4):
		for x: int in range(2, 128, 4):
			var here := chart.at(Vector2(x, z))
			wrong += 1 if (here.r < 0.0 or here.g < 0.0) != map.is_water(x, z) and absf(here.r) > 4.0 and here.g > 4.0 else 0
	check(wrong == 0, "water where there is water (%d places wrong)" % wrong)
	check(chart.stamps.size() == LandChart.LEVELS and not chart.stamps[0].is_empty() and not chart.stamps[4].is_empty(), "trees for every height")
	var before := _inside(chart, 0)
	for cell: int in map.tree_cells:
		map.removed_trees[cell] = true
	var bare := LandChart.of(sim, 0.25)
	bare.draw()
	check(before > 100 and _inside(bare, 0) == 0, "felled woods are gone from the map (%d drawn trees before)" % before)
	check(bare.stamps[2].size() > 0, "the woods beyond the region stand")
	# north to south, so that nearer ones cover the further
	var last := -INF
	var sorted := true
	for i: int in range(0, chart.stamps[1].size(), LandChart.NUMBERS):
		sorted = sorted and chart.stamps[1][i + 9] >= last - 0.1
		last = chart.stamps[1][i + 9]
	check(sorted, "the southern ones stand in front")
	var high := LandChart.of(sim, 1.0)
	high.draw()
	check(high.stamps[0].is_empty() and not high.stamps[2].is_empty(), "nothing is drawn for heights that are not used")


## Drawn trees in the region.
func _inside(chart: LandChart, level: int) -> int:
	var n := 0
	var all := chart.stamps[level]
	for i: int in range(0, all.size(), LandChart.NUMBERS):
		if all[i + 11] < 5.0 and Rect2(0, 0, chart.size, chart.size).has_point(Vector2(all[i + 8], all[i + 9])):
			n += 1
	return n


func _old_region() -> void:
	for version: int in [1, 3]:
		var sim := _sim(42, 128, &"plain")
		sim.region = RegionGenerator.generate(42, 128, version)
		var chart := LandChart.of(sim, 0.25)
		chart.draw()
		var wrong := 0
		for z: int in range(2, 128, 4):
			for x: int in range(2, 128, 4):
				wrong += 1 if (chart.at(Vector2(x, z)).r < 0.0) != sim.region.is_water(x, z) else 0
		check(wrong == 0 and _inside(chart, 0) > 50, "a region of version %d is drawn from its own ground (%d wrong)" % [version, wrong])


func _game() -> void:
	var launch: GDScript = load("res://src/game/game_launch.gd")
	launch.set("at_once", true)
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 77
	launch.set("setup", setup)
	change_scene_to_file("res://scenes/game.tscn")
	await wait_frames(4)
	var game: Node = current_scene
	var map: Control = game.parchment
	var rig: CameraRig = game.rig
	check(not map.visible and map.chart == null and rig.highest > rig.farthest, "at first there is only the land")
	game.build_tool.start(&"house_small")
	map.toggle()
	rig.snap()
	for i: int in 1500:
		await wait_frames(1)
		if map.is_drawn():
			break
	await wait_frames(3)
	check(map.on and map.chart != null and not game.build_tool.active() and not game.build_bar.visible, "on the map the tools are put away")
	check(root.disable_3d, "the land below is not drawn")
	check(map.stage == 0, "a camp")
	# the drawing lies where the camera sees the land
	var worst := 0.0
	for d: float in [rig.farthest * 1.1, rig.farthest * 1.7, 1500.0]:
		rig.set_process(false)
		rig.distance = d
		rig.snap()
		map._look()
		for at: Vector2 in [Vector2(20, 30), Vector2(100, 90), Vector2(64, 64)]:
			var seen := rig.camera.unproject_position(Vector3(at.x, map._sim.region.water_level_m() + 0.5, at.y))
			worst = maxf(worst, seen.distance_to(map.on_screen(at)))
			worst = maxf(worst, map.on_land(map.on_screen(at)).distance_to(at) / 10.0)
	check(worst < 1.0, "the drawing lies exactly over the land (%.2f pixels off)" % worst)
	rig.set_process(true)
	map._process(0.1)
	await wait_frames(2)
	var saved: Dictionary = game.saver._state()
	check(float(saved["view"]["distance"]) == rig.farthest, "a save looks at the land, not at the map")
	var mist := [false]
	map.nobody_there.connect(func() -> void: mist[0] = true)
	map.tap(map.on_screen(Vector2(-500, 64)))
	check(mist[0] and rig.distance > 1000.0, "nobody has been out there")
	map.tap(map.on_screen(map.heart()))
	check(rig.distance == 70.0, "a tap on the settlement leads home")
	rig.distance = rig.farthest * 1.7
	rig.snap()
	map._look()
	map._emblem = Rect2()
	map.tap(map.on_screen(Vector2(20, 20)))
	check(rig.distance == 70.0 and Vector2(rig.target.x, rig.target.z).distance_to(Vector2(20, 20)) < 1.0, "a tap goes down to the place")
	rig.snap()
	await wait_frames(3)
	check(not map.on and not map.visible and not root.disable_3d and game.build_bar.visible, "and the land is back")
	game._back()
	check(game.menu != null, "back opens the menu on the land")
	game.close_menu()
	map.toggle()
	rig.snap()
	await wait_frames(3)
	game.open_menu()
	game.close_menu()
	check(game.build_tool.process_mode == Node.PROCESS_MODE_DISABLED, "the tools sleep on the map also after the menu")
	game._back()
	check(game.menu == null and not rig.on_map(), "on the map it leads down")
	rig.snap()
	await wait_frames(3)
	check(game.build_tool.process_mode == Node.PROCESS_MODE_INHERIT, "the tools work again")
	map.toggle()
	rig.snap()
	await wait_frames(3)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await wait_frames(4)
	check(not root.disable_3d, "leaving from the map leaves nothing behind")
