class_name ForageMeshes
extends RefCounted
## Bushes, herbs, mushrooms and small apple trees in their states (concept: assets/concepts/nature/forage_v01.jpg), and
## baskets of what they give. Leaves have COLOR.a = 1, so terrain.gdshader colours them by the season.

const BARK := Color("#6b4630", 0.0)
const TWIG := Color("#7d5638", 0.0)
const LEAF: Array[Color] = [Color("#4f9a35", 1.0), Color("#5fae3e", 1.0), Color("#438a2f", 1.0)]
const FRESH: Array[Color] = [Color("#8ec64a", 1.0), Color("#9fd257", 1.0), Color("#7fb840", 1.0)]
const GREEN := Color("#4c9440", 0.75)
const BLUE := Color("#3b52b0", 0.0)
const RED := Color("#d32c44", 0.0)
const PINK := Color("#f4b9c6", 0.0)
const WHITE := Color("#f8f4ea", 0.0)
const YELLOW := Color("#e8d04a", 0.0)
const VIOLET := Color("#8e62c4", 0.0)
const NUT := Color("#b57a3e", 0.0)
const CAP := Color("#8a4f2c", 0.0)
const CHANTERELLE := Color("#eba02c", 0.0)
const STEM := Color("#efe3cb", 0.0)
const APPLE := Color("#e0452e", 0.0)
const DRY := Color("#b89a66", 0.0)

static var _kept: Dictionary[Vector2i, ArrayMesh] = {}


static func plant(kind: ForagePlant.Kind, state: ForagePlant.State) -> ArrayMesh:
	var key := Vector2i(kind, state)
	if not _kept.has(key):
		var m := MeshBuilder.new()
		var dice := RandomNumberGenerator.new()
		dice.seed = kind * 31 + 5  # the same twigs in every state
		match kind:
			ForagePlant.Kind.BLUEBERRY:
				_bush(m, dice, state, 0.62, 0.62, 10, BLUE, PINK, 0.1)
			ForagePlant.Kind.RASPBERRY:
				_raspberry(m, dice, state)
			ForagePlant.Kind.MUSHROOM:
				_mushrooms(m, state)
			ForagePlant.Kind.HERBS:
				_herbs(m, dice, state)
			ForagePlant.Kind.HAZEL:
				_bush(m, dice, state, 0.95, 1.45, 13, NUT, YELLOW, 0.13)
			ForagePlant.Kind.APPLE:
				_apple(m, dice, state)
		_kept[key] = m.build()
	return _kept[key]


