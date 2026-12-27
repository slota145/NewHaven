class_name YardParts
extends RefCounted
## Walls and roofs of the big buildings at the harbour (the big shipyard, the harbour warehouse, the crane's hut), which
## are not one house with four walls. Everything in metres of the building's own space.

const PLASTER := HouseModels.PLASTER
const TIMBER := HouseModels.TIMBER
const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const SHINGLES: Array[Color] = [Color("#8a4f30", 0.0), Color("#7b452a", 0.0), Color("#96593a", 0.0)]
const SLATES: Array[Color] = [Color("#55575c", 0.0), Color("#4a4c52", 0.0), Color("#62646a", 0.0)]


static func tint(c: Color, k: float) -> Color:
	return HouseModels._shade(c, k)


static func dice(i: int, k: int) -> float:
	return RegionGenerator.hash01(913, i, k)


## A gable roof over r (with its overhang); its ridge runs along z or along x. share: how much of it is covered.
static func roof(m: MeshBuilder, r: Rect2, eave: float, ridge: float, along_z: bool, colors: Array[Color], detail: bool, share := 1.0) -> void:
	var from := r.position.y if along_z else r.position.x
	var to := r.end.y if along_z else r.end.x
	var middle := r.get_center().x if along_z else r.get_center().y
	var half := (r.size.x if along_z else r.size.y) * 0.5
	var at := func(u: float, v: float, y: float) -> Vector3:
		return Vector3(middle + v, y, u) if along_z else Vector3(u, y, middle + v)
	var slope := (ridge - eave) / half
	var rows := ceili(sqrt(half * half + (ridge - eave) * (ridge - eave)) / (0.42 if detail else 1.6))
	const THICK := 0.12
	for s: int in [-1, 1]:
		var up: Vector3 = (at.call(0.0, s * slope, 1.0) as Vector3) - (at.call(0.0, 0.0, 0.0) as Vector3)
		up = up.normalized()
		var out: Vector3 = ((at.call(0.0, float(s), 0.0) as Vector3) - (at.call(0.0, 0.0, 0.0) as Vector3)).normalized()
		for i: int in rows:
			if i / float(rows) > share:
				break
			var a := half * (1.0 - i / float(rows))
			var b := half * (1.0 - (i + 1) / float(rows))
			var ya := ridge - a * slope + 0.05
			var yb := ridge - b * slope
			var u := from
			var k := 0
			while u < to - 0.01:
				var next := minf(u + 0.9 + 1.1 * dice(i + s * 40, k), to) if detail else to
				if to - next < 0.35:
					next = to
				var c := tint(colors[floori(dice(i * 3 + s, k) * 2.99)], 0.94 + 0.12 * dice(k, i))
				m.quad(at.call(u, s * a, ya), at.call(next, s * a, ya), at.call(next, s * b, yb), at.call(u, s * b, yb), up, c)
				if detail or i == 0:  # the lower edge of the row
					var low := 0.05 if i else THICK
					m.quad(at.call(u, s * a, ya), at.call(next, s * a, ya), at.call(next, s * a, ya - low), at.call(u, s * a, ya - low), out, tint(c, 0.72))
				u = next
				k += 1
		var done := minf(share, 1.0)
		var top := half * (1.0 - done)
		var y0 := ridge - half * slope - 0.07
		var y1 := ridge - top * slope - 0.07
		m.quad(at.call(from, s * half, y0), at.call(to, s * half, y0), at.call(to, s * top, y1), at.call(from, s * top, y1), -up, tint(WOOD, 0.75))
		for end: float in [from, to]:
			var face: Vector3 = (at.call(1.0 if end == to else -1.0, 0.0, 0.0) as Vector3) - (at.call(0.0, 0.0, 0.0) as Vector3)
			face.x = signf(face.x) if not along_z else 0.0
			face.z = signf(face.z) if along_z else 0.0
			m.beam(at.call(end, s * half, y0 + 0.04), at.call(end, s * top, y1 + 0.04), 0.17, LIGHT)
	if share >= 1.0:
		m.beam(at.call(from - 0.05, 0.0, ridge + 0.05), at.call(to + 0.05, 0.0, ridge + 0.05), 0.24, tint(colors[1], 0.85))


