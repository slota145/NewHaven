class_name SpiceHouseModels
extends RefCounted
## The drying house after assets/concepts/buildings/spice_garden_v01.jpg: an airy tower of slats full of hanging bundles, open
## at the bottom, with a pointed roof and a chilli for a weathercock; an ochre wing with an arched door; a porch at its end
## with the scales; tables with colourful heaps in the yard. The corners at the back left and at the front right belong to
## whoever builds there. What moves and what is in stock is drawn by CitizensView (SpiceWork).

const HOUSE := &"spice_house"
const PLOTS: Array[Rect2] = [Rect2(-6.45, -3.45, 4.95, 8.9), Rect2(-1.5, -5.45, 3.95, 10.9), Rect2(2.45, -5.45, 4.0, 7.9)]
const TOWER := Rect2(-5.9, -3.2, 4.4, 4.4)
const WING := Rect2(-1.5, -4.2, 7.6, 4.4)
const PORCH := Rect2(2.75, 0.2, 3.35, 2.15)
const LOFT := 2.75
const TOP := 7.0
const LEVELS := 2
const WING_TOP := 2.6
const PITCH := 0.8
const DOOR := 1.05
## The long table with the trays, the table with the scales, the mortar and the stool before it, the rack for fresh bundles.
const TABLE := Vector3(-0.35, 0.0, 3.95)
const TABLE_HALF := Vector2(1.25, 0.42)
const TABLE_TOP := 0.92
const SCALES := Vector3(4.5, 0.0, 1.62)
const SCALES_HALF := Vector2(0.85, 0.34)
const MORTAR := Vector3(-3.7, 0.0, 1.78)
const STOOL := Vector3(-3.7, 0.0, 1.12)
const RACK := Vector3(-4.7, 0.0, 4.55)
const RACK_HALF := 1.25
const RACK_TOP := 1.72
const OCHRE := Color("#dfae5e", 0.0)
const SLAT := Color("#8a5e38", 0.0)
const STONE: Array[Color] = [Color("#a5a7a6", 0.0), Color("#94979a", 0.0), Color("#b4b4b0", 0.0)]
const PAVE: Array[Color] = [Color("#d9c08c", 0.0), Color("#c9ae7a", 0.0), Color("#b9ab92", 0.0)]