## The same plant seen from far away: a few blocks of the same colours.
static func far(kind: ForagePlant.Kind, state: ForagePlant.State) -> ArrayMesh:
	var key := Vector2i(kind + 100, state)
	if _kept.has(key):
		return _kept[key]
	var m := MeshBuilder.new()
	var young := state == ForagePlant.State.YOUNG
	var bare := state == ForagePlant.State.WINTER
	match kind:
		ForagePlant.Kind.MUSHROOM:
			m.box(Vector3(-0.38, 0, -0.36), Vector3(0.38, 0.05, 0.36), Color("#76953e", 0.75))
			if state == ForagePlant.State.RIPE:
				m.box(Vector3(-0.32, 0.05, -0.28), Vector3(0.0, 0.42, 0.04), CAP)
				m.box(Vector3(0.05, 0.05, 0.0), Vector3(0.3, 0.3, 0.25), CHANTERELLE)
		ForagePlant.Kind.HERBS:
			var high := 0.2 if young else 0.12 if state == ForagePlant.State.GATHERED else 0.32
			m.box(Vector3(-0.36, 0, -0.32), Vector3(0.36, high, 0.32), DRY if bare else GREEN)
			if state == ForagePlant.State.FLOWER or state == ForagePlant.State.RIPE:
				m.box(Vector3(-0.32, high, -0.1), Vector3(0.02, high + 0.18, 0.24), VIOLET)
				m.box(Vector3(0.06, high, -0.28), Vector3(0.3, high + 0.1, 0.06), WHITE)
		ForagePlant.Kind.APPLE:
			m.box(Vector3(-0.1, 0, -0.1), Vector3(0.1, 1.5, 0.1), BARK)
			if bare:
				for a: float in [0.3, 2.4, 4.5]:
					m.beam(Vector3(0, 1.0, 0), Vector3(cos(a) * 0.75, 1.75, sin(a) * 0.75), 0.09, BARK)
			else:
				_far_bush(m, Vector3(0, 1.25, 0), 0.6 if young else 0.88, 0.8 if young else 1.1, state, APPLE, Color("#fbdfe4", 0.0), 0.12)
		ForagePlant.Kind.RASPBERRY, ForagePlant.Kind.BLUEBERRY, ForagePlant.Kind.HAZEL:
			var wide: float = {ForagePlant.Kind.RASPBERRY: 0.6, ForagePlant.Kind.BLUEBERRY: 0.66, ForagePlant.Kind.HAZEL: 1.0}[kind]
			var tall: float = {ForagePlant.Kind.RASPBERRY: 0.85, ForagePlant.Kind.BLUEBERRY: 0.74, ForagePlant.Kind.HAZEL: 1.6}[kind]
			if young:
				wide *= 0.7
				tall *= 0.75
			if bare:
				for a: float in [0.3, 2.4, 4.5]:
					m.beam(Vector3.ZERO, Vector3(cos(a) * wide * 0.75, tall * 0.95, sin(a) * wide * 0.75), 0.07, TWIG)
			else:
				var fruit: Color = {ForagePlant.Kind.RASPBERRY: RED, ForagePlant.Kind.BLUEBERRY: BLUE, ForagePlant.Kind.HAZEL: NUT}[kind]
				var flower: Color = {ForagePlant.Kind.RASPBERRY: WHITE, ForagePlant.Kind.BLUEBERRY: PINK, ForagePlant.Kind.HAZEL: YELLOW}[kind]
				_far_bush(m, Vector3(0, 0.08, 0), wide, tall - 0.08, state, fruit, flower, 0.1)
	_kept[key] = m.build()
	return _kept[key]


static func _far_bush(m: MeshBuilder, foot: Vector3, wide: float, high: float, state: ForagePlant.State, fruit: Color, flower: Color, dot: float) -> void:
	var c: Array[Color] = FRESH if state == ForagePlant.State.YOUNG else LEAF
	m.box(foot + Vector3(-wide, high * 0.1, -wide * 0.62), foot + Vector3(wide * 0.95, high * 0.72, wide * 0.6), c[0])
	m.box(foot + Vector3(-wide * 0.58, 0, -wide * 0.95), foot + Vector3(wide * 0.6, high * 0.66, wide), c[2])
	m.box(foot + Vector3(-wide * 0.55, high * 0.6, -wide * 0.5), foot + Vector3(wide * 0.5, high, wide * 0.55), c[1])
	if state == ForagePlant.State.FLOWER or state == ForagePlant.State.RIPE:
		var spot := fruit if state == ForagePlant.State.RIPE else flower
		for at: Vector3 in [Vector3(0.75, 0.72, 0.2), Vector3(-0.8, 0.72, -0.25), Vector3(0.1, 0.68, 0.8), Vector3(-0.15, 1.0, 0.1)] as Array[Vector3]:
			var p := foot + Vector3(at.x * wide, at.y * high, at.z * wide)
			m.box(p - Vector3.ONE * dot, p + Vector3.ONE * dot, spot)


static func _cube(m: MeshBuilder, at: Vector3, r: float, c: Color) -> void:
	m.box(at - Vector3.ONE * r, at + Vector3.ONE * r, c, true)


