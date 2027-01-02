class_name BuildBar
extends Control
## The building chest at the bottom: a round button for each group; a tap opens the chest and its cards stand up
## (a picture, a name, the cost), scrolled sideways when they do not fit. While placing, a plank instead of it: the reason
## the ghost is red and the buttons Obróć / Postaw / Anuluj (for fingers, the mouse can also use R, click and Esc).

signal opened

## The groups: [symbol, name, categories of buildings (BuildingDef.category), single buildings that belong here].
const GROUPS: Array[Array] = [
	["road", "Drogi, las i park", [], []],
	["house", "Domy", [&"housing"], [&"bathhouse"]],
	["bread", "Jedzenie", [&"food"], []],
	["apples", "Pola i sady", [], [&"field", &"garden", &"orchard", &"hop_garden", &"vineyard", &"olive_grove", &"spice_garden", &"woad_field"]],
	["sheep", "Zwierzęta", [], [&"coop", &"sheep_pasture", &"pig_pen", &"cow_pasture", &"stud", &"dairy", &"apiary"]],
	["hammer", "Warsztaty i magazyny", [&"production", &"storage"], []],
	["coat", "Skóra i ubrania", [], [&"tannery", &"shoemaker", &"tailor", &"dye_house"]],
	["anchor", "Nabrzeża i pomosty", [], []],
	["ship", "Port", [], [&"shipyard", &"big_shipyard", &"net_house", &"harbour_store", &"harbour_crane", &"fish_market", &"harbour_office", &"tavern"]],
	["shield", "Straż", [&"guard"], []],
	["castle", "Zamek", [], []],
	["keep", "Donżon i dziedziniec", [&"castle"], []]]

const FREE: Dictionary[StringName, int] = {}
const PIER_COST: Dictionary[StringName, int] = {&"wood": 0, &"planks": 0}
const QUAY_COST: Dictionary[StringName, int] = {&"stone": 0}
const BOARD_COST: Dictionary[StringName, int] = {&"planks": 1}
const WALL_COST: Dictionary[StringName, int] = {&"stone": 0, &"wood": 0}
const TOWER_COST: Dictionary[StringName, int] = {&"stone": 0, &"wood": 0}
const STAKE_COST: Dictionary[StringName, int] = {&"wood": 1}
const LOG_COST: Dictionary[StringName, int] = {&"wood": 1}

## [RoadSystem.Kind or WallSystem.Kind, name, picture, cost, note, tooltip, groups].
const ROADS: Array[Array] = [
	[RoadSystem.Kind.DIRT, "Droga", "road_dirt", FREE, "za darmo", "Droga gruntowa: ludzie idą szybciej, mogą nią jechać wozy. Nad wodą powstaje most (na metr: 2 deski i 1 drewno).", [0]],
	[RoadSystem.Kind.PLANKS, "Droga z desek", "road_planks", BOARD_COST, "na metr", "Jeszcze szybsza. Nad wodą powstaje most.", [0]],
	[RoadSystem.Kind.PIER_LOW, "Niski pomost", "road_pier_low", PIER_COST, "", "Dla łodzi i małych statków: 0,75 m nad wodą. Pale stoją na dnie, im głębiej, tym więcej drewna.", [7]],
	[RoadSystem.Kind.PIER_HIGH, "Wysoki pomost", "road_pier_high", PIER_COST, "", "Dla średnich statków: 2 m nad wodą, na grubych palach. Przy 3 m wody zacznie tu przypływać statek.", [7]],
	[RoadSystem.Kind.QUAY_LOW, "Niskie nabrzeże", "road_quay_low", QUAY_COST, "", "Kamienny plac 0,75 m nad wodą. Przeciągnij prostokąt. Przy wysokim nabrzeżu same powstają schody; zostaw 1 kratkę odstępu, by stało przy ścianie bez schodów.", [7]],
	[RoadSystem.Kind.QUAY_HIGH, "Wysokie nabrzeże", "road_quay_high", QUAY_COST, "", "Dla średnich i dużych statków: kamienny plac 2,25 m nad wodą. Przy 3 m wody zacznie tu przypływać statek. Zjazd na ląd powstaje sam.", [7]],
	[RoadSystem.Kind.NONE, "Usuń", "road_remove", FREE, "zwrot połowy", "Usuwa drogi wzdłuż linii, a mosty w całości. Zacznij na pomoście albo nabrzeżu, by usunąć ich prostokąt.", [0, 7]],
	[WallSystem.Kind.PALISADE, "Palisada", "wall_palisade", LOG_COST, "na metr", "Zaostrzone bale, 3 m wysokości. Przywilej niepotrzebny. Gdzie przetnie ją droga, powstaje brama z belek, a później można ją zastąpić murem.", [10]],
	[WallSystem.Kind.LOW, "Niski mur", "wall_low", WALL_COST, "", "4 m wysokości, także w wodzie. Mury obok siebie zlewają się w platformę. Gdzie przetnie go droga, powstaje przejście.", [10]],
	[WallSystem.Kind.HIGH, "Wysoki mur", "wall_high", WALL_COST, "", "7 m wysokości i 3 m grubości, także w wodzie. Gdy mury zamkną się w pierścień, blanki zostają tylko od zewnątrz.", [10]],
	[WallSystem.Kind.STAIRS, "Schody na mur", "wall_stairs", WALL_COST, "", "Dotknij ziemi przy murze. Pociągnij palcem wzdłuż muru, by wybrać, w którą stronę mają schodzić.", [10]],
	[WallSystem.Kind.TOWER, "Wieża", "tower_round", TOWER_COST, "", "Pięć kształtów, trzy wysokości, blanki, dach albo ganek. Dotknij muru, a wieża sama w nim stanie; chodnik biegnie przez nią dalej. Stoi też sama, także w wodzie.", [10]],
	[WallSystem.Kind.GATE, "Brama", "gate_single", TOWER_COST, "", "Wieża bramna z kratą i wrotami, brama między dwiema wieżami, brama wodna z łańcuchem albo mała furtka. Dotknij muru: brama sama stanie na drodze, która go przecina. W dzień otwarta, nocą przepuszcza każdego, kto podejdzie.", [10]],
	[WallSystem.Kind.MOAT, "Fosa", "moat", FREE, "za darmo", "Linia albo cały staw. Kopią ją łopatami ludzie bez pracy. Połączona z morzem, rzeką albo inną fosą sama napełni się wodą, jeśli teren leży nisko; inna zostaje sucha i można wbić w niej pale. Nad nią droga staje się mostem. Tym samym narzędziem ją zasypiesz. Przywilej niepotrzebny.", [10]],
	[WallSystem.Kind.STAKES, "Pale", "stakes", STAKE_COST, "na 2 m", "Zaostrzone pale, na łące albo w suchej fosie. Wbijają je ludzie bez pracy. Kto musi, ten przejdzie, tylko bardzo powoli. Przywilej niepotrzebny.", [10]],
	[WallSystem.Kind.REMOVE, "Rozbierz", "wall_remove", FREE, "zwrot połowy", "Rozbiera mury, palisady i schody wzdłuż linii albo w prostokącie. Dotknięta wieża, brama albo furtka znika, a mur, w którym stała, zostaje.", [10]]]

