class_name SpiceModels
extends RefCounted
## Spices, baskets with them and what stands in their garden, after assets/concepts/buildings/spice_garden_v01.jpg: crocuses
## for saffron, pepper on poles, ginger, fennel and poppies in low woven beds around a round pond, a striped sunshade with
## benches, little cinnamon trees. The plants of one cell are one mesh for garden.gdshader; y = 0 is the soil.

const SAFFRON := &"saffron"
const PEPPER := &"pepper"
const GINGER := &"ginger"
const FENNEL := &"fennel"
const POPPIES := &"poppies"
const KINDS: Array[StringName] = [SAFFRON, POPPIES, FENNEL, PEPPER, GINGER]
const PETAL: Array[Color] = [Color("#8d63c9"), Color("#a57fdc"), Color("#7a52b5")]
const THREAD := Color("#e8622a")
const CORN := Color("#b5482c")
const ROOT := Color("#dcb878")
const YELLOW := Color("#f2cc3c")
const RED: Array[Color] = [Color("#d8332a"), Color("#e84c38")]
const BARK := Color("#a8583a", 0.0)
const WATER := Color("#4f9fb0", 0.0)
const WATER_LIGHT := Color("#79c0c8", 0.0)
const STONE: Array[Color] = [Color("#98a0a4", 0.0), Color("#868e94", 0.0), Color("#a9b0b2", 0.0)]
const STRIPES: Array[Color] = [Color("#c8432f", 0.0), Color("#f0dba4", 0.0), Color("#3f8478", 0.0), Color("#f0dba4", 0.0)]
## What is seen in sacks and on tables: saffron, chilli, turmeric, pepper, cinnamon.
const HEAPS: Array[Color] = [Color("#efb01f", 0.0), Color("#c9331f", 0.0), Color("#e07a22", 0.0), Color("#4a3426", 0.0), Color("#a0592c", 0.0)]


static func patch(kind: StringName) -> ArrayMesh:
	return GardenModels._keep(kind, func(p: GardenModels.Plants) -> void: _patch(p, kind))


static func far_patch(kind: StringName) -> ArrayMesh:
	return GardenModels._keep(StringName("far " + kind), func(p: GardenModels.Plants) -> void: _far(p, kind))


static func crate(waiting: bool) -> ArrayMesh:
	return GardenModels._keep(StringName("spice basket %s" % waiting), func(p: GardenModels.Plants) -> void:
		basket(p.m, Vector3(0, 0.02, 0), 1.0)
		p.note(GardenModels.Part.WAITING if waiting else GardenModels.Part.CRATE, Vector2.ZERO))


