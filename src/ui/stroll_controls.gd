class_name StrollControls
extends Control
## The fingers while the governor walks: the left thumb leads (a joystick wherever it comes down; pushed to the rim = running),
## any other finger turns the look, two of them zoom, a tap on somebody talks to them. The round buttons are handled here as
## well, by touch: Godot's own buttons do not feel a second finger. Keys: WASD or arrows, Shift runs, E waves, Q / R turn.

signal waved
signal left
signal wardrobe
signal acted
signal fired
## A dash, and a turn on the anchor, in a battle.
signal dashed
signal anchored
## Hooks at the raven beside us; a stroke with the ladle, and where it is held against one (Boarding.From).
signal boarded
signal struck
signal parried(to: int)
## Out to the open sea.
signal ventured
## To the captains of the other ships: SeaBattle.Orders.
signal order_given(order: int)
signal tapped(at: Vector2)
## At the forge: the round button is let go; a finger on the picture itself (0 = down, 1 = moves, 2 = up); to the next place;
## away from here; and a step to the left or right with the keys.
signal let_up
signal handled(at: Vector2, how: int)
signal moved_on
signal put_away
signal nudged(by: int)

const REACH := 74.0
const KNOB := 34.0
const LOOK := 0.0062
const TAP_SECONDS := 0.3
const TAP_WAY := 16.0
const RIM := 0.93
## The lever of the sails: where its middle is from the bottom right corner, how long and how wide it is to the thumb. From
## the top down to FURLED it says how much sail is set, below that the ship goes astern.
const LEVER_OFF := Vector2(236, 330)
const LEVER := Vector2(76, 236)
const FURLED := 0.76

## A round button: what it does, its symbol, size, and where its middle is from the bottom right corner.
class Knob:
	var emits: Signal
	var node: Control
	var size := 0.0
	var off := Vector2.ZERO
	## An order (-1 = none): these are on the left, and `off` counts from the top left corner.
	var order := -1
	## It parries from there (-1 = no such button): also on the left, counted from the bottom.
	var guards := -1
	var face: TextureRect
	var picture: TextureRect
	var label: Label
	## Share of the crew's rest still to come, drawn round the picture, or it is being done right now.
	var rest := 0.0
	var busy := false

var rig: CameraRig
## Where to go as the thumb says: x to the right, y ahead (0..1).
var stick := Vector2.ZERO
var run := false
var _knobs: Array[Knob] = []
## What can be done here (hidden when there is nothing), and a word on top of the screen.
var _act: Knob
var _doing := ""
var _hurry := false
var _note := PanelContainer.new()
var _note_text: Label
var _note_left := 0.0
var _task := ""
## Where the store is, as an angle on the screen (INF = no arrow).
var _arrow := INF
var _pointer := Control.new()
## The float in the water (INF = none), marked so that it is found behind a railing too; strong while a fish pulls.
var float_at := Vector3.INF
## A ring that closes on that place: how wide (0 = it fits, INF = none), and whether a stroke would be right now.
var ring := INF
var ring_fits := false
## The button works as soon as it is touched.
var _at_once := false
var _mark := Control.new()
var _thumb := -1
var _thumb_from := Vector2.ZERO
var _thumb_at := Vector2.ZERO
var _fingers: Dictionary[int, Vector2] = {}
var _began: Dictionary[int, Vector2] = {}
var _since: Dictionary[int, float] = {}
var _held := -1
## Fingers whose lifting was seen by somebody else are not down any more.
var _down_now := Fingers.Held.new()
## At the helm: the thumb only steers, the lever says how much sail there should be (1 = all, 0 = none, -1 = astern).
var at_sea := false
var armed := false
var sails := 0.0
## The order the captains follow now.
var ordered := 0:
	set(value):
		ordered = value
		for k: Knob in _knobs:
			if k.order >= 0:
				var now := k.order == value
				k.face.modulate = Color(1.35, 1.2, 0.75) if now else Color.WHITE
				k.node.modulate.a = 1.0 if now else 0.8
				k.label.add_theme_color_override("font_color", Color("#ffd257") if now else Color("#f6e8c8"))
