class_name BookPanel
extends Control
## The Book of Privileges, open on the harbour master's desk (assets/concepts/ui/letters_screen_v01.jpg): bookmarks for
## the five parts, on the left page the medallions of its privileges joined by lines, on the right page the chosen one:
## what it gives, what has to be sent, and a button to send it.

## Parts of the book: [PrivilegeDef.tab, name, symbol].
const TABS: Array[Array] = [
	[&"port", "Port i okręty", "anchor"],
	[&"fields", "Pola i zwierzęta", "wheat"],
	[&"crafts", "Rzemiosło", "hammer"],
	[&"town", "Osada", "house"],
	[&"beauty", "Ozdoby", "rose"]]
const BOOK := Vector2(1060, 570)
## The pages inside their printed frames.
const LEFT := Rect2(92, 40, 410, 462)
const RIGHT := Rect2(566, 48, 400, 450)
const MARK := Vector2(76, 98)
const MARK_ON := Vector2(76, 126)
const MEDAL := 72.0
## The place of one medallion with its name; the first one starts here.
const STEP := Vector2(136, 111)
const TREE := Vector2(93, 164)
const PALE := Color("#8a6a48")

var tab: StringName = &"port"
## The privilege on the right page.
var shown: StringName

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _marks: Array[TextureButton] = []
var _name: Label
var _tree: Control
var _page: VBoxContainer
var _state := ""


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -BOOK.x * 0.5
	offset_right = BOOK.x * 0.5
	offset_top = TimeBar.HEIGHT + 12.0
	offset_bottom = offset_top + BOOK.y
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := TextureRect.new()
	back.texture = load(UiTheme.PATH + "book/open.png")
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_tree = Control.new()
	_tree.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree.draw.connect(_draw_lines)
	add_child(_tree)
	for i: int in TABS.size():
		var b := TextureButton.new()
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.position = Vector2(LEFT.position.x + 3 + i * 82, 0)
		b.tooltip_text = TABS[i][1]
		b.pressed.connect(func() -> void:
			UiSound.tap()
			turn(TABS[i][0]))
		var symbol := UiTheme.picture(UiTheme.symbol(TABS[i][2]), 46)
		symbol.position = Vector2(15, 24)
		if TABS[i][0] == &"port":
			symbol.modulate = Color(1.7, 1.7, 1.6)  # grey iron on navy cloth
		b.add_child(symbol)
		add_child(b)
		_marks.append(b)
	_name = UiTheme.title("", 24)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.position = Vector2(LEFT.position.x, 126)
	_name.size = Vector2(LEFT.size.x, 34)
	add_child(_name)
	_page = VBoxContainer.new()
	_page.position = RIGHT.position
	_page.size = RIGHT.size
	_page.add_theme_constant_override("separation", 5)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	var close := UiTheme.seal_close(hide)
	close.position = Vector2(BOOK.x - 74, 2)
	add_child(close)
	visible = false


func toggle() -> void:
	visible = not visible
	if visible:
		if _sim.privileges.chosen != &"":
			tab = _sim.privileges.def(_sim.privileges.chosen).tab
			shown = _sim.privileges.chosen
		turn(tab, shown)


## Opens a part of the book at a privilege (or at the first one worth reading).
func turn(to: StringName, privilege: StringName = &"") -> void:
	tab = to
	shown = privilege
	var def := _sim.privileges.def(privilege)
	if def == null or def.tab != tab:
		var list := _of_tab()
		shown = list[0] if not list.is_empty() else &""
		for id: StringName in list:
			if _sim.privileges.available(id):
				shown = id
				break
	_refresh()


## Privileges of the open part, from left to right.
func _of_tab() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in _sim.privilege_defs:
		if _sim.privilege_defs[id].tab == tab:
			out.append(id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		var p := _sim.privilege_defs[a].place
		var q := _sim.privilege_defs[b].place
		return p.x < q.x if p.x != q.x else p.y < q.y)
	return out


func _process(_delta: float) -> void:
	if visible and _sim:
		_refresh()


