class_name BuildingPanel
extends PanelContainer
## Info about the chosen building: name, construction progress or production (recipe, state, progress,
## workers, goods held), work places and priority, "Wstrzymaj / Wznów" and "Rozbierz".

const WIDTH := 340.0
const PRIORITIES: Array[String] = ["niskie", "zwykłe", "wysokie"]

## The panel now shows this building (0 = closed).
signal shown(building_id: int)
## The board of the harbour, from the office of the harbour master.
signal board_wanted
signal workshop_wanted
## The player wants to say where guards stand.
signal guards_wanted
## The player thinks about adding to this building, on this side or (flip) on the other (0 = no more).
signal annex_wanted(building_id: int, flip: bool)

## What people of these bring has no fixed pace.
const OWN_PACE: Array[StringName] = [&"fish", SeaFishing.HARVEST, Hunting.HARVEST, ForageSystem.HARVEST, Poultry.HARVEST, Shepherding.HARVEST, PigKeeping.PIGS, CowKeeping.COWS, HorseKeeping.HORSES]
## By Animal.Kind.
const GAME_NAMES: Array[String] = ["jeleń", "dzik", "zając", "bażant"]

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _id := 0
## Whose picture is shown.
var _drawn: StringName = &""
var _picture: TextureRect
var _title: Label
var _scroll: ScrollContainer
var _state: RichTextLabel
var _bar: ProgressBar
var _pause: Button
var _places: Stepper
var _priority: Stepper
## How many hens, sheep, pigs, cows or horses to keep.
var _flock: Stepper
## What grows in a vegetable garden.
var _crops: CropPicker
## Ordering a ship in a yard.
var _order_row: HBoxContainer
var _kinds: GridContainer
var _ship_cards: Dictionary[StringName, Button] = {}
var _kind: StringName = &"cutter"
var _order: Button
## The name that was offered, as long as the player has not written another one.
var _offered := ""
var _ship_name: LineEdit
var _cancel_ship: Button
## One of our big ships gets guns, or loses them; with more of them the arrow goes on to the next.
var _arms_row: HBoxContainer
var _arms: Button
var _next_ship: Button
var _arms_for := 0
var _board: Button
var _dress: Button
## A salute just for joy (a battery), and guns for the stores (the iron works).
var _salute: Button
## How many soldiers the castle would like to have (the donjon).
var _soldiers: Stepper
var _veteran: Button
var _guards: Button
var _reserve: Button
var _timber: Button
## Adding a wing, tower, … to an older building: the question, its price, and the choice of the side.
var _extend: Button
var _annex_text: RichTextLabel
var _annex_row: HBoxContainer
var _other_side: Button
var _build_annex: Button
## A roof of glazed tiles for a house: what there is to say about it, and a button for each colour (HomeComforts.ROOFS).
var _roof_text: RichTextLabel
var _roof_row: HBoxContainer
const ROOF_NAMES: Array[String] = ["Czerwony", "Granatowy", "Zielony"]
var _asking := false
var _flip := false


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods
	for id: StringName in [&"cutter", &"schooner", &"cog", &"caravel", &"gunboat", &"yacht", &"corvette", &"brig", &"frigate", &"galleon", &"fluyt", &"carrack", &"liner"]:
		if sim.ship_defs.has(id):
			var card := _ship_card(sim.ship_defs[id])
			_kinds.add_child(card)
			_ship_cards[id] = card
	sim.events.building_removed.connect(func(id: int) -> void:
		if id == _id:
			show_building(0))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var side := UiTheme.side_margin(get_viewport())
	offset_left = -side
	offset_right = -side
	add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(20, 18)))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	add_child(stack)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	stack.add_child(head)
	_picture = UiTheme.picture(null, 92)
	head.add_child(_picture)
	_title = UiTheme.title("", 27)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.size_flags_vertical = Control.SIZE_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_title)
	head.add_child(UiTheme.seal_close(func() -> void: show_building(0)))
	_scroll = UiTheme.list()
	stack.add_child(_scroll)
	_state = UiTheme.lines(WIDTH)
	_scroll.add_child(_state)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	stack.add_child(_bar)
	_places = Stepper.new("Miejsca pracy", 0, 1)
	_priority = Stepper.new("Pierwszeństwo", 0, PRIORITIES.size() - 1, 1, func(v: int) -> String: return PRIORITIES[v])
	for s: Stepper in [_places, _priority]:
		s.set_value_width(76)
		s.changed.connect(func(_v: int) -> void:
			_sim.submit(SetWorkersCommand.new(_id, _places.value, _priority.value)))
		UiTheme.to_ink(s)
		stack.add_child(s)
	_flock = Stepper.new("Stado", Poultry.LEAST, Poultry.MOST)
	_flock.set_value_width(76)
	_flock.changed.connect(func(v: int) -> void: _sim.submit(SetFlockCommand.new(_id, v)))
	UiTheme.to_ink(_flock)
	stack.add_child(_flock)
	_crops = CropPicker.new(45.0, 4)
	_crops.picked.connect(func(crop: StringName) -> void: _sim.submit(SetCropCommand.new(_id, crop)))
	stack.add_child(_crops)
	_kinds = GridContainer.new()
	_kinds.columns = 3
	_kinds.add_theme_constant_override("h_separation", 8)
	_kinds.add_theme_constant_override("v_separation", 6)
	stack.add_child(_kinds)
	_order_row = HBoxContainer.new()
	_order_row.add_theme_constant_override("separation", 8)
	stack.add_child(_order_row)
	_ship_name = LineEdit.new()
	_ship_name.custom_minimum_size = Vector2(156, 48)
	_ship_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ship_name.max_length = ShipOrder.LONGEST_NAME
	_ship_name.placeholder_text = "Nazwa statku"
	_ship_name.add_theme_font_size_override("font_size", 18)
	_ship_name.text_submitted.connect(func(_t: String) -> void: _order_ship())
	_order_row.add_child(_ship_name)
	_order = UiStyle.button("Zamów kuter", Vector2(132, 48), 18)
	_order.pressed.connect(_order_ship)
	_order_row.add_child(_order)
	_cancel_ship = UiStyle.button("Anuluj zamówienie", Vector2(0, 44), 17)
	_cancel_ship.pressed.connect(func() -> void: _sim.submit(OrderShipCommand.new(_id, "", true)))
	stack.add_child(_cancel_ship)
	_arms_row = HBoxContainer.new()
	_arms_row.add_theme_constant_override("separation", 8)
	stack.add_child(_arms_row)
	_arms = UiStyle.button("", Vector2(0, 48), 16)
	_arms.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arms.icon = UiTheme.icon("good_cannon")
	_arms.expand_icon = true
	_arms.add_theme_constant_override("icon_max_width", 34)
	_arms.clip_text = true
	_arms.pressed.connect(func() -> void:
		var boat := _arms_boat()
		if boat:
			_sim.submit(ArmShipCommand.new(_id, boat.id, not Gunnery.armed(boat))))
	_arms_row.add_child(_arms)
	_next_ship = UiStyle.button("›", Vector2(52, 48), 24)
	_next_ship.tooltip_text = "Następny statek"
	_next_ship.pressed.connect(func() -> void:
		_arms_for += 1
		_refresh())
	_arms_row.add_child(_next_ship)
	_board = UiStyle.button("Tablica portu", Vector2(0, 50), 19)
	_board.pressed.connect(board_wanted.emit)
	stack.add_child(_board)
	_dress = UiStyle.button("Warsztat okręciarza: ozdoby", Vector2(0, 48), 18)
	_dress.pressed.connect(workshop_wanted.emit)
	stack.add_child(_dress)
	_soldiers = Stepper.new("Ogłoś nabór", 0, Garrison.MOST)
	_soldiers.changed.connect(func(value: int) -> void: _sim.submit(GarrisonCommand.new(value)))
	stack.add_child(_soldiers)
	_veteran = UiStyle.button("Weteran od króla: %d złota i przeszywanica" % KingsVeteran.COSTS[&"gold"], Vector2(0, 48), 17)
	_veteran.pressed.connect(func() -> void: _sim.submit(VeteranCommand.new()))
	stack.add_child(_veteran)
	_guards = UiStyle.button("Miejsca warty", Vector2(0, 48), 17)
	_guards.tooltip_text = "Wskaż, gdzie ma ktoś stać"
	_guards.pressed.connect(guards_wanted.emit)
	stack.add_child(_guards)
	_salute = UiStyle.button("Salutuj!", Vector2(0, 50), 19)
	_salute.pressed.connect(func() -> void: _sim.submit(SaluteCommand.new(_id)))
	stack.add_child(_salute)
	_reserve = UiStyle.button("", Vector2(0, 48), 17)
	_reserve.pressed.connect(func() -> void: _sim.submit(ReserveCommand.new(not _sim.battery.reserve)))
	stack.add_child(_reserve)
	_timber = UiStyle.button("", Vector2(0, 48), 17)
	_timber.tooltip_text = "Tartak i smolarnia biorą dopiero to, co jest ponad tym. Reszta czeka na Twoje budowy."
	_timber.pressed.connect(func() -> void: _sim.submit(KeepTimberCommand.new(_sim.timber.next())))
	stack.add_child(_timber)
	_add_annex_rows(stack)
	_add_roof_rows(stack)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	stack.add_child(row)
	_pause = UiStyle.button("Wstrzymaj", Vector2(120, 48), 18)
	_pause.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause.pressed.connect(func() -> void:
		var b: Building = _sim.buildings.buildings.get(_id)
		if b:
			_sim.submit(SetPausedCommand.new(_id, not b.paused)))
	row.add_child(_pause)
	var demolish := UiStyle.button("Rozbierz", Vector2(100, 48), 18)
	demolish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	demolish.pressed.connect(func() -> void:
		_sim.submit(DemolishCommand.new(_id))
		show_building(0))
	row.add_child(demolish)
	visible = false


func show_building(id: int) -> void:
	var changed := id != _id
	_id = id
	if changed:
		_ask_annex(false)
	visible = id != 0
	_refresh()
	if changed:
		if _ship_name.has_focus():
			_ship_name.release_focus()
		_ship_name.text = ""
		if id and _sim:
			_offer_name()
		shown.emit(id)


