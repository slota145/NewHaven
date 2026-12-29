class_name OliveModels
extends RefCounted
## Olive trees and what lies about in their grove (concept: assets/concepts/buildings/olive_grove_v01.jpg): silvery crowns
## in clouds on thick twisted trunks, always green. The oldest are hollow. The origin is the foot of the trunk.

enum Look { LEAVES, BLOOM, GREEN, RIPE }

const VARIANTS := 3
const CUBE := 0.16
const FAR_CUBE := 0.4
const LEAF: Array[Color] = [Color("#7f9669", 0.0), Color("#92a87c", 0.0), Color("#6e8659", 0.0)]
const FRESH: Array[Color] = [Color("#93ad72", 0.0), Color("#a4bb84", 0.0), Color("#829d64", 0.0)]
const SILVER := Color("#b3c1a2", 0.0)
const FLOWER := Color("#f3efcd", 0.0)
const GREEN := Color("#9dbb3c", 0.0)
const BLACK := Color("#38274a", 0.0)
const BLACK_LIGHT := Color("#574070", 0.0)
const BARK: Array[Color] = [Color("#7a5a40", 0.0), Color("#8b694b", 0.0), Color("#664932", 0.0)]
const HOLLOW := Color("#2a1c14", 0.0)
const STAKE := Color("#a87b4d", 0.0)
const LINEN := Color("#efe5cb", 0.0)
const LINEN_DARK := Color("#d9cba8", 0.0)
const WOOD := Color("#9a6b3e", 0.0)
const DRY: Array[Color] = [Color("#cdb25c", 0.0), Color("#bfa14c", 0.0), Color("#d9c274", 0.0)]
## Pale stones of the walls.
const STONES: Array[Color] = [Color("#d8cbaa", 0.0), Color("#c4b593", 0.0), Color("#e3d8ba", 0.0), Color("#b5a686", 0.0)]
const LAVENDER: Array[Color] = [Color("#8b62b8", 0.0), Color("#a07cc9", 0.0), Color("#7650a3", 0.0)]
const STEM := Color("#7f9660", 0.0)

const YOUNG_LOBES: Array[Array] = [
	[Vector3(0, 1.62, 0), Vector3(0.44, 0.32, 0.44)], [Vector3(0.36, 1.36, 0.12), Vector3(0.32, 0.24, 0.32)],
	[Vector3(-0.3, 1.42, -0.2), Vector3(0.32, 0.24, 0.32)], [Vector3(-0.06, 1.46, 0.38), Vector3(0.28, 0.22, 0.28)]]
const LOBES: Array[Array] = [
	[Vector3(0, 2.3, 0), Vector3(0.82, 0.5, 0.82)], [Vector3(0.12, 2.72, -0.06), Vector3(0.6, 0.36, 0.58)],
	[Vector3(0.95, 1.98, 0.2), Vector3(0.56, 0.38, 0.54)], [Vector3(0.12, 1.92, 0.94), Vector3(0.58, 0.38, 0.5)],
	[Vector3(-0.92, 2.02, 0.34), Vector3(0.54, 0.4, 0.56)], [Vector3(-0.6, 1.96, -0.78), Vector3(0.56, 0.38, 0.52)],
	[Vector3(0.52, 2.0, -0.84), Vector3(0.54, 0.38, 0.52)]]
const OLD_LOBES: Array[Array] = [
	[Vector3(0, 2.72, 0), Vector3(0.86, 0.48, 0.86)], [Vector3(-0.1, 3.16, 0.06), Vector3(0.62, 0.36, 0.6)],
	[Vector3(1.24, 2.2, 0.3), Vector3(0.62, 0.42, 0.6)], [Vector3(0.4, 2.14, 1.16), Vector3(0.62, 0.4, 0.56)],
	[Vector3(-0.72, 2.24, 1.0), Vector3(0.58, 0.42, 0.56)], [Vector3(-1.26, 2.2, -0.12), Vector3(0.58, 0.42, 0.62)],
	[Vector3(-0.52, 2.18, -1.14), Vector3(0.62, 0.42, 0.56)], [Vector3(0.7, 2.26, -1.0), Vector3(0.6, 0.42, 0.58)]]

static var _kept: Dictionary[Vector4i, ArrayMesh] = {}


