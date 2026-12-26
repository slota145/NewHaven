class_name BreweryModels
extends RefCounted
## The house of cider and beer after assets/concepts/buildings/brewery_v01.jpg, around a yard: a stone brewhouse along the
## back with a wide arch and the mash tun in it, an eight-sided tower for drying hops with a white cowl at the right corner,
## an open shed with barrels coming forward at the left, a lean-to with the cider press before the tower, and in the yard the
## apple mill, the copper kettle on its hearth, the well and a handcart. The front right corner (BuildingDef.gaps) belongs to
## whoever builds there. Everything that moves or is used up is drawn by CitizensView (BreweryWork).

const BREWERY := &"brewery"
const MAIN := Rect2(-6.2, -5.2, 8.0, 4.3)
const TOP := 2.9
const SHED := Rect2(-6.15, -0.9, 2.85, 5.9)
const SHED_TOP := 1.92
const SHED_RISE := 0.6
const LEAN := Rect2(2.95, -1.45, 3.3, 3.9)
const LEAN_HIGH := 2.75
const LEAN_LOW := 2.05
const PLOT_BACK := Rect2(-6.45, -5.45, 12.9, 7.95)
const PLOT_FRONT := Rect2(-6.45, 2.5, 9.9, 2.95)
const EAVES := 0.38
## The way into the brewhouse: its middle, half of its width, where the arch begins and how high it is.
const ARCH := -0.4
const ARCH_HALF := 1.25
const ARCH_LOW := 1.35
const ARCH_HIGH := 2.45
const TOWER := Vector3(4.15, 0.0, -3.3)
const TOWER_R := 1.72
const TOWER_STONE := 2.75
const TOWER_TOP := 4.6
const TOWER_ROOF := 2.35
## The kettle's hearth, the floor of the kettle, and the hatch in its dome.
const HEARTH := Vector3(-2.5, 0.0, 0.08)
const HEARTH_HALF := 0.6
const KETTLE_Y := 0.86
const NECK_TOP := 3.7
const HATCH := Vector3(-2.5, 1.5, 0.5)
const TUN := Vector3(-0.4, 0.0, -1.12)
const TUN_R := 0.64
const TUN_HIGH := 0.92
## The apple mill: the middle, the rim of the trough and how high it is.
const MILL := Vector3(-0.2, 0.0, 2.9)
const MILL_R := 0.98
const MILL_HIGH := 0.46
## The press: the middle of its tub, the floor and the rim of the tub, and the bar.
const PRESS := Vector3(4.5, 0.0, 0.55)
const PRESS_FLOOR := 0.26
const PRESS_RIM := 0.82
const PRESS_BAR := 1.06
const WELL := Vector3(-2.45, 0.0, 4.6)
## The racks of barrels along the outer side of the shed: the middle of the lowest barrel nearest to the house.
const RACK := Vector3(-5.7, 0.38, -0.35)
const RACK_STEP := 0.53
const RACK_UP := 0.55
const COPPER := Color("#cf6a3f", 0.0)
const ASHLAR := Color("#b5b0a6", 0.0)


static func has(def: BuildingDef) -> bool:
	return def.id == BREWERY


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.plaster = Color("#efe0bd", 0.0) if which == 0 else Color("#e9cf9a", 0.0)
	s.roof = LeatherModels._shingles([Color("#a5432c"), Color("#b34e34"), Color("#953a27"), Color("#bd5b3d")] if which == 0
		else [Color("#8a4a30"), Color("#97563a"), Color("#7c4029"), Color("#a26244")])
	s.shutter = Color("#6e4a2e", 0.0) if which == 0 else Color("#587a3a", 0.0)


static func hearth() -> Vector3:
	return Vector3(HEARTH.x, BuildingModels.FLOOR_Y, HEARTH.z)


