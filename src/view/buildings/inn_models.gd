class_name InnModels
extends RefCounted
## The inn in the middle of the settlement after assets/concepts/buildings/inn_v01.jpg: a long house of stone and timber with a
## half-hipped roof of mossy shingles, a gabled wing with a balcony, a covered porch with flower boxes along the front, a round
## bakehouse with a glowing oven, and behind it all a roofed skittle alley. In the yard a linden tree with a bench around it, a long
## table, a draughts board and a well. The plot is no rectangle: two corners stay free. InnWork says who does what where.

const INN := &"inn"
const HALL := Rect2(-3.4, -4.2, 7.0, 4.4)
const WING := Rect2(-6.9, -4.2, 3.5, 5.4)
const STONE_TOP := 2.62
const TOP := 4.25
## How far the storey above stands out over the stones.
const OUT := 0.14
## Height over the eaves at which the right end of the roof turns into a hip.
const HIP := 1.15
## The floor of the porch and of the rooms.
const FLOOR := 0.55
const PORCH := Rect2(-3.4, 0.2, 7.0, 1.85)
const PORCH_TOP := 2.42
const STEP_HALF := 1.05
const DOOR_HALF := 0.62
const DOOR_TOP := 2.5
const OVEN := Vector3(5.3, 0.0, -1.7)
const OVEN_R := 1.72
const OVEN_TOP := 2.3
## The skittle alley: its floor, where the pins stand and where one throws from.
const ALLEY := Rect2(-3.7, -6.7, 10.4, 2.1)
const ALLEY_FLOOR := 0.33
const LANE_Z := -5.65
const PINS_X := -2.5
const THROW_X := 5.5
const LINDEN := Vector3(-4.9, 0.0, 4.25)
const BENCH_R := 1.0
const BENCH := 0.45
const DRAUGHTS := Vector2(-2.1, 5.7)
const DRAUGHTS_IN := Vector2(-2.0, -3.3)
const BOARD_TOP := 0.72
const BOARD_AWAY := 0.8
## The long tables lie along x.
const TABLE := Vector2(2.7, 5.15)
const TABLE_IN := Vector2(1.95, -1.3)
const STOOL := Vector2(-2.75, 1.2)
const STOOL_IN := Vector2(-2.6, -0.55)
const TAP := Vector2(-1.55, 0.72)
## In good weather the armchair stands in the sun beside the steps.
const CHAIR := Vector2(2.75, 2.75)
const CHAIR_IN := Vector2(-0.45, -3.3)
const HEARTH := Vector3(0.95, 0.0, -3.6)
const BENCH_IN := Vector2(3.22, -3.0)
const WELL := Vector3(6.2, 0.0, 2.75)
const PLOTS: Array[Rect2] = [Rect2(-4.25, -6.8, 11.5, 2.05), Rect2(-7.25, -4.75, 14.5, 8.6), Rect2(-7.25, 3.85, 12.5, 2.95)]
const MOSS: Array[Color] = [Color("#6b7a34", 0.0), Color("#7a8a3c", 0.0)]
const LINDEN_LEAVES: Array[Color] = [Color("#5f8a30", 1.0), Color("#6b9838", 1.0), Color("#547c2a", 1.0)]
const PATCHES: Array[Color] = [Color("#b5533c", 0.0), Color("#d9a83c", 0.0), Color("#5b7f9b", 0.0), Color("#7d8f4a", 0.0)]


static func has(def: BuildingDef) -> bool:
	return def.id == INN


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.plaster = Color("#ecd9a6", 0.0) if which == 0 else Color("#f1e6cc", 0.0)
	s.roof = LeatherModels._shingles([Color("#6e4a30"), Color("#7b5638"), Color("#62402a"), Color("#865f40")] if which == 0
		else [Color("#85492f"), Color("#925539"), Color("#784029"), Color("#a06244")])
	s.shutter = Color("#6e4a2e", 0.0)


static func hearth() -> Vector3:
	return HEARTH + Vector3(0, FLOOR, 0)


static func chimney_top() -> Vector3:
	return Vector3(HEARTH.x, _ridge() + 0.95, HEARTH.z)


static func _ridge() -> float:
	return TOP + HALL.size.y * 0.5 + OUT


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	ground(m, b, detail)
	_porch_floor(m, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_dusk(m)
	_bakehouse(m, s, detail, 1.0)
	_alley(m, detail, 1.0)
	_above(m, s, detail, 1.0)
	_porch(m, s, detail)
	_yard(m, detail)


## What one sees through the open door while the roof is on.
static func _dusk(m: MeshBuilder) -> void:
	var y := FLOOR + 0.012
	m.quad(Vector3(-0.9, y, -1.7), Vector3(0.9, y, -1.7), Vector3(0.9, y, 0.1), Vector3(-0.9, y, 0.1), Vector3.UP, Color("#6a4c33", 0.0))
	m.quad(Vector3(-0.9, y, -1.7), Vector3(0.9, y, -1.7), Vector3(0.9, 2.6, -1.7), Vector3(-0.9, 2.6, -1.7), Vector3.BACK, Color("#4a3426", 0.0))
	m.quad(Vector3(-0.35, 1.45, -1.69), Vector3(0.35, 1.45, -1.69), Vector3(0.35, 2.15, -1.69), Vector3(-0.35, 2.15, -1.69), Vector3.BACK, Color("#d98a3c", HouseModels.GLASS))


## "base", "walls" and "roof" for BuildingModels.parts(): the storey above and the porch's roof go away together.
static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	ground(base, b, true)
	_porch_floor(base, true)
	_bakehouse(base, s, true, 1.0)
	_alley(base, true, 1.0)
	_yard(base, true)
	var from := base.colors.size()
	_inside(base)
	WorkshopModels._mark(base, from)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true, true)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_above(roof, s, true, 1.0)
	_porch(roof, s, true)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	ground(m, b, true)
	_linden(m, true)
	if progress < 0.12:
		for r: Rect2 in [HALL, WING, Rect2(-3.5, -6.5, 10.0, 1.7)]:
			var plot := MeshBuilder.new()
			HouseModels._plot(plot, r)
			m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	var up := clampf((progress - 0.08) / 0.36, 0.15, 1.0)
	for side: int in 4:
		_walls(m, s, side, true, false, up)
	_bakehouse(m, s, true, clampf((progress - 0.15) / 0.5, 0.1, 1.0))
	if progress >= 0.44:
		_frame(m, s, clampf((progress - 0.4) / 0.16, 0.25, 1.0))
	if progress >= 0.5:
		_porch_floor(m, true)
	if progress >= 0.55:
		_alley(m, true, clampf((progress - 0.5) / 0.4, 0.1, 1.0))
	if progress >= 0.62:
		_above(m, s, true, clampf((progress - 0.55) / 0.42, 0.1, 0.92))


## Posts and beams of the storey above, before its walls are filled.
static func _frame(m: MeshBuilder, s: WorkshopModels.Look, up: float) -> void:
	for r: Rect2 in [HALL, WING]:
		for side: int in 4:
			var f := HouseModels.Face.new(r.grow(OUT), side)
			for i: int in 4:
				var u := lerpf(-f.half + 0.1, f.half - 0.1, i / 3.0)
				HouseModels._plate(m, f, u - 0.08, u + 0.08, STONE_TOP, lerpf(STONE_TOP, TOP, up), -0.14, 0.02, s.timber)
			HouseModels._plate(m, f, -f.half, f.half, STONE_TOP, STONE_TOP + 0.18, -0.14, 0.04, s.timber)
			if up >= 1.0:
				HouseModels._plate(m, f, -f.half, f.half, TOP - 0.16, TOP, -0.14, 0.04, s.timber)


# --- ground -------------------------------------------------------------------------------------------------