## [ForestTool.def_id, name, picture, note, tooltip], in the group with the roads.
const WOODS: Array[Array] = [
	[ForestTool.FELL, "Wytnij las", "forest_fell", "daje drewno", "Zaznacz drzewa, które mają zniknąć. Wytną je drwale w swoim zasięgu i ludzie bez pracy. Nic tu już samo nie odrośnie."],
	[ForestTool.PLANT, "Posadź las", "forest_plant", "za darmo", "Zaznacz, gdzie ma rosnąć las. Ludzie bez pracy posadzą drzewka, a te urosną w kilka dni."],
	[ForestTool.PARK, "Park", "forest_park", "za darmo", "Zaznacz drzewa, których drwale mają nie ruszać. Pod nimi wyrosną kwiaty, a przy pięciu i więcej staną ławki, na których ludzie odpoczną po pracy."]]
const WOODS_GROUP := 0
const CASTLE_GROUP := 10
const KEEP_GROUP := 11
const SORTS: Array[String] = ["Las: mieszany", "Las: liściasty", "Las: iglasty"]

## By RoadSystem.Stairs.
const SHAPES: Array[String] = ["Kształt: linia", "Kształt: plac"]
const STAIRS: Array[String] = ["Schody: auto", "Schody: tak", "Schody: nie"]
const STAIRS_HELP := "Między niskim a wysokim pokładem. Auto: na styk powstają schody, z odstępem 1 kratki ściana."
const RING := 70.0
## How deep the cards stand in the chest.
const SUNK := 16

## The group whose cards are out (-1 = the chest is closed).
var group := -1
var _tool: BuildTool
var _roads: RoadTool
var _fields: FieldTool
var _woods: ForestTool
var _engines: EngineTool
var _guards: GuardTool
var _hours: Button
var _kinds: EnginePicker
var _drill: Button
var _take: Button
var _sorts: Button
var _turn: Button
var _flip: Button
var _stairs: Button
var _wide: Button
var _undo: Button
var _towers: TowerPicker
var _gates: GatePicker
var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _column: VBoxContainer
var _chest: PanelContainer
var _scroll: ScrollContainer
var _menu: HBoxContainer
var _buttons: Array[Button] = []
var _glow: TextureRect
var _cards: Array[BuildCard] = []
var _placing: PanelContainer
var _info: Label
var _place: Button
var _crops: CropPicker


