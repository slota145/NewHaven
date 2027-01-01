class_name KeepModels
extends RefCounted
## The donjon after assets/concepts/military/castle_keep: a high block with a timber storey and a blue roof, a round turret at its
## corner, a lower wing with a battlemented terrace over the hall, and a flight of steps up to the door. Looking inside one
## sees the hall and, up there, the king's room. Same local space as BuildingModels (+z = the front).

const TALL := Rect2(-6.0, -5.5, 7.0, 7.0)
const WING := Rect2(1.0, -5.5, 5.0, 10.0)
## Floor of the hall and the door, of the terrace, of the king's room; the eaves and the tip of the roof.
const FLOOR := 1.75
const TERRACE := 5.3
const ROYAL := 6.6
const EAVE := 9.3
const PEAK := 13.3
const LEAN := 0.42
const SILL := 7.55
## The walls of the hall are cut here to look inside.
const CUT := 3.1
const TURRET := Vector2(-4.95, 1.05)
const ROUND := 1.5
const TURRET_TOP := 10.9
const TURRET_TIP := 15.0
const DOOR_X := -1.0
const STEPS := Rect2(-1.95, 3.0, 1.9, 2.35)
const LANDING := Rect2(-2.35, 1.5, 3.35, 1.5)
const HATCH := Vector3(5.15, FLOOR, -4.3)
const BENCH := Rect2(2.3, 4.72, 1.7, 0.42)
const SEAT := 0.45
const TABLE := Rect2(3.0, -2.6, 1.15, 4.0)
const FLAG := Vector3(-2.5, PEAK, -2.0)

const SLATE := TowerModels.SLATE
const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const TIMBER := HouseModels.TIMBER
const IRON := HouseModels.IRON
const BLUE := Color("#24407e", 0.0)
const GOLD := Color("#e3b23f", 0.0)
const WHITE := Color("#efe8d8", 0.0)
const ORANGE := Color("#ff9d3c", 0.04)

static var _kept: Dictionary[String, ArrayMesh] = {}


static func has(def: BuildingDef) -> bool:
	return def.id == Garrison.KEEP


static func _tint(c: Color, k: float) -> Color:
	return YardParts.tint(c, k)


## The stones of everywhere in the grey of the walls around the castle.
static func grey(m: MeshBuilder, from := 0) -> void:
	for i: int in range(from, m.colors.size()):
		var c := m.colors[i]
		var k := c.get_luminance() / 0.53
		var s := WallsView.STONE[1]
		m.colors[i] = Color(minf(s.r * k, 1.0), minf(s.g * k, 1.0), minf(s.b * k, 1.0), c.a)


static func block(m: MeshBuilder, lo: Vector3, hi: Vector3, detail: bool, salt: int) -> void:
	var one := MeshBuilder.new()
	YardParts.block(one, lo, hi, detail, salt)
	grey(one)
	m.append(one, Transform3D.IDENTITY)


static func stones(m: MeshBuilder, a: Vector2, b: Vector2, y0: float, y1: float, out: Vector3, detail: bool, salt: int) -> void:
	var one := MeshBuilder.new()
	YardParts.stones(one, a, b, y0, y1, out, detail, salt)
	grey(one)
	m.append(one, Transform3D.IDENTITY)


## Meshes made for the castle have another meaning of alpha: here everything but glass is plain.
static func plain(m: MeshBuilder, from := 0) -> void:
	for i: int in range(from, m.colors.size()):
		if m.colors[i].a > 0.3:
			m.colors[i].a = 0.0