func _add_annex_rows(stack: VBoxContainer) -> void:
	_annex_text = UiTheme.lines(WIDTH)
	stack.add_child(_annex_text)
	_extend = UiStyle.button("Dobuduj", Vector2(0, 48), 18)
	_extend.pressed.connect(func() -> void: _ask_annex(true))
	stack.add_child(_extend)
	_annex_row = HBoxContainer.new()
	_annex_row.add_theme_constant_override("separation", 8)
	stack.add_child(_annex_row)
	_other_side = UiStyle.button("Z drugiej strony", Vector2(150, 48), 17)
	_other_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_other_side.pressed.connect(func() -> void:
		_flip = not _flip
		annex_wanted.emit(_id, _flip))
	_annex_row.add_child(_other_side)
	_build_annex = UiStyle.button("Buduj", Vector2(84, 48), 18)
	_build_annex.pressed.connect(func() -> void:
		_sim.submit(ExtendBuildingCommand.new(_id, _flip))
		_ask_annex(false))
	_annex_row.add_child(_build_annex)
	var no := UiStyle.button("Nie", Vector2(60, 48), 18)
	no.pressed.connect(func() -> void: _ask_annex(false))
	_annex_row.add_child(no)


func _add_roof_rows(stack: VBoxContainer) -> void:
	_roof_text = UiTheme.lines(WIDTH)
	stack.add_child(_roof_text)
	_roof_row = HBoxContainer.new()
	_roof_row.add_theme_constant_override("separation", 8)
	stack.add_child(_roof_row)
	for i: int in ROOF_NAMES.size():
		var one := UiStyle.button(ROOF_NAMES[i], Vector2(96, 48), 17)
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		one.pressed.connect(func() -> void:
			_sim.submit(TileRoofCommand.new(_id, -1 if _sim.comforts.ordered.get(_id, -1) == i else i)))
		_roof_row.add_child(one)


func _refresh_roof(b: Building) -> void:
	var c := _sim.comforts
	var can := b.done and not b.adding and not _sim.population.dwellings_of(b.id).is_empty() and c.knows_tiles()
	_roof_row.visible = can
	_roof_text.visible = can
	if not can:
		return
	var waits: int = c.ordered.get(b.id, -1)
	var text := "Dach z glazurowanej dachówki: %s. Pod nim jest cieplej w chłodne poranki." % UiStyle.goods_text({HomeComforts.BRICKS: HomeComforts.ROOF} as Dictionary[StringName, int], _goods)
	if waits >= 0:
		text = "Rodzina znosi dachówkę: %d z %d. Dotknij koloru jeszcze raz, żeby zrezygnować." % [c.brought.get(b.id, 0), HomeComforts.ROOF]
	if text != _roof_text.text:
		_roof_text.text = text
	for i: int in ROOF_NAMES.size():
		var one := _roof_row.get_child(i) as Button
		one.disabled = c.roofs.get(b.id, -1) == i
		one.text = ROOF_NAMES[i] + ("…" if waits == i else "")


## Opens or closes the question; first the side where there is room.
func _ask_annex(ask: bool) -> void:
	if ask == _asking:
		return
	_asking = ask
	if ask:
		_flip = false
		var found := false
		var b: Building = _sim.buildings.buildings[_id]
		for flip: bool in [false, true]:
			if _sim.buildings.extend_problem(_id, flip) not in [BuildingSystem.Problem.NONE, BuildingSystem.Problem.COST]:
				continue
			# rather where boats can be moored at it
			if not found or not _sim.buildings.extended(b, _sim.building_defs[b.def_id], flip).stage.is_empty():
				_flip = flip
			found = true
	annex_wanted.emit(_id if ask else 0, _flip)


func _refresh_annex(b: Building, def: BuildingDef) -> void:
	var can := def != null and _sim.buildings.can_extend(b)
	if _asking and not can:
		_ask_annex(false)
	_extend.visible = can and not _asking
	_annex_row.visible = can and _asking
	_annex_text.visible = _annex_row.visible or b.adding
	var text := ""
	if b.adding:
		var left := maxi(b.finish_tick - _sim.tick, 0)
		@warning_ignore("integer_division")
		text = "Dobudowa: %d%%, jeszcze ok. %d h %02d min" % [roundi(b.elapsed(_sim.tick) * 100.0), left / 60, left % 60]
	elif can:
		_extend.text = "Dobuduj " + def.annex
		_other_side.visible = def.flips()
		var problem := _sim.buildings.extend_problem(_id, _flip) if _asking else BuildingSystem.Problem.NONE
		_build_annex.disabled = problem != BuildingSystem.Problem.NONE
		text = "Koszt: " + ("za darmo" if _sim.setup.free_building else UiStyle.goods_text(def.annex_cost, _goods))
		if problem == BuildingSystem.Problem.COST:
			text += "\n" + UiTheme.colored("Brakuje: ", UiTheme.RED) + UiStyle.goods_text(_sim.stockpile.missing(def.annex_cost), _goods)
		elif problem != BuildingSystem.Problem.NONE:
			text += "\n" + UiTheme.colored("%s. Spróbuj z drugiej strony" % BuildingSystem.PROBLEM_TEXT[problem] if def.flips() else BuildingSystem.PROBLEM_TEXT[problem], UiTheme.RED)
		elif _flip:
			text += "\nBudynek zamieni się stronami, jak w lustrze"
	if text != _annex_text.text:
		_annex_text.text = text


func _offer_name() -> void:
	_offered = _sim.fleet.free_name(_kind)
	_ship_name.text = _offered


## A kind of ship to choose from: its picture and its name.
func _ship_card(def: ShipDef) -> Button:
	var b := Button.new()
	b.theme_type_variation = UiTheme.CARD
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 86)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_pressed_no_signal(def.id == _kind)
	var picture := UiTheme.picture(UiTheme.icon("build_" + def.id), 50)
	b.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	picture.offset_top = 8
	picture.offset_bottom = 58
	var word := def.display_name.get_slice(" ", 0)
	var name_of := UiTheme.ink(word, 17 if word.length() < 9 else 15)
	name_of.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(name_of)
	name_of.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	name_of.offset_top = -32
	name_of.offset_bottom = -8
	b.pressed.connect(func() -> void:
		UiSound.tap()
		_choose_ship(def, b))
	return b


## Only the ships this yard builds.
func _show_kinds(yard: BuildingDef) -> void:
	var many := 0
	for id: StringName in _ship_cards:
		_ship_cards[id].visible = ShoreFace.builds(yard, _sim.ship_defs[id])
		many += int(_ship_cards[id].visible)
	# never more than two rows, so that the text about the ship can be read
	_kinds.columns = maxi(3, ceili(many / 2.0))
	if _ship_cards.has(_kind) and not _ship_cards[_kind].visible:
		for id: StringName in _ship_cards:
			if _ship_cards[id].visible:
				_choose_ship(_sim.ship_defs[id], _ship_cards[id])
				return


func _choose_ship(def: ShipDef, card: Button) -> void:
	_kind = def.id
	for other: Node in _kinds.get_children():
		(other as Button).set_pressed_no_signal(other == card)
	_order.text = def.ordered
	if _ship_name.text == _offered:
		_offer_name()
	_refresh()


## The ship the button is about: those without guns come first.
func _arms_boat() -> Boat:
	var yard: Building = _sim.buildings.buildings.get(_id)
	var all := _sim.gunnery.candidates(_sim.building_defs[yard.def_id] if yard else null)
	all.sort_custom(func(a: Boat, c: Boat) -> bool: return a.guns < c.guns or a.guns == c.guns and a.id < c.id)
	return all[_arms_for % all.size()] if not all.is_empty() else null


func _arms_lines(lines: PackedStringArray, boat: Boat) -> void:
	if Gunnery.armed(boat):
		lines.append("Działa z „%s” wrócą do magazynu, a w ładowni znów będzie więcej miejsca." % UiTheme.plain(boat.name))
	elif not _sim.gunnery.allowed():
		lines.append("Okręt wojenny: najpierw przywilej „%s” z Księgi Przywilejów." % _sim.privileges.def(&"black_powder").title)
	else:
		lines.append("Okręt wojenny: %d etapy, na każdy %s. Zabierze mniej towaru, ale kupcy zapłacą o 1/10 więcej, bo nikt go nie zaczepi." % [Gunnery.STAGES, UiStyle.goods_text(_sim.fleet.def_of(boat.kind).arms_cost, _goods)])


func _order_ship() -> void:
	_ship_name.release_focus()
	_sim.submit(OrderShipCommand.new(_id, _ship_name.text, false, _kind))
	_ship_name.text = ""


func _process(_delta: float) -> void:
	if not visible:
		return
	_refresh()
	# above the keyboard of a phone while the ship gets its name
	var keys := DisplayServer.virtual_keyboard_get_height() if _ship_name.has_focus() else 0
	var screen := float(maxi(DisplayServer.window_get_size().y, 1))
	var tall := get_viewport_rect().size.y
	var free := tall * (1.0 - keys / screen)
	# between the top row and the edge of the screen; what does not fit scrolls
	var top := TimeBar.HEIGHT + 14.0
	UiTheme.fit(_scroll, tall - top - 8.0 - (get_combined_minimum_size().y - _scroll.custom_minimum_size.y))
	size = get_combined_minimum_size()
	position.x = get_viewport_rect().size.x - size.x - UiTheme.side_margin(get_viewport())
	var middle := maxf((tall - size.y) * 0.5, top)
	position.y = middle if keys <= 0 else minf(middle, free - size.y - 8.0)


## Writes only what has changed: the text is asked for in every frame.
func _write(lines: PackedStringArray) -> void:
	var text := "\n".join(lines)
	if text != _state.text:
		_state.text = text


## "Stan: …", red when something is wrong.
static func _status_line(status: ProductionSystem.Status) -> String:
	var text: String = ProductionSystem.STATUS_TEXT.get(status, "")
	return "Stan: " + (UiTheme.colored(text, UiTheme.RED) if status in ProductionSystem.PROBLEMS else text)