static func _patch(p: GardenModels.Plants, kind: StringName) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(kind)
	const LEAF := GardenModels.Part.LEAF
	const FRUIT := GardenModels.Part.FRUIT
	var greens: Array[Color] = [GardenModels.GREEN, GardenModels.FRESH, GardenModels.DEEP]
	match kind:
		SAFFRON:
			for i: int in 6:
				var r := GardenModels._six(i)
				for k: int in 3:
					var d := Vector2.from_angle(i + k * 2.1) * 0.12
					p.beam(LEAF, r, Vector3(0, 0, 0), Vector3(d.x, dice.randf_range(0.14, 0.24), d.y), 0.03, greens[k])
				var up := dice.randf_range(0.17, 0.27)
				p.box(FRUIT, r, Vector3(-0.045, up - 0.06, -0.045), Vector3(0.045, up, 0.045), PETAL[2])
				for k: int in 4:
					var d := Vector2.from_angle(k * TAU / 4.0 + i * 0.7)
					p.beam(FRUIT, r, Vector3(d.x * 0.03, up - 0.03, d.y * 0.03), Vector3(d.x * 0.1, up + 0.13, d.y * 0.1), 0.075, PETAL[(i + k) % 3])
				p.box(FRUIT, r, Vector3(-0.02, up, -0.02), Vector3(0.02, up + 0.12, 0.02), THREAD)
		PEPPER:
			for i: int in 2:
				var r := Vector2(-0.24 + i * 0.48, 0.14 - i * 0.28)
				var tall := 1.42 + 0.2 * i
				p.box(GardenModels.Part.POLE, r, Vector3(-0.035, 0, -0.035), Vector3(0.035, tall, 0.035), GardenModels.POLE)
				for k: int in 9:
					var a := k * 2.2 + i
					var at := Vector3(cos(a) * 0.12, 0.1 + k * 0.155, sin(a) * 0.12)
					var half := lerpf(0.14, 0.08, k / 8.0)
					p.box(LEAF, r, at - Vector3(half, 0.05, half), at + Vector3(half, 0.05, half), greens[k % 3])
				for k: int in 5:
					var a := k * 2.6 + i * 2.0
					var at := Vector3(cos(a) * 0.2, 0.42 + k * 0.22, sin(a) * 0.2)
					for s: int in 3:
						p.box(FRUIT, r, at + Vector3(-0.026, -0.07 * s - 0.05, -0.026), at + Vector3(0.026, -0.07 * s, 0.026), CORN if (s + k) % 2 else CORN.darkened(0.25))
		GINGER:
			for i: int in 3:
				var r := Vector2(-0.3 + i * 0.3, 0.16 if i % 2 else -0.14)
				for k: int in 2:
					var lean := Vector2.from_angle(i * 1.9 + k * PI) * 0.15
					var tall := dice.randf_range(0.62, 0.86)
					p.beam(LEAF, r, Vector3.ZERO, Vector3(lean.x, tall, lean.y), 0.04, greens[k])
					for n: int in 4:
						var u := 0.3 + n * 0.22
						var out := Vector2(-lean.y, lean.x).normalized() * (0.2 if n % 2 else -0.2)
						p.beam(LEAF, r, Vector3(lean.x * u, tall * u, lean.y * u), Vector3(lean.x * u + out.x, tall * u + 0.13, lean.y * u + out.y), 0.055, greens[(n + i) % 3])
				p.box(FRUIT, r, Vector3(-0.12, 0, -0.05), Vector3(0.12, 0.075, 0.05), ROOT)
				p.box(FRUIT, r, Vector3(-0.03, 0, -0.12), Vector3(0.06, 0.06, 0.13), ROOT.darkened(0.08))
				p.box(FRUIT, r, Vector3(0.05, 0.05, -0.03), Vector3(0.11, 0.11, 0.03), ROOT.lightened(0.12))
		FENNEL:
			for i: int in 3:
				var r := Vector2(-0.28 + i * 0.28, -0.13 if i % 2 else 0.15)
				var tall := dice.randf_range(0.72, 0.98)
				p.beam(LEAF, r, Vector3.ZERO, Vector3(0.02, tall, 0), 0.032, GardenModels.FRESH)
				for k: int in 5:
					var d := Vector2.from_angle(k * 1.26 + i) * 0.17
					p.beam(LEAF, r, Vector3(0, 0.05 + 0.07 * k, 0), Vector3(d.x, 0.24 + 0.09 * k, d.y), 0.03, [GardenModels.FRESH, GardenModels.GREEN][k % 2])
				for k: int in 4:
					var d := Vector2.from_angle(k * TAU / 4.0 + i * 0.5) * (0.15 if k else 0.0)
					var up := tall - (0.13 if k else 0.0)
					p.beam(LEAF, r, Vector3(0, tall - 0.24, 0), Vector3(d.x, up, d.y), 0.02, GardenModels.FRESH)
					p.box(FRUIT, r, Vector3(d.x - 0.085, up, d.y - 0.035), Vector3(d.x + 0.085, up + 0.035, d.y + 0.035), YELLOW)
					p.box(FRUIT, r, Vector3(d.x - 0.035, up, d.y - 0.085), Vector3(d.x + 0.035, up + 0.045, d.y + 0.085), YELLOW.lightened(0.15))
		_:
			for i: int in 5:
				var r := GardenModels._six(i) + Vector2(0.06 if i > 2 else 0.0, 0)
				for k: int in 3:
					var d := Vector2.from_angle(i + k * 2.1) * 0.14
					p.beam(LEAF, r, Vector3.ZERO, Vector3(d.x, 0.13, d.y), 0.06, greens[(k + i) % 3])
				var tall := dice.randf_range(0.34, 0.56)
				var d := Vector2.from_angle(i * 2.0) * 0.05
				p.beam(LEAF, r, Vector3.ZERO, Vector3(d.x, tall, d.y), 0.025, GardenModels.GREEN)
				p.box(FRUIT, r, Vector3(d.x - 0.095, tall, d.y - 0.055), Vector3(d.x + 0.095, tall + 0.065, d.y + 0.055), RED[i % 2])
				p.box(FRUIT, r, Vector3(d.x - 0.055, tall - 0.005, d.y - 0.095), Vector3(d.x + 0.055, tall + 0.06, d.y + 0.095), RED[(i + 1) % 2])
				p.box(FRUIT, r, Vector3(d.x - 0.03, tall + 0.05, d.y - 0.03), Vector3(d.x + 0.03, tall + 0.085, d.y + 0.03), Color("#33262a"))
	for i: int in 3:
		p.flat(GardenModels.Part.REST, GardenModels._six(i * 2) + Vector2(0.06, 0.04), 0.06, GardenModels.HOLE)


