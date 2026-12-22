class_name CitizenMeshes
extends RefCounted
## The figures of a man and a woman, the boat they cross water in, and the camp's tent and fire. Built from boxes in the style of
## the concepts; about 1.7 m tall, looking towards +z. Colours of the figures are codes for citizen.gdshader.

enum Part { SHIRT, TROUSERS, SKIN, HAIR, SHOES, HANDLE, AXE, SAW, HOE, HOE_HEAD }
enum Limb { NONE, LEFT_LEG, RIGHT_LEG, LEFT_ARM, RIGHT_ARM, SLIDE }


static func person(female: bool) -> ArrayMesh:
	var b := MeshBuilder.new()
	for side: int in [-1, 1]:
		var leg := Limb.LEFT_LEG if side < 0 else Limb.RIGHT_LEG
		var arm := Limb.LEFT_ARM if side < 0 else Limb.RIGHT_ARM
		_box(b, Vector3(side * 0.11, 0.05, 0.03), Vector3(0.17, 0.1, 0.27), Part.SHOES, leg, 0.75)
		_box(b, Vector3(side * 0.11, 0.42, 0.0), Vector3(0.16, 0.66, 0.18), Part.TROUSERS, leg, 0.75)
		_box(b, Vector3(side * 0.29, 1.08, 0.0), Vector3(0.13, 0.42, 0.17), Part.SHIRT, arm, 1.25)
		_box(b, Vector3(side * 0.29, 0.81, 0.0), Vector3(0.12, 0.13, 0.14), Part.SKIN, arm, 1.25)
	_box(b, Vector3(0.0, 1.0, 0.0), Vector3(0.44, 0.6, 0.26), Part.SHIRT)
	_box(b, Vector3(0.0, 1.46, 0.0), Vector3(0.32, 0.32, 0.3), Part.SKIN)
	_box(b, Vector3(0.0, 1.64, -0.02), Vector3(0.36, 0.12, 0.36), Part.HAIR)
	_box(b, Vector3(0.0, 1.5, -0.17), Vector3(0.36, 0.28, 0.08), Part.HAIR)
	if female:
		_box(b, Vector3(0.0, 0.52, 0.0), Vector3(0.5, 0.52, 0.38), Part.TROUSERS)
		_box(b, Vector3(0.0, 1.22, -0.18), Vector3(0.24, 0.34, 0.08), Part.HAIR)
	# the axe, held in the right hand
	_box(b, Vector3(0.29, 0.8, 0.3), Vector3(0.06, 0.06, 0.7), Part.HANDLE, Limb.RIGHT_ARM, 1.25)
	_box(b, Vector3(0.29, 0.75, 0.6), Vector3(0.07, 0.26, 0.14), Part.AXE, Limb.RIGHT_ARM, 1.25)
	# a long saw for two, held in front
	_box(b, Vector3(0.0, 1.08, 1.0), Vector3(0.04, 0.16, 1.5), Part.SAW, Limb.SLIDE)
	_box(b, Vector3(0.29, 0.8, 0.45), Vector3(0.05, 0.05, 1.2), Part.HOE, Limb.RIGHT_ARM, 1.25)
	_box(b, Vector3(0.29, 0.7, 1.02), Vector3(0.24, 0.22, 0.05), Part.HOE_HEAD, Limb.RIGHT_ARM, 1.25)
	return b.build()


static func boat() -> ArrayMesh:
	var b := MeshBuilder.new()
	var wood := Color("#7a5232", 0.0)
	var light := Color("#9c6e45", 0.0)
	b.box(Vector3(-0.45, -0.1, -1.0), Vector3(0.45, 0.05, 1.0), wood)
	for side: int in [-1, 1]:
		b.box(Vector3(side * 0.5 - 0.06, -0.1, -1.0), Vector3(side * 0.5 + 0.06, 0.35, 1.0), light)
	b.box(Vector3(-0.45, -0.1, -1.1), Vector3(0.45, 0.35, -0.98), light)
	b.box(Vector3(-0.35, -0.05, 1.0), Vector3(0.35, 0.38, 1.2), light, true)
	b.box(Vector3(-0.15, 0.0, 1.2), Vector3(0.15, 0.42, 1.4), wood, true)
	return b.build()


