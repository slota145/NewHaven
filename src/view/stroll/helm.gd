class_name Helm
extends RefCounted
## How a ship answers its helm: sails set more or less, a bow that turns only while it moves, and sand that stops it without
## doing any harm. In real seconds; the simulation is only told where the ship is.

signal bumped(ship: bool)

const TOP := 6.2
const BACK := 0.9
## Sails set and taken in (share per second), and how fast the ship follows (m/s²).
const SET := 0.55
const EASE := 1.1
const TURN := 0.52
## Room between two hulls (m).
const GAP := 0.7

var at := Vector2.ZERO
var yaw := 0.0
var speed := 0.0
var sail := 0.0
var turning := 0.0
var half_long := 6.0
var half_width := 2.1
var quick := 1.0
var nimble := 1.0
## For a while: how much faster than usual, and round the anchor (radians per second, + = towards its +x side; Manoeuvres).
var haste := 1.0
var swing := 0.0
## func(p: Vector2) -> bool: water deep enough for this ship.
var water: Callable
## Other ships: [middle, direction (radians), half length, half width, moves].
var ships: Array[Array] = []
var _rest := 0.0
var _hit_ship := false


func start(place: Vector3) -> void:
	at = Vector2(place.x, place.y)
	yaw = place.z
	speed = 0.0
	sail = 0.0
	turning = 0.0
	haste = 1.0
	swing = 0.0


static func ahead_of(angle: float) -> Vector2:
	return Vector2(sin(angle), cos(angle))


## rudder: 1 = to the right; order: how much sail there should be (0..1), below 0 = none, and astern.
func step(rudder: float, order: float, delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	sail = move_toward(sail, maxf(order, 0.0), SET * delta * (1.0 if order > sail else 2.0))
	var astern := order < 0.0 and sail <= 0.0
	var wanted := -BACK if astern else sail * TOP * quick * haste
	if swing:
		wanted = minf(wanted, TOP * 0.3)
	speed = move_toward(speed, wanted, EASE * delta * (3.0 if haste > 1.0 or swing else 1.6 if absf(wanted) < absf(speed) else 1.0))
	var rate := TURN * nimble * pow(6.0 / half_long, 0.75) * clampf(absf(speed) / 2.2, 0.3, 1.0)
	turning = lerpf(turning, swing if swing else -rudder * rate, 1.0 - exp(-delta * (5.0 if swing else 2.2)))
	_shoved(delta)
	var bad := _bad(at, yaw)
	var turned := yaw + turning * delta
	if _bad(at, turned) <= bad:
		yaw = wrapf(turned, -PI, PI)
	else:
		turning *= 0.5
	bad = _bad(at, yaw)
	var on := at + ahead_of(yaw) * speed * delta
	if absf(speed) < 0.001:
		return
	if _bad(on, yaw) <= bad:
		at = on
		return
	if absf(speed) > 0.7 and _rest <= 0.0:
		_rest = 4.0
		bumped.emit(_hit_ship)
	speed = 0.0
	sail = 0.0


## Thrown back from another hull; nobody says sorry for that.
func bounce(by: float) -> void:
	speed = by
	sail *= 0.4
	_rest = 4.0


## Ships that come along push this one aside: they cannot see who is steering.
func _shoved(delta: float) -> void:
	for s: Array in ships:
		if not s[4]:
			continue
		var on: Vector2 = Geometry2D.get_closest_point_to_segment(at, s[0] - ahead_of(s[1]) * s[2], s[0] + ahead_of(s[1]) * s[2])
		var away := at - on
		if away.length() < half_long + s[3] + 1.0 and away != Vector2.ZERO:
			var to := at + away.normalized() * 3.5 * delta
			if _aground(to, yaw) == 0:
				at = to


## How much of the hull is where it must not be.
func _bad(place: Vector2, angle: float) -> int:
	var n := _aground(place, angle)
	_hit_ship = false
	var ahead := ahead_of(angle)
	for s: Array in ships:
		if place.distance_to(s[0]) > half_long + s[2] + 8.0:
			continue
		var along: Vector2 = ahead_of(s[1]) * (float(s[2]) - float(s[3]) * 0.5)
		for k: int in range(-3, 4):
			var p := place + ahead * (half_long - half_width * 0.5) * k / 3.0
			if Geometry2D.get_closest_point_to_segment(p, s[0] - along, s[0] + along).distance_to(p) < half_width + s[3] + GAP:
				n += 1
				_hit_ship = true
	return n


func _aground(place: Vector2, angle: float) -> int:
	var n := 0
	var ahead := ahead_of(angle)
	var side := Vector2(ahead.y, -ahead.x)
	var parts := ceili(half_long)
	for k: int in range(-parts, parts + 1):
		var share := float(k) / parts
		var wide := half_width * (1.0 - 0.7 * maxf(absf(share) - 0.5, 0.0) * 2.0)
		for j: int in range(-1, 2):
			if not water.call(place + ahead * half_long * share + side * wide * j):
				n += 1
	return n