static func ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	var y := BuildingModels.FLOOR_Y
	for i: int in PLOTS.size():
		var r := PLOTS[i]
		if not detail:
			m.box(Vector3(r.position.x, drop, r.position.y), Vector3(r.end.x, y - 0.02, r.end.y), HouseModels.STONES[0])
		m.quad(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y), Vector3.UP, WorkshopModels.GRASS)
	if not detail:
		return
	var rng := HouseModels._dice(170, 3)
	for i: int in PLOTS.size():
		for side: int in 4:
			var f := HouseModels.Face.new(PLOTS[i], side)
			HouseModels._stones(m, f, f.half, drop, y - 0.005 * i, -0.004 * i, 0.3, rng)
	# trodden earth around the tree, before the oven and under the tables
	for r: Rect2 in [Rect2(-6.3, 2.9, 2.9, 2.8), Rect2(-6.6, 3.4, 3.5, 1.8), Rect2(-3.3, 4.7, 2.3, 1.8), Rect2(1.2, 4.0, 3.2, 2.3), Rect2(4.0, 0.0, 2.8, 2.0), Rect2(3.6, 1.6, 2.0, 2.0)]:
		m.quad(Vector3(r.position.x, y + 0.006, r.position.y), Vector3(r.end.x, y + 0.006, r.position.y), Vector3(r.end.x, y + 0.006, r.end.y), Vector3(r.position.x, y + 0.006, r.end.y), Vector3.UP, HouseModels.EARTH)
	# the cobbled path to the steps
	var z := 2.6
	var row := 0
	while z < 6.7:
		var wide := 1.05 + 0.12 * sin(row * 1.7)
		var x := -wide - 0.12 * (row % 2)
		while x < wide:
			var w := rng.randf_range(0.26, 0.44)
			if rng.randf() < 0.95:
				m.box(Vector3(x + 0.015, y - 0.01, z + 0.015), Vector3(x + w - 0.015, y + rng.randf_range(0.016, 0.034), z + 0.3), WorkshopModels._tint(HouseModels.STONES[rng.randi() % 4], rng.randf_range(1.0, 1.16)))
			x += w
		z += 0.315
		row += 1
	# tufts and leaves of herbs
	for i: int in 30:
		var p := Vector2(rng.randf_range(-7.1, 7.1), rng.randf_range(1.5, 6.6))
		if absf(p.x) < 1.6 or p.x > 5.0 and p.y > 3.7 or p.x > -3.6 and p.x < 3.8 and p.y < 2.4 or p.distance_to(Vector2(LINDEN.x, LINDEN.z)) < 1.4:
			continue
		var tall := rng.randf_range(0.07, 0.17)
		m.box(Vector3(p.x - 0.03, y, p.y - 0.03), Vector3(p.x + 0.03, y + tall, p.y + 0.03), WorkshopModels.GRASS)
		m.box(Vector3(p.x + 0.05, y, p.y - 0.01), Vector3(p.x + 0.09, y + tall * 0.7, p.y + 0.03), WorkshopModels.GRASS)


# --- the ground floor ---------------------------------------------------------------------------------------

static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool, up := 1.0) -> void:
	var low := BuildingModels.FLOOR_Y
	var top := lerpf(low + 0.3, STONE_TOP, up)
	match side:
		0:
			var f := BreweryModels._stone(m, HALL, 0, low, top, detail, 170)
			if inside:
				_lining(m, f, s)
		1:
			var f := BreweryModels._stone(m, WING, 1, low, top, detail, 171)
			if up >= 1.0:
				for u: float in [-1.4, 1.1]:
					BreweryModels._small_window(m, f, u, 1.45, s, detail)
				if inside:
					_lining(m, f, s)
		3:
			var f := BreweryModels._stone(m, Rect2(WING.position.x, HALL.position.y, HALL.end.x - WING.position.x, HALL.size.y), 3, low, top, detail, 172)
			if up >= 1.0:
				for u: float in [-3.35, 1.1, 3.5]:
					BreweryModels._small_window(m, f, u, 1.45, s, detail)
				if inside:
					_lining(m, f, s)
		2:
			var wing := BreweryModels._stone(m, WING, 2, low, top, detail, 174)
			# the corner beside the porch
			BreweryModels._stone(m, Rect2(WING.position.x, 0.02, WING.size.x, 1.18), 0, low, top, detail, 175)
			var left := BreweryModels._stone(m, Rect2(HALL.position.x, HALL.position.y, -DOOR_HALF - HALL.position.x, HALL.size.y), 2, low, top, detail, 176)
			var right := BreweryModels._stone(m, Rect2(DOOR_HALF, HALL.position.y, HALL.end.x - DOOR_HALF, HALL.size.y), 2, low, top, detail, 177)
			if up < 1.0:
				return
			var f := HouseModels.Face.new(Rect2(-DOOR_HALF, HALL.position.y, DOOR_HALF * 2.0, HALL.size.y), 2)
			HouseModels._plate(m, f, -DOOR_HALF, DOOR_HALF, DOOR_TOP, STONE_TOP, -BuildingModels.WALL, 0.0, HouseModels.STONES[1])
			_door(m, f, s, detail)
			for u: float in [-0.85, 0.85]:
				TavernModels._lattice(m, wing, u, 1.35, 0.6, 0.85, s, detail)
			TavernModels._lattice(m, left, -0.55, 1.4, 0.6, 0.8, s, detail)
			TavernModels._lattice(m, right, 0.1, 1.4, 0.6, 0.8, s, detail)
			TavernModels._lattice(m, right, 1.05, 1.4, 0.6, 0.8, s, detail)
			if inside:
				for g: HouseModels.Face in [wing, left, right]:
					_lining(m, g, s)


static func _lining(m: MeshBuilder, f: HouseModels.Face, s: WorkshopModels.Look) -> void:
	TavernModels._lining(m, f, s)


## Two heavy leaves folded back under an arch of stones.
static func _door(m: MeshBuilder, f: HouseModels.Face, s: WorkshopModels.Look, detail: bool) -> void:
	for way: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, way * (DOOR_HALF + 0.09) - 0.11, way * (DOOR_HALF + 0.09) + 0.11, FLOOR, DOOR_TOP - 0.1, -BuildingModels.WALL - 0.02, 0.1, BreweryModels.ASHLAR)
		var a := minf(way * (DOOR_HALF + 0.2), way * (DOOR_HALF + 0.76))
		HouseModels._plate(m, f, a, a + 0.56, FLOOR + 0.04, DOOR_TOP - 0.16, 0.06, 0.13, WorkshopModels.WOOD)
		if detail:
			for k: int in 2:
				HouseModels._plate(m, f, a + 0.18 + k * 0.19, a + 0.195 + k * 0.19, FLOOR + 0.04, DOOR_TOP - 0.16, 0.13, 0.136, WorkshopModels._tint(WorkshopModels.WOOD, 0.62))
			for y: float in [0.9, 2.0]:
				HouseModels._plate(m, f, a + 0.03, a + 0.53, y, y + 0.075, 0.13, 0.15, HouseModels.IRON)
			HouseModels._plate(m, f, minf(way * DOOR_HALF, way * (DOOR_HALF - 0.2)), maxf(way * DOOR_HALF, way * (DOOR_HALF - 0.2)), DOOR_TOP - 0.14, DOOR_TOP, -BuildingModels.WALL, 0.09, BreweryModels.ASHLAR)
	HouseModels._plate(m, f, -DOOR_HALF - 0.18, DOOR_HALF + 0.18, DOOR_TOP - 0.03, DOOR_TOP + 0.16, -BuildingModels.WALL - 0.02, 0.12, BreweryModels.ASHLAR)


# --- the porch ----------------------------------------------------------------------------------------------

static func _porch_floor(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := PORCH
	if not detail:
		m.box(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, FLOOR, r.end.y), WorkshopModels.LIGHT)
	else:
		var rng := HouseModels._dice(178, 4)
		var n := 26
		for i: int in n:
			var x := lerpf(r.position.x, r.end.x, float(i) / n)
			m.box(Vector3(x + 0.008, FLOOR - 0.06, r.position.y - 0.2), Vector3(x + r.size.x / n - 0.008, FLOOR + 0.004 * (i % 2), r.end.y + 0.03), WorkshopModels._tint(WorkshopModels.LIGHT, rng.randf_range(0.86, 1.06)))
		for side: int in [0, 2]:
			var f := HouseModels.Face.new(Rect2(r.position.x, r.position.y, r.size.x, r.size.y - 0.04), side)
			HouseModels._stones(m, f, f.half, y, FLOOR - 0.06, 0.0, 0.2, rng)
	for i: int in 2:
		m.box(Vector3(-STEP_HALF - 0.12 * i, y - 0.02, r.end.y + i * 0.3), Vector3(STEP_HALF + 0.12 * i, FLOOR - 0.1 * (i + 1), r.end.y + 0.3 + i * 0.3), WorkshopModels._tint(HouseModels.STONES[3], 1.0 + 0.06 * i))