func _refresh() -> void:
	var state := _describe()
	if state == _state:
		return
	_state = state
	for i: int in TABS.size():
		var on: bool = TABS[i][0] == tab
		_marks[i].texture_normal = load(UiTheme.PATH + "book/mark_%s%s.png" % [TABS[i][0], "_on" if on else ""])
		_marks[i].size = MARK_ON if on else MARK
		if on:
			_name.text = TABS[i][1]
	for old: Node in _tree.get_children() + _page.get_children():
		old.get_parent().remove_child(old)
		old.queue_free()
	for id: StringName in _of_tab():
		_tree.add_child(_medal(id))
	_tree.queue_redraw()
	_fill_page()


## Everything that can be seen, to know when to write the pages again.
func _describe() -> String:
	var book := _sim.privileges
	var s := "%s %s %s %s" % [tab, shown, book.granted, book.chosen]
	var l: Letter = book.orders.get(shown)
	var def := book.def(shown)
	if def and book.available(shown):
		for good: StringName in def.cost:
			s += " %d %d" % [_there(l, good), int(_sim.stockpile.amount(good) >= def.cost[good])]
		s += _hint()
	return s


# --- the left page ------------------------------------------------------------------------------------------

func _middle(id: StringName) -> Vector2:
	var at := _sim.privilege_defs[id].place
	return TREE + Vector2(at) * STEP + Vector2(STEP.x * 0.5, MEDAL * 0.5)


func _medal(id: StringName) -> Control:
	var def := _sim.privilege_defs[id]
	var book := _sim.privileges
	var open := book.available(id)
	var kind := "granted" if id in book.granted else "chosen" if id == book.chosen else "open" if open else "planned"
	var b := Button.new()
	b.theme_type_variation = UiTheme.FLAT
	b.focus_mode = Control.FOCUS_NONE
	b.size = STEP
	b.position = _middle(id) - Vector2(STEP.x * 0.5, MEDAL * 0.5)
	b.pressed.connect(func() -> void:
		UiSound.tap()
		shown = id
		_refresh())
	var medal := UiTheme.picture(load(UiTheme.PATH + "book/medal_%s.png" % kind), MEDAL)
	medal.position = Vector2((STEP.x - MEDAL) * 0.5, 0)
	b.add_child(medal)
	if def.icon != "" and kind != "granted":
		var icon := UiTheme.picture(load(UiTheme.PATH + def.icon + ".png"), MEDAL * 0.62)
		icon.position = medal.position + Vector2.ONE * MEDAL * 0.19
		icon.modulate.a = 1.0 if open else 0.35
		b.add_child(icon)
	var text := UiTheme.ink(def.title, 16)
	text.add_theme_color_override("font_color", UiTheme.RED if id == shown else UiTheme.INK if open or kind == "granted" else PALE)
	text.add_theme_constant_override("line_spacing", -4)
	# the ink lines stop short of the letters
	text.add_theme_color_override("font_outline_color", Color("#efdfbf"))
	text.add_theme_constant_override("outline_size", 9)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.position = Vector2(4, MEDAL)
	text.size = Vector2(STEP.x - 8, STEP.y - MEDAL)
	b.add_child(text)
	return b


## Thin ink lines from what is needed to what it leads to.
func _draw_lines() -> void:
	for id: StringName in _of_tab():
		for other: StringName in _sim.privilege_defs[id].needs:
			var a := _middle(other)
			var b := _middle(id)
			var way := (b - a).normalized()
			a += way * (MEDAL * 0.5 + 3)
			b -= way * (MEDAL * 0.5 + 5)
			var color := UiTheme.SOFT_INK if other in _sim.privileges.granted else Color(PALE, 0.6)
			_tree.draw_line(a, b, color, 2.0, true)
			for side: float in [-0.5, 0.5]:
				_tree.draw_line(b, b - way.rotated(side) * 11.0, color, 2.0, true)


# --- the right page -----------------------------------------------------------------------------------------

