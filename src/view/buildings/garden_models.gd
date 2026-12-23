class_name GardenModels
extends RefCounted
## Vegetables, crates with them and what stands in a garden, after assets/concepts/buildings/vegetables_v01.jpg.
## The plants of one cell are one mesh for garden.gdshader; y = 0 is the soil.

enum Part { LEAF, POLE, FRUIT, FLOWER, CRATE, WAITING, REST }

const BED := Color("#5d3d25")
const GREEN := Color("#4f9a3a")
const DEEP := Color("#3b7f35")
const FRESH := Color("#7fbf4c")
const CARROT := Color("#ee7a22")
const ONION := Color("#dba44e")
const RED_ONION := Color("#8a3a5c")
const POD := Color("#b7cf52")
const PUMPKIN := Color("#ea7a1c")
const PUMPKIN_DARK := Color("#cf6313")
const CABBAGE := Color("#8cc866")
const TURNIP := Color("#f0e6da")
const TURNIP_TOP := Color("#a04a9c")
const POLE := Color("#7a5232")
const HOLE := Color("#452d1a")
const CRATE_WOOD := Color("#a87846")
const CRATE_DARK := Color("#7f5630")
const WICKER := Color("#9b6f42")
const WICKER_DARK := Color("#7c5531")
const POST := Color("#6b4629")
const IRON := Color("#6d7278")
const STRAW := Color("#d9ab4e")

static var _kept: Dictionary[StringName, ArrayMesh] = {}


## Collects boxes that know which part of which plant they are.
class Plants:
	extends RefCounted
	var m := MeshBuilder.new()
	var parts := PackedVector2Array()
	var roots := PackedVector2Array()

	func note(part: Part, root: Vector2) -> void:
		for i: int in range(parts.size(), m.vertices.size()):
			parts.append(Vector2(0.0, part))
			roots.append(root)
			m.colors[i].a = clampf(m.vertices[i].y * 0.5, 0.0, 1.0)

	func box(part: Part, root: Vector2, lo: Vector3, hi: Vector3, c: Color) -> void:
		m.box(lo + Vector3(root.x, 0, root.y), hi + Vector3(root.x, 0, root.y), c)
		note(part, root)

	func beam(part: Part, root: Vector2, a: Vector3, b: Vector3, thick: float, c: Color) -> void:
		m.beam(a + Vector3(root.x, 0, root.y), b + Vector3(root.x, 0, root.y), thick, c)
		# nobody sees its lower end (the last but one of its faces)
		var n := m.indices.size()
		m.indices = m.indices.slice(0, n - 12) + m.indices.slice(n - 6)
		note(part, root)

	func flat(part: Part, root: Vector2, half: float, c: Color) -> void:
		var o := Vector3(root.x, 0.012, root.y)
		m.quad(o + Vector3(-half, 0, -half), o + Vector3(half, 0, -half), o + Vector3(half, 0, half), o + Vector3(-half, 0, half), Vector3.UP, c)
		note(part, root)

	func build() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = m.vertices
		arrays[Mesh.ARRAY_NORMAL] = m.normals
		arrays[Mesh.ARRAY_COLOR] = m.colors
		arrays[Mesh.ARRAY_TEX_UV] = parts
		arrays[Mesh.ARRAY_TEX_UV2] = roots
		arrays[Mesh.ARRAY_INDEX] = m.indices
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return out


static func _keep(key: StringName, make: Callable) -> ArrayMesh:
	if not _kept.has(key):
		var p := Plants.new()
		make.call(p)
		_kept[key] = p.build()
	return _kept[key]


## One cell of a vegetable.
static func patch(kind: StringName) -> ArrayMesh:
	return _keep(kind, func(p: Plants) -> void: _patch(p, kind))


## The same from far away: a few blocks.
static func far_patch(kind: StringName) -> ArrayMesh:
	return _keep(StringName("far " + kind), func(p: Plants) -> void: _far(p, kind))


## A crate with the vegetable (MIXED = with some of each) standing on the bed or at the gate.
static func crate(kind: StringName, waiting: bool) -> ArrayMesh:
	return _keep(StringName("crate %s %s" % [kind, waiting]), func(p: Plants) -> void:
		crate_with(p.m, kind, Vector3(0, 0.02, 0))
		p.note(Part.WAITING if waiting else Part.CRATE, Vector2.ZERO))