func setup(sim: Simulation, tool: BuildTool, roads: RoadTool, fields: FieldTool, woods: ForestTool, engines: EngineTool, guards: GuardTool, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_tool = tool
	_roads = roads
	_fields = fields
	_woods = woods
	_engines = engines
	engines.changed.connect(_refresh)
	_guards = guards
	guards.changed.connect(_refresh)
	_goods = goods
	sim.stockpile.changed.connect(_refresh_cards)
	tool.changed.connect(_refresh)
	roads.changed.connect(_refresh)
	fields.changed.connect(_refresh)
	woods.changed.connect(_refresh)
	get_viewport().size_changed.connect(_fit)
	_refresh()
	_fit()


## The buildings of a group, the quickest first.
static func buildings_of(g: int, defs: Dictionary[StringName, BuildingDef]) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in defs:
		var single := -1
		for k: int in GROUPS.size():
			if id in GROUPS[k][3]:
				single = k
		if single == g or (single < 0 and defs[id].category in GROUPS[g][2]):
			out.append(id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		return defs[a].build_time < defs[b].build_time if defs[a].build_time != defs[b].build_time else defs[a].display_name < defs[b].display_name)
	return out


## Opens the chest at a group, or closes it (-1, or the same group again).
func open(g: int) -> void:
	group = -1 if g == group else g
	for i: int in _buttons.size():
		_buttons[i].set_pressed_no_signal(i == group)
	for card: BuildCard in _cards:
		_menu.remove_child(card)
		card.queue_free()
	_cards.clear()
	_scroll.visible = group >= 0
	_glow.visible = group >= 0
	if group >= 0:
		_glow.reparent(_buttons[group], false)
		_scroll.scroll_horizontal = 0
		_fill()
		opened.emit()
	_fit()


func close() -> void:
	open(-1)


func is_open() -> bool:
	return group >= 0 and _column.visible


## How much of the bottom of the screen is taken (for messages above it).
func height() -> float:
	return (_placing if _placing.visible else _column).size.y


func _fill() -> void:
	for road: Array in ROADS:
		if group not in road[6]:
			continue
		var free: bool = _sim.setup.free_building and not road[0] in [RoadSystem.Kind.NONE, WallSystem.Kind.REMOVE]
		var card := BuildCard.new(UiTheme.icon(road[2]), road[1], FREE if free else road[3], "za darmo" if free else road[4])
		card.tooltip_text = road[5]
		if WallSystem.is_wall(road[0]) and not _sim.walls.allowed(road[0]):
			card.praise("przywilej", GiftRow.GOLD)
			card.tooltip_text += "\nNajpierw przywilej z Księgi: „%s”." % _sim.privileges.def(WallSystem.PRIVILEGE).title
		card.pressed.connect(func() -> void: _roads.start(road[0]))
		_add(card)
	for id: StringName in buildings_of(group, _sim.building_defs):
		var def: BuildingDef = _sim.building_defs[id]
		if not _sim.gifts.allows(def):
			continue  # it belongs to the treasure of another land, or needs other earth
		var free := _sim.setup.free_building or def.build_cost.is_empty()
		var note := "za darmo" if free else "/ %d m²" % (def.footprint.x * def.footprint.y) if def.field else ""
		var card := BuildCard.new(UiTheme.icon("build_" + id), def.display_name, FREE if free else def.build_cost, note)
		card.tooltip_text = def.description
		if def.land != &"":
			card.praise("skarb", GiftRow.GOLD)
		if def.fertile != &"":
			card.praise("żyzność")
		if not _sim.buildings.allowed(def):
			card.praise("przywilej", GiftRow.GOLD)
			card.tooltip_text += "\nNajpierw przywilej z Księgi: „%s”." % _sim.privileges.def(def.privilege).title
		if _sim.gifts.percent(id):
			card.praise("+%d%%" % _sim.gifts.percent(id))
		card.pressed.connect(func() -> void:
			if def.field:
				_fields.start(id)
			else:
				_tool.start(id))
		_add(card)
	if group == WOODS_GROUP:
		for one: Array in WOODS:
			var card := BuildCard.new(UiTheme.icon(one[2]), one[1], FREE, one[3])
			card.tooltip_text = one[4]
			card.pressed.connect(func() -> void: _woods.start(one[0]))
			_add(card)
	if group == CASTLE_GROUP:
		var card := BuildCard.new(UiTheme.icon("engine_ballista"), "Machiny", FREE, "4 rodzaje")
		card.tooltip_text = "Działo, balista, mangonela i trebusz. Stawiasz je na murach, wieżach, bastionach i kamiennych platformach i obracasz, jak chcesz. Ludzie bez pracy złożą je i raz dziennie poćwiczą na słomianych Krukach. W spacerze możesz sam stanąć przy każdej z nich."
		if not _sim.engines.allowed():
			card.praise("przywilej", GiftRow.GOLD)
			card.tooltip_text += "\nNajpierw przywilej z Księgi: „%s”." % _sim.privileges.def(WallSystem.PRIVILEGE).title
		card.pressed.connect(func() -> void: _engines.open())
		_menu.add_child(card)
		_menu.move_child(card, _cards.size() - 1)  # taking down comes last
		_cards.append(card)
	if group == KEEP_GROUP:
		var guard := BuildCard.new(UiTheme.icon("guard_place"), "Miejsca warty", FREE, "gdzie chcesz")
		guard.tooltip_text = "Wskaż, gdzie ma ktoś stać: na murze, wieży, przy bramie, na nabrzeżu albo w środku osady. Żołnierze zmieniają się tam sami, a reszta załogi żyje po swojemu."
		guard.pressed.connect(func() -> void: _guards.open())
		_add(guard)
	_refresh_cards()


func _add(card: BuildCard) -> void:
	_menu.add_child(card)
	_cards.append(card)


func _refresh_cards() -> void:
	for card: BuildCard in _cards:
		card.refresh(_sim.stockpile)


## The chest is as wide as its cards need, the screen allows, and the round buttons ask for.
func _fit() -> void:
	var most := get_viewport_rect().size.x - 2.0 * UiTheme.side_margin(get_viewport())
	# a quarter of the screen at most: many cards get a little narrower rather than hide
	var room := minf(most, get_viewport_rect().get_area() * 0.25 / maxf(_column.get_combined_minimum_size().y, 1.0)) - 76.0
	var each := clampf(floorf((room + 6.0) / maxi(_cards.size(), 1)), BuildCard.NARROWEST + 6.0, BuildCard.SIZE.x + 6.0)
	for card: BuildCard in _cards:
		card.widen(each - 6.0)
	var cards := minf(_cards.size() * each - 6.0, room)
	_scroll.custom_minimum_size = Vector2(cards, BuildCard.SIZE.y)
	_chest.custom_minimum_size.x = clampf(cards + 76.0, GROUPS.size() * (RING + 5.0) + 60.0, most)
	_placing.custom_minimum_size.x = minf(most, 1120.0)
	_at_bottom(_column)
	_settle.call_deferred()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_column = VBoxContainer.new()
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_theme_constant_override("separation", -SUNK)
	add_child(_column)
	_at_bottom(_column)
	_menu = HBoxContainer.new()
	_menu.add_theme_constant_override("separation", 6)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.add_child(_menu)
	_scroll.visible = false
	_column.add_child(_scroll)
	_chest = PanelContainer.new()
	var front := UiTheme.box("chest", 0, Vector2(30, 0))
	front.texture_margin_left = 32
	front.texture_margin_right = 32
	front.texture_margin_top = 22
	front.texture_margin_bottom = 4
	front.content_margin_top = 11
	front.content_margin_bottom = 5
	_chest.add_theme_stylebox_override("panel", front)
	_column.add_child(_chest)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 5)
	_chest.add_child(row)
	for i: int in GROUPS.size():
		var b := UiTheme.badge(UiTheme.RING, RING, GROUPS[i][0])
		b.toggle_mode = true
		b.tooltip_text = GROUPS[i][1]
		b.pressed.connect(func() -> void: open(i))
		row.add_child(b)
		_buttons.append(b)
	_glow = _make_glow()
	_buttons[0].add_child(_glow)

	_placing = PanelContainer.new()
	_placing.add_theme_stylebox_override("panel", UiTheme.plank())
	add_child(_placing)
	_settle()
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	_placing.add_child(rows)
	_towers = TowerPicker.new()
	_towers.changed.connect(func() -> void: _roads.choose(_towers.shape, _towers.storeys, _towers.top))
	rows.add_child(_towers)
	_gates = GatePicker.new()
	_gates.changed.connect(func() -> void: _roads.choose_gate(_gates.form, _gates.storeys, _gates.top, _gates.bridge))
	rows.add_child(_gates)
	_kinds = EnginePicker.new()
	_kinds.changed.connect(func() -> void: _engines.set_kind(_kinds.kind))
	rows.add_child(_kinds)
	rows.add_child(line)
	# dark on parchment: the reason why something cannot stand here must be easy to read
	var note := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#f6e6c6")
	paper.set_border_width_all(2)
	paper.border_color = Color("#7a4a26")
	paper.set_corner_radius_all(5)
	paper.set_content_margin_all(5)
	paper.content_margin_left = 12
	paper.content_margin_right = 12
	note.add_theme_stylebox_override("panel", paper)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(note)
	_info = UiTheme.ink("", 18)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_child(_info)
	_turn = UiStyle.button("Obróć", Vector2(88, 52))
	_turn.tooltip_text = "Obróć budynek (R)"
	_turn.pressed.connect(func() -> void:
		if _roads.active():
			_roads.next_turn()
		elif _engines.active():
			_engines.turn_on()
		elif _guards.active():
			_guards.turn_on()
		else:
			_tool.rotate_building())
	line.add_child(_turn)
	_flip = UiStyle.button("Odbij", Vector2(88, 52))
	_flip.tooltip_text = "Zamień lewą stronę z prawą (F)"
	_flip.pressed.connect(func() -> void: _tool.flip_building())
	line.add_child(_flip)
	_stairs = UiStyle.button(STAIRS[0], Vector2(136, 52))
	_stairs.pressed.connect(func() -> void:
		if _roads.walls():
			_roads.next_shape()
		else:
			_roads.next_stairs())
	line.add_child(_stairs)
	_wide = UiStyle.button("Szerokość: 5 m", Vector2(160, 52))
	_wide.pressed.connect(func() -> void: _roads.next_width())
	line.add_child(_wide)
	_undo = UiStyle.button("Kopanie", Vector2(140, 52))
	_undo.tooltip_text = "Zrobić czy usunąć to, co już jest"
	_undo.pressed.connect(func() -> void: _roads.next_undo())
	line.add_child(_undo)
	_hours = UiStyle.button("", Vector2(170, 52))
	_hours.tooltip_text = "O jakiej porze ktoś ma tu stać. Nad ranem, od drugiej do szóstej, śpi cały zamek"
	_hours.pressed.connect(func() -> void: _guards.next_hours())
	line.add_child(_hours)
	_drill = UiStyle.button("Ćwiczcie!", Vector2(120, 52))
	_drill.tooltip_text = "Załoga przyjdzie i odda cztery strzały"
	_drill.pressed.connect(func() -> void: _engines.drill())
	line.add_child(_drill)
	_take = UiStyle.button("Zabierz", Vector2(100, 52))
	_take.pressed.connect(func() -> void:
		if _guards.active():
			_guards.take_away()
		else:
			_engines.take_away())
	line.add_child(_take)
	_sorts = UiStyle.button(SORTS[0], Vector2(150, 52))
	_sorts.tooltip_text = "Jakie drzewa posadzić"
	_sorts.pressed.connect(func() -> void: _woods.next_sort())
	line.add_child(_sorts)
	_place = UiStyle.button("Postaw", Vector2(104, 52))
	_place.add_theme_stylebox_override("normal", UiTheme.box("button_gold", 14, Vector2(14, 6)))
	_place.add_theme_stylebox_override("hover", UiTheme.box("button_gold", 14, Vector2(14, 6)))
	_place.pressed.connect(func() -> void:
		if _roads.active():
			_roads.confirm()
		elif _fields.active():
			_fields.confirm()
		elif _woods.active():
			_woods.confirm()
		elif _engines.active():
			_engines.confirm()
		elif _guards.active():
			_guards.confirm()
		else:
			_tool.confirm())
	_crops = CropPicker.new(52.0)
	_crops.picked.connect(func(crop: StringName) -> void: _fields.set_crop(crop))
	line.add_child(_crops)
	line.add_child(_place)
	var cancel := UiStyle.button("Anuluj", Vector2(92, 52))
	cancel.tooltip_text = "Anuluj (Esc, prawy przycisk myszy)"
	cancel.pressed.connect(func() -> void:
		_tool.cancel()
		_roads.cancel()
		_fields.cancel()
		_woods.cancel()
		_engines.cancel()
		_guards.cancel())
	line.add_child(cancel)


