class_name LettersPanel
extends PanelContainer
## The board with letters from the Old Continent: three places side by side. A sealed letter is opened with a tap; then
## one sees who writes, what they ask for and what they give. Accepted letters show how much has already sailed.

const WRITERS: Dictionary[StringName, Array] = {
	# name, the sign on the seal
	&"king": ["Król Bogumił", "crown"],
	&"cook": ["Kucharz Walenty", "ladle"],
	&"aunt": ["Ciotka Eulalia", "heart"],
	&"captain": ["Kapitan Roch", "ship"],
	&"merchant": ["Kupcowa Rozalia", "sun"],
	&"builder": ["Mistrz Gotfryd", "sun"],
	&"scholar": ["Uczony Anzelm", "sun"],
	&"admiral": ["Admirał Hektor", "ship"],
}
const PLACE := Vector2(352, 474)
const INSIDE := 306.0

signal book_pressed

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _gold: Label
var _places: Array[Control] = []
var _shown: Array[String] = []
## The letter whose "put aside" was tapped once; a second tap means it.
var _sure := 0


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.wood())
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = TimeBar.HEIGHT + 14.0
	offset_bottom = offset_top
	offset_left = 0.0
	offset_right = 0.0
	var m := UiStyle.margin(VBoxContainer.new(), 8)
	add_child(m)
	var stack := m.get_child(0) as VBoxContainer
	stack.add_theme_constant_override("separation", 8)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	stack.add_child(head)
	head.add_child(UiTheme.picture(UiTheme.symbol("letter_new"), 46))
	var title := UiTheme.title("Listy ze Starego Kontynentu", 30)
	title.add_theme_color_override("font_color", UiTheme.CREAM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var book := UiStyle.button("Księga Przywilejów", Vector2(0, 46), 18)
	book.icon = UiTheme.symbol("book")
	book.add_theme_constant_override("icon_max_width", 28)
	book.pressed.connect(book_pressed.emit)
	head.add_child(book)
	head.add_child(UiTheme.picture(UiTheme.symbol("gold"), 38))
	_gold = UiStyle.label("0", 24)
	_gold.tooltip_text = "Złoto osady"
	head.add_child(_gold)
	var gap := Control.new()
	gap.custom_minimum_size.x = 14
	head.add_child(gap)
	head.add_child(UiTheme.seal_close(hide))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	stack.add_child(row)
	for i: int in Letters.MOST:
		var place := Control.new()
		place.custom_minimum_size = PLACE
		row.add_child(place)
		_places.append(place)
		_shown.append("-")
	visible = false


func toggle() -> void:
	visible = not visible
	_sure = 0
	if visible:
		_refresh()


func _process(_delta: float) -> void:
	if visible and _sim:
		_refresh()


func _refresh() -> void:
	_gold.text = str(_sim.stockpile.amount(Letters.GOLD))
	for i: int in _places.size():
		var l: Letter = _sim.letters.list[i] if i < _sim.letters.list.size() else null
		var state := _state(l)
		if state == _shown[i]:
			continue
		_shown[i] = state
		for old: Node in _places[i].get_children():
			_places[i].remove_child(old)
			old.queue_free()
		# only the first free place shows the latest answer
		var card := _empty(i == _sim.letters.list.size()) if l == null else _sealed(l) if l.state == Letter.State.SEALED else _letter(l)
		_places[i].add_child(card)
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Everything a card shows, to know when to make it again.
func _state(l: Letter) -> String:
	if l == null:
		return "none %s %d %s" % [_sim.letters.thanked, _sim.letters.list.size(), mail_text(_sim)]
	var s := "%d %d %s %s" % [l.id, l.state, l.sent, _sure == l.id]
	for good: StringName in l.wants:
		s += " %d" % (_sim.letters.waiting(l, good) if l.state == Letter.State.ACCEPTED else int(_sim.stockpile.amount(good) >= l.wants[good]))
	return s + _hint(l)


func _empty(first: bool) -> Control:
	var p := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.16, 0.09, 0.05, 0.35)
	back.set_corner_radius_all(8)
	back.set_content_margin_all(30)
	p.add_theme_stylebox_override("panel", back)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 18)
	p.add_child(stack)
	var lines: Array[String] = ["Tu jest miejsce na następny list. " + ("Przywiezie go statek." if mail_text(_sim) == "" else mail_text(_sim))]
	if first and thanks(_sim) != "":
		# the latest answer stays on the board until a new letter comes
		var picture := UiTheme.picture(load(UiTheme.PATH + "letters/opened.png"), 200)
		picture.custom_minimum_size.y = 134
		stack.add_child(picture)
		lines.push_front(thanks(_sim))
	for i: int in lines.size():
		var text := UiTheme.ink(lines[i], 20 if i == 0 else 17)
		text.add_theme_color_override("font_color", Color(UiTheme.CREAM, 1.0 if lines.size() > 1 and i == 0 else 0.75))
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(text)
	return p


