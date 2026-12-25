class_name CowModels
extends RefCounted
## The barn on a cow pasture after assets/concepts/buildings/livestock_buildings_v01.jpg: posts, boarded walls as high as a
## cow's back, thatch with hay under the gable, on an L as large as the other sheds (PastureModels): 5 × 5 m around its
## middle, the nook towards +x and +z. Also milk cans and what the keeper handles (CitizenMeshes.load_of).

const PASTURE := &"cow_pasture"
const POST := PastureModels.POST
const RAIL := PastureModels.RAIL
const LIGHT := PastureModels.RAIL_LIGHT
const IRON := Color("#6b6f74", 0.0)
const TIN := Color("#a9b2b8", 0.0)
const MILK := Color("#fbf7ea", 0.0)
const PITCH := 1.0
## Height of the beams, of the long wing and of the short one.
const BEAM := 2.0
const LOW_BEAM := 1.72
const BOARDS := 1.12
## Where the walls stand (x, z), for whoever walks around them.
const SOLID: Array[Rect2] = [Rect2(-2.5, -2.5, 5.0, 0.12), Rect2(-2.5, -2.5, 0.12, 5.0), Rect2(2.38, -2.5, 0.12, 2.0), Rect2(-2.5, 2.38, 2.0, 0.12)]
## Cans under the roof.
const CANS := 6


## Metres to the nearest wall from a place in the space of the barn.
static func to_wall(p: Vector2) -> float:
	var near := INF
	for r: Rect2 in SOLID:
		near = minf(near, p.distance_to(p.clamp(r.position, r.end)))
	return near


## progress: 0..1 posts, walls, beams, roof. low: how far the posts go down (m).
static func barn(m: MeshBuilder, low: float, progress: float) -> void:
	PastureModels._straw(m)
	var tall: Array[Vector2] = [Vector2(-2.38, -2.38), Vector2(-0.8, -2.38), Vector2(0.8, -2.38), Vector2(2.38, -2.38), Vector2(2.38, -0.6), Vector2(0.95, -0.6), Vector2(-0.6, -0.6), Vector2(-2.38, -0.6)]
	for p: Vector2 in tall:
		m.box(Vector3(p.x - 0.1, -low, p.y - 0.1), Vector3(p.x + 0.1, BEAM, p.y + 0.1), POST)
	for p: Vector2 in [Vector2(-2.38, 0.9), Vector2(-2.38, 2.38), Vector2(-0.6, 2.38), Vector2(-0.6, 1.0)] as Array[Vector2]:
		m.box(Vector3(p.x - 0.09, -low, p.y - 0.09), Vector3(p.x + 0.09, LOW_BEAM, p.y + 0.09), POST)
	if progress >= 0.35:
		_boards(m, Vector3(-2.44, 0, -2.44), Vector3.RIGHT, 4.88, 3)
		_boards(m, Vector3(-2.44, 0, -2.44), Vector3.BACK, 4.88, 3)
		_boards(m, Vector3(2.44, 0, -2.44), Vector3.BACK, 1.9, 1)
		_boards(m, Vector3(-2.44, 0, 2.44), Vector3.RIGHT, 1.9, 1)
	if progress >= 0.55:
		for z: float in [-2.38, -0.6]:
			m.box(Vector3(-2.55, BEAM - 0.16, z - 0.09), Vector3(2.55, BEAM, z + 0.09), RAIL, true)
		for x: float in [-2.38, 2.38]:
			m.box(Vector3(x - 0.08, BEAM - 0.15, -2.4), Vector3(x + 0.08, BEAM - 0.01, -0.6), RAIL, true)
		for x: float in [-2.38, -0.6]:
			m.box(Vector3(x - 0.08, LOW_BEAM - 0.15, -0.6), Vector3(x + 0.08, LOW_BEAM, 2.5), RAIL, true)
		m.box(Vector3(-2.4, LOW_BEAM - 0.14, 2.3), Vector3(-0.6, LOW_BEAM, 2.46), RAIL, true)
		for s: float in [-1.0, 1.0]:
			m.beam(Vector3(0.95, BEAM - 0.62, -0.6), Vector3(0.95 + s * 0.5, BEAM - 0.1, -0.6), 0.09, LIGHT)
			m.beam(Vector3(-0.6, LOW_BEAM - 0.5, 1.0), Vector3(-0.6, LOW_BEAM - 0.08, 1.0 + s * 0.42), 0.08, LIGHT)
	if progress >= 1.0:
		# no snow falls inside
		for i: int in m.colors.size():
			m.colors[i].a = BuildingModels.INSIDE
	if progress >= 0.7:
		_roof(m, clampf((progress - 0.6) / 0.4, 0.3, 1.0))


