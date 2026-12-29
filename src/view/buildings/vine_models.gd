class_name VineModels
extends RefCounted
## Grapevines on stakes and cords, the dry stone faces of the terraces, the roses at the ends of the rows, the watchman's round
## stone hut, and what the pickers carry (concept: assets/concepts/buildings/vineyard_v01.jpg).

enum Look { YOUNG, BARE, SHOOTS, LEAVES, BLOOM, GREEN, RIPE, PICKED, GOLD }

const CUBE := 0.14
const VARIANTS := 3
## Stakes, and the cords between them.
const STAKE := 1.42
const CORDS: Array[float] = [0.58, 0.98, 1.32]
const WOOD := Color("#8a5c36", 0.0)
const WOOD_DARK := Color("#5d3f28", 0.0)
const CUT_END := Color("#c79a66", 0.0)
const ROPE := Color("#cdb27c", 0.0)
const LEAF: Array[Color] = [Color("#5b8f3a", 0.0), Color("#6ba244", 0.0), Color("#4b7a31", 0.0)]
const YOUNG_LEAF: Array[Color] = [Color("#8dbb4f", 0.0), Color("#9cc85c", 0.0), Color("#7fae48", 0.0)]
const GOLD_LEAF: Array[Color] = [Color("#d99a34", 0.0), Color("#c9702c", 0.0), Color("#e2b548", 0.0), Color("#a8452f", 0.0)]
const GRAPE: Array[Color] = [Color("#5c2a5e", 0.0), Color("#6f3872", 0.0), Color("#472048", 0.0)]
const UNRIPE: Array[Color] = [Color("#a9c25a", 0.0), Color("#b9cf6c", 0.0), Color("#98b24e", 0.0)]
const FLOWER := Color("#f1ecc4", 0.0)
## Warm stones of the terraces and the hut.
const STONES: Array[Color] = [Color("#b3a38a", 0.0), Color("#a39379", 0.0), Color("#c2b296", 0.0), Color("#94866f", 0.0)]
const ROSE: Array[Color] = [Color("#c5303a", 0.0), Color("#d9474c", 0.0), Color("#a82432", 0.0)]
const HUT_R := 1.05
const COURSES := 7

static var _kept: Dictionary[Vector3i, ArrayMesh] = {}


static func vine(look: Look, variant: int, far := false) -> ArrayMesh:
	var key := Vector3i(look, variant, int(far))
	if not _kept.has(key):
		var m := MeshBuilder.new()
		vine_shape(m, look, variant, far)
		_kept[key] = m.build()
	return _kept[key]


static func leafy(look: Look) -> bool:
	return look >= Look.LEAVES


## A metre of a row, along x.
static func vine_shape(m: MeshBuilder, look: Look, variant: int, far := false) -> void:
	if look == Look.YOUNG:
		m.beam(Vector3(0, 0, 0), Vector3(0.03, 0.42, 0.02), 0.035, WOOD_DARK)
		for i: int in 4:
			var a := i * 1.9 + variant
			var at := Vector3(0.08 * cos(a), 0.24 + 0.07 * i, 0.08 * sin(a))
			m.box(at - Vector3(0.05, 0.02, 0.05), at + Vector3(0.05, 0.02, 0.05), YOUNG_LEAF[i % 3], true)
		return
	if not far:
		# an old crooked trunk and two arms along the lowest cord
		var knee := Vector3(0.07 - 0.07 * variant, 0.3, 0.03 * (variant - 1))
		m.beam(Vector3(0, -0.05, 0), knee, 0.1, WOOD_DARK)
		m.beam(knee, Vector3(0, CORDS[0], 0), 0.085, WOOD_DARK)
		for s: float in [-1.0, 1.0]:
			m.beam(Vector3(0, CORDS[0] - 0.02, 0), Vector3(s * 0.46, CORDS[0] + 0.03, 0), 0.05, WOOD_DARK)
			for i: int in 2 if look <= Look.SHOOTS else 0:
				var x := s * (0.16 + 0.2 * i)
				m.beam(Vector3(x, CORDS[0], 0), Vector3(x + s * 0.03, CORDS[0] + 0.17 + 0.06 * ((i + variant) % 3), 0.02), 0.03, WOOD)
	if look == Look.SHOOTS and not far:
		for i: int in 9:
			var at := Vector3(-0.42 + i * 0.105, CORDS[0] + 0.1 + 0.09 * ((i * 5 + variant) % 4), 0.05 * ((i % 3) - 1))
			m.box(at - Vector3(0.05, 0.035, 0.05), at + Vector3(0.05, 0.035, 0.05), YOUNG_LEAF[i % 3], true)
	if look >= Look.LEAVES:
		_leaves(m, look, variant, far)
	if far:
		if look == Look.RIPE:
			for x: float in [-0.24, 0.24]:
				m.box(Vector3(x - 0.1, 0.42, -0.24), Vector3(x + 0.1, 0.74, 0.24), GRAPE[0], true)
		return
	match look:
		Look.BLOOM:
			for i: int in 12:
				var s := 1.0 if i % 2 else -1.0
				var at := Vector3(-0.42 + i * 0.076, 0.68 + 0.13 * ((i * 7 + variant) % 5), s * 0.27)
				m.box(at - Vector3(0.025, 0.04, 0.02), at + Vector3(0.025, 0.04, 0.02), FLOWER, true)
		Look.GREEN, Look.RIPE:
			for i: int in 6:
				var s := 1.0 if i % 2 else -1.0
				var at := Vector3(-0.38 + i * 0.152 + 0.03 * variant, 0.74 + 0.15 * ((i * 2 + variant) % 3), s * 0.25)
				bunch(m, at, 0.72 if look == Look.GREEN else 1.0, UNRIPE if look == Look.GREEN else GRAPE)


