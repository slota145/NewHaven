class_name BuildingPanel
extends PanelContainer
## Info about the chosen building: name, state (construction progress), and "Rozbierz".

var _sim: Simulation
var _id := 0
var _title: Label
var _state: Label


func setup(sim: Simulation) -> void:
	_sim = sim
	sim.events.building_removed.connect(func(id: int) -> void:
		if id == _id:
			show_building(0))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	custom_minimum_size = Vector2(280, 0)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	add_child(UiStyle.margin(stack, 12))
	_title = UiStyle.label("", 22)
	stack.add_child(_title)
	_state = UiStyle.label("", 18)
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_state)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	stack.add_child(row)
	var demolish := UiStyle.button("Rozbierz", Vector2(110, 48))
	demolish.pressed.connect(func() -> void:
		_sim.submit(DemolishCommand.new(_id))
		show_building(0))
	row.add_child(demolish)
	var close := UiStyle.button("Zamknij", Vector2(110, 48))
	close.pressed.connect(func() -> void: show_building(0))
	row.add_child(close)
	visible = false


func show_building(id: int) -> void:
	_id = id
	visible = id != 0
	_refresh()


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
	if b.done:
		_state.text = "%s\nGotowy. (Praca i mieszkańcy od kolejnych etapów.)" % (def.description if def else "")
	else:
		var left := b.finish_tick - _sim.tick
		@warning_ignore("integer_division")
		_state.text = "Budowa: %d%%\nZostało ok. %d h %02d min gry.\nRozbiórka teraz zwróci cały koszt." % [
			roundi(b.progress(_sim.tick) * 100.0), left / 60, left % 60]
