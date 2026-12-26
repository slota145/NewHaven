class_name GuestPanel
extends PanelContainer
## A merchant from far away: their flag, what they say, and up to three offers side by side with what we can spare. The
## player agrees to an offer or not; porters do the rest.

const WIDTH := 430.0

## What their goods are for.
const USES: Dictionary[StringName, String] = {
	&"spices": "Przyprawy: kolacja z nimi syci na dłużej.",
	&"glass": "Szkło: rodziny wstawią sobie szyby i zimą mniej zmarzną.",
	&"seedlings": "Sadzonki: drzewko w ogródku, a co jesień jabłka.",
}

signal boat_wanted(id: int)

var _sim: Simulation
var _goods: Dictionary[StringName, GoodDef]
var _stack: VBoxContainer
var _shown := ""


func setup(sim: Simulation, goods: Dictionary[StringName, GoodDef]) -> void:
	_sim = sim
	_goods = goods


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_END
	_settle()
	add_theme_stylebox_override("panel", UiTheme.parchment(Vector2(20, 18)))
	_stack = VBoxContainer.new()
	_stack.add_theme_constant_override("separation", 8)
	add_child(_stack)
	visible = false


func _settle() -> void:
	offset_top = TimeBar.HEIGHT + 14.0
	offset_bottom = offset_top
	offset_right = -UiTheme.side_margin(get_viewport())
	offset_left = offset_right


func toggle() -> void:
	visible = not visible
	if visible:
		_refresh()


func _process(_delta: float) -> void:
	if visible and _sim:
		_refresh()


func _refresh() -> void:
	var guests := _sim.fleet.guests
	var who := guests.def()
	if who == null:
		hide()
		return
	var state := "%s %s %s %s" % [who.id, guests.moored(), guests.leaving, when_text(_sim)]
	for o: SeaGuests.Offer in guests.offers:
		state += " %s %d %d" % [o.taken, o.loaded, mini(guests.spare(o.give), 999)]
	if state == _shown:
		return
	_shown = state
	for old: Node in _stack.get_children():
		_stack.remove_child(old)
		old.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	_stack.add_child(head)
	head.add_child(flag(who, 84))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(UiTheme.title(who.display_name, 26))
	names.add_child(_small("%s · „%s”" % [who.home, who.ship_name]))
	head.add_child(names)
	head.add_child(UiTheme.seal_close(hide))
	var says := UiTheme.lines(WIDTH, 18)
	says.text = UiTheme.plain("„%s”" % (who.farewell if guests.leaving else who.greeting))
	_stack.add_child(says)
	if not guests.leaving:
		if USES.has(who.gives):
			_stack.add_child(_small(USES[who.gives]))
		for i: int in guests.offers.size():
			_stack.add_child(_offer(i, guests.offers[i]))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_stack.add_child(row)
	var when := _small(when_text(_sim))
	when.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	when.size_flags_vertical = Control.SIZE_FILL
	row.add_child(when)
	if guests.moored() and not guests.leaving:
		var bye := UiStyle.button("Szerokiej drogi!", Vector2(168, 48), 18)
		bye.tooltip_text = "Pożegnaj statek. Odmowa nic nie kosztuje, a zapłata za to, co już zabrał, i tak trafi na ląd."
		bye.pressed.connect(func() -> void: _sim.submit(GuestCommand.new(SeaGuests.What.FAREWELL)))
		row.add_child(bye)
	var there := UiStyle.button("Pokaż", Vector2(90, 48), 18)
	there.pressed.connect(func() -> void: boat_wanted.emit(guests.boat_id))
	row.add_child(there)
	_settle.call_deferred()


static func flag(who: MerchantDef, wide: float) -> TextureRect:
	var f := UiTheme.picture(GuestStyle.of(who.ship).picture(), wide)
	f.custom_minimum_size.y = wide * 0.67
	f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return f


func _small(text: String) -> Label:
	var l := UiTheme.ink(text, 17)
	l.add_theme_color_override("font_color", Color("#8a5a30"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Ours → theirs, how it stands, and the button.
func _offer(i: int, o: SeaGuests.Offer) -> Control:
	var card := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color("#d8b77a", 0.55) if o.bargain else Color("#b98d55", 0.28)
	back.set_corner_radius_all(8)
	back.set_content_margin_all(5)
	back.content_margin_left = 10
	card.add_theme_stylebox_override("panel", back)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	card.add_child(line)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 2)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(left)
	var swap := HBoxContainer.new()
	swap.add_theme_constant_override("separation", 6)
	left.add_child(swap)
	for side: Array in [[o.give, o.n], [o.get_good, o.m]]:
		if swap.get_child_count():
			swap.add_child(_word("→"))
		swap.add_child(_word(str(side[1])))
		var picture := UiTheme.picture(UiTheme.icon("good_" + str(side[0])), 38)
		picture.mouse_filter = Control.MOUSE_FILTER_PASS
		swap.add_child(picture)
	left.add_child(_small(status(_sim, o, _goods)))
	if not o.done():
		var b := UiStyle.button("Cofnij" if o.taken else "Zgoda", Vector2(104, 50), 19)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void:
			_sim.submit(GuestCommand.new(SeaGuests.What.LEAVE_IT if o.taken else SeaGuests.What.TAKE, i)))
		line.add_child(b)
	return card


func _word(text: String) -> Label:
	var l := UiTheme.ink(text, 24)
	l.size_flags_vertical = Control.SIZE_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## What the player should know about an offer.
static func status(sim: Simulation, o: SeaGuests.Offer, goods: Dictionary[StringName, GoodDef]) -> String:
	var names := "%s za %s" % [goods[o.give].display_name, "złoto" if o.get_good == Letters.GOLD else goods[o.get_good].display_name.to_lower()]
	if o.done():
		return names + ". Załatwione!"
	var can := sim.fleet.guests.spare(o.give)
	if o.taken:
		return names + ". Na pokładzie: %d z %d%s" % [o.loaded, o.n, ", brak nadwyżki" if can <= 0 else ""]
	return names + (". Okazja!" if o.bargain else ".") + " Nadwyżka: %d" % maxi(can, 0)


static func when_text(sim: Simulation) -> String:
	var guests := sim.fleet.guests
	if guests.leaving:
		return "Statek szykuje się do drogi."
	if not guests.moored():
		return "Wpływa do portu, możesz już wybierać." if guests.boat() and guests.boat().phase != Boat.Phase.VOYAGE else "Statek jest na morzu."
	var days := floori(guests.leave_tick / float(GameCalendar.MINUTES_PER_DAY)) - floori(sim.tick / float(GameCalendar.MINUTES_PER_DAY))
	return "Odpłynie jutro po południu." if days > 0 else "Odpływa dziś po południu."


## For the button beside the goods; empty = nobody is here.
static func short_text(sim: Simulation) -> String:
	var guests := sim.fleet.guests
	if guests.def() == null or guests.leaving:
		return ""
	return "%s ma ofertę" % guests.def().display_name if guests.moored() else "Płynie do nas %s" % guests.def().display_name
