class_name FerryPanel
extends PanelContainer
## Voyages of one of our ships between two of our settlements: tap a good and say how much of it goes there, or comes from
## there, every time; which ship; and how many families move with the next one. Nothing happens before the big button.

const CARD := Vector2(84, 88)
const COLUMNS := 7
const SIDE := 330.0
const STEP := 5

var _realm: Realm
var _goods: Dictionary[StringName, GoodDef]
var _cards: Dictionary[StringName, Button] = {}
## The settlement over there, and the one whose ship it is.
var _other: Simulation
var _owner: Simulation
var _boat := 0
## A pier over there is free for it (looked at when the ship is chosen).
var _pier := false
var _asked := -1
var _chosen: StringName
## From the place the player is in: per voyage there, and back from there.
var _there: Dictionary[StringName, int] = {}
var _here: Dictionary[StringName, int] = {}
var _title: Label
var _picture: TextureRect
var _name: Label
var _stock: Label
var _to: Stepper
var _from: Stepper
var _ships: HBoxContainer
var _hold: Label
var _movers: Stepper
var _comers: Stepper
var _note: RichTextLabel
var _go: Button
var _stop: Button


func setup(realm: Realm, goods: Dictionary[StringName, GoodDef]) -> void:
	_realm = realm
	_goods = goods
	var ids: Array[StringName] = []
	for id: StringName in goods:
		if realm.active.fleet.ferries.carries(id):
			ids.append(id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var p := _group(a)
		var q := _group(b)
		return p < q if p != q else goods[a].display_name.naturalnocasecmp_to(goods[b].display_name) < 0)
	for id: StringName in ids:
		_cards[id] = _card(id)
		get_node("%Cards").add_child(_cards[id])
	_chosen = ids[0]


