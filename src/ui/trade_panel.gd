class_name TradePanel
extends PanelContainer
## Selling to the Old Continent with our own ships: every good on its card (what lies in the stores, what it is worth, what
## is wanted this season), one group at a time; a tapped one is put up for sale and says how much of it stays. Below: where our ships are.

signal boat_wanted(id: int)
signal workshop_wanted(id: int)

const CARD := Vector2(84, 88)
const COLUMNS := 7
const GROUPS: Array[String] = ["Surowce", "Jedzenie", "Wyroby"]
const SIDE := 320.0
## The width of an offer.
const OFFER := 302.0
## How much stays when a good is first put up for sale.
const KEEP := 30
const GREEN := Color("#3f6b34")

## Which of the ships without a sun it is offered to.
var _sun_for := 0
## The same for blue sails.
var _sails_for := 0
var chosen: StringName

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _cards: Dictionary[StringName, Button] = {}
var _tabs: Array[Button] = []
var _open := 0
var _picture: TextureRect
var _name: Label
var _text: RichTextLabel
var _toggle: Button
var _keep: Stepper
var _ships: VBoxContainer
## Under the goods: what ships can be adorned with.
var _offers: HBoxContainer
var _state := ""
var _hint: Label


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods
	var ids: Array[StringName] = []
	for id: StringName in goods:
		if sim.fleet.trade.sellable(id):
			ids.append(id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var p := _group(a)
		var q := _group(b)
		return p < q if p != q else goods[a].display_name.naturalnocasecmp_to(goods[b].display_name) < 0)
	var grid := get_node("%Cards") as GridContainer
	for id: StringName in ids:
		var card := _card(id)
		grid.add_child(card)
		_cards[id] = card
	choose(ids[0])


## 0 = for building and for the workshops, 1 = food, 2 = finished goods.
func _group(id: StringName) -> int:
	return 1 if id in _sim.balance.foods else 2 if _goods[id].category == &"goods" else 0


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(24, 18)))
	_settle()
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	add_child(stack)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	stack.add_child(head)
	head.add_child(UiTheme.title("Handel ze Starym Kontynentem", 28))
	_hint = UiTheme.ink("Dotknij towaru i wystaw nadwyżkę na sprzedaż", 17)
	_hint.add_theme_color_override("font_color", UiTheme.SOFT_INK)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.size_flags_vertical = Control.SIZE_FILL
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_hint)
	head.add_child(UiTheme.seal_close(hide))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	stack.add_child(body)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	left.add_child(tabs)
	for g: int in GROUPS.size():
		var tab := UiStyle.button(GROUPS[g], Vector2((CARD.x * COLUMNS + 5.0 * (COLUMNS - 1) - 12.0) / 3.0, 48), 19)
		tab.toggle_mode = true
		tab.pressed.connect(_show_group.bind(g))
		tabs.add_child(tab)
		_tabs.append(tab)
	var grid := GridContainer.new()
	grid.name = "Cards"
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	left.add_child(grid)
	grid.owner = self
	grid.unique_name_in_owner = true
	_offers = HBoxContainer.new()
	_offers.add_theme_constant_override("separation", 14)
	left.add_child(_offers)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = SIDE
	side.add_theme_constant_override("separation", 6)
	body.add_child(side)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	side.add_child(top)
	_picture = UiTheme.picture(null, 60)
	top.add_child(_picture)
	_name = UiTheme.title("", 27)
	_name.size_flags_vertical = Control.SIZE_FILL
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_name)
	_text = UiTheme.lines(SIDE, 18)
	side.add_child(_text)
	_toggle = UiStyle.button("", Vector2(SIDE, 50), 19)
	_toggle.pressed.connect(func() -> void:
		var on := _sim.fleet.trade.sale.has(chosen)
		_sim.submit(SetSaleCommand.new(chosen, not on, KEEP)))
	side.add_child(_toggle)
	_keep = Stepper.new("Zostaw", 0, SeaTrade.MOST_KEPT, 10)
	_keep.set_value_width(76)
	_keep.changed.connect(func(v: int) -> void: _sim.submit(SetSaleCommand.new(chosen, true, v)))
	UiTheme.to_ink(_keep)
	side.add_child(_keep)
	side.add_child(HSeparator.new())
	_ships = VBoxContainer.new()
	_ships.add_theme_constant_override("separation", 6)
	side.add_child(_ships)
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
	_state = ""
	_refresh()