## Who serves, what they still need, what they do now, and how the king's room is.
func _add_garrison(lines: PackedStringArray, b: Building) -> void:
	var g := _sim.garrison
	var people := UiTheme.inline("symbols/people") + " "
	if g.soldiers.is_empty() and g.wanted == 0:
		lines.append(people + "Nikt tu jeszcze nie służy. Ogłoś nabór: ile osób, tyle przyjdzie.")
	else:
		lines.append(people + "Załoga: %d z %d, w pełnym rynsztunku: %d." % [g.soldiers.size(), g.wanted, g.armed()])
	var archers := g.count_of(SoldierCrafts.Craft.ARCHER)
	var gunners := g.count_of(SoldierCrafts.Craft.GUNNER)
	if archers or gunners:
		lines.append("Łucznicy: %d. Kanonierzy: %d." % [archers, gunners])
	elif g.armed():
		lines.append("Kto dużo strzela do tarczy, zostaje łucznikiem. Kto ćwiczy przy machinach, kanonierem.")
	var old := g.veteran.here()
	if old:
		lines.append("%s %s: kto ćwiczy pod %s okiem, uczy się dwa razy szybciej." % [KingsVeteran.title(old.female).capitalize().left(1) + KingsVeteran.title(old.female).substr(1), old.given_name, "jej" if old.female else "jego"])
	elif g.veteran.coming:
		lines.append("Weteran pakuje kufer. Przypłynie najbliższym statkiem króla.")
	if g.wanted > g.soldiers.size():
		lines.append("Ochotnicy zgłaszają się od rana do wieczora, jeden po drugim.")
	var left := _sim.workforce.hands() - maxi(g.wanted - g.soldiers.size(), 0)
	if g.wanted > 0 and left < g.wanted * 2:
		lines.append("Uwaga: do pracy w osadzie zostanie tylko %d osób." % maxi(left, 0))
	for good: StringName in GearSystem.GOODS:
		var n := _sim.gear.lacks(good)
		if n:
			var made := _sim.gear.makers().any(func(m: Building) -> bool: return GearSystem.made_by(_sim.building_defs[m.def_id]) == good)
			var who := "krawiec szyje z wełny" if good == GearSystem.GAMBESON else "kuźnia robi z żelaza i drewna"
			lines.append("%s Brakuje: %d. %s." % [UiTheme.inline("icons/good_" + good), n, who.capitalize().left(1) + who.substr(1) if made else ("Potrzebny krawiec" if good == GearSystem.GAMBESON else "Potrzebna kuźnia albo statek króla i trochę złota")])
	var doing: Dictionary[int, int] = {}
	for id: int in g.posts:
		if g.soldiers.has(id):
			doing[g.posts[id].does] = doing.get(g.posts[id].does, 0) + 1
	if not doing.is_empty():
		var words: PackedStringArray = []
		for does: int in doing:
			words.append("%s (%d)" % [DOING[does], doing[does]])
		lines.append("Teraz: " + ", ".join(words) + ".")
	if g.soldiers.size() >= 3:
		lines.append("Zmiana warty: codziennie o 17:30, niedaleko drzwi.")
	if g.soldiers.size() >= 5:
		var odd: Citizen = _sim.population.citizens.get(g.drill.odd)
		lines.append("Musztra: codziennie o 14:30, gdy nie pada." + (" W złą stronę skręca zawsze %s." % odd.given_name if odd and g.soldiers.has(odd.id) else ""))
	if g.soldiers.size() >= CastleLaundry.LEAST:
		g.spots()
		if g.laundry.lines.is_empty():
			lines.append("Pranie: postaw niedaleko siebie dwie baszty z otwartym szczytem, a załoga rozciągnie między nimi sznur.")
		elif g.laundry.lines.any(func(l: CastleLaundry.Line) -> bool: return l.share > 0.0):
			lines.append("Pranie schnie między basztami. Gacie króla też.")
		else:
			lines.append("Pranie: sznur między basztami czeka na ładny poranek.")
	var sea := _sea_near(b)
	lines.append("Pokój króla: " + ("z widokiem na morze. Przeciągów nie ma, tylko świeże powietrze." if sea else "łóżko miękkie, ale morza stąd nie widać. Król westchnie."))


const DOING: Dictionary[int, String] = {Garrison.Does.ENLIST: "zgłaszają się", Garrison.Does.GUARD: "warta na murze", Garrison.Does.TOP: "warta na wieży", Garrison.Does.PATROL: "obchód", Garrison.Does.GATE: "straż przy bramie",
	Garrison.Does.TERRACE: "widok z tarasu", Garrison.Does.DUMMY: "walka z kukłą", Garrison.Does.BOW: "strzelanie z łuku", Garrison.Does.SPAR: "szermierka", Garrison.Does.PUSHUPS: "pompki", Garrison.Does.SHARPEN: "ostrzenie broni",
	Garrison.Does.POLISH: "czyszczenie tarczy", Garrison.Does.WELL: "woda ze studni", Garrison.Does.SOUP: "zupa", Garrison.Does.CARDS: "karty", Garrison.Does.FIRE: "ognisko", Garrison.Does.NAP: "drzemka", Garrison.Does.MAP: "narada nad mapą", Garrison.Does.DRUM: "nabór z bębnem",
	Garrison.Does.DINNER: "obiad z kuchni", Garrison.Does.BUNK: "sen w koszarach", Garrison.Does.BOOTS: "pastowanie butów", Garrison.Does.WASH: "pranie", Garrison.Does.PEW: "cisza w kaplicy", Garrison.Does.BELL: "bicie w dzwon",
	Garrison.Does.TORCH: "zapalanie pochodni", Garrison.Does.RELIEF: "zmiana warty", Garrison.Does.FLETCH: "robienie strzał", Garrison.Does.TEND: "smarowanie machin", Garrison.Does.TEACH: "lekcja", Garrison.Does.ROYAL: "sen w łóżku króla", Garrison.Does.POST: "warta we wskazanym miejscu",
	Garrison.Does.GRIND: "ostrzenie na toczydle", Garrison.Does.DENTS: "klepanie hełmów", Garrison.Does.MIRROR: "polerowanie hełmu", Garrison.Does.SHAFT: "struganie drzewca", Garrison.Does.BALLS: "liczenie kul",
	Garrison.Does.HANG: "wieszanie prania między basztami", Garrison.Does.UNPEG: "zdejmowanie prania", Garrison.Does.DRILL: "musztra"}


## Barracks, kitchen and chapel: who is there just now, and what waits.
func _add_castle_house(lines: PackedStringArray, b: Building) -> void:
	var g := _sim.garrison
	var people := UiTheme.inline("symbols/people") + " "
	var here: Dictionary[int, int] = {}
	for p: Garrison.Post in g.posts.values():
		var s: Garrison.Spot = g.spots().get(p.key)
		if s and s.building == b.id:
			here[p.does] = here.get(p.does, 0) + 1
	match b.def_id:
		Garrison.BARRACKS:
			var n: int = here.get(Garrison.Does.BUNK, 0)
			lines.append(people + ("Śpi tu teraz: %d. Cicho, bo obudzisz." % n if n else "Prycze zaścielone równo jak pod sznurek."))
			if g.soldiers.is_empty():
				lines.append("Zamek nie ma jeszcze żołnierzy. Nabór ogłasza się w donżonie.")
		Garrison.KITCHEN:
			lines.append(UiTheme.inline("icons/good_soup") + " Miski w okienku: %d. Je teraz: %d." % [b.output.get(Garrison.THICK, 0), here.get(Garrison.Does.DINNER, 0)])
			lines.append("Żołnierze jedzą w południe, sąsiedzi po nich, do wieczora.")
		Garrison.ARMOURY:
			var n := 0
			for k: int in here.values():
				n += k
			lines.append(people + ("Pracuje tu teraz: %d." % n if n else "Teraz nikogo tu nie ma. Toczydło odpoczywa."))
			if g.soldiers.is_empty():
				lines.append("Zamek nie ma jeszcze żołnierzy. Nabór ogłasza się w donżonie.")
			else:
				lines.append("O swoje rzeczy zadbało i ćwiczy szybciej: %d z %d." % [g.soldiers.values().filter(g.cares).size(), g.soldiers.size()])
				lines.append(UiTheme.inline("icons/good_arms") + " W stojaku: %d. W zapasie: broń %d, przeszywanice %d." % [g.in_racks(), _sim.stockpile.amount(GearSystem.ARMS), _sim.stockpile.amount(GearSystem.GAMBESON)])
		Garrison.CHAPEL:
			lines.append(people + "W ławkach: %d." % here.get(Garrison.Does.PEW, 0))
			var away := g.far_away()
			lines.append(UiTheme.inline("symbols/anchor") + (" Świeczki za nasze statki w drodze: %d." % away if away else " Wszystkie nasze statki są w domu."))
			lines.append("Dzwon bije w południe, wieczorem i gdy statek wraca z daleka.")


func _sea_near(b: Building) -> bool:
	var map := _sim.region
	var wet := 0
	for z: int in range(-64, 65, 8):
		for x: int in range(-64, 65, 8):
			var at := Vector2i(b.middle()) + Vector2i(x, z)
			if map.in_bounds(at.x, at.y) and map.is_water(at.x, at.y) and map.heights[map.index(at.x, at.y)] < map.water_level - 6:
				wet += 1
	return wet >= 6


