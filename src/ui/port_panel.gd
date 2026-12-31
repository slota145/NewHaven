class_name PortPanel
extends PanelContainer
## The harbour: which ship is here or when the next one comes, the merchant's offers (goods for goods), and
## whether settlers are taken in. Without a berth it says what a ship needs.

const WIDTH := 396.0
const NEEDS := """Bryg ma 20 m długości i potrzebuje:
• wysokiego pomostu albo wysokiego nabrzeża (co najmniej 7 m prostej krawędzi),
• wody głębokiej na 3 m wzdłuż całego statku,
• wolnej drogi z otwartego morza i miejsca na obrót.
Najłatwiej: w zatoce wysuń nabrzeże ok. 15 m od brzegu."""

signal ship_wanted
signal trade_wanted
signal board_wanted
signal commissions_wanted
signal workshop_wanted

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _title: Label
var _state: RichTextLabel
var _offers: VBoxContainer
var _rows: Array[Button] = []
var _shown_offers: Ship
var _welcome: CheckBox
var _show: Button
var _board: Button
var _king: Button
var _dress: Button


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_END
	offset_top = TimeBar.HEIGHT + 14.0
	offset_bottom = offset_top
	offset_right = -UiTheme.side_margin(get_viewport())
	offset_left = offset_right
	add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(20, 18)))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	add_child(stack)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	stack.add_child(head)
	head.add_child(UiTheme.picture(UiTheme.icon("build_ship"), 104))
	_title = UiTheme.title("", 27)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.size_flags_vertical = Control.SIZE_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_title)
	head.add_child(UiTheme.seal_close(hide))
	_state = UiTheme.lines(WIDTH)
	stack.add_child(_state)
	_offers = VBoxContainer.new()
	_offers.add_theme_constant_override("separation", 6)
	stack.add_child(_offers)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	stack.add_child(row)
	_welcome = CheckBox.new()
	_welcome.text = "Osadnicy"
	_welcome.tooltip_text = "Czy rodziny ze statków mogą zejść na ląd i zamieszkać w osadzie"
	_welcome.focus_mode = Control.FOCUS_NONE
	_welcome.custom_minimum_size.y = 48
	_welcome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_welcome.add_theme_font_size_override("font_size", 18)
	UiTheme.to_ink(_welcome)
	_welcome.toggled.connect(func(on: bool) -> void: _sim.submit(WelcomeCommand.new(on)))
	row.add_child(_welcome)
	var trade := UiStyle.button("Nasz handel", Vector2(140, 48), 18)
	trade.tooltip_text = "Sprzedaż nadwyżek na Starym Kontynencie własnymi statkami"
	trade.pressed.connect(trade_wanted.emit)
	row.add_child(trade)
	_show = UiStyle.button("Pokaż", Vector2(84, 48), 18)
	_show.pressed.connect(ship_wanted.emit)
	row.add_child(_show)
	_board = UiStyle.button("Tablica portu: wszystkie statki", Vector2(0, 48), 18)
	_board.pressed.connect(board_wanted.emit)
	stack.add_child(_board)
	_king = UiStyle.button("Zlecenia króla: na morze!", Vector2(0, 48), 18)
	_king.pressed.connect(commissions_wanted.emit)
	stack.add_child(_king)
	_dress = UiStyle.button("Warsztat okręciarza: ozdoby", Vector2(0, 48), 18)
	_dress.pressed.connect(workshop_wanted.emit)
	stack.add_child(_dress)
	visible = false


func toggle() -> void:
	visible = not visible
	if visible:
		_refresh()


func _process(_delta: float) -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	var h := _sim.harbour
	var ship := h.ship
	_title.text = "Statek „%s”" % ship.name if ship else "Port"
	var text := _state_text(h)
	var mail := LettersPanel.mail_text(_sim)
	if mail != "":
		text += "\n" + UiTheme.inline("symbols/letter") + " " + UiTheme.plain(mail)
	if text != _state.text:
		_state.text = text
	_show.visible = ship != null
	_board.visible = _sim.office.exists()
	_king.visible = _sim.commissions.open()
	_dress.visible = not ShipWorkshopPanel.ships(_sim).is_empty()
	_welcome.set_pressed_no_signal(h.welcome)
	if ship != _shown_offers:
		_shown_offers = ship
		for b: Button in _rows:
			b.queue_free()
		_rows.clear()
		if ship:
			for i: int in ship.offers.size():
				var b := _offer(ship.offers[i])
				b.pressed.connect(func() -> void: _sim.submit(TradeCommand.new(i)))
				_offers.add_child(b)
				_rows.append(b)
	_offers.visible = h.moored()
	if h.moored():
		for i: int in _rows.size():
			var o := ship.offers[i]
			var price: Dictionary[StringName, int] = {o["give"]: o["n"]}
			(_rows[i].get_child(0).get_child(-1) as Label).text = "jeszcze %d×" % o["left"]
			_rows[i].disabled = o["left"] <= 0 or not _sim.stockpile.has_all(price)
			(_rows[i].get_child(0) as Control).modulate.a = 0.6 if _rows[i].disabled else 1.0


