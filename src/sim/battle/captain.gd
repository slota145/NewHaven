class_name Captain
extends RefCounted
## Sails a ship in a battle: comes near, turns a side to the enemy, fires as soon as the guns point there, and keeps at
## a distance while they are loaded. Everybody on board of a raven ship is a little unlucky, so the aim is so-so. The captains
## of our own ships do what the governor has told them (SeaBattle.orders).

## Where a captain likes to be (m from the other one).
const NEAREST := 30.0
const LIKES := 44.0
const COMES := 78.0
## Nobody is this quick to give the order (ticks).
const THINKS := 4
## So long near an enemy without firing (steps), and it turns its side ahead of it.
const PATIENCE := 20 * 16
## So long in sight of an enemy without firing, and it sails off for so many steps and comes again from another side (two
## ships can circle a third one for ever, each behind it).
const BORED := 20 * 40
const OFF_FOR := 20 * 11
## An enemy that somebody else is after already counts as so much farther away (m).
const TAKEN := 38.0
## With one gun at the bow: it points that at the enemy, and nearer than this it goes away while it loads.
const AWAY := 52.0
## In a line behind the governor: from stem to stern (m), and how much quicker who is late may sail.
const LINE := 17.0
const HURRIES := 1.18
## "Keep back": so far behind the governor, and never this near to an enemy (m).
const BEHIND := 85.0
const SAFE := 112.0
## Other hulls are kept clear of by so much (m), looking so far ahead (s).
const ROOM := 9.0
## Share of the captains who would ever try to ram.
const CHARGERS := 0.6
const LOOKS: Array[float] = [2.0, 4.0, 6.5]

## How far off the shots fall (m), and how long the crew loads (ticks).
var errs := 6.0
var loads := 40
## Of the wind, what it lets into the sails.
var hurry := 0.78
## The ship it is after (0 = none).
var target := 0
## Steps for which it still tries to ram the governor (0 = not now); it is never tried twice.
var charging := 0
var _charged := false
var _way := 0
var _ready_since := [-1, -1]
var _shots := 0
## Steps near an enemy since the last broadside.
var _silent := 0
## The same from farther away.
var _idle := 0


func step(battle: SeaBattle, me: BattleShip) -> void:
	var enemy := _choose(battle, me)
	target = enemy.id if enemy else 0
	me.push = 1.0
	if enemy == null and not me.struck and battle.state == SeaBattle.State.FIGHT and me.team == BattleShip.Team.OURS:
		# nobody else is here: a trip in company
		me.rudder = clampf(-_around(battle, me, _follow(battle, me)) * 1.8, -1.0, 1.0)
		return
	if charging or _dares(battle, me, enemy):
		if _charge(battle, me):
			return
	if me.struck or enemy == null:
		me.order = 0.0
		me.rudder = 0.0
		return
	var orders := battle.orders if me.team == BattleShip.Team.OURS and me != battle.flagship() else SeaBattle.Orders.ATTACK
	var turn := 0.0
	match orders:
		SeaBattle.Orders.ATTACK:
			turn = _attack(battle, me, enemy)
		SeaBattle.Orders.FOLLOW:
			turn = _follow(battle, me)
		SeaBattle.Orders.BACK:
			turn = _keep_back(battle, me, battle.nearest_enemy(me))
	turn = _around(battle, me, turn)
	me.rudder = clampf(-turn * 1.8, -1.0, 1.0)
	_fire(battle, me, enemy)


## Full of holes and of courage: once in a battle somebody has this idea.
func _dares(battle: SeaBattle, me: BattleShip, enemy: BattleShip) -> bool:
	if _charged or enemy == null or me.struck or me.team != BattleShip.Team.RAVENS or enemy != battle.flagship() or me.hull.bow_gun or me.mast_down or battle.boarding:
		return false
	if me.health() < SeaBattle.CHARGES.x or me.health() > SeaBattle.CHARGES.y or me.at.distance_to(enemy.at) > SeaBattle.CHARGE_FROM:
		return false
	var to := enemy.at - me.at
	if absf(wrapf(atan2(to.x, to.y) - me.yaw, -PI, PI)) > 1.3:
		return false
	_charged = true
	if RegionGenerator.hash01(battle._seed + 140, me.id, 3) > CHARGERS:
		return false
	charging = SeaBattle.CHARGE_LASTS
	battle.events.append([&"charge", me.id])
	return true


## Straight at the middle of our side, as well as it can. false = that is over.
func _charge(battle: SeaBattle, me: BattleShip) -> bool:
	charging -= 1
	var goal := battle.flagship()
	if charging <= 0 or me.struck or goal.struck or battle.boarding:
		charging = 0
		return false
	if battle._rammed_by(me):
		charging = 0
		return false
	var d := me.at.distance_to(goal.at)
	var there := goal.ahead_in(clampf(d / 9.0, 0.0, 3.0))
	var to := Vector2(there.x, there.y) - me.at
	me.order = 1.0
	me.push = SeaBattle.CHARGE_PUSH
	me.rudder = clampf(-_past_rocks(battle, me, wrapf(atan2(to.x, to.y) - me.yaw, -PI, PI)) * 1.8, -1.0, 1.0)
	return true


