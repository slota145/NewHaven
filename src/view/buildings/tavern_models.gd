class_name TavernModels
extends RefCounted
## The harbour tavern after assets/concepts/port/tavern_v01.jpg: a stone ground floor under a timber-framed storey with a
## steep roof and two dormers, an eight-sided corner turret with lit windows, a low kitchen wing with brass portholes and
## its own chimney, and before all of it a terrace of boards with rope railings, two long tables, a sail on masts over the
## place where they dance, lanterns, a golden mermaid beside the door and the perch of the parrot. The front right corner
## (BuildingDef.gaps) belongs to whoever builds there. People, mugs and the parrot are drawn by TavernView.

const TAVERN := &"tavern"
const MAIN := Rect2(-6.1, -6.0, 8.8, 6.2)
## The storey above stands out a little.
const UPPER := Rect2(-6.26, -6.16, 9.12, 6.52)
const STONE_TOP := 2.62
const TOP := 4.95
const KITCHEN := Rect2(2.7, -4.95, 4.25, 4.25)
const KITCHEN_TOP := 2.55
const TURRET := Vector3(-5.1, 0.0, -0.1)
const TURRET_R := 1.36
const TURRET_TOP := 5.15
const TURRET_ROOF := 2.5
## The floor of the terrace and of the rooms.
const FLOOR := 0.42
const TERRACE := Rect2(-6.9, 0.2, 10.2, 4.85)
const STEP_HALF := 0.85
const DOOR := -1.0
const DOOR_HALF := 0.56
const DOOR_TOP := 2.36
const PLOT_BACK := Rect2(-7.25, -6.3, 14.5, 7.75)
const PLOT_FRONT := Rect2(-7.25, 1.45, 10.75, 4.85)
## The tables on the terrace, long along z, and those inside, long along x.
const TABLES: Array[Vector2] = [Vector2(-4.75, 3.3), Vector2(1.65, 3.3)]
const TABLES_IN: Array[Vector2] = [Vector2(-3.05, -1.85), Vector2(0.75, -1.85)]
const TABLE_TOP := 0.78
const BENCH := 0.45
const BENCH_AWAY := 0.72
const TABLE_HALF := 1.0
const STOOL := Vector2(-3.05, 0.95)
const STOOL_IN := Vector2(-0.5, -4.95)
const STAGE := 0.16
## The perch: its foot, and how high the bar is above the floor.
const PERCH := Vector2(0.3, 1.25)
const PERCH_HIGH := 1.18
## The barrel with the tap at the wall of the terrace.
const TAP := Vector2(2.2, 0.72)
const MASTS: Array[Vector2] = [Vector2(-2.85, 4.72), Vector2(0.75, 4.72)]
const MAST_HIGH := 3.3
const HOOK := 3.05
const HEARTH := Vector3(1.0, 0.0, -5.5)
const OVEN := Vector3(6.35, 0.0, -2.8)
const BRASS := Color("#d9a83c", 0.0)
const BRASS_DARK := Color("#a87a26", 0.0)
const GILT := Color("#e3b23f", 0.0)
const SAIL := Color("#eee0be", 0.0)
const AMBER := Color("#ffcf6a", HouseModels.GLASS)


static func has(def: BuildingDef) -> bool:
	return def.id == TAVERN


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.plaster = Color("#efe0b8", 0.0) if which == 0 else Color("#e8d3a4", 0.0)
	s.roof = LeatherModels._shingles([Color("#b2482f"), Color("#bf5437"), Color("#a23f29"), Color("#c96242")] if which == 0
		else [Color("#8f3f2c"), Color("#9c4a34"), Color("#823727"), Color("#a8573e")])
	s.shutter = Color("#6e4a2e", 0.0)


static func hearth() -> Vector3:
	return HEARTH + Vector3(0, FLOOR, 0)


static func chimney_top() -> Vector3:
	return Vector3(HEARTH.x, _ridge() + 0.95, HEARTH.z + 0.1)


static func _ridge() -> float:
	return TOP + UPPER.size.y * 0.5


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	ground(m, b, detail)
	_terrace(m, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_turret_low(m, detail, 1.0)
	_dusk(m)
	_above(m, s, detail, 1.0)
	_yard(m, detail)


## What one sees through the open door while the roof is on.
static func _dusk(m: MeshBuilder) -> void:
	var y := FLOOR + 0.012
	var a := DOOR - 0.9
	var b := DOOR + 0.9
	m.quad(Vector3(a, y, -1.7), Vector3(b, y, -1.7), Vector3(b, y, 0.1), Vector3(a, y, 0.1), Vector3.UP, Color("#6a4c33", 0.0))
	m.quad(Vector3(a, y, -1.7), Vector3(b, y, -1.7), Vector3(b, 2.5, -1.7), Vector3(a, 2.5, -1.7), Vector3.BACK, Color("#4a3426", 0.0))
	m.quad(Vector3(a + 0.55, 1.35, -1.69), Vector3(b - 0.55, 1.35, -1.69), Vector3(b - 0.55, 2.05, -1.69), Vector3(a + 0.55, 2.05, -1.69), Vector3.BACK, Color("#d98a3c", HouseModels.GLASS))


## "base", "walls" and "roof" for BuildingModels.parts(): the storey above goes away with the roof.
static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	ground(base, b, true)
	_terrace(base, true)
	_yard(base, true)
	var from := base.colors.size()
	_inside(base)
	WorkshopModels._mark(base, from)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true, true)
		if side == 1:
			_turret_low(m, true, 1.0)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_above(roof, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	ground(m, b, true)
	if progress < 0.12:
		for r: Rect2 in [MAIN, KITCHEN, Rect2(-6.9, 0.4, 10.2, 4.6)]:
			var plot := MeshBuilder.new()
			HouseModels._plot(plot, r)
			m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	var up := clampf((progress - 0.08) / 0.36, 0.15, 1.0)
	for side: int in 4:
		_walls(m, s, side, true, false, up)
	_turret_low(m, true, up)
	if progress >= 0.44:
		_frame(m, s, clampf((progress - 0.4) / 0.16, 0.25, 1.0))
	if progress >= 0.55:
		_terrace(m, true, clampf((progress - 0.5) / 0.3, 0.1, 1.0))
	if progress >= 0.62:
		_above(m, s, true, clampf((progress - 0.55) / 0.42, 0.1, 0.92))


## Posts and beams of the storey above, before its walls are filled.
static func _frame(m: MeshBuilder, s: WorkshopModels.Look, up: float) -> void:
	for side: int in 4:
		var f := HouseModels.Face.new(UPPER, side)
		for i: int in 6:
			var u := lerpf(-f.half + 0.1, f.half - 0.1, i / 5.0)
			HouseModels._plate(m, f, u - 0.08, u + 0.08, STONE_TOP, lerpf(STONE_TOP, TOP, up), -0.14, 0.02, s.timber)
		HouseModels._plate(m, f, -f.half, f.half, STONE_TOP, STONE_TOP + 0.18, -0.14, 0.04, s.timber)
		if up >= 1.0:
			HouseModels._plate(m, f, -f.half, f.half, TOP - 0.16, TOP, -0.14, 0.04, s.timber)


# --- ground -------------------------------------------------------------------------------------------------

static func ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	var y := BuildingModels.FLOOR_Y
	for r: Rect2 in [PLOT_BACK, PLOT_FRONT]:
		if not detail:
			m.box(Vector3(r.position.x, drop, r.position.y), Vector3(r.end.x, y - 0.02, r.end.y), HouseModels.STONES[0])
		m.quad(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y),
			Vector3.UP, HouseModels.EARTH)
	if not detail:
		return
	var rng := HouseModels._dice(150, 3)
	var beside := Rect2(PLOT_FRONT.end.x, PLOT_BACK.position.y, PLOT_BACK.end.x - PLOT_FRONT.end.x, PLOT_BACK.size.y)
	for edge: Array in [[PLOT_BACK, 0], [PLOT_BACK, 1], [PLOT_BACK, 3], [beside, 2], [PLOT_FRONT, 0], [PLOT_FRONT, 1], [PLOT_FRONT, 2]]:
		var f := HouseModels.Face.new(edge[0], edge[1])
		HouseModels._stones(m, f, f.half, drop, y, 0.0, 0.3, rng)
	# large flags before the kitchen and in front of the steps
	for r: Rect2 in [Rect2(3.4, -0.6, 3.7, 1.95), Rect2(-3.6, 5.2, 5.4, 1.0)]:
		var z := r.position.y
		var row := 0
		while z < r.end.y - 0.2:
			var x := r.position.x - 0.2 * (row % 2)
			while x < r.end.x - 0.15:
				var w := minf(rng.randf_range(0.45, 0.85), r.end.x - x)
				if rng.randf() < 0.9:
					m.box(Vector3(maxf(x, r.position.x) + 0.02, y - 0.01, z), Vector3(x + w - 0.02, y + 0.018, minf(z + 0.46, r.end.y)), WorkshopModels._tint(HouseModels.STONES[rng.randi() % 4], rng.randf_range(1.02, 1.16)))
				x += w
			z += 0.49
			row += 1


