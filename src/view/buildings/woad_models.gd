class_name WoadModels
extends RefCounted
## Woad: rosettes of long bluish leaves, a corner left to flower for its seeds, and baskets full of leaves. Plants as in
## GardenModels.

const LEAF: Array[Color] = [Color("#578c68", 1.0), Color("#70a67c", 1.0), Color("#44795c", 1.0)]
const DARK := Color("#3a5a48", 0.0)
const BLOOM: Array[Color] = [Color("#f2cf2e", 0.75), Color("#e6bb22", 0.75), Color("#f8df5c", 0.75)]
const STALK := Color("#7fa348", 0.75)


static func patch() -> ArrayMesh:
	return GardenModels._keep(&"woad", rosettes)


static func far_patch() -> ArrayMesh:
	return GardenModels._keep(&"far woad", func(p: GardenModels.Plants) -> void:
		for i: int in 4:
			p.box(GardenModels.Part.LEAF, _root(i), Vector3(-0.2, 0, -0.2), Vector3(0.2, 0.22, 0.2), LEAF[i % 3]))


static func crate(waiting: bool) -> ArrayMesh:
	return GardenModels._keep(StringName("crate woad %s" % waiting), func(p: GardenModels.Plants) -> void:
		basket(p.m, Vector3(0, 0.02, 0), 1.1)
		p.note(GardenModels.Part.WAITING if waiting else GardenModels.Part.CRATE, Vector2.ZERO))


static func _root(i: int) -> Vector2:
	return Vector2(-0.25 + (i % 2) * 0.5, -0.25 + floorf(i / 2.0) * 0.5)


static func rosettes(p: GardenModels.Plants) -> void:
	for i: int in 4:
		var r := _root(i)
		for k: int in 7:
			var a := k * 2.4 + i
			var inner := k > 4
			var out := 0.09 if inner else 0.2 + 0.03 * (k % 2)
			p.beam(GardenModels.Part.LEAF, r, Vector3(cos(a) * 0.02, 0.02, sin(a) * 0.02), Vector3(cos(a) * out, 0.36 if inner else 0.17 + 0.04 * (k % 3), sin(a) * out), 0.095 if not inner else 0.08, LEAF[(i + k) % 3])
	for i: int in 3:
		var r := GardenModels._six(i * 2) + Vector2(0.06, 0.04)
		p.box(GardenModels.Part.REST, r, Vector3(-0.05, 0, -0.04), Vector3(0.06, 0.05, 0.05), LEAF[i])


## One long leaf from its root, for hands and baskets.
static func leaf(m: MeshBuilder, root: Vector3, to: Vector3, wide: float, tone: int) -> void:
	var c := Color(LEAF[tone % 3], 0.0)
	m.beam(root, root + to * 0.5, wide * 0.6, c)
	m.beam(root + to * 0.4, root + to, wide, c)


static func basket(m: MeshBuilder, at: Vector3, k: float) -> void:
	for ring: Array in [[0.0, 0.17], [0.09, 0.2], [0.17, 0.215]]:
		CoopWork._round(m, at + Vector3(0, float(ring[0]) * k, 0), float(ring[1]) * k, 0.09 * k, Color(GardenModels.WICKER if float(ring[0]) != 0.09 else GardenModels.WICKER_DARK, 0.0))
	CoopWork._round(m, at + Vector3(0, 0.25 * k, 0), 0.17 * k, 0.03 * k, Color(LEAF[2], 0.0))
	for i: int in 9:
		var a := i * 2.4
		var inner := i > 5
		var out := (0.07 if inner else 0.2) * k
		leaf(m, at + Vector3(cos(a) * 0.05 * k, 0.24 * k, sin(a) * 0.05 * k), Vector3(cos(a) * out, (0.2 if inner else 0.1 + 0.03 * (i % 2)) * k, sin(a) * out), 0.085 * k, i)


## A cell in full yellow bloom, taller than the rest.
static func bloom(m: MeshBuilder, at: Vector3, turn: int) -> void:
	for i: int in 5:
		var a := i * 2.4 + turn
		var r := 0.0 if i == 0 else 0.3
		var p := at + Vector3(cos(a) * r, 0, sin(a) * r)
		var tall := 0.86 + 0.13 * ((i + turn) % 3)
		m.box(p + Vector3(-0.02, 0, -0.02), p + Vector3(0.02, tall, 0.02), STALK)
		m.box(p + Vector3(-0.1, 0.18, -0.03), p + Vector3(0.1, 0.21, 0.03), Color(LEAF[0], 0.75), true)
		m.box(p + Vector3(-0.03, 0.34, -0.1), p + Vector3(0.03, 0.37, 0.1), Color(LEAF[1], 0.75), true)
		for k: int in 3:
			var half := 0.13 - 0.03 * k
			var y := tall - 0.22 + 0.13 * k
			m.box(p + Vector3(-half, y, -half), p + Vector3(half, y + 0.09, half), BLOOM[(i + k) % 3])
