class_name WatchHouseModels
extends RefCounted
## The watch house after assets/concepts/military: a house around a corner, stone below and timber above, a square tower
## with a wooden lookout and a bell, and before it the sandy yard where the guards train: two straw dummies, a target, a
## brazier, and the striped box at the gate. The corners of the plot that stay free (BuildingDef.gaps) belong to whoever
## builds there. What moves is drawn by WatchView. Same local space as BuildingModels (+z = the front).

const HOUSE := &"watch_house"
const FLOOR := 0.25
const SAND_Y := 0.05
const MAIN := Rect2(-2.4, -5.4, 8.6, 4.6)
const SIDE := Rect2(2.2, -0.8, 4.0, 3.4)
const STONE_TOP := 2.45
const EAVE := 4.7
const PITCH := 0.8
const OVER := 0.35
## The tower: its foot, the boards of the lookout, the eaves and the tip of its roof.
const TOWER := Rect2(-5.6, -3.9, 3.2, 3.2)
const LOOKOUT := 5.4
const RAIL := 0.95
const TOWER_EAVE := 7.95
const PEAK := 10.0
const BELL := Vector3(-4.0, 7.62, -2.3)
const GALLERY := 0.16
const DOOR := Vector3(2.2, 0, 1.6)
const DUMMIES: Array[Vector3] = [Vector3(-4.7, SAND_Y, 2.7), Vector3(-1.9, SAND_Y, 2.7)]
const TARGET := Vector3(-6.3, SAND_Y, 0.6)
const TARGET_HIGH := 1.15
const FIRE := Vector3(2.3, SAND_Y, 3.32)
const BOX := Vector3(2.7, SAND_Y, 4.72)
const GATE := 0.5

const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const TIMBER := HouseModels.TIMBER
const IRON := HouseModels.IRON
const SAND: Array[Color] = [Color("#cbb488", 0.0), Color("#d3bd92", 0.0), Color("#c2aa7d", 0.0)]
const ROOF: Array[Color] = [Color("#515b6a", 0.0), Color("#5d6878", 0.0), Color("#47505e", 0.0)]
const BLUE := Color("#24407e", 0.0)
const GOLD := Color("#e3b23f", 0.0)
const STEEL := Color("#aab3bb", 0.0)
const STRAW: Array[Color] = [Color("#dcb556", 0.0), Color("#cfa646", 0.0), Color("#e6c46c", 0.0)]
const BRONZE := Color("#b98035", 0.0)
const SACKING := Color("#c8ab78", 0.0)

static var _kept: Dictionary[String, ArrayMesh] = {}


static func has(def: BuildingDef) -> bool:
	return def.id == HOUSE


