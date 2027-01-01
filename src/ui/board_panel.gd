class_name BoardPanel
extends PanelContainer
## The board of the harbour: all ships in one place, those that come, those that are here and those out at sea, each with
## its time. A tapped one is shown. On the right the next merchant from far away, as soon as the harbour master has heard
## of them, and what they like of what we can spare. All of it is in the other panels too; this one puts it together.

signal boat_wanted(id: int)
signal ship_wanted

const LIST := 560.0
const SIDE := 330.0
const TALL := 452.0
const CHALK := Color("#f1eee0")
const FAINT := Color("#a9b8ae")
const YELLOW := Color("#ffd98a")
const SLATE := Color("#2c3632")
const HEADS: Array[String] = ["Przypłyną", "W porcie", "Na morzu"]

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _list: VBoxContainer
var _scroll: ScrollContainer
var _side: VBoxContainer
var _shown := ""


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.wood())
	var slate := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = SLATE
	back.set_corner_radius_all(6)
	back.set_content_margin_all(12)
	back.content_margin_left = 18
	slate.add_theme_stylebox_override("panel", back)
	add_child(slate)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	slate.add_child(stack)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	stack.add_child(head)
	var title := UiTheme.title("Tablica portu", 30)
	title.add_theme_color_override("font_color", CHALK)
	head.add_child(title)
	var hint := _chalk("Dotknij statku, a zobaczysz, gdzie jest", 17, FAINT)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(hint)
	head.add_child(UiTheme.seal_close(hide))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	stack.add_child(body)
	_scroll = UiTheme.list()
	_scroll.custom_minimum_size.x = LIST
	body.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size.x = LIST - 14.0
	_list.add_theme_constant_override("separation", 3)
	_scroll.add_child(_list)
	_side = VBoxContainer.new()
	_side.custom_minimum_size.x = SIDE
	_side.add_theme_constant_override("separation", 8)
	body.add_child(_side)
	_settle()
	visible = false


## In the middle, as small as what is inside.
func _settle() -> void:
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_left = 0.0
	offset_right = 0.0
	offset_top = TimeBar.HEIGHT + 12.0
	offset_bottom = offset_top


func open() -> void:
	visible = true
	_shown = ""
	_refresh()


func _process(_delta: float) -> void:
	if visible and _sim:
		_refresh()


func _refresh() -> void:
	var lines := _sim.office.lines()
	var state := ""
	for l: HarbourOffice.Line in lines:
		state += "%d %d %s %s|" % [l.boat_id, l.where, what_text(_sim, l), when_text(_sim, l)]
	var guests := _sim.fleet.guests
	state += "%s %s %s %d" % [guests.expected, guests.merchant, _sim.office.attended(), _sim.office.welcomed]
	for good: StringName in _liked():
		state += " %d" % guests.spare(good)
	if state == _shown:
		return
	_shown = state
	_clear(_list)
	if lines.is_empty():
		_list.add_child(_wrapped("Tablica jest jeszcze pusta. Bryg z królewską pocztą przypłynie, gdy będzie miał gdzie stanąć: przy wysokim nabrzeżu albo pomoście na głębokiej wodzie.", 18, CHALK, LIST - 20.0))
	var where := -1
	for l: HarbourOffice.Line in lines:
		if l.where != where:
			where = l.where
			_list.add_child(_chalk(HEADS[where], 18, YELLOW))
		_list.add_child(_row(l))
	_clear(_side)
	_next_guest()
	UiTheme.fit(_scroll, TALL)
	_settle.call_deferred()


static func _clear(box: Node) -> void:
	for old: Node in box.get_children():
		box.remove_child(old)
		old.queue_free()