static func _porch(m: MeshBuilder, s: WorkshopModels.Look, detail: bool) -> void:
	var z := PORCH.end.y - 0.12
	var posts: Array[float] = [-3.28, -STEP_HALF - 0.1, STEP_HALF + 0.1, 3.48]
	for x: float in posts:
		m.box(Vector3(x - 0.09, FLOOR, z - 0.09), Vector3(x + 0.09, PORCH_TOP, z + 0.09), s.timber)
		if detail:
			m.box(Vector3(x - 0.13, FLOOR, z - 0.13), Vector3(x + 0.13, FLOOR + 0.16, z + 0.13), s.timber)
			m.box(Vector3(x - 0.12, PORCH_TOP - 0.62, z - 0.12), Vector3(x + 0.12, PORCH_TOP - 0.54, z + 0.12), s.timber, true)
			for way: float in [-1.0, 1.0]:
				if absf(x + way * 0.4) < 3.5:
					m.beam(Vector3(x, PORCH_TOP - 0.5, z), Vector3(x + way * 0.42, PORCH_TOP - 0.02, z), 0.1, s.timber)
	m.box(Vector3(PORCH.position.x, PORCH_TOP - 0.02, z - 0.1), Vector3(PORCH.end.x + 0.05, PORCH_TOP + 0.14, z + 0.1), s.timber, true)
	_lean_roof(m, s, PORCH.position.x + 0.02, PORCH.end.x + 0.3, Vector2(HALL.end.y + OUT, 3.12), Vector2(PORCH.end.y + 0.32, PORCH_TOP + 0.02), detail)
	if not detail:
		return
	# rails with flower boxes, and lanterns at the steps
	for span: Array in [[posts[0], posts[1]], [posts[2], posts[3]]]:
		var a: float = span[0]
		var b: float = span[1]
		for y: float in [FLOOR + 0.14, FLOOR + 0.74]:
			m.box(Vector3(a, y, z - 0.045), Vector3(b, y + 0.09, z + 0.045), WorkshopModels.WOOD, true)
		var n := roundi((b - a) / 0.2)
		for i: int in range(1, n):
			var x := lerpf(a, b, float(i) / n)
			m.box(Vector3(x - 0.03, FLOOR + 0.2, z - 0.03), Vector3(x + 0.03, FLOOR + 0.75, z + 0.03), WorkshopModels.LIGHT)
		_flower_box(m, Vector3((a + b) * 0.5 - 0.55, FLOOR + 0.52, z + 0.05), 0.45)
		_flower_box(m, Vector3((a + b) * 0.5 + 0.55, FLOOR + 0.52, z + 0.05), 0.45)
	for y: float in [FLOOR + 0.14, FLOOR + 0.74]:
		m.box(Vector3(3.44, y, 0.2), Vector3(3.53, y + 0.09, z), WorkshopModels.WOOD, true)
	for i: int in 7:
		m.box(Vector3(3.455, FLOOR + 0.2, 0.4 + i * 0.2), Vector3(3.515, FLOOR + 0.75, 0.46 + i * 0.2), WorkshopModels.LIGHT)
	for x: float in [posts[1], posts[2]]:
		m.box(Vector3(x - 0.015, PORCH_TOP - 0.3, z + 0.06), Vector3(x + 0.015, PORCH_TOP - 0.27, z + 0.3), HouseModels.IRON, true)
		TavernModels._lamp(m, Vector3(x, PORCH_TOP - 0.26, z + 0.27), true)


static func _flower_box(m: MeshBuilder, at: Vector3, half: float) -> void:
	var f := HouseModels.Face.new(Rect2(-1, -1, 2, 2), 2)
	f.origin = Vector3(at.x, 0, at.z)
	HouseModels._plate(m, f, -half, half, at.y, at.y + 0.2, 0.0, 0.26, WorkshopModels.WOOD)
	HouseModels._flowers(m, f, 0.0, at.y + 0.2, half * 1.9, 0.27)


## Shingles between a wall and a beam: high and low are (z, y).
static func _lean_roof(m: MeshBuilder, s: WorkshopModels.Look, x0: float, x1: float, high: Vector2, low: Vector2, detail: bool) -> void:
	var rows := 6 if detail else 3
	var rng := HouseModels._dice(179, 6)
	var tall := (high.y - low.y) / rows
	for i: int in rows:
		var z := lerpf(low.x, high.x, float(i) / rows)
		var back := lerpf(low.x, high.x, (i + 1.0) / rows)
		_row(m, s, Vector3(x0, low.y + i * tall, z), Vector3(x1, low.y + i * tall, z), Vector3(0, 0, back - z), tall, detail, rng)
		for x: float in [x0, x1]:
			var n := Vector3(-1 if x == x0 else 1, 0, 0)
			m.quad(Vector3(x, low.y + i * tall - 0.05, z), Vector3(x, low.y + (i + 1) * tall, z), Vector3(x, low.y + (i + 1) * tall, back), Vector3(x, low.y + (i + 1) * tall - 0.05, back), n, HouseModels._shade(s.roof[i % 3], 0.86))
	m.quad(Vector3(x0, low.y, low.x), Vector3(x1, low.y, low.x), Vector3(x1, high.y - 0.04, high.x), Vector3(x0, high.y - 0.04, high.x), Vector3(0, -1, 0), HouseModels._shade(s.roof[2], 0.7))


## One course of shingles from a to b: its front, and the top reaching back to the next course. Some have moss on them.
static func _row(m: MeshBuilder, s: WorkshopModels.Look, a: Vector3, b: Vector3, back: Vector3, tall: float, detail: bool, rng: RandomNumberGenerator) -> void:
	var long := a.distance_to(b)
	if long < 0.02:
		return
	var way := (b - a) / long
	var n := -back.normalized()
	var up := Vector3(0, tall, 0)
	var from := 0.0
	while from < long - 0.01:
		var to := long
		var c := s.roof[1]
		if detail:
			to = from + rng.randf_range(0.35, 0.8)
			if to > long - 0.25:
				to = long
			c = HouseModels._shade(s.roof[rng.randi() % s.roof.size()], rng.randf_range(0.95, 1.05))
			if rng.randf() < 0.13:
				to = minf(to, from + rng.randf_range(0.12, 0.3))
				c = WorkshopModels._tint(MOSS[rng.randi() % 2], rng.randf_range(0.85, 1.0))
		var p := a + way * from
		var q := a + way * to
		m.quad(p, q, q + up, p + up, n, HouseModels._shade(c, 0.86))
		m.quad(p + up, q + up, q + up + back, p + up + back, Vector3.UP, c)
		from = to


# --- the storey above and the roofs -------------------------------------------------------------------------

