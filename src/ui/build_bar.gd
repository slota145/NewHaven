class_name BuildBar
extends PanelContainer
## Bottom bar: one button per building (name and cost), by groups, scrolled sideways; while placing, the reason the ghost is red
## and the buttons Obróć / Postaw / Anuluj (for fingers, the mouse can also use R, click and Esc).

## Order of the building groups (BuildingDef.category).
const GROUPS: Array[StringName] = [&"housing", &"production", &"food", &"storage"]

## Roads come first: [RoadSystem.Kind, name, cost, tooltip].
const ROADS: Array[Array] = [
	[RoadSystem.Kind.DIRT, "Droga", "za darmo", "Droga gruntowa: ludzie idą szybciej, mogą nią jechać wozy. Nad wodą powstaje most (na metr: 2 deski i 1 drewno)."],
	[RoadSystem.Kind.PLANKS, "Droga z desek", "1 deska na metr", "Jeszcze szybsza. Nad wodą powstaje most."],
	[RoadSystem.Kind.NONE, "Usuń drogę", "zwraca połowę", "Usuwa drogi wzdłuż linii, a mosty w całości. Zacznij na pomoście albo nabrzeżu, by usunąć ich prostokąt."],
	[RoadSystem.Kind.PIER_LOW, "Niski pomost", "drewno i deski", "Dla łodzi i małych statków: 0,75 m nad wodą. Pale stoją na dnie, im głębiej, tym więcej drewna."],
	[RoadSystem.Kind.PIER_HIGH, "Wysoki pomost", "drewno i deski", "Dla średnich statków: 2 m nad wodą, na grubych palach. Przy 3 m wody zacznie tu przypływać statek."],
	[RoadSystem.Kind.QUAY_LOW, "Niskie nabrzeże", "kamień", "Kamienny plac 0,75 m nad wodą. Przeciągnij prostokąt. Przy wysokim nabrzeżu same powstają schody; zostaw 1 kratkę odstępu, by stało przy ścianie bez schodów."],
	[RoadSystem.Kind.QUAY_HIGH, "Wysokie nabrzeże", "kamień", "Dla średnich i dużych statków: kamienny plac 2,25 m nad wodą. Przy 3 m wody zacznie tu przypływać statek. Zjazd na ląd powstaje sam."]]

## By RoadSystem.Stairs.
const STAIRS: Array[String] = ["Schody: auto", "Schody: tak", "Schody: nie"]

var _tool: BuildTool
var _roads: RoadTool
var _fields: FieldTool
var _turn: Button
var _stairs: Button
var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _scroll: ScrollContainer
var _menu: HBoxContainer
var _placing: HBoxContainer
var _info: Label
var _place: Button