## Boards on short piles, posts with ropes around, and the steps.
static func _terrace(m: MeshBuilder, detail: bool, up := 1.0) -> void:
	var r := TERRACE
	var y := BuildingModels.FLOOR_Y
	if not detail:
		m.box(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, FLOOR, r.end.y), WorkshopModels.LIGHT)
	else:
		var rng := HouseModels._dice(151, 5)
		var n := 34
		for i: int in roundi(n * up):
			var x := lerpf(r.position.x, r.end.x, float(i) / n)
			var c := WorkshopModels._tint(WorkshopModels.LIGHT, rng.randf_range(0.86, 1.06))
			m.box(Vector3(x + 0.008, FLOOR - 0.06, r.position.y - 0.1), Vector3(x + r.size.x / n - 0.008, FLOOR + 0.004 * (i % 2), r.end.y + rng.randf_range(0.0, 0.05)), c)
		m.box(Vector3(r.position.x, y, r.position.y), Vector3(r.position.x + 0.1, FLOOR - 0.05, r.end.y), WorkshopModels.WOOD)
		m.box(Vector3(r.end.x - 0.1, y, r.position.y), Vector3(r.end.x, FLOOR - 0.05, r.end.y), WorkshopModels.WOOD)
		m.box(Vector3(r.position.x, y, r.end.y - 0.1), Vector3(r.end.x, FLOOR - 0.05, r.end.y), WorkshopModels.WOOD)
	if up < 1.0:
		return
	for i: int in 2:
		m.box(Vector3(DOOR - STEP_HALF, y - 0.02, r.end.y + 0.02 + i * 0.32), Vector3(DOOR + STEP_HALF, FLOOR - 0.055 - i * 0.055, r.end.y + 0.34 + i * 0.32), WorkshopModels._tint(WorkshopModels.LIGHT, 0.95 + 0.06 * i))
	# the railing: posts, and ropes hanging between them
	var lines: Array[Array] = [
		[Vector2(r.position.x + 0.1, 1.5), Vector2(r.position.x + 0.1, 3.2), Vector2(r.position.x + 0.1, r.end.y - 0.1), Vector2(-5.1, r.end.y - 0.1), Vector2(-3.4, r.end.y - 0.1), Vector2(DOOR - STEP_HALF - 0.1, r.end.y - 0.1)],
		[Vector2(DOOR + STEP_HALF + 0.1, r.end.y - 0.1), Vector2(1.45, r.end.y - 0.1), Vector2(r.end.x - 0.1, r.end.y - 0.1), Vector2(r.end.x - 0.1, 3.3), Vector2(r.end.x - 0.1, 1.7)]]
	for line: Array in lines:
		for i: int in line.size():
			var p: Vector2 = line[i]
			m.box(Vector3(p.x - 0.085, y, p.y - 0.085), Vector3(p.x + 0.085, FLOOR + 0.86, p.y + 0.085), WorkshopModels.WOOD)
			if not detail:
				continue
			m.box(Vector3(p.x - 0.1, FLOOR + 0.66, p.y - 0.1), Vector3(p.x + 0.1, FLOOR + 0.74, p.y + 0.1), HouseModels.ROPE, true)
			if i == 0:
				continue
			var q: Vector2 = line[i - 1]
			var before := Vector3(q.x, FLOOR + 0.7, q.y)
			for k: int in range(1, 7):
				var t := k / 6.0
				var at := q.lerp(p, t)
				var here := Vector3(at.x, FLOOR + 0.7 - 0.9 * t * (1.0 - t), at.y)
				m.beam(before, here, 0.045, HouseModels.ROPE)
				before = here


# --- the ground floor ---------------------------------------------------------------------------------------

static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool, up := 1.0) -> void:
	var low := BuildingModels.FLOOR_Y
	var top := lerpf(low + 0.3, STONE_TOP, up)
	if side == 0:
		# the kitchen's end wall; the wall between the rooms has a gap to walk through
		_kitchen(m, s, 0, detail, inside, up)
		var back := Rect2(MAIN.position.x, MAIN.position.y, MAIN.size.x, 1.0)
		var front := Rect2(MAIN.position.x, -4.0, MAIN.size.x, 4.2)
		BreweryModels._stone(m, back, 0, low, top, detail, 92)
		BreweryModels._stone(m, front, 0, low, top, detail, 93)
		return
	if side == 2:
		var x0 := MAIN.position.x
		var x1 := MAIN.end.x
		var left := Rect2(x0, MAIN.position.y, DOOR - DOOR_HALF - x0, MAIN.size.y)
		var right := Rect2(DOOR + DOOR_HALF, MAIN.position.y, x1 - DOOR - DOOR_HALF, MAIN.size.y)
		var fl := BreweryModels._stone(m, left, 2, low, top, detail, 94)
		var fr := BreweryModels._stone(m, right, 2, low, top, detail, 95)
		_kitchen(m, s, 2, detail, inside, up)
		if up < 1.0:
			return
		var f := HouseModels.Face.new(Rect2(DOOR - DOOR_HALF, MAIN.position.y, DOOR_HALF * 2.0, MAIN.size.y), 2)
		HouseModels._plate(m, f, -DOOR_HALF, DOOR_HALF, DOOR_TOP, STONE_TOP, -BuildingModels.WALL, 0.0, HouseModels.STONES[1])
		_door(m, f, s, detail)
		var middle := (x0 + DOOR - DOOR_HALF) * 0.5
		_porthole(m, fl, -2.72 - middle, 1.62, 0.3, detail)
		_porthole(m, fl, -3.46 - middle, 1.62, 0.3, detail)
		middle = (x1 + DOOR + DOOR_HALF) * 0.5
		_porthole(m, fr, 1.2 - middle, 1.66, 0.3, detail)
		_porthole(m, fr, 2.02 - middle, 1.66, 0.3, detail)
		if detail:
			_mermaid(m, Vector3(0.62, FLOOR + 0.62, 0.24))
			_sign(m, HouseModels.Face.new(MAIN, 2))
			# the lantern beside the door
			m.box(Vector3(-2.15, 2.2, 0.2), Vector3(-2.09, 2.26, 0.55), HouseModels.IRON, true)
			_lamp(m, Vector3(-2.12, 2.24, 0.5), true)
		if inside:
			_lining(m, fl, s)
			_lining(m, fr, s)
		return
	var f := BreweryModels._stone(m, MAIN, side, low, top, detail, 90 + side)
	if side == 3:
		_kitchen(m, s, 3, detail, inside, up)
	if up < 1.0:
		return
	if side == 1:
		_porthole(m, f, -1.9, 1.62, 0.3, detail)
		_porthole(m, f, -0.7, 1.62, 0.3, detail)
	else:
		for u: float in [-2.4, 0.2, 3.0]:
			BreweryModels._small_window(m, f, u, 1.35, s, detail)
	if inside:
		_lining(m, f, s)