## Our ships in a battle: [name, share of its strength, whether the governor is on it].
var _fleet: Array[Array] = []
var _ours := Control.new()
## A duel with ladles: what is shown of it: our hats, the bonks they still need, and the name of their ship.
var _duel := Control.new()
var _duels := false
var _before: Array[Knob] = []
var _hats := 0
var _bonks := 0
var _needs := 0
## How much is set by now, for the picture.
var sails_set := 0.0
var _lever := Control.new()
var _lever_finger := -1
## The finger whose press has already done something.
var _eaten := -1
var _pressed: Knob
## The fingers work (SmithWork): no joystick, and the one that is down on the piece.
var hands_on := false
var _hand := -1
var _time := 0.0
## Seconds since the player has turned the look.
var untouched := 10.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_knob(waved, "wave", "Machaj", 92.0, Vector2(118, 128))
	_knob(wardrobe, "hat", "Strój", 66.0, Vector2(105, 250))
	_knob(fired, "bell", "Ognia!", 84.0, Vector2(105, 250))
	_knobs[-1].picture.texture = UiTheme.icon("good_cannon")
	_knobs[-1].node.hide()
	_knob(ventured, "ship", "Na morze!", 84.0, Vector2(352, 124))
	_knobs[-1].node.hide()
	_knob(dashed, "fast", "Zryw!", 80.0, Vector2(352, 124))
	_knob(anchored, "anchor", "Kotwica!", 80.0, Vector2(352, 240))
	for k: Knob in _knobs.slice(-2):
		k.node.draw.connect(_draw_rest.bind(k))
		k.node.hide()
	_knob(moved_on, "fast", "", 92.0, Vector2(118, 128))
	_knobs[-1].node.hide()
	_knob(put_away, "wave", "Odejdź", 66.0, Vector2(105, 250))
	_knobs[-1].node.hide()
	_knob(left, "gull", "Z góry", 66.0, Vector2(105, 352))
	_knob(acted, "bench", "", 92.0, Vector2(236, 128))
	_act = _knobs[-1]
	_act.node.hide()
	_knob(boarded, "hook", "Abordaż!", 92.0, Vector2(470, 124))
	_knob(struck, "ladle", "Pac!", 124.0, Vector2(114, 252))
	for one: Array in [["Lewa", Vector2(96, 150), PI], ["Góra", Vector2(206, 232), -PI * 0.5], ["Prawa", Vector2(316, 150), 0.0]]:
		_knob(parried, "fast", one[0], 104.0, one[1])
		_knobs[-1].picture.pivot_offset = _knobs[-1].picture.size * 0.5
		_knobs[-1].picture.rotation = one[2]
		_knobs[-1].guards = _knobs.size() - 1
	var first := _knobs[-3].guards
	for k: Knob in _knobs.slice(-3):
		k.guards -= first
	for k: Knob in _knobs.slice(-5):
		k.node.hide()
	_duel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_duel.draw.connect(_draw_duel)
	_duel.hide()
	add_child(_duel)
	for one: Array in [["hat", "Za mną!", 0], ["sword", "Atakuj!", 1], ["shield", "Z tyłu!", 2]]:
		_knob(order_given, one[0], one[1], 78.0, Vector2(92, 142 + 112 * int(one[2])))
		_knobs[-1].order = one[2]
		_knobs[-1].node.hide()
	_ours.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ours.draw.connect(_draw_fleet)
	add_child(_ours)
	_make_lever()
	_make_note()
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.draw.connect(_draw_mark)
	add_child(_mark)
	resized.connect(_arrange)
	_arrange()


func _knob(emits: Signal, symbol: String, word: String, size_: float, off: Vector2) -> void:
	var k := Knob.new()
	k.emits = emits
	k.size = size_
	k.off = off
	k.node = Control.new()
	k.node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.node.custom_minimum_size = Vector2(size_, size_)
	k.node.size = Vector2(size_, size_)
	k.node.pivot_offset = Vector2(size_, size_) * 0.5
	var face := UiTheme.picture(load(UiTheme.PATH + "ring.png") as Texture2D, size_)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	k.node.add_child(face)
	k.face = face
	var picture := UiTheme.picture(UiTheme.symbol(symbol), size_ * 0.62)
	picture.position = Vector2(size_, size_) * 0.19
	picture.size = Vector2(size_, size_) * 0.62
	k.node.add_child(picture)
	k.picture = picture
	var label := UiStyle.label(word, 16)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.05, 0.85))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(-30, size_ - 4)
	label.size = Vector2(size_ + 60, 22)
	k.node.add_child(label)
	k.label = label
	add_child(k.node)
	_knobs.append(k)


func _make_lever() -> void:
	_lever.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lever.size = LEVER
	_lever.draw.connect(_draw_lever)
	for one: Array in [["Żagle", -26.0], ["Wstecz", LEVER.y + 1.0]]:
		var label := UiStyle.label(one[0], 16)
		label.add_theme_constant_override("outline_size", 6)
		label.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.05, 0.85))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.position = Vector2(-20, one[1])
		label.size = Vector2(LEVER.x + 40, 22)
		_lever.add_child(label)
	_lever.hide()
	add_child(_lever)


