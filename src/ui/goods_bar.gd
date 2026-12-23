class_name GoodsBar
extends PanelContainer
## The settlement's people (a button that opens the population panel) and goods under the time bar
## (placeholder colours until icons exist).

signal population_pressed
signal port_pressed
signal feast_pressed

## Warn when the food lasts for fewer days.
## So many kinds of goods fit in one line.
const ONE_LINE := 6
const LOW_FOOD_DAYS := 3.0

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _meals: HBoxContainer
var _row: HBoxContainer
var _people: Button
var _food: Label
## News of the harbour, once there is one.
var _port: Button
var _port_timer := 0.0
## The evening of the harvest festival: a tap shows the place.
var _feast: Button


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods
	sim.stockpile.changed.connect(_refresh)
	sim.stockpile.changed.connect(_refresh_people)
	for s: Signal in [sim.events.citizen_born, sim.events.household_moved, sim.events.citizen_grew_up]:
		s.connect(func(_id: int) -> void: _refresh_people())
	sim.events.workforce_changed.connect(_refresh_people)
	_refresh()
	_refresh_people()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(0, 66)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	var stack := VBoxContainer.new()
	add_child(UiStyle.margin(stack, 6))
	stack.add_child(line)
	_port = UiStyle.button("", Vector2(0, 40), 17)
	_port.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_port.tooltip_text = "Port: statki, wymiana towarów, osadnicy"
	_port.pressed.connect(port_pressed.emit)
	_port.visible = false
	stack.add_child(_port)
	_feast = UiStyle.button("", Vector2(0, 40), 17)
	_feast.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_feast.pressed.connect(feast_pressed.emit)
	_feast.visible = false
	stack.add_child(_feast)
	_people = UiStyle.button("", Vector2(0, 36), 17)
	_people.tooltip_text = "Ludność i kronika (P)"
	_people.pressed.connect(population_pressed.emit)
	line.add_child(_people)
	_food = UiStyle.label("", 18)
	_food.add_theme_color_override("font_color", UiStyle.BAD)
	line.add_child(_food)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 18)
	line.add_child(_row)
	_meals = HBoxContainer.new()
	_meals.add_theme_constant_override("separation", 18)
	stack.add_child(_meals)


func _process(delta: float) -> void:
	_port_timer -= delta
	if _sim == null or _port_timer > 0.0:
		return
	_port_timer = 0.5
	_feast.visible = _sim.feast.soon()
	if _feast.visible:
		_feast.text = "Święto plonów trwa! Pokaż" if _sim.feast.begun else "Dziś wieczorem święto plonów. Pokaż plac"
	_port.visible = _sim.harbour.ship != null or _sim.roads.has_harbour()
	if _port.visible:
		_port.text = PortPanel.short_text(_sim)


func _refresh_people() -> void:
	var pop := _sim.population
	var camp := pop.homeless().size()
	_people.text = "Ludność %d · wolne ręce %d" % [pop.count(), _sim.workforce.unemployed()] + (" · w obozie: %d rodz." % camp if camp else "")
	# food that runs out soon shows up here before anyone is hungry
	var days := _sim.food.days_left()
	_food.visible = days < LOW_FOOD_DAYS
	_food.text = ("Jedzenia na 1 dzień!" if days < 2.0 else "Jedzenia na %d dni!" % floori(days)) if days >= 1.0 else "Brakuje jedzenia!"


func _refresh() -> void:
	for child: Node in _row.get_children() + _meals.get_children():
		child.queue_free()
	var ids: Array[StringName] = []
	ids.assign(_goods.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	# with many kinds the food gets a line of its own, or they would not fit on a phone
	var many := ids.filter(func(id: StringName) -> bool: return _sim.stockpile.amount(id) > 0).size() > ONE_LINE
	_meals.visible = many
	for id: StringName in ids:
		var amount := _sim.stockpile.amount(id)
		if amount == 0:
			continue
		var def: GoodDef = _goods[id]
		var box := HBoxContainer.new()
		var swatch := ColorRect.new()
		swatch.color = def.color
		swatch.custom_minimum_size = Vector2(14, 14)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(swatch)
		box.add_child(UiStyle.label("%s %d" % [def.display_name, amount], 18))
		(_meals if many and id in _sim.balance.foods else _row).add_child(box)
