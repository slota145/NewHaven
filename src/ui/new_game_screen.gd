class_name NewGameScreen
extends Control
## "New game" (decision D18): pick a ready set (data/setup/) or tailor it: the settlement's name, settlers,
## goods, the region and its seed (with a map preview), and the speeds. Everything ends up in one GameSetup.

signal back_pressed

const PRESETS: Array[StringName] = [&"peaceful", &"normal", &"sandbox"]
## [multiplier, label] from slow to fast.
const BUILD_SPEEDS: Array[Array] = [[2.0, "powoli"], [1.0, "normalnie"], [0.5, "szybko"],
	[0.25, "bardzo szybko"], [0.1, "błyskawicznie"]]
const GROWTH_SPEEDS: Array[Array] = [[2.0, "powoli"], [1.0, "normalnie"], [0.5, "szybko"], [0.25, "bardzo szybko"]]
const DAY_LENGTHS: Array[Array] = [[0.5, "3,5 minuty"], [1.0, "7 minut"], [1.5, "10,5 minuty"], [2.0, "14 minut"]]
const SIZE_NAMES: Array[String] = ["mały", "średni", "duży", "ogromny", "olbrzymi"]
const LAND_NAMES: Array[String] = ["zwyczajna", "kamienista", "pojezierze", "wyspy", "puszcza"]

var setup: GameSetup
var preview: RegionPreview
var _preset_buttons: Dictionary[StringName, Button] = {}
var _about: Label
var _name_edit: LineEdit
var _seed_edit: LineEdit
var _families: Stepper
var _children: Stepper
var _goods: Dictionary[StringName, Stepper] = {}
var _size: Stepper
var _land: Stepper
var _gifts: GiftRow
var _build: Stepper
var _growth: Stepper
var _day: Stepper
var _free: CheckButton
var _start: Button
var _map: Button
var _sites: SiteScreen
var _list: VBoxContainer


func _ready() -> void:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	UiTheme.board(self, columns)
	_build_settings(columns)
	_build_side(columns)
	setup = DefDatabase.setup(&"normal")
	setup.settlement_name = _random_name()
	_name_edit.text = setup.settlement_name
	choose_preset(&"normal")
	set_seed(randi_range(1, GameSetup.MAX_SEED))


## Takes over all values of a ready set; the settlement's name and the map stay the player's.
func choose_preset(id: StringName) -> void:
	var settlement := setup.settlement_name
	var world_seed := setup.world_seed
	setup = DefDatabase.setup(id)
	setup.settlement_name = settlement
	setup.world_seed = world_seed
	_children.set_max(setup.starting_families * GameSetup.MAX_CHILDREN_PER_FAMILY)
	_families.set_value(setup.starting_families)
	_children.set_value(setup.starting_children)
	for good: StringName in _goods:
		_goods[good].set_value(setup.starting_goods.get(good, 0))
	_size.set_value(maxi(GameSetup.REGION_SIZES.find(setup.region_size), 0))
	_land.set_value(maxi(GameSetup.LANDS.find(setup.land), 0))
	_build.set_value(_choice(BUILD_SPEEDS, setup.build_time_multiplier))
	_growth.set_value(_choice(GROWTH_SPEEDS, setup.growth_time_multiplier))
	_day.set_value(_choice(DAY_LENGTHS, setup.day_length_multiplier))
	_free.set_pressed_no_signal(setup.free_building)
	_refresh()


func set_seed(value: int) -> void:
	_seed_edit.text = str(value)
	setup.world_seed = value
	_refresh()


func start() -> void:
	if _start.disabled:
		return
	_start.disabled = true
	GameLaunch.setup = setup
	GameLaunch.enter(get_tree())


## The captain's table with the map of the coast this seed gives.
func open_map() -> void:
	if _sites or _start.disabled:
		return
	_sites = SiteScreen.new()
	_sites.show_coast(setup.world_seed, setup.region_size, setup.land)
	_sites.chosen.connect(func(world_seed: int, land: StringName) -> void:
		close_map()
		if world_seed != setup.world_seed:
			set_seed(world_seed)
		_land.set_value(GameSetup.LANDS.find(land))
		setup.land = land
		_refresh())
	_sites.back_pressed.connect(close_map)
	add_child(_sites)