func _refresh() -> void:
	var b: Building = _sim.buildings.buildings.get(_id) if _sim else null
	if b == null:
		visible = false
		return
	var def: BuildingDef = _sim.building_defs.get(b.def_id)
	_title.text = def.display_name if def else String(b.def_id)
	if b.def_id != _drawn:
		_drawn = b.def_id
		_picture.texture = UiTheme.icon("build_" + b.def_id)
	_refresh_annex(b, def)
	_refresh_roof(b)
	var producer := def != null and def.works()
	_board.visible = b.done and def != null and def.office
	_dress.visible = b.done and def != null and def.slip and not ShipWorkshopPanel.ships(_sim).is_empty()
	_soldiers.visible = b.done and b.def_id == Garrison.KEEP
	_guards.visible = _soldiers.visible and not _sim.garrison.soldiers.is_empty()
	_veteran.visible = _soldiers.visible and not _sim.garrison.veteran.coming and _sim.garrison.veteran.id == 0 and not _sim.garrison.soldiers.is_empty()
	if _soldiers.visible:
		_soldiers.set_value(_sim.garrison.wanted)
	_salute.visible = b.done and def != null and def.battery
	_salute.disabled = _salute.visible and not _sim.battery.ready(b)
	_reserve.visible = b.done and def != null and def.third_outputs.has(Battery.GUN) and &"black_powder" in _sim.privileges.granted
	_timber.visible = b.done and TimberReserve.eats(def)
	_timber.text = "Drewno na budowę: zostaw %d" % _sim.timber.kept if _sim.timber.kept else "Drewno na budowę: nic nie zostawiaj"
	_reserve.text = "Działa na zapas: tak" if _sim.battery.reserve else "Działa na zapas: nie"
	_order_row.visible = b.done and def != null and def.slip and b.order == null
	_cancel_ship.visible = b.done and b.order != null and b.order.launch_tick < 0
	if _order_row.visible:
		_show_kinds(def)
	if _order_row.visible and _ship_name.text == "" and not _ship_name.has_focus():
		_offer_name()
	_kinds.visible = _order_row.visible
	var warship := _arms_boat() if _order_row.visible else null
	_arms_row.visible = warship != null
	if warship:
		_arms.text = "Zdejmij działa: „%s”" % warship.name if Gunnery.armed(warship) else "Uzbrój „%s”: %d %s" % [warship.name, _sim.gunnery.guns_of(warship), "działa" if _sim.gunnery.guns_of(warship) < 5 else "dział"]
		_arms.disabled = not Gunnery.armed(warship) and not _sim.gunnery.allowed()
		_next_ship.visible = _sim.gunnery.candidates(def).size() > 1
	_cancel_ship.text = "Anuluj przebudowę" if b.order and b.order.refits() else "Anuluj zamówienie"
	if b.order and b.order.called_off:
		_cancel_ship.visible = false
	_pause.visible = b.done and producer
	_crops.visible = b.done and def != null and def.garden
	if _crops.visible and b.crop != _crops.current and b.crop != &"":
		_crops.choose(b.crop)
	_places.visible = b.done and def != null and def.employs()
	_flock.visible = b.done and (Poultry.keeps(def) or _sim.herder(def) != null)
	if _flock.visible:
		_flock.min_value = Poultry.LEAST if Poultry.keeps(def) else Shepherding.LEAST
		_flock.max_value = Poultry.MOST if Poultry.keeps(def) else _sim.herder(def).most(b.cells.size())
	_priority.visible = _places.visible
	_bar.visible = not b.done or producer
	if not b.done:
		var left := b.finish_tick - _sim.tick
		@warning_ignore("integer_division")
		_write(["Budowa: %d%%\nZostało ok. %d h %02d min gry.\nRozbiórka teraz zwróci cały koszt." % [
			roundi(b.progress(_sim.tick) * 100.0), left / 60, left % 60]])
		_bar.value = b.progress(_sim.tick)
		_bar.visible = true
		return
	if not producer:
		var lines: PackedStringArray = [def.description if def else ""]
		if def and def.employs():
			_add_porters(lines, b, def)
		if b.def_id == Garrison.KEEP:
			_add_garrison(lines, b)
		if b.def_id in [Garrison.BARRACKS, Garrison.KITCHEN, Garrison.CHAPEL, Garrison.ARMOURY]:
			_add_castle_house(lines, b)
		for w: Dwelling in _sim.population.dwellings_of(b.id):
			if w.household_id:
				lines.append(UiTheme.inline("symbols/people") + " " + PopulationPanel.family_text(_sim, _sim.population.households[w.household_id]))
			else:
				lines.append(UiTheme.inline("symbols/house") + " Wolne mieszkanie (%d miejsc) — zamieszka tu nowa para albo rodzina z obozu." % w.capacity)
		if _sim.comforts.dishes.has(b.id):
			lines.append(UiTheme.inline("icons/good_pots") + " Własne naczynia: jedzenie starcza tu na dłużej.")
		if _sim.comforts.oils.has(b.id):
			lines.append(UiTheme.inline("icons/good_oil") + " Oliwa w kuchni: jedzenie starcza na dłużej, a wieczorem świeci lampka.")
		if _sim.comforts.soaps.has(b.id):
			lines.append(UiTheme.inline("icons/good_soap") + " Mydło: w dniu prania rodzina jest świeża i pracuje trochę żwawiej.")
		if _sim.comforts.sachets.has(b.id):
			lines.append(UiTheme.inline("icons/good_sachets") + " Woreczek na mole: płaszcze w tym domu noszą się o połowę dłużej.")
		if _sim.comforts.painted.has(b.id):
			lines.append(UiTheme.inline("icons/good_blue_dye") + " Niebieskie drzwi i okiennice: muchy omijają ten dom, więc wiosną i latem jedzenie starcza na dłużej.")
		_write(lines)
		_bar.visible = false
		return
	var lines: PackedStringArray = []
	if def.slip:
		_show_yard(lines, b, def)
		return
	# one tree gives whole logs, so what the land adds is only told there
	var recipe := UiStyle.goods_text(ProductionSystem.outputs(b, def) if def.harvest == &"tree" else _sim.gifts.harvest(b, def), _goods)
	if def.inn:
		recipe = "Wieczorem potańcówka albo kręgle, a kto na starość nie pracuje, już po południu gra w warcaby. Osadnicy mają wszystko za darmo: dorośli piwo i cydr, dzieci sok z jabłek, a do tego ser i szarlotkę. Płacą tylko marynarze. Kto spędzi tu wieczór, nazajutrz jest wypoczęty i pracuje trochę żwawiej."
	elif def.bath:
		recipe = "Wodę grzeje samo źródło, a wstęp jest wolny. Kto się tu wygrzał, jest nazajutrz wypoczęty i pracuje trochę żwawiej, a umyty mydłem jeszcze dzień dłużej. Jedna kostka starcza dla %d osób." % BathLife.LATHER
	elif def.tavern:
		recipe = "Marynarze płacą złotem za piwo i cydr, a gdy ich brak, za rybę i ser. Dla naszych załóg i osadników wszystko jest za darmo. Kto spędzi tu wieczór, nazajutrz jest wypoczęty i pracuje trochę żwawiej."
	elif def.office:
		recipe = "Kapitan portu wypatruje statków, wciąga na maszt banderę gościa i wita każdy duży statek przy trapie. Trzy dni naprzód wie, który obcy kupiec płynie i co lubi, więc zdążysz to odłożyć."
	elif def.watch:
		recipe = "W dzień straż ćwiczy i zmienia się przy budce, w nocy chodzi z latarnią od domu do domu. Kto usłyszy kroki pod oknem, śpi spokojnie, a rano jest wypoczęty i pracuje trochę żwawiej. Bez straży nic złego się nie dzieje."
	elif def.battery:
		recipe = "Trzy działa na nabrzeżu. W dzień witają salwą statek króla, obcych kupców i nasze duże okręty. Powitani goście mają dobry humor i dają za wszystko o 1/10 więcej. Salwa to jedna beczułka prochu."
	elif def.market:
		recipe = "Z każdego domu ktoś przychodzi z koszykiem po rybę na kolację. Świeża ryba syci mocniej: dwie z targu wystarczą tam, gdzie z magazynu poszłyby trzy. Kucharze obcych statków płacą złotem."
	elif Poultry.keeps(def):
		recipe = "Jajka, a czasem trochę mięsa. Zboże mile widziane: najedzone kury niosą dwa razy więcej."
	elif PigKeeping.pigs(def):
		recipe = "Dużo mięsa i trochę skór z nadwyżki stada. Świniarz karmi raz dziennie: warzywami, gdy jest ich w osadzie z zapasem, a inaczej obierkami. Jesienią i zimą szuka też trufli w lesie."
	elif CowKeeping.cows(def):
		recipe = "Mleko przez cały rok, a z nadwyżki stada mięso i skóry. Krowiarz doi rano i po południu; latem kosi siano na zimę."
	elif HorseKeeping.horses(def):
		recipe = "Konie do zaprzęgu. Źrebak rośnie dziesięć dni, a zanim dorośnie, trzy razy ćwiczy na długiej linie. Potem czeka tu na woźnicę: wóz z dwoma końmi bierze o połowę więcej. Możesz też wpisać konie na listę statku kupieckiego."
	elif Shepherding.keeps(def):
		recipe = "Wełna ze strzyżenia wiosną i jesienią, a z nadwyżki stada trochę mięsa. Latem pasterz kosi siano na zimę."
	elif not def.second_outputs.is_empty():
		var ways: Array[String] = []
		for way: Array in def.recipes():
			ways.append("%s  →  %s" % [UiStyle.goods_text(way[0], _goods) if not (way[0] as Dictionary).is_empty() else "z dołu", UiStyle.goods_text(way[1], _goods)])
		recipe = "\nalbo  ".join(ways)
	elif def.harvest == ProductionSystem.BEES:
		recipe = "Od wiosny do jesieni miód, zimą pszczoły śpią w ulach. Z miodu piwowar robi miód pitny, a piekarz pierniki."
	elif not def.recipe_inputs.is_empty():
		recipe = UiStyle.goods_text(def.recipe_inputs, _goods) + "  →  " + recipe
	elif def.harvest == &"tree":
		recipe = "1 drzewo  →  " + recipe
	elif def.harvest == &"fish":
		recipe = "Rybacy przynoszą to, co sami złowią"
	elif ForageSystem.gathers(def):
		recipe = "Zbieracze przynoszą to, co dojrzało: wiosną zioła, latem jagody, jesienią grzyby, orzechy i jabłka"
	elif Hunting.hunts_here(def):
		recipe = "Myśliwi przynoszą to, co upolują: mięso, a z dużej zwierzyny także skóry"
	elif SeaFishing.fishes(def):
		recipe = "Załoga kutra przynosi to, co złowi w sieć"
	var time := roundi(float(ProductionSystem.cycle_work(b, def)) / ProductionSystem.staff(b, def))
	@warning_ignore("integer_division")
	var gift := GiftRow.text(_sim, def.id)
	if def.sown():
		_add_field(lines, b, def)
	else:
		lines.append(recipe if def.harvest in OWN_PACE or def.tavern or def.bath or def.market or def.office or def.watch or def.battery else "%s  (%d h %02d min pracy)" % [recipe, time / 60, time % 60])
	if gift != "":
		lines.append(gift)
	if not b.cells.is_empty():
		lines.append("Powierzchnia: %d m²" % b.cells.size())
	var status := b.status as ProductionSystem.Status
	lines.append(_status_line(status))
	if def.tavern:
		_add_tavern(lines, b, status)
	elif def.bath:
		_add_bath(lines, b)
	elif def.market:
		_add_market(lines, b)
	elif def.office:
		_add_office(lines)
	elif def.watch:
		_add_watch(lines, b)
	elif def.battery:
		_add_battery(lines, b)
	elif status == ProductionSystem.Status.WOOD_KEPT:
		lines.append("W składach jest %d drewna, a %d ma czekać na Twoje budowy. Ruszą, gdy będzie więcej." % [_sim.stockpile.amount(&"wood"), _sim.timber.kept])
	elif def.id == &"winery" and status == ProductionSystem.Status.NO_INPUT:
		lines.append("Winiarze biorą tylko nadwyżkę winogron: najpierw każdy ma co jeść, na ponad %d dni." % roundi(Letters.KEEP_FOOD_DAYS))
	elif def.id == &"spice_house" and status == ProductionSystem.Status.NO_INPUT:
		lines.append("Czekają na świeże przyprawy z ogrodu. Na woreczki biorą wełnę dopiero wtedy, gdy starcza jej na płaszcze dla wszystkich.")
	elif def.id == &"dye_house" and status == ProductionSystem.Status.NO_INPUT:
		lines.append("Czekają na urzet z pola i drewno pod kadzie. Na sukno biorą wełnę dopiero wtedy, gdy starcza jej na płaszcze dla wszystkich.")
	elif def.id == BlackPowder.MILL and status == ProductionSystem.Status.NO_INPUT:
		lines.append("Czekają na węgiel drzewny ze smolarni i na saletrę. Saletra rośnie tu sama w grządkach, gdy krowiarz albo świniarz przywiezie taczkę obornika.")
	elif def.id == &"oil_mill" and status == ProductionSystem.Status.NO_INPUT:
		lines.append("Oliwiarze biorą tylko nadwyżkę oliwek: najpierw każdy ma co jeść, na ponad %d dni." % roundi(Letters.KEEP_FOOD_DAYS))
	elif def.luxury and status == ProductionSystem.Status.NO_INPUT:
		lines.append("Piwowarzy biorą tylko nadwyżki: miód, gdy jest, jabłka, gdy jedzenia jest na ponad %d dni, a zboże, gdy zostaje go w składach na %d dni chleba." % [roundi(Letters.KEEP_FOOD_DAYS), LogisticsSystem.KEEP_GRAIN_DAYS])
	var team: PackedStringArray = []
	for c: Citizen in _sim.workforce.workers_of(b.id):
		team.append(c.given_name)
	if not team.is_empty() or not def.sown() or _sim.farming.busy(b, def):
		lines.append(UiTheme.inline("symbols/people") + " Pracują tu: %s" % (", ".join(team) if not team.is_empty() else "nikt"))
	var away := _sim.logistics.away_from(b.id)
	if away:
		lines.append("Noszą towary: %d" % away)
	_set_places(b, def)
	if def.harvest == &"tree":
		lines.append("Drzewa w zasięgu %d m: %d" % [def.work_radius,
			_sim.production.trees_in_radius(ProductionSystem.centre(b), def.work_radius)])
		var kept := _sim.production.trees_in_radius(ProductionSystem.centre(b), def.work_radius, true)
		if kept:
			lines.append("W parku, tych nie ruszają: %d" % kept)
	elif def.harvest == ProductionSystem.BEES:
		var near := Pollination.around(_sim, ProductionSystem.centre(b), def.work_radius)
		lines.append("Pszczoły pomagają sadom i ogrodom do %d m stąd (+%d%%): %s" % [def.work_radius, Pollination.MORE, str(near) if near else "żadnego tu jeszcze nie ma"])
	elif def.harvest == &"fish":
		var g := _sim.routine.grounds(b)
		lines.append("Łódki: %d · miejsca z wędką: %d" % [g.boats, g.places.size()])
		var out := 0
		for c: Citizen in _sim.workforce.workers_of(b.id):
			out += c.fish + floori(_sim.routine.fished(c, def, _sim.tick))
		lines.append("Złowione, jeszcze nie w chacie: %d" % out)
	elif SeaFishing.fishes(def):
		_add_cutter(lines, b)
	elif ForageSystem.gathers(def):
		var near := _sim.forage.around(ProductionSystem.centre(b), def.work_radius)
		lines.append("Dojrzałe rośliny w zasięgu %d m: %d z %d" % [def.work_radius, near.y, near.x])
	elif Poultry.keeps(def):
		_add_hens(lines, b)
	elif CowKeeping.cows(def):
		_add_cows(lines, b)
	elif HorseKeeping.horses(def):
		_add_horses(lines, b)
	elif Shepherding.keeps(def):
		_add_sheep(lines, b)
	elif PigKeeping.pigs(def):
		_add_pigs(lines, b)
	elif Hunting.hunts_here(def):
		_add_hunt(lines, b, def)
	if def.third_outputs.has(Battery.GUN) and _sim.battery.reserve:
		lines.append("Hutnicy odleją %d działa do składu, na sprzedaż albo na później." % Battery.RESERVE)
	elif b.casting:
		lines.append("Na nabrzeżu czekają na działo, więc następny wytop idzie do formy.")
	if not def.recipe_inputs.is_empty() or not def.second_inputs.is_empty():
		lines.append("W budynku: %s" % (UiStyle.goods_text(b.input, _goods) if _any(b.input) else "nic"))
	if ToolKits.uses(def):
		var sharp := _sim.tool_kits.days_left(b.id)
		if sharp > 0:
			lines.append("Narzędzia z kuźni: praca o 1/5 szybsza, jeszcze %s" % days_text(sharp))
		elif _sim.stockpile.amount(ToolKits.GOOD) > 0:
			lines.append("Narzędzia z kuźni są już w drodze")
	if def.id == &"quarry" and _sim.powder.since(b) >= 0:
		lines.append("Odstrzał! Wszyscy za tarczę, palce w uszy.")
	elif def.id == &"quarry" and b.input.get(BlackPowder.GOOD, 0) > 0:
		lines.append("Beczułki prochu: %d. Raz dziennie wielkie BUM i od razu %d bloków kamienia." % [b.input[BlackPowder.GOOD], BlackPowder.STONE])
	if def.id == HorseShoes.FORGE:
		var visit := _sim.horse_shoes.at_forge(b.id)
		if visit:
			lines.append("%s: %s" % [_sim.horse_shoes.called(visit.shed, visit.horse), "ma już nowe podkowy" if visit.shod else "właśnie dostaje nowe podkowy" if visit.since >= 0 else "idzie po nowe podkowy"])
	if _any(b.output):
		lines.append("Czeka na odbiór: %s" % UiStyle.goods_text(b.output, _goods))
		if b.workers > 0 and def.works() and _sim.logistics.short_of_hands(_sim.logistics.makes_food(b)):
			lines.append("Mało kto nosi, więc załoga sama odnosi towar. Tragarze w magazynie ją odciążą.")
	var way := _sim.logistics.store_distance(_sim.routine.door_cell(b), _sim.logistics.makes_food(b))
	if not def.office and not def.watch and not def.battery and way >= 0.0:
		lines.append("Do najbliższego składu: %d m" % roundi(way))
	if not def.office and not def.watch and not def.battery and not _sim.logistics.sheds().is_empty():
		lines.append("Dojazd wozem: %s" % ("jest" if _sim.logistics.on_cart_road(b, _sim.logistics.makes_food(b)) else "brak — doprowadź drogę do drzwi i do magazynu"))
	_write(lines)
	_bar.value = ProductionSystem.progress(b, def)
	_bar.visible = def.harvest not in OWN_PACE and not def.office and not def.watch and not def.battery and not def.bath
	_pause.text = "Wznów" if b.paused else "Wstrzymaj"