func choose(good: StringName) -> void:
	chosen = good
	_open = _group(good)
	_refresh()


## The first good of a group that there is any of is chosen with it.
func _show_group(g: int) -> void:
	var first: StringName = &""
	for id: StringName in _cards:
		if _group(id) == g and (first == &"" or _sim.stockpile.amount(first) == 0 and _sim.stockpile.amount(id) > 0):
			first = id
	choose(first)


func _card(id: StringName) -> Button:
	var b := Button.new()
	b.theme_type_variation = UiTheme.CARD
	b.custom_minimum_size = CARD
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = _goods[id].display_name
	b.pressed.connect(func() -> void:
		UiSound.tap()
		choose(id))
	var picture := UiTheme.picture(UiTheme.icon("good_" + id), 44)
	picture.position = Vector2(20, 8)
	b.add_child(picture)
	# in stock, the price, on sale and wanted this season
	var amount := UiTheme.ink("", 17)
	amount.position = Vector2(8, 52)
	amount.size = Vector2(CARD.x - 16, 24)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(amount)
	var coin := UiTheme.picture(UiTheme.symbol("gold"), 26)
	coin.position = Vector2(CARD.x - 32, 6)
	b.add_child(coin)
	var heart := UiTheme.picture(UiTheme.symbol("heart"), 24)
	heart.position = Vector2(7, 7)
	b.add_child(heart)
	return b


func _process(_delta: float) -> void:
	if visible and _sim:
		_refresh()


func _refresh() -> void:
	var trade := _sim.fleet.trade
	var wanted := trade.wanted()
	var ships: PackedStringArray = []
	for boat: Boat in trade.ships():
		ships.append(boat.name + ship_text(_sim, boat, _goods) + hull_text(_sim, boat) + str(boat.leaving) + str(trade.may_adorn(boat)))
	for boat: Boat in _sim.fleet.boats.values():
		ships.append(str(boat.id if trade.may_dye(boat) else 0))
	ships.append(str(_knows_blue()))
	var news := trade.known > trade.season()
	var state := "%s %s %s %s %s %s %d" % [news, chosen, _sim.stockpile.amounts, trade.sale, wanted, ships, trade.surplus(chosen)]
	if state == _state:
		return
	_state = state
	if news:
		var names: PackedStringArray = []
		for id: StringName in trade.wanted(1):
			names.append(_goods[id].display_name.to_lower())
		_hint.text = "Wieści z poczty: następna pora roku szuka: " + ", ".join(names)
	else:
		_hint.text = "Dotknij towaru i wystaw nadwyżkę na sprzedaż"
	for g: int in _tabs.size():
		var offered := trade.sale.keys().filter(func(id: StringName) -> bool: return _group(id) == g).size()
		_tabs[g].text = GROUPS[g] + (" (%d)" % offered if offered else "")
		_tabs[g].set_pressed_no_signal(g == _open)
	for id: StringName in _cards:
		var card := _cards[id]
		card.visible = _group(id) == _open
		var amount := _sim.stockpile.amount(id)
		card.set_pressed_no_signal(id == chosen)
		(card.get_child(0) as Control).modulate.a = 1.0 if amount or trade.sale.has(id) else 0.45
		(card.get_child(1) as Label).text = str(amount)
		(card.get_child(1) as Label).add_theme_color_override("font_color", UiTheme.INK if amount else UiTheme.SOFT_INK)
		(card.get_child(2) as Control).visible = trade.sale.has(id)
		(card.get_child(3) as Control).visible = id in wanted
	_picture.texture = UiTheme.icon("good_" + chosen)
	_name.text = _goods[chosen].display_name
	var lines: PackedStringArray = ["Za 10 sztuk: %s %s złota" % [UiTheme.inline("symbols/gold"), number(trade.price(chosen) * 10.0)]]
	if chosen in wanted:
		lines.append(UiTheme.inline("symbols/heart") + UiTheme.colored(" Tej pory roku szukany: płacą więcej!", GREEN))
	lines.append("W magazynach: %d" % _sim.stockpile.amount(chosen))
	var on := trade.sale.has(chosen)
	if on:
		lines.append("Do sprzedania teraz: %d" % trade.surplus(chosen))
	if chosen in _sim.balance.foods:
		lines.append(UiTheme.colored("Zapas jedzenia na %d dni zawsze zostaje" % Letters.KEEP_FOOD_DAYS, UiTheme.SOFT_INK))
	_text.text = "\n".join(lines)
	_toggle.text = "Nie sprzedawaj" if on else "Wystaw na sprzedaż"
	_keep.modulate.a = 1.0 if on else 0.0
	_keep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for one: Node in _keep.get_children():
		if one is Button:
			(one as Button).disabled = not on
	if on:
		_keep.set_value(trade.sale[chosen])
	_list_ships(trade)
	_settle.call_deferred()


