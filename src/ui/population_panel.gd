class_name PopulationPanel
extends PanelContainer
## The settlement's people (key P or the "Ludność" button): numbers, every family with its members and home,
## and the latest lines of the chronicle. Doubles as the M5 debug panel for the population.

var _sim: Simulation
var _title: Label
var _summary: Label
var _families: VBoxContainer
var _chronicle: Label
var _timer := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	offset_top = 110
	offset_bottom = -96
	custom_minimum_size = Vector2(460, 0)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	add_child(UiStyle.margin(stack, 12))
	var head := HBoxContainer.new()
	stack.add_child(head)
	_title = UiStyle.label("Ludność", 24)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var close := UiStyle.button("✕", Vector2(48, 44), 18)
	close.pressed.connect(func() -> void: visible = false)
	head.add_child(close)
	_summary = UiStyle.label("", 17)
	stack.add_child(_summary)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 2.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	_families = VBoxContainer.new()
	_families.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_families.add_theme_constant_override("separation", 6)
	scroll.add_child(_families)
	stack.add_child(UiStyle.label("Kronika", 20))
	var chronicle_scroll := ScrollContainer.new()
	chronicle_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chronicle_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(chronicle_scroll)
	_chronicle = UiStyle.label("", 15)
	_chronicle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chronicle.custom_minimum_size = Vector2(420, 0)
	chronicle_scroll.add_child(_chronicle)
	visible = false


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
	_summary.text = ("Mieszkańcy: %d  (dorośli %d, dzieci %d, starsi %d)\nPracują: %d · wolne ręce: %d · nieobsadzone miejsca pracy: %d\n"
		+ "Rodziny: %d, w obozie: %d\n"
		+ "Jedzenie: %s\n"
		+ "Mieszkania wolne: %d z %d · miejsca zajęte: %d z %d") % [
		pop.count(), pop.count(Citizen.Stage.ADULT), pop.count(Citizen.Stage.CHILD), pop.count(Citizen.Stage.ELDER),
		_sim.workforce.hands() - _sim.workforce.unemployed(), _sim.workforce.unemployed(), _sim.workforce.vacancies(),
		pop.households.size(), pop.homeless().size(), _food_text(), pop.free_dwellings().size(), pop.dwellings.size(),
		places.x, places.y]
	for child: Node in _families.get_children():
		child.queue_free()
	for id: int in pop.households:
		var h: Household = pop.households[id]
		var l := UiStyle.label(family_text(_sim, h), 15)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(420, 0)
		_families.add_child(l)
	var lines: PackedStringArray = []
	for entry: Dictionary in _sim.chronicle.latest(30):
		lines.append(ChronicleText.dated(entry, _sim.calendar))
	_chronicle.text = "\n".join(lines)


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
	else:
		about.append("bez pracy")
	return "%s (%s)" % [who, ", ".join(about)]
