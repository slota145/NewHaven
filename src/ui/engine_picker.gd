class_name EnginePicker
extends HBoxContainer
## Which gun or engine: a picture for each.

signal changed

const PICTURES: Array[Array] = [["engine_cannon", "Działo: strzela daleko i prosto, potrzebuje prochu"], ["engine_ballista", "Balista: mała, zwrotna, mieści się na każdym murze"], ["engine_mangonel", "Mangonela: sypie garścią kamieni"], ["engine_trebuchet", "Trebusz: rzuca najdalej, potrzebuje platformy albo bastionu"]]

var kind := 0
var _buttons: Array[Button] = []


func _init() -> void:
	add_theme_constant_override("separation", 6)
	alignment = BoxContainer.ALIGNMENT_CENTER
	for i: int in PICTURES.size():
		var b := TowerPicker.picture(PICTURES[i][0], PICTURES[i][1])
		b.pressed.connect(func() -> void:
			kind = i
			_show()
			changed.emit())
		add_child(b)
		_buttons.append(b)
	_show()


func choose(k: int) -> void:
	kind = k
	_show()


func _show() -> void:
	for i: int in _buttons.size():
		TowerPicker.mark(_buttons[i], i == kind)