## Plaster and timber on the inner side of the big room.
static func _lining(m: MeshBuilder, f: HouseModels.Face, s: WorkshopModels.Look) -> void:
	var from := m.colors.size()
	var g := f.inner()
	HouseModels._flat(m, g, -g.half, g.half, 1.15, STONE_TOP - 0.05, 0.012, s.plaster)
	var n := maxi(roundi(g.half * 2.0 / 1.9), 1)
	for i: int in n + 1:
		var u := lerpf(-g.half + 0.08, g.half - 0.08, float(i) / n)
		HouseModels._plate(m, g, u - 0.07, u + 0.07, 1.15, STONE_TOP - 0.05, 0.0, 0.05, s.timber)
	for y: float in [1.1, STONE_TOP - 0.15]:
		HouseModels._plate(m, g, -g.half, g.half, y, y + 0.11, 0.0, 0.06, s.timber)
	WorkshopModels._mark(m, from)


## Two leaves folded back against the wall.
static func _door(m: MeshBuilder, f: HouseModels.Face, s: WorkshopModels.Look, detail: bool) -> void:
	for way: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, way * (DOOR_HALF + 0.07) - 0.08, way * (DOOR_HALF + 0.07) + 0.08, FLOOR, DOOR_TOP, -BuildingModels.WALL - 0.02, 0.12, s.timber)
		var a := minf(way * (DOOR_HALF + 0.15), way * (DOOR_HALF + 0.68))
		HouseModels._plate(m, f, a, a + 0.53, FLOOR + 0.04, DOOR_TOP - 0.06, 0.1, 0.17, WorkshopModels.WOOD)
		if detail:
			for k: int in 2:
				HouseModels._plate(m, f, a + 0.17 + k * 0.18, a + 0.185 + k * 0.18, FLOOR + 0.04, DOOR_TOP - 0.06, 0.17, 0.176, WorkshopModels._tint(WorkshopModels.WOOD, 0.62))
			for y: float in [0.75, 2.0]:
				HouseModels._plate(m, f, a + 0.03, a + 0.5, y, y + 0.075, 0.17, 0.19, HouseModels.IRON)
	HouseModels._plate(m, f, -DOOR_HALF - 0.24, DOOR_HALF + 0.24, DOOR_TOP, DOOR_TOP + 0.17, -BuildingModels.WALL - 0.02, 0.16, s.timber)


## A ring of brass with screws around thick glass.
static func _porthole(m: MeshBuilder, f: HouseModels.Face, u: float, y: float, r: float, detail: bool) -> void:
	HouseModels._flat(m, f, u - r * 0.72, u + r * 0.72, y - r * 0.5, y + r * 0.5, 0.05, HouseModels.PANE)
	HouseModels._flat(m, f, u - r * 0.5, u + r * 0.5, y - r * 0.72, y + r * 0.72, 0.052, HouseModels.PANE)
	if not detail:
		return
	var n := 8
	for i: int in n:
		var a := (i + 0.5) * TAU / n
		var b := (i + 1.5) * TAU / n
		m.beam(f.at(u + cos(a) * r, y + sin(a) * r, 0.06), f.at(u + cos(b) * r, y + sin(b) * r, 0.06), 0.115, BRASS if i % 2 else WorkshopModels._tint(BRASS, 1.1))
	HouseModels._plate(m, f, u - 0.02, u + 0.02, y - r * 0.8, y + r * 0.8, 0.0, 0.07, BRASS_DARK)
	HouseModels._plate(m, f, u - r * 0.8, u + r * 0.8, y - 0.02, y + 0.02, 0.0, 0.07, BRASS_DARK)


## The kitchen: plaster on a stone foot, and its chimney outside at the end.
static func _kitchen(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool, up: float) -> void:
	var low := BuildingModels.FLOOR_Y
	var f := HouseModels.Face.new(KITCHEN, side)
	var top := lerpf(low + 0.2, KITCHEN_TOP, up)
	var foot := minf(0.85, top)
	if detail:
		HouseModels._stones(m, f, f.half, low, foot, 0.05, 0.2, HouseModels._dice(96 + side, 7))
	var a := f.at(-f.half, low, -BuildingModels.WALL)
	var b := f.at(f.half, foot, 0.0 if detail else 0.05)
	m.box(a.min(b), a.max(b), HouseModels.STONES[1])
	if top > foot:
		a = f.at(-f.half, foot, -BuildingModels.WALL)
		b = f.at(f.half, top, 0.0)
		m.box(a.min(b), a.max(b), s.plaster)
		HouseModels._plate(m, f, -f.half, f.half, foot, foot + 0.12, 0.0, 0.07, s.timber)
		HouseModels._plate(m, f, -f.half, f.half, top - 0.15, top, 0.0, 0.05, s.timber)
		for u: float in [-f.half + 0.1, f.half - 0.1]:
			HouseModels._plate(m, f, u - 0.1, u + 0.1, foot, top, 0.0, 0.06, s.timber)
	if up < 1.0:
		return
	if side == 2:
		for u: float in [-1.15, 0.0, 1.15]:
			_porthole(m, f, u, 1.62, 0.3, detail)
	elif side == 3:
		BreweryModels._small_window(m, f, 0.3, 1.35, s, detail)
	elif detail:
		for u: float in [-1.0, 1.0]:
			HouseModels._plate(m, f, u - 0.06, u + 0.06, foot, top, 0.0, 0.05, s.timber)
	if inside:
		var from := m.colors.size()
		HouseModels._flat(m, f.inner(), -f.half + 0.2, f.half - 0.2, 0.95, KITCHEN_TOP, 0.012, s.plaster)
		WorkshopModels._mark(m, from)


# --- the turret ---------------------------------------------------------------------------------------------

static func _turret_low(m: MeshBuilder, detail: bool, up: float) -> void:
	var one := MeshBuilder.new()
	var y0 := BuildingModels.FLOOR_Y
	var y1 := lerpf(y0 + 0.3, STONE_TOP, up)
	var rng := HouseModels._dice(97, 4)
	for side: int in 8:
		var f := WorkshopModels.Slant.new(side, TURRET_R, TURRET_R, y0, STONE_TOP)
		WorkshopModels._tower_stones(one, f, y0, y1, detail, rng)
		if detail:
			one.beam(f.corner(1.0, y0, 0.01), f.corner(1.0, y1, 0.01), 0.17, BreweryModels.ASHLAR)
			if side in [2, 4] and up >= 1.0:
				# a narrow window
				HouseModels._flat(one, f, -0.14, 0.14, 1.25, 1.95, 0.02, HouseModels.PANE)
				for u: float in [-0.19, 0.19]:
					HouseModels._plate(one, f, u - 0.05, u + 0.05, 1.2, 2.0, 0.0, 0.08, BreweryModels.ASHLAR)
				for y: float in [1.12, 1.95]:
					HouseModels._plate(one, f, -0.28, 0.28, y, y + 0.13, 0.0, 0.1, BreweryModels.ASHLAR)
	m.append(one, Transform3D(Basis.IDENTITY, TURRET))


