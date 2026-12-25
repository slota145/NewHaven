class_name DockModels
extends RefCounted
## The harbour's own buildings after assets/concepts/port/buildings_v01.jpg: the warehouse with its arched doors, half-
## timbered loft, turret and loading platform, and the crane with two treadwheels on its eight-sided stone foot.
## Same local space as BuildingModels (+z = the front; for the crane the water).

const STORE := &"harbour_store"
const CRANE := &"harbour_crane"
const FLOOR := 0.25
const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const TIMBER := HouseModels.TIMBER
const BOARD := Color("#8c6240", 0.0)
const ROPE := HouseModels.ROPE
const IRON := HouseModels.IRON
## The warehouse: its stone house, the platform beside it.
const HOUSE := Rect2(-9.0, -5.0, 13.6, 8.8)
const PLATFORM := Rect2(4.6, -3.0, 4.2, 7.6)
const PLATFORM_Y := 0.55
const LOW := 3.3
const EAVE := 5.9
const RIDGE := 9.6
const DOORS: Array[float] = [-6.0, 1.4]
## Middles of the piles on the platform.
const PILES: Array[Vector2] = [Vector2(5.5, -2.3), Vector2(6.8, -2.3), Vector2(8.1, -2.3), Vector2(8.1, -0.9), Vector2(8.1, 0.5), Vector2(6.8, -0.9)]
## The crane: its foot, the two wheels (x = 1 and -1), and the arm that turns above them.
const FOOT := 0.75
const FOOT_RADIUS := 2.45
const WHEEL := Vector3(1.32, 2.45, -0.35)
const WHEEL_RADIUS := 1.45
const MAST_Z := -0.35
const ARM_FROM := 5.1
const ARM_Y := 9.0
const REACH := 6.3

static var _kept: Dictionary[String, ArrayMesh] = {}


static func has(def: BuildingDef) -> bool:
	return def.id == STORE or def.id == CRANE