## Leaves between the cords; the tops of the shoots stand out.
static func _leaves(m: MeshBuilder, look: Look, variant: int, far: bool) -> void:
	var cube := CUBE * 2.0 if far else CUBE
	var filled: Dictionary[Vector3i, bool] = {}
	var wide := 2 if far else 4
	var levels := 4 if far else 7
	var from := 0.56
	for x: int in range(-wide, wide):
		for y: int in levels:
			for z: int in range(-1, 1) if far else range(-2, 2):
				var c := Vector3i(x, y, z)
				var d := OrchardModels._dice(c, variant + 50)
				var thin := 0.5 if y == levels - 1 else 0.74 if y == 0 else 0.86
				if absf(z + 0.5) > 1.0:
					thin *= 0.62 if y < levels - 1 else 0.2
				if look == Look.GOLD:
					thin *= 0.8
				if far or d < thin:
					filled[c] = true
	var colours := GOLD_LEAF if look == Look.GOLD else YOUNG_LEAF if look == Look.LEAVES else LEAF
	for c: Vector3i in filled:
		var colour := colours[floori(OrchardModels._dice(c, variant + 4) * colours.size())]
		var light := 0.86 + 0.2 * c.y / levels
		OrchardModels._faces(m, c, filled, Vector3(c) * cube * Vector3(0.9 if not far else 0.88, 1, 1) + Vector3(0, from, 0), cube, Color(colour.r * light, colour.g * light, colour.b * light, 0.0))


## A bunch of grapes; at: where its stalk is.
static func bunch(m: MeshBuilder, at: Vector3, size := 1.0, colours := GRAPE) -> void:
	m.box(at + Vector3(-0.012, 0.0, -0.012) * size, at + Vector3(0.012, 0.06, 0.012) * size, WOOD, true)
	for part: Array in [[-0.06, 0.0, 0.055, 0], [-0.13, -0.05, 0.075, 1], [-0.2, -0.12, 0.06, 0], [-0.26, -0.19, 0.035, 2]]:
		var r: float = part[2] * size
		m.box(at + Vector3(-r, float(part[0]) * size, -r * 0.62), at + Vector3(r, float(part[1]) * size, r * 0.62), colours[part[3]], true)
		m.box(at + Vector3(-r * 0.62, float(part[0]) * size + 0.004, -r), at + Vector3(r * 0.62, float(part[1]) * size + 0.004, r), colours[(int(part[3]) + 1) % 3], true)


# --- what stands there -----------------------------------------------------------------------------------------

## A stake, and the cords from it for one metre along.
static func stake(m: MeshBuilder, at: Vector3, along: Vector3, cords: bool) -> void:
	m.box(at + Vector3(-0.045, -0.5, -0.045), at + Vector3(0.045, STAKE, 0.045), WOOD)
	m.box(at + Vector3(-0.036, STAKE, -0.036), at + Vector3(0.036, STAKE + 0.02, 0.036), CUT_END)
	if not cords:
		return
	var out := Vector3(along.z, 0, along.x) * 0.011
	for y: float in CORDS:
		m.box(at - out + Vector3(0, y, 0), at + along + out + Vector3(0, y + 0.022, 0), ROPE, true)