static func _patch(p: Plants, kind: StringName) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(kind)
	match kind:
		&"carrots":
			for i: int in 6:
				var r := _six(i)
				p.box(Part.FRUIT, r, Vector3(-0.05, 0, -0.05), Vector3(0.05, 0.1, 0.05), CARROT)
				for k: int in 3:
					var d := Vector2.from_angle(i + k * 2.1) * dice.randf_range(0.1, 0.16)
					p.beam(Part.LEAF, r, Vector3(0, 0.05, 0), Vector3(d.x, dice.randf_range(0.3, 0.46), d.y), 0.06, [GREEN, FRESH, DEEP][(i + k) % 3])
				if i % 2 == 0:
					p.box(Part.FLOWER, r, Vector3(-0.045, 0.4, -0.045), Vector3(0.045, 0.45, 0.045), Color("#f6f2e4"))
		&"onions":
			for i: int in 6:
				var r := _six(i)
				p.box(Part.FRUIT, r, Vector3(-0.075, 0, -0.075), Vector3(0.075, 0.11, 0.075), RED_ONION if i == 4 else ONION)
				for k: int in 3:
					var d := Vector2.from_angle(i * 2.0 + k * 2.1) * 0.07
					p.beam(Part.LEAF, r, Vector3(d.x * 0.3, 0.06, d.y * 0.3), Vector3(d.x, dice.randf_range(0.36, 0.54), d.y), 0.04, [DEEP, GREEN][k % 2])
		&"beans":
			for i: int in 2:
				var r := Vector2(-0.25 + i * 0.5, 0.12 - i * 0.24)
				p.box(Part.POLE, r, Vector3(-0.025, 0, -0.025), Vector3(0.025, 1.5 + 0.16 * i, 0.025), POLE)
				for k: int in 7:
					var a := k * 2.2 + i
					var at := Vector3(cos(a) * 0.1, 0.12 + k * 0.2, sin(a) * 0.1)
					var half := lerpf(0.14, 0.09, k / 6.0)
					p.box(Part.LEAF, r, at - Vector3(half, 0.045, half), at + Vector3(half, 0.045, half), [GREEN, FRESH, DEEP][k % 3])
				for k: int in 4:
					var a := k * 2.6 + i * 2.0
					var at := Vector3(cos(a) * 0.19, 0.42 + k * 0.26, sin(a) * 0.19)
					p.box(Part.FRUIT, r, at - Vector3(0.018, 0.17, 0.018), at + Vector3(0.018, 0.0, 0.018), POD)
					if k % 2:
						p.box(Part.FLOWER, r, at - Vector3(0.03, 0.02, 0.03), at + Vector3(0.03, 0.03, 0.03), Color("#f3b7cb"))
		&"pumpkins":
			var r := Vector2(0.04, 0.0)
			for k: int in 7:
				var d := Vector2.from_angle(k * 0.9 + 0.3) * (0.27 + 0.13 * (k % 2))
				p.beam(Part.LEAF, r, Vector3(0, 0.03, 0), Vector3(d.x, 0.12, d.y), 0.03, DEEP)
				var high := 0.14 + 0.07 * (k % 3)
				p.box(Part.LEAF, r, Vector3(d.x - 0.12, high, d.y - 0.12), Vector3(d.x + 0.12, high + 0.03, d.y + 0.12), [GREEN, DEEP, FRESH][k % 3])
			for k: int in 2:
				var at := Vector3(-0.17 + k * 0.36, 0, 0.2 - k * 0.38)
				var s := 1.0 - k * 0.25
				pumpkin(p.m, at + Vector3(r.x, 0, r.y), s)
				p.note(Part.FRUIT, r)
				p.box(Part.FLOWER, r, at + Vector3(-0.05, 0.2, -0.05), at + Vector3(0.05, 0.25, 0.05), Color("#f5c52e"))
		&"cabbages":
			for i: int in 4:
				var r := Vector2(-0.24 + (i % 2) * 0.48, -0.24 + floori(i / 2.0) * 0.48)
				cabbage(p.m, Vector3(r.x, 0, r.y), 1.0)
				p.note(Part.FRUIT, r)
				for k: int in 4:
					var d := Vector2.from_angle(k * TAU / 4.0 + i)
					p.beam(Part.LEAF, r, Vector3(d.x * 0.05, 0.03, d.y * 0.05), Vector3(d.x * 0.2, 0.17, d.y * 0.2), 0.11, [DEEP, GREEN][k % 2])
		_:
			for i: int in 6:
				var r := _six(i)
				p.box(Part.FRUIT, r, Vector3(-0.07, 0, -0.07), Vector3(0.07, 0.06, 0.07), TURNIP)
				p.box(Part.FRUIT, r, Vector3(-0.065, 0.06, -0.065), Vector3(0.065, 0.12, 0.065), TURNIP_TOP)
				for k: int in 3:
					var d := Vector2.from_angle(i + k * 2.1) * 0.13
					p.beam(Part.LEAF, r, Vector3(0, 0.08, 0), Vector3(d.x, dice.randf_range(0.26, 0.36), d.y), 0.075, [DEEP, GREEN][k % 2])
	# little holes and a few leaves
	for i: int in 4:
		var r := _six(i) + Vector2(0.06, 0.04)
		p.flat(Part.REST, r, 0.06, HOLE)
		if i % 2:
			p.box(Part.REST, r, Vector3(0.09, 0, -0.03), Vector3(0.19, 0.025, 0.03), GREEN)


