class_name QuarryModels
extends RefCounted
## The quarry, after assets/concepts/buildings/quarry_v01.jpg. At a big rock (Building.face) the ground itself makes its
## floor, ledges and walls (RockFace), so here are only the things in it: a crane, ladders, a lean-to with the
## stonecutter's bench, cut blocks. In older regions, on flat rock, it brings a low knoll of its own.

const STONE := Color("#88837c", 0.0)
const CUT: Array[Color] = [Color("#b0aba2", 0.0), Color("#c2bdb3", 0.0), Color("#a39e95", 0.0)]
const GRAVEL := Color("#9a9080", 0.0)
const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const TIMBER := HouseModels.TIMBER
const ROPE := HouseModels.ROPE
const IRON := HouseModels.IRON
## Front of the lower ledge, and how high both ledges are above the floor (m).
const LEDGE_Z := -2.0
const LEDGE := 1.25
const UPPER := 2.75
## Where blocks lie on the knoll of a quarry on flat rock (m over the base).
const KNOLL_LEDGE := 1.85


static func finished(def: BuildingDef, b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var m := MeshBuilder.new()
	_ground(m, def, b, detail)
	# from near the arm moves and the stack changes: QuarryCrane draws them
	var still := not detail or alpha >= 0.0
	_crane(m, detail, still)
	_lean_to(m, detail)
	if still:
		_blocks(m)
		m.box(Vector3(-2.52, 0.95, 1.15), Vector3(-2.08, 1.21, 1.51), CUT[1])
	if detail:
		_things(m)
	if alpha >= 0.0:
		for i: int in m.colors.size():
			m.colors[i].a = alpha
	return m.build()


## The work goes on from the front to the back: less and less rock is left on the floor, then the wooden things come.
static func site(def: BuildingDef, b: Building, progress: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	_ground(m, def, b, true)
	var y := BuildingModels.FLOOR_Y
	for row: int in 4:
		var left := clampf(1.25 - progress * 1.5 - row * 0.22, 0.0, 1.0)
		for i: int in 7:
			var r := RegionGenerator.hash01(57, i, row)
			var high := left * (2.6 - row * 0.45) + 0.4 * r - 0.3
			if high > 0.15:
				var x := -3.7 + i * 1.05
				m.box(Vector3(x, y, LEDGE_Z + row * 0.8), Vector3(x + 0.75 + 0.3 * r, y + high, LEDGE_Z + row * 0.8 + 0.8), _tint(STONE, 0.86 + 0.24 * r))
	for x: float in [-3.7, 3.6]:
		m.box(Vector3(x, y, 3.6), Vector3(x + 0.12, y + 0.9, 3.72), WOOD)
	m.beam(Vector3(-3.64, y + 0.75, 3.66), Vector3(3.66, y + 0.75, 3.66), 0.05, ROPE)
	if progress >= 0.55:
		_lean_to(m, false)
	if progress >= 0.8:
		_crane(m, false, true)
	return m.build()


static func _tint(c: Color, k: float) -> Color:
	return HouseModels._shade(c, k)


static func _ground(m: MeshBuilder, def: BuildingDef, b: Building, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	if not b.face:
		_knoll(m, def, b)
	# trodden gravel with ragged edges, a little above the ground
	var size := 0.5 if detail else 1.0
	for i: int in roundi(7.6 / size):
		for k: int in roundi(5.6 / size):
			var x := -3.8 + i * size
			var z := LEDGE_Z + k * size
			var r := RegionGenerator.hash01(58, i, k)
			var edge := maxf(absf(x + size * 0.5) / 3.8, (z + size * 0.5) / 3.7)
			if r < 1.0 - smoothstep(0.55, 1.05, edge):
				m.quad(Vector3(x, y + 0.012, z), Vector3(x + size, y + 0.012, z), Vector3(x + size, y + 0.012, z + size), Vector3(x, y + 0.012, z + size),
					Vector3.UP, _tint(GRAVEL, 0.9 + 0.2 * r))
	if not detail:
		return
	for i: int in 26:
		var p := Vector2(RegionGenerator.hash01(54, i, 0) * 7.0 - 3.5, LEDGE_Z + pow(RegionGenerator.hash01(54, i, 1), 1.6) * 4.6)
		var s := 0.05 + 0.13 * RegionGenerator.hash01(54, i, 2)
		if p.y > -1.75 and p.y < 2.4 and (absf(p.x + 1.9) < 0.6 or absf(p.x - 0.9) < 0.6 or absf(p.x + 2.3) < 0.7):
			continue  # somebody works there
		m.box(Vector3(p.x - s, y, p.y - s), Vector3(p.x + s, y + s * 1.4, p.y + s * 0.9), _tint(STONE, 0.9 + 0.3 * RegionGenerator.hash01(54, i, 3)))


## Flat rock (older regions): blocks piled up like a small hill that goes down to both sides and to the back.
static func _knoll(m: MeshBuilder, def: BuildingDef, b: Building) -> void:
	BuildingModels._foundation(m, def, b)
	var y := BuildingModels.FLOOR_Y
	var half := def.footprint.x * 0.5 - 0.1
	var tall: Array[float] = [1.5, 2.7, 1.35]
	for row: int in 3:
		var z := -half + row * 0.64
		var x := -half
		var i := 0
		while x < half - 0.05:
			var r := RegionGenerator.hash01(51, i, row)
			var w := minf(0.6 + 0.6 * r, half - x)
			var side := absf(x + w * 0.5) / half
			var high := tall[row] * (1.0 - 0.9 * pow(side, 2.2)) + 0.5 * (RegionGenerator.hash01(52, i, row) - 0.5)
			m.box(Vector3(x, y, z), Vector3(x + w, y + maxf(high, 0.15), z + 0.66), _tint(STONE, 0.86 + 0.25 * r))
			x += w
			i += 1


## A mast on a cross of beams. Its arm turns (QuarryCrane); still = drawn with it, for the distance and the plan.
static func _crane(m: MeshBuilder, detail: bool, still: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var x := QuarryCrane.MAST.x
	var z := QuarryCrane.MAST.y
	m.box(Vector3(x - 0.8, y, z - 0.13), Vector3(x + 0.8, y + 0.2, z + 0.13), TIMBER)
	m.box(Vector3(x - 0.13, y, z - 0.8), Vector3(x + 0.13, y + 0.2, z + 0.8), TIMBER)
	m.box(Vector3(x - 0.15, y, z - 0.15), Vector3(x + 0.15, 4.7, z + 0.15), WOOD)
	for d: Vector2 in [Vector2(0.65, 0), Vector2(-0.65, 0), Vector2(0, 0.65), Vector2(0, -0.65)]:
		m.beam(Vector3(x + d.x, y + 0.15, z + d.y), Vector3(x, y + 1.3, z), 0.13, LIGHT)
	if detail:
		m.box(Vector3(x + 0.12, y + 0.85, z - 0.2), Vector3(x + 0.42, y + 1.1, z + 0.2), LIGHT, true)
	if still:
		_arm(m, Vector3(x, 0, z), detail)
		m.box(Vector3(x - 0.03, 3.1, z + 2.62), Vector3(x + 0.03, QuarryCrane.ARM_Y, z + 2.68), ROPE)
		m.box(Vector3(x - 0.36, 2.55, z + 2.35), Vector3(x + 0.36, 3.05, z + 2.95), CUT[1], true)


## The arm over the mast at `at`, pointing to +z, with braces and a stone as a counterweight.
static func _arm(m: MeshBuilder, at: Vector3, detail: bool) -> void:
	var y := QuarryCrane.ARM_Y
	var tail := QuarryCrane.TAIL
	m.box(at + Vector3(-0.12, y, -tail), at + Vector3(0.12, y + 0.24, QuarryCrane.REACH), LIGHT, true)
	m.box(at + Vector3(-0.19, y - 0.85, -0.19), at + Vector3(0.19, y - 0.7, 0.19), IRON, true)
	m.box(at + Vector3(-0.16, y - 0.05, -0.16), at + Vector3(0.16, y + 0.5, 0.16), WOOD, true)
	m.beam(at + Vector3(0, y - 0.75, 0.15), at + Vector3(0, y + 0.05, 1.15), 0.13, WOOD)
	m.beam(at + Vector3(0, y - 0.75, -0.15), at + Vector3(0, y + 0.05, -0.8), 0.13, WOOD)
	m.box(at + Vector3(-0.33, y - 0.62, -tail), at + Vector3(0.33, y - 0.02, -tail + 0.5), STONE, true)
	if detail:
		m.beam(at + Vector3(0, y + 0.48, 0), at + Vector3(0, y + 0.24, QuarryCrane.REACH - 0.1), 0.035, ROPE)
		m.beam(at + Vector3(0, y + 0.48, 0), at + Vector3(0, y + 0.24, -tail + 0.1), 0.035, ROPE)
		for z: float in [0.08, 0.36]:
			m.box(at + Vector3(-0.35, y - 0.64, -tail + z), at + Vector3(0.35, y + 0.27, -tail + z + 0.05), ROPE, true)


static func arm_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	_arm(m, Vector3.ZERO, true)
	return m.build()


## Runs along the arm; the rope hangs from it.
static func trolley_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.17, -0.1, -0.16), Vector3(0.17, 0.02, 0.16), IRON, true)
	for x: float in [-0.17, 0.12]:
		m.box(Vector3(x, -0.05, -0.16), Vector3(x + 0.05, 0.3, 0.16), IRON, true)
	return m.build()


## One metre of rope, hanging down.
static func rope_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.03, -1, -0.03), Vector3(0.03, 0, 0.03), ROPE, true)
	return m.build()


