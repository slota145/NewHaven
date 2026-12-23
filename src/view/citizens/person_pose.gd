class_name PersonPose
extends RefCounted
## Where a hand is in a pose of citizen.gdshader, for things people hold up. The joints and the order of turns are those of
## the shader, and so are the numbers of the poses below: change them in both places.

const HIP := 0.65
const SHOULDER := 1.1
const ELBOW := 0.84
const HAND := 0.585
const ARM_X := 0.33


## The angles of a pose; x is the left side, y the right one.
class Angles:
	extends RefCounted
	var arm := Vector2.ZERO
	var elbow := Vector2(-0.15, -0.15)
	var spread := Vector2(0.06, 0.06)
	var grip := 0.0
	var swing := 0.0
	var bend := 0.0


## The hand of a side (0 left, 1 right) from the feet of somebody whose legs do not lower them.
static func hand(side: int, a: Angles) -> Vector3:
	var s := side * 2.0 - 1.0
	var shoulder := Vector3(s * ARM_X, SHOULDER, 0)
	var v := Vector3(0, HAND - ELBOW, 0).rotated(Vector3.RIGHT, a.elbow[side]) + Vector3(0, ELBOW - SHOULDER, 0)
	v = v.rotated(Vector3.RIGHT, a.arm[side])
	v = v.rotated(Vector3.UP, -s * a.grip - (a.swing if side else 0.0))
	v = v.rotated(Vector3.BACK, s * a.spread[side] * (1.0 - a.grip))
	v += shoulder - Vector3(0, HIP, 0)
	return v.rotated(Vector3.RIGHT, a.bend) + Vector3(0, HIP, 0)


static func proud(t: float) -> Angles:
	var e := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.85, 1.0, t))
	var a := Angles.new()
	a.arm = Vector2(-0.5, -0.6 - 1.15 * e)
	a.elbow = Vector2(-1.0, -1.1 + 0.35 * e)
	a.spread = Vector2(0.06, 0.06)
	a.swing = 0.35
	return a


static func thread(t: float) -> Angles:
	var w := 0.5 - 0.5 * cos(t * TAU)
	var a := Angles.new()
	a.arm = Vector2.ONE * (-0.6 - 0.35 * w)
	a.elbow = Vector2.ONE * (-1.25 + 0.45 * w)
	a.grip = 0.6 * (1.0 - w)
	a.spread = Vector2.ONE * (0.06 + 0.75 * w)
	a.bend = 0.12 - 0.08 * w
	return a
