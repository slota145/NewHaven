class_name BatteryModels
extends RefCounted
## The battery after assets/concepts/military/cannons_v01.jpg: half of an octagon of pale stone at the edge of the quay, with
## three openings, a floor one rolls the guns up to, a powder hut with a slate roof, iron balls in neat heaps, a bench and the
## flag. The corners towards the water stay quay. The guns, the flag, the kegs and the gull are drawn by BatteryView.
## Same local space as BuildingModels; here +z is the water and the way in is at the back.

const BATTERY := &"battery"
## The floor above the quay, and the top of the parapet above the floor.
const DECK := 0.5
const HIGH := 1.02
const SILL := 0.42
const THICK := 0.6
## Half of the width, and of the front side; from where to where it goes.
const SIDE := 6.25
const FRONT := 3.2
const BACK := -1.4
const TURN := 0.3
const EDGE := 3.4
const RAMP := Rect2(-1.2, -3.35, 2.4, 1.95)
const HUT := Rect2(-6.15, -3.35, 2.5, 1.75)
const HUT_TOP := 1.75
const MAST := Vector3(5.7, 0, -2.55)
const MAST_TOP := 7.6
const BENCH := Rect2(2.55, -3.15, 1.9, 0.42)
const SEAT := 0.46
const HEAPS: Array[Vector3] = [Vector3(5.2, DECK, -0.55), Vector3(-5.2, DECK, -0.55)]
const KEGS := Vector3(-3.05, 0, -3.05)
## The middle of the inner side of the wall before each gun, and the direction it shoots in.
const PORTS: Array[Vector3] = [Vector3(-4.33, DECK, 1.43), Vector3(0, DECK, 2.8), Vector3(4.33, DECK, 1.43)]
const AIM: Array[float] = [-PI * 0.25, 0.0, PI * 0.25]

const STONE: Array[Color] = [Color("#cdbf9f", 0.0), Color("#d8cbac", 0.0), Color("#c2b392", 0.0), Color("#e0d4b7", 0.0)]
const SLATE := WatchHouseModels.ROOF
const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const IRON := Color("#33363c", 0.0)
const BRONZE := Color("#b7802f", 0.0)
const BRIGHT := Color("#d9a648", 0.0)
const GOLD := Color("#efc354", 0.0)

static var _kept: Dictionary[String, ArrayMesh] = {}


static func has(def: BuildingDef) -> bool:
	return def.battery


## A gun's own space: its place in the wall is 0, +z looks out, +x is to the right of whoever looks out.
static func port(gun: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, AIM[gun]), PORTS[gun])


