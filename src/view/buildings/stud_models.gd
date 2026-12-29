class_name StudModels
extends RefCounted
## The stable of a stud after assets/concepts/buildings/stable_v01.jpg: fieldstone below, timber and ochre plaster above, a
## steep thatched roof with hay under the gables and a hoist, on an L around a cobbled yard with a stone trough. It is 8 × 8 m
## around its middle, the yard lies towards +x and +z. Two doors open to the yard from each wing; the lower halves are leaves
## of their own (StudNode). Also what the groom handles (CitizenMeshes.load_of) and the harness of a second horse.

const STUD := &"stud"
const HALF := 4.0
## Where the wings end and the yard begins.
const YARD := -0.8
const STONE := 0.75
const BEAM := 2.4
const PITCH := 1.0
const OVER := 0.34
## Middles of the doors along each wing, and half their width.
const DOORS: Array[float] = [0.5, 2.5]
const DOOR := 0.65
const LEAF := 1.12
const TALL := 2.08
const THICK := 0.16
const TIMBER := Color("#5f4027", 0.0)
const OCHRE := Color("#e9cf97", 0.0)
const BLUE := Color("#2f4f8f", 0.0)
const GOLD := Color("#d9a63a", 0.0)
const HARNESS := Color("#4a2f1e", 0.0)
const TROUGH := Vector3(2.5, 0.0, 3.4)
## Walls (x, z), for whoever walks around them.
const SOLID: Array[Rect2] = [Rect2(-4, -4, 8, THICK), Rect2(-4, -4, THICK, 8), Rect2(4 - THICK, -4, THICK, 3.2), Rect2(-4, 4 - THICK, 3.2, THICK),
	Rect2(-0.8, -0.88, 0.65, THICK), Rect2(1.15, -0.88, 0.7, THICK), Rect2(3.15, -0.88, 0.85, THICK),
	Rect2(-0.88, -0.8, THICK, 0.65), Rect2(-0.88, 1.15, THICK, 0.7), Rect2(-0.88, 3.15, THICK, 0.85)]


static func to_wall(p: Vector2) -> float:
	var near := INF
	for r: Rect2 in SOLID:
		near = minf(near, p.distance_to(p.clamp(r.position, r.end)))
	return near


## progress: 0..1 yard and stones, posts, walls, beams, roof. low: how far down the stones go (m).
static func stable(m: MeshBuilder, low: float, progress: float) -> void:
	_yard(m, low)
	var one := MeshBuilder.new()
	for r: Rect2 in SOLID:
		_stone_wall(one, r, low)
	if progress >= 0.3:
		_posts(one)
	if progress >= 0.45:
		_plaster(one)
	if progress >= 0.6:
		_beams(one)
	if progress >= 1.0:
		# no snow falls inside
		for i: int in one.colors.size():
			one.colors[i].a = BuildingModels.INSIDE
		_furnish(one)
	m.append(one, Transform3D.IDENTITY)
	if progress >= 0.7:
		_roof(m, clampf((progress - 0.6) / 0.4, 0.3, 1.0))


static func _yard(m: MeshBuilder, low: float) -> void:
	var rng := HouseModels._dice(8, 12)
	m.box(Vector3(-HALF + 0.1, -low, -HALF + 0.1), Vector3(HALF - 0.1, 0.03, YARD), PastureModels.STRAW[1])
	m.box(Vector3(-HALF + 0.1, -low, YARD), Vector3(YARD, 0.03, HALF - 0.1), PastureModels.STRAW[1])
	for i: int in 70:
		var a := Vector2(rng.randf_range(-3.7, 3.3), rng.randf_range(-3.7, -1.3))
		if i % 2:
			a = Vector2(a.y, a.x)
		var s := Vector2(rng.randf_range(0.14, 0.45), rng.randf_range(0.08, 0.2))
		m.box(Vector3(a.x, 0.03, a.y), Vector3(a.x + s.x, 0.05 + 0.03 * rng.randf(), a.y + s.y), PastureModels.STRAW[i % 4])
	m.box(Vector3(YARD, -low, YARD), Vector3(HALF - 0.15, 0.0, HALF - 0.15), HouseModels.STONES[2])
	m.level(Vector2(YARD, YARD), Vector2(HALF - 0.15, HALF - 0.15), 0.004, HouseModels.EARTH)
	var z := YARD
	var row := 0
	while z < HALF - 0.3:
		var x := YARD + 0.2 * (row % 2)
		while x < HALF - 0.2:
			var w := minf(rng.randf_range(0.34, 0.62), HALF - 0.17 - x)
			# the edge of the yard is frayed
			if w > 0.15 and rng.randf() < (0.96 if x < 3.2 and z < 3.2 else 0.72):
				m.box(Vector3(x + 0.025, 0.0, z + 0.02), Vector3(x + w - 0.025, 0.028 + 0.014 * rng.randf(), z + 0.38), WorkshopModels._tint(HouseModels.STONES[rng.randi() % 4], rng.randf_range(1.0, 1.15)))
			x += w
		z += 0.4
		row += 1


