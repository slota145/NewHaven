class_name BattleMusic
extends Node
## The music of a battle follows it: something creeps up while the ships look for each other, with the first bang the orchestra begins, and the
## end has a tune of its own. One piece fades into the next.

enum Mood { NONE, NEAR, FIGHT, WON, LOST }

## Seconds from one piece to the next: into the fight it goes at once.
const FADE := 2.2
const AT_ONCE := 0.45
const LEAVES := 2.6
const LOUD: Dictionary[int, float] = {Mood.NEAR: -6.0, Mood.FIGHT: -3.5, Mood.WON: -3.5, Mood.LOST: -5.0}

var mood := Mood.NONE
## What plays (for the tests).
var playing := ""
var _two: Array[AudioStreamPlayer] = []
var _level: Array[float] = [0.0, 0.0]
var _base: Array[float] = [0.0, 0.0]
var _now := 0
var _fades := FADE
var _turn := 0


func _ready() -> void:
	for i: int in 2:
		var p := AudioStreamPlayer.new()
		p.bus = SoundSettings.MUSIC
		add_child(p)
		_two.append(p)
	_turn = randi() % 12


static func songs(of: Mood) -> Array[String]:
	match of:
		Mood.NEAR:
			return SoundBook.NEAR_BATTLE
		Mood.FIGHT:
			return SoundBook.BATTLE
		Mood.WON:
			return [SoundBook.VICTORY]
		Mood.LOST:
			return [SoundBook.RETREAT]
	return []


func feel(now: Mood) -> void:
	if now == mood:
		return
	var before := mood
	mood = now
	if now == Mood.NONE:
		_fades = LEAVES
		playing = ""
		return
	_begin(AT_ONCE if now != Mood.NEAR and before != Mood.NONE else FADE)


func _begin(fades: float) -> void:
	var list := songs(mood)
	_turn += 1
	playing = list[_turn % list.size()]
	_fades = fades
	_now = 1 - _now
	_two[_now].stream = SoundBook.stream(playing)
	_base[_now] = LOUD[mood]
	_level[_now] = 1.0 if _level[1 - _now] <= 0.0 else 0.0
	_two[_now].volume_db = _base[_now] + linear_to_db(maxf(_level[_now], 0.001))
	_two[_now].play()


func _process(delta: float) -> void:
	for i: int in 2:
		var p := _two[i]
		if not p.playing:
			_level[i] = 0.0
			continue
		_level[i] = move_toward(_level[i], 1.0 if i == _now and mood != Mood.NONE else 0.0, delta / _fades)
		if _level[i] <= 0.0:
			p.stop()
			continue
		p.volume_db = _base[i] + linear_to_db(_level[i])
	if mood in [Mood.NEAR, Mood.FIGHT]:
		# the next one begins in the last chord of this one
		var p := _two[_now]
		if not p.playing or p.stream and p.get_playback_position() > p.stream.get_length() - FADE:
			_begin(FADE)


func silent() -> bool:
	return mood == Mood.NONE and not _two.any(func(p: AudioStreamPlayer) -> bool: return p.playing)