## Twigs from one root, tufts of leaves on their ends, flowers or fruit on the tufts.
static func _bush(m: MeshBuilder, dice: RandomNumberGenerator, state: ForagePlant.State, wide: float, high: float, n: int, fruit: Color, flower: Color, size: float) -> void:
	var young := state == ForagePlant.State.YOUNG
	var k := 0.78 if young else 1.0
	for i: int in n:
		var a := i * 2.4 + dice.randf() * 0.5
		var out := wide * sqrt((i + 0.4) / n) * k
		var up := high * (1.0 - 0.42 * (out / wide) * (out / wide)) * k * dice.randf_range(0.85, 1.05)
		var end := Vector3(cos(a) * out, up, sin(a) * out)
		if i % 2 == 0 or state == ForagePlant.State.WINTER:
			m.beam(Vector3(cos(a) * 0.06, 0, sin(a) * 0.06), end, 0.045, TWIG if i % 3 else BARK)
		if state == ForagePlant.State.WINTER:
			for s: float in [-0.5, 0.5]:
				var from := end * 0.62
				m.beam(from, from + Vector3(cos(a + s) * 0.24, 0.26, sin(a + s) * 0.24) * (wide + 0.3), 0.03, TWIG)
			continue
		var r := wide * (0.17 if young else 0.31) * dice.randf_range(0.85, 1.15)
		var c: Color = FRESH[i % 3] if young else LEAF[i % 3]
		m.box(end - Vector3(r, r * 0.85, r * 0.8), end + Vector3(r, r * 0.65, r * 0.8), c, true)
		if young:
			continue
		m.box(end - Vector3(r * 0.7, r * 0.6, r * 1.12), end + Vector3(r * 0.7, r * 0.85, r * 1.12), LEAF[(i + 1) % 3], true)
		if state == ForagePlant.State.GATHERED:
			continue
		for j: int in 3:
			var b := a + (j - 1) * 0.85
			var side := Vector3(cos(b), 0.0, sin(b))
			var at := end + side * r * 1.08 + Vector3(0, r * [0.35, -0.25, 0.75][j], 0)
			if state == ForagePlant.State.FLOWER and fruit == NUT:
				m.box(at - Vector3(0.025, 0.16, 0.025), at + Vector3(0.025, 0.05, 0.025), flower, true)
			else:
				_cube(m, at, size * (0.5 if state == ForagePlant.State.RIPE else 0.42), fruit if state == ForagePlant.State.RIPE else flower)


## Long bowed canes with fruit hanging from them.
static func _raspberry(m: MeshBuilder, dice: RandomNumberGenerator, state: ForagePlant.State) -> void:
	var canes := 4 if state == ForagePlant.State.YOUNG else 6
	for i: int in canes:
		var a := i * TAU / canes + dice.randf() * 0.4
		var side := Vector3(cos(a), 0, sin(a))
		var reach := dice.randf_range(0.6, 0.85)
		var points: Array[Vector3] = [side * 0.08, side * reach * 0.3 + Vector3(0, 0.62, 0), side * reach * 0.7 + Vector3(0, 0.86, 0), side * reach + Vector3(0, 0.6, 0)]
		if state == ForagePlant.State.YOUNG:
			points = [side * 0.08, side * 0.2 + Vector3(0, 0.35, 0), side * 0.3 + Vector3(0, 0.6, 0)]
		for j: int in points.size() - 1:
			m.beam(points[j], points[j + 1], 0.04, TWIG)
			if state == ForagePlant.State.WINTER:
				continue
			var across := Vector3(-side.z, 0, side.x)
			for s: float in [-1.0, 1.0]:
				var at := points[j + 1] + across * s * 0.1 - side * 0.05
				var c: Color = FRESH[j] if state == ForagePlant.State.YOUNG else LEAF[(i + j) % 3]
				m.box(at - Vector3(0.1, 0.03, 0.1), at + Vector3(0.1, 0.05, 0.1), c, true)
				if j and state == ForagePlant.State.RIPE:
					_cube(m, at + side * 0.1 - Vector3(0, 0.1, 0), 0.06, RED)
				elif j and state == ForagePlant.State.FLOWER:
					_cube(m, at + side * 0.06 + Vector3(0, 0.07, 0), 0.035, WHITE)


