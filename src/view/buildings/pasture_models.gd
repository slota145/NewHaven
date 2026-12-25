class_name PastureModels
extends RefCounted
## What stands on a pasture after assets/concepts/buildings/livestock_buildings_v01.jpg: rail fences with a gate, an open
## shed on an L with a thatched roof and low woven walls, a trough, a hay rack, a haystack and a block of salt; and what
## the shepherd handles (CitizenMeshes.load_of). The shed is 5 × 5 m around its middle, its nook lies towards +x and +z.

const PASTURE := &"sheep_pasture"
const POST := Color("#6d4a2e", 0.0)
const RAIL := Color("#94683f", 0.0)
const RAIL_LIGHT := Color("#a87a4c", 0.0)
const STRAW: Array[Color] = [Color("#dcb556", 0.0), Color("#d0a748", 0.0), Color("#e4c26a", 0.0), Color("#c89c40", 0.0)]
const HAY: Array[Color] = [Color("#c9b85a", 0.0), Color("#bba94c", 0.0), Color("#d6c66e", 0.0), Color("#ae9f48", 0.0)]
const EARTH := Color("#86754a", 0.0)
const HALF := 2.5
## Width of the wings, height of the beams under the roof, how steep it is and how far it reaches over.
const WING := 2.0
const BEAM := 1.75
const PITCH := 0.72
const OVER := 0.3
const FENCE := 1.0
## Sizes of the haystack.
const STACKS := 6


## One metre of fence from a along `along`.
static func fence(m: MeshBuilder, a: Vector3, along: Vector3, seed_: int) -> void:
	var w := (Vector3.ONE - along - Vector3.UP) * 0.035
	m.box(a - Vector3(0.065, 0.3, 0.065), a + Vector3(0.065, FENCE + 0.08 + 0.05 * (seed_ % 3), 0.065), POST)
	for i: int in 3:
		var y := 0.22 + i * 0.3 + 0.02 * ((seed_ + i) % 3 - 1)
		m.box(a - w + Vector3(0, y, 0), a + along + w + Vector3(0, y + 0.09, 0), RAIL if (seed_ + i) % 2 else RAIL_LIGHT, true)


static func gate_post(m: MeshBuilder, a: Vector3) -> void:
	m.box(a - Vector3(0.1, 0.3, 0.1), a + Vector3(0.1, 1.45, 0.1), POST)
	m.box(a + Vector3(-0.13, 1.45, -0.13), a + Vector3(0.13, 1.52, 0.13), RAIL_LIGHT, true)


## The gate, hanging at the origin and reaching to +x.
static func gate() -> ArrayMesh:
	var m := MeshBuilder.new()
	for x: float in [0.1, 0.84]:
		m.box(Vector3(x, 0.12, -0.035), Vector3(x + 0.09, 1.12, 0.035), POST, true)
	for y: float in [0.2, 0.55, 0.9]:
		m.box(Vector3(0.1, y, -0.03), Vector3(0.93, y + 0.11, 0.03), RAIL_LIGHT, true)
	m.beam(Vector3(0.16, 0.25, 0.04), Vector3(0.86, 0.98, 0.04), 0.07, RAIL)
	for y: float in [0.23, 0.93]:
		m.box(Vector3(-0.04, y, -0.05), Vector3(0.3, y + 0.05, 0.05), Color("#4a4744", 0.0), true)
	return m.build()


# --- the shed -----------------------------------------------------------------------------------------------

## Whether the middle of a cell of the 5 × 5 (0..4) is under the roof.
static func under_roof(x: int, z: int) -> bool:
	return x < 2 or z < 2