## The thumb steers and the lever is there, or the governor is on their feet again.
## guns: a warship, with a knob to fire them.
func sail(on: bool, guns := false) -> void:
	at_sea = on
	sails = 0.0
	sails_set = 0.0
	_lever_finger = -1
	stick = Vector2.ZERO
	_lever.visible = on
	manoeuvre(false)
	for k: Knob in _knobs:
		if k.emits == wardrobe:
			k.node.visible = not on
		elif k.emits == fired:
			k.node.visible = on and guns
			armed = on and guns
	queue_redraw()


## At a gun or an engine on a wall: the thumb aims, the knob of the guns lets it go.
func man(yes: bool) -> void:
	armed = yes
	gun_word("Pal!" if yes else "Ognia!")
	hush(false)
	for k: Knob in _knobs:
		if k.emits == wardrobe:
			k.node.visible = not yes
		elif k.emits == fired:
			k.node.visible = yes


## At the anvil: fingers work, other buttons.
func smith(yes: bool) -> void:
	let_go()
	hands_on = yes
	for k: Knob in _knobs:
		if k.emits in [waved, wardrobe]:
			k.node.visible = not yes
		elif k.emits == put_away:
			k.node.visible = yes
		elif k.emits == moved_on:
			k.node.hide()
	queue_redraw()


## Where the next step leads ("" = nowhere yet); now: it is time for it.
func step_word(word: String, now := false) -> void:
	for k: Knob in _knobs:
		if k.emits == moved_on:
			k.node.visible = word != ""
			k.label.text = word
			k.face.modulate = Color(1.4, 1.25, 0.75) if now else Color.WHITE
			k.label.add_theme_color_override("font_color", Color("#ffd257") if now else Color("#f6e8c8"))


## The dash and the anchor: in a battle only.
func manoeuvre(yes: bool) -> void:
	for k: Knob in _knobs:
		if k.emits in [dashed, anchored]:
			k.node.visible = yes


## Near enough to throw hooks.
func may_board(yes: bool) -> void:
	for k: Knob in _knobs:
		if k.emits == boarded and k.node.visible != yes:
			k.node.visible = yes


## Only ladles count now: everything that steers a ship is put away meanwhile.
func duel(yes: bool) -> void:
	if yes == _duels:
		return
	_duels = yes
	let_go()
	if yes:
		_before.clear()
		for k: Knob in _knobs:
			if k.node.visible and k != _act:
				_before.append(k)
				k.node.hide()
	for k: Knob in _knobs:
		if k.emits == struck or k.guards >= 0:
			k.node.visible = yes
			k.node.modulate = Color.WHITE
	if not yes:
		for k: Knob in _before:
			if k.emits != boarded:
				k.node.show()
	_lever.visible = at_sea and not yes
	_duel.visible = yes
	_ours.visible = not yes
	queue_redraw()


func duels() -> bool:
	return _duels


func show_duel(b: Boarding) -> void:
	var fights := b.phase == Boarding.Phase.DUEL
	for k: Knob in _knobs:
		if k.guards >= 0 or k.emits == struck:
			k.node.visible = not b.over()
	for k: Knob in _knobs:
		if k.guards >= 0:
			var comes := fights and b.move == Boarding.Move.SWING and b.from == k.guards
			var held := b.guard == k.guards
			k.face.modulate = Color(1.5, 1.3, 0.7) if held else Color(1.35, 0.85, 0.6) if comes else Color.WHITE
			k.node.modulate.a = 1.0 if comes or held else 0.72
			if k.node.scale.x > 0.95:
				k.node.scale = Vector2.ONE * (1.0 + (0.12 * b.part() if comes else 0.0))
		elif k.emits == struck:
			var open := fights and b.move == Boarding.Move.OPEN
			k.face.modulate = Color(1.5, 1.3, 0.7) if open else Color.WHITE
			k.node.modulate.a = 1.0 if open else 0.6
			if k.node.scale.x > 0.95:
				k.node.scale = Vector2.ONE * (1.0 + (0.06 + 0.05 * sin(_time * 14.0) if open else 0.0))
	if b.hats != _hats or b.bonks != _bonks or b.needed != _needs:
		_hats = b.hats
		_bonks = b.bonks
		_needs = b.needed
		_duel.queue_redraw()


