class_name CoopModels
extends RefCounted
## The hen coop after assets/concepts/buildings/livestock_buildings_v01.jpg: a little house on posts with a ramp to a small
## door, and a lower wing with three open nests along an aisle. It stands on an L, the nook at the front right belongs to
## the player. What changes (eggs, the door, the hens) is drawn by CoopWork and HensView.

const COOP := &"coop"
const PLOTS: Array[Rect2] = [Rect2(-2.95, -2.95, 5.9, 2.9), Rect2(-2.95, -0.05, 2.9, 3.0)]
const HOUSE := Rect2(-2.7, -2.65, 2.9, 2.45)
const WING := Rect2(0.2, -2.65, 2.6, 1.4)
## The floor of the house and its nests, the top of its walls, and the wing's roof at the house and outside.
const DECK := 1.0
const TOP := 2.6
const WING_TOP := 2.38
const WING_LOW := 1.95
const WALL := 0.1
## The small door: its middle, half its width and its height.
const DOOR_X := -1.25
const DOOR_HALF := 0.3
const DOOR_HIGH := 0.8
## The foot of the ramp.
const RAMP_Z := 1.5
## The middle of each nest, on the straw.
const NESTS: Array[Vector3] = [Vector3(0.66, 1.1, -1.72), Vector3(1.5, 1.1, -1.72), Vector3(2.34, 1.1, -1.72)]
const BOWL := Vector3(-2.3, 0.25, 1.95)
const TROUGH := Vector3(-0.55, 0.25, 0.45)
const STRAW := Color("#e2bd5a", 0.0)
const STRAW_DARK := Color("#c99f42", 0.0)


static func has(def: BuildingDef) -> bool:
	return def.id == COOP


static func look(s: WorkshopModels.Look, which: int) -> void:
	var russet := LeatherModels._shingles([Color("#8a4a30"), Color("#97563a"), Color("#7c4029"), Color("#a26244")])
	var straw := LeatherModels._shingles([Color("#d9b25a"), Color("#e0be6c"), Color("#cca34b"), Color("#e6cc7a")])
	s.roof = russet if which == 0 else straw
	s.boards = true
	s.paint = Color("#c08b50", 0.0) if which == 0 else Color("#a87f5a", 0.0)
	s.plaster = WorkshopModels._tint(s.paint, 0.85)
	s.timber = WorkshopModels.TIMBER


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	_posts(m, detail)
	for side: int in 4:
		_walls(m, s, side, detail)
	_nests(m, detail)
	_roofs(m, s, detail, 1.0)
	if detail:
		_yard(m)


