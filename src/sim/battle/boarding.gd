class_name Boarding
extends RefCounted
## Two ships side by side on ropes, and the governor against the captain of the ravens, with ladles. A stroke is always
## announced: it comes from the left, the right or from above, and whoever holds the ladle there in time has parried it. Then
## the other one is open for a moment. Nobody is hurt, and whoever loses only hops back to their own ship.
## Everything counts in steps of the battle (SeaBattle).

enum Phase { HOOKS, PULL, DUEL, WON, LOST, CUT }
enum Move { WAIT, SWING, OPEN, STRUCK, OUCH, BONK }
enum From { LEFT, TOP, RIGHT }

## Hooks fly, the ships come together, and the end is looked at (steps).
const FLY := 32
const PULL_MOST := 20 * 8
const ENDS := 50
## Ships are drawn to each other so fast (m/s, rad/s).
const PULLS := 3.6
const TURNS := 0.45
const GAP := 0.55
## The governor swings over on a rope.
const OVER := 26
## Between two strokes, how long the other one stays open, and after a hit (steps).
const WAITS := 11
const OPEN := 27
const OUCH := 19
const BONK := 17
## Share of a swing after which the ladle comes down (it lands at the end).
const FALLS := 0.72
## A ladle held up stays there so long, then it may move again after a moment; who strikes at nothing has to get up first.
const GUARD := 15
const AFTER_GUARD := 5
const TRIPS := 13
const HATS := 3
## The same ship is not boarded again so soon.
const AGAIN := 20 * 40
const AGAIN_CUT := 20 * 15

var phase := Phase.HOOKS
## Steps in this phase, and in this move.
var since := 0
var age := 0
var ours: BattleShip
var theirs: BattleShip
## On which side of ours they are (1 = +x), and we of them; whether both bows point the same way.
var side := 1
var their_side := -1
var same_way := true
var move := Move.WAIT
var from := From.TOP
## A feint: the ladle changes its mind once.
var feint := -1
var turned := false
## How long their swings take (steps), how often they feint.
var swing := 20
var tricks := 0.0
var hats := HATS
var bonks := 0
var needed := 3
## Where our ladle is (-1 = down), since and until when.
var guard := -1
var guarded := 0
var idle_until := 0
## When we have last struck at something or at nothing (steps of the duel).
var struck := -99
var clock := 0
var _in_row := 0
var _number := 0
var _strokes := 0


func _init(us: BattleShip, them: BattleShip, number: int) -> void:
	ours = us
	theirs = them
	_number = number
	var l := WarHull.within(Vector3(them.at.x, 0, them.at.y), us.at, us.yaw)
	side = 1 if l.x > 0.0 else -1
	same_way = cos(them.yaw - us.yaw) > 0.0
	their_side = -side if same_way else side
	# who has had enough already needs fewer bonks; good captains are quick and full of tricks
	needed = 3 + roundi(them.health() * 2.0)
	var errs := them.captain.errs if them.captain else 9.0
	swing = roundi(lerpf(17.0, 27.0, clampf((errs - 4.5) / 4.5, 0.0, 1.0)))
	tricks = clampf((8.0 - errs) * 0.1, 0.0, 0.3)


func over() -> bool:
	return phase >= Phase.WON


func in_it(s: BattleShip) -> bool:
	return s == ours or s == theirs


## Shares of the swing under way, and of the time they stay open.
func part() -> float:
	return clampf(age / float(length()), 0.0, 1.0)


func length() -> int:
	match move:
		Move.SWING:
			return swing + (roundi(swing * 0.4) if turned else 0)
		Move.OPEN:
			return OPEN
		Move.OUCH:
			return OUCH
		Move.BONK, Move.STRUCK:
			return BONK
	return WAITS


# --- the governor -------------------------------------------------------------------------------------------------

func parry(to: int) -> void:
	if phase != Phase.DUEL or clock < idle_until or move in [Move.OUCH, Move.BONK]:
		return
	guard = to
	guarded = clock
	idle_until = clock + AFTER_GUARD