## The plank as low as its text allows.
func _settle() -> void:
	_at_bottom(_placing)
	_placing.offset_top = -6.0
	_placing.offset_bottom = -6.0


## As small as what is inside; grows up and to both sides.
static func _at_bottom(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		c.set_offset(side, 0.0)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN


## A golden shine behind the chosen button.
static func _make_glow() -> TextureRect:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.72, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 0.85, 0.4), Color(1, 0.88, 0.45, 0.95), Color(1, 0.82, 0.35, 0.5), Color(1, 0.8, 0.3, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = fade
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	var r := TextureRect.new()
	r.texture = t
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.show_behind_parent = true
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.position = Vector2(-10, -10)
	r.size = Vector2(RING + 20, RING + 20)
	r.visible = false
	return r


func _refresh() -> void:
	var placing := _tool.active() or _roads.active() or _fields.active() or _woods.active() or _engines.active() or _guards.active()
	_column.visible = not placing
	_placing.visible = placing
	if not placing:
		return
	_write()
	_settle.call_deferred()


func _write() -> void:
	var tower := _roads.active() and _roads.kind == WallSystem.Kind.TOWER
	var gate := _roads.active() and _roads.kind == WallSystem.Kind.GATE
	var engine := _engines.active()
	_kinds.visible = engine
	_drill.visible = engine and _engines.chosen >= 0
	var guard := _guards.active()
	_hours.visible = guard
	_take.visible = _drill.visible or guard and _guards.chosen >= 0
	_take.tooltip_text = "Nikt już tu nie musi stać" if guard else "Wraca połowa towarów, a działo całe"
	_place.visible = not _take.visible
	_turn.visible = engine or guard or _tool.active() or tower or gate and _roads.form != CastleTower.Form.POSTERN
	_turn.disabled = (tower or gate) and _roads.plan == null or engine and _engines.spot == null and _engines.chosen < 0 or guard and _guards.spot == null and _guards.chosen < 0
	_gates.visible = gate
	if gate:
		_gates.choose(_roads.form, _roads.storeys, _roads.top, _roads.bridge)
	_towers.visible = tower
	if tower:
		_towers.choose(_roads.shape, _roads.storeys, _roads.top)
	_flip.visible = _tool.active() and _tool.can_flip()
	_stairs.visible = _roads.active() and (RoadSystem.is_harbour(_roads.kind) or _roads.walls() and not _roads.kind in [WallSystem.Kind.STAIRS, WallSystem.Kind.PALISADE, WallSystem.Kind.TOWER, WallSystem.Kind.GATE, WallSystem.Kind.STAKES])
	_wide.visible = _roads.active() and _roads.kind == WallSystem.Kind.MOAT
	_wide.disabled = _roads.block
	_wide.text = "Szerokość: %d m" % _roads.wide
	_undo.visible = _roads.active() and _roads.digs()
	_undo.text = ("Zasypywanie" if _roads.undo else "Kopanie") if _roads.kind == WallSystem.Kind.MOAT else "Wyciąganie" if _roads.undo else "Wbijanie"
	_stairs.text = SHAPES[int(_roads.block)] if _roads.walls() else STAIRS[_roads.stairs]
	_stairs.tooltip_text = "Fosa wzdłuż linii albo cały staw." if _roads.digs() else "Linia muru albo cały prostokąt: platforma na działa i machiny." if _roads.walls() else STAIRS_HELP
	_crops.visible = _fields.active() and _sim.building_defs[_fields.def_id].garden
	_sorts.visible = _woods.active() and _woods.def_id == ForestTool.PLANT
	_sorts.text = SORTS[_woods.sort]
	_place.text = "Postaw"
	if guard:
		_refresh_guard()
		return
	if engine:
		_refresh_engine()
		return
	if _woods.active():
		_refresh_woods()
		return
	if _roads.active():
		_refresh_road()
		return
	if _fields.active():
		_refresh_field()
		return
	var def: BuildingDef = _sim.building_defs.get(_tool.def_id)
	var title := def.display_name if def else String(_tool.def_id)
	if _tool.problem == BuildingSystem.Problem.NONE:
		_info.text = "%s — dotknij lub kliknij, by postawić" % title
		if _tool.hint != "":
			_info.text += " · " + _tool.hint
		_info.add_theme_color_override("font_color", UiTheme.INK)
	else:
		var text := _tool.problem_text()
		if _tool.problem == BuildingSystem.Problem.COST and def:
			text += ": brakuje " + UiStyle.cost_text(_sim.stockpile.missing(def.build_cost), _goods)
		_info.text = "%s — %s" % [title, text]
		_info.add_theme_color_override("font_color", GoodsBar.RED)
	_place.disabled = _tool.problem != BuildingSystem.Problem.NONE


func _refresh_engine() -> void:
	_info.add_theme_color_override("font_color", UiTheme.INK)
	_place.disabled = not _engines.ready_to_go()
	var e := _engines.engine()
	if e:
		_kinds.choose(e.kind)
		_drill.disabled = e.phase != CastleEngine.Phase.READY or e.work != null
		_turn.disabled = e.work != null and e.work.start >= 0
		var what := "ćwiczenia za nią: %d, celność załogi %d%%" % [e.drills, roundi(_sim.engines.sureness(e) * 100.0)]
		if e.phase == CastleEngine.Phase.WAITS:
			what = "czeka, brakuje: " + UiStyle.cost_text(_sim.stockpile.missing(EngineSystem.cost_of(e.kind)), _goods)
		elif e.phase == CastleEngine.Phase.BUILDS:
			what = "ludzie ją składają: %d%%" % roundi(e.built * 50.0 / CastleEngine.BUILD[e.kind])
		elif e.work:
			what = "ćwiczą!" if e.work.start >= 0 else "załoga już idzie"
		_info.text = "%s — %s · %s" % [e.title(), what, _goals(e)]
		return
	_kinds.choose(_engines.kind)
	var p := _engines.spot
	var title := CastleEngine.NAMES[_engines.kind]
	if p == null:
		_info.text = "%s — dotknij muru, wieży albo kamiennej platformy. Dotknij stojącej machiny, by ją obrócić albo zabrać (dwa palce przesuwają widok)" % title
		return
	if p.problem != "":
		_info.text = "%s — %s" % [title, p.problem]
		_info.add_theme_color_override("font_color", GoodsBar.RED)
		return
	var parts: PackedStringArray = ["%s — strzela na %d–%d m" % [title, roundi(CastleEngine.NEAR[_engines.kind]), roundi(CastleEngine.FAR[_engines.kind])], _goals(p.engine)]
	if not _sim.setup.free_building:
		parts.append("koszt: " + UiStyle.cost_text(p.cost, _goods))
		if p.waits:
			parts.append("na razie brakuje: %s, więc miejsce poczeka" % UiStyle.cost_text(_sim.stockpile.missing(p.cost), _goods))
	_info.text = " · ".join(parts)


func _refresh_guard() -> void:
	_info.add_theme_color_override("font_color", UiTheme.INK)
	_place.text = "Ustaw"
	_place.disabled = not _guards.ready_to_go()
	var g := _sim.garrison
	var p := _guards.place()
	_hours.text = "Pora: %s" % GuardPlaces.HOURS[p.hours if p else _guards.hours]
	if p:
		var who := g.guard_at(p.id)
		var what := "na razie nikogo nie ma"
		if who:
			what = "stoi tu %s" % who.full_name()
		elif not g.places.wanted(p):
			what = "teraz nikt tu nie stoi, taka pora"
		elif g.spots().get(Garrison.PLACES - p.id) == null:
			what = "nie ma na czym stanąć, miejsce poczeka"
		elif g.awaited_at(p.id):
			what = "ktoś już tu idzie"
		elif g.soldiers.is_empty():
			what = "nie ma jeszcze żołnierzy. Ogłoś nabór w donżonie"
		_info.text = "Miejsce warty — " + what
		return
	var plan_ := _guards.spot
	if plan_ == null:
		_info.text = "Miejsca warty — dotknij muru, wieży albo ziemi. Dotknij złotego kółka, by je obrócić, zmienić porę albo zabrać (dwa palce przesuwają widok)"
		return
	if plan_.problem != "":
		_info.text = plan_.problem
		_info.add_theme_color_override("font_color", GoodsBar.RED)
		return
	var many := g.places.list.size() + 1
	_info.text = "Ktoś będzie tu stał i patrzył tam, gdzie pokazuje strzałka"
	if g.soldiers.is_empty():
		_info.text += " · najpierw ogłoś nabór w donżonie"
	elif many > floori(g.soldiers.size() * 0.5):
		_info.text += " · miejsc będzie %d, a żołnierzy jest %d, więc czasem któreś postoi puste" % [many, g.soldiers.size()]


static func _goals(e: CastleEngine) -> String:
	if e.targets.is_empty():
		return "brak bezpiecznego celu, załoga poćwiczy na sucho"
	return "cele: słomiane Kruki na łące" if e.targets[0][2] == CastleEngine.Target.DUMMY else "cele: tratwa i beczki na wodzie"


func _refresh_woods() -> void:
	var fells := _woods.fells()
	var o := _woods.order
	_place.disabled = not _woods.ready_to_go()
	_place.text = "Odwołaj" if o and o.undo else "Wytnij" if fells else "Zasadź"
	_info.add_theme_color_override("font_color", UiTheme.INK)
	if _woods.parks():
		_place.text = "Zlikwiduj" if o and o.undo else "Chroń"
		if o == null:
			_info.text = "Park — obrysuj drzewa palcem albo dotknij jednego: drwale ich nie ruszą (dwa palce przesuwają widok)"
			return
	if o == null:
		_info.text = "Wytnij las — obrysuj drzewa palcem albo dotknij jednego (dwa palce przesuwają widok)" if fells \
			else "Posadź las — obrysuj miejsce palcem albo dotknij, by posadzić jedno drzewo (dwa palce przesuwają widok)"
		return
	if not _woods.ready_to_go():
		_info.text = ("Wytnij las — " if fells else "Park — " if _woods.parks() else "Posadź las — ") + _woods.why_not()
		_info.add_theme_color_override("font_color", GoodsBar.RED)
		return
	if _woods.parks():
		_info.text = ("Już w parku: %s · dotknij jeszcze raz, by drwale znów mogli je ścinać" if o.undo else "Do parku: %s · drwale ich nie ruszą · dotknij, by je chronić") % trees_text(o.dropped.size() if o.undo else o.trees.size())
		return
	var hands := _sim.workforce.unemployed()
	var parts: PackedStringArray = []
	if o.undo:
		parts.append("Już zaznaczone: %s" % trees_text(o.dropped.size()))
		parts.append("dotknij jeszcze raz, by jednak zostawić" if fells else "dotknij jeszcze raz, by jednak nie sadzić")
	else:
		if o.trees.is_empty():
			parts.append("Pieńki i drzewka stąd znikną" if fells else "Zostaną: %s" % trees_text(o.dropped.size()))
		else:
			parts.append(("Do wycięcia: %s" if fells else "Do posadzenia: %s") % trees_text(o.trees.size()))
		var kept := 0
		for cell: int in o.trees:
			kept += int(fells and _sim.park.has(cell))
		if kept:
			parts.append("w tym z parku: %d" % kept)
		if hands:
			parts.append("wolne ręce: %d" % hands)
		else:
			parts.append("nikt nie ma teraz wolnych rąk, więc to potrwa")
		parts.append("dotknij, by zacząć")
	_info.text = " · ".join(parts)


static func trees_text(n: int) -> String:
	var few := n % 10 in [2, 3, 4] and not n % 100 in [12, 13, 14]
	return "%d %s" % [n, "drzewo" if n == 1 else "drzewa" if few else "drzew"]


func _refresh_field() -> void:
	var def: BuildingDef = _sim.building_defs[_fields.def_id]
	var p := _fields.plan
	_place.text = "Zasadź" if def.garden or def.perennial() else "Ogrodź" if def.pasture else "Zasiej"
	_place.disabled = p == null or p.problem != BuildingSystem.Problem.NONE
	_info.add_theme_color_override("font_color", UiTheme.INK)
	if def.garden:
		_crops.choose(_fields.crop)
	if p == null and def.garden:
		_info.text = "%s: %s — obrysuj grządki palcem albo przeciągnij na skos" % [def.display_name, CropPicker.name_of(_fields.crop).to_lower()]
		return
	if p == null and def.pasture:
		_info.text = "%s — obrysuj palcem kawałek łąki. Im większy, tym większe stado; płot, %s i koryto powstaną same" % [def.display_name, "chlew, błotko" if PigKeeping.pigs(def) else "obora, paśnik" if CowKeeping.cows(def) else "stajnia z podwórkiem, paśnik" if HorseKeeping.horses(def) else "wiata"]
		return
	if p == null and def.perennial():
		_info.text = "%s — obrysuj palcem kawałek łąki. %s" % [def.display_name, "W środku powstanie okrągły stawek, wokół niego grządki. Sadzi się raz, a zbiera dwa razy w roku: pod koniec wiosny i pod koniec lata" if def.spice_beds else "Sadzi się raz, a liście zbiera dwa razy w roku: w połowie lata i w połowie jesieni. W farbiarni robią się z nich błękity" if def.woad_rows else "Drzewka rosną do jesieni przyszłego roku, potem owocują co roku" if def.orchard else "Może być na zboczu, gdzie nic innego nie chce rosnąć: słoneczny stok daje +%d%%" % LandGifts.SUNNY if def.vines else "Sadzi się raz, a oliwki zbiera co roku pod koniec jesieni. Im starsze drzewa, tym więcej dają" if def.olive_trees else "Sadzi się raz, a szyszki dojrzewają co roku pod koniec lata"]
		return
	if p == null:
		_info.text = "%s — obrysuj palcem kawałek ziemi albo przeciągnij na skos, by zrobić prostokąt (dwa palce przesuwają widok)" % def.display_name
		return
	var parts: PackedStringArray = ["%s — %d m²" % [def.display_name, p.cells.size()]]
	if p.problem == BuildingSystem.Problem.NONE or p.problem == BuildingSystem.Problem.COST:
		if def.pasture:
			parts.append("%s: do %d · %s: 1 (wolne ręce: %d)" % ["świnie" if PigKeeping.pigs(def) else "krowy" if CowKeeping.cows(def) else "konie" if HorseKeeping.horses(def) else "owce", _sim.herder(def).most(p.cells.size()), "świniarz" if PigKeeping.pigs(def) else "krowiarz" if CowKeeping.cows(def) else "stajenny" if HorseKeeping.horses(def) else "pasterz", _sim.workforce.unemployed()])
		else:
			_farm_parts(parts, p, def)
		if not _sim.setup.free_building:
			parts.append("koszt: " + UiStyle.cost_text(p.cost, _goods))
	if p.problem != BuildingSystem.Problem.NONE:
		var text: String = BuildingSystem.PROBLEM_TEXT[p.problem]
		if p.problem == BuildingSystem.Problem.TOO_SMALL:
			text += " (najmniej %d m²)" % def.least_cells
		elif p.problem == BuildingSystem.Problem.TOO_BIG:
			text += " (najwyżej %d m²)" % _sim.buildings.most_cells(def)
		elif p.problem == BuildingSystem.Problem.COST:
			text += ": brakuje " + UiStyle.cost_text(_sim.stockpile.missing(p.cost), _goods)
		parts.append(text)
		_info.add_theme_color_override("font_color", GoodsBar.RED)
	elif def.perennial():
		parts.append("dotknij, by zasadzić, albo rysuj dalej od środka, by powiększyć")
	elif not def.garden:
		parts.append("dotknij łąki, by ją ogrodzić, albo rysuj dalej od środka, by ją powiększyć" if def.pasture else "dotknij pola, by zasiać, albo rysuj dalej od jego środka, by je powiększyć")
	_info.text = " · ".join(parts)


## Hands and harvest of a field or garden.
func _farm_parts(parts: PackedStringArray, p: FieldPlan, def: BuildingDef) -> void:
	if def.perennial():
		parts.append("%s: %d (wolne ręce: %d)" % ["ogrodnicy" if def.spice_beds else "zbieracze urzetu" if def.woad_rows else "sadownicy" if def.orchard else "winiarze" if def.vines else "oliwiarze" if def.olive_trees else "chmielarze", p.workers, _sim.workforce.unemployed()])
		parts.append(("dwa razy w roku, wiosną i latem: " if def.spice_beds else "dwa razy w roku, latem i jesienią: " if def.woad_rows else "co jesień, od przyszłego roku: " if def.orchard else ("słoneczny stok +%d%%, " % LandGifts.SUNNY if _sim.gifts.sunny(def, p.cells) else "") + "co roku, gdy zaczyna się jesień: " if def.vines else "co roku pod koniec jesieni: " if def.olive_trees else "co roku pod koniec lata: ") + UiStyle.cost_text(p.harvest, _goods))
		return
	parts.append(("ogrodnicy: %d (wolne ręce: %d)" if def.garden else "rolnicy: %d (wolne ręce: %d)") % [p.workers, _sim.workforce.unemployed()])
	parts.append(("plon latem i jesienią: " if def.garden else "plon raz w roku: ") + UiStyle.cost_text(p.harvest, _goods))


func _refresh_road() -> void:
	var removing := _roads.kind in [RoadSystem.Kind.NONE, WallSystem.Kind.REMOVE]
	var title := ""
	for road: Array in ROADS:
		if road[0] == _roads.kind:
			title = road[1]
	_place.text = (("Zasyp" if _roads.undo else "Kop") if _roads.kind == WallSystem.Kind.MOAT else "Wyciągnij" if _roads.undo else "Wbij") if _roads.digs() else "Rozbierz" if removing and _roads.walls() else "Usuń" if removing else "Zbuduj"
	_info.add_theme_color_override("font_color", UiTheme.INK)
	var p := _roads.plan
	_place.disabled = p == null or p.problem != RoadSystem.Problem.NONE
	if p == null:
		var how := "przeciągnij po ziemi od początku do końca"
		if RoadSystem.is_quay(_roads.kind):
			how = "przeciągnij prostokąt od brzegu w głąb wody"
		elif RoadSystem.is_harbour(_roads.kind):
			how = "przeciągnij od brzegu w głąb wody"
		elif _roads.kind == WallSystem.Kind.STAIRS:
			how = "dotknij ziemi przy murze"
		elif _roads.kind == WallSystem.Kind.TOWER:
			how = "dotknij muru albo wolnego miejsca"
		elif _roads.kind == WallSystem.Kind.GATE:
			how = "dotknij muru nad wodą" if _roads.form == CastleTower.Form.WATER else "dotknij prostego muru" if _roads.form == CastleTower.Form.POSTERN else "dotknij muru albo drogi"
		elif _roads.walls() and _roads.block:
			how = "przeciągnij na skos, by zaznaczyć prostokąt"
		_info.text = "%s — %s (dwa palce przesuwają widok)" % [title, how]
		return
	var parts: PackedStringArray = ["%s — %d m" % [title, p.length]]
	if _roads.kind == WallSystem.Kind.GATE:
		_gate_parts(parts, p)
	elif p.tower:
		parts[0] = "%s — %s, %.0f m wysokości" % [("Przebudowa wieży" if p.tower.id else title), TowerPicker.SHAPES[p.tower.shape][1].get_slice(":", 0).get_slice(",", 0).to_lower(), (p.tower.top_cm() - _sim.walls._ground(p.tower.cells[0])) / 100.0 if not p.tower.cells.is_empty() else 0.0]
	if _roads.digs():
		_dig_parts(parts, p)
	if RoadSystem.is_harbour(_roads.kind):
		parts[0] = "%s — %d × %d m" % [title, maxi(p.area.size.x, p.area.size.y), mini(p.area.size.x, p.area.size.y)]
		parts.append("woda do %.1f m" % p.depth + (" (dalej za głęboko)" if p.shortened else ""))
		if not p.stairs.is_empty():
			parts.append("ze schodami")
		elif not p.walls.is_empty():
			parts.append("równo do ściany, bez schodów")
	if _roads.walls() and not _roads.digs() and not removing and p.tower == null and p.postern == null and _roads.kind != WallSystem.Kind.GATE and not p.cells.is_empty():
		_wall_parts(parts, p)
	if p.bridge_length and not removing:
		parts.append("w tym most %d m" % p.bridge_length)
	if not p.cost.is_empty() and (removing or not _sim.setup.free_building):
		parts.append(("zwrot: " if removing else "koszt: ") + UiStyle.cost_text(p.cost, _goods))
	if p.problem != RoadSystem.Problem.NONE:
		var text: String = RoadSystem.PROBLEM_TEXT[p.problem]
		if p.problem == RoadSystem.Problem.TOO_DEEP:
			text += " (najwyżej %d m)" % roundi(_sim.roads.harbour_depth())
		if p.problem == RoadSystem.Problem.COST:
			text += ": " + UiStyle.cost_text(_sim.stockpile.missing(p.cost), _goods)
		parts.append(text)
		_info.add_theme_color_override("font_color", GoodsBar.RED)
	_info.text = " · ".join(parts)


func _gate_parts(parts: PackedStringArray, p: RoadPlan) -> void:
	for one: Array in GatePicker.FORMS:
		if one[2] == _roads.form:
			parts[0] = String(one[1]).get_slice(",", 0)
	if p.tower == null:
		return
	if p.tower.id:
		parts[0] = "Przebudowa: " + parts[0].to_lower()
	if not p.parts.is_empty() and not p.parts[-1].cells.is_empty():
		parts.append("%.0f m wysokości" % ((p.parts[-1].top_cm() - _sim.walls._ground(p.parts[-1].cells[0])) / 100.0))
	if p.tower.bridge:
		parts.append("z mostem zwodzonym")


func _dig_parts(parts: PackedStringArray, p: RoadPlan) -> void:
	var ditch := _roads.kind == WallSystem.Kind.MOAT
	if _roads.block:
		parts[0] = "%s — %d × %d m" % [parts[0].get_slice(" — ", 0), p.area.size.x, p.area.size.y]
	if p.problem != RoadSystem.Problem.NONE and p.problem != RoadSystem.Problem.COST:
		return
	if _roads.undo:
		parts.append("wróci łąka" if ditch else "pale znikną")
	elif ditch:
		parts.append(["sucha: teren leży za wysoko na wodę", "na razie sucha: dociągnij ją do morza, rzeki albo mokrej fosy, by się napełniła", "napełni się wodą", "woda dojdzie tylko do niższej części"][p.water])
		if not p.crossing.is_empty():
			parts.append("z mostem na drodze")
	var hands := _sim.workforce.unemployed()
	parts.append("wolne ręce: %d" % hands if hands else "nikt nie ma teraz wolnych rąk, więc to potrwa")


func _wall_parts(parts: PackedStringArray, p: RoadPlan) -> void:
	if _roads.block:
		parts[0] = "%s — %d × %d m" % [parts[0].get_slice(" — ", 0), p.area.size.x, p.area.size.y]
	var arch := false
	for cell: int in p.cells:
		arch = arch or _sim.roads.has(cell)
	if arch:
		parts.append("z przejściem nad drogą, można tam wstawić bramę")
	if p.depth > 0.1:
		parts.append("woda do %.1f m" % p.depth + (" (dalej za głęboko)" if p.shortened else ""))
