class_name OrchardModels
extends RefCounted
## Apple trees through the year and what lies about in an orchard (concept: assets/concepts/buildings/orchard_v01.jpg).
## The crowns are lobes of little cubes of which only the outside is made. The origin is the foot of the trunk.

enum Look { BUDS, BLOOM, GREEN, SMALL, RIPE, PICKED, GOLD, BARE, BARE_RIPE }
## Sapling, young tree, grown tree.
const AGES := 3
const VARIANTS := 3
## Length of a cube of the crown near the camera and far away.
const CUBE := 0.17
const FAR_CUBE := 0.42
## Where the lowest branches are, and how far the crown reaches.
const CROWN_LOW := 1.35
const CROWN := 1.5
const LADDER := 0.8

const BARK := Color("#6b4630", 0.0)
const BARK_DARK := Color("#563724", 0.0)
const TWIG := Color("#7d5638", 0.0)
const STAKE := Color("#a87b4d", 0.0)
const ROPE := Color("#ddcda4", 0.0)
const WOOD := Color("#9a6b3e", 0.0)
const WOOD_LIGHT := Color("#b98a58", 0.0)
const EARTH := Color("#7a5534", 0.0)
const RED := Color("#d8382a", 0.0)
const YELLOW := Color("#ecb53e", 0.0)
const UNRIPE := Color("#a9d255", 0.0)
const SMALL_GREEN: Array[Color] = [Color("#4f8f38", 0.0), Color("#5d9f42", 0.0), Color("#44802f", 0.0)]
const FRESH: Array[Color] = [Color("#7fb648", 0.0), Color("#8cc455", 0.0), Color("#70a63e", 0.0)]
const LATE: Array[Color] = [Color("#6f9138", 0.0), Color("#7f9e3f", 0.0), Color("#60832f", 0.0)]
const GOLD: Array[Color] = [Color("#e0a52c", 0.0), Color("#eebc44", 0.0), Color("#cf8a26", 0.0)]
const BLOSSOM: Array[Color] = [Color("#f8d3da", 0.0), Color("#f0a9bb", 0.0), Color("#fdeeee", 0.0)]

## The lobes of a grown crown: middle and half its size.
const LOBES: Array[Array] = [
	[Vector3(0, 2.15, 0), Vector3(1.02, 0.78, 1.02)], [Vector3(0.1, 2.72, -0.08), Vector3(0.78, 0.52, 0.76)],
	[Vector3(0.82, 1.92, 0.3), Vector3(0.62, 0.52, 0.6)], [Vector3(-0.12, 1.9, 0.86), Vector3(0.62, 0.5, 0.58)],
	[Vector3(-0.86, 1.98, 0.18), Vector3(0.58, 0.54, 0.62)], [Vector3(-0.42, 1.9, -0.8), Vector3(0.62, 0.52, 0.6)],
	[Vector3(0.5, 1.96, -0.76), Vector3(0.6, 0.5, 0.6)]]
const YOUNG_LOBES: Array[Array] = [
	[Vector3(0, 1.62, 0), Vector3(0.5, 0.46, 0.5)], [Vector3(0.3, 1.42, 0.12), Vector3(0.34, 0.3, 0.34)],
	[Vector3(-0.26, 1.46, -0.2), Vector3(0.34, 0.3, 0.34)], [Vector3(-0.04, 1.96, 0.04), Vector3(0.3, 0.26, 0.3)]]

static var _kept: Dictionary[Vector4i, ArrayMesh] = {}


static func tree(age: int, look: Look, variant: int, far := false) -> ArrayMesh:
	var key := Vector4i(age, look, variant, int(far))
	if not _kept.has(key):
		_kept[key] = tree_shape(age, look, variant, far).build()
	return _kept[key]


