class_name SeaBattle
extends RefCounted
## A battle on the open sea, far beyond the region. It is a small world of its own: the settlement stands still meanwhile
## and waits, and learns only how it ended (GovernorBattlesCommand). It goes in steps of its own, STEPS of them in what is a
## tick for the guns, so Gunnery and Cannonade count the same here as in the bay. Nothing of it is saved: whoever leaves the
## game in the middle finds the ship in the bay again.

enum State { FIGHT, WON, LOST }
## What the governor tells the captains of the other ships of ours: in a line behind me, everybody at one of them, keep back.
enum Orders { FOLLOW, ATTACK, BACK }

const STEPS := 6
const STEP_SECONDS := 0.05
const TICK_SECONDS := STEPS * STEP_SECONDS
## Loading a side of ours, after its smoke is gone (ticks).
const LOADS := 27
## The big gun of a gunboat takes longer, and its ball starts from higher up.
const BIG_LOADS := 14
const BIG_GUN_AT := 2.0
## The guns stand so high (m), and a ball is this much of a ball.
const GUNS_AT := 1.2
const UPPER_AT := 2.9
const BALL := 0.25
## How far beside the ship as it will be the governor may aim, and the gunners still understand (m).
const HELPS := 13.0
## A ball that comes in over the stern flies through the whole ship: so much more it does, and to ours (the crew has moved the pots).
const RAKE := 2.5
const RAKE_US := 1.5
## Running into an enemy bow first: from this speed between the two (m/s), strength lost for every m/s above SOFT, how much of that the
## own ship feels, and steps until it can be done again.
const RAM_FROM := 3.0
const RAM := 5.0
const SOFT := 1.5
const RAM_OWN := 0.35
const RAM_AGAIN := 20 * 5
const RECOIL := -1.2
## Numbers of holes no ball has made.
const RAM_BALL := 1000000
## As in the bay (the ships of the governor and of the captains are equally quick).
const TOP := 6.2
const SET := 0.55
const EASE := 1.1
const TURN := 0.52
## A ball sets something on fire now and then, so many fires at once; a fire never takes the last of a ship.
const FIRE := 0.16
const FIRES := 2
const SINGED := 1
## The powder the ravens have left on deck: from which health on a ball finds it, how often, how long it hisses (steps), and what it
## costs, a share of the strength the ship was built with.
const KEG_FROM := 0.5
const KEG := 0.45
const HISSES := 54
const KEG_HURTS := 0.14
const KEG_BALL := 2000000
## Beginning: how far away the other one is (m).
const MEETING := 125.0
## How much farther away the next one is.
const LATER := 90.0
## Our ship keeps out of every other hull by so much (m).
const GAP := 0.7
## Hooks fly so far between two hulls (m), and only from ships that go about the same way at about the same pace (m/s).
const HOOKS := 12.0
## On a ship shorter than this (half, m) nobody can swing a ladle without hitting the mast.
const DUEL_DECK := 6.0
const HOOK_PACE := 4.6
const HOOK_ASLANT := 0.8
## A raven that has had enough tries to ram us too, once: with this much left (and with its mast), from so near (m), for so
## long (steps). It hurts us a little, and its own mast comes down.
const CHARGES := Vector2(0.35, 0.56)
const CHARGE_FROM := 68.0
const CHARGE_LASTS := 20 * 12
const CHARGE_PUSH := 1.45
const CHARGE_HURTS := 7
## Friends keep farther apart, so that their yards do not catch.
const FRIENDS := 13.0
## How our own captains shoot and load: well, but the governor does it better.
const ERRS := 6.5
const LOADING := 38
## Loading beside the ship of the admiral (WarHull.admiral), against other days.
const ADMIRAL := 0.8


class Ball:
	extends RefCounted
	var from_ship := 0
	var gun := 0
	var side := 1
	var from := Vector3.ZERO
	var to := Vector2.ZERO
	## In steps: when it leaves the gun, how long it is in the air.
	var starts := 0
	var takes := 1
	var flies := false
	## It has been through the sails.
	var through := false
	var id := 0

	func place(step: float) -> Vector3:
		var u := (step - starts) / takes
		var reach := Vector2(from.x - to.x, from.z - to.y).length()
		return from.lerp(Vector3(to.x, 0.0, to.y), u) + Vector3(0, 4.0 * reach * Cannonade.ARCH * u * (1.0 - u), 0)


