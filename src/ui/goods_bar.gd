class_name GoodsBar
extends PanelContainer
## The most needed numbers on a parchment strip: people (a tap opens their panel), food, wood, planks and stone.
## A tap on the goods opens the list of everything (StockPanel). `alerts` are the news below the date: too little food,
## families without a house, the harbour, the harvest festival.

signal population_pressed
signal port_pressed
signal explorers_pressed
signal towns_pressed
signal feast_pressed
signal stock_pressed
signal letters_pressed
signal guest_pressed
signal book_pressed

const ALWAYS: Array[StringName] = [&"wood", &"planks", &"stone"]
## Warn when the food lasts for fewer days.
const LOW_FOOD_DAYS := 3.0
const RED := UiTheme.RED

var alerts := VBoxContainer.new()
var _sim: Simulation
var _people: Label
var _hands: Label
var _numbers: Dictionary[StringName, Label] = {}
var _food: Button
var _camp: Button
## News of the harbour, once there is one.
var _port: Button
var _port_timer := 0.0
var _letters: Button
var _guest: Button
var _flag_of := &""
var _book: Button
## The evening of the harvest festival: a tap shows the place.
var _explorers: Button
var _towns: Button
var realm: Realm
var _feast: Button


func setup(sim: Simulation) -> void:
	_sim = sim
	sim.stockpile.changed.connect(_refresh)
	for s: Signal in [sim.events.citizen_born, sim.events.household_moved, sim.events.citizen_grew_up]:
		s.connect(func(_id: int) -> void: _refresh())
	sim.events.workforce_changed.connect(_refresh)
	_refresh()


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(16, 7)))
	custom_minimum_size.y = TimeBar.HEIGHT
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	add_child(line)
	var people := _entry("people")
	people.tooltip_text = "Ludność i kronika (P)"
	people.pressed.connect(population_pressed.emit)
	line.add_child(people)
	_people = people.get_child(0).get_child(1)
	_people.tooltip_text = people.tooltip_text
	_hands = UiTheme.ink("", 15)
	_hands.add_theme_color_override("font_color", Color("#8a5a30"))
	_hands.size_flags_vertical = Control.SIZE_FILL
	_hands.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	people.get_child(0).add_child(_hands)
	for id: StringName in [&"food"] + ALWAYS:
		var b := _entry("bread" if id == &"food" else "good_" + id)
		b.tooltip_text = "Pokaż wszystkie towary"
		b.pressed.connect(stock_pressed.emit)
		line.add_child(b)
		_numbers[id] = b.get_child(0).get_child(1)

	alerts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alerts.add_theme_constant_override("separation", 4)
	_food = _alert("bread", stock_pressed)
	_camp = _alert("house", population_pressed)
	_port = _alert("anchor", port_pressed)
	_port.tooltip_text = "Port: statki, wymiana towarów, osadnicy"
	_guest = _alert("ship", guest_pressed)
	_guest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_guest.tooltip_text = "Kupiec z dalekich stron"
	_letters = _alert("letter_new", letters_pressed)
	_letters.tooltip_text = "Listy ze Starego Kontynentu"
	_book = _alert("book", book_pressed)
	_book.tooltip_text = "Księga Przywilejów: za co król nadaje osadzie nowe możliwości"
	_explorers = _alert("book", explorers_pressed)
	_explorers.icon = UiTheme.map_part("rose")
	_explorers.tooltip_text = "Wyprawy i odkrycia na mapie"
	_towns = _alert("house", towns_pressed)
	_towns.icon = UiTheme.map_part("hamlet")
	_towns.tooltip_text = "Nasze inne osady"
	_feast = _alert("bell", feast_pressed)


## A symbol with a number, all of it a button.
func _entry(picture: String) -> Button:
	var b := Button.new()
	b.theme_type_variation = UiTheme.FLAT
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(UiSound.tap)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 5)
	row.add_child(UiTheme.picture(UiTheme.icon(picture) if picture.begins_with("good_") else UiTheme.symbol(picture), 34))
	var number := UiTheme.ink("0", 22)
	number.size_flags_vertical = Control.SIZE_FILL
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(number)
	b.add_child(row)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.minimum_size_changed.connect(func() -> void: b.custom_minimum_size = row.get_combined_minimum_size())
	b.custom_minimum_size = Vector2(60, 46)
	return b


func _alert(symbol: String, what: Signal) -> Button:
	var b := UiStyle.button("", Vector2(0, 44), 17)
	b.icon = UiTheme.symbol(symbol)
	b.add_theme_constant_override("icon_max_width", 26)
	b.add_theme_constant_override("h_separation", 8)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(what.emit)
	b.visible = false
	alerts.add_child(b)
	return b


func _process(delta: float) -> void:
	_port_timer -= delta
	if _sim == null or _port_timer > 0.0:
		return
	_port_timer = 0.5
	_feast.visible = _sim.feast.soon()
	if _feast.visible:
		_feast.text = "Święto plonów trwa! Pokaż" if _sim.feast.begun else "Dziś wieczorem święto plonów. Pokaż plac"
	_port.visible = _sim.harbour.ship != null or _sim.roads.has_harbour()
	if _port.visible:
		_port.text = PortPanel.short_text(_sim)
	_book.visible = _port.visible and not _sim.privilege_defs.is_empty()
	if _book.visible:
		_book.text = BookPanel.short_text(_sim)
	_letters.text = LettersPanel.short_text(_sim)
	_explorers.text = ExplorePanel.short_text(_sim)
	_towns.visible = realm != null and realm.all.size() > 1
	_towns.text = TownPanel.short_text(realm) if _towns.visible else ""
	_explorers.visible = _explorers.text != ""
	_guest.text = GuestPanel.short_text(_sim)
	_guest.visible = _guest.text != ""
	if _guest.visible and _flag_of != _sim.fleet.guests.merchant:
		_flag_of = _sim.fleet.guests.merchant
		_guest.icon = GuestStyle.of(_sim.fleet.guests.def().ship).picture()
	_letters.visible = _letters.text != ""


func _refresh() -> void:
	_people.text = str(_sim.population.count())
	_hands.text = "wolne ręce: %d" % _sim.workforce.unemployed()
	var days := _sim.food.days_left()
	var low := days < LOW_FOOD_DAYS
	for id: StringName in _numbers:
		var n := _sim.food.stock() if id == &"food" else _sim.stockpile.amount(id)
		_numbers[id].text = str(n)
		_numbers[id].add_theme_color_override("font_color", RED if id == &"food" and low else UiTheme.INK)
	# food that runs out soon shows up here before anyone is hungry
	_food.visible = low
	_food.text = food_text(days)
	var camp := _sim.population.homeless().size()
	_camp.visible = camp > 0
	_camp.text = "W obozie rodzin: %d" % camp


static func food_text(days: float) -> String:
	if days < 1.0:
		return "Brakuje jedzenia!"
	return "Jedzenia na 1 dzień!" if days < 2.0 else "Jedzenia na %d dni" % floori(days)
