class_name PowderMillModels
extends RefCounted
## The powder mill after assets/concepts/military/powder_mill_v01.jpg: banks of earth all around with a gap for the way in,
## a round mill of stone that is low towards the yard (so that a bang has somewhere to go), an open shed with two beds for
## saltpetre, a rack for barrels and a cellar under turf. No chimney, no lamp, no fire. The rollers, heaps and barrels are
## drawn by CitizensView (PowderWork). Same local space as BuildingModels (+z = the front).

const MILL := &"powder_mill"
## The ground in pieces: the way in at the front is not a part of the plot.
const PLOTS: Array[Rect2] = [Rect2(-8, -6.5, 16, 11.0), Rect2(-8, 4.5, 6, 2.0), Rect2(2, 4.5, 6, 2.0)]
## The round house: its middle, the distance of its walls, their thickness.
const ROUND := Vector3(-4.0, 0, 0.95)
const R := 2.2
const THICK := 0.26
const LOW := 1.0
const TOP := 2.75
const RIDGE := 4.35
const ROOF := Rect2(-6.6, -1.6, 5.2, 5.1)
## Which of the eight walls is the doorway (towards the front and the right), which are low.
const DOORWAY := 1
const LOWS: Array[int] = [0, 2]
## The shed over the beds.
const SHED := Rect2(-2.6, -6.1, 5.6, 3.1)
const EAVE := 2.25
const SHED_RIDGE := 3.35
const BEDS: Array[Rect2] = [Rect2(-2.3, -5.7, 2.35, 1.95), Rect2(0.4, -5.7, 2.35, 1.95)]
const BED_HIGH := 0.34
const RACK := Rect2(4.35, -4.3, 1.1, 3.2)
## The cellar under its hill; its door looks at the yard.
const CELLAR := Rect2(3.3, 2.05, 3.1, 3.1)
const CELLAR_TOP := 1.75
const CELLAR_DOOR := Vector3(3.3, 0, 3.6)
const TUB := Vector3(-0.75, 0, 0.3)
const COALS := Vector3(-1.15, 0, -1.55)

const EARTH: Array[Color] = [Color("#7a5335", 0.0), Color("#86603d", 0.0), Color("#6e4a30", 0.0)]
const SOD: Array[Color] = [Color("#7a9a42", 0.0), Color("#86a64c", 0.0), Color("#6d8c3b", 0.0)]
const SAND := Color("#c2a472", 0.0)
const ROOF_NEW: Array[Color] = [Color("#c08a4e", 0.0), Color("#b27c43", 0.0), Color("#cb965a", 0.0)]
const ROOF_OLD: Array[Color] = [Color("#6f5236", 0.0), Color("#6b7a3a", 0.0), Color("#7b5b3c", 0.0)]
const WHITE := Color("#eeeae0", 0.0)
const POWDER := Color("#33302f", 0.0)


static func has(def: BuildingDef) -> bool:
	return def.id == MILL


