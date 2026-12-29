class_name SaltModels
extends RefCounted
## The salt works after assets/concepts/buildings/salt_works_v01.jpg, on an L open to the sea: nine shallow pans in steps
## from green sea water at the back to white salt at the front, a small windmill and a wheel that lift the water into them,
## an open shed where wicker baskets of salt drip dry, a boarded house on a stone base, and before it the great black pan
## on its brick hearth. The free corner at the front right belongs to whoever builds there. What turns, burns and lies
## there is drawn by CitizensView (SaltWork).

const WORKS := &"salt_works"
const PLOT_LEFT := Rect2(-6.9, -5.9, 9.8, 11.8)
const PLOT_RIGHT := Rect2(2.9, -5.9, 4.0, 8.8)
const HOUSE := Rect2(3.0, -5.7, 3.7, 3.7)
const TOP := 2.5
const DOOR := -0.75
const CHIMNEY := Vector2(4.1, -4.6)
const CHIMNEY_TOP := 5.35
## The pans: the corner at the back left, one of them with its rim, the rim, and how high the rims of the three rows are.
const PANS := Vector2(-6.4, -1.45)
const PAN := Vector2(2.4, 2.35)
const RIM := 0.2
const STEPS: Array[float] = [0.4, 0.27, 0.14]
const SHED := Rect2(-3.3, -5.7, 5.1, 1.75)
const SHED_TOP := 2.15
const MILL := Vector3(-5.5, 3.45, -3.7)
const WHEEL := Vector3(0.2, 0.95, -2.55)
const WHEEL_R := 0.78
## The hearth, the middle of the great pan (its bottom) and its size.
const HEARTH := Rect2(3.9, -0.65, 2.3, 2.3)
const KETTLE := Vector3(5.05, 0.85, 0.5)
const KETTLE_R := 1.08
const FIRE_X := 4.55
## A sloping board where wet salt drips, and the table where fish and cabbage are salted (its top).
const BOARD := Rect2(2.2, 1.3, 0.7, 1.35)
const TABLE := Rect2(2.1, 3.6, 0.72, 1.4)
const TABLE_HIGH := 0.8
const WATER: Array[Color] = [Color("#4fa38e", 0.0), Color("#6db7a4", 0.0), Color("#8cc7b4", 0.0), Color("#a9d2b6", 0.0), Color("#d8dcab", 0.0), Color("#e8cfae", 0.0), Color("#f3eef0", 0.0), Color("#eed2c4", 0.0), Color("#fbfcfc", 0.0)]
const CLAY := Color("#b05c40", 0.0)
const SALT := Color("#f8fafb", 0.0)
const BLACK := Color("#2b2d31", 0.0)


static func has(def: BuildingDef) -> bool:
	return def.id == WORKS


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.boards = true
	s.paint = Color("#8a5f3c", 0.0) if which == 0 else Color("#7b6350", 0.0)
	s.plaster = WorkshopModels._tint(s.paint, 0.85)
	s.timber = WorkshopModels.TIMBER
	s.roof = LeatherModels._shingles([Color("#6b4a30"), Color("#7a5638"), Color("#5f4029"), Color("#856040")] if which == 0
		else [Color("#6a5a4a"), Color("#776655"), Color("#5c4e40"), Color("#82705c")])
	s.shutter = Color("#6d4a30", 0.0) if which == 0 else Color("#4a7485", 0.0)


