class_name Manoeuvres
extends RefCounted
## What a good crew can do with a ship once in a while: a dash under all the canvas there is, and a turn on the anchor, almost on the spot.
## In real seconds, and only at the governor's helm.

## How much faster, for how long, and how long the crew rests afterwards (s).
const DASH := 1.5
const DASH_FOR := 5.0
const DASH_REST := 16.0
## The anchor: how fast a ship of 12 m comes round (radians/s), for how long at the most, and the rest until it is on board again.
const SWING := 0.95
const SWING_FOR := 2.8
const SWING_REST := 12.0
## Slower than this there is nothing the anchor could turn (m/s).
const NEEDS := 1.8

var dashing := 0.0
var swinging := 0.0
var _dash_rest := 0.0
var _swing_rest := 0.0
var _swing := 0.0


func begin() -> void:
	dashing = 0.0
	swinging = 0.0
	_dash_rest = 0.0
	_swing_rest = 0.0


func can_dash() -> bool:
	return _dash_rest <= 0.0 and swinging <= 0.0


func dash() -> void:
	dashing = DASH_FOR
	_dash_rest = DASH_FOR + DASH_REST


func can_anchor(helm: Helm) -> bool:
	return _swing_rest <= 0.0 and helm.speed >= NEEDS


## way: 1 = the bow comes round towards its +x side (left), -1 = to the right.
func anchor(helm: Helm, way: int) -> void:
	dashing = 0.0
	swinging = SWING_FOR
	_swing_rest = SWING_FOR + SWING_REST
	_swing = way * SWING * pow(6.0 / helm.half_long, 0.25) * sqrt(helm.nimble)


## The crew cuts the turn short.
func let_go() -> void:
	swinging = 0.0


## How far the ship will have come round in the end (radians).
func whole() -> float:
	return _swing * SWING_FOR * 0.9


## Before the helm takes its step.
func step(delta: float, helm: Helm) -> void:
	dashing = maxf(dashing - delta, 0.0)
	swinging = maxf(swinging - delta, 0.0)
	_dash_rest = maxf(_dash_rest - delta, 0.0)
	_swing_rest = maxf(_swing_rest - delta, 0.0)
	helm.haste = DASH if dashing > 0.0 else 1.0
	helm.swing = _swing if swinging > 0.0 else 0.0


## Share of the rest that is still to come (0 = ready); while it works: 1.
func dash_rest() -> float:
	return clampf(_dash_rest / DASH_REST, 0.0, 1.0)


func swing_rest() -> float:
	return clampf(_swing_rest / SWING_REST, 0.0, 1.0)