## Its lantern room: windows all around, and the pointed cap.
static func _turret_high(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, up: float) -> void:
	var one := MeshBuilder.new()
	var out := TURRET_R + 0.2
	for side: int in 8:
		var f := WorkshopModels.Slant.new(side, out, out, STONE_TOP, TURRET_TOP)
		one.quad(f.corner(-1.0, STONE_TOP), f.corner(1.0, STONE_TOP), f.corner(1.0, TURRET_TOP), f.corner(-1.0, TURRET_TOP), f.n, WorkshopModels._tint(s.plaster, 0.95))
		one.quad(Vector3(0, STONE_TOP, 0), f.corner(-1.0, STONE_TOP), f.corner(1.0, STONE_TOP), Vector3(0, STONE_TOP, 0), Vector3.DOWN, WorkshopModels._tint(WorkshopModels.WOOD, 0.7))
		one.beam(f.corner(-1.0, STONE_TOP - 0.02), f.corner(-1.0, TURRET_TOP), 0.17, s.timber)
		for y: float in [STONE_TOP + 0.06, 3.42, TURRET_TOP - 0.08]:
			one.beam(f.corner(-1.0, y), f.corner(1.0, y), 0.17 if y != 3.42 else 0.13, s.timber)
		if detail and side in [1, 2, 3, 4]:
			# brackets under it
			one.beam(f.at(0.0, STONE_TOP - 0.42, -0.18), f.at(0.0, STONE_TOP, 0.0), 0.13, s.timber)
		if side in [0, 7, 6]:
			continue
		var w := f.half - 0.14
		HouseModels._flat(one, f, -w, w, 3.5, TURRET_TOP - 0.17, 0.02, AMBER)
		if detail:
			for i: int in 3:
				HouseModels._plate(one, f, lerpf(-w, w, (i + 1) * 0.25) - 0.016, lerpf(-w, w, (i + 1) * 0.25) + 0.016, 3.5, TURRET_TOP - 0.17, 0.0, 0.045, s.timber)
			for i: int in 4:
				var y := lerpf(3.5, TURRET_TOP - 0.17, (i + 1) * 0.2)
				HouseModels._plate(one, f, -w, w, y - 0.016, y + 0.016, 0.0, 0.042, s.timber)
	if up >= 0.85:
		var rows := 12 if detail else 5
		var step := TURRET_ROOF / rows
		var rng := HouseModels._dice(98, 6)
		for i: int in rows:
			# a little steeper towards the point
			var away := _cap(float(i) / rows)
			var next := _cap((i + 1.0) / rows) - 0.07
			var y := TURRET_TOP - 0.12 + i * step
			for side: int in 8:
				var f := WorkshopModels.Slant.new(side, away, away, 0.0, 1.0)
				var back := WorkshopModels.Slant.new(side, maxf(next, 0.0), maxf(next, 0.0), 0.0, 1.0)
				var tiles := maxi(1, roundi(f.half * 2.0 / 0.5)) if detail else 1
				for k: int in tiles:
					var a := lerpf(-1.0, 1.0, float(k) / tiles)
					var b := lerpf(-1.0, 1.0, (k + 1.0) / tiles)
					var c := s.roof[rng.randi() % s.roof.size()] if detail else s.roof[i % 2]
					one.quad(f.corner(a, y), f.corner(b, y), f.corner(b, y + step), f.corner(a, y + step), f.n, HouseModels._shade(c, 0.86))
					one.quad(back.corner(a, y + step), back.corner(b, y + step), f.corner(b, y + step), f.corner(a, y + step), Vector3.UP, c)
				if i == 0:
					one.quad(Vector3(0, y, 0), f.corner(-1.0, y), f.corner(1.0, y), Vector3(0, y, 0), Vector3.DOWN, HouseModels._shade(s.roof[2], 0.6))
		var peak := TURRET_TOP - 0.12 + TURRET_ROOF
		one.box(Vector3(-0.05, peak - 0.1, -0.05), Vector3(0.05, peak + 0.75, 0.05), WorkshopModels.WOOD)
		one.box(Vector3(-0.1, peak + 0.1, -0.1), Vector3(0.1, peak + 0.22, 0.1), GILT, true)
	m.append(one, Transform3D(Basis.IDENTITY, TURRET))


static func _cap(t: float) -> float:
	return lerpf(TURRET_R + 0.62, 0.1, pow(t, 0.88))


# --- the storey above and the roofs -------------------------------------------------------------------------

static func _above(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	for side: int in 4:
		var f := HouseModels.Face.new(UPPER, side)
		if side >= 2 or share >= 0.3:
			_storey(m, s, f, side, detail)
	m.quad(Vector3(UPPER.position.x, STONE_TOP, UPPER.position.y), Vector3(UPPER.end.x, STONE_TOP, UPPER.position.y), Vector3(UPPER.end.x, STONE_TOP, UPPER.end.y), Vector3(UPPER.position.x, STONE_TOP, UPPER.end.y),
		Vector3.DOWN, WorkshopModels._tint(WorkshopModels.WOOD, 0.62))
	_turret_high(m, s, detail, share)
	if share < 0.35:
		return
	var half := UPPER.size.y * 0.5
	var one := MeshBuilder.new()
	HouseModels._slopes(one, s, half + HouseModels.EAVES, TOP - HouseModels.EAVES + 0.08, UPPER.size.x * 0.5 + 0.22, 0.0, 1.0, detail, share, HouseModels._dice(99, 5), 0.25)
	if share >= 1.0:
		for x: float in [-1.0, 2.35]:
			HouseModels._dormer(one, s, x, -1.0, half, TOP - 0.15, detail)
	m.append(one, GranaryModels._roof_place(UPPER, true))
	for side: int in 2:
		HouseModels._gable(m, s, HouseModels.Face.new(UPPER, side), TOP, detail)
	# the kitchen's roof runs into the wall of the house
	var low := MeshBuilder.new()
	var wide := KITCHEN.size.y * 0.5
	HouseModels._slopes(low, s, wide + 0.32, KITCHEN_TOP - 0.24, KITCHEN.size.x * 0.5 + 0.15, 0.0, 1.0, detail, share, HouseModels._dice(100, 5), 0.24)
	m.append(low, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(KITCHEN.get_center().x + 0.12, 0, KITCHEN.get_center().y)))
	HouseModels._gable(m, s, HouseModels.Face.new(KITCHEN, 0), KITCHEN_TOP, detail, false)
	HouseModels._chimney(m, Vector2(HEARTH.x, HEARTH.z + 0.1), TOP, _ridge() + 0.75, detail)
	_kitchen_chimney(m, detail)
	if share >= 1.0:
		_sail(m, detail)
		_lanterns(m, detail)


static func _storey(m: MeshBuilder, s: WorkshopModels.Look, f: HouseModels.Face, side: int, detail: bool) -> void:
	var a := f.at(-f.half, STONE_TOP, -0.12)
	var b := f.at(f.half, TOP, 0.0)
	m.box(a.min(b), a.max(b), s.plaster)
	HouseModels._plate(m, f, -f.half, f.half, STONE_TOP - 0.02, STONE_TOP + 0.18, 0.0, 0.07, s.timber)
	HouseModels._plate(m, f, -f.half, f.half, TOP - 0.17, TOP, 0.0, 0.06, s.timber)
	var at: Array[float] = [-1.6, 1.6]
	if side == 2:
		at = [-1.0, 2.9]
	elif side == 3:
		at = [-2.6, 0.7, 3.0]
	for u: float in at:
		_lattice(m, f, u, 3.35, 0.78, 1.02, s, detail)
	for u: float in [-f.half + 0.1, f.half - 0.1]:
		HouseModels._plate(m, f, u - 0.1, u + 0.1, STONE_TOP, TOP, 0.0, 0.065, s.timber)
	if not detail:
		return
	for u: float in at:
		for way: float in [-1.0, 1.0]:
			HouseModels._plate(m, f, u + way * 0.62 - 0.07, u + way * 0.62 + 0.07, STONE_TOP + 0.1, TOP - 0.1, 0.0, 0.05, s.timber)
	for way: float in [-1.0, 1.0]:
		m.beam(f.at(way * (f.half - 0.2), TOP - 0.2, 0.0), f.at(way * (f.half - 0.75), STONE_TOP + 0.15, 0.0), 0.12, s.timber)
	# the ends of the beams it rests on
	var n := roundi(f.half * 1.1)
	for i: int in n:
		var u := lerpf(-f.half + 0.3, f.half - 0.3, i / (n - 1.0))
		HouseModels._plate(m, f, u - 0.08, u + 0.08, STONE_TOP - 0.18, STONE_TOP, -0.16, 0.05, s.timber)
	if side == 2:
		_wheel(m, f, 0.95, 3.92)