static func _mushrooms(m: MeshBuilder, state: ForagePlant.State) -> void:
	# moss, so that the place can be seen all year
	m.box(Vector3(-0.42, 0, -0.3), Vector3(0.42, 0.05, 0.3), Color("#6f8f3a", 0.75))
	m.box(Vector3(-0.3, 0, -0.44), Vector3(0.3, 0.05, 0.44), Color("#7c9a42", 0.75))
	var spots: Array[Vector3] = [Vector3(-0.2, 0.34, -0.14), Vector3(0.12, 0.42, -0.2), Vector3(-0.05, 0.24, 0.2), Vector3(0.28, 0.26, 0.1), Vector3(-0.32, 0.2, 0.12)]
	for i: int in spots.size():
		var at := Vector3(spots[i].x, 0.04, spots[i].z)
		var high := spots[i].y
		match state:
			ForagePlant.State.GATHERED:
				m.box(at - Vector3(0.035, 0, 0.035), at + Vector3(0.035, 0.05, 0.035), STEM)
			ForagePlant.State.YOUNG, ForagePlant.State.FLOWER:
				if state == ForagePlant.State.YOUNG and i > 1:
					continue
				m.box(at - Vector3(0.03, 0, 0.03), at + Vector3(0.03, high * 0.3, 0.03), STEM)
				m.box(at + Vector3(-0.06, high * 0.3, -0.06), at + Vector3(0.06, high * 0.3 + 0.07, 0.06), CAP, true)
			ForagePlant.State.RIPE:
				var gold := i in [2, 4]
				var fly := i == 3
				m.box(at - Vector3(0.05, 0, 0.05), at + Vector3(0.05, high, 0.05), CHANTERELLE if gold else STEM)
				var r := 0.11 if gold else 0.14 if fly else 0.17
				var c := CHANTERELLE if gold else CAP if not fly else Color("#a8683a", 0.0)
				m.box(at + Vector3(-r, high - 0.03, -r * 0.75), at + Vector3(r, high + 0.05, r * 0.75), c, true)
				m.box(at + Vector3(-r * 0.75, high - 0.03, -r), at + Vector3(r * 0.75, high + 0.05, r), c, true)
				if not gold:
					m.box(at + Vector3(-r * 0.7, high + 0.05, -r * 0.7), at + Vector3(r * 0.7, high + 0.11, r * 0.7), Color(c.r * 1.12, c.g * 1.12, c.b * 1.12, 0.0))


static func _herbs(m: MeshBuilder, dice: RandomNumberGenerator, state: ForagePlant.State) -> void:
	for i: int in 13:
		var a := i * 2.4
		var out := 0.5 * sqrt((i + 0.3) / 13.0)
		var at := Vector3(cos(a) * out, 0, sin(a) * out)
		var high := dice.randf_range(0.34, 0.56) * (0.5 if state == ForagePlant.State.YOUNG else 0.22 if state == ForagePlant.State.GATHERED else 1.0)
		var c := DRY if state == ForagePlant.State.WINTER else GREEN
		m.box(at - Vector3(0.018, 0, 0.018), at + Vector3(0.018, high, 0.018), c)
		if state == ForagePlant.State.WINTER or state == ForagePlant.State.GATHERED:
			continue
		for s: float in [-1.0, 1.0]:
			var side := Vector3(cos(a + 1.2), 0, sin(a + 1.2)) * s * 0.06
			_flat(m, at + side + Vector3(0, high * 0.42, 0), 0.07, GREEN if i % 2 else Color("#62ab4c", 0.75))
		if state == ForagePlant.State.YOUNG:
			continue
		var top := at + Vector3(0, high, 0)
		match i % 3:
			0:
				# camomile
				_flat(m, top, 0.075, WHITE)
				_cube(m, top + Vector3(0, 0.03, 0), 0.028, YELLOW)
			1:
				# lavender
				m.box(top - Vector3(0.032, 0.02, 0.032), top + Vector3(0.032, 0.2, 0.032), VIOLET, true)
				m.box(top + Vector3(-0.02, 0.2, -0.02), top + Vector3(0.02, 0.26, 0.02), Color("#a67fd6", 0.0), true)
			_:
				# mint
				for k: int in 2:
					_flat(m, top - Vector3(0, k * 0.12, 0), 0.08 + 0.03 * k, Color("#3f8f4a", 0.75))


static func _flat(m: MeshBuilder, at: Vector3, r: float, c: Color) -> void:
	m.box(at - Vector3(r, 0.012, r), at + Vector3(r, 0.022, r), c, true)


