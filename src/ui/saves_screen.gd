class_name SavesScreen
extends ColorRect
## The list of saved games, for loading (main menu, game menu) or saving (game menu): picture, name, date in
## the game and in the world. Deleting and overwriting ask for a second press.

signal back_pressed
signal load_pressed(path: String)
## over: the file to replace, or "" for a new save.
signal save_pressed(title: String, over: String)

const SURE := "Na pewno?"

var saving := false
var suggested_name := ""
var name_edit: LineEdit
var _list: VBoxContainer
var _note: Label
## The button waiting for its second press, and its usual text.
var _asked: Button
var _asked_text := ""


func _ready() -> void:
	color = Color(0.1, 0.17, 0.22, 0.97)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	var margin := UiStyle.margin(column, 20)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	column.add_child(top)
	var title := UiStyle.label("Zapisz grę" if saving else "Wczytaj grę", 32)
	top.add_child(title)
	_note = UiStyle.label("", 18)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(_note)
	var back := UiStyle.button("Wróć", Vector2(120, 52))
	back.pressed.connect(back_pressed.emit)
	top.add_child(back)
	if saving:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		column.add_child(row)
		name_edit = LineEdit.new()
		name_edit.text = suggested_name
		name_edit.max_length = 40
		name_edit.placeholder_text = "Nazwa zapisu"
		name_edit.custom_minimum_size = Vector2(0, 52)
		name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_edit.add_theme_font_size_override("font_size", 22)
		row.add_child(name_edit)
		var add := UiStyle.button("Zapisz jako nowy", Vector2(220, 52))
		add.pressed.connect(func() -> void: save_pressed.emit(_title(suggested_name), ""))
		row.add_child(add)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	refresh()


func show_note(text: String, bad := false) -> void:
	_note.text = text
	_note.add_theme_color_override("font_color", UiStyle.BAD if bad else UiStyle.GOLD)


func refresh() -> void:
	_asked = null
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for save: SaveFiles.Info in SaveFiles.list():
		if not (saving and save.auto):
			_list.add_child(_card(save))
	if _list.get_child_count() == 0:
		_list.add_child(UiStyle.label("Nie ma jeszcze żadnych zapisów.", 20))


## How many saves are listed.
func shown() -> int:
	return _list.get_children().filter(func(n: Node) -> bool: return n is PanelContainer).size()


func _title(fallback: String) -> String:
	var t := name_edit.text.strip_edges()
	return t if t != "" else fallback


func _card(save: SaveFiles.Info) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(UiStyle.margin(row))
	var frame := TextureRect.new()
	frame.custom_minimum_size = Vector2(160, 90)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var image := SaveFiles.picture(save.path)
	if image:
		frame.texture = ImageTexture.create_from_image(image)
	row.add_child(frame)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(texts)
	var head := UiStyle.label(save.title + (" · autozapis" if save.auto else ""), 22)
	head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if not save.auto:
		head.add_theme_color_override("font_color", UiStyle.GOLD)
	texts.add_child(head)
	match save.problem:
		SaveFiles.Problem.NONE:
			texts.add_child(UiStyle.label("%s · Ludność %d" % [save.date, save.people], 18))
		SaveFiles.Problem.DAMAGED:
			texts.add_child(UiStyle.label("Uszkodzony zapis", 18))
		SaveFiles.Problem.TOO_NEW:
			texts.add_child(UiStyle.label("Zapis z nowszej wersji gry: najpierw zaktualizuj grę", 18))
	texts.add_child(UiStyle.label("Zapisano " + time_text(save.saved_at), 16))
	if saving:
		_add_button(row, "Nadpisz", true, func() -> void: save_pressed.emit(save.title, save.path))
	elif save.problem == SaveFiles.Problem.NONE:
		_add_button(row, "Wczytaj", false, func() -> void: load_pressed.emit(save.path))
	_add_button(row, "Usuń", true, func() -> void:
		var error := SaveFiles.delete(save.path)
		show_note("Usunięto zapis." if error == OK else "Nie udało się usunąć zapisu.", error != OK)
		refresh())
	return card


func _add_button(row: HBoxContainer, text: String, ask: bool, action: Callable) -> void:
	var b := UiStyle.button(text, Vector2(130, 56))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # dragging over the buttons scrolls the list
	b.pressed.connect(func() -> void:
		if ask and _asked != b:
			if _asked:
				_asked.text = _asked_text
			_asked = b
			_asked_text = text
			b.text = SURE
		else:
			action.call())
	row.add_child(b)


## "22.12.2026, 14:05" in the player's time zone.
static func time_text(unix: float) -> String:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(floori(unix) + bias)
	return "%02d.%02d.%d, %02d:%02d" % [d["day"], d["month"], d["year"], d["hour"], d["minute"]]