## A window with many small panes.
static func _lattice(m: MeshBuilder, f: HouseModels.Face, u: float, y: float, w: float, h: float, s: WorkshopModels.Look, detail: bool) -> void:
	var a := u - w * 0.5
	var b := u + w * 0.5
	HouseModels._flat(m, f, a, b, y, y + h, 0.03, HouseModels.PANE)
	if not detail:
		return
	for side: float in [a, b]:
		HouseModels._plate(m, f, side - 0.05, side + 0.05, y - 0.05, y + h + 0.05, 0.0, 0.1, s.timber)
	for at: float in [y - 0.09, y + h]:
		HouseModels._plate(m, f, a - 0.12, b + 0.12, at, at + 0.1, 0.0, 0.13, s.timber)
	for i: int in 3:
		var x := lerpf(a, b, (i + 1) * 0.25)
		HouseModels._plate(m, f, x - (0.03 if i == 1 else 0.012), x + (0.03 if i == 1 else 0.012), y, y + h, 0.0, 0.055, s.timber)
		var level := lerpf(y, y + h, (i + 1) * 0.25)
		HouseModels._plate(m, f, a, b, level - 0.012, level + 0.012, 0.0, 0.05, s.timber)


## An old ship's wheel.
static func _wheel(m: MeshBuilder, f: HouseModels.Face, u: float, y: float) -> void:
	var n := 8
	for i: int in n:
		var a := i * TAU / n
		var b := (i + 1) * TAU / n
		m.beam(f.at(u + cos(a) * 0.42, y + sin(a) * 0.42, 0.09), f.at(u + cos(b) * 0.42, y + sin(b) * 0.42, 0.09), 0.09, WorkshopModels.WOOD)
		m.beam(f.at(u, y, 0.09), f.at(u + cos(a) * 0.62, y + sin(a) * 0.62, 0.09), 0.05, WorkshopModels.LIGHT)
	HouseModels._plate(m, f, u - 0.1, u + 0.1, y - 0.1, y + 0.1, 0.0, 0.15, BRASS)


static func _kitchen_chimney(m: MeshBuilder, detail: bool) -> void:
	var x := KITCHEN.end.x
	var z := OVEN.z
	var y := BuildingModels.FLOOR_Y
	if detail:
		for part: Array in [[0.62, 0.5, y, 1.5, 41], [0.5, 0.42, 1.5, 1.85, 42], [0.36, 0.34, 1.85, 5.15, 43]]:
			var half: float = part[0]
			var r := Rect2(x - 0.3, z - half, 0.3 + float(part[1]) - 0.18, half * 2.0)
			for wall: int in 4:
				var f := HouseModels.Face.new(r, wall)
				HouseModels._stones(m, f, f.half, part[2], part[3], 0.0, 0.22, HouseModels._dice(int(part[4]), wall))
			m.quad(Vector3(r.position.x, part[3], r.position.y), Vector3(r.end.x, part[3], r.position.y), Vector3(r.end.x, part[3], r.end.y), Vector3(r.position.x, part[3], r.end.y), Vector3.UP, HouseModels.STONES[3])
	else:
		m.box(Vector3(x - 0.3, y, z - 0.45), Vector3(x + 0.25, 5.15, z + 0.45), HouseModels.STONES[1])
	m.box(Vector3(x - 0.38, 5.15, z - 0.44), Vector3(x + 0.24, 5.32, z + 0.44), HouseModels.STONES[3], true)
	m.quad(Vector3(x - 0.24, 5.325, z - 0.28), Vector3(x + 0.1, 5.325, z - 0.28), Vector3(x + 0.1, 5.325, z + 0.28), Vector3(x - 0.24, 5.325, z + 0.28), Vector3.UP, HouseModels.HOLE)


# --- the terrace --------------------------------------------------------------------------------------------

## An old sail between the wall and the masts, hanging a little.
static func _sail(m: MeshBuilder, detail: bool) -> void:
	var a := Vector3(MASTS[0].x, HOOK, 0.4)
	var b := Vector3(MASTS[1].x, HOOK, 0.4)
	var c := Vector3(MASTS[1].x, FLOOR + MAST_HIGH - 0.12, MASTS[1].y)
	var d := Vector3(MASTS[0].x, FLOOR + MAST_HIGH - 0.12, MASTS[0].y)
	var n := 6 if detail else 2
	var at := func(i: int, k: int) -> Vector3:
		var u := float(i) / n
		var v := float(k) / n
		var sag := 4.0 * u * (1.0 - u)
		var hang := 4.0 * v * (1.0 - v)
		# the edges are drawn in between the corners
		var uu := lerpf(u, 0.5, 0.2 * hang * absf(u - 0.5) * 2.0)
		var vv := lerpf(v, 0.5, 0.14 * sag * absf(v - 0.5) * 2.0)
		return a.lerp(b, uu).lerp(d.lerp(c, uu), vv) - Vector3(0, 0.36 * (sag + hang) * 0.5, 0)
	for i: int in n:
		for k: int in n:
			var p: Vector3 = at.call(i, k)
			var q: Vector3 = at.call(i + 1, k)
			var r: Vector3 = at.call(i + 1, k + 1)
			var t: Vector3 = at.call(i, k + 1)
			var normal := (r - p).cross(q - p).normalized()
			normal = normal if normal.y > 0.0 else -normal
			var tone := WorkshopModels._tint(SAIL, 0.97 + 0.03 * ((i + k) % 2))
			m.quad(p, q, r, t, normal, tone)
			m.quad(p, q, r, t, -normal, WorkshopModels._tint(SAIL, 0.8))


## The masts, and lanterns on ropes from the wall along the sail; they are lit in the evening.
static func _lanterns(m: MeshBuilder, detail: bool) -> void:
	for p: Vector2 in MASTS:
		m.box(Vector3(p.x - 0.08, FLOOR, p.y - 0.08), Vector3(p.x + 0.08, FLOOR + MAST_HIGH, p.y + 0.08), WorkshopModels.WOOD)
		if detail:
			m.box(Vector3(p.x - 0.1, FLOOR + MAST_HIGH - 0.24, p.y - 0.1), Vector3(p.x + 0.1, FLOOR + MAST_HIGH - 0.1, p.y + 0.1), HouseModels.ROPE, true)
	var ends: Array[Array] = [[Vector3(MASTS[0].x, FLOOR + 2.75, MASTS[0].y), Vector3(MASTS[1].x, FLOOR + 2.75, MASTS[1].y), 4],
		[Vector3(MASTS[0].x, FLOOR + 2.75, MASTS[0].y), Vector3(-5.1, FLOOR + 2.1, 1.35), 2], [Vector3(MASTS[1].x, FLOOR + 2.75, MASTS[1].y), Vector3(2.6, FLOOR + 2.1, 0.3), 3]]
	for line: Array in ends:
		var a: Vector3 = line[0]
		var b: Vector3 = line[1]
		var n: int = line[2]
		var before := a
		for i: int in range(1, n * 2 + 3):
			var t := i / (n * 2.0 + 2.0)
			var at := a.lerp(b, t) - Vector3(0, 1.1 * t * (1.0 - t), 0)
			if detail:
				m.beam(before, at, 0.035, HouseModels.ROPE)
			before = at
			if i % 2 == 0 and i < n * 2 + 2 or i == 1 and n == 4:
				_lamp(m, at, detail)