static func _stone_wall(m: MeshBuilder, r: Rect2, low: float) -> void:
	var rng := HouseModels._dice(roundi(r.position.x * 10.0) + 60, roundi(r.position.y * 10.0) + 60)
	var out := r.grow(0.04)
	m.box(Vector3(out.position.x, -low, out.position.y), Vector3(out.end.x, STONE, out.end.y), HouseModels.STONES[1])
	for side: int in 4:
		var f := HouseModels.Face.new(out, side)
		if f.half > 0.3:
			HouseModels._stones(m, f, f.half, 0.0, STONE, 0.012, 0.25, rng)
	m.box(Vector3(out.position.x - 0.02, STONE, out.position.y - 0.02), Vector3(out.end.x + 0.02, STONE + 0.07, out.end.y + 0.02), TIMBER, true)


static func _post(m: MeshBuilder, x: float, z: float, y := STONE) -> void:
	m.box(Vector3(x - 0.1, y, z - 0.1), Vector3(x + 0.1, BEAM, z + 0.1), TIMBER)


static func _posts(m: MeshBuilder) -> void:
	for i: int in 6:
		var v := lerpf(-3.92, 3.92, i / 5.0)
		_post(m, v, -3.92)
		if i:
			_post(m, -3.92, v)
	for v: float in [-2.4, -0.8]:
		_post(m, 3.92, v)
		_post(m, v, 3.92)
	# on both sides of every door, down to the ground
	for d: float in DOORS:
		for s: float in [-1.0, 1.0]:
			var at := d + s * (DOOR + 0.07)
			_post(m, at, YARD, 0.0)
			_post(m, YARD, at, 0.0)


static func _panel(m: MeshBuilder, r: Rect2, y0: float, y1: float) -> void:
	var c := r.grow(-0.02)
	m.box(Vector3(c.position.x, y0, c.position.y), Vector3(c.end.x, y1, c.end.y), OCHRE)


static func _plaster(m: MeshBuilder) -> void:
	for r: Rect2 in SOLID:
		_panel(m, r, STONE, BEAM)
	# over the doors
	for d: float in DOORS:
		for flip: bool in [false, true]:
			var one := MeshBuilder.new()
			one.box(Vector3(d - DOOR, TALL, YARD - 0.06), Vector3(d + DOOR, BEAM, YARD + 0.06), OCHRE)
			one.box(Vector3(d - DOOR, TALL - 0.02, YARD - 0.1), Vector3(d + DOOR, TALL + 0.12, YARD + 0.1), TIMBER, true)
			for s: float in [-1.0, 1.0]:
				one.beam(Vector3(d + s * DOOR, TALL - 0.38, YARD), Vector3(d + s * (DOOR - 0.36), TALL, YARD), 0.13, TIMBER)
			m.append(one, _across() if flip else Transform3D.IDENTITY)
	# rails, slanting timbers and small windows outside
	for side: int in [1, 3]:
		var f := HouseModels.Face.new(Rect2(-HALF, -HALF, 8, 8), side)
		HouseModels._plate(m, f, -HALF, HALF, 1.56, 1.68, 0.0, 0.05, TIMBER)
		for i: int in 5:
			var u := lerpf(-3.13, 3.13, i / 4.0)
			if i % 2:
				_little_window(m, f, u, 1.08 + 0.72)
			else:
				var way := 1.0 if i < 2 else -1.0
				_slant(m, f, u - way * 0.6, STONE + 0.08, u + way * 0.6, 1.58)
	for end: int in [0, 2]:
		var r := Rect2(-HALF, -HALF, 8, 3.2) if end == 0 else Rect2(-HALF, -HALF, 3.2, 8)
		var f := HouseModels.Face.new(r, end)
		HouseModels._plate(m, f, -f.half, f.half, 1.56, 1.68, 0.0, 0.05, TIMBER)
		_little_window(m, f, 0.0, 1.0)
		_slant(m, f, -1.45, 1.6, -0.6, STONE + 0.08)
		_slant(m, f, 1.45, 1.6, 0.6, STONE + 0.08)