static func _above(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var hall := HALL.grow(OUT)
	var wing := WING.grow(OUT)
	for side: int in 4:
		if side != 1:
			_storey(m, s, HouseModels.Face.new(hall, side), side, detail, false)
		_storey(m, s, HouseModels.Face.new(wing, side), side, detail, true)
	for r: Rect2 in [hall, wing]:
		m.quad(Vector3(r.position.x, STONE_TOP, r.position.y), Vector3(r.end.x, STONE_TOP, r.position.y), Vector3(r.end.x, STONE_TOP, r.end.y), Vector3(r.position.x, STONE_TOP, r.end.y), Vector3.DOWN, WorkshopModels._tint(WorkshopModels.WOOD, 0.62))
	if share < 0.35:
		return
	# the wing: a plain gable to the front, not as high as the long house
	var one := MeshBuilder.new()
	var half := wing.size.x * 0.5
	HouseModels._slopes(one, s, half + HouseModels.EAVES, TOP - HouseModels.EAVES + 0.08, wing.size.y * 0.5 + 0.28, 0.0, 1.0, detail, share, HouseModels._dice(180, 5), 0.25)
	m.append(one, GranaryModels._roof_place(wing, false))
	for side: int in [2, 3]:
		HouseModels._gable(m, s, HouseModels.Face.new(wing, side), TOP, detail)
	_long_roof(m, s, detail, share)
	HouseModels._chimney(m, Vector2(HEARTH.x, HEARTH.z), TOP, _ridge() + 0.75, detail)
	if share >= 1.0:
		_balcony(m, s, HouseModels.Face.new(wing, 2), detail)
		if detail:
			_sign(m)


## The roof of the long house: from the ridge of the wing to a hip that begins half way up.
static func _long_roof(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var r := HALL.grow(OUT)
	var eaves := HouseModels.EAVES
	var half := r.size.y * 0.5 + eaves
	var low := TOP - eaves + 0.08
	var step := 0.25 if detail else 0.5
	var rows := ceili(half / step)
	var x0 := WING.get_center().x
	var x1 := r.end.x + 0.3
	var zc := r.get_center().y
	var hip := low + eaves + HIP
	var rng := HouseModels._dice(181, 5)
	for i: int in rows:
		if i >= rows * share:
			break
		var y := low + i * step
		var out := half - i * step
		var next := maxf(out - step, 0.0)
		var end := x1 - maxf(y - hip, 0.0)
		var from := x0 if y > TOP else HALL.position.x - 0.3
		for way: float in [-1.0, 1.0]:
			_row(m, s, Vector3(from, y, zc + way * out), Vector3(end, y, zc + way * out), Vector3(0, 0, way * (next - out)), step, detail, rng)
			var inner := maxf(out - step - 0.24, 0.0)
			if detail:
				m.quad(Vector3(from, y, zc + way * out), Vector3(end, y, zc + way * out), Vector3(end, y, zc + way * inner), Vector3(from, y, zc + way * inner), Vector3.DOWN, HouseModels._shade(s.roof[2], 0.6))
			if y <= hip - 0.01:
				m.quad(Vector3(end, y, zc + way * out), Vector3(end, y + step, zc + way * out), Vector3(end, y + step, zc + way * inner), Vector3(end, y, zc + way * inner), Vector3.RIGHT, HouseModels._shade(s.roof[i % 3], 0.88))
		if y > hip - 0.01:
			if y - step <= hip - 0.01:
				m.quad(Vector3(end, y, zc - out), Vector3(x1, y, zc - out), Vector3(x1, y, zc + out), Vector3(end, y, zc + out), Vector3.UP, s.roof[0])
			_row(m, s, Vector3(end, y, zc - out), Vector3(end, y, zc + out), Vector3(-step, 0, 0), step, detail, rng)
			if y - step <= hip - 0.01:
				m.quad(Vector3(end, y, zc - out), Vector3(end, y, zc + out), Vector3(end - 0.5, y, zc + out), Vector3(end - 0.5, y, zc - out), Vector3.DOWN, HouseModels._shade(s.roof[2], 0.6))
	# the wall under the hip
	var f := HouseModels.Face.new(r, 0)
	var wide := f.half - HIP
	for d: float in [0.0, -BuildingModels.WALL]:
		m.quad(f.at(-f.half, TOP, d), f.at(f.half, TOP, d), f.at(wide, TOP + HIP, d), f.at(-wide, TOP + HIP, d), f.n if d == 0.0 else -f.n, HouseModels._shade(s.plaster, 0.88))
	for way: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, way * 0.9 - 0.07, way * 0.9 + 0.07, TOP, TOP + HIP, 0.0, 0.04, s.timber)
		if detail:
			m.beam(f.at(way * (f.half - 0.25), TOP + 0.1, 0.0), f.at(way * 1.0, TOP + 0.95, 0.0), 0.12, s.timber)
	TavernModels._lattice(m, f, 0.0, TOP + 0.2, 0.62, 0.72, s, detail)
	if share < 1.0:
		return
	var ridge := low + rows * step
	m.box(Vector3(x0, ridge - 0.14, zc - 0.16), Vector3(x1 - (ridge - hip) + 0.12, ridge + 0.06, zc + 0.16), HouseModels._shade(s.roof[2], 0.95), true)
	var dormers := MeshBuilder.new()
	for x: float in [-1.55, 1.35]:
		HouseModels._dormer(dormers, s, x, -1.0, half - eaves, TOP - 0.2, detail)
	m.append(dormers, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0, zc)))


static func _storey(m: MeshBuilder, s: WorkshopModels.Look, f: HouseModels.Face, side: int, detail: bool, wing: bool) -> void:
	var a := f.at(-f.half, STONE_TOP, -0.12)
	var b := f.at(f.half, TOP, 0.0)
	m.box(a.min(b), a.max(b), s.plaster)
	HouseModels._plate(m, f, -f.half, f.half, STONE_TOP - 0.02, STONE_TOP + 0.16, 0.0, 0.07, s.timber)
	HouseModels._plate(m, f, -f.half, f.half, TOP - 0.15, TOP, 0.0, 0.06, s.timber)
	var at: Array[float] = []
	var low := 3.2
	if wing:
		at.assign([[2.3], [-1.3, 1.3], [-1.15, 1.15], [0.0]][side])
		low = 3.05
	else:
		at.assign([[-1.0, 1.0], [], [-1.7, 1.2], [-2.0, 0.4, 2.4]][side])
	var high := 0.72
	for u: float in at:
		TavernModels._lattice(m, f, u, low if side != 2 or wing else 3.32, 0.62, high if side != 2 or wing else 0.62, s, detail)
	for u: float in [-f.half + 0.1, f.half - 0.1]:
		HouseModels._plate(m, f, u - 0.1, u + 0.1, STONE_TOP, TOP, 0.0, 0.065, s.timber)
	if not detail:
		return
	for u: float in at:
		for way: float in [-1.0, 1.0]:
			if absf(u + way * 0.52) < f.half - 0.15:
				HouseModels._plate(m, f, u + way * 0.52 - 0.06, u + way * 0.52 + 0.06, STONE_TOP + 0.1, TOP - 0.1, 0.0, 0.05, s.timber)
	for way: float in [-1.0, 1.0]:
		if side != 2 or not wing:
			m.beam(f.at(way * (f.half - 0.2), TOP - 0.2, 0.0), f.at(way * (f.half - 0.62), STONE_TOP + 0.15, 0.0), 0.11, s.timber)
	var n := maxi(roundi(f.half * 1.6), 3)
	for i: int in n:
		var u := lerpf(-f.half + 0.25, f.half - 0.25, i / (n - 1.0))
		HouseModels._plate(m, f, u - 0.07, u + 0.07, STONE_TOP - 0.16, STONE_TOP, -0.15, 0.05, s.timber)


## A door to nowhere but the view, and a railing.
static func _balcony(m: MeshBuilder, s: WorkshopModels.Look, f: HouseModels.Face, detail: bool) -> void:
	var y := STONE_TOP + 0.1
	HouseModels._plate(m, f, -0.36, 0.36, y, TOP - 0.18, 0.0, 0.05, WorkshopModels.WOOD)
	HouseModels._plate(m, f, -1.62, 1.62, y - 0.12, y, 0.0, 0.78, WorkshopModels.LIGHT)
	HouseModels._plate(m, f, -1.62, 1.62, y + 0.62, y + 0.71, 0.68, 0.78, WorkshopModels.WOOD)
	if not detail:
		HouseModels._plate(m, f, -1.62, 1.62, y, y + 0.62, 0.71, 0.75, WorkshopModels.LIGHT)
		return
	for way: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, way * 0.41 - 0.05, way * 0.41 + 0.05, y, TOP - 0.13, 0.0, 0.09, s.timber)
		HouseModels._plate(m, f, way * 1.58 - 0.05, way * 1.58 + 0.05, y - 0.1, y + 0.76, 0.68, 0.79, WorkshopModels.WOOD)
		HouseModels._plate(m, f, way * 1.58 - 0.035, way * 1.58 + 0.035, y + 0.62, y + 0.7, 0.0, 0.7, WorkshopModels.WOOD)
		m.beam(f.at(way * 1.3, y - 0.62, 0.0), f.at(way * 1.3, y - 0.12, 0.6), 0.1, s.timber)
		for d: float in [0.2, 0.42]:
			HouseModels._plate(m, f, way * 1.58 - 0.025, way * 1.58 + 0.025, y, y + 0.62, d, d + 0.05, WorkshopModels.LIGHT)
	for i: int in 15:
		var u := lerpf(-1.42, 1.42, i / 14.0)
		HouseModels._plate(m, f, u - 0.028, u + 0.028, y, y + 0.62, 0.71, 0.76, WorkshopModels.LIGHT)
	HouseModels._plate(m, f, 0.2, 0.27, y + 0.6, y + 0.68, 0.05, 0.08, HouseModels.IRON)
	_flower_box(m, f.at(0.0, y + 0.44, 0.79), 0.8)


