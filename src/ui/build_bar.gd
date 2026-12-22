class_name BuildBar
extends PanelContainer
## Bottom bar: one button per building (name and cost), by groups, scrolled sideways; while placing, the reason the ghost is red
## and the buttons Obróć / Postaw / Anuluj (for fingers, the mouse can also use R, click and Esc).

## Order of the building groups (BuildingDef.category).
const GROUPS: Array[StringName] = [&"housing", &"production", &"food", &"storage"]

var _tool: BuildTool
var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _scroll: ScrollContainer
var _menu: HBoxContainer
var _placing: HBoxContainer
var _info: Label
var _place: Button


func setup(sim: Simulation, tool: BuildTool, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_tool = tool
	_goods = goods
	var ids: Array[StringName] = []
	ids.assign(sim.building_defs.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var da: BuildingDef = sim.building_defs[a]
		var db: BuildingDef = sim.building_defs[b]
		if da.category != db.category:
			return GROUPS.find(da.category) < GROUPS.find(db.category)
		return da.build_time < db.build_time if da.build_time != db.build_time else da.display_name < db.display_name)
	var group: StringName = &""
	for id: StringName in ids:
		var def: BuildingDef = sim.building_defs[id]
		if group != &"" and def.category != group:
			_menu.add_child(VSeparator.new())
		group = def.category
		var cost := "za darmo" if sim.setup.free_building else UiStyle.cost_text(def.build_cost, goods)
		var b := UiStyle.button("%s\n%s" % [def.display_name, cost], Vector2(150, 64), 16)
		b.tooltip_text = def.description
		b.mouse_filter = Control.MOUSE_FILTER_PASS  # dragging over the buttons scrolls the bar
		b.pressed.connect(func() -> void: _tool.start(id))
		_menu.add_child(b)
	tool.changed.connect(_refresh)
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
	_placing.add_child(_info)
	var turn := UiStyle.button("Obróć")
	turn.tooltip_text = "Obróć budynek (R)"
	turn.pressed.connect(func() -> void: _tool.rotate_building())
	_placing.add_child(turn)
	_place = UiStyle.button("Postaw", Vector2(96, 48))
	_place.pressed.connect(func() -> void: _tool.confirm())
	_placing.add_child(_place)
	var cancel := UiStyle.button("Anuluj")
	cancel.tooltip_text = "Anuluj (Esc, prawy przycisk myszy)"
	cancel.pressed.connect(func() -> void: _tool.cancel())
	_placing.add_child(cancel)


func _refresh() -> void:
	var placing := _tool.active()
	_scroll.visible = not placing
	_placing.visible = placing
	if not placing:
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
