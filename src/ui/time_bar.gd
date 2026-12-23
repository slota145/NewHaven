class_name TimeBar
extends PanelContainer
## Top bar: date and time, pause, speeds 1×/2×/4×/8×, camera to the north, the game menu.
## Buttons are big enough for a finger (docs/ARCHITECTURE.md: touch-ready from the start).
## Keyboard (handled by the game scene): Space = pause, 1–4 = speed, F3 = debug panel, Esc = menu.

signal menu_pressed
signal north_pressed

const BUTTON_SIZE := Vector2(64, 48)

var _sim: Simulation
var _clock: SimClock
var _date: Label
var _pause: Button
var _speed_buttons: Array[Button] = []


func setup(sim: Simulation, clock: SimClock) -> void:
	_sim = sim
	_clock = clock
	_clock.changed.connect(_refresh_buttons)
	_refresh_buttons()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	margin.add_child(row)
	_date = Label.new()
	_date.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_date.add_theme_font_size_override("font_size", 22)
	_date.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_date)
	_pause = _button("Pauza")
	_pause.pressed.connect(func() -> void: _clock.toggle_pause())
	row.add_child(_pause)
	for i: int in SimClock.SPEEDS.size():
		var b := _button("%d×" % SimClock.SPEEDS[i])
		b.toggle_mode = true
		b.pressed.connect(func() -> void: _clock.set_speed_index(i))
		row.add_child(b)
		_speed_buttons.append(b)
	var north := _button("N")
	north.tooltip_text = "Obróć kamerę na północ (N)"
	north.pressed.connect(north_pressed.emit)
	row.add_child(north)
	var menu := _button("Menu")
	menu.pressed.connect(menu_pressed.emit)
	row.add_child(menu)


func _process(_delta: float) -> void:
	if _sim != null:
		_date.text = _sim.calendar.format(_sim.tick)


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = BUTTON_SIZE
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(UiSound.tap)
	b.add_theme_font_size_override("font_size", 20)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, Color("#ffd98a"))  # the active speed in gold
	return b


func _refresh_buttons() -> void:
	_pause.text = "Graj" if _clock.paused else "Pauza"
	for i: int in _speed_buttons.size():
		_speed_buttons[i].set_pressed_no_signal(not _clock.paused and i == _clock.speed_index)