## A round board on an iron arm at the corner of the wing: a cat asleep on a mug's foam. It is carved, so it eats no fish.
static func _sign(m: MeshBuilder) -> void:
	var at := Vector3(WING.end.x + 0.08, 1.78, WING.end.y + 0.42)
	m.box(Vector3(at.x - 0.03, 2.3, WING.end.y - 0.1), Vector3(at.x + 0.03, 2.36, at.z + 0.4), HouseModels.IRON, true)
	m.beam(Vector3(at.x, 2.05, WING.end.y), Vector3(at.x, 2.32, at.z - 0.05), 0.04, HouseModels.IRON)
	var one := MeshBuilder.new()
	BreweryModels._ring(one, Vector3.ZERO, -0.035, 0.035, 0.4, WorkshopModels.WOOD)
	BreweryModels._ring(one, Vector3.ZERO, -0.05, 0.05, 0.33, WorkshopModels.PALE)
	m.append(one, Transform3D(Basis(Vector3.BACK, PI * 0.5), at))
	for z: float in [-0.2, 0.2]:
		m.box(at + Vector3(-0.012, 0.3, z - 0.012), at + Vector3(0.012, 0.54, z + 0.012), HouseModels.IRON)
	for way: float in [-1.0, 1.0]:
		for part: Array in [[-0.13, 0.13, -0.24, 0.02, Color("#c98a45", 0.0)], [0.13, 0.19, -0.18, -0.04, Color("#a86f34", 0.0)], [-0.17, 0.17, 0.02, 0.08, Color("#fbf6e8", 0.0)],
				[-0.14, 0.09, 0.08, 0.17, Color("#5a4030", 0.0)], [0.04, 0.16, 0.08, 0.2, Color("#5a4030", 0.0)], [0.05, 0.08, 0.2, 0.24, Color("#5a4030", 0.0)], [0.12, 0.15, 0.2, 0.24, Color("#5a4030", 0.0)], [-0.2, -0.13, 0.08, 0.12, Color("#5a4030", 0.0)]]:
			var x := at.x + way * 0.05
			var u0: float = -way * float(part[0])
			var u1: float = -way * float(part[1])
			m.box(Vector3(minf(x, x + way * 0.025), at.y + float(part[2]), at.z + minf(u0, u1)), Vector3(maxf(x, x + way * 0.025), at.y + float(part[3]), at.z + maxf(u0, u1)), part[4], true)


# --- the bakehouse ------------------------------------------------------------------------------------------

## up: how much of it stands (0..1). The mouth of its oven looks to the yard.
static func _bakehouse(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, up: float) -> void:
	var one := MeshBuilder.new()
	var y0 := BuildingModels.FLOOR_Y
	var y1 := lerpf(y0 + 0.2, OVEN_TOP, minf(up / 0.6, 1.0))
	var rng := HouseModels._dice(182, 4)
	for side: int in 8:
		var f := WorkshopModels.Slant.new(side, OVEN_R, OVEN_R - 0.03, y0, OVEN_TOP)
		WorkshopModels._tower_stones(one, f, y0, y1, detail, rng)
		if detail:
			one.beam(f.corner(1.0, y0, 0.01), f.corner(1.0, y1, 0.01), 0.16, BreweryModels.ASHLAR)
		if up < 0.6:
			continue
		if side == 2:
			HouseModels._plate(one, f, -0.42, 0.42, 0.62, 1.7, -0.02, 0.05, BreweryModels.ASHLAR)
			HouseModels._flat(one, f, -0.27, 0.27, 0.95, 1.5, 0.056, HouseModels.HOLE)
			HouseModels._flat(one, f, -0.27, 0.27, 0.95, 1.2, 0.06, Color("#d95f22", HouseModels.GLASS))
			HouseModels._flat(one, f, -0.16, 0.16, 0.95, 1.34, 0.064, Color("#ffb94a", HouseModels.GLASS))
			HouseModels._plate(one, f, -0.46, 0.46, 0.84, 0.95, 0.0, 0.26, HouseModels.STONES[3])
			if detail:
				for u: float in [-0.34, 0.34]:
					HouseModels._plate(one, f, u - 0.08, u + 0.08, 0.95, 1.5, 0.05, 0.1, HouseModels.STONES[3])
				for k: int in 3:
					HouseModels._plate(one, f, -0.36 + k * 0.24, -0.13 + k * 0.24, 1.48 + 0.05 * (k % 2), 1.68 + 0.05 * (k % 2), 0.05, 0.11, HouseModels.STONES[3 - k % 2])
		elif side in [0, 6]:
			WorkshopModels._tower_window(one, f, 1.3, s, detail)
	if up >= 0.75:
		var rows := 9 if detail else 4
		var tall := 1.7 / rows
		for i: int in rows:
			var away := lerpf(OVEN_R + 0.34, 0.34, float(i) / rows)
			var next := lerpf(OVEN_R + 0.34, 0.34, (i + 1.0) / rows) - 0.06
			var y := OVEN_TOP - 0.1 + i * tall
			for side: int in 8:
				var f := WorkshopModels.Slant.new(side, away, away, 0.0, 1.0)
				var back := WorkshopModels.Slant.new(side, next, next, 0.0, 1.0)
				var tiles := maxi(1, roundi(f.half * 2.0 / 0.5)) if detail else 1
				for k: int in tiles:
					var a := lerpf(-1.0, 1.0, float(k) / tiles)
					var b := lerpf(-1.0, 1.0, (k + 1.0) / tiles)
					var c := s.roof[rng.randi() % s.roof.size()] if detail else s.roof[i % 2]
					one.quad(f.corner(a, y), f.corner(b, y), f.corner(b, y + tall), f.corner(a, y + tall), f.n, HouseModels._shade(c, 0.86))
					one.quad(back.corner(a, y + tall), back.corner(b, y + tall), f.corner(b, y + tall), f.corner(a, y + tall), Vector3.UP, c)
				if i == 0:
					one.quad(Vector3(0, y, 0), f.corner(-1.0, y), f.corner(1.0, y), Vector3(0, y, 0), Vector3.DOWN, HouseModels._shade(s.roof[2], 0.6))
		HouseModels._chimney(one, Vector2.ZERO, OVEN_TOP + 1.2, OVEN_TOP + 2.15, detail)
	m.append(one, Transform3D(Basis.IDENTITY, OVEN))


# --- the skittle alley --------------------------------------------------------------------------------------