func _list_ships(trade: SeaTrade) -> void:
	for box: Container in [_ships, _offers] as Array[Container]:
		for old: Node in box.get_children():
			box.remove_child(old)
			old.queue_free()
	var fleet := trade.ships()
	if fleet.is_empty():
		var none := UiTheme.lines(SIDE, 18)
		none.text = "Nie mamy jeszcze własnego statku. Zamów kogę w stoczni. Potrzebuje pomostu na głębokiej wodzie, a drogę na kontynent zna na pamięć."
		_ships.add_child(none)
	# two of them with their buttons, the others in short
	for i: int in mini(fleet.size(), 3):
		var boat := fleet[i]
		var line := UiTheme.lines(SIDE, 17)
		line.text = "„%s” %s%s" % [UiTheme.plain(boat.name), ship_text(_sim, boat, _goods), hull_text(_sim, boat)]
		_ships.add_child(line)
		if i > 0 and fleet.size() > 2:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_ships.add_child(row)
		if boat.phase != Boat.Phase.AWAY:
			var show := UiStyle.button("Pokaż", Vector2(88, 48), 18)
			show.pressed.connect(func() -> void: boat_wanted.emit(boat.id))
			row.add_child(show)
		var dress := UiStyle.button("Ozdób", Vector2(92, 48), 18)
		dress.pressed.connect(func() -> void: workshop_wanted.emit(boat.id))
		row.add_child(dress)
		if boat.phase == Boat.Phase.MOORED and trade.loaded(boat) > 0 and not _sim.fleet.ferries.has(boat.id):
			var go := UiStyle.button("Wypłyń teraz", Vector2(124, 48), 18)
			go.disabled = boat.leaving
			go.pressed.connect(func() -> void: _sim.submit(SendShipCommand.new(boat.id)))
			row.add_child(go)
	if fleet.size() > 3:
		_ships.add_child(UiTheme.ink("…i jeszcze %d na morzu lub w porcie" % (fleet.size() - 3), 17))
	if trade.income:
		_ships.add_child(UiTheme.ink("Zarobione dotąd złoto: %d" % trade.income, 17))
	_offer_sun(fleet.filter(trade.may_adorn))
	if _knows_blue():
		var plain: Array[Boat] = []
		for boat: Boat in _sim.fleet.boats.values():
			if trade.may_dye(boat):
				plain.append(boat)
		_offer_sails(plain)