static func finished(b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var key := "%s %.1f" % [detail, alpha]
	if not _kept.has(key):
		var m := MeshBuilder.new()
		_floor(m, detail, 1.0)
		_walls(m, detail, 1.0)
		_hut(m, detail, 1.0)
		_yard(m, detail)
		if not detail:
			for i: int in 3:
				var one := MeshBuilder.new()
				one.box(Vector3(-0.22, 0.5, -2.0), Vector3(0.22, 0.92, 0.35), BRONZE)
				m.append(one, port(i))
		if alpha >= 0.0:
			for i: int in m.colors.size():
				m.colors[i].a = alpha
		_kept[key] = m.build()
	return _kept[key]


static func site(b: Building, progress: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	_floor(m, true, clampf(progress / 0.3, 0.2, 1.0))
	if progress > 0.2:
		_walls(m, true, clampf((progress - 0.15) / 0.7, 0.1, 1.0))
	if progress > 0.4:
		_hut(m, true, clampf((progress - 0.35) / 0.6, 0.15, 1.0))
	PortMeshes._crate(m, Vector3(3.6, 0, -2.4), 0.8)
	PortMeshes._sacks(m, Vector3(2.4, 0, -2.6))
	# a tripod with a block on its rope
	var top := Vector3(0.0, 4.4, 0.6)
	for foot: Vector2 in [Vector2(-1.6, -0.6), Vector2(1.6, -0.6), Vector2(0, 2.4)]:
		m.beam(Vector3(foot.x, DECK * 0.5, foot.y), top, 0.13, LIGHT)
	m.beam(top, Vector3(top.x, 2.2, top.z), 0.04, Color("#b99c62", 0.0))
	m.box(Vector3(-0.42, 1.75, 0.3), Vector3(0.42, 2.2, 0.9), STONE[1], true)
	return m.build()


static func parts(b: Building) -> Dictionary:
	var walls: Array[ArrayMesh] = []
	return {"base": finished(b, true), "walls": walls, "roof": ArrayMesh.new()}


## The height somebody stands on there.
static func floor_at(p: Vector2) -> float:
	if p.y >= BACK:
		return DECK
	if absf(p.x) <= RAMP.end.x + 0.05 and p.y > RAMP.position.y:
		return DECK * (p.y - RAMP.position.y) / RAMP.size.y
	return 0.0


static func _tint(c: Color, k: float) -> Color:
	return YardParts.tint(c, k)


## Half of the width of the floor at a depth.
static func _half(z: float) -> float:
	return SIDE if z <= TURN else lerpf(SIDE, FRONT, clampf((z - TURN) / (EDGE - TURN), 0.0, 1.0))


static func _floor(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := DECK * up
	var rows := 8 if detail else 2
	for i: int in rows:
		var z0 := lerpf(BACK, EDGE, i / float(rows))
		var z1 := lerpf(BACK, EDGE, (i + 1.0) / rows)
		if z0 < TURN and z1 > TURN:
			z1 = TURN if TURN - z0 > z1 - TURN else z1
		if i:
			z0 = maxf(z0, BACK)
		var w0 := _half(z0)
		var w1 := _half(z1)
		var n := 9 if detail else 1
		for k: int in n:
			var a := -1.0 + 2.0 * k / n
			var b := -1.0 + 2.0 * (k + 1.0) / n
			var c := _tint(STONE[floori(YardParts.dice(k + i * 11, 7) * 3.99)], 0.86 + 0.08 * YardParts.dice(k, i))
			m.quad(Vector3(a * w0, y, z0), Vector3(b * w0, y, z0), Vector3(b * w1, y, z1), Vector3(a * w1, y, z1), Vector3.UP, c)
	# the step at the back, on both sides of the ramp
	for s: int in [-1, 1]:
		var lo := minf(s * RAMP.end.x, s * SIDE)
		var hi := maxf(s * RAMP.end.x, s * SIDE)
		_stones(m, Vector2(lo, BACK), Vector2(hi, BACK), 0.0, y, Vector3.FORWARD, detail, 3)
		m.box(Vector3(lo, y - 0.1, BACK - 0.06), Vector3(hi, y + 0.02, BACK + 0.22), STONE[3])
	var r := RAMP
	var n := 5 if detail else 1
	for i: int in n:
		var a := i / float(n)
		var b := (i + 1.0) / n
		m.quad(Vector3(r.position.x, y * a, lerpf(r.position.y, r.end.y, a)), Vector3(r.end.x, y * a, lerpf(r.position.y, r.end.y, a)),
			Vector3(r.end.x, y * b, lerpf(r.position.y, r.end.y, b)), Vector3(r.position.x, y * b, lerpf(r.position.y, r.end.y, b)), Vector3(0, 0.97, -0.25), _tint(LIGHT, 0.9 + 0.1 * (i % 2)))
		if detail:
			var z := lerpf(r.position.y, r.end.y, a)
			m.box(Vector3(r.position.x + 0.5, y * a - 0.02, z), Vector3(r.end.x - 0.5, y * a + 0.035, z + 0.07), _tint(WOOD, 0.9))
	for x: float in [r.position.x, r.end.x]:
		m.beam(Vector3(x, 0.03, r.position.y), Vector3(x, y + 0.03, r.end.y), 0.12, WOOD)


static func _stones(m: MeshBuilder, a: Vector2, b: Vector2, y0: float, y1: float, out: Vector3, detail: bool, salt: int) -> void:
	var one := MeshBuilder.new()
	YardParts.stones(one, a, b, y0, y1, out, detail, salt)
	_pale(one)
	m.append(one, Transform3D.IDENTITY)


## The stones of everywhere, but pale and warm.
static func _pale(m: MeshBuilder) -> void:
	for i: int in m.colors.size():
		var c := m.colors[i]
		m.colors[i] = Color(minf(c.r * 1.42, 1.0), minf(c.g * 1.32, 1.0), minf(c.b * 1.12, 1.0), c.a)


static func _block(m: MeshBuilder, lo: Vector3, hi: Vector3, detail: bool, salt: int) -> void:
	var one := MeshBuilder.new()
	YardParts.block(one, lo, hi, detail, salt)
	_pale(one)
	m.append(one, Transform3D.IDENTITY)


## Three sides with an opening each, two short ones, and pillars with a ball between them.
static func _walls(m: MeshBuilder, detail: bool, up: float) -> void:
	var top := DECK + HIGH
	var y := maxf(top * up, 0.15)
	var sides: Array[Array] = [[Transform3D(Basis.IDENTITY, Vector3(0, 0, PORTS[1].z)), FRONT * 2.0]]
	for i: int in [0, 2]:
		sides.append([Transform3D(Basis(Vector3.UP, AIM[i]), Vector3(PORTS[i].x, 0, PORTS[i].z)), Vector2(SIDE - FRONT, EDGE - TURN).length()])
	for k: int in sides.size():
		var wide: float = sides[k][1] * 0.5
		var one := MeshBuilder.new()
		var gap := 0.46
		_block(one, Vector3(-wide, 0, 0), Vector3(-gap, y, THICK), detail, 20 + k)
		_block(one, Vector3(gap, 0, 0), Vector3(wide, y, THICK), detail, 30 + k)
		_block(one, Vector3(-gap, 0, 0.02), Vector3(gap, minf(y, DECK + SILL), THICK - 0.02), detail, 40 + k)
		if up >= 1.0:
			for s: int in [-1, 1]:
				# a coping in blocks, and the cheeks of the opening
				var from := gap - 0.05
				var n := 4 if detail else 1
				for i: int in n:
					var a := lerpf(from, wide, i / float(n))
					var b := lerpf(from, wide, (i + 1.0) / n) - (0.03 if detail else 0.0)
					one.box(Vector3(minf(s * a, s * b), top, -0.07), Vector3(maxf(s * a, s * b), top + 0.13, THICK + 0.08), _tint(STONE[3], 0.98 + 0.05 * (i % 2)))
				if detail:
					one.box(Vector3(s * (gap + 0.06) - 0.09, DECK + SILL, -0.05), Vector3(s * (gap + 0.06) + 0.09, top, THICK + 0.06), _tint(STONE[3], 1.03))
			if detail:
				one.box(Vector3(-gap - 0.1, DECK + SILL - 0.02, -0.06), Vector3(gap + 0.1, DECK + SILL + 0.06, THICK + 0.07), _tint(STONE[3], 0.95))
				# a golden sun under each opening, for whoever comes from the sea
				for i: int in 4:
					var ray := MeshBuilder.new()
					ray.box(Vector3(-0.3, -0.045, 0), Vector3(0.3, 0.045, 0.04), GOLD)
					one.append(ray, Transform3D(Basis(Vector3.BACK, i * PI / 4.0), Vector3(0, DECK - 0.02, THICK)))
				one.box(Vector3(-0.15, DECK - 0.17, THICK), Vector3(0.15, DECK + 0.13, THICK + 0.07), BRIGHT)
		m.append(one, sides[k][0])
	for s: int in [-1, 1]:
		_block(m, Vector3(s * SIDE - (0.0 if s < 0 else 0.5), 0, BACK), Vector3(s * SIDE + (0.5 if s < 0 else 0.0), y, TURN), detail, 50 + s)
		if up >= 1.0:
			m.box(Vector3(s * (SIDE - 0.25) - 0.32, top, BACK - 0.05), Vector3(s * (SIDE - 0.25) + 0.32, top + 0.13, TURN), STONE[3])
		for at: Vector2 in [Vector2(FRONT - 0.02, EDGE - 0.34), Vector2(SIDE - 0.34, TURN + 0.02), Vector2(SIDE - 0.3, BACK + 0.1)]:
			var tall := top + 0.28 if up >= 1.0 else y
			var post := MeshBuilder.new()
			_block(post, Vector3(-0.38, 0, -0.38), Vector3(0.38, tall, 0.38), detail, 60)
			if up >= 1.0:
				post.box(Vector3(-0.44, tall, -0.44), Vector3(0.44, tall + 0.12, 0.44), STONE[3])
				_ball(post, Vector3(0, tall + 0.32, 0), 0.22, STONE[1], detail)
			m.append(post, Transform3D(Basis(Vector3.UP, s * (PI / 8.0 if at.y > 0.0 else 0.0)), Vector3(s * at.x, 0, at.y)))


static func _ball(m: MeshBuilder, at: Vector3, r: float, c: Color, detail := true) -> void:
	if not detail:
		m.box(at - Vector3.ONE * r * 0.85, at + Vector3.ONE * r * 0.85, c)
		return
	var a := r * 0.62
	m.box(at - Vector3(r, a, a), at + Vector3(r, a, a), c, true)
	m.box(at - Vector3(a, r, a), at + Vector3(a, r, a), _tint(c, 1.07), true)
	m.box(at - Vector3(a, a, r), at + Vector3(a, a, r), c, true)


static func _hut(m: MeshBuilder, detail: bool, up: float) -> void:
	var r := HUT
	var y := HUT_TOP * minf(up / 0.7, 1.0)
	_block(m, Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, y, r.end.y), detail, 70)
	if up < 0.7:
		return
	var one := MeshBuilder.new()
	var slate: Array[Color] = []
	slate.assign(SLATE)
	YardParts.roof(one, r.grow(0.22), HUT_TOP - 0.02, HUT_TOP + 0.95, true, slate, detail, clampf((up - 0.6) / 0.4, 0.2, 1.0))
	m.append(one, Transform3D.IDENTITY)
	if up < 1.0:
		return
	# gables of stone, in steps under the roof
	var mid := r.get_center().x
	for i: int in 3:
		var half := (r.size.x * 0.5 - 0.1) * (1.0 - (i + 0.6) / 3.4)
		for z: float in [r.position.y, r.end.y - 0.12]:
			m.box(Vector3(mid - half, HUT_TOP + i * 0.26 - 0.02, z), Vector3(mid + half, HUT_TOP + (i + 1) * 0.26, z + 0.12), _tint(STONE[i], 0.95))
	# the arched door, with bands and a lock nobody has the key of
	var x := r.end.x
	var z := r.get_center().y
	for i: int in 3:
		var w: float = [0.5, 0.5, 0.36][i]
		var lo: float = [0.0, 0.7, 1.28][i]
		var hi: float = [0.7, 1.28, 1.5][i]
		m.box(Vector3(x - 0.02, lo, z - w - 0.12), Vector3(x + 0.05, hi + (0.12 if i == 2 else 0.0), z + w + 0.12), _tint(STONE[3], 0.96))
	for i: int in 3:
		var w: float = [0.42, 0.42, 0.28][i]
		m.box(Vector3(x, [0.0, 0.7, 1.28][i], z - w), Vector3(x + 0.08, [0.7, 1.28, 1.46][i], z + w), WOOD)
	if detail:
		for h: float in [0.35, 1.05]:
			m.box(Vector3(x + 0.06, h, z - 0.42), Vector3(x + 0.105, h + 0.08, z + 0.42), IRON)
		m.box(Vector3(x + 0.08, 0.68, z + 0.14), Vector3(x + 0.14, 0.86, z + 0.3), BRIGHT)
		m.box(Vector3(x, 0, z - 0.5), Vector3(x + 0.35, 0.09, z + 0.5), STONE[3])


static func _yard(m: MeshBuilder, detail: bool) -> void:
	# the mast, on a stone foot
	_block(m, Vector3(MAST.x - 0.32, 0, MAST.z - 0.32), Vector3(MAST.x + 0.32, 0.42, MAST.z + 0.32), detail, 80)
	m.box(Vector3(MAST.x - 0.06, 0.4, MAST.z - 0.06), Vector3(MAST.x + 0.06, MAST_TOP, MAST.z + 0.06), LIGHT)
	_ball(m, Vector3(MAST.x, MAST_TOP + 0.1, MAST.z), 0.13, GOLD, detail)
	for h: Vector3 in HEAPS:
		heap(m, h, 4 if detail else 1)
	if not detail:
		m.box(Vector3(BENCH.position.x, 0.3, BENCH.position.y), Vector3(BENCH.end.x, SEAT, BENCH.end.y), LIGHT)
		return
	var r := BENCH
	m.box(Vector3(r.position.x, SEAT - 0.08, r.position.y), Vector3(r.end.x, SEAT, r.end.y), LIGHT, true)
	for x: float in [r.position.x + 0.15, r.end.x - 0.27]:
		m.box(Vector3(x, 0, r.position.y + 0.05), Vector3(x + 0.12, SEAT - 0.08, r.end.y - 0.05), WOOD)
	PortMeshes._coil(m, Vector3(1.75, 0, -2.75), 0.34)
	PortMeshes._bucket(m, Vector3(2.0, DECK, -0.98))
	PortMeshes._bucket(m, Vector3(-2.0, DECK, -0.98))
	# rammers and sponges on a rack at the hut
	var z := HUT.end.y + 0.04
	for i: int in 3:
		var x := HUT.position.x + 0.55 + i * 0.42
		m.box(Vector3(x - 0.025, DECK + 0.02, z), Vector3(x + 0.025, DECK + 1.75, z + 0.05), LIGHT)
		m.box(Vector3(x - 0.07, DECK + 1.62, z - 0.03), Vector3(x + 0.07, DECK + 1.86, z + 0.09), Color("#e8dcc0", 0.0) if i % 2 else WOOD)


## Iron balls in a square heap on a wooden frame, `n` along each side below.
static func heap(m: MeshBuilder, at: Vector3, n: int) -> void:
	var r := 0.115
	if n == 1:
		m.box(at + Vector3(-0.42, 0, -0.42), at + Vector3(0.42, 0.24, 0.42), IRON)
		m.box(at + Vector3(-0.2, 0.24, -0.2), at + Vector3(0.2, 0.55, 0.2), IRON)
		return
	var half := n * r + 0.05
	for s: int in [-1, 1]:
		m.box(at + Vector3(-half, 0, minf(s * half, s * (half - 0.07))), at + Vector3(half, 0.1, maxf(s * half, s * (half - 0.07))), LIGHT)
		m.box(at + Vector3(minf(s * half, s * (half - 0.07)), 0, -half), at + Vector3(maxf(s * half, s * (half - 0.07)), 0.1, half), LIGHT)
	for layer: int in n:
		var k := n - layer
		for x: int in k:
			for z: int in k:
				if layer < n - 1 and x > 0 and x < k - 1 and z > 0 and z < k - 1:
					continue
				var p := at + Vector3((x - (k - 1) * 0.5) * r * 2.0, r + 0.02 + layer * r * 1.5, (z - (k - 1) * 0.5) * r * 2.0)
				var c := _tint(IRON, 0.95 + 0.2 * YardParts.dice(x + z * 5, layer))
				m.box(p - Vector3(r, r * 0.6, r * 0.6), p + Vector3(r, r * 0.6, r * 0.6), c)
				m.box(p - Vector3(r * 0.6, r, r * 0.6), p + Vector3(r * 0.6, r, r * 0.6), _tint(c, 1.15))
				m.box(p - Vector3(r * 0.6, r * 0.6, r), p + Vector3(r * 0.6, r * 0.6, r), c)


# --- the gun -------------------------------------------------------------------------------------------------

## The axis of the barrel above the ground, how far the muzzle and the breech are from the middle.
const AXIS := 0.74
const MUZZLE := 1.35
const BREECH := 1.0


## The barrel alone along z, its middle at 0: thicker in the middle than it is honest, with a sun on its back.
static func barrel(m: MeshBuilder) -> void:
	var rings: Array[Vector3] = [Vector3(-0.92, -0.8, 0.2), Vector3(-0.8, -0.2, 0.235), Vector3(-0.2, -0.1, 0.27), Vector3(-0.1, 0.45, 0.2), Vector3(0.45, 0.53, 0.225), Vector3(0.53, 1.12, 0.165), Vector3(1.12, 1.22, 0.2), Vector3(1.22, 1.35, 0.235)]
	for i: int in rings.size():
		var g := rings[i]
		var c := BRIGHT if i in [2, 4, 6] else BRONZE
		var a := g.z * 0.6
		m.box(Vector3(-g.z, -a, g.x), Vector3(g.z, a, g.y), c, true)
		m.box(Vector3(-a, -g.z, g.x), Vector3(a, g.z, g.y), _tint(c, 1.08), true)
		m.box(Vector3(-g.z * 0.84, -g.z * 0.84, g.x + 0.005), Vector3(g.z * 0.84, g.z * 0.84, g.y - 0.005), _tint(c, 1.02), true)
	# the bore, a knob at the breech, handles and the pins it rests on
	m.box(Vector3(-0.1, -0.1, 1.33), Vector3(0.1, 0.1, 1.356), Color("#17161a", 0.0), true)
	m.box(Vector3(-0.07, -0.07, -1.0), Vector3(0.07, 0.07, -0.9), BRIGHT, true)
	m.box(Vector3(-0.36, -0.08, -0.08), Vector3(0.36, 0.06, 0.06), BRONZE, true)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.1 - 0.025, 0.2, -0.02), Vector3(s * 0.1 + 0.025, 0.3, 0.26), BRIGHT, true)
	m.box(Vector3(-0.09, 0.235, -0.56), Vector3(0.09, 0.26, -0.38), GOLD)
	m.box(Vector3(-0.02, 0.23, -0.72), Vector3(0.02, 0.25, -0.67), Color("#17161a", 0.0))