## true = it has hit.
func strike(events: Array[Array]) -> bool:
	if phase != Phase.DUEL or move in [Move.OUCH, Move.BONK] or clock - struck < TRIPS:
		return false
	struck = clock
	guard = -1
	if move != Move.OPEN:
		idle_until = clock + TRIPS
		events.append([&"whiff", ours.id])
		return false
	bonks += 1
	_turn_to(Move.BONK)
	events.append([&"bonk", theirs.id, bonks >= needed])
	return true


func let_go() -> void:
	if phase < Phase.WON:
		_go(Phase.CUT)


# --- a step -------------------------------------------------------------------------------------------------------

func _go(to: Phase) -> void:
	phase = to
	since = 0


func _turn_to(what: Move) -> void:
	move = what
	age = 0


func step(events: Array[Array]) -> void:
	since += 1
	match phase:
		Phase.HOOKS:
			if since >= FLY:
				_go(Phase.PULL)
				events.append([&"hooked", theirs.id])
		Phase.PULL:
			if _draw_near() and since >= OVER or since >= PULL_MOST:
				_go(Phase.DUEL)
				_turn_to(Move.WAIT)
				age = -12  # a bow before it begins
				events.append([&"duel", theirs.id])
		Phase.DUEL:
			_draw_near()
			_duel(events)


## Hull to hull: they come, we stay. true = they are there.
func _draw_near() -> bool:
	var dt := SeaBattle.STEP_SECONDS
	theirs.speed = move_toward(theirs.speed, 0.0, 5.0 * dt)
	theirs.turning = 0.0
	theirs.shoved = Vector2.ZERO
	var to := ours.yaw if same_way else wrapf(ours.yaw + PI, -PI, PI)
	var turn := wrapf(to - theirs.yaw, -PI, PI)
	theirs.yaw = wrapf(theirs.yaw + clampf(turn, -TURNS * dt, TURNS * dt), -PI, PI)
	var wide := ours.hull.half_width + theirs.hull.half_width + GAP
	# as long as they lie across there is more of them
	wide += absf(sin(turn)) * theirs.hull.half_long * 0.8
	var l := WarHull.within(Vector3(theirs.at.x, 0, theirs.at.y), ours.at, ours.yaw)
	var place := WarHull.out_of(Vector3(side * wide, 0, clampf(l.z, -2.0, 2.0)), ours.at, ours.yaw)
	var goal := Vector2(place.x, place.z)
	theirs.at = theirs.at.move_toward(goal, (PULLS + ours.speed) * dt)
	return theirs.at.distance_to(goal) < 0.15 and absf(turn) < 0.03


func _luck(what: int) -> float:
	return RegionGenerator.hash01(_number + 211, _strokes, what)


func _duel(events: Array[Array]) -> void:
	clock += 1
	age += 1
	if guard >= 0 and clock - guarded > GUARD:
		guard = -1
	match move:
		Move.WAIT:
			if age >= WAITS:
				_strokes += 1
				from = mini(int(_luck(1) * 3.0), 2) as From
				turned = false
				feint = (int(from) + 1 + int(_luck(3) * 1.99)) % 3 if _luck(2) < tricks else -1
				_turn_to(Move.SWING)
				events.append([&"swing", theirs.id, from])
		Move.SWING:
			if feint >= 0 and not turned and age >= roundi(swing * 0.5):
				turned = true
				from = feint as From
				events.append([&"swing", theirs.id, from])
			if age < length():
				return
			if guard == from:
				events.append([&"clack", theirs.id, from])
				_in_row += 1
				# the more bonks they have had, the harder they try
				if _in_row > (1 if bonks >= 2 and _luck(4) < 0.5 else 0):
					_in_row = 0
					_turn_to(Move.OPEN)
				else:
					_turn_to(Move.WAIT)
			else:
				_in_row = 0
				hats -= 1
				guard = -1
				_turn_to(Move.OUCH)
				events.append([&"bonk", ours.id, hats <= 0])
		Move.OPEN:
			if age >= OPEN:
				_turn_to(Move.WAIT)
		Move.OUCH:
			if age >= OUCH:
				if hats <= 0:
					_go(Phase.LOST)
				_turn_to(Move.WAIT)
		Move.BONK:
			if age >= BONK:
				if bonks >= needed:
					_go(Phase.WON)
				_turn_to(Move.WAIT)
