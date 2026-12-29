class_name ApiaryModels
extends RefCounted
## The apiary of the woods, on an L: a boarded hut under thatch with an open shed at its side where honey is pressed and
## stands in pots, straw hives on benches along the back and the right, and before the hut a patch of flowers with two
## hollow logs in which wild bees live. The free corner at the front right belongs to whoever builds there. The bees, the
## honey and the combs are drawn by CitizensView (ApiaryWork).

const APIARY := &"apiary"
const PLOT_BACK := Rect2(-4.9, -4.4, 9.8, 5.7)
const PLOT_FRONT := Rect2(-4.9, 1.3, 6.8, 3.1)
const HUT := Rect2(-4.6, -4.1, 3.9, 3.4)
## The shed at its right side.
## Its roof covers the shelf; whoever presses honey works in the open, where everybody can see it.
const SHED := Rect2(-0.7, -4.15, 2.1, 0.85)
const TOP := 2.5
const SHED_HIGH := 2.55
const SHED_LOW := 2.05
const DOOR := 0.75
## The table where combs are pressed (its top), and the shelf for pots.
const TABLE := Rect2(-0.62, -3.35, 0.66, 1.5)
const TABLE_HIGH := 0.8
const SHELF := Rect2(0.12, -4.08, 1.22, 0.36)
const LEVELS: Array[float] = [0.45, 0.9, 1.35]
## Benches with straw hives: x and z of the middle, how long, along x or z; and every hive (where it stands).
const BENCH_HIGH := 0.42
const BENCHES: Array[Rect2] = [Rect2(1.85, -3.95, 2.9, 0.6), Rect2(4.1, -2.5, 0.6, 2.6)]
const HIVES: Array[Vector3] = [Vector3(2.35, BENCH_HIGH, -3.65), Vector3(3.3, BENCH_HIGH, -3.65), Vector3(4.25, BENCH_HIGH, -3.65),
	Vector3(4.4, BENCH_HIGH, -2.05), Vector3(4.4, BENCH_HIGH, -1.2), Vector3(4.4, BENCH_HIGH, -0.35)]
## Which way the holes look (degrees, 0 = to the front).
const LOOKS: Array[float] = [0.0, 0.0, 0.0, -90.0, -90.0, -90.0]
## Hollow logs: where they stand and how high the hole is.
const LOGS: Array[Vector3] = [Vector3(-3.9, 0.0, 2.35), Vector3(-2.35, 0.0, 3.3)]
const LOG_HOLE := 1.05
const STRAW := Color("#dcb04e", 0.0)
const STRAW_DARK := Color("#b98a34", 0.0)
const PETALS: Array[Color] = [Color("#d65a7a", 0.0), Color("#f2c53d", 0.0), Color("#8a63b8", 0.0), Color("#f4efe2", 0.0), Color("#4f7fc4", 0.0)]


