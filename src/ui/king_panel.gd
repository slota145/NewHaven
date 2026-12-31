class_name KingPanel
extends CenterContainer
## What the king writes after a battle on the open sea: thanks either way, for a victory or for keeping the enemy busy.

const INSIDE := 520.0

var paper: PanelContainer
var _stack: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper = PanelContainer.new()
	paper.add_theme_stylebox_override("panel", UiTheme.box("letters/paper", 26, Vector2(34, 26)))
	add_child(paper)
	_stack = VBoxContainer.new()
	_stack.add_theme_constant_override("separation", 12)
	paper.add_child(_stack)
	visible = false


## fresh: this victory brought the first flag of its level.
func show_letter(def: CommissionDef, won: bool, fresh: bool, gold := 0) -> void:
	for old: Node in _stack.get_children():
		_stack.remove_child(old)
		old.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	_stack.add_child(head)
	head.add_child(UiTheme.picture(load(UiTheme.PATH + "letters/king.png"), 104))
	var title := UiTheme.title("Król Bogumił pisze", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(title)
	head.add_child(UiTheme.picture(load(UiTheme.PATH + "letters/seal_crown.png"), 72))
	var text := UiTheme.lines(INSIDE, 22)
	text.text = def.thanks if won else def.comfort
	_stack.add_child(text)
	if won:
		_line(UiTheme.icon("good_gold"), "%d złota leży w ładowni. Zejdzie na ląd, gdy okręt wróci do pomostu." % (gold if gold else def.gold))
		if fresh:
			_line(UiTheme.symbol("ship"), "Zdobyta bandera zawisła nad tablicą zleceń w porcie.")
	else:
		_line(UiTheme.symbol("anchor"), "Nic nie przepadło. Na tablicy wisi już następne zlecenie.")
	var ok := UiStyle.button("Miło z jego strony", Vector2(0, 54), 21)
	for state: String in ["normal", "hover"]:
		ok.add_theme_stylebox_override(state, UiTheme.box("button_gold", 14, Vector2(14, 6)))
	ok.pressed.connect(hide)
	_stack.add_child(ok)
	show()


func _line(picture: Texture2D, words: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_stack.add_child(row)
	row.add_child(UiTheme.picture(picture, 36))
	var text := UiTheme.ink(words, 19)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = INSIDE - 46.0
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_FILL
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(text)
