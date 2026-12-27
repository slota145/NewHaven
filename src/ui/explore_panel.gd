class_name ExplorePanel
extends PanelContainer
## Exploring from the map: who is to look behind the mist at the place the player has tapped, how the ones on their way are
## doing, and what a place that was found is to be called. At the bottom of the map; the name goes above the keyboard.

const WIDTH := 800.0
const CARD := Vector2(188, 122)
## The picture and what is there.
const FOUND: Dictionary[StringName, Array] = {
	&"bay": ["Zatoka!", "Spokojna woda i ani jednego pomostu. To się da naprawić.", "ship"],
	&"island": ["Wyspa!", "Kawałek lądu, który postanowił mieszkać osobno.", "cog"],
	&"lake": ["Jezioro!", "Ryby patrzyły na nas z zaciekawieniem. My na nie też.", "whale"],
	&"mountain": ["Góry!", "Wysokie. Zwiadowcy mówią, że z dołu wyglądały na niższe.", "mountain_a"],
	&"site": ["Dobre miejsce na osadę!", "Zatoka, równa ziemia i miła okolica. Kartograf wbił tu pinezkę: na później, gdy zechcemy zbudować drugą osadę.", "pin_gold"],
	&"ruin": ["Stara wieża!", "Ktoś mieszkał tu dawno temu. Zostawił mury, bluszcz i jedną skrzynkę.", "ruin"],
	&"stones": ["Kamienny krąg!", "Nikt nie wie, kto go ustawił. Ani jak. Ani po co. Kamienie milczą.", "stones"],
	&"oak": ["Olbrzymi dąb!", "Pamięta czasy, gdy był żołędziem. Wokół rośnie mnóstwo młodych drzewek.", "oak"],
	&"spring": ["Gorące źródło!", "Zwiadowcy sprawdzili temperaturę. Bardzo dokładnie. Przez całe popołudnie.", "spring"],
	&"waterfall": ["Wodospad!", "Szumi tak głośno, że wszystkie uwagi zwiadowców brzmią: CO?", "waterfall"],
	&"wreck": ["Wrak na skałach!", "Załogi dawno nie ma, za to została skrzynia. Zabierze ją tylko statek.", "wreck"],
	&"whirlpool": ["Wielki wir!", "Omijamy szerokim łukiem. Kapitan mówi, że łuk mógłby być jeszcze szerszy.", "whirlpool"]}
const EMPTY: Dictionary[StringName, String] = {
	&"ruin": "Mury, bluszcz i widok na okolicę. Skrzynka stoi już u nas.",
	&"wreck": "Trzy skały i maszt. Skrzynię zabraliśmy, resztę zatrzymało morze."}

signal closed

enum Mode { NONE, SEND, PARTY, NAME }

var mode := Mode.NONE
var _sim: Simulation
var _map: ParchmentView
var _stack: VBoxContainer
var _target := Vector2.ZERO
var _party := 0
var _place := ""
var _name: LineEdit
var _shown := ""


func setup(sim: Simulation, map: ParchmentView) -> void:
	_sim = sim
	_map = map
	map.asked.connect(ask)
	map.party_tapped.connect(show_party)
	map.sight_tapped.connect(show_place)
	map.turned.connect(func(on: bool) -> void:
		if not on:
			close())


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(20, 14)))
	_stack = VBoxContainer.new()
	_stack.add_theme_constant_override("separation", 8)
	add_child(_stack)
	visible = false


func ask(place: Vector2) -> void:
	mode = Mode.SEND
	_target = place
	_map.aim = place
	_open()


func show_party(id: int) -> void:
	mode = Mode.PARTY
	_party = id
	_map.aim = Vector2.INF
	_open()


func show_place(id: String) -> void:
	mode = Mode.NAME
	_place = id
	_map.aim = Vector2.INF
	_open()


func close() -> void:
	mode = Mode.NONE
	_map.aim = Vector2.INF
	visible = false
	closed.emit()


func _open() -> void:
	_shown = ""
	visible = true
	_refresh()


func _process(_delta: float) -> void:
	if not visible or _sim == null:
		return
	_refresh()
	reset_size()
	var screen := get_viewport_rect().size
	var keys := DisplayServer.virtual_keyboard_get_height() if mode == Mode.NAME and is_instance_valid(_name) and _name.has_focus() else 0
	var free := screen.y * (1.0 - keys / float(maxi(DisplayServer.window_get_size().y, 1)))
	position = Vector2((screen.x - size.x) * 0.5, maxf(free - size.y - 10.0, 4.0))