## Swaps the wings: x and z of what was made for the long one.
static func _across() -> Transform3D:
	return Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3.ZERO)


static func _slant(m: MeshBuilder, f: HouseModels.Face, u0: float, y0: float, u1: float, y1: float) -> void:
	m.beam(f.at(u0, y0, 0.02), f.at(u1, y1, 0.02), 0.11, TIMBER)


static func _little_window(m: MeshBuilder, f: HouseModels.Face, u: float, y: float) -> void:
	HouseModels._flat(m, f, u - 0.24, u + 0.24, y, y + 0.44, 0.03, HouseModels.PANE)
	for s: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, u + s * 0.27 - 0.04, u + s * 0.27 + 0.04, y - 0.04, y + 0.48, 0.0, 0.08, TIMBER)
	for v: float in [y - 0.06, y + 0.44]:
		HouseModels._plate(m, f, u - 0.33, u + 0.33, v, v + 0.08, 0.0, 0.09, TIMBER)
	HouseModels._plate(m, f, u - 0.02, u + 0.02, y, y + 0.44, 0.0, 0.06, TIMBER)


static func _beams(m: MeshBuilder) -> void:
	for flip: bool in [false, true]:
		var one := MeshBuilder.new()
		for z: float in [-3.92, YARD]:
			one.box(Vector3(-4.06, BEAM - 0.02, z - 0.11), Vector3(4.06, BEAM + 0.16, z + 0.11), TIMBER, true)
		for i: int in 5:
			var x := lerpf(-2.4, 3.92, i / 4.0)
			one.box(Vector3(x - 0.08, BEAM, -3.9), Vector3(x + 0.08, BEAM + 0.14, YARD), TIMBER, true)
		m.append(one, _across() if flip else Transform3D.IDENTITY)


## Between the stalls, along the walls and on the beams.
static func _furnish(m: MeshBuilder) -> void:
	var wood := PastureModels.RAIL
	for flip: bool in [false, true]:
		var one := MeshBuilder.new()
		one.box(Vector3(1.46, 0.0, -3.8), Vector3(1.54, 1.15, -2.3), wood, true)
		one.box(Vector3(1.42, 0.0, -2.38), Vector3(1.58, 1.35, -2.22), TIMBER, true)
		# hay in a manger at the back of each stall
		for x: float in DOORS:
			one.box(Vector3(x - 0.5, 0.75, -3.8), Vector3(x + 0.5, 0.95, -3.5), wood, true)
			one.box(Vector3(x - 0.42, 0.9, -3.78), Vector3(x + 0.4, 1.12, -3.52), PastureModels.HAY[roundi(x) % 4], true)
		# the loft
		for i: int in 5:
			one.box(Vector3(-0.6 + i * 0.9, BEAM + 0.14, -3.4), Vector3(0.2 + i * 0.9, BEAM + 0.75 + 0.12 * (i % 3), -1.4), PastureModels.HAY[(i + int(flip)) % 4], true)
		m.append(one, _across() if flip else Transform3D.IDENTITY)
	# by the doors: a horseshoe for luck, a collar and a bridle on pegs, a bucket, a broom
	_shoe(m, Transform3D(Basis.IDENTITY, Vector3(1.5, 1.62, YARD + 0.1)))
	collar(m, Transform3D(Basis(Vector3.RIGHT, 0.06).scaled(Vector3.ONE * 0.7), Vector3(3.58, 1.5, YARD + 0.18)))
	var bridle := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(YARD + 0.1, 1.5, 1.5))
	for i: int in 2:
		m.beam(bridle * Vector3(-0.12 + 0.24 * i, 0.3, 0.02), bridle * Vector3(-0.08 + 0.16 * i, -0.3, 0.05), 0.03, HARNESS)
	m.beam(bridle * Vector3(-0.12, 0.26, 0.03), bridle * Vector3(0.12, 0.26, 0.03), 0.035, HARNESS)
	m.beam(bridle * Vector3(-0.09, -0.12, 0.05), bridle * Vector3(0.09, -0.12, 0.05), 0.035, HARNESS)
	CowModels._staves(m, Vector3(1.5, 0.04, YARD + 0.38), 0.16, 0.3)
	m.beam(Vector3(YARD + 0.2, 0.04, 3.5), Vector3(YARD + 0.12, 1.35, 3.62), 0.045, PastureModels.RAIL_LIGHT)
	m.box(Vector3(YARD + 0.1, 0.03, 3.36), Vector3(YARD + 0.32, 0.3, 3.6), PastureModels.STRAW[3], true)


