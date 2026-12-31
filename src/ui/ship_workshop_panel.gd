class_name ShipWorkshopPanel
extends PanelContainer
## The ship workshop: every ship of ours on a stand that can be turned, and what it can be adorned with. A tap only tries it on;
## "Wystrój" orders all of it. Only looks (ShipDress), so nothing here says better or worse.

const VIEW := Vector2(530, 476)
const SIDE := 530.0
const CARD := Vector2(120, 104)
const COLUMNS := 4
const TABS: Dictionary[StringName, String] = {&"paint": "Kadłub", &"sails": "Żagle", &"figure": "Galion", &"lantern": "Latarnia", &"pennant": "Proporzec", &"carving": "Rufa"}
const NAMES: Dictionary[StringName, String] = {
	&"": "Ze stoczni",
	&"brown": "Brąz", &"navy": "Granat", &"black": "Czerń", &"green": "Zieleń", &"white": "Biel", &"teal": "Morski", &"plum": "Śliwka", &"honey": "Miód",
	&"cream": "Kremowe", &"blue_stripes": "Błękitne pasy", &"teal_stripes": "Morskie pasy", &"sun": "Słońce", &"ship": "Okręt", &"anchor": "Kotwica", &"chess": "Szachownica", &"patches": "Łaty",
	&"gull": "Mewa", &"mermaid": "Syrena", &"lion": "Lew", &"dolphin": "Delfin", &"seahorse": "Konik", &"bear": "Miś", &"herring": "Śledź", &"unicorn": "Jednorożec",
	&"governor": "Gubernator", &"spoon": "Łyżka",
	&"iron": "Żelazna", &"brass": "Mosiężna", &"slim": "Smukła", &"round": "Pękata", &"harbour": "Portowa", &"palace": "Pałacowa",
	&"band": "Granatowy", &"cream_tail": "Kremowy", &"wedge": "Morski klin", &"fringe": "Z frędzlami", &"tails": "Trzy ogony", &"chess_tail": "Szachownica",
	&"sun_board": "Słońce", &"ship_board": "Okręt", &"horses_board": "Dwa koniki", &"scrolls": "Muszla"}