func _fill_page() -> void:
	var book := _sim.privileges
	var def := book.def(shown)
	if def == null:
		return
	var title := UiTheme.title(def.title, 27)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page.add_child(title)
	if def.planned:
		_quill()
		return
	var picture := UiTheme.picture(load(UiTheme.PATH + "book/%s.png" % def.picture), RIGHT.size.x)
	picture.custom_minimum_size.y = RIGHT.size.x * 0.35
	_page.add_child(picture)
	var text := UiTheme.lines(RIGHT.size.x, 18)
	text.text = def.text
	_page.add_child(text)
	var rest := Control.new()
	rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_child(rest)
	if shown in book.granted:
		_note("Nadane i przypieczętowane. Obowiązuje w całej osadzie.", 19)
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 3)
	_page.add_child(grid)
	var l: Letter = book.orders.get(shown)
	var goods := def.cost.keys()
	goods.sort_custom(func(a: StringName, b: StringName) -> bool: return b == Letters.GOLD and a != b)
	for good: StringName in goods:
		grid.add_child(_price(def, l, good))
	_note(_hint(), 16)
	if not book.available(shown):
		return
	var sending := shown == book.chosen
	var b := UiStyle.button("Wstrzymaj wysyłkę" if sending else "Wysyłaj towary", Vector2(0, 50), 21)
	if _sim.setup.free_building:
		b.text = "Przyjmij przywilej"
	if not sending:
		for state: String in ["normal", "hover"]:
			b.add_theme_stylebox_override(state, UiTheme.box("button_gold", 14, Vector2(14, 6)))
	b.pressed.connect(func() -> void: _sim.submit(PrivilegeCommand.new(&"" if sending else shown)))
	_page.add_child(b)


## A page nobody has written yet.
func _quill() -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 60
	_page.add_child(gap)
	var icon := UiTheme.picture(UiTheme.symbol("book"), 110)
	icon.modulate = Color(1, 1, 1, 0.55)
	_page.add_child(icon)
	_note("Na tej stronie atrament jeszcze schnie. Królewski skryba prosi o cierpliwość i nowe pióro.", 19)
	_note("Ten przywilej dopiero planujemy.", 16)


func _note(what: String, font_size: int) -> void:
	var text := UiTheme.ink(what, font_size)
	text.add_theme_color_override("font_color", UiTheme.SOFT_INK)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = RIGHT.size.x
	_page.add_child(text)


func _price(def: PrivilegeDef, l: Letter, good: StringName) -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	var name_of: GoodDef = _goods.get(good)
	row.tooltip_text = name_of.display_name if name_of else String(good)
	row.add_child(UiTheme.picture(UiTheme.icon("good_" + good), 34))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = def.cost[good]
	bar.value = _there(l, good)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var number := UiTheme.ink("%d/%d" % [roundi(bar.value), def.cost[good]], 17)
	number.custom_minimum_size.x = 60
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.size_flags_vertical = Control.SIZE_FILL
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(number)
	return row


## What has sailed, with what lies on the quay for it.
func _there(l: Letter, good: StringName) -> int:
	if l == null:
		return 0
	return l.sent.get(good, 0) + (_sim.letters.waiting(l, good) if l == _sim.privileges.order() else 0)


## What the shown privilege waits for, in a sentence.
func _hint() -> String:
	var book := _sim.privileges
	if not book.available(shown):
		var names: PackedStringArray = []
		for other: StringName in book.def(shown).needs:
			if other not in book.granted:
				names.append("„%s”" % book.def(other).title)
		return "Najpierw potrzebny jest przywilej %s." % ", ".join(names)
	if _sim.setup.free_building:
		return "W piaskownicy król niczego nie chce w zamian."
	if shown != book.chosen:
		if book.chosen != &"":
			return "Teraz wysyłamy na „%s”. Po zmianie nic nie przepada." % book.def(book.chosen).title
		return "Towary mogą płynąć na raty, kilkoma statkami."
	return LettersPanel.waiting_for(_sim, book.order())


## The line for the button at the side: what is being paid for and how much has sailed.
static func short_text(sim: Simulation) -> String:
	var id := sim.privileges.chosen
	return "Księga Przywilejów" if id == &"" else "%s: %d%%" % [sim.privileges.def(id).title, floori(sim.privileges.progress(id) * 100.0)]
