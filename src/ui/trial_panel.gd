class_name TrialPanel
extends ColorRect
## The plan of a trial battle: two fleets on one board. A tap on a kind of ship adds one, a tap on a ship that is already in the
## row sends it home. The first of ours is the one the player steers.

signal back_pressed
signal start_pressed(plan: BattlePlan)

const WIDE := 560.0
const COLUMNS := 5
const CARD := Vector2(108, 110)
const PLACE := 84.0
const SKIES: Array[String] = ["Losowo", "Pogodnie", "Zachód", "Mgła", "Burza"]
const SKILLS: Array[String] = ["Tarcze", "Łagodne", "Zwykłe", "Zacięte"]
const TOLD: Array[String] = [
	"Kruki tylko się bujają i nie strzelają. W sam raz, żeby obejrzeć dziury.", "Kruki są zaspane i strzelają byle gdzie.",
	"Kruki jak na średnim zleceniu króla.", "Kruki jak na trudnym zleceniu. Kucharz się poci."]

var plan := BattlePlan.new()
## After a battle: how that one ended.
var again := false
var ended := SeaBattle.State.FIGHT
var _rows: Array[HBoxContainer] = []
var _heads: Array[Label] = []
var _adds: Array[Array] = [[], []]
var _skills: Array[Button] = []
var _skies: Array[Button] = []
var _rocks: Button
var _note: Label


func _ready() -> void:
	color = Color(0.05, 0.09, 0.12, 0.6)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	UiTheme.board(self, column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	column.add_child(top)
	var title := UiStyle.label("Bitwa próbna", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var back := UiStyle.button("Do menu" if again else "Wróć", Vector2(140, 54))
	back.pressed.connect(back_pressed.emit)
	top.add_child(back)
	var start := UiStyle.button("Jeszcze raz!" if again else "Na morze!", Vector2(200, 54), 24)
	start.name = "Start"
	for state: String in ["normal", "hover"]:
		start.add_theme_stylebox_override(state, UiTheme.box("button_gold", 14, Vector2(14, 6)))
	start.pressed.connect(func() -> void: start_pressed.emit(plan))
	top.add_child(start)
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 44)
	sides.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(sides)
	sides.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for who: int in 2:
		sides.add_child(_side(who))
	var skill := HBoxContainer.new()
	skill.add_theme_constant_override("separation", 8)
	skill.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(skill)
	var word := UiStyle.label("Kruki:", 20)
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skill.add_child(word)
	for i: int in SKILLS.size():
		var b := UiStyle.button(SKILLS[i], Vector2(150, 50), 19)
		b.pressed.connect(func() -> void:
			plan.ravens = i as BattlePlan.Ravens
			_refresh())
		skill.add_child(b)
		_skills.append(b)
	var under := HBoxContainer.new()
	under.add_theme_constant_override("separation", 8)
	under.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(under)
	var sky := UiStyle.label("Niebo:", 20)
	sky.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	under.add_child(sky)
	for i: int in SKIES.size():
		var b := UiStyle.button(SKIES[i], Vector2(128, 50), 19)
		b.pressed.connect(func() -> void:
			plan.sky = i - 1
			_refresh())
		under.add_child(b)
		_skies.append(b)
	_rocks = UiStyle.button("", Vector2(170, 50), 19)
	_rocks.pressed.connect(func() -> void:
		plan.rocks = not plan.rocks
		_refresh())
	under.add_child(_rocks)
	_note = UiStyle.label("", 18)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_note)
	_refresh()


func fleet(who: int) -> Array[StringName]:
	return plan.ours if who == 0 else plan.theirs


func add(who: int, kind: StringName) -> void:
	if fleet(who).size() < (BattlePlan.OURS if who == 0 else BattlePlan.THEIRS):
		fleet(who).append(kind)
	_refresh()


## The last ship of ours stays.
func remove(who: int, i: int) -> void:
	if who == 1 or plan.ours.size() > 1:
		fleet(who).remove_at(i)
	_refresh()