static func finished(def: BuildingDef, b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var key := "%s %d %s %.1f" % [def.id, b.base_height - b.ground_low, detail, alpha]
	if not _kept.has(key):
		var m := MeshBuilder.new()
		if def.id == STORE:
			_plot(m, b, detail)
			_house(m, detail, 1.0)
			_roofs(m, detail, 1.0)
			_platform(m, detail, 1.0)
			if detail:
				_around(m)
		else:
			_foot(m, detail, 1.0)
			_frame(m, 1.0)
			if not detail or alpha >= 0.0:
				_arm(m)
				for s: int in [-1, 1]:
					var wheel := MeshBuilder.new()
					YardParts.add_treadwheel(wheel, WHEEL_RADIUS, 1.0)
					m.append(wheel, Transform3D(Basis.IDENTITY, Vector3(WHEEL.x * s, FLOOR + WHEEL.y, WHEEL.z)))
		if alpha >= 0.0:
			for i: int in m.colors.size():
				m.colors[i].a = alpha
		if _kept.size() > 24:
			_kept.clear()
		_kept[key] = m.build()
	return _kept[key]


static func site(def: BuildingDef, b: Building, progress: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	if def.id == CRANE:
		_foot(m, true, clampf(progress / 0.5, 0.1, 1.0))
		if progress > 0.5:
			_frame(m, clampf((progress - 0.5) / 0.45, 0.1, 1.0))
		return m.build()
	_plot(m, b, true)
	_house(m, true, clampf(progress / 0.7, 0.05, 0.99))
	if progress > 0.6:
		_roofs(m, true, clampf((progress - 0.6) / 0.4, 0.05, 0.99))
	if progress > 0.5:
		_platform(m, true, clampf((progress - 0.5) / 0.5, 0.05, 0.99))
	return m.build()


## For looking inside: without its roof and its loft.
static func parts(def: BuildingDef, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	var roof := MeshBuilder.new()
	if def.id == STORE:
		_plot(base, b, true)
		_house(base, true, 0.5)
		_inside(base)
		_loft(roof, true)
		_roofs(roof, true, 1.0)
		_platform(base, true, 1.0)
	else:
		_foot(base, true, 1.0)
		_frame(base, 1.0)
	var walls: Array[ArrayMesh] = []
	return {"base": base.build(), "walls": walls, "roof": roof.build() if not roof.colors.is_empty() else ArrayMesh.new()}


# --- warehouse ----------------------------------------------------------------------------------------------

static func _plot(m: MeshBuilder, b: Building, detail: bool) -> void:
	var low := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.1
	YardParts.block(m, Vector3(HOUSE.position.x, low, HOUSE.position.y), Vector3(HOUSE.end.x, FLOOR, HOUSE.end.y), detail, 1)
	# paving before the doors
	var r := Rect2(HOUSE.position.x, HOUSE.end.y, HOUSE.size.x, 1.1)
	for i: int in 14 if detail else 2:
		var n := 14.0 if detail else 2.0
		var x0 := r.position.x + r.size.x * i / n
		m.box(Vector3(x0, low, r.position.y), Vector3(x0 + r.size.x / n - 0.03, 0.05, r.end.y), YardParts.tint(HouseModels.STONES[i % 4], 1.02))


static func _house(m: MeshBuilder, detail: bool, share: float) -> void:
	var r := HOUSE
	var top := FLOOR + LOW * clampf(share * 2.0, 0.06, 1.0)
	YardParts.stones(m, r.position, Vector2(r.end.x, r.position.y), FLOOR, top, Vector3.FORWARD, detail, 2)
	YardParts.stones(m, r.position, Vector2(r.position.x, r.end.y), FLOOR, top, Vector3.LEFT, detail, 3)
	YardParts.stones(m, Vector2(r.end.x, r.position.y), r.end, FLOOR, top, Vector3.RIGHT, detail, 4)
	YardParts.stones(m, Vector2(r.position.x, r.end.y), r.end, FLOOR, top, Vector3.BACK, detail, 5)
	# seen from inside
	for w: Array in [[Vector3(r.position.x + 0.3, 0, r.position.y), Vector3(r.position.x + 0.3, 0, r.end.y), Vector3.RIGHT], [Vector3(r.end.x - 0.3, 0, r.position.y), Vector3(r.end.x - 0.3, 0, r.end.y), Vector3.LEFT],
			[Vector3(r.position.x, 0, r.position.y + 0.3), Vector3(r.end.x, 0, r.position.y + 0.3), Vector3.BACK], [Vector3(r.position.x, 0, r.end.y - 0.3), Vector3(r.end.x, 0, r.end.y - 0.3), Vector3.FORWARD]]:
		var up := Vector3.UP
		m.quad(w[0] + up * FLOOR, w[1] + up * FLOOR, w[1] + up * top, w[0] + up * top, w[2], YardParts.tint(HouseModels.STONES[1], 0.88))
	for w: Rect2 in [Rect2(r.position.x, r.position.y, r.size.x, 0.3), Rect2(r.position.x, r.end.y - 0.3, r.size.x, 0.3), Rect2(r.position.x, r.position.y, 0.3, r.size.y), Rect2(r.end.x - 0.3, r.position.y, 0.3, r.size.y)]:
		m.quad(Vector3(w.position.x, top, w.position.y), Vector3(w.end.x, top, w.position.y), Vector3(w.end.x, top, w.end.y), Vector3(w.position.x, top, w.end.y), Vector3.UP, HouseModels.STONES[3])
	if share < 0.5:
		return
	for x: float in DOORS:
		_arch(m, x, r.end.y, detail)
	for x: float in [-3.3, -1.3]:
		YardParts.window(m, Vector3(x, FLOOR + 1.7, r.end.y), Vector3.RIGHT, Vector3.BACK, 0.8, 0.9)
	for z: float in [-2.6, 1.2]:
		YardParts.window(m, Vector3(r.position.x, FLOOR + 1.7, z), Vector3.BACK, Vector3.LEFT, 0.8, 0.9)
	if share > 0.6:
		_loft(m, detail)


## A double door in an arch of light stones.
static func _arch(m: MeshBuilder, x: float, z: float, detail: bool) -> void:
	const HALF := 1.15
	const SPRING := 1.55
	var y := FLOOR
	var segments := 7 if detail else 4
	for i: int in segments:
		var a := PI * i / segments
		var b := PI * (i + 1) / segments
		var p := Vector3(x + cos(a) * HALF, y + SPRING + sin(a) * HALF, z + 0.05)
		var q := Vector3(x + cos(b) * HALF, y + SPRING + sin(b) * HALF, z + 0.05)
		m.quad(Vector3(p.x, y, p.z), p, q, Vector3(q.x, y, q.z), Vector3.BACK, YardParts.tint(WOOD, 0.95 + 0.1 * (i % 2)))
		m.beam(p, q, 0.3, YardParts.tint(HouseModels.STONES[3], 1.05 + 0.06 * (i % 2)))
	for s: int in [-1, 1]:
		m.box(Vector3(x + s * HALF - 0.16, y, z - 0.05), Vector3(x + s * HALF + 0.16, y + SPRING, z + 0.2), YardParts.tint(HouseModels.STONES[3], 1.05))
		m.box(Vector3(x + s * 0.16 - 0.04, y + 1.05, z + 0.06), Vector3(x + s * 0.16 + 0.04, y + 1.35, z + 0.13), IRON)
	m.box(Vector3(x - 0.03, y, z + 0.05), Vector3(x + 0.03, y + SPRING + HALF - 0.1, z + 0.08), TIMBER)
	for h: float in [0.55, 1.6]:
		m.box(Vector3(x - HALF + 0.1, y + h, z + 0.055), Vector3(x + HALF - 0.1, y + h + 0.1, z + 0.09), IRON)


## Upright boards between posts; hatches: dark openings with shutters, windows: with panes (places along the wall, 0..1).
static func _boarded(m: MeshBuilder, a: Vector2, b: Vector2, y0: float, y1: float, out: Vector3, windows: Array, detail: bool, hatches: Array = []) -> void:
	var p := Vector3(a.x, 0, a.y)
	var q := Vector3(b.x, 0, b.y)
	var long := p.distance_to(q)
	var along := (q - p) / long
	var up := Vector3.UP
	var boards := maxi(roundi(long / 0.32), 1) if detail else 1
	for i: int in boards:
		var u := p + along * long * i / boards + out * (0.025 * (i % 2))
		var v := p + along * long * (i + 1) / boards + out * (0.025 * (i % 2))
		m.quad(u + up * y0, v + up * y0, v + up * y1, u + up * y1, out, YardParts.tint(BOARD, 0.9 + 0.2 * YardParts.dice(i, 5)))
	m.quad(p - out * 0.14 + up * y0, q - out * 0.14 + up * y0, q - out * 0.14 + up * y1, p - out * 0.14 + up * y1, -out, YardParts.tint(BOARD, 0.8))
	var posts := maxi(roundi(long / 3.2), 1)
	for i: int in posts + 1:
		var at := p + along * long * i / posts + out * 0.03
		m.beam(at + up * y0, at + up * y1, 0.24, TIMBER)
	for y: float in [y0 + 0.1, y1 - 0.1]:
		m.beam(p + up * y + out * 0.03, q + up * y + out * 0.03, 0.22, TIMBER)
	for t: float in windows:
		YardParts.window(m, p + along * long * t + up * (y0 + (y1 - y0) * 0.55), along, out, 0.8, 0.8)
	for t: float in hatches:
		var o := p + along * long * t + up * (y0 + 0.25) + out * 0.04
		m.quad(o - along * 0.5, o + along * 0.5, o + along * 0.5 + up * 1.7, o - along * 0.5 + up * 1.7, out, Color("#2b211b", 0.0))
		for s: int in [-1, 1]:
			var c := o + along * s * 0.8
			m.box((c - along * 0.28).min(c + along * 0.28) + out.min(Vector3.ZERO) * 0.08, (c - along * 0.28).max(c + along * 0.28) + up * 1.7 + out.max(Vector3.ZERO) * 0.08, YardParts.tint(WOOD, 1.1))
			m.beam(o + along * s * 0.52, o + along * s * 0.52 + up * 1.7, 0.12, TIMBER)
		m.beam(o + up * 1.7 - along * 0.55, o + up * 1.7 + along * 0.55, 0.14, TIMBER)


static func _loft(m: MeshBuilder, detail: bool) -> void:
	var r := HOUSE.grow(0.35)
	r.position.y += 0.35  # its back stands on the wall
	r.size.y -= 0.35
	var y0 := FLOOR + LOW
	var y1 := FLOOR + EAVE
	m.box(Vector3(r.position.x, y0 - 0.12, r.position.y), Vector3(r.end.x, y0 + 0.1, r.end.y), TIMBER)
	_boarded(m, Vector2(r.position.x, r.end.y), r.end, y0, y1, Vector3.BACK, [0.36, 0.6, 0.89], detail, [0.13])
	_boarded(m, r.position, Vector2(r.end.x, r.position.y), y0, y1, Vector3.FORWARD, [0.13, 0.38, 0.62, 0.87], detail)
	_boarded(m, r.position, Vector2(r.position.x, r.end.y), y0, y1, Vector3.LEFT, [], detail, [0.5])
	_boarded(m, Vector2(r.end.x, r.position.y), r.end, y0, y1, Vector3.RIGHT, [], detail)
	if detail:
		for i: int in 8:  # brackets under it
			var x := lerpf(r.position.x + 0.3, r.end.x - 0.3, i / 7.0)
			m.beam(Vector3(x, y0 - 0.75, HOUSE.end.y), Vector3(x, y0 - 0.1, r.end.y), 0.14, WOOD)


static func _roofs(m: MeshBuilder, detail: bool, share: float) -> void:
	var r := HOUSE.grow(0.35)
	r.position.y += 0.35
	r.size.y -= 0.35
	var eave := FLOOR + EAVE
	var ridge := FLOOR + RIDGE
	YardParts.roof(m, r.grow(0.45), eave - 0.25, ridge, false, YardParts.SLATES, detail, share)
	var c := r.get_center()
	for end: Array in [[r.position.x, -1], [r.end.x, 1]]:
		YardParts.gable(m, c.y, r.size.y * 0.5, eave, ridge - 0.25, end[0], end[1], false, BOARD)
	if share < 1.0:
		return
	# the turret for the light
	var t := Vector3(c.x - 0.6, ridge - 0.9, c.y)
	for w: Array in [[Vector2(-1, 1), Vector2(1, 1), Vector3.BACK], [Vector2(-1, -1), Vector2(1, -1), Vector3.FORWARD], [Vector2(-1, -1), Vector2(-1, 1), Vector3.LEFT], [Vector2(1, -1), Vector2(1, 1), Vector3.RIGHT]]:
		_boarded(m, w[0] * 0.95 + Vector2(t.x, t.z), w[1] * 0.95 + Vector2(t.x, t.z), t.y, t.y + 2.1, w[2], [], detail)
		for k: int in 4:  # louvres
			var at: Vector3 = Vector3(t.x, t.y + 0.95 + k * 0.24, t.z) + w[2] * 0.97
			var wide: Vector3 = Vector3(absf(w[2].z), 0, absf(w[2].x)) * 0.55
			m.box(at - wide - w[2].abs() * 0.05, at + wide + w[2].abs() * 0.05 + Vector3(0, 0.12, 0), TIMBER)
	var tip := t + Vector3(0, 3.7, 0)
	var corners: Array[Vector3] = []
	for d: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		corners.append(t + Vector3(d.x * 1.3, 2.0, d.y * 1.3))
	for i: int in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var n := (b - a).cross(tip - a).normalized()
		n = n if n.y > 0.0 else -n
		for k: int in 5 if detail else 1:
			var rows := 5.0 if detail else 1.0
			m.quad(a.lerp(tip, k / rows) + Vector3(0, 0.03, 0), b.lerp(tip, k / rows) + Vector3(0, 0.03, 0), b.lerp(tip, (k + 1) / rows), a.lerp(tip, (k + 1) / rows), n, YardParts.tint(YardParts.SLATES[(k + i) % 3], 1.03))
		m.quad(a, b, t + Vector3(0, 2.0, 0), t + Vector3(0, 2.0, 0), Vector3.DOWN, WOOD)
	m.beam(tip, tip + Vector3(0, 0.9, 0), 0.08, IRON)
	m.box(tip + Vector3(-0.35, 0.55, -0.02), tip + Vector3(0.4, 0.8, 0.02), ShipMesh.GOLD, true)
	# the dormer with its hoist over the right door
	var x := DOORS[1]
	var z := r.end.y
	var y := eave - 0.1
	for s: int in [-1, 1]:
		var out := Vector3(s, 0, 0)
		m.quad(Vector3(x + s * 1.0, y, z - 2.2), Vector3(x + s * 1.0, y, z + 0.1), Vector3(x + s * 1.0, y + 1.7, z + 0.1), Vector3(x + s * 1.0, y + 1.7, z - 2.2), out, BOARD)
		m.beam(Vector3(x + s, y, z + 0.1), Vector3(x + s, y + 1.7, z + 0.1), 0.18, TIMBER)
	m.quad(Vector3(x - 1, y, z + 0.1), Vector3(x + 1, y, z + 0.1), Vector3(x + 1, y + 1.7, z + 0.1), Vector3(x - 1, y + 1.7, z + 0.1), Vector3.BACK, BOARD)
	m.box(Vector3(x - 0.62, y + 0.1, z + 0.1), Vector3(x + 0.62, y + 1.55, z + 0.16), WOOD)
	m.box(Vector3(x - 0.03, y + 0.1, z + 0.16), Vector3(x + 0.03, y + 1.55, z + 0.19), TIMBER)
	YardParts.roof(m, Rect2(x - 1.35, z - 2.6, 2.7, 3.0), y + 1.55, y + 2.65, true, YardParts.SLATES, detail)
	YardParts.gable(m, x, 1.0, y + 1.7, y + 2.5, z + 0.1, 1, true, BOARD)
	m.beam(Vector3(x, y + 2.15, z - 0.4), Vector3(x, y + 2.15, z + 1.5), 0.2, LIGHT)
	m.beam(Vector3(x, y + 2.05, z + 1.35), Vector3(x, FLOOR + 2.9, z + 1.35), 0.06, ROPE)
	m.box(Vector3(x - 0.14, FLOOR + 2.65, z + 1.21), Vector3(x + 0.14, FLOOR + 2.95, z + 1.49), IRON)
	# the sign: a barrel on navy
	var sign_ := Vector3(-2.3, FLOOR + LOW - 0.65, HOUSE.end.y + 0.42)
	m.box(sign_ + Vector3(-0.75, -0.42, 0), sign_ + Vector3(0.75, 0.42, 0.08), BigYardModels.NAVY)
	m.box(sign_ + Vector3(-0.28, -0.3, 0.08), sign_ + Vector3(0.28, 0.3, 0.12), ShipMesh.GOLD)
	for h: float in [-0.16, 0.12]:
		m.box(sign_ + Vector3(-0.31, h, 0.08), sign_ + Vector3(0.31, h + 0.05, 0.14), IRON)


## A floor on posts at the height of a cart, with a roof: goods for the ships lie here.
static func _platform(m: MeshBuilder, detail: bool, share: float) -> void:
	var r := PLATFORM
	var y := FLOOR + PLATFORM_Y
	for x: float in [r.position.x + 0.2, r.get_center().x, r.end.x - 0.2]:
		for z: float in [r.position.y + 0.2, r.end.y - 0.2]:
			m.box(Vector3(x - 0.16, 0, z - 0.16), Vector3(x + 0.16, y - 0.1, z + 0.16), HouseModels.STONES[1])
	YardParts.floor_boards(m, r, y, detail)
	var back := FLOOR + 4.6
	var front := FLOOR + 3.1
	for z: float in [r.position.y + 0.2, r.get_center().y, r.end.y - 0.2]:
		m.box(Vector3(r.end.x - 0.3, y, z - 0.13), Vector3(r.end.x - 0.04, front, z + 0.13), TIMBER)
		m.beam(Vector3(r.end.x - 0.17, front - 0.8, z), Vector3(r.end.x - 1.0, front + 0.25, z), 0.12, WOOD)
		m.beam(Vector3(r.position.x, back - 0.1, z), Vector3(r.end.x + 0.3, front - 0.1, z), 0.16, WOOD)
	m.beam(Vector3(r.end.x - 0.17, front - 0.05, r.position.y), Vector3(r.end.x - 0.17, front - 0.05, r.end.y), 0.2, TIMBER)
	if share < 0.6:
		return
	var rows := 9 if detail else 1
	var up := Vector3(back - front, r.size.x + 0.4, 0).normalized()
	for i: int in rows:
		var t0 := i / float(rows)
		var t1 := minf((i + 1.35) / float(rows), 1.0)
		var cols := 6 if detail else 1
		for k: int in cols:
			var z0 := lerpf(r.position.y - 0.4, r.end.y + 0.4, k / float(cols))
			var z1 := lerpf(r.position.y - 0.4, r.end.y + 0.4, (k + 1) / float(cols))
			var a := Vector3(lerpf(r.end.x + 0.4, r.position.x, t0), lerpf(front, back, t0) + 0.06, z0)
			var b := Vector3(lerpf(r.end.x + 0.4, r.position.x, t1), lerpf(front, back, t1), z0)
			var over := Vector3(0, 0, z1 - z0)
			m.quad(a, a + over, b + over, b, up, YardParts.tint(YardParts.SLATES[floori(YardParts.dice(i, k) * 2.99)], 0.95 + 0.1 * YardParts.dice(k, i)))
	m.quad(Vector3(r.end.x + 0.4, front - 0.04, r.position.y - 0.4), Vector3(r.end.x + 0.4, front - 0.04, r.end.y + 0.4), Vector3(r.position.x, back - 0.04, r.end.y + 0.4), Vector3(r.position.x, back - 0.04, r.position.y - 0.4), -up, YardParts.tint(WOOD, 0.75))
	if not detail:
		return
	# steps up, a ramp for the barrow, rope, a lantern
	for i: int in 2:
		m.box(Vector3(5.0, 0.0, r.end.y + 0.6 - i * 0.35), Vector3(6.2, FLOOR + 0.2 + i * 0.18, r.end.y + 0.95 - i * 0.35) if i == 0 else Vector3(6.2, FLOOR + 0.38, r.end.y + 0.6), LIGHT, true)
	ShipyardModels._coil(m, Vector3(5.2, y, 3.9), 0.32)
	var l := Vector3(r.end.x - 0.17, front - 0.55, r.end.y + 0.05)
	m.box(l + Vector3(-0.13, -0.2, 0), l + Vector3(0.13, 0.15, 0.26), HouseModels.LAMP)
	m.box(l + Vector3(-0.17, 0.15, -0.04), l + Vector3(0.17, 0.23, 0.3), IRON, true)


## What stands inside, for a look under the roof.
static func _inside(m: MeshBuilder) -> void:
	for i: int in 12:
		WorkshopModels._barrel(m, Vector3(-8.2 + (i % 6) * 0.85, FLOOR, -4.2 + (i / 6) * 0.85), 0.36, 0.95)
	for i: int in 8:
		WorkshopModels._crate(m, Vector3(-1.6 + (i % 4) * 1.15, FLOOR + (i / 4) * 0.95, -4.1), 0.95)
	for i: int in 6:
		WorkshopModels._sack(m, Vector3(3.6 - (i % 2) * 0.7, FLOOR, -3.6 + (i / 2) * 0.8), 0.32, 0.75)
	WorkshopModels._bench(m, Vector3(-3.2, FLOOR, 1.6), Vector3(-1.4, FLOOR + 0.85, 2.4))


## A docker's barrow: the wheel in front, the handles at the hips of whoever stands at the origin.
static func barrow_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	for s: int in [-1, 1]:
		m.beam(Vector3(s * 0.3, 0.86, 0.32), Vector3(s * 0.2, 0.36, 1.85), 0.07, LIGHT)
		m.beam(Vector3(s * 0.26, 0.6, 0.95), Vector3(s * 0.28, 0.02, 0.85), 0.07, WOOD)
	for i: int in 5:
		var t := i / 4.0
		m.box(Vector3(-0.36, lerpf(0.66, 0.52, t), 0.82 + t * 0.66), Vector3(0.36, lerpf(0.72, 0.58, t), 0.96 + t * 0.66), YardParts.tint(LIGHT, 0.94 + 0.06 * (i % 2)))
	m.box(Vector3(-0.36, 0.55, 1.6), Vector3(0.36, 1.0, 1.66), WOOD)
	for i: int in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		m.beam(Vector3(0, 0.29 + cos(a) * 0.25, 1.85 + sin(a) * 0.25), Vector3(0, 0.29 + cos(b) * 0.25, 1.85 + sin(b) * 0.25), 0.1, TIMBER)
	m.box(Vector3(-0.22, 0.25, 1.81), Vector3(0.22, 0.33, 1.89), IRON)
	return m.build()


## Goods that always stand about before a warehouse.
static func _around(m: MeshBuilder) -> void:
	var z := HOUSE.end.y + 0.55
	WorkshopModels._crate(m, Vector3(-8.4, 0.05, z), 0.85)
	WorkshopModels._crate(m, Vector3(-8.35, 0.9, z), 0.7)
	WorkshopModels._barrel(m, Vector3(-3.9, 0.05, z - 0.1), 0.34, 0.95)
	WorkshopModels._barrel(m, Vector3(-3.15, 0.05, z - 0.1), 0.34, 0.95)
	for i: int in 3:
		WorkshopModels._sack(m, Vector3(3.2 + (i % 2) * 0.6, 0.05 + (i / 2) * 0.0, z - 0.1 + (i / 2) * 0.5), 0.27, 0.62)


# --- crane --------------------------------------------------------------------------------------------------

static func _corner(i: int, radius: float) -> Vector2:
	var a := TAU * (i + 0.5) / 8.0
	return Vector2(sin(a), cos(a)) * radius


static func _foot(m: MeshBuilder, detail: bool, share: float) -> void:
	var top := FOOT * share + FLOOR
	for i: int in 8:
		var a := _corner(i, FOOT_RADIUS)
		var b := _corner(i + 1, FOOT_RADIUS)
		var n := (a + b).normalized()
		YardParts.stones(m, a, b, -0.05, top, Vector3(n.x, 0, n.y), detail, i * 3)
		m.quad(Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3(0, top, 0), Vector3(0, top, 0), Vector3.UP, YardParts.tint(HouseModels.STONES[3], 1.0 + 0.05 * (i % 2)))
		var rim := 0.12
		m.beam(Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), rim * 2.0, YardParts.tint(HouseModels.STONES[2], 1.05))
	for i: int in 3:  # steps at the back
		m.box(Vector3(-0.55, -0.05, -2.95 + i * 0.25), Vector3(0.55, FLOOR + 0.2 + i * 0.22, -2.2), HouseModels.STONES[(i + 1) % 4])


static func _frame(m: MeshBuilder, share: float) -> void:
	var y := FLOOR + FOOT
	var top := FLOOR + ARM_FROM
	var high := lerpf(y + 0.5, top, share)
	m.box(Vector3(-0.27, y, MAST_Z - 0.27), Vector3(0.27, high, MAST_Z + 0.27), TIMBER)
	for s: int in [-1, 1]:
		for z: float in [-1.0, 1.0]:
			m.beam(Vector3(s * 0.55, y, MAST_Z + z * 1.25), Vector3(s * 0.18, minf(high, top - 0.6), MAST_Z), 0.18, LIGHT)
			# the frame that carries the end of the axle
			m.beam(Vector3(s * 2.05, y, WHEEL.z + z * 0.85), Vector3(s * 2.0, minf(high, FLOOR + WHEEL.y), WHEEL.z), 0.16, TIMBER)
		if share < 1.0:
			continue
		for z: float in [-1.65, 1.65]:
			m.beam(Vector3(s * 2.05, y, WHEEL.z + z * 0.75), Vector3(s * 2.05, FLOOR + 4.25, WHEEL.z + z), 0.14, TIMBER)
	if share < 1.0:
		return
	# a small roof over each wheel
	for s: int in [-1, 1]:
		for side: int in [-1, 1]:
			var a := Vector3(s * 0.45, FLOOR + 4.9, WHEEL.z)
			var b := Vector3(s * 0.45, FLOOR + 4.2, WHEEL.z + side * 1.95)
			var over := Vector3(s * 1.85, 0, 0)
			var n := Vector3(0, 1.95, side * 0.7).normalized()
			for k: int in 4:
				var p := a.lerp(b, maxf(k - 0.35, 0.0) / 4.0)
				var q := a.lerp(b, (k + 1) / 4.0) + Vector3(0, 0.05, 0)
				m.quad(p, p + over, q + over, q, n, YardParts.tint(YardParts.SHINGLES[(k + s + 1) % 3], 1.0 + 0.04 * (k % 2)))
			m.quad(a - Vector3(0, 0.08, 0), a + over - Vector3(0, 0.08, 0), b + over - Vector3(0, 0.05, 0), b - Vector3(0, 0.05, 0), -n, YardParts.tint(WOOD, 0.8))
		m.beam(Vector3(s * 0.4, FLOOR + 4.9, WHEEL.z), Vector3(s * 2.35, FLOOR + 4.9, WHEEL.z), 0.16, WOOD)
	m.box(Vector3(-0.4, top - 0.25, MAST_Z - 0.4), Vector3(0.4, top, MAST_Z + 0.4), IRON, true)


## What turns: around the mast, pointing to +z of its own space, the foot of the mast at the origin.
static func _arm(m: MeshBuilder) -> void:
	var y := FLOOR + ARM_FROM
	var o := Vector3(0, 0, MAST_Z) if m.colors.size() > 0 else Vector3.ZERO
	m.box(o + Vector3(-0.24, y, -0.24), o + Vector3(0.24, y + 2.1, 0.24), TIMBER)
	m.beam(o + Vector3(0, y + 0.2, 0.1), o + Vector3(0, FLOOR + ARM_Y, REACH), 0.32, LIGHT)
	m.beam(o + Vector3(0, y + 2.0, 0), o + Vector3(0, FLOOR + ARM_Y - 0.05, REACH - 0.4), 0.09, ROPE)
	m.beam(o + Vector3(0, y + 0.2, 1.4), o + Vector3(0, y + 1.9, 0.1), 0.16, WOOD)
	m.beam(o + Vector3(0, y + 1.5, 0.1), o + Vector3(0, FLOOR + 8.0, 4.4), 0.14, WOOD)
	m.beam(o + Vector3(0, y + 0.25, 0), o + Vector3(0, y + 0.35, -2.1), 0.26, LIGHT)
	m.beam(o + Vector3(0, y + 2.0, 0), o + Vector3(0, y + 0.4, -2.0), 0.08, ROPE)
	m.box(o + Vector3(-0.5, y - 0.35, -2.55), o + Vector3(0.5, y + 0.6, -1.65), HouseModels.STONES[1], true)
	m.box(o + Vector3(-0.18, FLOOR + ARM_Y - 0.22, REACH - 0.22), o + Vector3(0.18, FLOOR + ARM_Y + 0.16, REACH + 0.22), IRON, true)
	# a pennant, for the wind and the pride
	m.beam(o + Vector3(0, y + 2.1, 0), o + Vector3(0, y + 3.0, 0), 0.07, IRON)
	m.box(o + Vector3(-0.02, y + 2.6, 0.03), o + Vector3(0.02, y + 2.95, 0.85), BigYardModels.NAVY)
	m.box(o + Vector3(-0.025, y + 2.72, 0.3), o + Vector3(0.025, y + 2.84, 0.55), ShipMesh.GOLD)


static func arm_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	_arm(m)
	return m.build()


## The board that hangs on the hook by four ropes; its top 1.5 m under the origin.
static func board_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in 5:
		m.box(Vector3(-0.85 + i * 0.34, -1.58, -0.85), Vector3(-0.53 + i * 0.34, -1.5, 0.85), YardParts.tint(LIGHT, 0.95 + 0.05 * (i % 3)))
	for z: float in [-0.6, 0.6]:
		m.box(Vector3(-0.85, -1.7, z - 0.08), Vector3(0.85, -1.58, z + 0.08), WOOD)
		for x: float in [-0.8, 0.8]:
			m.beam(Vector3(x, -1.5, z * 1.3), Vector3.ZERO, 0.05, ROPE)
	return m.build()
