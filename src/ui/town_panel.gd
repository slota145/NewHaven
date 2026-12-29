class_name TownPanel
extends PanelContainer
## Another settlement of ours, tapped on the map: how it is doing, and the way there. At the bottom of the map.

signal travel(site: int)
## The voyages between here and there: a ship that has a line already (and whose it is), or 0.
signal voyages(other: Simulation, boat_id: int, owner: Simulation)

var site := GameSetup.NOWHERE
var _realm: Realm
var _map: ParchmentView
var _title: Label
var _people: Label
var _food: Label
var _text: Label
var _lines: VBoxContainer
var _gifts: GiftRow
var _shown := ""


func setup(realm: Realm, map: ParchmentView) -> void:
	_realm = realm
	_map = map
	map.town_tapped.connect(show_town)
	map.turned.connect(func(on: bool) -> void:
		if not on:
			close())


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(20, 14)))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	add_child(stack)
	var head := HBoxContainer.new()
	stack.add_child(head)
	_title = UiTheme.title("", 26)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(UiTheme.seal_close(close))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	stack.add_child(row)
	for one: String in ["people", "bread"]:
		row.add_child(UiTheme.picture(UiTheme.symbol(one), 36))
		var n := UiTheme.ink("", 21)
		n.custom_minimum_size.x = 90
		row.add_child(n)
		if one == "people":
			_people = n
		else:
			_food = n
	_gifts = GiftRow.new(30.0)
	row.add_child(_gifts)
	_text = UiTheme.ink("", 17)
	_text.custom_minimum_size.x = 470
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_text)
	_lines = VBoxContainer.new()
	_lines.add_theme_constant_override("separation", 4)
	stack.add_child(_lines)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	stack.add_child(buttons)
	var sail := UiStyle.button("Nowe rejsy", Vector2(200, 54), 20)
	sail.pressed.connect(func() -> void: voyages.emit(_realm.at(site), 0, null))
	buttons.add_child(sail)
	var go := UiStyle.button("Płyń tam", Vector2(200, 54), 21)
	go.pressed.connect(func() -> void: travel.emit(site))
	buttons.add_child(go)
	visible = false


func show_town(where: int) -> void:
	site = where
	_fill()
	visible = true


func close() -> void:
	visible = false


func _process(_delta: float) -> void:
	if not visible:
		return
	_fill()
	reset_size()
	var screen := get_viewport_rect().size
	position = Vector2((screen.x - size.x) * 0.5, screen.y - size.y - 10.0)


func _fill() -> void:
	var sim := _realm.at(site)
	if sim == null:
		close()
		return
	_title.text = sim.setup.settlement_name
	_people.text = str(sim.population.count())
	_food.text = str(sim.food.stock())
	_text.text = state_text(sim)
	_gifts.show_land(sim.gifts.land, sim.gifts.fertile)
	var found: Array[Array] = lines_between(_realm.active, sim)
	var state := str(site)
	for one: Array in found:
		var owner: Simulation = one[0]
		var line: FerryLine = one[1]
		state += "%d%s" % [line.boat_id, FerryPanel.line_text(owner, line)]
	if state == _shown:
		return
	_shown = state
	for old: Node in _lines.get_children():
		_lines.remove_child(old)
		old.queue_free()
	for one: Array in found.slice(0, 3):
		var owner: Simulation = one[0]
		var line: FerryLine = one[1]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_lines.add_child(row)
		row.add_child(UiTheme.picture(UiTheme.symbol("ship"), 34))
		var text := UiTheme.lines(330.0, 17)
		text.text = "„%s” %s" % [UiTheme.plain(owner.fleet.boats[line.boat_id].name), FerryPanel.line_text(owner, line)]
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(text)
		var change := UiStyle.button("Zmień", Vector2(96, 48), 17)
		change.pressed.connect(func() -> void: voyages.emit(sim, line.boat_id, owner))
		row.add_child(change)
	if found.size() > 3:
		_lines.add_child(UiTheme.ink("…i jeszcze rejsów: %d" % (found.size() - 3), 16))


## Ships that go to and fro between two settlements: [whose, line].
static func lines_between(a: Simulation, b: Simulation) -> Array[Array]:
	var out: Array[Array] = []
	for pair: Array in [[a, b], [b, a]]:
		var owner: Simulation = pair[0]
		var other: Simulation = pair[1]
		for line: FerryLine in owner.fleet.ferries.lines.values():
			if not line.guest and line.site == other.region.site:
				out.append([owner, line])
	return out


## What matters most there now.
static func state_text(sim: Simulation) -> String:
	if sim.food.hungry_families() > 0:
		return "Burczy im w brzuchach! Przydałaby się wizyta."
	var camp := sim.population.homeless().size()
	if sim.buildings.buildings.is_empty():
		return "Namioty stoją, ognisko się pali. Czekają, aż ktoś powie, gdzie budować."
	if sim.food.days_left() < 3.0:
		return "Spiżarnia świeci pustkami. Na długo jedzenia nie starczy."
	if camp:
		return "Rodzin pod namiotami: %d. Mówią, że lubią świeże powietrze. Trochę za świeże." % camp
	return "Spokój, dym z kominów i pranie na sznurkach. Radzą sobie bez nas."


## The button at the side.
static func short_text(realm: Realm) -> String:
	if realm.all.size() > 2:
		return "Nasze osady: %d" % realm.all.size()
	for sim: Simulation in realm.all:
		if sim != realm.active:
			return ("%s: głód!" if sim.food.hungry_families() > 0 else "Osada: %s") % sim.setup.settlement_name
	return ""