## The triangle under the roof at the end `u`, with its timbers. out: which way it looks along the ridge (1 or -1).
static func gable(m: MeshBuilder, middle: float, half: float, eave: float, ridge: float, u: float, out: int, along_z: bool, c := PLASTER) -> void:
	var at := func(v: float, y: float, d: float) -> Vector3:
		return Vector3(middle + v, y, u + out * d) if along_z else Vector3(u + out * d, y, middle + v)
	var n := Vector3(0, 0, out) if along_z else Vector3(out, 0, 0)
	for way: Vector3 in [n, -n]:
		m.quad(at.call(-half, eave, 0.0), at.call(half, eave, 0.0), at.call(0.0, ridge, 0.0), at.call(0.0, ridge, 0.0), way, c)
	m.beam(at.call(-half, eave, 0.03), at.call(half, eave, 0.03), 0.18, TIMBER)
	m.beam(at.call(0.0, eave, 0.03), at.call(0.0, ridge - 0.1, 0.03), 0.15, TIMBER)
	for s: int in [-1, 1]:
		m.beam(at.call(s * half, eave, 0.03), at.call(0.0, ridge, 0.03), 0.16, TIMBER)
		m.beam(at.call(s * half * 0.5, eave, 0.03), at.call(s * half * 0.5, (eave + ridge) * 0.5, 0.03), 0.13, TIMBER)


## A half-timbered wall from a to b (x, z), y0 to y1; out: the way it looks. windows: places along it (0..1).
static func wall(m: MeshBuilder, a: Vector2, b: Vector2, y0: float, y1: float, out: Vector3, windows: Array = [], detail := true, lit := false) -> void:
	var p := Vector3(a.x, 0, a.y)
	var q := Vector3(b.x, 0, b.y)
	var long := p.distance_to(q)
	var along := (q - p) / long
	var up := Vector3.UP
	for way: float in [0.0, -0.14]:
		var o := out * way
		m.quad(p + o + up * y0, q + o + up * y0, q + o + up * y1, p + o + up * y1, out if way == 0.0 else -out, PLASTER if way == 0.0 else tint(PLASTER, 0.9))
	var posts := maxi(roundi(long / 2.0), 1)
	for i: int in posts + 1:
		var at := p + along * long * i / posts
		m.beam(at + up * y0, at + up * y1, 0.2, TIMBER)
		if detail and i < posts and i % 2 == 0 and windows.is_empty():
			m.beam(at + up * (y0 + 0.1) + out * 0.02, at + along * long / posts + up * (y1 - 0.1) + out * 0.02, 0.12, WOOD)
	for y: float in [y0 + 0.08, y1 - 0.08]:
		m.beam(p + up * y, q + up * y, 0.2, TIMBER)
	for t: float in windows:
		window(m, p + along * long * t + up * (y0 + (y1 - y0) * 0.55), along, out, 0.9, 0.95, lit)


## White frame and small panes.
static func window(m: MeshBuilder, at: Vector3, along: Vector3, out: Vector3, wide: float, tall: float, lit := false) -> void:
	var up := Vector3.UP
	var w := along * wide * 0.5
	var h := up * tall * 0.5
	var o := at + out * 0.06
	m.quad(o - w - h, o + w - h, o + w + h, o - w + h, out, HouseModels.LAMP if lit else HouseModels.PANE)
	for k: float in [-1.0, -0.33, 0.33, 1.0]:
		m.beam(o + w * k - h, o + w * k + h, 0.09 if absf(k) == 1.0 else 0.05, HouseModels.LINEN)
	for k: float in [-1.0, 0.0, 1.0]:
		m.beam(o - w + h * k, o + w + h * k, 0.09 if absf(k) == 1.0 else 0.05, HouseModels.LINEN)


## Stone courses on one face; a and b: its lower ends.
static func stones(m: MeshBuilder, a: Vector2, b: Vector2, y0: float, y1: float, out: Vector3, detail := true, salt := 0) -> void:
	var p := Vector3(a.x, 0, a.y)
	var q := Vector3(b.x, 0, b.y)
	var long := p.distance_to(q)
	var along := (q - p) / long
	var course := 0.36 if detail else y1 - y0
	var y := y0
	var row := 0
	while y < y1 - 0.01:
		var top := minf(y + course, y1)
		var u := 0.0
		var k := 0
		while u < long - 0.01:
			var next := minf(u + 0.45 + 0.5 * dice(row * 7 + salt, k), long) if detail else long
			if long - next < 0.25:
				next = long
			var c := tint(HouseModels.STONES[floori(dice(row + salt, k * 5) * 3.99)], 0.95 + 0.1 * dice(k, row))
			m.quad(p + along * u + Vector3(0, y, 0), p + along * next + Vector3(0, y, 0), p + along * next + Vector3(0, top, 0), p + along * u + Vector3(0, top, 0), out, c)
			u = next
			k += 1
		y = top
		row += 1


## A stone block with four faces of courses and a flat top.
static func block(m: MeshBuilder, lo: Vector3, hi: Vector3, detail := true, salt := 0) -> void:
	stones(m, Vector2(lo.x, hi.z), Vector2(hi.x, hi.z), lo.y, hi.y, Vector3.BACK, detail, salt)
	stones(m, Vector2(lo.x, lo.z), Vector2(hi.x, lo.z), lo.y, hi.y, Vector3.FORWARD, detail, salt + 3)
	stones(m, Vector2(hi.x, lo.z), Vector2(hi.x, hi.z), lo.y, hi.y, Vector3.RIGHT, detail, salt + 5)
	stones(m, Vector2(lo.x, lo.z), Vector2(lo.x, hi.z), lo.y, hi.y, Vector3.LEFT, detail, salt + 9)
	m.quad(Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3.UP, HouseModels.STONES[3])


