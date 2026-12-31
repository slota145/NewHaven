class_name GameMenu
extends ColorRect
## The menu inside the game (the game waits meanwhile): back to the game, save, load, settings, leave.

signal resume_pressed
signal save_pressed
signal load_pressed
signal sound_pressed
signal leave_pressed

var _note: Label
## Nothing here can be saved: a trial battle.
var trial := false


func _ready() -> void:
	color = Color(0.05, 0.09, 0.12, 0.6)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(UiStyle.margin(column, 14))
	column.add_child(UiTheme.ribbon("Przerwa"))
	for item: Array in [["Wróć do gry", resume_pressed], ["Zapisz grę", save_pressed],
			["Wczytaj grę", load_pressed], ["Ustawienia", sound_pressed], ["Wyjdź do menu", leave_pressed]]:
		if trial and item[1] in [save_pressed, load_pressed]:
			continue
		var b := UiStyle.button(item[0], Vector2(360, 60), 24)
		var chosen: Signal = item[1]
		b.pressed.connect(func() -> void: chosen.emit())
		column.add_child(b)
	_note = UiStyle.label("To tylko próba: niczego nie zapisujemy i nic nie przepada." if trial else "Przy wyjściu gra zapisuje się sama.", 16)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_note)


func show_problem(text: String) -> void:
	_note.text = text
	_note.add_theme_color_override("font_color", UiStyle.BAD)