static func finished(b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var key := "%d %s %.1f" % [b.base_height - b.ground_low, detail, alpha]
	if not _kept.has(key):
		var m := MeshBuilder.new()
		_ground(m, b, detail)
		_stone_walls(m, detail, 1.0)
		_upper(m, detail)
		_roofs(m, detail, 1.0)
		_tower(m, detail, 1.0)
		_lookout(m, detail)
		_cap(m, detail, 1.0)
		_yard(m, detail)
		if alpha >= 0.0:
			for i: int in m.colors.size():
				m.colors[i].a = alpha
		if _kept.size() > 24:
			_kept.clear()
		_kept[key] = m.build()
	return _kept[key]


static func site(b: Building, progress: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	_ground(m, b, true)
	_stone_walls(m, true, clampf(progress / 0.35, 0.12, 1.0))
	_tower(m, true, clampf(progress / 0.55, 0.08, 1.0))
	if progress > 0.42:
		_upper(m, true)
	if progress > 0.58:
		_roofs(m, true, clampf((progress - 0.58) / 0.27, 0.1, 0.99))
	if progress > 0.66:
		_lookout(m, true)
	if progress > 0.8:
		_cap(m, true, clampf((progress - 0.8) / 0.18, 0.1, 0.98))
	PortMeshes._crate(m, Vector3(-0.6, SAND_Y, 2.2), 0.8)
	PortMeshes._crate(m, Vector3(-1.9, SAND_Y, 2.8), 0.6)
	PortMeshes._sacks(m, Vector3(-4.0, SAND_Y, 1.8))
	return m.build()


## For looking inside: the roofs go away together with the upper floor.
static func parts(b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_stone_walls(base, true, 1.0)
	_guard_room(base)
	_tower(base, true, 1.0)
	_lookout(base, true)
	_cap(base, true, 1.0)
	_yard(base, true)
	var roof := MeshBuilder.new()
	_upper(roof, true)
	_roofs(roof, true, 1.0)
	var walls: Array[ArrayMesh] = []
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


## The height somebody stands on at a place.
static func floor_at(p: Vector2) -> float:
	return FLOOR if MAIN.has_point(p) or SIDE.has_point(p) or TOWER.has_point(p) else SAND_Y


## The same stones as everywhere, but of a warm and pale kind.
static func _warm(m: MeshBuilder, from: int) -> void:
	for i: int in range(from, m.colors.size()):
		var c := m.colors[i]
		m.colors[i] = Color(minf(c.r * 1.3, 1.0), minf(c.g * 1.17, 1.0), minf(c.b * 0.96, 1.0), c.a)


## As WorkshopModels._mark, but the windows stay windows and can be lit.
static func _mark(m: MeshBuilder) -> void:
	for i: int in m.colors.size():
		if not is_equal_approx(m.colors[i].a, HouseModels.GLASS) and not is_equal_approx(m.colors[i].a, HouseModels.LAMP.a):
			m.colors[i].a = BuildingModels.INSIDE


static func _tint(c: Color, k: float) -> Color:
	return YardParts.tint(c, k)


static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var low := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.1
	for r: Rect2 in [Rect2(-6.95, -0.8, 13.9, 4.75), Rect2(-6.95, 3.95, 10.9, 2.0), Rect2(-6.0, -4.0, 4.0, 3.2), Rect2(-2.7, -5.75, 9.65, 4.95)] as Array[Rect2]:
		m.box(Vector3(r.position.x, low, r.position.y), Vector3(r.end.x, SAND_Y - 0.01, r.end.y), _tint(SAND[2], 0.86))
		var step := 0.98 if detail else 4.9
		var z := r.position.y
		var i := 0
		while z < r.end.y - 0.01:
			var x := r.position.x
			while x < r.end.x - 0.01:
				var c := _tint(SAND[floori(YardParts.dice(i, 31) * 2.99)], 0.97 + 0.06 * YardParts.dice(i, 5))
				m.level(Vector2(x, z), Vector2(minf(x + step, r.end.x), minf(z + step, r.end.y)), SAND_Y, c)
				x += step
				i += 1
			z += step
	if not detail:
		return
	# trodden places where people always stand, and stone slabs to the door
	for p: Vector3 in [Vector3(-4.7, 0.75, 3.7), Vector3(-1.9, 0.75, 3.7), Vector3(0.3, 0.6, 0.6), Vector3(0.5, 0.7, 5.0)]:
		m.level(Vector2(p.x - p.y * 0.6, p.z - p.y * 0.5), Vector2(p.x + p.y * 0.6, p.z + p.y * 0.5), SAND_Y + 0.006, _tint(SAND[2], 0.9))
	for i: int in 4:
		var x := 1.2 - i * 0.18
		var z := 1.5 + i * 0.95
		m.box(Vector3(x - 0.42, 0, z - 0.32), Vector3(x + 0.38 + 0.1 * (i % 2), SAND_Y + 0.02, z + 0.34), _tint(HouseModels.STONES[1 + i % 3], 1.05))


## Outer walls of the two wings: [from, to, direction, places of the windows].
static func _sides() -> Array[Array]:
	var a := MAIN.position
	var b := MAIN.end
	var c := SIDE.position
	var d := SIDE.end
	return [[Vector2(a.x, b.y), Vector2(c.x, b.y), Vector3.BACK, [0.3, 0.72]],
		[a, Vector2(b.x, a.y), Vector3.FORWARD, [0.14, 0.38, 0.62, 0.86]],
		[Vector2(b.x, a.y), d, Vector3.RIGHT, [0.2, 0.52, 0.82]],
		[a, Vector2(a.x, b.y), Vector3.LEFT, []],
		[Vector2(c.x, d.y), d, Vector3.BACK, [0.28, 0.72]],
		[Vector2(c.x, c.y), Vector2(c.x, d.y), Vector3.LEFT, [0.68]]]


static func _stone_walls(m: MeshBuilder, detail: bool, up: float) -> void:
	var one := MeshBuilder.new()
	var top := lerpf(FLOOR, STONE_TOP, up)
	var all := _sides()
	for i: int in all.size():
		var s := all[i]
		var out: Vector3 = s[2]
		var first := one.colors.size()
		YardParts.stones(one, s[0], s[1], 0.0, top, out, detail, 20 + i * 7)
		var p := Vector3((s[0] as Vector2).x, 0, (s[0] as Vector2).y)
		var q := Vector3((s[1] as Vector2).x, 0, (s[1] as Vector2).y)
		# from the inside
		one.quad(p - out * 0.25 + Vector3(0, FLOOR, 0), q - out * 0.25 + Vector3(0, FLOOR, 0), q - out * 0.25 + Vector3(0, top, 0), p - out * 0.25 + Vector3(0, top, 0), -out, _tint(HouseModels.STONES[3], 1.02))
		one.quad(p + Vector3(0, top, 0), q + Vector3(0, top, 0), q - out * 0.25 + Vector3(0, top, 0), p - out * 0.25 + Vector3(0, top, 0), Vector3.UP, HouseModels.STONES[3])
		_warm(one, first)
		if up >= 1.0 and detail and i != 5:
			# small, with bars: the night in there is not that bad
			var along := (q - p).normalized()
			for t: float in s[3]:
				YardParts.window(one, p.lerp(q, t) + Vector3(0, 1.45, 0), along, out, 0.7, 0.75)
				one.beam(p.lerp(q, t) + Vector3(0, 1.98, 0) - along * 0.5 + out * 0.04, p.lerp(q, t) + Vector3(0, 1.98, 0) + along * 0.5 + out * 0.04, 0.16, HouseModels.STONES[3])
	for r: Rect2 in [MAIN, SIDE] as Array[Rect2]:
		one.box(Vector3(r.position.x + 0.1, 0, r.position.y + 0.1), Vector3(r.end.x - 0.1, FLOOR, r.end.y - 0.1), _tint(LIGHT, 0.85))
	if up >= 1.0:
		_door(one, detail)
	_mark(one)
	m.append(one, Transform3D.IDENTITY)


## A round door in the corner of the yard, under its own small roof.
static func _door(m: MeshBuilder, detail: bool) -> void:
	var f := HouseModels.Face.new(SIDE, 1)
	var u := f.u.dot(DOOR - f.origin)
	var rows := 7 if detail else 2
	for i: int in rows:
		# narrower towards the top
		var y0 := 1.5 + 0.75 * i / rows
		var h := 0.78 * sqrt(maxf(1.0 - pow(float(i) / rows, 2.0), 0.05))
		HouseModels._plate(m, f, u - h - 0.16, u + h + 0.16, y0, y0 + 0.75 / rows + 0.1, -0.02, 0.06, HouseModels.STONES[3])
		HouseModels._plate(m, f, u - h * 0.86, u + h * 0.86, y0 - 0.02, y0 + 0.75 / rows, 0.0, 0.085, _tint(LIGHT, 0.95))
	HouseModels._plate(m, f, u - 0.94, u + 0.94, 0.0, 1.5, -0.02, 0.06, HouseModels.STONES[3])
	HouseModels._plate(m, f, u - 0.68, u + 0.68, FLOOR, 1.5, 0.0, 0.085, _tint(LIGHT, 0.95))
	m.box(Vector3(DOOR.x - 0.5, 0, DOOR.z - 0.8), Vector3(DOOR.x, FLOOR - 0.08, DOOR.z + 0.8), HouseModels.STONES[3])
	if not detail:
		return
	for i: int in 5:
		HouseModels._plate(m, f, u - 0.5 + i * 0.25 - 0.012, u - 0.5 + i * 0.25 + 0.012, FLOOR, 2.0, 0.08, 0.09, _tint(WOOD, 0.7))
	for y: float in [0.6, 1.55]:
		HouseModels._plate(m, f, u - 0.6, u + 0.45, y, y + 0.09, 0.085, 0.11, IRON)
	HouseModels._plate(m, f, u + 0.42, u + 0.52, 1.1, 1.24, 0.085, 0.15, GOLD)
	# the little roof on two brackets, and a lantern
	var x := DOOR.x
	for s: int in [-1, 1]:
		m.beam(Vector3(x, 2.15, DOOR.z + s * 1.0), Vector3(x - 0.75, 2.62, DOOR.z + s * 1.0), 0.12, TIMBER)
	m.quad(Vector3(x - 0.95, 2.6, DOOR.z - 1.2), Vector3(x - 0.95, 2.6, DOOR.z + 1.2), Vector3(x, 3.15, DOOR.z + 1.2), Vector3(x, 3.15, DOOR.z - 1.2), Vector3(-0.5, 0.86, 0).normalized(), ROOF[1])
	m.quad(Vector3(x - 0.95, 2.5, DOOR.z - 1.2), Vector3(x - 0.95, 2.5, DOOR.z + 1.2), Vector3(x, 3.05, DOOR.z + 1.2), Vector3(x, 3.05, DOOR.z - 1.2), Vector3(0.5, -0.86, 0).normalized(), _tint(WOOD, 0.8))
	m.beam(Vector3(x - 0.95, 2.55, DOOR.z - 1.2), Vector3(x - 0.95, 2.55, DOOR.z + 1.2), 0.12, LIGHT)
	_lantern(m, Vector3(x - 0.7, 2.05, DOOR.z + 0.95))


static func _lantern(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.02, 0.3, -0.02), at + Vector3(0.02, 0.5, 0.02), IRON)
	m.box(at + Vector3(-0.1, 0.02, -0.1), at + Vector3(0.1, 0.26, 0.1), HouseModels.LAMP, true)
	for y: float in [0.0, 0.26]:
		m.box(at + Vector3(-0.13, y - 0.02, -0.13), at + Vector3(0.13, y + 0.04, 0.13), IRON, true)


static func _upper(m: MeshBuilder, detail: bool) -> void:
	var one := MeshBuilder.new()
	var all := _sides()
	for i: int in all.size():
		var s := all[i]
		var out: Vector3 = s[2]
		var o := Vector2(out.x, out.z) * 0.12
		YardParts.wall(one, (s[0] as Vector2) + o, (s[1] as Vector2) + o, STONE_TOP - 0.05, EAVE, out, s[3] if detail else [], detail)
		if not detail or i == 3:
			continue
		var p := Vector3((s[0] as Vector2).x, 0, (s[0] as Vector2).y) + out * 0.12
		var q := Vector3((s[1] as Vector2).x, 0, (s[1] as Vector2).y) + out * 0.12
		var along := (q - p).normalized()
		for t: float in s[3]:
			_flowers(one, p.lerp(q, t) + Vector3(0, 3.1, 0) + out * 0.17, along, out, i * 9 + roundi(t * 20))
			for way: int in [-1, 1]:
				# shutters
				var at := p.lerp(q, t) + along * way * 0.66 + out * 0.04
				var half := along.abs() * 0.16 + out.abs() * 0.03
				one.box(at - half + Vector3(0, 3.22, 0), at + half + Vector3(0, 4.15, 0), BLUE, true)
	# the boards between the floors, seen from below
	for r: Rect2 in [MAIN, SIDE] as Array[Rect2]:
		var y := STONE_TOP - 0.02
		one.quad(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y), Vector3.DOWN, _tint(WOOD, 0.8))
	var ridge := EAVE + (SIDE.size.x * 0.5) * PITCH
	YardParts.gable(one, SIDE.get_center().x, SIDE.size.x * 0.5 + 0.12, EAVE, ridge, SIDE.end.y + 0.12, 1, true)
	var high := EAVE + (MAIN.size.y * 0.5) * PITCH
	for s: int in [-1, 1]:
		YardParts.gable(one, MAIN.get_center().y, MAIN.size.y * 0.5 + 0.12, EAVE, high, MAIN.end.x + 0.12 if s > 0 else MAIN.position.x - 0.12, s, false)
	if detail:
		_sun(one)
		YardParts.window(one, Vector3(SIDE.get_center().x, 5.35, SIDE.end.y + 0.12), Vector3.RIGHT, Vector3.BACK, 0.55, 0.6)
	_mark(one)
	m.append(one, Transform3D.IDENTITY)


## The sun of the guards on the upper wall over the door.
static func _sun(m: MeshBuilder) -> void:
	var f := HouseModels.Face.new(SIDE, 1, 0.12)
	var u := f.u.dot(DOOR - f.origin)
	HouseModels._plate(m, f, u - 0.3, u + 0.3, 3.4, 4.0, 0.0, 0.09, BLUE)
	HouseModels._plate(m, f, u - 0.14, u + 0.14, 3.56, 3.84, 0.08, 0.13, GOLD)
	for p: Vector2 in [Vector2(-0.24, 3.67), Vector2(0.18, 3.67), Vector2(-0.03, 3.45), Vector2(-0.03, 3.88)]:
		HouseModels._plate(m, f, u + p.x, u + p.x + 0.06, p.y, p.y + 0.06, 0.08, 0.12, GOLD)


## A box with red and white flowers under a window.
static func _flowers(m: MeshBuilder, at: Vector3, along: Vector3, out: Vector3, salt: int) -> void:
	var half := along.abs() * 0.5 + out.abs() * 0.12
	m.box(at - half - Vector3(0, 0.1, 0), at + half + Vector3(0, 0.08, 0), LIGHT, true)
	for i: int in 6:
		var p := at + along * (-0.4 + i * 0.16) + out * (0.05 if i % 2 else -0.03)
		var h := 0.06 + 0.08 * YardParts.dice(salt, i)
		m.box(p + Vector3(-0.08, 0.06, -0.08), p + Vector3(0.08, 0.1 + h, 0.08), HouseModels.GREEN if i % 2 else HouseModels.GREEN_DARK)
		m.box(p + Vector3(-0.05, 0.1 + h, -0.05), p + Vector3(0.05, 0.18 + h, 0.05), Color("#c93a32", 0.0) if YardParts.dice(i, salt) < 0.75 else Color("#f3ead6", 0.0))


static func _roofs(m: MeshBuilder, detail: bool, share: float) -> void:
	var half := MAIN.size.y * 0.5 + OVER
	var low := EAVE - 0.12 - OVER * PITCH
	YardParts.roof(m, MAIN.grow_individual(OVER, OVER, OVER, OVER), low, low + half * PITCH, false, ROOF, detail, share)
	# the one of the side wing runs into it
	var w := SIDE.size.x * 0.5 + OVER
	var r := Rect2(SIDE.position.x - OVER, MAIN.get_center().y + 0.15, w * 2.0, SIDE.end.y + OVER - MAIN.get_center().y - 0.15)
	YardParts.roof(m, r, low, low + w * PITCH, true, ROOF, detail, share)
	if share < 1.0:
		return
	var at := Vector3(4.9, 0, -4.1)
	YardParts.block(m, at + Vector3(-0.32, 4.9, -0.32), at + Vector3(0.32, 7.5, 0.32), detail, 71)
	m.box(at + Vector3(-0.4, 7.5, -0.4), at + Vector3(0.4, 7.64, 0.4), HouseModels.STONES[3], true)


static func _tower(m: MeshBuilder, detail: bool, up: float) -> void:
	var one := MeshBuilder.new()
	var r := TOWER
	var top := lerpf(0.3, LOOKOUT - 0.2, up)
	YardParts.block(one, Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, top, r.end.y), detail, 90)
	YardParts.block(one, Vector3(r.position.x - 0.12, 0, r.position.y - 0.12), Vector3(r.end.x + 0.12, minf(0.55, top), r.end.y + 0.12), detail, 96)
	_warm(one, 0)
	if detail and up >= 1.0:
		# lighter stones at the corners, slits
		for x: float in [r.position.x, r.end.x]:
			for z: float in [r.position.y, r.end.y]:
				for i: int in 7:
					var w := 0.32 if i % 2 else 0.2
					one.box(Vector3(x - w, 0.6 + i * 0.66, z - (0.52 - w)).max(Vector3(r.position.x - 0.04, 0, r.position.y - 0.04)),
						Vector3(x + w, 0.92 + i * 0.66, z + (0.52 - w)).min(Vector3(r.end.x + 0.04, 99, r.end.y + 0.04)), _tint(HouseModels.STONES[3], 1.06))
		for wall: int in [1, 2, 3]:
			var f := HouseModels.Face.new(r, wall)
			for y: float in [1.9, 3.9] if wall != 2 else [3.9]:
				HouseModels._plate(one, f, -0.27, 0.27, y - 0.5, y + 0.5, -0.05, 0.03, HouseModels.STONES[3])
				HouseModels._flat(one, f, -0.13, 0.13, y - 0.38, y + 0.38, 0.035, HouseModels.PANE)
				HouseModels._plate(one, f, -0.13, 0.13, y - 0.02, y + 0.02, 0.0, 0.05, IRON)
	_mark(one)
	m.append(one, Transform3D.IDENTITY)
	if up >= 1.0:
		_rack(m, detail)