func _group(id: StringName) -> int:
	return 1 if id in _realm.active.balance.foods else 2 if _goods[id].category == &"goods" else 0


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(24, 18)))
	_settle()
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	add_child(stack)
	var head := HBoxContainer.new()
	stack.add_child(head)
	_title = UiTheme.title("", 28)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(UiTheme.seal_close(hide))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	stack.add_child(body)
	var grid := GridContainer.new()
	grid.name = "Cards"
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(grid)
	grid.owner = self
	grid.unique_name_in_owner = true
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = SIDE
	side.add_theme_constant_override("separation", 5)
	body.add_child(side)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	side.add_child(top)
	_picture = UiTheme.picture(null, 54)
	top.add_child(_picture)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	top.add_child(words)
	_name = UiTheme.title("", 24)
	words.add_child(_name)
	_stock = UiTheme.ink("", 16)
	words.add_child(_stock)
	_to = _stepper(side, "Wieź tam", STEP, func(v: int) -> void: _change(_there, _here, v))
	_from = _stepper(side, "Przywieź tu", STEP, func(v: int) -> void: _change(_here, _there, v))
	side.add_child(HSeparator.new())
	_ships = HBoxContainer.new()
	_ships.add_theme_constant_override("separation", 6)
	side.add_child(_ships)
	_hold = UiTheme.ink("", 16)
	side.add_child(_hold)
	_movers = _stepper(side, "Rodziny tam", 1, func(_v: int) -> void: _show())
	_comers = _stepper(side, "Rodziny tutaj", 1, func(_v: int) -> void: _show())
	_note = UiTheme.lines(SIDE, 16)
	side.add_child(_note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	side.add_child(row)
	_go = UiStyle.button("", Vector2(180, 52), 19)
	_go.pressed.connect(_start)
	row.add_child(_go)
	_stop = UiStyle.button("Zakończ", Vector2(130, 52), 18)
	_stop.pressed.connect(func() -> void:
		_owner.submit(FerryCommand.stop(_boat))
		hide())
	row.add_child(_stop)
	visible = false


func _stepper(to: Control, text: String, step: int, action: Callable) -> Stepper:
	var s := Stepper.new(text, 0, 0, step)
	s.set_value_width(64)
	s.changed.connect(action)
	UiTheme.to_ink(s)
	to.add_child(s)
	return s


func _settle() -> void:
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_left = 0.0
	offset_right = 0.0
	offset_top = TimeBar.HEIGHT + 12.0
	offset_bottom = offset_top


## A new line to that settlement (boat 0), or one that is there already; `owner` = whose ship it is.
func open(other: Simulation, boat_id := 0, owner: Simulation = null) -> void:
	_other = other
	_owner = owner if owner else _realm.active
	_boat = boat_id
	_there = {}
	_here = {}
	var line := _line()
	if line:
		_there = (line.load if _ours() else line.back).duplicate()
		_here = (line.back if _ours() else line.load).duplicate()
	elif _boat == 0 and not free_ships(_realm.active).is_empty():
		_boat = free_ships(_realm.active)[0].id
	_movers.set_value(0)
	_comers.set_value(0)
	_movers.max_value = Ferries.MOST_FAMILIES
	_comers.max_value = Ferries.MOST_FAMILIES
	if line:
		_movers.set_value(line.families if _ours() else line.families_back)
		_comers.set_value(line.families_back if _ours() else line.families)
	_asked = -1
	_list_ships()
	visible = true
	_show()


func choose(good: StringName) -> void:
	_chosen = good
	_show()


## Merchant ships that do not go to and fro yet.
static func free_ships(sim: Simulation) -> Array[Boat]:
	return sim.fleet.trade.ships().filter(func(b: Boat) -> bool: return not sim.fleet.ferries.has(b.id) and sim.explorers.of_ship(b.id) == null)


func _ours() -> bool:
	return _owner == _realm.active


func _line() -> FerryLine:
	return _owner.fleet.ferries.line_of(_boat)


func _room() -> int:
	var boat: Boat = _owner.fleet.boats.get(_boat)
	return _owner.fleet.trade.hold_of(boat) if boat else 0


## One good goes one way only: nobody carries wood to the wood.
func _change(way: Dictionary[StringName, int], other_way: Dictionary[StringName, int], v: int) -> void:
	way.erase(_chosen)
	if v > 0:
		way[_chosen] = v
		other_way.erase(_chosen)
	_show()


func _start() -> void:
	var there := _there.duplicate()
	var here := _here.duplicate()
	var site := _other.region.site if _ours() else _realm.active.region.site
	_owner.submit(FerryCommand.new(_boat, site, there, here, _movers.value, _comers.value) if _ours() \
		else FerryCommand.new(_boat, site, here, there, _comers.value, _movers.value))
	hide()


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
	var amount := UiTheme.ink("", 17)
	amount.position = Vector2(4, 52)
	amount.size = Vector2(CARD.x - 8, 24)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(amount)
	return b


func _list_ships() -> void:
	for old: Node in _ships.get_children():
		_ships.remove_child(old)
		old.queue_free()
	var list: Array[Boat] = []
	if _line():
		list.append(_owner.fleet.boats[_boat])
	else:
		list = free_ships(_owner).slice(0, 3)
	for boat: Boat in list:
		var b := UiStyle.button(boat.name, Vector2((SIDE - 6.0 * (list.size() - 1)) / list.size(), 48), 17 if list.size() < 3 else 14)
		b.clip_text = true
		b.toggle_mode = true
		b.button_pressed = boat.id == _boat
		b.pressed.connect(func() -> void:
			_boat = boat.id
			_list_ships.call_deferred()
			_show())
		_ships.add_child(b)


func _process(_delta: float) -> void:
	if visible and Engine.get_process_frames() % 15 == 0:
		_show()


func _show() -> void:
	if _other == null:
		return
	var here := _realm.active
	_title.text = "Rejsy: %s i %s" % [here.setup.settlement_name, _other.setup.settlement_name]
	var room := _room()
	for way: Dictionary[StringName, int] in [_there, _here]:  # another ship may be smaller
		var left := room
		for good: StringName in way.keys():
			way[good] = mini(way[good], left)
			left -= way[good]
			if way[good] <= 0:
				way.erase(good)
	for id: StringName in _cards:
		var card := _cards[id]
		var there: int = _there.get(id, 0)
		var back: int = _here.get(id, 0)
		card.set_pressed_no_signal(id == _chosen)
		var text := card.get_child(1) as Label
		text.text = "tam %d" % there if there else "tu %d" % back if back else str(here.stockpile.amount(id))
		text.add_theme_color_override("font_color", TradePanel.GREEN if there or back else UiTheme.SOFT_INK)
		(card.get_child(0) as Control).modulate.a = 1.0 if there or back or here.stockpile.amount(id) or _other.stockpile.amount(id) else 0.45
	_picture.texture = UiTheme.icon("good_" + _chosen)
	_name.text = _goods[_chosen].display_name
	_stock.text = "U nas: %d, tam: %d" % [here.stockpile.amount(_chosen), _other.stockpile.amount(_chosen)]
	var sent := Ferries._sum(_there)
	var brought := Ferries._sum(_here)
	_to.max_value = room - sent + _there.get(_chosen, 0)
	_from.max_value = room - brought + _here.get(_chosen, 0)
	_to.set_value(_there.get(_chosen, 0))
	_from.set_value(_here.get(_chosen, 0))
	_movers.set_value(_movers.value)
	_comers.set_value(_comers.value)
	_hold.text = "Ładownia: tam %d, z powrotem %d (mieści %d)" % [sent, brought, room]
	var line := _line()
	var boat: Boat = _owner.fleet.boats.get(_boat)
	if boat and not line and _asked != _boat:
		_asked = _boat
		_pier = _other.fleet.ferries.receives(boat.kind)
	if boat == null:
		_note.text = UiTheme.colored("Wszystkie nasze statki handlowe są zajęte", UiTheme.RED)
	elif line:
		_note.text = _first_big(line_text(_owner, line))
	elif not _pier:
		_note.text = UiTheme.colored("%s nie ma jeszcze wolnego pomostu dla tego statku. Poczeka, aż go zbudują." % _other.setup.settlement_name, UiTheme.RED)
	else:
		_note.text = UiTheme.colored("Zabierze tylko to, czego jest za dużo: zapas jedzenia na %d dni zostaje." % Letters.KEEP_FOOD_DAYS, UiTheme.SOFT_INK)
	_go.text = "Zapisz" if line else "Zaczynamy!"
	_go.disabled = boat == null or sent + brought + _movers.value + _comers.value == 0
	_stop.visible = line != null
	_stop.disabled = line != null and line.ending
	_settle.call_deferred()


static func _first_big(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## What a ship between two settlements is doing, from the view of its owner.
static func line_text(sim: Simulation, line: FerryLine) -> String:
	var other := sim.fleet.ferries.name_of(line)
	var boat: Boat = sim.fleet.boats[line.boat_id]
	match line.stage:
		FerryLine.Stage.LEAVE:
			return "wypływa do osady %s" % other
		FerryLine.Stage.OUT:
			if sim.tick >= line.until + 60:
				return "czeka na dzień i wolny pomost przy osadzie %s" % other
			return "płynie do osady %s" % other
		FerryLine.Stage.THERE:
			return "stoi w porcie osady %s" % other
		FerryLine.Stage.BACK:
			return "wraca z osady %s" % other
		FerryLine.Stage.GONE:
			return "odpływa do osady %s" % other
	if boat.phase == Boat.Phase.SAIL:
		return "wpływa do portu"
	if line.group:
		return "zabiera rodziny na pokład"
	if line.ending:
		return "kończy rejsy i wyładowuje resztę"
	if sim.fleet.voyage.foot(boat) < 0:
		return UiTheme.colored("czeka na wolny pomost", UiTheme.RED)
	if line.unloading:
		return "wyładowuje towary (zostało %d)" % sim.fleet.trade.loads(boat)
	if line.guest:
		return "przypłynął z osady %s i ładuje towary na drogę" % other
	if not line.open:
		return UiTheme.colored("czeka: w osadzie %s nie ma wolnego pomostu" % other, UiTheme.RED)
	return "ładuje towary: %d z %d. Cel: %s" % [sim.fleet.trade.loads(boat), Ferries._sum(line.load), other]
