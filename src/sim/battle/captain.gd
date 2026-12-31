class_name Captain
extends RefCounted
## Sails a ship in a battle: comes near, turns a side to the enemy, fires as soon as the guns point there, and keeps at
## a distance while they are loaded. Everybody on board of a raven ship is a little unlucky, so the aim is so-so.

## Where a captain likes to be (m from the other one).
const NEAREST := 30.0
const LIKES := 44.0
const COMES := 78.0
## Nobody is this quick to give the order (ticks).
const THINKS := 4

## How far off the shots fall (m), and how long the crew loads (ticks).
var errs := 6.0
var loads := 40
## Of the wind, what it lets into the sails.
var hurry := 0.78
var _way := 0
var _ready_since := [-1, -1]
var _shots := 0


func step(battle: SeaBattle, me: BattleShip) -> void:
	var enemy := battle.nearest_enemy(me)
	if me.struck or enemy == null:
		me.order = 0.0
		me.rudder = 0.0
		return
	var to := enemy.at - me.at
	var d := to.length()
	var straight := atan2(to.x, to.y)
	# towards the other from afar, side on at the right distance, away when too near
	var off := PI * 0.5
	if d > LIKES:
		off = lerpf(PI * 0.5, 0.15, smoothstep(LIKES, COMES, d))
	elif d < NEAREST:
		off = lerpf(PI * 0.5, PI * 0.8, smoothstep(NEAREST, NEAREST * 0.6, d))
	var one := wrapf(straight + off - me.yaw, -PI, PI)
	var other := wrapf(straight - off - me.yaw, -PI, PI)
	if _way == 0 or absf(one if _way > 0 else other) > absf(other if _way > 0 else one) + 0.5:
		_way = 1 if absf(one) < absf(other) else -1
	var turn := one if _way > 0 else other
	me.rudder = clampf(-turn * 1.8, -1.0, 1.0)
	me.order = hurry * (0.7 if d < LIKES and d > NEAREST else 1.0)
	_fire(battle, me, enemy)


func _fire(battle: SeaBattle, me: BattleShip, enemy: BattleShip) -> void:
	for side: int in [-1, 1]:
		var k := Gunnery.at(side)
		if battle.waits(me, side, loads):
			_ready_since[k] = -1
			continue
		var shot := battle.lead(me, side, enemy)
		if shot.is_empty() or shot[3] > Cannonade.FAR - 8.0:
			_ready_since[k] = -1
			continue
		if _ready_since[k] < 0:
			_ready_since[k] = battle.tick()
		if battle.tick() - int(_ready_since[k]) < THINKS:
			continue
		# the first one only falls before the bow of the other: good manners
		var a := battle.chance() * TAU
		var far := errs * battle.chance() * clampf(shot[3] / 50.0, 0.6, 1.5)
		if _shots == 0:
			far = 13.0
			a = shot[2] + PI
		shot[2] += sin(a - shot[2]) * far / shot[3]
		shot[3] += cos(a - shot[2]) * far
		_shots += 1
		battle.fire(me, side, shot)