static func wheel(m: MeshBuilder, at: Vector3, r: float, s: int) -> void:
	var a := r * 0.55
	var c := _tint(WOOD, 0.95)
	for i: int in 3:
		var w: float = [r, r * 0.8, a][i]
		var h: float = [a, r * 0.8, r][i]
		m.box(at + Vector3(-0.06, -h, -w), at + Vector3(0.06, h, w), _tint(c, 0.96 + 0.05 * i), true)
	m.box(at + Vector3(-0.09, -0.05, -0.05), at + Vector3(0.09, 0.05, 0.05), IRON, true)
	m.box(at + Vector3(s * 0.062 - 0.006, -a * 0.9, -0.025), at + Vector3(s * 0.062 + 0.006, a * 0.9, 0.025), LIGHT)


## A gun on its carriage, on the ground, its muzzle towards +z.
static func gun(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		# cheeks in steps, lower to the back
		for step: Vector3 in [Vector3(-0.98, -0.62, 0.42), Vector3(-0.62, -0.3, 0.55), Vector3(-0.3, 0.5, 0.7)]:
			m.box(Vector3(s * 0.34 - 0.06, 0.2, step.x), Vector3(s * 0.34 + 0.06, step.z, step.y), _tint(LIGHT, 0.98 + step.z * 0.08), true)
		m.box(Vector3(s * 0.34 - 0.075, 0.6, -0.12), Vector3(s * 0.34 + 0.075, 0.74, 0.12), IRON, true)
		for z: float in [-0.68, 0.3]:
			wheel(m, Vector3(s * 0.49, 0.2, z), 0.2 if z < 0.0 else 0.23, s)
		# the sun of the settlement on its side
		for i: int in 4:
			var ray := MeshBuilder.new()
			ray.box(Vector3(-0.015, -0.03, -0.15), Vector3(0.015, 0.03, 0.15), GOLD, true)
			m.append(ray, Transform3D(Basis(Vector3.RIGHT, i * PI / 4.0), Vector3(s * 0.405, 0.42, 0.06)))
		m.box(Vector3(s * 0.405 - 0.03, 0.34, -0.02), Vector3(s * 0.405 + 0.03, 0.5, 0.14), BRIGHT, true)
	for z: float in [-0.68, 0.3]:
		m.box(Vector3(-0.5, 0.15, z - 0.06), Vector3(0.5, 0.27, z + 0.06), WOOD, true)
	m.box(Vector3(-0.3, 0.26, -0.9), Vector3(0.3, 0.34, 0.4), _tint(WOOD, 0.9), true)
	m.box(Vector3(-0.13, 0.34, -0.86), Vector3(0.13, 0.5, -0.5), LIGHT, true)
	var one := MeshBuilder.new()
	barrel(one)
	m.append(one, Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0, AXIS, 0)))