static func has(def: BuildingDef) -> bool:
	return def.id == APIARY


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.boards = true
	s.paint = Color("#b98448", 0.0) if which == 0 else Color("#9a7a58", 0.0)
	s.plaster = WorkshopModels._tint(s.paint, 0.85)
	s.timber = WorkshopModels.TIMBER
	s.thatch = true
	s.roof = LeatherModels._shingles([Color("#d9b25a"), Color("#e0be6c"), Color("#cca34b"), Color("#e6cc7a")] if which == 0
		else [Color("#b8934f"), Color("#c49f5a"), Color("#a98443"), Color("#cdaa68")])
	s.shutter = Color("#e0a22e", 0.0) if which == 0 else Color("#58843f", 0.0)


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	HouseModels._base(m, s, HUT, WorkshopModels.BASE, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_shed(m, detail, 1.0)
	_garden(m, detail, 1.0)
	_roofs(m, s, detail, 1.0)


static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	HouseModels._base(base, s, HUT, WorkshopModels.BASE, true)
	_shed(base, true, 1.0)
	_garden(base, true, 1.0)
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
	_ground(m, b, true)
	if progress < 0.15:
		var plot := MeshBuilder.new()
		HouseModels._plot(plot, HUT)
		m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	HouseModels._base(m, s, HUT, WorkshopModels.BASE, true)
	if progress >= 0.3 and progress < 0.85:
		GranaryModels._frame(m, HUT, TOP, progress >= 0.45, true)
	if progress >= 0.4:
		_shed(m, true, clampf((progress - 0.3) / 0.35, 0.2, 1.0))
	for i: int in 4:
		if progress >= 0.55 + 0.05 * i:
			_walls(m, s, [3, 1, 0, 2][i], true, false)
	if progress >= 0.6:
		_garden(m, true, clampf((progress - 0.55) / 0.4, 0.1, 0.9))  # one hive after another
	if progress >= 0.78:
		_roofs(m, s, true, clampf((progress - 0.68) / 0.3, 0.3, 0.8))


# --- pieces -------------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	AnnexModels.plot_ground(m, PLOT_BACK, b, BuildingModels.FLOOR_Y, 2, detail)
	AnnexModels.plot_ground(m, PLOT_FRONT, b, BuildingModels.FLOOR_Y, 3, detail)
	if not detail:
		return
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	var f := HouseModels.Face.new(Rect2(1.9, -4.4, 3.0, 5.7), 2)
	HouseModels._stones(m, f, f.half, drop, BuildingModels.FLOOR_Y, 0.0, 0.3, HouseModels._dice(4, 31))
	# grass under the hives and the flowers
	var y := BuildingModels.FLOOR_Y + 0.012
	for r: Rect2 in [Rect2(1.7, -4.3, 3.1, 1.1), Rect2(3.85, -3.2, 0.95, 4.2), Rect2(-4.75, 1.45, 5.3, 2.75)]:
		m.quad(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y), Vector3.UP, WorkshopModels.GRASS)


static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool) -> void:
	var f := GranaryModels._wall(m, s, HUT, side, WorkshopModels.BASE, TOP, detail, inside)
	match side:
		2:
			DairyModels._door(m, f, DOOR, s, detail)
			HouseModels._window(m, f, -0.85, 1.2, 0.7, 0.7, s, true, detail)
			if detail:
				_sign(m, f, -0.12)
		1, 3:
			HouseModels._window(m, f, 0.0, 1.2, 0.6, 0.65, s, false, detail)


## A golden comb of three cells on an iron arm.
static func _sign(m: MeshBuilder, f: HouseModels.Face, u: float) -> void:
	m.beam(f.at(u, 2.38, 0.0), f.at(u, 2.38, 0.8), 0.05, HouseModels.IRON)
	for cell: Vector2 in [Vector2(0.3, 2.12), Vector2(0.62, 2.12), Vector2(0.46, 1.85)]:
		for row: Array in [[-0.13, 0.075], [-0.065, 0.14], [0.0, 0.14], [0.065, 0.075]]:
			var y: float = cell.y + float(row[0])
			m.beam(f.at(u, y + 0.03, cell.x - float(row[1])), f.at(u, y + 0.03, cell.x + float(row[1])), 0.066, STRAW if cell.y > 2.0 else ApiaryWork.HONEY)