## progress: 0..1 posts, walls, beams, roof. low: how far the posts go down (m).
static func shed(m: MeshBuilder, low: float, progress: float) -> void:
	var posts: Array[Vector2] = []
	for v: float in [-2.38, 0.0, 2.38]:
		posts.append(Vector2(v, -2.38))
		if v > -2.0:
			posts.append(Vector2(-2.38, v))
	posts.append_array([Vector2(2.38, -0.6), Vector2(0.85, -0.6), Vector2(-0.6, -0.6), Vector2(-0.6, 0.85), Vector2(-0.6, 2.38)] as Array[Vector2])
	for p: Vector2 in posts:
		m.box(Vector3(p.x - 0.08, -low, p.y - 0.08), Vector3(p.x + 0.08, BEAM, p.y + 0.08), POST)
	_straw(m)
	if progress >= 0.4:
		# woven walls outside, not up to the roof: the wind goes through and the sheep look out
		for i: int in 5:
			GardenModels.fence(m, Vector3(-2.5 + i, 0.02, -2.42), Vector3.RIGHT, i % 2 == 0, 0.85)
			GardenModels.fence(m, Vector3(-2.42, 0.02, -2.5 + i), Vector3.BACK, i % 2 == 0, 0.85)
		for i: int in 2:
			GardenModels.fence(m, Vector3(2.42, 0.02, -2.5 + i), Vector3.BACK, i % 2 == 0, 0.85)
			GardenModels.fence(m, Vector3(-2.5 + i, 0.02, 2.42), Vector3.RIGHT, i % 2 == 0, 0.85)
	if progress >= 0.55:
		for v: float in [-2.38, -0.6]:
			m.box(Vector3(maxf(v, -2.5), BEAM - 0.14, v - 0.08), Vector3(2.5, BEAM, v + 0.08), RAIL, true)
			m.box(Vector3(v - 0.08, BEAM - 0.14, maxf(v, -2.5)), Vector3(v + 0.08, BEAM, 2.5), RAIL, true)
		for p: Vector2 in [Vector2(0.85, -0.6), Vector2(-0.6, 0.85)]:
			var way := Vector3(0.45, 0, 0) if p.y < 0.0 else Vector3(0, 0, 0.45)
			for s: float in [-1.0, 1.0]:
				m.beam(Vector3(p.x, BEAM - 0.55, p.y), Vector3(p.x, BEAM - 0.08, p.y) + way * s, 0.08, RAIL_LIGHT)
	if progress >= 1.0:
		# no snow falls inside
		for i: int in m.colors.size():
			m.colors[i].a = BuildingModels.INSIDE
	if progress >= 0.7:
		_thatch(m, clampf((progress - 0.6) / 0.4, 0.0, 1.0))


static func _straw(m: MeshBuilder) -> void:
	var rng := HouseModels._dice(5, 91)
	m.box(Vector3(-2.4, 0.0, -2.4), Vector3(2.4, 0.05, -0.55), STRAW[1])
	m.box(Vector3(-2.4, 0.0, -0.55), Vector3(-0.55, 0.05, 2.4), STRAW[1])
	for i: int in 46:
		var a := Vector2(rng.randf_range(-2.3, 2.1), rng.randf_range(-2.3, -0.5))
		if i % 2:
			a = Vector2(a.y, a.x)
		var s := Vector2(rng.randf_range(0.12, 0.4), rng.randf_range(0.08, 0.2))
		m.box(Vector3(a.x, 0.04, a.y), Vector3(a.x + s.x, 0.065 + 0.03 * rng.randf(), a.y + s.y), STRAW[i % 4])


## Rows of straw from the outer eaves over the ridge to the inner ones, meeting in the corner.
static func _thatch(m: MeshBuilder, share: float) -> void:
	const STEP := 0.2
	var rng := HouseModels._dice(9, 17)
	var rows := roundi((WING + OVER * 2.0) / STEP)
	var end := HALF + 0.25
	for i: int in rows:
		var d := -OVER + i * STEP
		var out := minf(d + STEP * 0.5, WING - d - STEP * 0.5)
		if (out + OVER) / (WING * 0.5 + OVER) > share and share < 1.0:
			continue
		var y := BEAM + 0.1 + out * PITCH
		var from := -HALF + d
		var at := from
		while at < end - 0.01:
			var long := minf(rng.randf_range(0.35, 0.8), end - at)
			if end - at - long < 0.25:
				long = end - at
			var c := STRAW[rng.randi() % 4]
			var up := 0.03 * rng.randf()
			m.box(Vector3(at, y - 0.16, from), Vector3(at + long, y + 0.1 + up, from + STEP), c, true, 0.86)
			c = STRAW[rng.randi() % 4]
			m.box(Vector3(from, y - 0.16, at), Vector3(from + STEP, y + 0.1 + up, at + long), c, true, 0.86)
			at += long
		if d > 0.0 and d < WING - STEP * 0.5:
			# the gables
			for flip: bool in [false, true]:
				var lo := Vector3(HALF - 0.12, BEAM, from)
				var hi := Vector3(HALF - 0.02, y - 0.1, from + STEP)
				if flip:
					lo = Vector3(from, BEAM, HALF - 0.12)
					hi = Vector3(from + STEP, y - 0.1, HALF - 0.02)
				if hi.y > lo.y:
					m.box(lo, hi, RAIL if i % 2 else RAIL_LIGHT, true)
	if share < 1.0:
		return
	# crossed sticks hold the ridge
	var top := BEAM + 0.1 + WING * 0.5 * PITCH
	var ridge := -HALF + WING * 0.5
	for i: int in 5:
		var along := ridge + 0.55 + i * 0.72
		for s: float in [-1.0, 1.0]:
			m.beam(Vector3(along - 0.12, top + 0.26, ridge + s * 0.1), Vector3(along + 0.05, top - 0.02, ridge - s * 0.38), 0.05, POST)
			m.beam(Vector3(ridge + s * 0.1, top + 0.26, along - 0.12), Vector3(ridge - s * 0.38, top - 0.02, along + 0.05), 0.05, POST)