## Weapons under a small roof against the tower: halberds in a row and two shields.
static func _rack(m: MeshBuilder, detail: bool) -> void:
	var z := TOWER.end.y + 0.12
	var x0 := TOWER.position.x + 0.15
	var x1 := TOWER.end.x - 0.15
	for x: float in [x0, x1]:
		m.beam(Vector3(x, SAND_Y, z + 0.6), Vector3(x, 2.25, z + 0.6), 0.12, TIMBER)
	m.quad(Vector3(x0 - 0.2, 2.2, z + 0.78), Vector3(x1 + 0.2, 2.2, z + 0.78), Vector3(x1 + 0.2, 2.85, z - 0.1), Vector3(x0 - 0.2, 2.85, z - 0.1), Vector3(0, 0.8, 0.6), ROOF[0])
	m.quad(Vector3(x0 - 0.2, 2.1, z + 0.78), Vector3(x1 + 0.2, 2.1, z + 0.78), Vector3(x1 + 0.2, 2.75, z - 0.1), Vector3(x0 - 0.2, 2.75, z - 0.1), Vector3(0, -0.8, -0.6), _tint(WOOD, 0.8))
	m.beam(Vector3(x0 - 0.2, 2.15, z + 0.76), Vector3(x1 + 0.2, 2.15, z + 0.76), 0.12, LIGHT)
	var one := MeshBuilder.new()
	for y: float in [0.45, 1.25]:
		one.box(Vector3(x0 + 0.1, y, z + 0.24), Vector3(x1 - 0.1, y + 0.08, z + 0.34), LIGHT, true)
	if detail:
		for i: int in 4:
			var x := x0 + 0.3 + i * 0.27
			one.beam(Vector3(x, SAND_Y, z + 0.5), Vector3(x, 1.75, z + 0.3), 0.045, WOOD)
			one.box(Vector3(x - 0.015, 1.5, z + 0.26), Vector3(x + 0.015, 1.8, z + 0.48), STEEL, true)
			one.box(Vector3(x - 0.02, 1.75, z + 0.27), Vector3(x + 0.02, 2.05, z + 0.31), STEEL, true)
		for i: int in 2:
			shield(one, Vector3(x0 + 1.65 + i * 0.75, 1.02 - 0.06 * i, z + 0.42), 0.34)
	_mark(one)
	m.append(one, Transform3D.IDENTITY)


