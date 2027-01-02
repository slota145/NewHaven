class_name Throwing
extends RefCounted
## The governor at the potter's wheel: a lump that has to run true under quiet hands, walls that give way where a finger presses
## and a rim that can be drawn up, water before the clay dries, paint while the wheel turns, and the kiln with its fire. Nothing
## is lost: what sinks into itself is a bowl for a while. In real seconds, metres and degrees Celsius.

signal told(words: String)
signal watered
signal slumped
signal fed
## On to the next kind of work.
signal turned
signal done

enum Stage { CENTRE, THROW, PAINT, KILN, SHOWN }
enum Tool { BRUSH, GULL, SHIP }

## How fast it turns while it is made, and while it is painted (radians in a second).
const FAST := 9.0
const SLOW := 1.5
## Quiet hands bring the lump to the middle in some seconds; a hand that moves faster than this (m/s) does not.
const TRUES := 0.34
const QUIET := 0.12
const TRUE := 0.05
## How fast clay gives way (m/s), how fast it dries, and when it does not want any more.
const GIVES := 0.17
const DRIES := 0.055
const DRY := 0.25
## Hasty hands make it sway, more so when it is high and thin; at 1 it sinks.
const SWAYS := 0.5
const CALMS := 0.3
## The fire: what a log adds, how fast it burns down, and the heat that is right, for so long.
const LOG := 0.2
const BURNS := 0.055
const COLD := 20.0
const HOT := 1250.0
const RIGHT := Vector2(880, 1040)
const BAKES := 7.0
const SHARES: Array[float] = [0.45, 0.25, 0.3]
const SLUMPED: Array[String] = ["Klap! No to… popielniczka. Podnieś ją, glina wszystko wybacza.", "Usiadło z wrażenia. Spokojnie, od dołu do góry.", "Plask. Garncarz udaje, że nie patrzył."]

var pot: ThrownPot
var stage := Stage.CENTRE
## How far the clay is turned, how far it is from the middle (1 = all askew), how much it sways, how wet it is.
var turn := 0.0
var askew := 1.0
var sway := 0.0
var wet := 1.0
## A hand is on it at this height, so far from the axis (m).
var held := false
var at := Vector2.ZERO
var rim := false
## What the hand has moved and the clay has not followed yet (m: outwards, up).
var push := Vector2.ZERO
var _last := Vector2.ZERO
var _fast := 0.0
var slumps := 0
var spins := true
var colour := 1
var tool := Tool.BRUSH
var _dot := Vector2i(-1, -1)
var fuel := 0.0
var heat := COLD
var baked := 0.0
var scorched := 0.0
var rng := RandomNumberGenerator.new()
var _warned := false


func start(kind: int) -> void:
	pot = ThrownPot.new(kind)
	stage = Stage.CENTRE
	askew = 1.0
	sway = 0.0
	wet = 1.0
	held = false
	slumps = 0
	spins = true
	fuel = 0.0
	heat = COLD
	baked = 0.0
	scorched = 0.0


# --- hands ------------------------------------------------------------------------------------------------------

## place: m from the axis (always > 0 outwards) and above the wheel; dots: where that is on the painted side.
func hold(place: Vector2, dots := Vector2i(-1, -1)) -> void:
	if not held:
		_last = place
		at = place
		push = Vector2.ZERO
		rim = place.y > pot.high * 0.9 - 0.01
		_dot = Vector2i(-1, -1)
	held = true
	push = (push + place - at).clampf(-0.07, 0.07)
	at = place
	if stage == Stage.PAINT:
		_paint(dots)


func let_go() -> void:
	held = false
	rim = false
	_dot = Vector2i(-1, -1)


func water() -> void:
	if stage == Stage.THROW and wet < 0.97:
		wet = 1.0
		_warned = false
		watered.emit()


func _paint(dots: Vector2i) -> void:
	if dots.y < 0 or dots == _dot:
		return
	if tool != Tool.BRUSH:
		if _dot.y < 0:
			pot.stamp(dots.x, dots.y, ThrownPot.GULL if tool == Tool.GULL else ThrownPot.SHIP, colour)
		_dot = dots
		return
	# all the dots since the last moment, the short way around
	var from := dots if _dot.y < 0 else _dot
	var x := wrapi(dots.x - from.x, -ThrownPot.AROUND / 2, ThrownPot.AROUND / 2)
	var n := maxi(maxi(absi(x), absi(dots.y - from.y)), 1)
	for i: int in n + 1:
		pot.dot(from.x + roundi(float(x * i) / n), from.y + roundi(float((dots.y - from.y) * i) / n), colour)
	_dot = dots