var state := State.FIGHT
var sky := SeaSky.Kind.DAY
## x, z, radius (m).
var rocks: Array[Vector3] = []
var orders := Orders.FOLLOW
## The ship the governor is on.
var flag := 1
var steps := 0
var ships: Array[BattleShip] = []
var balls: Array[Ball] = []
## What has happened since somebody last looked, for the picture and the ears: [what, ship, …].
var events: Array[Array] = []
## Broadsides and hits of ours.
var fired := 0
var hits := 0
## Of those: through the stern; and enemies run into.
var raked := 0
var rammed := 0
## The governor boards a raven (null = not now), and cabins searched for spoons (and gold) so far.
var boarding: Boarding
var cabins := 0
## Ships that were boarded in vain: not again before that step.
var _not_before: Dictionary[int, int] = {}
var _ram_after := 0
var _seed := 0
var _drawn := 0
var _balls := 0


func _init(p_seed := 0) -> void:
	_seed = p_seed


## One of our ships against those of the Raven Brotherhood the king has heard of (without a commission: just one), somewhere
## ahead of it. A second one comes a little later. mates: other ships of ours, with their captains, in a line behind it; the
## more of them, the more ravens come to have a look (Commissions.ships_of).
static func meeting(p_seed: int, ours: Boat, pose: Vector3, commission: CommissionDef = null, mates: Array[Boat] = []) -> SeaBattle:
	var b := SeaBattle.new(p_seed)
	var me := b.join(ours, BattleShip.Team.OURS, Vector2(pose.x, pose.y), pose.z)
	b._line_up(me, mates)
	if commission == null:
		commission = CommissionDef.new()
		commission.ships = [NAMES[absi(p_seed) % NAMES.size()]]
	var turn := 0.5 if b.chance() < 0.5 else -0.5
	var names := Commissions.ships_of(commission, mates.size())
	for i: int in names.size():
		var them := b._raven(&"brig", names[i], i, me.at, pose.z, turn)
		them.captain = _captain(commission.errs, commission.loads, commission.hurry)
		them.strength = commission.strength
	b.under(commission.sky, commission.rocks)
	return b


## A battle just for trying ships out: the first of ours is the governor's, and there need not be any raven.
static func trial(p_seed: int, plan: BattlePlan, ours: Array[Boat], pose: Vector3) -> SeaBattle:
	var b := SeaBattle.new(p_seed)
	var me := b.join(ours[0], BattleShip.Team.OURS, Vector2(pose.x, pose.y), pose.z)
	b._line_up(me, ours.slice(1))
	var turn := 0.5 if b.chance() < 0.5 else -0.5
	var skill: Array = BattlePlan.SKILL[plan.ravens]
	for i: int in plan.theirs.size():
		var them := b._raven(plan.theirs[i], NAMES[(absi(p_seed) + i) % NAMES.size()], i, me.at, pose.z, turn)
		if plan.ravens != BattlePlan.Ravens.TARGETS:
			them.captain = _captain(skill[0], skill[1], skill[2])
		them.strength = roundi(them.hull.strength * (skill[3] as float))
	b.under(plan.sky if plan.sky != BattlePlan.ANY else absi(hash(p_seed + 5)) % SeaSky.Kind.size(), plan.rocks)
	return b


## The weather of this battle, and its rocks.
func under(kind: int, with_rocks: bool) -> void:
	sky = kind as SeaSky.Kind
	rocks.clear()
	if with_rocks:
		var starts: Array[Vector2] = []
		for s: BattleShip in ships:
			starts.append(s.at)
		rocks = SeaSky.scatter(_seed, flagship().at + flagship().ahead() * 60.0, starts)


## The rock a ball would hit there (Vector3.ZERO = none).
func rock_at(p: Vector3) -> Vector3:
	for r: Vector3 in rocks:
		var away := Vector2(r.x, r.y).distance_to(Vector2(p.x, p.z))
		if away < r.z and p.y < SeaSky.height(r.z, away):
			return r
	return Vector3.ZERO


## A ball from there to there ends at a rock.
func rock_between(from: Vector2, to: Vector2, gun_height := GUNS_AT) -> bool:
	if rocks.is_empty():
		return false
	var reach := from.distance_to(to)
	for i: int in range(1, 24):
		var u := i / 24.0
		var at := from.lerp(to, u)
		if rock_at(Vector3(at.x, gun_height * (1.0 - u) + 4.0 * reach * Cannonade.ARCH * u * (1.0 - u), at.y)) != Vector3.ZERO:
			return true
	return false


static func _captain(errs: float, loads: int, hurry: float) -> Captain:
	var c := Captain.new()
	c.errs = errs
	c.loads = loads
	c.hurry = hurry
	return c