## At the top: hats that are still on, and ladles they have felt already.
func _draw_duel() -> void:
	const EACH := 40.0
	var wide := (Boarding.HATS + _needs) * EACH + 60.0
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.13, 0.09, 0.06, 0.72)
	panel.set_corner_radius_all(14)
	_duel.draw_style_box(panel, Rect2(-wide * 0.5, 0, wide, 52))
	var x := -wide * 0.5 + 14.0
	for i: int in Boarding.HATS:
		_duel.draw_texture_rect(UiTheme.symbol("hat"), Rect2(x, 7, 38, 38), false, Color.WHITE if i < _hats else Color(0.55, 0.55, 0.55, 0.5))
		x += EACH
	_duel.draw_line(Vector2(x + 14, 10), Vector2(x + 14, 42), Color("#e9b44c"), 3.0)
	x += 30.0
	for i: int in _needs:
		_duel.draw_texture_rect(UiTheme.symbol("ladle"), Rect2(x, 7, 38, 38), false, Color.WHITE if i < _bonks else Color(0.75, 0.75, 0.75, 0.4))
		x += EACH


func manoeuvres() -> bool:
	return _knobs.any(func(k: Knob) -> bool: return k.emits == dashed and k.node.visible)


## Shares of the rest still to come, and what is being done now.
func show_rest(dash: float, anchor: float, dashes: bool, swings: bool) -> void:
	for k: Knob in _knobs:
		if k.emits not in [dashed, anchored]:
			continue
		var rest := dash if k.emits == dashed else anchor
		var busy := dashes if k.emits == dashed else swings
		if k.emits == anchored and busy != k.busy:
			k.label.text = "Puść!" if busy else "Kotwica!"
		if absf(rest - k.rest) > 0.004 or busy != k.busy or rest == 0.0 and k.rest > 0.0:
			k.rest = rest
			k.busy = busy
			k.picture.modulate = Color(1.25, 1.15, 0.85) if busy else Color(0.55, 0.55, 0.55, 0.75) if rest > 0.0 else Color.WHITE
			k.node.queue_redraw()


func _draw_rest(k: Knob) -> void:
	if k.rest <= 0.0 and not k.busy:
		return
	var middle := Vector2(k.size, k.size) * 0.5
	k.node.draw_arc(middle, k.size * 0.5 + 4.0, 0.0, TAU, 48, Color(0.12, 0.08, 0.05, 0.6), 7.0, true)
	k.node.draw_arc(middle, k.size * 0.5 + 4.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 if k.busy else 1.0 - k.rest), 48, Color("#ffd257") if k.busy else Color("#f6e8c8"), 4.0, true)


## Where along the lever that much sail is (0 = top, 1 = bottom), and back; near a mark it stops there.
static func lever_at(much: float) -> float:
	return FURLED * (1.0 - much) if much >= 0.0 else lerpf(FURLED, 1.0, -much)


static func much_at(share: float) -> float:
	if absf(share - FURLED) < 0.07:
		return 0.0
	if share > FURLED:
		return -1.0
	return clampf(1.0 - share / FURLED, 0.0, 1.0)


## There are captains to give orders to.
func command(yes: bool) -> void:
	for k: Knob in _knobs:
		if k.order >= 0:
			k.node.visible = yes
	if not yes:
		show_fleet([] as Array[Array])


func commands() -> bool:
	return _knobs.any(func(k: Knob) -> bool: return k.order >= 0 and k.node.visible)


func show_fleet(list: Array[Array]) -> void:
	if list != _fleet:
		_fleet = list
		_ours.queue_redraw()


