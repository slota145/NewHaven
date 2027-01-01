class_name ReliefShow
extends RefCounted
## How the changing of the guard looks (GuardRelief), by the seconds since it began: the orders, the greeting, both rows
## walk towards each other, the lamp goes from hand to hand, they pass, turn round, and greet once more. A gull has joined
## the row of those who come. Nobody has asked it to.

const SECOND := 0.29
const LONG := (GuardRelief.PARADE.y - GuardRelief.PARADE.x) * SECOND
## Seconds: the first greeting, off they go, in the middle, the lamp changes hands, on they go, there, turned, the last greeting.
const GREET := 2.6
const GO := 5.8
const MEET := 7.2
const GIVE := 9.0
const PASS := 10.6
const THERE := 13.2
const TURNED := 14.0
const AGAIN := 14.4
const DONE := 17.6
const CLOSE := 0.5
const ASIDE := 0.35
const STEP := 1.1
const WAVES := 17.0
const DRUM := 78.0
const BEAT := 0.72


## [place on the ground, how it is turned there (0 = along x, towards y), the pose] of a part at t seconds.
static func look(part: int, t: float, id := 0) -> Array:
	if part == GuardRelief.LEADER:
		var pose := WatchView.ATTENTION + fposmod(t / 7.0, 1.0) * 0.998
		if t >= 0.0 and t < GREET or t >= PASS - 1.0 and t < THERE or t >= DONE:
			pose = WatchView.ORDERS + fposmod(t / 2.9, 1.0) * 0.998
		elif t >= AGAIN:
			pose = WatchView.SALUTE + clampf((t - AGAIN) / (DONE - AGAIN), 0.0, 1.0) * 0.998
		return [GuardRelief.LEADS, 0.0, pose]
	if part == GuardRelief.DRUMMER:
		return [GuardRelief.DRUMS, -0.25, DRUM + (fposmod(t / BEAT, 1.0) * 0.998 if drums(t) else 0.0)]
	var comes := part >= GuardRelief.PAIRS
	var side := 1.0 if comes else -1.0
	var x := GuardRelief.ROWS[part % GuardRelief.PAIRS]
	var at := Vector2(x, side * GuardRelief.APART)
	# looks at the other row
	var turn := -side * PI * 0.5
	var walked := 0.0
	var pose := 0.0
	if t >= GO:
		walked = smoothstep(GO, MEET, t) * (GuardRelief.APART - CLOSE) + smoothstep(PASS, THERE, t) * (GuardRelief.APART + CLOSE)
		at.y = side * (GuardRelief.APART - walked)
		# each keeps to their right
		at.x -= side * ASIDE * smoothstep(PASS, PASS + 0.7, t) * (1.0 - smoothstep(THERE - 0.7, THERE, t))
		turn += PI * smoothstep(THERE, TURNED, t)
	var lamp := comes if t >= GIVE else not comes
	var steps := fposmod(walked / STEP, 1.0) * 0.998
	if t >= GO and t < MEET or t >= PASS and t < THERE:
		pose = (WatchView.LAMP if lamp else WatchView.MARCH) + steps
	elif t >= MEET and t < PASS:
		# held up between them; whoever gives it lets go, whoever takes it lifts it
		pose = WatchView.LAMP_UP + (clampf((t - MEET) / (GIVE - MEET), 0.0, 1.0) * 0.5 if not comes else 0.5 + clampf((t - GIVE) / (PASS - GIVE), 0.0, 1.0) * 0.498) if lamp else WatchView.ATTENTION
	elif t >= GREET and t < GO or t >= AGAIN and t < DONE:
		var u := (t - GREET) / (GO - GREET) if t < GO else (t - AGAIN) / (DONE - AGAIN)
		pose = (WatchView.LAMP_UP if lamp else WatchView.SALUTE) + clampf(u, 0.0, 1.0) * 0.998
	elif t >= DONE and not comes:
		pose = WAVES + fposmod(t * 1.3 + id * 0.3, 1.0) * 0.998
	elif lamp:
		pose = WatchView.LAMP_UP
	elif t < 0.0 and comes and part == GuardRelief.PAIRS + 1 or t < 0.0 and part == 0:
		# the last ones of a long day nod off where they stand, until the first order
		pose = WatchView.DOZE + clampf(0.45 + t * 0.01, 0.1, 0.8)
	else:
		pose = WatchView.ATTENTION + fposmod(t / 7.0 + id * 0.3, 1.0) * 0.998
	return [at, turn, pose]


static func drums(t: float) -> bool:
	return t >= 0.0 and t < GREET or t >= GO - 0.6 and t < MEET or t >= PASS - 0.4 and t < THERE or t >= DONE


## The gull at the end of the row: [place, turn, how high it hops, how far it leans].
static func gull(t: float) -> Array:
	var w := 0.0 if t < GO else smoothstep(GO + 0.3, MEET + 0.4, t) * (GuardRelief.APART - CLOSE) + smoothstep(PASS + 0.3, THERE + 0.5, t) * (GuardRelief.APART + CLOSE)
	var moves := t > GO + 0.3 and t < MEET + 0.4 or t > PASS + 0.3 and t < THERE + 0.5
	var greets := 0.35 * (smoothstep(GREET + 0.5, GREET + 0.9, t) * (1.0 - smoothstep(GO - 0.9, GO - 0.5, t)) + smoothstep(AGAIN + 0.5, AGAIN + 0.9, t) * (1.0 - smoothstep(DONE - 0.9, DONE - 0.5, t)))
	return [Vector2(2.85, GuardRelief.APART - w), -PI * 0.5 + PI * smoothstep(THERE + 0.5, THERE + 0.9, t), 0.13 * absf(sin(w * 7.0)) if moves else 0.0, greets]