## The other ships of ours, in a line behind the first.
func _line_up(me: BattleShip, mates: Array[Boat]) -> void:
	var last := me
	for boat: Boat in mates:
		var s := join(boat, BattleShip.Team.OURS, Vector2.ZERO, me.yaw)
		s.at = last.at - last.ahead() * (last.hull.half_long + s.hull.half_long + Captain.LINE)
		s.speed = 3.0
		s.sail = 0.6
		s.captain = _captain(ERRS, LOADING, 0.9)
		last = s


## The next ship of the Raven Brotherhood: they come two by two, from both sides, the later ones farther out.
func _raven(kind: StringName, name: String, i: int, from: Vector2, yaw: float, turn: float) -> BattleShip:
	var raven := Boat.new()
	raven.kind = kind
	raven.corsair = true
	raven.name = name
	var hull := WarHull.of(kind)
	raven.guns = 1 if hull.bow_gun else hull.guns * 2
	@warning_ignore("integer_division")
	var aside := yaw + turn * (1.0 if i % 2 == 0 else -1.0) * (1.0 + 0.5 * (i / 2))
	return join(raven, BattleShip.Team.RAVENS, from + Vector2(sin(aside), cos(aside)) * (MEETING + (LATER * i if i < 2 else LATER + 45.0 * (i - 1))), aside + PI * 0.6)


## Ships of the unlucky.
const NAMES: Array[String] = ["Trzynasta Mewa", "Czarny Naleśnik", "Pechowa Łyżka", "Prawie Zdobycz", "Mokra Skarpeta", "Zgubiony Kompas", "Dziurawy Garnek"]


func join(boat: Boat, team: BattleShip.Team, at: Vector2, yaw: float) -> BattleShip:
	boat.phase = Boat.Phase.HELM
	boat.fired = [-1, -1]
	boat.shots = [[] as Array[float], [] as Array[float]]
	var s := BattleShip.new(ships.size() + 1, boat, team)
	s.real = boat.id if team == BattleShip.Team.OURS else 0
	s.quick = s.hull.quick if team == BattleShip.Team.OURS else 1.0
	boat.id = s.id
	s.trusted = team == BattleShip.Team.OURS and boat.kind == RavenPrize.KIND
	s.at = at
	s.yaw = yaw
	ships.append(s)
	return s


func ship(id: int) -> BattleShip:
	return ships[id - 1] if id > 0 and id <= ships.size() else null


## The one the governor steers.
func flagship() -> BattleShip:
	return ship(flag)


## The governor's ship has had enough, but others of ours fight on: a boat brings the governor to the one that is best off.
## False = there is none.
func take_over() -> bool:
	var best: BattleShip = null
	for s: BattleShip in ships:
		if s.team == BattleShip.Team.OURS and not s.struck and (best == null or s.health() > best.health()):
			best = s
	if best == null or not flagship().struck:
		return false
	flagship().captain = Captain.new()  # (it only waits)
	best.captain = null
	best.push = 1.0
	flag = best.id
	return true


## Our ships that still fight, the governor's first, and the place of one of them in the line.
func line() -> Array[BattleShip]:
	var out: Array[BattleShip] = [flagship()]
	for s: BattleShip in ships:
		if s.team == BattleShip.Team.OURS and s != flagship() and not s.struck:
			out.append(s)
	return out


func rank(s: BattleShip) -> int:
	return line().find(s)


## Who sails before it in the line.
func before(s: BattleShip) -> BattleShip:
	return line()[maxi(rank(s) - 1, 0)]


## Enemies that have not given up.
func ravens() -> int:
	return ships.filter(func(s: BattleShip) -> bool: return s.team == BattleShip.Team.RAVENS and not s.struck).size()


## The shortest way from a hull to another one.
static func between(a: Vector2, a_yaw: float, a_half: float, b: Vector2, b_yaw: float, b_half: float) -> Vector2:
	var along := Vector2(sin(a_yaw), cos(a_yaw)) * a_half
	var other := Vector2(sin(b_yaw), cos(b_yaw)) * b_half
	var on := Geometry2D.get_closest_points_between_segments(a - along, a + along, b - other, b + other)
	return on[1] - on[0]


