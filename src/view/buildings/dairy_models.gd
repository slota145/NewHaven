class_name DairyModels
extends RefCounted
## The dairy after assets/concepts/buildings/livestock_buildings_v01.jpg, on an L: a whitewashed house with the ripening
## room along the back, an open thatched shed coming forward at the right with the press and the cheese shelf, and between
## them a yard where the copper kettle hangs over its brick hearth, so that everybody sees how cheese is made. The free
## corner at the front left (BuildingDef.gaps) belongs to whoever builds there. Milk and cheese are drawn by CitizensView,
## only as much as there really is (DairyWork).

const DAIRY := &"dairy"
const MAIN := Rect2(-4.2, -4.2, 8.4, 3.9)
const WING := Rect2(0.95, -0.3, 3.2, 4.5)
const PLOT_BACK := Rect2(-4.45, -4.45, 8.9, 6.9)
const PLOT_WING := Rect2(0.55, 2.45, 3.9, 2.0)
const TOP := 2.5
const SHED_TOP := 2.15
const EAVES := 0.34
const DOOR := -1.35
## The hearth in the yard, its kettle (bottom) and the chimney behind.
const HEARTH := Vector3(-3.3, 0.0, 0.75)
const KETTLE := Vector3(-3.3, 0.78, 0.75)
const KETTLE_R := 0.46
const KETTLE_HIGH := 0.5
const CHIMNEY := Vector2(-3.3, -0.06)
const CHIMNEY_TOP := 5.1
## The moulding table (its top) and the press.
const TABLE := Rect2(-0.85, 0.72, 1.3, 0.62)
const TABLE_HIGH := 0.74
const PRESS := Vector3(1.5, 0.62, 1.3)
## The shelf along the right side of the shed.
const SHELF_X := 3.72
const LEVELS: Array[float] = [0.55, 1.0, 1.45]
const COPPER := Color("#cf5f42", 0.0)
const CHEESE := Color("#eebf4a", 0.0)
const CHEESE_DARK := Color("#d9a236", 0.0)
const CURD := Color("#f8f0d8", 0.0)


static func has(def: BuildingDef) -> bool:
	return def.id == DAIRY


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.plaster = Color("#f3ecdc", 0.0) if which == 0 else Color("#e8c987", 0.0)
	s.roof = LeatherModels._shingles([Color("#6d6446"), Color("#7a7050"), Color("#605840"), Color("#828a4c")] if which == 0
		else [Color("#8a4a30"), Color("#97563a"), Color("#7c4029"), Color("#a26244")])
	s.shutter = Color("#4f7a9c", 0.0) if which == 0 else Color("#58843f", 0.0)


static func _straw() -> WorkshopModels.Look:
	var s := WorkshopModels.Look.new()
	s.thatch = true
	s.roof = LeatherModels._shingles([Color("#d9b25a"), Color("#e0be6c"), Color("#cca34b"), Color("#e6cc7a")])
	return s


static func hearth() -> Vector3:
	return Vector3(CHIMNEY.x, BuildingModels.FLOOR_Y, CHIMNEY.y)


