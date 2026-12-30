class_name CameraInput
extends Node
## Turns mouse, keyboard and touch into camera moves, so the camera does not care where input comes from.
## - touch / left mouse drag (the project emulates touch from the mouse): pan with one finger;
##   two fingers: pinch to zoom (far enough out: onto the map), twist to rotate, move both to pan
## - right or middle mouse drag: rotate; mouse wheel: zoom
## - keys: WASD / arrows pan, Q / E rotate, R / F zoom, N faces north
## Keys are read directly (no input map), so adding them does not change project.godot.

const KEY_PAN_SPEED := 1.1  # share of the view distance per second
const KEY_ROTATE_SPEED := 1.8  # radians per second
const ROTATE_PER_PIXEL := 0.008

var rig: CameraRig
## Optional: func(screen_pos) -> bool. A touch that starts where it returns true belongs to someone else
## (e.g. dragging the building being placed) and does not move the camera.
var touch_filter: Callable
var _touches: Dictionary[int, Vector2] = {}
var _ignored: Dictionary[int, Vector2] = {}
var _held := Fingers.Held.new()


func _unhandled_input(event: InputEvent) -> void:
	if rig == null:
		return
	var height := get_viewport().get_visible_rect().size.y
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_held.press(t.index)
			for some: Dictionary[int, Vector2] in [_touches, _ignored]:
				for i: int in some.keys():
					if i == t.index or not _held.has(i):
						some.erase(i)  # it was lifted over a button or a menu
		else:
			_held.lift(t.index)
		if t.pressed and not _ignored.is_empty():
			# a second finger: now both move the camera
			for i: int in _ignored:
				_touches[i] = _ignored[i]
			_ignored.clear()
			_touches[t.index] = t.position
		elif t.pressed and _touches.is_empty() and touch_filter.is_valid() and touch_filter.call(t.position):
			_ignored[t.index] = t.position
		elif t.pressed:
			_touches[t.index] = t.position
		else:
			_touches.erase(t.index)
			_ignored.erase(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if _ignored.has(d.index):
			_ignored[d.index] = d.position
			return
		if _touches.size() >= 2 and _touches.has(d.index):
			var other := -1
			for i: int in _touches:
				if i != d.index:
					other = i
					break
			var pivot := _touches[other]
			var before := _touches[d.index]
			var after := d.position
			var dist_before := pivot.distance_to(before)
			var dist_after := pivot.distance_to(after)
			if dist_before > 1.0 and dist_after > 1.0:
				rig.zoom(dist_before / dist_after)
			rig.rotate_by((after - pivot).angle() - (before - pivot).angle())
			rig.pan(d.relative * 0.5, height)
			_touches[d.index] = after
		else:
			_touches[d.index] = d.position
			rig.pan(d.relative, height)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			rig.zoom(0.88)
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			rig.zoom(1.0 / 0.88)
	elif event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		if m.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			rig.rotate_by(-m.relative.x * ROTATE_PER_PIXEL)
	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.physical_keycode == KEY_N:
			rig.face_north()


func _process(delta: float) -> void:
	if rig == null:
		return
	var move := Vector2.ZERO
	if _key(KEY_W) or _key(KEY_UP):
		move.y += 1.0
	if _key(KEY_S) or _key(KEY_DOWN):
		move.y -= 1.0
	if _key(KEY_D) or _key(KEY_RIGHT):
		move.x += 1.0
	if _key(KEY_A) or _key(KEY_LEFT):
		move.x -= 1.0
	if move != Vector2.ZERO:
		var speed := rig.distance * KEY_PAN_SPEED * delta
		rig.move(move.x * speed, move.y * speed)
	if _key(KEY_Q):
		rig.rotate_by(KEY_ROTATE_SPEED * delta)
	if _key(KEY_E):
		rig.rotate_by(-KEY_ROTATE_SPEED * delta)
	if _key(KEY_R):
		rig.zoom(1.0 - 1.5 * delta)
	if _key(KEY_F):
		rig.zoom(1.0 + 1.5 * delta)


static func _key(code: Key) -> bool:
	return Input.is_physical_key_pressed(code)