## One of its own is between the guns and where the balls would fall: nobody shoots there.
func friend_in_way(s: BattleShip, side: int, shot: Array[float]) -> bool:
	var out := Cannonade.way(shot[2])
	for o: BattleShip in ships:
		if o == s or o.team != s.team:
			continue
		var there := o.ahead_in(Cannonade.flight(shot) * 0.5 * TICK_SECONDS)
		var gap := between(s.at + out * shot[3] * 0.5, shot[2], shot[3] * 0.5, Vector2(there.x, there.y), there.z, o.hull.half_long)
		var place := WarHull.within(Vector3(there.x, 0, there.y), s.at, s.yaw)
		if gap.length() < Gunnery.row(s.hull.guns) * 0.5 * Cannonade.GAP + o.hull.half_width + 1.5 and (place.z if side == Cannonade.AHEAD else place.x * side) > 0.0:
			return true
	return false


## The time as the guns count it.
func tick() -> int:
	@warning_ignore("integer_division")
	return steps / STEPS


func time() -> float:
	return float(steps) / STEPS


## A number from 0 to 1, always the same ones in the same battle.
func chance() -> float:
	_drawn += 1
	return RegionGenerator.hash01(_seed + 97, _drawn, 5)


func nearest_enemy(of: BattleShip) -> BattleShip:
	var best: BattleShip = null
	for s: BattleShip in ships:
		if s.team != of.team and not s.struck and (best == null or s.at.distance_squared_to(of.at) < best.at.distance_squared_to(of.at)):
			best = s
	return best


# --- the governor ---------------------------------------------------------------------------------------------

func steer(at: Vector2, yaw: float, speed: float, turning: float, sail: float) -> void:
	var me := flagship()
	me.at = at
	me.yaw = yaw
	me.speed = speed
	me.turning = turning
	me.sail = sail


## What the governor aims at, with some help from the gunners: near enough to where an enemy will be, they do the rest.
func helped(side: int, bearing: float, distance: float) -> Array[float]:
	var me := flagship()
	var shot := Cannonade.aim(me.at, me.yaw, side, bearing, distance)
	var middle := me.at + Cannonade.way(shot[2]) * shot[3]
	for s: BattleShip in ships:
		if s.team == me.team or s.struck:
			continue
		var better := lead(me, side, s)
		if not better.is_empty() and (me.at + Cannonade.way(better[2]) * better[3]).distance_to(middle) < HELPS:
			return better
	return shot


## How long its crew takes to load, against others: while the admiral's ship fights beside it, nobody wants to be the last.
func pace(s: BattleShip) -> float:
	for o: BattleShip in ships:
		if o != s and o.team == s.team and o.hull.admiral and not o.struck:
			return ADMIRAL
	return 1.0


## Still loading; loads: how long that takes.
func waits(s: BattleShip, side: int, loads := LOADS) -> bool:
	var last: int = s.boat.fired[Gunnery.at(side)]
	return last >= 0 and tick() - last < roundi(loads * pace(s)) + s.hull.guns + (BIG_LOADS if s.hull.bow_gun else 0)


func fire(s: BattleShip, side: int, shot: Array[float]) -> bool:
	if s.struck or state != State.FIGHT or waits(s, side):
		return false
	var k := Gunnery.at(side)
	s.boat.fired[k] = tick()
	if s.trusted:
		s.trusted = false
		events.append([&"known", s.id])
	s.boat.shots[k] = shot.duplicate()
	for gun: int in s.hull.guns:
		var b := Ball.new()
		_balls += 1
		b.id = _balls
		b.from_ship = s.id
		b.gun = gun
		b.side = side
		b.to = Cannonade.fall(shot, gun, s.hull.guns, side, tick() + _balls)
		b.starts = (tick() + Gunnery.bang(gun)) * STEPS
		b.takes = maxi(roundi(Cannonade.flight(shot) * STEPS), 1)
		balls.append(b)
	if s == flagship():
		fired += 1
	return true


static func port_z(hull: WarHull, gun: int) -> float:
	return lerpf(-0.36, 0.46, gun % Gunnery.TIER / maxf(Gunnery.row(hull.guns) - 1.0, 1.0)) * hull.half_long


## Where that side has to shoot so that the balls and the other ship are there at the same time ([] = it cannot).
func lead(s: BattleShip, side: int, target: BattleShip) -> Array[float]:
	var d := s.at.distance_to(target.at)
	var to := target.at
	for i: int in 3:
		var there := target.ahead_in((Gunnery.bang(0) + Gunnery.row(s.hull.guns) * 0.5 + d / Cannonade.SPEED) * TICK_SECONDS)
		to = Vector2(there.x, there.y)
		d = s.at.distance_to(to)
	var bearing := atan2(to.x - s.at.x, to.y - s.at.y)
	if d > Cannonade.FAR + 4.0 or d < Cannonade.NEAR - 8.0 or absf(wrapf(bearing - Cannonade.beam(s.yaw, side), -PI, PI)) > Cannonade.TRAVERSE + 0.12:
		return []
	# a little beyond its middle: the side is hit, not the water before it
	return Cannonade.aim(s.at, s.yaw, side, bearing, d + 0.6)


