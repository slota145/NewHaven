class_name BattleShip
extends RefCounted
## A ship in a battle on the open sea (SeaBattle): where it is, what has been shot out of it, and who steers it. Nothing of
## this ever sinks a ship: planks fly, but keel, ribs and masts hold.

enum Team { OURS, RAVENS }

## Holes in one side at the most: with the size of one, a fifth of the planks.
const HOLES := 12
const APART := 0.75
const HULL_HIT := 5
const RIG_HIT := 2
## The same for a ball of the big gun of a gunboat, how big its hole is, and what the shot does to the boat itself (m/s, astern).
const BIG_HIT := 15
const BIG_HOLE := Vector2(0.95, 1.25)
const KICK := 3.6
## With less than this share of its strength left the top of its main mast comes down.
const MAST := 0.35
## Strength a ship begins without for every hole nobody has closed yet and for a mast without its top, and at the most.
const OPEN_HOLE := 0.02
const OPEN_MAST := 0.1
const WORN := 0.4

var id := 0
var team := Team.OURS
## A copy that only the battle knows: its kind, its name, its guns and its broadsides (their ticks are those of the battle).
var boat: Boat
var hull: WarHull
var at := Vector2.ZERO
var yaw := 0.0
var speed := 0.0
var sail := 0.0
var turning := 0.0
## Orders: how much sail, and the wheel (1 = to the right).
var order := 0.0
var rudder := 0.0
var quick := 1.0
## Of that, for a while: who is late hurries.
var push := 1.0
## Its number in the settlement (0 = it is not ours).
var real := 0
## Who commands it (null = the governor, SeaBattle.steer).
var captain: Captain
var strength := 0
## Of the -x and the +x side: [z, y, radius] of the holes in the planks (m).
var holes: Array = [[] as Array[Vector3], [] as Array[Vector3]]
## Balls that went through the sails.
var torn := 0
var mast_down := false
## It has just run into an enemy, and how it is thrown aside itself (m/s, fades).
var bounced := false
var shoved := Vector2.ZERO
## Its big gun has just pushed it back.
var kicked := false
## The ravens take it for one of theirs, until it fires (RavenPrize).
var trusted := false
## Small fires on its deck.
var fires: Array[ShipFire] = []
## The ravens leave their powder on deck: the step in which that goes off (0 = not now), where (along the ship, m), and that it is gone.
var fuse := 0
var keg_at := 0.0
var keg_gone := false
## It has lowered its flag.
var struck := false


func _init(number := 0, of: Boat = null, whose := Team.OURS) -> void:
	id = number
	team = whose
	if of == null:
		return
	boat = of
	hull = WarHull.of(of.kind)
	# with what is still open from the last time it stands a little less
	holes = [(of.holes[0] as Array[Vector3]).duplicate(), (of.holes[1] as Array[Vector3]).duplicate()]
	torn = of.torn
	mast_down = of.mast_down
	strength = roundi(hull.strength * (1.0 - minf((holes[0].size() + holes[1].size()) * OPEN_HOLE + (OPEN_MAST if mast_down else 0.0), WORN)))


func ahead() -> Vector2:
	return Vector2(sin(yaw), cos(yaw))


func way() -> Vector2:
	return ahead() * speed


## Share of its strength that is left.
func health() -> float:
	return clampf(strength / float(hull.strength), 0.0, 1.0)


## The bang throws a gunboat back; under way it only stops for a moment.
static func thrown_back(from: float) -> float:
	return minf(from, 2.4) - KICK


func pose() -> Vector3:
	return Vector3(at.x, at.y, yaw)


## Where it will be in so many seconds if nobody touches the wheel: x, z, direction.
func ahead_in(seconds: float) -> Vector3:
	var middle := yaw + turning * seconds * 0.5
	var to := at + Vector2(sin(middle), cos(middle)) * speed * seconds
	return Vector3(to.x, to.y, yaw + turning * seconds)


## A ball comes through the planks there; side: 1 = +x. The hole that is made ([z, y, radius]), or Vector3.ZERO: there was one already.
func pierce(side: int, z: float, y: float, chance: float, big := false) -> Vector3:
	strength -= BIG_HIT if big else HULL_HIT
	var list: Array[Vector3] = holes[1 if side > 0 else 0]
	var r := lerpf(BIG_HOLE.x, BIG_HOLE.y, chance) if big else lerpf(0.48, 0.73, chance)
	z = clampf(z, -hull.half_long + 2.4, hull.half_long - 3.2)
	var hole := Vector3(z, clampf(y, 0.45, hull.top(z) - 0.35), r)
	for h: Vector3 in list:
		if Vector2(h.x - hole.x, h.y - hole.y).length() < APART:
			return Vector3.ZERO
	if list.size() >= HOLES:
		return Vector3.ZERO
	list.append(hole)
	return hole


## How much of the planks of a side is gone, at the most (0..1).
func gone(side: int) -> float:
	var sum := 0.0
	for h: Vector3 in holes[1 if side > 0 else 0]:
		sum += PI * h.z * h.z
	return sum / (hull.half_long * 2.0 * (hull.rail + 0.9))
