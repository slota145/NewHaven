class_name BuildingPanel
extends PanelContainer
## Info about the chosen building: name, construction progress or production (recipe, state, progress,
## workers, goods held), work places and priority, "Wstrzymaj / Wznów" and "Rozbierz".

const PRIORITIES: Array[String] = ["niskie", "zwykłe", "wysokie"]

## The panel now shows this building (0 = closed).
signal shown(building_id: int)

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _id := 0
var _title: Label
var _state: Label
var _bar: ProgressBar
var _pause: Button
var _places: Stepper
var _priority: Stepper


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods
	sim.events.building_removed.connect(func(id: int) -> void:
		if id == _id:
			show_building(0))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(320, 0)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	add_child(UiStyle.margin(stack, 12))
	_title = UiStyle.label("", 22)
	stack.add_child(_title)
	_state = UiStyle.label("", 18)
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_state.custom_minimum_size = Vector2(296, 0)
	stack.add_child(_state)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 18)
	_bar.show_percentage = false
	_bar.max_value = 1.0
	stack.add_child(_bar)
	_places = Stepper.new("Miejsca pracy", 0, 1)
	_priority = Stepper.new("Pierwszeństwo", 0, PRIORITIES.size() - 1, 1, func(v: int) -> String: return PRIORITIES[v])
	for s: Stepper in [_places, _priority]:
		s.set_value_width(76)
		s.changed.connect(func(_v: int) -> void:
			_sim.submit(SetWorkersCommand.new(_id, _places.value, _priority.value)))
		stack.add_child(s)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	stack.add_child(row)
	_pause = UiStyle.button("Wstrzymaj", Vector2(120, 48), 18)
	_pause.pressed.connect(func() -> void:
		var b: Building = _sim.buildings.buildings.get(_id)
		if b:
			_sim.submit(SetPausedCommand.new(_id, not b.paused)))
	row.add_child(_pause)
	var demolish := UiStyle.button("Rozbierz", Vector2(100, 48), 18)
	demolish.pressed.connect(func() -> void:
		_sim.submit(DemolishCommand.new(_id))
		show_building(0))
	row.add_child(demolish)
	var close := UiStyle.button("✕", Vector2(48, 48), 18)
	close.tooltip_text = "Zamknij"
	close.pressed.connect(func() -> void: show_building(0))
	row.add_child(close)
	visible = false


func show_building(id: int) -> void:
	var changed := id != _id
	_id = id
	visible = id != 0
	_refresh()
	if changed:
		shown.emit(id)