## Balls of such a broadside that would hit an enemy, if everybody goes on as now.
func would_hit(s: BattleShip, side: int, shot: Array[float]) -> int:
	var n := 0
	var takes := Cannonade.flight(shot)
	for gun: int in s.hull.guns:
		var to := Cannonade.mark(shot, gun, s.hull.guns, side)
		var reach := s.at.distance_to(to)
		if rock_between(s.at, to, UPPER_AT if gun >= Gunnery.TIER else GUNS_AT):
			continue
		for i: int in 8:
			var u := lerpf(0.72, 1.0, i / 7.0)
			var over := s.at.lerp(to, u)
			var p := Vector3(over.x, (UPPER_AT if gun >= Gunnery.TIER else GUNS_AT) * (1.0 - u) + 4.0 * reach * Cannonade.ARCH * u * (1.0 - u), over.y)
			if ships.any(func(o: BattleShip) -> bool: return o.team != s.team and not o.struck and _inside(o, o.ahead_in((Gunnery.bang(gun) + takes * u) * TICK_SECONDS), p)):
				n += 1
				break
	return n


static func _inside(s: BattleShip, pose: Vector3, p: Vector3) -> bool:
	var l := WarHull.within(p, Vector2(pose.x, pose.y), pose.z)
	return absf(l.x) < s.hull.width(l.z) + BALL and l.y < s.hull.top(l.z)


## Such a broadside would go in over the stern of an enemy.
func would_rake(s: BattleShip, side: int, shot: Array[float]) -> bool:
	var to := s.at + Cannonade.way(shot[2]) * shot[3]
	return ships.any(func(o: BattleShip) -> bool:
		if o.team == s.team or o.struck:
			return false
		var there := o.ahead_in((Gunnery.bang(0) + Cannonade.flight(shot)) * TICK_SECONDS)
		return Vector2(there.x, there.y).distance_to(to) < o.hull.half_long * 0.8 and _from_behind(WarHull.within(Vector3(to.x, 0, to.y), s.at, there.z) ))


## way: how a ball goes, in the space of the ship it hits.
static func _from_behind(way: Vector3) -> bool:
	return way.z > absf(way.x) * 1.15


# --- bow first ------------------------------------------------------------------------------------------------

## The governor's ship is about to run into this one with its bow, and means it: nobody gives way any more.
func rams(o: BattleShip) -> bool:
	var me := flagship()
	if o.team == me.team or o.struck or me.struck or steps < _ram_after or state != State.FIGHT:
		return false
	if (me.way() - o.way()).dot(me.ahead()) < RAM_FROM:
		return false
	var bow := me.at + me.ahead() * me.hull.half_long
	var along := o.ahead() * o.hull.half_long
	var to := Geometry2D.get_closest_point_to_segment(bow, o.at - along, o.at + along) - bow
	return to.length() < o.hull.half_width + 14.0 and (to.length() < o.hull.half_width or to.normalized().dot(me.ahead()) > 0.45)


func _ram() -> void:
	var me := flagship()
	for o: BattleShip in ships:
		if not rams(o):
			continue
		for share: float in [0.97, 0.85]:
			var bow := me.at + me.ahead() * me.hull.half_long * share
			var l := WarHull.within(Vector3(bow.x, 0, bow.y), o.at, o.yaw)
			if absf(l.x) < o.hull.width(l.z) + 0.35:
				_crash(me, o, l)
				return


func _crash(me: BattleShip, o: BattleShip, l: Vector3) -> void:
	_ram_after = steps + RAM_AGAIN
	rammed += 1
	var speed := (me.way() - o.way()).dot(me.ahead())
	var heavier := sqrt(me.hull.half_long * me.hull.half_width / (o.hull.half_long * o.hull.half_width))
	var hurt := roundi(RAM * (speed - SOFT) * heavier)
	# from which side: where this bow points, unless it comes from right behind
	var goes := WarHull.within(Vector3(me.ahead().x, 0, me.ahead().y), Vector2.ZERO, o.yaw)
	var side := 1 if (goes.x < 0.0 if absf(goes.x) > 0.2 else l.x > 0.0) else -1
	events.append([&"ram", me.id, o.id, side, l.z, speed])
	o.shoved = me.ahead() * clampf(speed * 0.45 * heavier, 1.0, 6.0)
	o.turning -= side * clampf(l.z / o.hull.half_long, -1.0, 1.0) * 0.5 * heavier
	o.speed *= 0.5
	me.speed = RECOIL
	me.bounced = true
	var before := o.strength
	for i: int in 3:
		var hole := o.pierce(side, l.z + (i - 1) * 1.5, 1.0 + chance() * 0.9, chance(), i == 1)
		if hole != Vector3.ZERO:
			events.append([&"hit", o.id, side, hole, true, RAM_BALL + rammed * 3 + i])
	o.strength = before
	_weaken(o, hurt)
	# nobody loses a battle by their own daring
	_weaken(me, mini(roundi(hurt * RAM_OWN / (heavier * heavier)), me.strength - 1))


