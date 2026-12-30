extends "res://tests/test_base.gd"
## Real touches, sent through the whole game: what is tapped is chosen and what is dragged moves, also after a finger was lifted
## where the tools could not see it (over a button, in the menu, while the governor walks).

var _game: Node
var _taps := 0


func run() -> void:
	SoundSettings.file = "user://test_touch.cfg"
	GovernorLook.new().keep()
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	(load("res://src/game/game_launch.gd") as GDScript).set("setup", setup)
	root.size = Vector2i(1280, 720)
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child(_game)
	_game.saver.enabled = false
	_game.runner.clock.set_paused(true)
	var tool: BuildTool = _game.build_tool
	for one: Signal in [tool.selected, tool.person_tapped, tool.boat_tapped]:
		one.connect(func(_id: int) -> void: _taps += 1)
	for one: Signal in [tool.ship_tapped, tool.spring_tapped]:
		one.connect(func() -> void: _taps += 1)
	await wait_frames(3)
	await _works("at the start")

	# into the walk and up again with real fingers
	_game.start_stroll()
	await wait_frames(3)
	check(_game.stroll.on, "the governor walks")
	_touch(Vector2(150, 560), true)
	_touch(_middle(_game.stroll.controls.knobs()[2]), true, 1)
	_touch(_middle(_game.stroll.controls.knobs()[2]), false, 1)
	_touch(Vector2(150, 560), false)
	await wait_frames(2)
	check(not _game.stroll.on, "and is up again")
	await _works("after a walk")

	var village: Vector3 = _game.rig.target
	await _sails()
	_game.rig.target = village  # (there is nothing to tap on the open sea)
	await _works("after sailing")

	# the walk starts while a finger is on the map
	_touch(Vector2(500, 300), true)
	_game.start_stroll()
	_touch(Vector2(500, 300), false)
	_game._back()
	await _works("after a walk that began with a finger on the map")
	_touch(Vector2(500, 300), true, 1)
	_game.open_menu()
	_touch(Vector2(500, 300), false, 1)
	_game.close_menu()
	await wait_frames(2)
	await _works("after the menu")
	# lifted over a button of the top row
	_touch(Vector2(500, 300), true)
	_touch(Vector2(330, 38), false)
	await _works("after a finger lifted over a button")
	# the phone took the screen away in the middle of a touch
	_touch(Vector2(500, 300), true, 2)
	root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _works("after another app")
	# two fingers are still for the camera
	tool.start(&"house_small")
	var place := tool.origin
	_touch(Vector2(500, 300), true)
	_touch(Vector2(700, 300), true, 1)
	_touch(Vector2(700, 300), false, 1)
	_touch(Vector2(500, 300), false)
	check(tool.origin == place, "two fingers do not build")
	tool.cancel()
	_game.free()
	DirAccess.remove_absolute(SoundSettings.file)
	SoundSettings.file = "user://settings.cfg"


## The lever of the sails under one thumb, the wheel under the other.
func _sails() -> void:
	var sim: Simulation = _game.runner.simulation
	var mode: StrollMode = _game.stroll
	var boat := Boat.new()
	boat.id = 1
	boat.kind = &"cog"
	boat.name = "Próba"
	boat.phase = Boat.Phase.HELM
	boat.add_key(sim.tick, Vector2(RegionShape.of(sim.region).bay_x, sim.region.size + 10.0), 0.0)
	sim.fleet.boats[1] = boat
	sim.governor.helm.aboard = 1
	_game.start_stroll()
	mode.ship._asked_for = 1
	mode.step(0.05)
	mode.step(0.05)
	await wait_frames(2)
	var c := mode.controls
	check(mode.ship.state == HelmMode.State.STEERING and c.at_sea and c.lever().is_visible_in_tree(), "at the helm, with the lever")
	var from := c.lever().get_global_rect().position
	var wide := StrollControls.LEVER
	_touch(from + Vector2(wide.x * 0.5, 16), true, 1)
	check(c.sails == 1.0, "all sails (%.2f)" % c.sails)
	_touch(c._home(), true)
	_touch(from + Vector2(wide.x * 0.5, 16), false, 1)
	check(c.sails == 1.0 and c.rudder() == 0.0, "they stay when the thumb is gone")
	var d := InputEventScreenDrag.new()
	d.position = c._home() + Vector2(60, -60)
	root.push_input(d, true)
	check(c.rudder() > 0.7 and c.sails == 1.0, "the other thumb only steers (%.2f)" % c.rudder())
	for i: int in 60:
		mode.step(0.05)
	check(mode.ship.helm.sail == 1.0 and c.sails_set == 1.0 and mode.ship.helm.speed > 2.0 and mode.ship.helm.yaw < -0.2, "and the ship obeys both")
	_touch(d.position, false)
	_touch(from + Vector2(wide.x * 0.5, wide.y * StrollControls.FURLED - 4.0), true, 1)
	check(c.sails == 0.0, "furled")
	d.index = 1
	d.position = from + Vector2(wide.x * 0.5, wide.y - 6.0)
	root.push_input(d, true)
	_touch(d.position, false, 1)
	for i: int in 200:
		mode.step(0.05)
	check(c.sails == -1.0 and mode.ship.helm.speed < 0.0, "astern")
	_game._back()
	check(not mode.on and not c.at_sea and not c.lever().visible, "ashore")
	for much: float in [1.0, 0.5, 0.0, -1.0]:
		check(is_equal_approx(StrollControls.much_at(StrollControls.lever_at(much)), much), "the lever shows what it says")


func _works(when: String) -> void:
	var tool: BuildTool = _game.build_tool
	for i: int in 80:
		_game.rig._process(0.05)
	await wait_frames(1)
	_taps = 0
	_touch(Vector2(640, 330), true)
	_touch(Vector2(640, 330), false)
	check(_taps == 1, "a tap is felt %s (%d)" % [when, _taps])
	tool.start(&"house_small")
	await wait_frames(3)
	check(_game.build_bar._placing.get_global_rect().size.y < 140.0, "the plank below is low (%s)" % _game.build_bar._placing.get_global_rect())
	var before := tool.origin
	# a place on the screen where the preview is and no panel
	var at := Vector2.INF
	for y: int in range(140, 460, 12):
		for x: int in range(300, 950, 12):
			if at == Vector2.INF and tool._cell_at(Vector2(x, y)) == before:
				at = Vector2(x, y)
	check(at != Vector2.INF, "the preview is in the picture")
	_touch(at, true)
	var looked: Vector3 = _game.rig.target
	for i: int in 10:
		at += Vector2(16, 0)
		var d := InputEventScreenDrag.new()
		d.position = at
		d.relative = Vector2(16, 0)
		root.push_input(d, true)
	_touch(at, false)
	check(tool.origin != before and _game.rig.target == looked, "the preview follows the finger %s, the camera does not (%s)" % [when, tool.origin - before])
	tool.cancel()
	await wait_frames(1)


func _touch(at: Vector2, down: bool, index := 0) -> void:
	var t := InputEventScreenTouch.new()
	t.index = index
	t.position = at
	t.pressed = down
	root.push_input(t, true)


func _middle(of: Control) -> Vector2:
	return of.position + of.pivot_offset