## A round shield that looks towards +z.
static func shield(m: MeshBuilder, at: Vector3, radius: float) -> void:
	for i: int in 9:
		var y := (i - 4) / 4.5
		var w := sqrt(1.0 - y * y) * radius
		var h := radius / 9.0
		var p := at + Vector3(0, y * radius, 0)
		m.box(p + Vector3(-w, -h, 0), p + Vector3(w, h, 0.03), GOLD, true)
		if absf(y) < 0.8:
			var v := sqrt(0.66 - minf(y * y, 0.62)) * radius
			m.box(p + Vector3(-v, -h, 0.02), p + Vector3(v, h, 0.045), BLUE, true)
	m.box(at + Vector3(-0.09, -0.09, 0.04), at + Vector3(0.09, 0.09, 0.08), GOLD, true)
	for i: int in 8:
		var d := Vector3(cos(i * PI / 4.0), sin(i * PI / 4.0), 0) * radius * 0.52 + at
		m.box(d + Vector3(-0.022, -0.022, 0.04), d + Vector3(0.022, 0.022, 0.065), GOLD, true)


static func _lookout(m: MeshBuilder, detail: bool) -> void:
	var one := MeshBuilder.new()
	var r := TOWER.grow(GALLERY)
	var y := LOOKOUT
	one.box(Vector3(r.position.x, y - 0.22, r.position.y), Vector3(r.end.x, y - 0.12, r.end.y), WOOD, true)
	YardParts.floor_boards(one, r, y, detail)
	var c := r.get_center()
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			var x := c.x + sx * (r.size.x * 0.5 - 0.12)
			var z := c.y + sz * (r.size.y * 0.5 - 0.12)
			one.beam(Vector3(x, y, z), Vector3(x, TOWER_EAVE, z), 0.18, TIMBER)
			# brackets below
			one.beam(Vector3(c.x + sx * TOWER.size.x * 0.5, y - 0.95, z - sz * 0.35), Vector3(x + sx * 0.06, y - 0.22, z - sz * 0.35), 0.13, TIMBER)
			one.beam(Vector3(x - sx * 0.35, y - 0.95, c.y + sz * TOWER.size.y * 0.5), Vector3(x - sx * 0.35, y - 0.22, z + sz * 0.06), 0.13, TIMBER)
			if detail:
				one.beam(Vector3(x - sx * 0.6, TOWER_EAVE - 0.08, z), Vector3(x, TOWER_EAVE - 0.7, z), 0.1, WOOD)
				one.beam(Vector3(x, TOWER_EAVE - 0.08, z - sz * 0.6), Vector3(x, TOWER_EAVE - 0.7, z), 0.1, WOOD)
	for wall: int in 4:
		var f := HouseModels.Face.new(r, wall, -0.12)
		var a := f.at(-f.half, y, 0.0)
		var b := f.at(f.half, y, 0.0)
		one.beam(a + Vector3(0, TOWER_EAVE - y - 0.05, 0), b + Vector3(0, TOWER_EAVE - y - 0.05, 0), 0.18, TIMBER)
		one.beam(a + Vector3(0, RAIL, 0), b + Vector3(0, RAIL, 0), 0.12, LIGHT)
		if not detail:
			HouseModels._flat(one, f, -f.half, f.half, y, y + RAIL, 0.0, LIGHT)
			continue
		one.beam(a + Vector3(0, 0.14, 0), b + Vector3(0, 0.14, 0), 0.09, WOOD)
		for i: int in 13:
			var u := lerpf(-f.half, f.half, (i + 1.0) / 14.0)
			HouseModels._plate(one, f, u - 0.055, u + 0.055, y + 0.05, y + RAIL - 0.03, -0.03, 0.03, _tint(LIGHT, 0.9 + 0.1 * (i % 2)))
	# the beam of the bell
	one.beam(Vector3(r.position.x + 0.1, TOWER_EAVE - 0.05, c.y), Vector3(r.end.x - 0.1, TOWER_EAVE - 0.05, c.y), 0.17, TIMBER)
	_mark(one)
	m.append(one, Transform3D.IDENTITY)


