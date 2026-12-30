class_name TailorWork
extends RefCounted
## Who does what at the tailor's, by the progress of the work (LeatherWork asks): the first one sits cross-legged on the low
## table and sews a coat, bites off the thread, shakes the coat out and looks at it; the other one cuts a hide in front.

const TABLE := 0.98
## The table the tailor sits on, above the floor, and how much higher the hips are for the folded legs.
const SEAT := 0.42
const LEGS := 0.13
const AT_SEWING := Vector3(2.78, -0.8, 0)
const AT_CUTTING := Vector3(-2.35, 1.74, 0)
## The bar with the coats; so many hang there.
const BAR := Vector3(2.7, 1.78, -2.05)
const HANGING := 5
## The coat: sewn, the thread bitten off, shaken out, looked at.
const BITE_AT := 0.74
const SHAKE_AT := 0.79
## Poses of citizen.gdshader.
const SEW := 120
const BITE := 122
const SHAKE := 124
const CUT := 126
const PUT_ON := 136
const LAP := Vector3(0.0, 0.76, 0.3)


static func place(turn: int) -> Vector3:
	return AT_SEWING if turn == 0 else AT_CUTTING


static func pose(turn: int, p: float, time: float) -> float:
	if turn:
		return CUT + fmod(time / 2.1, 1.0) * 0.998
	if p < BITE_AT:
		return SEW + fmod(time / 2.4, 1.0) * 0.998
	if p < SHAKE_AT:
		return BITE + (p - BITE_AT) / (SHAKE_AT - BITE_AT) * 0.998
	return SHAKE + (p - SHAKE_AT) / (1.0 - SHAKE_AT) * 0.998


## Whether they sit on the table with their legs crossed.
static func crossed(pose_now: float) -> bool:
	return pose_now >= SEW and pose_now < CUT


static func things(b: Building, p: float) -> Array[Array]:
	var out: Array[Array] = []
	var blue: int = b.output.get(CoatSystem.BLUE, 0)
	var coats: int = b.output.get(CoatSystem.COATS, 0) + blue
	for i: int in mini(coats, HANGING):
		out.append([&"blue_coat_hanging" if i < blue else &"coat_hanging", Transform3D(Basis(Vector3.UP, 1.05 + 0.08 * (i % 3 - 1)), Vector3(BAR.x - 0.62 + i * 0.31, BAR.y, BAR.z))])
	for i: int in clampi(coats - HANGING, 0, 3):
		out.append([&"blue_coat" if i < blue - HANGING else &"coat", Transform3D(Basis(Vector3.UP, 0.1 * i), Vector3(3.05, 0.25 + SEAT + 0.08 + i * 0.15, -1.38))])
	for i: int in mini(b.input.get(&"leather", 0), 5):
		out.append([&"leather_sheet", Transform3D(Basis(Vector3.UP, 0.07 * (i % 3 - 1)).scaled(Vector3(0.6, 1.0, 0.8)), Vector3(-2.92, TABLE + i * 0.045, 2.52))])
	for i: int in mini(b.input.get(Hunting.HIDE, 0), 4):
		out.append([&"hide_roll", Transform3D(Basis(Vector3.UP, 0.1 * i) * Basis(Vector3.BACK, 0.0), Vector3(-0.85 + (i % 2) * 0.05, 0.34 + i * 0.17, 1.55))])
	for i: int in mini(ceili(b.input.get(Shepherding.WOOL, 0) / 2.0), 3):
		out.append([&"wool", Transform3D(Basis(Vector3.UP, 0.2 * i), Vector3(-0.75 + 0.62 * (i % 2), 0.45 + 0.4 * floori(i / 2.0), 2.35))])
	for i: int in mini(b.input.get(&"blue_cloth", 0), 3):
		out.append([&"blue_cloth", Transform3D(Basis(Vector3.UP, 0.06 * i), Vector3(-2.92, TABLE + 0.12 + i * 0.2, 2.52))])
	if b.cycle_active and b.recipe == 2:
		out.append([&"blue_cloth", Transform3D(Basis(Vector3.UP, 0.12).scaled(Vector3(1.1, 0.4, 1.0)), Vector3(-2.2, TABLE + 0.04, 2.52))])
	elif b.cycle_active:
		out.append([&"hide_cut", Transform3D(Basis(Vector3.UP, 0.12), Vector3(-2.2, TABLE, 2.52))])
	return out


## The coat and the thread in the tailor's hands.
static func in_hands(pose_now: float, blue := false) -> Array[Array]:
	var out: Array[Array] = []
	if pose_now >= SHAKE:
		var a := PersonPose.shake(pose_now - SHAKE)
		out.append([&"blue_coat_open" if blue else &"coat_open", held(a)])
		return out
	out.append([&"blue_coat_lap" if blue else &"coat_lap", Transform3D(Basis(Vector3.UP, 0.1), LAP)])
	if pose_now < BITE:
		var hand := PersonPose.hand(1, PersonPose.sew(pose_now - SEW))
		var from := LAP + Vector3(0.05, 0.09, 0.02)
		var way := hand - from
		if way.length() > 0.12:
			out.append([&"thread", Transform3D(Basis.looking_at(-way.normalized(), Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, way.length())), from)])
	return out


## A coat held up by its shoulders with both hands.
static func held(a: PersonPose.Angles) -> Transform3D:
	var left := PersonPose.hand(0, a)
	var right := PersonPose.hand(1, a)
	return Transform3D(Basis(Vector3.RIGHT, 0.35 * (a.arm.x + 1.2)), (left + right) * 0.5 + Vector3(0, 0.02, 0.06))