# --- things on the grass ------------------------------------------------------------------------------------

## Water in a wooden trough, along x.
static func trough(m: MeshBuilder, at: Transform3D) -> void:
	var one := MeshBuilder.new()
	for x: float in [-0.6, 0.48]:
		one.box(Vector3(x, 0, -0.24), Vector3(x + 0.12, 0.2, 0.24), POST)
	one.box(Vector3(-0.8, 0.16, -0.27), Vector3(0.8, 0.24, 0.27), RAIL, true)
	for z: float in [-0.29, 0.22]:
		one.box(Vector3(-0.8, 0.2, z), Vector3(0.8, 0.5, z + 0.07), RAIL_LIGHT, true)
	for x: float in [-0.84, 0.76]:
		one.box(Vector3(x, 0.18, -0.29), Vector3(x + 0.08, 0.52, 0.29), RAIL, true)
	one.box(Vector3(-0.76, 0.24, -0.22), Vector3(0.76, 0.42, 0.22), Color("#5fa3c4", 0.0))
	one.box(Vector3(-0.5, 0.42, -0.1), Vector3(-0.1, 0.425, -0.05), Color("#a9d8e8", 0.0))
	one.box(Vector3(0.15, 0.42, 0.06), Vector3(0.5, 0.425, 0.11), Color("#a9d8e8", 0.0))
	m.append(one, at)


## A rack on crossed legs; the hay in it is a thing of its own.
static func rack(m: MeshBuilder, at: Transform3D) -> void:
	var one := MeshBuilder.new()
	for x: float in [-0.62, 0.62]:
		for s: float in [-1.0, 1.0]:
			one.beam(Vector3(x, 0, s * 0.34), Vector3(x, 1.05, -s * 0.42), 0.08, POST)
	for s: float in [-1.0, 1.0]:
		one.beam(Vector3(-0.75, 1.0, s * 0.4), Vector3(0.75, 1.0, s * 0.4), 0.08, RAIL)
		for i: int in 6:
			var x := -0.55 + i * 0.22
			one.beam(Vector3(x, 0.52, s * 0.04), Vector3(x, 1.0, s * 0.39), 0.045, RAIL_LIGHT)
	one.beam(Vector3(-0.7, 0.5, 0), Vector3(0.7, 0.5, 0), 0.08, RAIL)
	m.append(one, at)


static func rack_hay(m: MeshBuilder) -> void:
	for i: int in 3:
		m.box(Vector3(-0.62, 0.55 + i * 0.16, -0.08 - i * 0.11), Vector3(0.62, 0.72 + i * 0.16, 0.08 + i * 0.11), HAY[i], true)
	var rng := HouseModels._dice(2, 40)
	for i: int in 12:
		var x := rng.randf_range(-0.6, 0.45)
		var z := rng.randf_range(-0.3, 0.2)
		m.box(Vector3(x, 1.0, z), Vector3(x + 0.2, 1.06 + 0.07 * rng.randf(), z + 0.13), HAY[i % 4])


