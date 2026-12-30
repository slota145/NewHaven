class_name DyeHouseModels
extends RefCounted
## The dye house after assets/concepts/buildings/dye_house_v01.jpg: a white half-timbered hall that is open to the front, where
## three vats stand on brick hearths; a wing behind it, a raised ridge for the steam, a stone chimney; tall racks for the wet
## cloth at the side, a table for kneading leaves, a stone channel with a pump. Blue splashes everywhere, of course. The
## corners at the back left and on both sides of the front belong to whoever builds there. What moves and what is in stock is
## drawn by CitizensView (DyeWork).

const HOUSE := &"dye_house"
const PLOTS: Array[Rect2] = [Rect2(-6.45, -3.45, 1.95, 5.9), Rect2(-4.5, -5.45, 7.0, 10.9), Rect2(2.5, -5.45, 3.95, 8.9)]
const HALL := Rect2(-6.1, -2.6, 8.5, 4.4)
const WING := Rect2(-3.9, -5.2, 4.2, 2.6)
const TOP := 2.7
const WING_TOP := 2.35
const PITCH := 0.8
## The posts of the open side, and how much of it is wall at both ends.
const POSTS: Array[float] = [-5.0, -2.75, -0.45, 1.9]
const VATS: Array[Vector3] = [Vector3(-3.9, 0, 1.95), Vector3(-1.6, 0, 1.95), Vector3(0.72, 0, 1.95)]
const VAT_R := 0.74
## Above the floor.
const HEARTH := 0.3
const VAT_TOP := 0.96
## Rails for the cloth: along x at these z; their ends and their height.
const RAILS: Array[float] = [-0.5, -2.35, -4.2]
const RAIL_X := Vector2(3.15, 6.0)
const RAIL_Y := 2.3
const TABLE := Vector3(3.45, 0, 2.1)
const TABLE_HALF := Vector2(0.7, 0.38)
const TABLE_TOP := 0.92
const CHANNEL := Rect2(4.95, 0.75, 0.9, 2.5)
const CHANNEL_TOP := 0.62
const MORTAR := Vector3(-2.75, 0, 4.7)
const STOOL := Vector3(-2.75, 0, 4.04)
const CHIMNEY := Vector3(-5.1, 0, -1.55)
const CHIMNEY_TOP := 5.35
const WHITE := Color("#e9e2d0", 0.0)
const STONE: Array[Color] = [Color("#9b9c9a", 0.0), Color("#8a8d90", 0.0), Color("#adaca6", 0.0)]
const BRICK: Array[Color] = [Color("#a5503a", 0.0), Color("#b86048", 0.0), Color("#8f4433", 0.0)]
const PAVE: Array[Color] = [Color("#c3b494", 0.0), Color("#b3a688", 0.0), Color("#a9a294", 0.0)]
## Deep blue, blue, light blue, and green as it comes out of the vat.
const BLUES: Array[Color] = [Color("#1f3f86", 0.0), Color("#2f5cae", 0.0), Color("#6fa3da", 0.0)]
const GREEN := Color("#86b04a", 0.0)
const LIQUOR: Array[Color] = [Color("#1d3a7c", 0.0), Color("#6f9f3f", 0.0), Color("#7fb2dd", 0.0)]


static func has(def: BuildingDef) -> bool:
	return def.id == HOUSE


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.boards = false
	s.plaster = WHITE if which == 0 else Color("#efe6cf", 0.0)
	s.timber = WorkshopModels.TIMBER
	s.shutter = BLUES[1]
	s.roof = [Color("#5b5652", 0.0), Color("#68625c", 0.0), Color("#4f4b49", 0.0), Color("#746c64", 0.0)]