# --- from one work to the next ----------------------------------------------------------------------------------

func to_paint() -> void:
	if stage == Stage.THROW:
		_go(Stage.PAINT, "Przeschło. (Udajmy, że minęła noc.) Wybierz farbę i przytrzymaj pędzel, koło zrobi resztę.")


func to_kiln() -> void:
	if stage == Stage.PAINT:
		fuel = 0.3
		_go(Stage.KILN, "Do pieca! Dokładaj drewna i trzymaj żar w złotej ramce.")


func open() -> void:
	if stage == Stage.KILN and baked >= BAKES:
		_go(Stage.SHOWN, "")
		done.emit()


func _go(to: Stage, words: String) -> void:
	let_go()
	stage = to
	told.emit(words)
	turned.emit()


func feed() -> void:
	if stage == Stage.KILN and baked < BAKES:
		fuel = minf(fuel + LOG, 1.0)
		fed.emit()


## 0..100 for the shape, the quiet hand and the fire.
func marks() -> Array[int]:
	return [roundi(pot.likeness() * 100.0), roundi(clampf(1.0 - slumps * 0.22 - sway * 0.3, 0.0, 1.0) * 100.0), roundi(clampf(1.0 - scorched * 0.14, 0.0, 1.0) * 100.0)]


func all_marks() -> int:
	var sum := 0.0
	var each := marks()
	for i: int in SHARES.size():
		sum += SHARES[i] * each[i]
	return roundi(sum)


# --- time -------------------------------------------------------------------------------------------------------

func speed() -> float:
	return FAST if stage <= Stage.THROW else SLOW if stage == Stage.PAINT and spins else 0.0


func step(delta: float) -> void:
	turn = fposmod(turn + speed() * delta, TAU)
	var moved := at.distance_to(_last) / maxf(delta, 0.001) if held else 0.0
	_last = at
	_fast = lerpf(_fast, moved, 1.0 - exp(-delta * 12.0)) if held else 0.0
	match stage:
		Stage.CENTRE:
			if held:
				askew = clampf(askew + (-TRUES if _fast < QUIET else 0.15) * delta, 0.0, 1.0)
				if askew <= TRUE:
					askew = 0.0
					_go(Stage.THROW, "Stoi jak zaklęta! Teraz złap brzeg i ciągnij w górę.")
		Stage.THROW:
			_throw(delta)
		Stage.KILN:
			_bake(delta)


func _throw(delta: float) -> void:
	wet = maxf(wet - DRIES * delta * (1.0 if held else 0.25), 0.0)
	if not held:
		sway = maxf(sway - CALMS * delta, 0.0)
		return
	var soft := smoothstep(0.05, DRY + 0.15, wet)
	var much := GIVES * soft * delta
	# the clay goes where the hand has gone, never to where it happens to be
	var out := clampf(push.x, -much, much)
	push.x -= out
	if rim:
		var up := clampf(push.y, -much, much)
		push.y -= up
		pot.draw_rim(pot.high + up, pot.radius(1.0) + out, much)
	else:
		push.y = 0.0
		pot.press(at.y / pot.high, pot.radius(at.y / pot.high) + out, absf(out))
	# thin and high clay minds more
	var weak := clampf(0.011 / pot.wall(), 0.25, 1.6)
	var hasty := maxf(_fast - 0.28, 0.0) * 1.6 + (0.5 if wet < DRY else 0.0)
	sway = clampf(sway + (SWAYS * hasty * weak - CALMS * 0.45) * delta, 0.0, 1.0)
	if wet < DRY and not _warned:
		_warned = true
		told.emit("Glina wysycha i szarpie. Zwilż ją!")
	if sway >= 1.0:
		slumps += 1
		sway = 0.25
		pot.slump()
		let_go()
		told.emit(SLUMPED[rng.randi() % SLUMPED.size()])
		slumped.emit()


func _bake(delta: float) -> void:
	fuel = maxf(fuel - BURNS * (0.5 + fuel) * delta, 0.0)
	heat = lerpf(heat, COLD + (HOT - COLD) * sqrt(fuel), 1.0 - exp(-0.55 * delta))
	if baked >= BAKES:
		return
	if heat >= RIGHT.x and heat <= RIGHT.y:
		baked += delta
		_warned = false
	elif heat > RIGHT.y + 25.0:
		scorched += delta
		if not _warned:
			_warned = true
			told.emit("Za gorąco, farba zaczyna płynąć! Poczekaj z drewnem.")
	if baked >= BAKES:
		told.emit("Gotowe! Otwieraj i zobacz, co wyszło.")