static func chimney_top() -> Vector3:
	return Vector3(CHIMNEY.x, CHIMNEY_TOP + 0.25, CHIMNEY.y)


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	ground(m, b, detail)
	_bases(m, s, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_shed(m, detail, 1.0)
	_yard(m, detail)
	_roofs(m, s, detail, 1.0)


## "base", "walls" and "roof" for BuildingModels.parts().
static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	ground(base, b, true)
	_bases(base, s, true)
	_shed(base, true, 1.0)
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
		for r: Rect2 in [MAIN, WING]:
			var plot := MeshBuilder.new()
			HouseModels._plot(plot, r)
			m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	_bases(m, s, true)
	if progress >= 0.3 and progress < 0.85:
		GranaryModels._frame(m, MAIN, TOP, progress >= 0.45, true)
	if progress >= 0.4:
		_shed(m, true, clampf((progress - 0.3) / 0.35, 0.2, 1.0))
	for i: int in 4:
		if progress >= 0.55 + 0.05 * i:
			_walls(m, s, [3, 1, 0, 2][i], true, false)
	if progress >= 0.78:
		_roofs(m, s, true, clampf((progress - 0.68) / 0.3, 0.3, 0.8))


# --- ground -------------------------------------------------------------------------------------------------

static func ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	var y := BuildingModels.FLOOR_Y
	for r: Rect2 in [PLOT_BACK, PLOT_WING]:
		if not detail:
			m.box(Vector3(r.position.x, drop, r.position.y), Vector3(r.end.x, y - 0.02, r.end.y), HouseModels.STONES[0])
		m.quad(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y),
			Vector3.UP, HouseModels.EARTH)
	if not detail:
		return
	var rng := HouseModels._dice(90, 3)
	var front := Rect2(PLOT_BACK.position.x, PLOT_BACK.position.y, PLOT_WING.position.x - PLOT_BACK.position.x, PLOT_BACK.size.y)
	for edge: Array in [[PLOT_BACK, 0], [PLOT_BACK, 1], [front, 2], [PLOT_BACK, 3], [PLOT_WING, 0], [PLOT_WING, 1], [PLOT_WING, 2]]:
		var f := HouseModels.Face.new(edge[0], edge[1])
		HouseModels._stones(m, f, f.half, drop, y, 0.0, 0.3, rng)
		for i: int in roundi(f.half * 1.6):
			if rng.randf() < 0.5 and not (edge[1] == 2 and edge[0] == front):
				var u := lerpf(-f.half, f.half - 0.3, rng.randf())
				HouseModels._plate(m, f, u, u + rng.randf_range(0.15, 0.4), y, y + rng.randf_range(0.03, 0.13), -rng.randf_range(0.1, 0.22), 0.0,
					WorkshopModels._tint(WorkshopModels.GRASS, rng.randf_range(0.85, 1.05)))
	# flagstones in the yard
	for z: int in 5:
		var x := -4.35 + 0.25 * (z % 2)
		while x < 0.8:
			var w := minf(rng.randf_range(0.5, 0.9), 0.9 - x)
			if rng.randf() < 0.86 and w > 0.2:
				m.box(Vector3(x + 0.03, y - 0.01, -0.22 + z * 0.53), Vector3(x + w - 0.03, y + 0.018, 0.26 + z * 0.53), WorkshopModels._tint(HouseModels.STONES[rng.randi() % 4], rng.randf_range(1.0, 1.14)))
			x += w
	HouseModels._planks(m, WING.position + Vector2(0.1, 0.05), WING.end - Vector2(0.1, 0.1), y + 0.012)


static func _bases(m: MeshBuilder, s: WorkshopModels.Look, detail: bool) -> void:
	HouseModels._base(m, s, MAIN, WorkshopModels.BASE, detail)


# --- walls --------------------------------------------------------------------------------------------------

static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool) -> void:
	var f := GranaryModels._wall(m, s, MAIN, side, WorkshopModels.BASE, TOP, detail, inside)
	match side:
		2:
			_door(m, f, DOOR, s, detail)
			HouseModels._window(m, f, 0.25, 1.25, 0.7, 0.75, s, true, detail)
			if detail:
				_sign(m, f, DOOR + 0.95)
		3:
			for u: float in [-2.4, 0.0, 2.4]:
				GranaryModels._vent(m, f, u, 1.2, s, detail)
		_:
			GranaryModels._vent(m, f, 0.2, 1.2, s, detail)
	if detail and not s.boards:
		# the plaster has fallen off here and there: stones look out
		var rng := HouseModels._dice(side + 3, 51)
		for i: int in 3:
			var u := (f.half - 0.75) * (1.0 if i % 2 else -1.0) + rng.randf_range(-0.2, 0.2)
			var y := WorkshopModels.BASE + 0.05 + rng.randf_range(0.0, 0.5)
			HouseModels._plate(m, f, u, u + rng.randf_range(0.16, 0.34), y, y + rng.randf_range(0.1, 0.17), 0.0, 0.03, WorkshopModels._tint(HouseModels.STONES[i % 4], 1.15))


## A door in two halves, the upper one a little lighter.
static func _door(m: MeshBuilder, f: HouseModels.Face, u: float, s: WorkshopModels.Look, detail: bool) -> void:
	var low := BuildingModels.FLOOR_Y
	HouseModels._plate(m, f, u - 0.46, u + 0.46, low, 2.05, 0.0, 0.1, s.shutter)
	for side: float in [-0.54, 0.54]:
		HouseModels._plate(m, f, u + side - 0.08, u + side + 0.08, low, 2.05, 0.0, 0.15, s.timber)
	HouseModels._plate(m, f, u - 0.66, u + 0.66, 2.05, 2.2, 0.0, 0.17, s.timber)
	if detail:
		HouseModels._plate(m, f, u - 0.46, u + 0.46, 1.08, 1.13, 0.1, 0.12, HouseModels.HOLE)
		for y: float in [0.6, 1.0, 1.25, 1.85]:
			HouseModels._plate(m, f, u - 0.44, u + 0.44, y, y + 0.05, 0.1, 0.125, WorkshopModels._tint(s.shutter, 0.8))
		HouseModels._plate(m, f, u + 0.3, u + 0.37, 1.15, 1.23, 0.1, 0.16, HouseModels.IRON)


