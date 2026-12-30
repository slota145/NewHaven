class_name Fingers
extends Node
## Notes every finger that leaves the screen, also when a panel, a button or a menu gets the event and the tools below never
## hear of it. Without that a tool would believe for ever that a finger is still down and take each tap for a second one.

static var _lifts: Dictionary[int, int] = {}
static var _all := 0


func _init() -> void:
	name = "Fingers"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	var t := event as InputEventScreenTouch
	if t and not t.pressed:
		_lifts[t.index] = _lifts.get(t.index, 0) + 1


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_all += 1  # whatever is lifted now, nobody tells us


static func lifts(index: int) -> int:
	return _lifts.get(index, 0) + _all


## The fingers one tool knows to be down.
class Held:
	var _since: Dictionary[int, int] = {}

	## Returns how many are down with this one.
	func press(index: int) -> int:
		for i: int in _since.keys():
			if not has(i):
				_since.erase(i)
		_since[index] = Fingers.lifts(index)
		return _since.size()

	## Returns how many are left.
	func lift(index: int) -> int:
		_since.erase(index)
		return _since.size()

	func has(index: int) -> bool:
		return _since.has(index) and _since[index] == Fingers.lifts(index)

	func clear() -> void:
		_since.clear()
