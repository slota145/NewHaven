class_name CraftPanel
extends Control
## What the governor makes in a workshop, on the screen (SmithPanel, PotterPanel, BakerPanel): four cards to choose from, a gauge for the
## heat, and at the end what they have made.

signal chosen(kind: int)

const GAUGE := Vector2(30, 250)
const TOOL_SIZE := 58.0
const DARK := Color(0.12, 0.08, 0.05, 0.8)

var question := ""
var pictures: Array[String] = []
var titles: Array[String] = []
var about: Array[String] = []
var grades: Array[String] = []
var marks: Array[String] = []
var never := ""
var _time := 0.0
var _cards := PanelContainer.new()
var _result := PanelContainer.new()
var _result_box := VBoxContainer.new()
var _buttons: Array[Button] = []
var _bests: Array[Label] = []
var _words: Label
## Paints or what is strewn, below on the screen.
var _bar := PanelContainer.new()
var _tools: Array[Button] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cards.add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(26, 18)))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_cards.add_child(column)
	var head := UiTheme.ink(question, 24)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	for i: int in pictures.size():
		row.add_child(_card(i))
	_words = UiTheme.ink("", 17)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_words)
	add_child(_cards)
	_cards.hide()
	_result.add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(28, 16)))
	_result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result_box.add_theme_constant_override("separation", 3)
	_result.add_child(_result_box)
	add_child(_result)
	_result.hide()
	resized.connect(_arrange)


func _card(i: int) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(190, 214)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: chosen.emit(i))
	TowerPicker.mark(b, false)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(box)
	var picture := UiTheme.picture(UiTheme.icon(pictures[i]), 88)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(picture)
	for one: Array in [[titles[i], 20], [about[i], 15], ["", 15]]:
		var l := UiTheme.ink(one[0], one[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(l)
		if one[0] == "":
			_bests.append(l)
	_buttons.append(b)
	return b


func _arrange() -> void:
	for p: Control in [_cards, _result] as Array[Control]:
		p.reset_size()
	_cards.position = Vector2((size.x - _cards.size.x) * 0.5, maxf(size.y - _cards.size.y - 26.0, 100.0))
	_result.position = Vector2((size.x - _result.size.x) * 0.5, size.y - _result.size.y - 24.0)
	_bar.reset_size()
	# beside the round buttons on the right
	_bar.position = Vector2(minf((size.x - _bar.size.x) * 0.5, size.x - 330.0 - _bar.size.x), size.y - _bar.size.y - 18.0)


## words: below the cards; best: kind -> marks.
func choose(words: String, best: Dictionary[int, int]) -> void:
	show()
	for i: int in _bests.size():
		_bests[i].text = "Najlepsza praca: %d" % best[i] if best.has(i) else never
	_words.text = words
	_cards.show()
	_result.hide()
	_arrange.call_deferred()
	queue_redraw()


func choosing() -> bool:
	return _cards.visible


func cards() -> Control:
	return _cards


func begin() -> void:
	show()
	_cards.hide()
	_result.hide()


func tell(title: String, all: int, each: Array[int], words: String) -> void:
	for c: Node in _result_box.get_children():
		_result_box.remove_child(c)
		c.queue_free()
	var head := UiTheme.ink("%s: %s" % [title, grades[GovernorForge.grade(all)].to_lower()], 24)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_box.add_child(head)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	for i: int in marks.size():
		row.add_child(UiTheme.ink("%s %d" % [marks[i], each[i]], 18))
	_result_box.add_child(row)
	var l := UiTheme.ink("Razem %d/100. %s" % [all, words], 17)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_box.add_child(l)
	_result.show()
	_arrange.call_deferred()
	queue_redraw()


func close() -> void:
	hide()
	_cards.hide()
	_result.hide()
	_bar.hide()


func _process(delta: float) -> void:
	if visible and not _cards.visible:
		_time += delta
		queue_redraw()


## The row for tools; only for those who have some.
func tools() -> HBoxContainer:
	_bar.add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(16, 10)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_bar.add_child(row)
	add_child(_bar)
	_bar.hide()
	return row


func show_tools(yes: bool) -> void:
	if _bar.visible != yes:
		_bar.visible = yes
		_arrange()
	if yes:
		for b: Button in _tools:
			b.queue_redraw()


func _tool(does: Callable, draws: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2.ONE * TOOL_SIZE
	b.focus_mode = Control.FOCUS_NONE
	TowerPicker.mark(b, false)
	b.pressed.connect(func() -> void:
		UiSound.tap()
		does.call())
	b.draw.connect(draws.bind(b))
	_tools.append(b)
	return b


func _chosen(b: Button) -> void:
	b.draw_rect(Rect2(Vector2(3, 3), b.size - Vector2(6, 6)), Color("#c98a1e"), false, 4.0)


## The finger is on the tools, not on the work.
func covers(at: Vector2) -> bool:
	return _bar.visible and _bar.get_rect().grow(8.0).has_point(at)


func gauge() -> Rect2:
	return Rect2(Vector2(44 + UiTheme.side_margin(get_viewport()), size.y - GAUGE.y - 70.0), GAUGE)


func _draw() -> void:
	pass


## A gauge from low to high (°C), in gold what to wait for.
func draw_heat(heat: float, wanted: Vector2, low: float, high: float) -> void:
	var g := gauge()
	var y := func(t: float) -> float: return g.end.y - clampf((t - low) / (high - low), 0.0, 1.0) * g.size.y
	draw_rect(g.grow(7.0), DARK)
	const STEPS := 40
	for i: int in STEPS:
		var t := lerpf(low, high, (i + 0.5) / STEPS)
		draw_rect(Rect2(g.position.x, g.end.y - (i + 1) * g.size.y / STEPS, g.size.x, g.size.y / STEPS + 1.0), SmithView.colour(t))
	# the heat to wait for, in gold
	var right := heat >= wanted.x and heat <= wanted.y
	var from: float = y.call(wanted.y)
	var to: float = y.call(wanted.x)
	draw_rect(Rect2(g.position.x - 5, from, g.size.x + 10, to - from), Color("#ffe27a") if right else Color("#e9b44c"), false, 5.0 if right else 3.0)
	var at: float = y.call(heat)
	draw_colored_polygon(PackedVector2Array([Vector2(g.end.x + 4, at), Vector2(g.end.x + 26, at - 12), Vector2(g.end.x + 26, at + 12)]), DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(g.end.x + 8, at), Vector2(g.end.x + 24, at - 9), Vector2(g.end.x + 24, at + 9)]), Color("#f6e8c8"))
	var font := get_theme_default_font()
	var words := "%d°" % (roundi(heat / 10.0) * 10)
	draw_string_outline(font, Vector2(g.end.x + 30, at + 7), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 7, DARK)
	draw_string(font, Vector2(g.end.x + 30, at + 7), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#f6e8c8"))


## A gauge that is full or empty (0..1).
func _column(g: Rect2, full: float, c: Color, word: String) -> void:
	draw_rect(g.grow(7.0), DARK)
	draw_rect(Rect2(g.position.x, g.end.y - g.size.y * full, g.size.x, g.size.y * full), c)
	var font := get_theme_default_font()
	var at := Vector2(g.position.x - 20, g.end.y + 30)
	draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_CENTER, g.size.x + 40, 18, 7, DARK)
	draw_string(font, at, word, HORIZONTAL_ALIGNMENT_CENTER, g.size.x + 40, 18, Color("#f6e8c8"))