static func _look() -> WorkshopModels.Look:
	var s := WorkshopModels.Look.new()
	s.thatch = true
	s.roof = [PastureModels.STRAW[0], PastureModels.STRAW[1], PastureModels.STRAW[2], PastureModels.STRAW[3]] as Array[Color]
	return s


static func _roof(m: MeshBuilder, share: float) -> void:
	var s := _look()
	var half := (YARD + HALF) * 0.5 + OVER
	var low := BEAM - 0.2
	var middle := (YARD - HALF) * 0.5
	var one := MeshBuilder.new()
	HouseModels._slopes(one, s, half, low, 4.28, 0.0, PITCH, true, share, HouseModels._dice(31, 5), 0.24)
	if share >= 1.0:
		GranaryModels._ropes(one, s, half, low + half * PITCH + 0.08, 3.9, 0.0, 9, true)
	m.append(one, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0, middle)))
	# the other wing begins under the ridge of the first
	var wing := MeshBuilder.new()
	var long := (4.28 - middle) * 0.5
	HouseModels._slopes(wing, s, half, low, long, 0.0, PITCH, true, share, HouseModels._dice(32, 5), 0.24)
	if share >= 1.0:
		GranaryModels._ropes(wing, s, half, low + half * PITCH + 0.08, long - 0.4, 0.0, 7, true)
	m.append(wing, Transform3D(Basis.IDENTITY, Vector3(middle, 0, middle + long)))
	_gable(m, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(HALF - 0.04, BEAM + 0.1, middle)), false)
	_gable(m, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-HALF + 0.04, BEAM + 0.1, middle)), false)
	_gable(m, Transform3D(Basis.IDENTITY, Vector3(middle, BEAM + 0.1, HALF - 0.04)), true)
	if share >= 1.0:
		_dormer(m, Vector3(1.5, BEAM + 0.3, YARD - 0.15), Basis.IDENTITY)
		_dormer(m, Vector3(YARD - 0.15, BEAM + 0.3, 1.7), Basis(Vector3.UP, PI * 0.5))


