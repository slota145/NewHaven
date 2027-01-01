class_name CommissionsPanel
extends PanelContainer
## The king's board: three things to do on the open sea, an easy, a middling and a hard one. At the helm of a warship one of
## them is chosen and the ship sails at once; from the quay it is only to be read.

## Somebody wants to do that one.
signal chosen(id: StringName, mates: Array[int])

const PLACE := Vector2(352, 376)
const INSIDE := 306.0
## So many ships sail along with the governor's at the most, and so many are there to choose from.
const MATES := 4
const OFFERED := 6
const LEVELS: Array[String] = ["Łatwe", "Średnie", "Trudne"]

var _sim: Simulation
## A warship of ours is out in the bay with the governor at its helm.
var _at_helm := false
var _places: Array[Control] = []
var _hint: Label
## The ships that could sail along, and which of them do.
var _fleet := HBoxContainer.new()
var _with: Array[int] = []
var _shown := ""


func setup(sim: Simulation) -> void:
	_sim = sim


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
	head.add_child(UiTheme.picture(load(UiTheme.PATH + "letters/king.png"), 54))
	var title := UiTheme.title("Zlecenia króla Bogumiła", 30)
	title.add_theme_color_override("font_color", UiTheme.CREAM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiTheme.seal_close(hide))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	stack.add_child(row)
	for i: int in Commissions.LEVELS:
		var place := Control.new()
		place.custom_minimum_size = PLACE
		row.add_child(place)
		_places.append(place)
	_fleet.add_theme_constant_override("separation", 8)
	_fleet.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(_fleet)
	_hint = UiStyle.label("", 18)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_hint)
	visible = false


func open(at_helm := false) -> void:
	_at_helm = at_helm
	_shown = ""
	_with.clear()
	if at_helm:
		for b: Boat in _sim.gunnery.mates().slice(0, MATES):
			_with.append(b.id)
	_refresh()
	show()


func _process(_delta: float) -> void:
	if visible and _sim:
		_refresh()


func _refresh() -> void:
	var ready := _at_helm and _sim.gunnery.may_go_out(_sim.governor.helm.boat())
	var mates := _sim.gunnery.mates().slice(0, OFFERED)
	if not ready:
		mates.clear()
	_with.assign(_with.filter(func(id: int) -> bool: return mates.any(func(b: Boat) -> bool: return b.id == id)))
	var state := "%s %s %s %s %s %s" % [_sim.gunnery.prize.no_room and _sim.gunnery.prize.owed(), _sim.commissions.list, _sim.commissions.wins, ready, _with, mates.map(func(b: Boat) -> int: return b.id)]
	if state == _shown:
		return
	_shown = state
	_hint.text = hint(_sim, _at_helm, ready, _with.size())
	_show_mates(mates)
	for i: int in _places.size():
		for old: Node in _places[i].get_children():
			_places[i].remove_child(old)
			old.queue_free()
		var def := _sim.commissions.def(_sim.commissions.list[i])
		if def == null:
			continue
		var card := _card(def, ready)
		_places[i].add_child(card)
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func hint(sim: Simulation, at_helm: bool, ready: bool, mates := 0) -> String:
	if sim.gunnery.prize.owed() and sim.gunnery.prize.no_room and not ready:
		return "Zdobyczny Kruk czeka na morzu! Potrzebuje wolnego miejsca przy wysokim nabrzeżu, na głębokiej wodzie."
	if ready and mates:
		return "Im większa flota, tym więcej Kruków przypłynie popatrzeć, a król dorzuci złota."
	if ready:
		return "Terminów brak, kar też. Dziury po bitwie załata załoga przy pomoście, a żaden okręt nie tonie."
	if at_helm:
		return "Teraz się nie da: na morze pływa się z prochem na pokładzie i nie w sztorm."
	if not sim.fleet.boats.values().any(func(b: Boat) -> bool: return Gunnery.armed(b) and not b.visitor):
		return "Potrzebny jest okręt wojenny: taki, któremu stocznia dała działa, albo kanonierka."
	return "Żeby popłynąć, wybierz się na spacer, wejdź na okręt wojenny i na wodzie dotknij „Na morze!”."


