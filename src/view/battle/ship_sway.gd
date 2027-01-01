class_name ShipSway
extends RefCounted
## The weight of a ship in a battle: what its own broadside, a hit, a sharp turn and holes in one side do to it. It leans, swings back and
## comes to rest, a small one quicker and farther than a big one. Only to be seen: balls and captains know nothing of it.

## Never farther than that (radians), or the sea would come on board.
const MOST := 0.2
const PITCH := 0.09
## Lean to the outside for every m/s and radian/s of a turn, at the most, and towards a side full of holes.
const TURN := 0.055
const TURN_MOST := 0.13
const HOLED := 0.055
## What a whole broadside, a ball in the planks and one of the big gun do to a ship of middle size (radians per second).
const BROADSIDE := 0.52
const HIT := 0.075
const BIG_HIT := 0.2
const MIDDLE := 11.0
const DAMPS := 0.95

## + = its +x side is up; + = its bow is down.
var roll := 0.0
var pitch := 0.0
var _rolls := 0.0
var _pitches := 0.0
## Radians per second of its own swing, and how easily it is moved.
var _own := 2.0
var _light := 1.0


func _init(half_long := MIDDLE) -> void:
	_own = TAU / lerpf(2.7, 4.0, clampf((half_long - 6.0) / 11.0, 0.0, 1.0))
	# (a slow swing gathers a whole broadside, a quick one only a part of it)
	_light = pow(MIDDLE / half_long, 0.6) * _own / 1.85


## A gun of a side goes off: the ship is pushed the other way, above the water.
func bang(side: int, guns: int) -> void:
	_rolls += side * BROADSIDE * _light / maxi(guns, 1)


## Something hits that side, so far before the middle (-1..1).
func hit(side: int, ahead: float, big := false) -> void:
	_rolls += side * (BIG_HIT if big else HIT) * _light
	_pitches += ahead * 0.5 * (BIG_HIT if big else HIT) * _light


## turning: radians per second, + = towards its +x side; holed: -1 (all on the -x side) .. 1.
func step(delta: float, speed: float, turning: float, holed: float) -> void:
	var lean := clampf(turning * speed * TURN, -TURN_MOST, TURN_MOST) - holed * HOLED
	# small steps, or a slow phone would make it swing higher and higher
	var n := clampi(ceili(delta / 0.03), 1, 8)
	var d := minf(delta, 0.24) / n
	for i: int in n:
		_rolls += ((lean - roll) * _own * _own - _rolls * DAMPS) * d
		_pitches += (-pitch * _own * _own * 1.6 - _pitches * DAMPS * 1.4) * d
		roll = clampf(roll + _rolls * d, -MOST, MOST)
		pitch = clampf(pitch + _pitches * d, -PITCH, PITCH)


func lean_of() -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, pitch), Vector3.ZERO)