static func tree_shape(age: int, look: Look, variant: int, far := false) -> MeshBuilder:
	var m := MeshBuilder.new()
	if age == 0:
		_sapling(m, look)
		return m
	var bare := look in [Look.BUDS, Look.GOLD, Look.BARE, Look.BARE_RIPE]
	_trunk(m, age, variant, bare, far)
	if not bare or look == Look.GOLD:
		_crown(m, age, look, variant, far)
	if far:
		return m
	if age == 2 and look in [Look.SMALL, Look.RIPE, Look.BARE_RIPE]:
		_fruit(m, look, variant)
	if look == Look.BUDS:
		for end: Vector3 in _ends(age, variant):
			_cube(m, end, 0.055, FRESH[1])
			_cube(m, end * 0.93 + Vector3(0.05, 0.1, 0.02), 0.045, BLOSSOM[1])
	return m


static func _cube(m: MeshBuilder, at: Vector3, r: float, c: Color) -> void:
	m.box(at - Vector3.ONE * r, at + Vector3.ONE * r, c, true)


## Tied to its stake with a bit of rope, on a round patch of dug earth.
static func _sapling(m: MeshBuilder, look: Look) -> void:
	_earth(m, 0.36)
	m.box(Vector3(-0.17, -0.2, -0.04), Vector3(-0.1, 1.25, 0.03), STAKE)
	m.box(Vector3(-0.18, 0.62, -0.05), Vector3(0.03, 0.69, 0.05), ROPE, true)
	m.beam(Vector3(0, -0.1, 0), Vector3(0.02, 1.2, 0), 0.055, BARK)
	var leaves := FRESH if look != Look.GOLD and look != Look.PICKED else GOLD
	for i: int in 6:
		var a := i * 2.4
		var from := Vector3(0.01, 0.55 + i * 0.12, 0)
		var end := from + Vector3(cos(a) * 0.24, 0.2, sin(a) * 0.24)
		m.beam(from, end, 0.03, TWIG)
		if look < Look.BARE:
			var r := 0.04 if look == Look.BUDS else 0.075
			m.box(end - Vector3(r, r * 0.4, r * 0.7), end + Vector3(r, r * 0.7, r * 0.7), leaves[i % 3], true)
			if look != Look.BUDS:
				m.box(end + Vector3(-r * 0.6, r * 0.9, -r * 0.9), end + Vector3(r * 0.8, r * 1.7, r * 0.5), leaves[(i + 1) % 3], true)


static func _earth(m: MeshBuilder, r: float) -> void:
	m.box(Vector3(-r, -0.1, -r * 0.62), Vector3(r, 0.035, r * 0.62), EARTH)
	m.box(Vector3(-r * 0.62, -0.1, -r), Vector3(r * 0.62, 0.035, r), EARTH)


static func _trunk(m: MeshBuilder, age: int, variant: int, twigs: bool, far: bool) -> void:
	if age == 1:
		_earth(m, 0.4)
		m.beam(Vector3(0, -0.1, 0), Vector3(0.03, 1.4, 0), 0.12, BARK)
		if not far:
			m.box(Vector3(-0.27, -0.2, -0.04), Vector3(-0.19, 1.15, 0.04), STAKE)
			m.box(Vector3(-0.28, 0.78, -0.07), Vector3(0.08, 0.85, 0.07), ROPE, true)
	else:
		var knee := Vector3(0.09 - 0.09 * variant, 0.62, 0.05)
		m.beam(Vector3(0, -0.25, 0), knee, 0.36, BARK)
		m.beam(knee - Vector3(0, 0.08, 0), Vector3(0, 1.25, 0), 0.3, BARK)
		if not far:
			for i: int in 5:
				# roots
				var a := i * TAU / 5.0 + variant
				m.beam(Vector3(0, 0.24, 0), Vector3(cos(a) * 0.34, -0.04, sin(a) * 0.34), 0.14, BARK_DARK if i % 2 else BARK)
	if far and not twigs:
		return
	var fork := Vector3(0, 1.2 if age == 2 else 1.15, 0)
	var thick := 0.13 if age == 2 else 0.05
	for end: Vector3 in _ends(age, variant):
		var half := fork.lerp(end, 0.52) - Vector3(0, 0.1, 0) * (age * 0.5)
		m.beam(fork, half, thick, BARK)
		m.beam(half, end, thick * 0.62, TWIG)
		if twigs and not far:
			for s: float in [-0.55, 0.5]:
				var a := atan2(end.z, end.x) + s
				var from := half.lerp(end, 0.45)
				m.beam(from, from + Vector3(cos(a) * 0.36, 0.3, sin(a) * 0.36) * (0.5 * age), thick * 0.4, TWIG)