func _side(who: int) -> Control:
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = WIDE
	stack.add_theme_constant_override("separation", 8)
	var head := UiStyle.label("", 22)
	head.add_theme_color_override("font_color", UiStyle.GOLD)
	stack.add_child(head)
	_heads.append(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size.y = PLACE
	stack.add_child(row)
	_rows.append(row)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	stack.add_child(grid)
	for kind: StringName in BattlePlan.kinds(DefDatabase.ships, who == 0):
		var b := _ship(kind, CARD, 74.0)
		b.tooltip_text = "Dodaj: %s" % DefDatabase.ships[kind].display_name
		var name_ := UiTheme.ink(DefDatabase.ships[kind].display_name.get_slice(" ", 1 if DefDatabase.ships[kind].prize else 0), 17)
		name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(name_)
		name_.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		name_.offset_top = -34
		name_.offset_bottom = -9
		b.pressed.connect(add.bind(who, kind))
		grid.add_child(b)
		_adds[who].append(b)
	return stack


static func _ship(kind: StringName, size_: Vector2, tall: float) -> Button:
	var b := UiStyle.button("", size_)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, UiTheme.box("card" if state in ["normal", "disabled"] else "card_gold", 20, Vector2(6, 6)))
	var picture := UiTheme.picture(UiTheme.icon("build_" + kind), tall)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	picture.offset_left = -tall * 0.5
	picture.offset_right = tall * 0.5
	picture.offset_top = 9
	picture.offset_bottom = 9 + tall
	return b


func _refresh() -> void:
	for who: int in 2:
		var list := fleet(who)
		var most := BattlePlan.OURS if who == 0 else BattlePlan.THEIRS
		_heads[who].text = "Twoja flota: %d z %d" % [list.size(), most] if who == 0 else "Bractwo Kruka: %d z %d" % [list.size(), most]
		for old: Node in _rows[who].get_children():
			_rows[who].remove_child(old)
			old.queue_free()
		for i: int in list.size():
			var b := _ship(list[i], Vector2(PLACE, PLACE), PLACE - 18.0)
			b.tooltip_text = "Odeślij do domu"
			b.disabled = who == 0 and list.size() == 1
			b.pressed.connect(remove.bind(who, i))
			if who == 0 and i == 0:
				# the governor's own
				var hat := UiTheme.picture(UiTheme.symbol("hat"), 30)
				hat.mouse_filter = Control.MOUSE_FILTER_IGNORE
				b.add_child(hat)
				hat.position = Vector2(4, 2)
			_rows[who].add_child(b)
		if list.is_empty():
			var nobody := UiStyle.label("Pusto. Samo morze i Twoje okręty.", 19)
			nobody.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_rows[who].add_child(nobody)
		for b: Button in _adds[who]:
			b.disabled = list.size() >= most
			b.modulate.a = 0.5 if b.disabled else 1.0
	for i: int in _skills.size():
		for state: String in ["normal", "hover"]:
			_skills[i].add_theme_stylebox_override(state, UiTheme.box("button_gold" if i == plan.ravens else "button", 14, Vector2(14, 6)))
	for i: int in _skies.size():
		for state: String in ["normal", "hover"]:
			_skies[i].add_theme_stylebox_override(state, UiTheme.box("button_gold" if i - 1 == plan.sky else "button", 14, Vector2(14, 6)))
	_rocks.text = "Skały: są" if plan.rocks else "Skały: brak"
	for state: String in ["normal", "hover"]:
		_rocks.add_theme_stylebox_override(state, UiTheme.box("button_gold" if plan.rocks else "button", 14, Vector2(14, 6)))
	var how := "Dotknij okrętu, żeby go dodać. Ten w kapeluszu prowadzisz Ty."
	if again and ended != SeaBattle.State.FIGHT:
		how = "Wygrana! Kto następny?" if ended == SeaBattle.State.WON else "Tym razem górą Kruki. Rewanż?"
	_note.text = how + " " + (TOLD[plan.ravens] if not plan.theirs.is_empty() else "")
