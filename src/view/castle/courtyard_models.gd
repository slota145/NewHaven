class_name CourtyardModels
extends RefCounted
## What stands in the courtyard of a castle, or between the houses: the well, the long table with its kettle, the campfire and
## the training yard. What moves there (ropes, flames, the kettle, dummies) is drawn by GarrisonView.

const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const TIMBER := HouseModels.TIMBER
const IRON := HouseModels.IRON
const SAND: Array[Color] = [Color("#d9c08c", 0.0), Color("#d2b882", 0.0), Color("#dfc896", 0.0)]
## Top of the paving or sand.
const TOP := 0.06
## The well: inside of the ring, its rim, and the roller with the crank at its right end.
const WELL_R := 0.72
const RIM := 0.86
const ROLLER := 1.72
## The long table, its benches (seats) and the kettle.
const TABLE := Rect2(-3.0, -0.42, 4.1, 0.84)
const TABLE_Y := 0.78
const SEAT := 0.45
const BENCHES := 0.95
const KETTLE := Vector3(2.45, 0.62, 0.0)
## Logs around the fire, so far from it.
const LOG_R := 1.5
const LOG_Y := 0.36
## The training yard.
const DUMMIES: Array[Vector3] = [Vector3(-3.5, TOP, -2.75), Vector3(-1.6, TOP, -2.75)]
const TARGETS: Array[Vector3] = [Vector3(4.2, TOP, 1.25), Vector3(4.2, TOP, 2.85)]
const TARGET_HIGH := 1.05
const RING := Vector3(2.6, TOP, -1.9)
const RING_R := 1.75
## Where archers make their arrows, behind those who shoot.
const FLETCHER := Vector3(-4.3, TOP, 2.05)
const STONE_AT := Vector3(-4.2, TOP, -0.35)

static var _kept: Dictionary[String, ArrayMesh] = {}


static func has(def: BuildingDef) -> bool:
	return def.id in [Garrison.WELL, Garrison.TABLE, Garrison.YARD, Garrison.FIRE]


