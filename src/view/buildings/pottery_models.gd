class_name PotteryModels
extends RefCounted
## The pottery after assets/concepts/buildings/pottery_v01.jpg, on an L: a whitewashed workshop under red tiles, open to the
## front, a round brick kiln beside it, a stepped clay pit with a ramp and a puddle before it, and a covered rack where pots
## dry. The free corner at the front right belongs to whoever builds there. What turns, burns and lies there is drawn by
## CitizensView (PotteryWork).

const WORKS := &"pottery"
const PLOT_LEFT := Rect2(-6.4, -5.4, 8.8, 10.8)
const PLOT_RIGHT := Rect2(2.4, -5.4, 4.0, 7.8)
const HOUSE := Rect2(-3.6, -5.2, 6.0, 3.5)
const TOP := 2.45
const PITCH := 0.72
## The kiln: its middle, its size below, its fire and its chimney.
const KILN := Vector2(4.65, -3.35)
const KILN_R := 1.5
const FIRE_Z := -1.83
const CHIMNEY_TOP := 3.75
## The pit in strips along x: [from z, to z, left edge, right edge], its ledge and its bottom.
const PIT: Array[Vector4] = [Vector4(0.75, 1.25, -4.3, -0.4), Vector4(1.25, 1.9, -5.2, 0.7), Vector4(1.9, 3.2, -5.5, 0.4), Vector4(3.2, 4.0, -5.3, 0.6),
	Vector4(4.0, 4.6, -4.7, 0.1), Vector4(4.6, 4.95, -3.4, -1.2)]
const LEDGE_Y := 0.15
const BOTTOM_Y := 0.04
const LEDGE := 0.5
## The ramp out of the pit, the box where clay is trodden, the table for bricks and the one for painting (their tops).
const RAMP := Rect2(-0.75, 1.3, 1.5, 0.55)
const BOX := Rect2(1.15, 0.6, 1.1, 1.1)
const TABLE := Rect2(-2.9, -2.95, 1.7, 0.75)
const PAINTING := Rect2(3.0, 0.3, 0.7, 1.2)
const HIGH := 0.85
## Where the best pots of the governor stand (PotBench).
const BENCH := Rect2(2.5, 1.75, 1.75, 0.42)
const BENCH_HIGH := 0.55
## The rack for drying: two boards under a roof.
const RACK := Rect2(-6.25, -4.7, 0.85, 4.1)
const BOARDS: Array[float] = [0.62, 1.2]
const RACK_TOP := 1.95
## The stool at the wheel, and the wheel.
const STOOL_AT := Vector2(1.0, -1.8)
const WHEEL := Vector3(1.0, 0.92, -1.17)
const CLAY := Color("#a85a3b", 0.0)
const WET := Color("#8a452c", 0.0)
const FIRED := Color("#c0633f", 0.0)
const PUDDLE := Color("#6b8583", 0.0)
const BRICK: Array[Color] = [Color("#a84a32", 0.0), Color("#b5553a", 0.0), Color("#9c432d", 0.0), Color("#bf6244", 0.0)]


static func has(def: BuildingDef) -> bool:
	return def.id == WORKS


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.boards = false
	s.plaster = Color("#ece1c8", 0.0) if which == 0 else Color("#e6d3ae", 0.0)
	s.timber = WorkshopModels.TIMBER
	s.roof = [Color("#bb4c32", 0.0), Color("#c75a3c", 0.0), Color("#ad422b", 0.0), Color("#d06a48", 0.0)]
	if which:
		s.roof = [Color("#a5432f", 0.0), Color("#b35039", 0.0), Color("#983a28", 0.0), Color("#bd6046", 0.0)]
	s.shutter = Color("#5b7a4a", 0.0) if which == 0 else Color("#6d4a30", 0.0)