static func chimney_top() -> Vector3:
	return Vector3(CHIMNEY.x, CHIMNEY_TOP + 0.2, CHIMNEY.y)


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	HouseModels._base(m, s, HOUSE, WorkshopModels.BASE, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_pans(m, detail, 1.0)
	_works(m, detail, 1.0)
	_shed(m, s, detail, 1.0)
	_yard(m, detail)
	_roofs(m, s, detail, 1.0)


static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	HouseModels._base(base, s, HOUSE, WorkshopModels.BASE, true)
	_pans(base, true, 1.0)
	_works(base, true, 1.0)
	_shed(base, s, true, 1.0)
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


## One row of pans after another, then what lifts the water, the house and the shed.
static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	_ground(m, b, true)
	if progress < 0.12:
		var plot := MeshBuilder.new()
		HouseModels._plot(plot, HOUSE)
		m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	_pans(m, true, clampf((progress - 0.05) / 0.5, 0.0, 1.0))
	HouseModels._base(m, s, HOUSE, WorkshopModels.BASE, true)
	if progress >= 0.3 and progress < 0.85:
		GranaryModels._frame(m, HOUSE, TOP, progress >= 0.45, false)
	if progress >= 0.4:
		_works(m, true, clampf((progress - 0.35) / 0.5, 0.0, 1.0))
	if progress >= 0.5:
		_shed(m, s, true, clampf((progress - 0.45) / 0.4, 0.2, 1.0))
	for i: int in 4:
		if progress >= 0.55 + 0.05 * i:
			_walls(m, s, [3, 1, 0, 2][i], true, false)
	if progress >= 0.78:
		_roofs(m, s, true, clampf((progress - 0.68) / 0.3, 0.3, 0.8))


# --- pieces -------------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	AnnexModels.plot_ground(m, PLOT_LEFT, b, BuildingModels.FLOOR_Y, 0, detail)
	AnnexModels.plot_ground(m, PLOT_RIGHT, b, BuildingModels.FLOOR_Y, 1, detail)
	if not detail:
		return
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	var f := HouseModels.Face.new(Rect2(-1.1, 2.9, 4.0, 3.0), 0)
	HouseModels._stones(m, f, f.half, drop, BuildingModels.FLOOR_Y, 0.0, 0.3, HouseModels._dice(3, 31))
	# flagstones where people walk and around the hearth
	var y := BuildingModels.FLOOR_Y + 0.012
	var rng := HouseModels._dice(9, 41)
	for r: Rect2 in [Rect2(0.95, -3.8, 1.9, 9.6), Rect2(3.0, 1.75, 3.75, 1.05), Rect2(3.0, -1.85, 3.75, 1.1)]:
		var z := r.position.y
		while z < r.end.y - 0.2:
			var x := r.position.x
			while x < r.end.x - 0.15:
				var wide := minf(rng.randf_range(0.4, 0.75), r.end.x - x)
				if rng.randf() < 0.86:
					m.level(Vector2(x + 0.02, z + 0.02), Vector2(x + wide - 0.02, z + 0.51), y + 0.004 * rng.randi_range(0, 3), WorkshopModels._tint(HouseModels.STONES[rng.randi() % 4], 1.05))
				x += wide
			z += 0.54
	m.level(Vector2(-6.8, -5.8), Vector2(-3.6, -1.9), y - 0.004, WorkshopModels.GRASS)


static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool) -> void:
	var f := GranaryModels._wall(m, s, HOUSE, side, WorkshopModels.BASE, TOP, detail, inside)
	match side:
		2:
			DairyModels._door(m, f, DOOR, s, detail)
			HouseModels._window(m, f, 0.85, 1.2, 0.65, 0.7, s, false, detail)
			if detail:
				_sign(m, f, 0.02)
		0, 1:
			HouseModels._window(m, f, 0.0, 1.2, 0.65, 0.65, s, false, detail)


## A white fish on an iron arm, with three grains of salt over it.
static func _sign(m: MeshBuilder, f: HouseModels.Face, u: float) -> void:
	m.beam(f.at(u, 2.4, 0.0), f.at(u, 2.4, 0.85), 0.05, HouseModels.IRON)
	for part: Array in [[0.2, 0.62, 2.02, 2.16], [0.26, 0.54, 1.97, 2.21], [0.62, 0.68, 2.06, 2.12], [0.68, 0.76, 1.98, 2.2]]:
		var a := f.at(u - 0.03, part[2], part[0])
		var b := f.at(u + 0.03, part[3], part[1])
		m.box(a.min(b), a.max(b), SALT, true)
	for d: float in [0.3, 0.42, 0.54]:
		var a := f.at(u - 0.025, 2.26, d - 0.025)
		var b := f.at(u + 0.025, 2.31, d + 0.025)
		m.box(a.min(b), a.max(b), SALT, true)


## The corner and the size of the water in a pan.
static func pan(column: int, row: int) -> Rect2:
	return Rect2(PANS + Vector2(column * PAN.x, row * PAN.y) + Vector2.ONE * RIM, PAN - Vector2.ONE * RIM)