# --- ropes and ladles -----------------------------------------------------------------------------------------

## The raven one could throw hooks at now (null = none).
func to_board() -> BattleShip:
	var me := flagship()
	if state != State.FIGHT or boarding or me.struck or me.hull.bow_gun:
		return null
	var best: BattleShip = null
	var least := HOOKS
	for o: BattleShip in ships:
		if o.team == me.team or o.struck or o.hull.bow_gun or o.hull.half_long < DUEL_DECK or steps < _not_before.get(o.id, 0):
			continue
		var gap := between(me.at, me.yaw, me.hull.half_long, o.at, o.yaw, o.hull.half_long).length() - me.hull.half_width - o.hull.half_width
		if gap < least and (me.way() - o.way()).length() < HOOK_PACE and absf(sin(o.yaw - me.yaw)) < HOOK_ASLANT:
			# side by side, not one behind the other
			var l := WarHull.within(Vector3(o.at.x, 0, o.at.y), me.at, me.yaw)
			if absf(l.z) < (me.hull.half_long + o.hull.half_long) * 0.62:
				least = gap
				best = o
	return best


func board() -> bool:
	var o := to_board()
	if o == null:
		return false
	boarding = Boarding.new(flagship(), o, _seed + steps)
	flagship().trusted = false
	if o.captain:
		o.captain.charging = 0
	events.append([&"board", flag, o.id])
	return true


func _board() -> void:
	var b := boarding
	if b.ours.struck or b.theirs.struck and b.phase != Boarding.Phase.WON:
		b.let_go()
	var before := b.phase
	b.step(events)
	if b.phase == before:
		if b.over() and b.since >= Boarding.ENDS:
			boarding = null
			if b.phase != Boarding.Phase.WON:
				_part(b)
		return
	match b.phase:
		Boarding.Phase.WON:
			cabins += 1
			b.theirs.fuse = 0
			b.theirs.fires.clear()
			events.append([&"boarded", b.theirs.id])
			b.theirs.strength = 0
			_give_in(b.theirs)
		Boarding.Phase.LOST:
			events.append([&"repelled", b.theirs.id])


## The ropes are cut: both drift apart, and it is not tried again at once.
func cut_loose() -> void:
	if boarding:
		boarding.let_go()


func _part(b: Boarding) -> void:
	_not_before[b.theirs.id] = steps + (Boarding.AGAIN_CUT if b.phase == Boarding.Phase.CUT else Boarding.AGAIN)
	var out := b.theirs.at - b.ours.at
	b.theirs.shoved = out.normalized() * 3.4


# --- the ravens ram too -----------------------------------------------------------------------------------------

## The bow of a raven that charges is in our planks: much noise, and their own mast does not like it.
func _rammed_by(o: BattleShip) -> bool:
	var me := flagship()
	var bow := o.at + o.ahead() * o.hull.half_long * 0.95
	var l := WarHull.within(Vector3(bow.x, 0, bow.y), me.at, me.yaw)
	if absf(l.x) > me.hull.width(l.z) + 0.5:
		return false
	var side_ := 1 if l.x > 0.0 else -1
	events.append([&"rammed_us", o.id, me.id, side_, l.z])
	me.shoved = o.ahead() * 1.5
	me.bounced = true
	o.speed = RECOIL
	_weaken(me, mini(CHARGE_HURTS, me.strength - 1))
	if not o.mast_down:
		o.mast_down = true
		events.append([&"mast", o.id])
	_weaken(o, mini(roundi(o.hull.strength * 0.08), o.strength - 1))
	return true


# --- a step ---------------------------------------------------------------------------------------------------

