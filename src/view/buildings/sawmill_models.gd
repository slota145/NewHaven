class_name SawmillModels
extends RefCounted
## The frame saw of the sawmill, and the lean-to beside it that makes the building an L: finished boards lie there
## (assets/concepts/buildings/sawmill_v01.jpg, the second look). Same local space as BuildingModels: 0 is the middle of the
## old sawmill. What moves and what is in stock comes from SawWork.

const MILL := &"sawmill"
const PLOT := Rect2(3.95, -4.95, 3.0, 5.9)
## The lean-to: from the posts of the big roof to its own.
const X0 := 3.7
const X1 := 6.45
const Z0 := -4.55
const Z1 := 0.6
const HIGH := 3.12
const LOW := 2.4
const POSTS: Array[float] = [-4.4, -1.95, 0.5]
## The frame saw: middle of the bed, where the blades are, and the axle of the crank.
const BED_X := 0.55
const BLADE_Z := -2.1
const BED_Y := 0.74
const CRANK := Vector3(1.5, 1.08, BLADE_Z)
const ARM := 0.13
## The middle of the grindstone.
const STONE := Vector3(4.75, 0.95, -3.19)
const STONE_R := 0.37


static func ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	AnnexModels.plot_ground(m, PLOT, b, BuildingModels.FLOOR_Y, 1, detail)