## The face of a terrace: a metre of flat stones from the lower ground up to a little above the upper one. out: downhill.
static func terrace(m: MeshBuilder, a: Vector3, along: Vector3, out: Vector3, low: float, high: float, salt: int) -> void:
	var rows := maxi(roundi((high - low + 0.1) / 0.17), 1)
	var tall := (high - low + 0.1) / rows
	for row: int in rows:
		var x := 0.0
		var i := 0
		while x < 0.999:
			var h := absi(hash(Vector3i(salt, row, i)))
			var next := minf(x + 0.24 + 0.05 * (h % 5), 1.0)
			if next > 0.86:
				next = 1.0
			var deep := out * (0.12 + 0.03 * ((h >> 4) % 3) - 0.012 * row)
			var y := low - a.y + tall * row - (0.12 if row == 0 else 0.0)
			var p := a + along * (x + 0.008) - out * 0.06 + Vector3(0, y, 0)
			var q := a + along * (next - 0.008) + deep + Vector3(0, low - a.y + tall * (row + 1) - 0.012, 0)
			m.box(p.min(q), p.max(q), STONES[(h >> 7) % 4])
			x = next
			i += 1


## Roses fall ill before the vines do, so they stand guard at the ends of the rows.
static func rose(m: MeshBuilder, at: Vector3, salt: int) -> void:
	for i: int in 7:
		var a := i * 2.4 + salt
		var p := at + Vector3(0.11 * cos(a), 0.12 + 0.075 * i, 0.11 * sin(a))
		m.box(p - Vector3(0.1, 0.08, 0.1), p + Vector3(0.1, 0.08, 0.1), LEAF[(i + salt) % 3])
	for i: int in 8:
		var a := i * 2.4 + salt * 0.7
		var p := at + Vector3(0.2 * cos(a), 0.2 + 0.06 * i, 0.2 * sin(a))
		m.box(p - Vector3(0.045, 0.04, 0.045), p + Vector3(0.045, 0.045, 0.045), ROSE[(i + salt) % 3])


## A round hut of flat stones without mortar, its roof in steps like a beehive. way: towards its door.
static func hut(m: MeshBuilder, at: Vector3, way: Vector2) -> void:
	var one := MeshBuilder.new()
	var y := -0.35
	for i: int in COURSES:
		var top := 0.22 * (i + 1)
		BreweryModels._ring(one, Vector3.ZERO, y, top - 0.015, HUT_R - 0.02 * (i % 2) - 0.012 * i, STONES[(i * 3) % 4])
		y = top
	# single stones stand out of the round
	for i: int in 34:
		var a := (i * 5 % 8) * PI / 4.0
		var up := 0.04 + 0.22 * (i * 3 % COURSES)
		var stone := MeshBuilder.new()
		var u := -0.36 + 0.12 * (i * 7 % 6)
		stone.box(Vector3(u, up, HUT_R - 0.14), Vector3(u + 0.2 + 0.05 * (i % 3), up + 0.17, HUT_R + 0.025), STONES[(i * 5 + 1) % 4])
		if a > 0.1:
			one.append(stone, Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
	for i: int in 7:
		BreweryModels._ring(one, Vector3.ZERO, y, y + 0.17, (HUT_R + 0.1) * (1.0 - pow(i / 7.0, 1.5) * 0.92), STONES[(i * 2 + 1) % 4])
		y += 0.165
	one.box(Vector3(-0.1, y - 0.02, -0.1), Vector3(0.1, y + 0.16, 0.1), STONES[2])
	# the door under a big flat stone
	one.box(Vector3(-0.34, -0.1, HUT_R - 0.1), Vector3(0.34, 1.24, HUT_R + 0.035), HouseModels.HOLE)
	for i: int in 6:
		one.box(Vector3(-0.29 + i * 0.1, -0.05, HUT_R), Vector3(-0.2 + i * 0.1, 1.2, HUT_R + 0.055), HopModels.WOOD if i % 2 else WOOD)
	for s: float in [-1.0, 1.0]:
		one.box(Vector3(s * 0.4 - 0.08, -0.3, HUT_R - 0.15), Vector3(s * 0.4 + 0.08, 1.24, HUT_R + 0.09), STONES[2])
	one.box(Vector3(-0.56, 1.24, HUT_R - 0.15), Vector3(0.56, 1.4, HUT_R + 0.12), STONES[0])
	m.append(one, Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)), at))


# --- things --------------------------------------------------------------------------------------------------