func _refresh() -> void:
	var state := _state()
	if state == _shown:
		return
	_shown = state
	for old: Node in _stack.get_children():
		_stack.remove_child(old)
		old.queue_free()
	match mode:
		Mode.SEND:
			_build_send()
		Mode.PARTY:
			_build_party()
		Mode.NAME:
			_build_name()


## What the card depends on.
func _state() -> String:
	var ex := _sim.explorers
	match mode:
		Mode.SEND:
			var out := "%s %d" % [_target, _sim.food.stock()] + ex.trouble(0)
			for boat: Boat in ex.ships():
				out += "%d%s" % [boat.id, ex.trouble(boat.id)]
			return out
		Mode.PARTY:
			var e := ex.party(_party)
			return "none" if e == null else "%d %d %s %s %s" % [e.id, e.stage, e.called, e.finds, back_text(_sim, e)]
		Mode.NAME:
			return "name " + _place
	return ""


func _head(title: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_stack.add_child(row)
	var text := UiTheme.title(title, 25)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	row.add_child(UiTheme.seal_close(close))


func _build_send() -> void:
	var ex := _sim.explorers
	_head("Kogo tam wysyłamy?" if ex.is_known(_target) else "Co tam jest? Jeszcze nikt nie wie.")
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_stack.add_child(scroll)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	scroll.add_child(row)
	row.add_child(_choice(0, "scouts", "Zwiadowcy"))
	var ships := ex.ships()
	for boat: Boat in ships:
		row.add_child(_choice(boat.id, String(ParchmentView.SHIPS.get(boat.kind, "cog")), "„%s”" % boat.name))
	scroll.custom_minimum_size = Vector2(minf(maxi(ships.size() + 1, 2) * (CARD.x + 10.0), WIDTH), CARD.y + 8.0)
	if ships.is_empty():
		var hint := UiTheme.lines(CARD.x * 1.6, 17)
		hint.text = "Morzem popłynie każdy nasz statek oprócz kutra. On pilnuje śledzi."
		hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(hint)
		scroll.custom_minimum_size.x = CARD.x * 2.6 + 20.0


func _choice(boat_id: int, picture: String, title: String) -> Button:
	var ex := _sim.explorers
	var b := Button.new()
	b.theme_type_variation = UiTheme.CARD
	b.custom_minimum_size = CARD
	b.focus_mode = Control.FOCUS_NONE
	var why := ex.trouble(boat_id)
	var food := ex.food_for(boat_id, _target)
	if why == "" and _sim.food.stock() < food:
		why = "Za mało jedzenia na drogę"
	b.disabled = why != ""
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	b.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	var image := UiTheme.picture(UiTheme.map_part(picture), 52)
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	box.add_child(image)
	var text := UiTheme.ink(title, 18)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(text)
	var small := UiTheme.ink("ok. %s, prowiant: %d" % [days_text(ex.days(boat_id, _target)), food] if why == "" else why, 15)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	small.add_theme_color_override("font_color", UiTheme.SOFT_INK if why == "" else UiTheme.RED)
	box.add_child(small)
	box.modulate.a = 1.0 if why == "" else 0.7
	b.pressed.connect(func() -> void:
		UiSound.tap()
		_sim.submit(ExploreCommand.new(boat_id, _target))
		close())
	return b


static func days_text(n: int) -> String:
	return "1 dzień" if n == 1 else "%d dni" % n


func _build_party() -> void:
	var ex := _sim.explorers
	var e := ex.party(_party)
	if e == null:
		close.call_deferred()
		return
	var boat: Boat = _sim.fleet.boats.get(e.boat_id)
	_head("Zwiadowcy" if boat == null else "„%s” na wyprawie" % boat.name)
	var text := UiTheme.lines(460.0, 18)
	text.text = UiTheme.plain(party_text(_sim, e))
	_stack.add_child(text)
	if e.stage < Expedition.Stage.BACK and not e.called:
		var back := UiStyle.button("Zawróć" if e.stage >= Expedition.Stage.LEAVE else "Odwołaj wyprawę", Vector2(190, 48), 19)
		back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		back.pressed.connect(func() -> void: _sim.submit(ExploreCommand.new(e.boat_id, e.target, e.id)))
		_stack.add_child(back)


static func party_text(sim: Simulation, e: Expedition) -> String:
	var names: PackedStringArray = []
	for id: int in e.people:
		var c: Citizen = sim.population.citizens.get(id)
		if c:
			names.append(c.given_name)
	var who := " i ".join(names)
	var out := ""
	match e.stage:
		Expedition.Stage.WAIT:
			out = "Wyruszą rano, gdy dwie osoby będą miały wolne ręce."
		Expedition.Stage.GATHER:
			out = "%s idą po prowiant." % who
		Expedition.Stage.PACK:
			out = "%s pakują plecaki. Trwa spór, czy brać drugi koc." % who
		Expedition.Stage.LOAD:
			out = "Tragarze wnoszą prowiant: %d z %d. Statek wypłynie za dnia." % [mini(sim.explorers.meals(sim.fleet.boats[e.boat_id]), e.food), e.food]
		Expedition.Stage.LEAVE:
			out = "%s idą na skraj krainy." % who if e.on_foot() else "Statek płynie za horyzont."
		Expedition.Stage.OUT:
			out = ("%s idą w nieznane. W nocy śpią pod namiotem." % who if e.on_foot() else "Załoga patrzy przez lunetę i rysuje brzeg.") + " Wrócą %s." % back_text(sim, e)
		Expedition.Stage.BACK:
			out = "Wracają do domu, będą %s." % back_text(sim, e)
		Expedition.Stage.HOME:
			out = "Już prawie w domu!"
	if e.seen:
		out += " Odkrycia: %d." % e.seen
	if e.finds.get(Letters.GOLD, 0):
		out += " Niosą skrzynkę złota." if e.on_foot() else " Na pokładzie jest skrzynia złota."
	if e.finds.get(&"seedlings", 0):
		out += " Niosą sadzonki."
	return out


static func back_text(sim: Simulation, e: Expedition) -> String:
	if not e.far():
		return ""
	var pace := sim.explorers.pace(e.boat_id)
	var ticks := e.along / (pace * Explorers.HOMEWARD) if e.stage == Expedition.Stage.BACK else (e.length() - e.along) / pace + e.length() / (pace * Explorers.HOMEWARD)
	if e.on_foot():
		ticks *= GameCalendar.MINUTES_PER_DAY / float(Explorers.AWAKE_TO - Explorers.AWAKE_FROM)
	return PortPanel.days_text(sim, sim.tick + ceili(ticks))


func _build_name() -> void:
	var d := _sim.explorers.discovery(_place)
	if d == null:
		close.call_deferred()
		return
	var about := FOUND[d.kind]
	_head(about[0])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_stack.add_child(row)
	var image := UiTheme.picture(UiTheme.map_part(about[2]), 92)
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	row.add_child(image)
	var text := UiTheme.lines(400.0, 18)
	text.text = UiTheme.plain(EMPTY[d.kind] if EMPTY.has(d.kind) and not d.full else about[1])
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	_stack.add_child(line)
	_name = LineEdit.new()
	_name.text = d.name
	_name.max_length = ShipOrder.LONGEST_NAME
	_name.custom_minimum_size = Vector2(300, 50)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.add_theme_font_size_override("font_size", 19)
	_name.placeholder_text = "Nazwa na mapie"
	_name.text_submitted.connect(func(_t: String) -> void: _keep())
	line.add_child(_name)
	var other := UiStyle.button("Inna", Vector2(84, 50), 18)
	var roll := [0]
	other.pressed.connect(func() -> void:
		roll[0] += 1
		_name.text = _sim.explorers.suggestion(d.kind, roll[0] + _sim.explorers.found.size()))
	line.add_child(other)
	var keep := UiStyle.button("Zapisz na mapie", Vector2(170, 50), 18)
	keep.pressed.connect(_keep)
	line.add_child(keep)


func _keep() -> void:
	_sim.submit(NamePlaceCommand.new(_place, _name.text))
	close()


## For the row of news: something wants a name, or somebody is on the way ("" = nothing).
static func short_text(sim: Simulation) -> String:
	if sim.explorers.nameless():
		return "Nowe odkrycie! Nadaj nazwę"
	for e: Expedition in sim.explorers.parties:
		var boat: Boat = sim.fleet.boats.get(e.boat_id)
		return "Zwiadowcy: %s" % ("w drodze" if e.stage < Expedition.Stage.BACK else "wracają") if boat == null else "„%s” na wyprawie" % boat.name
	return ""