## Steam and smoke come out of the kettle's long neck.
static func chimney_top() -> Vector3:
	return Vector3(HEARTH.x, NECK_TOP + 0.2, HEARTH.z)


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	ground(m, b, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_tower(m, s, detail, 1.0)
	_sheds(m, detail, 1.0)
	_yard(m, detail)
	_dusk(m, detail)
	_roofs(m, s, detail, 1.0)


## What one sees through the arch while the roof is on: it is dim in there.
static func _dusk(m: MeshBuilder, detail: bool) -> void:
	var dim := Color("#3d3028", 0.0)
	var y := BuildingModels.FLOOR_Y + 0.012
	var x0 := MAIN.position.x + 0.25
	var x1 := MAIN.end.x - 0.25
	m.quad(Vector3(x0, y, -3.0), Vector3(x1, y, -3.0), Vector3(x1, y, MAIN.end.y - 0.2), Vector3(x0, y, MAIN.end.y - 0.2), Vector3.UP, Color("#5b4a3a", 0.0))
	m.quad(Vector3(x0, y, -3.0), Vector3(x1, y, -3.0), Vector3(x1, TOP + 0.6, -3.0), Vector3(x0, TOP + 0.6, -3.0), Vector3.BACK, dim)
	if not detail:
		return
	for x: float in [-1.35, 0.55]:
		WorkshopModels._barrel(m, Vector3(x, y, -2.55), 0.3, 0.85)
	m.box(Vector3(-1.7, 1.5, -2.99), Vector3(0.9, 1.55, -2.7), WorkshopModels._tint(WorkshopModels.WOOD, 0.8), true)
	for i: int in 5:
		m.box(Vector3(-1.5 + i * 0.45, 1.55, -2.92), Vector3(-1.3 + i * 0.45, 1.76, -2.74), [Color("#8a4a2f", 0.0), Color("#6d6a66", 0.0)][i % 2])


## "base", "walls" and "roof" for BuildingModels.parts(). The tower stays: one looks into the brewhouse beside it.
static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	ground(base, b, true)
	_tower(base, s, true, 1.0)
	_sheds(base, true, 1.0)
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
	_roofs(roof, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	ground(m, b, true)
	if progress < 0.15:
		for r: Rect2 in [MAIN, SHED, Rect2(TOWER.x - TOWER_R, TOWER.z - TOWER_R, TOWER_R * 2.0, TOWER_R * 2.0)]:
			var plot := MeshBuilder.new()
			HouseModels._plot(plot, r)
			m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	# stone upon stone, all around at once
	var up := clampf((progress - 0.1) / 0.5, 0.15, 1.0)
	for side: int in 4:
		_walls(m, s, side, true, false, up)
	_tower(m, s, true, clampf((progress - 0.12) / 0.62, 0.1, 0.99))
	if progress >= 0.45:
		_sheds(m, true, clampf((progress - 0.35) / 0.35, 0.2, 1.0))
	if progress >= 0.6 and progress < 0.85:
		var one := MeshBuilder.new()
		var half := MAIN.size.y * 0.5
		for i: int in 7:
			var z := lerpf(-MAIN.size.x * 0.5 + 0.1, MAIN.size.x * 0.5 - 0.1, i / 6.0)
			for side: float in [-1.0, 1.0]:
				one.beam(Vector3(side * (half + 0.15), TOP - 0.2, z), Vector3(0, TOP + half - 0.05, z), 0.13, WorkshopModels.LIGHT)
		m.append(one, GranaryModels._roof_place(MAIN, true))
	if progress >= 0.78:
		_roofs(m, s, true, clampf((progress - 0.68) / 0.3, 0.3, 0.8))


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
	var rng := HouseModels._dice(130, 3)
	var beside := Rect2(PLOT_FRONT.end.x, PLOT_BACK.position.y, PLOT_BACK.end.x - PLOT_FRONT.end.x, PLOT_BACK.size.y)
	for edge: Array in [[PLOT_BACK, 0], [PLOT_BACK, 1], [PLOT_BACK, 3], [beside, 2], [PLOT_FRONT, 0], [PLOT_FRONT, 1], [PLOT_FRONT, 2]]:
		var f := HouseModels.Face.new(edge[0], edge[1])
		HouseModels._stones(m, f, f.half, drop, y, 0.0, 0.3, rng)
		for i: int in roundi(f.half * 1.6):
			if rng.randf() < 0.5:
				var u := lerpf(-f.half, f.half - 0.3, rng.randf())
				HouseModels._plate(m, f, u, u + rng.randf_range(0.15, 0.4), y, y + rng.randf_range(0.03, 0.13), -rng.randf_range(0.1, 0.22), 0.0,
					WorkshopModels._tint(WorkshopModels.GRASS, rng.randf_range(0.85, 1.05)))
	# cobbles, fewer towards the front
	for z: int in 11:
		var x := -3.2 + 0.25 * (z % 2)
		while x < 2.9:
			var w := minf(rng.randf_range(0.4, 0.8), 3.0 - x)
			if rng.randf() < 0.9 - z * 0.035 and w > 0.2:
				m.box(Vector3(x + 0.03, y - 0.01, -0.8 + z * 0.54), Vector3(x + w - 0.03, y + 0.018, -0.3 + z * 0.54), WorkshopModels._tint(HouseModels.STONES[rng.randi() % 4], rng.randf_range(1.0, 1.14)))
			x += w
	HouseModels._planks(m, SHED.position + Vector2(0.08, 0.05), SHED.end - Vector2(0.1, 0.1), y + 0.012)


# --- the brewhouse ------------------------------------------------------------------------------------------

static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool, up := 1.0) -> void:
	var top := lerpf(BuildingModels.FLOOR_Y + 0.25, TOP, up)
	if side != 2:
		var f := _stone(m, MAIN, side, BuildingModels.FLOOR_Y, top, detail, 71 + side)
		if up >= 1.0:
			for u: float in ([-2.4, 2.4] if side == 3 else [-1.0, 1.05]) as Array[float]:
				_small_window(m, f, u, 1.25, s, detail)
			if inside:
				_lining(m, f, s)
		return
	var x0 := MAIN.position.x
	var x1 := MAIN.end.x
	var left := Rect2(x0, MAIN.position.y, ARCH - ARCH_HALF - x0, MAIN.size.y)
	var right := Rect2(ARCH + ARCH_HALF, MAIN.position.y, x1 - ARCH - ARCH_HALF, MAIN.size.y)
	_stone(m, left, 2, BuildingModels.FLOOR_Y, top, detail, 81)
	_stone(m, right, 2, BuildingModels.FLOOR_Y, top, detail, 82)
	if up < 1.0:
		return
	# the wall over the arch, column by column down to the curve, and a ring of cut stones
	var f := HouseModels.Face.new(Rect2(ARCH - ARCH_HALF, MAIN.position.y, ARCH_HALF * 2.0, MAIN.size.y), 2)
	var n := 12 if detail else 6
	for i: int in n:
		var a := lerpf(-ARCH_HALF, ARCH_HALF, float(i) / n)
		var b := lerpf(-ARCH_HALF, ARCH_HALF, (i + 1.0) / n)
		var y := _curve((a + b) * 0.5)
		HouseModels._plate(m, f, a, b, y, TOP, -BuildingModels.WALL, 0.0, WorkshopModels._tint(HouseModels.STONES[i * 5 % 4], 1.05))
		if detail:
			for k: int in 2:
				var h := lerpf(y, TOP, 0.45 + 0.4 * k)
				HouseModels._plate(m, f, a + 0.02, b - 0.02, h, h + 0.02, 0.0, 0.006, WorkshopModels._tint(HouseModels.STONES[2], 0.8))
	var stones := 11 if detail else 5
	for i: int in stones:
		var a := PI * i / stones
		var b := PI * (i + 1.0) / stones
		var p := f.at(-cos(a) * ARCH_HALF, ARCH_LOW + sin(a) * (ARCH_HIGH - ARCH_LOW), -0.06)
		var q := f.at(-cos(b) * ARCH_HALF, ARCH_LOW + sin(b) * (ARCH_HIGH - ARCH_LOW), -0.06)
		m.beam(p, q, 0.27, WorkshopModels._tint(ASHLAR, 0.94 + 0.08 * (i % 2)))
	for way: float in [-1.0, 1.0]:
		for k: int in 4 if detail else 1:
			var high := ARCH_LOW / (4 if detail else 1)
			HouseModels._plate(m, f, way * ARCH_HALF - 0.14 - 0.03 * (k % 2), way * ARCH_HALF + 0.14 + 0.03 * (k % 2), maxf(k * high, BuildingModels.FLOOR_Y), (k + 1) * high - 0.012, -BuildingModels.WALL - 0.02, 0.08, WorkshopModels._tint(ASHLAR, 0.95 + 0.07 * (k % 2)))


static func _curve(u: float) -> float:
	return ARCH_LOW + sqrt(maxf(1.0 - u * u / (ARCH_HALF * ARCH_HALF), 0.0)) * (ARCH_HIGH - ARCH_LOW)


## A wall of field stones with larger ones at the corners and at its foot.
static func _stone(m: MeshBuilder, r: Rect2, side: int, y0: float, y1: float, detail: bool, dice: int) -> HouseModels.Face:
	var f := HouseModels.Face.new(r, side)
	if not detail:
		var a := f.at(-f.half, y0, -BuildingModels.WALL)
		var b := f.at(f.half, y1, 0.0)
		m.box(a.min(b), a.max(b), WorkshopModels._tint(HouseModels.STONES[1], 1.03))
		return f
	HouseModels._stones(m, f, f.half, y0, y1, 0.0, 0.23, HouseModels._dice(dice, 7))
	HouseModels._flat(m, f.inner(), -f.half + BuildingModels.WALL, f.half - BuildingModels.WALL, y0, y1, 0.0, WorkshopModels._tint(HouseModels.STONES[1], 0.95))
	var top := f.at(-f.half, y1, -BuildingModels.WALL)
	var end := f.at(f.half, y1, 0.0)
	m.quad(Vector3(minf(top.x, end.x), y1, minf(top.z, end.z)), Vector3(maxf(top.x, end.x), y1, minf(top.z, end.z)), Vector3(maxf(top.x, end.x), y1, maxf(top.z, end.z)),
		Vector3(minf(top.x, end.x), y1, maxf(top.z, end.z)), Vector3.UP, HouseModels.STONES[3])
	if f.half > 1.2:
		HouseModels._plate(m, f, -f.half, f.half, y0, minf(0.42, y1), 0.0, 0.07, HouseModels.STONES[0])
	var i := 0
	var y := y0
	while y < y1 - 0.05:
		var to := minf(y + 0.33, y1)
		var wide := 0.42 if i % 2 else 0.26
		for way: float in [-1.0, 1.0]:
			HouseModels._plate(m, f, minf(way * f.half, way * (f.half - wide)), maxf(way * f.half, way * (f.half - wide)), y, to - 0.012, 0.0, 0.085, WorkshopModels._tint(ASHLAR, 0.93 + 0.05 * (i % 3)))
		y = to
		i += 1
	return f


static func _small_window(m: MeshBuilder, f: HouseModels.Face, u: float, y: float, s: WorkshopModels.Look, detail: bool) -> void:
	HouseModels._flat(m, f, u - 0.24, u + 0.24, y, y + 0.66, 0.02, HouseModels.PANE)
	if not detail:
		return
	for side: float in [-0.29, 0.29]:
		HouseModels._plate(m, f, u + side - 0.05, u + side + 0.05, y - 0.05, y + 0.7, 0.0, 0.07, s.timber)
	HouseModels._plate(m, f, u - 0.42, u + 0.42, y + 0.66, y + 0.8, 0.0, 0.1, ASHLAR)
	HouseModels._plate(m, f, u - 0.38, u + 0.38, y - 0.12, y, 0.0, 0.12, ASHLAR)
	HouseModels._plate(m, f, u - 0.022, u + 0.022, y, y + 0.66, 0.0, 0.05, s.timber)


## Plaster and timber on the inner side.
static func _lining(m: MeshBuilder, f: HouseModels.Face, s: WorkshopModels.Look) -> void:
	var from := m.colors.size()
	var g := f.inner()
	HouseModels._flat(m, g, -g.half, g.half, 0.9, TOP - 0.05, 0.012, s.plaster)
	for t: float in [-1.0, -0.34, 0.34, 1.0]:
		var u := t * (g.half - 0.08)
		HouseModels._plate(m, g, u - 0.08, u + 0.08, 0.9, TOP - 0.05, 0.0, 0.06, s.timber)
	for y: float in [0.86, TOP - 0.17]:
		HouseModels._plate(m, g, -g.half, g.half, y, y + 0.12, 0.0, 0.07, s.timber)
	WorkshopModels._mark(m, from)


static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	var half := MAIN.size.y * 0.5
	HouseModels._slopes(one, s, half + EAVES, TOP - EAVES + 0.08, MAIN.size.x * 0.5 + 0.26, 0.0, 1.0, detail, share, HouseModels._dice(41, 5), 0.26)
	if share >= 1.0:
		# the raised ridge, where the steam goes out between slats
		var ridge := TOP + half + 0.08
		one.box(Vector3(-0.62, ridge - 0.75, -1.35), Vector3(0.62, ridge + 0.32, 1.35), WorkshopModels.WOOD, true)
		if detail:
			for side: int in 2:
				var f := HouseModels.Face.new(Rect2(-0.62, -1.35, 1.24, 2.7), side)
				HouseModels._flat(one, f, -1.25, 1.25, ridge - 0.42, ridge + 0.24, 0.02, HouseModels.HOLE)
				for i: int in 4:
					HouseModels._plate(one, f, -1.25, 1.25, ridge - 0.4 + i * 0.16, ridge - 0.31 + i * 0.16, 0.01, 0.07, WorkshopModels._tint(WorkshopModels.LIGHT, 0.94 + 0.07 * (i % 2)))
				for u: float in [-1.3, 0.0, 1.3]:
					HouseModels._plate(one, f, u - 0.06, u + 0.06, ridge - 0.7, ridge + 0.3, 0.0, 0.1, s.timber)
			for side: int in [2, 3]:
				var f := HouseModels.Face.new(Rect2(-0.62, -1.35, 1.24, 2.7), side)
				HouseModels._flat(one, f, -0.6, 0.6, ridge - 0.7, ridge + 0.32, 0.012, s.plaster)
				for k: int in 3:
					HouseModels._plate(one, f, -0.58 + k * 0.2, 0.58 - k * 0.2, ridge + 0.32 + k * 0.2, ridge + 0.52 + k * 0.2, -0.05, 0.012, s.plaster)
				for u: float in [-0.56, 0.56]:
					HouseModels._plate(one, f, u - 0.06, u + 0.06, ridge - 0.7, ridge + 0.32, 0.0, 0.05, s.timber)
				HouseModels._plate(one, f, -0.62, 0.62, ridge + 0.26, ridge + 0.37, 0.0, 0.06, s.timber)
		HouseModels._slopes(one, s, 0.92, ridge + 0.16, 1.6, 0.0, 1.0, detail, 1.0, HouseModels._dice(42, 5), 0.23)
	m.append(one, GranaryModels._roof_place(MAIN, true))
	for side: int in 2:
		HouseModels._gable(m, s, HouseModels.Face.new(MAIN, side), TOP, detail, false)


# --- the tower ----------------------------------------------------------------------------------------------

## up: how much of it stands (0..1), from the ground.
static func _tower(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, up: float) -> void:
	var one := MeshBuilder.new()
	var y0 := BuildingModels.FLOOR_Y
	var stone := lerpf(y0 + 0.2, TOWER_STONE, clampf(up / 0.55, 0.0, 1.0))
	var rng := HouseModels._dice(44, 4)
	for side: int in 8:
		var f := WorkshopModels.Slant.new(side, TOWER_R, TOWER_R - 0.02, y0, TOWER_STONE)
		WorkshopModels._tower_stones(one, f, y0, stone, detail, rng)
		if detail and up >= 0.2:
			one.beam(f.corner(1.0, y0, 0.02), f.corner(1.0, stone, 0.02), 0.2, ASHLAR)
		if up < 0.6:
			continue
		var g := WorkshopModels.Slant.new(side, TOWER_R + 0.1, TOWER_R + 0.1, TOWER_STONE, TOWER_TOP)
		one.beam(g.corner(-1.0, TOWER_STONE), g.corner(-1.0, TOWER_TOP), 0.15, s.timber)
		for y: float in [TOWER_STONE + 0.04, TOWER_TOP - 0.06]:
			one.beam(g.corner(-1.0, y), g.corner(1.0, y), 0.17, s.timber)
		if up < 0.85:
			continue
		one.quad(g.corner(-1.0, TOWER_STONE), g.corner(1.0, TOWER_STONE), g.corner(1.0, TOWER_TOP), g.corner(-1.0, TOWER_TOP), g.n, WorkshopModels._tint(s.plaster, 0.95))
		one.quad(Vector3(0, TOWER_STONE, 0), g.corner(-1.0, TOWER_STONE), g.corner(1.0, TOWER_STONE), Vector3(0, TOWER_STONE, 0), Vector3.DOWN, WorkshopModels._tint(WorkshopModels.WOOD, 0.7))
		if side % 2 == 0:
			WorkshopModels._tower_window(one, g, TOWER_STONE + 0.62, s, detail)
		elif detail:
			one.beam(g.at(-g.half * 0.85, TOWER_STONE + 0.1, 0.0), g.at(g.half * 0.85, TOWER_TOP - 0.1, 0.0), 0.11, s.timber)
	if up >= 0.6:
		# the low passage to the brewhouse
		one.box(Vector3(-2.4, y0, -0.95), Vector3(-1.5, 1.95, 1.05), WorkshopModels._tint(HouseModels.STONES[1], 1.0))
		one.quad(Vector3(-2.4, 2.65, -1.05), Vector3(-1.45, 2.1, -1.05), Vector3(-1.45, 2.1, 1.15), Vector3(-2.4, 2.65, 1.15), Vector3(0.5, 0.86, 0), s.roof[1])
		one.quad(Vector3(-2.4, 2.65, 1.15), Vector3(-1.45, 2.1, 1.15), Vector3(-1.45, 1.9, 1.15), Vector3(-2.4, 1.9, 1.15), Vector3.BACK, s.roof[2])
		one.quad(Vector3(-2.4, 2.65, -1.05), Vector3(-1.45, 2.1, -1.05), Vector3(-1.45, 1.9, -1.05), Vector3(-2.4, 1.9, -1.05), Vector3.FORWARD, s.roof[2])
	if up >= 0.5:
		var f := WorkshopModels.Slant.new(2, TOWER_R, TOWER_R - 0.02, y0, TOWER_STONE)
		HouseModels._plate(one, f, -0.4, 0.4, y0, 1.85, 0.0, 0.07, s.shutter)
		HouseModels._plate(one, f, -0.55, 0.55, 1.85, 2.02, 0.0, 0.12, ASHLAR)
		if detail:
			for i: int in 3:
				HouseModels._plate(one, f, -0.2 + i * 0.2 - 0.008, -0.2 + i * 0.2 + 0.008, y0, 1.85, 0.07, 0.078, WorkshopModels._tint(s.shutter, 0.65))
			for y: float in [0.5, 1.4]:
				HouseModels._plate(one, f, -0.38, 0.25, y, y + 0.07, 0.07, 0.09, HouseModels.IRON)
			HouseModels._plate(one, f, 0.24, 0.3, 0.95, 1.05, 0.07, 0.13, HouseModels.IRON)
	if up >= 1.0:
		_tower_roof(one, s, detail)
	m.append(one, Transform3D(Basis.IDENTITY, TOWER))


## Steps of tiles up to a ring, and on it the white cowl which turns its back to the wind.
static func _tower_roof(m: MeshBuilder, s: WorkshopModels.Look, detail: bool) -> void:
	var rows := 10 if detail else 4
	var step := TOWER_ROOF / rows
	var rng := HouseModels._dice(45, 6)
	var y0 := TOWER_TOP - 0.1
	var low := TOWER_R + 0.5
	for i: int in rows:
		var away := lerpf(low, 0.36, float(i) / rows)
		var next := lerpf(low, 0.36, (i + 1.0) / rows) - 0.08
		var y := y0 + i * step
		for side: int in 8:
			var f := WorkshopModels.Slant.new(side, away, away, 0.0, 1.0)
			var back := WorkshopModels.Slant.new(side, next, next, 0.0, 1.0)
			var tiles := maxi(1, roundi(f.half * 2.0 / 0.55)) if detail else 1
			for k: int in tiles:
				var a := lerpf(-1.0, 1.0, float(k) / tiles)
				var b := lerpf(-1.0, 1.0, (k + 1.0) / tiles)
				var c := s.roof[rng.randi() % s.roof.size()] if detail else s.roof[i % 2]
				m.quad(f.corner(a, y), f.corner(b, y), f.corner(b, y + step), f.corner(a, y + step), f.n, HouseModels._shade(c, 0.86))
				m.quad(back.corner(a, y + step), back.corner(b, y + step), f.corner(b, y + step), f.corner(a, y + step), Vector3.UP, c)
			if i == 0:
				m.quad(Vector3(0, y, 0), f.corner(-1.0, y), f.corner(1.0, y), Vector3(0, y, 0), Vector3.DOWN, HouseModels._shade(s.roof[2], 0.6))
	var peak := y0 + TOWER_ROOF
	var white := Color("#eeeae0", 0.0)
	_ring(m, Vector3(0, peak - 0.1, 0), 0.0, 0.2, 0.4, HouseModels.STONES[3], detail)
	# the cowl leans to one side, open under its top
	var n := 5 if detail else 2
	for i: int in n:
		var t := float(i) / n
		var r := lerpf(0.34, 0.22, t)
		var one := MeshBuilder.new()
		_ring(one, Vector3.ZERO, 0.0, 1.35 / n + 0.03, r, WorkshopModels._tint(white, 0.95 + 0.05 * (i % 2)), detail)
		m.append(one, Transform3D(Basis(Vector3.BACK, -0.62), Vector3(0.62 * t * 1.25, peak + 0.06 + t * 1.12, 0)))
	m.beam(Vector3(0.05, peak + 0.1, 0.32), Vector3(0.72, peak + 0.62, 0.2), 0.05, HouseModels.IRON)


## Eight staves (or sheets) standing in a ring; a lid closes it.
static func _ring(m: MeshBuilder, at: Vector3, y0: float, y1: float, r: float, c: Color, detail := true) -> void:
	if not detail:
		m.box(at + Vector3(-r * 0.92, y0, -r * 0.92), at + Vector3(r * 0.92, y1, r * 0.92), c)
		return
	var wide := r * tan(PI / 8.0) + 0.004
	for i: int in 4:
		var one := MeshBuilder.new()
		one.box(Vector3(-wide, y0, -r), Vector3(wide, y1 + 0.0015 * i, r), WorkshopModels._tint(c, 0.97 + 0.05 * (i % 2)), true)
		m.append(one, Transform3D(Basis(Vector3.UP, i * PI / 4.0), at))


# --- the sheds ----------------------------------------------------------------------------------------------

## Two open roofs of boards. up: how much of them stands (0..1).
static func _sheds(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := SHED
	var x0 := r.position.x + 0.1
	var x1 := r.end.x - 0.1
	for z: float in [0.95, 2.9, r.end.y - 0.12]:
		for x: float in [x0, x1]:
			m.box(Vector3(x - 0.09, y, z - 0.09), Vector3(x + 0.09, lerpf(y, SHED_TOP, up), z + 0.09), WorkshopModels.WOOD)
	for p: Vector3 in [Vector3(LEAN.position.x + 0.1, LEAN_HIGH, LEAN.end.y - 0.12), Vector3(LEAN.end.x - 0.12, LEAN_LOW, LEAN.end.y - 0.12), Vector3(LEAN.end.x - 0.12, LEAN_LOW, LEAN.position.y + 0.12)]:
		m.box(Vector3(p.x - 0.09, y, p.z - 0.09), Vector3(p.x + 0.09, lerpf(y, p.y - 0.06, up), p.z + 0.09), WorkshopModels.WOOD)
	if up < 0.6:
		return
	for x: float in [x0, x1]:
		m.box(Vector3(x - 0.09, SHED_TOP - 0.15, r.position.y), Vector3(x + 0.09, SHED_TOP, r.end.y), WorkshopModels.WOOD, true)
		if detail:
			for z: float in [0.95, 2.9]:
				for s: float in [-1.0, 1.0]:
					m.beam(Vector3(x, SHED_TOP - 0.55, z), Vector3(x, SHED_TOP - 0.1, z + s * 0.45), 0.085, WorkshopModels.LIGHT)
	for z: float in [0.95, 2.9, r.end.y - 0.12]:
		m.box(Vector3(x0, SHED_TOP - 0.13, z - 0.07), Vector3(x1, SHED_TOP + 0.01, z + 0.07), WorkshopModels.WOOD, true)
		if detail:
			m.box(Vector3((x0 + x1) * 0.5 - 0.06, SHED_TOP, z - 0.05), Vector3((x0 + x1) * 0.5 + 0.06, SHED_TOP + SHED_RISE - 0.05, z + 0.05), WorkshopModels.LIGHT)
	# boards from the ridge down
	var middle := (x0 + x1) * 0.5
	var out := r.size.x * 0.5 + 0.22
	var low := SHED_TOP + 0.04 - 0.22 * SHED_RISE / (r.size.x * 0.5)
	for way: float in [-1.0, 1.0]:
		_boards(m, Vector3(middle, SHED_TOP + SHED_RISE + 0.04, r.position.y), Vector3(middle + way * out, low, r.position.y), r.size.y + 0.3, detail, 52 + roundi(way))
	m.box(Vector3(middle - 0.09, SHED_TOP + SHED_RISE + 0.02, r.position.y), Vector3(middle + 0.09, SHED_TOP + SHED_RISE + 0.12, r.end.y + 0.33), WorkshopModels.WOOD, true)
	# the lean-to is higher towards the yard, so that one sees the press
	for p: Vector2 in [Vector2(LEAN.position.x + 0.1, LEAN_HIGH), Vector2(LEAN.end.x - 0.12, LEAN_LOW)]:
		m.box(Vector3(p.x - 0.08, p.y - 0.17, LEAN.position.y), Vector3(p.x + 0.08, p.y - 0.03, LEAN.end.y), WorkshopModels.WOOD, true)
	m.beam(Vector3(LEAN.position.x + 0.1, LEAN_HIGH - 0.1, LEAN.end.y - 0.12), Vector3(LEAN.end.x - 0.12, LEAN_LOW - 0.1, LEAN.end.y - 0.12), 0.13, WorkshopModels.WOOD)
	if detail:
		m.beam(Vector3(LEAN.position.x + 0.1, LEAN_HIGH - 0.75, LEAN.end.y - 0.12), Vector3(LEAN.position.x + 0.1, LEAN_HIGH - 0.12, LEAN.end.y - 0.7), 0.085, WorkshopModels.LIGHT)
		m.beam(Vector3(LEAN.end.x - 0.12, LEAN_LOW - 0.7, LEAN.end.y - 0.12), Vector3(LEAN.end.x - 0.7, LEAN_LOW - 0.02, LEAN.end.y - 0.12), 0.085, WorkshopModels.LIGHT)
	_boards(m, Vector3(LEAN.position.x - 0.2, LEAN_HIGH + 0.05, LEAN.position.y), Vector3(LEAN.end.x + 0.18, LEAN_LOW - 0.03, LEAN.position.y), LEAN.size.y + 0.15, detail, 57)


## Boards side by side along z, each lying from `high` down to `low`.
static func _boards(m: MeshBuilder, high: Vector3, low: Vector3, long: float, detail: bool, dice: int) -> void:
	var rng := HouseModels._dice(dice, 8)
	var n := roundi(long / 0.27) if detail else 1
	var along := low - high
	var up := along.cross(Vector3.FORWARD if along.x > 0.0 else Vector3.BACK).normalized().abs() * Vector3(signf(along.x), 1, 0)
	for i: int in n:
		var z0 := long * i / n + 0.008
		var z1 := long * (i + 1.0) / n - 0.008
		var c := WorkshopModels._tint(WorkshopModels.LIGHT, rng.randf_range(0.9, 1.14))
		var d := along * (1.0 + (rng.randf_range(0.0, 0.035) if detail else 0.0))
		var lift := up * (0.02 * (i % 2))
		var a := high + lift + Vector3(0, 0, z0)
		var b := high + lift + Vector3(0, 0, z1)
		m.quad(a, b, b + d, a + d, up, c)
		m.quad(a - up * 0.045, b - up * 0.045, b + d - up * 0.045, a + d - up * 0.045, -up, WorkshopModels._tint(c, 0.7))
		m.quad(a + d, b + d, b + d - up * 0.05, a + d - up * 0.05, Vector3(signf(along.x), 0, 0), WorkshopModels._tint(c, 0.85))
		if i == n - 1:
			m.quad(b, b + d, b + d - up * 0.05, b - up * 0.05, Vector3.BACK, WorkshopModels._tint(c, 0.88))


# --- the yard -----------------------------------------------------------------------------------------------

static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	_kettle(m, detail)
	# the mash tun stands in the arch
	if detail:
		CowModels._staves(m, TUN + Vector3(0, y, 0), TUN_R, TUN_HIGH - y)
	else:
		_ring(m, TUN, y, TUN_HIGH, TUN_R, WorkshopModels.LIGHT)
	_mill(m, detail)
	_press(m, detail)
	_racks(m)
	if not detail:
		m.box(WELL + Vector3(-0.5, y, -0.5), WELL + Vector3(0.5, 0.7, 0.5), HouseModels.STONES[1])
		return
	_well(m)
	_cart(m, Vector3(-2.72, y, 2.75))
	_sign(m)
	WorkshopModels._bench(m, Vector3(2.45, y, -0.85), Vector3(2.92, 0.5, 0.65))
	LeatherModels._bucket(m, WELL + Vector3(0.82, y, -0.3))
	for i: int in 5:
		for row: int in 2:
			WorkshopModels._log(m, Vector3(-3.05 + i * 0.17 + 0.08 * (row % 2), y + 0.08 + row * 0.15, -0.88), Vector3(-3.05 + i * 0.17 + 0.08 * (row % 2), y + 0.08 + row * 0.15, -0.58), 0.075)


## A brick hearth, and on it the copper kettle: a dome, a long neck, and a hatch for the hops.
static func _kettle(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var h := HEARTH
	var r := Rect2(h.x - HEARTH_HALF, h.z - HEARTH_HALF, HEARTH_HALF * 2.0, HEARTH_HALF * 2.0)
	if detail:
		var rng := HouseModels._dice(46, 61)
		for wall: int in 4:
			var f := HouseModels.Face.new(r, wall)
			var row := 0
			var at := y
			while at < KETTLE_Y - 0.12:
				var u := -f.half - 0.16 * (row % 2)
				while u < f.half:
					var to := minf(u + 0.33, f.half)
					if not (wall == 2 and at < 0.5 and to > -0.26 and u < 0.26):
						HouseModels._plate(m, f, maxf(u, -f.half) + 0.006, to - 0.006, at, minf(at + 0.155, KETTLE_Y - 0.1), -0.16, 0.0, WorkshopModels.BRICKS[rng.randi() % 4])
					u += 0.33
				at += 0.165
				row += 1
		m.box(Vector3(h.x - 0.45, y, h.z - 0.45), Vector3(h.x + 0.45, y + 0.05, h.z + 0.45), WorkshopModels.IRON)
		for i: int in 3:
			m.beam(Vector3(h.x - 0.18 + i * 0.16, y + 0.1, h.z + 0.62), Vector3(h.x - 0.1 + i * 0.1, y + 0.13, h.z - 0.1), 0.1, WorkshopModels.BARK)
	else:
		m.box(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, KETTLE_Y - 0.1, r.end.y), WorkshopModels.BRICKS[0])
	m.box(Vector3(r.position.x - 0.06, KETTLE_Y - 0.1, r.position.y - 0.06), Vector3(r.end.x + 0.06, KETTLE_Y, r.end.y + 0.06), ASHLAR, true)
	var k := Vector3(h.x, KETTLE_Y, h.z)
	for ring: Array in [[0.0, 0.12, 0.44], [0.12, 0.4, 0.52], [0.4, 0.47, 0.56], [0.47, 0.6, 0.49], [0.6, 0.71, 0.39], [0.71, 0.8, 0.27], [0.8, 0.88, 0.17], [0.88, 0.94, 0.14]]:
		_ring(m, k, ring[0], ring[1], ring[2], WorkshopModels._tint(COPPER, 1.18 if ring[2] == 0.56 or ring[2] == 0.14 else 1.0 + 0.1 * float(ring[0])), detail)
	_ring(m, k, 0.94, NECK_TOP - KETTLE_Y, 0.1, WorkshopModels._tint(COPPER, 1.05), detail)
	if not detail:
		return
	for up: float in [1.7, 2.5]:
		_ring(m, k, up, up + 0.06, 0.125, WorkshopModels._tint(COPPER, 1.25))
	_ring(m, k, NECK_TOP - KETTLE_Y, NECK_TOP - KETTLE_Y + 0.07, 0.15, WorkshopModels._tint(COPPER, 1.2))
	# the hatch stands open
	m.box(HATCH + Vector3(-0.15, -0.09, -0.12), HATCH + Vector3(0.15, 0.03, 0.0), WorkshopModels._tint(COPPER, 1.25), true)
	m.box(HATCH + Vector3(-0.11, 0.0, -0.11), HATCH + Vector3(0.11, 0.035, -0.02), HouseModels.HOLE)
	m.box(HATCH + Vector3(-0.14, 0.03, -0.16), HATCH + Vector3(0.14, 0.27, -0.12), WorkshopModels._tint(COPPER, 1.12), true)
	# the spout to the side
	m.beam(k + Vector3(0.45, 0.2, 0.05), k + Vector3(0.78, 0.3, 0.05), 0.07, WorkshopModels._tint(COPPER, 1.15))
	m.beam(k + Vector3(0.78, 0.32, 0.05), k + Vector3(0.78, 0.12, 0.05), 0.06, WorkshopModels._tint(COPPER, 1.15))
	m.box(k + Vector3(0.56, 0.3, 0.03), k + Vector3(0.62, 0.4, 0.07), HouseModels.IRON, true)


## The round trough in which the stone runs over the apples; the stone itself turns (BreweryWork).
static func _mill(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var n := 8
	for i: int in n:
		var one := MeshBuilder.new()
		var out := MILL_R * tan(PI / n)
		var c := WorkshopModels._tint(HouseModels.STONES[[1, 3, 0, 1, 3, 1, 0, 3][i]], 1.06)
		one.box(Vector3(-out - 0.004, y, MILL_R - 0.17), Vector3(out - 0.012, MILL_HIGH, MILL_R), c)
		if detail:
			one.box(Vector3(-out - 0.02, y, MILL_R - 0.01), Vector3(out + 0.02, y + 0.14, MILL_R + 0.05), WorkshopModels._tint(HouseModels.STONES[0], 0.98))
		m.append(one, Transform3D(Basis(Vector3.UP, i * TAU / n), MILL))
	_ring(m, MILL, y, 0.2, MILL_R - 0.12, HouseModels.STONES[1], detail)
	_ring(m, MILL, 0.2, MILL_HIGH + 0.02, 0.24, HouseModels.STONES[3], detail)
	m.box(MILL + Vector3(-0.07, MILL_HIGH, -0.07), MILL + Vector3(0.07, 1.12, 0.07), WorkshopModels.WOOD)


## A heavy frame; the screw, the board and the bar are drawn by BreweryWork.
static func _press(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var p := PRESS
	for x: float in [-0.68, 0.68]:
		m.box(p + Vector3(x - 0.09, y, -0.1), p + Vector3(x + 0.09, 1.95, 0.1), WorkshopModels.WOOD)
		m.box(p + Vector3(x - 0.11, y, -0.6), p + Vector3(x + 0.11, y + 0.13, 0.6), WorkshopModels.WOOD)
		if detail:
			for s: float in [-1.0, 1.0]:
				m.beam(p + Vector3(x, y + 0.1, s * 0.52), p + Vector3(x, 0.72, s * 0.08), 0.1, WorkshopModels.LIGHT)
			m.box(p + Vector3(x - 0.13, 1.93, -0.14), p + Vector3(x + 0.13, 2.02, 0.14), WorkshopModels.LIGHT, true)
	m.box(p + Vector3(-0.86, 1.6, -0.13), p + Vector3(0.86, 1.84, 0.13), WorkshopModels.WOOD, true)
	m.box(p + Vector3(-0.62, PRESS_FLOOR - 0.1, -0.5), p + Vector3(0.62, PRESS_FLOOR, 0.5), WorkshopModels.LIGHT, true)
	if detail:
		CowModels._staves(m, p + Vector3(0, PRESS_FLOOR, 0), 0.4, PRESS_RIM - PRESS_FLOOR)
		# the lip, and the tub under it
		m.box(p + Vector3(-0.1, PRESS_FLOOR - 0.06, 0.5), p + Vector3(0.1, PRESS_FLOOR - 0.02, 0.66), WorkshopModels.PALE, true)
		CowModels._staves(m, p + Vector3(0, y, 0.78), 0.17, 0.12)
	else:
		_ring(m, p, PRESS_FLOOR, PRESS_RIM, 0.4, WorkshopModels.LIGHT)


## Two storeys of beams with hollows, on which the barrels lie.
static func _racks(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	var z0 := RACK.z - 0.32
	var z1 := RACK.z + 9.5 * RACK_STEP
	for level: int in 2:
		var h := RACK.y - 0.22 + level * RACK_UP
		for x: float in [-0.18, 0.18]:
			m.box(Vector3(RACK.x + x - 0.05, h - 0.09, z0), Vector3(RACK.x + x + 0.05, h, z1), WorkshopModels.LIGHT, true)
	for i: int in 4:
		var z := lerpf(z0, z1 - 0.08, i / 3.0)
		for x: float in [-0.3, 0.24]:
			m.box(Vector3(RACK.x + x, y, z), Vector3(RACK.x + x + 0.07, RACK.y + RACK_UP + 0.12, z + 0.08), WorkshopModels.WOOD)


static func _well(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	for i: int in 8:
		var one := MeshBuilder.new()
		var out := 0.5 * tan(PI / 8.0)
		for k: int in 3:
			one.box(Vector3(-out - 0.005, y + k * 0.21, 0.34), Vector3(out - 0.01, y + (k + 1) * 0.21 - 0.01, 0.5 + 0.02 * (k % 2)), WorkshopModels._tint(HouseModels.STONES[(i * 3 + k) % 4], 1.04))
		m.append(one, Transform3D(Basis(Vector3.UP, i * PI / 4.0), WELL))
	m.box(WELL + Vector3(-0.32, y, -0.32), WELL + Vector3(0.32, 0.4, 0.32), Color("#4f86a8", 0.0))
	for x: float in [-0.46, 0.46]:
		m.box(WELL + Vector3(x - 0.05, 0.6, -0.05), WELL + Vector3(x + 0.05, 1.5, 0.05), WorkshopModels.WOOD)
	m.beam(WELL + Vector3(-0.6, 1.4, 0), WELL + Vector3(0.6, 1.4, 0), 0.12, WorkshopModels.LIGHT)
	m.beam(WELL + Vector3(0.6, 1.4, 0), WELL + Vector3(0.6, 1.15, 0.14), 0.05, HouseModels.IRON)
	m.beam(WELL + Vector3(0, 1.36, 0), WELL + Vector3(0, 0.95, 0), 0.03, HouseModels.ROPE)
	CowModels._staves(m, WELL + Vector3(0, 0.75, 0), 0.12, 0.2)


## A handcart with two wheels, resting on its handles.
static func _cart(m: MeshBuilder, at: Vector3) -> void:
	var one := MeshBuilder.new()
	one.box(Vector3(-0.32, 0.34, -0.5), Vector3(0.32, 0.4, 0.5), WorkshopModels.PALE, true)
	for x: float in [-0.35, 0.3]:
		one.box(Vector3(x, 0.38, -0.52), Vector3(x + 0.05, 0.62, 0.52), WorkshopModels.LIGHT, true)
	one.box(Vector3(-0.32, 0.38, -0.54), Vector3(0.32, 0.62, -0.49), WorkshopModels.LIGHT, true)
	for x: float in [-0.28, 0.28]:
		one.beam(Vector3(x, 0.38, 0.4), Vector3(x, 0.36, 1.12), 0.06, WorkshopModels.WOOD)
	for x: float in [-0.43, 0.43]:
		for i: int in 8:
			var a := i * TAU / 8.0
			var b := (i + 1) * TAU / 8.0
			one.beam(Vector3(x, 0.32 + sin(a) * 0.29, cos(a) * 0.29 - 0.08), Vector3(x, 0.32 + sin(b) * 0.29, cos(b) * 0.29 - 0.08), 0.065, WorkshopModels.WOOD)
			if i < 4:
				one.beam(Vector3(x, 0.32 + sin(a) * 0.27, cos(a) * 0.27 - 0.08), Vector3(x, 0.32 - sin(a) * 0.27, -cos(a) * 0.27 - 0.08), 0.035, WorkshopModels.LIGHT)
	m.append(one, Transform3D(Basis(Vector3.UP, 0.12), at))


## On the front of the shed: a board with a foaming mug, an apple on one side and a hop cone on the other.
static func _sign(m: MeshBuilder) -> void:
	var f := HouseModels.Face.new(SHED, 2)
	var at := SHED_TOP - 0.62
	for u: float in [-0.42, 0.42]:
		HouseModels._plate(m, f, u - 0.02, u + 0.02, at + 0.5, SHED_TOP - 0.12, -0.12, -0.08, HouseModels.IRON)
	HouseModels._plate(m, f, -0.62, 0.62, at, at + 0.5, -0.13, -0.07, WorkshopModels.WOOD)
	HouseModels._plate(m, f, -0.57, 0.57, at + 0.05, at + 0.45, -0.07, -0.055, WorkshopModels.PALE)
	HouseModels._plate(m, f, -0.1, 0.1, at + 0.1, at + 0.32, -0.055, -0.02, Color("#d9982f", 0.0))
	HouseModels._plate(m, f, 0.1, 0.16, at + 0.15, at + 0.28, -0.055, -0.035, Color("#b87a28", 0.0))
	HouseModels._plate(m, f, -0.12, 0.12, at + 0.31, at + 0.39, -0.055, -0.01, Color("#fbf6e8", 0.0))
	BreweryWork.mark(m, f.at(-0.37, at + 0.24, -0.05), f.u, f.n, false, 1.0)
	BreweryWork.mark(m, f.at(0.37, at + 0.24, -0.05), f.u, f.n, true, 1.0)


# --- inside -------------------------------------------------------------------------------------------------

static func _inside(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	var rng := HouseModels._dice(47, 3)
	for z: int in 7:
		var x := MAIN.position.x + 0.2
		while x < MAIN.end.x - 0.25:
			var w := minf(rng.randf_range(0.45, 0.75), MAIN.end.x - 0.2 - x)
			m.box(Vector3(x + 0.012, y - 0.01, MAIN.position.y + 0.22 + z * 0.57), Vector3(x + w - 0.012, y + 0.02, MAIN.position.y + 0.77 + z * 0.57), WorkshopModels._tint(HouseModels.STONES[rng.randi() % 4], rng.randf_range(1.0, 1.1)))
			x += w
	# two tubs where it ferments, a table with jugs, shelves, sacks and empty barrels
	for x: float in [-5.2, -3.7]:
		CowModels._staves(m, Vector3(x, y, -4.2), 0.62, 1.05)
		_ring(m, Vector3(x, 0, -4.2), 0.88, 0.93, 0.56, Color("#f3e6c0", 0.0))
	WorkshopModels._bench(m, Vector3(-2.4, y, -4.85), Vector3(-0.6, 0.78, -4.2))
	for i: int in 4:
		var at := Vector3(-2.15 + i * 0.42, 0.78, -4.55 + 0.14 * (i % 2))
		m.box(at + Vector3(-0.08, 0, -0.08), at + Vector3(0.08, 0.2, 0.08), Color("#b8623c", 0.0))
		m.box(at + Vector3(-0.045, 0.2, -0.045), at + Vector3(0.045, 0.29, 0.045), Color("#cf7a50", 0.0))
	for high: float in [1.5, 2.0]:
		m.box(Vector3(-2.6, high - 0.05, -5.0), Vector3(-0.4, high, -4.68), WorkshopModels.PALE, true)
		for i: int in 5:
			m.box(Vector3(-2.45 + i * 0.42, high, -4.94), Vector3(-2.28 + i * 0.42, high + 0.2, -4.76), [Color("#b8623c", 0.0), Color("#8d8a86", 0.0), WorkshopModels.LIGHT][i % 3])
	for i: int in 3:
		WorkshopModels._sack(m, Vector3(0.35 + i * 0.5, y, -4.65), 0.24, 0.62)
	WorkshopModels._sack(m, Vector3(0.6, y, -4.1), 0.24, 0.6)
	for i: int in 3:
		WorkshopModels._barrel(m, Vector3(-5.75, y, -2.9 + i * 0.66), 0.28, 0.8)
	WorkshopModels._barrel(m, Vector3(-5.1, y, -1.9), 0.28, 0.8)
	WorkshopModels._bench(m, Vector3(-4.3, y, -2.6), Vector3(-2.6, 0.76, -1.95))
	m.box(Vector3(-4.0, 0.76, -2.45), Vector3(-3.5, 0.775, -2.1), WorkshopModels.LINEN)
	LeatherModels._bucket(m, Vector3(-2.2, y, -2.2))