static func _apple(m: MeshBuilder, dice: RandomNumberGenerator, state: ForagePlant.State) -> void:
	var knee := Vector3(0.12, 0.65, 0.0)
	var top := Vector3(-0.05, 1.2, 0.06)
	m.beam(Vector3.ZERO, knee, 0.22, BARK)
	m.beam(knee, top, 0.18, BARK)
	for i: int in 7:
		var a := i * TAU / 6.0
		var end := top + (Vector3(cos(a) * 0.62, 0.36 + 0.2 * (i % 2), sin(a) * 0.62) if i < 6 else Vector3(0, 0.95, 0))
		m.beam(top if i % 2 else knee.lerp(top, 0.7), end, 0.08, BARK)
		if state == ForagePlant.State.WINTER:
			for s: float in [-0.6, 0.6]:
				m.beam(end, end + Vector3(cos(a + s) * 0.24, 0.2, sin(a + s) * 0.24), 0.045, TWIG)
			continue
		var young := state == ForagePlant.State.YOUNG
		var r := (0.2 if young else 0.36) * dice.randf_range(0.9, 1.1)
		var bloom := state == ForagePlant.State.FLOWER
		for part: int in 2:
			var c: Color = FRESH[(i + part) % 3] if young else LEAF[(i + part) % 3]
			if bloom and (i + part) % 3:
				c = PINK if part else Color("#fbdfe4", 0.0)
			var q := Vector3(r, r * 0.6, r * 0.75) if part == 0 else Vector3(r * 0.72, r * 0.8, r * 1.05)
			m.box(end - q, end + q, c, true)
		if state == ForagePlant.State.RIPE:
			for s: float in [-0.7, 0.2, 0.9]:
				_cube(m, end + Vector3(cos(a + s) * r * 1.1, -0.12 - 0.1 * absf(s), sin(a + s) * r * 1.1), 0.075, APPLE if s < 0.5 else Color("#e8a040", 0.0))
	if state == ForagePlant.State.RIPE:
		for p: Vector2 in [Vector2(0.5, 0.3), Vector2(-0.4, 0.5)]:
			_cube(m, Vector3(p.x, 0.07, p.y), 0.07, APPLE)


## What lies in a basket; the origin is the middle of its rim (PortMeshes.fish_basket).
static func heap(m: MeshBuilder, good: StringName, at := Vector3(0, 0.02, 0), half := Vector2(0.23, 0.15)) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(good)
	if good == &"herbs":
		for i: int in 12:
			var x := at.x + lerpf(-half.x, half.x, i / 11.0)
			var top := Vector3(x + dice.randf_range(-0.08, 0.08), at.y + dice.randf_range(0.14, 0.26), at.z + dice.randf_range(-0.8, 0.8) * half.y)
			m.beam(Vector3(x, at.y - 0.06, at.z), top, 0.03, GREEN if i % 2 else Color("#62ab4c", 0.75))
			_cube(m, top, 0.035, [WHITE, VIOLET, Color("#3f8f4a", 0.75)][i % 3])
		return
	var r: float = {&"berries": 0.045, &"nuts": 0.05, &"apples": 0.075, &"mushrooms": 0.07}.get(good, 0.05)
	m.box(at + Vector3(-half.x, -0.06, -half.y), at + Vector3(half.x, 0.0, half.y), {&"berries": BLUE, &"nuts": NUT, &"apples": APPLE, &"mushrooms": CAP}.get(good, NUT) as Color)
	var nx := maxi(roundi(half.x / r * 0.8), 2)
	var nz := maxi(roundi(half.y / r * 0.8), 2)
	for z: int in nz:
		for x: int in nx:
			var u := (x + 0.5) / nx * 2.0 - 1.0
			var v := (z + 0.5) / nz * 2.0 - 1.0
			var p := at + Vector3(u * half.x, (1.0 - maxf(absf(u), absf(v))) * 0.1 + dice.randf() * 0.02, v * half.y)
			var i := x + z * 2
			match good:
				&"berries":
					_cube(m, p, r, BLUE if (x * 2 / nx) == 0 else RED)
				&"nuts":
					_cube(m, p, r, NUT if i % 3 else Color("#8fae4a", 0.0))
				&"apples":
					_cube(m, p, r, [APPLE, Color("#e8a040", 0.0), Color("#c93524", 0.0)][i % 3])
				&"mushrooms":
					m.box(p - Vector3(0.03, 0.05, 0.03), p + Vector3(0.03, 0.05, 0.03), STEM)
					m.box(p + Vector3(-r, 0.04, -r), p + Vector3(r, 0.1, r), CHANTERELLE if i % 3 == 1 else CAP, true)


static func basket(good: StringName, wicker := false) -> ArrayMesh:
	var m := PortMeshes.basket_shape() if wicker else MeshBuilder.new()
	heap(m, good)
	return m.build()