static func _far(p: GardenModels.Plants, kind: StringName) -> void:
	const LEAF := GardenModels.Part.LEAF
	const FRUIT := GardenModels.Part.FRUIT
	if kind == PEPPER:
		for i: int in 2:
			var r := Vector2(-0.24 + i * 0.48, 0.14 - i * 0.28)
			p.box(LEAF, r, Vector3(-0.15, 0, -0.15), Vector3(0.15, 1.45, 0.15), GardenModels.GREEN)
			p.box(FRUIT, r, Vector3(-0.19, 0.4, -0.05), Vector3(0.19, 1.1, 0.05), CORN)
		return
	var high: float = {SAFFRON: 0.18, GINGER: 0.62, FENNEL: 0.66}.get(kind, 0.32)
	var top: Color = {SAFFRON: PETAL[1], GINGER: ROOT, FENNEL: YELLOW}.get(kind, RED[0])
	for z: float in [-0.25, 0.25]:
		p.box(LEAF, Vector2(0, z), Vector3(-0.42, 0, -0.13), Vector3(0.42, high, 0.13), GardenModels.GREEN)
		for x: float in [-0.24, 0.24]:
			if kind == GINGER:
				p.box(FRUIT, Vector2(x, z), Vector3(-0.12, 0, -0.17), Vector3(0.12, 0.08, 0.17), top)
			else:
				p.box(FRUIT, Vector2(x, z), Vector3(-0.15, high, -0.11), Vector3(0.15, high + 0.1, 0.11), top)


## One picked plant for the hand; its middle at the origin.
static func single(m: MeshBuilder, kind: StringName) -> void:
	match kind:
		GINGER:
			m.box(Vector3(-0.17, -0.16, -0.05), Vector3(0.15, -0.05, 0.05), ROOT, true)
			m.box(Vector3(-0.1, -0.24, -0.04), Vector3(-0.02, -0.05, 0.05), ROOT.darkened(0.08), true)
			m.box(Vector3(0.05, -0.22, -0.05), Vector3(0.13, -0.08, 0.03), ROOT.lightened(0.08), true)
			for k: int in 3:
				m.beam(Vector3(-0.05 + k * 0.05, -0.05, 0), Vector3(-0.16 + k * 0.15, 0.42, 0.04 * k), 0.045, [GardenModels.GREEN, GardenModels.FRESH, GardenModels.DEEP][k])
		PEPPER:
			for s: int in 4:
				m.box(Vector3(-0.03, -0.06 * s - 0.05, -0.03), Vector3(0.03, -0.06 * s, 0.03), CORN if s % 2 else CORN.darkened(0.25), true)
			m.box(Vector3(-0.07, 0, -0.05), Vector3(0.07, 0.03, 0.05), GardenModels.GREEN, true)
		_:
			var c: Color = {SAFFRON: PETAL[1], FENNEL: YELLOW}.get(kind, RED[1])
			m.beam(Vector3(0, -0.14, 0), Vector3.ZERO, 0.025, GardenModels.FRESH)
			for k: int in 4:
				var d := Vector2.from_angle(k * TAU / 4.0)
				m.beam(Vector3(d.x * 0.02, -0.02, d.y * 0.02), Vector3(d.x * 0.08, 0.1, d.y * 0.08), 0.06, c if k % 2 else c.darkened(0.1))
			m.box(Vector3(-0.02, 0, -0.02), Vector3(0.02, 0.1, 0.02), THREAD if kind == SAFFRON else Color("#33262a"))