## Plaster and timber under the ridge, looking to +z; the front one has the hatch of the hay loft and the hoist.
static func _gable(m: MeshBuilder, at: Transform3D, hoist: bool) -> void:
	var one := MeshBuilder.new()
	const WIDE := 1.6
	for i: int in 7:
		var y := i * 0.24
		var w := WIDE + 0.1 - (i + 0.5) * 0.24 / PITCH
		if w > 0.06:
			one.box(Vector3(-w, y, -0.12), Vector3(w, y + 0.24, 0.0), OCHRE)
	one.box(Vector3(-WIDE - 0.05, -0.06, -0.14), Vector3(WIDE + 0.05, 0.1, 0.06), TIMBER, true)
	for s: float in [-1.0, 1.0]:
		one.beam(Vector3(s * WIDE, 0.05, 0.02), Vector3(0, WIDE * PITCH + 0.02, 0.02), 0.13, TIMBER)
		one.beam(Vector3(s * 0.62, 0.05, 0.02), Vector3(s * 0.62, 0.92, 0.02), 0.1, TIMBER)
	one.box(Vector3(-0.68, 0.88, -0.02), Vector3(0.68, 0.99, 0.07), TIMBER, true)
	if hoist:
		one.box(Vector3(-0.44, 0.1, -0.05), Vector3(0.44, 0.88, 0.02), HouseModels.HOLE, true)
		one.box(Vector3(-0.4, 0.1, -0.04), Vector3(0.38, 0.46, 0.1), PastureModels.HAY[0], true)
		one.box(Vector3(-0.28, 0.42, -0.03), Vector3(0.24, 0.6, 0.06), PastureModels.HAY[2], true)
		for i: int in 8:
			one.box(Vector3(-0.38 + i * 0.09, -0.12 - 0.07 * (i % 3), 0.08), Vector3(-0.33 + i * 0.09, 0.16, 0.13), PastureModels.HAY[i % 4], true)
		# a beam with a wheel, a rope and a bale
		one.box(Vector3(-0.07, 1.2, -0.1), Vector3(0.07, 1.34, 0.95), TIMBER, true)
		one.box(Vector3(-0.04, 1.04, 0.74), Vector3(0.04, 1.24, 0.9), HouseModels.IRON, true)
		one.beam(Vector3(0, 1.1, 0.82), Vector3(0, -0.2, 0.82), 0.035, HouseModels.ROPE)
		one.box(Vector3(-0.3, -0.62, 0.62), Vector3(0.3, -0.24, 1.02), PastureModels.HAY[1], true)
		for x: float in [-0.17, 0.13]:
			one.box(Vector3(x, -0.63, 0.61), Vector3(x + 0.04, -0.23, 1.03), HouseModels.ROPE, true)
	else:
		_little_window(one, HouseModels.Face.new(Rect2(-1, -1, 2, 1.0), 2), 0.0, 0.3)
	m.append(one, at)


## A small gable on the slope over the yard.
static func _dormer(m: MeshBuilder, at: Vector3, turn: Basis) -> void:
	var one := MeshBuilder.new()
	one.box(Vector3(-0.42, 0.0, -0.9), Vector3(0.42, 0.62, 0.0), OCHRE)
	for s: float in [-1.0, 1.0]:
		one.box(Vector3(s * 0.42 - 0.05, 0.0, -0.06), Vector3(s * 0.42 + 0.05, 0.64, 0.05), TIMBER, true)
	one.box(Vector3(-0.3, 0.1, -0.02), Vector3(0.3, 0.6, 0.02), HouseModels.HOLE, true)
	one.box(Vector3(-0.26, 0.1, -0.02), Vector3(0.24, 0.32, 0.08), PastureModels.HAY[2], true)
	HouseModels._slopes(one, _look(), 0.66, 0.5, 0.75, -0.6, 0.9, true, 1.0, HouseModels._dice(33, 2), 0.2)
	m.append(one, Transform3D(turn, at))


## The lower half of a door, from its hinge at the origin along +x.
static func leaf() -> ArrayMesh:
	var m := MeshBuilder.new()
	const W := DOOR * 2.0 - 0.08
	for i: int in 5:
		m.box(Vector3(i * W / 5.0 + 0.008, 0.08, -0.03), Vector3((i + 1) * W / 5.0 - 0.008, LEAF + 0.02 * (i % 2), 0.03), WorkshopModels._tint(PastureModels.RAIL_LIGHT, 0.94 + 0.05 * (i % 3)), true)
	for y: float in [0.18, LEAF - 0.2]:
		m.box(Vector3(0, y, -0.055), Vector3(W, y + 0.12, 0.055), TIMBER, true)
	m.beam(Vector3(0.08, 0.26, 0.04), Vector3(W - 0.08, LEAF - 0.16, 0.04), 0.08, TIMBER)
	for y: float in [0.21, LEAF - 0.17]:
		m.box(Vector3(-0.04, y, -0.065), Vector3(0.4, y + 0.055, 0.065), HouseModels.IRON, true)
	return m.build()


