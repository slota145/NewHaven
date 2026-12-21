extends Node
## The game screen: runs a new simulation and shows its region in 3D (milestone M2) with the day/night
## light, the seasons, the camera, the time bar and the debug panel (F3).

const MENU_SCENE := "res://scenes/main_menu.tscn"

## Seed of the region; 0 = random (screenshots and tests set it before the scene is ready).
static var world_seed := 0

var runner: SimRunner
var region_view: RegionView
var rig: CameraRig
var _debug: Label


func _ready() -> void:
	runner = SimRunner.new()
	runner.name = "SimRunner"
	add_child(runner)
	runner.start_new(DefDatabase.balance, world_seed if world_seed > 0 else randi_range(1, 999999))
	var sim := runner.simulation
	var map := sim.region

	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	region_view = RegionView.new()
	world.add_child(region_view)
	region_view.build(map, DefDatabase.terrains)
	var day_night := DayNightView.new()
	world.add_child(day_night)
	day_night.setup(sim, runner.clock, region_view)

	rig = CameraRig.new()
	rig.bounds = Rect2(0, 0, map.size, map.size)
	rig.ground_height = func(x: float, z: float) -> float: return map.height_m(floori(x), floori(z))
	rig.target = Vector3(map.size * 0.5, 0.0, map.size * 0.55)
	rig.distance = 70.0
	world.add_child(rig)
	var input := CameraInput.new()
	input.rig = rig
	add_child(input)

	var ui := CanvasLayer.new()
	add_child(ui)
	var bar := TimeBar.new()
	ui.add_child(bar)
	bar.setup(sim, runner.clock)
	bar.menu_pressed.connect(_back_to_menu)
	bar.north_pressed.connect(rig.face_north)
	_debug = Label.new()
	_debug.position = Vector2(12, 84)
	_debug.add_theme_font_size_override("font_size", 16)
	_debug.add_theme_color_override("font_outline_color", Color.BLACK)
	_debug.add_theme_constant_override("outline_size", 4)
	_debug.visible = false
	ui.add_child(_debug)


func _process(_delta: float) -> void:
	if _debug.visible:
		var sim := runner.simulation
		_debug.text = ("tick %d\nprędkość %s\nticków/s %.1f (cel %.1f)\nzaplanowane zdarzenia %d\n"
			+ "region %d × %d m, ziarno %d\nkawałki %d, trójkąty %d, drzewa %d\nFPS %d") % [
			sim.tick, "pauza" if runner.clock.paused else "%d×" % runner.clock.speed(),
			runner.measured_rate, 0.0 if runner.clock.paused else runner.clock.base_rate * runner.clock.speed(),
			sim.scheduler.size(), sim.region.size, sim.region.size, sim.world_seed,
			region_view.chunks, region_view.triangles, sim.region.tree_cells.size(),
			Engine.get_frames_per_second()]


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_SPACE:
			runner.clock.toggle_pause()
		KEY_1, KEY_2, KEY_3, KEY_4:
			runner.clock.set_speed_index(key.physical_keycode - KEY_1)
		KEY_F3:
			_debug.visible = not _debug.visible
		KEY_ESCAPE:
			_back_to_menu()
		_:
			return
	get_viewport().set_input_as_handled()


func _back_to_menu() -> void:
	get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