static func has(def: BuildingDef) -> bool:
	return def.id == HOUSE


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.boards = false
	s.plaster = OCHRE if which == 0 else Color("#e8c27c", 0.0)
	s.timber = WorkshopModels.TIMBER
	s.roof = [Color("#3f7f77", 0.0), Color("#4a8f86", 0.0), Color("#356f69", 0.0), Color("#56998e", 0.0)]


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	_foot(m, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_tower_foot(m, detail, 1.0)
	_yard(m, detail)
	_loft(m, detail, 1.0)
	_roofs(m, s, detail, 1.0)


static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_foot(base, true)
	_tower_foot(base, true, 1.0)
	_yard(base, true)
	_inside(base)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true, true)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_loft(roof, true, 1.0)
	_roofs(roof, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	_ground(m, b, true)
	if progress < 0.1:
		var plot := MeshBuilder.new()
		HouseModels._plot(plot, WING)
		m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	_foot(m, true)
	if progress >= 0.22 and progress < 0.7:
		GranaryModels._frame(m, WING, WING_TOP, progress >= 0.35, true)
	if progress >= 0.25:
		_tower_foot(m, true, clampf((progress - 0.2) / 0.2, 0.2, 1.0))
	for i: int in 4:
		if progress >= 0.4 + 0.06 * i:
			_walls(m, s, [3, 1, 0, 2][i], true, false)
	if progress >= 0.5:
		_loft(m, true, clampf((progress - 0.5) / 0.3, 0.1, 0.99))
	if progress >= 0.76:
		_roofs(m, s, true, clampf((progress - 0.66) / 0.3, 0.3, 0.85))


# --- the ground and the wing ----------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for i: int in 3:
		AnnexModels.plot_ground(m, PLOTS[i], b, y, [0, -1, 1][i], detail)
	if not detail:
		return
	var rng := HouseModels._dice(47, 3)
	for z: int in 9:
		var x := -5.7 + 0.2 * (z % 2)
		while x < 2.1:
			var w := rng.randf_range(0.36, 0.66)
			if rng.randf() < 0.55 or absf(x - 0.3) < 0.9:
				m.level(Vector2(x + 0.03, 0.75 + z * 0.5), Vector2(minf(x + w, 2.2) - 0.03, 1.2 + z * 0.5), y + 0.012, WorkshopModels._tint(PAVE[rng.randi() % 3], rng.randf_range(0.88, 0.98)))
			x += w
	for i: int in 8:
		var at := Vector3([-6.2, -6.1, -2.9, 1.7, 2.2, 6.2, 6.25, 6.2][i], y, [4.9, 2.6, 5.25, 5.2, 4.7, -0.4, -2.2, 2.2][i])
		for k: int in 4:
			var a := k * 1.7 + i
			m.beam(at, at + Vector3(cos(a) * 0.1, 0.2 + 0.05 * k, sin(a) * 0.1), 0.03, WorkshopModels.GRASS)


static func _foot(m: MeshBuilder, detail: bool) -> void:
	for side: int in [0, 1, 2, 3] as Array[int]:
		var f := HouseModels.Face.new(WING, side)
		if detail:
			HouseModels._stones(m, f, f.half, BuildingModels.FLOOR_Y, WorkshopModels.BASE, 0.07, 0.24, HouseModels._dice(roundi(f.half * 10.0), 45 + side))
		else:
			HouseModels._flat(m, f, -f.half, f.half, BuildingModels.FLOOR_Y, WorkshopModels.BASE, 0.07, STONE[1])


static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool) -> void:
	var f := HouseModels.Face.new(WING, side)
	var a := f.at(-f.half, BuildingModels.FLOOR_Y, -BuildingModels.WALL)
	var b := f.at(f.half, WING_TOP, 0.0)
	m.box(a.min(b), a.max(b), s.plaster)
	HouseModels._plate(m, f, -f.half, f.half, WING_TOP - 0.18, WING_TOP, 0.0, 0.06, s.timber)
	var posts: Array[float] = [-1.0, 1.0]
	if side >= 2:
		posts = [-1.0, -0.36, 0.3, 1.0]
	for end: float in posts:
		var u := end * (f.half - 0.1)
		HouseModels._plate(m, f, u - 0.1, u + 0.1, WorkshopModels.BASE - 0.06, WING_TOP - 0.18, 0.0, 0.06, s.timber)
	if detail:
		var rng := HouseModels._dice(60 + side, 79)
		for i: int in roundi(f.half * 3.0):
			# where the plaster has faded in the sun
			var u := rng.randf_range(-f.half + 0.25, f.half - 0.7)
			var y := WorkshopModels.BASE + 0.1 + rng.randf_range(0.0, 1.5)
			HouseModels._plate(m, f, u, u + rng.randf_range(0.2, 0.5), y, y + rng.randf_range(0.06, 0.16), 0.0, 0.012, WorkshopModels._tint(s.plaster, [0.92, 1.07][i % 2]))
		for end: float in [-1.0, 1.0]:
			m.beam(f.at(end * (f.half - 0.15), WING_TOP - 0.85, 0.02), f.at(end * (f.half - 0.8), WING_TOP - 0.15, 0.02), 0.11, s.timber)
	if inside:
		var from := m.colors.size()
		var g := f.inner()
		HouseModels._plate(m, g, -g.half, g.half, WING_TOP - 0.18, WING_TOP, 0.0, 0.07, s.timber)
		WorkshopModels._mark(m, from)
	match side:
		0:
			HouseModels._window(m, f, 0.0, 1.2, 0.66, 0.74, s, false, detail)
		2:
			WineryModels._cellar_door(m, f, DOOR - WING.get_center().x, detail)
			HouseModels._window(m, f, 2.55, 1.25, 0.66, 0.68, s, false, detail)
			if detail:
				# strings of garlic and chilli beside the door
				for i: int in 2:
					for k: int in 6:
						var at := f.at((-0.32 if i == 0 else -2.18) + (0.05 if k % 2 else -0.05), 2.1 - k * 0.12, 0.1)
						m.box(at - Vector3(0.06, 0.05, 0.05), at + Vector3(0.05, 0.05, 0.05), WorkshopModels._tint(SpiceModels.HEAPS[1] if i else Color("#f1e6cc", 0.0), 1.0 - 0.09 * (k % 2)), true)
		3:
			for u: float in [-1.9, 1.7]:
				HouseModels._window(m, f, u, 1.2, 0.62, 0.7, s, false, detail)