## A stone trough with water, along x.
static func trough(m: MeshBuilder, at: Transform3D) -> void:
	var one := MeshBuilder.new()
	one.box(Vector3(-0.95, 0, -0.38), Vector3(0.95, 0.5, 0.38), HouseModels.STONES[1], true)
	var rng := HouseModels._dice(4, 9)
	for side: int in 4:
		var f := HouseModels.Face.new(Rect2(-0.95, -0.38, 1.9, 0.76), side)
		HouseModels._stones(one, f, f.half, 0.0, 0.5, 0.01, 0.25, rng)
	for r: Array in [[-0.98, -0.41, 0.98, -0.27], [-0.98, 0.27, 0.98, 0.41], [-0.98, -0.41, -0.82, 0.41], [0.82, -0.41, 0.98, 0.41]]:
		one.box(Vector3(r[0], 0.48, r[1]), Vector3(r[2], 0.6, r[3]), HouseModels.STONES[3], true)
	one.level(Vector2(-0.84, -0.29), Vector2(0.84, 0.29), 0.53, Color("#5fa3c4", 0.0))
	for g: Array in [[-0.6, -0.12, 0.35], [0.1, 0.08, 0.42], [-0.3, 0.16, 0.2]]:
		one.level(Vector2(g[0], g[1]), Vector2(float(g[0]) + float(g[2]), float(g[1]) + 0.045), 0.534, Color("#a9d8e8", 0.0))
	m.append(one, at)


## A post to scratch oneself on.
static func scratcher(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.11, -0.2, -0.11), at + Vector3(0.11, 1.5, 0.11), TIMBER, true)
	m.box(at + Vector3(-0.13, 0.75, -0.13), at + Vector3(0.13, 1.2, 0.13), PastureModels.RAIL_LIGHT, true)
	m.box(at + Vector3(-0.4, 1.22, -0.06), at + Vector3(0.4, 1.34, 0.06), TIMBER, true)


static func _shoe(m: MeshBuilder, at: Transform3D) -> void:
	var iron := Color("#9aa0a6", 0.0)
	var last := Vector3.ZERO
	for i: int in 8:
		var a := lerpf(-0.75, PI + 0.75, i / 7.0)
		var p := Vector3(cos(a) * 0.11, -sin(a) * 0.13, 0.0)
		if i:
			m.beam(at * last, at * p, 0.045, iron)
		last = p


## A padded collar, looking to +z, its middle at the origin.
static func collar(m: MeshBuilder, at: Transform3D) -> void:
	var one := MeshBuilder.new()
	var last := Vector3.ZERO
	for i: int in 11:
		var a := i * TAU / 10.0
		var p := Vector3(sin(a) * 0.3, -cos(a) * 0.46 + 0.04 * cos(a * 2.0), 0.0)
		if i:
			one.beam(last, p, 0.15, HARNESS)
			one.beam(last * 1.12 + Vector3(0, 0, 0.05), p * 1.12 + Vector3(0, 0, 0.05), 0.05, HouseModels.WOOD_LIGHT)
		last = p
	for s: float in [-1.0, 1.0]:
		one.box(Vector3(s * 0.1 - 0.035, 0.42, -0.02), Vector3(s * 0.1 + 0.035, 0.64, 0.05), Color("#9aa0a6", 0.0), true)
	m.append(one, at)


# --- things -------------------------------------------------------------------------------------------------