## The nearest one, but rather one that nobody else of us is busy with.
func _choose(battle: SeaBattle, me: BattleShip) -> BattleShip:
	var best: BattleShip = null
	var least := INF
	for s: BattleShip in battle.ships:
		if s.team == me.team or s.struck or battle.boarding and battle.boarding.in_it(s):
			continue  # (at two who fight with ladles nobody shoots)
		var d := s.at.distance_to(me.at)
		for o: BattleShip in battle.ships:
			if o != me and o.team == me.team and not o.struck and o.captain and o.captain.target == s.id:
				d += TAKEN
		if s.trusted:
			d += 1000.0  # one of us, surely
		if s.id == target:
			d -= 15.0  # nobody changes their mind all the time
		if d < least:
			least = d
			best = s
	return best


## Towards the other from afar, side on at the right distance, away when too near.
func _attack(battle: SeaBattle, me: BattleShip, enemy: BattleShip) -> float:
	var to := enemy.at - me.at
	var d := to.length()
	var straight := atan2(to.x, to.y)
	if me.hull.bow_gun:
		return _point(battle, me, enemy, d)
	_silent = _silent + 1 if d < LIKES + 12.0 and me.hull.guns > 0 else 0
	_idle = _idle + 1 if d < COMES and me.hull.guns > 0 and not enemy.trusted or _idle > BORED else 0
	if _idle > BORED:
		if _idle > BORED + OFF_FOR:
			_idle = 0
			_way = -_way
		me.order = hurry
		return wrapf(straight + PI - me.yaw, -PI, PI)
	if _silent > PATIENCE:
		# loaded and no shot for so long: a quick one circles ahead of the guns, so the side goes to where it will be when the balls come down
		var there := enemy.ahead_in((Gunnery.bang(0) + Gunnery.row(me.hull.guns) * 0.5 + d / Cannonade.SPEED) * SeaBattle.TICK_SECONDS)
		straight = atan2(there.x - me.at.x, there.y - me.at.y)
	var off := PI * 0.5
	if d > LIKES:
		off = lerpf(PI * 0.5, 0.15, smoothstep(LIKES, COMES, d))
	elif d < NEAREST:
		off = lerpf(PI * 0.5, PI * 0.8, smoothstep(NEAREST, NEAREST * 0.6, d))
	var one := wrapf(straight + off - me.yaw, -PI, PI)
	var other := wrapf(straight - off - me.yaw, -PI, PI)
	if _way == 0 or absf(one if _way > 0 else other) > absf(other if _way > 0 else one) + 0.5:
		_way = 1 if absf(one) < absf(other) else -1
	me.order = hurry * (0.7 if d < LIKES and d > NEAREST else 1.0)
	return one if _way > 0 else other


## A gunboat: its bow towards where the enemy will be, and away from it while the big gun is loaded.
func _point(battle: SeaBattle, me: BattleShip, enemy: BattleShip, d: float) -> float:
	var there := enemy.ahead_in(d / Cannonade.SPEED * SeaBattle.TICK_SECONDS)
	var to := Vector2(there.x, there.y) - me.at
	var straight := atan2(to.x, to.y)
	var loading := battle.waits(me, Cannonade.AHEAD, loads)
	if loading and d < AWAY or d < NEAREST * 0.75:
		me.order = 1.0
		_way = 1 if wrapf(straight - me.yaw, -PI, PI) < 0.0 else -1
		return wrapf(straight + _way * 2.2 - me.yaw, -PI, PI)
	me.order = hurry if d > LIKES + 14.0 else 0.35
	return wrapf(straight - me.yaw, -PI, PI)


## In the wake of the one before it, the first one behind the governor.
func _follow(battle: SeaBattle, me: BattleShip) -> float:
	var before := battle.before(me)
	var place := before.at - before.ahead() * (before.hull.half_long + me.hull.half_long + LINE)
	return _sail_to(me, place, before.yaw, before.speed)


## Behind the governor as seen from the enemy, and out of reach of everybody.
func _keep_back(battle: SeaBattle, me: BattleShip, near: BattleShip) -> float:
	var flag := battle.flagship()
	var from := near.at - me.at
	if from.length() < SAFE:
		me.order = 1.0
		return wrapf(atan2(-from.x, -from.y) - me.yaw, -PI, PI)
	var away := (flag.at - battle.nearest_enemy(flag).at).normalized()
	var aside := away.orthogonal() * (battle.rank(me) - 1) * 32.0
	return _sail_to(me, flag.at + away * BEHIND + aside, me.yaw, 0.0)