static func pan_y(row: int) -> float:
	return BuildingModels.FLOOR_Y + STEPS[row] - 0.07


static func _pans(m: MeshBuilder, detail: bool, much: float) -> void:
	var y := BuildingModels.FLOOR_Y
	for i: int in roundi(9 * much):
		@warning_ignore("integer_division")
		var row := i / 3
		var column := i % 3
		var r := pan(column, row)
		var out := r.grow(RIM)
		var high := y + STEPS[row]
		# neighbours share their rims
		var rims: Array[Rect2] = [Rect2(out.position.x, r.end.y, out.size.x, RIM), Rect2(r.end.x, r.position.y, RIM, r.size.y)]
		if row == 0:
			rims.append(Rect2(out.position.x, out.position.y, out.size.x, RIM))
		if column == 0:
			rims.append(Rect2(out.position.x, r.position.y, RIM, r.size.y))
		for side: Rect2 in rims:
			# a hair of difference where they cross, so that nothing flickers
			m.box(Vector3(side.position.x, y, side.position.y), Vector3(side.end.x, high + 0.002 * column, side.end.y), WorkshopModels._tint(CLAY, 0.95 + 0.05 * (i % 3)))
		var c := WATER[i]
		m.level(r.position, r.end, pan_y(row), c)
		if not detail:
			continue
		var rng := HouseModels._dice(i, 53)
		for k: int in 10:
			# glints on the water, crusts and crystals where it is nearly gone
			var at := Vector2(rng.randf_range(r.position.x + 0.05, r.end.x - 0.4), rng.randf_range(r.position.y + 0.05, r.end.y - 0.15))
			var wide := rng.randf_range(0.1, 0.32) if i < 5 else rng.randf_range(0.06, 0.16)
			m.level(at, at + Vector2(wide, 0.05 if i < 5 else 0.09), pan_y(row) + 0.006, WorkshopModels._tint(c, 1.12) if i < 5 else SALT if k % 3 else WorkshopModels._tint(c, 0.93))
	if much < 1.0 or not detail:
		return
	# little wooden gates between the rows
	for row: int in 3:
		for column: int in 3:
			var r := pan(column, row)
			var x := r.position.x + (0.75 if row % 2 else 1.35)
			var high := y + STEPS[row]
			for side: float in [-0.24, 0.24]:
				m.box(Vector3(x + side - 0.04, y, r.end.y + 0.03), Vector3(x + side + 0.04, high + 0.32, r.end.y + 0.13), WorkshopModels.WOOD, true)
			m.box(Vector3(x - 0.2, high - 0.1, r.end.y + 0.05), Vector3(x + 0.2, high + 0.16, r.end.y + 0.1), WorkshopModels.LIGHT, true)
	# a gangway of planks between the pans
	var from := Vector2(PANS.x + PAN.x * 2.0 - 0.12, PANS.y - 0.1)
	for i: int in 12:
		var z := from.y + i * 0.4
		var high := y + STEPS[mini(floori((z - PANS.y + 0.15) / PAN.y), 2)] + 0.03
		m.box(Vector3(from.x - 0.03 * (i % 2), high, z), Vector3(from.x + 0.46 + 0.03 * (i % 3), high + 0.05, z + 0.37), WorkshopModels._tint(WorkshopModels.LIGHT, 0.92 + 0.06 * (i * 5 % 3)), true)


