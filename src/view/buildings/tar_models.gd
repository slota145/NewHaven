class_name TarModels
extends RefCounted
## The tar yard after assets/concepts/buildings/tar_yard_v01.jpg: a clearing with two corners cut off, a big round kiln of clay
## and turf with a gutter to a sunken barrel, a log hut under mossy bark with a crooked chimney and a lean-to for split wood,
## a heap of charcoal behind a wicker screen and a rack for barrels. What is stacked, burns, flows and lies there is drawn by
## CitizensView (TarWork); from afar the kiln is always covered.

const YARD := &"tar_yard"
## The ground in pieces, and which side of each is not an edge (-1 = none).
const PLOTS: Array[Rect2] = [Rect2(-3.4, -5.4, 6.8, 10.8), Rect2(-6.4, -3.4, 3.0, 8.8), Rect2(3.4, -5.4, 3.0, 7.8)]
const HUT := Rect2(-6.15, -3.1, 3.2, 2.9)
const TOP := 2.0
const PITCH := 0.62
const SHED := Rect2(-2.95, -3.0, 1.15, 2.7)
const SHED_HIGH := 1.98
const SHED_LOW := 1.6
const DOOR := -4.3
const SMOKE := Vector3(-3.55, 3.5, -2.35)
## The kiln: its middle, its clay foot with the floor on which wood is stacked, and rings of turf above: [from, to, radius].
const KILN := Vector2(1.9, -1.6)
const KILN_R := 2.2
const FLOOR := 1.1
const TURF: Array[Vector3] = [Vector3(1.1, 1.55, 1.97), Vector3(1.55, 1.95, 1.68), Vector3(1.95, 2.28, 1.28), Vector3(2.28, 2.52, 0.82)]
const TOP_OF_KILN := 2.52
## The gutter, the sunken barrel and the rim of that.
const GUTTER := Vector2(0.55, 2.4)
const POOL := Vector3(1.9, 0.6, 2.75)
const POOL_R := 0.4
const COALS := Vector3(-5.0, 0, 2.0)
const RACK := Rect2(-6.0, 4.2, 3.1, 0.8)
const BLOCK := Vector3(-1.9, 0, 1.35)
const PUDDLE := Vector3(0.75, 0, 4.1)
const CLAY: Array[Color] = [Color("#7a5335", 0.0), Color("#86603d", 0.0), Color("#6e4a30", 0.0)]
const ROPE := Color("#a88a5c", 0.0)
const SOD: Array[Color] = [Color("#6f8a3e", 0.0), Color("#7d9a48", 0.0), Color("#627c38", 0.0), Color("#8a7a45", 0.0)]
const TAR := Color("#1c1716", 0.0)
const COAL := Color("#2a2726", 0.0)
const WICKER := Color("#a98350", 0.0)
const SPRUCE: Array[Color] = [Color("#2f5a3c", 0.0), Color("#386748", 0.0), Color("#2a5036", 0.0)]


static func has(def: BuildingDef) -> bool:
	return def.id == YARD


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.boards = false
	s.logs = true
	s.plaster = WorkshopModels._tint(WorkshopModels.WOOD, 0.8)
	s.timber = WorkshopModels.TIMBER
	s.roof = [Color("#6d6a3c", 0.0), Color("#5c4a33", 0.0), Color("#73803f", 0.0), Color("#655238", 0.0)]
	s.shutter = Color("#4b6a5a", 0.0) if which == 0 else Color("#7a5a34", 0.0)


static func chimney_top() -> Vector3:
	return SMOKE


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	for side: int in 4:
		_walls(m, s, side, detail)
	_shed(m, s, detail, 1.0)
	_kiln(m, detail, 1.0)
	if not detail:
		turf(m, TURF.size(), false)
	_yard(m, detail)
	_roofs(m, s, detail, 1.0)