## Comes to a place and is as quick there as whoever it keeps company with.
func _sail_to(me: BattleShip, place: Vector2, yaw: float, speed: float) -> float:
	var to := place - me.at
	var d := to.length()
	var late := to.dot(me.ahead())
	var top := SeaBattle.TOP * me.quick
	if d > 12.0:
		me.push = lerpf(1.0, HURRIES, smoothstep(12.0, 40.0, d))
		# who has to turn round first does it slowly, or it would sail in rings
		var bends := absf(wrapf(atan2(to.x, to.y) - me.yaw, -PI, PI))
		me.order = clampf((speed + d * 0.16) / top, 0.0, 1.0) * lerpf(1.0, 0.55, smoothstep(0.9, 2.2, bends))
		if late < 0.0 and d < 40.0:
			me.order = clampf(speed * 0.55 / top, 0.0, 1.0)  # too far ahead: it lets the other one come up
			return wrapf(yaw - me.yaw, -PI, PI)
		return wrapf(atan2(to.x, to.y) - me.yaw, -PI, PI)
	me.order = clampf((speed + late * 0.12) / top, 0.0, 1.0)
	return wrapf(yaw - me.yaw, -PI, PI) * 0.8 + clampf(to.dot(Vector2(cos(me.yaw), -sin(me.yaw))) * 0.03, -0.3, 0.3)


## Another hull in the way: round it in time.
func _around(battle: SeaBattle, me: BattleShip, turn: float) -> float:
	turn = _past_ships(battle, me, turn)
	return _past_rocks(battle, me, turn) if battle.rocks else turn


func _past_ships(battle: SeaBattle, me: BattleShip, turn: float) -> float:
	for o: BattleShip in battle.ships:
		if o == me or o.at.distance_to(me.at) > 75.0:
			continue
		var room := me.hull.half_width + o.hull.half_width + ROOM
		for i: int in LOOKS.size():
			var mine := me.ahead_in(LOOKS[i])
			var its := o.ahead_in(LOOKS[i])
			var on := SeaBattle.between(Vector2(mine.x, mine.y), mine.z, me.hull.half_long, Vector2(its.x, its.y), its.z, o.hull.half_long)
			if on.length() >= room:
				continue
			var to := Vector2(its.x, its.y) - me.at
			var where := wrapf(atan2(to.x, to.y) - me.yaw, -PI, PI)
			if absf(where) > 2.0:
				continue
			var side := signf(where) if absf(where) > 0.06 else (1.0 if me.id % 2 else -1.0)
			return lerpf(turn, -side * 1.2, 1.0 - 0.25 * i)
	return turn


## Rocks do not give way at all.
func _past_rocks(battle: SeaBattle, me: BattleShip, turn: float) -> float:
	var nearest := INF
	for r: Vector3 in battle.rocks:
		var middle := Vector2(r.x, r.y)
		var d := middle.distance_to(me.at)
		if d > 70.0 + r.z or d > nearest:
			continue
		var room := me.hull.half_width + r.z + ROOM * 0.6
		for i: int in LOOKS.size():
			var there := me.ahead_in(LOOKS[i])
			var along := Vector2(sin(there.z), cos(there.z)) * me.hull.half_long
			var place := Vector2(there.x, there.y)
			if Geometry2D.get_closest_point_to_segment(middle, place - along, place + along).distance_to(middle) >= room:
				continue
			var to := middle - me.at
			var where := wrapf(atan2(to.x, to.y) - me.yaw, -PI, PI)
			if absf(where) > 2.0:
				continue
			nearest = d
			turn = lerpf(turn, -(signf(where) if absf(where) > 0.06 else (1.0 if me.id % 2 else -1.0)) * 1.2, 1.0 - 0.2 * i)
			break
	return turn


func _fire(battle: SeaBattle, me: BattleShip, enemy: BattleShip) -> void:
	if enemy.trusted:
		return
	var sees := minf(Cannonade.FAR - 8.0, SeaSky.SEES[battle.sky])
	for side: int in Gunnery.ways(me.boat):
		var k := Gunnery.at(side)
		if battle.waits(me, side, loads):
			_ready_since[k] = -1
			continue
		var shot := battle.lead(me, side, enemy)
		if shot.is_empty() or shot[3] > sees:
			shot = _another(battle, me, side)
		if shot.is_empty() or battle.friend_in_way(me, side, shot) or battle.rock_between(me.at, me.at + Cannonade.way(shot[2]) * shot[3]):
			_ready_since[k] = -1
			continue
		if _ready_since[k] < 0:
			_ready_since[k] = battle.tick()
		if battle.tick() - int(_ready_since[k]) < THINKS:
			continue
		# the first one only falls before the bow of the other: good manners
		var a := battle.chance() * TAU
		var far := errs * SeaSky.SHAKES[battle.sky] * battle.chance() * clampf(shot[3] / 50.0, 0.6, 1.5)
		if _shots == 0:
			far = 13.0
			a = shot[2] + PI
		shot[2] += sin(a - shot[2]) * far / shot[3]
		shot[3] += cos(a - shot[2]) * far
		_shots += 1
		_silent = 0
		_idle = 0
		battle.fire(me, side, shot)


## Whoever else happens to be before that side.
func _another(battle: SeaBattle, me: BattleShip, side: int) -> Array[float]:
	for s: BattleShip in battle.ships:
		if s.team != me.team and not s.struck and not s.trusted and s.id != target:
			var shot := battle.lead(me, side, s)
			if not shot.is_empty() and shot[3] <= minf(Cannonade.FAR - 8.0, SeaSky.SEES[battle.sky]):
				return shot
	return []