## Four sides that meet in a point.
static func _cap(m: MeshBuilder, detail: bool, share: float) -> void:
	var c := TOWER.get_center()
	var half := TOWER.size.x * 0.5 + 0.48
	var rows := 8 if detail else 2
	for wall: int in 4:
		var f := HouseModels.Face.new(Rect2(c.x - 0.5, c.y - 0.5, 1, 1), wall, -0.5)
		var up := (f.n * (PEAK - TOWER_EAVE) + Vector3.UP * half).normalized()
		for i: int in rows:
			if i / float(rows) > share:
				break
			var a := half * (1.0 - i / float(rows))
			var b := half * (1.0 - (i + 1.0) / rows)
			var y0 := lerpf(TOWER_EAVE - 0.1, PEAK, i / float(rows))
			var y1 := lerpf(TOWER_EAVE - 0.1, PEAK, (i + 1.0) / rows)
			var n := maxi(ceili(a * 2.0 / 0.75), 1) if detail else 1
			for k: int in n:
				var p := lerpf(-1.0, 1.0, float(k) / n)
				var q := lerpf(-1.0, 1.0, (k + 1.0) / n)
				var tile := _tint(ROOF[floori(YardParts.dice(i * 5 + wall, k) * 2.99)], 0.95 + 0.1 * YardParts.dice(k, i))
				m.quad(f.at(p * a, y0 + 0.04, a), f.at(q * a, y0 + 0.04, a), f.at(q * b, y1, b), f.at(p * b, y1, b), up, tile)
			m.quad(f.at(-a, y0 - 0.05, a), f.at(a, y0 - 0.05, a), f.at(a, y0 + 0.04, a), f.at(-a, y0 + 0.04, a), f.n, _tint(ROOF[2], 0.8))
		m.quad(f.at(-half, TOWER_EAVE - 0.14, half), f.at(half, TOWER_EAVE - 0.14, half), f.at(0, TOWER_EAVE - 0.1, 0), f.at(0, TOWER_EAVE - 0.1, 0), Vector3.DOWN, _tint(WOOD, 0.75))
	if share >= 1.0:
		m.box(Vector3(c.x - 0.09, PEAK - 0.15, c.y - 0.09), Vector3(c.x + 0.09, PEAK + 0.12, c.y + 0.09), GOLD)
		m.box(Vector3(c.x - 0.035, PEAK, c.y - 0.035), Vector3(c.x + 0.035, PEAK + 1.35, c.y + 0.035), WOOD)
		m.box(Vector3(c.x - 0.07, PEAK + 1.35, c.y - 0.07), Vector3(c.x + 0.07, PEAK + 1.48, c.y + 0.07), GOLD, true)


# --- the yard -----------------------------------------------------------------------------------------------

static func _yard(m: MeshBuilder, detail: bool) -> void:
	_fence(m, detail)
	_box(m, detail)
	_target(m, detail)
	_brazier(m, detail)
	if not detail:
		return
	# a bench at the wall, barrels, oars somebody brought from the harbour
	var y := SAND_Y
	m.box(Vector3(4.95, y + 0.4, 2.78), Vector3(6.35, y + 0.46, 3.14), LIGHT, true)
	for x: float in [5.05, 6.15]:
		m.box(Vector3(x, y, 2.82), Vector3(x + 0.1, y + 0.4, 3.1), WOOD)
	PortMeshes._barrel(m, Vector3(6.55, y, 0.9))
	PortMeshes._barrel(m, Vector3(6.55, y, 0.25))
	PortMeshes._crate(m, Vector3(6.58, y, -0.6), 0.62)
	for s: int in [-1, 1]:
		m.beam(Vector3(6.38, y + 0.05, 1.9 + s * 0.45), Vector3(6.34, y + 2.1, 1.9 - s * 0.45), 0.07, HouseModels.PALE)
		m.box(Vector3(6.31, y + 1.7, 1.9 - s * 0.4 - 0.1), Vector3(6.37, y + 2.25, 1.9 - s * 0.4 + 0.1), HouseModels.PALE, true)
	# a lantern at the gate
	var g := Vector3(GATE - 1.25, y, 5.72)
	m.box(g + Vector3(-0.07, 0, -0.07), g + Vector3(0.07, 2.15, 0.07), TIMBER)
	m.beam(g + Vector3(0, 2.05, 0), g + Vector3(0.45, 2.05, 0), 0.08, TIMBER)
	_lantern(m, g + Vector3(0.38, 1.52, 0))


