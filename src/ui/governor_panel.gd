class_name GovernorPanel
extends PanelContainer
## The wardrobe of the governor: every tap shows at once on the figure, which stands beside it.

signal changed
signal closed

const SWATCH := 44.0
const WIDTH := 412.0

var look: GovernorLook
var _rows: VBoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(20, 12)))
	custom_minimum_size.x = WIDTH
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	get_viewport().size_changed.connect(_settle)
	minimum_size_changed.connect(_settle)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 5)
	add_child(_rows)
	hide()


func open(with: GovernorLook) -> void:
	look = with
	_fill()
	show()


func close() -> void:
	if not visible:
		return
	hide()
	look.keep()
	closed.emit()


func _fill() -> void:
	for old: Node in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	var head := HBoxContainer.new()
	var title := UiTheme.title("Garderoba", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiTheme.seal_close(close))
	_rows.add_child(head)
	_words("Kto", ["Pan", "Pani"], 1 if look.female else 0, func(i: int) -> void: look.female = i == 1)
	_words("Fryzura", _names(look.styles()), look.style, func(i: int) -> void: look.style = i)
	if not look.female:
		_words("Zarost", _names(GovernorLook.BEARDS), look.beard, func(i: int) -> void: look.beard = i)
	_colours("Cera", GovernorLook.SKINS, &"skin")
	_colours("Włosy", GovernorLook.HAIRS, &"hair")
	_colours("Płaszcz", GovernorLook.COATS, &"coat")
	_colours("Kapelusz", GovernorLook.HATS, &"hat")
	_colours("Pióro", GovernorLook.FEATHERS, &"feather")
	_settle()


## In the middle of what the bar at the top leaves.
func _settle() -> void:
	reset_size()
	var top := TimeBar.HEIGHT + 14.0
	position = Vector2(UiTheme.side_margin(get_viewport()) + 60.0, top + maxf((get_viewport_rect().size.y - top - size.y) * 0.5, 0.0))


static func _names(from: Array[Array]) -> Array[String]:
	var out: Array[String] = []
	for one: Array in from:
		out.append(String(one[0]))
	return out


func _row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.custom_minimum_size.y = SWATCH
	var label := UiTheme.ink(text, 18)
	label.custom_minimum_size.x = 86
	row.add_child(label)
	_rows.add_child(row)
	return row


func _words(text: String, choices: Array[String], now: int, choose: Callable) -> void:
	var row := _row(text)
	for i: int in choices.size():
		var b := UiStyle.button(choices[i], Vector2(84, SWATCH), 17)
		b.toggle_mode = true
		b.set_pressed_no_signal(i == now)
		b.pressed.connect(func() -> void:
			choose.call(i)
			_changed())
		row.add_child(b)


func _colours(text: String, choices: Array[Color], what: StringName) -> void:
	var row := _row(text)
	for i: int in choices.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(SWATCH, SWATCH)
		b.focus_mode = Control.FOCUS_NONE
		var chosen: bool = look.get(what) == i
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = choices[i]
			box.set_corner_radius_all(9)
			box.set_border_width_all(4 if chosen else 2)
			box.border_color = Color("#e3a92f") if chosen else Color("#6b4527")
			box.set_expand_margin_all(0.0 if chosen else -3.0)
			b.add_theme_stylebox_override(state, box)
		b.pressed.connect(func() -> void:
			UiSound.tap()
			look.set(what, i)
			_changed())
		row.add_child(b)


func _changed() -> void:
	changed.emit()
	_fill.call_deferred()
