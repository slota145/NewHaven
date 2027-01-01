class_name PopulationPanel
extends PanelContainer
## The settlement's people (key P or the "Ludność" button): numbers, every family with its members and home,
## and the latest lines of the chronicle. Doubles as the M5 debug panel for the population.

const WIDTH := 450.0

var _sim: Simulation
var _title: Label
var _summary: RichTextLabel
var _text: RichTextLabel
var _scroll: ScrollContainer
var _tabs: Array[Button] = []
## 0 = families, 1 = the chronicle.
var _tab := 0
var _timer := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	offset_left = UiTheme.side_margin(get_viewport())
	offset_top = TimeBar.HEIGHT + 14
	offset_bottom = -98
	add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(20, 18)))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	add_child(stack)
	var head := HBoxContainer.new()
	stack.add_child(head)
	_title = UiTheme.title("", 30)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(UiTheme.seal_close(hide))
	_summary = UiTheme.lines(WIDTH, 17)
	stack.add_child(_summary)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	stack.add_child(row)
	for name_: String in ["Rodziny", "Kronika"]:
		var i := _tabs.size()
		var b := UiTheme.badge(UiTheme.TAB, 46, "", name_)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_pressed = i == 0
		b.pressed.connect(func() -> void: show_tab(i))
		row.add_child(b)
		_tabs.append(b)
	_scroll = UiTheme.list()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_scroll)
	_text = UiTheme.lines(WIDTH, 17)
	_text.add_theme_constant_override("line_separation", 5)
	_scroll.add_child(_text)
	visible = false


func show_tab(i: int) -> void:
	_tab = i
	for k: int in _tabs.size():
		_tabs[k].set_pressed_no_signal(k == i)
	_scroll.scroll_vertical = 0
	_refresh()


func toggle() -> void:
	visible = not visible
	_timer = 0.0


func _process(delta: float) -> void:
	if not visible or _sim == null:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	_refresh()


func _refresh() -> void:
	var pop := _sim.population
	var places := pop.places()
	_title.text = _sim.setup.settlement_name
	var summary := ("Mieszkańcy: %d  (dorośli %d, dzieci %d, starsi %d)\nPracują: %d · wolne ręce: %d · nieobsadzone miejsca pracy: %d\n"
		+ "Rodziny: %d, w obozie: %d\n"
		+ "Jedzenie: %s\n"
		+ "Mieszkania wolne: %d z %d · miejsca zajęte: %d z %d") % [
		pop.count(), pop.count(Citizen.Stage.ADULT), pop.count(Citizen.Stage.CHILD), pop.count(Citizen.Stage.ELDER),
		_sim.workforce.hands() - _sim.workforce.unemployed(), _sim.workforce.unemployed(), _sim.workforce.vacancies(),
		pop.households.size(), pop.homeless().size(), _food_text(), pop.free_dwellings().size(), pop.dwellings.size(),
		places.x, places.y]
	var shod := _sim.shoes.count()
	if _sim.shoes.first_told:
		summary += "\nW dobrych butach: %d z %d dorosłych" % [shod.x, shod.y]
	var warm := _sim.coats.count()
	if _sim.coats.first_told or (_sim.coats.winter() and not _sim.coats.old_cloaks()):
		summary += (" · w" if _sim.shoes.first_told else "\nW") + " kożuchach: %d z %d" % [warm.x, warm.y]
	var merry := _sim.tavern.count_rested()
	if merry:
		summary += "\nWypoczęci, wygrzani albo świeżo umyci: %d (trochę szybciej chodzą i pracują)" % merry
	_write(_summary, summary)
	var lines: PackedStringArray = []
	if _tab == 0:
		for id: int in pop.households:
			var h: Household = pop.households[id]
			lines.append("%s %s" % [UiTheme.inline("symbols/" + ("house" if h.dwelling_id else "moon"), 22), family_text(_sim, h)])
		var old := _sim.garrison.veteran.here()
		if old:
			lines.append("%s %s — %s (donżon)" % [UiTheme.inline("symbols/people", 22), old.full_name(), KingsVeteran.title(old.female)])
	else:
		for entry: Dictionary in _sim.chronicle.latest(40):
			lines.append("%s %s" % [UiTheme.inline("symbols/" + ChronicleText.symbol(str(entry.get("k", ""))), 22),
				UiTheme.plain(ChronicleText.dated(entry, _sim.calendar))])
	_write(_text, "\n".join(lines))


static func _write(label: RichTextLabel, text: String) -> void:
	if label.text != text:
		label.text = text


## "zjadają 8 dziennie, zapas na 5 dni" and how many families are hungry.
func _food_text() -> String:
	var text := "zjadają %s dziennie, zapas na %d dni" % [String.num(_sim.food.daily_need(), 1).trim_suffix(".0").replace(".", ","),
		floori(minf(_sim.food.days_left(), 9999.0))]
	var hungry := _sim.food.hungry_families()
	var need := _sim.food.daily_need()
	var grain := _sim.food.grain_reserve()
	if grain and need > 0.0:
		text += " · zboże i mąka na kolejne %d dni" % floori(grain / need)
	var harvest := _sim.farming.days_to_harvest()
	if harvest >= 0:
		text += " · żniwa %s" % ("trwają" if harvest == 0 else "jutro" if harvest == 1 else "za %d dni" % harvest)
	return text + (" · głodne rodziny: %d" % hungry if hungry else "")


## "Rodzina Kowal (dom) — Jan, Marta; dzieci: Zosia (3 dni), Piotr (dorosły)".
static func family_text(sim: Simulation, h: Household) -> String:
	var pop := sim.population
	var where := "obóz"
	if h.dwelling_id:
		var w: Dwelling = pop.dwellings[h.dwelling_id]
		var b: Building = sim.buildings.buildings.get(w.building_id)
		var def: BuildingDef = sim.building_defs.get(b.def_id) if b else null
		where = "%s, %d/%d miejsc" % [def.display_name if def else "dom", h.size(), w.capacity]
	var adults: PackedStringArray = []
	for id: int in [h.man_id, h.woman_id]:
		if id:
			adults.append(_person(sim, pop.citizens[id], false))
	var kids: PackedStringArray = []
	for id: int in h.children:
		kids.append(_person(sim, pop.citizens[id], true))
	var text := "Rodzina %s (%s) — %s" % [h.family_name, where, ", ".join(adults)]
	if not kids.is_empty():
		text += "; dzieci: " + ", ".join(kids)
	return text


static func _person(sim: Simulation, c: Citizen, as_child: bool) -> String:
	var who := c.given_name
	if c.maiden_name != "" and not as_child:
		who += " z d. " + c.maiden_name
	if c.stage == Citizen.Stage.CHILD:
		var left := sim.balance.childhood_days - c.age_days(sim.tick)
		return "%s (%s, dorośnie za %d dni)" % [who, "dziewczynka" if c.female else "chłopiec", ceili(left)]
	var about: PackedStringArray = []
	if c.stage == Citizen.Stage.ELDER:
		about.append("starsza" if c.female else "starszy")
	elif as_child:
		about.append("dorosła" if c.female else "dorosły")
	var work: Building = sim.buildings.buildings.get(c.workplace_id)
	if work:
		var def: BuildingDef = sim.building_defs[work.def_id]
		about.append(def.job_female if c.female else def.job_male)
	elif sim.garrison.has(c):
		about.append(Garrison.title(sim.garrison.rank_of(c), c.female))
	else:
		about.append("bez pracy")
	return "%s (%s)" % [who, ", ".join(about)]