## Who lives in a coop, what lies in the nests, and whether they have grain.
func _add_hens(lines: PackedStringArray, b: Building) -> void:
	var f := _sim.poultry.flock(b)
	_flock.set_value(f.limit)
	if f.hens.is_empty():
		match f.crate:
			Flock.Crate.AT_SEA:
				lines.append("Pierwsze kury płyną statkiem. Opiekun odbierze je przy trapie.")
			Flock.Crate.WAITING:
				lines.append("Skrzynka z pierwszymi kurami czeka. Ktoś musi po nią pójść!")
			Flock.Crate.CARRIED:
				lines.append("Pierwsze kury są już w drodze do kurnika.")
		return
	var n := f.count(_sim.tick)
	lines.append("Kury: %d · koguty: %d · kurczaki: %d" % [n.x, n.y, n.z])
	lines.append("Jajka w gniazdach: %d" % f.eggs)
	if f.brood:
		@warning_ignore("integer_division")
		lines.append("Kwoka siedzi na jajkach (%d). Pisklęta za: %s." % [f.brood, _days(maxi(ceili(float(f.brood_until - _sim.tick) / GameCalendar.MINUTES_PER_DAY), 1))])
	lines.append("Ziarno: %s" % ("dziś sypane, kury zadowolone" if _sim.poultry.has_grain(f) else "brak, szukają jedzenia same"))
	var spare := _sim.poultry.surplus(f).size()
	if spare:
		lines.append("Ponad stado: %d. Wieczorem opiekun zostawi z nich mięso." % spare)


## Who lives on a pasture, the shearing, the hay and what else there is.
func _add_sheep(lines: PackedStringArray, b: Building) -> void:
	var h := _sim.shepherding.herd(b)
	_flock.set_value(h.limit)
	match h.coming:
		FarmHerd.Coming.NONE:
			lines.append("Pierwsze owce się zapowiedziały. Zaraz ktoś je przyprowadzi.")
		FarmHerd.Coming.AT_SEA:
			lines.append("Pierwsze owce płyną statkiem. Zejdą po trapie zaraz za osadnikami.")
		FarmHerd.Coming.LANDING:
			lines.append("Owce schodzą po trapie!")
		FarmHerd.Coming.WAITING:
			lines.append("Pierwsze owce czekają. Pasterz musi po nie pójść!")
		FarmHerd.Coming.LED:
			lines.append("Pasterz prowadzi owce do domu.")
	if h.coming != FarmHerd.Coming.HOME:
		return
	var n := h.count(_sim.tick)
	lines.append("Owce: %d · barany: %d · jagnięta: %d" % [n.x, n.y, n.z])
	var season := _sim.calendar.season(_sim.tick)
	if season in [0, 2]:
		var ready := h.sheep.filter(func(s: FarmHerd.Sheep) -> bool: return h.grown(s, _sim.tick) and s.wool >= Shepherding.FLEECE).size()
		lines.append("Czas strzyżenia! Gotowe do strzyżenia: %d" % ready)
	else:
		var left := _sim.calendar.days_per_season - _sim.calendar.day_of_season(_sim.tick)
		lines.append("Następne strzyżenie: %s, za %s" % ["jesienią" if season == 1 else "wiosną", _days(left)])
	lines.append("Siano na zimę: %d z %d" % [h.hay, Shepherding.hay_wanted(h)])
	if _sim.shepherding.hungry(h):
		lines.append(UiTheme.colored("Brakuje siana: owce są głodne i dadzą mniej wełny", UiTheme.RED))
	var spare := _sim.shepherding.surplus(h).size()
	if spare:
		lines.append("Ponad stado: %d. Wieczorem pasterz zostawi z nich mięso." % spare)


