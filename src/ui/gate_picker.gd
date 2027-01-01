class_name GatePicker
extends HBoxContainer
## The form of a castle gate: a picture for every kind, and buttons for its height, its top and the drawbridge.

signal changed

## [picture, name, CastleTower.Form]
const FORMS: Array[Array] = [["single", "Wieża bramna", CastleTower.Form.GATE], ["twin", "Brama między dwiema wieżami", CastleTower.Form.TWIN],
	["water", "Brama wodna z łańcuchem, dla okrętów", CastleTower.Form.WATER], ["postern", "Furtka w murze, tylko dla pieszych", CastleTower.Form.POSTERN]]
const BRIDGES: Array[String] = ["Most: nie", "Most: tak"]

var form: int = CastleTower.Form.GATE
var storeys := 2
var top := 0
var bridge := false
var _buttons: Array[Button] = []
var _height: Button
var _top: Button
var _bridge: Button


func _init() -> void:
	add_theme_constant_override("separation", 6)
	alignment = BoxContainer.ALIGNMENT_CENTER
	for one: Array in FORMS:
		var b := TowerPicker.picture("gate_" + one[0], one[1])
		b.pressed.connect(func() -> void:
			form = one[2]
			_say())
		add_child(b)
		_buttons.append(b)
	_height = UiStyle.button(TowerPicker.HEIGHTS[1], Vector2(190, 52))
	_height.pressed.connect(func() -> void:
		storeys = storeys % CastleTower.MOST + 1
		_say())
	add_child(_height)
	_top = UiStyle.button(TowerPicker.TOPS[0], Vector2(140, 52))
	_top.tooltip_text = "Blanki, niebieski dach z wieżyczkami i złotym słońcem albo drewniany ganek"
	_top.pressed.connect(func() -> void:
		top = (top + 1) % TowerPicker.TOPS.size()
		_say())
	add_child(_top)
	_bridge = UiStyle.button(BRIDGES[0], Vector2(120, 52))
	_bridge.tooltip_text = "Most zwodzony na łańcuchach, 5 m przed bramą: nad fosą, nad wodą albo po prostu na trawie"
	_bridge.pressed.connect(func() -> void:
		bridge = not bridge
		_say())
	add_child(_bridge)
	_show()


func _say() -> void:
	_show()
	changed.emit()


func choose(p_form: int, p_storeys: int, p_top: int, p_bridge: bool) -> void:
	form = p_form
	storeys = p_storeys
	top = p_top
	bridge = p_bridge
	_show()


func _show() -> void:
	for i: int in _buttons.size():
		TowerPicker.mark(_buttons[i], FORMS[i][2] == form)
	_height.text = TowerPicker.HEIGHTS[storeys - 1]
	_top.text = TowerPicker.TOPS[top]
	_bridge.text = BRIDGES[int(bridge)]
	_height.disabled = form == CastleTower.Form.POSTERN
	_top.disabled = form == CastleTower.Form.POSTERN
	_bridge.disabled = form in [CastleTower.Form.POSTERN, CastleTower.Form.WATER]