static func _chalk(text: String, font_size: int, color := CHALK) -> Label:
	var l := UiTheme.ink(text, font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _wrapped(text: String, font_size: int, color: Color, wide: float) -> Label:
	var l := _chalk(text, font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = wide
	return l


## Picture or flag, name and what it does, and the time at the end.
func _row(l: HarbourOffice.Line) -> Button:
	var b := Button.new()
	b.theme_type_variation = UiTheme.FLAT
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(LIST - 14.0, 56)
	for kind: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var back := StyleBoxFlat.new()
		back.bg_color = Color(CHALK, {&"normal": 0.07, &"hover": 0.12, &"pressed": 0.2, &"disabled": 0.03}[kind] as float)
		back.set_corner_radius_all(6)
		b.add_theme_stylebox_override(kind, back)
	b.disabled = not _seen(l)
	b.pressed.connect(func() -> void:
		UiSound.tap()
		hide()
		if l.what == HarbourOffice.What.KING:
			ship_wanted.emit()
		else:
			boat_wanted.emit(l.boat_id))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -12
	var who := _merchant(l)
	if who:
		var flag := GuestPanel.flag(who, 48)
		flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(flag)
	else:
		row.add_child(UiTheme.picture(_picture(l), 48))
	var names := VBoxContainer.new()
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", -3)
	names.add_child(_short(_chalk(name_text(_sim, l), 19)))
	names.add_child(_short(_chalk(what_text(_sim, l), 16, FAINT)))
	row.add_child(names)
	var when := _chalk(when_text(_sim, l), 17, YELLOW)
	when.size_flags_vertical = Control.SIZE_FILL
	when.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(when)
	return b


static func _short(l: Label) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


## Whether it can be looked at now.
func _seen(l: HarbourOffice.Line) -> bool:
	if l.what == HarbourOffice.What.KING:
		return _sim.harbour.ship != null
	var boat: Boat = _sim.fleet.boats.get(l.boat_id)
	return boat != null and boat.phase != Boat.Phase.AWAY


func _merchant(l: HarbourOffice.Line) -> MerchantDef:
	if l.what != HarbourOffice.What.GUEST:
		return null
	return _sim.fleet.guests.def() if l.boat_id else _sim.merchant_defs.get(_sim.fleet.guests.expected)


func _picture(l: HarbourOffice.Line) -> Texture2D:
	if l.what == HarbourOffice.What.KING:
		return UiTheme.icon("build_ship")
	if l.what == HarbourOffice.What.GUEST:
		return UiTheme.symbol("ship")
	return UiTheme.icon("build_" + _sim.fleet.boats[l.boat_id].kind)


static func name_text(sim: Simulation, l: HarbourOffice.Line) -> String:
	if l.what == HarbourOffice.What.KING:
		return "„%s”" % sim.harbour.ship.name if sim.harbour.ship else "Statek od króla"
	if l.what == HarbourOffice.What.GUEST and l.boat_id == 0:
		var who: MerchantDef = sim.merchant_defs.get(sim.fleet.guests.expected)
		return "„%s”" % who.ship_name if who else "Kupiec z daleka"
	return "„%s”" % sim.fleet.boats[l.boat_id].name


## What sort of ship it is and what it does.
static func what_text(sim: Simulation, l: HarbourOffice.Line) -> String:
	if l.what == HarbourOffice.What.KING:
		var ship := sim.harbour.ship
		if ship == null:
			return "bryg z pocztą, kupcem i osadnikami"
		if ship.phase == Ship.Phase.ARRIVING:
			return "statek od króla, płynie do portu"
		return "statek od króla, stoi przy nabrzeżu" if ship.phase == Ship.Phase.MOORED else "statek od króla, odpływa"
	var guests := sim.fleet.guests
	if l.what == HarbourOffice.What.GUEST:
		var who: MerchantDef = guests.def() if l.boat_id else sim.merchant_defs.get(guests.expected)
		if who == null:
			return "jeszcze nie wiadomo, kto to będzie"
		return "%s %s%s" % [who.display_name, who.home, ", odpływa" if l.where == HarbourOffice.Where.AWAY else ""]
	var boat: Boat = sim.fleet.boats[l.boat_id]
	var def := sim.fleet.def_of(boat.kind)
	var does := ""
	var ferry := sim.fleet.ferries.line_of(boat.id)
	if ferry:
		var port := sim.fleet.ferries.name_of(ferry)
		if ferry.guest:
			return "%s z osady %s" % [def.display_name.to_lower(), port]
		if boat.phase in [Boat.Phase.VOYAGE, Boat.Phase.AWAY]:
			return "%s, w rejsie do osady %s" % [def.display_name.to_lower(), port]
	match boat.phase if sim.explorers.of_ship(boat.id) == null else -1:
		-1:
			does = "na wyprawie odkrywczej"
		Boat.Phase.SLIDE, Boat.Phase.REST:
			does = "właśnie na wodzie"
		Boat.Phase.SAIL:
			does = "płynie do portu"
		Boat.Phase.MOORED:
			does = ("stoi przy pomoście" if boat.has_place else "stoi na kotwicy") + (", czeka, aż sztorm minie" if sim.weather.rough() and not def.steady else "")
		Boat.Phase.HELM:
			does = "gubernator za kołem"
		Boat.Phase.TO_YARD, Boat.Phase.HAUL:
			does = "wchodzi na pochylnię stoczni"
		Boat.Phase.OUT:
			does = "na połowie"
		Boat.Phase.VOYAGE:
			does = "płynie na kontynent"
		_:
			does = "na kontynencie"
	return "%s, %s" % [def.display_name.to_lower(), does]


static func when_text(sim: Simulation, l: HarbourOffice.Line) -> String:
	if l.where == HarbourOffice.Where.COMING:
		return "za chwilę" if l.tick - sim.tick < 60 and l.boat_id else PortPanel.days_text(sim, l.tick)
	if l.tick < 0:
		return ""
	return ("odpływa " if l.where == HarbourOffice.Where.HERE else "wróci ") + PortPanel.days_text(sim, l.tick)


## What the next merchant (or the one who is here) likes and we have.
func _liked() -> Array[StringName]:
	var guests := _sim.fleet.guests
	var who: MerchantDef = guests.def() if guests.boat() else _sim.merchant_defs.get(guests.expected)
	var out: Array[StringName] = []
	if who:
		out.assign(who.wants)
	return out


func _next_guest() -> void:
	var guests := _sim.fleet.guests
	var here := guests.boat() != null
	var who: MerchantDef = guests.def() if here else _sim.merchant_defs.get(guests.expected)
	_side.add_child(_chalk("Kupiec w drodze do nas" if not here else "Nasz gość", 18, YELLOW))
	if who:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_side.add_child(row)
		row.add_child(GuestPanel.flag(who, 78))
		var names := VBoxContainer.new()
		names.alignment = BoxContainer.ALIGNMENT_CENTER
		names.add_theme_constant_override("separation", -2)
		names.add_child(_chalk(who.display_name, 21))
		names.add_child(_chalk(who.home, 17, FAINT))
		row.add_child(names)
		_side.add_child(_chalk("Chętnie weźmie (tyle mamy na zbyciu):", 17, FAINT))
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 0)
		_side.add_child(grid)
		for good: StringName in who.wants:
			var n := guests.spare(good)
			var one := HBoxContainer.new()
			one.add_theme_constant_override("separation", 4)
			one.tooltip_text = _goods[good].display_name
			one.add_child(UiTheme.picture(UiTheme.icon("good_" + good), 34))
			var amount := _chalk(str(n) if n < 1000 else "999+", 18, CHALK if n >= SeaGuests.LEAST else FAINT)
			amount.custom_minimum_size.x = 32
			amount.size_flags_vertical = Control.SIZE_FILL
			amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			one.add_child(amount)
			one.modulate.a = 1.0 if n >= SeaGuests.LEAST else 0.55
			grid.add_child(one)
		var brings := HBoxContainer.new()
		brings.add_theme_constant_override("separation", 8)
		_side.add_child(brings)
		var says := _chalk("Płaci:", 18)
		says.size_flags_vertical = Control.SIZE_FILL
		says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		brings.add_child(says)
		var pays: Array[StringName] = [who.gives]
		if who.gives != Letters.GOLD:
			pays.append(Letters.GOLD)
		for good: StringName in pays:
			brings.add_child(UiTheme.picture(UiTheme.icon("good_" + good), 34))
	elif guests.next_tick <= 0:
		_side.add_child(_wrapped("Obcy kupcy zaglądają tam, gdzie jest wolny pomost na głębokiej wodzie. Jeszcze o nas nie słyszeli.", 18, CHALK, SIDE))
	else:
		_side.add_child(_wrapped("Jeszcze nie wiadomo, kto to będzie. Kapitan portu dowie się na trzy dni przed przypłynięciem.", 18, CHALK, SIDE))
	if not _sim.office.attended():
		var text := "W kapitanacie nikogo teraz nie ma, więc nowych wieści o kupcach nie przybywa." if _sim.office.exists() else "Bez kapitanatu nie dowiemy się wcześniej, kto do nas płynie."
		_side.add_child(_wrapped(text, 16, FAINT, SIDE))
	if _sim.office.welcomed:
		_side.add_child(_chalk("Powitanych statków: %d" % _sim.office.welcomed, 16, FAINT))