static func _inside(m: MeshBuilder) -> void:
	var from := m.colors.size()
	var y := BuildingModels.FLOOR_Y
	HouseModels._planks(m, WING.position + Vector2(0.2, 0.2), WING.end - Vector2(0.2, 0.2), y + 0.01)
	for i: int in 5:
		SpiceModels.pot(m, Vector3(-0.8 + i * 0.75, y, -3.6), 1.5, i, i % 2 == 0)
	for level: float in [1.15, 1.65]:
		m.box(Vector3(3.0, level, -3.95), Vector3(5.8, level + 0.05, -3.6), WorkshopModels.LIGHT, true)
		for i: int in 7:
			SpiceModels.pot(m, Vector3(3.2 + i * 0.4, level + 0.05, -3.78), 0.75, (i + int(level * 2.0)) % 5, i % 3 != 0)
	WorkshopModels._bench(m, Vector3(3.2, y, -2.2), Vector3(5.2, 0.85, -1.6))
	for i: int in 9:
		bundle(m, Vector3(-0.9 + i * 0.75, 2.45, -1.9 + 0.3 * (i % 2)), i, 1.0)
	WorkshopModels._mark(m, from)


# --- the tower ------------------------------------------------------------------------------------------------

## Four thick posts with braces; boards only at the back.
static func _tower_foot(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := TOWER
	var top := lerpf(y + 0.4, LOFT, up)
	for x: float in [r.position.x + 0.16, r.end.x - 0.16]:
		for z: float in [r.position.y + 0.16, r.end.y - 0.16]:
			m.box(Vector3(x - 0.24, y - 0.02, z - 0.24), Vector3(x + 0.24, y + 0.26, z + 0.24), STONE[1])
			m.box(Vector3(x - 0.16, y + 0.26, z - 0.16), Vector3(x + 0.16, top, z + 0.16), WorkshopModels.TIMBER)
	var back := HouseModels.Face.new(r, 3)
	var n := 13 if detail else 1
	for i: int in n:
		var u := lerpf(-back.half + 0.3, back.half - 0.3, i / float(n))
		HouseModels._plate(m, back, u, lerpf(-back.half + 0.3, back.half - 0.3, (i + 1.0) / n) - 0.02, y, top - 0.06, -0.24, -0.16, WorkshopModels._tint(SLAT, 0.9 + 0.08 * (i % 3)))
	HouseModels._planks(m, r.position + Vector2(0.3, 0.3), Vector2(r.end.x - 0.3, r.end.y - 1.3), y + 0.02)
	if up < 1.0:
		return
	for side: int in 3 if detail else 0:
		var f := HouseModels.Face.new(r, side)
		for end: float in [-1.0, 1.0]:
			m.beam(f.at(end * (f.half - 0.16), LOFT - 0.85, -0.16), f.at(end * (f.half - 0.95), LOFT - 0.05, -0.16), 0.14, WorkshopModels.TIMBER)


## Two storeys of slats with air between them, and behind them bundles in all colours.
static func _loft(m: MeshBuilder, detail: bool, share: float) -> void:
	var r := TOWER
	var top := lerpf(LOFT + 0.4, TOP, share)
	for x: float in [r.position.x + 0.16, r.end.x - 0.16]:
		for z: float in [r.position.y + 0.16, r.end.y - 0.16]:
			m.box(Vector3(x - 0.14, LOFT, z - 0.14), Vector3(x + 0.14, top, z + 0.14), WorkshopModels.TIMBER)
	m.box(Vector3(r.position.x + 0.05, LOFT - 0.02, r.position.y + 0.05), Vector3(r.end.x - 0.05, LOFT + 0.12, r.end.y - 0.05), WorkshopModels.WOOD, true)
	var tall := (TOP - LOFT) / LEVELS
	for level: int in LEVELS + 1:
		var y := LOFT + level * tall
		if y > top + 0.05:
			return
		for side: int in 4:
			var f := HouseModels.Face.new(r, side)
			HouseModels._plate(m, f, -f.half - 0.04, f.half + 0.04, y - 0.12, y + 0.12, -0.2, 0.06, WorkshopModels.TIMBER)
	for level: int in LEVELS:
		var y := LOFT + level * tall + 0.12
		var end := y + tall - 0.24
		if end > top:
			return
		if level:
			m.box(Vector3(r.position.x + 0.2, y - 0.12, r.position.y + 0.2), Vector3(r.end.x - 0.2, y - 0.04, r.end.y - 0.2), WorkshopModels.WOOD, true)
		# it is dark in there
		m.box(Vector3(r.position.x + 0.9, y - 0.05, r.position.y + 0.9), Vector3(r.end.x - 0.9, end, r.end.y - 0.9), Color("#4a3322", 0.0))
		for side: int in 4:
			var f := HouseModels.Face.new(r, side)
			var n := 13 if detail else 7
			for i: int in n:
				var u := lerpf(-f.half + 0.34, f.half - 0.34, i / float(n - 1))
				HouseModels._plate(m, f, u - 0.045, u + 0.045, y, end, -0.22, -0.16, WorkshopModels._tint(SLAT, 0.94 + 0.07 * (i % 3)))
			HouseModels._plate(m, f, -f.half + 0.3, f.half - 0.3, y + 0.62, y + 0.7, -0.17, -0.1, WorkshopModels.WOOD)
			if side == 3 and not detail:
				continue
			for i: int in 6:
				# in front of the slats, where the wind gets at them
				var at := f.at(lerpf(-f.half + 0.55, f.half - 0.55, i / 5.0), end - 0.06, -0.02)
				bundle(m, at, i * 2 + side + level * 3, 1.25 if detail else 1.3, detail)


## Something tied together, hanging from `at`.
static func bundle(m: MeshBuilder, at: Vector3, tone: int, k: float, detail := true) -> void:
	var c: Color = [Color("#e0a63a", 0.0), Color("#c22f24", 0.0), Color("#6f9a3f", 0.0), Color("#d9bd7c", 0.0), Color("#c22f24", 0.0), Color("#8d63c9", 0.0), Color("#d77b2c", 0.0)][tone % 7]
	if not detail:
		m.box(at - Vector3(0.11, 0.56, 0.08) * k, at + Vector3(0.11, -0.1, 0.08) * k, c)
		return
	m.box(at - Vector3(0.012, 0.16, 0.012) * k, at + Vector3(0.012, 0.0, 0.012) * k, HouseModels.ROPE)
	m.box(at + Vector3(-0.05, -0.2, -0.05) * k, at + Vector3(0.05, -0.12, 0.05) * k, HouseModels.ROPE, true)
	for i: int in 5:
		var a := i * TAU / 5.0 + tone
		var d := Vector3(cos(a), 0, sin(a)) * k
		m.beam(at + d * 0.03 + Vector3(0, -0.17, 0) * k, at + d * 0.095 + Vector3(0, -0.46 - 0.05 * (i % 3), 0) * k, 0.085 * k, WorkshopModels._tint(c, 0.88 + 0.09 * (i % 3)))


# --- the yard -------------------------------------------------------------------------------------------------

static func _table(m: MeshBuilder, at: Vector3, half: Vector2, top: float) -> void:
	var y := BuildingModels.FLOOR_Y
	m.box(at + Vector3(-half.x, top - 0.07, -half.y), at + Vector3(half.x, top, half.y), WorkshopModels.LIGHT, true)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.box(at + Vector3(x * (half.x - 0.09) - 0.05, y, z * (half.y - 0.08) - 0.05), at + Vector3(x * (half.x - 0.09) + 0.05, top - 0.07, z * (half.y - 0.08) + 0.05), WorkshopModels.WOOD)


static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	_table(m, TABLE, TABLE_HALF, TABLE_TOP)
	_table(m, SCALES, SCALES_HALF, TABLE_TOP)
	# trays, each for another spice; how full they are is SpiceWork's business
	for i: int in 3:
		var at := TABLE + Vector3(-0.8 + i * 0.8, TABLE_TOP, 0.04)
		m.box(at + Vector3(-0.35, 0, -0.32), at + Vector3(0.35, 0.03, 0.32), WorkshopModels.WOOD)
		for s: float in [-1.0, 1.0]:
			m.box(at + Vector3(-0.36, 0, s * 0.32 - 0.02), at + Vector3(0.36, 0.09, s * 0.32 + 0.02), WorkshopModels.PALE)
			m.box(at + Vector3(s * 0.35 - 0.02, 0, -0.32), at + Vector3(s * 0.35 + 0.02, 0.09, 0.32), WorkshopModels.PALE)
	# the rack for fresh bundles
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.beam(RACK + Vector3(s * RACK_HALF, y, z * 0.36), RACK + Vector3(s * RACK_HALF, RACK_TOP + 0.08, z * -0.04), 0.09, WorkshopModels.WOOD)
	m.beam(RACK + Vector3(-RACK_HALF - 0.14, RACK_TOP, 0), RACK + Vector3(RACK_HALF + 0.14, RACK_TOP, 0), 0.08, WorkshopModels.TIMBER)
	# the stool and the mortar
	CoopWork._round(m, STOOL + Vector3(0, LeatherModels.STOOL - 0.07, 0), 0.19, 0.07, WorkshopModels.LIGHT)
	for i: int in 3:
		var a := i * TAU / 3.0 + 0.5
		m.beam(STOOL + Vector3(cos(a) * 0.17, y, sin(a) * 0.17), STOOL + Vector3(cos(a) * 0.09, LeatherModels.STOOL - 0.05, sin(a) * 0.09), 0.05, WorkshopModels.WOOD)
	for ring: Array in [[0.0, 0.06, 0.2], [0.06, 0.12, 0.13], [0.12, 0.24, 0.22], [0.24, 0.42, 0.27], [0.42, 0.47, 0.29]]:
		CoopWork._round(m, MORTAR + Vector3(0, y + float(ring[0]), 0), ring[2], float(ring[1]) - float(ring[0]), STONE[1])
	CoopWork._round(m, MORTAR + Vector3(0, y + 0.47, 0), 0.23, 0.006, HouseModels.HOLE)
	# the porch at the end of the wing
	for x: float in [PORCH.position.x + 0.12, PORCH.end.x - 0.12]:
		m.box(Vector3(x - 0.09, y, PORCH.end.y - 0.18), Vector3(x + 0.09, 2.0, PORCH.end.y), WorkshopModels.TIMBER)
	m.box(Vector3(PORCH.position.x, 1.98, PORCH.end.y - 0.19), Vector3(PORCH.end.x, 2.14, PORCH.end.y + 0.01), WorkshopModels.TIMBER, true)
	if not detail:
		return
	for i: int in 2:
		WorkshopModels._barrel(m, Vector3([-1.12, 2.35][i], y, [0.6, 0.62][i]), 0.29, 0.76)
	SpiceModels.pot(m, Vector3(-1.15, y, 1.35), 1.5, 2)
	SpiceModels.pot(m, Vector3(1.75, y, 4.7), 1.3, 1, false)
	SpiceModels.pot(m, Vector3(1.4, y, 5.1), 1.15, 0, false)
	OilMillModels._log_pile(m, Vector3(5.75, y, 2.0))


# --- the roofs ------------------------------------------------------------------------------------------------

static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var half := WING.size.y * 0.5
	var out := 0.3
	var from := WING.position.x + 0.02
	var to := WING.end.x + 0.28
	var one := MeshBuilder.new()
	HouseModels._slopes(one, s, half + out, WING_TOP - out * PITCH + 0.06, (to - from) * 0.5, 0.0, PITCH, detail, share, HouseModels._dice(41, 5), 0.21)
	m.append(one, GranaryModels._roof_place(Rect2(from, WING.position.y, to - from, WING.size.y), true))
	OilMillModels._gable(m, s, HouseModels.Face.new(WING, 0), WING_TOP, detail)
	OilMillModels._gable(m, s, HouseModels.Face.new(WING, 1), WING_TOP, detail)
	# the porch: one flat slope that goes on from the eaves
	var rows := 6
	for i: int in rows:
		if i >= rows * share:
			break
		var z1 := lerpf(PORCH.end.y + 0.22, PORCH.position.y + 0.1, i / float(rows))
		var z0 := lerpf(PORCH.end.y + 0.22, PORCH.position.y - 0.1, (i + 1.0) / rows)
		var y := lerpf(2.1, WING_TOP + 0.02, i / float(rows))
		var x := PORCH.position.x - 0.2
		var n := 0
		while x < PORCH.end.x + 0.27:
			var w := minf(0.62 + 0.2 * ((i * 3 + n) % 3), PORCH.end.x + 0.28 - x) if detail else 9.0
			m.box(Vector3(x, y, z0), Vector3(minf(x + w, PORCH.end.x + 0.28), y + 0.12, z1), HouseModels._shade(s.roof[(i + n * 2) % 4], 0.98), true)
			x += w
			n += 1
	_point(m, s, detail, share)


## The pointed roof of the tower with its weathercock.
static func _point(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var c := Vector3(TOWER.get_center().x, 0, TOWER.get_center().y)
	var wide := TOWER.size.x * 0.5 + 0.5
	var step := 0.22 if detail else 0.44
	var layers := roundi(2.3 / step)
	var rng := HouseModels._dice(43, 5)
	for i: int in layers:
		if i >= layers * share:
			return
		var r := wide * (1.0 - i / float(layers)) + 0.05
		var y := TOP - 0.02 + i * step
		m.box(c + Vector3(-r, y, -r), c + Vector3(r, y + step, r), HouseModels._shade(s.roof[i % 4], 0.97), i == 0)
		for side: int in 4 if detail else 0:
			var f := HouseModels.Face.new(Rect2(c.x - r, c.z - r, r * 2.0, r * 2.0), side)
			var u := -r
			while u < r - 0.05:
				var w := minf(rng.randf_range(0.35, 0.8), r - u)
				HouseModels._flat(m, f, u, u + w, y, y + step, 0.004, HouseModels._shade(s.roof[rng.randi() % 4], 0.84 + 0.05 * (side % 2)))
				u += w
	var top := TOP + 2.3
	m.box(c + Vector3(-0.16, top - 0.1, -0.16), c + Vector3(0.16, top + 0.12, 0.16), WorkshopModels.WOOD)
	m.box(c + Vector3(-0.03, top, -0.03), c + Vector3(0.03, top + 0.95, 0.03), WorkshopModels.IRON)
	m.box(c + Vector3(-0.5, top + 0.5, -0.02), c + Vector3(0.5, top + 0.55, 0.02), WorkshopModels.IRON, true)
	for i: int in 3:
		m.box(c + Vector3(0.36 + i * 0.06, top + 0.43 + i * 0.03, -0.02), c + Vector3(0.44 + i * 0.06, top + 0.62 - i * 0.03, 0.02), WorkshopModels.IRON, true)
	m.box(c + Vector3(-0.56, top + 0.42, -0.02), c + Vector3(-0.42, top + 0.63, 0.02), WorkshopModels.IRON, true)
	# the chilli
	var red := Color("#cf2d22", 0.0)
	for i: int in 7:
		var u := i / 6.0
		var r := lerpf(0.15, 0.04, u * u)
		var p := c + Vector3(0.34 - 0.13 * i, top + 1.14 - 0.16 * sin(u * 2.4) + 0.12 * u, 0)
		m.box(p - Vector3(0.09, r, r), p + Vector3(0.09, r, r), WorkshopModels._tint(red, 1.0 + 0.06 * (i % 2)), true)
	m.box(c + Vector3(0.38, top + 1.04, -0.08), c + Vector3(0.5, top + 1.25, 0.08), Color("#4f8a3a", 0.0), true)
	m.beam(c + Vector3(0.46, top + 1.16, 0), c + Vector3(0.66, top + 1.36, 0), 0.06, Color("#4f8a3a", 0.0))