## A sun of amber for one of these ships; with more of them the arrow goes on to the next.
func _offer_sun(plain: Array[Boat]) -> void:
	if plain.is_empty():
		return
	var boat := plain[_sun_for % plain.size()]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_offers.add_child(row)
	var costs := SeaTrade.SUN_COSTS[Amber.GOOD]
	var sun := UiStyle.button("%d na słońce „%s”" % [costs, UiTheme.plain(boat.name)], Vector2(OFFER - (60.0 if plain.size() > 1 else 0.0), 48), 16)
	sun.icon = UiTheme.icon("good_amber")
	sun.expand_icon = true
	sun.add_theme_constant_override("icon_max_width", 34)
	sun.clip_text = true
	sun.tooltip_text = "Bursztynowe słońce na dziób „%s”. Świeci w nocy, a kupcy na kontynencie płacą temu statkowi o 10%% więcej. Raz na zawsze." % UiTheme.plain(boat.name)
	sun.disabled = _sim.stockpile.amount(Amber.GOOD) < costs
	sun.pressed.connect(func() -> void: _sim.submit(AdornShipCommand.new(boat.id)))
	row.add_child(sun)
	if plain.size() > 1:
		var next := UiStyle.button("›", Vector2(52, 48), 24)
		next.tooltip_text = "Następny statek"
		next.pressed.connect(func() -> void:
			_sun_for += 1
			_list_ships(_sim.fleet.trade))
		row.add_child(next)


## There is blue cloth, or somebody who makes it.
func _knows_blue() -> bool:
	return _sim.stockpile.amount(SeaTrade.CLOTH) > 0 or _sim.buildings.buildings.values().any(func(b: Building) -> bool: return b.def_id == &"dye_house" and b.done)


## Blue sails for one of these ships.
func _offer_sails(plain: Array[Boat]) -> void:
	if plain.is_empty():
		return
	var boat := plain[_sails_for % plain.size()]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_offers.add_child(row)
	var costs := _sim.fleet.def_of(boat.kind).cloth
	var sails := UiStyle.button("%d na żagle „%s”" % [costs, UiTheme.plain(boat.name)], Vector2(OFFER - (60.0 if plain.size() > 1 else 0.0), 48), 16)
	sails.icon = UiTheme.icon("good_blue_cloth")
	sails.expand_icon = true
	sails.add_theme_constant_override("icon_max_width", 34)
	sails.clip_text = true
	sails.tooltip_text = "Błękitne żagle dla „%s”. Statkom handlowym kupcy płacą o 5%% więcej. Raz na zawsze." % UiTheme.plain(boat.name)
	sails.disabled = _sim.stockpile.amount(SeaTrade.CLOTH) < costs
	sails.pressed.connect(func() -> void: _sim.submit(DyeSailsCommand.new(boat.id)))
	row.add_child(sails)
	if plain.size() > 1:
		var next := UiStyle.button("›", Vector2(52, 48), 24)
		next.tooltip_text = "Następny statek"
		next.pressed.connect(func() -> void:
			_sails_for += 1
			_list_ships(_sim.fleet.trade))
		row.add_child(next)


## 3.6 -> "3,6"
static func number(x: float) -> String:
	return ("%.1f" % x).trim_suffix(".0").replace(".", ",")


## A ship that explores instead of its usual work.
static func survey_text(sim: Simulation, e: Expedition) -> String:
	if e.settles():
		return "wiezie osadników: %s" % sim.explorers.discovery_name(e.site) if e.stage > Expedition.Stage.LOAD and e.stage != Expedition.Stage.BOARD else "szykuje się z osadnikami w drogę"
	if e.far():
		return "bada nieznane ziemie. Wróci %s" % ExplorePanel.back_text(sim, e)
	return "zabiera prowiant na wyprawę" if e.stage == Expedition.Stage.LOAD else "płynie na wyprawę" if e.stage == Expedition.Stage.LEAVE else "wraca z wyprawy"