## The trestle of the windmill, the trough from it, the wheel's stand, and the hearth with the pan.
static func _works(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var top := MILL.y - 0.28
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var foot := Vector3(MILL.x + x * 0.62, y, MILL.z - 0.45 + z * 0.55)
			m.beam(foot, foot.lerp(Vector3(MILL.x + x * 0.22, top, MILL.z - 0.45 + z * 0.22), up), 0.13, WorkshopModels.WOOD)
	if up >= 0.5:
		for level: Array in [[0.95, 0.53], [1.85, 0.4]]:
			var w: float = level[1]
			for s: float in [-1.0, 1.0]:
				m.beam(Vector3(MILL.x - w, level[0], MILL.z - 0.45 + s * w), Vector3(MILL.x + w, level[0], MILL.z - 0.45 + s * w), 0.09, WorkshopModels.LIGHT)
				m.beam(Vector3(MILL.x + s * w, level[0], MILL.z - 0.45 - w), Vector3(MILL.x + s * w, level[0], MILL.z - 0.45 + w), 0.09, WorkshopModels.LIGHT)
		if detail:
			for s: float in [-1.0, 1.0]:
				m.beam(Vector3(MILL.x - 0.55, y + 0.1, MILL.z - 0.45 + s * 0.52), Vector3(MILL.x + 0.42, 1.85, MILL.z - 0.45 + s * 0.4), 0.07, WorkshopModels.LIGHT)
	if up >= 0.85:
		m.box(Vector3(MILL.x - 0.3, top, MILL.z - 0.95), Vector3(MILL.x + 0.3, MILL.y + 0.3, MILL.z - 0.08), WorkshopModels.LIGHT, true)
		m.box(Vector3(MILL.x - 0.36, MILL.y + 0.3, MILL.z - 1.0), Vector3(MILL.x + 0.36, MILL.y + 0.38, MILL.z - 0.02), WorkshopModels.WOOD, true)
		# the pump rod and the vane behind
		m.beam(Vector3(MILL.x, y, MILL.z - 0.45), Vector3(MILL.x, top, MILL.z - 0.45), 0.07, HouseModels.IRON)
		m.box(Vector3(MILL.x - 0.03, MILL.y - 0.3, MILL.z - 1.95), Vector3(MILL.x + 0.03, MILL.y + 0.32, MILL.z - 1.35), HouseModels.LINEN, true)
		m.beam(Vector3(MILL.x, MILL.y, MILL.z - 1.4), Vector3(MILL.x, MILL.y, MILL.z - 0.9), 0.07, WorkshopModels.WOOD)
	if up >= 0.3:
		# the trough: from the pump along the back of the pans to the wheel
		var z := PANS.y - 0.45
		var from := MILL.x
		var to := WHEEL.x + 0.2
		for side: float in [-0.2, 0.2]:
			m.box(Vector3(from, y, z + side - 0.05), Vector3(to, y + 0.42, z + side + 0.05), WorkshopModels._tint(WorkshopModels.LIGHT, 0.95 if side < 0 else 1.05))
		m.level(Vector2(from, z - 0.15), Vector2(to, z + 0.15), y + 0.34, WATER[0])
		m.box(Vector3(from - 0.35, y, MILL.z - 0.1), Vector3(from + 0.35, y + 0.5, z + 0.25), HouseModels.STONES[1])
		m.level(Vector2(from - 0.25, MILL.z), Vector2(from + 0.25, z + 0.15), y + 0.505, WATER[0])
		# the pit under the wheel
		for r: Rect2 in [Rect2(WHEEL.x - 0.5, -3.55, 0.16, 1.6), Rect2(WHEEL.x + 0.3, -3.55, 0.16, 1.6), Rect2(WHEEL.x - 0.5, -3.7, 0.96, 0.16)]:
			m.box(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y + 0.36, r.end.y), HouseModels.STONES[2])
		m.level(Vector2(WHEEL.x - 0.34, -3.55), Vector2(WHEEL.x + 0.3, -1.95), y + 0.28, WATER[0])
		for x: float in [WHEEL.x - 0.42, WHEEL.x + 0.38]:
			m.beam(Vector3(x, y + 0.3, WHEEL.z - 0.45), Vector3(x, WHEEL.y + 0.05, WHEEL.z), 0.1, WorkshopModels.WOOD)
			m.beam(Vector3(x, y + 0.3, WHEEL.z + 0.45), Vector3(x, WHEEL.y + 0.05, WHEEL.z), 0.1, WorkshopModels.WOOD)
	if up < 0.55:
		return
	_hearth(m, detail)