static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_posts(base, true)
	_nests(base, true)
	_yard(base)
	var from := base.colors.size()
	_inside(base)
	WorkshopModels._mark(base, from)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_roofs(roof, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	_ground(m, b, true)
	if progress < 0.15:
		var plot := MeshBuilder.new()
		HouseModels._plot(plot, Rect2(HOUSE.position, Vector2(HOUSE.size.x + WING.size.x, WING.size.y)))
		m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	_posts(m, true)
	if progress >= 0.35:
		for r: Rect2 in [HOUSE, WING]:
			var top := TOP if r == HOUSE else WING_LOW
			for x: float in [r.position.x + 0.08, r.end.x - 0.08]:
				for z: float in [r.position.y + 0.08, r.end.y - 0.08]:
					m.box(Vector3(x - 0.07, DECK, z - 0.07), Vector3(x + 0.07, top, z + 0.07), WorkshopModels.LIGHT)
			for z: float in [r.position.y + 0.08, r.end.y - 0.08]:
				m.box(Vector3(r.position.x, top - 0.12, z - 0.07), Vector3(r.end.x, top, z + 0.07), WorkshopModels.WOOD, true)
	if progress >= 0.45 and progress < 0.8:
		var c := HOUSE.get_center()
		var half := HOUSE.size.x * 0.5
		for i: int in 4:
			var z := lerpf(HOUSE.position.y + 0.1, HOUSE.end.y - 0.1, i / 3.0)
			for side: float in [-1.0, 1.0]:
				m.beam(Vector3(c.x + side * (half + 0.12), TOP - 0.1, z), Vector3(c.x, TOP + half + 0.02, z), 0.11, WorkshopModels.LIGHT)
		m.beam(Vector3(c.x, TOP + half, HOUSE.position.y), Vector3(c.x, TOP + half, HOUSE.end.y), 0.12, WorkshopModels.WOOD)
	if progress >= 0.58:
		for side: int in 4:
			_walls(m, s, side, true)
		_nests(m, true)
	if progress >= 0.78:
		_roofs(m, s, true, clampf((progress - 0.68) / 0.3, 0.3, 0.8))


# --- pieces ------------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	for i: int in PLOTS.size():
		AnnexModels.plot_ground(m, PLOTS[i], b, BuildingModels.FLOOR_Y, 2 if i == 0 else 3, detail)
	if detail:
		# the back plot has a front side only beside the yard
		var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
		var f := HouseModels.Face.new(Rect2(-0.05, -2.95, 3.0, 2.9), 2)
		HouseModels._stones(m, f, f.half, drop, BuildingModels.FLOOR_Y, 0.0, 0.3, HouseModels._dice(3, 31))


static func _posts(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var places: Array[Vector2] = []
	for x: float in [HOUSE.position.x + 0.12, HOUSE.end.x - 0.02, WING.end.x - 0.12]:
		for z: float in [HOUSE.position.y + 0.12, WING.end.y - 0.1]:
			places.append(Vector2(x, z))
	for x: float in [HOUSE.position.x + 0.12, HOUSE.end.x - 0.12]:
		places.append(Vector2(x, HOUSE.end.y - 0.12))
	for p: Vector2 in places:
		m.box(Vector3(p.x - 0.09, y, p.y - 0.09), Vector3(p.x + 0.09, DECK - 0.1, p.y + 0.09), WorkshopModels.WOOD)
		if detail:
			m.box(Vector3(p.x - 0.15, y, p.y - 0.15), Vector3(p.x + 0.15, y + 0.1, p.y + 0.15), HouseModels.STONES[1])
	for r: Rect2 in [HOUSE, WING]:
		m.box(Vector3(r.position.x - 0.06, DECK - 0.16, r.position.y - 0.06), Vector3(r.end.x + 0.06, DECK, r.end.y + 0.06), WorkshopModels.WOOD, true)
	# the ramp
	var top := Vector3(DOOR_X, DECK - 0.03, HOUSE.end.y)
	var foot := Vector3(DOOR_X, y + 0.03, RAMP_Z)
	var n := (foot - top).cross(Vector3.LEFT).normalized()
	if n.y < 0.0:
		n = -n
	var side := Vector3(0.3, 0, 0)
	m.quad(top - side, top + side, foot + side, foot - side, n, WorkshopModels.LIGHT)
	m.quad(top - side - n * 0.05, top + side - n * 0.05, foot + side - n * 0.05, foot - side - n * 0.05, -n, WorkshopModels.WOOD)
	if not detail:
		return
	for s: float in [-0.3, 0.3]:
		m.beam(top + Vector3(s, 0, 0), foot + Vector3(s, 0, 0), 0.07, WorkshopModels.WOOD)
	for i: int in 8:
		var at := top.lerp(foot, (i + 0.5) / 8.0) + n * 0.02
		m.beam(at - side * 0.9, at + side * 0.9, 0.045, WorkshopModels.PALE)
	# braces under the floor
	for x: float in [HOUSE.position.x + 0.12, HOUSE.end.x - 0.12]:
		var way := 1.0 if x < DOOR_X else -1.0
		m.beam(Vector3(x, 0.5, HOUSE.end.y - 0.12), Vector3(x + way * 0.42, DECK - 0.14, HOUSE.end.y - 0.12), 0.09, WorkshopModels.LIGHT)
	m.beam(Vector3(WING.end.x - 0.12, 0.5, WING.end.y - 0.1), Vector3(WING.end.x - 0.54, DECK - 0.14, WING.end.y - 0.1), 0.09, WorkshopModels.LIGHT)


static func _wall(m: MeshBuilder, s: WorkshopModels.Look, f: HouseModels.Face, top: float, detail: bool) -> void:
	var a := f.at(-f.half, DECK, -WALL)
	var b := f.at(f.half, top, 0.0)
	m.box(a.min(b), a.max(b), s.plaster)
	WorkshopModels._boards(m, f, DECK, top, detail, s.paint, s.timber)


static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool) -> void:
	var f := HouseModels.Face.new(HOUSE, side)
	_wall(m, s, f, TOP, detail)
	match side:
		0:
			_wall(m, s, HouseModels.Face.new(WING, 0), WING_LOW, detail)
		1:
			HouseModels._plate(m, f, -0.32, 0.32, 1.65, 2.15, 0.0, 0.08, HouseModels.HOLE)
			if detail:
				for u: float in [-0.36, 0.36]:
					HouseModels._plate(m, f, u - 0.05, u + 0.05, 1.6, 2.2, 0.0, 0.13, s.timber)
				for y: float in [1.57, 2.13]:
					HouseModels._plate(m, f, -0.44, 0.44, y, y + 0.08, 0.0, 0.15, s.timber)
		2:
			_small_door(m, f, s, detail)
			# a perch beside the door
			var at := HouseModels.Face.new(HOUSE, 2).at(-0.95, 1.3, 0.0)
			m.box(at + Vector3(-0.3, 0.0, 0.3), at + Vector3(0.3, 0.07, 0.37), WorkshopModels.LIGHT, true)
			for x: float in [-0.22, 0.16]:
				m.box(at + Vector3(x, -0.02, 0.0), at + Vector3(x + 0.06, 0.03, 0.4), WorkshopModels.WOOD, true)
		3:
			_wall(m, s, HouseModels.Face.new(WING, 3), WING_LOW, detail)


## An arched hole with the leaf folded back against the wall.
static func _small_door(m: MeshBuilder, f: HouseModels.Face, s: WorkshopModels.Look, detail: bool) -> void:
	var w := DOOR_HALF
	HouseModels._plate(m, f, -w, w, DECK, DECK + DOOR_HIGH - 0.18, 0.0, 0.08, HouseModels.HOLE)
	HouseModels._plate(m, f, -w + 0.08, w - 0.08, DECK + DOOR_HIGH - 0.18, DECK + DOOR_HIGH - 0.06, 0.0, 0.08, HouseModels.HOLE)
	if not detail:
		return
	for side: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, side * (w + 0.04) - 0.05, side * (w + 0.04) + 0.05, DECK, DECK + DOOR_HIGH - 0.12, 0.0, 0.13, s.timber)
		HouseModels._plate(m, f, side * (w - 0.06) - 0.07, side * (w - 0.06) + 0.07, DECK + DOOR_HIGH - 0.16, DECK + DOOR_HIGH - 0.02, 0.0, 0.13, s.timber)
	HouseModels._plate(m, f, -w + 0.05, w - 0.05, DECK + DOOR_HIGH - 0.07, DECK + DOOR_HIGH + 0.05, 0.0, 0.14, s.timber)