## A line about the tar on its hull (HullTarring; empty when there is none).
static func hull_text(sim: Simulation, boat: Boat) -> String:
	if HullMending.hurt(boat):
		var holes := HullMending.holes(boat)
		var how := ", ".join(([("dziur: %d" % holes) if holes else "", "złamany maszt" if boat.mast_down else "", "żagle w strzępach" if boat.torn else ""] as Array[String]).filter(func(s: String) -> bool: return s != ""))
		if sim.mending.ship != boat.id:
			return "\nPo bitwie: %s. Załoga załata wszystko przy pomoście." % how
		return "\nZałoga łata okręt (%s)" % how if sim.mending.since else "\nZałoga nosi deski na łaty (%s)" % how
	if sim.dressing.ship == boat.id:
		return "\nZałoga stroi okręt" if sim.dressing.since else "\nZałoga niesie farby na nabrzeże"
	if sim.tarring.ship == boat.id:
		return "\nZałoga smołuje kadłub" if sim.tarring.since else "\nZałoga nosi smołę: %d z %d" % [boat.tar, sim.tarring.needs(boat)]
	var fitted := "\nOkuty: zabiera o 1/4 więcej" if boat.fitted else ""
	if Gunnery.armed(boat):
		fitted += "\n%s Okręt wojenny: %s, proch %d z %d" % [UiTheme.inline("icons/good_cannon"), "jedno wielkie działo" if Gunnery.bow_gun(boat) else "%d dział" % boat.guns if boat.guns > 4 else "%d działa" % boat.guns, boat.powder, sim.gunnery.magazine(boat)]
		if sim.stowing.ship == boat.id:
			fitted += " (załoga nosi beczułki)"
	if sim.fitting.ship == boat.id:
		return "\nZałoga przybija okucia" if sim.fitting.since else "\nZałoga nosi okucia: %d z %d" % [boat.fittings, sim.fitting.needs(boat)]
	if not sim.tarring.tarred(boat):
		return fitted
	return fitted + "\nKadłub nasmołowany (jeszcze %d dni)" % ceili((boat.tarred_until - sim.tick) / float(GameCalendar.MINUTES_PER_DAY))


## What one of our merchant ships is doing.
static func ship_text(sim: Simulation, boat: Boat, goods: Dictionary[StringName, GoodDef]) -> String:
	var trade := sim.fleet.trade
	var survey := sim.explorers.of_ship(boat.id)
	if survey:
		return survey_text(sim, survey)
	var ferry := sim.fleet.ferries.line_of(boat.id)
	if ferry:
		return FerryPanel.line_text(sim, ferry)
	match boat.phase:
		Boat.Phase.SLIDE, Boat.Phase.REST:
			return "właśnie zeszła na wodę"
		Boat.Phase.HELM:
			return "pływa po zatoce z gubernatorem za kołem"
		Boat.Phase.TO_YARD, Boat.Phase.HAUL:
			return "wchodzi na pochylnię stoczni"
		Boat.Phase.SAIL:
			return "wraca ze złotem: %d" % boat.cargo[Letters.GOLD] if boat.cargo.has(Letters.GOLD) else "płynie na swoje miejsce"
		Boat.Phase.VOYAGE:
			return "płynie na kontynent. Przywiezie złoto: %d" % boat.earned
		Boat.Phase.AWAY:
			return "jest na kontynencie. Wróci %s ze złotem: %d" % [PortPanel.days_text(sim, maxi(boat.back_tick, sim.tick)), boat.earned]
	if sim.gunnery.awaited(boat.id):
		return "czeka na załogę i płynie na pochylnię"
	if trade.foot(boat) < 0:
		return "stoi na kotwicy. " + UiTheme.colored("Potrzebuje wolnego pomostu, do którego tragarze dojdą z magazynu", UiTheme.RED)
	if boat.cargo.has(Letters.GOLD):
		return "stoi przy pomoście. Tragarze znoszą złoto: %d" % boat.cargo[Letters.GOLD]
	if sim.weather.rough() and not sim.fleet.voyage.steady(boat):
		return "czeka w porcie, aż sztorm minie"
	var n := trade.loaded(boat)
	if n == 0:
		return "czeka na towar" if not trade.sale.is_empty() else "czeka. Wybierz, co sprzedajemy!"
	return "%s\nŁadownia: %d z %d (%s), warte %s %d" % ["zaraz wypłynie, a w nocy poczeka do rana" if boat.leaving else "zabiera towar", n, trade.hold_of(boat),
		UiStyle.goods_text(boat.cargo, goods), UiTheme.inline("symbols/gold"), trade.worth(boat.cargo, trade.renown_of(boat))]