static func finished(b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var key := "%d %s %.1f" % [b.base_height - b.ground_low, detail, alpha]
	if not _kept.has(key):
		var m := MeshBuilder.new()
		_ground(m, b, detail)
		_low(m, detail, 1.0, TERRACE)
		_front(m, detail)
		_terrace(m, detail)
		_royal_low(m, detail)
		_royal_high(m, detail)
		_roof(m, detail, 1.0)
		_turret(m, detail, 1.0)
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
	_low(m, true, clampf(progress / 0.5, 0.06, 1.0), TERRACE)
	_turret(m, true, clampf(progress / 0.7, 0.06, 0.99))
	if progress > 0.35:
		_front(m, true)
	if progress > 0.52:
		_terrace(m, true)
	if progress > 0.6:
		_royal_low(m, true)
	if progress > 0.72:
		_royal_high(m, true)
	if progress > 0.8:
		_roof(m, true, clampf((progress - 0.8) / 0.19, 0.12, 0.98))
	# a wooden crane beside it, blocks and sacks
	m.beam(Vector3(-5.6, 0, 3.6), Vector3(-5.6, 5.0, 3.6), 0.22, LIGHT)
	m.beam(Vector3(-5.6, 4.7, 3.6), Vector3(-3.6, 6.0, 3.0), 0.16, LIGHT)
	m.beam(Vector3(-3.7, 5.9, 3.05), Vector3(-3.7, 2.2, 3.05), 0.04, Color("#b99c62", 0.0))
	m.box(Vector3(-4.05, 1.75, 2.75), Vector3(-3.35, 2.2, 3.35), HouseModels.STONES[3], true)
	for i: int in 5:
		m.box(Vector3(2.0 + i * 0.75, 0, 4.9 + 0.1 * (i % 2)), Vector3(2.6 + i * 0.75, 0.36, 5.4), _tint(HouseModels.STONES[i % 4], 1.15))
	PortMeshes._sacks(m, Vector3(-3.0, 0, 4.9))
	return m.build()


## The roofs and the upper walls go away: below is the hall, and up in the block the room that waits for the king.
static func parts(b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_low(base, true, 1.0, CUT)
	_front(base, true)
	_royal_low(base, true)
	_hall(base)
	_royal_room(base)
	_turret_below(base, true, ROYAL)
	_mark(base)
	var roof := MeshBuilder.new()
	_wing_walls(roof, true, CUT, TERRACE, 1.0)
	_terrace(roof, true)
	_royal_high(roof, true)
	_roof(roof, true, 1.0)
	_turret(roof, true, 1.0)
	var walls: Array[ArrayMesh] = []
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func _mark(m: MeshBuilder) -> void:
	for i: int in m.colors.size():
		if is_zero_approx(m.colors[i].a):
			m.colors[i].a = BuildingModels.INSIDE


static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var low := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.1
	for r: Rect2 in [Rect2(-6.4, -5.9, 12.8, 8.9), Rect2(-3.4, 3.0, 9.8, 2.95)] as Array[Rect2]:
		m.box(Vector3(r.position.x, low, r.position.y), Vector3(r.end.x, 0.03, r.end.y), _tint(WallsView.JOINT, 1.0))
		var step := 0.8 if detail else 3.2
		var i := 0
		var z := r.position.y
		while z < r.end.y - 0.01:
			var x := r.position.x
			while x < r.end.x - 0.01:
				var c := WallsView.PAVING[floori(YardParts.dice(i, 17) * 2.99)]
				m.level(Vector2(x + 0.02, z + 0.02), Vector2(minf(x + step, r.end.x) - 0.02, minf(z + step, r.end.y) - 0.02), 0.05, Color(c.r, c.g, c.b, 0.0))
				x += step
				i += 1
			z += step


static func _wing_walls(m: MeshBuilder, detail: bool, y0: float, y1: float, up: float) -> void:
	var a := WING.position
	var b := WING.end
	var top := lerpf(y0, y1, up)
	stones(m, Vector2(a.x, b.y), b, y0, top, Vector3.BACK, detail, 11)
	stones(m, Vector2(b.x, a.y), b, y0, top, Vector3.RIGHT, detail, 14)
	stones(m, a, Vector2(b.x, a.y), y0, top, Vector3.FORWARD, detail, 17)
	stones(m, Vector2(a.x, TALL.end.y), Vector2(a.x, b.y), y0, top, Vector3.LEFT, detail, 23)
	# thick, and seen from the inside too
	var inner := WING.grow(-0.42)
	for side: Array in [[Vector2(inner.position.x, inner.end.y), inner.end, Vector3.FORWARD], [Vector2(inner.end.x, inner.position.y), inner.end, Vector3.LEFT],
			[inner.position, Vector2(inner.end.x, inner.position.y), Vector3.BACK], [inner.position, Vector2(inner.position.x, inner.end.y), Vector3.RIGHT]]:
		var p: Vector2 = side[0]
		var q: Vector2 = side[1]
		m.quad(Vector3(p.x, maxf(y0, FLOOR), p.y), Vector3(q.x, maxf(y0, FLOOR), q.y), Vector3(q.x, top, q.y), Vector3(p.x, top, p.y), side[2], Color(0.66, 0.64, 0.6, 0.0))
	for r: Rect2 in [Rect2(a.x, a.y, 0.42, WING.size.y), Rect2(b.x - 0.42, a.y, 0.42, WING.size.y), Rect2(a.x, a.y, WING.size.x, 0.42), Rect2(a.x, b.y - 0.42, WING.size.x, 0.42)] as Array[Rect2]:
		m.level(r.position, r.end, top, Color(0.74, 0.73, 0.7, 0.0))


## The stone below: both blocks with a broad foot, lighter corners, slits and windows.
static func _low(m: MeshBuilder, detail: bool, up: float, wing_top: float) -> void:
	var high := maxf(ROYAL * up, 0.3)
	block(m, Vector3(TALL.position.x, 0, TALL.position.y), Vector3(TALL.end.x, high, TALL.end.y), detail, 31)
	_wing_walls(m, detail, 0.0, wing_top, minf(up * ROYAL / TERRACE, 1.0) if up < 1.0 else 1.0)
	for r: Rect2 in [TALL, WING] as Array[Rect2]:
		var g := r.grow(0.16)
		var f := minf(0.62, high)
		if r == TALL:
			block(m, Vector3(g.position.x, 0, g.position.y), Vector3(r.end.x, f, g.end.y), detail, 37)
		else:
			for side: Array in [[Vector3(g.position.x, 0, r.end.y), Vector3(g.end.x, f, g.end.y)], [Vector3(r.end.x, 0, g.position.y), Vector3(g.end.x, f, g.end.y)], [Vector3(r.position.x, 0, g.position.y), Vector3(g.end.x, f, r.position.y)]]:
				block(m, side[0], side[1], detail, 41)
	if up < 1.0:
		return
	if detail:
		_corners(m, Vector2(TALL.position.x, TALL.position.y), Vector2(-1, -1), 0.7, ROYAL - 0.1)
		_corners(m, WING.end, Vector2(1, 1), 0.7, wing_top - 0.2)
		_corners(m, Vector2(WING.end.x, WING.position.y), Vector2(1, -1), 0.7, wing_top - 0.2)
		_corners(m, Vector2(WING.position.x, WING.end.y), Vector2(-1, 1), 0.7, wing_top - 0.2)
	var wing_f := HouseModels.Face.new(WING, 1)
	for spot: Array in [[Vector3(2.35, 0, 4.5), Vector3.BACK], [Vector3(4.65, 0, 4.5), Vector3.BACK], [Vector3(6, 0, 1.9), Vector3.RIGHT], [Vector3(6, 0, -1.2), Vector3.RIGHT], [Vector3(6, 0, -3.9), Vector3.RIGHT]]:
		if wing_top > 4.0:
			_arched(m, spot[0], spot[1], 2.75, 4.0, 0.72, detail)
	for spot: Array in [[Vector3(-6, 0, -2.2), Vector3.LEFT], [Vector3(-6, 0, -4.3), Vector3.LEFT], [Vector3(-4.4, 0, -5.5), Vector3.FORWARD], [Vector3(-1.2, 0, -5.5), Vector3.FORWARD], [Vector3(3.5, 0, -5.5), Vector3.FORWARD]]:
		for y: float in [2.3, 4.7]:
			if spot[0].x < 3.0 or y + 1.0 < wing_top:
				_slit(m, spot[0], spot[1], y)
	if detail and wing_f != null:
		# a little door to the cellar with the barrels
		_low_door(m, Vector3(5.2, 0, WING.end.y))
		for i: int in 2:
			_slit(m, Vector3(-3.1, 0, TALL.end.y), Vector3.BACK, 2.2 + i * 2.1)
		# ivy on the side nobody sweeps
		for i: int in 34:
			var y := 0.2 + 3.6 * YardParts.dice(i, 3)
			var w := 1.5 * (1.0 - y / 4.6)
			var x := TALL.position.x + 0.9 + w * (YardParts.dice(i, 8) - 0.3)
			m.box(Vector3(x - 0.17, y, TALL.position.y - 0.12), Vector3(x + 0.17, y + 0.26, TALL.position.y + 0.02), HouseModels.GREEN if i % 3 else HouseModels.GREEN_DARK, true)


static func _corners(m: MeshBuilder, at: Vector2, out: Vector2, from: float, to: float) -> void:
	var i := 0
	var y := from
	while y < to:
		var w := 0.62 if i % 2 else 0.36
		var d := 0.98 - w
		var lo := Vector3(minf(at.x + out.x * 0.05, at.x - out.x * w), y, minf(at.y + out.y * 0.05, at.y - out.y * d))
		var hi := Vector3(maxf(at.x + out.x * 0.05, at.x - out.x * w), minf(y + 0.4, to), maxf(at.y + out.y * 0.05, at.y - out.y * d))
		m.box(lo, hi, Color(WallsView.COPING, 0.0) if i % 2 else _tint(Color(WallsView.COPING, 0.0), 0.95), true)
		y += 0.44
		i += 1


static func _slit(m: MeshBuilder, at: Vector3, out: Vector3, y: float) -> void:
	var along := Vector3(out.z, 0, -out.x).abs()
	var o := out.abs()
	var mid := at + Vector3(0, y, 0) + out * 0.02
	m.box(mid - along * 0.26 - o * 0.05 - Vector3(0, 0.1, 0), mid + along * 0.26 + o * 0.05 + Vector3(0, 1.1, 0), Color(WallsView.COPING, 0.0), true)
	mid += out * 0.02
	m.box(mid - along * 0.1 - o * 0.05, mid + along * 0.1 + o * 0.05 + Vector3(0, 0.98, 0), Color("#25272c", 0.0), true)


## A window with a round head in a frame of pale stone.
static func _arched(m: MeshBuilder, at: Vector3, out: Vector3, y0: float, y1: float, wide: float, detail: bool) -> void:
	var along := Vector3(out.z, 0, -out.x).abs()
	var o := out.abs()
	var h := wide * 0.5
	m.box(at - along * (h + 0.14) - o * 0.07 + Vector3(0, y0 - 0.16, 0), at + along * (h + 0.14) + o * 0.07 + Vector3(0, y1, 0), Color(WallsView.COPING, 0.0), true)
	m.box(at - along * (h * 0.66 + 0.14) - o * 0.07 + Vector3(0, y1, 0), at + along * (h * 0.66 + 0.14) + o * 0.07 + Vector3(0, y1 + 0.34, 0), Color(WallsView.COPING, 0.0), true)
	m.box(at - along * h - o * 0.09 + Vector3(0, y0, 0), at + along * h + o * 0.09 + Vector3(0, y1, 0), HouseModels.PANE, true)
	m.box(at - along * h * 0.66 - o * 0.09 + Vector3(0, y1, 0), at + along * h * 0.66 + o * 0.09 + Vector3(0, y1 + 0.2, 0), HouseModels.PANE, true)
	if detail:
		m.box(at - along * 0.03 - o * 0.11 + Vector3(0, y0, 0), at + along * 0.03 + o * 0.11 + Vector3(0, y1 + 0.2, 0), TIMBER, true)
		for k: int in 2:
			var y := lerpf(y0, y1, (k + 1) / 3.0)
			m.box(at - along * h - o * 0.11 + Vector3(0, y - 0.02, 0), at + along * h + o * 0.11 + Vector3(0, y + 0.03, 0), TIMBER, true)


static func _low_door(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.62, 0, -0.03), at + Vector3(0.62, 1.25, 0.2), Color(WallsView.COPING, 0.0))
	m.box(at + Vector3(-0.4, 1.25, -0.03), at + Vector3(0.4, 1.45, 0.2), Color(WallsView.COPING, 0.0))
	for i: int in 4:
		m.box(at + Vector3(-0.46 + i * 0.23, 0.03, 0), at + Vector3(-0.25 + i * 0.23, 1.12 + (0.14 if i in [1, 2] else 0.0), 0.24), _tint(WOOD, 0.92 + 0.08 * (i % 2)))
	for y: float in [0.3, 0.85]:
		m.box(at + Vector3(-0.46, y, 0.2), at + Vector3(0.44, y + 0.07, 0.27), IRON)


## The steps, the landing with its parapet, the door under the balcony, and what stands below.
static func _front(m: MeshBuilder, detail: bool) -> void:
	var l := LANDING
	block(m, Vector3(l.position.x, 0, l.position.y), Vector3(l.end.x, FLOOR, l.end.y), detail, 52)
	m.box(Vector3(l.position.x - 0.05, FLOOR - 0.1, l.position.y), Vector3(l.end.x, FLOOR, l.end.y + 0.05), Color(WallsView.COPING, 0.0))
	var s := STEPS
	var n := 7
	for i: int in n:
		var y := FLOOR * (n - i) / (n + 1.0)
		var z := lerpf(s.position.y, s.end.y, float(i) / n)
		m.box(Vector3(s.position.x, 0, z), Vector3(s.end.x, y, lerpf(s.position.y, s.end.y, (i + 1.0) / n)), Color(WallsView.COPING, 0.0) if i % 2 else _tint(Color(WallsView.COPING, 0.0), 0.94))
	# cheeks that go down with the steps
	for side: float in [s.position.x - 0.3, s.end.x]:
		for i: int in 4:
			var y := (FLOOR + 0.35) * (4 - i) / 4.0 + 0.12
			block(m, Vector3(side, 0, lerpf(s.position.y, s.end.y, i / 4.0)), Vector3(side + 0.3, y, lerpf(s.position.y, s.end.y, (i + 1) / 4.0)), detail, 55 + i)
	# a parapet on the landing, open to the steps
	for r: Rect2 in [Rect2(l.position.x, l.position.y, 0.26, l.size.y), Rect2(s.end.x + 0.3, l.end.y - 0.26, l.end.x - s.end.x - 0.3, 0.26)] as Array[Rect2]:
		block(m, Vector3(r.position.x, FLOOR, r.position.y), Vector3(r.end.x, FLOOR + 0.72, r.end.y), detail, 58)
		m.box(Vector3(r.position.x - 0.04, FLOOR + 0.72, r.position.y - 0.04), Vector3(r.end.x + 0.04, FLOOR + 0.84, r.end.y + 0.04), Color(WallsView.COPING, 0.0))
	# the door: oak, iron and a round head
	var z := TALL.end.y
	for k: int in 3:
		var w: float = [0.82, 0.68, 0.42][k]
		var y0: float = [0.0, 1.75, 2.1][k]
		var y1: float = [1.75, 2.1, 2.35][k]
		m.box(Vector3(DOOR_X - w - 0.2, FLOOR + y0, z - 0.04), Vector3(DOOR_X + w + 0.2, FLOOR + y1 + (0.17 if k == 2 else 0.0), z + 0.08), Color(WallsView.COPING, 0.0))
		m.box(Vector3(DOOR_X - w, FLOOR + y0, z), Vector3(DOOR_X + w, FLOOR + y1, z + 0.12), _tint(WOOD, 0.95))
	var plank := 0
	while detail and plank < 6:
		var x := DOOR_X - 0.68 + plank * 0.27
		m.box(Vector3(x - 0.012, FLOOR, z + 0.11), Vector3(x + 0.012, FLOOR + 2.0, z + 0.13), _tint(WOOD, 0.6))
		plank += 1
	for y: float in [0.45, 1.5]:
		m.box(Vector3(DOOR_X - 0.8, FLOOR + y, z + 0.11), Vector3(DOOR_X + 0.66, FLOOR + y + 0.1, z + 0.16), IRON)
	m.box(Vector3(DOOR_X + 0.5, FLOOR + 1.0, z + 0.12), Vector3(DOOR_X + 0.62, FLOOR + 1.16, z + 0.22), GOLD)
	if not detail:
		return
	var from := m.colors.size()
	TowerModels.lantern(m, Vector3(DOOR_X - 1.35, FLOOR + 1.9, z), 1.0)
	TowerModels.lantern(m, Vector3(DOOR_X + 1.35, FLOOR + 1.9, z), 1.0)
	plain(m, from)
	# the bench where helmets are polished, a tub with flowers, a barrel with a bucket on it
	var b := BENCH
	m.box(Vector3(b.position.x, SEAT - 0.08, b.position.y), Vector3(b.end.x, SEAT, b.end.y), LIGHT, true)
	for x: float in [b.position.x + 0.12, b.end.x - 0.24]:
		m.box(Vector3(x, 0.05, b.position.y + 0.05), Vector3(x + 0.12, SEAT - 0.08, b.end.y - 0.05), WOOD)
	PortMeshes._barrel(m, Vector3(1.5, 0.05, 4.95))
	PortMeshes._bucket(m, Vector3(1.5, 0.9, 4.95))
	for i: int in 7:
		var p := Vector3(-3.1 + 0.18 * (i % 3), 0.42, 3.55 + 0.2 * floorf(i / 3.0))
		m.box(p + Vector3(-0.09, 0, -0.09), p + Vector3(0.09, 0.18 + 0.1 * (i % 2), 0.09), HouseModels.GREEN if i % 2 else HouseModels.GREEN_DARK)
		m.box(p + Vector3(-0.05, 0.2 + 0.1 * (i % 2), -0.05), p + Vector3(0.05, 0.3 + 0.1 * (i % 2), 0.05), [Color("#c93a32", 0.0), WHITE, GOLD][i % 3])
	m.box(Vector3(-3.25, 0.05, 3.4), Vector3(-2.6, 0.44, 4.1), LIGHT)


## Battlements from a to b: a breast wall and teeth; out: the side they look to.
static func battlements(m: MeshBuilder, a: Vector2, b: Vector2, y: float, out: Vector2, detail: bool) -> void:
	var along := (b - a).normalized()
	var long := a.distance_to(b)
	var n := maxi(roundi(long / 0.62), 1) | 1
	for i: int in n:
		var p := a + along * long * i / n
		var q := a + along * long * (i + 1.0) / n
		var inner := p - out * 0.34
		var lo := Vector3(minf(minf(p.x, q.x), inner.x), y - 0.45, minf(minf(p.y, q.y), inner.y))
		var hi := Vector3(maxf(maxf(p.x, q.x), inner.x), 0, maxf(maxf(p.y, q.y), inner.y))
		var tooth := i % 2 == 0
		hi.y = y + (1.15 if tooth else 0.55)
		var c := WallsView.STONE[(i * 3) % 5]
		m.box(lo, hi, Color(c.r, c.g, c.b, 0.0))
		if detail:
			m.box(Vector3(lo.x - 0.03, hi.y, lo.z - 0.03), Vector3(hi.x + 0.03, hi.y + 0.1, hi.z + 0.03), Color(WallsView.COPING, 0.0))
			if tooth:
				# the stones that carry it
				var mid := (p + q) * 0.5 - out * 0.1
				m.box(Vector3(mid.x - 0.12, y - 0.85, mid.y - 0.12), Vector3(mid.x + 0.12, y - 0.45, mid.y + 0.12), Color(WallsView.CORBEL, 0.0), true)


static func _terrace(m: MeshBuilder, detail: bool) -> void:
	var r := WING
	var step := 0.9 if detail else 5.0
	var i := 0
	var z := r.position.y
	while z < r.end.y - 0.01:
		var x := r.position.x
		while x < r.end.x - 0.01:
			var c := WallsView.PAVING[floori(YardParts.dice(i, 21) * 2.99)]
			m.level(Vector2(x, z), Vector2(minf(x + step, r.end.x), minf(z + step, r.end.y)), TERRACE, Color(c.r, c.g, c.b, 0.0))
			x += step
			i += 1
		z += step
	m.quad(Vector3(r.position.x, TERRACE - 0.2, r.position.y), Vector3(r.end.x, TERRACE - 0.2, r.position.y), Vector3(r.end.x, TERRACE - 0.2, r.end.y), Vector3(r.position.x, TERRACE - 0.2, r.end.y), Vector3.DOWN, _tint(WOOD, 0.8))
	var o := r.grow(0.12)
	battlements(m, Vector2(r.position.x, o.end.y), o.end, TERRACE, Vector2(0, 1), detail)
	battlements(m, Vector2(o.end.x, o.position.y), o.end, TERRACE, Vector2(1, 0), detail)
	battlements(m, Vector2(r.position.x, o.position.y), Vector2(o.end.x, o.position.y), TERRACE, Vector2(0, -1), detail)
	battlements(m, Vector2(o.position.x, 2.2), Vector2(o.position.x, o.end.y), TERRACE, Vector2(-1, 0), detail)
	if not detail:
		return
	var from := m.colors.size()
	TowerModels._banner(m, Vector3(3.5, 5.0, WING.end.y + 0.1), 0.95, 2.1)
	plain(m, from)
	# the trapdoor stands open; a brazier for cold nights and a basket with apples for the gulls, unofficially
	m.box(Vector3(HATCH.x - 0.42, TERRACE, HATCH.z - 0.5), Vector3(HATCH.x + 0.42, TERRACE + 0.03, HATCH.z + 0.4), Color("#2b2622", 0.0))
	m.box(Vector3(HATCH.x - 0.45, TERRACE, HATCH.z - 0.62), Vector3(HATCH.x + 0.45, TERRACE + 0.85, HATCH.z - 0.54), LIGHT, true)
	PortMeshes._crate(m, Vector3(2.0, TERRACE, -4.4), 0.7)
	PortMeshes._barrel(m, Vector3(2.9, TERRACE, -4.6))
	PortMeshes._coil(m, Vector3(5.2, TERRACE, 0.9), 0.3)


## Half-timbered walls that lean out over the stone; the balcony before them.
static func _upper_walls(m: MeshBuilder, detail: bool, y0: float, y1: float) -> void:
	var r := TALL.grow(LEAN)
	for side: Array in [[Vector2(r.position.x, r.end.y), r.end, Vector3.BACK], [Vector2(r.end.x, r.position.y), r.end, Vector3.RIGHT],
			[r.position, Vector2(r.end.x, r.position.y), Vector3.FORWARD], [r.position, Vector2(r.position.x, r.end.y), Vector3.LEFT]]:
		var a: Vector2 = side[0]
		var b: Vector2 = side[1]
		var out: Vector3 = side[2]
		var p := Vector3(a.x, 0, a.y)
		var q := Vector3(b.x, 0, b.y)
		var along := (q - p).normalized()
		var long := p.distance_to(q)
		var high := Vector3(0, y1, 0)
		var low := Vector3(0, y0, 0)
		m.quad(p + low, q + low, q + high, p + high, out, HouseModels.PLASTER)
		m.quad(p - out * 0.16 + low, q - out * 0.16 + low, q - out * 0.16 + high, p - out * 0.16 + high, -out, _tint(HouseModels.PLASTER, 0.92))
		m.quad(p + high, q + high, q - out * 0.16 + high, p - out * 0.16 + high, Vector3.UP, TIMBER)
		for i: int in 6:
			var at := p + along * long * i / 5.0
			m.beam(at + low, at + high, 0.2, TIMBER)
		for y: float in [ROYAL + 0.02, SILL, EAVE - 0.1]:
			if y >= y0 - 0.01 and y <= y1 + 0.01:
				m.beam(p + Vector3(0, y, 0), q + Vector3(0, y, 0), 0.2, TIMBER)
		if not detail:
			continue
		if y0 < SILL:
			for i: int in [0, 2, 4]:
				var at := p + along * long * i / 5.0
				m.beam(at + Vector3(0, y0 + 0.1, 0) + out * 0.02, at + along * long / 5.0 + Vector3(0, SILL - 0.1, 0) + out * 0.02, 0.11, WOOD)
		if y1 > SILL:
			var spots: Array[float] = [0.3, 0.7]
			if out == Vector3.BACK:
				spots = [0.86]
			elif out == Vector3.RIGHT:
				spots = [0.3, 0.7]
			for t: float in spots:
				YardParts.window(m, p + along * long * t + Vector3(0, 8.4, 0), along, out, 0.95, 1.1)


static func _royal_low(m: MeshBuilder, detail: bool) -> void:
	_upper_walls(m, detail, ROYAL - 0.05, SILL)
	var r := TALL.grow(LEAN)
	m.quad(Vector3(r.position.x, ROYAL - 0.06, r.position.y), Vector3(r.end.x, ROYAL - 0.06, r.position.y), Vector3(r.end.x, ROYAL - 0.06, r.end.y), Vector3(r.position.x, ROYAL - 0.06, r.end.y), Vector3.DOWN, _tint(WOOD, 0.8))
	m.level(r.position, r.end, ROYAL - 0.02, LIGHT)
	if not detail:
		return
	# the heads of the beams, and brackets below
	for i: int in 9:
		var x := lerpf(r.position.x + 0.2, r.end.x - 0.2, i / 8.0)
		for z: float in [r.position.y, r.end.y]:
			m.box(Vector3(x - 0.1, ROYAL - 0.28, minf(z, z - signf(z) * 0.6)), Vector3(x + 0.1, ROYAL - 0.06, maxf(z, z + signf(z) * 0.1)), TIMBER, true)
	for i: int in 8:
		var z := lerpf(r.position.y + 0.4, r.end.y - 0.4, i / 7.0)
		m.box(Vector3(r.position.x - 0.1, ROYAL - 0.28, z - 0.1), Vector3(r.position.x + 0.5, ROYAL - 0.06, z + 0.1), TIMBER, true)
	_balcony(m)


## The balcony: for the king, for the view, and for now for the gulls.
static func _balcony(m: MeshBuilder) -> void:
	var z0 := TALL.end.y + LEAN
	var z1 := z0 + 1.25
	var x0 := -3.0
	var x1 := 0.7
	YardParts.floor_boards(m, Rect2(x0, z0, x1 - x0, z1 - z0), ROYAL, true)
	m.box(Vector3(x0, ROYAL - 0.2, z0), Vector3(x1, ROYAL - 0.04, z1), _tint(WOOD, 0.9), true)
	for x: float in [x0 + 0.25, (x0 + x1) * 0.5, x1 - 0.25]:
		m.beam(Vector3(x, ROYAL - 1.15, TALL.end.y), Vector3(x, ROYAL - 0.2, z1 - 0.15), 0.15, TIMBER)
	for side: Array in [[Vector3(x0, ROYAL, z1), Vector3(x1, ROYAL, z1)], [Vector3(x0, ROYAL, z0), Vector3(x0, ROYAL, z1)], [Vector3(x1, ROYAL, z0), Vector3(x1, ROYAL, z1)]]:
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		m.beam(a + Vector3(0, 0.92, 0), b + Vector3(0, 0.92, 0), 0.12, LIGHT)
		var n := maxi(roundi(a.distance_to(b) / 0.3), 1)
		for i: int in n + 1:
			m.beam(a.lerp(b, float(i) / n), a.lerp(b, float(i) / n) + Vector3(0, 0.9, 0), 0.07 if i % n else 0.14, WOOD)


static func _royal_high(m: MeshBuilder, detail: bool) -> void:
	_upper_walls(m, detail, SILL, EAVE)
	if not detail:
		return
	# the door to the balcony and its own roof on two posts
	var z := TALL.end.y + LEAN
	m.box(Vector3(-1.9, ROYAL, z), Vector3(-0.5, 8.75, z + 0.09), TIMBER)
	for i: int in 4:
		m.box(Vector3(-1.76 + i * 0.32, ROYAL, z), Vector3(-1.5 + i * 0.32, 8.6, z + 0.12), BLUE if i in [0, 3] else HouseModels.PANE)
	for x: float in [-2.9, 0.6]:
		m.beam(Vector3(x, ROYAL + 0.9, z + 1.15), Vector3(x, 8.95, z + 1.15), 0.14, TIMBER)
	for i: int in 4:
		var a := i / 4.0
		var b := (i + 1) / 4.0
		var c := SLATE[i % 4]
		m.quad(Vector3(-3.2, lerpf(8.85, 9.65, b) + 0.03, lerpf(z + 1.5, z - 0.1, b)), Vector3(0.9, lerpf(8.85, 9.65, b) + 0.03, lerpf(z + 1.5, z - 0.1, b)), Vector3(0.9, lerpf(8.85, 9.65, a) + 0.07, lerpf(z + 1.5, z - 0.1, a)), Vector3(-3.2, lerpf(8.85, 9.65, a) + 0.07, lerpf(z + 1.5, z - 0.1, a)), Vector3(0, 0.89, 0.45), Color(c.r, c.g, c.b, 0.0))
	m.box(Vector3(-3.2, 8.78, z + 1.38), Vector3(0.9, 8.92, z + 1.5), TIMBER, true)
	# golden sun on blue over the balcony door
	var s := Vector3(-1.2, 7.1, z)
	for i: int in 4:
		var ray := MeshBuilder.new()
		ray.box(Vector3(-0.26, -0.035, 0), Vector3(0.26, 0.035, 0.03), GOLD)
		m.append(ray, Transform3D(Basis(Vector3.BACK, i * PI / 4.0), Vector3(2.15 - 1.2, 7.05, z + 0.03)))
	m.box(Vector3(s.x + 2.03, 6.93, z + 0.03), Vector3(s.x + 2.27, 7.17, z + 0.08), _tint(GOLD, 1.1))


## Four slopes with a short ridge, a chimney and two dormers.
static func _roof(m: MeshBuilder, detail: bool, share: float) -> void:
	var r := TALL.grow(LEAN + 0.4)
	var mid := r.get_center()
	var ridge := 0.9
	var rows := 11 if detail else 2
	var low := EAVE - 0.15
	for i: int in rows:
		if i / float(rows) > share:
			break
		var a := 1.0 - i / float(rows)
		var b := 1.0 - (i + 1.0) / rows
		var ya := lerpf(PEAK, low, a) + (0.06 if detail else 0.0)
		var yb := lerpf(PEAK, low, b)
		var ha := Vector2(r.size.x * 0.5 * a, maxf(r.size.y * 0.5 * a, 0.0) + ridge * (1.0 - a) * 0.0)
		var hb := Vector2(r.size.x * 0.5 * b, r.size.y * 0.5 * b)
		for side: int in 4:
			var d: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][side]
			var s := Vector2(d.y, -d.x)
			var fa := mid + d * (ha.y if d.y else ha.x)
			var fb := mid + d * (hb.y if d.y else hb.x)
			var wa := ha.x if d.y else ha.y
			var wb := hb.x if d.y else hb.y
			var n := Vector3(d.x * 0.75, 0.66, d.y * 0.75)
			var tiles := maxi(roundi(wa * 2.0 / 0.8), 1) if detail else 1
			for k: int in tiles:
				var t0 := -1.0 + 2.0 * k / tiles
				var t1 := -1.0 + 2.0 * (k + 1.0) / tiles
				var c := SLATE[floori(YardParts.dice(i * 9 + k, side + 2) * 3.99)]
				var p0 := fa + s * wa * t0
				var p1 := fa + s * wa * t1
				var q0 := fb + s * wb * t0
				var q1 := fb + s * wb * t1
				m.quad(Vector3(p0.x, ya, p0.y), Vector3(p1.x, ya, p1.y), Vector3(q1.x, yb, q1.y), Vector3(q0.x, yb, q0.y), n, Color(c.r, c.g, c.b, 0.0))
				if detail:
					m.quad(Vector3(p0.x, ya - 0.1, p0.y), Vector3(p1.x, ya - 0.1, p1.y), Vector3(p1.x, ya, p1.y), Vector3(p0.x, ya, p0.y), Vector3(d.x, 0, d.y), Color(c.r, c.g, c.b, 0.0).darkened(0.22))
	m.quad(Vector3(r.position.x, low, r.position.y), Vector3(r.end.x, low, r.position.y), Vector3(r.end.x, low, r.end.y), Vector3(r.position.x, low, r.end.y), Vector3.DOWN, _tint(WOOD, 0.75))
	if share < 1.0:
		return
	m.box(Vector3(FLAG.x - 0.12, PEAK - 0.15, FLAG.z - 0.12), Vector3(FLAG.x + 0.12, PEAK + 0.12, FLAG.z + 0.12), GOLD)
	var at := Vector3(-4.3, 0, -4.2)
	block(m, at + Vector3(-0.4, EAVE, -0.4), at + Vector3(0.4, 12.6, 0.4), detail, 66)
	m.box(at + Vector3(-0.5, 12.6, -0.5), at + Vector3(0.5, 12.78, 0.5), Color(WallsView.COPING, 0.0), true)
	if detail:
		for x: float in [-3.6, -1.2]:
			_dormer(m, x)


