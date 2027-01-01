class_name KitchenWork
extends RefCounted
## What the cook of the castle does by the progress of the work: cuts what has been brought, carries it in a bowl to the
## kettle, stirs for a long time, tastes, and fills bowls behind the window. Places are in the building before turning, as in
## LeatherWork; the kettle and the fire are drawn by GarrisonView.

## Poses of citizen.gdshader.
const CHOP := 372
const STIR := 118
const TASTE := 180
const FILL := 64
const CHOPPED := 0.34
const STIRRED := 0.76
const TASTED := 0.86
const KITCHEN := &"castle_kitchen"
const AT_BOARD := Vector3(-0.5, -1.28, 180)
const AT_KETTLE := Vector3(1.6, -2.28, 180)
const AT_WINDOW := Vector3(3.0, -0.28, 0)
## What goes into each of the soups.
const INTO: Array[StringName] = [&"fish", &"beans", &"cabbages", &"mushrooms"]
const COLOURS: Array[Color] = [Color("#d9a15a", 0.0), Color("#c9923f", 0.0), Color("#a9b36a", 0.0), Color("#9a6b42", 0.0)]


static func place(p: float) -> Vector3:
	return AT_BOARD if p < CHOPPED else AT_KETTLE if p < TASTED else AT_WINDOW


static func pose(p: float, time: float) -> float:
	if p < CHOPPED:
		return CHOP + fmod(time / 2.9, 1.0) * 0.998
	if p < STIRRED:
		return STIR + fmod(time / 2.4, 1.0) * 0.998
	return TASTE + clampf((p - STIRRED) / (TASTED - STIRRED), 0.0, 1.0) * 0.998 if p < TASTED else FILL + fmod(time / 1.7, 1.0) * 0.998


static func carries(p: float) -> StringName:
	return &"soup_cut" if p >= CHOPPED and p < STIRRED else &"soup_tray" if p >= TASTED else &""


static func tool_of(now: float) -> StringName:
	return &"knife" if now >= CHOP else &"ladle" if now >= TASTE and now < TASTE + 2.0 or now >= STIR and now < STIR + 2.0 else &""


static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var top := CastleHouseModels.FLOOR + 0.78
	# what has been brought stands along the wall
	for i: int in INTO.size():
		if b.input.get(INTO[i], 0) > 0:
			out.append([INTO[i], Transform3D(Basis(Vector3.UP, 0.3 * i), Vector3(3.15 + 0.62 * (i % 2), CastleHouseModels.FLOOR + 0.27, -3.15 + 0.62 * floorf(i / 2.0)))])
	# bowls on the sill, filled and hot
	for i: int in mini(b.output.get(Garrison.THICK, 0), 14):
		@warning_ignore("integer_division")
		out.append([StringName("soup_bowl_%d" % b.recipe), Transform3D(Basis(Vector3.UP, i * 1.1), Vector3(CastleHouseModels.HATCH_X - 0.9 + 0.3 * (i % 7), CastleHouseModels.SILL, 1.22 - 0.3 * (i / 7)))])
	if not b.cycle_active or walking or p >= CHOPPED:
		return out
	# whole ones get fewer, the heap of pieces grows
	var u := p / CHOPPED
	for i: int in ceili(4.0 * (1.0 - u)):
		out.append([StringName("soup_whole_%d" % b.recipe), Transform3D(Basis(Vector3.UP, 0.7 * i), Vector3(-1.0 + 0.19 * (i % 2), top, -2.0 + 0.2 * floorf(i / 2.0)))])
	out.append([StringName("soup_bits_%d" % b.recipe), Transform3D(Basis.from_scale(Vector3.ONE * (0.35 + 0.65 * u)), Vector3(-0.15, top, -1.95))])
	if fmod(time / 2.9, 1.0) < 0.8:
		out.append([StringName("soup_whole_%d" % b.recipe), Transform3D(Basis(Vector3.UP, 0.4), Vector3(-0.5, top, -1.82))])
	return out