static func _lamp(m: MeshBuilder, at: Vector3, detail: bool) -> void:
	m.box(at + Vector3(-0.075, -0.3, -0.075), at + Vector3(0.075, -0.1, 0.075), HouseModels.LAMP, true)
	if detail:
		m.box(at + Vector3(-0.1, -0.1, -0.1), at + Vector3(0.1, -0.05, 0.1), HouseModels.IRON, true)
		m.box(at + Vector3(-0.09, -0.34, -0.09), at + Vector3(0.09, -0.3, 0.09), HouseModels.IRON, true)


static func _table(m: MeshBuilder, at: Vector3, along_x: bool, detail: bool) -> void:
	var one := MeshBuilder.new()
	var h := TABLE_HALF
	if detail:
		for i: int in 4:
			one.box(Vector3(-0.42 + i * 0.21 + 0.006, TABLE_TOP - 0.07, -h), Vector3(-0.21 + i * 0.21 - 0.006, TABLE_TOP, h), WorkshopModels._tint(WorkshopModels.PALE, 0.94 + 0.05 * (i % 3)), true)
	else:
		one.box(Vector3(-0.42, TABLE_TOP - 0.07, -h), Vector3(0.42, TABLE_TOP, h), WorkshopModels.PALE, true)
	for s: float in [-1.0, 1.0]:
		one.box(Vector3(s * BENCH_AWAY - 0.15, BENCH - 0.07, -h), Vector3(s * BENCH_AWAY + 0.15, BENCH, h), WorkshopModels.LIGHT, true)
		if detail:
			for z: float in [-h + 0.22, h - 0.22]:
				one.box(Vector3(s * BENCH_AWAY - 0.1, 0, z - 0.05), Vector3(s * BENCH_AWAY + 0.1, BENCH - 0.07, z + 0.05), WorkshopModels.WOOD)
				one.box(Vector3(s * 0.2 - 0.07, 0, z - 0.06), Vector3(s * 0.2 + 0.07, TABLE_TOP - 0.07, z + 0.06), WorkshopModels.WOOD)
	if detail:
		one.box(Vector3(-0.05, 0.3, -h + 0.2), Vector3(0.05, 0.38, h - 0.2), WorkshopModels.WOOD, true)
	m.append(one, Transform3D(Basis(Vector3.UP, PI * 0.5) if along_x else Basis.IDENTITY, at))


static func _yard(m: MeshBuilder, detail: bool) -> void:
	for t: Vector2 in TABLES:
		_table(m, Vector3(t.x, FLOOR, t.y), false, detail)
	if not detail:
		return
	var y := BuildingModels.FLOOR_Y
	_stool(m, Vector3(STOOL.x, FLOOR, STOOL.y))
	perch(m, Vector3(PERCH.x, FLOOR, PERCH.y))
	_tap(m, Vector3(TAP.x, FLOOR, TAP.y))
	WorkshopModels._barrel(m, Vector3(-3.75, FLOOR, 0.62), 0.27, 0.78)
	WorkshopModels._barrel(m, Vector3(-6.4, FLOOR, 1.75), 0.27, 0.78)
	# before the kitchen: barrels and the hatch to the cellar
	for p: Vector2 in [Vector2(3.72, -0.22), Vector2(4.36, -0.26), Vector2(6.72, -0.2)]:
		WorkshopModels._barrel(m, Vector3(p.x, y, p.y), 0.28, 0.82)
	WorkshopModels._barrel(m, Vector3(4.05, y, 0.34), 0.26, 0.76)
	m.box(Vector3(4.95, y, -0.65), Vector3(6.25, y + 0.2, 0.62), HouseModels.STONES[1])
	for x: float in [4.95, 6.15]:
		m.quad(Vector3(x, y + 0.5, -0.65), Vector3(x + 0.1, y + 0.5, -0.65), Vector3(x + 0.1, y + 0.2, 0.62), Vector3(x, y + 0.2, 0.62), Vector3(0, 0.97, 0.23), HouseModels.STONES[3])
		for way: float in [x, x + 0.1]:
			m.quad(Vector3(way, y + 0.2, -0.65), Vector3(way, y + 0.5, -0.65), Vector3(way, y + 0.2, 0.62), Vector3(way, y + 0.2, 0.62), Vector3(-1 if way == x else 1, 0, 0), HouseModels.STONES[0])
	for i: int in 5:
		var x := 5.05 + i * 0.22
		m.quad(Vector3(x + 0.006, y + 0.47, -0.65), Vector3(x + 0.214, y + 0.47, -0.65), Vector3(x + 0.214, y + 0.21, 0.6), Vector3(x + 0.006, y + 0.21, 0.6), Vector3(0, 0.97, 0.23), WorkshopModels._tint(WorkshopModels.LIGHT, 0.9 + 0.07 * (i % 3)))
	for z: float in [-0.35, 0.25]:
		var lift := lerpf(0.47, 0.21, (z + 0.65) / 1.25)
		m.box(Vector3(5.1, y + lift, z - 0.04), Vector3(6.1, y + lift + 0.03, z + 0.04), HouseModels.IRON)


## Carved and gilded: she holds a shell, and the tail curls to the side.
static func _mermaid(m: MeshBuilder, at: Vector3) -> void:
	var dark := WorkshopModels._tint(GILT, 0.82)
	var light := WorkshopModels._tint(GILT, 1.12)
	for i: int in 9:
		var t := i / 8.0
		var x := 0.2 * sin(t * 4.4) + 0.05
		var w := lerpf(0.13, 0.055, t)
		m.box(at + Vector3(x - w, 0.62 - 0.085 * (i + 1), 0.0), at + Vector3(x + w, 0.62 - 0.085 * i, 0.16 - 0.06 * t), GILT if i % 2 else dark, true)
	m.box(at + Vector3(-0.34, -0.2, 0.0), at + Vector3(-0.1, -0.1, 0.08), light, true)
	m.box(at + Vector3(-0.36, -0.1, 0.0), at + Vector3(-0.26, 0.02, 0.08), GILT, true)
	m.box(at + Vector3(-0.08, -0.26, 0.0), at + Vector3(0.02, -0.12, 0.08), GILT, true)
	# waist, seaweed around the chest, neck, head and long hair
	m.box(at + Vector3(-0.08, 0.6, 0.02), at + Vector3(0.16, 0.78, 0.17), light, true)
	m.box(at + Vector3(-0.12, 0.76, 0.02), at + Vector3(0.2, 0.96, 0.2), dark, true)
	m.box(at + Vector3(-0.13, 0.94, 0.02), at + Vector3(0.21, 1.04, 0.17), light, true)
	m.box(at + Vector3(-0.01, 1.02, 0.04), at + Vector3(0.09, 1.1, 0.14), light, true)
	m.box(at + Vector3(-0.07, 1.08, 0.03), at + Vector3(0.15, 1.31, 0.2), light, true)
	m.box(at + Vector3(-0.12, 1.24, 0.0), at + Vector3(0.2, 1.38, 0.17), dark, true)
	for i: int in 4:
		m.box(at + Vector3(-0.17 - 0.03 * i, 1.12 - i * 0.12, 0.0), at + Vector3(-0.05 - 0.03 * i, 1.26 - i * 0.12, 0.12), dark if i % 2 else GILT, true)
	m.beam(at + Vector3(0.19, 0.99, 0.12), at + Vector3(0.28, 0.76, 0.2), 0.07, light)
	m.beam(at + Vector3(0.28, 0.76, 0.2), at + Vector3(0.12, 0.7, 0.24), 0.065, light)
	m.box(at + Vector3(0.0, 0.66, 0.2), at + Vector3(0.14, 0.78, 0.28), WorkshopModels._tint(GILT, 1.2), true)