## age: 0 sapling, 1 young, 2 grown, 3 very old.
static func tree(age: int, look: Look, variant: int, far := false) -> ArrayMesh:
	var key := Vector4i(age, look, variant, int(far))
	if not _kept.has(key):
		_kept[key] = tree_shape(age, look, variant, far).build()
	return _kept[key]


static func tree_shape(age: int, look: Look, variant: int, far := false) -> MeshBuilder:
	var m := MeshBuilder.new()
	if age == 0:
		_sapling(m)
		return m
	var lobes := YOUNG_LOBES if age == 1 else LOBES if age == 2 else OLD_LOBES
	var turn := Basis(Vector3.UP, variant * 2.1)
	_trunk(m, age, variant, far)
	if not far:
		var fork := Vector3(0, [0.0, 0.95, 1.12, 1.3][age] as float, 0)
		for k: int in range(1 if age == 1 else 2, lobes.size()):
			var end: Vector3 = turn * (lobes[k][0] as Vector3) - Vector3(0, 0.1, 0)
			var half := fork.lerp(end, 0.5) - Vector3(0, 0.12 * (age - 1), 0)
			var thick: float = [0.0, 0.06, 0.15, 0.19][age]
			m.beam(fork, half, thick, BARK[k % 3])
			m.beam(half, end, thick * 0.65, BARK[(k + 1) % 3])
	_crown(m, age, look, variant, far, lobes, turn)
	if not far and age >= 2 and look >= Look.GREEN:
		_olives(m, look, variant, lobes, turn)
	return m


static func _sapling(m: MeshBuilder) -> void:
	m.box(Vector3(-0.36, -0.1, -0.22), Vector3(0.36, 0.035, 0.22), OrchardModels.EARTH)
	m.box(Vector3(-0.22, -0.1, -0.36), Vector3(0.22, 0.035, 0.36), OrchardModels.EARTH)
	for x: float in [-0.13, 0.13]:
		m.box(Vector3(x - 0.028, -0.2, -0.028), Vector3(x + 0.028, 0.95, 0.028), STAKE)
	m.box(Vector3(-0.14, 0.52, -0.035), Vector3(0.14, 0.58, 0.035), OrchardModels.ROPE, true)
	m.beam(Vector3(0, -0.1, 0), Vector3(0.02, 1.05, 0), 0.05, BARK[1])
	for i: int in 9:
		var a := i * 2.4
		var from := Vector3(0.01, 0.42 + i * 0.075, 0)
		var end := from + Vector3(cos(a) * 0.2, 0.14, sin(a) * 0.2)
		m.beam(from, end, 0.022, BARK[0])
		m.box(end - Vector3(0.06, 0.03, 0.045), end + Vector3(0.06, 0.05, 0.045), FRESH[i % 3], true)


## Strands wound around each other; in the oldest ones they stand apart and leave a hollow.
static func _trunk(m: MeshBuilder, age: int, variant: int, far: bool) -> void:
	if age == 1:
		m.beam(Vector3(0, -0.1, 0), Vector3(0.08, 0.5, 0.03), 0.15, BARK[0])
		m.beam(Vector3(0.08, 0.44, 0.03), Vector3(0, 1.0, 0), 0.12, BARK[1])
		return
	var old := age == 3
	var high := 1.36 if old else 1.16
	if far:
		m.beam(Vector3(0, -0.2, 0), Vector3(0, high, 0), 0.8 if old else 0.44, BARK[0])
		return
	var strands := 6 if old else 4
	var foot := 0.46 if old else 0.2
	var top := 0.19 if old else 0.12
	var wide := 0.3 if old else 0.26
	var steps := 4
	for i: int in strands:
		if old and i == 0:
			continue  # here one looks into it
		var last := Vector3.ZERO
		for k: int in steps + 1:
			var u := k / float(steps)
			var a := i * TAU / strands + variant * 1.3 + u * (0.75 if old else 1.5)
			var r := lerpf(foot, top, sqrt(u)) + (0.05 * sin(u * PI) if old else -0.03 * sin(u * PI))
			var at := Vector3(cos(a) * r, lerpf(-0.12, high, u), sin(a) * r)
			if k:
				m.beam(last, at + (at - last) * 0.12, wide * lerpf(1.0, 0.78, u), BARK[(i + k) % 3])
			last = at
		# a root
		var b := i * TAU / strands + variant * 1.3
		m.beam(Vector3(cos(b), 0, sin(b)) * foot + Vector3(0, 0.12, 0), Vector3(cos(b), 0, sin(b)) * (foot * 1.4 + 0.3) + Vector3(0, -0.05, 0), wide * 0.55, BARK[(i + 2) % 3])
	if old:
		CoopWork._round(m, Vector3(0, -0.05, 0), 0.24, 1.15, HOLLOW)


