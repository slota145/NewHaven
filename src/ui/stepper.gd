class_name Stepper
extends HBoxContainer
## A setting on one line: name, "−", value, "+". Made for fingers; holding a button keeps changing the value.

signal changed(value: int)

const REPEAT_DELAY := 0.4
const REPEAT_EVERY := 0.07

var value := 0
var min_value := 0
var max_value := 10
var step := 1
## Optional: func(value: int) -> String.
var formatter: Callable
var _name := ""
var _value_label: Label
var _minus: Button
var _plus: Button
var _held := 0
var _hold_time := 0.0
var _repeated := false


func _init(p_name: String, p_min: int, p_max: int, p_step: int = 1, p_formatter: Callable = Callable()) -> void:
	_name = p_name
	min_value = p_min
	max_value = p_max
	step = p_step
	formatter = p_formatter
	add_theme_constant_override("separation", 6)
	var title := UiStyle.label(_name, 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(title)
	_minus = _button("−", -1)
	_value_label = UiStyle.label("", 18)
	_value_label.custom_minimum_size = Vector2(170, 0)
	_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_value_label)
	_plus = _button("+", 1)
	_show()


## Room for the value (narrow panels need less).
func set_value_width(width: float) -> void:
	_value_label.custom_minimum_size.x = width


## Sets the value without telling anyone (choosing a preset).
func set_value(v: int) -> void:
	value = clampi(v, min_value, max_value)
	_show()


## A picture before the name.
func set_picture(texture: Texture2D) -> void:
	var r := UiTheme.picture(texture, 36)
	add_child(r)
	move_child(r, 0)


func set_max(v: int) -> void:
	max_value = v
	set_value(value)


func change(direction: int) -> void:
	var before := value
	# to the next multiple of the step, so 999 - 10 gives 990
	var next := (floori(float(value) / step) + 1) * step if direction > 0 else (ceili(float(value) / step) - 1) * step
	set_value(next)
	if value != before:
		changed.emit(value)


func _process(delta: float) -> void:
	if _held == 0:
		return
	if not (_minus if _held < 0 else _plus).is_pressed():
		_held = 0  # the press turned into scrolling the list
		return
	_hold_time += delta
	while _held != 0 and _hold_time >= REPEAT_DELAY:
		_hold_time -= REPEAT_EVERY
		_repeated = true
		change(_held)


func _button(text: String, direction: int) -> Button:
	var b := UiStyle.button(text, Vector2(52, 46), 22)
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # dragging over it still scrolls the list
	b.pressed.connect(func() -> void:
		if not _repeated:
			change(direction))
	b.button_down.connect(func() -> void:
		_held = direction
		_hold_time = 0.0
		_repeated = false)
	b.button_up.connect(func() -> void: _held = 0)
	add_child(b)
	return b


func _show() -> void:
	_value_label.text = formatter.call(value) if formatter.is_valid() else str(value)
	_minus.disabled = value <= min_value
	_plus.disabled = value >= max_value
	if (_held < 0 and _minus.disabled) or (_held > 0 and _plus.disabled):
		_held = 0