func step() -> void:
	steps += 1
	if boarding:
		_board()
	else:
		_ram()
	for s: BattleShip in ships:
		if boarding and boarding.in_it(s):
			continue
		if s.captain:
			# in a big battle they think in turns
			if ships.size() < 4 or (steps + s.id) % 2 == 0:
				s.captain.step(self, s)
			_sail(s)
		elif s.id != flag and s.shoved != Vector2.ZERO:
			# a target without anybody at its wheel drifts as it was pushed
			_sail(s)
			if s.shoved.length() < 0.1:
				s.shoved = Vector2.ZERO
				s.turning = 0.0
	for i: int in range(balls.size() - 1, -1, -1):
		if _fly(balls[i]):
			balls.remove_at(i)
	for s: BattleShip in ships:
		_burn(s)


func _burn(s: BattleShip) -> void:
	for i: int in range(s.fires.size() - 1, -1, -1):
		var f := s.fires[i]
		if f.age(steps) >= ShipFire.OUT:
			s.fires.remove_at(i)
			events.append([&"fire_out", s.id])
		elif f.bites(steps) and not s.struck and s.strength > SINGED and state == State.FIGHT:
			_weaken(s, SINGED)
	if s.fuse and boarding and boarding.in_it(s):
		s.fuse += 1  # everybody watches the duel, the match too
	if s.fuse and steps >= s.fuse:
		s.fuse = 0
		if not s.struck:
			_blow_up(s)


## The powder on the deck of a raven goes off: a big hole on each side, and some of them leave early. All of them swim very well.
func _blow_up(s: BattleShip) -> void:
	events.append([&"keg", s.id, s.keg_at])
	var before := s.strength
	for side: int in [-1, 1]:
		var hole := s.pierce(side, s.keg_at, s.hull.top(s.keg_at) - 0.5, 1.0, true)
		if hole != Vector3.ZERO:
			events.append([&"hit", s.id, side, hole, true, KEG_BALL + s.id * 2 + side])
	s.strength = before
	_weaken(s, roundi(s.hull.strength * KEG_HURTS))


## What a ball does besides the hole. (Numbers of its own, so that the captains decide as before.)
func _kindle(b: Ball, s: BattleShip, l: Vector3) -> void:
	if s.struck or s.hull.bow_gun:
		return  # (a gunboat has neither a stove nor room for powder on deck)
	var luck := RegionGenerator.hash01(_seed + 131, b.id, 6)
	if luck < FIRE and s.fires.size() < FIRES:
		var z := clampf(l.z, -s.hull.half_long * 0.4, s.hull.half_long * 0.4)
		if s.fires.all(func(f: ShipFire) -> bool: return absf(f.at.y - z) > 2.0):
			s.fires.append(ShipFire.new(Vector2(signf(l.x) * s.hull.half_width * 0.35, z), steps, b.id))
			events.append([&"fire", s.id])
	if s.team == BattleShip.Team.RAVENS and not s.keg_gone and s.health() < KEG_FROM and RegionGenerator.hash01(_seed + 132, b.id, 7) < KEG:
		s.keg_gone = true
		s.fuse = steps + HISSES
		s.keg_at = clampf(l.z, -s.hull.half_long * 0.25, s.hull.half_long * 0.25)
		events.append([&"fuse", s.id])


## As the ship under the governor's hand answers its helm.
func _sail(s: BattleShip) -> void:
	s.sail = move_toward(s.sail, maxf(s.order, 0.0), SET * STEP_SECONDS * (1.0 if s.order > s.sail else 2.0))
	var wanted := s.sail * TOP * s.quick * s.push * (0.7 if s.mast_down else 1.0)
	s.speed = move_toward(s.speed, wanted, EASE * STEP_SECONDS)
	var rate := TURN * s.hull.nimble * pow(6.0 / (s.hull.half_long + 1.0), 0.75) * clampf(s.speed / 2.2, 0.3, 1.0)
	s.turning = lerpf(s.turning, -s.rudder * rate, 1.0 - exp(-STEP_SECONDS * 2.2))
	s.yaw = wrapf(s.yaw + s.turning * STEP_SECONDS, -PI, PI)
	s.at += (s.way() + s.shoved) * STEP_SECONDS
	s.shoved *= exp(-STEP_SECONDS * 1.3)
	for o: BattleShip in ships:
		if o == s or o.id == flag and (rams(s) or s.captain and s.captain.charging):
			continue
		# hull beside hull: the captain's one gives way
		var mates := o.team == s.team
		if mates and o.id > s.id and o != flagship() and not o.struck and not s.struck:
			continue  # of two friends the later one gives way
		var need := s.hull.half_width + o.hull.half_width + GAP + (FRIENDS if mates else 0.5)
		var apart := -between(s.at, s.yaw, s.hull.half_long, o.at, o.yaw, o.hull.half_long)
		if apart.length() < need:
			var out := apart if apart.length() > 0.1 else s.at - o.at
			s.at += out.normalized() * minf(need - apart.length(), 4.0 * STEP_SECONDS)
			s.speed *= 0.97
	for r: Vector3 in rocks:
		var on := Geometry2D.get_closest_point_to_segment(Vector2(r.x, r.y), s.at - s.ahead() * s.hull.half_long, s.at + s.ahead() * s.hull.half_long)
		var apart := on - Vector2(r.x, r.y)
		var short := s.hull.half_width + r.z + 0.5 - apart.length()
		if short > 0.0:
			s.at += apart.normalized() * minf(short, 8.0 * STEP_SECONDS)
			s.speed *= 0.985