## Clouds of cubes, silver where the light falls on them.
static func _crown(m: MeshBuilder, age: int, look: Look, variant: int, far: bool, lobes: Array[Array], turn: Basis) -> void:
	var cube := FAR_CUBE if far else CUBE
	if age == 1:
		cube *= 0.75
	var filled: Dictionary[Vector3i, bool] = {}
	var reach := ceili(2.1 / cube)
	for lobe: Array in lobes:
		var middle: Vector3 = turn * (lobe[0] as Vector3)
		var half: Vector3 = lobe[1]
		if far:
			half += Vector3(0.05, 0.08, 0.05)
		for x: int in range(-reach, reach + 1):
			for z: int in range(-reach, reach + 1):
				var flat := Vector2((x * cube - middle.x) / half.x, (z * cube - middle.z) / half.z).length_squared()
				if flat > 1.0:
					continue
				for y: int in range(floori((middle.y - half.y) / cube), ceili((middle.y + half.y) / cube) + 1):
					var up := (y * cube - middle.y) / half.y
					var c := Vector3i(x, y, z)
					if flat + up * up <= 0.84 + 0.3 * OrchardModels._dice(c, variant):
						filled[c] = true
	if not far:
		for c: Vector3i in filled.keys():
			if OrchardModels._dice(c, variant + 7) < 0.07:
				filled.erase(c)
	var low: float = [0.0, 1.2, 1.7, 1.9][age]
	for c: Vector3i in filled:
		var own := OrchardModels._dice(c, variant + 3)
		var colour := (FRESH if age == 1 else LEAF)[floori(own * 3.0)]
		if own > 0.93:
			colour = SILVER
		if look == Look.BLOOM and age >= 2 and OrchardModels._dice(c, variant + 5) < 0.4:
			colour = FLOWER if own < 0.6 else Color("#dfe0ae", 0.0)
		var light := clampf(0.78 + 0.26 * (c.y * cube - low) / 1.2, 0.74, 1.06)
		OrchardModels._faces(m, c, filled, (Vector3(c) - Vector3.ONE * 0.5) * cube, cube, Color(colour.r * light, colour.g * light, colour.b * light, 0.0))


static func _olives(m: MeshBuilder, look: Look, variant: int, lobes: Array[Array], turn: Basis) -> void:
	var n := 0
	for k: int in lobes.size():
		var middle: Vector3 = turn * (lobes[k][0] as Vector3)
		var half: Vector3 = lobes[k][1]
		for i: int in 11:
			var a := i * 2.4 + k + variant
			var up := -0.8 + 1.4 * (i + 0.5) / 11.0
			var at := middle + Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up)) * half * 1.08
			var inside := false
			for j: int in lobes.size():
				inside = inside or j != k and ((at - turn * (lobes[j][0] as Vector3)) / (lobes[j][1] as Vector3)).length() < 1.0
			if inside:
				continue
			n += 1
			olive(m, at, 0.062, GREEN if look == Look.GREEN or n % 6 == 0 else BLACK if n % 3 else BLACK_LIGHT)


static func olive(m: MeshBuilder, at: Vector3, r: float, c: Color) -> void:
	m.box(at - Vector3(r * 0.72, r, r * 0.72), at + Vector3(r * 0.72, r, r * 0.72), c, true)


# --- on the grass -------------------------------------------------------------------------------------------