func _sealed(l: Letter) -> Control:
	var b := Button.new()
	b.theme_type_variation = UiTheme.FLAT
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void:
		UiSound.play(&"seal")
		_sim.submit(LetterCommand.new(l.id, LetterCommand.What.OPEN)))
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 14)
	b.add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var picture := UiTheme.picture(load(UiTheme.PATH + "letters/sealed.png"), 300)
	picture.custom_minimum_size.y = 210
	stack.add_child(picture)
	for line: Array in [[_writer(l)[0], 26], ["Dotknij, by złamać pieczęć", 18]]:
		var text := UiStyle.label(line[0], line[1])
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_theme_color_override("font_color", UiTheme.CREAM)
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(text)
	return b


func _letter(l: Letter) -> Control:
	var accepted := l.state == Letter.State.ACCEPTED
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box("letters/paper", 26, Vector2(22, 16)))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	p.add_child(stack)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	stack.add_child(head)
	head.add_child(UiTheme.picture(load(UiTheme.PATH + "letters/%s.png" % _def(l).writer), 84))
	var who := UiTheme.title(_writer(l)[0], 25)
	who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_FILL
	who.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(who)
	head.add_child(UiTheme.picture(load(UiTheme.PATH + "letters/seal_%s.png" % _writer(l)[1]), 54))
	var text := UiTheme.lines(INSIDE, 20 if _def(l).text.length() < 135 and l.wants.size() < 3 else 18 if _def(l).text.length() < 150 or l.wants.size() < 2 else 17)
	text.text = _def(l).text
	stack.add_child(text)
	var rest := Control.new()
	rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(rest)
	for good: StringName in l.wants:
		stack.add_child(_wish(l, good, accepted))
	var gifts := HBoxContainer.new()
	gifts.add_theme_constant_override("separation", 6)
	stack.add_child(gifts)
	gifts.add_child(_soft("W nagrodę:"))
	for good: StringName in l.reward:
		gifts.add_child(UiTheme.picture(UiTheme.icon("good_" + good), 30))
		gifts.add_child(UiTheme.ink(str(l.reward[good]), 20))
	if l.families:
		gifts.add_child(UiTheme.picture(UiTheme.symbol("people"), 30))
		gifts.add_child(UiTheme.ink("rodzina" if l.families == 1 else "%d rodziny" % l.families, 18))
	if accepted:
		var hint := _soft(_hint(l), 16)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size.x = INSIDE
		stack.add_child(hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	stack.add_child(row)
	if not accepted:
		var yes := UiStyle.button("Przyjmij", Vector2(0, 50), 20)
		yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state: String in ["normal", "hover"]:
			yes.add_theme_stylebox_override(state, UiTheme.box("button_gold", 14, Vector2(14, 6)))
		yes.pressed.connect(func() -> void: _sim.submit(LetterCommand.new(l.id, LetterCommand.What.ACCEPT)))
		row.add_child(yes)
	var no := UiStyle.button("Na pewno?" if _sure == l.id else "Zrezygnuj" if accepted else "Odłóż", Vector2(0, 50), 20)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.tooltip_text = "Co już popłynęło, nie wróci. Reszta wróci z nabrzeża do magazynu." if accepted else "Bez obrazy. Kiedyś przyjdzie następny list."
	no.pressed.connect(func() -> void:
		if accepted and _sure != l.id:
			_sure = l.id
		else:
			_sure = 0
			_sim.submit(LetterCommand.new(l.id, LetterCommand.What.DROP)))
	row.add_child(no)
	return p


## A good that is asked for: all of it, or how much has sailed and how much lies on the quay.
func _wish(l: Letter, good: StringName, accepted: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiTheme.picture(UiTheme.icon("good_" + good), 34))
	var def: GoodDef = _goods.get(good)
	var text := UiTheme.ink("%s %d" % [def.display_name if def else String(good), l.wants[good]], 20)
	row.add_child(text)
	if not accepted:
		var have := _sim.stockpile.amount(good) >= l.wants[good]
		var note := _soft("mamy tyle" if have else "jeszcze nie mamy tyle", 16)
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(note)
		return row
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = l.wants[good]
	bar.value = l.sent.get(good, 0) + _sim.letters.waiting(l, good)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	row.add_child(UiTheme.ink("%d/%d" % [roundi(bar.value), l.wants[good]], 18))
	return row


## What an accepted letter waits for, in one sentence.
func _hint(l: Letter) -> String:
	return waiting_for(_sim, l) if l.state == Letter.State.ACCEPTED else ""


## The same for a privilege of the book.
static func waiting_for(sim: Simulation, l: Letter) -> String:
	var letters := sim.letters
	if sim.harbour.berth() == null:
		return "Najpierw port z miejscem dla statku."
	var ready := true
	for good: StringName in l.wants:
		var left := l.missing(good) - letters.waiting(l, good)
		if left > 0:
			ready = false
			if letters.spare(good) == 0 and sim.stockpile.amount(good) > 0:
				return "Jedzenie na %d dni zostaje w osadzie." % Letters.KEEP_FOOD_DAYS
	if sim.harbour.moored() and not letters.loading.is_empty() and letters.loading["letter"] == l.id:
		return "Marynarze noszą ładunek na statek."
	if ready:
		return "Gotowe! Marynarze zaraz to zabiorą." if sim.harbour.moored() else "Gotowe na nabrzeżu, czeka na statek."
	return "Tragarze noszą towar na nabrzeże, zabiera go statek."


static func _soft(text: String, font_size := 18) -> Label:
	var l := UiTheme.ink(text, font_size)
	l.add_theme_color_override("font_color", UiTheme.SOFT_INK)
	l.size_flags_vertical = Control.SIZE_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _def(l: Letter) -> LetterDef:
	return _sim.letter_defs[l.def_id]


func _writer(l: Letter) -> Array:
	return WRITERS.get(_def(l).writer, ["Ktoś", "sun"])


## What our mail ship is doing ("" = there is none).
static func mail_text(sim: Simulation) -> String:
	var ships := sim.fleet.mail.ships()
	if ships.is_empty():
		return ""
	# the one that brings something first
	ships.sort_custom(func(a: Boat, b: Boat) -> bool: return a.mail > b.mail or a.mail == b.mail and a.phase > b.phase)
	var boat := ships[0]
	var doing := ""
	var survey := sim.explorers.of_ship(boat.id)
	match boat.phase if survey == null else -1:
		-1:
			doing = TradePanel.survey_text(sim, survey) + ". Poczta poczeka."
		Boat.Phase.SLIDE, Boat.Phase.REST:
			doing = "właśnie zeszła na wodę."
		Boat.Phase.VOYAGE:
			doing = "płynie po pocztę."
		Boat.Phase.AWAY:
			doing = "odbiera pocztę. Wróci %s." % PortPanel.days_text(sim, maxi(boat.back_tick, sim.tick))
		Boat.Phase.HELM:
			doing = "pływa po zatoce. Gubernator sam stoi za kołem!"
		Boat.Phase.TO_YARD, Boat.Phase.HAUL:
			doing = "wchodzi na pochylnię stoczni."
		Boat.Phase.SAIL:
			doing = "wraca z listem!" if boat.mail else "płynie na swoje miejsce."
		_:
			if sim.fleet.voyage.foot(boat) < 0:
				doing = "stoi na kotwicy i czeka na wolny pomost, do którego da się dojść."
			elif sim.harbour.berth() == null:
				doing = "czeka, aż w porcie będzie miejsce dla dużego statku."
			elif sim.letters.list.size() >= Letters.MOST:
				doing = "czeka, aż na tablicy z listami zwolni się miejsce."
			else:
				doing = "odpoczywa i niedługo popłynie po list."
	return "„%s” %s" % [boat.name, doing]


## The line for the button at the top ("" = no letters).
static func short_text(sim: Simulation) -> String:
	var sealed := 0
	for l: Letter in sim.letters.list:
		sealed += 1 if l.state == Letter.State.SEALED else 0
	if sealed:
		return "Nowy list! Otwórz" if sealed == 1 else "Nowe listy: %d. Otwórz" % sealed
	return "Listy z kontynentu: %d" % sim.letters.list.size() if not sim.letters.list.is_empty() else ""


## What the writer answers, for the message on the screen.
static func thanks(sim: Simulation) -> String:
	var def: LetterDef = sim.letter_defs.get(sim.letters.thanked)
	return "%s: „%s”" % [WRITERS[def.writer][0], def.thanks] if def and WRITERS.has(def.writer) else ""