static func gun_mesh() -> ArrayMesh:
	if not _kept.has("gun"):
		var m := MeshBuilder.new()
		gun(m)
		_kept["gun"] = m.build()
	return _kept["gun"]


## A gull: 0 = sitting, 1 and 2 = its wings up and down. It looks towards +z.
static func gull(how: int) -> ArrayMesh:
	var key := "gull%d" % how
	if _kept.has(key):
		return _kept[key]
	var m := MeshBuilder.new()
	var white := Color("#f4f2ea", 0.0)
	var grey := Color("#aeb6bd", 0.0)
	var beak := Color("#e8a93a", 0.0)
	var y := 0.13 if how == 0 else 0.0
	m.box(Vector3(-0.09, y, -0.2), Vector3(0.09, y + 0.16, 0.18), white, true)
	m.box(Vector3(-0.05, y + 0.05, -0.36), Vector3(0.05, y + 0.12, -0.2), white if how else Color("#33363a", 0.0), true)
	m.box(Vector3(-0.06, y + 0.12, 0.1), Vector3(0.06, y + 0.29, 0.25), white, true)
	m.box(Vector3(-0.02, y + 0.17, 0.25), Vector3(0.02, y + 0.21, 0.35), beak, true)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.062 - 0.006, y + 0.21, 0.18), Vector3(s * 0.062 + 0.006, y + 0.24, 0.21), Color("#17161a", 0.0), true)
		if how == 0:
			m.box(Vector3(s * 0.095 - 0.02, y + 0.03, -0.3), Vector3(s * 0.095 + 0.02, y + 0.15, 0.12), grey, true)
			m.box(Vector3(s * 0.04 - 0.012, 0, 0.0), Vector3(s * 0.04 + 0.012, y, 0.03), beak, true)
			m.box(Vector3(s * 0.04 - 0.03, 0, 0.0), Vector3(s * 0.04 + 0.03, 0.015, 0.08), beak, true)
		else:
			var tip := 0.42 if how == 1 else -0.2
			m.beam(Vector3(s * 0.08, y + 0.1, 0), Vector3(s * 0.45, y + 0.1 + tip * 0.6, 0), 0.05, grey)
			for k: int in 3:
				var a := 0.08 + 0.2 * k
				var h := y + 0.1 + tip * (a - 0.08) * 1.6
				m.box(Vector3(minf(s * a, s * (a + 0.21)), h, -0.12 + 0.02 * k), Vector3(maxf(s * a, s * (a + 0.21)), h + 0.04, 0.12 - 0.02 * k), grey if k < 2 else Color("#33363a", 0.0), true)
	_kept[key] = m.build()
	return _kept[key]


