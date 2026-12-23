class_name SoundScreen
extends ColorRect
## Settings. Volumes: a slider for everything and one for each kind of sound. Heard at once, kept on this device.
## And how often the people of the settlement talk by themselves.

signal back_pressed
signal test_pressed

const NAMES: Dictionary[StringName, String] = {
	SoundSettings.ALL: "Wszystko",
	SoundSettings.MUSIC: "Muzyka",
	SoundSettings.NATURE: "Morze, las i ptaki",
	SoundSettings.WORK: "Praca i życie osady",
	SoundSettings.INTERFACE: "Przyciski i wieści",
}

const SYMBOLS: Dictionary[StringName, String] = {
	SoundSettings.ALL: "speaker",
	SoundSettings.MUSIC: "note",
	SoundSettings.NATURE: "autumn",
	SoundSettings.WORK: "hammer",
	SoundSettings.INTERFACE: "bell",
}

## The performance test is offered too (only in the main menu).
var with_test := false
var sliders: Dictionary[StringName, HSlider] = {}
var talk: Button


func _ready() -> void:
	color = Color(0.05, 0.09, 0.12, 0.6)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(34, 22)))
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	column.add_child(UiTheme.ribbon("Ustawienia"))
	for bus: StringName in SoundSettings.BUSES:
		column.add_child(_row(bus))
	column.add_child(_talk_row())
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	if with_test:
		var test := UiStyle.button("Test wydajności", Vector2(220, 58), 22)
		test.pressed.connect(test_pressed.emit)
		row.add_child(test)
	var back := UiStyle.button("Gotowe", Vector2(260, 58), 24)
	back.pressed.connect(back_pressed.emit)
	row.add_child(back)


## A button that goes through the choices.
func _talk_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_name(row, "people", "Dymki mieszkańców")
	talk = UiStyle.button(TalkSettings.NAMES[TalkSettings.mode()], Vector2(300, 52))
	talk.pressed.connect(func() -> void:
		TalkSettings.set_mode((TalkSettings.mode() + 1) % TalkSettings.NAMES.size() as TalkSettings.Mode)
		talk.text = TalkSettings.NAMES[TalkSettings.mode()])
	row.add_child(talk)
	return row


func _exit_tree() -> void:
	SoundSettings.save()


func _row(bus: StringName) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_name(row, SYMBOLS[bus], NAMES[bus])
	var slider := HSlider.new()
	slider.max_value = 100
	slider.step = 5
	slider.value = SoundSettings.volume(bus)
	slider.custom_minimum_size = Vector2(300, 52)
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)
	var shown := UiTheme.ink("%d%%" % int(slider.value), 20)
	shown.custom_minimum_size = Vector2(62, 0)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(shown)
	slider.value_changed.connect(func(v: float) -> void:
		SoundSettings.set_volume(bus, int(v))
		shown.text = "%d%%" % int(v)
		if bus == SoundSettings.INTERFACE or bus == SoundSettings.ALL:
			UiSound.play(&"tap", 120))
	sliders[bus] = slider
	return row


static func _name(row: HBoxContainer, symbol: String, text: String) -> void:
	row.add_child(UiTheme.picture(UiTheme.symbol(symbol), 38))
	var title := UiTheme.ink(text, 20)
	title.custom_minimum_size = Vector2(200, 0)
	row.add_child(title)