## One cell of what grows there, or has fallen; the middle of the cell is the origin.
static func litter(what: StringName) -> ArrayMesh:
	var m := MeshBuilder.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(what)
	match what:
		&"tufts":
			for i: int in 6:
				var at := Vector3(dice.randf_range(-0.42, 0.42), 0.0, dice.randf_range(-0.42, 0.42))
				for k: int in 3:
					var a := k * 2.1 + i
					var tall := dice.randf_range(0.12, 0.27)
					m.beam(at, at + Vector3(cos(a) * 0.08, tall, sin(a) * 0.08), 0.028, DRY[(i + k) % 3])
		&"fallen":
			for i: int in 5:
				olive(m, Vector3(dice.randf_range(-0.45, 0.45), 0.03, dice.randf_range(-0.45, 0.45)), 0.036, GREEN if i % 3 == 0 else BLACK)
		&"lavender", &"lavender_bloom":
			_lavender(m, what == &"lavender_bloom")
		&"petals":
			for i: int in 9:
				var at := Vector3(dice.randf_range(-0.45, 0.45), 0.0, dice.randf_range(-0.45, 0.45))
				m.box(at - Vector3(0.03, 0.0, 0.028), at + Vector3(0.03, 0.02, 0.028), FLOWER)
	return m.build()


## A bush of lavender, and its flowers.
static func _lavender(m: MeshBuilder, bloom: bool) -> void:
	for i: int in 11:
		var a := i * 2.4
		var r := 0.05 + 0.018 * i
		var tip := Vector3(cos(a) * r * 1.5, 0.3 + 0.14 * OrchardModels._dice(Vector3i(i, 2, 5), 4), sin(a) * r * 1.5)
		if bloom:
			m.box(tip - Vector3(0.026, 0.05, 0.026), tip + Vector3(0.026, 0.08, 0.026), LAVENDER[i % 3])
		else:
			m.beam(Vector3(cos(a) * r * 0.4, -0.04, sin(a) * r * 0.4), tip, 0.022, STEM)
	if not bloom:
		m.box(Vector3(-0.15, -0.05, -0.12), Vector3(0.15, 0.13, 0.12), STEM)


# --- things -------------------------------------------------------------------------------------------------

const SHEET := Vector2(1.7, 1.35)


## A round basket of olives; the bottom at y = 0.
static func basket(m: MeshBuilder, at: Vector3, r: float, full: bool) -> void:
	var one := MeshBuilder.new()
	for i: int in 3:
		CoopWork._round(one, Vector3(0, i * r * 0.36, 0), r * (0.84 + 0.08 * i), r * 0.34, WorkshopModels._tint(Color("#b98a4c", 0.0), 1.0 if i % 2 else 0.86))
	CoopWork._round(one, Vector3(0, r * 1.05, 0), r * 1.05, r * 0.12, Color("#96693a", 0.0))
	for s: float in [-1.0, 1.0]:
		one.box(Vector3(s * r * 1.02 - r * 0.07, r, -r * 0.3), Vector3(s * r * 1.02 + r * 0.07, r * 1.42, r * 0.3), Color("#96693a", 0.0))
	CoopWork._round(one, Vector3(0, r * 1.12, 0), r * 0.86, r * 0.07, HOLLOW if not full else Color("#4a4a2c", 0.0))
	if full:
		for i: int in 22:
			var a := i * 2.399
			var out := r * 0.76 * sqrt((i + 0.5) / 22.0)
			olive(one, Vector3(cos(a) * out, r * (1.3 - 0.16 * out / r), sin(a) * out), r * 0.15, GREEN if i % 3 == 0 else BLACK if i % 3 == 1 else Color("#6d7d33", 0.0))
	m.append(one, Transform3D(Basis.IDENTITY, at))


static func _sheet(m: MeshBuilder, part: float) -> void:
	var h := SHEET * 0.5
	for x: int in 6:
		for z: int in 5:
			var lo := Vector2(-h.x + x * SHEET.x / 6.0, -h.y + z * SHEET.y / 5.0)
			var y := 0.035 + 0.012 * ((x * 3 + z * 5) % 3)
			m.box(Vector3(lo.x, 0.0, lo.y), Vector3(lo.x + SHEET.x / 6.0, y, lo.y + SHEET.y / 5.0), LINEN if (x + z) % 3 else LINEN_DARK, true)
	for i: int in roundi(70 * part):
		var at := Vector2(OrchardModels._dice(Vector3i(i, 3, 1), 5) - 0.5, OrchardModels._dice(Vector3i(i, 1, 4), 9) - 0.5)
		# most of them in the middle
		at *= SHEET * (0.55 + 0.4 * OrchardModels._dice(Vector3i(i, 7, 7), 2))
		olive(m, Vector3(at.x, 0.075, at.y), 0.038, GREEN if i % 3 == 0 else BLACK)