static func _far(p: Plants, kind: StringName) -> void:
	var fruit: Color = {&"carrots": CARROT, &"onions": ONION, &"beans": POD, &"pumpkins": PUMPKIN, &"cabbages": CABBAGE}.get(kind, TURNIP_TOP)
	if kind == &"beans":
		for i: int in 2:
			p.box(Part.LEAF, Vector2(-0.25 + i * 0.5, 0.12 - i * 0.24), Vector3(-0.14, 0, -0.14), Vector3(0.14, 1.4, 0.14), GREEN)
		return
	var high: float = {&"carrots": 0.36, &"onions": 0.42, &"pumpkins": 0.2, &"cabbages": 0.16}.get(kind, 0.28)
	for z: float in [-0.25, 0.25]:
		p.box(Part.LEAF, Vector2(0, z), Vector3(-0.44, 0, -0.14), Vector3(0.44, high, 0.14), GREEN)
		for x: float in [-0.22, 0.22]:
			var r := 0.17 if kind in [&"pumpkins", &"cabbages"] else 0.08
			var low := 0.0 if r > 0.1 else -0.02
			p.box(Part.FRUIT, Vector2(x, z), Vector3(-r, low, -r), Vector3(r, high + 0.06 if r > 0.1 else 0.08, r), fruit)


static func _six(i: int) -> Vector2:
	return Vector2(-0.33 + (i % 3) * 0.33, -0.25 + floori(i / 3.0) * 0.5)


static func pumpkin(m: MeshBuilder, at: Vector3, s: float) -> void:
	m.box(at + Vector3(-0.17, 0.03, -0.12) * s, at + Vector3(0.17, 0.25, 0.12) * s, PUMPKIN)
	m.box(at + Vector3(-0.12, 0.03, -0.17) * s, at + Vector3(0.12, 0.25, 0.17) * s, PUMPKIN_DARK)
	m.box(at + Vector3(-0.1, 0.0, -0.1) * s, at + Vector3(0.1, 0.28, 0.1) * s, PUMPKIN)
	m.box(at + Vector3(-0.025, 0.28, -0.025) * s, at + Vector3(0.035, 0.36, 0.025) * s, DEEP)


static func cabbage(m: MeshBuilder, at: Vector3, s: float) -> void:
	m.box(at + Vector3(-0.12, 0.02, -0.09) * s, at + Vector3(0.12, 0.2, 0.09) * s, CABBAGE)
	m.box(at + Vector3(-0.09, 0.02, -0.12) * s, at + Vector3(0.09, 0.2, 0.12) * s, CABBAGE.darkened(0.08))
	m.box(at + Vector3(-0.07, 0.2, -0.07) * s, at + Vector3(0.07, 0.235, 0.07) * s, CABBAGE.lightened(0.15))