static func _dormer(m: MeshBuilder, x: float) -> void:
	var z := 0.95
	m.box(Vector3(x - 0.45, 10.2, z - 1.1), Vector3(x + 0.45, 11.1, z), HouseModels.PLASTER)
	YardParts.window(m, Vector3(x, 10.72, z), Vector3.RIGHT, Vector3.BACK, 0.55, 0.6)
	for s: int in [-1, 1]:
		var c := SLATE[1 + s]
		m.quad(Vector3(x + s * 0.68, 10.95, z + 0.2), Vector3(x + s * 0.68, 10.95, z - 1.5), Vector3(x, 11.65, z - 1.5), Vector3(x, 11.65, z + 0.2), Vector3(s * 0.7, 0.7, 0), Color(c.r, c.g, c.b, 0.0))
	m.quad(Vector3(x - 0.45, 11.1, z), Vector3(x + 0.45, 11.1, z), Vector3(x, 11.6, z), Vector3(x, 11.6, z), Vector3.BACK, HouseModels.PLASTER)


static func _turret_below(m: MeshBuilder, detail: bool, top: float) -> void:
	_ring(m, 0.0, minf(0.62, top), ROUND + 0.14, detail, 3)
	_ring(m, minf(0.62, top), top, ROUND, detail, 5)


