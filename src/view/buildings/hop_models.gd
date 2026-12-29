class_name HopModels
extends RefCounted
## Hops on their strings, the tall poles with ropes between them, and the pickers' things
## (concept: assets/concepts/buildings/hop_garden_v01.jpg).

enum Look { CUT, STRING, SHOOTS, HALF, FULL, CONES, HEAP }

## Where the ropes run, and how high the vines climb.
const POLE := 3.9
const ROPE_Y := 3.7
const TALL := 3.42
const CUBE := 0.17
const VARIANTS := 3
## How high the feet are on stilts.
const STILTS := 0.95

const WOOD := Color("#8a5c36", 0.0)
const WOOD_DARK := Color("#6e4728", 0.0)
const CUT_END := Color("#c79a66", 0.0)
const ROPE := Color("#d3b57a", 0.0)
const SOIL := Color("#7a5232", 0.0)
const SOIL_DARK := Color("#664226", 0.0)
const STONES: Array[Color] = [Color("#99968e", 0.0), Color("#8a877f", 0.0), Color("#a7a49b", 0.0), Color("#7e7b75", 0.0)]
const LEAF: Array[Color] = [Color("#4f9440", 0.0), Color("#5ca54a", 0.0), Color("#417f34", 0.0)]
const CONE := Color("#c3d267", 0.0)
const CONE_LIGHT := Color("#d6e283", 0.0)
const IRON := Color("#8f9498", 0.0)

static var _kept: Dictionary[Vector3i, ArrayMesh] = {}


static func vine(look: Look, variant: int, far := false) -> ArrayMesh:
	var key := Vector3i(look, variant, int(far))
	if not _kept.has(key):
		var m := MeshBuilder.new()
		vine_shape(m, look, variant, far)
		_kept[key] = m.build()
	return _kept[key]


static func vine_shape(m: MeshBuilder, look: Look, variant: int, far := false) -> void:
	match look:
		Look.CUT:
			for x: float in [-0.12, 0.1]:
				m.beam(Vector3(x, 0.05, 0.0), Vector3(x * 1.5, 0.24, 0.05), 0.05, WOOD_DARK)
				m.box(Vector3(x * 1.5 - 0.022, 0.235, 0.028), Vector3(x * 1.5 + 0.022, 0.25, 0.072), CUT_END)
		Look.STRING, Look.SHOOTS:
			_string(m)
			if look == Look.SHOOTS:
				for i: int in 4:
					var a := i * 1.7 + variant
					var top := Vector3(cos(a) * 0.16, 0.42 + 0.14 * (i % 3), sin(a) * 0.14)
					m.beam(Vector3(cos(a) * 0.12, 0.05, sin(a) * 0.1), top, 0.03, LEAF[1])
					for s: float in [-1.0, 1.0]:
						m.box(top + Vector3(s * 0.05 - 0.05, -0.05 - 0.05 * s, -0.035), top + Vector3(s * 0.05 + 0.05, -0.01 - 0.05 * s, 0.035), Color("#86c257", 0.0), true)
		Look.HALF:
			_string(m)
			_column(m, look, variant, far, 0.7)
		Look.FULL, Look.CONES:
			_column(m, look, variant, far, 1.0)
		Look.HEAP:
			for i: int in 26:
				var a := i * 2.4 + variant
				var out := 0.44 * sqrt((i + 0.5) / 26.0)
				var at := Vector3(cos(a) * out, 0.06 + 0.2 * (1.0 - out / 0.46), sin(a) * out)
				m.box(at - Vector3(0.09, 0.06, 0.08), at + Vector3(0.09, 0.05, 0.08), LEAF[i % 3], true)
				if i % 3 == 0:
					_cone(m, at + Vector3(0.03, 0.09, 0.05))


static func _string(m: MeshBuilder) -> void:
	for s: float in [-1.0, 1.0]:
		m.beam(Vector3(s * 0.12, 0, 0), Vector3(s * 0.05, TALL + 0.05, 0), 0.02, ROPE)


