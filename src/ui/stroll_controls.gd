class_name StrollControls
extends Control
## The fingers while the governor walks: the left thumb leads (a joystick wherever it comes down; pushed to the rim = running),
## any other finger turns the look, two of them zoom, a tap on somebody talks to them. The round buttons are handled here as
## well, by touch: Godot's own buttons do not feel a second finger. Keys: WASD or arrows, Shift runs, E waves, Q / R turn.

signal waved
signal left
signal wardrobe
signal tapped(at: Vector2)

const REACH := 74.0
const KNOB := 34.0
const LOOK := 0.0062
const TAP_SECONDS := 0.3
const TAP_WAY := 16.0
const RIM := 0.93

## A round button: what it does, its symbol, size, and where its middle is from the bottom right corner.
class Knob:
	var emits: Signal
	var node: Control
	var size := 0.0
	var off := Vector2.ZERO

var rig: CameraRig
## Where to go as the thumb says: x to the right, y ahead (0..1).
var stick := Vector2.ZERO
var run := false
var _knobs: Array[Knob] = []
var _thumb := -1
var _thumb_from := Vector2.ZERO
var _thumb_at := Vector2.ZERO
var _fingers: Dictionary[int, Vector2] = {}
var _began: Dictionary[int, Vector2] = {}
var _since: Dictionary[int, float] = {}
var _held := -1
var _pressed: Knob
var _time := 0.0
## Seconds since the player has turned the look.
var untouched := 10.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_knob(waved, "wave", "Machaj", 92.0, Vector2(118, 128))
	_knob(wardrobe, "hat", "Strój", 66.0, Vector2(105, 250))
	_knob(left, "gull", "Z góry", 66.0, Vector2(105, 352))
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
	var picture := UiTheme.picture(UiTheme.symbol(symbol), size_ * 0.62)
	picture.position = Vector2(size_, size_) * 0.19
	picture.size = Vector2(size_, size_) * 0.62
	k.node.add_child(picture)
	var label := UiStyle.label(word, 16)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.05, 0.85))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(-30, size_ - 4)
	label.size = Vector2(size_ + 60, 22)
	k.node.add_child(label)
	add_child(k.node)
	_knobs.append(k)


func _arrange() -> void:
	var side := UiTheme.side_margin(get_viewport())
	for k: Knob in _knobs:
		k.node.position = size - k.off - Vector2(side, 0) - Vector2(k.size, k.size) * 0.5
	queue_redraw()


## Everything on the screen, for the test of the interface.
func knobs() -> Array[Control]:
	var out: Array[Control] = []
	for k: Knob in _knobs:
		out.append(k.node)
	return out


func _home() -> Vector2:
	return Vector2(150 + UiTheme.side_margin(get_viewport()), size.y - 150)


func let_go() -> void:
	_thumb = -1
	_fingers.clear()
	_began.clear()
	_since.clear()
	_held = -1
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
		if k.pressed and not k.echo and k.physical_keycode == KEY_E:
			waved.emit()


func _down(index: int, at: Vector2) -> void:
	for k: Knob in _knobs:
		if at.distance_to(k.node.position + k.node.pivot_offset) < k.size * 0.5 + 8.0:
			_held = index
			_pressed = k
			k.node.scale = Vector2.ONE * 0.9
			return
	_since[index] = _time
	_began[index] = at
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
	if index == _thumb:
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
	if index == _held:
		var k := _pressed
		_held = -1
		_pressed = null
		k.node.scale = Vector2.ONE
		if not lost and at.distance_to(k.node.position + k.node.pivot_offset) < k.size * 0.5 + 24.0:
			UiSound.tap()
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


func _process(delta: float) -> void:
	_time += delta
	untouched += delta
	if _key(KEY_Q):
		_turn(Vector2(-260.0 * delta, 0))
	if _key(KEY_R):
		_turn(Vector2(260.0 * delta, 0))


static func _key(code: Key) -> bool:
	return Input.is_physical_key_pressed(code)


func _draw() -> void:
	var middle := _thumb_from if _thumb >= 0 else _home()
	var strong := 1.0 if _thumb >= 0 else 0.6
	draw_circle(middle, REACH, Color(0.13, 0.09, 0.06, 0.34 * strong), true, -1.0, true)
	draw_circle(middle, REACH, Color(Color("#e9b44c") if run else Color("#f1e3c0"), 0.85 * strong), false, 3.5, true)
	for i: int in 4:
		var way := Vector2.UP.rotated(i * PI * 0.5)
		var tip := middle + way * (REACH - 9.0)
		var side := way.orthogonal() * 6.0
		draw_colored_polygon(PackedVector2Array([tip, tip - way * 9.0 + side, tip - way * 9.0 - side]), Color(Color("#f1e3c0"), 0.7 * strong))
	var knob := middle + Vector2(stick.x, -stick.y) * (REACH - 14.0)
	draw_circle(knob, KNOB, Color(Color("#8a5a30"), 0.9 * strong), true, -1.0, true)
	draw_circle(knob, KNOB, Color(Color("#e9b44c"), strong), false, 3.0, true)