## Upright boards between a rail below and one above, with crossed laths.
static func _boards(m: MeshBuilder, from: Vector3, along: Vector3, long: float, crosses: int) -> void:
	var out := (Vector3.ONE - along - Vector3.UP) * 0.03
	var n := roundi(long / 0.26)
	for i: int in n:
		var a := from + along * (long * i / n + 0.008)
		var b := from + along * (long * (i + 1.0) / n - 0.008)
		m.box(a - out + Vector3(0, 0.05, 0), b + out + Vector3(0, BOARDS - 0.05 + 0.03 * (i % 3), 0), WorkshopModels._tint(RAIL, [0.92, 1.04, 0.98, 1.1][i * 3 % 4]), true)
	for y: float in [0.16, BOARDS - 0.2]:
		m.box(from - out * 2.0 + Vector3(0, y, 0), from + along * long + out * 2.0 + Vector3(0, y + 0.11, 0), POST, true)
	for i: int in crosses:
		var a := from + along * (long * i / crosses + 0.12)
		var b := from + along * (long * (i + 1.0) / crosses - 0.12)
		for s: float in [-1.0, 1.0]:
			m.beam(a + out * 2.0 * s + Vector3(0, 0.26, 0), b + out * 2.0 * s + Vector3(0, BOARDS - 0.2, 0), 0.06, LIGHT)


static func _roof(m: MeshBuilder, share: float) -> void:
	var s := WorkshopModels.Look.new()
	s.thatch = true
	s.roof = [PastureModels.STRAW[0], PastureModels.STRAW[1], PastureModels.STRAW[2], PastureModels.STRAW[3]] as Array[Color]
	var one := MeshBuilder.new()
	var half := 1.0 + 0.34
	HouseModels._slopes(one, s, half, BEAM - 0.26, 2.72, 0.0, PITCH, true, share, HouseModels._dice(21, 5), 0.24)
	if share >= 1.0:
		GranaryModels._ropes(one, s, half, BEAM - 0.26 + half * PITCH + 0.08, 2.4, 0.0, 6, true)
	m.append(one, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0, -1.5)))
	# the lower one runs into the slope of the higher one
	var low := MeshBuilder.new()
	HouseModels._slopes(low, s, half, LOW_BEAM - 0.26, 1.85, 0.0, PITCH, true, share, HouseModels._dice(22, 5), 0.24)
	if share >= 1.0:
		GranaryModels._ropes(low, s, half, LOW_BEAM - 0.26 + half * PITCH + 0.08, 1.4, 0.0, 4, true)
	m.append(low, Transform3D(Basis.IDENTITY, Vector3(-1.5, 0, 0.87)))
	for side: float in [-1.0, 1.0]:
		_gable(m, Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * 2.46, BEAM, -1.5)), side > 0.0)
	_gable(m, Transform3D(Basis.IDENTITY, Vector3(-1.5, LOW_BEAM, 2.46)), true)


## Boards under the ridge, looking to +z; hay hangs out of a hatch.
static func _gable(m: MeshBuilder, at: Transform3D, hatch: bool) -> void:
	var one := MeshBuilder.new()
	for i: int in 9:
		var x := -0.99 + i * 0.22
		var high := (1.0 - absf(x + 0.11)) * PITCH
		if high > 0.08 and not (hatch and absf(x + 0.11) < 0.3):
			one.box(Vector3(x, 0, -0.06), Vector3(x + 0.21, high, 0.0), WorkshopModels._tint(RAIL, 0.94 + 0.06 * (i % 3)), true)
	if hatch:
		one.box(Vector3(-0.34, 0.0, -0.3), Vector3(0.34, 0.66, -0.1), HouseModels.HOLE, true)
		one.box(Vector3(-0.3, 0.02, -0.12), Vector3(0.3, 0.34, 0.04), PastureModels.HAY[0], true)
		one.box(Vector3(-0.22, 0.3, -0.12), Vector3(0.2, 0.46, 0.0), PastureModels.HAY[2], true)
		for i: int in 6:
			one.box(Vector3(-0.27 + i * 0.09, -0.14 - 0.06 * (i % 3), 0.02), Vector3(-0.22 + i * 0.09, 0.12, 0.08), PastureModels.HAY[i % 4], true)
		one.box(Vector3(-0.38, 0.64, -0.06), Vector3(0.38, 0.74, 0.05), POST, true)
	one.box(Vector3(-1.0, -0.05, -0.05), Vector3(1.0, 0.05, 0.05), POST, true)
	m.append(one, at)