## Where the branches end.
static func _ends(age: int, variant: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var n := 9 if age == 2 else 6
	for i: int in n:
		var a := i * TAU / (n - 2) + variant * 0.8
		var top := i >= n - 2
		if age == 2:
			out.append(Vector3(cos(a) * 0.4, 3.0, sin(a) * 0.4) if top else Vector3(cos(a) * 1.2, 1.95 + 0.4 * (i % 2), sin(a) * 1.2))
		else:
			out.append(Vector3(cos(a) * 0.12, 1.95, sin(a) * 0.12) if top else Vector3(cos(a) * 0.42, 1.5 + 0.14 * (i % 2), sin(a) * 0.42))
	return out


## The outside of the lobes, cube by cube; flowers and golden leaves leave holes through which the branches are seen.
static func _crown(m: MeshBuilder, age: int, look: Look, variant: int, far: bool) -> void:
	var cube := FAR_CUBE if far else CUBE
	if age == 1:
		cube *= 0.72
	var lobes := LOBES if age == 2 else YOUNG_LOBES
	var turn := Basis(Vector3.UP, variant * 2.1)
	var holes := 0.34 if look == Look.GOLD else 0.16 if look == Look.BLOOM else 0.05
	if far:
		holes *= 0.4
	var filled: Dictionary[Vector3i, bool] = {}
	var reach := ceili(CROWN / cube) + 1
	for lobe: Array in lobes:
		var middle: Vector3 = turn * (lobe[0] as Vector3)
		var half: Vector3 = lobe[1]
		for x: int in range(-reach, reach + 1):
			for z: int in range(-reach, reach + 1):
				var flat := Vector2((x * cube - middle.x) / half.x, (z * cube - middle.z) / half.z).length_squared()
				if flat > 1.0:
					continue
				for y: int in range(floori((middle.y - half.y) / cube), ceili((middle.y + half.y) / cube) + 1):
					var up := (y * cube - middle.y) / half.y
					var c := Vector3i(x, y, z)
					if flat + up * up <= 0.86 + 0.28 * _dice(c, variant):
						filled[c] = true
	for c: Vector3i in filled.keys():
		if _dice(c, variant + 7) < holes:
			filled.erase(c)
	var leaves := SMALL_GREEN
	match look:
		Look.GREEN:
			leaves = SMALL_GREEN
		Look.PICKED, Look.RIPE:
			leaves = LATE
		Look.GOLD:
			leaves = GOLD
		Look.BLOOM:
			leaves = BLOSSOM
	for c: Vector3i in filled:
		var own := _dice(c, variant + 3)
		var colour := leaves[floori(own * 3.0)]
		if look == Look.BLOOM and own > 0.85:
			colour = FRESH[0]
		elif look == Look.PICKED and own > 0.86:
			colour = GOLD[0]
		elif far and look == Look.RIPE and own > 0.8:
			colour = RED if own > 0.88 else YELLOW
		# darker down where the sun does not come
		var light := clampf(0.8 + 0.22 * (c.y * cube - CROWN_LOW) / 1.6, 0.76, 1.04) if age == 2 else 0.95
		colour = Color(colour.r * light, colour.g * light, colour.b * light, 0.0)
		var lo := (Vector3(c) - Vector3.ONE * 0.5) * cube
		_faces(m, c, filled, lo, cube, colour)


static func _faces(m: MeshBuilder, c: Vector3i, filled: Dictionary[Vector3i, bool], lo: Vector3, s: float, colour: Color) -> void:
	var side := Color(colour.r * 0.88, colour.g * 0.88, colour.b * 0.88, 0.0)
	for axis: int in 3:
		var u := Vector3.ZERO
		var v := Vector3.ZERO
		u[(axis + 1) % 3] = s
		v[(axis + 2) % 3] = s
		for way: int in [-1, 1]:
			var d := Vector3i.ZERO
			d[axis] = way
			if filled.has(c + d):
				continue
			var from := lo
			if way > 0:
				from[axis] += s
			m.quad(from, from + u, from + u + v, from + v, Vector3(d), colour if axis == 1 and way > 0 else side)


static func _dice(c: Vector3i, salt: int) -> float:
	return (absi(hash(Vector4i(c.x, c.y, c.z, salt))) % 1000) / 1000.0


## Apples on the outside of the crown, most of them where one can see and reach them.
static func _fruit(m: MeshBuilder, look: Look, variant: int) -> void:
	var turn := Basis(Vector3.UP, variant * 2.1)
	var n := 0
	for k: int in LOBES.size():
		var middle: Vector3 = turn * (LOBES[k][0] as Vector3)
		var half: Vector3 = LOBES[k][1]
		for i: int in 11:
			var a := i * 2.4 + k
			var up := -0.75 + 1.5 * (i + 0.5) / 11.0
			var out := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
			var at := middle + out * half * 1.06
			var inside := false
			for j: int in LOBES.size():
				var d: Vector3 = (at - turn * (LOBES[j][0] as Vector3)) / (LOBES[j][1] as Vector3)
				inside = inside or j != k and d.length() < 1.0
			if inside:
				continue
			n += 1
			if look == Look.SMALL:
				if n % 2:
					_cube(m, at, 0.055, UNRIPE)
				continue
			var c := YELLOW if (n + variant) % 3 == 0 else RED
			_cube(m, at, 0.088, c)
			m.box(at + Vector3(-0.045, 0.02, -0.045), at + Vector3(0.045, 0.115, 0.045), Color(c.r * 1.1, c.g * 1.1, c.b * 1.1, 0.0))
			m.box(at + Vector3(-0.012, 0.1, -0.012), at + Vector3(0.012, 0.17, 0.012), BARK_DARK)


# --- on the grass -------------------------------------------------------------------------------------------

## One cell of what has fallen, or grows, in the grass; the middle of the cell is the origin.
static func litter(what: StringName) -> ArrayMesh:
	var m := MeshBuilder.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(what)
	var n: int = {&"petals": 11, &"apples": 2, &"leaves": 9, &"flowers": 4}.get(what, 0)
	for i: int in n:
		var at := Vector3(dice.randf_range(-0.45, 0.45), 0.0, dice.randf_range(-0.45, 0.45))
		match what:
			&"petals":
				m.box(at - Vector3(0.04, 0.0, 0.035), at + Vector3(0.04, 0.022, 0.035), BLOSSOM[i % 3])
			&"leaves":
				m.box(at - Vector3(0.05, 0.0, 0.04), at + Vector3(0.05, 0.025, 0.04), GOLD[i % 3])
			&"apples":
				_cube(m, at + Vector3(0, 0.05, 0), 0.055, YELLOW if i else RED)
			&"flowers":
				var tall := dice.randf_range(0.14, 0.24)
				m.box(at - Vector3(0.05, 0, 0.012), at + Vector3(0.05, 0.1, 0.012), Color("#5d9a3f", 0.75))
				m.box(at - Vector3(0.012, 0, 0.012), at + Vector3(0.012, tall, 0.012), Color("#4f8a38", 0.75))
				m.box(at + Vector3(-0.045, tall, -0.045), at + Vector3(0.045, tall + 0.045, 0.045), [Color("#f7f4ea", 0.0), Color("#f0cf4a", 0.0), Color("#8fa8dd", 0.0)][i % 3] as Color, true)
				m.box(at + Vector3(-0.018, tall + 0.045, -0.018), at + Vector3(0.018, tall + 0.06, 0.018), YELLOW)
	return m.build()


# --- things -------------------------------------------------------------------------------------------------

## A crate of apples, its bottom at y = 0; how: 0 empty, 1 full.
static func crate(m: MeshBuilder, at: Vector3, full: bool) -> void:
	var lo := at + Vector3(-0.29, 0, -0.2)
	var hi := at + Vector3(0.29, 0.28, 0.2)
	m.box(lo + Vector3(0.02, 0, 0.02), Vector3(hi.x - 0.02, lo.y + 0.03, hi.z - 0.02), WOOD, true)
	for k: int in 3:
		var y := lo.y + 0.01 + k * 0.095
		var c := WOOD_LIGHT if k % 2 else Color("#ad7f4c", 0.0)
		for z: float in [lo.z, hi.z - 0.025]:
			m.box(Vector3(lo.x, y, z), Vector3(hi.x, y + 0.08, z + 0.025), c, true)
		for x: float in [lo.x, hi.x - 0.025]:
			m.box(Vector3(x, y, lo.z), Vector3(x + 0.025, y + 0.08, hi.z), c, true)
	for x: float in [lo.x + 0.03, hi.x - 0.07]:
		for z: float in [lo.z + 0.025, hi.z - 0.06]:
			m.box(Vector3(x, lo.y, z), Vector3(x + 0.04, hi.y + 0.01, z + 0.035), WOOD)
	if not full:
		return
	m.box(lo + Vector3(0.03, 0.1, 0.03), hi - Vector3(0.03, 0.07, 0.03), Color("#a02a20", 0.0))
	for i: int in 12:
		@warning_ignore("integer_division")
		var p := at + Vector3(-0.19 + (i % 4) * 0.127, 0.23 + 0.03 * ((i * 5) % 3), -0.11 + (i / 4) * 0.11)
		_cube(m, p, 0.06, YELLOW if (i * 7) % 5 < 2 else RED)


## Two legs in front with steps between them and two behind; one stands on the third step (LADDER), looking to +z.
static func ladder() -> ArrayMesh:
	var m := MeshBuilder.new()
	for s: float in [-1.0, 1.0]:
		m.beam(Vector3(s * 0.34, 0, -0.42), Vector3(s * 0.2, 1.32, 0.12), 0.065, WOOD)
		m.beam(Vector3(s * 0.34, 0, 0.55), Vector3(s * 0.2, 1.32, 0.16), 0.055, Color("#865a32", 0.0))
	for i: int in 4:
		var u := (i + 0.75) / 4.4
		var half := lerpf(0.34, 0.2, u)
		var y := 1.32 * u
		var z := lerpf(-0.42, 0.12, u)
		m.box(Vector3(-half, y - 0.02, z - 0.07), Vector3(half, y + 0.02, z + 0.07), WOOD_LIGHT, true)
	m.box(Vector3(-0.26, 1.3, -0.02), Vector3(0.26, 1.35, 0.26), WOOD_LIGHT, true)
	m.box(Vector3(-0.27, 0.52, 0.36), Vector3(0.27, 0.56, 0.4), WOOD, true)
	return m.build()


## A forked pole under a heavy branch.
static func prop(m: MeshBuilder, at: Vector3, way: float) -> void:
	var out := Vector3(cos(way), 0, sin(way))
	var top := at - out * 0.32 + Vector3(0, 1.4, 0)
	m.beam(at - Vector3(0, 0.1, 0), top, 0.07, WOOD)
	var side := Vector3(-out.z, 0, out.x)
	for s: float in [-1.0, 1.0]:
		m.beam(top, top + side * s * 0.15 + Vector3(0, 0.24, 0) - out * 0.05, 0.055, WOOD)


static func basket(m: MeshBuilder, at: Vector3, good: StringName) -> void:
	var one := PortMeshes.basket_shape()
	if good != &"":
		ForageMeshes.heap(one, good)
	m.append(one, Transform3D(Basis(Vector3.UP, 0.4), at + Vector3(0, 0.16, 0)))


## A wicket of thin boards between two posts, half open, hanging at `hinge` and reaching along `way`.
static func wicket(m: MeshBuilder, hinge: Vector3, way: Vector3, tall: float) -> void:
	for i: int in 5:
		var p := hinge + way * (0.12 + i * 0.16)
		m.beam(p + Vector3(0, 0.08, 0), p + Vector3(0, tall - 0.08 + 0.05 * (i % 2), 0), 0.05, WOOD_LIGHT)
	for y: float in [0.2, tall - 0.26]:
		m.beam(hinge + Vector3(0, y, 0), hinge + way * 0.82 + Vector3(0, y, 0), 0.055, WOOD)
	m.beam(hinge + way * 0.1 + Vector3(0, 0.22, 0), hinge + way * 0.78 + Vector3(0, tall - 0.26, 0), 0.05, WOOD)