static func _nests(m: MeshBuilder, detail: bool) -> void:
	var front := WING.end.y
	m.box(Vector3(WING.position.x, DECK, front - 0.08), Vector3(WING.end.x, DECK + 0.14, front), WorkshopModels.WOOD, true)
	m.box(Vector3(WING.position.x, WING_LOW - 0.14, front - 0.1), Vector3(WING.end.x, WING_LOW, front), WorkshopModels.WOOD, true)
	for i: int in 4:
		var x := lerpf(WING.position.x + 0.05, WING.end.x - 0.05, i / 3.0)
		m.box(Vector3(x - 0.05, DECK, WING.position.y + 0.1), Vector3(x + 0.05, WING_LOW - 0.02, front), WorkshopModels.LIGHT if detail else WorkshopModels.WOOD)
	for i: int in NESTS.size():
		var at := NESTS[i]
		m.box(Vector3(at.x - 0.36, DECK, WING.position.y + 0.1), Vector3(at.x + 0.36, DECK + 0.05, front - 0.08), STRAW_DARK)
		if not detail:
			continue
		# a ring of straw
		for k: int in 9:
			var a := k * TAU / 9.0
			var p := at + Vector3(cos(a) * 0.27, 0.0, sin(a) * 0.27)
			var one := MeshBuilder.new()
			one.box(Vector3(-0.12, -0.06, -0.07), Vector3(0.12, 0.07 + 0.02 * (k % 3), 0.07), WorkshopModels._tint(STRAW, 0.9 + 0.07 * (k % 3)))
			m.append(one, Transform3D(Basis(Vector3.UP, -a + PI * 0.5), p))
		for k: int in 4:
			# straws hanging over the edge
			var x := at.x - 0.3 + k * 0.19
			m.beam(Vector3(x, DECK + 0.15, front - 0.12), Vector3(x + 0.05 * (k % 3 - 1), DECK + 0.03 - 0.04 * (k % 2), front + 0.05), 0.03, STRAW)