## Boards on posts shade the side towards the house, the lane itself is open, so that one sees the game from above; pins and ball are drawn by the view, because they move.
static func _alley(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := ALLEY
	m.box(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, ALLEY_FLOOR - 0.02, r.end.y), WorkshopModels.WOOD)
	var strips := 7 if detail else 1
	for i: int in strips:
		var z0 := lerpf(LANE_Z - 0.62, LANE_Z + 0.62, float(i) / strips)
		m.box(Vector3(r.position.x + 0.1, ALLEY_FLOOR - 0.02, z0 + 0.004), Vector3(r.end.x - 0.1, ALLEY_FLOOR, z0 + 1.24 / strips - 0.004), WorkshopModels._tint(WorkshopModels.PLANK, 0.93 + 0.05 * (i % 3)))
	if detail:
		m.box(Vector3(4.55, ALLEY_FLOOR, LANE_Z - 0.6), Vector3(4.61, ALLEY_FLOOR + 0.006, LANE_Z + 0.6), Color("#a8452f", 0.0))
	var posts: Array[float] = [r.position.x + 0.1, -0.35, 3.1, r.end.x - 0.1]
	var back := r.position.y + 0.1
	var front := r.end.y - 0.06
	for x: float in posts:
		m.box(Vector3(x - 0.085, y, back - 0.085), Vector3(x + 0.085, lerpf(y + 0.3, 1.12, up), back + 0.085), WorkshopModels.WOOD)
		m.box(Vector3(x - 0.085, y, front - 0.085), Vector3(x + 0.085, lerpf(y + 0.3, 2.6, up), front + 0.085), WorkshopModels.WOOD)
	if up < 0.5:
		return
	# low walls: along the back, and behind the pins
	for part: Array in [[Vector3(r.position.x, y, back - 0.04), Vector3(r.end.x, 0.95, back + 0.04)], [Vector3(r.position.x + 0.05, y, back), Vector3(r.position.x + 0.13, 1.15, front)]]:
		m.box(part[0], part[1], WorkshopModels.LIGHT)
	m.box(Vector3(r.position.x, 0.95, back - 0.07), Vector3(r.end.x, 1.03, back + 0.07), WorkshopModels.WOOD, true)
	if detail:
		for i: int in 34:
			var x := r.position.x + 0.3 + i * 0.3
			m.box(Vector3(x, y, back - 0.05), Vector3(x + 0.02, 0.95, back + 0.05), WorkshopModels._tint(WorkshopModels.LIGHT, 0.7))
		# the gutter where balls roll back, balls and spare pins
		m.box(Vector3(r.position.x + 0.2, 0.62, back + 0.05), Vector3(r.end.x - 0.6, 0.68, back + 0.25), WorkshopModels.PALE, true)
		m.box(Vector3(r.position.x + 0.2, 0.68, back + 0.21), Vector3(r.end.x - 0.6, 0.74, back + 0.25), WorkshopModels.LIGHT, true)
		for i: int in 3:
			InnWork.ball(m, Vector3(5.75 - i * 0.24, 0.78, back + 0.13), i)
		InnWork.pin(m, Vector3(6.35, y + 0.08, back + 0.3))
		WorkshopModels._barrel(m, Vector3(6.95, y, front - 0.25), 0.26, 0.76)
	m.box(Vector3(r.position.x, 2.52, front - 0.07), Vector3(r.end.x, 2.66, front + 0.07), WorkshopModels.WOOD, true)
	if detail:
		for x: float in posts:
			for way: float in [-1.0, 1.0]:
				if x + way * 0.4 > r.position.x and x + way * 0.4 < r.end.x:
					m.beam(Vector3(x, 2.13, front), Vector3(x + way * 0.4, 2.55, front), 0.085, WorkshopModels.LIGHT)
		for x: float in [-1.9, 1.4, 4.7]:
			m.beam(Vector3(x, 2.1, front), Vector3(x, 2.5, front - 0.6), 0.085, WorkshopModels.LIGHT)
			TavernModels._lamp(m, Vector3(x, 2.42, front - 0.62), true)
	if up < 0.8:
		return
	# boards laid from the wall down to the back: made along z, then turned
	var one := MeshBuilder.new()
	BreweryModels._boards(one, Vector3(-front - 0.16, 2.76, r.position.x - 0.15), Vector3(-front + 0.78, 2.42, r.position.x - 0.15), r.size.x + 0.3, detail, 60)
	m.append(one, Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3.ZERO))


# --- the yard -----------------------------------------------------------------------------------------------

static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	_linden(m, detail)
	_linden_bench(m, detail)
	TavernModels._table(m, Vector3(TABLE.x, y, TABLE.y), true, detail)
	_board(m, Vector3(DRAUGHTS.x, y, DRAUGHTS.y))
	var well := MeshBuilder.new()
	BreweryModels._well(well)
	m.append(well, Transform3D(Basis.IDENTITY, WELL - BreweryModels.WELL))
	for way: float in [-1.0, 1.0]:
		m.quad(WELL + Vector3(-0.72, 1.86, 0), WELL + Vector3(0.72, 1.86, 0), WELL + Vector3(0.72, 1.42, way * 0.55), WELL + Vector3(-0.72, 1.42, way * 0.55), Vector3(0, 0.78, way * 0.62), WorkshopModels.LIGHT)
		m.quad(WELL + Vector3(-0.72, 1.83, 0), WELL + Vector3(0.72, 1.83, 0), WELL + Vector3(0.72, 1.39, way * 0.55), WELL + Vector3(-0.72, 1.39, way * 0.55), Vector3(0, -0.78, -way * 0.62), WorkshopModels.WOOD)
	if not detail:
		return
	m.box(WELL + Vector3(-0.74, 1.82, -0.06), WELL + Vector3(0.74, 1.9, 0.06), WorkshopModels.WOOD, true)
	for x: float in [-0.46, 0.46]:
		m.box(WELL + Vector3(x - 0.05, 1.4, -0.05), WELL + Vector3(x + 0.05, 1.84, 0.05), WorkshopModels.WOOD)
	TavernModels._tap(m, Vector3(TAP.x, FLOOR, TAP.y))
	TavernModels._stool(m, Vector3(STOOL.x, FLOOR, STOOL.y))
	armchair(m, Vector3(CHAIR.x, y, CHAIR.y), 0.0)
	# benches before the wing and the porch, a tub of flowers at the steps
	_back_bench(m, Vector3(-5.0, y, 1.55), 0.62)
	_back_bench(m, Vector3(2.3, FLOOR, 0.6), 0.7)
	WorkshopModels._barrel(m, Vector3(1.55, y, 2.45), 0.24, 0.42)
	for i: int in 5:
		var a := i * TAU / 5.0
		var p := Vector3(1.55 + cos(a) * 0.13, y + 0.44, 2.45 + sin(a) * 0.13)
		m.box(p + Vector3(-0.07, 0, -0.07), p + Vector3(0.07, 0.12, 0.07), HouseModels.GREEN)
		if not HouseModels.winter:
			m.box(p + Vector3(-0.04, 0.12, -0.04), p + Vector3(0.04, 0.19, 0.04), HouseModels.PETALS[i % 5])
	# firewood and barrels against the bakehouse, the hatch of the cellar
	for i: int in 9:
		var row := 0 if i < 4 else 1 if i < 7 else 2
		var k: int = i - [0, 4, 7][row]
		WorkshopModels._log(m, Vector3(4.05 + (k + row * 0.5) * 0.24, y + 0.12 + row * 0.2, 0.35), Vector3(4.05 + (k + row * 0.5) * 0.24, y + 0.12 + row * 0.2, 0.95), 0.12)
	WorkshopModels._barrel(m, Vector3(6.75, y, 0.45), 0.27, 0.8)
	WorkshopModels._barrel(m, Vector3(3.92, y, 1.35), 0.26, 0.76)
	_hatch(m, Vector3(4.75, y, 2.75))
	# the fence at the left
	for i: int in 12:
		var z := 1.9 + i * 0.4
		m.box(Vector3(-7.12, y, z - 0.055), Vector3(-7.06, y + 0.72 + 0.06 * (i % 2), z + 0.055), WorkshopModels._tint(WorkshopModels.LIGHT, 0.92 + 0.07 * (i % 3)))
	for level: float in [0.22, 0.52]:
		m.box(Vector3(-7.06, y + level, 1.8), Vector3(-7.01, y + level + 0.07, 6.4), WorkshopModels.WOOD, true)


static func _hatch(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.62, 0, -0.55), at + Vector3(0.62, 0.12, 0.55), HouseModels.STONES[1])
	for i: int in 5:
		var x := -0.52 + i * 0.21
		m.quad(at + Vector3(x + 0.006, 0.42, -0.5), at + Vector3(x + 0.2, 0.42, -0.5), at + Vector3(x + 0.2, 0.15, 0.5), at + Vector3(x + 0.006, 0.15, 0.5), Vector3(0, 0.96, 0.26), WorkshopModels._tint(WorkshopModels.LIGHT, 0.88 + 0.07 * (i % 3)))
	m.quad(at + Vector3(-0.6, 0.1, -0.52), at + Vector3(0.6, 0.1, -0.52), at + Vector3(0.6, 0.44, -0.52), at + Vector3(-0.6, 0.44, -0.52), Vector3.FORWARD, HouseModels.STONES[0])
	for way: float in [-1.0, 1.0]:
		m.quad(at + Vector3(way * 0.56, 0.1, -0.52), at + Vector3(way * 0.56, 0.42, -0.52), at + Vector3(way * 0.56, 0.12, 0.52), at + Vector3(way * 0.56, 0.1, 0.52), Vector3(way, 0, 0), HouseModels.STONES[3])
	for z: float in [-0.25, 0.25]:
		var lift := lerpf(0.42, 0.15, z + 0.5)
		m.box(at + Vector3(-0.45, lift, z - 0.035), at + Vector3(0.45, lift + 0.03, z + 0.035), HouseModels.IRON)


