class_name SoundScreen
extends ColorRect
## Settings. Volumes: a slider for everything and one for each kind of sound. Heard at once, kept on this device.
## And how often the people of the settlement talk by themselves.

signal back_pressed

const NAMES: Dictionary[StringName, String] = {
	SoundSettings.ALL: "Wszystko",
	SoundSettings.MUSIC: "Muzyka",
	SoundSettings.NATURE: "Morze, las i ptaki",
	SoundSettings.WORK: "Praca i życie osady",
	SoundSettings.INTERFACE: "Przyciski i wieści",
}

var sliders: Dictionary[StringName, HSlider] = {}
var talk: Button


func _ready() -> void:
	color = Color(0.05, 0.09, 0.12, 0.75)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(UiStyle.margin(column, 24))
	var title := UiStyle.label("Ustawienia", 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var knob := _knob(38)
	for bus: StringName in SoundSettings.BUSES:
		column.add_child(_row(bus, knob))
	column.add_child(_talk_row())
	var back := UiStyle.button("Gotowe", Vector2(360, 60), 24)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(back_pressed.emit)
	column.add_child(back)


## A button that goes through the choices.
func _talk_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var title := UiStyle.label("Dymki mieszkańców", 20)
	title.custom_minimum_size = Vector2(210, 0)
	row.add_child(title)
	talk = UiStyle.button(TalkSettings.NAMES[TalkSettings.mode()], Vector2(300, 52))
	talk.pressed.connect(func() -> void:
		TalkSettings.set_mode((TalkSettings.mode() + 1) % TalkSettings.NAMES.size() as TalkSettings.Mode)
		talk.text = TalkSettings.NAMES[TalkSettings.mode()])
	row.add_child(talk)
	return row


func _exit_tree() -> void:
	SoundSettings.save()


func _row(bus: StringName, knob: Texture2D) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var title := UiStyle.label(NAMES[bus], 20)
	title.custom_minimum_size = Vector2(210, 0)
	row.add_child(title)
	var slider := HSlider.new()
	slider.max_value = 100
	slider.step = 5
	slider.value = SoundSettings.volume(bus)
	slider.custom_minimum_size = Vector2(300, 52)
	slider.focus_mode = Control.FOCUS_NONE
	for icon: String in ["grabber", "grabber_highlight"]:
		slider.add_theme_icon_override(icon, knob)
	row.add_child(slider)
	var shown := UiStyle.label("%d%%" % int(slider.value), 20)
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


## A round golden knob, big enough for a finger.
static func _knob(size: int) -> Texture2D:
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var middle := (size - 1) * 0.5
	for y: int in size:
		for x: int in size:
			var d := Vector2(x - middle, y - middle).length()
			var c := UiStyle.GOLD if d < middle - 3.5 else Color("#7a5232")
			c.a = clampf(middle - d + 0.5, 0.0, 1.0)
			image.set_pixel(x, y, c)
	return ImageTexture.create_from_image(image)