## A gable of upright boards with a round window at the front.
static func _gable(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool) -> void:
	var f := HouseModels.Face.new(HOUSE, side)
	var h := f.half
	for d: float in [0.0, -WALL]:
		m.quad(f.at(-h, TOP, d), f.at(h, TOP, d), f.at(0, TOP + h, d), f.at(0, TOP + h, d), f.n if d == 0.0 else -f.n, s.plaster)
	if detail:
		var n := 12
		for i: int in n:
			var u0 := lerpf(-h, h, float(i) / n)
			var u1 := lerpf(-h, h, (i + 1.0) / n)
			var high := h - maxf(absf(u0), absf(u1))
			if high > 0.05:
				HouseModels._plate(m, f, u0 + 0.01, u1 - 0.01, TOP, TOP + high, 0.0, 0.05 + 0.015 * (i % 2), WorkshopModels._tint(s.paint, [0.95, 1.08, 1.0, 0.9][i % 4]))
	if side == 3:
		return
	var y := TOP + 0.55
	for i: int in 8 if detail else 0:
		var a := (i + 0.5) * TAU / 8.0
		var b := (i + 1.5) * TAU / 8.0
		m.beam(f.at(cos(a) * 0.27, y + sin(a) * 0.27, 0.1), f.at(cos(b) * 0.27, y + sin(b) * 0.27, 0.1), 0.1, s.timber)
	HouseModels._plate(m, f, -0.22, 0.22, y - 0.12, y + 0.12, 0.0, 0.09, HouseModels.HOLE)
	HouseModels._plate(m, f, -0.12, 0.12, y - 0.22, y + 0.22, 0.0, 0.092, HouseModels.HOLE)


static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	for side: int in [2, 3]:
		_gable(m, s, side, detail)
	var c := HOUSE.get_center()
	var out := 0.24
	var one := MeshBuilder.new()
	HouseModels._slopes(one, s, HOUSE.size.x * 0.5 + out, TOP - out + 0.07, HOUSE.size.y * 0.5 + 0.27, 0.0, 1.0, detail, share, HouseModels._dice(31, 5), 0.24)
	m.append(one, Transform3D(Basis.IDENTITY, Vector3(c.x, 0, c.y)))
	# the wing leans on the house
	var rng := HouseModels._dice(32, 5)
	var rows := 7 if detail else 3
	var x0 := WING.position.x
	var x1 := WING.end.x + 0.14
	var z0 := WING.position.y - 0.22
	var z1 := WING.end.y + 0.24
	for i: int in ceili(rows * share):
		var a := lerpf(x1, x0, float(i) / rows)
		var b := lerpf(x1, x0, (i + 1.0) / rows)
		var y := lerpf(WING_LOW, WING_TOP, float(i) / (rows - 1))
		var z := z0
		while z < z1 - 0.01:
			var to := z1
			if detail:
				to = z + rng.randf_range(0.3, 0.6)
				if to > z1 - 0.2:
					to = z1
			m.box(Vector3(b - 0.02, y - 0.02, z), Vector3(a, y + 0.09, to), WorkshopModels._tint(s.roof[rng.randi() % s.roof.size()], rng.randf_range(0.95, 1.05)), true, 0.84)
			z = to