## Beside the orders: how our ships are, the governor's with a golden edge.
func _draw_fleet() -> void:
	const WIDE := 128.0
	const HIGH := 34.0
	var font := _ours.get_theme_default_font()
	for i: int in _fleet.size():
		var at := Vector2(0, i * HIGH)
		var left_: float = _fleet[i][1]
		var words := str(_fleet[i][0])
		while words.length() > 3 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > WIDE:
			words = words.left(-2).strip_edges() + "…"
		_ours.draw_string_outline(font, at + Vector2(0, 14), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 6, Color(0.12, 0.08, 0.05, 0.85))
		_ours.draw_string(font, at + Vector2(0, 14), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f6e8c8") if left_ > 0.0 else Color("#b8a98a"))
		var bar := Rect2(at + Vector2(0, 19), Vector2(WIDE, 9))
		_ours.draw_rect(bar.grow(2.0), Color("#e9b44c") if _fleet[i][2] else Color(0.12, 0.08, 0.05, 0.8))
		_ours.draw_rect(bar, Color("#3a2a1c"))
		_ours.draw_rect(Rect2(bar.position, Vector2(WIDE * left_, bar.size.y)), Color("#7fb35a") if left_ > 0.5 else Color("#e0a53c") if left_ > 0.25 else Color("#cf5a3c"))


func fleet_box() -> Rect2:
	return Rect2(_ours.position, Vector2(132, _fleet.size() * 34.0))


func lever() -> Control:
	return _lever


func _pull_lever(at: Vector2) -> void:
	const END := 20.0
	sails = much_at(clampf((at.y - _lever.position.y - END) / (LEVER.y - END * 2.0), 0.0, 1.0))
	_lever.queue_redraw()


func _draw_lever() -> void:
	const END := 20.0
	var x := LEVER.x * 0.5
	var y := func(much: float) -> float: return END + lever_at(much) * (LEVER.y - END * 2.0)
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(0.13, 0.09, 0.06, 0.62)
	rail.border_color = Color("#f1e3c0")
	rail.set_border_width_all(3)
	rail.set_corner_radius_all(17)
	_lever.draw_style_box(rail, Rect2(x - 17, 0, 34, LEVER.y))
	var from: float = y.call(0.0)
	var to: float = y.call(sails_set)
	if from - to > 1.0:
		_lever.draw_rect(Rect2(x - 8, to, 16, from - to), Color("#f6e8c8"))
	for i: int in 5:
		var at: float = y.call(i / 4.0)
		_lever.draw_line(Vector2(x - 30, at), Vector2(x - 20, at), Color("#f1e3c0"), 3.0 if i else 5.0, true)
	var knob := Vector2(x, y.call(sails))
	_lever.draw_circle(knob, 25.0, Color("#8a5a30"), true, -1.0, true)
	_lever.draw_circle(knob, 25.0, Color("#e9b44c"), false, 3.5, true)
	for i: int in [-1, 0, 1]:
		_lever.draw_line(knob + Vector2(-9, i * 7), knob + Vector2(9, i * 7), Color("#e9b44c"), 2.5, true)


func _make_note() -> void:
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.13, 0.09, 0.06, 0.72)
	paper.set_corner_radius_all(12)
	paper.content_margin_left = 16
	paper.content_margin_right = 16
	paper.content_margin_top = 6
	paper.content_margin_bottom = 6
	_note.add_theme_stylebox_override("panel", paper)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_child(row)
	_note_text = UiStyle.label("", 18)
	_note_text.add_theme_color_override("font_color", Color("#f6e8c8"))
	_note_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_note_text)
	_pointer.custom_minimum_size = Vector2(26, 26)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(func() -> void:
		var up := Vector2.UP.rotated(_arrow) * 12.0
		_pointer.draw_colored_polygon(PackedVector2Array([_pointer.size * 0.5 + up, _pointer.size * 0.5 - up * 0.7 + up.orthogonal() * 0.75,
			_pointer.size * 0.5 - up * 0.25, _pointer.size * 0.5 - up * 0.7 - up.orthogonal() * 0.75]), Color("#e9b44c")))
	row.add_child(_pointer)
	_note.hide()
	add_child(_note)


## What the button in the middle does now ("" = nothing here); hurry: it has to be pressed at once.
func offer(word: String, picture: Texture2D = null, hurry := false, at_once := false) -> void:
	_hurry = hurry
	_at_once = at_once or hurry
	if word == _doing:
		return
	_doing = word
	_act.node.visible = word != ""
	if word == "":
		return
	_act.label.text = word
	_act.picture.texture = picture


func offered() -> String:
	return _doing


## Said for a moment.
func note(words: String) -> void:
	_note_text.text = words
	_note_left = 2.0 + words.length() * 0.045 if words else 0.0  # nothing to say: no empty box
	_show_note()


## Stays there while there is something to carry; to: the direction on the screen.
func task(words: String, to := INF) -> void:
	_task = words
	_arrow = to
	_show_note()


func _show_note() -> void:
	if _note_left <= 0.0:
		_note_text.text = _task
	_note.visible = _note_left > 0.0 or _task != ""
	_pointer.visible = _note_left <= 0.0 and _arrow != INF
	_pointer.queue_redraw()
	_note.reset_size()
	_note.position = Vector2((size.x - _note.size.x) * 0.5, TimeBar.HEIGHT + 22.0)