## False when it was not open.
func close_map() -> bool:
	if _sites == null:
		return false
	_sites.queue_free()
	_sites = null
	return true


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _start.disabled:
		get_viewport().set_input_as_handled()
		if not close_map():
			back_pressed.emit()


# --- layout ---------------------------------------------------------------------------------------------

func _build_settings(parent: Control) -> void:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 10)
	parent.add_child(stack)
	stack.add_child(UiTheme.ribbon("Nowa gra"))
	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 8)
	stack.add_child(presets)
	for id: StringName in PRESETS:
		var b := UiStyle.button(DefDatabase.setup(id).display_name, Vector2(0, 50), 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(state, UiStyle.GOLD)
		b.pressed.connect(choose_preset.bind(id))
		presets.add_child(b)
		_preset_buttons[id] = b
	_about = UiStyle.label("", 16)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_about)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	var inner := UiStyle.margin(_list, 0)
	inner.add_theme_constant_override("margin_right", 16)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inner)

	_section("Osadnicy")
	_families = _stepper("Rodziny", 1, GameSetup.MAX_FAMILIES, 1, Callable(), func(v: int) -> void:
		setup.starting_families = v
		_children.set_max(v * GameSetup.MAX_CHILDREN_PER_FAMILY)
		setup.starting_children = _children.value)
	_children = _stepper("Dzieci", 0, GameSetup.MAX_CHILDREN_PER_FAMILY, 1, Callable(),
		func(v: int) -> void: setup.starting_children = v)
	_section("Zapasy na start")
	for good: StringName in _starting_goods():
		_goods[good] = _stepper(DefDatabase.good(good).display_name, 0, GameSetup.MAX_GOODS, 10, Callable(),
			func(v: int) -> void: setup.starting_goods[good] = v)
		_goods[good].set_picture(UiTheme.icon("good_" + good))
	_section("Świat i tempo")
	_size = _stepper("Region", 0, GameSetup.REGION_SIZES.size() - 1, 1,
		func(v: int) -> String: return "%s (%d m)" % [SIZE_NAMES[v], GameSetup.REGION_SIZES[v]],
		func(v: int) -> void: setup.region_size = GameSetup.REGION_SIZES[v])
	_land = _stepper("Kraina", 0, GameSetup.LANDS.size() - 1, 1,
		func(v: int) -> String: return LAND_NAMES[v],
		func(v: int) -> void: setup.land = GameSetup.LANDS[v])
	_gifts = GiftRow.new(28.0, Color("#c9ec9a"))
	_gifts.alignment = BoxContainer.ALIGNMENT_END
	_list.add_child(_gifts)
	_build = _choices("Budowa", BUILD_SPEEDS, func(m: float) -> void: setup.build_time_multiplier = m)
	_growth = _choices("Dorastanie i narodziny", GROWTH_SPEEDS,
		func(m: float) -> void: setup.growth_time_multiplier = m)
	_day = _choices("Dzień w grze trwa", DAY_LENGTHS, func(m: float) -> void: setup.day_length_multiplier = m)
	_free = CheckButton.new()
	_free.text = "Budowanie za darmo"
	_free.custom_minimum_size = Vector2(0, 46)
	_free.focus_mode = Control.FOCUS_NONE
	_free.mouse_filter = Control.MOUSE_FILTER_PASS
	_free.add_theme_font_size_override("font_size", 18)
	_free.toggled.connect(func(on: bool) -> void:
		setup.free_building = on
		_refresh())
	_list.add_child(_free)


