class_name GoodsBar
extends PanelContainer
## The settlement's goods under the time bar (placeholder colours until icons exist).

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _row: HBoxContainer


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods
	sim.stockpile.changed.connect(_refresh)
	_refresh()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(0, 66)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 18)
	add_child(UiStyle.margin(_row, 6))


func _refresh() -> void:
	for child: Node in _row.get_children():
		child.queue_free()
	var ids: Array[StringName] = []
	ids.assign(_goods.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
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
		_row.add_child(box)
