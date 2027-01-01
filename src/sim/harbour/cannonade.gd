class_name Cannonade
extends RefCounted
## A broadside with cannonballs, aimed by the governor at the helm (Gunnery.fire_at_helm). They only ever fall into the
## water: where a ship, a quay or the shore is anywhere near, nobody loads a ball.
## An aim is [x and z of the middle of the ship in metres, bearing in radians (0 = +z, as a ship's yaw), range in metres].

## Not a side but the one gun at the bow of a gunboat, wherever a side is asked for (1 = the ship's +x, -1 = the other).
const AHEAD := 2
const NEAR := 22.0
const FAR := 90.0
## How far the guns can be turned towards the bow or the stern (radians).
const TRAVERSE := 0.35
## Between the places where two balls fall, and how far off that a ball may fall (m).
const GAP := 3.6
const STRAY := 1.0
## The upper guns of a ship with two decks of them shoot so much farther.
const UPPER := 3.0
## Metres in a tick, and how high a ball flies, as a share of the way.
const SPEED := 8.0
const ARCH := 0.12
## Ticks of a splash.
const SPLASH := 9
## So much water has to be free around and behind the places (m), and around ships.
const ROOM := 7.0
const WET := 0.3


static func way(bearing: float) -> Vector2:
	return Vector2(sin(bearing), cos(bearing))


## Straight out of that side of a ship (1 = its +x), or ahead.
static func beam(yaw: float, side: int) -> float:
	return yaw if side == AHEAD else yaw + side * PI * 0.5


## As near as the guns of that side come to what is wanted.
static func aim(at: Vector2, yaw: float, side: int, bearing: float, distance: float) -> Array[float]:
	var straight := beam(yaw, side)
	return [at.x, at.y, straight + clampf(wrapf(bearing - straight, -PI, PI), -TRAVERSE, TRAVERSE), clampf(distance, NEAR, FAR)]


## Where the ball of a gun is meant to fall; guns: how many the side has, from the stern to the bow; side: which one.
static func mark(shot: Array[float], gun: int, guns: int, side: int) -> Vector2:
	var out := way(shot[2])
	# a broadside keeps the order of its guns: the one at the stern falls on the side of the stern
	var ahead := Vector2(-out.y, out.x) * side
	return Vector2(shot[0], shot[1]) + out * (shot[3] + (UPPER if gun >= Gunnery.TIER else 0.0)) + ahead * (gun % Gunnery.TIER - (Gunnery.row(guns) - 1) * 0.5) * GAP


## Where it does fall.
static func fall(shot: Array[float], gun: int, guns: int, side: int, tick: int) -> Vector2:
	var a := RegionGenerator.hash01(81, gun, tick) * TAU
	return mark(shot, gun, guns, side) + Vector2(cos(a), sin(a)) * STRAY * RegionGenerator.hash01(82, gun, tick)


static func flight(shot: Array[float]) -> float:
	return shot[3] / SPEED


## Nothing but water on the whole way, and behind it. own: the number of the ship that fires.
static func clear(sim: Simulation, shot: Array[float], guns: int, side: int, own: int) -> bool:
	var out := way(shot[2])
	var across := Vector2(-out.y, out.x)
	var from := Vector2(shot[0], shot[1])
	var half := Gunnery.row(guns) * 0.5 * GAP + 2.0
	var end := from + out * (shot[3] + ROOM)
	for gun: int in guns:
		var to := mark(shot, gun, guns, side) + out * ROOM
		var steps := ceili((shot[3] - 6.0) / 2.0)
		for i: int in steps + 1:
			if not _wet(sim, to.move_toward(from, i * 2.0)):
				return false
	for s: int in [-1, 1]:
		if not _wet(sim, end - out * ROOM + across * s * (half + 3.0)):
			return false
	var time := float(sim.tick)
	var king := sim.harbour.ship
	if king and _hits(from, end, king.pose(time), 14.0 + half):
		return false
	for boat: Boat in sim.fleet.boats.values():
		if boat.id != own and boat.phase != Boat.Phase.AWAY and _hits(from, end, boat.pose(time), sim.fleet.def_of(boat.kind).half_long + half + 2.0):
			return false
	return true


static func _hits(from: Vector2, end: Vector2, pose: Vector3, near: float) -> bool:
	var at := Vector2(pose.x, pose.y)
	return Geometry2D.get_closest_point_to_segment(at, from, end).distance_to(at) < near


static func _wet(sim: Simulation, p: Vector2) -> bool:
	if p.y < 0.0:
		return false
	return SeaChart.free_water(sim, Vector2i(clampi(floori(p.x), 0, sim.region.size - 1), floori(p.y)), WET)