static func _hearth(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := HEARTH
	var high := KETTLE.y
	m.box(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, high - 0.02, r.end.y), WorkshopModels.BRICKS[1])
	if detail:
		var rng := HouseModels._dice(6, 17)
		for wall: int in 4:
			var f := HouseModels.Face.new(r, wall)
			for row: int in 4:
				var u := -f.half - (0.2 if row % 2 else 0.0)
				while u < f.half - 0.02:
					HouseModels._plate(m, f, maxf(u, -f.half) + 0.012, minf(u + 0.4, f.half) - 0.012, y + row * 0.145 + 0.01, y + row * 0.145 + 0.135, 0.0, 0.03, WorkshopModels.BRICKS[rng.randi() % 4])
					u += 0.4
		var front := HouseModels.Face.new(r, 2)
		var at := FIRE_X - r.get_center().x
		HouseModels._plate(m, front, at - 0.4, at + 0.4, y, y + 0.5, 0.0, 0.06, HouseModels.STONES[2])
		HouseModels._plate(m, front, at - 0.28, at + 0.28, y + 0.04, y + 0.4, 0.05, 0.07, HouseModels.HOLE)
		# logs for the fire are drawn beside it, as many as there are
	BreweryModels._ring(m, KETTLE, 0.0, 0.26, KETTLE_R, BLACK, detail)
	BreweryModels._ring(m, KETTLE, 0.26, 0.31, KETTLE_R + 0.06, WorkshopModels._tint(BLACK, 1.35), detail)
	BreweryModels._ring(m, KETTLE, 0.31, 0.317, KETTLE_R - 0.05, Color("#a9c3c6", 0.0), detail)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(KETTLE.x + s * (KETTLE_R + 0.12) - 0.08, KETTLE.y + 0.14, KETTLE.z - 0.2), Vector3(KETTLE.x + s * (KETTLE_R + 0.12) + 0.08, KETTLE.y + 0.2, KETTLE.z + 0.2), WorkshopModels._tint(BLACK, 1.35), true)