## A round cheese on an iron arm; somebody has already had a piece of it.
static func _sign(m: MeshBuilder, f: HouseModels.Face, u: float) -> void:
	m.beam(f.at(u, 2.42, 0.0), f.at(u, 2.42, 0.95), 0.05, HouseModels.IRON)
	for d: float in [0.42, 0.74]:
		m.beam(f.at(u, 2.2, d), f.at(u, 2.42, d), 0.025, HouseModels.IRON)
	for row: Array in [[0.0, 0.17], [0.1, 0.27], [0.2, 0.31], [0.3, 0.31], [0.4, 0.27], [0.5, 0.17]]:
		var y: float = 1.62 + float(row[0])
		var from := 0.58 - float(row[1])
		var to := 0.58 + float(row[1])
		if float(row[0]) >= 0.3:
			to -= 0.12 + (float(row[0]) - 0.3) * 1.2
		m.beam(f.at(u, y + 0.05, from), f.at(u, y + 0.05, to), 0.1, CHEESE if float(row[0]) < 0.45 else CHEESE_DARK)
	for p: Vector2 in [Vector2(0.45, 1.8), Vector2(0.7, 1.75), Vector2(0.5, 2.0)]:
		for side: float in [-0.053, 0.053]:
			var at := f.at(u + side, p.y, p.x)
			m.box(at - Vector3.ONE * 0.022, at + Vector3.ONE * 0.022, CHEESE_DARK, true)


# --- the shed -----------------------------------------------------------------------------------------------