static func finished(def: BuildingDef, b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var key := "%s %d %s %.1f" % [def.id, b.base_height - b.ground_low, detail, alpha]
	if not _kept.has(key):
		var m := MeshBuilder.new()
		_make(m, def, b, detail, 1.0)
		if alpha >= 0.0:
			for i: int in m.colors.size():
				m.colors[i].a = alpha
		if _kept.size() > 40:
			_kept.clear()
		_kept[key] = m.build()
	return _kept[key]


static func site(def: BuildingDef, b: Building, progress: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	_make(m, def, b, true, clampf(progress, 0.05, 0.95))
	var half := Vector2(def.footprint) * 0.5
	for i: int in 3:
		m.beam(Vector3(-half.x + 0.4, TOP + 0.08 + i * 0.13, half.y - 0.3 - i * 0.06), Vector3(-half.x + 1.9, TOP + 0.08 + i * 0.13, half.y - 0.3 - i * 0.06), 0.14, LIGHT)
	return m.build()


static func parts(def: BuildingDef, b: Building) -> Dictionary:
	var m := MeshBuilder.new()
	_make(m, def, b, true, 1.0)
	var walls: Array[ArrayMesh] = []
	return {"base": m.build(), "walls": walls, "roof": MeshBuilder.new().build()}


static func _make(m: MeshBuilder, def: BuildingDef, b: Building, detail: bool, done: float) -> void:
	var low := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.1
	match def.id:
		Garrison.WELL:
			_round_floor(m, 1.48, low, detail, false)
			_well(m, detail, done)
		Garrison.TABLE:
			_paved(m, Vector2(def.footprint) * 0.5, low, detail)
			_table(m, detail, done)
		Garrison.FIRE:
			_round_floor(m, 2.45, low, detail, true)
			_fire(m, detail, done)
		_:
			_yard_floor(m, Vector2(def.footprint) * 0.5, low, detail)
			_yard(m, detail, done)


static func _stone(i: int, row: int) -> Color:
	var c := WallsView.STONE[floori(YardParts.dice(i, row) * 4.99)]
	return Color(c.r, c.g, c.b, 0.0)


## Flat stones (or trodden earth) in a round with a ragged edge.
static func _round_floor(m: MeshBuilder, radius: float, low: float, detail: bool, earth: bool) -> void:
	var step := 0.5 if detail else 1.0
	var n := ceili(radius / step)
	for i: int in range(-n, n):
		for k: int in range(-n, n):
			var mid := Vector2(i + 0.5, k + 0.5) * step
			if mid.length() > radius - 0.12 * YardParts.dice(i, k):
				continue
			var c := WallsView.PAVING[floori(YardParts.dice(i * 7, k) * 2.99)]
			if earth and mid.length() < radius - 0.6:
				c = YardParts.tint(HouseModels.EARTH, 0.95 + 0.12 * YardParts.dice(k, i))
			m.box(Vector3(mid.x - step * 0.48, low, mid.y - step * 0.48), Vector3(mid.x + step * 0.48, TOP - 0.02 * YardParts.dice(i, k + 4), mid.y + step * 0.48), Color(c.r, c.g, c.b, 0.0))


static func _paved(m: MeshBuilder, half: Vector2, low: float, detail: bool) -> void:
	half -= Vector2(0.15, 0.15)
	m.box(Vector3(-half.x, low, -half.y), Vector3(half.x, TOP - 0.03, half.y), Color(WallsView.JOINT, 0.0))
	var step := 0.68 if detail else 1.9
	var nx := ceili(half.x * 2.0 / step)
	var nz := ceili(half.y * 2.0 / step)
	for i: int in nx:
		for k: int in nz:
			var c := WallsView.PAVING[floori(YardParts.dice(i * 5, k) * 2.99)]
			m.level(Vector2(-half.x + i * half.x * 2.0 / nx + 0.02, -half.y + k * half.y * 2.0 / nz + 0.02), Vector2(-half.x + (i + 1) * half.x * 2.0 / nx - 0.02, -half.y + (k + 1) * half.y * 2.0 / nz - 0.02), TOP, Color(c.r, c.g, c.b, 0.0))


static func _well(m: MeshBuilder, detail: bool, done: float) -> void:
	var n := 12
	var rows := maxi(1, roundi(4 * minf(done * 1.6, 1.0)))
	for i: int in n:
		var out := Vector2.from_angle((i + 0.5) * TAU / n)
		var basis := Basis(Vector3.UP, atan2(out.x, out.y))
		for k: int in rows:
			var one := MeshBuilder.new()
			var w := 0.27
			one.box(Vector3(-w, TOP + k * 0.2, -0.13), Vector3(w, TOP + (k + 1) * 0.2 - 0.01, 0.13 + 0.03 * YardParts.dice(i, k)), _stone(i, k))
			if k == 3 and rows == 4:
				one.box(Vector3(-w - 0.02, TOP + 0.8, -0.16), Vector3(w + 0.02, RIM + 0.02, 0.2), Color(WallsView.COPING, 0.0))
			m.append(one, Transform3D(basis, Vector3(out.x, 0, out.y) * (WELL_R + 0.13)))
	m.box(Vector3(-0.66, TOP, -0.66), Vector3(0.66, TOP + 0.22, 0.66), Color("#274a5c", 0.0))
	if done < 0.6:
		return
	for s: int in [-1, 1]:
		m.beam(Vector3(s * 1.0, TOP, 0), Vector3(s * 1.0, 2.05, 0), 0.15, TIMBER)
		if detail:
			m.beam(Vector3(s * 1.0, 1.55, 0), Vector3(s * 1.0, 2.02, 0.5), 0.09, WOOD)
			m.beam(Vector3(s * 1.0, 1.55, 0), Vector3(s * 1.0, 2.02, -0.5), 0.09, WOOD)
	if done < 0.85:
		return
	m.beam(Vector3(-1.15, 2.62, 0), Vector3(1.15, 2.62, 0), 0.12, TIMBER)
	var rows_ := 4 if detail else 1
	for s: int in [-1, 1]:
		for k: int in rows_:
			var a := 1.0 - float(k) / rows_
			var b := 1.0 - (k + 1.0) / rows_
			for t: int in (4 if detail else 1):
				var x0 := -1.25 + 2.5 * t / (4.0 if detail else 1.0)
				var x1 := -1.25 + 2.5 * (t + 1.0) / (4.0 if detail else 1.0)
				var c := TowerModels.SLATE[floori(YardParts.dice(t + k * 4, s + 3) * 3.99)]
				m.quad(Vector3(x0, lerpf(2.68, 1.98, a) + 0.04, s * 0.85 * a), Vector3(x1, lerpf(2.68, 1.98, a) + 0.04, s * 0.85 * a), Vector3(x1, lerpf(2.68, 1.98, b), s * 0.85 * b), Vector3(x0, lerpf(2.68, 1.98, b), s * 0.85 * b), Vector3(0, 0.77, s * 0.64), Color(c.r, c.g, c.b, 0.0))
				m.quad(Vector3(x0, lerpf(2.68, 1.98, a) - 0.03, s * 0.85 * a), Vector3(x1, lerpf(2.68, 1.98, a) - 0.03, s * 0.85 * a), Vector3(x1, lerpf(2.68, 1.98, a) + 0.04, s * 0.85 * a), Vector3(x0, lerpf(2.68, 1.98, a) + 0.04, s * 0.85 * a), Vector3(0, 0, s), Color(c.r, c.g, c.b, 0.0).darkened(0.25))
		m.quad(Vector3(-1.2, 1.97, s * 0.84), Vector3(1.2, 1.97, s * 0.84), Vector3(1.2, 2.66, 0), Vector3(-1.2, 2.66, 0), Vector3(0, -0.77, -s * 0.64), YardParts.tint(WOOD, 0.85))
	if detail:
		PortMeshes._bucket(m, Vector3(-0.95, TOP, 1.1))


static func _table(m: MeshBuilder, detail: bool, done: float) -> void:
	var t := TABLE
	for side: int in [-1, 1]:
		var z := side * BENCHES
		m.box(Vector3(t.position.x + 0.05, SEAT - 0.08, z - 0.17), Vector3(t.end.x - 0.05, SEAT, z + 0.17), LIGHT, true)
		for x: float in [t.position.x + 0.3, t.get_center().x, t.end.x - 0.42]:
			m.box(Vector3(x, TOP, z - 0.13), Vector3(x + 0.12, SEAT - 0.08, z + 0.13), WOOD)
	if done < 0.5:
		return
	for i: int in 3:
		m.box(Vector3(t.position.x, TABLE_Y - 0.09, t.position.y + i * 0.28 + 0.005), Vector3(t.end.x, TABLE_Y, t.position.y + (i + 1) * 0.28 - 0.005), YardParts.tint(LIGHT, [1.0, 0.93, 1.05][i]), true)
	for x: float in [t.position.x + 0.45, t.end.x - 0.6]:
		m.box(Vector3(x, TOP, -0.34), Vector3(x + 0.14, TABLE_Y - 0.09, -0.2), WOOD)
		m.box(Vector3(x, TOP, 0.2), Vector3(x + 0.14, TABLE_Y - 0.09, 0.34), WOOD)
	if done < 0.8:
		return
	# the hearth with a tripod; the kettle hangs there when GarrisonView draws it
	for i: int in 8:
		var a := i * TAU / 8.0
		var p := Vector3(KETTLE.x + cos(a) * 0.52, TOP, KETTLE.z + sin(a) * 0.52)
		m.box(p + Vector3(-0.13, 0, -0.13), p + Vector3(0.13, 0.17, 0.13), _stone(i, 3))
	for i: int in 3:
		var a := i * TAU / 3.0 + 0.5
		m.beam(Vector3(KETTLE.x + cos(a) * 0.68, TOP, KETTLE.z + sin(a) * 0.68), Vector3(KETTLE.x, 1.75, KETTLE.z), 0.07, TIMBER)
	m.beam(Vector3(KETTLE.x - 0.3, TOP + 0.08, 0.1), Vector3(KETTLE.x + 0.3, TOP + 0.08, -0.1), 0.1, WOOD)
	m.beam(Vector3(KETTLE.x - 0.1, TOP + 0.14, -0.3), Vector3(KETTLE.x + 0.1, TOP + 0.14, 0.3), 0.1, WOOD)
	if not detail:
		return
	# a pile of bowls, a loaf with a knife, a jug, and a mug somebody left
	for i: int in 3:
		m.box(Vector3(0.68, TABLE_Y + i * 0.05, -0.33), Vector3(0.9, TABLE_Y + i * 0.05 + 0.045, -0.11), YardParts.tint(WOOD, 1.05 + 0.08 * (i % 2)))
	m.box(Vector3(-1.2, TABLE_Y, -0.08), Vector3(-0.78, TABLE_Y + 0.13, 0.1), Color("#b9793a", 0.0))
	m.box(Vector3(-1.1, TABLE_Y + 0.13, -0.05), Vector3(-0.88, TABLE_Y + 0.16, 0.07), Color("#d9a55c", 0.0))
	m.box(Vector3(0.1, TABLE_Y, -0.1), Vector3(0.3, TABLE_Y + 0.28, 0.1), Color("#8fa9b5", 0.0))
	PortMeshes._barrel(m, Vector3(2.9, TOP, -1.35))
	PortMeshes._bucket(m, Vector3(2.2, TOP, -1.35))
	PortMeshes._sacks(m, Vector3(1.55, TOP, -1.45))


static func _fire(m: MeshBuilder, detail: bool, done: float) -> void:
	for i: int in 10:
		var a := i * TAU / 10.0
		var p := Vector3(cos(a), 0, sin(a)) * 0.62
		m.box(p + Vector3(-0.15, TOP - 0.03, -0.15), p + Vector3(0.15, TOP + 0.16 + 0.06 * YardParts.dice(i, 1), 0.15), _stone(i, 7))
	m.box(Vector3(-0.42, TOP - 0.02, -0.42), Vector3(0.42, TOP + 0.02, 0.42), Color("#3a3532", 0.0))
	if done > 0.3:
		for i: int in 4:
			var a := i * TAU / 4.0 + 0.4
			m.beam(Vector3(cos(a) * 0.42, TOP + 0.05, sin(a) * 0.42), Vector3(cos(a) * 0.06, TOP + 0.5, sin(a) * 0.06), 0.11, YardParts.tint(WOOD, 0.8))
	for i: int in 4:
		if done < 0.4 + i * 0.12:
			break
		# split logs to sit on, with their bark below
		var one := MeshBuilder.new()
		var long := 0.78
		one.box(Vector3(-long, TOP, -0.17), Vector3(long, LOG_Y - 0.05, 0.17), YardParts.tint(WOOD, 0.82))
		one.box(Vector3(-long + 0.01, LOG_Y - 0.05, -0.15), Vector3(long - 0.01, LOG_Y, 0.15), Color("#c79a66", 0.0))
		if detail:
			for s: int in [-1, 1]:
				one.box(Vector3(minf(s * long, s * (long + 0.01)), TOP + 0.03, -0.13), Vector3(maxf(s * long, s * (long + 0.01)), LOG_Y - 0.06, 0.13), Color("#d3a873", 0.0))
		m.append(one, Transform3D(Basis(Vector3.UP, i * PI * 0.5 + PI * 0.25), log_at(i)))
	if detail and done > 0.9:
		for i: int in 5:
			m.beam(Vector3(-0.35 + (i % 3) * 0.16 - 0.2, TOP + 0.08 + floorf(i / 3.0) * 0.14, -2.2), Vector3(-0.35 + (i % 3) * 0.16 - 0.2, TOP + 0.08 + floorf(i / 3.0) * 0.14, -1.75), 0.14, WOOD)


static func log_at(i: int) -> Vector3:
	var a := i * PI * 0.5 + PI * 0.25
	return Vector3(sin(a), 0, cos(a)) * LOG_R


static func _yard_floor(m: MeshBuilder, half: Vector2, low: float, detail: bool) -> void:
	half -= Vector2(0.2, 0.2)
	m.box(Vector3(-half.x, low, -half.y), Vector3(half.x, TOP - 0.02, half.y), SAND[1])
	var step := 0.8 if detail else 2.4
	var nx := ceili(half.x * 2.0 / step)
	var nz := ceili(half.y * 2.0 / step)
	for i: int in nx:
		for k: int in nz:
			m.level(Vector2(-half.x + i * half.x * 2.0 / nx, -half.y + k * half.y * 2.0 / nz), Vector2(-half.x + (i + 1) * half.x * 2.0 / nx, -half.y + (k + 1) * half.y * 2.0 / nz), TOP, SAND[floori(YardParts.dice(i * 3, k) * 2.99)])
	# beams around it, open at the front
	for side: Array in [[Vector3(-half.x, 0.1, -half.y), Vector3(half.x, 0.1, -half.y)], [Vector3(-half.x, 0.1, -half.y), Vector3(-half.x, 0.1, half.y)], [Vector3(half.x, 0.1, -half.y), Vector3(half.x, 0.1, half.y)], [Vector3(-half.x, 0.1, half.y), Vector3(-0.9, 0.1, half.y)], [Vector3(0.9, 0.1, half.y), Vector3(half.x, 0.1, half.y)]]:
		m.beam(side[0], side[1], 0.17, WOOD)


static func _yard(m: MeshBuilder, detail: bool, done: float) -> void:
	# a low fence at the back with wooden swords, shields and spears
	if done > 0.3:
		for i: int in 5:
			var x := -4.5 + i * 2.25
			m.beam(Vector3(x, TOP, -3.72), Vector3(x, 1.25, -3.72), 0.13, TIMBER)
		for y: float in [0.55, 1.08]:
			m.beam(Vector3(-4.55, y, -3.72), Vector3(4.55, y, -3.72), 0.09, LIGHT)
	if done > 0.55:
		for p: Vector3 in TARGETS:
			_target(m, p, detail)
		for i: int in 14:
			# a rope on the ground marks the ring
			var a := i * TAU / 14.0
			var b := (i + 1) * TAU / 14.0
			m.beam(RING + Vector3(cos(a), 0.03, sin(a)) * Vector3(RING_R, 1, RING_R), RING + Vector3(cos(b), 0.03, sin(b)) * Vector3(RING_R, 1, RING_R), 0.07, HouseModels.ROPE)
	if done < 0.8 or not detail:
		return
	for i: int in 3:
		var x := 0.1 + i * 0.28
		m.beam(Vector3(x, TOP + 0.05, -3.5), Vector3(x, 1.0, -3.64), 0.055, Color("#c9a26b", 0.0))
		m.beam(Vector3(x - 0.1, 0.8, -3.61), Vector3(x + 0.1, 0.8, -3.61), 0.05, Color("#a87c48", 0.0))
	for i: int in 2:
		var one := MeshBuilder.new()
		WatchHouseModels.shield(one, Vector3.ZERO, 0.34)
		m.append(one, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(1.3 + i * 0.8, 0.82, -3.64)))
	for i: int in 3:
		m.beam(Vector3(3.1 + i * 0.2, TOP, -3.45), Vector3(3.2 + i * 0.2, 2.0, -3.7), 0.05, LIGHT)
		m.beam(Vector3(3.2 + i * 0.2, 2.0, -3.7), Vector3(3.21 + i * 0.2, 2.2, -3.73), 0.07, Color("#aab2ba", 0.0))
	# a stump with a whetstone to sit by, a tub of water, spare buckets: they are helmets, in a way
	var s := STONE_AT
	m.box(s + Vector3(-0.2, 0, -0.55), s + Vector3(0.2, SEAT - TOP, -0.15), WOOD)
	m.box(s + Vector3(-0.17, SEAT - TOP, -0.52), s + Vector3(0.17, SEAT - TOP + 0.02, -0.18), Color("#d3a873", 0.0))
	m.box(s + Vector3(-0.25, 0, 0.3), s + Vector3(0.25, 0.3, 0.7), _stone(2, 2))
	PortMeshes._barrel(m, Vector3(-4.35, TOP, -3.1))
	# a stool and a basket full of arrows, some with feathers still missing
	var a := FLETCHER
	m.box(a + Vector3(-0.2, SEAT - TOP - 0.07, -0.2), a + Vector3(0.2, SEAT - TOP, 0.2), LIGHT, true)
	for x: float in [-0.15, 0.15]:
		for z: float in [-0.15, 0.15]:
			m.beam(a + Vector3(x, 0, z), a + Vector3(x * 0.8, SEAT - TOP - 0.06, z * 0.8), 0.06, WOOD)
	var k := a + Vector3(0.1, 0, -0.52)
	m.box(k + Vector3(-0.15, 0, -0.15), k + Vector3(0.15, 0.36, 0.15), Color("#b98d4c", 0.0), true)
	m.box(k + Vector3(-0.17, 0.3, -0.17), k + Vector3(0.17, 0.38, 0.17), WOOD)
	for i: int in 7:
		var at := k + Vector3(-0.09 + 0.09 * (i % 3), 0.3, -0.08 + 0.08 * floori(i / 3.0))
		var tip := at + Vector3(0.05 * ((i * 2) % 3 - 1), 0.5, 0.04 * (i % 3 - 1))
		m.beam(at, tip, 0.02, LIGHT)
		if i % 3 != 2:
			m.box(tip - Vector3(0.03, 0.14, 0.008), tip + Vector3(0.03, 0.0, 0.008), Color("#f4f0e6", 0.0))
	for i: int in 3:
		PortMeshes._bucket(m, Vector3(-4.35 + 0.42 * (i % 2), TOP + (0.3 if i == 2 else 0.0), 2.9 + 0.35 * (1 if i == 1 else 0)))


## A round target of straw on three legs, turned to the archers (-x).
static func _target(m: MeshBuilder, at: Vector3, detail: bool) -> void:
	for z: float in [-0.35, 0.35]:
		m.beam(at + Vector3(0.1, 0, z), at + Vector3(0.14, 1.6, z * 0.5), 0.08, WOOD)
	m.beam(at + Vector3(0.65, 0, 0), at + Vector3(0.15, 1.45, 0), 0.08, WOOD)
	var rings: Array[Color] = [Color("#d8b968", 0.0), Color("#f0e7d2", 0.0), Color("#24407e", 0.0), Color("#e3b23f", 0.0)]
	for k: int in (4 if detail else 2):
		var r: float = [0.56, 0.44, 0.29, 0.13][k]
		for i: int in 7:
			var y := (i - 3) / 3.5
			var w := sqrt(1.0 - y * y * 0.96) * r
			m.box(at + Vector3(-0.1 - k * 0.012, TARGET_HIGH + y * r - r / 7.0, -w), at + Vector3(0.08, TARGET_HIGH + y * r + r / 7.0, w), rings[k], true)