## What is drawn by CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"grapes", &"grapes_empty":
			crate(m, Vector3(0, -0.12, 0), what == &"grapes")
		&"grapes_big":
			heap(m, Vector3.ZERO)
		&"grape_bunch":
			bunch(m, Vector3(0, 0.1, 0))
		&"grape":
			m.box(Vector3(-0.03, -0.03, -0.03), Vector3(0.03, 0.03, 0.03), GRAPE[1], true)
		&"vine_leaf":
			m.box(Vector3(-0.05, -0.012, -0.05), Vector3(0.05, 0.012, 0.05), LEAF[1], true)
		&"grape_hod", &"grape_hod_empty":
			_hod(m, what == &"grape_hod")


## A flat crate with bunches in it, its bottom at `at`.
static func crate(m: MeshBuilder, at: Vector3, full: bool) -> void:
	OrchardModels.crate(m, at, false)
	if not full:
		return
	m.box(at + Vector3(-0.25, 0.08, -0.16), at + Vector3(0.25, 0.23, 0.16), GRAPE[2])
	for i: int in 11:
		@warning_ignore("integer_division")
		var p := at + Vector3(-0.2 + (i % 4) * 0.13 + 0.05 * (i / 4 % 2), 0.24 + 0.025 * (i * 5 % 3), -0.11 + (i / 4) * 0.1)
		m.box(p - Vector3(0.062, 0.05, 0.05), p + Vector3(0.062, 0.05, 0.05), GRAPE[i % 3])
	for x: float in [-0.12, 0.15]:
		m.box(at + Vector3(x - 0.05, 0.3, -0.02), at + Vector3(x + 0.05, 0.32, 0.07), LEAF[0], true)


## The basket on somebody's back, straps over the shoulders; the origin is between the feet.
static func _hod(m: MeshBuilder, full: bool) -> void:
	var wicker := Color("#a9773f", 0.0)
	var at := Vector3(0, 0, -0.36)
	for i: int in 6:
		CoopWork._round(m, at + Vector3(0, 0.74 + i * 0.09, 0), 0.15 + 0.016 * i, 0.092, wicker if i % 2 else Color("#bd8b4e", 0.0))
	CoopWork._round(m, at + Vector3(0, 1.28, 0), 0.26, 0.04, Color("#8f6232", 0.0))
	for x: float in [-0.15, 0.15]:
		m.beam(Vector3(x, 1.24, -0.16), Vector3(x, 1.2, 0.17), 0.035, Color("#6d4429", 0.0))
	if full:
		for i: int in 7:
			var a := i * 2.4
			bunch(m, at + Vector3(0.13 * cos(a) * minf(i, 1.0), 1.42 - 0.02 * (i % 3), 0.13 * sin(a) * minf(i, 1.0)), 0.9)


## A heap of bunches with a leaf on it, for the picture.
static func heap(m: MeshBuilder, at: Vector3) -> void:
	for part: Array in [[0.0, 0.92, 0.0, 0.0, 3], [0.0, 0.72, 0.0, 0.0, 3], [0.0, 0.5, 0.02, 0.0, 2], [0.0, 0.3, 0.0, 0.0, 2], [0.0, 0.12, 0.0, 0.0, 1]]:
		var n: int = part[4]
		var y: float = part[1]
		for i: int in n * 3:
			var a := i * TAU / (n * 3.0) + y * 5.0
			var r := 0.11 * n - 0.03
			var p := at + Vector3(cos(a) * r, y, sin(a) * r * 0.8)
			var half := 0.105
			m.box(p - Vector3(half, half * 0.72, half * 0.72), p + Vector3(half, half * 0.72, half * 0.72), GRAPE[(i + n) % 3])
			m.box(p - Vector3(half * 0.72, half, half * 0.72), p + Vector3(half * 0.72, half, half * 0.72), GRAPE[(i + n) % 3])
			m.box(p - Vector3(half * 0.72, half * 0.72, half), p + Vector3(half * 0.72, half * 0.72, half), GRAPE[(i + n + 1) % 3])
	m.box(at + Vector3(-0.035, 0.95, -0.035), at + Vector3(0.035, 1.28, 0.035), WOOD)
	m.beam(at + Vector3(-0.2, 1.24, 0), at + Vector3(0.16, 1.27, 0), 0.06, WOOD)
	for q: Array in [[0.12, 1.02, 0.12, 0.2], [0.26, 1.08, 0.08, 0.12], [0.04, 1.0, 0.24, 0.12]]:
		var p := at + Vector3(q[0], q[1], q[2])
		var r: float = q[3]
		m.box(p - Vector3(r, 0.02, r * 0.7), p + Vector3(r, 0.025, r * 0.7), LEAF[1])
