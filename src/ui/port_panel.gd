class_name PortPanel
extends PanelContainer
## The harbour: which ship is here or when the next one comes, the merchant's offers (goods for goods), and
## whether settlers are taken in. Without a berth it says what a ship needs.

const NEEDS := """Bryg ma 20 m długości i potrzebuje:
• wysokiego pomostu albo wysokiego nabrzeża (co najmniej 7 m prostej krawędzi),
• wody głębokiej na 3 m wzdłuż całego statku,
• wolnej drogi z otwartego morza i miejsca na obrót.
Najłatwiej: w zatoce wysuń nabrzeże ok. 15 m od brzegu."""

signal ship_wanted

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _title: Label
var _state: Label
var _offers: VBoxContainer
var _rows: Array[Button] = []
var _shown_offers: Ship
var _welcome: CheckButton
var _show: Button


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(400, 0)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	add_child(UiStyle.margin(stack, 12))
	_title = UiStyle.label("", 22)
	stack.add_child(_title)
	_state = UiStyle.label("", 17)
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_state.custom_minimum_size = Vector2(376, 0)
	stack.add_child(_state)
	_offers = VBoxContainer.new()
	_offers.add_theme_constant_override("separation", 6)
	stack.add_child(_offers)
	_welcome = CheckButton.new()
	_welcome.text = "Przyjmuj osadników ze statków"
	_welcome.focus_mode = Control.FOCUS_NONE
	_welcome.add_theme_font_size_override("font_size", 17)
	_welcome.toggled.connect(func(on: bool) -> void: _sim.submit(WelcomeCommand.new(on)))
	stack.add_child(_welcome)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	stack.add_child(row)
	_show = UiStyle.button("Pokaż statek", Vector2(150, 48), 18)
	_show.pressed.connect(ship_wanted.emit)
	row.add_child(_show)
	var close := UiStyle.button("✕", Vector2(48, 48), 18)
	close.tooltip_text = "Zamknij"
	close.pressed.connect(hide)
	row.add_child(close)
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
	_state.text = _state_text(h)
	_show.visible = ship != null
	_welcome.set_pressed_no_signal(h.welcome)
	if ship != _shown_offers:
		_shown_offers = ship
		for b: Button in _rows:
			b.queue_free()
		_rows.clear()
		if ship:
			for i: int in ship.offers.size():
				var b := UiStyle.button("", Vector2(376, 46), 17)
				b.pressed.connect(func() -> void: _sim.submit(TradeCommand.new(i)))
				_offers.add_child(b)
				_rows.append(b)
	_offers.visible = h.moored()
	if h.moored():
		for i: int in _rows.size():
			var o := ship.offers[i]
			var price: Dictionary[StringName, int] = {o["give"]: o["n"]}
			var gain: Dictionary[StringName, int] = {o["get"]: o["m"]}
			_rows[i].text = "%s  →  %s   (jeszcze %d×)" % [UiStyle.cost_text(price, _goods), UiStyle.cost_text(gain, _goods), o["left"]]
			_rows[i].disabled = o["left"] <= 0 or not _sim.stockpile.has_all(price)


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
		lines.append("Rozładunek: %s." % UiStyle.cost_text(goods, _goods))
	if ship.families:
		lines.append("Na pokładzie czekają osadnicy (rodzin: %d)." % ship.families)
	lines.append("Kupiec wymienia towar za towar — dotknij, by się wymienić:")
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
		return "⚓ „%s” %s" % [h.ship.name, ["płynie do portu", "stoi w porcie", "odpływa"][h.ship.phase]]
	if h.berth() == null:
		return "⚓ Port: brak miejsca dla statku"
	if h.next_tick < 0 or h.next_tick <= sim.tick:
		return "⚓ Port gotowy na statek"
	return "⚓ Statek: %s" % days_text(sim, h.next_tick)