static func chimney_top() -> Vector3:
	return Vector3(CHIMNEY.x, CHIMNEY_TOP + 0.1, CHIMNEY.z)


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	_foot(m, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_hearths(m, detail, 3)
	_yard(m, detail)
	_inside(m)
	_sheltered(m)
	_chimney(m, detail, 1.0)
	_roofs(m, s, detail, 1.0)


static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_foot(base, true)
	_hearths(base, true, 3)
	_yard(base, true)
	_inside(base)
	_sheltered(base)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true, true)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_chimney(roof, true, 1.0)
	_roofs(roof, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	_ground(m, b, true)
	if progress < 0.1:
		for r: Rect2 in [HALL, WING]:
			var plot := MeshBuilder.new()
			HouseModels._plot(plot, r)
			m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	_foot(m, true)
	if progress >= 0.22 and progress < 0.72:
		GranaryModels._frame(m, HALL, TOP, progress >= 0.35, true)
	if progress >= 0.3:
		_chimney(m, true, clampf((progress - 0.25) / 0.4, 0.15, 1.0))
	for i: int in 4:
		if progress >= 0.4 + 0.07 * i:
			_walls(m, s, [3, 1, 0, 2][i], true, false)
	if progress >= 0.55:
		_hearths(m, true, clampi(floori((progress - 0.55) / 0.08) + 1, 1, 3))
	if progress >= 0.74:
		_roofs(m, s, true, clampf((progress - 0.64) / 0.3, 0.3, 0.85))


# --- the ground and the walls -----------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for i: int in 3:
		AnnexModels.plot_ground(m, PLOTS[i], b, y, [0, -1, 1][i], detail)
	m.level(HALL.position, HALL.end, y + 0.008, PAVE[2])
	if not detail:
		return
	var rng := HouseModels._dice(53, 3)
	for z: int in 14:
		var x := -5.9 + 0.2 * (z % 2)
		while x < 2.2:
			var w := rng.randf_range(0.36, 0.66)
			var at := -2.4 + z * 0.5
			if (at < 3.4 or rng.randf() < 0.45) and (at < 2.3 or x > -4.4):
				# whoever works here leaves drops behind
				var c := BLUES[rng.randi() % 3].lerp(PAVE[0], 0.35) if at > 1.4 and rng.randf() < 0.17 else WorkshopModels._tint(PAVE[rng.randi() % 3], rng.randf_range(0.88, 0.99))
				m.level(Vector2(x + 0.03, at), Vector2(minf(x + w, 2.3) - 0.03, at + 0.45), y + 0.014, c)
			x += w
	# drops under the racks as well
	for i: int in 16:
		var p := Vector2(rng.randf_range(3.2, 5.8), RAILS[i % 3] + rng.randf_range(-0.3, 0.5))
		m.level(p, p + Vector2(rng.randf_range(0.08, 0.24), rng.randf_range(0.08, 0.2)), y + 0.013, BLUES[i % 3].lerp(Color("#7b8a5a", 0.0), 0.3))
	for i: int in 9:
		var at := Vector3([-6.3, -6.2, -5.0, 1.9, 2.2, 6.25, 6.3, 6.2, -4.2][i], y, [2.1, -3.2, -3.2, 5.2, 4.6, -1.5, -5.2, 2.9, 5.2][i])
		for k: int in 4:
			var a := k * 1.7 + i
			m.beam(at, at + Vector3(cos(a) * 0.1, 0.2 + 0.05 * k, sin(a) * 0.1), 0.03, WorkshopModels.GRASS)


static func _foot(m: MeshBuilder, detail: bool) -> void:
	for r: Rect2 in [HALL, WING]:
		for side: int in 4:
			if side == 2:
				continue
			var f := HouseModels.Face.new(r, side)
			if detail:
				HouseModels._stones(m, f, f.half, BuildingModels.FLOOR_Y, WorkshopModels.BASE, 0.07, 0.24, HouseModels._dice(roundi(f.half * 10.0), 51 + side))
			else:
				HouseModels._flat(m, f, -f.half, f.half, BuildingModels.FLOOR_Y, WorkshopModels.BASE, 0.07, STONE[1])


static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool) -> void:
	if side == 2:
		_front(m, s, detail)
		return
	_wall(m, s, HALL, side, TOP, detail, inside)
	_wall(m, s, WING, side, WING_TOP, detail, inside)