## Who lives in a pig pen, what is in the pail and how the mud is.
func _add_pigs(lines: PackedStringArray, b: Building) -> void:
	var keeping := _sim.pig_keeping
	var h := keeping.herd(b)
	_flock.set_value(h.limit)
	match h.coming:
		FarmHerd.Coming.NONE:
			lines.append("Pierwsze świnie się zapowiedziały. Zaraz ktoś je przyprowadzi.")
		FarmHerd.Coming.AT_SEA:
			lines.append("Pierwsze świnie płyną statkiem. Zejdą po trapie zaraz za osadnikami.")
		FarmHerd.Coming.LANDING:
			lines.append("Świnie schodzą po trapie!")
		FarmHerd.Coming.WAITING:
			lines.append("Pierwsze świnie czekają. Świniarz musi po nie pójść!")
		FarmHerd.Coming.LED:
			lines.append("Świniarz prowadzi świnie do domu.")
	if h.coming != FarmHerd.Coming.HOME:
		return
	var n := h.count(_sim.tick)
	lines.append("Lochy: %d · knury: %d · prosięta: %d" % [n.x, n.y, n.z])
	if keeping.hungry(h):
		lines.append(UiTheme.colored("Nikt nie przyniósł wiadra: świnie są głodne i nie będzie prosiąt", UiTheme.RED))
	elif h.fed_slot >= 0:
		lines.append("Ostatnie wiadro: %s" % ("warzywa, świnie zadowolone" if h.well_fed else "same obierki, więc mięsa będzie mniej"))
	lines.append("Warzywa na dzień: %d · osada ma na zbyciu: %d" % [keeping.portions(h), keeping.spare_vegetables()])
	var places := _sim.truffles.around(b)
	var nose := _sim.truffles.nose(h)
	if places.x == 0:
		lines.append("Trufle: brak w pobliżu. Rosną pod drzewami w lesie, do %d m stąd" % roundi(Truffles.REACH))
	elif nose:
		var who := Truffles.name_of(b.id, nose.id)
		var walk := _sim.truffles.of_building(b.id)
		if walk:
			lines.append(UiTheme.colored("%s jest na spacerze i szuka trufli%s" % [who, "" if walk.last != 0 else " (jedną właśnie zjadła)"], Color("#3f7a2c")))
		elif _sim.truffles.season():
			lines.append("Trufle w pobliżu: %d z %d miejsc. Najlepszy nos: %s" % [places.y, places.x, who])
		else:
			lines.append("Trufle w pobliżu: %d miejsc, zbiory jesienią i zimą. Najlepszy nos: %s" % [places.x, who])
	lines.append("Błotko: %s" % (["w sam raz", "świeżo podlane" if _sim.tick < h.wet_until else "podsycha, świniarz je podleje", "jesienne, największe", "zamarzło do wiosny"] as Array[String])[_sim.calendar.season(_sim.tick)])
	var spare := keeping.surplus(h).size()
	if spare:
		lines.append("Ponad stado: %d. Wieczorem świniarz zostawi z nich mięso." % spare)


## Who lives on a cow pasture, how the milking goes and whether there is hay.
func _add_cows(lines: PackedStringArray, b: Building) -> void:
	var keeping := _sim.cow_keeping
	var h := keeping.herd(b)
	_flock.set_value(h.limit)
	match h.coming:
		FarmHerd.Coming.NONE:
			lines.append("Pierwsze krowy się zapowiedziały. Zaraz ktoś je przyprowadzi.")
		FarmHerd.Coming.AT_SEA:
			lines.append("Pierwsze krowy płyną statkiem. Zejdą po trapie zaraz za osadnikami.")
		FarmHerd.Coming.LANDING:
			lines.append("Krowy schodzą po trapie!")
		FarmHerd.Coming.WAITING:
			lines.append("Pierwsze krowy czekają. Krowiarz musi po nie pójść!")
		FarmHerd.Coming.LED:
			lines.append("Krowiarz prowadzi krowy do domu.")
	if h.coming != FarmHerd.Coming.HOME:
		return
	var n := h.count(_sim.tick)
	lines.append("Krowy: %d · byki: %d · cielęta: %d" % [n.x, n.y, n.z])
	if keeping.stuffed(b):
		lines.append(UiTheme.colored("Bańki pełne! Dojenie czeka, aż ktoś odbierze mleko", UiTheme.RED))
	else:
		var full := h.sheep.filter(func(s: FarmHerd.Sheep) -> bool: return not s.ram and h.grown(s, _sim.tick) and s.wool >= CowKeeping.UDDER).size()
		lines.append("Czekają na dojenie: %d" % full if full else "Wszystkie wydojone, następne dojenie za kilka godzin")
	lines.append("Siano na zimę: %d z %d" % [h.hay, Shepherding.hay_wanted(h)])
	if keeping.hungry(h):
		lines.append(UiTheme.colored("Brakuje siana: krowy są głodne i dają połowę mleka", UiTheme.RED))
	var spare := keeping.surplus(h).size()
	if spare:
		lines.append("Ponad stado: %d. Wieczorem krowiarz zostawi z nich mięso i skóry." % spare)


## "1 dzień", "5 dni".
static func _days(n: int) -> String:
	return "1 dzień" if n == 1 else "%d dni" % maxi(n, 0)


static func _in_days(n: int) -> String:
	return "za %s" % _days(n) if n > 0 else "jeszcze dziś"


## What the rain has done for the crop.
func _add_rain(lines: PackedStringArray, b: Building) -> void:
	@warning_ignore("integer_division")
	var hours := Farming.sooner(b) / 60
	if hours > 0:
		lines.append(UiTheme.colored("Deszcz przyspieszył zbiór o %d godz." % hours, Color("#2f6f94")))


## The year of a field: what it gives and what comes next.
func _add_field(lines: PackedStringArray, b: Building, def: BuildingDef) -> void:
	if b.manured:
		lines.append(UiTheme.colored("Nawiezione przez pasterza: plon większy o %d%%" % roundi((Farming.DUNG_GIVES - 1.0) * 100.0), Color("#3f7a2c")))
	if Pollination.percent(_sim, def, b.cells):
		lines.append(UiTheme.colored("Pszczoły z pasieki pomagają: plon większy o %d%%" % Pollination.MORE, Color("#3f7a2c")))
	if def.garden:
		_add_garden(lines, b, def)
		return
	if def.perennial():
		_add_perennial(lines, b, def)
		return
	lines.append("Zbiór raz w roku: %s" % UiStyle.goods_text(_sim.gifts.harvest(b, def), _goods))
	match _sim.farming.stage(b, def):
		Farming.Stage.FALLOW:
			lines.append("Siew zacznie się latem (za %s), a żniwa będą w następne lato" % _days(_sim.farming.days_to_sowing()))
		Farming.Stage.SOW:
			lines.append("Rolnicy sieją. Żniwa w następne lato")
		Farming.Stage.GROW:
			@warning_ignore("integer_division")
			var days := _sim.farming.ripe_tick(b) / GameCalendar.MINUTES_PER_DAY - _sim.calendar.day(_sim.tick)
			lines.append("Żniwa %s. Do tego czasu rolnicy pracują gdzie indziej" % _in_days(days))
			_add_rain(lines, b)
		Farming.Stage.MOW:
			lines.append("Żniwa! Kto ma wolne ręce, pomaga kosić")
		Farming.Stage.GATHER:
			lines.append("Żniwa! Snopki idą do bramy: %d z %d" % [b.gathered, Farming.sheaves(b, def)])


## Apple trees, hops or grapes: planted once, then a harvest every year.
func _add_perennial(lines: PackedStringArray, b: Building, def: BuildingDef) -> void:
	lines.append(("Zbiór dwa razy w roku, pod koniec wiosny i pod koniec lata: %s" if def.spice_beds else "Zbiór dwa razy w roku, w połowie lata i w połowie jesieni: %s" if def.woad_rows else "Zbiór co jesień: %s" if def.orchard else "Winobranie na początku jesieni: %s" if def.vines else "Zbiór pod koniec jesieni: %s" if def.olive_trees else "Zbiór co roku pod koniec lata: %s") % UiStyle.goods_text(_sim.gifts.harvest(b, def), _goods))
	if _sim.gifts.sunny(def, b.cells):
		lines.append(UiTheme.colored("Słoneczny stok: +%d%%" % LandGifts.SUNNY, Color("#3f7a2c")))
	if LandGifts.aged(b, def):
		lines.append(UiTheme.colored("Stare drzewa: +%d%%" % LandGifts.aged(b, def), Color("#3f7a2c")))
	match _sim.farming.stage(b, def):
		Farming.Stage.FALLOW:
			lines.append("Ziemia zmarzła. Sadzenie wiosną (za %s)" % _days(_sim.farming.days_to_planting()))
		Farming.Stage.SOW:
			lines.append("Sadzą krokusy, pieprz, imbir, koper i maki. Wystarczy raz" if def.spice_beds else "Sadzą urzet. Wystarczy raz, a jeden róg zostanie w kwiatach na nasiona" if def.woad_rows else "Sadzą młode jabłonki. Pierwsze jabłka jesienią przyszłego roku" if def.orchard else "Sadzą winorośl przy palikach. Wystarczy raz, potem owocuje co roku" if def.vines else "Sadzą drzewka oliwne. Niektóre pożyją dłużej niż nasze kamienne domy" if def.olive_trees else "Sadzą chmiel przy tyczkach. Wystarczy raz, potem odrasta sam")
		Farming.Stage.GROW:
			@warning_ignore("integer_division")
			var days := _sim.farming.ripe_of(b, def) / GameCalendar.MINUTES_PER_DAY - _sim.calendar.day(_sim.tick)
			if def.orchard and not b.harvested:
				lines.append("Drzewka rosną (%d%%). Pierwsze jabłka %s" % [roundi(_sim.farming.grown_up(b, def) * 100.0), _in_days(days)])
			else:
				lines.append(("Najbliższy zbiór %s" if def.spice_beds or def.woad_rows else "Jabłka %s" if def.orchard else "Winobranie %s" if def.vines else "Oliwki %s" if def.olive_trees else "Zbiór chmielu %s") % _in_days(days))
			_add_rain(lines, b)
		Farming.Stage.MOW:
			lines.append("Zbiory! Kwiaty skubie się na kolanach, imbir wyciąga siłą, a przy pieprzu kicha" if def.spice_beds else "Zbiory! Liście idą do koszy, zielone jak każde inne. Na razie" if def.woad_rows else "Zbiory! Jabłka z ziemi i z drabin trafiają do skrzynek" if def.orchard else "Winobranie! Grona idą do koszy, a czasem prosto do buzi" if def.vines else "Zbiory! Oliwki czesze się grabiami prosto na płachty" if def.olive_trees else "Zbiory! Jedni tną ze szczudeł, drudzy ściągają hakiem")
		Farming.Stage.GATHER:
			lines.append(("Skrzynki idą do bramy: %d z %d" if def.orchard or def.vines else "Kosze idą do bramy: %d z %d" if def.olive_trees or def.spice_beds or def.woad_rows else "Skubią szyszki do koszy: %d z %d") % [b.gathered, Farming.sheaves(b, def)])