static func _ring(m: MeshBuilder, y0: float, y1: float, radius: float, detail: bool, salt: int) -> void:
	var n := 12
	var rows := maxi(roundi((y1 - y0) / 0.42), 1) if detail else 1
	for i: int in n:
		var a := Vector2.from_angle(i * TAU / n) * radius + TURRET
		var b := Vector2.from_angle((i + 1) * TAU / n) * radius + TURRET
		var out := Vector2.from_angle((i + 0.5) * TAU / n)
		for k: int in rows:
			var c := WallsView.STONE[floori(YardParts.dice(i + salt * 13, k) * 4.99)]
			var lo := lerpf(y0, y1, float(k) / rows)
			var hi := lerpf(y0, y1, (k + 1.0) / rows)
			m.quad(Vector3(a.x, lo, a.y), Vector3(b.x, lo, b.y), Vector3(b.x, hi, b.y), Vector3(a.x, hi, a.y), Vector3(out.x, 0, out.y), _tint(Color(c.r, c.g, c.b, 0.0), 0.94 + 0.12 * YardParts.dice(k, i + salt)))


static func _turret(m: MeshBuilder, detail: bool, up: float) -> void:
	var top := maxf(TURRET_TOP * up, 0.2)
	_turret_below(m, detail, top)
	if up < 1.0:
		return
	_ring(m, TURRET_TOP - 1.9, TURRET_TOP, ROUND + 0.22, detail, 9)
	_ring(m, TURRET_TOP - 2.15, TURRET_TOP - 1.9, ROUND + 0.1, detail, 8)
	var n := 12
	for i: int in n:
		var out := Vector2.from_angle((i + 0.5) * TAU / n)
		if i % 3 == 1:
			for y: float in [2.6, 5.4, 8.7 + 0.45] if detail else [5.4]:
				var c := TURRET + out * (ROUND + (0.2 if y > 9.0 else 0.0)) * cos(PI / n)
				var side := out.orthogonal() * 0.1
				m.quad(Vector3(c.x - side.x, y, c.y - side.y) + Vector3(out.x, 0, out.y) * 0.03, Vector3(c.x + side.x, y, c.y + side.y) + Vector3(out.x, 0, out.y) * 0.03, Vector3(c.x + side.x, y + 0.95, c.y + side.y) + Vector3(out.x, 0, out.y) * 0.03, Vector3(c.x - side.x, y + 0.95, c.y - side.y) + Vector3(out.x, 0, out.y) * 0.03, Vector3(out.x, 0, out.y), HouseModels.PANE)
		var rows := 8 if detail else 1
		for k: int in rows:
			var a0 := Vector2.from_angle(i * TAU / n)
			var b0 := Vector2.from_angle((i + 1) * TAU / n)
			var r0 := (ROUND + 0.62) * (1.0 - float(k) / rows)
			var r1 := (ROUND + 0.62) * (1.0 - (k + 1.0) / rows)
			var y0 := lerpf(TURRET_TOP - 0.15, TURRET_TIP, float(k) / rows) + 0.05
			var y1 := lerpf(TURRET_TOP - 0.15, TURRET_TIP, (k + 1.0) / rows)
			var c := SLATE[(i * 2 + k) % 4]
			var t := TURRET
			m.quad(Vector3(t.x + a0.x * r0, y0, t.y + a0.y * r0), Vector3(t.x + b0.x * r0, y0, t.y + b0.y * r0), Vector3(t.x + b0.x * r1, y1, t.y + b0.y * r1), Vector3(t.x + a0.x * r1, y1, t.y + a0.y * r1), Vector3(out.x, 0.45, out.y).normalized(), Color(c.r, c.g, c.b, 0.0))
			m.quad(Vector3(t.x + a0.x * r0, y0 - 0.1, t.y + a0.y * r0), Vector3(t.x + b0.x * r0, y0 - 0.1, t.y + b0.y * r0), Vector3(t.x + b0.x * r0, y0, t.y + b0.y * r0), Vector3(t.x + a0.x * r0, y0, t.y + a0.y * r0), Vector3(out.x, 0, out.y), Color(c.r, c.g, c.b, 0.0).darkened(0.25))
	m.box(Vector3(TURRET.x - 0.05, TURRET_TIP - 0.1, TURRET.y - 0.05), Vector3(TURRET.x + 0.05, TURRET_TIP + 0.55, TURRET.y + 0.05), GOLD)
	m.box(Vector3(TURRET.x - 0.13, TURRET_TIP + 0.1, TURRET.y - 0.13), Vector3(TURRET.x + 0.13, TURRET_TIP + 0.34, TURRET.y + 0.13), GOLD, true)