func _draw_mark() -> void:
	if float_at == Vector3.INF or rig.camera.is_position_behind(float_at):
		return
	var at := rig.camera.unproject_position(float_at) * (size / get_viewport_rect().size)
	if ring != INF:
		var gold := Color("#ffd257") if ring_fits else Color("#f6e8c8")
		_mark.draw_arc(at, 24.0, 0.0, TAU, 32, Color(0.12, 0.08, 0.05, 0.75), 8.0, true)
		_mark.draw_arc(at, 24.0, 0.0, TAU, 32, gold, 4.0, true)
		_mark.draw_arc(at, maxf(24.0 + ring * 74.0, 3.0), 0.0, TAU, 40, Color(0.12, 0.08, 0.05, 0.6), 7.0, true)
		_mark.draw_arc(at, maxf(24.0 + ring * 74.0, 3.0), 0.0, TAU, 40, gold, 4.0, true)
		return
	if not _hurry:
		_mark.draw_arc(at, 17.0, 0.0, TAU, 28, Color(Color("#f6e8c8"), 0.55), 2.5, true)
		return
	var wide := 20.0 + 9.0 * absf(sin(_time * 12.0))
	_mark.draw_arc(at, wide, 0.0, TAU, 32, Color("#e9b44c"), 5.0, true)
	for part: Rect2 in [Rect2(at + Vector2(-5, -74), Vector2(10, 28)), Rect2(at + Vector2(-5, -41), Vector2(10, 10))]:
		_mark.draw_rect(part.grow(3.0), Color(0.12, 0.08, 0.05, 0.9))
		_mark.draw_rect(part, Color("#e9b44c"))


func note_box() -> Control:
	return _note


func _arrange() -> void:
	var side := UiTheme.side_margin(get_viewport())
	for k: Knob in _knobs:
		k.node.position = size - k.off - Vector2(side, 0) - Vector2(k.size, k.size) * 0.5
		if k.order >= 0:
			k.node.position = k.off + Vector2(side, 0) - Vector2(k.size, k.size) * 0.5
		elif k.guards >= 0:
			k.node.position = Vector2(k.off.x + side, size.y - k.off.y) - Vector2(k.size, k.size) * 0.5
	_duel.position = Vector2(size.x * 0.5, TimeBar.HEIGHT + 66.0)
	_ours.position = Vector2(150 + side, 104)
	_lever.position = size - LEVER_OFF - Vector2(side, 0) - LEVER * 0.5
	queue_redraw()


## Everything on the screen, for the test of the interface.
## A warship with powder on board may look for the Raven Brotherhood.
func may_venture(yes: bool) -> void:
	for k: Knob in _knobs:
		if k.emits == ventured:
			k.node.visible = yes


## What the knob of the guns does now; on a ship without any it may be for something else.
func gun_word(word: String, picture := "good_cannon") -> void:
	for k: Knob in _knobs:
		if k.emits == fired and k.label.text != word:
			k.label.text = word
			k.picture.texture = UiTheme.icon(picture)


## Not to be fired just now: the gunners are loading, or there is no powder.
func hush(quiet: bool) -> void:
	for k: Knob in _knobs:
		if k.emits == fired:
			k.picture.modulate = Color(0.55, 0.55, 0.55, 0.75) if quiet else Color.WHITE


func knobs() -> Array[Control]:
	var out: Array[Control] = []
	for k: Knob in _knobs:
		if k.node.visible or k == _act:
			out.append(k.node)
	if at_sea and not _duels:
		out.append(_lever)
	return out


func _home() -> Vector2:
	return Vector2(150 + UiTheme.side_margin(get_viewport()), size.y - 150)