static func _wall(m: MeshBuilder, s: WorkshopModels.Look, r: Rect2, side: int, top: float, detail: bool, inside: bool) -> void:
	var f := HouseModels.Face.new(r, side)
	var y := BuildingModels.FLOOR_Y
	var a := f.at(-f.half, y, -BuildingModels.WALL)
	var b := f.at(f.half, top, 0.0)
	m.box(a.min(b), a.max(b), s.plaster)
	HouseModels._plate(m, f, -f.half, f.half, top - 0.18, top, 0.0, 0.06, s.timber)
	var n := 2 if f.half < 2.3 else 4
	for i: int in n + 1:
		var u := lerpf(-f.half + 0.1, f.half - 0.1, i / float(n))
		HouseModels._plate(m, f, u - 0.1, u + 0.1, WorkshopModels.BASE - 0.06, top - 0.18, 0.0, 0.06, s.timber)
	if detail:
		var rng := HouseModels._dice(70 + side + roundi(f.half * 3.0), 79)
		for i: int in roundi(f.half * 5.0):
			# thrown, wiped off, leaned on
			var u := rng.randf_range(-f.half + 0.2, f.half - 0.6)
			var low := WorkshopModels.BASE + absf(rng.randfn(0.0, 0.3))
			var c := s.plaster.lerp(BLUES[i % 3], rng.randf_range(0.35, 0.8))
			HouseModels._plate(m, f, u, u + rng.randf_range(0.12, 0.45), low, low + rng.randf_range(0.08, 0.26), 0.0, 0.012, c)
			HouseModels._plate(m, f, u + 0.06, u + 0.12, maxf(low - 0.2, WorkshopModels.BASE), low + 0.02, 0.0, 0.012, c)
		for end: float in [-1.0, 1.0]:
			m.beam(f.at(end * (f.half - 0.15), top - 0.85, 0.02), f.at(end * (f.half - 0.8), top - 0.15, 0.02), 0.11, s.timber)
	if inside:
		var from := m.colors.size()
		var g := f.inner()
		HouseModels._plate(m, g, -g.half, g.half, top - 0.18, top, 0.0, 0.07, s.timber)
		WorkshopModels._mark(m, from)
	if r == HALL and side == 1:
		LeatherModels.painted_door(m, f, 0.5, s.shutter, detail)
		HouseModels._plate(m, f, -0.03, 0.03, y, 2.28, 0.0, 0.13, s.timber)
		HouseModels._plate(m, f, 0.97, 1.03, y, 2.28, 0.0, 0.13, s.timber)
		HouseModels._plate(m, f, -0.06, 1.06, 2.18, 2.32, 0.0, 0.13, s.timber)
	elif r == HALL and side == 0:
		HouseModels._window(m, f, 0.75, 1.2, 0.66, 0.74, s, false, detail)
	elif r == WING:
		HouseModels._window(m, f, 0.0 if side != 3 else 0.55, 1.1, 0.6, 0.66, s, false, detail)