static func base(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for z: float in POSTS:
		var at := Vector3(X1 - 0.1, y, z)
		m.box(at + Vector3(-0.2, 0, -0.2), at + Vector3(0.2, 0.35, 0.2), HouseModels.STONES[1])
		m.box(at + Vector3(-0.11, 0.35, -0.11), at + Vector3(0.11, LOW - y - 0.05, 0.11), WorkshopModels.WOOD)
		# the beam to the big roof
		m.beam(Vector3(X1 + 0.1, LOW - 0.1, z), Vector3(X0 - 0.1, HIGH - 0.1, z), 0.15, WorkshopModels.WOOD)
		if detail:
			m.box(at + Vector3(-0.16, 0.35, -0.16), at + Vector3(0.16, 0.42, 0.16), HouseModels.STONES[3])
			m.beam(Vector3(at.x, LOW - 0.75, z), Vector3(at.x - 0.6, LOW + 0.02, z), 0.11, WorkshopModels.LIGHT)
			for way: float in [-1.0, 1.0]:
				if z + way > POSTS[0] and z + way < POSTS[2]:
					m.beam(Vector3(at.x, LOW - 0.75, z), Vector3(at.x, LOW - 0.14, z + way * 0.6), 0.11, WorkshopModels.LIGHT)
	m.box(Vector3(X1 - 0.19, LOW - 0.2, Z0 - 0.1), Vector3(X1 - 0.01, LOW - 0.03, Z1 + 0.1), WorkshopModels.WOOD, true)
	if not detail:
		return
	# what the boards lie on
	for z: float in [SawWork.STACK_Z - 0.55, SawWork.STACK_Z, SawWork.STACK_Z + 0.55]:
		m.box(Vector3(SawWork.ANNEX_X - 0.62, y, z - 0.06), Vector3(SawWork.ANNEX_X + 0.62, y + 0.1, z + 0.06), WorkshopModels.WOOD, true)
	# the corner for sharpening: a grindstone in its frame, a tub, a stump to sit on, blocks of wood
	for x: float in [4.55, 4.95]:
		m.box(Vector3(x - 0.05, y, -3.5), Vector3(x + 0.05, STONE.y - 0.03, -3.38), WorkshopModels.LIGHT)
		m.box(Vector3(x - 0.05, y, -3.0), Vector3(x + 0.05, STONE.y - 0.03, -2.88), WorkshopModels.LIGHT)
		m.box(Vector3(x - 0.06, STONE.y - 0.11, -3.55), Vector3(x + 0.06, STONE.y - 0.01, -2.83), WorkshopModels.WOOD, true)
	# (the stone itself turns: SawWork)
	WorkshopModels._barrel(m, Vector3(6.0, y, -4.05), 0.27, 0.62)
	WorkshopModels._stump(m, Vector3(SawWork.AT_STONE.x, y, SawWork.AT_STONE.y), 0.24, SawWork.STUMP)
	for i: int in 5:
		@warning_ignore("integer_division")
		m.box(Vector3(5.15 + (i % 3) * 0.2, y + (i / 3) * 0.2, -4.4), Vector3(5.32 + (i % 3) * 0.2, y + 0.18 + (i / 3) * 0.2, -4.02), WorkshopModels.PLANK if i % 2 else WorkshopModels.PALE)


## Boards at the back, with saws hanging on them.
static func wall(m: MeshBuilder, direction: int, detail: bool) -> void:
	if direction != 3:
		return
	var f := HouseModels.Face.new(Rect2(X0, Z0, X1 - X0, 1.0), 3)
	m.box(Vector3(X0, BuildingModels.FLOOR_Y, Z0), Vector3(X1, LOW - 0.1, Z0 + 0.07), WorkshopModels.LIGHT)
	WorkshopModels._boards(m, f, BuildingModels.FLOOR_Y, LOW - 0.1, detail, WorkshopModels.WOOD, WorkshopModels.TIMBER)
	if not detail:
		return
	var g := HouseModels.Face.new(Rect2(X0, Z0 - 1.0, X1 - X0, 1.07), 2)
	HouseModels._plate(m, g, -1.1, 1.0, 2.0, 2.07, 0.0, 0.07, WorkshopModels.PALE)
	# a long saw for two, a round one, a frame saw
	HouseModels._plate(m, g, -1.0, 0.1, 1.66, 1.86, 0.02, 0.045, WorkshopModels.STEEL)
	for u: float in [-1.03, 0.1]:
		HouseModels._plate(m, g, u - 0.03, u + 0.03, 1.6, 2.02, 0.0, 0.08, WorkshopModels.LIGHT)
	for u: float in [0.32, 0.86]:
		HouseModels._plate(m, g, u - 0.025, u + 0.025, 1.45, 1.95, 0.02, 0.07, WorkshopModels.LIGHT)
	HouseModels._plate(m, g, 0.32, 0.86, 1.67, 1.72, 0.02, 0.07, WorkshopModels.LIGHT)
	HouseModels._plate(m, g, 0.32, 0.86, 1.45, 1.53, 0.03, 0.05, WorkshopModels.STEEL)


## Slopes away from the big roof, from under its eaves; weathered boards, as if it had been added later.
static func roof(m: MeshBuilder, detail: bool, share: float) -> void:
	var rows := 9 if detail else 4
	var rng := HouseModels._dice(33, 5)
	var from := X0 - 0.12
	var to := X1 + 0.32
	var drop := (HIGH - LOW) / (X1 - X0)
	for i: int in rows:
		# from the eaves up, as roofs are laid
		if float(i) / rows >= share:
			break
		var x1 := lerpf(to, from, float(i) / rows)
		var x0 := lerpf(to, from, (i + 1.0) / rows)
		var y := HIGH - (x1 - X0) * drop + 0.03
		var z := Z0 - 0.3
		while z < Z1 + 0.29:
			var next := Z1 + 0.3
			if detail:
				next = minf(z + rng.randf_range(0.7, 1.5), Z1 + 0.3)
				if Z1 + 0.3 - next < 0.4:
					next = Z1 + 0.3
			var c := WorkshopModels._tint([WorkshopModels.LIGHT, WorkshopModels.WOOD, WorkshopModels.LIGHT][rng.randi() % 3] as Color, rng.randf_range(0.95, 1.12))
			m.box(Vector3(maxf(x0 - 0.06, from), y, z), Vector3(x1, y + 0.14, next), c, true)
			z = next


static func site(m: MeshBuilder, b: Building, progress: float) -> void:
	ground(m, b, true)
	if progress < 0.2:
		return
	base(m, true)
	if progress >= 0.5:
		wall(m, 3, true)
	if progress >= 0.75:
		roof(m, true, 0.6)


## What stands still of the frame saw: the bed for the log, the posts, and the stand of the crank.
static func machine(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	for x: float in [BED_X - 0.35, BED_X + 0.23]:
		m.box(Vector3(x, BED_Y - 0.13, -4.0), Vector3(x + 0.12, BED_Y, -0.2), WorkshopModels.LIGHT, true)
	for z: float in [-3.75, -0.5]:
		WorkshopModels._trestle(m, Vector3(BED_X, y, z), 0.42, BED_Y - 0.13 - y)
	for x: float in [BED_X - 0.78, BED_X + 0.78]:
		for side: float in [-0.13, 0.13]:
			m.box(Vector3(x - 0.07, y, BLADE_Z + side - 0.05), Vector3(x + 0.07, 2.4, BLADE_Z + side + 0.05), WorkshopModels.WOOD)
		m.box(Vector3(x - 0.1, y, BLADE_Z - 0.45), Vector3(x + 0.1, y + 0.12, BLADE_Z + 0.45), WorkshopModels.WOOD, true)
	m.box(Vector3(BED_X - 0.92, 2.36, BLADE_Z - 0.2), Vector3(BED_X + 0.92, 2.5, BLADE_Z + 0.2), WorkshopModels.LIGHT, true)
	for side: float in [-0.3, 0.3]:
		m.box(Vector3(CRANK.x - 0.05, y, CRANK.z + side - 0.04), Vector3(CRANK.x + 0.05, CRANK.y + 0.07, CRANK.z + side + 0.04), WorkshopModels.WOOD)
		m.box(Vector3(CRANK.x - 0.25, y, CRANK.z + side - 0.05), Vector3(CRANK.x + 0.25, y + 0.08, CRANK.z + side + 0.05), WorkshopModels.WOOD, true)
	WorkshopModels._heap(m, Vector3(BED_X, y, -1.45), 0.45, 0.24, WorkshopModels.DUST)


## Things that move: names of CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"mill_log":
			# one metre along +z, to be stretched
			WorkshopModels._log(m, Vector3.ZERO, Vector3(0, 0, 1), 0.27)
		&"mill_sawn":
			# the same, cut into boards standing side by side
			for i: int in 4:
				var x := -0.27 + i * 0.14
				var high := 0.17 if i == 0 or i == 3 else 0.26
				m.box(Vector3(x, -high, 0), Vector3(x + 0.115, high, 1), WorkshopModels._tint(WorkshopModels.PLANK, 1.0 - 0.06 * (i % 2)), true)
			for x: float in [-0.282, 0.262]:
				m.box(Vector3(x, -0.15, 0.002), Vector3(x + 0.02, 0.15, 0.998), WorkshopModels.BARK)
		&"mill_board":
			m.box(Vector3(-0.13, 0.0, -0.85), Vector3(0.13, 0.055, 0.85), WorkshopModels.PLANK, true)
			m.box(Vector3(-0.05, 0.055, -0.8), Vector3(-0.035, 0.057, 0.7), WorkshopModels._tint(WorkshopModels.PLANK, 0.84))
		&"mill_stick":
			m.box(Vector3(-0.58, 0.0, -0.025), Vector3(0.58, 0.045, 0.025), WorkshopModels.LIGHT, true)
		&"mill_kerf":
			m.box(Vector3(-0.012, -1.0, -0.285), Vector3(0.012, 0.0, 0.285), HouseModels.HOLE, true)
		&"mill_sash":
			# the middle of the blades is the origin
			for h: float in [-0.68, 0.62]:
				m.box(Vector3(-0.72, h, -0.07), Vector3(0.72, h + 0.12, 0.07), WorkshopModels.LIGHT, true)
			for x: float in [-0.68, 0.68]:
				m.box(Vector3(x - 0.04, -0.6, -0.06), Vector3(x + 0.04, 0.66, 0.06), WorkshopModels.LIGHT)
			for x: float in [-0.14, 0.0, 0.14]:
				m.box(Vector3(x - 0.012, -0.58, -0.04), Vector3(x + 0.012, 0.64, 0.05), WorkshopModels.STEEL)
		&"mill_crank":
			# turns around z
			m.box(Vector3(-0.03, -0.03, -0.42), Vector3(0.03, 0.03, 0.42), WorkshopModels.IRON, true)
			for side: float in [-1.0, 1.0]:
				var z := side * 0.42
				m.box(Vector3(minf(0.0, side * ARM), -0.03, z - 0.02), Vector3(maxf(0.0, side * ARM), 0.03, z + 0.02), WorkshopModels.IRON, true)
				m.box(Vector3(side * ARM - 0.03, -0.03, minf(z, z - side * 0.2)), Vector3(side * ARM + 0.03, 0.03, maxf(z, z - side * 0.2)), WorkshopModels.LIGHT, true)
			for k: int in 2:
				var a := 0.24 if k == 0 else 0.17
				var c := 0.17 if k == 0 else 0.24
				m.box(Vector3(-a, -c, -0.03), Vector3(a, c, 0.03), WorkshopModels.WOOD, true)
		&"mill_stone":
			# turns around x
			for i: int in 4:
				var k := (i + 0.5) * PI / 8.0
				m.box(Vector3(-0.07, -sin(k) * STONE_R, -cos(k) * STONE_R), Vector3(0.07, sin(k) * STONE_R, cos(k) * STONE_R), HouseModels.STONES[3 if i % 2 else 1], true)
			m.box(Vector3(-0.3, -0.03, -0.03), Vector3(0.3, 0.03, 0.03), WorkshopModels.IRON, true)
			m.box(Vector3(0.071, -0.28, -0.02), Vector3(0.075, 0.28, 0.02), HouseModels.STONES[2], true)
		&"mill_blade":
			m.box(Vector3(-0.42, -0.012, -0.05), Vector3(0.42, 0.012, 0.07), WorkshopModels.STEEL, true)
			for i: int in 9:
				m.box(Vector3(-0.4 + i * 0.09, -0.01, 0.07), Vector3(-0.35 + i * 0.09, 0.01, 0.1), WorkshopModels.STEEL, true)
			for side: float in [-1.0, 1.0]:
				m.box(Vector3(side * 0.42 - 0.03, -0.09, -0.04), Vector3(side * 0.42 + 0.03, 0.09, 0.04), WorkshopModels.LIGHT, true)
		&"spark":
			m.box(Vector3(-0.018, -0.018, -0.045), Vector3(0.018, 0.018, 0.045), Color("#ffb52e", 0.0), true)
		&"mill_rod":
			m.box(Vector3(-0.025, -0.025, 0.0), Vector3(0.025, 0.025, 1.0), WorkshopModels.LIGHT, true)