## A single vegetable, for the hand; the origin is where the hand holds it, the leaves are up.
static func single(m: MeshBuilder, kind: StringName, s := 1.0) -> void:
	match kind:
		&"pumpkins":
			pumpkin(m, Vector3(0, -0.36, 0) * s, s)
			return
		&"cabbages":
			cabbage(m, Vector3(0, -0.24, 0) * s, s)
			return
		&"beans":
			for i: int in 3:
				m.box(Vector3(-0.05 + i * 0.04, -0.2, -0.015), Vector3(-0.02 + i * 0.04, 0.0, 0.015), POD, true)
			return
		&"carrots":
			m.box(Vector3(-0.04, -0.12, -0.04) * s, Vector3(0.04, 0.0, 0.04) * s, CARROT, true)
			m.box(Vector3(-0.025, -0.22, -0.025) * s, Vector3(0.025, -0.12, 0.025) * s, CARROT, true)
		&"onions":
			m.box(Vector3(-0.07, -0.14, -0.07) * s, Vector3(0.07, -0.02, 0.07) * s, ONION, true)
		_:
			m.box(Vector3(-0.07, -0.16, -0.07) * s, Vector3(0.07, -0.08, 0.07) * s, TURNIP, true)
			m.box(Vector3(-0.065, -0.08, -0.065) * s, Vector3(0.065, 0.0, 0.065) * s, TURNIP_TOP, true)
	for k: int in 4:
		var d := Vector2.from_angle(k * 1.571 + 0.4) * 0.1
		m.beam(Vector3(0, -0.02, 0), Vector3(d.x, 0.26, d.y) * maxf(s, 0.55), 0.045 * maxf(s, 0.6), [GREEN, FRESH][k % 2])


## A crate of boards, full; at = the middle of its bottom.
static func crate_with(m: MeshBuilder, kind: StringName, at: Vector3) -> void:
	const W := 0.27
	const D := 0.19
	const H := 0.24
	m.box(at + Vector3(-W + 0.02, 0, -D + 0.02), at + Vector3(W - 0.02, H - 0.07, D - 0.02), CRATE_DARK.darkened(0.25), true)
	for y: float in [0.01, 0.13]:
		for s: int in [-1, 1]:
			m.box(at + Vector3(-W, y, s * D - 0.015), at + Vector3(W, y + 0.1, s * D + 0.015), CRATE_WOOD, true)
			m.box(at + Vector3(s * W - 0.015, y, -D), at + Vector3(s * W + 0.015, y + 0.1, D), CRATE_WOOD.darkened(0.08), true)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			m.box(at + Vector3(x * W - 0.025, 0, z * D - 0.025), at + Vector3(x * W + 0.025, H + 0.02, z * D + 0.025), CRATE_DARK)
	contents(m, kind, at + Vector3(0, H - 0.05, 0), Vector2(W - 0.05, D - 0.05))


## Vegetables heaped up in something: at = the middle of its top.
static func contents(m: MeshBuilder, kind: StringName, at: Vector3, half: Vector2) -> void:
	for i: int in 6:
		var what := kind if kind != Crops.MIXED else Crops.KINDS[i]
		var p := at + Vector3(half.x * (-0.72 + (i % 3) * 0.72), 0.0, half.y * (-0.5 + floori(i / 3.0)))
		var turn := Basis(Vector3.UP, i * 1.9)
		var one := MeshBuilder.new()
		match what:
			&"pumpkins":
				if kind == Crops.MIXED or i in [0, 2, 4]:
					pumpkin(one, Vector3(0, -0.05, 0), 0.62)
			&"cabbages":
				cabbage(one, Vector3(0, -0.04, 0), 0.72)
			&"beans":
				for k: int in 4:
					one.box(Vector3(-0.1, -0.02 + k * 0.022, -0.05 + k * 0.028), Vector3(0.1, 0.01 + k * 0.022, -0.02 + k * 0.028), POD if k % 2 else FRESH, true)
			&"onions":
				one.box(Vector3(-0.06, -0.03, -0.06), Vector3(0.06, 0.075, 0.06), RED_ONION if i == 4 else ONION)
				one.box(Vector3(-0.015, 0.075, -0.015), Vector3(0.015, 0.13, 0.015), STRAW)
			&"carrots":
				one.box(Vector3(-0.1, -0.02, -0.035), Vector3(0.06, 0.05, 0.035), CARROT, true)
				one.beam(Vector3(0.05, 0.02, 0), Vector3(0.14, 0.11, 0.03), 0.05, GREEN)
				one.beam(Vector3(0.05, 0.02, 0), Vector3(0.12, 0.13, -0.04), 0.05, FRESH)
			_:
				one.box(Vector3(-0.06, -0.03, -0.06), Vector3(0.06, 0.03, 0.06), TURNIP)
				one.box(Vector3(-0.055, 0.03, -0.055), Vector3(0.055, 0.075, 0.055), TURNIP_TOP)
				one.beam(Vector3(0, 0.07, 0), Vector3(0.05, 0.17, 0.02), 0.05, GREEN)
				one.beam(Vector3(0, 0.07, 0), Vector3(-0.05, 0.16, -0.03), 0.05, DEEP)
		m.append(one, Transform3D(turn, p))