# --- inside ------------------------------------------------------------------------------------------------

static func _hall(m: MeshBuilder) -> void:
	var r := WING.grow(-0.42)
	YardParts.floor_boards(m, r, FLOOR, true)
	# the way in from the door of the block
	m.box(Vector3(r.position.x - 0.03, FLOOR, 0.0), Vector3(r.position.x + 0.05, FLOOR + 1.3, 1.1), Color("#2b2622", 0.0))
	# a red carpet with golden edges from there to the fire
	m.level(Vector2(1.5, -3.9), Vector2(2.5, 1.0), FLOOR + 0.015, GOLD)
	m.level(Vector2(1.58, -3.82), Vector2(2.42, 0.92), FLOOR + 0.025, BLUE)
	# the big fireplace
	var x := 3.0
	block(m, Vector3(x - 1.0, FLOOR, r.position.y), Vector3(x - 0.6, FLOOR + 1.3, r.position.y + 0.7), true, 91)
	block(m, Vector3(x + 0.6, FLOOR, r.position.y), Vector3(x + 1.0, FLOOR + 1.3, r.position.y + 0.7), true, 93)
	m.box(Vector3(x - 1.1, FLOOR + 1.2, r.position.y), Vector3(x + 1.1, FLOOR + 1.42, r.position.y + 0.8), Color(WallsView.COPING, 0.0), true)
	m.box(Vector3(x - 0.6, FLOOR, r.position.y), Vector3(x + 0.6, FLOOR + 0.08, r.position.y + 0.65), Color("#33302e", 0.0))
	for i: int in 3:
		m.beam(Vector3(x - 0.35, FLOOR + 0.14 + i * 0.07, r.position.y + 0.2 + i * 0.1), Vector3(x + 0.35, FLOOR + 0.14 + i * 0.07, r.position.y + 0.42 - i * 0.05), 0.12, WOOD)
		m.box(Vector3(x - 0.3 + i * 0.22, FLOOR + 0.25, r.position.y + 0.2), Vector3(x - 0.14 + i * 0.22, FLOOR + 0.55 + 0.14 * (i % 2), r.position.y + 0.4), ORANGE)
	# the long table: a map of the coast, candles, little ships and a forgotten mug
	var t := TABLE
	var y := FLOOR + 0.78
	m.box(Vector3(t.position.x, y - 0.1, t.position.y), Vector3(t.end.x, y, t.end.y), LIGHT, true)
	for z: float in [t.position.y + 0.25, t.end.y - 0.4]:
		m.box(Vector3(t.position.x + 0.1, FLOOR, z), Vector3(t.end.x - 0.1, y - 0.1, z + 0.14), WOOD)
	for side: float in [t.position.x - 0.5, t.end.x + 0.15]:
		m.box(Vector3(side, FLOOR + SEAT - 0.07, t.position.y + 0.1), Vector3(side + 0.35, FLOOR + SEAT, t.end.y - 0.1), LIGHT, true)
		for z: float in [t.position.y + 0.3, t.end.y - 0.42]:
			m.box(Vector3(side + 0.04, FLOOR, z), Vector3(side + 0.31, FLOOR + SEAT - 0.07, z + 0.12), WOOD)
	m.level(Vector2(t.position.x + 0.12, -1.9), Vector2(t.end.x - 0.12, 0.3), y + 0.01, Color("#e7d6a8", 0.0))
	m.level(Vector2(t.position.x + 0.12, -1.9), Vector2(t.position.x + 0.6, -0.4), y + 0.016, Color("#8fb6c9", 0.0))
	m.level(Vector2(t.position.x + 0.3, -0.9), Vector2(t.end.x - 0.2, 0.1), y + 0.016, Color("#a9bb7c", 0.0))
	for i: int in 3:
		var p := Vector3(t.position.x + 0.25 + 0.1 * i, y + 0.02, -1.7 + i * 0.35)
		m.box(p + Vector3(-0.03, 0, -0.07), p + Vector3(0.03, 0.05, 0.07), WOOD)
		m.box(p + Vector3(-0.005, 0.05, -0.05), p + Vector3(0.005, 0.15, 0.05), WHITE)
	for z: float in [-2.35, 0.75]:
		m.box(Vector3(3.5, y, z), Vector3(3.58, y + 0.2, z + 0.08), WHITE)
		m.box(Vector3(3.52, y + 0.2, z + 0.02), Vector3(3.56, y + 0.27, z + 0.06), ORANGE)
	m.box(Vector3(3.85, y, 1.0), Vector3(3.97, y + 0.14, 1.12), WOOD)
	# shields on the wall, a chest of letters, barrels, and the ladder to the terrace
	for i: int in 3:
		var one := MeshBuilder.new()
		WatchHouseModels.shield(one, Vector3.ZERO, 0.3)
		m.append(one, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(r.end.x - 0.02, FLOOR + 0.9, -2.2 + i * 1.5)))
	m.box(Vector3(1.55, FLOOR, 3.1), Vector3(2.5, FLOOR + 0.5, 3.75), LIGHT)
	m.box(Vector3(1.5, FLOOR + 0.5, 3.05), Vector3(2.55, FLOOR + 0.68, 3.8), WOOD)
	m.box(Vector3(1.96, FLOOR + 0.36, 3.03), Vector3(2.1, FLOOR + 0.56, 3.12), GOLD)
	for p: Vector3 in [Vector3(5.1, FLOOR, 3.5), Vector3(4.5, FLOOR, 3.65), Vector3(5.15, FLOOR, 2.9)]:
		PortMeshes._barrel(m, p)
	YardParts.ladder(m, HATCH + Vector3(0, 0, 0.35), Vector3(HATCH.x, CUT + 0.4, HATCH.z), Vector3.RIGHT)