static func _fence(m: MeshBuilder, detail: bool) -> void:
	var line := func(a: Vector2, b: Vector2) -> void:
		var n := maxi(roundi(a.distance_to(b) / 1.3), 1)
		for i: int in n + 1:
			var p := a.lerp(b, i / float(n))
			m.box(Vector3(p.x - 0.07, 0, p.y - 0.07), Vector3(p.x + 0.07, 0.92, p.y + 0.07), WOOD)
			if detail:
				m.box(Vector3(p.x - 0.085, 0.9, p.y - 0.085), Vector3(p.x + 0.085, 0.97, p.y + 0.085), LIGHT, true)
		for y: float in [0.38, 0.72]:
			m.beam(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), 0.085, LIGHT)
	line.call(Vector2(-6.85, -0.6), Vector2(-6.85, 5.82))
	line.call(Vector2(-6.85, 5.82), Vector2(GATE - 1.25, 5.82))
	line.call(Vector2(3.85, 5.82), Vector2(3.85, 3.85))
	line.call(Vector2(3.85, 3.85), Vector2(6.85, 3.85))
	line.call(Vector2(6.85, 3.85), Vector2(6.85, -0.9))


## The sentry box: slanting stripes in blue and gold, a plank roof.
static func _box(m: MeshBuilder, detail: bool) -> void:
	var one := MeshBuilder.new()
	const W := 0.6
	const D := 0.42
	const H := 2.45
	var at := BOX
	one.box(at + Vector3(-W - 0.06, 0, -D - 0.06), at + Vector3(W + 0.06, 0.07, D + 0.1), WOOD)
	var walls: Array[Array] = [[Vector3(-W, 0, -D), Vector3(W, 0, -D), Vector3.FORWARD], [Vector3(-W, 0, -D), Vector3(-W, 0, D), Vector3.LEFT], [Vector3(W, 0, -D), Vector3(W, 0, D), Vector3.RIGHT]]
	var rows := 17 if detail else 1
	for w: Array in walls:
		var p: Vector3 = at + w[0]
		var q: Vector3 = at + w[1]
		var out: Vector3 = w[2]
		var long := p.distance_to(q)
		var cols := roundi(long / 0.075)
		for r: int in rows:
			var y0 := 0.07 + (H - 0.07) * r / rows
			var y1 := 0.07 + (H - 0.07) * (r + 1) / rows
			var k := 0
			while k < cols:
				var blue := posmod(floori((k + r * 1.9) / 6.0), 2) == 0
				var e := k + 1
				while detail and e < cols and (posmod(floori((e + r * 1.9) / 6.0), 2) == 0) == blue:
					e += 1
				if not detail:
					e = cols
				var a := p.lerp(q, float(k) / cols)
				var b := p.lerp(q, float(e) / cols)
				var c := BLUE if blue else GOLD
				one.quad(a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0), out, c)
				k = e
		one.quad(p - out * 0.06, q - out * 0.06, q - out * 0.06 + Vector3(0, H, 0), p - out * 0.06 + Vector3(0, H, 0), -out, _tint(LIGHT, 0.75))
	for s: int in [-1, 1]:
		one.box(at + Vector3(s * W - 0.05, 0, D - 0.05), at + Vector3(s * W + 0.05, H, D + 0.05), LIGHT)
		one.box(at + Vector3(s * W - 0.05, 0, -D - 0.05), at + Vector3(s * W + 0.05, H, -D + 0.05), LIGHT)
	# the front: striped posts, narrower at the top
	for r: int in 15 if detail else 0:
		var y0 := 0.07 + (H - 0.37) * r / 15.0
		var y1 := 0.07 + (H - 0.37) * (r + 1) / 15.0
		var w := 0.14 if r < 12 else 0.2 + 0.09 * (r - 12)
		for s: int in [-1, 1]:
			one.box(at + Vector3(minf(s * W, s * (W - w)), y0, D + 0.03), at + Vector3(maxf(s * W, s * (W - w)), y1, D + 0.07), BLUE if posmod(floori(r * s / 2.0), 2) == 0 else GOLD, true)
	one.box(at + Vector3(-W, H - 0.3, D - 0.03), at + Vector3(W, H, D + 0.03), BLUE, true)
	if detail:
		one.box(at + Vector3(-0.1, H - 0.25, D + 0.03), at + Vector3(0.1, H - 0.05, D + 0.09), GOLD, true)
	_mark(one)
	m.append(one, Transform3D.IDENTITY)
	var planks: Array[Color] = [LIGHT, _tint(LIGHT, 1.1), _tint(LIGHT, 0.9)]
	YardParts.roof(m, Rect2(at.x - W - 0.25, at.z - D - 0.2, W * 2.0 + 0.5, D * 2.0 + 0.45), H - 0.08, H + 0.55, true, planks, false)
	YardParts.gable(m, at.x, W, H - 0.02, H + 0.42, at.z + D, 1, true, BLUE)


## Straw in rings on three legs, before the west fence.
static func _target(m: MeshBuilder, detail: bool) -> void:
	var one := MeshBuilder.new()
	var at := TARGET + Vector3(0, TARGET_HIGH, 0)
	var rings: Array[Array] = [[0.55, STRAW[0]], [0.42, HouseModels.LINEN], [0.31, BLUE], [0.2, HouseModels.LINEN], [0.1, Color("#c93a32", 0.0)]]
	for i: int in rings.size():
		var radius: float = rings[i][0]
		var n := 8 if detail else 4
		for k: int in n:
			var y := (k + 0.5) / n * 2.0 - 1.0
			var w := sqrt(1.0 - y * y) * radius
			var x0 := -0.14 if i == 0 else 0.0
			one.box(at + Vector3(x0, y * radius - radius / n, -w), at + Vector3(0.05 + i * 0.008, y * radius + radius / n, w), rings[i][1], i == 0)
	for s: int in [-1, 1]:
		one.beam(at + Vector3(-0.05, 0.62, s * 0.08), TARGET + Vector3(0.12, 0, s * 0.62), 0.07, WOOD)
	one.beam(at + Vector3(-0.1, 0.62, 0), TARGET + Vector3(-0.42, 0, 0), 0.07, WOOD)
	m.append(one, Transform3D.IDENTITY)