## A round basket full of flowers and leaves; at = the middle of its bottom.
static func basket(m: MeshBuilder, at: Vector3, k: float) -> void:
	for ring: Array in [[0.0, 0.17, GardenModels.WICKER_DARK], [0.07, 0.205, GardenModels.WICKER], [0.14, 0.225, GardenModels.WICKER_DARK]]:
		CoopWork._round(m, at + Vector3(0, float(ring[0]) * k, 0), float(ring[1]) * k, 0.07 * k, Color(ring[2] as Color, 0.0))
	CoopWork._round(m, at + Vector3(0, 0.2 * k, 0), 0.19 * k, 0.03 * k, Color(GardenModels.DEEP, 0.0))
	for i: int in 9:
		var d := Vector2.from_angle(i * 2.4) * (0.03 + 0.017 * i)
		var c: Color = [PETAL[1], RED[1], YELLOW, PETAL[0], GardenModels.FRESH, CORN][i % 6]
		var p := at + Vector3(d.x, 0.22, d.y) * k
		m.box(p - Vector3(0.04, 0, 0.04) * k, p + Vector3(0.04, 0.05 + 0.02 * (i % 3), 0.04) * k, Color(c, 0.0))


# --- what stands in the garden --------------------------------------------------------------------------------

## A metre of low wattle at the edge of a bed; y = 0 is the soil.
static func edging(m: MeshBuilder, a: Vector3, along: Vector3, odd: bool) -> void:
	var out := Vector3(along.z, 0, along.x)
	for i: int in 2:
		var at := a + along * (i * 0.5 + 0.25)
		m.box(at - Vector3(0.03, 0.2, 0.03), at + Vector3(0.03, 0.31 + 0.04 * i, 0.03), Color(GardenModels.POST, 0.0))
	for k: int in 2:
		var y := 0.08 + k * 0.13
		for i: int in 2:
			var s := 0.028 if (i + k + (1 if odd else 0)) % 2 else -0.028
			var lo := a + along * i * 0.5 + out * s - out * 0.02
			m.box(lo + Vector3(0, y - 0.06, 0), lo + along * 0.5 + out * 0.04 + Vector3(0, y + 0.055, 0), Color(GardenModels.WICKER if (k + i) % 2 else GardenModels.WICKER_DARK, 0.0), true)