## The bowl with grain, the trough with water, and straw blown about.
static func _yard(m: MeshBuilder) -> void:
	var rng := HouseModels._dice(33, 7)
	var y := BuildingModels.FLOOR_Y
	for i: int in 8:
		var a := i * TAU / 8.0
		var b := (i + 1) * TAU / 8.0
		m.beam(BOWL + Vector3(cos(a) * 0.23, 0.08, sin(a) * 0.23), BOWL + Vector3(cos(b) * 0.23, 0.08, sin(b) * 0.23), 0.14, WorkshopModels.WOOD)
	m.box(BOWL + Vector3(-0.19, 0.0, -0.19), BOWL + Vector3(0.19, 0.1, 0.19), Color("#e8c56a", 0.0))
	m.box(TROUGH + Vector3(-0.16, 0.0, -0.4), TROUGH + Vector3(0.16, 0.2, 0.4), WorkshopModels.WOOD)
	m.box(TROUGH + Vector3(-0.11, 0.17, -0.35), TROUGH + Vector3(0.11, 0.205, 0.35), WorkshopModels.WATER)
	for i: int in 40:
		var at := Vector2(rng.randf_range(-2.7, 2.6), rng.randf_range(-1.1, 2.7))
		if at.y > -0.2 and at.x > -0.2:
			at = Vector2(rng.randf_range(0.2, 2.7), rng.randf_range(-1.1, -0.2))
		var d := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.06, 0.14)
		m.beam(Vector3(at.x - d.x, y + 0.012, at.y - d.y), Vector3(at.x + d.x, y + 0.012, at.y + d.y), 0.022, STRAW if i % 3 else STRAW_DARK)


## Perches over a floor of straw.
static func _inside(m: MeshBuilder) -> void:
	m.quad(Vector3(HOUSE.position.x, DECK + 0.02, HOUSE.position.y), Vector3(HOUSE.end.x, DECK + 0.02, HOUSE.position.y), Vector3(HOUSE.end.x, DECK + 0.02, HOUSE.end.y),
		Vector3(HOUSE.position.x, DECK + 0.02, HOUSE.end.y), Vector3.UP, STRAW_DARK)
	var rng := HouseModels._dice(34, 7)
	for i: int in 60:
		var at := Vector2(rng.randf_range(HOUSE.position.x + 0.2, HOUSE.end.x - 0.2), rng.randf_range(HOUSE.position.y + 0.2, HOUSE.end.y - 0.2))
		var d := Vector2.from_angle(rng.randf() * TAU) * 0.12
		m.beam(Vector3(at.x - d.x, DECK + 0.035, at.y - d.y), Vector3(at.x + d.x, DECK + 0.035, at.y + d.y), 0.03, STRAW)
	for i: int in 3:
		var at := perch(i * 4) - Vector3(0, 0.04, 0)
		m.box(Vector3(HOUSE.position.x + WALL, at.y - 0.06, at.z - 0.04), Vector3(HOUSE.end.x - WALL, at.y, at.z + 0.04), WorkshopModels.LIGHT, true)


## Where the birds sleep: three perches one above the other, four places on each and then between them.
static func perch(i: int) -> Vector3:
	@warning_ignore("integer_division")
	var row := i / 4 % 3
	return Vector3(HOUSE.position.x + 0.45 + (i % 4) * 0.66 + (0.33 if i >= 12 else 0.0), DECK + 0.3 + row * 0.28, HOUSE.end.y - 0.95 - row * 0.5)