# --- things -------------------------------------------------------------------------------------------------

static func thing(b: MeshBuilder, what: StringName) -> void:
	match what:
		&"milk":
			_can(b, Vector3(-0.13, -0.2, 0.0))
			_can(b, Vector3(0.14, -0.2, 0.02))
		&"milk_can":
			_can(b, Vector3.ZERO)
		&"milk_stool":
			for k: int in 2:
				var x := 0.19 if k == 0 else 0.13
				b.box(Vector3(-x, 0.33, -0.32 + x), Vector3(x, 0.4, 0.32 - x), LIGHT, true)
			for i: int in 3:
				var a := i * TAU / 3.0 + 0.5
				b.beam(Vector3(cos(a) * 0.19, 0, sin(a) * 0.19), Vector3(cos(a) * 0.09, 0.35, sin(a) * 0.09), 0.05, POST)
		&"milk_pail":
			_staves(b, Vector3.ZERO, 0.15, 0.27)
			b.box(Vector3(-0.1, 0.2, -0.1), Vector3(0.1, 0.225, 0.1), MILK)
			b.box(Vector3(-0.13, 0.2, -0.05), Vector3(0.13, 0.223, 0.05), MILK)
			b.box(Vector3(-0.05, 0.2, -0.13), Vector3(0.05, 0.223, 0.13), MILK)
		&"milk_stream":
			b.box(Vector3(-0.008, -0.008, 0.0), Vector3(0.008, 0.008, 1.0), MILK, true)
		&"milk_drop":
			b.box(Vector3.ONE * -0.014, Vector3.ONE * 0.014, MILK, true)
		&"hay_wisp":
			b.box(Vector3(-0.07, -0.05, -0.22), Vector3(0.07, 0.07, 0.2), PastureModels.HAY[0], true)
			b.box(Vector3(-0.13, -0.02, 0.05), Vector3(0.12, 0.06, 0.34), PastureModels.HAY[2], true)
			for i: int in 7:
				b.box(Vector3(-0.15 + i * 0.045, -0.06 + 0.03 * (i % 3), 0.2), Vector3(-0.13 + i * 0.045, -0.03 + 0.03 * (i % 3), 0.4 + 0.05 * (i % 2)), PastureModels.HAY[i % 4], true)
			b.box(Vector3(-0.08, -0.06, -0.06), Vector3(0.08, 0.08, -0.02), HouseModels.ROPE, true)


## A round pail or tub of staves with two hoops.
static func _staves(b: MeshBuilder, at: Vector3, r: float, high: float) -> void:
	for i: int in 8:
		var one := MeshBuilder.new()
		var w := r * tan(PI / 8.0) + 0.006
		one.box(Vector3(-w, 0, r - 0.03), Vector3(w, high, r), LIGHT if i % 2 else RAIL, true)
		for y: float in [high * 0.2, high * 0.7]:
			one.box(Vector3(-w - 0.004, y, r - 0.005), Vector3(w + 0.004, y + 0.035, r + 0.012), IRON, true)
		b.append(one, Transform3D(Basis(Vector3.UP, i * PI / 4.0), at))
	b.box(at + Vector3(-r * 0.8, 0.01, -r * 0.8), at + Vector3(r * 0.8, 0.03, r * 0.8), POST)


## A wooden can that grows narrower to a tin lid.
static func _can(b: MeshBuilder, at: Vector3) -> void:
	_staves(b, at, 0.125, 0.3)
	b.box(at + Vector3(-0.1, 0.3, -0.1), at + Vector3(0.1, 0.35, 0.1), TIN)
	b.box(at + Vector3(-0.065, 0.35, -0.065), at + Vector3(0.065, 0.41, 0.065), WorkshopModels._tint(TIN, 0.9))
	b.box(at + Vector3(-0.085, 0.41, -0.085), at + Vector3(0.085, 0.445, 0.085), TIN, true)
	for s: float in [-1.0, 1.0]:
		b.box(at + Vector3(minf(s * 0.1, s * 0.15), 0.28, -0.02), at + Vector3(maxf(s * 0.1, s * 0.15), 0.38, 0.02), IRON, true)