## Posts, a boarded side and back, open to the yard and to the front. up: how much of it stands (0..1).
static func _shed(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := WING
	for p: Vector2 in [Vector2(r.position.x + 0.1, 2.05), Vector2(r.position.x + 0.1, r.end.y - 0.12), Vector2(r.end.x - 0.1, r.end.y - 0.12), Vector2(r.end.x - 0.1, 2.05), Vector2(r.end.x - 0.1, 0.0), Vector2(r.position.x + 0.1, 0.0)]:
		m.box(Vector3(p.x - 0.09, y, p.y - 0.09), Vector3(p.x + 0.09, lerpf(y, SHED_TOP, up), p.y + 0.09), WorkshopModels.WOOD)
	if up < 0.6:
		return
	var f := HouseModels.Face.new(Rect2(r.position.x, r.position.y + 0.02, r.size.x, r.size.y - 0.1), 0)
	var n := 14 if detail else 1
	for i: int in n:
		HouseModels._plate(m, f, lerpf(-f.half, f.half, float(i) / n) + 0.006, lerpf(-f.half, f.half, (i + 1.0) / n) - 0.006, y, 1.75 + (0.04 * (i % 2) if detail else 0.0), -0.09, -0.02,
			WorkshopModels._tint(WorkshopModels.LIGHT, 0.92 + 0.07 * (i * 5 % 3)))
	for x: float in [r.position.x + 0.1, r.end.x - 0.1]:
		m.box(Vector3(x - 0.09, SHED_TOP - 0.16, r.position.y), Vector3(x + 0.09, SHED_TOP, r.end.y), WorkshopModels.WOOD, true)
	m.box(Vector3(r.position.x, SHED_TOP - 0.15, r.end.y - 0.2), Vector3(r.end.x, SHED_TOP - 0.01, r.end.y - 0.04), WorkshopModels.WOOD, true)
	if not detail:
		return
	for s: float in [-1.0, 1.0]:
		m.beam(Vector3(r.position.x + 0.1, SHED_TOP - 0.6, 2.05), Vector3(r.position.x + 0.1, SHED_TOP - 0.1, 2.05 + s * 0.5), 0.09, WorkshopModels.LIGHT)
	for x: float in [r.position.x + 0.1, r.end.x - 0.1]:
		var way := 1.0 if x < 2.0 else -1.0
		m.beam(Vector3(x, SHED_TOP - 0.6, r.end.y - 0.12), Vector3(x + way * 0.5, SHED_TOP - 0.1, r.end.y - 0.12), 0.09, WorkshopModels.LIGHT)


static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	var half := MAIN.size.y * 0.5
	HouseModels._slopes(one, s, half + EAVES, TOP - EAVES + 0.08, MAIN.size.x * 0.5 + 0.28, 0.0, 1.0, detail, share, HouseModels._dice(31, 5), 0.26)
	m.append(one, GranaryModels._roof_place(MAIN, true))
	for side: int in 2:
		HouseModels._gable(m, s, HouseModels.Face.new(MAIN, side), TOP, detail, false)
	# straw over the shed; it runs into the slope of the house
	var straw := _straw()
	var low := MeshBuilder.new()
	var w := WING.size.x * 0.5
	var pitch := 0.85
	var ridge := SHED_TOP + w * pitch + 0.08
	var back := MAIN.get_center().y + (TOP + half + 0.08 - ridge) - 0.1
	var front := WING.end.y + 0.24
	HouseModels._slopes(low, straw, w + EAVES, SHED_TOP - EAVES * pitch + 0.08, (front - back) * 0.5, 0.0, pitch, detail, share, HouseModels._dice(32, 5), 0.27)
	GranaryModels._ropes(low, straw, w, ridge, (front - back) * 0.5 - 0.2, 0.0, 4, detail and share >= 1.0)
	m.append(low, Transform3D(Basis.IDENTITY, Vector3(WING.get_center().x, 0, (front + back) * 0.5)))
	var g := HouseModels.Face.new(WING, 2)
	var rows := 6 if detail else 3
	for i: int in rows:
		var step := w * pitch / rows
		var wide := w - i * step / pitch - 0.08
		HouseModels._plate(m, g, -wide, wide, SHED_TOP + i * step, SHED_TOP + (i + 1) * step - 0.01, -0.12, -0.04, WorkshopModels._tint(WorkshopModels.LIGHT, 0.94 + 0.08 * (i % 2)))


# --- yard and inside ----------------------------------------------------------------------------------------

static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	HouseModels._chimney(m, CHIMNEY, y, CHIMNEY_TOP, detail)
	# the hearth: bricks around the fire, open to the front
	var rng := HouseModels._dice(6, 61)
	var h := HEARTH
	for wall: int in 4:
		var f := HouseModels.Face.new(Rect2(h.x - 0.5, h.z - 0.5, 1.0, 1.0), wall)
		var row := 0
		var at := y
		while at < KETTLE.y - 0.02:
			var u := -0.5 - 0.16 * (row % 2)
			while u < 0.5:
				var to := minf(u + 0.33, 0.5)
				if not (wall == 2 and at < 0.62 and to > -0.24 and u < 0.24):
					HouseModels._plate(m, f, maxf(u, -0.5) + 0.006, to - 0.006, at, minf(at + 0.155, KETTLE.y - 0.01), -0.16, 0.0, WorkshopModels.BRICKS[rng.randi() % 4])
				u += 0.33
			at += 0.165
			row += 1
	m.box(Vector3(h.x - 0.34, y, h.z - 0.34), Vector3(h.x + 0.34, y + 0.05, h.z + 0.34), WorkshopModels.IRON)
	for i: int in 3:
		m.beam(Vector3(h.x - 0.2 + i * 0.16, y + 0.1, h.z + 0.5), Vector3(h.x - 0.12 + i * 0.1, y + 0.13, h.z - 0.2), 0.1, WorkshopModels.BARK)
	# the kettle, wider in the middle
	var k := KETTLE
	for part: Array in [[0.0, 0.14, 0.36], [0.12, 0.34, 0.46], [0.32, 0.44, 0.42], [0.42, KETTLE_HIGH, 0.48]]:
		for i: int in 8:
			var one := MeshBuilder.new()
			var r: float = part[2]
			var wide := r * tan(PI / 8.0) + 0.008
			one.box(Vector3(-wide, part[0], r - 0.05), Vector3(wide, part[1], r), WorkshopModels._tint(COPPER, 0.95 + 0.06 * (i % 3) + (0.3 if part[2] > 0.47 else 0.0)), true)
			m.append(one, Transform3D(Basis(Vector3.UP, i * PI / 4.0), k))
	for s: float in [-1.0, 1.0]:
		m.box(k + Vector3(s * 0.5 - 0.03, 0.28, -0.12), k + Vector3(s * 0.5 + 0.03, 0.34, 0.12), HouseModels.IRON, true)
	# the moulding table with a cloth, and the cans' plank
	WorkshopModels._bench(m, Vector3(TABLE.position.x, y, TABLE.position.y), Vector3(TABLE.end.x, TABLE_HIGH, TABLE.end.y))
	m.box(Vector3(TABLE.position.x + 0.05, TABLE_HIGH, TABLE.position.y + 0.12), Vector3(TABLE.position.x + 0.42, TABLE_HIGH + 0.015, TABLE.end.y + 0.01), WorkshopModels.LINEN)
	m.box(Vector3(TABLE.position.x + 0.05, TABLE_HIGH - 0.2, TABLE.end.y), Vector3(TABLE.position.x + 0.42, TABLE_HIGH + 0.01, TABLE.end.y + 0.015), WorkshopModels._tint(WorkshopModels.LINEN, 0.95))
	m.box(Vector3(-4.35, y, 1.82), Vector3(-2.3, y + 0.07, 2.3), WorkshopModels.LIGHT)
	# the press: a block, two posts, a beam and a wooden screw; whoever works it stands in the yard
	var p := PRESS
	m.box(Vector3(p.x - 0.3, y, p.z - 0.42), Vector3(p.x + 0.3, p.y, p.z + 0.42), WorkshopModels.LIGHT)
	for z: float in [-0.42, 0.34]:
		m.box(Vector3(p.x - 0.33, y, p.z + z), Vector3(p.x + 0.33, p.y + 0.02, p.z + z + 0.08), WorkshopModels.WOOD)
	for z: float in [-0.36, 0.36]:
		m.box(Vector3(p.x - 0.06, p.y, p.z + z - 0.05), Vector3(p.x + 0.06, 1.72, p.z + z + 0.05), WorkshopModels.WOOD)
	m.box(Vector3(p.x - 0.08, 1.5, p.z - 0.5), Vector3(p.x + 0.08, 1.68, p.z + 0.5), WorkshopModels.WOOD, true)
	# the shelf
	for z: float in [0.25, 2.05, 3.85]:
		for x: float in [-0.24, 0.18]:
			m.box(Vector3(SHELF_X + x, y, z - 0.04), Vector3(SHELF_X + x + 0.07, 1.86, z + 0.04), WorkshopModels.WOOD)
	for high: float in LEVELS:
		m.box(Vector3(SHELF_X - 0.24, high - 0.05, 0.22), Vector3(SHELF_X + 0.25, high, 3.88), WorkshopModels.PALE, true)
	if detail:
		LeatherModels._bucket(m, Vector3(-2.35, y, 0.05))
		LeatherModels._flower_pot(m, Vector3(-0.55, y, 0.02), 1)
		for i: int in 4:
			for row: int in 2:
				WorkshopModels._log(m, Vector3(-4.32, y + 0.09 + row * 0.16, 0.0 + i * 0.17 + 0.08 * (row % 2)), Vector3(-3.95, y + 0.09 + row * 0.16, 0.0 + i * 0.17 + 0.08 * (row % 2)), 0.08)


static func _inside(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	HouseModels._planks(m, MAIN.position + Vector2(0.18, 0.18), MAIN.end - Vector2(0.18, 0.18), y + 0.012)
	# shelves for ripening along the back
	for i: int in 5:
		var x := lerpf(-3.9, 2.4, i / 4.0)
		m.box(Vector3(x, y, -4.0), Vector3(x + 0.09, 2.1, -3.5), WorkshopModels.WOOD)
	for high: float in DairyWork.RIPE:
		m.box(Vector3(-3.95, high - 0.05, -4.0), Vector3(2.55, high, -3.48), WorkshopModels.PALE, true)
	# a tub of brine, a table with a knife and a cloth
	CowModels._staves(m, Vector3(3.3, y, -3.25), 0.62, 0.72)
	for i: int in 2:
		var one := MeshBuilder.new()
		one.box(Vector3(-0.56, 0.0, -0.24), Vector3(0.56, 0.58, 0.24), Color("#b9d6d8", 0.0))
		m.append(one, Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3(3.3, y + 0.001 * i, -3.25)))
	for p: Vector2 in [Vector2(3.1, -3.4), Vector2(3.45, -3.1)]:
		DairyWork._wheel(m, Vector3(p.x, y + 0.5, p.y), CHEESE)
	WorkshopModels._bench(m, Vector3(-0.2, y, -2.3), Vector3(1.5, 0.76, -1.6))
	m.box(Vector3(0.1, 0.76, -2.1), Vector3(0.6, 0.775, -1.75), WorkshopModels.LINEN)
	m.box(Vector3(0.9, 0.765, -1.95), Vector3(1.2, 0.78, -1.9), WorkshopModels.STEEL)
	WorkshopModels._barrel(m, Vector3(3.6, y, -1.1), 0.28, 0.82)