## A bench with a back, its seat towards +z.
static func _back_bench(m: MeshBuilder, at: Vector3, half: float) -> void:
	for i: int in 2:
		m.box(at + Vector3(-half, BENCH - 0.05, -0.18 + i * 0.19), at + Vector3(half, BENCH, 0.0 + i * 0.19), WorkshopModels._tint(WorkshopModels.LIGHT, 0.95 + 0.08 * i), true)
		m.box(at + Vector3(-half, 0.6 + i * 0.17, -0.25), at + Vector3(half, 0.73 + i * 0.17, -0.2), WorkshopModels.LIGHT, true)
	for x: float in [-half + 0.08, half - 0.08]:
		m.box(at + Vector3(x - 0.04, 0, -0.26), at + Vector3(x + 0.04, 0.9, -0.18), WorkshopModels.WOOD)
		m.box(at + Vector3(x - 0.04, 0, 0.1), at + Vector3(x + 0.04, BENCH - 0.05, 0.18), WorkshopModels.WOOD)


## A small table with a draughts board and two stools; the pieces belong to the view.
static func _board(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.34, BOARD_TOP - 0.06, -0.34), at + Vector3(0.34, BOARD_TOP, 0.34), WorkshopModels.PALE, true)
	m.box(at + Vector3(-0.07, 0, -0.07), at + Vector3(0.07, BOARD_TOP - 0.06, 0.07), WorkshopModels.WOOD)
	m.box(at + Vector3(-0.22, 0, -0.05), at + Vector3(0.22, 0.07, 0.05), WorkshopModels.WOOD)
	m.box(at + Vector3(-0.05, 0, -0.22), at + Vector3(0.05, 0.07, 0.22), WorkshopModels.WOOD)
	m.box(at + Vector3(-0.26, BOARD_TOP, -0.26), at + Vector3(0.26, BOARD_TOP + 0.02, 0.26), Color("#e9d3a2", 0.0))
	for i: int in 32:
		@warning_ignore("integer_division")
		var row := i / 4
		var x := -0.24 + (i % 4 * 2 + row % 2) * 0.06
		var z := -0.24 + row * 0.06
		m.quad(at + Vector3(x, BOARD_TOP + 0.022, z), at + Vector3(x + 0.06, BOARD_TOP + 0.022, z), at + Vector3(x + 0.06, BOARD_TOP + 0.022, z + 0.06), at + Vector3(x, BOARD_TOP + 0.022, z + 0.06), Vector3.UP, Color("#6b4630", 0.0))
	for way: float in [-1.0, 1.0]:
		TavernModels._stool(m, at + Vector3(way * BOARD_AWAY, 0, 0))


## High back, wings and a cushion of patches; it looks to +z before it is turned.
static func armchair(m: MeshBuilder, at: Vector3, turn: float) -> void:
	var one := MeshBuilder.new()
	var cloth := Color("#8a4f3a", 0.0)
	for x: float in [-0.27, 0.27]:
		for z: float in [-0.24, 0.22]:
			one.box(Vector3(x - 0.04, 0, z - 0.04), Vector3(x + 0.04, 0.3, z + 0.04), WorkshopModels.WOOD)
	one.box(Vector3(-0.32, 0.26, -0.3), Vector3(0.32, 0.4, 0.28), cloth, true)
	one.box(Vector3(-0.32, 0.26, -0.38), Vector3(0.32, 1.28, -0.26), cloth, true)
	one.box(Vector3(-0.24, 1.28, -0.37), Vector3(0.24, 1.36, -0.27), cloth, true)
	for way: float in [-1.0, 1.0]:
		one.box(Vector3(minf(way * 0.32, way * 0.41), 0.26, -0.36), Vector3(maxf(way * 0.32, way * 0.41), 0.66, 0.26), WorkshopModels._tint(cloth, 1.1), true)
		one.box(Vector3(minf(way * 0.27, way * 0.35), 0.66, -0.34), Vector3(maxf(way * 0.27, way * 0.35), 1.22, -0.12), WorkshopModels._tint(cloth, 0.92), true)
		one.box(Vector3(minf(way * 0.31, way * 0.43), 0.66, -0.12), Vector3(maxf(way * 0.31, way * 0.43), 0.7, 0.28), WorkshopModels.WOOD, true)
	for i: int in 9:
		@warning_ignore("integer_division")
		var row := i / 3
		one.box(Vector3(-0.28 + (i % 3) * 0.187, 0.4, -0.25 + row * 0.17), Vector3(-0.1 + (i % 3) * 0.187, BENCH, -0.09 + row * 0.17), PATCHES[(i * 3 + row) % 4])
	m.append(one, Transform3D(Basis(Vector3.UP, turn), at))


static func _linden_bench(m: MeshBuilder, detail: bool) -> void:
	var one := MeshBuilder.new()
	var y := BuildingModels.FLOOR_Y
	for side: int in 8:
		var out := WorkshopModels.Slant.new(side, BENCH_R + 0.2, BENCH_R + 0.2, 0.0, 1.0)
		var inner := WorkshopModels.Slant.new(side, BENCH_R - 0.2, BENCH_R - 0.2, 0.0, 1.0)
		var middle := WorkshopModels.Slant.new(side, BENCH_R, BENCH_R, 0.0, 1.0)
		for part: Array in [[inner, middle, 0.94], [middle, out, 1.06]]:
			var a: WorkshopModels.Slant = part[0]
			var b: WorkshopModels.Slant = part[1]
			one.quad(a.corner(-0.98, y + BENCH), a.corner(0.98, y + BENCH), b.corner(0.98, y + BENCH), b.corner(-0.98, y + BENCH), Vector3.UP, WorkshopModels._tint(WorkshopModels.LIGHT, float(part[2]) + 0.05 * (side % 2)))
		one.quad(out.corner(-1.0, y + BENCH - 0.08), out.corner(1.0, y + BENCH - 0.08), out.corner(1.0, y + BENCH), out.corner(-1.0, y + BENCH), out.n, WorkshopModels.WOOD)
		if detail:
			one.beam(out.corner(1.0, y, -0.1), out.corner(1.0, y + BENCH - 0.02, -0.1), 0.09, WorkshopModels.WOOD)
			# a back of staves around the trunk
			var back := WorkshopModels.Slant.new(side, 0.62, 0.7, y, y + 0.95)
			for u: float in [-0.13, 0.13]:
				one.beam(back.at(u, y, 0.0), back.at(u, y + 0.95, 0.0), 0.12, WorkshopModels._tint(WorkshopModels.LIGHT, 0.9))
			one.beam(back.corner(-1.0, y + 0.8, 0.05), back.corner(1.0, y + 0.8, 0.05), 0.07, WorkshopModels.WOOD)
	m.append(one, Transform3D(Basis.IDENTITY, LINDEN))


## The old linden tree: a thick trunk with boughs, and a crown of leafy cubes that turns with the seasons.
static func _linden(m: MeshBuilder, detail: bool) -> void:
	var at := LINDEN + Vector3(0, BuildingModels.FLOOR_Y, 0)
	var bark := Color("#5a3f2a", 0.0)
	for part: Array in [[0.42, 0.0, 0.3], [0.33, 0.3, 1.1], [0.27, 1.1, 2.7]]:
		var r: float = part[0]
		m.box(at + Vector3(-r, part[1], -r * 0.7), at + Vector3(r, part[2], r * 0.7), bark, true)
		m.box(at + Vector3(-r * 0.7, part[1], -r), at + Vector3(r * 0.7, float(part[2]) - 0.01, r), WorkshopModels._tint(bark, 1.08), true)
	if detail:
		for i: int in 5:
			var a := i * TAU / 5.0 + 0.4
			m.beam(at + Vector3(0, 1.75, 0), at + Vector3(cos(a) * 1.15, 2.75, sin(a) * 1.15), 0.2, bark)
	var s := 0.34 if detail else 0.6
	var balls: Array[Array] = [[Vector3(0, 3.75, 0), 1.45], [Vector3(1.2, 3.35, 0.4), 0.85], [Vector3(-1.2, 3.45, 0.45), 0.85], [Vector3(0.2, 3.2, 1.25), 0.85], [Vector3(-0.3, 3.4, -1.25), 0.85], [Vector3(0.75, 4.6, -0.3), 0.8], [Vector3(-0.6, 4.7, 0.35), 0.8], [Vector3(0.9, 2.75, -0.8), 0.6], [Vector3(-0.95, 2.7, -0.5), 0.6]]
	var filled: Dictionary[Vector3i, bool] = {}
	for ball: Array in balls:
		var c: Vector3 = ball[0]
		var r: float = ball[1]
		var n := ceili(r / s)
		var middle := Vector3i((c / s).round())
		for x: int in range(-n, n + 1):
			for y: int in range(-n, n + 1):
				for z: int in range(-n, n + 1):
					var cell := middle + Vector3i(x, y, z)
					if ((Vector3(cell) + Vector3.ONE * 0.5) * s - c).length() < r and cell.y * s > 2.05:
						filled[cell] = true
	for cell: Vector3i in filled:
		var tone := LINDEN_LEAVES[absi(hash(Vector4i(cell.x, cell.y, cell.z, 7))) % 3]
		_leaf_faces(m, cell, filled, at + Vector3(cell) * s, s, tone)
	if detail:
		for p: Vector3 in [Vector3(-0.75, 2.05, 0.75), Vector3(0.85, 2.0, 0.55)]:
			m.box(at + p + Vector3(-0.01, 0, -0.01), at + p + Vector3(0.01, 0.4, 0.01), HouseModels.IRON)
			TavernModels._lamp(m, at + p + Vector3(0, 0.04, 0), true)


