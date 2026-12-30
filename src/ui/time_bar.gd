class_name TimeBar
extends HBoxContainer
## The top row: a parchment plaque with the season, the day and the hour, round buttons for the pause and the speeds,
## the goods in the middle (GoodsBar), the hat of the governor (a walk), a compass (turns the camera to the north) and the menu on the right.
## Buttons are big enough for a finger (docs/ARCHITECTURE.md: touch-ready from the start).
## Keyboard (handled by the game scene): Space = pause, 1–4 = speed, F3 = debug panel, Esc = menu.

signal menu_pressed
signal north_pressed
signal stroll_pressed

const HEIGHT := 62.0
const BUTTON := 48.0
const SEASON_SYMBOLS: Array[String] = ["spring", "summer", "autumn", "winter"]

var rig: CameraRig
var _sim: Simulation
var _clock: SimClock
var _date: Label
var _season: Label
var _picture: TextureRect
var _shown := ""
var _pause: Button
var _speed_buttons: Array[Button] = []
var _needle: Control
## Down among the people.
var stroll: Button
var _goods_place: CenterContainer


func setup(sim: Simulation, clock: SimClock) -> void:
	_sim = sim
	_clock = clock
	_clock.changed.connect(_refresh_buttons)
	_refresh_buttons()


func add_goods(goods: Control) -> void:
	_goods_place.add_child(goods)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var side := UiTheme.side_margin(get_viewport())
	offset_left = side
	offset_right = -side
	offset_top = 8
	add_theme_constant_override("separation", 6)
	var plaque := PanelContainer.new()
	plaque.add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(18, 7)))
	plaque.custom_minimum_size = Vector2(222, HEIGHT)
	add_child(plaque)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	plaque.add_child(line)
	_picture = UiTheme.picture(null, 38)
	line.add_child(_picture)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -5)
	line.add_child(words)
	_date = UiTheme.ink("", 21)
	words.add_child(_date)
	_season = UiTheme.ink("", 15)
	_season.add_theme_color_override("font_color", Color("#8a5a30"))
	words.add_child(_season)

	var speeds := PanelContainer.new()
	var board := UiTheme.box("button", 14, Vector2(9, 7))
	speeds.add_theme_stylebox_override("panel", board)
	add_child(speeds)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	speeds.add_child(row)
	_pause = UiTheme.badge(UiTheme.ROUND, BUTTON, "pause")
	_pause.toggle_mode = true
	_pause.tooltip_text = "Pauza (spacja)"
	_pause.pressed.connect(func() -> void: _clock.toggle_pause())
	row.add_child(_pause)
	for i: int in SimClock.SPEEDS.size():
		var b := UiTheme.badge(UiTheme.ROUND, BUTTON, "", "%d×" % SimClock.SPEEDS[i])
		b.toggle_mode = true
		b.tooltip_text = "Prędkość (%d)" % (i + 1)
		b.pressed.connect(func() -> void: _clock.set_speed_index(i))
		row.add_child(b)
		_speed_buttons.append(b)

	_goods_place = CenterContainer.new()
	_goods_place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goods_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_goods_place)

	stroll = UiTheme.badge(UiTheme.RING, 58, "hat")
	stroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stroll.tooltip_text = "Spacer gubernatora (G)"
	stroll.pressed.connect(stroll_pressed.emit)
	add_child(stroll)
	var north := UiTheme.badge(UiTheme.RING, 58)
	north.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	north.tooltip_text = "Obróć kamerę na północ (N)"
	north.pressed.connect(north_pressed.emit)
	add_child(north)
	_needle = Control.new()
	_needle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_needle.position = Vector2(29, 29)
	_needle.draw.connect(_draw_needle)
	north.add_child(_needle)
	var menu := UiTheme.badge(UiTheme.RING, 58, "gear")
	menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu.tooltip_text = "Menu (Esc)"
	menu.pressed.connect(menu_pressed.emit)
	add_child(menu)


## The red end points north.
func _draw_needle() -> void:
	for up: float in [-1.0, 1.0]:
		var tip := Vector2(0, 17.0 * up)
		var color := Color("#c8382c") if up < 0.0 else Color("#8d8478")
		_needle.draw_colored_polygon(PackedVector2Array([tip, Vector2(5.5, 0), Vector2(-5.5, 0)]), color)
		_needle.draw_polyline(PackedVector2Array([Vector2(-5.5, 0), tip, Vector2(5.5, 0)]), UiTheme.INK, 1.5, true)
	_needle.draw_circle(Vector2.ZERO, 2.6, Color("#e9b44c"))


func _process(_delta: float) -> void:
	if _sim == null:
		return
	if rig:
		_needle.rotation = rig.yaw
	var t := _sim.tick
	var cal := _sim.calendar
	_date.text = "Dzień %d · %02d:%02d" % [cal.day(t) + 1, cal.hour(t), cal.minute(t)]
	_season.text = "%s %d/%d, rok %d" % [cal.season_name(t), cal.day_of_season(t) + 1, cal.days_per_season, cal.year(t) + 1]
	var hour := cal.hour(t)
	var rains := _sim.weather.raining()
	_picture.tooltip_text = "Sztorm: statki czekają w porcie do rana" if _sim.weather.stormy() else "Pada deszcz: pola rosną szybciej" if rains else ""
	var symbol := "rain" if rains else "moon" if hour >= 21 or hour < 5 else SEASON_SYMBOLS[cal.season(t)]
	if symbol != _shown:
		_shown = symbol
		_picture.texture = UiTheme.symbol(symbol)


func _refresh_buttons() -> void:
	_pause.icon = UiTheme.symbol("play" if _clock.paused else "pause")
	_pause.set_pressed_no_signal(_clock.paused)
	for i: int in _speed_buttons.size():
		_speed_buttons[i].set_pressed_no_signal(not _clock.paused and i == _clock.speed_index)