func setup(sim: Simulation, tool: BuildTool, roads: RoadTool, fields: FieldTool, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_tool = tool
	_roads = roads
	_fields = fields
	_goods = goods
	var ids: Array[StringName] = []
	ids.assign(sim.building_defs.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var da: BuildingDef = sim.building_defs[a]
		var db: BuildingDef = sim.building_defs[b]
		if da.category != db.category:
			return GROUPS.find(da.category) < GROUPS.find(db.category)
		return da.build_time < db.build_time if da.build_time != db.build_time else da.display_name < db.display_name)
	for road: Array in ROADS:
		var cost: String = "za darmo" if sim.setup.free_building and road[0] != RoadSystem.Kind.NONE else road[2]
		var b := UiStyle.button("%s\n%s" % [road[1], cost], Vector2(150, 64), 16)
		b.tooltip_text = road[3]
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.pressed.connect(func() -> void: _roads.start(road[0]))
		if road[0] == RoadSystem.Kind.PIER_LOW:
			_menu.add_child(VSeparator.new())
		_menu.add_child(b)
	_menu.add_child(VSeparator.new())
	var group: StringName = &""
	for id: StringName in ids:
		var def: BuildingDef = sim.building_defs[id]
		if group != &"" and def.category != group:
			_menu.add_child(VSeparator.new())
		group = def.category
		var cost := "za darmo" if sim.setup.free_building or def.build_cost.is_empty() else UiStyle.cost_text(def.build_cost, goods)
		if def.field and cost != "za darmo":
			cost += " na %d m²" % (def.footprint.x * def.footprint.y)
		var b := UiStyle.button("%s\n%s" % [def.display_name, cost], Vector2(150, 64), 16)
		b.tooltip_text = def.description
		b.mouse_filter = Control.MOUSE_FILTER_PASS  # dragging over the buttons scrolls the bar
		b.pressed.connect(func() -> void:
			if def.field:
				_fields.start(id)
			else:
				_tool.start(id))
		_menu.add_child(b)
	tool.changed.connect(_refresh)
	roads.changed.connect(_refresh)
	fields.changed.connect(_refresh)
	_refresh()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var stack := VBoxContainer.new()
	add_child(UiStyle.margin(stack))
	_menu = HBoxContainer.new()
	_menu.add_theme_constant_override("separation", 8)
	_scroll = ScrollContainer.new()
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.add_child(_menu)
	stack.add_child(_scroll)
	_placing = HBoxContainer.new()
	_placing.add_theme_constant_override("separation", 8)
	stack.add_child(_placing)
	_info = UiStyle.label("", 18)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_placing.add_child(_info)
	_turn = UiStyle.button("Obróć")
	var turn := _turn
	turn.tooltip_text = "Obróć budynek (R)"
	turn.pressed.connect(func() -> void: _tool.rotate_building())
	_placing.add_child(turn)
	_stairs = UiStyle.button(STAIRS[0], Vector2(130, 48))
	_stairs.tooltip_text = "Między niskim a wysokim pokładem. Auto: na styk powstają schody, z odstępem 1 kratki ściana."
	_stairs.pressed.connect(func() -> void: _roads.next_stairs())
	_placing.add_child(_stairs)
	_place = UiStyle.button("Postaw", Vector2(96, 48))
	_place.pressed.connect(func() -> void:
		if _roads.active():
			_roads.confirm()
		elif _fields.active():
			_fields.confirm()
		else:
			_tool.confirm())
	_placing.add_child(_place)
	var cancel := UiStyle.button("Anuluj")
	cancel.tooltip_text = "Anuluj (Esc, prawy przycisk myszy)"
	cancel.pressed.connect(func() -> void:
		_tool.cancel()
		_roads.cancel()
		_fields.cancel())
	_placing.add_child(cancel)


func _refresh() -> void:
	var placing := _tool.active() or _roads.active() or _fields.active()
	_scroll.visible = not placing
	_placing.visible = placing
	if not placing:
		return
	_turn.visible = _tool.active()
	_stairs.visible = _roads.active() and RoadSystem.is_harbour(_roads.kind)
	_stairs.text = STAIRS[_roads.stairs]
	_place.text = "Postaw"
	if _roads.active():
		_refresh_road()
		return
	if _fields.active():
		_refresh_field()
		return
	var def: BuildingDef = _sim.building_defs.get(_tool.def_id)
	var title := def.display_name if def else String(_tool.def_id)
	if _tool.problem == BuildingSystem.Problem.NONE:
		_info.text = "%s — dotknij lub kliknij, by postawić" % title
		if _tool.hint != "":
			_info.text += " · " + _tool.hint
		_info.add_theme_color_override("font_color", Color.WHITE)
	else:
		var text := _tool.problem_text()
		if _tool.problem == BuildingSystem.Problem.COST and def:
			text += ": brakuje " + UiStyle.cost_text(_sim.stockpile.missing(def.build_cost), _goods)
		_info.text = "%s — %s" % [title, text]
		_info.add_theme_color_override("font_color", UiStyle.BAD)
	_place.disabled = _tool.problem != BuildingSystem.Problem.NONE


func _refresh_field() -> void:
	var def: BuildingDef = _sim.building_defs[_fields.def_id]
	var p := _fields.plan
	_place.text = "Zasiej"
	_place.disabled = p == null or p.problem != BuildingSystem.Problem.NONE
	_info.add_theme_color_override("font_color", Color.WHITE)
	if p == null:
		_info.text = "%s — obrysuj palcem kawałek ziemi albo przeciągnij na skos, by zrobić prostokąt (dwa palce przesuwają widok)" % def.display_name
		return
	var parts: PackedStringArray = ["%s — %d m²" % [def.display_name, p.cells.size()]]
	if p.problem == BuildingSystem.Problem.NONE or p.problem == BuildingSystem.Problem.COST:
		parts.append("rolnicy: %d (wolne ręce: %d)" % [p.workers, _sim.workforce.unemployed()])
		parts.append("plon co dzień: " + UiStyle.cost_text(p.harvest, _goods))
		if not _sim.setup.free_building:
			parts.append("koszt: " + UiStyle.cost_text(p.cost, _goods))
	if p.problem != BuildingSystem.Problem.NONE:
		var text: String = BuildingSystem.PROBLEM_TEXT[p.problem]
		if p.problem == BuildingSystem.Problem.TOO_SMALL:
			text += " (najmniej %d m²)" % FieldPlan.MIN_CELLS
		elif p.problem == BuildingSystem.Problem.TOO_BIG:
			text += " (najwyżej %d m²)" % FieldPlan.MAX_CELLS
		elif p.problem == BuildingSystem.Problem.COST:
			text += ": brakuje " + UiStyle.cost_text(_sim.stockpile.missing(p.cost), _goods)
		parts.append(text)
		_info.add_theme_color_override("font_color", UiStyle.BAD)
	else:
		parts.append("dotknij pola, by zasiać, albo rysuj dalej od jego środka, by je powiększyć")
	_info.text = " · ".join(parts)


func _refresh_road() -> void:
	var removing := _roads.kind == RoadSystem.Kind.NONE
	var title := ""
	for road: Array in ROADS:
		if road[0] == _roads.kind:
			title = road[1]
	_place.text = "Usuń" if removing else "Zbuduj"
	_info.add_theme_color_override("font_color", Color.WHITE)
	var p := _roads.plan
	_place.disabled = p == null or p.problem != RoadSystem.Problem.NONE
	if p == null:
		var how := "przeciągnij po ziemi od początku do końca"
		if RoadSystem.is_quay(_roads.kind):
			how = "przeciągnij prostokąt od brzegu w głąb wody"
		elif RoadSystem.is_harbour(_roads.kind):
			how = "przeciągnij od brzegu w głąb wody"
		_info.text = "%s — %s (dwa palce przesuwają widok)" % [title, how]
		return
	var parts: PackedStringArray = ["%s — %d m" % [title, p.length]]
	if RoadSystem.is_harbour(_roads.kind):
		parts[0] = "%s — %d × %d m" % [title, maxi(p.area.size.x, p.area.size.y), mini(p.area.size.x, p.area.size.y)]
		parts.append("woda do %.1f m" % p.depth + (" (dalej za głęboko)" if p.shortened else ""))
		if not p.stairs.is_empty():
			parts.append("ze schodami")
		elif not p.walls.is_empty():
			parts.append("równo do ściany, bez schodów")
	if p.bridge_length and not removing:
		parts.append("w tym most %d m" % p.bridge_length)
	if not p.cost.is_empty() and (removing or not _sim.setup.free_building):
		parts.append(("zwrot: " if removing else "koszt: ") + UiStyle.cost_text(p.cost, _goods))
	if p.problem != RoadSystem.Problem.NONE:
		var text: String = RoadSystem.PROBLEM_TEXT[p.problem]
		if p.problem == RoadSystem.Problem.TOO_DEEP:
			text += " (najwyżej %d m)" % roundi(_sim.balance.harbour_depth)
		if p.problem == RoadSystem.Problem.COST:
			text += ": " + UiStyle.cost_text(_sim.stockpile.missing(p.cost), _goods)
		parts.append(text)
		_info.add_theme_color_override("font_color", UiStyle.BAD)
	_info.text = " · ".join(parts)