static func hook_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.09, 0, -0.07), Vector3(0.09, 0.16, 0.07), WOOD, true)
	m.box(Vector3(-0.03, -0.12, -0.03), Vector3(0.03, 0, 0.03), IRON, true)
	m.box(Vector3(-0.03, -0.17, -0.03), Vector3(0.1, -0.11, 0.03), IRON, true)
	return m.build()


## Two blocks in a sling, the bottom at 0.
static func load_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	var s := QuarryCrane.BLOCK
	for i: int in 2:
		var x := -0.355 + 0.71 * i
		m.box(Vector3(x - s.x * 0.5, 0, -s.z * 0.5), Vector3(x + s.x * 0.5, s.y, s.z * 0.5), CUT[i], true)
		m.box(Vector3(x - 0.03, -0.012, -s.z * 0.5 - 0.015), Vector3(x + 0.03, s.y + 0.015, s.z * 0.5 + 0.015), ROPE, true)
		m.beam(Vector3(x, s.y, 0), Vector3(0, QuarryCrane.SLING - 0.13, 0), 0.04, ROPE)
	return m.build()


static func block_mesh(look: int) -> ArrayMesh:
	var m := MeshBuilder.new()
	var s := QuarryCrane.BLOCK
	m.box(Vector3(-s.x * 0.5, 0, -s.z * 0.5), Vector3(s.x * 0.5, s.y, s.z * 0.5), CUT[look])
	return m.build()