## A square of stone slabs made of some rectangles, from `low` in the ground up to `top`.
static func paving(m: MeshBuilder, rows: Array[Rect2], low: float, top: float, detail: bool) -> void:
	for k: int in rows.size():
		var r := rows[k]
		m.box(Vector3(r.position.x + 0.05, low, r.position.y + 0.02), Vector3(r.end.x - 0.05, top - 0.03, r.end.y - 0.02), tint(HouseModels.STONES[2], 0.85))
		if not detail:
			m.quad(Vector3(r.position.x + 0.05, top, r.position.y), Vector3(r.end.x - 0.05, top, r.position.y), Vector3(r.end.x - 0.05, top, r.end.y), Vector3(r.position.x + 0.05, top, r.end.y), Vector3.UP, HouseModels.STONES[1])
			continue
		for row: int in roundi(r.size.y):
			var x := r.position.x + 0.05
			var n := 0
			while x < r.end.x - 0.1:
				var next := minf(x + 0.9 + 0.8 * dice(row + k * 9, n), r.end.x - 0.05)
				if r.end.x - next < 0.5:
					next = r.end.x - 0.05
				var c := tint(HouseModels.STONES[floori(dice(n + k, row * 5) * 3.99)], 0.98 + 0.1 * dice(n, row))
				var z := r.position.y + row
				m.quad(Vector3(x + 0.02, top, z + 0.02), Vector3(next - 0.02, top, z + 0.02), Vector3(next - 0.02, top, z + 0.98), Vector3(x + 0.02, top, z + 0.98), Vector3.UP, c)
				x = next
				n += 1


## Boards to walk on, along z, with their edge.
static func floor_boards(m: MeshBuilder, r: Rect2, y: float, detail := true) -> void:
	var n := maxi(roundi(r.size.x / (0.4 if detail else 2.0)), 1)
	for i: int in n:
		var x0 := r.position.x + r.size.x * i / n
		var x1 := r.position.x + r.size.x * (i + 1) / n
		m.box(Vector3(x0 + 0.01, y - 0.12, r.position.y), Vector3(x1 - 0.01, y, r.end.y), tint(LIGHT, 0.92 + 0.14 * dice(i, 77)), true)


## Railing between two points at the same height.
static func railing(m: MeshBuilder, a: Vector3, b: Vector3) -> void:
	var n := maxi(roundi(a.distance_to(b) / 0.8), 1)
	for i: int in n + 1:
		var p := a.lerp(b, i / float(n))
		m.beam(p, p + Vector3(0, 0.95, 0), 0.1, WOOD)
	for y: float in [0.5, 0.95]:
		m.beam(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.09, LIGHT)


static func ladder(m: MeshBuilder, foot: Vector3, top: Vector3, side: Vector3) -> void:
	for s: int in [-1, 1]:
		m.beam(foot + side * s * 0.25, top + side * s * 0.25, 0.08, LIGHT)
	var n := maxi(floori(foot.distance_to(top) / 0.35), 1)
	for i: int in range(1, n):
		var p := foot.lerp(top, i / float(n))
		m.beam(p - side * 0.25, p + side * 0.25, 0.06, WOOD)


## A wheel somebody walks in: around x, its middle at the origin. Only this turns.
static func treadwheel(radius: float, wide: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	add_treadwheel(m, radius, wide)
	return m.build()


static func add_treadwheel(m: MeshBuilder, radius: float, wide: float) -> void:
	const PARTS := 18
	for i: int in PARTS:
		var a := TAU * i / PARTS
		var b := TAU * (i + 1) / PARTS
		var p := Vector3(0, cos(a), sin(a)) * radius
		var q := Vector3(0, cos(b), sin(b)) * radius
		for s: int in [-1, 1]:
			var x := Vector3(s * wide * 0.5, 0, 0)
			m.beam(p + x, q + x, 0.16, LIGHT if i % 2 else tint(LIGHT, 0.9))
		m.beam(p * 0.98 - Vector3(wide * 0.5, 0, 0), p * 0.98 + Vector3(wide * 0.5, 0, 0), 0.12, tint(HouseModels.PALE, 0.95))
	for s: int in [-1, 1]:
		var x := Vector3(s * wide * 0.5, 0, 0)
		for i: int in 4:
			var a := PI * i / 4.0
			var p := Vector3(0, cos(a), sin(a)) * radius
			m.beam(x - p, x + p, 0.11, WOOD)
	m.beam(Vector3(-wide * 0.5 - 0.35, 0, 0), Vector3(wide * 0.5 + 0.35, 0, 0), 0.28, TIMBER)