## Posts, a boarded back with the shelf for pots, and the table at the wall of the hut. up: how much of it stands.
static func _shed(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := SHED
	for z: float in [r.position.y + 0.1, r.end.y - 0.1]:
		m.box(Vector3(r.end.x - 0.18, y, z - 0.08), Vector3(r.end.x - 0.02, lerpf(y, SHED_LOW, up), z + 0.08), WorkshopModels.WOOD)
	if up < 0.6:
		return
	var f := HouseModels.Face.new(r, 3)
	var n := 8 if detail else 1
	for i: int in n:
		HouseModels._plate(m, f, lerpf(-f.half, f.half, float(i) / n) + 0.006, lerpf(-f.half, f.half, (i + 1.0) / n) - 0.006, y, 2.0 + (0.04 * (i % 2) if detail else 0.0), -0.09, -0.02,
			WorkshopModels._tint(WorkshopModels.LIGHT, 0.92 + 0.07 * (i * 5 % 3)))
	m.box(Vector3(r.end.x - 0.18, SHED_LOW - 0.14, r.position.y), Vector3(r.end.x - 0.02, SHED_LOW, r.end.y), WorkshopModels.WOOD, true)
	WorkshopModels._bench(m, Vector3(TABLE.position.x, y, TABLE.position.y), Vector3(TABLE.end.x, TABLE_HIGH, TABLE.end.y))
	for high: float in LEVELS:
		m.box(Vector3(SHELF.position.x, high - 0.05, SHELF.position.y), Vector3(SHELF.end.x, high, SHELF.end.y), WorkshopModels.PALE, true)
	if not detail:
		return
	for x: float in [SHELF.position.x, SHELF.end.x - 0.07]:
		m.box(Vector3(x, y, SHELF.position.y), Vector3(x + 0.07, 1.7, SHELF.position.y + 0.08), WorkshopModels.WOOD)
	m.beam(Vector3(r.end.x - 0.1, SHED_LOW - 0.55, r.end.y - 0.1), Vector3(r.end.x - 0.1, SHED_LOW - 0.08, r.end.y - 0.55), 0.09, WorkshopModels.LIGHT)
	# the bowl in which combs are pressed
	CowModels._staves(m, ApiaryWork.BOWL, 0.24, 0.2)


static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	var half := HUT.size.y * 0.5
	var out := 0.28
	HouseModels._slopes(one, s, half + out, TOP - out + 0.08, HUT.size.x * 0.5 + 0.2, 0.0, 1.0, detail, share, HouseModels._dice(31, 5), 0.26)
	GranaryModels._ropes(one, s, half, TOP + half + 0.08, HUT.size.x * 0.5, 0.0, 3, detail and share >= 1.0)
	m.append(one, GranaryModels._roof_place(HUT, true))
	for side: int in 2:
		HouseModels._gable(m, s, HouseModels.Face.new(HUT, side), TOP, detail, false)
	# bundles of straw over the shed, leaning on the hut
	var rows := 8 if detail else 3
	var high := Vector2(SHED.position.x - 0.05, SHED_HIGH + 0.12)
	var low := Vector2(SHED.end.x + 0.18, SHED_LOW + 0.04)
	for i: int in ceili(rows * share):
		var a := high.lerp(low, float(i) / rows)
		var b := high.lerp(low, (i + 1.25) / rows)
		var c := s.roof[(i * 3) % s.roof.size()]
		var lift := 0.12 + 0.03 * (i % 2)
		m.quad(Vector3(a.x, a.y + lift - 0.02, -4.32), Vector3(b.x, b.y + lift, -4.32), Vector3(b.x, b.y + lift, SHED.end.y + 0.15), Vector3(a.x, a.y + lift - 0.02, SHED.end.y + 0.15), Vector3(0.22, 0.97, 0), c)
		m.box(Vector3(b.x - 0.05, b.y - 0.03, -4.32), Vector3(b.x, b.y + lift, SHED.end.y + 0.15), WorkshopModels._tint(c, 0.92), true)
	m.quad(Vector3(high.x, high.y, -4.3), Vector3(low.x, low.y, -4.3), Vector3(low.x, low.y, SHED.end.y + 0.13), Vector3(high.x, high.y, SHED.end.y + 0.13), Vector3.DOWN, WorkshopModels._tint(s.roof[0], 0.7))
	for z: float in [-4.32, SHED.end.y + 0.1]:
		m.beam(Vector3(high.x, high.y + 0.05, z + 0.02), Vector3(low.x, low.y + 0.05, z + 0.02), 0.12, WorkshopModels._tint(s.roof[0], 0.85))


## Benches, hives, hollow logs, flowers, a wattle fence and the bees' drinking trough. much: how many of the hives are there.
static func _garden(m: MeshBuilder, detail: bool, much: float) -> void:
	var y := BuildingModels.FLOOR_Y
	for r: Rect2 in BENCHES:
		WorkshopModels._bench(m, Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, BENCH_HIGH, r.end.y))
	for i: int in roundi(HIVES.size() * much):
		_hive(m, HIVES[i], LOOKS[i], detail, i)
	for i: int in roundi(LOGS.size() * much):
		_log_hive(m, LOGS[i] + Vector3(0, y, 0), detail, i)
	if not detail:
		return
	# wattle: stakes with twigs woven around them, along the front and the left side
	for line: Array in [[Vector2(-4.8, 4.28), Vector2(0.55, 4.28)], [Vector2(-4.8, 0.1), Vector2(-4.8, 4.28)]]:
		var a: Vector2 = line[0]
		var b: Vector2 = line[1]
		var n := roundi(a.distance_to(b) / 0.7)
		for i: int in n + 1:
			var p := a.lerp(b, float(i) / n)
			m.box(Vector3(p.x - 0.035, y, p.y - 0.035), Vector3(p.x + 0.035, 0.62 + 0.05 * (i % 2), p.y + 0.035), WorkshopModels.WOOD)
		for k: int in 4:
			m.beam(Vector3(a.x, 0.2 + k * 0.11, a.y), Vector3(b.x, 0.2 + k * 0.11, b.y), 0.085, WorkshopModels._tint(WorkshopModels.LIGHT, 0.85 + 0.09 * (k % 2)))
	var rng := HouseModels._dice(10, 77)
	for i: int in 46:
		var at := Vector3(rng.randf_range(-4.55, 0.4), BuildingModels.FLOOR_Y, rng.randf_range(1.6, 4.05))
		if LOGS.any(func(l: Vector3) -> bool: return Vector2(l.x - at.x, l.z - at.z).length() < 0.6):
			continue
		var high := rng.randf_range(0.14, 0.4)
		m.box(at + Vector3(-0.015, 0, -0.015), at + Vector3(0.015, high, 0.015), HouseModels.GREEN)
		m.box(at + Vector3(-0.05, high, -0.05), at + Vector3(0.05, high + 0.07, 0.05), PETALS[i % PETALS.size()], true)
	# water with pebbles, so that nobody drowns while drinking
	m.box(Vector3(-0.75, y, 0.35), Vector3(0.15, 0.3, 0.8), WorkshopModels.WOOD)
	m.box(Vector3(-0.68, 0.3, 0.42), Vector3(0.08, 0.31, 0.73), WorkshopModels.WATER)
	for i: int in 6:
		var x := -0.62 + i * 0.12
		m.box(Vector3(x, 0.3, 0.45 + 0.09 * (i % 3)), Vector3(x + 0.08, 0.335, 0.52 + 0.09 * (i % 3)), HouseModels.STONES[i % 4])
	LeatherModels._flower_pot(m, Vector3(-3.85, y, -0.35), 1)