static func _brazier(m: MeshBuilder, detail: bool) -> void:
	var at := FIRE
	for i: int in 4:
		var a := (i + 0.5) * PI * 0.5
		var d := Vector3(cos(a), 0, sin(a))
		m.beam(at + d * 0.36, at + d * 0.2 + Vector3(0, 0.62, 0), 0.05, IRON)
	m.box(at + Vector3(-0.3, 0.55, -0.3), at + Vector3(0.3, 0.6, 0.3), IRON, true)
	for i: int in 4:
		var f := HouseModels.Face.new(Rect2(at.x - 0.32, at.z - 0.32, 0.64, 0.64), i)
		for y: float in [0.6, 0.86]:
			m.beam(f.at(-0.32, y, 0), f.at(0.32, y, 0), 0.05, IRON)
		for k: int in 4 if detail else 0:
			m.beam(f.at(-0.24 + k * 0.16, 0.6, 0), f.at(-0.24 + k * 0.16, 0.86, 0), 0.03, IRON)
	m.box(at + Vector3(-0.26, 0.6, -0.26), at + Vector3(0.26, 0.74, 0.26), Color("#2a211c", 0.0))
	if detail:
		for i: int in 3:
			m.beam(at + Vector3(-0.25 + i * 0.2, 0.76, -0.2), at + Vector3(0.2 - i * 0.15, 0.84, 0.22), 0.09, WOOD)
		# firewood beside it
		for i: int in 5:
			m.beam(Vector3(2.75 + (i % 3) * 0.14, SAND_Y + 0.07 + 0.12 * floorf(i / 3.0), 2.7), Vector3(2.75 + (i % 3) * 0.14, SAND_Y + 0.07 + 0.12 * floorf(i / 3.0), 3.02), 0.12, _tint(LIGHT, 0.9 + 0.1 * (i % 2)))


## Below: a table with cards and mugs, benches, a stove, bunks with blue blankets and coats on pegs.
static func _guard_room(m: MeshBuilder) -> void:
	var one := MeshBuilder.new()
	var y := FLOOR
	var t := Vector3(0.7, y, -2.6)
	one.box(t + Vector3(-0.8, 0.7, -0.5), t + Vector3(0.8, 0.78, 0.5), LIGHT, true)
	for x: float in [-0.7, 0.7]:
		one.box(t + Vector3(x - 0.05, 0, -0.4), t + Vector3(x + 0.05, 0.7, 0.4), WOOD)
	for s: int in [-1, 1]:
		one.box(t + Vector3(-0.8, 0.38, s * 0.85 - 0.16), t + Vector3(0.8, 0.44, s * 0.85 + 0.16), WOOD, true)
		for x: float in [-0.65, 0.65]:
			one.box(t + Vector3(x - 0.05, 0, s * 0.85 - 0.12), t + Vector3(x + 0.05, 0.38, s * 0.85 + 0.12), WOOD)
	for i: int in 7:
		var p := t + Vector3(-0.5 + YardParts.dice(i, 8) * 1.0, 0.78, -0.32 + YardParts.dice(8, i) * 0.6)
		one.box(p, p + Vector3(0.09, 0.008 + i * 0.001, 0.13), HouseModels.LINEN if i % 3 else Color("#c93a32", 0.0))
	for i: int in 3:
		var p := t + Vector3(-0.6 + i * 0.55, 0.78, 0.25 - 0.4 * (i % 2))
		one.box(p, p + Vector3(0.12, 0.16, 0.12), WOOD)
	# bunks at the back wall, one above the other
	for i: int in 2:
		var x := -2.0 + i * 5.1
		for k: int in 2:
			var h := y + 0.32 + k * 0.95
			one.box(Vector3(x, h, -5.1), Vector3(x + 2.0, h + 0.1, -4.2), WOOD, true)
			one.box(Vector3(x + 0.05, h + 0.1, -5.05), Vector3(x + 1.95, h + 0.22, -4.25), HouseModels.LINEN)
			one.box(Vector3(x + 0.6, h + 0.2, -5.08), Vector3(x + 1.98, h + 0.27, -4.22), BLUE)
			one.box(Vector3(x + 0.1, h + 0.22, -4.95), Vector3(x + 0.5, h + 0.33, -4.35), HouseModels.LINEN)
		for px: float in [x, x + 1.94]:
			for pz: float in [-5.1, -4.26]:
				one.box(Vector3(px, y, pz), Vector3(px + 0.08, y + 1.9, pz + 0.08), TIMBER)
	one.box(Vector3(0.5, y, -5.1), Vector3(1.5, y + 0.55, -4.6), WOOD)
	one.box(Vector3(0.46, y + 0.5, -5.12), Vector3(1.54, y + 0.6, -4.57), IRON)
	# the stove
	one.box(Vector3(4.5, y, -3.6), Vector3(5.3, y + 0.85, -3.0), IRON)
	one.box(Vector3(4.65, y + 0.25, -3.0), Vector3(5.15, y + 0.55, -2.97), HouseModels.LAMP)
	one.box(Vector3(4.82, y + 0.85, -3.4), Vector3(4.98, STONE_TOP, -3.24), IRON)
	# cloaks on pegs in the side wing
	one.beam(Vector3(5.88, y + 1.75, -0.4), Vector3(5.88, y + 1.75, 2.2), 0.08, WOOD)
	for i: int in 4:
		var z := -0.2 + i * 0.65
		one.box(Vector3(5.62, y + 0.65, z - 0.16), Vector3(5.86, y + 1.7, z + 0.16), _tint(BLUE, 0.92 + 0.1 * (i % 2)), true)
		one.box(Vector3(5.6, y + 1.55, z - 0.12), Vector3(5.86, y + 1.76, z + 0.12), HouseModels.LINEN if i == 2 else GOLD, true)
	_mark(one)
	m.append(one, Transform3D.IDENTITY)


# --- what moves (WatchView) ---------------------------------------------------------------------------------