static func _stool(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.17, 0.4, -0.12), at + Vector3(0.17, 0.45, 0.12), WorkshopModels.PALE, true)
	m.box(at + Vector3(-0.12, 0.4, -0.17), at + Vector3(0.12, 0.449, 0.17), WorkshopModels.PALE, true)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.beam(at + Vector3(x * 0.15, 0, z * 0.15), at + Vector3(x * 0.09, 0.41, z * 0.09), 0.05, WorkshopModels.WOOD)


## A bar on a post, and a bowl of nuts nobody else may touch.
static func perch(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.2, 0, -0.2), at + Vector3(0.2, 0.05, 0.2), WorkshopModels.WOOD)
	m.box(at + Vector3(-0.035, 0.05, -0.035), at + Vector3(0.035, PERCH_HIGH - 0.04, 0.035), WorkshopModels.LIGHT)
	m.box(at + Vector3(-0.3, PERCH_HIGH - 0.05, -0.03), at + Vector3(0.3, PERCH_HIGH, 0.03), WorkshopModels.PALE, true)
	var bowl := at + Vector3(0.27, PERCH_HIGH - 0.02, 0)
	m.box(bowl + Vector3(-0.075, 0, -0.075), bowl + Vector3(0.075, 0.07, 0.075), Color("#8d9398", 0.0), true)
	m.box(bowl + Vector3(-0.055, 0.07, -0.055), bowl + Vector3(0.055, 0.082, 0.055), Color("#8a5a34", 0.0))


## A big barrel lying on its trestle against the wall, its tap towards the guests.
static func _tap(m: MeshBuilder, at: Vector3) -> void:
	var one := FeastView._barrel(&"beer")
	m.append(one, Transform3D(Basis.IDENTITY, at))


## A board on two short chains from a beam: a mug and an anchor.
static func _sign(m: MeshBuilder, f: HouseModels.Face) -> void:
	var g := HouseModels.Face.new(Rect2(-1, -1, 2, 2), 0)
	g.origin = f.at(4.05, 0, 0.0) + Vector3(0, 0, 0.75)
	m.box(g.origin + Vector3(-0.05, 2.38, -0.85), g.origin + Vector3(0.05, 2.48, 0.62), WorkshopModels.WOOD, true)
	m.beam(g.origin + Vector3(0, 1.95, -0.72), g.origin + Vector3(0, 2.38, -0.3), 0.07, WorkshopModels.WOOD)
	for z: float in [-0.3, 0.3]:
		m.box(g.origin + Vector3(-0.015, 2.14, z - 0.015), g.origin + Vector3(0.015, 2.4, z + 0.015), HouseModels.IRON)
	HouseModels._plate(m, g, -0.46, 0.46, 1.58, 2.16, -0.03, 0.03, WorkshopModels.WOOD)
	for side: float in [-1.0, 1.0]:
		var h := HouseModels.Face.new(Rect2(-1, -1, 2, 2), 0 if side > 0.0 else 1)
		h.origin = g.origin
		HouseModels._plate(m, h, -0.41, 0.41, 1.63, 2.11, 0.03, 0.045, WorkshopModels.PALE)
		var u := -0.2
		HouseModels._plate(m, h, u - 0.09, u + 0.09, 1.7, 1.93, 0.045, 0.075, Color("#d9982f", 0.0))
		HouseModels._plate(m, h, u + 0.09, u + 0.14, 1.75, 1.88, 0.045, 0.06, Color("#b87a28", 0.0))
		HouseModels._plate(m, h, u - 0.11, u + 0.11, 1.92, 2.0, 0.045, 0.085, Color("#fbf6e8", 0.0))
		u = 0.2
		HouseModels._plate(m, h, u - 0.02, u + 0.02, 1.7, 2.02, 0.045, 0.07, HouseModels.IRON)
		HouseModels._plate(m, h, u - 0.09, u + 0.09, 1.92, 1.95, 0.045, 0.07, HouseModels.IRON)
		HouseModels._plate(m, h, u - 0.11, u + 0.11, 1.69, 1.73, 0.045, 0.07, HouseModels.IRON)
		for way: float in [-1.0, 1.0]:
			HouseModels._plate(m, h, u + way * 0.11 - 0.025, u + way * 0.11 + 0.025, 1.7, 1.8, 0.045, 0.07, HouseModels.IRON)


# --- inside -------------------------------------------------------------------------------------------------

static func _inside(m: MeshBuilder) -> void:
	var a := MAIN.position + Vector2(0.16, 0.16)
	var b := MAIN.end - Vector2(0.0, 0.1)
	m.box(Vector3(a.x, FLOOR - 0.1, a.y), Vector3(b.x, FLOOR - 0.01, b.y), WorkshopModels.WOOD)
	HouseModels._planks(m, a, b, FLOOR)
	for t: Vector2 in TABLES_IN:
		_table(m, Vector3(t.x, FLOOR, t.y), true, true)
	_bar(m)
	# the fireplace, turned towards the room
	var fire := MeshBuilder.new()
	HouseModels._hearth(fire, Vector3(0, 0, 0), 0.42)
	m.append(fire, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(HEARTH.x, FLOOR - BuildingModels.FLOOR_Y, HEARTH.z + 0.1)))
	# a low stage with a stool and a lute
	m.box(Vector3(-1.25, FLOOR, -5.75), Vector3(0.2, FLOOR + STAGE, -4.35), WorkshopModels.LIGHT)
	_stool(m, Vector3(STOOL_IN.x, FLOOR + STAGE, STOOL_IN.y))
	m.box(Vector3(-1.1, FLOOR + STAGE, -5.62), Vector3(-0.82, FLOOR + STAGE + 0.36, -5.5), Color("#c98a45", 0.0))
	m.box(Vector3(-1.0, FLOOR + STAGE + 0.36, -5.6), Vector3(-0.92, FLOOR + STAGE + 0.78, -5.55), WorkshopModels.WOOD)
	# stairs along the right wall
	for i: int in 9:
		var z := -0.55 - i * 0.33
		m.box(Vector3(1.86, FLOOR + i * 0.24, z - 0.36), Vector3(2.5, FLOOR + (i + 1) * 0.24, z), WorkshopModels._tint(WorkshopModels.LIGHT, 0.92 + 0.07 * (i % 2)), true)
		if i % 2 == 0:
			m.box(Vector3(1.84, FLOOR + (i + 1) * 0.24, z - 0.2), Vector3(1.9, FLOOR + (i + 1) * 0.24 + 0.72, z - 0.14), WorkshopModels.WOOD)
	m.beam(Vector3(1.87, FLOOR + 0.96, -0.7), Vector3(1.87, FLOOR + 0.96 + 8 * 0.24, -0.7 - 8 * 0.33), 0.07, WorkshopModels.WOOD)
	# a small round table in the turret: a model ship and cards
	var t := Vector3(TURRET.x + 0.1, FLOOR, TURRET.z - 0.15)
	m.quad(Vector3(t.x - 1.0, FLOOR + 0.003, t.z), Vector3(t.x + 0.9, FLOOR + 0.003, t.z), Vector3(t.x + 0.5, FLOOR + 0.003, t.z + 1.2), Vector3(t.x - 0.7, FLOOR + 0.003, t.z + 1.2), Vector3.UP, WorkshopModels.LIGHT)
	BreweryModels._ring(m, t, 0.66, 0.72, 0.42, WorkshopModels.PALE)
	m.box(t + Vector3(-0.06, 0, -0.06), t + Vector3(0.06, 0.66, 0.06), WorkshopModels.WOOD)
	m.box(t + Vector3(-0.2, 0.74, -0.05), t + Vector3(0.16, 0.82, 0.05), WorkshopModels.WOOD, true)
	for x: float in [-0.1, 0.06]:
		m.box(t + Vector3(x - 0.008, 0.82, -0.008), t + Vector3(x + 0.008, 1.12, 0.008), WorkshopModels.WOOD)
		m.box(t + Vector3(x - 0.012, 0.88, -0.09), t + Vector3(x + 0.03, 1.07, 0.09), SAIL, true)
	for i: int in 3:
		m.box(t + Vector3(0.12 + 0.05 * i, 0.72, 0.15 - 0.07 * i), t + Vector3(0.17 + 0.05 * i, 0.726, 0.22 - 0.07 * i), [Color("#b5412f", 0.0), Color("#f4efe0", 0.0), Color("#3f6fb0", 0.0)][i])
	_kitchen_inside(m)