# --- things that people carry and hold -------------------------------------------------------------------------

static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"cannon_gun":
			gun(m)
		&"cannon":
			var one := MeshBuilder.new()
			gun(one)
			m.append(one, Transform3D(Basis.from_scale(Vector3.ONE * 0.5), Vector3(0, -0.16, 0)))
		&"cannon_barrel":
			barrel(m)
		&"cannon_raw":
			barrel(m)
			for i: int in m.colors.size():
				m.colors[i] = Color(m.colors[i].lerp(Color("#5e5048"), 0.72), 0.0)
		&"trestle":
			for s: int in [-1, 1]:
				m.beam(Vector3(-0.22, 0, s * 0.42), Vector3(0, 0.72, s * 0.24), 0.09, WOOD)
				m.beam(Vector3(0.22, 0, s * 0.42), Vector3(0, 0.72, s * 0.24), 0.09, WOOD)
			m.box(Vector3(-0.08, 0.64, -0.48), Vector3(0.08, 0.76, 0.48), LIGHT)
			for s: int in [-1, 1]:
				m.box(Vector3(-0.08, 0.76, s * 0.3 - 0.06), Vector3(0.08, 0.86, s * 0.3 + 0.06), WOOD)
		&"mould_pit":
			for i: int in 10:
				var a := i * TAU / 10.0
				var one := MeshBuilder.new()
				one.box(Vector3(-0.2, 0, -0.11), Vector3(0.2, 0.2 + 0.05 * (i % 2), 0.11), _tint(STONE[i % 4], 0.72))
				m.append(one, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 0.62, 0, cos(a) * 0.62)))
			m.level(Vector2(-0.52, -0.52), Vector2(0.52, 0.52), 0.02, IronModels.SAND)
		&"mould_clay":
			var clay := Color("#a8714c", 0.0)
			for g: Vector3 in [Vector3(0.0, 0.7, 0.36), Vector3(0.7, 1.4, 0.32), Vector3(1.4, 2.0, 0.29)]:
				m.box(Vector3(-g.z, g.x, -g.z * 0.6), Vector3(g.z, g.y, g.z * 0.6), clay)
				m.box(Vector3(-g.z * 0.6, g.x, -g.z), Vector3(g.z * 0.6, g.y, g.z), _tint(clay, 1.07))
				m.box(Vector3(-g.z * 0.84, g.x, -g.z * 0.84), Vector3(g.z * 0.84, g.y - 0.005, g.z * 0.84), _tint(clay, 1.03))
			for y: float in [0.3, 0.85, 1.25, 1.75]:
				var r := 0.37 if y < 0.7 else 0.335 if y < 1.4 else 0.305
				m.box(Vector3(-r, y, -r * 0.62), Vector3(r, y + 0.07, r * 0.62), IRON)
				m.box(Vector3(-r * 0.62, y, -r), Vector3(r * 0.62, y + 0.07, r), IRON)
				m.box(Vector3(-r * 0.86, y, -r * 0.86), Vector3(r * 0.86, y + 0.07, r * 0.86), IRON)
		&"mould_half":
			var clay := Color("#a8714c", 0.0)
			for g: Vector3 in [Vector3(0.0, 0.7, 0.36), Vector3(0.7, 1.4, 0.32), Vector3(1.4, 2.0, 0.29)]:
				m.box(Vector3(-g.z * 0.8, g.x, -g.z), Vector3(g.z * 0.8, g.y, -g.z + 0.1), clay, true)
				for s: int in [-1, 1]:
					m.box(Vector3(s * g.z * 0.9 - 0.05, g.x, -g.z * 0.8), Vector3(s * g.z * 0.9 + 0.05, g.y, -0.04), _tint(clay, 0.9), true)
		&"mould_bits":
			var clay := Color("#a8714c", 0.0)
			for i: int in 11:
				var a := i * 2.4
				var r := 0.35 + 0.055 * i
				var one := MeshBuilder.new()
				var k := 0.09 + 0.07 * YardParts.dice(i, 3)
				one.box(Vector3(-k, 0, -k * 0.7), Vector3(k, k * 0.8, k * 0.7), _tint(clay, 0.85 + 0.25 * YardParts.dice(i, 9)))
				m.append(one, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * r, 0, -absf(cos(a)) * r * 0.7 - 0.1)))
		&"mould_glow":
			m.box(Vector3(-0.16, -0.04, -0.16), Vector3(0.16, 0.03, 0.16), IronModels.HOTTER)
