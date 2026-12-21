extends Control
## The game screen (milestone M1): runs a new simulation, shows the time of day and the season,
## the time bar and the debug panel. M2 replaces the flat sky with the 3D region.

const MENU_SCENE := "res://scenes/main_menu.tscn"

var runner: SimRunner
var _debug: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	runner = SimRunner.new()
	runner.name = "SimRunner"
	add_child(runner)
	runner.start_new(DefDatabase.balance)

	var sky := SkyView.new()
	add_child(sky)
	sky.setup(runner.simulation, runner.clock)

	var bar := TimeBar.new()
	add_child(bar)
	bar.setup(runner.simulation, runner.clock)
	bar.menu_pressed.connect(_back_to_menu)

	_debug = Label.new()
	_debug.position = Vector2(12, 84)
	_debug.add_theme_font_size_override("font_size", 16)
	_debug.add_theme_color_override("font_outline_color", Color.BLACK)
	_debug.add_theme_constant_override("outline_size", 4)
	_debug.visible = false
	add_child(_debug)


func _process(_delta: float) -> void:
	if _debug.visible:
		var sim := runner.simulation
		_debug.text = "tick %d\nprędkość %s\nticków/s %.1f (cel %.1f)\nzaplanowane zdarzenia %d\nFPS %d" % [
			sim.tick, "pauza" if runner.clock.paused else "%d×" % runner.clock.speed(),
			runner.measured_rate, 0.0 if runner.clock.paused else runner.clock.base_rate * runner.clock.speed(),
			sim.scheduler.size(), Engine.get_frames_per_second()]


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