## The mason's stone, finished; and the rough lumps around it, which shrink into it.
static func piece_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.2, 0, -0.15), Vector3(0.2, 0.25, 0.15), CUT[1])
	return m.build()


static func rough_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in 9:
		var r := RegionGenerator.hash01(71, i, 0)
		var r2 := RegionGenerator.hash01(71, i, 1)
		var at := Vector3((i % 3 - 1) * 0.16, 0.0, (floorf(i / 3.0) - 1.0) * 0.12)
		m.box(at - Vector3(0.09 + 0.03 * r, 0, 0.07 + 0.03 * r2), at + Vector3(0.09 + 0.03 * r2, 0.25 + 0.08 * r, 0.07 + 0.03 * r), _tint(STONE, 0.95 + 0.2 * r2), true)
	return m.build()


## A roof of planks over the stonecutter's bench.
static func _lean_to(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for x: float in [-3.6, -1.25]:
		m.box(Vector3(x, y, -0.1), Vector3(x + 0.15, 3.0, 0.05), WOOD)
		m.box(Vector3(x, y, 1.55), Vector3(x + 0.15, 2.45, 1.7), WOOD)
		m.beam(Vector3(x + 0.07, 3.0, -0.2), Vector3(x + 0.07, 2.42, 1.85), 0.13, TIMBER)
	var n := 9 if detail else 3
	for i: int in n:
		var x0 := lerpf(-3.85, -0.9, float(i) / n)
		var x1 := lerpf(-3.85, -0.9, (i + 1.0) / n) - 0.02
		var c := _tint(Color("#8a5a3a", 0.0), [1.0, 1.12, 0.9, 1.05][i % 4])
		var normal := Vector3(0, 0.96, 0.28)
		var a := 0.02 * (i % 2)
		for side: Array in [[0.1 + a, normal, c], [0.03 + a, -normal, _tint(c, 0.65)]]:
			var up: float = side[0]
			m.quad(Vector3(x0, 3.07 + up, -0.35), Vector3(x1, 3.07 + up, -0.35), Vector3(x1, 2.4 + up, 2.0), Vector3(x0, 2.4 + up, 2.0), side[1], side[2])
		m.quad(Vector3(x0, 2.43 + a, 2.0), Vector3(x1, 2.43 + a, 2.0), Vector3(x1, 2.5 + a, 2.0), Vector3(x0, 2.5 + a, 2.0), Vector3.BACK, _tint(c, 0.85))
	WorkshopModels._bench(m, Vector3(-2.95, y, 1.05), Vector3(-1.65, 0.95, 1.6))
	if detail:
		m.box(Vector3(-1.88, 0.95, 1.2), Vector3(-1.74, 1.03, 1.5), IRON)
		for i: int in 5:
			@warning_ignore("integer_division")
			var at := Vector3(-3.4 + (i % 3) * 0.24, y + (i / 3) * 0.2, 0.15)
			m.box(at, at + Vector3(0.22, 0.19, 0.75), HouseModels.PALE if i % 2 else WorkshopModels.BARK)


## Some cut stone, for the distance and the plan (from near QuarryCrane shows what really waits).
static func _blocks(m: MeshBuilder) -> void:
	var s := QuarryCrane.BLOCK
	for i: int in 6:
		var at := QuarryCrane.place_of(i)
		m.box(at - Vector3(s.x * 0.5, 0, s.z * 0.5), at + Vector3(s.x * 0.5, s.y, s.z * 0.5), CUT[i % 3])


static func _things(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	# ladders up the ledges
	_ladder(m, Vector3(-0.45, y, -1.35), Vector3(-0.45, y + LEDGE + 0.75, LEDGE_Z - 0.02))
	_ladder(m, Vector3(1.75, y + LEDGE, LEDGE_Z - 0.35), Vector3(1.75, y + UPPER + 0.7, LEDGE_Z - 1.02))
	# a wheelbarrow with stones
	m.box(Vector3(-0.35, 0.62, 2.2), Vector3(0.35, 0.68, 3.1), LIGHT, true)
	for x: float in [-0.38, 0.33]:
		m.box(Vector3(x, 0.62, 2.2), Vector3(x + 0.05, 0.9, 3.1), WOOD, true)
		m.beam(Vector3(x + 0.02, 0.66, 2.3), Vector3(x + 0.02, 0.8, 1.6), 0.06, WOOD)
		m.box(Vector3(x, y, 2.3), Vector3(x + 0.06, 0.62, 2.37), WOOD)
	WorkshopModels._wheel(m, Vector3(0, y + 0.24, 3.2), 0.24)
	for i: int in 5:
		var at := Vector3(-0.27 + (i % 3) * 0.18, 0.68, 2.35 + (i % 2) * 0.33)
		m.box(at, at + Vector3(0.2, 0.2 + 0.06 * (i % 3), 0.28), CUT[i % 3])
	# a bucket and a few blocks lying about
	WorkshopModels._barrel(m, Vector3(-3.35, y, 2.5), 0.27, 0.7)
	m.box(Vector3(0.55, y, 0.35), Vector3(1.15, y + 0.4, 0.85), CUT[2])
	m.box(Vector3(-0.6, y, 0.6), Vector3(-0.15, y + 0.3, 1.0), CUT[0])


static func _ladder(m: MeshBuilder, from: Vector3, to: Vector3) -> void:
	for side: float in [-0.22, 0.22]:
		m.beam(from + Vector3(side, 0, 0), to + Vector3(side, 0, 0), 0.07, LIGHT)
	var n := roundi((to.y - from.y) / 0.3)
	for i: int in range(1, n):
		var p := from.lerp(to, float(i) / n)
		m.beam(p - Vector3(0.22, 0, 0), p + Vector3(0.22, 0, 0), 0.05, HouseModels.PALE)
