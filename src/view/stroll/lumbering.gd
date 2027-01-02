class_name Lumbering
extends RefCounted
## The governor fells a tree: some strokes at the trunk, each when the ring fits, until it falls; then some strokes at the
## branches, as fast as one likes; then two cuts, and three logs lie there. In real seconds.

signal told(words: String)
signal hit(how: Chopping.Hit)
## It begins to fall, it lies, it is cut up.
signal falls
signal lies
signal done

enum State { IDLE, AIM, SWING, HIT, FALL, LIMB, LIMB_SWING }
enum Stage { STANDS, BRANCHES, LOGS }

const SWING_TIME := 0.24
const LIMB_TIME := 0.34
const HIT_TIME := 0.5
const FALL_TIME := 2.9
## One closing of the ring (s), and how near is near enough.
const ROUND := 1.5
## What the trunk endures, and each of the two cuts.
const TRUNK := 10
const CUT := 3
const DAMAGE: Array[int] = [0, 2, 3]
## FellingView: how far a tree is cut up after all its branches, after the first cut, and at the end.
const SHARES: Array[float] = [0.52, 0.8, 1.0]
## Ticks of FellingView in a second of falling.
const TICKS := 3.5
const WORDS: Array[Array] = [
	["Siekiera odbiła się od kory. Drzewo nawet nie mrugnęło.", "Obok! Dzięcioł robi to lepiej.", "Pudło. Wiewiórka zakryła oczy."],
	["Wióry lecą!", "Dobrze, pień już to poczuł."],
	["Ale zamach! Aż szyszki zadzwoniły.", "Prosto w karb!", "Czysto! Drwale by tak chcieli."]]

var state := State.IDLE
var stage := Stage.STANDS
var part := 0.0
var damage := 0
## Pieces of the crown, those that are gone when it falls, strokes to take off the rest, those made, and cuts made.
var crowns := 4
var lost := 0
var strokes := 4
var gone := 0
var cuts := 0
var how := Chopping.Hit.MISS
## Seconds since it began to fall.
var since_fall := 0.0
var rng := RandomNumberGenerator.new()
var _time := 0.0
var _long := 1.0
var _shown := 0.0


func busy() -> bool:
	return state != State.IDLE


func start(p_crowns: int, p_strokes: int, p_lost := 0) -> void:
	crowns = p_crowns
	strokes = p_strokes
	lost = p_lost
	stage = Stage.STANDS
	damage = 0
	gone = 0
	cuts = 0
	since_fall = 0.0
	_shown = 0.0
	_go(State.AIM, ROUND)


## Goes on with a tree that lies already.
func resume() -> void:
	_go(State.LIMB if stage == Stage.BRANCHES else State.AIM, INF if stage == Stage.BRANCHES else ROUND)


func stop() -> void:
	state = State.IDLE


func ring() -> float:
	return (Chopping.RIGHT - part) / Chopping.RIGHT if state == State.AIM else INF


func would() -> Chopping.Hit:
	var off := absf(part - Chopping.RIGHT) * _long
	return Chopping.Hit.CLEAN if off <= Chopping.CLEAN else Chopping.Hit.FAIR if off <= Chopping.FAIR else Chopping.Hit.MISS


func strike() -> void:
	if state == State.AIM:
		how = would()
		_go(State.SWING, SWING_TIME)
	elif state == State.LIMB:
		_go(State.LIMB_SWING, LIMB_TIME)


func falling() -> bool:
	return state == State.FALL


## How far the axe is through its stroke, as the people's strokes go: back until 0.62, in the wood at 0.8.
func stroke() -> float:
	match state:
		State.AIM:
			return 0.62 * smoothstep(0.0, 0.5, part)
		State.SWING:
			return lerpf(0.64, 0.8, part)
		State.HIT:
			return 0.8 if part < 0.5 else 0.0
		State.LIMB_SWING:
			return 0.55 + 0.25 * minf(part / 0.6, 1.0)
	return 0.3


## How far the tree is cut through, or cut up (FellingView.Cut.share).
func share() -> float:
	return _shown


func _share() -> float:
	if stage == Stage.STANDS:
		return minf(0.05 + 0.95 * damage / TRUNK, 1.0) if damage else 0.0
	if stage == Stage.BRANCHES:
		var off := lost + float(crowns - lost) * gone / strokes
		return FellingView.BRANCHES * (off - 0.4) / crowns + 0.055 if off > 0.0 else 0.0
	return SHARES[cuts]


func step(delta: float) -> void:
	if since_fall > 0.0:
		since_fall += delta
	_shown = move_toward(_shown, _share(), delta * 0.9)
	if state == State.IDLE:
		return
	_time += delta
	part = _time / _long
	if part < 1.0:
		return
	part = 1.0
	match state:
		State.AIM, State.HIT:
			_go(State.AIM, ROUND)
		State.SWING:
			damage += DAMAGE[how]
			hit.emit(how)
			_after_hit()
		State.FALL:
			lies.emit()
			_go(State.LIMB, INF)
		State.LIMB_SWING:
			gone += 1
			hit.emit(Chopping.Hit.FAIR)
			if gone >= strokes:
				stage = Stage.LOGS
				damage = 0
				told.emit("Goły jak maszt! Teraz na kłody: rąb, gdy kółka się zejdą.")
				_go(State.AIM, ROUND)
			else:
				_go(State.LIMB, INF)


func _after_hit() -> void:
	if damage < (TRUNK if stage == Stage.STANDS else CUT):
		told.emit(WORDS[how][rng.randi() % WORDS[how].size()])
		_go(State.HIT, HIT_TIME)
	elif stage == Stage.STANDS:
		stage = Stage.BRANCHES
		_shown = 0.0
		since_fall = 0.001
		told.emit("Uwaga, leci!")
		falls.emit()
		_go(State.FALL, FALL_TIME)
	else:
		cuts += 1
		damage = 0
		if cuts == 2:
			state = State.IDLE
			_shown = 1.0
			done.emit()
		else:
			told.emit("Jedna jest! Jeszcze jedno cięcie.")
			_go(State.HIT, HIT_TIME)


func _go(next: State, long: float) -> void:
	state = next
	_time = 0.0
	part = 0.0
	_long = long