## A round pond with a rim of grey stones, water lilies and somebody who lives there. r = to the outer edge of the rim.
static func pond(m: MeshBuilder, at: Vector3, r: float) -> void:
	var n := 14 if r > 1.2 else 10
	for i: int in n:
		var one := MeshBuilder.new()
		var half := PI * r / n
		one.box(Vector3(-half + 0.015, -0.2, r - 0.27), Vector3(half - 0.015, 0.3 + 0.03 * (i * 5 % 3), r), STONE[i * 2 % 3])
		m.append(one, Transform3D(Basis(Vector3.UP, i * TAU / n), at))
	var water := m.colors.size()
	CoopWork._round(m, at + Vector3(0, 0.0, 0), r - 0.2, 0.17, WATER)
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i: int in 5:
		var p := at + Vector3(dice.randf_range(-0.5, 0.35), 0.173, dice.randf_range(-0.5, 0.5)) * Vector3(r - 0.3, 1, r - 0.3)
		m.level(Vector2(p.x, p.z), Vector2(p.x + dice.randf_range(0.14, 0.3), p.z + 0.035), p.y, WATER_LIGHT)
	# in winter it is ice, swept by the wind
	for i: int in range(water, m.colors.size()):
		m.colors[i].a = BuildingModels.INSIDE
	for i: int in 4:
		var a := 0.6 + i * 1.7
		var p := at + Vector3(cos(a), 0, sin(a)) * (r - 0.52) + Vector3(0, 0.17, 0)
		CoopWork._round(m, p, 0.15 - 0.02 * (i % 2), 0.018, Color("#4f8f3f", 0.0))
		if i == 1:
			for k: int in 5:
				var d := Vector3(cos(k * TAU / 5.0), 0, sin(k * TAU / 5.0))
				m.beam(p + d * 0.02 + Vector3(0, 0.02, 0), p + d * 0.1 + Vector3(0, 0.1, 0), 0.055, Color("#f2b8cb", 0.0))
			m.box(p + Vector3(-0.025, 0.02, -0.025), p + Vector3(0.025, 0.08, 0.025), Color("#f4cf4a", 0.0))
	# on the rim in the sun
	frog(m, at + Vector3(0.0, 0.33, r - 0.14))


static func frog(m: MeshBuilder, at: Vector3) -> void:
	var c := Color("#6fae3c", 0.0)
	m.box(at + Vector3(-0.055, 0, -0.06), at + Vector3(0.055, 0.065, 0.05), c)
	m.box(at + Vector3(-0.045, 0.05, 0.0), at + Vector3(0.045, 0.105, 0.075), Color("#7dbd48", 0.0))
	for s: float in [-1.0, 1.0]:
		m.box(at + Vector3(s * 0.03 - 0.018, 0.1, 0.025), at + Vector3(s * 0.03 + 0.018, 0.135, 0.06), Color("#f2eec0", 0.0))
		m.box(at + Vector3(s * 0.075 - 0.025, 0, -0.06), at + Vector3(s * 0.075 + 0.025, 0.035, 0.03), c.darkened(0.1))


## A striped cloth on four posts, sagging in the middle, over the path; a bench on each side and a pot of something red.
## The path under it goes along z, the back is at -z; 3 m wide and 2 m deep around `at`.
static func sunshade(m: MeshBuilder) -> void:
	for x: float in [-1.35, 1.35]:
		for z: float in [-0.88, 0.88]:
			m.box(Vector3(x - 0.055, -0.3, z - 0.055), Vector3(x + 0.055, 1.95 if z > 0.0 else 2.2, z + 0.055), Color(GardenModels.POST, 0.0))
	for z: float in [-0.88, 0.88]:
		m.box(Vector3(-1.45, (1.87 if z > 0.0 else 2.12), z - 0.04), Vector3(1.45, (1.95 if z > 0.0 else 2.2), z + 0.04), Color(GardenModels.CRATE_WOOD, 0.0), true)
	var n := 9
	for i: int in n:
		var x0 := -1.44 + i * 2.88 / n
		var x1 := x0 + 2.88 / n
		for k: int in 4:
			var z0 := -1.0 + k * 0.5
			var z1 := z0 + 0.5
			var y0 := _cloth(z0)
			var y1 := _cloth(z1)
			var c := STRIPES[i % 4]
			var normal := Vector3(0, 0.5, y0 - y1).normalized()
			m.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), normal, c)
			m.quad(Vector3(x0, y0 - 0.02, z0), Vector3(x0, y1 - 0.02, z1), Vector3(x1, y1 - 0.02, z1), Vector3(x1, y0 - 0.02, z0), -normal, Color(c.darkened(0.2), 0.0))
		# scallops at the front
		m.box(Vector3(x0, _cloth(1.0) - 0.16 - 0.05 * (i % 2), 0.99), Vector3(x1, _cloth(1.0), 1.01), STRIPES[i % 4], true)
	for s: float in [-1.0, 1.0]:
		var x := s * 1.0
		m.box(Vector3(x - 0.2, 0.36, -0.75), Vector3(x + 0.2, 0.42, 0.75), Color(GardenModels.CRATE_WOOD, 0.0), true)
		for z: float in [-0.6, 0.6]:
			m.box(Vector3(x - 0.17, 0, z - 0.05), Vector3(x + 0.17, 0.36, z + 0.05), Color(GardenModels.POST, 0.0))
		for y: float in [0.58, 0.76]:
			m.box(Vector3(x + s * 0.2 - 0.02, y, -0.75), Vector3(x + s * 0.2 + 0.02, y + 0.1, 0.75), Color(GardenModels.CRATE_WOOD, 0.0), true)
		for z: float in [-0.7, 0.7]:
			m.box(Vector3(x + s * 0.2 - 0.03, 0.36, z - 0.03), Vector3(x + s * 0.2 + 0.03, 0.88, z + 0.03), Color(GardenModels.POST, 0.0))
	m.box(Vector3(0.84, 0.42, -0.1), Vector3(1.14, 0.47, 0.32), Color("#b8432f", 0.0))


