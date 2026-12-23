class_name StockPanel
extends PanelContainer
## Everything the settlement has, by groups, on a sheet of parchment under the goods bar.

const GROUPS: Array[String] = ["Jedzenie", "Budowa", "Do przerobu"]
const COLUMNS := 3

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _stack: VBoxContainer
var _shown := ""


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(26, 20)))
	_settle()
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	add_child(line)
	_stack = VBoxContainer.new()
	_stack.add_theme_constant_override("separation", 4)
	line.add_child(_stack)
	var close := UiTheme.badge(UiTheme.ROUND, 48, "", "✕")
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(hide)
	line.add_child(close)
	visible = false


## As small as what is inside.
func _settle() -> void:
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_left = 0.0
	offset_right = 0.0
	offset_top = TimeBar.HEIGHT + 16.0
	offset_bottom = offset_top


func toggle() -> void:
	visible = not visible
	_shown = ""


func _process(_delta: float) -> void:
	if visible and _sim:
		_refresh()


## 0 = food, 1 = for building, 2 = the rest.
func group_of(id: StringName) -> int:
	return 0 if id in _sim.balance.foods else 1 if id in GoodsBar.ALWAYS else 2


func _refresh() -> void:
	var state := "%s %d" % [_sim.stockpile.amounts, floori(_sim.food.days_left())]
	if state == _shown:
		return
	_shown = state
	for old: Node in _stack.get_children():
		_stack.remove_child(old)
		old.queue_free()
	for g: int in GROUPS.size():
		var ids: Array[StringName] = []
		for id: StringName in _goods:
			if group_of(id) == g and (_sim.stockpile.amount(id) > 0 or g == 1):
				ids.append(id)
		if ids.is_empty() and g != 0:
			continue
		ids.sort_custom(func(a: StringName, b: StringName) -> bool: return _goods[a].display_name.naturalnocasecmp_to(_goods[b].display_name) < 0)
		var title := UiTheme.ink(GROUPS[g], 24)
		title.add_theme_font_override("font", UiTheme.title_font)
		_stack.add_child(title)
		if g == 0:
			var days := _sim.food.days_left()
			var note := UiTheme.ink(GoodsBar.food_text(days), 17)
			note.add_theme_color_override("font_color", GoodsBar.RED if days < GoodsBar.LOW_FOOD_DAYS else Color("#8a5a30"))
			_stack.add_child(note)
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 22)
		grid.add_theme_constant_override("v_separation", 4)
		_stack.add_child(grid)
		for id: StringName in ids:
			var row := HBoxContainer.new()
			row.custom_minimum_size.x = 148
			row.add_child(UiTheme.picture(UiTheme.icon("good_" + id), 40))
			row.add_child(UiTheme.ink("%s %d" % [_goods[id].display_name, _sim.stockpile.amount(id)], 19))
			grid.add_child(row)
	_settle.call_deferred()
