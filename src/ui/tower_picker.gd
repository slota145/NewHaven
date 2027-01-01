class_name TowerPicker
extends HBoxContainer
## The form of a castle tower: a picture for every shape, and buttons for its height and its top.

signal changed

const SHAPES: Array[Array] = [["round", "Okrągła"], ["square", "Kwadratowa"], ["octagon", "Ośmiokątna"], ["half", "Półokrągła, otwarta od dziedzińca"], ["bastion", "Bastion: niski i szeroki, na działa"]]
const HEIGHTS: Array[String] = ["Wysokość: niska", "Wysokość: średnia", "Wysokość: wysoka"]
const TOPS: Array[String] = ["Góra: blanki", "Góra: dach", "Góra: ganek"]

var shape := 0
var storeys := 2
var top := 0
var _buttons: Array[Button] = []
var _height: Button
var _top: Button


func _init() -> void:
	add_theme_constant_override("separation", 6)
	alignment = BoxContainer.ALIGNMENT_CENTER
	for i: int in SHAPES.size():
		var b := picture("tower_" + SHAPES[i][0], SHAPES[i][1])
		b.pressed.connect(func() -> void:
			shape = i
			_show()
			changed.emit())
		add_child(b)
		_buttons.append(b)
	_height = UiStyle.button(HEIGHTS[1], Vector2(190, 52))
	_height.pressed.connect(func() -> void:
		storeys = storeys % CastleTower.MOST + 1
		_show()
		changed.emit())
	add_child(_height)
	_top = UiStyle.button(TOPS[0], Vector2(160, 52))
	_top.tooltip_text = "Blanki, niebieski dach z naszą flagą albo drewniany ganek"
	_top.pressed.connect(func() -> void:
		top = (top + 1) % TOPS.size()
		_show()
		changed.emit())
	add_child(_top)
	_show()


## A button with a picture to choose a form.
static func picture(icon_name: String, what: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(74, 58)
	b.icon = UiTheme.icon(icon_name)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = what
	return b


static func mark(b: Button, chosen: bool) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#fff3d2") if chosen else Color("#e2c893")
	box.set_border_width_all(4 if chosen else 2)
	box.border_color = Color("#e0a024") if chosen else Color("#8a5c36")
	box.set_corner_radius_all(7)
	box.set_content_margin_all(3)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, box)


func choose(p_shape: int, p_storeys: int, p_top: int) -> void:
	shape = p_shape
	storeys = p_storeys
	top = p_top
	_show()


func _show() -> void:
	for i: int in _buttons.size():
		mark(_buttons[i], i == shape)
	var solid := shape == CastleTower.Shape.BASTION
	_height.text = HEIGHTS[storeys - 1]
	_top.text = TOPS[top]
	_height.disabled = solid
	_top.disabled = solid