## The one room with a view of the sea and (on paper) without draughts.
static func _royal_room(m: MeshBuilder) -> void:
	var r := TALL.grow(LEAN - 0.2)
	YardParts.floor_boards(m, r, ROYAL, true)
	m.level(Vector2(-4.0, -3.4), Vector2(-0.6, -0.3), ROYAL + 0.015, GOLD)
	m.level(Vector2(-3.88, -3.28), Vector2(-0.72, -0.42), ROYAL + 0.025, Color("#8c2f3a", 0.0))
	# a bed for somebody important: four posts, a blue canopy, a crown on top
	var b := Vector3(-4.2, ROYAL, -4.4)
	m.box(b + Vector3(-0.95, 0.12, -0.95), b + Vector3(0.95, 0.45, 1.25), WOOD, true)
	m.box(b + Vector3(-0.88, 0.45, -0.9), b + Vector3(0.88, 0.6, 1.2), WHITE)
	m.box(b + Vector3(-0.92, 0.5, -0.2), b + Vector3(0.92, 0.66, 1.26), BLUE)
	m.box(b + Vector3(-0.92, 0.5, -0.3), b + Vector3(0.92, 0.67, -0.18), GOLD)
	for s: int in [-1, 1]:
		m.box(b + Vector3(s * 0.42 - 0.32, 0.6, -0.85), b + Vector3(s * 0.42 + 0.32, 0.76, -0.45), _tint(WHITE, 1.05))
		for z: float in [-0.92, 1.22]:
			m.beam(b + Vector3(s * 0.95, 0, z), b + Vector3(s * 0.95, 1.75, z), 0.11, TIMBER)
	m.box(b + Vector3(-1.02, 1.72, -1.0), b + Vector3(1.02, 1.9, -0.25), BLUE, true)
	m.box(b + Vector3(-1.02, 1.66, -0.27), b + Vector3(1.02, 1.74, -0.22), GOLD, true)
	for i: int in 3:
		m.box(b + Vector3(-0.2 + i * 0.16, 1.9, -0.7), b + Vector3(-0.1 + i * 0.16, 2.1 + 0.08 * (i % 2), -0.6), GOLD)
	m.box(b + Vector3(-0.22, 1.88, -0.72), b + Vector3(0.24, 1.97, -0.58), GOLD)
	# a desk with a globe, a wardrobe, a telescope at the balcony door
	m.box(Vector3(-0.9, ROYAL + 0.68, -5.3), Vector3(0.9, ROYAL + 0.78, -4.5), LIGHT, true)
	for x: float in [-0.8, 0.7]:
		m.box(Vector3(x, ROYAL, -5.2), Vector3(x + 0.12, ROYAL + 0.7, -4.6), WOOD)
	m.box(Vector3(-0.1, ROYAL + 0.78, -5.05), Vector3(0.02, ROYAL + 0.88, -4.93), GOLD)
	m.box(Vector3(-0.2, ROYAL + 0.88, -5.15), Vector3(0.12, ROYAL + 1.2, -4.83), Color("#5f97b0", 0.0))
	m.box(Vector3(-0.21, ROYAL + 0.98, -5.1), Vector3(0.0, ROYAL + 1.12, -4.82), Color("#a9bb7c", 0.0))
	m.level(Vector2(0.2, -5.1), Vector2(0.75, -4.65), ROYAL + 0.79, Color("#e7d6a8", 0.0))
	m.box(Vector3(0.35, ROYAL, -3.4), Vector3(1.1, ROYAL + 0.95, -2.0), _tint(WOOD, 0.9))
	m.box(Vector3(0.3, ROYAL + 0.45, -2.72), Vector3(0.36, ROYAL + 0.6, -2.66), GOLD)
	var t := Vector3(-1.2, ROYAL, 0.7)
	for k: int in 3:
		var a := k * TAU / 3.0
		m.beam(t + Vector3(cos(a) * 0.35, 0, sin(a) * 0.35), t + Vector3(0, 1.1, 0), 0.06, WOOD)
	m.beam(t + Vector3(0, 1.05, -0.45), t + Vector3(0, 1.3, 0.5), 0.13, Color("#b98035", 0.0))
	m.beam(t + Vector3(0, 1.27, 0.38), t + Vector3(0, 1.33, 0.62), 0.17, GOLD)
	# slippers, side by side: somebody here believes he will come
	for s: int in [-1, 1]:
		m.box(Vector3(-2.75 + s * 0.13, ROYAL + 0.03, -3.9), Vector3(-2.55 + s * 0.13, ROYAL + 0.12, -3.55), Color("#8c2f3a", 0.0))
