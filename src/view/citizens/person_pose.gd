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


## The pose with both hands around something round before the breast: sitting, standing (share: how high the hands are, from 0.5
## to 1.3 m above the feet) or walking (share: where the step is). wide: from the middle to the palms, below 0.25 m.
const AROUND_SITS := 384
const AROUND_STANDS := 386
const AROUND_WALKS := 388
## How far before the body that is, and how high while one walks.
const AHEAD_SITS := 0.48
const AHEAD := 0.36
const AROUND_HIGH := 0.93


static func around(kind: int, share: float, wide: float) -> float:
	return kind + (floorf(clampf(share, 0.0, 1.0) * 63.0) + clampf(wide / 0.25, 0.02, 0.96)) / 64.0


## Leaning over a table. far: how far before the feet the hands are (0.3..0.7 m). side: 0 = both, so wide apart (at, m from the middle);
## 1 = the right one, -1 = the left one is at that place (at, m to the right), the other one rests.
static func over(side: int, far: float, at: float) -> float:
	var share := floorf(clampf((far - 0.3) / 0.4, 0.0, 1.0) * 63.0)
	return (390 if side == 0 else 392 if side > 0 else 394) + (share + clampf(at / 0.25 if side == 0 else at * 2.0 + 0.5, 0.02, 0.96)) / 64.0


static func high(y: float) -> float:
	return (y - 0.5) / 0.8


## The foot of a side while somebody walks on stilts (172): where the step is and how it leans.
static func stilt(side: int, t: float) -> Transform3D:
	var s := side * 2.0 - 1.0
	var turn := Basis(Vector3.RIGHT, (-s if side else 1.0) * sin(t * TAU) * 0.3)
	return Transform3D(turn, Vector3(s * 0.13, HIP, 0) + turn * Vector3(0, -HIP, 0))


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


## The hand of somebody who pulls up a vegetable (142), and of one who fell and shows what it was (144): the right one.
static func pulled(t: float, fell: bool) -> Vector3:
	var a := Angles.new()
	if fell:
		var show := smoothstep(0.66, 0.76, t)
		a.bend = -0.35 + 0.3 * show
		a.arm = Vector2(0.75, 0.75 - 2.4 * show)
		a.elbow = Vector2(-0.1, -0.1 - 0.75 * show)
		a.spread = Vector2(0.36, 0.26)
		return hand(1, a) + Vector3(0, -0.53, 0)
	var up := smoothstep(0.62, 0.74, t)
	var down := 1.0 - smoothstep(0.9, 1.0, t)
	a.bend = lerpf(0.6, 0.05, up)
	a.arm = Vector2(-0.5, lerpf(-0.95, -1.15 * down, up))
	a.elbow = Vector2(-0.6, lerpf(-0.1, -0.75 * down - 0.1, up))
	a.grip = 0.7 * (1.0 - up)
	return hand(1, a) - Vector3(0, 0.12 * (1.0 - up), 0)


## Hand over hand on a rope that comes from above: both reach up, then draw it down.
static func forked(t: float) -> Vector3:
	var dig := smoothstep(0.02, 0.22, t) * (1.0 - smoothstep(0.32, 0.5, t))
	var toss := smoothstep(0.38, 0.56, t) * (1.0 - smoothstep(0.76, 0.98, t))
	return Vector3(-0.1 + 0.35 * toss, 0.62 - 0.35 * dig + 0.5 * toss, 1.25 - 0.1 * toss)


## Both hands on a rope, leaning back.
static func tug(t: float) -> Angles:
	var s := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.62, 0.95, t))
	var a := Angles.new()
	a.arm = Vector2.ONE * -1.2
	a.elbow = Vector2.ONE * (-0.2 - 0.4 * s)
	a.grip = 0.6
	a.bend = -0.26 - 0.16 * s
	return a