static func finished(m: MeshBuilder, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	_banks(m, detail)
	_round_walls(m, detail, 1.0)
	_round_roof(m, detail, 1.0)
	_shed(m, detail, 1.0)
	_shed_roof(m, detail, 1.0)
	_cellar(m, detail, 1.0)
	_yard(m, detail)


static func parts(b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_banks(base, true)
	_round_walls(base, true, 1.0)
	_shed(base, true, 1.0)
	_cellar(base, true, 1.0)
	_yard(base, true)
	var roof := MeshBuilder.new()
	_round_roof(roof, true, 1.0)
	_shed_roof(roof, true, 1.0)
	var walls: Array[ArrayMesh] = []
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


## First the banks, then what they are for.
static func site(m: MeshBuilder, b: Building, progress: float) -> void:
	_ground(m, b, true)
	_banks(m, true, clampf(progress / 0.3, 0.2, 1.0))
	if progress > 0.12:
		_round_walls(m, true, clampf((progress - 0.05) / 0.5, 0.15, 1.0))
		_shed(m, true, clampf((progress - 0.05) / 0.4, 0.2, 1.0))
		_cellar(m, true, clampf((progress - 0.1) / 0.5, 0.2, 1.0))
	if progress > 0.5:
		_shed_roof(m, true, clampf((progress - 0.45) / 0.4, 0.2, 0.95))
	if progress > 0.6:
		_round_roof(m, true, clampf((progress - 0.55) / 0.4, 0.2, 0.95))
	PortMeshes._crate(m, Vector3(0.6, BuildingModels.FLOOR_Y, 1.2), 0.8)
	PortMeshes._sacks(m, Vector3(1.8, BuildingModels.FLOOR_Y, -0.4))


# --- pieces -------------------------------------------------------------------------------------------------

static func _tint(c: Color, k: float) -> Color:
	return WorkshopModels._tint(c, k)


static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	for r: Rect2 in PLOTS:
		m.box(Vector3(r.position.x, drop, r.position.y), Vector3(r.end.x, y - 0.01, r.end.y), EARTH[0])
		var step := 2.0 if detail else 16.0
		var z := r.position.y
		var i := 0
		while z < r.end.y - 0.01:
			var x := r.position.x
			while x < r.end.x - 0.01:
				m.level(Vector2(x, z), Vector2(minf(x + step, r.end.x), minf(z + step, r.end.y)), y, _tint(SOD[i % 3], 0.96 + 0.08 * YardParts.dice(i, roundi(z))))
				x += step
				i += 1
			z += step
	# the trodden yard, and slabs from the way in to every door
	for r: Rect2 in [Rect2(-1.75, -2.9, 4.6, 7.4), Rect2(-3.1, 1.9, 1.4, 2.0), Rect2(2.4, 2.5, 0.9, 2.0), Rect2(2.8, -3.4, 1.3, 2.6), Rect2(-2.7, -3.5, 5.8, 0.7)] as Array[Rect2]:
		m.level(r.position, r.end, y + 0.006, _tint(SAND, 0.98 + 0.05 * YardParts.dice(roundi(r.position.x * 7.0), 3)))
	if not detail:
		return
	var way: Array[Vector2] = [Vector2(0.1, 4.1), Vector2(0.35, 3.4), Vector2(0.3, 2.7), Vector2(0.45, 2.0), Vector2(0.75, 1.3), Vector2(0.9, 0.6), Vector2(0.8, -0.1), Vector2(0.6, -0.8), Vector2(0.45, -1.5), Vector2(0.3, -2.2),
		Vector2(-0.4, 3.3), Vector2(-1.1, 3.2), Vector2(-1.8, 3.0), Vector2(1.05, 3.5), Vector2(1.75, 3.6), Vector2(2.4, 3.55), Vector2(1.4, -0.9), Vector2(2.1, -1.4), Vector2(2.8, -1.8), Vector2(3.5, -2.0)]
	for i: int in way.size():
		var a := 0.24 + 0.08 * YardParts.dice(i, 7)
		var one := MeshBuilder.new()
		one.box(Vector3(-a, 0, -a * 0.72), Vector3(a, 0.03, a * 0.72), _tint(HouseModels.STONES[i % 4], 1.12))
		m.append(one, Transform3D(Basis(Vector3.UP, 0.5 * YardParts.dice(i, 4) - 0.25), Vector3(way[i].x, y, way[i].y)))


## A wall of earth with turf on it, its sides aslant (in two steps).
static func _bank(m: MeshBuilder, r: Rect2, high: float, detail: bool, up := 1.0) -> void:
	var y := BuildingModels.FLOOR_Y
	var steps: Array[Vector3] = [Vector3(0.0, 0.42, 0.0), Vector3(0.42, 0.8, 0.13), Vector3(0.8, 1.0, 0.24)]
	for i: int in steps.size():
		var s := steps[i]
		if s.x >= up:
			return
		var g := r.grow(-s.z)
		var c := EARTH[i] if i < 2 else SOD[0]
		m.box(Vector3(g.position.x, y + high * s.x, g.position.y), Vector3(g.end.x, y + high * minf(s.y, up), g.end.y), c)
	if not detail or up < 1.0:
		return
	# a ragged edge of turf hangs over, stones and roots look out below
	var salt := roundi(r.position.x * 3.0 + r.position.y * 5.0)
	for i: int in 4:
		var f := HouseModels.Face.new(r.grow(-0.13), i)
		var n := maxi(roundi(f.half * 1.6), 1)
		for k: int in n:
			var u := lerpf(-f.half, f.half, (k + 0.15 + 0.5 * YardParts.dice(k + i * 9, salt)) / n)
			HouseModels._flat(m, f, u, minf(u + 0.42, f.half), y + high * (0.66 - 0.1 * (k % 3)), y + high * 0.8, 0.012, SOD[(k + i) % 3])
			if k % 2 == 0:
				var low := HouseModels.Face.new(r, i)
				HouseModels._flat(m, low, u * 0.96, u * 0.96 + 0.16, y + high * (0.08 + 0.12 * (k % 3)), y + high * (0.2 + 0.12 * (k % 3)), 0.012, EARTH[2] if k % 4 else HouseModels.STONES[1])
	var tufts := r.grow(-0.35)
	for k: int in roundi(r.get_area() * 1.1):
		var at := Vector3(lerpf(tufts.position.x, tufts.end.x, YardParts.dice(k, salt + 1)), y + high, lerpf(tufts.position.y, tufts.end.y, YardParts.dice(k, salt + 2)))
		m.box(at - Vector3(0.05, 0, 0.05), at + Vector3(0.05, 0.1 + 0.12 * YardParts.dice(k, salt + 3), 0.05), _tint(SOD[k % 3], 1.08))


static func _banks(m: MeshBuilder, detail: bool, up := 1.0) -> void:
	for b: Array in [[Rect2(-7.85, -6.35, 4.7, 1.7), 1.5], [Rect2(-7.85, -4.65, 1.5, 3.1), 1.45], [Rect2(3.4, -6.35, 4.45, 1.6), 1.5], [Rect2(6.2, -4.75, 1.65, 4.3), 1.45],
			[Rect2(-7.85, 0.2, 1.3, 4.5), 1.25], [Rect2(-7.85, 4.7, 5.1, 1.65), 1.3], [Rect2(6.4, 1.5, 1.45, 4.85), 1.35], [Rect2(3.0, 5.15, 3.4, 1.2), 1.2]]:
		_bank(m, b[0], b[1], detail, up)


static func _round_walls(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var wide := R * tan(PI / 8.0)
	BreweryModels._ring(m, ROUND, y - 0.02, y + 0.02, R - 0.1, _tint(WorkshopModels.LIGHT, 0.9))
	for k: int in 8:
		var one := MeshBuilder.new()
		var top := y + (TOP - y) * up
		if k == DOORWAY:
			if up >= 1.0:
				for s: float in [-1.0, 1.0]:
					one.box(Vector3(s * (wide - 0.12) - 0.11, y, R - 0.22), Vector3(s * (wide - 0.12) + 0.11, TOP, R + 0.03), WorkshopModels.TIMBER)
				one.box(Vector3(-wide, 2.35, R - 0.24), Vector3(wide, 2.6, R + 0.05), WorkshopModels.WOOD)
			m.append(one, Transform3D(Basis(Vector3.UP, k * PI / 4.0), ROUND))
			continue
		var low := k in LOWS
		if low:
			top = minf(top, y + LOW)
		one.box(Vector3(-wide - 0.05, y, R - THICK), Vector3(wide + 0.05, top - 0.01, R - 0.01), HouseModels.STONES[2])
		YardParts.stones(one, Vector2(-wide - 0.004, R), Vector2(wide + 0.004, R), y, top, Vector3.BACK, detail, k * 5)
		if low:
			one.box(Vector3(-wide - 0.03, top, R - THICK - 0.04), Vector3(wide + 0.03, top + 0.07, R + 0.05), HouseModels.STONES[3])
			if up >= 1.0:
				# posts carry the roof over the low walls
				var s := -1.0 if k == 0 else 1.0
				one.box(Vector3(s * (wide - 0.09) - 0.09, top + 0.07, R - 0.22), Vector3(s * (wide - 0.09) + 0.09, TOP, R - 0.04), WorkshopModels.WOOD)
				one.box(Vector3(-wide, TOP - 0.16, R - 0.22), Vector3(wide, TOP, R - 0.02), WorkshopModels.WOOD)
		elif up >= 1.0 and k in [6, 4]:
			one.box(Vector3(-0.27, 1.35, R - 0.02), Vector3(0.27, 1.95, R + 0.03), WorkshopModels.WOOD)
			one.quad(Vector3(-0.19, 1.42, R + 0.035), Vector3(0.19, 1.42, R + 0.035), Vector3(0.19, 1.88, R + 0.035), Vector3(-0.19, 1.88, R + 0.035), Vector3.BACK, HouseModels.HOLE)
		m.append(one, Transform3D(Basis(Vector3.UP, k * PI / 4.0), ROUND))
	if up < 1.0:
		return
	# the round stone on which the rollers run, the post in its middle up to the beams
	BreweryModels._ring(m, ROUND, y, y + 0.3, 0.98, HouseModels.STONES[3], detail)
	BreweryModels._ring(m, ROUND, y + 0.3, y + 0.31, 0.88, HouseModels.STONES[0], detail)
	m.box(Vector3(ROUND.x - 0.1, y + 0.3, ROUND.z - 0.1), Vector3(ROUND.x + 0.1, TOP, ROUND.z + 0.1), WorkshopModels.WOOD)
	m.beam(Vector3(ROUND.x, TOP - 0.06, ROUND.z - R + 0.1), Vector3(ROUND.x, TOP - 0.06, ROUND.z + R - 0.1), 0.17, WorkshopModels.WOOD)


static func _round_roof(m: MeshBuilder, detail: bool, share: float) -> void:
	YardParts.roof(m, ROOF, TOP - 0.12, RIDGE, false, ROOF_NEW, detail, share)
	if share < 0.9:
		return
	for s: int in [-1, 1]:
		YardParts.gable(m, ROUND.z, R + 0.05, TOP - 0.02, RIDGE - 0.2, ROUND.x + s * (R - 0.02), s, false, _tint(WorkshopModels.LIGHT, 0.95))


static func _shed(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	for x: float in [SHED.position.x + 0.12, SHED.get_center().x, SHED.end.x - 0.12]:
		for z: float in [SHED.position.y + 0.12, SHED.end.y - 0.5]:
			m.box(Vector3(x - 0.09, y, z - 0.09), Vector3(x + 0.09, lerpf(y, EAVE, up), z + 0.09), WorkshopModels.WOOD)
			if detail and up >= 1.0:
				for s: float in [-1.0, 1.0]:
					if x + s * 0.5 > SHED.position.x and x + s * 0.5 < SHED.end.x:
						m.beam(Vector3(x, EAVE - 0.55, z), Vector3(x + s * 0.5, EAVE - 0.05, z), 0.09, WorkshopModels.LIGHT)
	if up < 1.0:
		return
	for z: float in [SHED.position.y + 0.12, SHED.end.y - 0.5]:
		m.beam(Vector3(SHED.position.x, EAVE, z), Vector3(SHED.end.x, EAVE, z), 0.16, WorkshopModels.WOOD)
	for i: int in 2:
		var r := BEDS[i]
		m.box(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y + 0.2, r.end.y), EARTH[1 + i % 2])
		for side: Rect2 in [Rect2(r.position.x, r.position.y, r.size.x, 0.1), Rect2(r.position.x, r.end.y - 0.1, r.size.x, 0.1), Rect2(r.position.x, r.position.y, 0.1, r.size.y), Rect2(r.end.x - 0.1, r.position.y, 0.1, r.size.y)]:
			m.box(Vector3(side.position.x, y, side.position.y), Vector3(side.end.x, y + BED_HIGH, side.end.y), WorkshopModels.LIGHT)
		if not detail:
			continue
		for k: int in 22:
			var at := Vector3(lerpf(r.position.x + 0.15, r.end.x - 0.4, YardParts.dice(k, 60 + i)), y + 0.2, lerpf(r.position.y + 0.15, r.end.y - 0.3, YardParts.dice(k, 70 + i)))
			m.box(at, at + Vector3(0.12 + 0.16 * YardParts.dice(k, 3), 0.02 + 0.03 * YardParts.dice(k, 5), 0.1), WHITE if i == 0 else _tint(WorkshopModels.HAY, 0.85 + 0.05 * (k % 4)))


static func _shed_roof(m: MeshBuilder, detail: bool, share: float) -> void:
	YardParts.roof(m, Rect2(SHED.position.x - 0.2, SHED.position.y - 0.15, SHED.size.x + 0.4, SHED.size.y + 0.1), EAVE + 0.02, SHED_RIDGE, false, ROOF_OLD, detail, share)
	if not detail or share < 0.9:
		return
	# moss in the seams
	var half := (SHED.size.y + 0.1) * 0.5
	var middle := SHED.get_center().y - 0.1
	for k: int in 16:
		var v := (0.15 + 0.7 * YardParts.dice(k, 81)) * half * (1.0 if k % 4 else -1.0)
		var at := Vector3(lerpf(SHED.position.x, SHED.end.x - 0.4, YardParts.dice(k, 82)), SHED_RIDGE - absf(v) / half * (SHED_RIDGE - EAVE) + 0.01, middle + v)
		m.box(at, at + Vector3(0.25 + 0.3 * YardParts.dice(k, 83), 0.1, 0.16), SOD[k % 3])


## A vault of stone, a door that is never left open, and a hill of turf over it.
static func _cellar(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := CELLAR
	YardParts.block(m, Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, lerpf(y, CELLAR_TOP, up), r.end.y), detail, 4)
	if up < 1.0:
		return
	var f := HouseModels.Face.new(r, 1)
	var u := (f.u.z * (CELLAR_DOOR.z - r.get_center().y))
	HouseModels._plate(m, f, u - 0.62, u + 0.62, y, 1.72, 0.0, 0.08, HouseModels.STONES[3])
	HouseModels._plate(m, f, u - 0.44, u + 0.44, y + 0.02, 1.52, 0.0, 0.11, WorkshopModels.WOOD)
	if detail:
		for i: int in 3:
			HouseModels._flat(m, f, u - 0.42 + i * 0.29, u - 0.16 + i * 0.29, y + 0.04, 1.5, 0.115, _tint(WorkshopModels.LIGHT, 0.9 + 0.07 * i))
		for h: float in [0.55, 1.2]:
			HouseModels._plate(m, f, u - 0.42, u + 0.24, h, h + 0.08, 0.0, 0.14, WorkshopModels.IRON)
		HouseModels._plate(m, f, u + 0.28, u + 0.36, 0.85, 1.0, 0.0, 0.16, WorkshopModels.IRON)
	# the hill, in steps, a board at its front
	m.box(Vector3(r.position.x - 0.14, CELLAR_TOP, r.position.y - 0.1), Vector3(r.position.x + 0.12, CELLAR_TOP + 0.16, r.end.y + 0.1), WorkshopModels.WOOD)
	var tops: Array[Vector3] = [Vector3(CELLAR_TOP, CELLAR_TOP + 0.2, -0.12), Vector3(CELLAR_TOP + 0.2, CELLAR_TOP + 0.4, 0.3), Vector3(CELLAR_TOP + 0.4, CELLAR_TOP + 0.55, 0.75)]
	for i: int in tops.size():
		var t := tops[i]
		m.box(Vector3(r.position.x + 0.1, t.x, r.position.y + t.z), Vector3(r.end.x + 0.5 - t.z * 0.5, t.y, r.end.y - t.z), SOD[i])
	if not detail:
		return
	for k: int in 14:
		var at := Vector3(lerpf(r.position.x + 0.3, r.end.x, YardParts.dice(k, 91)), CELLAR_TOP + 0.2, lerpf(r.position.y + 0.05, r.end.y - 0.15, YardParts.dice(k, 92)))
		var inner := minf(at.z - r.position.y, r.end.y - at.z)
		at.y = CELLAR_TOP + (0.2 if inner < 0.3 else 0.4 if inner < 0.75 else 0.55)
		m.box(at - Vector3(0.05, 0, 0.05), at + Vector3(0.05, 0.12 + 0.1 * YardParts.dice(k, 93), 0.05), _tint(SOD[k % 3], 1.1))


static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	# two rails with a low back for the barrels that wait
	for x: float in [RACK.position.x + 0.15, RACK.end.x - 0.25]:
		m.box(Vector3(x, y, RACK.position.y), Vector3(x + 0.12, y + 0.14, RACK.end.y), WorkshopModels.WOOD)
	for z: float in [RACK.position.y, RACK.end.y]:
		m.box(Vector3(RACK.end.x - 0.13, y, z - 0.06), Vector3(RACK.end.x, y + 1.05, z + 0.06), WorkshopModels.WOOD)
	m.box(Vector3(RACK.end.x - 0.11, y + 0.75, RACK.position.y), Vector3(RACK.end.x - 0.03, y + 0.86, RACK.end.y), WorkshopModels.LIGHT)
	if not detail:
		return
	# buckets of water stand ready everywhere, empty barrels
	for at: Vector3 in [Vector3(-2.75, y, 3.65), Vector3(-3.3, y, 3.95), Vector3(2.75, y, 2.3), Vector3(2.75, y, 1.75)]:
		_bucket(m, at)
	for at: Vector3 in [Vector3(-5.4, y, -3.2), Vector3(-4.75, y, -3.6), Vector3(-5.5, y, -2.5), Vector3(-5.2, y, 4.15), Vector3(2.75, y, 4.75)]:
		WorkshopModels._barrel(m, at, 0.25, 0.62)
		m.level(Vector2(at.x - 0.17, at.z - 0.17), Vector2(at.x + 0.17, at.z + 0.17), at.y + 0.622, _tint(WorkshopModels.LIGHT, 1.06) if roundi(at.x * 10.0) % 2 else HouseModels.HOLE)
	# the mallet of wood (iron would make sparks) and the shoes that wait before the door
	m.box(Vector3(-0.2, y + 0.02, 1.2), Vector3(-0.15, y + 0.07, 1.62), WorkshopModels.LIGHT)
	m.box(Vector3(-0.29, y, 1.06), Vector3(-0.06, y + 0.12, 1.22), WorkshopModels.PALE)
	for i: int in 2:
		m.box(Vector3(-1.95 + i * 0.2, y, 1.85), Vector3(-1.83 + i * 0.2, y + 0.09, 2.13), _tint(WorkshopModels.BARK, 0.7))
	# "no fire": a flame with a bar across it
	m.box(Vector3(1.72, y, 4.16), Vector3(1.84, y + 1.15, 4.28), WorkshopModels.WOOD)
	m.box(Vector3(1.4, y + 0.82, 4.28), Vector3(2.16, y + 1.42, 4.34), _tint(WorkshopModels.PALE, 1.05))
	for flame: Array in [[1.66, 0.9, 1.9, 1.12, "#d8622a"], [1.7, 1.12, 1.86, 1.24, "#d8622a"], [1.74, 1.24, 1.81, 1.33, "#d8622a"], [1.73, 0.92, 1.83, 1.06, "#f0b340"]]:
		m.quad(Vector3(flame[0], y + float(flame[1]), 4.345), Vector3(flame[2], y + float(flame[1]), 4.345), Vector3(flame[2], y + float(flame[3]), 4.345), Vector3(flame[0], y + float(flame[3]), 4.345), Vector3.BACK, Color(String(flame[4]), 0.0))
	m.beam(Vector3(1.48, y + 0.88, 4.35), Vector3(2.08, y + 1.36, 4.35), 0.06, Color("#9c2f26", 0.0))


static func _bucket(m: MeshBuilder, at: Vector3) -> void:
	CoopWork._round(m, at, 0.19, 0.34, WorkshopModels.LIGHT)
	CoopWork._round(m, at + Vector3(0, 0.08, 0), 0.2, 0.04, WorkshopModels.IRON)
	CoopWork._round(m, at + Vector3(0, 0.25, 0), 0.2, 0.04, WorkshopModels.IRON)
	CoopWork._round(m, at + Vector3(0, 0.341, 0), 0.15, 0.004, WorkshopModels.WATER)
