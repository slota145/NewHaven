class_name ShipShouts
extends SpeechBubbles
## The captains in a battle shout at each other from deck to deck (ShoutLines): bubbles over the ships, one of them and an
## answer. Never more than one such talk at a time, and not when the player wants only those who are tapped to speak.

## Nobody is heard from farther away (m).
const HEARD := 75.0
## Seconds between two talks.
const PAUSE := Vector2(9.0, 17.0)
## After something has happened it may be sooner.
const SOON := 3.5

## ship -> where the one who speaks for it stands (INF = nobody).
var mouth: Callable
## ship: says that its one speaks for so many seconds.
var spoke: Callable
var _next := 6.0
var _last := 0.0
var _used: Dictionary[String, int] = {}
var _names: Dictionary[int, String] = {}


func _process(_delta: float) -> void:
	pass


func clear() -> void:
	for b: Bubble in bubbles.duplicate():
		_remove(b)
	_next = 6.0
	_last = 0.0


func talking() -> bool:
	return not bubbles.is_empty()


## Something worth a word has happened between this ship of ours and that one of theirs; true = they talk about it.
func about(what: StringName, ours: int, theirs: int, names: Array[String], ours_first := false) -> bool:
	if talking() or _last < (PAUSE.x if what == &"near" else SOON) or _next > 0.0 and what == &"near" or TalkSettings.mode() == TalkSettings.Mode.TAP_ONLY:
		return false
	var words := ShoutLines.pick(what, ours_first, _used, randi() % 97)
	if words.is_empty():
		return false
	_names = {ours: names[0], theirs: names[1]}
	var first := shout(ours if ours_first else theirs, words[0])
	first.next_who = theirs if ours_first else ours
	first.next_text = words[1]
	_next = randf_range(PAUSE.x, PAUSE.y)
	_last = 0.0
	return true


func shout(ship: int, text: String) -> Bubble:
	var b := Bubble.new()
	b.who = ship
	b.left = 2.3 + text.length() * 0.055
	_build(b, text, _names.get(ship, ""))
	bubbles.append(b)
	spoke.call(ship, b.left)
	b.node.hide()
	return b


func step(delta: float) -> void:
	_next -= delta
	if not talking():
		_last += delta
	for b: Bubble in bubbles.duplicate():
		b.age += delta
		b.left -= delta
		var at: Vector3 = mouth.call(b.who)
		if b.left <= 0.0 or at == Vector3.INF:
			_remove(b)
			if b.next_who and b.next_text != "" and at != Vector3.INF:
				shout(b.next_who, b.next_text)
			continue
		_place(b, at)
	_keep_apart()