# --- what stands in a garden ----------------------------------------------------------------------------------

## A metre of woven fence from `a` along `along`; the wands go in front of one stake and behind the next.
static func fence(m: MeshBuilder, a: Vector3, along: Vector3, odd: bool, tall: float) -> void:
	var out := Vector3(along.z, 0, along.x)
	for i: int in 2:
		var at := a + along * (i * 0.5 + 0.25)
		m.box(at - Vector3(0.03, 0.3, 0.03), at + Vector3(0.03, tall + 0.1 + 0.05 * ((i + (1 if odd else 0)) % 2), 0.03), Color(POST, 0.0))
	for k: int in 4:
		var y := 0.08 + k * (tall - 0.14) / 3.0
		for i: int in 2:
			var s := 0.03 if (i + k + (1 if odd else 0)) % 2 else -0.03
			var lo := a + along * i * 0.5 + out * s - out * 0.018
			m.box(lo + Vector3(0, y - 0.05, 0), lo + along * 0.5 + out * 0.036 + Vector3(0, y + 0.05, 0), Color(WICKER if (k + i) % 2 else WICKER_DARK, 0.0), true)


static func post(m: MeshBuilder, at: Vector3, tall: float) -> void:
	m.box(at - Vector3(0.07, 0.3, 0.07), at + Vector3(0.07, tall, 0.07), Color(POST, 0.0))
	m.box(at + Vector3(-0.085, tall, -0.085), at + Vector3(0.085, tall + 0.04, 0.085), Color(WICKER, 0.0))


static func barrel(m: MeshBuilder, at: Vector3) -> void:
	for r: Vector2 in [Vector2(0.27, 0.17), Vector2(0.17, 0.27), Vector2(0.23, 0.23)]:
		m.box(at + Vector3(-r.x, 0, -r.y), at + Vector3(r.x, 0.72, r.y), Color("#8a5c36", 0.0))
	for y: float in [0.12, 0.54]:
		for r: Vector2 in [Vector2(0.28, 0.18), Vector2(0.18, 0.28), Vector2(0.24, 0.24)]:
			m.box(at + Vector3(-r.x, y, -r.y), at + Vector3(r.x, y + 0.06, r.y), Color(IRON, 0.0))
	m.box(at + Vector3(-0.2, 0.7, -0.2), at + Vector3(0.2, 0.735, 0.2), Color("#5fa3c4", 0.0))


## Boards on three sides with what will be good soil next year.
static func compost(m: MeshBuilder, at: Vector3) -> void:
	for y: float in [0.02, 0.18, 0.34]:
		m.box(at + Vector3(-0.42, y, -0.44), at + Vector3(0.42, y + 0.12, -0.39), Color(CRATE_WOOD, 0.0), true)
		for s: int in [-1, 1]:
			m.box(at + Vector3(s * 0.42 - 0.025, y, -0.44), at + Vector3(s * 0.42 + 0.025, y + 0.12, 0.34), Color(CRATE_WOOD.darkened(0.1), 0.0), true)
	m.box(at + Vector3(-0.39, 0, -0.39), at + Vector3(0.39, 0.24, 0.3), Color("#4a3120", 0.0))
	m.box(at + Vector3(-0.27, 0.24, -0.34), at + Vector3(0.22, 0.38, 0.14), Color("#553a26", 0.0))
	for i: int in 6:
		var p := at + Vector3(-0.28 + (i % 3) * 0.24, 0.25 + 0.13 * (1 if i in [1, 2] else 0), -0.2 + floori(i / 3.0) * 0.3)
		m.box(p - Vector3(0.05, 0.02, 0.03), p + Vector3(0.05, 0.02, 0.03), Color([GREEN, CARROT, STRAW, PUMPKIN, FRESH, STRAW][i] as Color, 0.0))


