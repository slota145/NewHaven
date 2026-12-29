class_name OilMillModels
extends RefCounted
## The oil mill after assets/concepts/buildings/olive_grove_v01.jpg, on an L: pale walls with grey corner stones under low
## red roofs, an open porch at the end of the taller wing with the press in it, an arched door, and in the yard the round
## basin with the rolling stone. The corners at the back right and at the front left belong to whoever builds there.
## Olives, jars, soap and whatever moves is drawn by CitizensView (OilWork).

const MILL_HOUSE := &"oil_mill"
const PLOTS: Array[Rect2] = [Rect2(-5.95, -4.95, 4.9, 7.95), Rect2(-1.05, -2.95, 7.0, 7.95)]
const LONG := Rect2(-5.8, -4.8, 4.6, 7.6)
const ROOM := Rect2(-5.8, -4.8, 4.6, 4.2)
const WING := Rect2(-1.2, -2.8, 7.0, 3.4)
const TOP := 2.95
const WING_TOP := 2.55
const PITCH := 0.62
const DOOR := 0.5
const BASIN := Vector3(2.95, 0.0, 3.05)
const PRESS := Vector3(-3.5, 0.0, 1.0)
const PRESS_FLOOR := 0.34
## The table where soap is cut: its middle and half its size; the kettle; the big jar into which oil is poured.
const TABLE := Vector3(2.75, 0.0, 0.98)
const TABLE_HALF := Vector2(0.72, 0.26)
const TABLE_TOP := 0.98
const KETTLE := Vector3(5.25, 0.0, 1.25)
const JAR := Vector3(5.45, 0.0, 2.35)
const CHIMNEY := Vector2(-5.0, -2.9)
const CHIMNEY_TOP := 5.0
const STONE: Array[Color] = [Color("#e8d7ad", 0.0), Color("#d3bb8b", 0.0), Color("#c6ab7a", 0.0), Color("#f0e3c3", 0.0)]
const CORNER: Array[Color] = [Color("#b9b3a5", 0.0), Color("#a8a295", 0.0), Color("#c6c0b1", 0.0)]


static func has(def: BuildingDef) -> bool:
	return def.id == MILL_HOUSE


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.boards = false
	s.plaster = Color("#e6d5ab", 0.0) if which == 0 else Color("#eadfc0", 0.0)
	s.timber = WorkshopModels.TIMBER
	s.roof = [Color("#bd4a30", 0.0), Color("#ca5a3c", 0.0), Color("#ab3f2a", 0.0), Color("#d36846", 0.0)]


