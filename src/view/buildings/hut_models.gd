class_name HutModels
extends RefCounted
## The open lean-to that makes the woodcutters' hut an L (assets/concepts/buildings/woodcutter_v01.jpg, the second look):
## split wood is stacked there, axes hang on the wall of the hut. Same local space as BuildingModels: 0 is the middle of
## the old hut. What people do there and the wood itself come from HutWork.

const HUT := &"woodcutter"
const PLOT := Rect2(2.45, -2.45, 3.0, 2.9)
## The lean-to: from the wall of the hut to its own posts.
const X0 := 2.05
const X1 := 5.05
const Z0 := -2.05
const Z1 := 0.15
## Fresh wood, warm enough not to look like stone in the shade.
const SPLIT := Color("#d08c48", 0.0)
const HIGH := 2.52
const LOW := 2.02
const POSTS: Array[float] = [-1.95, 0.05]


static func ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	AnnexModels.plot_ground(m, PLOT, b, BuildingModels.FLOOR_Y, 1, detail)


static func base(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for z: float in POSTS:
		var at := Vector3(X1 - 0.1, y, z)
		m.box(at + Vector3(-0.17, 0, -0.17), at + Vector3(0.17, 0.2, 0.17), HouseModels.STONES[1])
		m.box(at + Vector3(-0.09, 0.2, -0.09), at + Vector3(0.09, LOW - y - 0.05, 0.09), WorkshopModels.WOOD)
		m.beam(Vector3(X1 + 0.1, LOW - 0.08, z), Vector3(X0, HIGH - 0.08, z), 0.13, WorkshopModels.WOOD)
		if detail:
			m.beam(Vector3(at.x, LOW - 0.6, z), Vector3(at.x - 0.5, LOW + 0.0, z), 0.09, WorkshopModels.LIGHT)
	m.box(Vector3(X1 - 0.17, LOW - 0.16, Z0 - 0.1), Vector3(X1 - 0.02, LOW - 0.02, Z1 + 0.1), WorkshopModels.WOOD, true)
	if not detail:
		return
	# what the wood lies on, and upright poles that hold the stack
	for z: float in [HutWork.STACK_Z - 0.28, HutWork.STACK_Z + 0.28]:
		m.box(Vector3(HutWork.STACK_X - 0.05, y, z - 0.05), Vector3(HutWork.STACK_X + HutWork.WIDE * HutWork.UNIT_X + 0.05, y + HutWork.STACK_Y, z + 0.05), WorkshopModels.WOOD, true)
		for x: float in [HutWork.STACK_X - 0.06, HutWork.STACK_X + HutWork.WIDE * HutWork.UNIT_X + 0.06]:
			m.box(Vector3(x - 0.035, y, z - 0.035), Vector3(x + 0.035, 1.75, z + 0.035), WorkshopModels.PALE)


## Boards at the back, a low fence at the side; in the wall of the hut pegs with axes, a saw and a rope.
static func wall(m: MeshBuilder, s: WorkshopModels.Look, direction: int, detail: bool) -> void:
	if direction == 3:
		var f := HouseModels.Face.new(Rect2(X0, Z0, X1 - X0, 1.0), 3)
		m.box(Vector3(X0, BuildingModels.FLOOR_Y, Z0), Vector3(X1, LOW - 0.05, Z0 + 0.06), WorkshopModels.LIGHT)
		WorkshopModels._boards(m, f, BuildingModels.FLOOR_Y, LOW - 0.05, detail, s.paint, WorkshopModels.TIMBER)
	if direction != 0:
		return
	for y: float in [0.5, 0.95]:
		m.box(Vector3(X1 - 0.08, y, POSTS[0]), Vector3(X1 - 0.02, y + 0.16, POSTS[1]), WorkshopModels.LIGHT, true)
	if not detail:
		return
	# (u runs towards the back)
	var g := HouseModels.Face.new(Rect2(X0 - 1.0, Z0, 1.0, 2.5), 0)
	var out := 0.13 if s.logs else 0.07
	HouseModels._plate(m, g, -1.1, 0.35, 1.72, 1.8, 0.0, out + 0.07, WorkshopModels.PALE)
	for i: int in 3:
		var u := -0.92 + i * 0.36
		var low := 0.95 + 0.12 * (i % 2)
		HouseModels._plate(m, g, u - 0.025, u + 0.025, low, 1.86, out, out + 0.05, WorkshopModels.LIGHT)
		HouseModels._plate(m, g, u - 0.05, u + 0.19, 1.56, 1.72, out - 0.01, out + 0.06, WorkshopModels.STEEL)
		HouseModels._plate(m, g, u + 0.16, u + 0.21, 1.51, 1.77, out + 0.01, out + 0.04, HouseModels.STONES[3])
	HouseModels._plate(m, g, 0.14, 0.32, 1.38, 1.72, out, out + 0.07, HouseModels.ROPE)


static func roof(m: MeshBuilder, s: HouseModels.Look, detail: bool, share: float) -> void:
	AnnexModels.lean_roof(m, Rect2(X0, Z0, X1 - X0, Z1 - Z0), HIGH, LOW, s.roof, detail, share, 7)


static func site(m: MeshBuilder, b: Building, s: WorkshopModels.Look, progress: float) -> void:
	ground(m, b, true)
	if progress < 0.2:
		return
	base(m, true)
	if progress >= 0.5:
		wall(m, s, 3, true)
	if progress >= 0.75:
		roof(m, s, true, 0.6)


## In front of a hut with its lean-to: the block for splitting, trestles for sawing, an axe in a stump. No wood lies about
## here but what somebody has brought (HutWork).
static func yard(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	WorkshopModels._stump(m, Vector3(-1.4, y, 1.3), 0.25, 0.36)
	var rng := HouseModels._dice(5, 21)
	for i: int in 18:
		var at := Vector3(rng.randf_range(-2.0, -0.4), y, rng.randf_range(0.85, 2.2))
		m.box(at, at + Vector3(rng.randf_range(0.05, 0.13), 0.025, rng.randf_range(0.04, 0.09)), WorkshopModels.PLANK)
	for x: float in [0.85, 1.6]:
		WorkshopModels._trestle(m, Vector3(x, y, 0.85), 0.27, 0.62, true)
	WorkshopModels._heap(m, Vector3(1.22, y, 0.85), 0.24, 0.08, WorkshopModels.DUST)
	var stump := Vector3(-2.05, y, 2.05)
	WorkshopModels._stump(m, stump, 0.24, 0.38)
	m.beam(stump + Vector3(0.02, 0.46, 0), stump + Vector3(0.52, 0.86, 0.1), 0.05, WorkshopModels.LIGHT)
	m.box(stump + Vector3(-0.07, 0.3, -0.035), stump + Vector3(0.09, 0.54, 0.035), WorkshopModels.STEEL)
	WorkshopModels._basket(m, Vector3(-2.05, y, 0.85), 0.22, WorkshopModels.PLANK)


## Things that move: names of CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"billet":
			_billet(m, Vector3.ZERO, 0)
		&"split_wood":
			# one wood, split: its middle at the bottom
			for i: int in 4:
				@warning_ignore("integer_division")
				_billet(m, Vector3((i % 2 - 0.5) * HutWork.UNIT_X * 0.5, i / 2 * HutWork.UNIT_Y * 0.5, 0.02 * (i * 3 % 4 - 1)), i)


## A quarter of a log along z, bark on one side.
static func _billet(m: MeshBuilder, at: Vector3, i: int) -> void:
	var half := HutWork.UNIT_X * 0.25 - 0.008
	var high := HutWork.UNIT_Y * 0.5 - 0.012
	var c := WorkshopModels._tint(SPLIT, [1.0, 0.8, 0.9, 1.1][i % 4] as float)
	m.box(at + Vector3(-half, 0, -0.4), at + Vector3(half, high, 0.4), c, true)
	var side := -1.0 if i % 2 else 1.0
	m.box(at + Vector3(side * half - 0.02, 0.01, -0.395), at + Vector3(side * half + 0.006, high * 0.9, 0.395), WorkshopModels.BARK, true)
	if i > 1:
		m.box(at + Vector3(-half * 0.8, high - 0.02, -0.395), at + Vector3(half * 0.8, high + 0.004, 0.395), WorkshopModels.BARK, true)