## A little roof on posts with a spade, a rake and a watering can under it; its back is at -z.
static func shelter(m: MeshBuilder, at: Vector3) -> void:
	for x: int in [-1, 1]:
		m.box(at + Vector3(x * 0.42 - 0.04, -0.3, -0.42), at + Vector3(x * 0.42 + 0.04, 1.35, -0.34), Color(POST, 0.0))
		m.box(at + Vector3(x * 0.42 - 0.04, -0.3, 0.28), at + Vector3(x * 0.42 + 0.04, 1.62, 0.36), Color(POST, 0.0))
	for i: int in 5:
		var z := -0.5 + i * 0.2
		m.box(at + Vector3(-0.54, 1.33 + i * 0.065, z), at + Vector3(0.54, 1.39 + i * 0.065, z + 0.21), Color(CRATE_WOOD if i % 2 else WICKER, 0.0), true)
	m.beam(at + Vector3(-0.25, 0, -0.1), at + Vector3(-0.2, 1.15, -0.34), 0.045, Color(CRATE_WOOD, 0.0))
	m.box(at + Vector3(-0.33, 0.0, -0.13), at + Vector3(-0.17, 0.24, -0.09), Color(IRON, 0.0))
	m.beam(at + Vector3(0.02, 0, -0.1), at + Vector3(0.04, 1.2, -0.34), 0.04, Color(CRATE_WOOD, 0.0))
	m.box(at + Vector3(-0.13, 0.0, -0.12), at + Vector3(0.17, 0.05, -0.05), Color(IRON, 0.0))
	watering_can(m, at + Vector3(0.24, 0, 0.1))


static func watering_can(m: MeshBuilder, at: Vector3) -> void:
	var c := Color("#9a8a78", 0.0)
	m.box(at + Vector3(-0.09, 0, -0.09), at + Vector3(0.09, 0.2, 0.09), c)
	m.beam(at + Vector3(0, 0.06, 0.08), at + Vector3(0, 0.24, 0.26), 0.035, c)
	m.box(at + Vector3(-0.045, 0.21, 0.25), at + Vector3(0.045, 0.28, 0.29), c, true)
	m.box(at + Vector3(-0.015, 0.2, -0.08), at + Vector3(0.015, 0.31, -0.05), c)
	m.box(at + Vector3(-0.015, 0.28, -0.08), at + Vector3(0.015, 0.31, 0.08), c, true)


static func sunflowers(m: MeshBuilder, at: Vector3, look: Vector3, n: int) -> void:
	var across := Vector3(look.z, 0, look.x).abs()
	for i: int in n:
		var p := at + across * (-0.3 + i * 0.3)
		var tall := 1.35 + 0.28 * ((i * 2 + 1) % 3)
		m.box(p + Vector3(-0.02, 0, -0.02), p + Vector3(0.02, tall, 0.02), Color(DEEP, 0.75))
		for k: int in 3:
			var d := across * (0.1 if k % 2 else -0.1)
			m.box(p + d + Vector3(-0.09, 0.35 + k * 0.27, -0.05), p + d + Vector3(0.09, 0.38 + k * 0.27, 0.05), Color(GREEN, 0.75), true)
		var h := p + Vector3(0, tall, 0) + look * 0.05
		var wide := across * 0.17 + look.abs() * 0.025
		var narrow := across * 0.11 + look.abs() * 0.03
		m.box(h - wide - Vector3(0, 0.1, 0), h + wide + Vector3(0, 0.1, 0), Color("#f0b81e", 0.0), true)
		m.box(h - narrow - Vector3(0, 0.17, 0), h + narrow + Vector3(0, 0.17, 0), Color("#f7ca35", 0.0), true)
		var eye := across * 0.075 + look.abs() * 0.045
		m.box(h - eye - Vector3(0, 0.075, 0), h + eye + Vector3(0, 0.075, 0), Color("#5a3418", 0.0), true)


## The crow has not read what a scarecrow is for.
static func crow(m: MeshBuilder, at: Vector3) -> void:
	var c := Color("#262a3a", 0.0)
	m.box(at + Vector3(-0.06, 0.03, -0.12), at + Vector3(0.06, 0.15, 0.09), c, true)
	m.box(at + Vector3(-0.045, 0.13, 0.05), at + Vector3(0.045, 0.23, 0.14), c, true)
	m.box(at + Vector3(-0.015, 0.16, 0.14), at + Vector3(0.015, 0.19, 0.21), Color("#c9973a", 0.0), true)
	m.box(at + Vector3(-0.04, 0.08, -0.25), at + Vector3(0.04, 0.12, -0.12), c, true)