## Sitting at a mortar, both hands on the pestle that goes round.
static func grind(t: float) -> Angles:
	var a := Angles.new()
	a.arm = Vector2.ONE * (-0.82 + 0.13 * cos(t * TAU))
	a.elbow = Vector2.ONE * (-0.72 - 0.1 * cos(t * TAU))
	a.grip = 0.62
	a.bend = 0.2 + 0.05 * cos(t * TAU)
	return a


## Both arms raise something out of a vat.
static func lift(t: float) -> Angles:
	var up := smoothstep(0.05, 0.42, t) * (1.0 - smoothstep(0.9, 1.0, t))
	var a := Angles.new()
	a.arm = Vector2.ONE * (-0.85 - 1.5 * up)
	a.elbow = Vector2.ONE * (-0.35 + 0.1 * up)
	a.grip = 0.35
	a.bend = 0.3 - 0.36 * up
	return a


## The right hand holds up a pair of scales, the left one adds a grain.
static func weigh(t: float) -> Angles:
	var add := smoothstep(0.2, 0.4, t) * (1.0 - smoothstep(0.55, 0.75, t))
	var a := Angles.new()
	a.arm = Vector2(-0.7 - 0.5 * add, -1.5)
	a.elbow = Vector2(-1.1 + 0.3 * add, -0.35)
	a.spread = Vector2(0.06, 0.1)
	return a


## Both hands at a jug from which something is poured.
static func pour(t: float) -> Angles:
	var e := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.86, 0.97, t))
	var a := Angles.new()
	a.arm = Vector2.ONE * (-1.0 - 0.5 * e)
	a.elbow = Vector2.ONE * (-0.75 + 0.25 * e)
	a.grip = 0.5
	a.bend = 0.1 + 0.16 * e
	return a


static func pull(t: float) -> Angles:
	var down := smoothstep(0.25, 0.85, t) * (1.0 - smoothstep(0.9, 1.0, t))
	var a := Angles.new()
	a.arm = Vector2(-2.3 + 1.35 * down, -2.55 + 1.35 * down)
	a.elbow = Vector2(-0.35 - 0.75 * down, -0.3 - 0.75 * down)
	a.grip = 0.55
	a.bend = -0.12 + 0.3 * down
	return a


## The needle goes in, then the hand draws the thread high up.
static func sew(t: float) -> Angles:
	var u := smoothstep(0.3, 0.62, t) * (1.0 - smoothstep(0.78, 1.0, t))
	var a := Angles.new()
	a.arm = Vector2(-0.62, -0.68 - 1.3 * u)
	a.elbow = Vector2(-1.15, -1.2 + 0.55 * u)
	a.spread = Vector2(0.06, 0.06 + 0.4 * u)
	a.grip = 0.4 * (1.0 - u)
	a.bend = 0.2 - 0.12 * u
	return a


## Both hands hold a coat up in front, shake it and then keep it there.
static func shake(t: float) -> Angles:
	var s := sin(t * 40.0) * (1.0 - smoothstep(0.38, 0.45, t))
	var a := Angles.new()
	a.arm = Vector2.ONE * (-1.2 + 0.24 * s)
	a.elbow = Vector2.ONE * (-0.55 - 0.2 * s)
	a.spread = Vector2.ONE * 0.02
	return a


## At an anvil (162); up: how high the hammer is.
static func strike(up: float) -> Angles:
	var a := Angles.new()
	a.arm = Vector2(-0.75, -0.62 - 1.25 * up)
	a.elbow = Vector2(-1.15, -0.7 - 0.85 * up)
	a.swing = 0.3
	a.bend = 0.3 - 0.16 * up
	return a


## Both hands on the lever of a pair of bellows; down: 0 high up, 1 pressed.
static func pump(down: float) -> Angles:
	var a := Angles.new()
	a.arm = Vector2.ONE * lerpf(-1.95, -0.95, down)
	a.elbow = Vector2.ONE * lerpf(-0.35, -0.5, down)
	a.grip = 0.5
	a.bend = lerpf(-0.04, 0.34, down)
	return a