## A dummy of straw on its post, the ground at the origin; it is hit from +z. The first wears a bucket for a helmet.
static func dummy(which: int) -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.06, 0, -0.06), Vector3(0.06, 1.05, 0.06), WOOD)
	m.beam(Vector3(-0.62, 1.22, 0), Vector3(0.62, 1.22, 0), 0.09, WOOD)
	for i: int in 6:
		var w := [0.2, 0.25, 0.27, 0.27, 0.29, 0.26][i] as float
		m.box(Vector3(-w, 0.62 + i * 0.125, -w * 0.72), Vector3(w, 0.755 + i * 0.125, w * 0.72), STRAW[i % 3], true)
	for y: float in [0.8, 1.12]:
		m.box(Vector3(-0.29, y, -0.21), Vector3(0.29, y + 0.05, 0.21), HouseModels.ROPE, true)
	for s: int in [-1, 1]:
		m.box(Vector3(minf(s * 0.26, s * 0.6), 1.13, -0.09), Vector3(maxf(s * 0.26, s * 0.6), 1.31, 0.09), STRAW[1], true)
		m.box(Vector3(minf(s * 0.56, s * 0.68), 1.09, -0.12), Vector3(maxf(s * 0.56, s * 0.68), 1.35, 0.12), STRAW[2], true)
	for i: int in 5:
		m.box(Vector3(-0.18 + i * 0.08, 0.46 + 0.05 * (i % 2), -0.03 + 0.04 * (i % 2)), Vector3(-0.13 + i * 0.08, 0.64, 0.04 + 0.04 * (i % 2)), STRAW[i % 3], true)
	m.box(Vector3(-0.17, 1.4, -0.15), Vector3(0.17, 1.74, 0.15), SACKING, true)
	m.box(Vector3(-0.12, 1.36, -0.11), Vector3(0.12, 1.41, 0.11), HouseModels.ROPE, true)
	# a face somebody painted who can do anything but paint
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.07 - 0.03, 1.58 + 0.015 * s, 0.15), Vector3(s * 0.07 + 0.03, 1.64 + 0.015 * s, 0.158), HouseModels.HOLE, true)
	for i: int in 5:
		m.box(Vector3(-0.1 + i * 0.04, 1.49 - (0.02 if i in [1, 2, 3] else 0.0), 0.15), Vector3(-0.06 + i * 0.04, 1.51 - (0.02 if i in [1, 2, 3] else 0.0), 0.158), HouseModels.HOLE, true)
	if which == 0:
		# worn a little to one side
		var one := MeshBuilder.new()
		one.box(Vector3(-0.21, 0.0, -0.19), Vector3(0.21, 0.27, 0.19), Color("#8f9498", 0.0), true)
		for y: float in [0.0, 0.22]:
			one.box(Vector3(-0.225, y, -0.205), Vector3(0.225, y + 0.05, 0.205), Color("#6d7276", 0.0), true)
		one.beam(Vector3(-0.23, 0.02, 0), Vector3(-0.1, -0.12, 0.2), 0.025, IRON)
		m.append(one, Transform3D(Basis(Vector3.BACK, 0.13), Vector3(0.02, 1.68, 0)))
	else:
		m.box(Vector3(-0.3, 0.7, -0.22), Vector3(0.3, 1.18, 0.23), Color("#8a4636", 0.0), true)
		m.box(Vector3(-0.16, 1.72, -0.14), Vector3(0.16, 1.8, 0.14), STRAW[2], true)
		m.box(Vector3(-0.06, 0.92, 0.23), Vector3(0.1, 1.06, 0.236), Color("#d8c29a", 0.0), true)
	return m.build()


## The bell with its beam, hanging from the origin.
static func bell() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.3, -0.1, -0.05), Vector3(0.3, 0.0, 0.05), TIMBER, true)
	for r: Array in [[-0.2, -0.1, 0.09], [-0.3, -0.2, 0.17], [-0.48, -0.3, 0.2], [-0.56, -0.48, 0.25], [-0.62, -0.56, 0.29]]:
		var w: float = r[2]
		m.box(Vector3(-w, r[0], -w * 0.8), Vector3(w, r[1], w * 0.8), BRONZE, true)
		m.box(Vector3(-w * 0.8, r[0], -w), Vector3(w * 0.8, r[1], w), BRONZE, true)
	m.box(Vector3(-0.05, -0.72, -0.05), Vector3(0.05, -0.6, 0.05), IRON, true)
	m.box(Vector3(-0.012, -1.5, -0.012), Vector3(0.012, -0.7, 0.012), HouseModels.ROPE)
	return m.build()


## The pennant from the pole: blue with a golden edge and sun, getting narrower.
static func pennant() -> ArrayMesh:
	var m := MeshBuilder.new()
	const N := 15
	for i: int in N:
		var z0 := i * 0.1
		var h := 0.62 * (1.0 - i / float(N)) + 0.05
		var rows := 7
		for r: int in rows:
			var y0 := -0.33 + h * 0.5 - h * r / rows
			var y1 := -0.33 + h * 0.5 - h * (r + 1) / rows
			var sun := absf(i - 3.5) < 2.0 and r in [2, 3, 4] and (absf(i - 3.5) < 1.0 or r == 3)
			var c := GOLD if r == 0 or r == rows - 1 or i == 0 or sun else BLUE
			m.quad(Vector3(0, y0, z0), Vector3(0, y0, z0 + 0.1), Vector3(0, y1, z0 + 0.1), Vector3(0, y1, z0), Vector3.RIGHT, c)
	return m.build()


## One tongue of fire over the brazier.
static func tongue(which: int) -> ArrayMesh:
	var m := MeshBuilder.new()
	var w := 0.17 - 0.03 * which
	m.box(Vector3(-w, 0.0, -w), Vector3(w, 0.2, w), Color("#e8873a", 0.0), true)
	m.box(Vector3(-w * 0.65, 0.16, -w * 0.65), Vector3(w * 0.65, 0.36, w * 0.65), Color("#ffb84a", 0.0), true)
	m.box(Vector3(-w * 0.3, 0.34, -w * 0.3), Vector3(w * 0.3, 0.52, w * 0.3), Color("#ffe39a", 0.0), true)
	return m.build()


## A small robin with nothing better to do, its feet at the origin.
static func robin() -> ArrayMesh:
	var m := MeshBuilder.new()
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.02 - 0.006, 0, -0.006), Vector3(s * 0.02 + 0.006, 0.05, 0.006), Color("#4a4038", 0.0))
		m.box(Vector3(s * 0.05 - 0.01, 0.06, -0.09), Vector3(s * 0.05 + 0.01, 0.12, 0.03), Color("#5f5340", 0.0), true)
		m.box(Vector3(s * 0.041 - 0.003, 0.17, 0.06), Vector3(s * 0.041 + 0.003, 0.19, 0.08), HouseModels.HOLE, true)
	m.box(Vector3(-0.05, 0.045, -0.08), Vector3(0.05, 0.14, 0.06), Color("#7a6a50", 0.0), true)
	m.box(Vector3(-0.042, 0.04, 0.0), Vector3(0.042, 0.15, 0.075), Color("#e0672c", 0.0), true)
	m.box(Vector3(-0.04, 0.13, 0.0), Vector3(0.04, 0.21, 0.09), Color("#7a6a50", 0.0), true)
	m.box(Vector3(-0.03, 0.12, 0.05), Vector3(0.03, 0.17, 0.094), Color("#e0672c", 0.0), true)
	m.box(Vector3(-0.012, 0.155, 0.09), Vector3(0.012, 0.175, 0.13), Color("#4a4038", 0.0), true)
	m.box(Vector3(-0.022, 0.08, -0.18), Vector3(0.022, 0.1, -0.07), Color("#4e4434", 0.0), true)
	return m.build()