func let_go() -> void:
	_thumb = -1
	_lever_finger = -1
	_fingers.clear()
	_began.clear()
	_since.clear()
	_held = -1
	_eaten = -1
	_hand = -1
	if hands_on:
		let_up.emit()
	if _pressed:
		_pressed.node.scale = Vector2.ONE
	_pressed = null
	stick = Vector2.ZERO
	run = false
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_down(t.index, t.position)
		else:
			_up(t.index, t.position, t.canceled)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		_drag(d.index, d.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			rig.zoom(0.9 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.9)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		if m.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			_turn(m.relative)
	elif event is InputEventKey:
		var k := event as InputEventKey
		if _duels:
			var keys: Dictionary[int, int] = {KEY_A: 0, KEY_LEFT: 0, KEY_W: 1, KEY_UP: 1, KEY_D: 2, KEY_RIGHT: 2}
			if k.pressed and not k.echo and k.physical_keycode in keys:
				parried.emit(keys[k.physical_keycode])
				get_viewport().set_input_as_handled()
			elif k.pressed and not k.echo and k.physical_keycode == KEY_SPACE:
				struck.emit()
				get_viewport().set_input_as_handled()
			elif k.pressed and not k.echo and k.physical_keycode == KEY_F and _doing != "":
				acted.emit()
				get_viewport().set_input_as_handled()
			return
		if hands_on:
			if k.echo:
				return
			if k.physical_keycode in [KEY_F, KEY_SPACE]:
				if not k.pressed:
					let_up.emit()
				elif _doing != "":
					acted.emit()
				get_viewport().set_input_as_handled()
			elif k.pressed and k.physical_keycode in [KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT]:
				nudged.emit(-1 if k.physical_keycode in [KEY_A, KEY_LEFT] else 1)
				get_viewport().set_input_as_handled()
			elif k.pressed and k.physical_keycode in [KEY_R, KEY_ENTER] and _knobs.any(func(one: Knob) -> bool: return one.emits == moved_on and one.node.visible):
				moved_on.emit()
				get_viewport().set_input_as_handled()
			return
		if k.pressed and not k.echo and k.physical_keycode == KEY_B and _knobs.any(func(one: Knob) -> bool: return one.emits == boarded and one.node.visible):
			boarded.emit()
			get_viewport().set_input_as_handled()
		elif k.pressed and not k.echo and k.physical_keycode == KEY_E:
			waved.emit()
		elif k.pressed and not k.echo and k.physical_keycode == KEY_G and armed:
			fired.emit()
			get_viewport().set_input_as_handled()
		elif k.pressed and not k.echo and k.physical_keycode in [KEY_X, KEY_C] and manoeuvres():
			(dashed if k.physical_keycode == KEY_X else anchored).emit()
			get_viewport().set_input_as_handled()
		elif k.pressed and not k.echo and k.physical_keycode in [KEY_1, KEY_2, KEY_3] and commands():
			order_given.emit(k.physical_keycode - KEY_1)
			get_viewport().set_input_as_handled()
		elif k.pressed and not k.echo and k.physical_keycode in [KEY_F, KEY_SPACE] and _doing != "":
			acted.emit()
			get_viewport().set_input_as_handled()


func _down(index: int, at: Vector2) -> void:
	_down_now.press(index)
	if at_sea and not _duels and Rect2(_lever.position, LEVER).grow_individual(6, 14, 6, 6).has_point(at):
		_lever_finger = index
		_pull_lever(at)
		return
	for k: Knob in _knobs:
		if k.node.visible and at.distance_to(k.node.position + k.node.pivot_offset) < k.size * 0.5 + 8.0:
			_held = index
			_pressed = k
			k.node.scale = Vector2.ONE * 0.9
			if k.guards >= 0 or k.emits == struck:
				# nor does a ladle
				_held = -1
				_pressed = null
				k.node.scale = Vector2.ONE
				_eaten = index
				if k.guards >= 0:
					parried.emit(k.guards)
				else:
					struck.emit()
				return
			if k == _act and _at_once:
				# a fish does not wait until the finger is up again
				_held = -1
				_pressed = null
				_eaten = index
				acted.emit()
			return
	if hands_on:
		if _hand < 0:
			_hand = index
			handled.emit(at, 0)
		return
	_since[index] = _time
	_began[index] = at
	if _duels:
		_fingers[index] = at
		return
	# with a mouse the joystick is only where it is drawn, the rest of the screen turns the look
	var phone := OS.has_feature("mobile")
	if _thumb < 0 and (at.x < size.x * 0.42 and at.y > size.y * 0.3 if phone else at.distance_to(_home()) < REACH * 1.2):
		_thumb = index
		_thumb_from = at if phone else _home()
		_thumb_at = at
		_lead()
		return
	_fingers[index] = at


func _drag(index: int, at: Vector2) -> void:
	if index == _lever_finger:
		_pull_lever(at)
	elif index == _hand:
		handled.emit(at, 1)
	elif index == _thumb:
		_thumb_at = at
		_lead()
	elif _fingers.has(index):
		if _fingers.size() >= 2:
			for other: int in _fingers:
				if other != index:
					var before := _fingers[index].distance_to(_fingers[other])
					var after := at.distance_to(_fingers[other])
					if before > 20.0 and after > 20.0:
						rig.zoom(before / after)
					break
		elif at.distance_to(_began[index]) > TAP_WAY * 0.5:
			_turn(at - _fingers[index])
		_fingers[index] = at


func _up(index: int, at: Vector2, lost: bool) -> void:
	_down_now.lift(index)
	if index == _lever_finger:
		_lever_finger = -1
		return
	if index == _eaten:
		_eaten = -1
		if hands_on:
			let_up.emit()
		return
	if index == _hand:
		_hand = -1
		handled.emit(at, 2)
		return
	if index == _held:
		var k := _pressed
		_held = -1
		_pressed = null
		k.node.scale = Vector2.ONE
		if not lost and at.distance_to(k.node.position + k.node.pivot_offset) < k.size * 0.5 + 24.0:
			UiSound.tap()
			if k.order >= 0:
				k.emits.emit(k.order)
			else:
				k.emits.emit()
		return
	if not lost and _began.has(index) and _time - _since[index] < TAP_SECONDS and at.distance_to(_began[index]) < TAP_WAY:
		tapped.emit(at)
	if index == _thumb:
		_thumb = -1
		stick = Vector2.ZERO
		run = false
		queue_redraw()
	_fingers.erase(index)
	_began.erase(index)
	_since.erase(index)


func _lead() -> void:
	var way := (_thumb_at - _thumb_from) / REACH
	if at_sea:
		run = false
		stick = Vector2(clampf(way.x, -1.0, 1.0) if absf(way.x) > 0.1 else 0.0, 0.0)
		queue_redraw()
		return
	run = way.length() > RIM
	way = way.limit_length(1.0)
	stick = Vector2(way.x, -way.y) if way.length() > 0.14 else Vector2.ZERO
	queue_redraw()


func _turn(by: Vector2) -> void:
	untouched = 0.0
	rig.rotate_by(-by.x * LOOK)
	rig.tilt(by.y * LOOK * 0.8)


## [the direction as `stick`, whether to run] of the thumb or the keys.
func wish() -> Array:
	var keys := Vector2.ZERO
	if _key(KEY_W) or _key(KEY_UP):
		keys.y += 1.0
	if _key(KEY_S) or _key(KEY_DOWN):
		keys.y -= 1.0
	if _key(KEY_D) or _key(KEY_RIGHT):
		keys.x += 1.0
	if _key(KEY_A) or _key(KEY_LEFT):
		keys.x -= 1.0
	if keys != Vector2.ZERO:
		return [keys.normalized(), _key(KEY_SHIFT)]
	return [stick, run]


## How far the wheel is turned: 1 = to the right.
func rudder() -> float:
	var keys := float(_key(KEY_D) or _key(KEY_RIGHT)) - float(_key(KEY_A) or _key(KEY_LEFT))
	return keys if keys else stick.x


## A finger lifted over a button of the top row, or in a menu.
func _lost_fingers() -> void:
	for index: int in [_thumb, _lever_finger] + _fingers.keys():
		if index >= 0 and not _down_now.has(index):
			_up(index, Vector2.INF, true)


func _process(delta: float) -> void:
	_time += delta
	_lost_fingers()
	if at_sea and not _duels:
		var more := float(_key(KEY_W) or _key(KEY_UP)) - float(_key(KEY_S) or _key(KEY_DOWN))
		if more and visible:
			sails = clampf(sails + more * delta * 0.8, -1.0, 1.0)
		_lever.queue_redraw()
	untouched += delta
	_mark.queue_redraw()
	if _note_left > 0.0:
		_note_left -= delta
		if _note_left <= 0.0:
			_show_note()
	if _pressed != _act:
		_act.node.scale = Vector2.ONE * (1.0 + 0.12 * absf(sin(_time * 12.0)) if _hurry else 1.0)
	_act.node.modulate = Color(1.25, 1.12, 0.8) if _hurry else Color.WHITE
	if _key(KEY_Q):
		_turn(Vector2(-260.0 * delta, 0))
	if _key(KEY_R):
		_turn(Vector2(260.0 * delta, 0))


static func _key(code: Key) -> bool:
	return Input.is_physical_key_pressed(code)


func _draw() -> void:
	if _duels or hands_on:
		return
	var middle := _thumb_from if _thumb >= 0 else _home()
	var strong := 1.0 if _thumb >= 0 else 0.6
	draw_circle(middle, REACH, Color(0.13, 0.09, 0.06, 0.34 * strong), true, -1.0, true)
	draw_circle(middle, REACH, Color(Color("#e9b44c") if run else Color("#f1e3c0"), 0.85 * strong), false, 3.5, true)
	for i: int in 4:
		if at_sea and i % 2 == 0:
			continue
		var way := Vector2.UP.rotated(i * PI * 0.5)
		var tip := middle + way * (REACH - 9.0)
		var side := way.orthogonal() * 6.0
		draw_colored_polygon(PackedVector2Array([tip, tip - way * 9.0 + side, tip - way * 9.0 - side]), Color(Color("#f1e3c0"), 0.7 * strong))
	var knob := middle + Vector2(stick.x, -stick.y) * (REACH - 14.0)
	draw_circle(knob, KNOB, Color(Color("#8a5a30"), 0.9 * strong), true, -1.0, true)
	draw_circle(knob, KNOB, Color(Color("#e9b44c"), strong), false, 3.0, true)