static func thing(b: MeshBuilder, what: StringName) -> void:
	match what:
		&"horse":
			# stands on the ground, with a halter; the picture of the good, and on a quay
			var body := AnimalMeshes.mesh(AnimalMeshes.Model.HORSE_BROWN)
			var a := body.surface_get_arrays(0)
			var from := b.vertices.size()
			b.vertices.append_array(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			b.normals.append_array(a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
			for c: Color in a[Mesh.ARRAY_COLOR] as PackedColorArray:
				b.colors.append(Color(c, 0.0))
			for i: int in a[Mesh.ARRAY_INDEX] as PackedInt32Array:
				b.indices.append(from + i)
			b.box(Vector3(-0.15, 1.5, 1.12), Vector3(0.15, 1.8, 1.17), BLUE, true)
		&"horse_box":
			# boards, straw on the floor, and a long face over the edge
			b.box(Vector3(-0.42, 0.0, -0.46), Vector3(0.42, 0.06, 0.46), PastureModels.STRAW[1], true)
			for y: int in 3:
				for s: float in [-1.0, 1.0]:
					b.box(Vector3(s * 0.42 - 0.03, 0.08 + y * 0.24, -0.46), Vector3(s * 0.42 + 0.03, 0.27 + y * 0.24, 0.46), PastureModels.RAIL_LIGHT, true)
					b.box(Vector3(-0.42, 0.08 + y * 0.24, s * 0.46 - 0.03), Vector3(0.42, 0.27 + y * 0.24, s * 0.46 + 0.03), PastureModels.RAIL_LIGHT, true)
			for x: float in [-0.42, 0.42]:
				for z: float in [-0.46, 0.46]:
					b.box(Vector3(x - 0.06, 0.0, z - 0.06), Vector3(x + 0.06, 0.88, z + 0.06), TIMBER, true)
			var coat := AnimalMeshes.COATS[0]
			var c := Color(coat, 0.0)
			b.box(Vector3(-0.24, 0.1, -0.4), Vector3(0.24, 0.72, 0.2), c, true)
			b.box(Vector3(-0.15, 0.5, 0.0), Vector3(0.15, 1.12, 0.3), c, true)
			b.box(Vector3(-0.14, 0.92, 0.2), Vector3(0.14, 1.24, 0.5), c, true)
			b.box(Vector3(-0.12, 0.88, 0.48), Vector3(0.12, 1.14, 0.7), c, true)
			b.box(Vector3(-0.125, 0.85, 0.66), Vector3(0.125, 1.06, 0.78), Color("#6d4a3c", 0.0), true)
			b.box(Vector3(-0.045, 1.0, 0.495), Vector3(0.045, 1.2, 0.51), Color("#f5efe2", 0.0), true)
			b.box(Vector3(-0.05, 0.75, -0.08), Vector3(0.05, 1.3, 0.08), Color("#33241c", 0.0), true)
			for s: float in [-1.0, 1.0]:
				b.box(Vector3(s * 0.09 - 0.035, 1.22, 0.2), Vector3(s * 0.09 + 0.035, 1.38, 0.26), c, true)
				b.box(Vector3(s * 0.143 - 0.004, 1.06, 0.36), Vector3(s * 0.143 + 0.004, 1.14, 0.43), Color("#141110", 0.0), true)
		&"carrot":
			b.box(Vector3(-0.025, -0.02, -0.12), Vector3(0.025, 0.03, 0.12), Color("#e07b2a", 0.0), true)
			b.box(Vector3(-0.015, -0.01, 0.1), Vector3(0.015, 0.02, 0.2), Color("#d06a20", 0.0), true)
			for x: float in [-0.03, 0.0, 0.03]:
				b.box(Vector3(x - 0.012, -0.01, -0.24), Vector3(x + 0.012, 0.04, -0.11), Color("#5f8f35", 0.0), true)
		&"team_harness":
			# for the middle of a horse at the origin: collar, pad, belly band and the traces back to the cart
			collar(b, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 1.22, 0.62)))
			b.box(Vector3(-0.31, 1.0, -0.08), Vector3(0.31, 1.45, 0.06), HARNESS, true)
			b.box(Vector3(-0.3, 1.43, -0.3), Vector3(0.3, 1.47, 0.24), BLUE, true)
			for z: float in [-0.32, 0.22]:
				b.box(Vector3(-0.31, 1.425, z), Vector3(0.31, 1.475, z + 0.05), GOLD, true)
			for s: float in [-1.0, 1.0]:
				b.box(Vector3(s * 0.305 - 0.01, 1.0, -0.3), Vector3(s * 0.305 + 0.01, 1.47, 0.24), BLUE, true)
				b.box(Vector3(s * 0.31 - 0.012, 0.98, -0.31), Vector3(s * 0.31 + 0.012, 1.03, 0.25), GOLD, true)
				b.beam(Vector3(s * 0.32, 1.05, 0.6), Vector3(s * 0.34, 0.92, -1.72), 0.04, HARNESS)