## A vegetable garden: what grows, when it is picked and what comes after it.
func _add_garden(lines: PackedStringArray, b: Building, def: BuildingDef) -> void:
	var grows := CropPicker.name_of(b.planted if b.planted != &"" else b.crop).to_lower()
	lines.append("Jeden zbiór: %s" % UiStyle.goods_text(_sim.gifts.harvest(b, def), _goods))
	if Crops.fresh(b):
		lines.append(UiTheme.colored("Nowa uprawa: plon większy o %d%%" % Crops.FRESH, Color("#3f7a2c")))
	match _sim.farming.stage(b, def):
		Farming.Stage.FALLOW:
			lines.append("Ogród odpoczywa. Sadzenie wiosną (za %s)" % _days(_sim.farming.days_to_planting()))
		Farming.Stage.SOW:
			lines.append("Ogrodnicy sadzą: %s" % grows)
		Farming.Stage.GROW:
			@warning_ignore("integer_division")
			var days := _sim.farming.ripe_of(b, def) / GameCalendar.MINUTES_PER_DAY - _sim.calendar.day(_sim.tick)
			lines.append("Rośnie: %s. Zbiór %s" % [grows, _in_days(days)])
			_add_rain(lines, b)
		Farming.Stage.MOW:
			lines.append("Zbiory! Wszyscy wyrywają: %s" % grows)
		Farming.Stage.GATHER:
			lines.append("Zbiory! Skrzynki idą do bramy: %d z %d" % [b.gathered, Farming.sheaves(b, def)])
	if b.planted != &"" and b.crop != b.planted:
		lines.append("Potem: %s" % CropPicker.name_of(b.crop).to_lower())
	elif b.planted == &"" and b.previous != &"" and b.crop == b.previous and b.crop != Crops.MIXED:
		lines.append("Wskazówka: inna uprawa niż ostatnio da trochę więcej")


## What the hunters are doing now and the game around.
func _add_hunt(lines: PackedStringArray, b: Building, def: BuildingDef) -> void:
	var h: Hunt = _sim.hunting.hunts.get(b.id)
	if h:
		var what: String = GAME_NAMES[h.kind]
		match h.stage:
			Hunt.Stage.TRACK:
				lines.append("Tropią: %s" % what)
			Hunt.Stage.STALK, Hunt.Stage.AIM, Hunt.Stage.SHOT:
				lines.append("Podchodzą po cichu: %s" % what)
			Hunt.Stage.FETCH, Hunt.Stage.TIE:
				lines.append("Upolowali: %s" % what)
			Hunt.Stage.CARRY:
				lines.append("Niosą do chaty: %s" % what)
			Hunt.Stage.HOME:
				lines.append("Wracają z pustymi rękami")
	var near := _sim.hunting.game_near(ProductionSystem.centre(b), def.work_radius)
	lines.append("Zwierzyna w zasięgu %d m: %d (do upolowania: %d)" % [def.work_radius, near.x, near.y])
	if b.workers == 1:
		lines.append("W pojedynkę: tylko zające i bażanty — jelenia muszą nieść dwie osoby")


## A shipyard: the ordered ship, what it still needs, and the ships built so far.
func _show_yard(lines: PackedStringArray, b: Building, def: BuildingDef) -> void:
	var status := b.status as ProductionSystem.Status
	var built := ShipOrder.built(b, def)
	if b.order == null:
		var ship := _sim.fleet.def_of(_kind)
		var allowed := _sim.fleet.may_order(_kind)
		_order.disabled = not allowed
		if not allowed:
			lines.append("Najpierw przywilej „%s” z Księgi Przywilejów." % _sim.privileges.def(ship.privilege).title)
		if ship.description != "":
			lines.append(ship.description)
		var cost := def.recipe_inputs if ship.stage_cost.is_empty() else ship.stage_cost
		lines.append("%d etapów budowy, na każdy %s." % [ShipOrder.STAGES, UiStyle.goods_text(cost, _goods)])
		if not ship.last_cost.is_empty():
			lines.append("Na ostatni jeszcze %s, prosto z huty." % UiStyle.goods_text(ship.last_cost, _goods))
		if _arms_row.visible:
			_arms_lines(lines, _arms_boat())
	else:
		var ship := _sim.fleet.def_of(b.order.kind)
		lines.append("%s „%s”" % [ship.display_name if ship.display_name != "" else "Kuter", UiTheme.plain(b.order.name)])
		if b.order.refits():
			lines.append("Wraca na wodę bez zmian" if b.order.called_off else "Przebudowa na okręt wojenny" if b.order.arm else "Działa schodzą na brzeg")
		if b.order.ready():
			var left := maxi(b.order.launch_tick - _sim.tick, 0) if b.order.launch_tick >= 0 else 0
			@warning_ignore("integer_division")
			lines.append("Wodowanie za %d h %02d min!" % [left / 60, left % 60])
		else:
			lines.append("Etap %d z %d: %s" % [b.order.stage + 1, b.order.stages(), b.order.stage_text()])
			lines.append(_status_line(status))
			lines.append("Na miejscu: %s" % (UiStyle.goods_text(b.input, _goods) if _any(b.input) else "nic"))
	var team: PackedStringArray = []
	for c: Citizen in _sim.workforce.workers_of(b.id):
		team.append(c.given_name)
	lines.append(UiTheme.inline("symbols/people") + " Pracują tu: %s" % (", ".join(team) if not team.is_empty() else "nikt"))
	var names: PackedStringArray = []
	for boat: Boat in _sim.fleet.boats.values():
		if boat.yard == b.id:
			names.append("„%s”" % UiTheme.plain(boat.name))
	if not names.is_empty():
		lines.append("Stąd zeszły na wodę: %s" % ", ".join(names))
	_set_places(b, def)
	_write(lines)
	_bar.value = built / (b.order.stages() if b.order else ShipOrder.STAGES)
	_bar.visible = b.order != null
	_pause.text = "Wznów" if b.paused else "Wstrzymaj"


## The cutter of a net house: what it does now and what is in its hold.
func _add_cutter(lines: PackedStringArray, b: Building) -> void:
	var boat := _sim.fleet.fishing.boat_of(b.id)
	if boat == null:
		return
	var doing := "czeka przy pomoście"
	if boat.phase == Boat.Phase.OUT:
		var n := boat.net_at(_sim.tick)
		var part := boat.casts.bsearch(_sim.tick, false) % 4 if n >= 0 else 0
		doing = "płynie na łowisko" if boat.hauled == 0 and n < 0 else "na łowisku"
		if n >= 0:
			doing = ["", "zarzuca sieć", "wciąga sieć", "opróżnia sieć"][part]
			doing += " (%d z %d)" % [n + 1, boat.casts_planned()]
	elif boat.phase == Boat.Phase.HELM:
		doing = "gubernator pływa nim po zatoce"
	elif boat.phase == Boat.Phase.SAIL:
		doing = "wraca z ładunkiem" if boat.hold else "płynie do pomostu"
	elif not boat.crew.is_empty():
		doing = "załoga wchodzi na pokład (%d)" % boat.crew.size()
	elif boat.hold or _sim.workforce.workers_of(b.id).any(func(c: Citizen) -> bool: return c.fish > 0):
		doing = "rozładunek"
	lines.append("Kuter „%s”: %s" % [UiTheme.plain(boat.name), doing])
	if boat.hold:
		lines.append("Ryby w ładowni: %d" % boat.hold)


func _set_places(b: Building, def: BuildingDef) -> void:
	_places.max_value = ProductionSystem.staff(b, def)
	_places.set_value(b.wanted_workers)
	_priority.set_value(b.priority)


## Who lives at the stud, who is taught and who waits for a cart.
func _add_horses(lines: PackedStringArray, b: Building) -> void:
	var keeping := _sim.horse_keeping
	var h := keeping.herd(b)
	_flock.set_value(h.limit)
	match h.coming:
		FarmHerd.Coming.NONE:
			lines.append("Pierwsze konie się zapowiedziały. Zaraz ktoś je przyprowadzi.")
		FarmHerd.Coming.AT_SEA:
			lines.append("Pierwsze konie płyną statkiem. Zejdą po trapie zaraz za osadnikami.")
		FarmHerd.Coming.LANDING:
			lines.append("Konie schodzą po trapie!")
		FarmHerd.Coming.WAITING:
			lines.append("Pierwsze konie czekają. Stajenny musi po nie pójść!")
		FarmHerd.Coming.LED:
			lines.append("Stajenny prowadzi konie do domu.")
	if h.coming != FarmHerd.Coming.HOME:
		return
	var n := h.count(_sim.tick)
	lines.append("Klacze: %d · ogiery: %d · źrebaki: %d" % [n.x, n.y, n.z])
	var ready: Array[String] = []
	for s: FarmHerd.Sheep in h.sheep:
		if s.thin:
			ready.append(HorseKeeping.name_of(HorseKeeping.look_of(b.id, s.id)))
	for s: FarmHerd.Sheep in keeping.pupils(h):
		lines.append("%s uczy się na lonży (lekcje: %d z %d)" % [HorseKeeping.name_of(HorseKeeping.look_of(b.id, s.id)), mini(s.wool, HorseKeeping.LESSONS), HorseKeeping.LESSONS]
			if s.wool < HorseKeeping.LESSONS else "%s umie już wszystko, tylko jeszcze trochę podrośnie" % HorseKeeping.name_of(HorseKeeping.look_of(b.id, s.id)))
	if not ready.is_empty():
		lines.append("Czekają na nowy dom: %s" % ", ".join(ready))
		var free := _sim.horse_teams.wanting()
		lines.append("Wozy, które wezmą drugiego konia: %d" % free if free else "Wszystkie wozy mają już po dwa konie. Reszta może popłynąć za morze." if not _sim.logistics.sheds().is_empty() else "Postaw wozownię, a woźnica przyjdzie po konia.")
	lines.append("Siano na zimę: %d z %d" % [h.hay, Shepherding.hay_wanted(h)])
	if keeping.hungry(h):
		lines.append(UiTheme.colored("Brakuje siana: nie będzie nowych źrebaków, aż trawa odrośnie", UiTheme.RED))