signal boat_wanted(id: int)

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
## The ship on the stand, and how it would look.
var boat_id := 0
var trying: Dictionary[StringName, StringName] = {}
var _slot: StringName = &"paint"
var _stand := ShipStand.new()
var _name: Label
var _tabs: Dictionary[StringName, Button] = {}
var _cards := GridContainer.new()
var _text: RichTextLabel
var _order: Button
var _back: Button
var _arrows: Array[Button] = []
var _state := ""


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(22, 16)))
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = TimeBar.HEIGHT + 12.0
	offset_bottom = offset_top
	offset_left = 0.0
	offset_right = 0.0
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	add_child(stack)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	stack.add_child(head)
	head.add_child(UiTheme.title("Warsztat okręciarza", 28))
	var free := Control.new()
	free.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(free)
	for by: int in [-1, 1]:
		var arrow := UiStyle.button("‹" if by < 0 else "›", Vector2(56, 48), 26)
		arrow.tooltip_text = "Następny statek" if by > 0 else "Poprzedni statek"
		arrow.pressed.connect(_other.bind(by))
		_arrows.append(arrow)
		head.add_child(arrow)
		if by < 0:
			_name = UiTheme.title("", 24)
			_name.custom_minimum_size = Vector2(330, 0)
			_name.clip_text = true
			_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(_name)
	head.add_child(UiTheme.seal_close(hide))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	stack.add_child(body)
	_stand.custom_minimum_size = VIEW
	_stand.tooltip_text = "Przesuń palcem, żeby obrócić"
	body.add_child(_stand)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = SIDE
	side.add_theme_constant_override("separation", 6)
	body.add_child(side)
	var tabs := GridContainer.new()
	tabs.columns = 3
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 4)
	side.add_child(tabs)
	for slot: StringName in ShipDress.SLOTS:
		var tab := UiStyle.button(TABS[slot], Vector2((SIDE - 12.0) / 3.0, 48), 18)
		tab.toggle_mode = true
		tab.pressed.connect(show_slot.bind(slot))
		tabs.add_child(tab)
		_tabs[slot] = tab
	_cards.columns = COLUMNS
	_cards.add_theme_constant_override("h_separation", 6)
	_cards.add_theme_constant_override("v_separation", 5)
	_cards.custom_minimum_size.y = CARD.y * 2 + 5
	side.add_child(_cards)
	var room := Control.new()
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(room)
	_text = UiTheme.lines(SIDE, 17)
	side.add_child(_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	side.add_child(row)
	_back = UiStyle.button("Cofnij", Vector2(130, 52), 19)
	_back.pressed.connect(func() -> void:
		trying = _sim.fleet.boats[boat_id].wish.duplicate()
		_try())
	row.add_child(_back)
	_order = UiStyle.button("Wystrój okręt!", Vector2(0, 52), 20)
	_order.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_order.pressed.connect(func() -> void: _sim.submit(DressShipCommand.new(boat_id, trying)))
	row.add_child(_order)
	visible = false


static func ships(sim: Simulation) -> Array[Boat]:
	var out: Array[Boat] = []
	for boat: Boat in sim.fleet.boats.values():
		if sim.dressing.may(boat):
			out.append(boat)
	return out


## 0 = the first ship, or the one that was shown last.
func open(id := 0) -> void:
	var all := ships(_sim)
	if all.is_empty():
		return
	if id == 0 and _sim.fleet.boats.has(boat_id):
		id = boat_id
	if not all.any(func(b: Boat) -> bool: return b.id == id):
		id = all[0].id
	show()
	_choose(id)


func _choose(id: int) -> void:
	boat_id = id
	trying = (_sim.fleet.boats[id] as Boat).wish.duplicate()
	_try()
	_stand.look_at_slot(_slot, true)


func _other(by: int) -> void:
	var all := ships(_sim)
	for i: int in all.size():
		if all[i].id == boat_id:
			_choose(all[posmod(i + by, all.size())].id)
			return


func show_slot(slot: StringName) -> void:
	_slot = slot
	_stand.look_at_slot(slot)
	_try()


func pick(option: StringName) -> void:
	if option == &"":
		trying.erase(_slot)
	else:
		trying[_slot] = option
	_try()


func _try() -> void:
	_state = ""
	_stand.show_ship(_sim.fleet.boats[boat_id], trying)
	_refresh()


func _process(_delta: float) -> void:
	if visible and _sim:
		if not _sim.dressing.may(_sim.fleet.boats.get(boat_id)):
			hide()  # it is gone
			return
		_refresh()


func _refresh() -> void:
	var boat: Boat = _sim.fleet.boats[boat_id]
	var pay := _sim.dressing.to_pay(boat, trying)
	var changed := not ShipDress.changes(boat.wish, trying).is_empty()
	var has := pay.keys().all(func(good: StringName) -> bool: return _sim.stockpile.amount(good) >= pay[good])
	var work: Array = _sim.dressing.at_work(boat_id, _sim.tick)
	var state := "%s %s %s %s %s %s %s %s" % [boat_id, _slot, trying, boat.wish, boat.dress, has, work[0], _sim.dressing.ship]
	if state == _state:
		return
	_state = state
	_name.text = "„%s”" % boat.name
	for arrow: Button in _arrows:
		arrow.visible = ships(_sim).size() > 1
	for slot: StringName in _tabs:
		_tabs[slot].set_pressed_no_signal(slot == _slot)
	for old: Node in _cards.get_children():
		_cards.remove_child(old)
		old.queue_free()
	var small := (ShipDress.OPTIONS[_slot] as Array).size() > 7
	_cards.columns = 6 if small and _slot == &"figure" else 5 if small else COLUMNS
	for option: StringName in [&""] + ShipDress.OPTIONS[_slot]:
		_cards.add_child(_card(option))
	_order.disabled = not changed or not has
	_back.disabled = not changed
	_text.text = _words(boat, pay, changed, has)


func _words(boat: Boat, pay: Dictionary[StringName, int], changed: bool, has: bool) -> String:
	if changed:
		var takes: Dictionary[StringName, int] = {}
		var back: Dictionary[StringName, int] = {}
		for good: StringName in pay:
			(takes if pay[good] > 0 else back)[good] = absi(pay[good])
		var out: PackedStringArray = []
		if not takes.is_empty():
			out.append("Koszt: " + UiStyle.goods_text(takes, _goods))
		if not back.is_empty():
			out.append("Wróci do magazynu: " + UiStyle.goods_text(back, _goods))
		if out.is_empty():
			out.append("To nic nie kosztuje.")
		return "\n".join(out) + ("" if has else "\n" + UiTheme.colored("Na razie brakuje złota albo towarów.", Color("#9a3b22")))
	if not ShipDress.changes(boat.dress, boat.wish).is_empty():
		if _sim.dressing.ship == boat.id:
			return "Marynarze właśnie stroją okręt. Zajrzyj na nabrzeże!" if _sim.dressing.since else "Marynarze niosą farby na nabrzeże."
		return "Zamówione i zapłacone. Załoga zabierze się za to za dnia, przy pomoście."
	if boat.blue_sails and _slot == &"sails":
		return "Błękitne płótno zostaje pod słońcem, okrętem i kotwicą. Inne wzory je zakryją, ale zawsze można wrócić."
	return "Dotknij, żeby przymierzyć. Każdą ozdobę kupujesz raz, a okręt pływa tak samo dobrze w każdym stroju."


func _card(option: StringName) -> Button:
	var b := Button.new()
	b.theme_type_variation = UiTheme.CARD
	var size := Vector2((SIDE - 6.0 * (_cards.columns - 1)) / _cards.columns, CARD.y)
	b.custom_minimum_size = size
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.set_pressed_no_signal(trying.get(_slot, &"") == option)
	var locked := not _sim.dressing.unlocked(option)
	b.tooltip_text = "Zdobycz: wygraj dla króla bitwę z Bractwem Kruka" if locked else NAMES[option]
	b.pressed.connect(func() -> void:
		UiSound.tap()
		if locked:
			_state = ""
			_refresh()
			_text.text = "Złota Łyżka to zdobycz: dostaniesz ją po pierwszej wygranej bitwie z Bractwem Kruka."
		else:
			pick(option))
	var picture := swatch(_slot, option)
	picture.size = Vector2(minf(size.x - 16.0, 66.0), 54)
	picture.position = Vector2((size.x - picture.size.x) * 0.5, 9)
	picture.modulate = Color(0.25, 0.22, 0.2, 0.6) if locked else Color.WHITE
	b.add_child(picture)
	var word := UiTheme.ink("Zdobycz" if locked else NAMES[option], 14 if _cards.columns < 6 else 13)
	word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	word.custom_minimum_size.x = size.x - 10
	word.position = Vector2(5, 63)
	word.size = Vector2(size.x - 10, 34)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	word.add_theme_constant_override("line_spacing", -4)
	b.add_child(word)
	return b


## A picture of what can be chosen: the three colours of a hull, a piece of a sail, or the thing itself.
static func swatch(slot: StringName, option: StringName) -> Control:
	if option == &"":
		return UiTheme.picture(UiTheme.symbol("hammer"), 10)
	if slot == &"paint":
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 0)
		for part: Array in [[0, 3.0], [2, 1.0], [1, 3.0], [2, 1.0], [0, 3.0]]:
			var c := ColorRect.new()
			c.color = ShipPaint.PAINTS[option][part[0]]
			c.size_flags_vertical = Control.SIZE_EXPAND_FILL
			c.size_flags_stretch_ratio = part[1]
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(c)
		return box
	if slot == &"sails":
		var cloth := ColorRect.new()
		cloth.color = ShipPaint.CREAM
		cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if option != &"cream":
			var drawn := UiTheme.picture(ShipPaint.picture(option), 10)
			drawn.set_anchors_preset(Control.PRESET_FULL_RECT)
			if option not in [&"sun", &"ship", &"anchor"]:
				drawn.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			cloth.add_child(drawn)
		var yard := ColorRect.new()
		yard.color = Color("#6b4527")
		yard.mouse_filter = Control.MOUSE_FILTER_IGNORE
		yard.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		yard.offset_bottom = 6.0
		cloth.add_child(yard)
		return cloth
	return UiTheme.picture(UiTheme.icon("dress_%s" % option), 10)