## Moves a ball; true = it is gone.
func _fly(b: Ball) -> bool:
	if steps < b.starts:
		return false
	var by := ship(b.from_ship)
	if not b.flies:
		b.flies = true
		if by.hull.bow_gun:
			b.from = WarHull.out_of(Vector3(0.0, BIG_GUN_AT, by.hull.half_long + 1.4), by.at, by.yaw)
			by.speed = BattleShip.thrown_back(by.speed)
			by.kicked = true
		else:
			b.from = WarHull.out_of(Vector3(b.side * (by.hull.half_width + 0.8), UPPER_AT if b.gun >= Gunnery.TIER else GUNS_AT, port_z(by.hull, b.gun)), by.at, by.yaw)
		events.append([&"bang", b.from_ship, b.gun, b.side])
	var before := b.place(steps - 1) if steps > b.starts else b.from
	var p := b.place(steps)
	if rock_at(p) != Vector3.ZERO:
		events.append([&"rock", b.from_ship, p, b.id])
		return true
	for s: BattleShip in ships:
		if s.team == by.team:
			continue
		var l := WarHull.within(p, s.at, s.yaw)
		if _inside(s, s.pose(), p):
			_strike(b, s, WarHull.within(before, s.at, s.yaw), l)
			return true
		if not b.through and absf(l.z) < s.hull.half_long * 0.72 and absf(l.x) < 3.4 and l.y > s.hull.top(l.z) + 1.0 and l.y < s.hull.rig_top:
			b.through = true
			if chance() < 0.5 and not s.struck:
				s.torn += 1
				events.append([&"sail", s.id, l])
				_weaken(s, BattleShip.RIG_HIT)
	if steps - b.starts >= b.takes:
		events.append([&"splash", b.from_ship, b.to, b.id, b.side == Cannonade.AHEAD])
		return true
	return false


func _strike(b: Ball, s: BattleShip, before: Vector3, l: Vector3) -> void:
	# through the side it came from; over the rail it falls on the planks of that side as well
	var side := 1 if (before.x if absf(before.x) > 0.4 else l.x) > 0.0 else -1
	if s.struck:
		events.append([&"hit", s.id, side, Vector3(l.z, maxf(l.y, 0.4), 0.5), false, b.id])
		return
	if b.from_ship == flagship().id:
		hits += 1
	var hole := s.pierce(side, l.z, l.y, chance(), ship(b.from_ship).hull.bow_gun)
	events.append([&"hit", s.id, side, hole if hole != Vector3.ZERO else Vector3(l.z, maxf(l.y, 0.4), 0.5), hole != Vector3.ZERO, b.id])
	var more := 0.0
	if _from_behind(l - before):
		more = (RAKE if s.team == BattleShip.Team.RAVENS else RAKE_US) - 1.0
		events.append([&"raked", s.id, l])
		if b.from_ship == flagship().id:
			raked += 1
	_weaken(s, roundi((BattleShip.BIG_HIT if ship(b.from_ship).hull.bow_gun else BattleShip.HULL_HIT) * more))
	_kindle(b, s, l)


func _weaken(s: BattleShip, by: int) -> void:
	s.strength -= by
	if not s.mast_down and s.health() < BattleShip.MAST:
		s.mast_down = true
		events.append([&"mast", s.id])
	if s.strength > 0 or s.struck:
		return
	_give_in(s)


func _give_in(s: BattleShip) -> void:
	s.strength = 0
	s.struck = true
	s.order = 0.0
	events.append([&"struck", s.id])
	if not ships.any(func(o: BattleShip) -> bool: return o.team == s.team and not o.struck):
		state = State.LOST if s.team == BattleShip.Team.OURS else State.WON