static func _leaf_faces(m: MeshBuilder, c: Vector3i, filled: Dictionary[Vector3i, bool], lo: Vector3, s: float, colour: Color) -> void:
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
			var k := 0.86 if axis != 1 else 1.0 if way > 0 else 0.7
			m.quad(from, from + u, from + u + v, from + v, Vector3(d), HouseModels._shade(colour, k))


# --- inside -------------------------------------------------------------------------------------------------

static func _inside(m: MeshBuilder) -> void:
	for r: Rect2 in [HALL, WING]:
		var a := r.position + Vector2(0.0 if r == HALL else 0.16, 0.16)
		var b := r.end - Vector2(0.16 if r == HALL else 0.0, 0.1)
		m.box(Vector3(a.x, BuildingModels.FLOOR_Y, a.y), Vector3(b.x, FLOOR - 0.01, b.y), WorkshopModels.WOOD)
		HouseModels._planks(m, a, b, FLOOR)
	TavernModels._table(m, Vector3(TABLE_IN.x, FLOOR, TABLE_IN.y), true, true)
	_board(m, Vector3(DRAUGHTS_IN.x, FLOOR, DRAUGHTS_IN.y))
	armchair(m, Vector3(CHAIR_IN.x, FLOOR, CHAIR_IN.y), 0.95)
	armchair(m, Vector3(2.35, FLOOR, -3.4), -0.95)
	TavernModels._stool(m, Vector3(STOOL_IN.x, FLOOR, STOOL_IN.y))
	# the big fireplace with a pot over the fire
	var fire := MeshBuilder.new()
	HouseModels._hearth(fire, Vector3.ZERO, 0.42)
	m.append(fire, Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3(1.25, 1, 1)), Vector3(HEARTH.x, FLOOR - BuildingModels.FLOOR_Y, HEARTH.z)))
	m.box(Vector3(HEARTH.x - 0.14, FLOOR + 0.5, HEARTH.z + 0.12), Vector3(HEARTH.x + 0.14, FLOOR + 0.7, HEARTH.z + 0.36), HouseModels.IRON, true)
	m.box(Vector3(HEARTH.x - 0.01, FLOOR + 0.7, HEARTH.z + 0.23), Vector3(HEARTH.x + 0.01, FLOOR + 0.95, HEARTH.z + 0.25), HouseModels.IRON)
	# a bench at the right wall, pictures over it
	_wall_bench(m)
	for i: int in 2:
		var x := -1.55 + i * 4.1
		m.box(Vector3(x - 0.26, 1.7, -4.02), Vector3(x + 0.26, 2.08, -3.97), WorkshopModels.WOOD, true)
		m.box(Vector3(x - 0.21, 1.75, -3.99), Vector3(x + 0.21, 2.03, -3.96), Color("#8fb7c9", 0.0) if i == 0 else Color("#c9b06a", 0.0))
		m.box(Vector3(x - 0.21, 1.75, -3.97), Vector3(x + 0.21, 1.85, -3.955), Color("#6f8f45", 0.0))
	_bar(m)
	# stairs up in the wing's front half, and a rack for coats beside the door
	for i: int in 8:
		var x := -6.55 + i * 0.3
		m.box(Vector3(x, FLOOR, 0.35), Vector3(x + 0.33, FLOOR + (i + 1) * 0.25, 0.98), WorkshopModels._tint(WorkshopModels.LIGHT, 0.92 + 0.07 * (i % 2)), true)
	m.box(Vector3(2.6, 1.75, -0.06), Vector3(3.35, 1.83, 0.0), WorkshopModels.WOOD, true)
	for i: int in 3:
		m.box(Vector3(2.66 + i * 0.24, 1.15, -0.17), Vector3(2.84 + i * 0.24, 1.76, -0.05), [Color("#4f6f8a", 0.0), Color("#8a4a3a", 0.0), Color("#6f7d4a", 0.0)][i], true)
	TavernModels._lamp(m, Vector3(1.95, 2.5, -1.3), true)
	TavernModels._lamp(m, Vector3(-1.9, 2.5, -1.6), true)


static func _wall_bench(m: MeshBuilder) -> void:
	var one := MeshBuilder.new()
	_back_bench(one, Vector3.ZERO, 0.62)
	m.append(one, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(BENCH_IN.x, FLOOR, BENCH_IN.y)))


## The counter stands where the wing begins; behind it barrels lie in a rack, marked with an apple or a hop cone.
static func _bar(m: MeshBuilder) -> void:
	m.box(Vector3(-3.8, FLOOR, -3.75), Vector3(-3.4, FLOOR + 0.92, -0.75), WorkshopModels.WOOD)
	m.box(Vector3(-4.6, FLOOR, -0.95), Vector3(-3.4, FLOOR + 0.92, -0.6), WorkshopModels.WOOD)
	m.box(Vector3(-3.9, FLOOR + 0.92, -3.85), Vector3(-3.28, FLOOR + 1.0, -0.5), WorkshopModels.PALE, true)
	m.box(Vector3(-4.7, FLOOR + 0.92, -1.05), Vector3(-3.9, FLOOR + 1.0, -0.5), WorkshopModels.PALE, true)
	for i: int in 9:
		m.box(Vector3(-3.41, FLOOR + 0.05, -3.6 + i * 0.31), Vector3(-3.39, FLOOR + 0.88, -3.58 + i * 0.31), WorkshopModels._tint(WorkshopModels.WOOD, 0.7))
	for i: int in 3:
		TavernModels._mug(m, Vector3(-3.55 - 0.12 * (i % 2), FLOOR + 1.0, -3.3 + i * 0.9))
		TavernModels._stool(m, Vector3(-3.0, FLOOR, -2.35 + i * 0.62))
	m.box(Vector3(-6.7, FLOOR, -3.6), Vector3(-6.62, FLOOR + 1.95, -0.6), WorkshopModels.WOOD)
	for y: float in [0.0, 0.66, 1.32, 1.95]:
		m.box(Vector3(-6.65, FLOOR + y, -3.6), Vector3(-5.85, FLOOR + y + 0.06, -0.6), WorkshopModels.LIGHT, true)
	for z: float in [-3.6, -2.13, -0.66]:
		m.box(Vector3(-6.65, FLOOR, z), Vector3(-5.85, FLOOR + 1.95, z + 0.06), WorkshopModels.LIGHT)
	for i: int in 8:
		@warning_ignore("integer_division")
		var row := i / 4
		var z := -3.18 + (i % 4) * 0.72 + (0.06 if i % 4 > 1 else 0.0)
		var one := MeshBuilder.new()
		WorkshopModels._barrel(one, Vector3.ZERO, 0.25, 0.56)
		m.append(one, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-6.5, FLOOR + 0.36 + (row + 0) * 0.66, z)))
		BreweryWork.mark(m, Vector3(-5.93, FLOOR + 0.38 + row * 0.66, z), Vector3(0, 0, -1), Vector3.RIGHT, i % 3 == 1, 1.0)
	for i: int in 7:
		TavernModels._mug(m, Vector3(-6.2, FLOOR + 1.38, -3.3 + i * 0.4))