static func _cloth(z: float) -> float:
	return 2.12 - 0.125 * z - 0.16 * cos(z * PI * 0.5)


## A sack or a pot with a heap of something colourful.
static func pot(m: MeshBuilder, at: Vector3, k: float, heap: int, clay := true) -> void:
	var c := Color("#b9683d", 0.0) if clay else Color("#cdb68a", 0.0)
	for ring: Array in [[0.0, 0.13, 0.9], [0.08, 0.19, 1.0], [0.2, 0.17, 1.04], [0.28, 0.2, 1.1]]:
		CoopWork._round(m, at + Vector3(0, float(ring[0]) * k, 0), float(ring[1]) * k, (0.12 if float(ring[0]) < 0.25 else 0.05) * k, WorkshopModels._tint(c, ring[2]))
	CoopWork._round(m, at + Vector3(0, 0.33 * k, 0), 0.15 * k, 0.04 * k, HEAPS[heap])
	CoopWork._round(m, at + Vector3(0, 0.37 * k, 0), 0.08 * k, 0.05 * k, HEAPS[heap].lightened(0.1))


## A little tree with reddish bark, some of it peeled into sticks.
static func cinnamon(m: MeshBuilder, at: Vector3, k: float, turned: float) -> void:
	var one := MeshBuilder.new()
	for a: int in 4:
		var d := Vector3(cos(a * PI * 0.5 + 0.4), 0, sin(a * PI * 0.5 + 0.4))
		one.beam(d * 0.2 + Vector3(0, 0.0, 0), Vector3(0, 0.34, 0), 0.09, BARK.darkened(0.12))
	one.box(Vector3(-0.09, 0, -0.09), Vector3(0.09, 0.75, 0.09), BARK)
	one.box(Vector3(-0.1, 0.24, -0.05), Vector3(0.1, 0.5, 0.05), Color("#dba36c", 0.0))
	var greens: Array[Color] = [GardenModels.DEEP, GardenModels.GREEN, Color("#3f8a4a")]
	for i: int in 3:
		var a := i * TAU / 3.0
		one.beam(Vector3(0, 0.65, 0), Vector3(cos(a) * 0.34, 1.2, sin(a) * 0.34), 0.075, BARK)
	for i: int in 9:
		var a := i * 2.4
		var r := 0.1 + 0.05 * i
		var p := Vector3(cos(a) * r, 1.85 - 0.075 * i, sin(a) * r)
		var half := 0.26 - 0.008 * i
		one.box(p - Vector3(half, half * 0.62, half), p + Vector3(half, half * 0.62, half), Color(greens[i % 3], 0.75), true)
	for i: int in 3:
		one.beam(Vector3(0.24, 0.05 + 0.045 * (i % 2), 0.1 + 0.06 * i), Vector3(0.48, 0.05 + 0.045 * (i % 2), 0.18 + 0.06 * i), 0.05, BARK.lightened(0.1))
	m.append(one, Transform3D(Basis(Vector3.UP, turned) * Basis.from_scale(Vector3.ONE * k), at))