## What the merchant takes and gives, with pictures; how many times more he will do it at the end.
func _offer(o: Dictionary) -> Button:
	var b := UiStyle.button("", Vector2(WIDTH, 52), 18)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16
	row.offset_right = -16
	for side: Array in [[o["give"], o["n"]], [o["get"], o["m"]]]:
		if row.get_child_count():
			row.add_child(_word("→", 24))
		var good: StringName = side[0]
		row.add_child(UiTheme.picture(UiTheme.icon("good_" + good), 34))
		var def: GoodDef = _goods.get(good)
		row.add_child(_word("%s %d" % [def.display_name if def else String(good), side[1]], 18))
	var left := _word("", 16)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(left)
	return b


static func _word(text: String, font_size: int) -> Label:
	var l := UiStyle.label(text, font_size)
	l.add_theme_color_override("font_color", UiTheme.CREAM)
	l.size_flags_vertical = Control.SIZE_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _state_text(h: HarbourSystem) -> String:
	var ship := h.ship
	if ship == null:
		if h.berth() == null:
			return "Nie ma tu jeszcze miejsca dla statku.\n\n" + NEEDS
		if h.next_tick < 0 or h.next_tick <= _sim.tick:
			return "Port jest gotowy. Statek może przypłynąć najbliższego ranka."
		return "Port jest gotowy. Następny statek: %s." % days_text(_sim, h.next_tick)
	match ship.phase:
		Ship.Phase.ARRIVING:
			return "Płynie do portu. Na pokładzie rodzin: %d." % ship.families
		Ship.Phase.LEAVING:
			return "Odpływa na pełne morze. Wróci z nowymi wieściami i towarami."
	var lines: PackedStringArray = []
	if ship.unloading.is_empty():
		lines.append("Stoi w porcie. Odpłynie: %s." % days_text(_sim, ship.leave_tick))
	else:
		var goods: Dictionary[StringName, int] = {}
		for lot: Dictionary in ship.unloading:
			goods[lot["good"]] = goods.get(lot["good"], 0) + lot["n"]
		lines.append("Rozładunek: %s." % UiStyle.goods_text(goods, _goods))
	var waits: Dictionary[StringName, int] = {}
	for good: StringName in _sim.letters.quay:
		if _sim.letters.short(good) < 0:
			waits[good] = -_sim.letters.short(good)
	if not waits.is_empty():
		lines.append("Na nabrzeżu czeka na tragarzy: %s." % UiStyle.goods_text(waits, _goods))
	if ship.families:
		lines.append("Na pokładzie czekają osadnicy (rodzin: %d)." % ship.families)
	lines.append("Kupiec bierze towary, a za złoto ma coś lepszego. Dotknij, by się wymienić:")
	return "\n".join(lines)


static func days_text(sim: Simulation, tick: int) -> String:
	@warning_ignore("integer_division")
	var days := tick / GameCalendar.MINUTES_PER_DAY - sim.tick / GameCalendar.MINUTES_PER_DAY
	var at := "%02d:%02d" % [floori((tick % GameCalendar.MINUTES_PER_DAY) / 60.0), tick % 60]
	return "dziś ok. %s" % at if days <= 0 else "jutro ok. %s" % at if days == 1 else "za %d dni" % days


## The line for the button at the top.
static func short_text(sim: Simulation) -> String:
	var h := sim.harbour
	if h.ship:
		return "„%s” %s" % [h.ship.name, ["płynie do portu", "stoi w porcie", "odpływa"][h.ship.phase]]
	if h.berth() == null:
		return "Port: brak miejsca dla brygu"
	if h.next_tick < 0 or h.next_tick <= sim.tick:
		return "Port gotowy na statek"
	return "Statek: %s" % days_text(sim, h.next_tick)