## An eight-sided coil without an underside.
static func _coil(m: MeshBuilder, at: Vector3, r: float, high: float, c: Color) -> void:
	var dark := WorkshopModels._tint(c, 0.88)
	var up := Vector3(0, high, 0)
	for i: int in 8:
		var a := (i - 0.5) * PI / 4.0
		var b := (i + 0.5) * PI / 4.0
		var p := at + Vector3(sin(a), 0, cos(a)) * r * 1.082
		var q := at + Vector3(sin(b), 0, cos(b)) * r * 1.082
		m.quad(p, q, q + up, p + up, Vector3(sin(i * PI / 4.0), 0, cos(i * PI / 4.0)), dark)
		if i % 2 == 0:
			var c1 := (i + 1.5) * PI / 4.0
			m.quad(at + up, p + up, q + up, at + Vector3(sin(c1), 0, cos(c1)) * r * 1.082 + up, Vector3.UP, c)


## A hive of straw rope, coil upon coil, with a hole at the bottom.
static func _hive(m: MeshBuilder, at: Vector3, look_to: float, detail: bool, which: int) -> void:
	if not detail:
		m.box(at + Vector3(-0.28, 0, -0.28), at + Vector3(0.28, 0.45, 0.28), STRAW)
		m.box(at + Vector3(-0.17, 0.45, -0.17), at + Vector3(0.17, 0.63, 0.17), STRAW)
		return
	var radii: Array[float] = [0.33, 0.345, 0.33, 0.28, 0.2, 0.09]
	for i: int in radii.size():
		_coil(m, at + Vector3(0, i * 0.105, 0), radii[i], 0.105, WorkshopModels._tint(STRAW if i % 2 == 0 else STRAW_DARK, 1.0 + 0.04 * (which % 3 - 1)))
	var turn := Basis(Vector3.UP, deg_to_rad(look_to))
	var hole := MeshBuilder.new()
	hole.box(Vector3(-0.07, 0.03, 0.3), Vector3(0.07, 0.11, 0.352), HouseModels.HOLE, true)
	hole.box(Vector3(-0.12, 0.0, 0.3), Vector3(0.12, 0.03, 0.43), WorkshopModels.PALE)
	m.append(hole, Transform3D(turn, at))