## A button for every ship that could come along; pressed = it does.
func _show_mates(mates: Array[Boat]) -> void:
	for old: Node in _fleet.get_children():
		_fleet.remove_child(old)
		old.queue_free()
	_fleet.visible = not mates.is_empty()
	if mates.is_empty():
		return
	var word := UiStyle.label("Płyną z Tobą:", 18)
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fleet.add_child(word)
	for b: Boat in mates:
		var on := b.id in _with
		var one := UiStyle.button(b.name, Vector2(clampf(900.0 / mates.size(), 140.0, 230.0), 50), 18)
		one.clip_text = true
		one.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		one.icon = UiTheme.symbol("ship")
		one.expand_icon = true
		one.add_theme_constant_override("icon_max_width", 30)
		if on:
			for state: String in ["normal", "hover"]:
				one.add_theme_stylebox_override(state, UiTheme.box("button_gold", 14, Vector2(14, 6)))
		else:
			one.modulate = Color(1, 1, 1, 0.62)
			one.disabled = _with.size() >= MATES
		one.pressed.connect(func() -> void:
			if on:
				_with.erase(b.id)
			else:
				_with.append(b.id))
		_fleet.add_child(one)


## Whom one meets there, and how many of them.
static func whom(def: CommissionDef, mates: int) -> String:
	var ships := Commissions.ships_of(def, mates)
	if ships.size() == 1:
		return "Okręt: „%s”" % ships[0]
	if ships.size() == 2:
		return "Dwa okręty: „%s”, „%s”" % [ships[0], ships[1]]
	return "Kruków: %d, prowadzi „%s”" % [ships.size(), ships[0]]


static func weather(def: CommissionDef) -> String:
	var words: Array[String] = []
	if def.sky != SeaSky.Kind.DAY:
		words.append(SeaSky.NAMES[def.sky])
	if def.rocks:
		words.append("skały" if words else "Skały")
	return "\n" + " i ".join(words) if words else ""


func _card(def: CommissionDef, ready: bool) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box("letters/paper", 26, Vector2(22, 16)))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	p.add_child(stack)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 2)
	stack.add_child(head)
	var how := UiTheme.ink(LEVELS[def.level - 1], 20)
	how.add_theme_color_override("font_color", UiTheme.SOFT_INK)
	how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(how)
	for i: int in Commissions.LEVELS:
		var sword := UiTheme.picture(UiTheme.symbol("sword"), 34)
		sword.modulate.a = 1.0 if i < def.level else 0.18
		head.add_child(sword)
	var name_ := UiTheme.title(def.title, 26)
	name_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(name_)
	var text := UiTheme.lines(INSIDE, 20)
	text.text = def.text
	stack.add_child(text)
	var rest := Control.new()
	rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(rest)
	var who := UiTheme.ink(whom(def, _with.size()) + weather(def), 17)
	who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	who.custom_minimum_size.x = INSIDE
	stack.add_child(who)
	var gifts := HBoxContainer.new()
	gifts.add_theme_constant_override("separation", 6)
	stack.add_child(gifts)
	var word := UiTheme.ink("W nagrodę:", 18)
	word.add_theme_color_override("font_color", UiTheme.SOFT_INK)
	gifts.add_child(word)
	gifts.add_child(UiTheme.picture(UiTheme.icon("good_gold"), 30))
	var more := " i okręt Kruka!" if def.level == Commissions.LEVELS and _sim.gunnery.prize.to_win() else " i bandera Kruka" if _sim.commissions.wins[def.level - 1] == 0 else ""
	gifts.add_child(UiTheme.ink("%d%s" % [Commissions.gold_of(def, _with.size()), more], 20))
	if _at_helm:
		var go := UiStyle.button("Płyniemy!", Vector2(0, 52), 21)
		for state: String in ["normal", "hover"]:
			go.add_theme_stylebox_override(state, UiTheme.box("button_gold", 14, Vector2(14, 6)))
		go.disabled = not ready
		go.pressed.connect(func() -> void:
			hide()
			chosen.emit(def.id, _with.duplicate()))
		stack.add_child(go)
	return p
