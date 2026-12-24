class_name Idling
extends RefCounted
## What people do while they only stand somewhere: small gestures with pauses between them, picked for the person, the
## season and the time of day. Only for the eye; the numbers are poses of citizen.gdshader (whole = the gesture,
## the rest = how much of it is over).

const STRETCH := 80
const SCRATCH := 82
const HIPS := 84
const BROW := 86
const FAR := 88
const CROSSED := 90
const YAWN := 92
const COLD := 94
const TALK := 96
const LISTEN := 98
const HOP := 100
const WHIRL := 102
const STICK := 104
## On the knees, looking at something small in the grass (beetles, mostly).
const BEETLE := 60
## Without a coat in the cold.
const BLOW := 128
const SHIVER := 130
const STAMP := 132
const AT_FIRE := 134

const SECONDS: Dictionary[int, float] = {STRETCH: 3.4, SCRATCH: 2.6, HIPS: 5.0, BROW: 2.4, FAR: 4.2, CROSSED: 5.0, YAWN: 2.8,
	COLD: 3.2, HOP: 2.0, WHIRL: 2.8, STICK: 6.0, BEETLE: 5.5, BLOW: 3.0, SHIVER: 3.4, STAMP: 2.8}
## A new choice this often (s); a part of the choices is just standing.
const EVERY := 7.0
const STILL := 0.3
## How long one of two people talks before the other does.
const TURN := 3.6


## The gestures somebody may make now.
static func choices(c: Citizen, season: int, hour: int, cold := false) -> Array[int]:
	if cold:
		return [BLOW, SHIVER, STAMP, COLD, BLOW]
	if c.stage == Citizen.Stage.CHILD:
		if season == 3:
			return [HOP, WHIRL, COLD, COLD, FAR]
		return [HOP, WHIRL, BEETLE, HOP, SCRATCH, FAR]
	var out: Array[int] = [SCRATCH, HIPS, FAR, CROSSED, STRETCH]
	if c.stage == Citizen.Stage.ELDER:
		out = [STICK, STICK, STICK, FAR, SCRATCH]
	if hour < 8 or hour >= 20:
		out.append_array([YAWN, YAWN, STRETCH])
	if season == 3:
		out.append(COLD)
	elif season == 1 and hour >= 10 and hour < 18:
		out.append_array([BROW, BROW])
	return out


## The pose of somebody who has been standing for so many seconds.
static func pose(c: Citizen, since: float, season: int, hour: int, cold := false) -> float:
	var t := since - 0.8 - (c.id * 37 % 30) / 10.0
	if t < 0.0:
		return 0.0
	var pick := hash(Vector3i(c.id, floori(t / EVERY), c.appearance_seed)) & 0x7fffffff
	if pick % 100 < STILL * (35 if cold else 100):
		return 0.0
	var all := choices(c, season, hour, cold)
	@warning_ignore("integer_division")
	var kind := all[pick / 100 % all.size()]
	var part := fmod(t, EVERY) / SECONDS[kind]
	return kind + part * 0.998 if part < 1.0 else 0.0


## Two people talking: one tells something, the other listens, then the other way round. `time` in seconds.
static func chat_pose(id: int, other: int, time: float) -> float:
	var t := time / TURN + mini(id, other) * 0.37
	var first := floori(t) % 2 == 0
	return (TALK if first == (id < other) else LISTEN) + fmod(t, 1.0) * 0.998