## The open side: posts with braces, a short wall at both ends.
static func _front(m: MeshBuilder, s: WorkshopModels.Look, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var z := HALL.end.y
	m.box(Vector3(HALL.position.x, TOP - 0.24, z - 0.22), Vector3(HALL.end.x, TOP, z + 0.03), s.timber)
	for x: float in POSTS:
		m.box(Vector3(x - 0.17, y - 0.02, z - 0.28), Vector3(x + 0.17, y + 0.2, z + 0.06), STONE[0])
		m.box(Vector3(x - 0.11, y + 0.2, z - 0.22), Vector3(x + 0.11, TOP - 0.24, z), s.timber)
		if detail:
			for way: float in [-1.0, 1.0]:
				var to := x + way * 0.6
				if to > HALL.position.x and to < HALL.end.x:
					m.beam(Vector3(x, TOP - 0.85, z - 0.11), Vector3(to, TOP - 0.2, z - 0.11), 0.12, s.timber)
	for r: Vector2 in [Vector2(HALL.position.x, POSTS[0]), Vector2(POSTS[3], HALL.end.x)]:
		m.box(Vector3(r.x, y, z - 0.18), Vector3(r.y, TOP - 0.2, z - 0.04), s.plaster)
		m.box(Vector3(r.x, y, z - 0.2), Vector3(r.y, WorkshopModels.BASE, z + 0.03), STONE[1])
		if detail:
			for i: int in 5:
				var x := r.x + 0.08 + 0.13 * i * (r.y - r.x)
				m.box(Vector3(x, 0.62 + 0.13 * (i * 3 % 5), z - 0.05), Vector3(minf(x + 0.24, r.y), 0.8 + 0.13 * (i * 3 % 5), z - 0.028), s.plaster.lerp(BLUES[i % 3], 0.6))


# --- vats and the yard -----------------------------------------------------------------------------------------

static func _hearths(m: MeshBuilder, detail: bool, count: int) -> void:
	for i: int in count:
		var at := VATS[i] + Vector3(0, BuildingModels.FLOOR_Y, 0)
		var half := VAT_R + 0.1
		if detail:
			for row: int in 3:
				for side: int in 4:
					var f := HouseModels.Face.new(Rect2(at.x - half, at.z - half, half * 2.0, half * 2.0), side)
					var n := 4
					for k: int in n:
						var u0 := lerpf(-half, half, k / float(n)) + (0.1 if row % 2 else 0.0)
						if side == 2 and absf(u0 + 0.2) < 0.28 and row < 2:
							continue
						HouseModels._plate(m, f, u0 + 0.01, minf(u0 + half * 2.0 / n - 0.01, half), at.y + row * 0.1 + 0.005, at.y + row * 0.1 + 0.092, -0.03, 0.02, WorkshopModels._tint(BRICK[(k + row * 2 + side) % 3], 0.95 + 0.04 * (k % 3)))
		m.box(at + Vector3(-half + 0.03, 0, -half + 0.03), at + Vector3(half - 0.03, HEARTH, half - 0.03), WorkshopModels._tint(BRICK[2], 0.8))
		# embers in the opening
		m.box(at + Vector3(-0.26, 0.02, half - 0.05), at + Vector3(0.26, 0.24, half - 0.024), HouseModels.HOLE)
		m.box(at + Vector3(-0.2, 0.02, half - 0.05), at + Vector3(0.2, 0.09, half - 0.01), Color(Color("#ff9a3c"), HouseModels.GLOWS))
		_vat(m, at + Vector3(0, HEARTH, 0), VAT_R, VAT_TOP - HEARTH, LIQUOR[i], detail)


## An open tub with something in it.
static func _vat(m: MeshBuilder, at: Vector3, r: float, high: float, liquor: Color, detail: bool) -> void:
	var n := 14 if detail else 8
	for i: int in n:
		var a := i * TAU / n
		var one := MeshBuilder.new()
		var half := r * tan(PI / n) + 0.004
		one.box(Vector3(-half, 0, r - 0.09), Vector3(half, high + 0.02 * (i % 2), r), WorkshopModels._tint(WorkshopModels.LIGHT if i % 2 else WorkshopModels.WOOD, 1.0 + 0.05 * (i % 3)), true)
		for y: float in [0.13, high - 0.24]:
			one.box(Vector3(-half - 0.003, y, r - 0.02), Vector3(half + 0.003, y + 0.08, r + 0.018), WorkshopModels.IRON)
		if detail and i % 5 == 2:
			# it has boiled over
			one.box(Vector3(-0.06, high - 0.42, r), Vector3(0.05, high + 0.02, r + 0.02), liquor)
		m.append(one, Transform3D(Basis(Vector3.UP, a), at))
	CoopWork._round(m, at + Vector3(0, high - 0.16, 0), r - 0.07, 0.03, liquor)
	if detail:
		CoopWork._round(m, at + Vector3(0.12, high - 0.13, 0.1), r * 0.42, 0.012, liquor.lightened(0.16))


static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	# racks
	for z: float in RAILS:
		for x: float in [RAIL_X.x, RAIL_X.y]:
			m.box(Vector3(x - 0.07, y, z - 0.07), Vector3(x + 0.07, RAIL_Y + 0.14, z + 0.07), WorkshopModels.TIMBER)
			if detail:
				for way: float in [-1.0, 1.0]:
					m.beam(Vector3(x, y + 0.02, z + way * 0.42), Vector3(x, y + 0.5, z), 0.08, WorkshopModels.WOOD)
				m.box(Vector3(x - 0.05, y, z - 0.45), Vector3(x + 0.05, y + 0.07, z + 0.45), WorkshopModels.WOOD, true)
		m.beam(Vector3(RAIL_X.x - 0.16, RAIL_Y, z), Vector3(RAIL_X.y + 0.16, RAIL_Y, z), 0.09, WorkshopModels.WOOD)
	SpiceHouseModels._table(m, TABLE, TABLE_HALF, TABLE_TOP)
	_channel(m, detail)
	# the stool and the mortar, blue inside
	CoopWork._round(m, STOOL + Vector3(0, LeatherModels.STOOL - 0.07, 0), 0.19, 0.07, WorkshopModels.LIGHT)
	for i: int in 3:
		var a := i * TAU / 3.0 + 0.5
		m.beam(STOOL + Vector3(cos(a) * 0.17, y, sin(a) * 0.17), STOOL + Vector3(cos(a) * 0.09, LeatherModels.STOOL - 0.05, sin(a) * 0.09), 0.05, WorkshopModels.WOOD)
	for ring: Array in [[0.0, 0.06, 0.2], [0.06, 0.12, 0.13], [0.12, 0.24, 0.22], [0.24, 0.42, 0.27], [0.42, 0.47, 0.29]]:
		CoopWork._round(m, MORTAR + Vector3(0, y + float(ring[0]), 0), ring[2], float(ring[1]) - float(ring[0]), STONE[2])
	CoopWork._round(m, MORTAR + Vector3(0, y + 0.47, 0), 0.23, 0.006, BLUES[0])
	if not detail:
		return
	for i: int in 2:
		WorkshopModels._barrel(m, Vector3([2.0, 1.95][i], y, [2.55, 3.2][i]), 0.27, [0.78, 0.6][i])
	CoopWork._round(m, Vector3(1.95, y + 0.6, 3.2), 0.18, 0.02, BLUES[1])
	OilMillModels._log_pile(m, Vector3(-5.6, y, 2.05))
	# a pail that somebody has kicked over
	var pail := Vector3(-0.35, y, 5.0)
	m.box(pail + Vector3(-0.14, 0, -0.12), pail + Vector3(0.18, 0.24, 0.12), WorkshopModels.LIGHT)
	m.box(pail + Vector3(0.18, 0.03, -0.09), pail + Vector3(0.186, 0.21, 0.09), BLUES[0])
	m.level(Vector2(pail.x + 0.2, pail.z - 0.2), Vector2(pail.x + 0.75, pail.z + 0.16), y + 0.018, BLUES[1])
	m.level(Vector2(pail.x + 0.5, pail.z - 0.3), Vector2(pail.x + 0.95, pail.z), y + 0.02, BLUES[1])


## A trough of stones with running water, and the pump at its end.
static func _channel(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := CHANNEL
	m.level(r.position + Vector2(0.16, 0.16), r.end - Vector2(0.16, 0.16), y + 0.24, SpiceModels.WATER)
	if detail:
		for i: int in 4:
			m.level(Vector2(r.position.x + 0.2 + 0.12 * (i % 3), r.position.y + 0.3 + i * 0.52), Vector2(r.position.x + 0.5 + 0.1 * (i % 3), r.position.y + 0.38 + i * 0.52), y + 0.246, SpiceModels.WATER_LIGHT)
	for side: int in 4:
		var f := HouseModels.Face.new(r, side)
		var n := maxi(roundi(f.half * 2.0 / 0.42), 1) if detail else 1
		for row: int in 2:
			for i: int in n:
				var u0 := lerpf(-f.half, f.half, i / float(n))
				var u1 := lerpf(-f.half, f.half, (i + 1.0) / n)
				HouseModels._plate(m, f, u0 + 0.008, u1 - 0.008, y + row * 0.19, y + row * 0.19 + 0.18, -0.16, 0.012 * ((i + row) % 2), WorkshopModels._tint(STONE[(i * 2 + row + side) % 3], 0.98))
	var at := Vector3(r.get_center().x, y, r.position.y - 0.14)
	m.box(at + Vector3(-0.1, 0, -0.1), at + Vector3(0.1, 1.25, 0.1), WorkshopModels.WOOD)
	m.box(at + Vector3(-0.13, 1.25, -0.13), at + Vector3(0.13, 1.32, 0.13), WorkshopModels.LIGHT)
	m.beam(at + Vector3(0, 0.9, 0.05), at + Vector3(0, 0.8, 0.46), 0.1, WorkshopModels.LIGHT)
	m.beam(at + Vector3(0, 1.2, -0.02), at + Vector3(0.52, 1.02, -0.02), 0.06, WorkshopModels.LIGHT)


## No snow under the roof, nor on what is warm or runs.
static func _sheltered(m: MeshBuilder) -> void:
	var hall := HALL.grow(-0.02)
	var water := CHANNEL.grow(-0.1)
	for i: int in m.colors.size():
		var v := m.vertices[i]
		var at := Vector2(v.x, v.z)
		if (m.colors[i].a <= 0.0 or m.colors[i].a >= 1.0) and v.y < 2.5 and (hall.has_point(at) or v.y < 0.55 and water.has_point(at) or v.y > 0.7 and at.distance_to(Vector2(MORTAR.x, MORTAR.z)) < 0.235):
			m.colors[i].a = BuildingModels.INSIDE


static func _inside(m: MeshBuilder) -> void:
	var from := m.colors.size()
	var y := BuildingModels.FLOOR_Y
	HouseModels._planks(m, WING.position + Vector2(0.2, 0.2), Vector2(WING.end.x - 0.2, HALL.position.y), y + 0.02)
	WorkshopModels._bench(m, Vector3(-2.6, y, -1.6), Vector3(-0.8, 0.95, -1.0))
	for i: int in 3:
		m.box(Vector3(-2.5 + i * 0.55, 0.95, -1.5), Vector3(-2.05 + i * 0.55, 1.05 + 0.04 * i, -1.12), BLUES[i], true)
	for i: int in 3:
		WorkshopModels._barrel(m, Vector3(1.95 - 0.1 * (i % 2), y, -2.1 + i * 0.72), 0.3, 0.86)
		CoopWork._round(m, Vector3(1.95 - 0.1 * (i % 2), y + 0.86, -2.1 + i * 0.72), 0.2, 0.02, LIQUOR[(i + 1) % 3])
	# tools and skeins on the wall
	m.box(Vector3(-4.2, 1.95, HALL.position.y + 0.22), Vector3(1.0, 2.02, HALL.position.y + 0.28), WorkshopModels.WOOD, true)
	for i: int in 8:
		var x := -4.0 + i * 0.66
		m.box(Vector3(x - 0.09, 1.35 + 0.06 * (i % 3), HALL.position.y + 0.22), Vector3(x + 0.09, 1.93, HALL.position.y + 0.32), [BLUES[i % 3], WorkshopModels.LIGHT, HouseModels.ROPE][i % 3 if i % 4 else 0], true)
	WorkshopModels._mark(m, from)


# --- the roofs ------------------------------------------------------------------------------------------------

static func _chimney(m: MeshBuilder, detail: bool, share: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var top := lerpf(y + 0.3, CHIMNEY_TOP, share)
	var rows := ceili((top - y) / 0.28)
	for i: int in rows:
		var half := 0.42 if y + i * 0.28 < TOP else 0.33
		var at := Vector3(CHIMNEY.x, y + i * 0.28, CHIMNEY.z)
		var high := minf(0.28, top - at.y)
		if not detail:
			m.box(at + Vector3(-half, 0, -half), at + Vector3(half, high, half), STONE[i % 3])
			continue
		var cut := half * (0.3 if i % 2 else -0.2)
		m.box(at + Vector3(-half, 0, -half), at + Vector3(cut, high - 0.015, half), WorkshopModels._tint(STONE[i % 3], 1.0))
		m.box(at + Vector3(cut + 0.015, 0, -half), at + Vector3(half, high - 0.015, half), WorkshopModels._tint(STONE[(i + 1) % 3], 0.97))
	if share >= 1.0:
		var c := Vector3(CHIMNEY.x, CHIMNEY_TOP, CHIMNEY.z)
		m.box(c + Vector3(-0.42, -0.16, -0.42), c + Vector3(0.42, 0.0, 0.42), STONE[2], true)
		m.box(c + Vector3(-0.2, 0, -0.2), c + Vector3(0.2, 0.012, 0.2), HouseModels.HOLE)


static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var out := 0.36
	var half := HALL.size.y * 0.5
	var one := MeshBuilder.new()
	HouseModels._slopes(one, s, half + out, TOP - out * PITCH + 0.06, HALL.size.x * 0.5 + 0.3, 0.0, PITCH, detail, share, HouseModels._dice(57, 5), 0.21)
	m.append(one, GranaryModels._roof_place(HALL, true))
	OilMillModels._gable(m, s, HouseModels.Face.new(HALL, 0), TOP, detail)
	OilMillModels._gable(m, s, HouseModels.Face.new(HALL, 1), TOP, detail)
	# the lower roof behind runs into the slope of the hall
	var low := MeshBuilder.new()
	var wide := WING.size.x * 0.5
	var ridge := WING_TOP + wide * PITCH
	var reach := HALL.position.y + (ridge - TOP) / PITCH + 0.1
	var from := WING.position.y - 0.3
	HouseModels._slopes(low, s, wide + 0.3, WING_TOP - 0.3 * PITCH + 0.06, (reach - from) * 0.5, 0.0, PITCH, detail, share, HouseModels._dice(59, 5), 0.21)
	m.append(low, Transform3D(Basis.IDENTITY, Vector3(WING.get_center().x, 0, (reach + from) * 0.5)))
	OilMillModels._gable(m, s, HouseModels.Face.new(WING, 3), WING_TOP, detail)
	if share < 1.0:
		return
	# the raised ridge with slats, where the steam goes out
	var c := HALL.get_center() + Vector2(0.55, 0)
	var y := TOP + (half + out) * PITCH - 0.75
	var r := Rect2(c.x - 1.7, c.y - 0.62, 3.4, 1.24)
	m.box(Vector3(r.position.x, y - 0.35, r.position.y), Vector3(r.end.x, y + 0.72, r.end.y), Color("#3a2c22", 0.0))
	for side: int in 4:
		var f := HouseModels.Face.new(r, side)
		HouseModels._plate(m, f, -f.half - 0.04, f.half + 0.04, y + 0.62, y + 0.76, -0.02, 0.05, s.timber)
		HouseModels._plate(m, f, -f.half - 0.04, f.half + 0.04, y + 0.06, y + 0.2, -0.02, 0.05, s.timber)
		var n := (9 if side >= 2 else 4) if detail else 3
		for i: int in n + 1:
			var u := lerpf(-f.half, f.half, i / float(n))
			HouseModels._plate(m, f, u - 0.045, u + 0.045, y + 0.2, y + 0.62, 0.0, 0.03, WorkshopModels.LIGHT)
	var cap := MeshBuilder.new()
	HouseModels._slopes(cap, s, 0.95, y + 0.62, 1.95, 0.0, 0.62, detail, 1.0, HouseModels._dice(61, 5), 0.16)
	m.append(cap, GranaryModels._roof_place(r, true))
	for side: int in 2:
		var f := HouseModels.Face.new(r, side)
		m.quad(f.at(-f.half, y + 0.74, 0.02), f.at(f.half, y + 0.74, 0.02), f.at(0, y + 0.74 + f.half * 0.62, 0.02), f.at(0, y + 0.74 + f.half * 0.62, 0.02), f.n, s.timber)