## A hollow trunk with a small roof of its own: whoever moved in there was not asked.
static func _log_hive(m: MeshBuilder, at: Vector3, detail: bool, which: int) -> void:
	if not detail:
		m.box(at + Vector3(-0.3, 0, -0.3), at + Vector3(0.3, 1.5, 0.3), WorkshopModels.BARK)
		return
	for i: int in 3:
		_coil(m, at + Vector3(0, i * 0.5, 0), 0.31 - 0.015 * i, 0.5, WorkshopModels._tint(WorkshopModels.BARK, 0.95 + 0.07 * i))
	for i: int in 3:
		_coil(m, at + Vector3(0, 1.5 + i * 0.11, 0), 0.46 - 0.15 * i, 0.12, WorkshopModels._tint(STRAW, 1.0 - 0.06 * (i % 2)))
	var face := MeshBuilder.new()
	face.box(Vector3(-0.13, 0.8, 0.26), Vector3(0.13, 1.35, 0.325), WorkshopModels.LIGHT, true)
	face.box(Vector3(-0.025, LOG_HOLE - 0.1, 0.3), Vector3(0.025, LOG_HOLE + 0.1, 0.33), HouseModels.HOLE, true)
	# somebody carved a face, as one does
	for x: float in [-0.08, 0.05]:
		face.box(Vector3(x, 1.22, 0.3), Vector3(x + 0.035, 1.26, 0.332), HouseModels.HOLE, true)
	m.append(face, Transform3D(Basis(Vector3.UP, 0.25 - 0.5 * which), at))


static func _inside(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	HouseModels._planks(m, HUT.position + Vector2(0.18, 0.18), HUT.end - Vector2(0.18, 0.18), y + 0.012)
	for high: float in [0.7, 1.25]:
		m.box(Vector3(-4.35, high - 0.05, -3.95), Vector3(-2.2, high, -3.55), WorkshopModels.PALE, true)
		for i: int in 7:
			ApiaryWork.pot(m, Vector3(-4.15 + i * 0.29, high, -3.75), 0.095, i % 3 == 0)
	_hive(m, Vector3(-4.1, y, -2.7), 90.0, true, 0)
	WorkshopModels._bench(m, Vector3(-2.0, y, -3.8), Vector3(-1.0, 0.74, -3.1))
	# candles of wax
	for i: int in 5:
		m.box(Vector3(-1.85 + i * 0.16, 0.74, -3.5), Vector3(-1.8 + i * 0.16, 0.95 + 0.03 * (i % 2), -3.45), Color("#f3dc94", 0.0))