## What somebody carries in their arms, around the middle of the load.
static func load_of(good: StringName) -> ArrayMesh:
	var b := MeshBuilder.new()
	match good:
		&"wood":
			for at: Vector2 in [Vector2(-0.1, -0.08), Vector2(0.1, -0.08), Vector2(0.0, 0.1)]:
				b.box(Vector3(-0.6, at.y - 0.09, at.x - 0.09), Vector3(0.6, at.y + 0.09, at.x + 0.09), Color("#6b4a2e", 0.0))
				b.box(Vector3(-0.61, at.y - 0.06, at.x - 0.06), Vector3(0.61, at.y + 0.06, at.x + 0.06), Color("#d9b27c", 0.0), true)
		&"planks":
			for i: int in 4:
				b.box(Vector3(-0.75, -0.12 + i * 0.07, -0.16), Vector3(0.75, -0.07 + i * 0.07, 0.16), Color("#d8ab66", 0.0), true)
		&"bundle":
			# belongings tied up in cloth, with a blanket on top
			b.box(Vector3(-0.26, -0.22, -0.18), Vector3(0.26, 0.14, 0.18), Color("#b8906a", 0.0), true)
			b.box(Vector3(-0.28, -0.07, -0.2), Vector3(0.28, -0.02, 0.2), Color("#6b4a2e", 0.0), true)
			b.box(Vector3(-0.3, 0.14, -0.13), Vector3(0.3, 0.32, 0.13), Color("#7d8fae", 0.0), true)
			b.box(Vector3(-0.31, 0.17, -0.09), Vector3(0.31, 0.29, 0.09), Color("#c9d2e0", 0.0), true)
		&"rod":
			return PortMeshes.rod()
		&"pole":
			return PortMeshes.pole()
		&"line":
			return PortMeshes.line()
		&"bobber":
			return PortMeshes.bobber()
		&"caught":
			return PortMeshes.caught()
		&"oar":
			return PortMeshes.oar()
		&"rowboat":
			return PortMeshes.rowboat().build()
		&"rowboat_out":
			return PortMeshes.rowboat(false).build()
		&"basket":
			return PortMeshes.fish_basket(false)
		&"fish_grey":
			return PortMeshes.fish_lying(false)
		&"fish_red":
			return PortMeshes.fish_lying(true)
		&"fish":
			return PortMeshes.fish_basket()
		&"bread":
			b.box(Vector3(-0.3, -0.15, -0.2), Vector3(0.3, 0.08, 0.2), Color("#8a6238", 0.0), true)
			for i: int in 3:
				b.box(Vector3(-0.26 + i * 0.18, 0.05, -0.14), Vector3(-0.1 + i * 0.18, 0.17, 0.14), Color("#c78040", 0.0))
		&"stone":
			b.box(Vector3(-0.26, -0.16, -0.18), Vector3(0.26, 0.16, 0.18), Color("#b0aba2", 0.0), true)
		_:
			# a sack; grain shows at the top
			b.box(Vector3(-0.24, -0.2, -0.17), Vector3(0.24, 0.2, 0.17), Color("#e6d9b8" if good == &"flour" else "#b9945a", 0.0), true)
			b.box(Vector3(-0.14, 0.2, -0.1), Vector3(0.14, 0.28, 0.1), Color("#f3ead6" if good == &"flour" else "#e0b44e", 0.0))
	return b.build()


## Crates and barrels by the campfire while the camp is the store.
static func camp_store() -> ArrayMesh:
	var b := MeshBuilder.new()
	var crate := Color("#9c6e45", 0.0)
	var beam := Color("#5a3a22", 0.0)
	for at: Vector3 in [Vector3(-0.8, 0.0, 0.0), Vector3(0.1, 0.0, 0.1), Vector3(-0.35, 0.7, 0.05)]:
		b.box(at + Vector3(-0.38, 0.0, -0.35), at + Vector3(0.38, 0.7, 0.35), crate)
		b.box(at + Vector3(-0.4, 0.3, -0.37), at + Vector3(0.4, 0.4, 0.37), beam, true)
	b.box(Vector3(0.65, 0.0, -0.3), Vector3(1.2, 0.8, 0.25), Color("#7a5232", 0.0))
	b.box(Vector3(0.62, 0.2, -0.33), Vector3(1.23, 0.28, 0.28), Color("#5f5b55", 0.0), true)
	b.box(Vector3(0.62, 0.55, -0.33), Vector3(1.23, 0.63, 0.28), Color("#5f5b55", 0.0), true)
	return b.build()


static func tent() -> ArrayMesh:
	var b := MeshBuilder.new()
	var steps := 6
	for i: int in steps:
		var half := 1.25 * (1.0 - float(i) / steps)
		var shade := 1.0 - 0.06 * (i % 2)
		var y := i * 0.3
		var cloth := Color(0.94 * shade, 0.89 * shade, 0.78 * shade, 0.0)
		b.box(Vector3(-half, y, -1.2), Vector3(half, y + 0.3, 1.2), cloth)
		if i < 4:  # the dark way in
			b.box(Vector3(-half * 0.4, y, 1.2), Vector3(half * 0.4, y + 0.3, 1.22), Color("#3b2415", 0.0))
	b.box(Vector3(-0.05, 1.8, -1.25), Vector3(0.05, 1.95, 1.25), Color("#5a3a22", 0.0))
	return b.build()


static func campfire() -> ArrayMesh:
	var b := MeshBuilder.new()
	for i: int in 8:
		var d := Vector2.from_angle(i * TAU / 8.0) * 0.6
		b.box(Vector3(d.x - 0.14, 0.0, d.y - 0.14), Vector3(d.x + 0.14, 0.2, d.y + 0.14), Color("#88837c", 0.0))
	b.box(Vector3(-0.5, 0.0, -0.1), Vector3(0.5, 0.18, 0.1), Color("#5a3a22", 0.0))
	b.box(Vector3(-0.1, 0.05, -0.5), Vector3(0.1, 0.23, 0.5), Color("#5a3a22", 0.0))
	return b.build()


static func flame() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(Vector3(-0.22, 0.2, -0.22), Vector3(0.22, 0.5, 0.22), Color("#e8873a"))
	b.box(Vector3(-0.13, 0.5, -0.13), Vector3(0.13, 0.75, 0.13), Color("#ffb84a"))
	b.box(Vector3(-0.06, 0.75, -0.06), Vector3(0.06, 0.95, 0.06), Color("#ffd98a"))
	return b.build()


static func _box(b: MeshBuilder, centre: Vector3, size: Vector3, part: Part, limb: Limb = Limb.NONE,
		joint: float = 0.0) -> void:
	b.box(centre - size * 0.5, centre + size * 0.5, Color(part / 10.0, limb / 10.0, joint / 2.0), true, 1.0)