static func chimney_top() -> Vector3:
	return Vector3(CHIMNEY.x, CHIMNEY_TOP + 0.05, CHIMNEY.y)


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	_foot(m, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_porch(m, detail, 1.0)
	_yard(m, detail)
	_roofs(m, s, detail, 1.0)


static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_foot(base, true)
	_porch(base, true, 1.0)
	_yard(base, true)
	_inside(base)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true, true)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_roofs(roof, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


## The heavy basin comes first, while there is still room for it.
static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	_ground(m, b, true)
	if progress < 0.12:
		var plot := MeshBuilder.new()
		HouseModels._plot(plot, LONG)
		m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	_foot(m, true)
	if progress >= 0.2:
		_basin(m, true)
	if progress >= 0.25 and progress < 0.85:
		GranaryModels._frame(m, ROOM, TOP, progress >= 0.45, true)
	if progress >= 0.4:
		_porch(m, true, clampf((progress - 0.3) / 0.35, 0.2, 1.0))
	for i: int in 4:
		if progress >= 0.5 + 0.06 * i:
			_walls(m, s, [3, 1, 0, 2][i], true, false)
	if progress >= 0.76:
		_roofs(m, s, true, clampf((progress - 0.66) / 0.3, 0.3, 0.8))


# --- pieces ---------------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for i: int in 2:
		AnnexModels.plot_ground(m, PLOTS[i], b, y, [-1, 1][i], detail)
	if not detail:
		return
	var rng := HouseModels._dice(46, 3)
	# flat stones from the door to the gate, and here and there around the basin
	for z: int in 8:
		var x := -0.35 + 0.16 * (z % 2)
		while x < 1.35:
			var w := rng.randf_range(0.36, 0.66)
			if rng.randf() < 0.88:
				m.level(Vector2(x + 0.03, 0.62 + z * 0.54), Vector2(minf(x + w, 1.45) - 0.03, 1.12 + z * 0.54), y + 0.012, WorkshopModels._tint(STONE[rng.randi() % 4], rng.randf_range(0.84, 0.95)))
			x += w
	for i: int in 9:
		var a := i * TAU / 9.0
		var at := Vector2(BASIN.x, BASIN.z) + Vector2.from_angle(a) * rng.randf_range(1.5, 1.95)
		if at.y < 4.8 and at.x < 5.7:
			m.level(at - Vector2(0.17, 0.13), at + Vector2(0.17, 0.13), y + 0.01, WorkshopModels._tint(STONE[i % 4], 0.9))
	for g: Rect2 in [Rect2(-1.0, 4.45, 0.8, 0.5), Rect2(1.7, 4.72, 4.2, 0.22), Rect2(5.72, 2.9, 0.2, 2.0), Rect2(-5.9, 2.82, 4.6, 0.16)]:
		m.level(g.position, g.end, y + 0.006, OliveModels.DRY[1])
	for i: int in 9:
		var at := Vector3([-0.75, -0.4, 2.0, 2.9, 4.4, 5.2, 5.82, 5.8, -1.0][i], y, [4.75, 4.6, 4.85, 4.84, 4.85, 4.82, 3.9, 4.6, 3.6][i])
		for k: int in 4:
			var a := k * 1.7 + i
			m.beam(at, at + Vector3(cos(a) * 0.1, 0.2 + 0.05 * k, sin(a) * 0.1), 0.03, OliveModels.DRY[(i + k) % 3])


static func _foot(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for one: Array in [[ROOM, 1], [ROOM, 2], [ROOM, 3], [WING, 0], [WING, 2], [WING, 3], [Rect2(ROOM.position, Vector2(ROOM.size.x, WING.position.y - ROOM.position.y)), 0]]:
		var f := HouseModels.Face.new(one[0], one[1])
		if detail:
			HouseModels._stones(m, f, f.half, y, WorkshopModels.BASE, 0.07, 0.24, HouseModels._dice(roundi(f.half * 10.0), 35 + int(one[1])))
		else:
			HouseModels._flat(m, f, -f.half, f.half, y, WorkshopModels.BASE, 0.07, HouseModels.STONES[1])


static func _wall(m: MeshBuilder, s: WorkshopModels.Look, r: Rect2, side: int, top: float, salt: int, detail: bool, inside: bool) -> HouseModels.Face:
	var f := HouseModels.Face.new(r, side)
	var a := f.at(-f.half, BuildingModels.FLOOR_Y, -BuildingModels.WALL)
	var b := f.at(f.half, top, 0.0)
	m.box(a.min(b), a.max(b), s.plaster)
	HouseModels._plate(m, f, -f.half, f.half, top - 0.14, top, 0.0, 0.05, s.timber)
	if detail:
		var rng := HouseModels._dice(salt, 79)
		for i: int in roundi(f.half * 6.0):
			var u := rng.randf_range(-f.half + 0.25, f.half - 0.6)
			var y := WorkshopModels.BASE + 0.1 + 0.17 * rng.randi_range(0, 10)
			HouseModels._plate(m, f, u, u + rng.randf_range(0.2, 0.42), y, y + 0.14, 0.0, 0.016, STONE[1 + rng.randi() % 2])
		# grey blocks at the corners, long and short by turns
		for end: float in [-1.0, 1.0]:
			for i: int in 7:
				var y := WorkshopModels.BASE + i * (top - 0.14 - WorkshopModels.BASE) / 7.0
				var u := end * (f.half - (0.32 if i % 2 else 0.2))
				HouseModels._plate(m, f, minf(u, end * (f.half + 0.03)), maxf(u, end * (f.half + 0.03)), y + 0.01, y + (top - 0.14 - WorkshopModels.BASE) / 7.0 - 0.01, 0.0, 0.035, CORNER[(i + salt) % 3])
	if inside:
		var from := m.colors.size()
		var g := f.inner()
		HouseModels._plate(m, g, -g.half, g.half, top - 0.15, top, 0.0, 0.07, s.timber)
		WorkshopModels._mark(m, from)
	return f


static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool) -> void:
	match side:
		0:
			_wall(m, s, ROOM, 0, TOP, 1, detail, inside)
			HouseModels._window(m, _wall(m, s, WING, 0, WING_TOP, 2, detail, inside), 0.0, 1.15, 0.66, 0.74, s, false, detail)
		1:
			HouseModels._window(m, _wall(m, s, ROOM, 1, TOP, 3, detail, inside), 0.3, 1.25, 0.66, 0.74, s, false, detail)
		2:
			var f := _wall(m, s, ROOM, 2, TOP, 4, detail, inside)
			_door(m, f, -1.25, detail)
			var g := _wall(m, s, WING, 2, WING_TOP, 5, detail, inside)
			WineryModels._cellar_door(m, g, DOOR - WING.get_center().x, detail)
			HouseModels._window(m, g, 1.65, 1.2, 0.68, 0.72, s, true, detail)
		3:
			HouseModels._window(m, _wall(m, s, ROOM, 3, TOP, 6, detail, inside), 0.0, 1.25, 0.66, 0.74, s, false, detail)
			var f := _wall(m, s, WING, 3, WING_TOP, 7, detail, inside)
			for u: float in [-1.7, 1.5]:
				HouseModels._window(m, f, u, 1.15, 0.62, 0.7, s, false, detail)


## The way from the porch into the room behind it.
static func _door(m: MeshBuilder, f: HouseModels.Face, u: float, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	HouseModels._plate(m, f, u - 0.5, u + 0.5, y, 2.12, 0.0, 0.08, WorkshopModels.TIMBER)
	for i: int in 4 if detail else 1:
		var w := 0.21 if detail else 0.84
		HouseModels._plate(m, f, u - 0.42 + i * 0.21, u - 0.42 + i * 0.21 + w - 0.012, y, 2.02, 0.08, 0.1, WorkshopModels._tint(WorkshopModels.WOOD, 1.0 + 0.09 * (i % 2)))


## Two posts with braces under the front gable, a beam along the side, a low wall.
static func _porch(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := LONG
	var top := lerpf(y + 0.3, TOP, clampf(up * 1.4, 0.0, 1.0))
	for x: float in [r.position.x + 0.13, r.end.x - 0.13]:
		m.box(Vector3(x - 0.17, y, r.end.y - 0.3), Vector3(x + 0.17, y + 0.3, r.end.y + 0.04), CORNER[1])
		m.box(Vector3(x - 0.11, y + 0.3, r.end.y - 0.24), Vector3(x + 0.11, top, r.end.y - 0.02), WorkshopModels.TIMBER)
	var z0 := ROOM.end.y
	var n := 7 if detail else 1
	for i: int in n:
		for row: int in 3 if detail else 1:
			var z := lerpf(z0, r.end.y - 0.32, i / float(n))
			var z1 := lerpf(z0, r.end.y - 0.32, (i + 1.0) / n)
			var h0 := y + row * 0.25
			m.box(Vector3(r.position.x, h0, z + 0.008), Vector3(r.position.x + 0.26, h0 + (0.24 if detail else 0.75), z1 - 0.008), WorkshopModels._tint(CORNER[(i * 2 + row) % 3], 0.97 + 0.04 * (i % 2)))
	if up < 0.7:
		return
	for x: float in [r.position.x + 0.13, r.end.x - 0.13]:
		m.box(Vector3(x - 0.1, TOP - 0.16, z0), Vector3(x + 0.1, TOP + 0.02, r.end.y), WorkshopModels.TIMBER)
		m.beam(Vector3(x, TOP - 0.85, r.end.y - 0.13), Vector3(x, TOP - 0.12, r.end.y - 0.85), 0.12, WorkshopModels.TIMBER)
		var way := 1.0 if x < r.get_center().x else -1.0
		m.beam(Vector3(x, TOP - 0.85, r.end.y - 0.13), Vector3(x + way * 0.72, TOP - 0.08, r.end.y - 0.13), 0.12, WorkshopModels.TIMBER)


static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	_basin(m, detail)
	_press(m, detail)
	# the table for soap
	m.box(TABLE + Vector3(-TABLE_HALF.x, TABLE_TOP - 0.07, -TABLE_HALF.y), TABLE + Vector3(TABLE_HALF.x, TABLE_TOP, TABLE_HALF.y), WorkshopModels.LIGHT, true)
	for x: float in [-1.0, 1.0]:
		m.box(TABLE + Vector3(x * (TABLE_HALF.x - 0.09) - 0.05, y, -TABLE_HALF.y + 0.03), TABLE + Vector3(x * (TABLE_HALF.x - 0.09) + 0.05, TABLE_TOP - 0.07, TABLE_HALF.y - 0.03), WorkshopModels.WOOD)
	# the kettle on its ring of stones
	for i: int in 8 if detail else 0:
		var a := i * TAU / 8.0
		var at := KETTLE + Vector3(cos(a) * 0.46, y, sin(a) * 0.46)
		if i != 4:
			m.box(at - Vector3(0.13, 0, 0.13), at + Vector3(0.13, 0.22 + 0.03 * (i % 2), 0.13), WorkshopModels._tint(CORNER[i % 3], 0.85))
	for ring: Array in [[0.32, 0.42, 0.28], [0.42, 0.62, 0.38], [0.62, 0.84, 0.42]]:
		CoopWork._round(m, KETTLE + Vector3(0, y + float(ring[0]) - 0.1, 0), ring[2], float(ring[1]) - float(ring[0]), WorkshopModels.IRON)
	CoopWork._round(m, KETTLE + Vector3(0, y + 0.74, 0), 0.45, 0.05, WorkshopModels._tint(WorkshopModels.IRON, 1.25))
	jar(m, JAR + Vector3(0, y, 0), 1.0)
	if not detail:
		return
	WorkshopModels._barrel(m, Vector3(-0.72, y, 1.02), 0.29, 0.78)
	_log_pile(m, Vector3(4.25, y, 0.82))


## A pile of split wood for the kettle, always a little of it.
static func _log_pile(m: MeshBuilder, at: Vector3) -> void:
	for i: int in 6:
		var x: float = -0.24 + 0.16 * (i if i < 4 else i - 3.5)
		WorkshopModels._log(m, at + Vector3(x, 0.08 + (0.14 if i >= 4 else 0.0), -0.16), at + Vector3(x, 0.08 + (0.14 if i >= 4 else 0.0), 0.2), 0.08)


## The basin of grey stone in which the olives are crushed; the bar and the stone are drawn by OilWork.
static func _basin(m: MeshBuilder, detail: bool) -> void:
	var one := MeshBuilder.new()
	BreweryModels._mill(one, detail)
	m.append(one, Transform3D(Basis.IDENTITY, BASIN - BreweryModels.MILL))


## Two posts, a heavy beam with the screw, a bed with a rim and a spout to the front.
static func _press(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var p := PRESS
	for x: float in [-0.74, 0.74]:
		m.box(p + Vector3(x - 0.11, y, -0.12), p + Vector3(x + 0.11, 2.15, 0.12), WorkshopModels.WOOD)
		m.box(p + Vector3(x - 0.13, y, -0.62), p + Vector3(x + 0.13, y + 0.14, 0.62), WorkshopModels.TIMBER)
		if detail:
			for s: float in [-1.0, 1.0]:
				m.beam(p + Vector3(x, y + 0.1, s * 0.54), p + Vector3(x, 0.8, s * 0.09), 0.11, WorkshopModels.LIGHT)
	m.box(p + Vector3(-0.95, 1.78, -0.16), p + Vector3(0.95, 2.06, 0.16), WorkshopModels.TIMBER, true)
	CoopWork._round(m, p + Vector3(0, y, 0), 0.5, PRESS_FLOOR - y, CORNER[1])
	CoopWork._round(m, p + Vector3(0, PRESS_FLOOR, 0), 0.56, 0.05, CORNER[2])
	if detail:
		m.box(p + Vector3(-0.08, PRESS_FLOOR - 0.03, 0.5), p + Vector3(0.08, PRESS_FLOOR + 0.02, 0.74), CORNER[0], true)
		CowModels._staves(m, p + Vector3(0, y, 0.86), 0.2, 0.2)


## A big clay jar with a wide mouth.
static func jar(m: MeshBuilder, at: Vector3, k: float) -> void:
	var c := PotteryModels.FIRED
	for ring: Array in [[0.0, 0.08, 0.17, 0.86], [0.08, 0.2, 0.25, 0.95], [0.2, 0.42, 0.3, 1.0], [0.42, 0.54, 0.26, 1.05], [0.54, 0.6, 0.18, 0.95], [0.6, 0.66, 0.23, 1.12]]:
		CoopWork._round(m, at + Vector3(0, float(ring[0]) * k, 0), float(ring[2]) * k, (float(ring[1]) - float(ring[0])) * k, WorkshopModels._tint(c, ring[3]))
	CoopWork._round(m, at + Vector3(0, 0.66 * k, 0), 0.17 * k, 0.005, HouseModels.HOLE)


static func _inside(m: MeshBuilder) -> void:
	var from := m.colors.size()
	for r: Rect2 in [ROOM, WING]:
		HouseModels._planks(m, r.position + Vector2(0.2, 0.2), r.end - Vector2(0.2, 0.2), BuildingModels.FLOOR_Y + 0.01)
	for i: int in 4:
		jar(m, Vector3(2.0 + i * 0.8, BuildingModels.FLOOR_Y, -2.3), 1.15)
	HouseModels._hearth(m, Vector3(CHIMNEY.x, BuildingModels.FLOOR_Y, CHIMNEY.y), ROOM.position.x + 0.2)
	WorkshopModels._bench(m, Vector3(-3.6, BuildingModels.FLOOR_Y, -4.5), Vector3(-1.7, 0.85, -3.9))
	WorkshopModels._mark(m, from)


static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var out := 0.27
	var one := MeshBuilder.new()
	HouseModels._slopes(one, s, LONG.size.x * 0.5 + out, TOP - out * PITCH + 0.06, LONG.size.y * 0.5 + 0.2, 0.0, PITCH, detail, share, HouseModels._dice(31, 5), 0.2)
	m.append(one, Transform3D(Basis.IDENTITY, Vector3(LONG.get_center().x, 0, LONG.get_center().y)))
	var half := WING.size.y * 0.5
	# the ridge of the wing runs into the slope of the other roof
	var from := LONG.end.x + out - (WING_TOP + half * PITCH - (TOP - out * PITCH)) / PITCH - 0.1
	var low := MeshBuilder.new()
	var to := WING.end.x + 0.2
	HouseModels._slopes(low, s, half + out, WING_TOP - out * PITCH + 0.06, (to - from) * 0.5, 0.0, PITCH, detail, share, HouseModels._dice(32, 5), 0.2)
	m.append(low, GranaryModels._roof_place(Rect2(from, WING.position.y, to - from, WING.size.y), true))
	_gable(m, s, HouseModels.Face.new(LONG, 2), TOP, detail)
	_gable(m, s, HouseModels.Face.new(LONG, 3), TOP, detail)
	_gable(m, s, HouseModels.Face.new(WING, 0), WING_TOP, detail)
	if share < 1.0:
		return
	var c := CHIMNEY
	m.box(Vector3(c.x - 0.33, TOP - 0.3, c.y - 0.33), Vector3(c.x + 0.33, CHIMNEY_TOP - 0.16, c.y + 0.33), STONE[1])
	m.box(Vector3(c.x - 0.42, CHIMNEY_TOP - 0.18, c.y - 0.42), Vector3(c.x + 0.42, CHIMNEY_TOP, c.y + 0.42), CORNER[2], true)
	m.level(Vector2(c.x - 0.22, c.y - 0.22), Vector2(c.x + 0.22, c.y + 0.22), CHIMNEY_TOP + 0.004, HouseModels.HOLE)
	for side: int in 4 if detail else 0:
		var f := HouseModels.Face.new(Rect2(c.x - 0.33, c.y - 0.33, 0.66, 0.66), side)
		for i: int in 6:
			var u := -0.3 + 0.22 * (i * 2 % 3)
			HouseModels._plate(m, f, u, u + 0.2, TOP + 0.4 + i * 0.22, TOP + 0.55 + i * 0.22, 0.0, 0.02, STONE[(i + side) % 4])


## A gable of plaster with a post and rays of timber.
static func _gable(m: MeshBuilder, s: WorkshopModels.Look, f: HouseModels.Face, top: float, detail: bool) -> void:
	var high := f.half * PITCH
	for d: float in [0.0, -BuildingModels.WALL]:
		m.quad(f.at(-f.half, top, d), f.at(f.half, top, d), f.at(0, top + high, d), f.at(0, top + high, d), f.n if d == 0.0 else -f.n, HouseModels._shade(s.plaster, 0.95))
	HouseModels._plate(m, f, -f.half, f.half, top - 0.1, top + 0.1, 0.0, 0.07, s.timber)
	if not detail:
		return
	HouseModels._plate(m, f, -0.08, 0.08, top + 0.1, top + high - 0.1, 0.0, 0.055, s.timber)
	for way: float in [-1.0, 1.0]:
		m.beam(f.at(way * 0.05, top + 0.1, 0.02), f.at(way * f.half * 0.46, top + high * 0.5, 0.02), 0.11, s.timber)