## Leaves around the string, a little thicker at the top where they reach along the rope.
static func _column(m: MeshBuilder, look: Look, variant: int, far: bool, share: float) -> void:
	var cube := CUBE * 2.0 if far else CUBE
	var filled: Dictionary[Vector3i, bool] = {}
	var levels := floori(TALL / cube)
	for y: int in levels:
		var up := (y + 0.5) / levels
		var wide := lerpf(0.36, 0.3, up) + 0.07 * sin(y * 1.3 + variant * 2.0)
		if up > 0.9:
			wide += 0.12
		if y == 0:
			wide *= 0.6
		for x: int in range(-3, 4):
			for z: int in range(-3, 4):
				var d := Vector2(x, z * 1.1).length() * cube
				var c := Vector3i(x, y, z)
				if d < wide * (0.75 + 0.5 * OrchardModels._dice(c, variant + 20)) and OrchardModels._dice(c, variant + 31) < share:
					filled[c] = true
	for c: Vector3i in filled:
		var own := OrchardModels._dice(c, variant + 4)
		var colour := LEAF[floori(own * 3.0)]
		if far and look == Look.CONES and own > 0.7:
			colour = CONE
		var light := 0.82 + 0.24 * c.y / levels
		OrchardModels._faces(m, c, filled, (Vector3(c) - Vector3(0.5, 0, 0.5)) * cube, cube, Color(colour.r * light, colour.g * light, colour.b * light, 0.0))
	if look != Look.CONES or far:
		return
	for i: int in 26:
		var a := i * 2.4 + variant
		_cone(m, Vector3(cos(a) * 0.37, 0.45 + 2.75 * (i + 0.5) / 26.0, sin(a) * 0.35))


## Hanging, its point down.
static func _cone(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.055, -0.02, -0.055), at + Vector3(0.055, 0.07, 0.055), CONE_LIGHT, true)
	m.box(at + Vector3(-0.04, -0.085, -0.04), at + Vector3(0.04, -0.02, 0.04), CONE, true)


# --- the frame ----------------------------------------------------------------------------------------------

static func pole(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.085, -0.4, -0.085), at + Vector3(0.085, POLE, 0.085), WOOD)
	m.box(at + Vector3(-0.07, POLE, -0.07), at + Vector3(0.07, POLE + 0.03, 0.07), CUT_END)
	for y: float in [ROPE_Y - 0.06, ROPE_Y + 0.02]:
		m.box(at + Vector3(-0.105, y, -0.105), at + Vector3(0.105, y + 0.05, 0.105), ROPE, true)


## A rope between the tops of two poles; a: both ends at the height of the rope.
static func rope(m: MeshBuilder, a: Vector3, b: Vector3, sag: float) -> void:
	var parts := 4
	var last := a
	for i: int in parts:
		var u := (i + 1.0) / parts
		var next := a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)
		m.beam(last, next, 0.045, ROPE)
		last = next


## The bed of a row, from cell to cell.
static func mound(m: MeshBuilder, at: Vector3, along: Vector3) -> void:
	var out := Vector3(along.z, 0, along.x)
	m.box(at - along * 0.5 - out * 0.4 - Vector3(0, 0.2, 0), at + along * 0.5 + out * 0.4 + Vector3(0, 0.05, 0), SOIL_DARK)
	m.box(at - along * 0.5 - out * 0.27, at + along * 0.5 + out * 0.27 + Vector3(0, 0.12, 0), SOIL)


## A metre of a low wall of grey stones laid without mortar, two rows and a cover.
static func wall(m: MeshBuilder, a: Vector3, along: Vector3, salt: int, stones := STONES) -> void:
	var out := (Vector3.ONE - along - Vector3.UP) * 0.15
	for row: int in 3:
		var shift := 0.17 if row % 2 else 0.0
		var y0 := -0.3 if row == 0 else 0.22 * row
		var x := 0.0
		var i := 0
		while x < 0.999:
			var next := minf((i + 1) * 0.34 - shift, 1.0)
			var h := absi(hash(Vector3i(salt, row, i)))
			var c := stones[h % 4]
			var grow := out * (1.0 + 0.1 * ((h >> 4) % 3))
			m.box(a + along * (x + 0.008) - grow + Vector3(0, y0, 0), a + along * (next - 0.008) + grow + Vector3(0, 0.22 * (row + 1) - 0.012 + 0.012 * ((h >> 6) % 3), 0), c)
			x = next
			i += 1