func _process(_delta: float) -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	var b: Building = _sim.buildings.buildings.get(_id) if _sim else null
	if b == null:
		visible = false
		return
	var def: BuildingDef = _sim.building_defs.get(b.def_id)
	_title.text = def.display_name if def else String(b.def_id)
	var producer := def != null and def.produces()
	_pause.visible = b.done and producer
	_places.visible = b.done and def != null and def.employs()
	_priority.visible = _places.visible
	_bar.visible = not b.done or producer
	if not b.done:
		var left := b.finish_tick - _sim.tick
		@warning_ignore("integer_division")
		_state.text = "Budowa: %d%%\nZostało ok. %d h %02d min gry.\nRozbiórka teraz zwróci cały koszt." % [
			roundi(b.progress(_sim.tick) * 100.0), left / 60, left % 60]
		_bar.value = b.progress(_sim.tick)
		_bar.visible = true
		return
	if not producer:
		var lines: PackedStringArray = [def.description if def else ""]
		if def and def.employs():
			_add_porters(lines, b, def)
		for w: Dwelling in _sim.population.dwellings_of(b.id):
			if w.household_id:
				lines.append(PopulationPanel.family_text(_sim, _sim.population.households[w.household_id]))
			else:
				lines.append("Wolne mieszkanie (%d miejsc) — zamieszka tu nowa para albo rodzina z obozu." % w.capacity)
		_state.text = "\n".join(lines)
		_state.remove_theme_color_override("font_color")
		_bar.visible = false
		return
	var lines: PackedStringArray = []
	var recipe := UiStyle.cost_text(ProductionSystem.outputs(b, def), _goods)
	if not def.recipe_inputs.is_empty():
		recipe = UiStyle.cost_text(def.recipe_inputs, _goods) + "  →  " + recipe
	elif def.harvest == &"tree":
		recipe = "1 drzewo  →  " + recipe
	elif def.harvest == &"fish":
		recipe = "Rybacy przynoszą to, co sami złowią"
	var time := roundi(float(ProductionSystem.cycle_work(b, def)) / ProductionSystem.staff(b, def))
	@warning_ignore("integer_division")
	lines.append(recipe if def.harvest == &"fish" else "%s  (%d h %02d min pracy)" % [recipe, time / 60, time % 60])
	if not b.cells.is_empty():
		lines.append("Powierzchnia: %d m²" % b.cells.size())
	var status := b.status as ProductionSystem.Status
	lines.append("Stan: %s" % ProductionSystem.STATUS_TEXT.get(status, ""))
	var team: PackedStringArray = []
	for c: Citizen in _sim.workforce.workers_of(b.id):
		team.append(c.given_name)
	lines.append("Pracują tu: %s" % (", ".join(team) if not team.is_empty() else "nikt"))
	var away := _sim.logistics.away_from(b.id)
	if away:
		lines.append("Noszą towary: %d" % away)
	_set_places(b, def)
	if def.harvest == &"tree":
		lines.append("Drzewa w zasięgu %d m: %d" % [def.work_radius,
			_sim.production.trees_in_radius(ProductionSystem.centre(b), def.work_radius)])
	elif def.harvest == &"fish":
		var g := _sim.routine.grounds(b)
		lines.append("Łódki: %d · miejsca z wędką: %d" % [g.boats, g.places.size()])
		var out := 0
		for c: Citizen in _sim.workforce.workers_of(b.id):
			out += c.fish + floori(_sim.routine.fished(c, def, _sim.tick))
		lines.append("Złowione, jeszcze nie w chacie: %d" % out)
	if not def.recipe_inputs.is_empty():
		lines.append("W budynku: %s" % (UiStyle.cost_text(b.input, _goods) if _any(b.input) else "nic"))
	if _any(b.output):
		lines.append("Czeka na odbiór: %s" % UiStyle.cost_text(b.output, _goods))
	var way := _sim.logistics.store_distance(_sim.routine.door_cell(b))
	if way >= 0.0:
		lines.append("Do najbliższego składu: %d m" % roundi(way))
	if not _sim.logistics.sheds().is_empty():
		lines.append("Dojazd wozem: %s" % ("jest" if _sim.logistics.on_cart_road(b) else "brak — doprowadź drogę do drzwi i do magazynu"))
	_state.text = "\n".join(lines)
	_state.remove_theme_color_override("font_color")
	if status in ProductionSystem.PROBLEMS:
		_state.add_theme_color_override("font_color", UiStyle.GOLD)
	_bar.value = ProductionSystem.progress(b, def)
	_bar.visible = def.harvest != &"fish"
	_pause.text = "Wznów" if b.paused else "Wstrzymaj"


func _set_places(b: Building, def: BuildingDef) -> void:
	_places.max_value = ProductionSystem.staff(b, def)
	_places.set_value(b.wanted_workers)
	_priority.set_value(b.priority)


## Who the porters are and what each carries now.
func _add_porters(lines: PackedStringArray, b: Building, def: BuildingDef) -> void:
	_set_places(b, def)
	var team := _sim.workforce.workers_of(b.id)
	if team.is_empty():
		lines.append("Woźnice: nikt." if def.carts else "Tragarze: nikt. Towary noszą ludzie bez pracy.")
	if def.carts and _sim.paths.cart_way(_sim.routine.door_cell(b), _sim.logistics.store_near(_sim.routine.door_cell(b))).is_empty():
		lines.append("Wozy nie mają jak wyjechać: doprowadź drogę do wozowni i do magazynu.")
	for c: Citizen in team:
		var h: Haul = _sim.logistics.hauls.get(c.id)
		var doing := "czeka na towar"
		if not _sim.logistics.working_hours() and h == null:
			doing = "po pracy"
		elif h:
			var good: GoodDef = _goods.get(h.good)
			var words := ["wiezie", "jedzie po"] if h.cart else ["niesie", "idzie po"]
			doing = "%s: %s %d" % [words[0] if h.loaded else words[1], good.display_name if good else String(h.good), h.count]
		lines.append("%s — %s" % [c.given_name, doing])


static func _any(goods: Dictionary[StringName, int]) -> bool:
	for good: StringName in goods:
		if goods[good] > 0:
			return true
	return false