static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_shed(base, s, true, 1.0)
	_kiln(base, true, 1.0)
	_yard(base, true)
	_inside(base)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_roofs(roof, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


## The hut first, then the kiln ring by ring.
static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	_ground(m, b, true, false)
	if progress < 0.12:
		var plot := MeshBuilder.new()
		HouseModels._plot(plot, HUT)
		m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	var up := clampf(progress / 0.5, 0.25, 1.0)
	for i: int in 4:
		_walls(m, s, i, true, up)
	if progress >= 0.35:
		_kiln(m, true, clampf((progress - 0.25) / 0.45, 0.0, 1.0))
		_tripod(m, progress)
	if progress >= 0.5:
		_roofs(m, s, true, clampf((progress - 0.35) / 0.5, 0.3, 0.9))
	if progress >= 0.6:
		_shed(m, s, true, clampf((progress - 0.5) / 0.35, 0.3, 1.0))
	if progress >= 0.75:
		turf(m, clampi(floori((progress - 0.7) / 0.07), 0, TURF.size()))


## Three poles over the kiln, on which its stones and clay are lifted while it is built.
static func _tripod(m: MeshBuilder, progress: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var top := Vector3(KILN.x, 4.4, KILN.y)
	for i: int in 3:
		var a := i * TAU / 3.0 + 0.5
		m.beam(Vector3(KILN.x + cos(a) * 1.7, y, KILN.y + sin(a) * 1.7), top + Vector3(-cos(a), 0, -sin(a)) * 0.12, 0.1, WorkshopModels.PALE)
	m.box(top + Vector3(-0.13, -0.32, -0.13), top + Vector3(0.13, -0.14, 0.13), ROPE)
	var low := lerpf(1.5, 2.9, fposmod(progress * 7.0, 1.0))
	m.box(Vector3(top.x - 0.02, low, top.z - 0.02), Vector3(top.x + 0.02, 4.1, top.z + 0.02), ROPE)
	m.box(Vector3(top.x - 0.22, low - 0.3, top.z - 0.18), Vector3(top.x + 0.22, low, top.z + 0.18), HouseModels.STONES[1])


# --- pieces -------------------------------------------------------------------------------------------------

## worked: with the soot and the spilled tar of many days.
static func _ground(m: MeshBuilder, b: Building, detail: bool, worked := true) -> void:
	var y := BuildingModels.FLOOR_Y
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	for r: Rect2 in PLOTS:
		if not detail:
			m.box(Vector3(r.position.x, drop, r.position.y), Vector3(r.end.x, y - 0.02, r.end.y), HouseModels.STONES[0])
		m.level(r.position, r.end, y, HouseModels.EARTH)
	if not detail:
		return
	var rng := HouseModels._dice(13, 21)
	# only the edges that are really edges
	for edge: Array in [[PLOTS[0], 2], [PLOTS[0], 3], [PLOTS[1], 1], [PLOTS[1], 2], [PLOTS[1], 3], [PLOTS[2], 0], [PLOTS[2], 2], [PLOTS[2], 3],
			[Rect2(-3.4, -5.4, 1.0, 2.0), 1], [Rect2(2.4, 2.4, 1.0, 3.0), 0]]:
		var f := HouseModels.Face.new(edge[0] as Rect2, int(edge[1]))
		HouseModels._stones(m, f, f.half, drop, y, 0.0, 0.3, rng)
		for i: int in roundi(f.half * 1.6):
			var u := lerpf(-f.half, f.half - 0.3, rng.randf())
			HouseModels._plate(m, f, u, u + rng.randf_range(0.12, 0.3), y, y + rng.randf_range(0.04, 0.14), -0.16, 0.0, WorkshopModels._tint(WorkshopModels.GRASS, rng.randf_range(0.85, 1.05)))
	# moss and grass at the rim, the trampled ring in the middle stays bare
	for g: Rect2 in [Rect2(-3.3, -5.3, 6.6, 1.1), Rect2(3.4, -5.3, 2.9, 1.7), Rect2(4.6, -3.6, 1.7, 5.9), Rect2(3.5, 1.4, 1.1, 0.9), Rect2(-6.3, -3.3, 3.2, 0.25), Rect2(-6.3, 3.3, 0.8, 0.8), Rect2(-6.3, 5.05, 4.4, 0.28), Rect2(2.3, 4.4, 1.0, 0.9)]:
		m.level(g.position, g.end, y + 0.006, WorkshopModels._tint(WorkshopModels.GRASS, rng.randf_range(0.9, 1.04)))
	if not worked:
		return
	# soot around the kiln, and tar that was spilled
	for i: int in 14:
		var a := i * 0.46 + 0.4
		var at := KILN + Vector2(cos(a), sin(a)) * rng.randf_range(2.3, 2.75)
		m.level(at, at + Vector2(rng.randf_range(0.2, 0.5), rng.randf_range(0.15, 0.4)), y + 0.009 + 0.001 * (i % 3), WorkshopModels._tint(HouseModels.EARTH, rng.randf_range(0.55, 0.75)))
	for p: Array in [[0.0, 0.0, 0.48, 0.3], [0.1, 0.05, 0.3, 0.42], [-0.32, -0.12, 0.2, 0.14]]:
		m.level(Vector2(PUDDLE.x + float(p[0]) - float(p[2]), PUDDLE.z + float(p[1]) - float(p[3])), Vector2(PUDDLE.x + float(p[0]) + float(p[2]), PUDDLE.z + float(p[1]) + float(p[3])), y + 0.014, TAR)
	for i: int in 5:
		var at := Vector2(1.35 + 0.12 * i, 3.25 + 0.09 * (i * 3 % 4))
		m.level(at, at + Vector2(0.1, 0.08) * (1.0 + 0.4 * (i % 2)), y + 0.012, TAR)


static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, up := 1.0) -> void:
	var y := BuildingModels.FLOOR_Y
	var f := HouseModels.Face.new(HUT, side)
	var top := lerpf(y + 0.3, TOP, up)
	var a := f.at(-f.half, y, -BuildingModels.WALL)
	var b := f.at(f.half, top, 0.0)
	m.box(a.min(b), a.max(b), s.plaster)
	HouseModels._logs(m, f, top, detail)
	if detail:
		HouseModels._stones(m, f, f.half, y, WorkshopModels.BASE, 0.1, 0.2, HouseModels._dice(side, 15))
	if up < 1.0:
		return
	if side == 2:
		var u := DOOR - HUT.get_center().x
		HouseModels._plate(m, f, u - 0.52, u + 0.52, y, 1.78, 0.0, 0.11, s.timber)
		HouseModels._plate(m, f, u - 0.42, u + 0.42, y + 0.02, 1.68, 0.0, 0.13, WorkshopModels.LIGHT)
		if detail:
			for h: float in [0.65, 1.35]:
				HouseModels._plate(m, f, u - 0.4, u + 0.2, h, h + 0.07, 0.0, 0.15, WorkshopModels.IRON)
	elif side == 1:
		HouseModels._window(m, f, 0.0, 1.0, 0.55, 0.55, s, false, detail)


static func _inside(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	# a bunk with a blanket, a small stove, a shelf with a loaf and a lantern
	m.box(Vector3(-5.9, y, -2.85), Vector3(-4.1, y + 0.35, -2.1), WorkshopModels.LIGHT)
	m.box(Vector3(-5.35, y + 0.35, -2.87), Vector3(-4.08, y + 0.46, -2.08), Color("#8a4a35", 0.0))
	m.box(Vector3(-5.85, y + 0.35, -2.75), Vector3(-5.4, y + 0.5, -2.2), Color("#e8dcc0", 0.0))
	m.box(Vector3(-3.85, y, -2.75), Vector3(-3.2, y + 0.8, -2.05), HouseModels.STONES[1])
	m.box(Vector3(-3.7, y + 0.15, -2.06), Vector3(-3.35, y + 0.5, -2.03), HouseModels.HOLE)
	WorkshopModels._bench(m, Vector3(-5.9, y, -1.3), Vector3(-5.2, y + 0.75, -0.5))


## The lean-to beside the hut.
static func _shed(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	for z: float in [SHED.position.y + 0.1, SHED.get_center().y, SHED.end.y - 0.1]:
		m.box(Vector3(SHED.end.x - 0.14, y, z - 0.07), Vector3(SHED.end.x, lerpf(y, SHED_LOW, up), z + 0.07), WorkshopModels.WOOD)
	if up < 0.7:
		return
	AnnexModels.lean_roof(m, SHED, SHED_HIGH, SHED_LOW, s.roof, detail, up, 5)
	if not detail:
		m.box(Vector3(SHED.position.x, y, SHED.position.y + 0.15), Vector3(SHED.end.x - 0.2, 1.1, SHED.end.y - 0.15), WorkshopModels.PLANK)
		return
	# split wood that always lies there, on both sides of the place for what is brought
	for z: float in [SHED.position.y + 0.42, SHED.end.y - 0.45]:
		for row: int in 4:
			for i: int in 3:
				var at := Vector3(SHED.position.x + 0.55, y + 0.02 + row * 0.2, z + (i - 1) * 0.2)
				m.box(at + Vector3(-0.42, 0, -0.09), at + Vector3(0.42, 0.18, 0.09), WorkshopModels._tint(WorkshopModels.PLANK, 0.84 + 0.07 * ((i * 2 + row) % 4)), true)


## The foot of the kiln with its fire holes, its mouth and the gutter. up: how much of it stands.
static func _kiln(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var at := Vector3(KILN.x, 0, KILN.y)
	var rings: Array[Vector3] = [Vector3(y, 0.55, KILN_R + 0.1), Vector3(0.55, 0.85, KILN_R), Vector3(0.85, FLOOR, KILN_R - 0.09)]
	for i: int in rings.size():
		if i >= rings.size() * up:
			return
		BreweryModels._ring(m, at, rings[i].x, rings[i].y, rings[i].z, CLAY[i % 3])
		if not detail:
			continue
		for k: int in 8:
			var one := MeshBuilder.new()
			var wide := rings[i].z * tan(PI / 8.0)
			var u := -wide + 0.1 + 0.25 * ((k * 3 + i) % 4)
			one.box(Vector3(u, rings[i].x + 0.04, rings[i].z - 0.02), Vector3(u + 0.6, rings[i].y - 0.04, rings[i].z + 0.03), SOD[(k + i) % 3] if i == 2 and k % 2 else CLAY[(k + i + 1) % 3])
			if i == 1 and k != 0:
				one.box(Vector3(-0.1, 0.62, rings[i].z - 0.02), Vector3(0.1, 0.8, rings[i].z + 0.04), HouseModels.HOLE)
			m.append(one, Transform3D(Basis(Vector3.UP, k * PI / 4.0), at))
	if up < 1.0:
		return
	# the mouth, framed with stones, and the gutter to the barrel in the ground
	var f := HouseModels.Face.new(Rect2(KILN.x - 1.0, KILN.y - 1.0, 2.0, KILN_R + 1.08), 2)
	HouseModels._plate(m, f, -0.24, 0.24, y, 0.78, -0.1, 0.05, HouseModels.HOLE)
	for stone: Array in [[-0.42, -0.24, 0.25, 0.8], [0.24, 0.42, 0.25, 0.8], [-0.36, 0.36, 0.78, 0.98]]:
		HouseModels._plate(m, f, stone[0], stone[1], stone[2], stone[3], -0.1, 0.12, HouseModels.STONES[1])
	if detail:
		for s: float in [-1.0, 1.0]:
			m.beam(Vector3(KILN.x + s * 0.13, 0.62, GUTTER.x), Vector3(KILN.x + s * 0.13, 0.55, GUTTER.y), 0.07, WorkshopModels.WOOD)
		m.beam(Vector3(KILN.x, 0.55, GUTTER.x), Vector3(KILN.x, 0.48, GUTTER.y), 0.22, WorkshopModels._tint(WorkshopModels.WOOD, 0.7))
		m.box(Vector3(KILN.x - 0.2, y, 1.5), Vector3(KILN.x + 0.2, 0.42, 1.62), WorkshopModels.LIGHT)
	var pool := Vector3(POOL.x, 0, POOL.z)
	BreweryModels._ring(m, pool, y, POOL.y - 0.1, POOL_R, WorkshopModels.WOOD, detail)
	for k: int in 8 if detail else 0:
		var one := MeshBuilder.new()
		one.box(Vector3(-0.17, y, POOL_R - 0.05), Vector3(0.17, POOL.y, POOL_R + 0.02), WorkshopModels._tint(WorkshopModels.LIGHT, 0.75 + 0.1 * (k % 2)))
		m.append(one, Transform3D(Basis(Vector3.UP, k * PI / 4.0), pool))


## Rings of turf on the kiln, from below.
static func turf(m: MeshBuilder, n: int, detail := true) -> void:
	for i: int in n:
		sods(m, i, detail)


static func sods(m: MeshBuilder, i: int, detail := true) -> void:
	var ring := TURF[i]
	var at := Vector3(KILN.x, 0, KILN.y)
	BreweryModels._ring(m, at, ring.x, ring.y, ring.z, SOD[i % 3])
	for k: int in 8 if detail else 0:
		var one := MeshBuilder.new()
		var wide := ring.z * tan(PI / 8.0)
		var u := -wide * (0.9 - 0.4 * (k % 2))
		one.box(Vector3(u, ring.x + 0.05, ring.z - 0.02), Vector3(u + wide, ring.y - 0.06, ring.z + 0.035), SOD[(i + k * 3 + 1) % 4])
		m.append(one, Transform3D(Basis(Vector3.UP, k * PI / 4.0), at))
	if i == TURF.size() - 1:
		m.level(KILN - Vector2(0.28, 0.28), KILN + Vector2(0.28, 0.28), ring.y + 0.008, HouseModels.HOLE)


static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	# charcoal behind a screen of wicker
	WorkshopModels._heap(m, COALS + Vector3(0, y, 0), 0.95, 0.8, COAL)
	for i: int in 3:
		var from := Vector3(COALS.x - 1.15 + 0.02 * i, y, COALS.z + 1.0 - i * 0.95)
		var to := Vector3(COALS.x - 1.15 + (0.02 if i < 2 else 1.0), y, COALS.z + 0.05 - i * 0.95 + (0.0 if i < 2 else 0.6))
		m.box(Vector3(minf(from.x, to.x) - 0.03, y, minf(from.z, to.z)), Vector3(maxf(from.x, to.x) + 0.03, 1.35, maxf(from.z, to.z)) if i < 2 else Vector3(to.x, 1.35, minf(from.z, to.z) + 0.06), WICKER)
		if detail:
			for k: int in 4:
				var q := from.lerp(to if i < 2 else Vector3(to.x, y, from.z - 0.35), k / 3.0)
				if i == 2:
					q.z = minf(from.z, to.z) + 0.03
				m.box(q + Vector3(-0.05, 0, -0.05), q + Vector3(0.05, 1.25, 0.05), WorkshopModels.WOOD)
	# the rack for barrels: two logs with boards across
	for z: float in [RACK.position.y + 0.1, RACK.end.y - 0.25]:
		m.box(Vector3(RACK.position.x, y, z), Vector3(RACK.end.x, y + 0.14, z + 0.15), WorkshopModels.WOOD)
	# spruces look over the shoulder of the kiln
	_spruce(m, Vector3(5.55, y, -4.45), 3.6, detail)
	_spruce(m, Vector3(5.6, y, 1.5), 2.3, detail)
	_spruce(m, Vector3(-2.6, y, -4.6), 3.1, detail)
	if not detail:
		return
	WorkshopModels._stump(m, BLOCK + Vector3(0, y, 0), 0.26, 0.38)
	var rng := HouseModels._dice(4, 9)
	for i: int in 12:
		var at := BLOCK + Vector3(rng.randf_range(-0.8, 0.8), y, rng.randf_range(-0.3, 0.7))
		m.box(at, at + Vector3(rng.randf_range(0.05, 0.14), 0.025, rng.randf_range(0.04, 0.09)), WorkshopModels.PLANK)
	# a ladder against the kiln
	for s: float in [-0.2, 0.2]:
		m.beam(Vector3(4.75, y, -1.5 + s), Vector3(3.45, 2.35, -1.55 + s), 0.08, WorkshopModels.LIGHT)
	for i: int in 6:
		var q := Vector3(4.75, y, -1.5).lerp(Vector3(3.45, 2.35, -1.55), (i + 0.7) / 6.5)
		m.beam(q + Vector3(0, 0, -0.2), q + Vector3(0, 0, 0.2), 0.06, WorkshopModels.PLANK)
	# a bench by the hut with a mug and a hat, a basket of charcoal, a bucket with the long brush
	WorkshopModels._bench(m, Vector3(-3.7, y, 0.0), Vector3(-3.0, y + 0.42, 0.45))
	WorkshopModels._basket(m, Vector3(-3.75, y, 2.5), 0.28, COAL)
	TarWork.bucket(m, Vector3(-3.35, y, 3.55))
	m.beam(Vector3(-3.3, y + 0.15, 3.55), Vector3(-3.75, y + 1.45, 3.75), 0.045, WorkshopModels.PALE)
	# sods cut and ready
	for i: int in 6:
		@warning_ignore("integer_division")
		var at := Vector3(-0.85 + 0.42 * (i % 2), y + 0.12 * (i / 2), 1.5)
		m.box(at + Vector3(-0.19, 0, -0.16), at + Vector3(0.19, 0.07, 0.16), CLAY[i % 3])
		m.box(at + Vector3(-0.19, 0.07, -0.16), at + Vector3(0.19, 0.12, 0.16), SOD[i % 3])


static func _spruce(m: MeshBuilder, at: Vector3, high: float, detail: bool) -> void:
	m.box(at + Vector3(-0.1, 0, -0.1), at + Vector3(0.1, high * 0.3, 0.1), WorkshopModels.BARK)
	var n := 6 if detail else 3
	for i: int in n:
		var r := lerpf(0.82, 0.14, float(i) / (n - 1))
		var y0 := high * lerpf(0.16, 0.88, float(i) / (n - 1))
		var high_ := high * (0.17 if detail else 0.36)
		m.box(at + Vector3(-r, y0, -r * 0.72), at + Vector3(r, minf(y0 + high_, high * 1.05), r * 0.72), SPRUCE[i % 3], true)
		if detail:
			m.box(at + Vector3(-r * 0.72, y0 + 0.01, -r), at + Vector3(r * 0.72, y0 + high_ - 0.01, r), SPRUCE[(i + 1) % 3], true)


static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	var half := HUT.size.y * 0.5
	var out := 0.26
	HouseModels._slopes(one, s, half + out, TOP - out * PITCH + 0.06, HUT.size.x * 0.5 + 0.22, 0.0, PITCH, detail, share, HouseModels._dice(7, 5), 0.2)
	m.append(one, GranaryModels._roof_place(HUT, true))
	for side: int in [0, 1]:
		var f := HouseModels.Face.new(HUT, side)
		var n := 5 if detail else 2
		for i: int in n:
			var high := f.half * PITCH * (i + 1.0) / n
			var wide := f.half * (1.0 - float(i) / n)
			HouseModels._plate(m, f, -wide, wide, TOP + high - f.half * PITCH / n, TOP + high, -0.12, 0.03, WorkshopModels._tint(WorkshopModels.WOOD, 0.9 + 0.08 * (i % 2)))
	if share < 0.9:
		return
	# a chimney that has seen better days: every part leans another way
	for part: Array in [[2.0, 2.75, 0.0, 0.0, 0.26], [2.75, 3.05, 0.07, -0.02, 0.24], [3.05, 3.32, -0.02, 0.05, 0.23], [3.32, 3.45, 0.06, 0.02, 0.29]]:
		var c := Vector3(SMOKE.x + float(part[2]), 0, SMOKE.z + float(part[3]))
		var r: float = part[4]
		m.box(c + Vector3(-r, float(part[0]), -r), c + Vector3(r, float(part[1]), r), HouseModels.STONES[roundi(float(part[0]) * 4.0) % 4])
	m.level(Vector2(SMOKE.x - 0.1, SMOKE.z - 0.14), Vector2(SMOKE.x + 0.22, SMOKE.z + 0.18), 3.456, HouseModels.HOLE)