## Who the porters are and what each carries now.
func _add_porters(lines: PackedStringArray, b: Building, def: BuildingDef) -> void:
	_set_places(b, def)
	var team := _sim.workforce.workers_of(b.id)
	if team.is_empty():
		lines.append("Woźnice: nikt." if def.carts else "Spichlerznicy: nikt. Jedzenie noszą ludzie bez pracy, a kot jest obrażony." if def.food_only else "Tragarze: nikt. Towary noszą ludzie bez pracy.")
	if def.carts and _sim.paths.cart_way(_sim.routine.door_cell(b), _sim.logistics.store_near(_sim.routine.door_cell(b))).is_empty():
		lines.append("Wozy nie mają jak wyjechać: doprowadź drogę do wozowni i do magazynu.")
	for c: Citizen in team:
		var h: Haul = _sim.logistics.hauls.get(c.id)
		var doing := "dogląda zboża i kota" if def.food_only and c.act == Citizen.Act.WORK else "czeka na towar"
		var visit: HorseShoes.Visit = _sim.horse_shoes.visits.get(c.id)
		if visit:
			doing = "wraca z kuźni z koniem" if visit.shod or visit.forge == 0 else "prowadzi konia do kuźni" if visit.came < 0 else "trzyma konia w kuźni"
		elif _sim.horse_teams.fetching.has(c.id):
			doing = "prowadzi do wozowni nowego konia: %s" % HorseKeeping.name_of(_sim.horse_teams.led[c.id]) if _sim.horse_teams.led.has(c.id) else "idzie do stadniny po drugiego konia"
		elif not _sim.logistics.working_hours() and h == null:
			doing = "po pracy"
		elif h:
			var good: GoodDef = _goods.get(h.good)
			var words := ["wiezie", "jedzie po"] if h.cart else ["niesie", "idzie po"]
			doing = "%s: %s %d" % [words[0] if h.loaded else words[1], good.display_name if good else String(h.good), h.count]
		lines.append("%s — %s" % [c.given_name, doing])
	if def.food_only:
		_add_food(lines)
	if def.carts:
		for i: int in def.workers:
			var left := _sim.horse_shoes.days_left(b.id, i)
			lines.append("%s: %s" % [HorseShoes.name_of(b.id, i), "podkuty, ciągnie o 1/4 szybciej (jeszcze %s)" % days_text(left) if left > 0 else "bez podków"])
			if _sim.horse_teams.has(b.id, i):
				left = _sim.horse_shoes.days_left(b.id, i + HorseTeams.SECOND)
				lines.append("Drugi koń, %s: wóz bierze o połowę więcej%s" % [_sim.horse_shoes.called(b.id, i + HorseTeams.SECOND), ", podkuty (jeszcze %s)" % days_text(left) if left > 0 else ", bez podków"])


static func days_text(n: int) -> String:
	return "1 dzień" if n == 1 else "%d dni" % n


## What a granary holds; the stock is the settlement's, however many granaries there are.
func _add_food(lines: PackedStringArray) -> void:
	var raw: Dictionary[StringName, int] = {}
	var ready: Dictionary[StringName, int] = {}
	for good: StringName in _sim.stockpile.amounts:
		if _sim.stockpile.amount(good) > 0 and _sim.logistics.is_food(good):
			(raw if good in LogisticsSystem.RAW_FOOD else ready)[good] = _sim.stockpile.amount(good)
	lines.append("Na zapas: %s" % (UiStyle.goods_text(raw, _goods) if not raw.is_empty() else "ani ziarenka"))
	lines.append("Do jedzenia: %s" % (UiStyle.goods_text(ready, _goods) if not ready.is_empty() else "pusto, tylko kot patrzy wymownie"))


static func _any(goods: Dictionary[StringName, int]) -> bool:
	for good: StringName in goods:
		if goods[good] > 0:
			return true
	return false


func _add_office(lines: PackedStringArray) -> void:
	var guests := _sim.fleet.guests
	var who: MerchantDef = _sim.merchant_defs.get(guests.expected)
	if who and guests.boat() == null:
		lines.append("W drodze do nas: %s %s, %s." % [who.display_name, who.home, PortPanel.days_text(_sim, guests.soonest())])
	lines.append("Powitanych statków: %d." % _sim.office.welcomed)


## Who stands at the box, who is on a round, and how the night was.
func _add_watch(lines: PackedStringArray, b: Building) -> void:
	var post: Citizen = _sim.population.citizens.get(_sim.watch.posts.get(b.id, 0))
	if post:
		lines.append("Przy budce stoi teraz: %s." % post.given_name)
	for id: int in _sim.watch.rounds:
		var c: Citizen = _sim.population.citizens.get(id)
		if c and c.workplace_id == b.id:
			lines.append("%s: %s." % [c.given_name, "nocny obchód z latarnią" if _sim.watch.is_night() else "obchód po osadzie"])
	if _sim.watch.nights:
		lines.append("Spokojnie przespane domy ostatniej nocy: %d." % _sim.watch.calm_homes)


## The guns that stand there, the powder, and what is missing.
func _add_battery(lines: PackedStringArray, b: Building) -> void:
	var guns := Battery.guns(b)
	lines.append("%s Działa: %d z %d" % [UiTheme.inline("icons/good_cannon"), guns, Battery.GUNS])
	lines.append("%s Beczułki prochu: %d" % [UiTheme.inline("icons/good_powder"), b.input.get(Battery.POWDER, 0)])
	if guns < Battery.GUNS:
		if _sim.battery.wants_to_buy():
			lines.append("Bez huty żelaza działa kupisz za złoto na statku króla.")
		else:
			lines.append("Działo odlewa huta żelaza (12 sztabek i trochę drewna). Droga na nabrzeże chwilę trwa, bo swoje waży.")
	if guns and b.input.get(Battery.POWDER, 0) == 0:
		lines.append("Bez prochu działa milczą. Robi go prochownia.")
	elif guns and b.input.get(Battery.POWDER, 0) <= Battery.FOR_GUESTS:
		lines.append("Ostatnie beczułki trzymają dla gości.")
	if _sim.battery.since(b) >= 0:
		lines.append("Uwaga, salwa! Palce w uszy, kapelusze w dłoń!")
	if _sim.battery.count:
		lines.append("Salw do tej pory: %d." % _sim.battery.count)


## Who has been there today, and what it needs.
func _add_market(lines: PackedStringArray, b: Building) -> void:
	var market := _sim.market
	@warning_ignore("integer_division")
	lines.append("Dziś z koszykiem: %d (rodzin: %d).  Otwarte od %d do %d." % [market.today, _sim.population.households.size(), FishMarket.OPEN / 60, FishMarket.CLOSE / 60])
	lines.append("Do domów trafiło już ryb: %d, kucharzom ze statków: %d (złoto %d)." % [market.given, market.sold, market.earned])
	if b.input.get(FishMarket.FISH, 0) <= 0:
		lines.append("Lady są puste: potrzeba ryb od rybaków. Bez targu nikt nie głoduje, wszyscy jedzą wtedy z magazynu jak zwykle.")


## Who is in the water now, and how much soap there is.
func _add_bath(lines: PackedStringArray, b: Building) -> void:
	@warning_ignore("integer_division")
	lines.append("Teraz w łaźni: %d.  Czynne od %d do %d." % [_sim.bath.company(), BathLife.OPEN / 60, BathLife.CLOSE / 60])
	lines.append("Po południu grzeją się starsi, wieczorem kilkoro sąsiadów: najpierw ci, którzy najdłużej nie byli.")
	if b.input.get(BathLife.SOAP, 0) <= 0 and _sim.bath.lather <= 0:
		lines.append("Mydła brak (robi je olejarnia), ale woda i tak ciepła!")


## Who is there now, what the house has earned, and what it is short of.
func _add_tavern(lines: PackedStringArray, b: Building, status: ProductionSystem.Status) -> void:
	var tavern := _sim.tavern
	var guests := 0
	for g: TavernLife.Guest in tavern.sailors:
		guests += 1 if g.building == b.id and g.phase == TavernLife.Phase.SITTING else 0
	@warning_ignore("integer_division")
	lines.append("Teraz: marynarze %d, nasi %d.  Czynne od %d do %d." % [guests, tavern.company(b.id) - guests, TavernLife.OPEN / 60, TavernLife.CLOSE / 60])
	lines.append("Marynarze zostawili tu już: złoto %d." % tavern.earned if not tavern.is_inn(b) else "Co wieczór zagląda tu kilkoro sąsiadów, za każdym razem inni. Kto poszedł do karczmy w porcie, do gospody już nie idzie.")
	if tavern.is_inn(b):
		if not tavern.anything(b):
			lines.append("Spiżarnia pusta, więc wieczorem nikt nie przyjdzie. Piwo i cydr są z wytwórni trunków, a ser i jabłka tragarze przyniosą, gdy jedzenia jest na ponad %d dni." % roundi(Letters.KEEP_FOOD_DAYS))
		return
	if status == ProductionSystem.Status.NO_INPUT or not TavernLife.has_drinks(b):
		lines.append("Brakuje piwa, cydru i miodu pitnego (wytwórnia trunków). Ryby i sera tragarze przyniosą, gdy jedzenia jest na ponad %d dni." % roundi(Letters.KEEP_FOOD_DAYS))