static func _bar(m: MeshBuilder) -> void:
	# the counter with a corner, and shelves with barrels behind it
	m.box(Vector3(-5.75, FLOOR, -4.15), Vector3(-1.95, FLOOR + 0.92, -3.75), WorkshopModels.WOOD)
	m.box(Vector3(-2.35, FLOOR, -5.1), Vector3(-1.95, FLOOR + 0.92, -4.15), WorkshopModels.WOOD)
	m.box(Vector3(-5.85, FLOOR + 0.92, -4.25), Vector3(-1.85, FLOOR + 1.0, -3.65), WorkshopModels.PALE, true)
	m.box(Vector3(-2.45, FLOOR + 0.92, -5.15), Vector3(-1.85, FLOOR + 1.0, -4.25), WorkshopModels.PALE, true)
	for i: int in 12:
		var x := -5.6 + i * 0.31
		m.box(Vector3(x, FLOOR + 0.05, -3.76), Vector3(x + 0.02, FLOOR + 0.88, -3.74), WorkshopModels._tint(WorkshopModels.WOOD, 0.7))
	for i: int in 4:
		_mug(m, Vector3(-5.3 + i * 0.95, FLOOR + 1.0, -3.85 - 0.12 * (i % 2)))
		_stool(m, Vector3(-5.2 + i * 0.9, FLOOR, -3.32))
	m.box(Vector3(-5.6, FLOOR, -5.8), Vector3(-2.7, FLOOR + 1.95, -5.72), WorkshopModels.WOOD)
	for y: float in [0.0, 0.62, 1.24, 1.9]:
		m.box(Vector3(-5.6, FLOOR + y, -5.75), Vector3(-2.7, FLOOR + y + 0.06, -5.2), WorkshopModels.LIGHT, true)
	for x: float in [-5.6, -4.18, -2.76]:
		m.box(Vector3(x, FLOOR, -5.75), Vector3(x + 0.06, FLOOR + 1.95, -5.2), WorkshopModels.LIGHT)
	for row: int in 2:
		for i: int in 4:
			var x := -5.24 + i * 0.7 + (0.06 if i > 1 else 0.0)
			var one := MeshBuilder.new()
			WorkshopModels._barrel(one, Vector3.ZERO, 0.24, 0.5)
			m.append(one, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, FLOOR + 0.92 + row * 0.62, -5.68)))
			m.box(Vector3(x - 0.02, FLOOR + 0.78 + row * 0.62, -5.18), Vector3(x + 0.02, FLOOR + 0.82 + row * 0.62, -5.08), BRASS, true)
	for i: int in 9:
		var at := Vector3(-5.4 + i * 0.32, FLOOR + 1.96, -5.45)
		if i < 5:
			_mug(m, at)
		else:
			m.box(at + Vector3(-0.045, 0, -0.045), at + Vector3(0.045, 0.16, 0.045), [Color("#4b8a5a", 0.0), Color("#8a4a2f", 0.0), Color("#9fc4c8", 0.0)][i % 3])
			m.box(at + Vector3(-0.018, 0.16, -0.018), at + Vector3(0.018, 0.26, 0.018), Color("#c9a26a", 0.0))
	# lamps under the ceiling
	for x: float in [-3.4, 0.6]:
		m.box(Vector3(x - 0.01, 2.2, -2.9), Vector3(x + 0.01, STONE_TOP, -2.88), HouseModels.IRON)
		_lamp(m, Vector3(x, 2.25, -2.89), true)


static func _mug(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.05, 0, -0.05), at + Vector3(0.05, 0.12, 0.05), Color("#a9adb0", 0.0))
	m.box(at + Vector3(0.05, 0.025, -0.012), at + Vector3(0.085, 0.095, 0.012), Color("#8d9398", 0.0), true)
	m.box(at + Vector3(-0.042, 0.12, -0.042), at + Vector3(0.042, 0.145, 0.042), Color("#fbf6e8", 0.0))


static func _kitchen_inside(m: MeshBuilder) -> void:
	var r := KITCHEN
	var rng := HouseModels._dice(153, 3)
	for z: int in 7:
		var x := r.position.x + 0.02
		while x < r.end.x - 0.25:
			var w := minf(rng.randf_range(0.45, 0.75), r.end.x - 0.18 - x)
			m.box(Vector3(x + 0.01, BuildingModels.FLOOR_Y, r.position.y + 0.18 + z * 0.56), Vector3(x + w - 0.01, FLOOR, r.position.y + 0.73 + z * 0.56), WorkshopModels._tint(HouseModels.STONES[rng.randi() % 4], rng.randf_range(1.05, 1.18)))
			x += w
	# the oven under its hood
	var o := OVEN + Vector3(0, FLOOR, 0)
	m.box(o + Vector3(-0.55, 0, -0.75), o + Vector3(0.42, 0.95, 0.75), HouseModels.STONES[1])
	m.box(o + Vector3(-0.58, 0.95, -0.8), o + Vector3(0.42, 1.05, 0.8), HouseModels.STONES[3], true)
	m.box(o + Vector3(-0.56, 0.3, -0.34), o + Vector3(-0.54, 0.78, 0.34), HouseModels.HOLE)
	m.box(o + Vector3(-0.58, 0.3, -0.24), o + Vector3(-0.55, 0.5, 0.24), Color("#e8762c", 0.0))
	m.box(o + Vector3(-0.59, 0.3, -0.12), o + Vector3(-0.56, 0.62, 0.12), Color("#ffd05a", 0.0))
	m.box(o + Vector3(-0.3, 1.05, -0.55), o + Vector3(0.42, 1.5, 0.55), HouseModels.STONES[1])
	m.box(o + Vector3(-0.1, 1.5, -0.36), o + Vector3(0.42, 2.15, 0.36), HouseModels.STONES[0])
	WorkshopModels._bench(m, Vector3(3.9, FLOOR, -3.2), Vector3(5.2, FLOOR + 0.8, -2.45))
	m.box(Vector3(4.1, FLOOR + 0.8, -3.05), Vector3(4.6, FLOOR + 0.83, -2.7), WorkshopModels.LIGHT)
	FeastView._dish(m, &"bread", Vector3(4.35, FLOOR + 0.83, -2.88))
	FeastView._dish(m, &"fish", Vector3(4.95, FLOOR + 0.8, -2.8))
	WorkshopModels._bench(m, Vector3(3.0, FLOOR, -1.25), Vector3(5.4, FLOOR + 0.78, -0.92))
	for i: int in 3:
		m.box(Vector3(3.2 + i * 0.5, FLOOR + 0.78, -1.2), Vector3(3.45 + i * 0.5, FLOOR + 0.98, -0.98), [Color("#b8623c", 0.0), Color("#cf7a50", 0.0), Color("#8d9398", 0.0)][i])
	for i: int in 4:
		var x := 3.7 + i * 0.42
		m.box(Vector3(x - 0.012, 1.85, -4.72), Vector3(x + 0.012, 2.15, -4.7), HouseModels.IRON)
		m.box(Vector3(x - 0.12, 1.62, -4.74), Vector3(x + 0.12, 1.86, -4.68), HouseModels.IRON, true)
	WorkshopModels._crate(m, Vector3(3.1, FLOOR, -4.45), 0.5)
	WorkshopModels._sack(m, Vector3(5.6, FLOOR, -4.4), 0.24, 0.6)
	WorkshopModels._sack(m, Vector3(6.1, FLOOR, -4.35), 0.24, 0.56)