## Posts and a roof of boards; baskets hang under it (SaltWork).
static func _shed(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := SHED
	for x: float in [r.position.x + 0.1, r.get_center().x, r.end.x - 0.1]:
		for z: float in [r.position.y + 0.1, r.end.y - 0.1]:
			m.box(Vector3(x - 0.08, y, z - 0.08), Vector3(x + 0.08, lerpf(y, SHED_TOP, up), z + 0.08), WorkshopModels.WOOD)
	if up < 0.6:
		return
	for z: float in [r.position.y + 0.1, r.end.y - 0.1]:
		m.box(Vector3(r.position.x, SHED_TOP - 0.14, z - 0.08), Vector3(r.end.x, SHED_TOP, z + 0.08), WorkshopModels.WOOD, true)
	for k: int in 2:
		m.beam(Vector3(r.position.x + 0.1, SaltWork.POLE, SaltWork.POLES[k]), Vector3(r.end.x - 0.1, SaltWork.POLE, SaltWork.POLES[k]), 0.07, WorkshopModels.LIGHT)
	# a gutter below: what drips goes back into the pan
	m.box(Vector3(r.position.x + 0.25, y, r.position.y + 0.3), Vector3(r.end.x - 0.25, y + 0.14, r.end.y - 0.35), WorkshopModels.LIGHT)
	m.level(Vector2(r.position.x + 0.33, r.position.y + 0.38), Vector2(r.end.x - 0.33, r.end.y - 0.43), y + 0.145, WATER[2])
	if up < 0.95:
		return
	var one := MeshBuilder.new()
	var half := r.size.y * 0.5
	HouseModels._slopes(one, s, half + 0.3, SHED_TOP - 0.1, r.size.x * 0.5 + 0.2, 0.0, 0.62, detail, 1.0, HouseModels._dice(12, 5), 0.17)
	m.append(one, GranaryModels._roof_place(r, true))
	if detail:
		for x: float in [r.position.x + 0.1, r.end.x - 0.1]:
			for z: float in [r.end.y - 0.1]:
				m.beam(Vector3(x, SHED_TOP - 0.6, z), Vector3(x + (0.45 if x < 0.0 else -0.45), SHED_TOP - 0.1, z), 0.09, WorkshopModels.LIGHT)


## The dripping board, the salting table, a rack for crocks and a heap that did not fit anywhere.
static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	WorkshopModels._bench(m, Vector3(BOARD.position.x, y, BOARD.position.y), Vector3(BOARD.end.x, 0.78, BOARD.end.y))
	m.box(Vector3(BOARD.position.x - 0.03, 0.78, BOARD.position.y), Vector3(BOARD.position.x + 0.04, 0.88, BOARD.end.y), WorkshopModels.WOOD)
	m.box(Vector3(BOARD.end.x - 0.04, 0.78, BOARD.position.y), Vector3(BOARD.end.x + 0.03, 0.88, BOARD.end.y), WorkshopModels.WOOD)
	WorkshopModels._bench(m, Vector3(TABLE.position.x, y, TABLE.position.y), Vector3(TABLE.end.x, TABLE_HIGH, TABLE.end.y))
	if not detail:
		return
	var r := SaltWork.RACK
	m.box(Vector3(r.position.x, y + 0.2, r.position.y), Vector3(r.end.x, y + 0.27, r.end.y), WorkshopModels.PALE, true)
	for z: float in [r.position.y + 0.06, r.end.y - 0.16]:
		m.box(Vector3(r.position.x + 0.04, y, z), Vector3(r.end.x - 0.04, y + 0.2, z + 0.1), WorkshopModels.WOOD)
	# grass and thrift at the foot of the windmill
	var rng := HouseModels._dice(8, 71)
	for i: int in 12:
		var at := Vector3(rng.randf_range(-6.7, -3.8), y, rng.randf_range(-5.7, -2.3))
		if absf(at.x - MILL.x) < 0.8 and at.z > -5.0:
			continue
		var high := rng.randf_range(0.12, 0.34)
		m.box(at + Vector3(-0.015, 0, -0.015), at + Vector3(0.015, high, 0.015), HouseModels.GREEN)
		if i % 3 == 0:
			m.box(at + Vector3(-0.045, high, -0.045), at + Vector3(0.045, high + 0.06, 0.045), Color("#d98aa8", 0.0), true)


static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	var half := HOUSE.size.x * 0.5
	var out := 0.3
	HouseModels._slopes(one, s, half + out, TOP - out * 0.85 + 0.08, HOUSE.size.y * 0.5 + 0.22, 0.0, 0.85, detail, share, HouseModels._dice(31, 5), 0.2)
	m.append(one, GranaryModels._roof_place(HOUSE, false))
	for side: int in [2, 3]:
		_gable(m, s, HouseModels.Face.new(HOUSE, side), detail)
	if share >= 1.0:
		HouseModels._chimney(m, CHIMNEY, TOP, CHIMNEY_TOP, detail)


## Upright boards under the slope.
static func _gable(m: MeshBuilder, s: WorkshopModels.Look, f: HouseModels.Face, detail: bool) -> void:
	var n := 14 if detail else 6
	for i: int in n:
		var a := lerpf(-f.half, f.half, float(i) / n)
		var b := lerpf(-f.half, f.half, (i + 1.0) / n)
		var high := (f.half - maxf(absf(a), absf(b))) * 0.85 + 0.1
		HouseModels._plate(m, f, a + 0.008, b - 0.008, TOP - 0.02, TOP + high, -0.12, 0.02 + 0.015 * (i % 2), WorkshopModels._tint(s.paint, [0.92, 1.06, 0.98, 1.1][i % 4]))
	HouseModels._plate(m, f, -f.half, f.half, TOP - 0.06, TOP + 0.08, 0.0, 0.1, s.timber)
	if detail:
		HouseModels._plate(m, f, -0.18, 0.18, TOP + 0.45, TOP + 0.8, 0.0, 0.05, HouseModels.HOLE)


static func _inside(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	HouseModels._planks(m, HOUSE.position + Vector2(0.18, 0.18), HOUSE.end - Vector2(0.18, 0.18), y + 0.012)
	# the salt that is quite dry, in a big bin, and sacks
	m.box(Vector3(5.0, y, -5.45), Vector3(6.5, y + 0.75, -4.4), WorkshopModels.LIGHT)
	WorkshopModels._heap(m, Vector3(5.75, y + 0.72, -4.92), 0.5, 0.4, SALT)
	for i: int in 3:
		SaltWork.sack(m, Vector3(6.25, y, -3.9 + i * 0.55), 1.0)
	WorkshopModels._bench(m, Vector3(3.25, y, -3.5), Vector3(3.95, 0.8, -2.4))
	SaltWork.crock(m, Vector3(3.6, 0.8, -3.1), 0.85)
	HouseModels._chimney(m, CHIMNEY, y, TOP, true)