func _build_side(parent: Control) -> void:
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(400, 0)
	side.add_theme_constant_override("separation", 10)
	parent.add_child(side)
	side.add_child(UiStyle.label("Nazwa osady", 18))
	_name_edit = _edit_row(side, 30, func() -> void:
		_name_edit.text = _random_name()
		_on_name(_name_edit.text))
	_name_edit.text_changed.connect(_on_name)
	side.add_child(UiStyle.label("Ziarno mapy (liczba albo słowo)", 18))
	_seed_edit = _edit_row(side, 24, func() -> void: set_seed(randi_range(1, GameSetup.MAX_SEED)))
	_seed_edit.text_changed.connect(func(text: String) -> void:
		setup.world_seed = GameSetup.seed_from_text(text)
		_refresh())
	_map = UiStyle.button("Wybierz miejsce na mapie", Vector2(0, 54), 20)
	_map.icon = UiTheme.map_part("rose")
	_map.add_theme_constant_override("icon_max_width", 34)
	_map.pressed.connect(open_map)
	side.add_child(_map)
	preview = RegionPreview.new()
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(preview)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	side.add_child(row)
	var back := UiStyle.button("Wróć", Vector2(120, 60), 22)
	back.pressed.connect(back_pressed.emit)
	row.add_child(back)
	_start = UiStyle.button("Rozpocznij", Vector2(0, 60), 24)
	_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state: String in ["normal", "hover"]:
		_start.add_theme_stylebox_override(state, UiTheme.box("button_gold", 14, Vector2(14, 6)))
	_start.pressed.connect(start)
	row.add_child(_start)


func _edit_row(parent: Control, max_length: int, on_random: Callable) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var edit := LineEdit.new()
	edit.max_length = max_length
	edit.custom_minimum_size = Vector2(0, 46)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 20)
	row.add_child(edit)
	var dice := UiStyle.button("Losuj", Vector2(84, 46), 18)
	dice.pressed.connect(on_random)
	row.add_child(dice)
	return edit


func _section(title: String) -> void:
	var l := UiStyle.label(title, 24)
	l.add_theme_font_override("font", UiTheme.title_font)
	l.add_theme_color_override("font_color", UiStyle.GOLD)
	_list.add_child(l)


func _stepper(title: String, lo: int, hi: int, step: int, formatter: Callable, on_change: Callable) -> Stepper:
	var s := Stepper.new(title, lo, hi, step, formatter)
	s.changed.connect(func(v: int) -> void:
		on_change.call(v)
		_refresh())
	_list.add_child(s)
	return s


func _choices(title: String, choices: Array[Array], on_change: Callable) -> Stepper:
	return _stepper(title, 0, choices.size() - 1, 1, func(v: int) -> String: return choices[v][1],
		func(v: int) -> void: on_change.call(choices[v][0]))


# --- state ------------------------------------------------------------------------------------------------

func _refresh() -> void:
	var current: StringName = &""
	for id: StringName in PRESETS:
		var same := _same_rules(setup, DefDatabase.setup(id))
		_preset_buttons[id].set_pressed_no_signal(same)
		if same:
			current = id
	_about.text = DefDatabase.setup(current).description if current != &"" else "Własne ustawienia."
	preview.show_region(maxi(setup.world_seed, 1), setup.region_size, setup.land)
	_gifts.show_land(setup.land, LandGifts.fertile_at(maxi(setup.world_seed, 1), CoastSites.site_with(maxi(setup.world_seed, 1), setup.land)))
	_start.disabled = setup.world_seed <= 0
	_map.disabled = _start.disabled


func _on_name(text: String) -> void:
	var t := text.strip_edges()
	setup.settlement_name = t if t != "" else "Nowa Przystań"


## Do two setups differ in anything but the name and the map?
static func _same_rules(a: GameSetup, b: GameSetup) -> bool:
	var da := a.to_dict()
	var db := b.to_dict()
	for key: String in ["name", "seed"]:
		da.erase(key)
		db.erase(key)
	return da == db


## Goods any ready set starts with (the others have no use yet).
static func _starting_goods() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in PRESETS:
		for good: StringName in DefDatabase.setup(id).starting_goods:
			if good not in out:
				out.append(good)
	return out


static func _choice(choices: Array[Array], multiplier: float) -> int:
	for i: int in choices.size():
		if is_equal_approx(choices[i][0], multiplier):
			return i
	return 1


static func _random_name() -> String:
	var list := DefDatabase.names.settlement
	return list[randi_range(0, list.size() - 1)] if not list.is_empty() else "Nowa Przystań"
