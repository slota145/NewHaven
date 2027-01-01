class_name BuildCard
extends Button
## A parchment card in the building chest: a picture, a name and the cost in goods (red when there is too little).

const SIZE := Vector2(126, 152)
## Still wide enough for the longest name.
const NARROWEST := 87.0

## What it costs; 0 = "some of it", shown without a number.
var cost: Dictionary[StringName, int] = {}
var _numbers: Dictionary[StringName, Label] = {}
var _title: Label
var _note: Label


func _init(picture: Texture2D, title: String, p_cost: Dictionary[StringName, int], note := "") -> void:
	cost = p_cost
	theme_type_variation = UiTheme.CARD
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_PASS  # dragging over the cards scrolls them
	pressed.connect(UiSound.tap)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 0)
	add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_top = 9
	stack.offset_bottom = -12
	stack.add_child(UiTheme.picture(picture, 84))
	var name_ := UiTheme.ink(title, 17 if title.length() < 12 else 15)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(name_)
	_title = name_
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 3)
	stack.add_child(row)
	# two goods and an area need smaller letters
	var tight := note != "" and cost.size() > 1
	if tight:
		row.add_theme_constant_override("separation", 1)
	for good: StringName in cost:
		row.add_child(UiTheme.picture(UiTheme.icon("good_" + good), 17 if tight else 22))
		if cost[good]:
			var n := UiTheme.ink(str(cost[good]), 13 if tight else 16)
			row.add_child(n)
			_numbers[good] = n
	if note != "":
		_note = UiTheme.ink(note, 12 if tight else 15)
		row.add_child(_note)


## A little tag in the corner: this land gives more there, or has it alone.
func praise(text: String, color := GiftRow.GREEN) -> void:
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := StyleBoxFlat.new()
	look.bg_color = color
	look.border_color = UiTheme.OUTLINE
	look.set_border_width_all(2)
	look.set_corner_radius_all(8)
	look.content_margin_left = 6
	look.content_margin_right = 6
	tag.add_theme_stylebox_override("panel", look)
	var l := UiTheme.ink(text, 15)
	l.add_theme_color_override("font_color", Color("#fff3d0"))
	tag.add_child(l)
	add_child(tag)
	tag.anchor_left = 1.0
	tag.anchor_right = 1.0
	tag.offset_left = -6
	tag.offset_right = -6
	tag.offset_top = 6
	tag.offset_bottom = 6
	tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN


## A little narrower among many cards; a long name gets smaller letters then.
func widen(width: float) -> void:
	custom_minimum_size.x = width
	if _title.text.length() >= 12:
		_title.add_theme_font_size_override("font_size", 15 if width > 118.0 else 13 if width > 104.0 else 12 if width > 92.0 else 11)
	elif width < 104.0:
		_title.add_theme_font_size_override("font_size", 15 if width > 92.0 or _title.text.length() < 8 else 13)
	if _note and width < 104.0 and _note.text.length() > 8:
		_note.add_theme_font_size_override("font_size", 12)


func refresh(stock: Stockpile) -> void:
	for good: StringName in _numbers:
		_numbers[good].add_theme_color_override("font_color", UiTheme.INK if stock.amount(good) >= cost[good] else GoodsBar.RED)