## The end of a wall where a path goes through.
static func pillar(m: MeshBuilder, at: Vector3, stones := STONES) -> void:
	m.box(at + Vector3(-0.21, -0.3, -0.21), at + Vector3(0.21, 0.74, 0.21), stones[1])
	m.box(at + Vector3(-0.24, 0.74, -0.24), at + Vector3(0.24, 0.82, 0.24), stones[2], true)


# --- things -------------------------------------------------------------------------------------------------

static func coil(m: MeshBuilder, at: Vector3) -> void:
	for k: int in 3:
		for i: int in 8:
			var a := i * TAU / 8.0
			var b := (i + 1) * TAU / 8.0
			var r := 0.22 - 0.015 * k
			var y := 0.03 + k * 0.05
			m.beam(at + Vector3(cos(a) * r, y, sin(a) * r), at + Vector3(cos(b) * r, y, sin(b) * r), 0.05, ROPE if k % 2 else Color("#bd9d62", 0.0))


## Cones in a wicker basket; the origin is the middle of its rim.
static func basket(fill := 1.0) -> MeshBuilder:
	var m := PortMeshes.basket_shape()
	if fill <= 0.0:
		return m
	m.box(Vector3(-0.23, -0.1, -0.15), Vector3(0.23, -0.07 + 0.07 * fill, 0.15), Color("#9fb04a", 0.0))
	for i: int in floori(28 * fill):
		var a := i * 2.4
		var out := sqrt((i + 0.5) / 28.0)
		var at := Vector3(cos(a) * 0.21 * out, -0.07 + 0.09 * fill + 0.09 * (1.0 - out), sin(a) * 0.13 * out)
		m.box(at - Vector3(0.042, 0.04, 0.042), at + Vector3(0.042, 0.05, 0.042), [CONE, CONE_LIGHT, Color("#aebf52", 0.0)][i % 3] as Color)
	return m


## One stilt: a pole on the outside of the leg with a step at the origin and a strap below the knee; side -1 or 1.
static func stilt(side: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(side * 0.12 - 0.035, -STILTS, -0.035), Vector3(side * 0.12 + 0.035, 0.42, 0.035), WOOD, true)
	m.box(Vector3(-0.1, -0.05, -0.1), Vector3(0.1, 0.0, 0.16), CUT_END, true)
	m.beam(Vector3(side * 0.12, -0.3, 0), Vector3(-side * 0.04, -0.05, 0.02), 0.05, WOOD_DARK)
	m.box(Vector3(-0.11, 0.26, -0.1), Vector3(0.11, 0.32, 0.1), Color("#5a3a22", 0.0), true)
	m.box(Vector3(side * 0.12 - 0.045, -STILTS, -0.045), Vector3(side * 0.12 + 0.045, -STILTS + 0.07, 0.045), IRON, true)
	return m.build()


## A long pole with an iron hook at its end; the hands are at the origin, the hook is up.
static func hook() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.022, -0.75, -0.022), Vector3(0.022, 1.45, 0.022), Color("#9a6b3e", 0.0), true)
	m.box(Vector3(-0.03, 1.4, -0.03), Vector3(0.03, 1.56, 0.03), IRON, true)
	m.box(Vector3(-0.022, 1.52, 0.0), Vector3(0.022, 1.57, 0.2), IRON, true)
	m.box(Vector3(-0.022, 1.42, 0.17), Vector3(0.022, 1.54, 0.21), IRON, true)
	return m.build()


## The cut vine over the knees of whoever plucks it.
static func lap() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in 9:
		var at := Vector3(-0.42 + i * 0.105, 0.05 - 0.02 * absi(i - 4) * absf(i - 4.0) * 0.6, 0.03 * (i % 3))
		m.box(at - Vector3(0.07, 0.045, 0.07), at + Vector3(0.07, 0.04, 0.07), LEAF[i % 3], true)
		if i % 2:
			_cone(m, at + Vector3(0, 0.02, 0.1))
	return m.build()
