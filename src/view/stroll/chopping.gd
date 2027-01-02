class_name Chopping
extends RefCounted
## The governor with an axe at the block: a ring closes on the log, and the stroke has to come when it fits. A clean stroke
## splits the log at once, a fair one cracks it, a bad one hits the block. In real seconds.

signal told(words: String)
signal hit(how: Hit)
signal split

enum State { IDLE, PLACE, AIM, SWING, HIT, SPLIT }
enum Hit { MISS, FAIR, CLEAN }

const PLACE_TIME := 0.7
const SWING_TIME := 0.2
const HIT_TIME := 0.6
const SPLIT_TIME := 0.9
## One closing of the ring (s), a little faster with every wood; where in it the stroke is right, and how near is near.
const ROUND := 1.6
const FASTER := 0.07
const RIGHT := 0.78
const CLEAN := 0.13
const FAIR := 0.28
## What a log endures.
const TOUGH := 3
const DAMAGE: Array[int] = [0, 2, 3]
const WORDS: Array[Array] = [
	["Obok! Pieniek udaje, że nic się nie stało.", "Pudło. Drwal akurat patrzył w inną stronę. Uff.", "W pieniek! Też drewno, ale nie to."],
	["Pękło, ale jeszcze się trzyma.", "Sęk się broni. Jeszcze raz!"],
	["Na pół! Jak masło.", "Czysto! Drwale kiwają głowami.", "Trzask! I po sęku."]]

var state := State.IDLE
var wood := 0
## Pieces this log gives.
var gives := 1
var part := 0.0
var cracked := 0
## Clean strokes in a row.
var streak := 0
var how := Hit.MISS
var rng := RandomNumberGenerator.new()
var _time := 0.0
var _long := 1.0


func busy() -> bool:
	return state != State.IDLE


func full() -> bool:
	return wood + gives > GovernorDeeds.LOAD


## A log comes on the block.
func start() -> void:
	if not busy() and not full():
		cracked = 0
		_go(State.PLACE, PLACE_TIME)


func stop() -> void:
	state = State.IDLE
	cracked = 0
	streak = 0


## The ring: 0 when it fits, up to 1 far too wide, below 0 too small. INF = there is none.
func ring() -> float:
	return (RIGHT - part) / RIGHT if state == State.AIM else INF


## What a stroke would do now.
func would() -> Hit:
	var off := absf(part - RIGHT) * _long
	return Hit.CLEAN if off <= CLEAN else Hit.FAIR if off <= FAIR else Hit.MISS


func strike() -> void:
	if state == State.AIM:
		how = would()
		_go(State.SWING, SWING_TIME)


## How high the axe is (0..1).
func lift() -> float:
	match state:
		State.PLACE:
			return smoothstep(0.4, 1.0, part)
		State.AIM:
			return 1.0
		State.SWING:
			return 1.0 - part * part
		State.HIT:
			return smoothstep(0.45, 1.0, part)
	return 0.0


func step(delta: float) -> void:
	if state == State.IDLE:
		return
	_time += delta
	part = _time / _long
	if part < 1.0:
		return
	part = 1.0
	match state:
		State.PLACE, State.HIT:
			_go(State.AIM, _round())
		State.AIM:
			_go(State.AIM, _round())
		State.SWING:
			cracked += DAMAGE[how]
			streak = streak + 1 if how == Hit.CLEAN else 0
			hit.emit(how)
			told.emit(WORDS[how][rng.randi() % WORDS[how].size()])
			_go(State.SPLIT, SPLIT_TIME) if cracked >= TOUGH else _go(State.HIT, HIT_TIME)
		State.SPLIT:
			wood += gives
			state = State.IDLE
			split.emit()


func _round() -> float:
	return ROUND - FASTER * wood


func _go(next: State, long: float) -> void:
	state = next
	_time = 0.0
	part = 0.0
	_long = long