static func chimney_top() -> Vector3:
	return Vector3(KILN.x, CHIMNEY_TOP + 0.1, KILN.y)


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail, 1.0)
	_foot(m, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_kiln(m, detail, 1.0)
	_rack(m, detail, 1.0)
	_yard(m, detail)
	_roofs(m, s, detail, 1.0)


static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true, 1.0)
	_foot(base, true)
	_kiln(base, true, 1.0)
	_rack(base, true, 1.0)
	_yard(base, true)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true, true)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_roofs(roof, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


## First the pit, for whoever builds with clay needs clay; then the house, and the kiln brick by brick.
static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	_ground(m, b, true, clampf(progress / 0.4, 0.0, 1.0))
	if progress < 0.12:
		var plot := MeshBuilder.new()
		HouseModels._plot(plot, HOUSE)
		m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	_foot(m, true)
	if progress >= 0.25 and progress < 0.85:
		GranaryModels._frame(m, HOUSE, TOP, progress >= 0.45, true)
	if progress >= 0.35:
		_kiln(m, true, clampf((progress - 0.3) / 0.55, 0.0, 1.0))
	if progress >= 0.5:
		_rack(m, true, clampf((progress - 0.45) / 0.4, 0.2, 1.0))
	for i: int in 4:
		if progress >= 0.55 + 0.05 * i:
			_walls(m, s, [3, 1, 0, 2][i], true, false)
	if progress >= 0.78:
		_roofs(m, s, true, clampf((progress - 0.68) / 0.3, 0.3, 0.8))


## The floor under somebody's feet: down in the pit, on its ramp, in the box with clay.
static func floor_at(at: Vector2) -> float:
	if BOX.has_point(at):
		return BuildingModels.FLOOR_Y + 0.12
	if RAMP.has_point(at):
		return lerpf(BOTTOM_Y, BuildingModels.FLOOR_Y, (at.x - RAMP.position.x) / RAMP.size.x) + 0.04
	for z: Vector4 in PIT:
		if at.y >= z.x and at.y < z.y and at.x > z.z and at.x < z.w:
			return LEDGE_Y if at.x < z.z + LEDGE or at.x > z.w - LEDGE or z.y < 1.3 or z.x > 4.5 else BOTTOM_Y
	return BuildingModels.FLOOR_Y


# --- pieces -------------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool, dug: float) -> void:
	var y := BuildingModels.FLOOR_Y
	AnnexModels.plot_ground(m, PLOT_RIGHT, b, y, 1, detail)
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	var r := PLOT_LEFT
	# around the pit
	_earth(m, r.position.x, r.end.x, r.position.y, PIT[0].x, y)
	_earth(m, r.position.x, r.end.x, PIT[-1].y, r.end.y, y)
	for i: int in PIT.size():
		var z := PIT[i]
		_earth(m, r.position.x, z.z, z.x, z.y, y)
		_earth(m, z.w, r.end.x, z.x, z.y, y)
		var whole := i == 0 or i == PIT.size() - 1
		var ledge := lerpf(y - 0.02, LEDGE_Y, dug)
		var bottom := ledge if whole else lerpf(y - 0.03, BOTTOM_Y, dug)
		m.box(Vector3(z.z, 0.0, z.x), Vector3(z.w if whole else z.z + LEDGE, ledge, z.y), WorkshopModels._tint(CLAY, 0.96 + 0.05 * (i % 2)))
		if not whole:
			m.box(Vector3(z.w - LEDGE, 0.0, z.x), Vector3(z.w, ledge, z.y), WorkshopModels._tint(CLAY, 1.03 - 0.05 * (i % 2)))
			m.level(Vector2(z.z + LEDGE, z.x), Vector2(z.w - LEDGE, z.y), bottom, WorkshopModels._tint(WET, 1.0 + 0.05 * (i % 2)))
	var around: Array[HouseModels.Face] = [HouseModels.Face.new(r, 1), HouseModels.Face.new(r, 2), HouseModels.Face.new(r, 3), HouseModels.Face.new(Rect2(-1.6, 2.4, 4.0, 3.0), 0)]
	if not detail:
		for f: HouseModels.Face in around:
			HouseModels._flat(m, f, -f.half, f.half, drop, y, 0.0, HouseModels.STONES[0])
		return
	var rng := HouseModels._dice(5, 21)
	for f: HouseModels.Face in around:
		HouseModels._stones(m, f, f.half, drop, y, 0.0, 0.3, rng)
		for i: int in roundi(f.half * 2.0):
			var u := lerpf(-f.half, f.half - 0.3, rng.randf())
			HouseModels._plate(m, f, u, u + rng.randf_range(0.12, 0.3), y, y + rng.randf_range(0.04, 0.14), -0.16, 0.0, WorkshopModels._tint(WorkshopModels.GRASS, rng.randf_range(0.85, 1.05)))
	# grass in the corners where nobody walks
	for g: Rect2 in [Rect2(-6.3, 1.0, 0.65, 4.2), Rect2(-5.6, 5.0, 2.0, 0.32), Rect2(3.1, 1.75, 3.1, 0.55), Rect2(-5.2, -5.3, 1.4, 1.2)]:
		m.level(g.position, g.end, y + 0.006, WorkshopModels.GRASS)
	if dug < 1.0:
		return
	# lumps thrown up at the edge, the puddle, and spots of wet clay
	for h: Vector3 in [Vector3(-5.0, 0.62, 0.5), Vector3(-5.8, 0.42, 1.6), Vector3(-0.2, 4.95, 0.4), Vector3(-3.9, 0.42, 0.35)]:
		WorkshopModels._heap(m, Vector3(h.x, y - 0.02, h.y), 0.4 * h.z + 0.12, 0.34 * h.z + 0.06, CLAY)
	for p: Rect2 in [Rect2(-1.9, 2.5, 1.3, 0.75), Rect2(-1.65, 2.3, 0.85, 1.2), Rect2(-0.9, 2.85, 0.65, 0.5)]:
		m.level(p.position, p.end, BOTTOM_Y + 0.006, PUDDLE)
	for i: int in 9:
		var at := Vector2(rng.randf_range(-4.6, -0.9), rng.randf_range(1.5, 3.8))
		m.level(at, at + Vector2(rng.randf_range(0.1, 0.35), rng.randf_range(0.08, 0.2)), BOTTOM_Y + 0.004, WorkshopModels._tint(CLAY, rng.randf_range(0.85, 1.15)))
	# planks to walk up
	for i: int in 5:
		var a := RAMP.position.x + i * 0.3
		var up := lerpf(BOTTOM_Y, y, (i + 0.5) / 5.0) + 0.02
		m.box(Vector3(a, up, RAMP.position.y), Vector3(a + 0.27, up + 0.04, RAMP.end.y), WorkshopModels._tint(WorkshopModels.LIGHT, 0.92 + 0.08 * (i % 2)))


static func _earth(m: MeshBuilder, x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	m.box(Vector3(x0, 0.0, z0), Vector3(x1, y, z1), HouseModels.EARTH)


## A stone foot under the three walls, and the floor.
static func _foot(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for wall: int in [0, 1, 3]:
		var f := HouseModels.Face.new(HOUSE, wall)
		if detail:
			HouseModels._stones(m, f, f.half, y, WorkshopModels.BASE + 0.15, 0.06, 0.2, HouseModels._dice(wall, 15))
		HouseModels._plate(m, f, -f.half, f.half, WorkshopModels.BASE + 0.1, WorkshopModels.BASE + 0.16, 0.0, 0.07, HouseModels.STONES[1])
	if not detail:
		return
	var rng := HouseModels._dice(9, 41)
	var z := HOUSE.position.y + 0.2
	while z < HOUSE.end.y + 0.7:
		var x := HOUSE.position.x + 0.16
		while x < HOUSE.end.x - 0.2:
			var wide := minf(rng.randf_range(0.45, 0.85), HOUSE.end.x - 0.16 - x)
			if z < HOUSE.end.y - 0.3 or rng.randf() < 0.7:
				m.level(Vector2(x + 0.02, z + 0.02), Vector2(x + wide - 0.02, z + 0.56), y + 0.012 + 0.004 * rng.randi_range(0, 2), WorkshopModels._tint(HouseModels.STONES[rng.randi() % 4], 1.05))
			x += wide
		z += 0.58


static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool) -> void:
	if side != 2:
		var f := GranaryModels._wall(m, s, HOUSE, side, WorkshopModels.BASE, TOP, detail, inside)
		if side == 3:
			for u: float in [-1.6, 1.6]:
				HouseModels._window(m, f, u, 1.25, 0.62, 0.65, s, false, detail)
		elif side == 1:
			HouseModels._window(m, f, 0.3, 1.25, 0.62, 0.65, s, false, detail)
		return
	# posts, a beam and braces instead of a front wall
	var y := BuildingModels.FLOOR_Y
	var z := HOUSE.end.y - 0.1
	for x: float in [HOUSE.position.x + 0.1, -0.6, HOUSE.end.x - 0.1]:
		m.box(Vector3(x - 0.09, y, z - 0.09), Vector3(x + 0.09, TOP - 0.18, z + 0.09), s.timber)
	m.box(Vector3(HOUSE.position.x, TOP - 0.2, z - 0.1), Vector3(HOUSE.end.x, TOP, z + 0.1), s.timber, true)
	if not detail:
		return
	for brace: Array in [[HOUSE.position.x + 0.1, 1.0], [-0.6, 1.0], [-0.6, -1.0], [HOUSE.end.x - 0.1, -1.0]]:
		var x: float = brace[0]
		m.beam(Vector3(x, TOP - 0.75, z), Vector3(x + float(brace[1]) * 0.5, TOP - 0.18, z), 0.09, s.timber)


## Rings of bricks, one narrower than the other. up: how much of it stands.
static func _kiln(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var at := Vector3(KILN.x, 0, KILN.y)
	BreweryModels._ring(m, at, y, y + 0.22, KILN_R + 0.06, HouseModels.STONES[1], detail)
	var rings: Array[Vector3] = [Vector3(0.45, 0.8, 1.5), Vector3(0.8, 1.15, 1.47), Vector3(1.15, 1.45, 1.38), Vector3(1.45, 1.7, 1.22), Vector3(1.7, 1.92, 1.02), Vector3(1.92, 2.1, 0.78), Vector3(2.1, 2.24, 0.52)]
	for i: int in rings.size():
		if i >= rings.size() * up:
			return
		var ring := rings[i]
		BreweryModels._ring(m, at, ring.x, ring.y, ring.z, WorkshopModels._tint(BRICK[i % 4], 0.95), detail)
		if not detail:
			continue
		# some bricks stand out of the round
		for k: int in 8:
			var one := MeshBuilder.new()
			var wide := ring.z * tan(PI / 8.0)
			for half: int in 2:
				if (i + k * 3 + half) % 3:
					continue
				var u := -wide + wide * half + 0.05
				one.box(Vector3(u, ring.x + 0.05, ring.z - 0.02), Vector3(u + wide - 0.1, ring.y - 0.05, ring.z + 0.025), BRICK[(i + k + half) % 4])
			m.append(one, Transform3D(Basis(Vector3.UP, k * PI / 4.0), at))
	if up < 1.0:
		return
	m.box(Vector3(at.x - 0.27, 2.2, at.z - 0.27), Vector3(at.x + 0.27, CHIMNEY_TOP - 0.12, at.z + 0.27), BRICK[1])
	m.box(Vector3(at.x - 0.34, CHIMNEY_TOP - 0.14, at.z - 0.34), Vector3(at.x + 0.34, CHIMNEY_TOP, at.z + 0.34), BRICK[2], true)
	m.level(Vector2(at.x - 0.2, at.z - 0.2), Vector2(at.x + 0.2, at.z + 0.2), CHIMNEY_TOP + 0.004, HouseModels.HOLE)
	# the mouth: an arch of stones around the fire hole
	var f := HouseModels.Face.new(Rect2(at.x - 1.0, at.z - 1.0, 2.0, FIRE_Z - at.z + 1.0), 2)
	HouseModels._plate(m, f, -0.3, 0.3, y, 0.98, -0.1, 0.03, HouseModels.HOLE)
	if detail:
		for stone: Array in [[-0.46, -0.28, 0.25, 0.55], [-0.45, -0.28, 0.56, 0.85], [-0.4, -0.16, 0.86, 1.1], [-0.15, 0.15, 0.94, 1.18], [0.16, 0.4, 0.86, 1.1], [0.28, 0.45, 0.56, 0.85], [0.28, 0.46, 0.25, 0.55]]:
			HouseModels._plate(m, f, stone[0], stone[1], stone[2], stone[3], -0.1, 0.1, HouseModels.STONES[absi(roundi(float(stone[2]) * 7.0)) % 4])


## Posts, two boards and a small roof that slopes outwards.
static func _rack(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := RACK
	for z: float in [r.position.y + 0.08, r.get_center().y, r.end.y - 0.08]:
		for x: float in [r.position.x + 0.07, r.end.x - 0.07]:
			m.box(Vector3(x - 0.06, y, z - 0.06), Vector3(x + 0.06, lerpf(y, RACK_TOP + (0.12 if x > r.get_center().x else -0.06), up), z + 0.06), WorkshopModels.WOOD)
	if up < 0.6:
		return
	for level: float in BOARDS:
		m.box(Vector3(r.position.x + 0.04, level - 0.06, r.position.y), Vector3(r.end.x - 0.02, level, r.end.y), WorkshopModels.LIGHT, true)
	if up < 0.95:
		return
	var n := 9 if detail else 2
	for i: int in n:
		var a := lerpf(r.position.y - 0.15, r.end.y + 0.15, float(i) / n)
		var e := lerpf(r.position.y - 0.15, r.end.y + 0.15, (i + 1.0) / n)
		var c := WorkshopModels._tint(WorkshopModels.WOOD, 1.0 + 0.12 * (i % 3))
		m.box(Vector3(r.position.x - 0.12, RACK_TOP - 0.04, a + 0.01), Vector3(r.position.x + 0.42, RACK_TOP + 0.03, e - 0.01), c, true)
		m.box(Vector3(r.position.x + 0.36, RACK_TOP + 0.05, a + 0.01), Vector3(r.end.x + 0.2, RACK_TOP + 0.12, e - 0.01), c, true)


static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	# the box where clay is trodden
	for side: Rect2 in [Rect2(BOX.position, Vector2(BOX.size.x, 0.08)), Rect2(BOX.position.x, BOX.end.y - 0.08, BOX.size.x, 0.08), Rect2(BOX.position, Vector2(0.08, BOX.size.y)), Rect2(BOX.end.x - 0.08, BOX.position.y, 0.08, BOX.size.y)]:
		m.box(Vector3(side.position.x, y, side.position.y), Vector3(side.end.x, y + 0.24, side.end.y), WorkshopModels.LIGHT)
	WorkshopModels._bench(m, Vector3(TABLE.position.x, y, TABLE.position.y), Vector3(TABLE.end.x, HIGH, TABLE.end.y))
	WorkshopModels._bench(m, Vector3(PAINTING.position.x, y, PAINTING.position.y), Vector3(PAINTING.end.x, HIGH, PAINTING.end.y))
	if not detail:
		return
	# the potter's stool, the heavy flywheel that is kicked, and shelves with what is finished
	CoopWork._round(m, Vector3(STOOL_AT.x, LeatherModels.STOOL - 0.08, STOOL_AT.y), 0.2, 0.08, WorkshopModels.PALE)
	for x: float in [-0.12, 0.08]:
		m.box(Vector3(STOOL_AT.x + x, y, STOOL_AT.y - 0.02), Vector3(STOOL_AT.x + x + 0.05, LeatherModels.STOOL - 0.08, STOOL_AT.y + 0.03), WorkshopModels.WOOD)
	for level: float in [1.15, 1.75]:
		m.box(Vector3(-0.6, level - 0.05, HOUSE.position.y + 0.16), Vector3(0.9, level, HOUSE.position.y + 0.46), WorkshopModels.LIGHT, true)
	for i: int in 4:
		PotteryWork.jug(m, Vector3(-0.4 + i * 0.38, 1.15, HOUSE.position.y + 0.31), 0.72 + 0.12 * (i % 2), FIRED)
	for i: int in 3:
		# painted plates stand against the wall
		var one := MeshBuilder.new()
		PotteryWork.plate(one, Vector3.ZERO, 1.5)
		m.append(one, Transform3D(Basis(Vector3.RIGHT, PI * 0.42), Vector3(-0.25 + i * 0.42, 1.94, HOUSE.position.y + 0.3)))
	# pots that did not turn out well have flowers now
	for p: Vector3 in [Vector3(5.7, 1.0, 1.95), Vector3(4.6, 0.8, 2.1), Vector3(-6.0, 1.0, -0.2), Vector3(-5.95, 0.9, 0.35)]:
		_flowers(m, Vector3(p.x, y, p.z), p.y)


static func _flowers(m: MeshBuilder, at: Vector3, k: float) -> void:
	CoopWork._round(m, at, 0.15 * k, 0.24 * k, FIRED)
	CoopWork._round(m, at + Vector3(0, 0.24 * k, 0), 0.18 * k, 0.05 * k, WorkshopModels._tint(FIRED, 1.1))
	for i: int in 4:
		var p := at + Vector3(0.09 * cos(i * 2.2), 0.28, 0.09 * sin(i * 2.2)) * k
		m.box(p - Vector3(0.035, 0, 0.035), p + Vector3(0.035, 0.12 + 0.05 * (i % 3), 0.035), HouseModels.GREEN if i % 2 else HouseModels.GREEN_DARK)


static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	var half := HOUSE.size.y * 0.5
	var out := 0.24
	HouseModels._slopes(one, s, half + out, TOP - out * PITCH + 0.06, HOUSE.size.x * 0.5 + 0.2, 0.0, PITCH, detail, share, HouseModels._dice(17, 5), 0.2)
	m.append(one, GranaryModels._roof_place(HOUSE, true))
	for side: int in [0, 1]:
		var f := HouseModels.Face.new(HOUSE, side)
		var n := 7 if detail else 3
		for i: int in n:
			var high := f.half * PITCH * (i + 1.0) / n
			var wide := f.half * (1.0 - float(i) / n)
			HouseModels._plate(m, f, -wide, wide, TOP + high - f.half * PITCH / n, TOP + high, -0.12, 0.0, s.plaster)
		HouseModels._plate(m, f, -f.half, f.half, TOP - 0.06, TOP + 0.08, 0.0, 0.06, s.timber)
		HouseModels._plate(m, f, -0.07, 0.07, TOP + 0.08, TOP + f.half * PITCH - 0.12, 0.0, 0.05, s.timber)
