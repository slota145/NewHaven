class_name UiSound
extends RefCounted
## Sounds of the interface and of good news: they come from nowhere in particular and also work in the menu.

## A sound is not repeated sooner than after so long (ms).
const GAP := 90

static var _players: Array[AudioStreamPlayer] = []
static var _last: Dictionary[StringName, int] = {}


static func tap() -> void:
	play(&"tap")


static func play(what: StringName, gap := GAP) -> void:
	var now := Time.get_ticks_msec()
	if now - _last.get(what, -100000) < gap:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	_last[what] = now
	SoundSettings.prepare()
	_players = _players.filter(func(p: AudioStreamPlayer) -> bool: return is_instance_valid(p))
	var free: AudioStreamPlayer
	for p: AudioStreamPlayer in _players:
		if not p.playing:
			free = p
	if free == null:
		if _players.size() >= 4:
			return
		free = AudioStreamPlayer.new()
		free.process_mode = Node.PROCESS_MODE_ALWAYS
		_players.append(free)
		tree.root.add_child.call_deferred(free)
	var entry := SoundBook.SOUNDS[what]
	var recordings: Array = entry[0]
	free.stream = SoundBook.stream(recordings.pick_random())
	free.volume_db = entry[1]
	free.bus = entry[2]
	free.pitch_scale = randf_range(0.96, 1.05) if what == &"tap" else 1.0
	if free.is_inside_tree():
		free.play()
	else:
		free.play.call_deferred()