static func salt(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.16, 0, -0.16), at + Vector3(0.16, 0.34, 0.16), POST)
	m.box(at + Vector3(-0.11, 0.34, -0.11), at + Vector3(0.11, 0.54, 0.11), Color("#f3e9e4", 0.0))


## A round stack around a pole, larger with every size (1..STACKS).
static func stack(size: int) -> ArrayMesh:
	var m := MeshBuilder.new()
	var k := lerpf(0.45, 1.0, float(size) / STACKS)
	var rng := HouseModels._dice(size, 7)
	var y := 0.0
	const WIDTHS: Array[float] = [0.72, 0.86, 0.9, 0.84, 0.72, 0.56, 0.38, 0.18]
	for i: int in WIDTHS.size():
		var r := WIDTHS[i] * lerpf(0.6, 1.0, k) if size > 1 else WIDTHS[i] * 0.7
		var high := 0.27 * k
		for t: int in 3:
			var one := MeshBuilder.new()
			one.box(Vector3(-r, 0, -r * 0.55), Vector3(r, high, r * 0.55), HAY[rng.randi() % 4], true)
			m.append(one, Transform3D(Basis(Vector3.UP, t * PI / 3.0 + 0.2 * i), Vector3(0, y, 0)))
		y += high
	m.box(Vector3(-0.035, 0, -0.035), Vector3(0.035, y + 0.3, 0.035), POST)
	return m.build()


# --- in the hands -------------------------------------------------------------------------------------------

static func thing(b: MeshBuilder, what: StringName) -> void:
	const WOOL := Color("#e2d3ae", 0.0)
	const SHADE := Color("#c9b88e", 0.0)
	match what:
		&"wool":
			# a bale tied with string
			b.box(Vector3(-0.27, -0.17, -0.18), Vector3(0.27, 0.17, 0.18), WOOL, true)
			b.box(Vector3(-0.22, -0.2, -0.22), Vector3(0.22, 0.21, 0.22), WOOL, true)
			for x: float in [-0.14, 0.1]:
				b.box(Vector3(x, -0.21, -0.23), Vector3(x + 0.035, 0.22, 0.23), Color("#a87a4c", 0.0), true)
			for at: Vector3 in [Vector3(-0.24, 0.05, 0.18), Vector3(0.16, -0.08, 0.2), Vector3(-0.02, 0.2, 0.02)]:
				b.box(at, at + Vector3(0.09, 0.05, 0.06), SHADE, true)
		&"wool_heap":
			for r: Array in [[Vector3(0, 0, 0), 0.42, 0.14], [Vector3(-0.1, 0.1, 0.05), 0.3, 0.13], [Vector3(0.12, 0.12, -0.05), 0.22, 0.13]]:
				var at: Vector3 = r[0]
				var w: float = r[1]
				b.box(at + Vector3(-w, 0, -w * 0.7), at + Vector3(w, r[2], w * 0.7), WOOL, true)
				b.box(at + Vector3(-w * 0.75, 0, -w * 0.95), at + Vector3(w * 0.75, float(r[2]) * 0.9, w * 0.95), SHADE, true)
		&"wool_tuft":
			b.box(Vector3(-0.05, -0.03, -0.04), Vector3(0.05, 0.03, 0.04), WOOL, true)
		&"hay_load":
			b.box(Vector3(-0.3, -0.08, -0.22), Vector3(0.3, 0.1, 0.22), HAY[0], true)
			b.box(Vector3(-0.2, 0.08, -0.15), Vector3(0.22, 0.22, 0.17), HAY[2], true)
			b.box(Vector3(-0.36, -0.04, -0.1), Vector3(0.34, 0.04, 0.12), HAY[1], true)
		&"rack_hay":
			rack_hay(b)
		&"dung":
			b.box(Vector3(-0.025, -0.02, -0.025), Vector3(0.025, 0.02, 0.025), Color("#5b4027", 0.0), true)
		&"heap_dung":
			b.box(Vector3(-0.2, 0.02, -0.15), Vector3(0.2, 0.13, 0.15), Color("#5b4027", 0.0), true)
			b.box(Vector3(-0.12, 0.13, -0.09), Vector3(0.13, 0.2, 0.1), Color("#6b4d30", 0.0), true)
			b.box(Vector3(-0.05, 0.19, 0.0), Vector3(0.12, 0.215, 0.02), HAY[0], true)
