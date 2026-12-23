class_name CropPicker
extends HBoxContainer
## The vegetables of a garden to choose from, as a row of pictures; the chosen one has a golden frame.

signal picked(crop: StringName)

var current: StringName = Crops.MIXED
var _buttons: Dictionary[StringName, Button] = {}


func _init(side: float, gap := 4) -> void:
	add_theme_constant_override("separation", gap)
	for crop: StringName in Crops.CHOICES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(side, side)
		b.icon = picture(crop)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = name_of(crop)
		b.pressed.connect(func() -> void:
			choose(crop)
			picked.emit(crop))
		add_child(b)
		_buttons[crop] = b
	choose(current)


func choose(crop: StringName) -> void:
	current = crop if _buttons.has(crop) else Crops.MIXED
	for c: StringName in _buttons:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("#fff3d2") if c == current else Color("#e2c893")
		box.set_border_width_all(4 if c == current else 2)
		box.border_color = Color("#e0a024") if c == current else Color("#8a5c36")
		box.set_corner_radius_all(7)
		box.set_content_margin_all(4)
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			_buttons[c].add_theme_stylebox_override(state, box)


static func picture(crop: StringName) -> Texture2D:
	return UiTheme.icon("good_vegetables" if crop == Crops.MIXED else "good_" + crop)


static func name_of(crop: StringName) -> String:
	return "Po trochu wszystkiego" if crop == Crops.MIXED else {&"carrots": "Marchew", &"onions": "Cebula", &"beans": "Fasola",
		&"pumpkins": "Dynie", &"cabbages": "Kapusta", &"turnips": "Rzepa"}.get(crop, "") as String