## What is drawn by CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"olives":
			basket(m, Vector3(0, -0.12, 0), 0.23, true)
		&"olives_big":
			basket(m, Vector3.ZERO, 0.52, true)
		&"olive_sheet":
			_sheet(m, 0.0)
		&"olive_sheet_half":
			_sheet(m, 0.4)
		&"olive_sheet_full":
			_sheet(m, 1.0)
		&"olive_haul":
			# drawn together, one edge up in the hands: the hands are at the origin, the sheet lies ahead (+z) and lower
			for i: int in 5:
				var u := i / 5.0
				var a := Vector3(0, -0.02 - 0.66 * minf(u * 1.7, 1.0), 0.02 + 0.95 * u)
				var b := Vector3(0, -0.02 - 0.66 * minf((u + 0.2) * 1.7, 1.0), 0.02 + 0.95 * (u + 0.2))
				var w0 := 0.1 + 0.55 * u
				var w1 := 0.1 + 0.55 * (u + 0.2)
				m.quad(a - Vector3(w0, 0, 0), a + Vector3(w0, 0, 0), b + Vector3(w1, 0, 0), b - Vector3(w1, 0, 0), Vector3(0, 0.9, 0.4).normalized(), LINEN if i % 2 else LINEN_DARK)
				m.quad(b - Vector3(w1, 0, 0), b + Vector3(w1, 0, 0), a + Vector3(w0, 0, 0), a - Vector3(w0, 0, 0), Vector3(0, -0.9, -0.4).normalized(), LINEN_DARK)
			for s: float in [-1.0, 1.0]:
				m.beam(Vector3(s * 0.36, -0.62, 0.55), Vector3(s * 0.62, -0.58, 0.98), 0.09, LINEN)
			m.beam(Vector3(-0.62, -0.6, 0.98), Vector3(0.62, -0.6, 0.98), 0.1, LINEN)
			for i: int in 44:
				var a := i * 2.399
				var r := 0.4 * sqrt((i + 0.5) / 44.0)
				olive(m, Vector3(cos(a) * r, -0.62 + 0.12 * (1.0 - r / 0.4), 0.74 + sin(a) * r * 0.5), 0.042, GREEN if i % 3 == 0 else BLACK)
		&"olive_bundle":
			CoopWork._round(m, Vector3(0, -0.16, 0), 0.27, 0.26, LINEN)
			CoopWork._round(m, Vector3(0, 0.1, 0), 0.17, 0.08, LINEN_DARK)
			m.box(Vector3(-0.08, 0.16, -0.07), Vector3(0.08, 0.3, 0.07), LINEN)
			for i: int in 5:
				olive(m, Vector3(0.1 * cos(i * 1.3), 0.19, 0.1 * sin(i * 1.3)), 0.04, BLACK if i % 2 else GREEN)
		&"olive_roll":
			m.beam(Vector3(0, 0, -0.75), Vector3(0, 0, 0.75), 0.15, LINEN)
			for z: float in [-0.4, 0.4]:
				m.box(Vector3(-0.085, -0.085, z - 0.03), Vector3(0.085, 0.085, z + 0.03), OrchardModels.ROPE)
		&"olive_rake":
			# the hands hold it at the origin; the teeth are high up and point back
			m.beam(Vector3(0, -0.45, 0), Vector3(0, 1.0, 0), 0.045, WOOD)
			m.box(Vector3(-0.21, 0.97, -0.03), Vector3(0.21, 1.03, 0.03), OrchardModels.WOOD_LIGHT)
			for i: int in 6:
				m.box(Vector3(-0.2 + i * 0.076, 0.98, -0.2), Vector3(-0.175 + i * 0.076, 1.01, 0.0), WOOD, true)
		&"olive":
			olive(m, Vector3.ZERO, 0.045, BLACK)
		&"olive_green":
			olive(m, Vector3.ZERO, 0.045, GREEN)
		&"olive_leaf":
			m.box(Vector3(-0.045, -0.006, -0.018), Vector3(0.045, 0.006, 0.018), LEAF[1], true)