static func thing(m: MeshBuilder, what: StringName) -> void:
	if what == &"soup_cut":
		CoopWork._round(m, Vector3(0, -0.12, 0), 0.19, 0.14, YardParts.tint(HouseModels.WOOD_LIGHT, 1.1))
		for i: int in 9:
			var a := i * 2.4
			m.box(Vector3(cos(a) * 0.1 - 0.035, 0.0, sin(a) * 0.1 - 0.035), Vector3(cos(a) * 0.1 + 0.035, 0.06, sin(a) * 0.1 + 0.035), [Color("#e07b35", 0.0), Color("#8fae4a", 0.0), Color("#f0e2b8", 0.0)][i % 3])
		return
	if what == &"soup_tray":
		m.box(Vector3(-0.3, -0.12, -0.17), Vector3(0.3, -0.08, 0.17), HouseModels.WOOD_LIGHT, true)
		for i: int in 2:
			_bowl(m, Vector3(-0.14 + 0.28 * i, -0.08, 0), COLOURS[0])
		return
	if what in [&"soup", &"soup_big"]:
		var one := MeshBuilder.new()
		_bowl(one, Vector3.ZERO, COLOURS[1])
		for i: int in 5:
			var a := i * 2.4
			one.box(Vector3(cos(a) * 0.055 - 0.018, 0.078, sin(a) * 0.055 - 0.018), Vector3(cos(a) * 0.055 + 0.018, 0.1, sin(a) * 0.055 + 0.018), [Color("#e07b35", 0.0), Color("#8fae4a", 0.0), Color("#f0e2b8", 0.0)][i % 3])
		one.beam(Vector3(0.03, 0.06, 0.02), Vector3(0.17, 0.2, 0.06), 0.022, HouseModels.WOOD_LIGHT)
		m.append(one, Transform3D(Basis.from_scale(Vector3.ONE * (7.0 if what == &"soup_big" else 1.6)), Vector3(0, -0.1 if what == &"soup" else 0.0, 0)))
		return
	var n := String(what).right(1).to_int()
	if what.begins_with("soup_bowl"):
		_bowl(m, Vector3.ZERO, COLOURS[n])
	elif what.begins_with("soup_bits"):
		for i: int in 14:
			var a := i * 2.4
			var r := 0.03 * sqrt(float(i)) * 1.3
			var c: Color = [[Color("#e9b9a0", 0.0), Color("#8fae4a", 0.0)], [Color("#d8b45a", 0.0), Color("#e07b35", 0.0)], [Color("#cfe0a0", 0.0), Color("#8fae4a", 0.0)], [Color("#b98a5e", 0.0), Color("#efe0c0", 0.0)]][n][i % 2]
			m.box(Vector3(cos(a) * r - 0.03, 0, sin(a) * r - 0.03), Vector3(cos(a) * r + 0.03, 0.1 - r * 0.5, sin(a) * r + 0.03), c)
	elif n == 0:
		m.box(Vector3(-0.16, 0, -0.045), Vector3(0.1, 0.07, 0.045), Color("#8fb0c0", 0.0), true)
		m.box(Vector3(0.1, 0.01, -0.06), Vector3(0.17, 0.05, 0.06), Color("#6f93a6", 0.0), true)
		m.box(Vector3(-0.13, 0.065, -0.02), Vector3(-0.1, 0.075, 0.02), Color("#25272c", 0.0))
	elif n == 1:
		for i: int in 3:
			m.box(Vector3(-0.11, 0.0, -0.06 + 0.04 * i), Vector3(0.11, 0.035, -0.03 + 0.04 * i), YardParts.tint(Color("#7fae4a", 0.0), 0.9 + 0.12 * i), true)
	elif n == 2:
		m.box(Vector3(-0.09, 0, -0.09), Vector3(0.09, 0.17, 0.09), Color("#9cc06a", 0.0), true)
		m.box(Vector3(-0.11, 0.02, -0.05), Vector3(0.11, 0.12, 0.05), Color("#7fa854", 0.0))
		m.box(Vector3(-0.05, 0.02, -0.11), Vector3(0.05, 0.12, 0.11), Color("#86b05a", 0.0))
	else:
		m.box(Vector3(-0.025, 0, -0.025), Vector3(0.025, 0.08, 0.025), Color("#efe0c0", 0.0))
		m.box(Vector3(-0.075, 0.07, -0.075), Vector3(0.075, 0.12, 0.075), Color("#9a5a34", 0.0), true)
		m.box(Vector3(-0.045, 0.12, -0.045), Vector3(0.045, 0.145, 0.045), Color("#a8683c", 0.0))


static func _bowl(m: MeshBuilder, at: Vector3, c: Color) -> void:
	CoopWork._round(m, at, 0.07, 0.03, YardParts.tint(HouseModels.WOOD, 1.1))
	CoopWork._round(m, at + Vector3(0, 0.03, 0), 0.115, 0.055, YardParts.tint(HouseModels.WOOD, 1.25))
	CoopWork._round(m, at + Vector3(0, 0.082, 0), 0.095, 0.006, c)
