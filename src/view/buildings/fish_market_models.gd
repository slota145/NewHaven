class_name FishMarketModels
extends RefCounted
## The fish market: an eight-sided open hall with a bell in its turret, a counter at its front and a stall under a striped
## awning set at an angle, around a small paved square. The corners of the plot that stay free (BuildingDef.gaps) belong to
## whoever builds there. Fish, bell and gulls are drawn by MarketView, so that what lies there is what there is.
## Same local space as BuildingModels (+z = the front).

const MARKET := &"fish_market"
const FLOOR := 0.25
const PAVING := 0.06
const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const TIMBER := HouseModels.TIMBER
const ROPE := HouseModels.ROPE
const IRON := HouseModels.IRON
const TILES: Array[Color] = [Color("#3f6f78", 0.0), Color("#4a7d85", 0.0), Color("#35626b", 0.0), Color("#578b91", 0.0)]
const SEA := Color("#3d8a86", 0.0)
const CREAM := Color("#f3ead2", 0.0)
const WEED: Array[Color] = [Color("#4f7a45", 0.0), Color("#5e8c4c", 0.0), Color("#416a3f", 0.0)]
const GILT := Color("#e0b144", 0.0)
## The hall: its middle, how far its posts and its eaves are, and its heights.
const HALL := Vector3(-2.6, 0, -0.9)
const POSTS := 2.95
const EAVES := 3.75
const EAVE := 3.0
const TOP := 5.0
const TURRET := 0.72
const BELL := Vector3(-2.6, 5.62, -0.9)
const CAP := 5.95
const PEAK := 7.1
## Counters: middle and direction (degrees), length. The top slopes towards the customers.
const COUNTERS: Array[Vector3] = [Vector3(-2.6, 3.2, 0), Vector3(3.6, -0.55, -25)]
const LONG: Array[float] = [3.6, 3.2]
const HIGH := 0.98
const DEEP := 0.95
const TILT := 0.17
## Fish on the counters: how many side by side.
const ACROSS: Array[int] = [7, 5]
const SIGN := Vector3(1.0, 0, 3.5)
const CRATES := Vector3(-2.9, 0, -2.7)

static var _kept: Dictionary[String, ArrayMesh] = {}


static func has(def: BuildingDef) -> bool:
	return def.id == MARKET


## A counter's own space: its middle on the ground, +z towards the customers.
static func counter(i: int) -> Transform3D:
	var c := COUNTERS[i]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(c.z)), Vector3(c.x, PAVING, c.y))


static func slots() -> int:
	return (ACROSS[0] + ACROSS[1]) * 2


## Which counter a place belongs to.
static func counter_of(slot: int) -> int:
	return 0 if slot % 12 % 2 == 0 or slot % 12 >= ACROSS[1] * 2 else 1


## A place for a fish; they fill both counters by turns.
static func slot(i: int) -> Transform3D:
	@warning_ignore("integer_division")
	var row := i / 12 % 2
	var n := i % 12
	var which := counter_of(i)
	@warning_ignore("integer_division")
	var k := n / 2 if n < ACROSS[1] * 2 else n - ACROSS[1]
	var u := (k + 0.5) / ACROSS[which] - 0.5
	var z := 0.2 if row == 0 else -0.2
	# head to the customers, each a little askew
	var turn := Basis(Vector3.RIGHT, TILT) * Basis(Vector3.UP, PI * 0.5 + 0.12 * ((i * 7) % 5 - 2))
	return counter(which) * Transform3D(turn.scaled(Vector3.ONE * 1.35), Vector3(u * (LONG[which] - 0.3), HIGH - z * tan(TILT) + 0.035, z))


static func finished(b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var key := "%d %s %.1f" % [b.base_height - b.ground_low, detail, alpha]
	if not _kept.has(key):
		var m := MeshBuilder.new()
		_ground(m, b, detail)
		_hall(m, detail, 1.0)
		_roof(m, detail, 1.0)
		_stall(m, detail, 1.0)
		_awnings(m, detail)
		if detail:
			_things(m)
		_sign(m, detail)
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
	if progress > 0.1:
		_hall(m, true, clampf((progress - 0.1) / 0.4, 0.05, 1.0))
	if progress > 0.5:
		_roof(m, true, clampf((progress - 0.5) / 0.4, 0.05, 0.99))
	if progress > 0.55:
		_stall(m, true, clampf((progress - 0.55) / 0.3, 0.1, 1.0))
	PortMeshes._crate(m, Vector3(1.4, PAVING, 1.6), 0.8)
	return m.build()


## For looking inside: without the roof of the hall.
static func parts(b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	var roof := MeshBuilder.new()
	_ground(base, b, true)
	_hall(base, true, 1.0)
	_stall(base, true, 1.0)
	_things(base)
	_sign(base, true)
	_roof(roof, true, 1.0)
	_awnings(roof, true)
	var walls: Array[ArrayMesh] = []
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


## The square of slabs, and the eight-sided floor of the hall.
static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var low := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.1
	var rows: Array[Rect2] = [Rect2(-4, -5.5, 9, 2), Rect2(-7, -3.5, 14, 6), Rect2(-7, 2.5, 10, 3)]
	for k: int in rows.size():
		var r := rows[k]
		m.box(Vector3(r.position.x + 0.05, low, r.position.y + 0.02), Vector3(r.end.x - 0.05, PAVING - 0.03, r.end.y - 0.02), YardParts.tint(HouseModels.STONES[2], 0.85))
		if not detail:
			m.quad(Vector3(r.position.x + 0.05, PAVING, r.position.y), Vector3(r.end.x - 0.05, PAVING, r.position.y), Vector3(r.end.x - 0.05, PAVING, r.end.y), Vector3(r.position.x + 0.05, PAVING, r.end.y), Vector3.UP, HouseModels.STONES[1])
			continue
		for row: int in roundi(r.size.y):
			var x := r.position.x + 0.05
			var n := 0
			while x < r.end.x - 0.1:
				var next := minf(x + 0.9 + 0.8 * YardParts.dice(row + k * 9, n), r.end.x - 0.05)
				if r.end.x - next < 0.5:
					next = r.end.x - 0.05
				var c := YardParts.tint(HouseModels.STONES[floori(YardParts.dice(n + k, row * 5) * 3.99)], 0.98 + 0.1 * YardParts.dice(n, row))
				var z := r.position.y + row
				m.quad(Vector3(x + 0.02, PAVING, z + 0.02), Vector3(next - 0.02, PAVING, z + 0.02), Vector3(next - 0.02, PAVING, z + 0.98), Vector3(x + 0.02, PAVING, z + 0.98), Vector3.UP, c)
				x = next
				n += 1
	var one := MeshBuilder.new()
	for side: int in 8:
		var f := WorkshopModels.Slant.new(side, POSTS + 0.25, POSTS + 0.25, 0.0, FLOOR)
		one.quad(f.corner(-1.0, low), f.corner(1.0, low), f.corner(1.0, FLOOR), f.corner(-1.0, FLOOR), f.n, HouseModels.STONES[side % 3])
		one.quad(Vector3(0, FLOOR, 0), f.corner(-1.0, FLOOR), f.corner(1.0, FLOOR), Vector3(0, FLOOR, 0), Vector3.UP, YardParts.tint(HouseModels.STONES[3], 0.96 + 0.05 * (side % 2)))
	WorkshopModels._mark(one, 0)
	m.append(one, Transform3D(Basis.IDENTITY, HALL))


## The posts with their braces, the ring of beams on them and the counter at the front.
static func _hall(m: MeshBuilder, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	var top := lerpf(FLOOR + 0.3, EAVE, share)
	for side: int in 8:
		var f := WorkshopModels.Slant.new(side, POSTS, POSTS, 0.0, EAVE)
		one.beam(f.corner(-1.0, FLOOR), f.corner(-1.0, top), 0.24, TIMBER)
		if detail:
			var foot := f.corner(-1.0, FLOOR)
			one.box(foot - Vector3(0.2, 0, 0.2), foot + Vector3(0.2, 0.22, 0.2), HouseModels.STONES[3])
		if share < 1.0:
			continue
		one.beam(f.corner(-1.0, EAVE), f.corner(1.0, EAVE), 0.22, TIMBER)
		if detail:
			for s: int in [-1, 1]:
				one.beam(f.at(s * f.half, EAVE - 0.75, 0.0), f.at(s * (f.half - 0.7), EAVE - 0.05, 0.0), 0.13, WOOD)
	WorkshopModels._mark(one, 0)
	m.append(one, Transform3D(Basis.IDENTITY, HALL))
	if share >= 1.0:
		_counter(m, 0, detail)


## Eight slopes of tiles in rows from away at y0 to near at y1.
static func _tiles(one: MeshBuilder, far: float, near: float, y0: float, y1: float, rows: int, tile: float, share: float, bend: float) -> void:
	for i: int in rows:
		if float(i) / rows > share:
			return
		var a := lerpf(far, near, pow(float(i) / rows, bend))
		var b := lerpf(far, near, pow((i + 1.0) / rows, bend))
		var y := lerpf(y0, y1, float(i) / rows)
		var next := lerpf(y0, y1, (i + 1.0) / rows)
		for side: int in 8:
			var f := WorkshopModels.Slant.new(side, a, b, y, next)
			var up := (f.n * (next - y) + Vector3.UP * (a - b)).normalized()
			var n := maxi(1, roundi(f.half * 2.0 / tile))
			for k: int in n:
				var p := lerpf(-1.0, 1.0, float(k) / n)
				var q := lerpf(-1.0, 1.0, (k + 1.0) / n)
				var c := YardParts.tint(TILES[floori(YardParts.dice(i * 11 + side, k) * 3.99)], 0.95 + 0.1 * YardParts.dice(k, i + side))
				one.quad(f.corner(p, y), f.corner(q, y), f.corner(q, next), f.corner(p, next), up, c)
				one.quad(f.corner(p, y), f.corner(q, y), f.corner(q, y - 0.07), f.corner(p, y - 0.07), f.n, YardParts.tint(c, 0.7))


static func _roof(m: MeshBuilder, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	_tiles(one, EAVES, TURRET + 0.12, EAVE - 0.12, TOP, 8 if detail else 3, 0.55 if detail else 9.0, share, 0.92)
	for side: int in 8:
		# from below one sees boards
		var f := WorkshopModels.Slant.new(side, EAVES - 0.03, TURRET, EAVE - 0.2, TOP - 0.08)
		if share >= 0.9:
			one.quad(f.corner(-1.0, EAVE - 0.2), f.corner(1.0, EAVE - 0.2), f.corner(1.0, TOP - 0.08), f.corner(-1.0, TOP - 0.08), Vector3.DOWN, YardParts.tint(WOOD, 0.75))
		one.beam(f.corner(-1.0, EAVE - 0.16), f.corner(-1.0, TOP - 0.05), 0.13, TIMBER)
	if share >= 0.99:
		for side: int in 8:
			var f := WorkshopModels.Slant.new(side, TURRET, TURRET, TOP, CAP)
			one.beam(f.corner(-1.0, TOP - 0.05), f.corner(-1.0, CAP), 0.11, CREAM)
			one.beam(f.corner(-1.0, TOP + 0.06), f.corner(1.0, TOP + 0.06), 0.15, CREAM)
			one.beam(f.corner(-1.0, CAP), f.corner(1.0, CAP), 0.12, CREAM)
			one.quad(Vector3(0, TOP, 0), f.corner(-1.0, TOP), f.corner(1.0, TOP), Vector3(0, TOP, 0), Vector3.UP, WOOD)
		_tiles(one, TURRET + 0.36, 0.05, CAP - 0.05, PEAK, 6 if detail else 2, 0.5 if detail else 9.0, 1.0, 0.8)
		# a gilded fish shows where the wind comes from
		one.box(Vector3(-0.035, PEAK - 0.1, -0.035), Vector3(0.035, PEAK + 0.5, 0.035), IRON)
		var y := PEAK + 0.55
		one.box(Vector3(-0.3, y - 0.1, -0.03), Vector3(0.22, y + 0.1, 0.03), GILT, true)
		one.box(Vector3(-0.2, y - 0.14, -0.025), Vector3(0.1, y + 0.15, 0.025), GILT, true)
		one.box(Vector3(0.22, y - 0.05, -0.025), Vector3(0.3, y + 0.05, 0.025), GILT, true)
		one.box(Vector3(0.3, y - 0.16, -0.025), Vector3(0.42, y + 0.16, 0.025), GILT, true)
	m.append(one, Transform3D(Basis.IDENTITY, HALL))


## A counter on trestles with a sloping top, a rim and a bed of seaweed.
static func _counter(m: MeshBuilder, i: int, detail: bool) -> void:
	var one := MeshBuilder.new()
	var half := LONG[i] * 0.5
	var top := MeshBuilder.new()
	top.box(Vector3(-half, -0.08, -DEEP * 0.5), Vector3(half, 0.0, DEEP * 0.5), LIGHT, true)
	for z: float in [-DEEP * 0.5, DEEP * 0.5 - 0.06]:
		top.box(Vector3(-half, 0.0, z), Vector3(half, 0.06, z + 0.06), WOOD)
	for x: float in [-half, half - 0.06]:
		top.box(Vector3(x, 0.0, -DEEP * 0.5), Vector3(x + 0.06, 0.06, DEEP * 0.5), WOOD)
	if detail:
		var n := roundi(LONG[i] / 0.22)
		for k: int in n:
			for row: int in 4:
				var x := lerpf(-half + 0.08, half - 0.3, float(k) / (n - 1))
				var z := -DEEP * 0.5 + 0.07 + row * 0.2
				var y := 0.012 + 0.014 * YardParts.dice(k, row)
				top.quad(Vector3(x, y, z), Vector3(x + 0.23, y, z), Vector3(x + 0.23, y, z + 0.22), Vector3(x, y, z + 0.22), Vector3.UP, WEED[(k * 3 + row * 2) % 3])
	else:
		top.quad(Vector3(-half, 0.02, -DEEP * 0.4), Vector3(half, 0.02, -DEEP * 0.4), Vector3(half, 0.02, DEEP * 0.4), Vector3(-half, 0.02, DEEP * 0.4), Vector3.UP, WEED[0])
	one.append(top, Transform3D(Basis(Vector3.RIGHT, TILT), Vector3(0, HIGH, 0)))
	# boards at the front, painted by turns
	var boards := roundi(LONG[i] / 0.3) if detail else 1
	for k: int in boards:
		var x0 := lerpf(-half + 0.05, half - 0.05, float(k) / boards)
		var x1 := lerpf(-half + 0.05, half - 0.05, (k + 1.0) / boards)
		one.box(Vector3(x0 + 0.01, 0.06, DEEP * 0.5 - 0.12), Vector3(x1 - 0.01, HIGH - 0.16, DEEP * 0.5 - 0.06), YardParts.tint(SEA, 0.94 + 0.1 * (k % 2)))
	for s: int in [-1, 1]:
		one.box(Vector3(s * (half - 0.12) - 0.05, 0, -DEEP * 0.5 + 0.05), Vector3(s * (half - 0.12) + 0.05, HIGH - 0.02, -DEEP * 0.5 + 0.15), WOOD)
	WorkshopModels._mark(one, 0)
	m.append(one, counter(i))


## The posts and the counter of the stall; its awning is cloth.
static func _stall(m: MeshBuilder, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	for s: int in [-1, 1]:
		one.box(Vector3(s * 1.75 - 0.06, 0, -0.4), Vector3(s * 1.75 + 0.06, 2.38 * share, -0.28), WOOD)
		one.box(Vector3(s * 1.75 - 0.06, 0, -1.7), Vector3(s * 1.75 + 0.06, 2.75 * share, -1.58), WOOD)
	if share >= 1.0:
		one.beam(Vector3(-1.75, 2.38, -0.34), Vector3(1.75, 2.38, -0.34), 0.09, LIGHT)
		one.beam(Vector3(-1.75, 2.75, -1.64), Vector3(1.75, 2.75, -1.64), 0.09, LIGHT)
		if detail:
			for s: int in [-1, 1]:
				one.beam(Vector3(s * 1.75, 2.35, -0.34), Vector3(s * 1.75, 2.72, -1.64), 0.07, LIGHT)
			# a shelf at the back
			one.box(Vector3(-1.7, 0.75, -1.7), Vector3(1.7, 0.82, -1.35), LIGHT, true)
			for k: int in 3:
				one.box(Vector3(-1.4 + k * 0.5, 0.82, -1.62), Vector3(-1.12 + k * 0.5, 1.12, -1.42), YardParts.tint(Color("#c9b083", 0.0), 0.9 + 0.08 * k))
	WorkshopModels._mark(one, 0)
	m.append(one, counter(1))
	if share >= 1.0:
		_counter(m, 1, detail)


## Striped cloth over both counters, with scallops at the lower edge.
static func _awnings(m: MeshBuilder, detail: bool) -> void:
	_awning(m, counter(1), Vector2(-1.72, 2.82), Vector2(-0.12, 2.38), 1.95, detail)
	_awning(m, counter(0), Vector2(-1.25, 2.78), Vector2(-0.3, 2.45), 1.95, detail)


## back, front: z and y of its edges.
static func _awning(m: MeshBuilder, at: Transform3D, back: Vector2, front: Vector2, half: float, detail: bool) -> void:
	var one := MeshBuilder.new()
	var n := 11
	var steps := 4 if detail else 1
	for k: int in n:
		var x0 := lerpf(-half, half, float(k) / n)
		var x1 := lerpf(-half, half, (k + 1.0) / n)
		var c := SEA if k % 2 == 0 else CREAM
		for i: int in steps:
			var u := float(i) / steps
			var v := (i + 1.0) / steps
			var p := back.lerp(front, u) - Vector2(0, 0.08 * sin(u * PI))
			var q := back.lerp(front, v) - Vector2(0, 0.08 * sin(v * PI))
			var up := Vector3(0, q.x - p.x, p.y - q.y).normalized()
			one.quad(Vector3(x0, p.y, p.x), Vector3(x1, p.y, p.x), Vector3(x1, q.y, q.x), Vector3(x0, q.y, q.x), up, c)
			one.quad(Vector3(x0, p.y - 0.01, p.x), Vector3(x1, p.y - 0.01, p.x), Vector3(x1, q.y - 0.01, q.x), Vector3(x0, q.y - 0.01, q.x), -up, YardParts.tint(c, 0.78))
		var long := 0.24 if detail else 0.2
		one.box(Vector3(x0, front.y - long, front.x - 0.015), Vector3(x1, front.y, front.x + 0.015), YardParts.tint(c, 0.97), true)
		if detail:
			one.box(Vector3(x0 + 0.06, front.y - long - 0.07, front.x - 0.014), Vector3(x1 - 0.06, front.y - long, front.x + 0.014), YardParts.tint(c, 0.95), true)
	m.append(one, at)


## Barrels of brine, crates and baskets, scales, a trough, a coil of rope: nothing in anybody's way.
static func _things(m: MeshBuilder) -> void:
	var dry := MeshBuilder.new()
	for p: Vector3 in [Vector3(-0.5, 0, -2.0), Vector3(-0.75, 0, -2.75)]:
		PortMeshes._barrel(dry, p + Vector3(0, FLOOR, 0))
	PortMeshes._crate(dry, CRATES + Vector3(0.0, FLOOR, -0.35), 0.75)
	PortMeshes._crate(dry, CRATES + Vector3(-1.0, FLOOR, -0.1), 0.6)
	# a line from post to post, for the fish that hang
	dry.beam(HANG_FROM, HANG_TO, 0.03, ROPE)
	WorkshopModels._mark(dry, 0)
	m.append(dry, Transform3D.IDENTITY)
	_scales(m, counter(0) * Vector3(1.3, HIGH - 0.0, -0.32))
	PortMeshes._barrel(m, Vector3(6.35, PAVING, -2.7))
	PortMeshes._barrel(m, Vector3(6.3, PAVING, -1.9))
	PortMeshes._crate(m, Vector3(1.4, PAVING, -4.4), 0.9)
	PortMeshes._crate(m, Vector3(2.4, PAVING, -4.6), 0.7)
	PortMeshes._crate(m, Vector3(1.6, PAVING + 0.9, -4.45), 0.6)
	PortMeshes._coil(m, Vector3(-3.3, PAVING, -4.9), 0.35)
	PortMeshes._bucket(m, Vector3(-5.6, PAVING, 3.2))
	# a stone trough where the boards are washed
	var t := Vector3(-6.2, PAVING, 4.3)
	m.box(t + Vector3(-0.4, 0, -0.75), t + Vector3(0.4, 0.5, 0.75), HouseModels.STONES[1])
	m.quad(t + Vector3(-0.3, 0.505, -0.65), t + Vector3(0.3, 0.505, -0.65), t + Vector3(0.3, 0.505, 0.65), t + Vector3(-0.3, 0.505, 0.65), Vector3.UP, Color("#5d9aa8", 0.0))


const HANG_FROM := Vector3(-5.3, 2.35, -2.0)
const HANG_TO := Vector3(-5.3, 2.35, 0.2)


## Where fish hang on the line in the hall.
static func hook(i: int, n: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.2 * (i % 3 - 1)), HANG_FROM.lerp(HANG_TO, (i + 0.5) / n))


static func _scales(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.1, 0, -0.06), at + Vector3(0.1, 0.05, 0.06), IRON)
	m.box(at + Vector3(-0.02, 0, -0.02), at + Vector3(0.02, 0.5, 0.02), GILT)
	m.box(at + Vector3(-0.27, 0.46, -0.015), at + Vector3(0.27, 0.49, 0.015), GILT, true)
	for s: int in [-1, 1]:
		var p := at + Vector3(s * 0.25, 0.2 - s * 0.03, 0)
		m.beam(p, at + Vector3(s * 0.25, 0.47, 0), 0.012, ROPE)
		m.box(p + Vector3(-0.1, -0.02, -0.1), p + Vector3(0.1, 0.0, 0.1), GILT, true)


## The sign on its post: a wooden fish as long as an arm (a long arm).
static func _sign(m: MeshBuilder, detail: bool) -> void:
	var at := SIGN + Vector3(0, PAVING, 0)
	m.box(at + Vector3(-0.09, 0, -0.09), at + Vector3(0.09, 3.3, 0.09), TIMBER)
	m.box(at + Vector3(-0.2, 0, -0.2), at + Vector3(0.2, 0.25, 0.2), HouseModels.STONES[3])
	m.box(at + Vector3(-0.1, 3.05, -0.06), at + Vector3(1.75, 3.17, 0.06), TIMBER, true)
	m.beam(at + Vector3(0.05, 2.45, 0), at + Vector3(0.7, 3.08, 0), 0.09, TIMBER)
	var f := at + Vector3(0.98, 2.42, 0)
	if detail:
		for x: float in [-0.35, 0.3]:
			m.beam(f + Vector3(x, 0.24, 0), f + Vector3(x, 0.65, 0), 0.03, IRON)
	var c := Color("#6fa3b0", 0.0)
	m.box(f + Vector3(-0.62, -0.16, -0.05), f + Vector3(-0.5, 0.14, 0.05), c, true)
	m.box(f + Vector3(-0.5, -0.24, -0.06), f + Vector3(0.2, 0.24, 0.06), c, true)
	m.box(f + Vector3(-0.45, -0.28, -0.055), f + Vector3(0.1, -0.12, 0.055), CREAM, true)
	m.box(f + Vector3(0.2, -0.15, -0.055), f + Vector3(0.42, 0.15, 0.055), c, true)
	m.box(f + Vector3(0.42, -0.08, -0.05), f + Vector3(0.54, 0.08, 0.05), c, true)
	m.box(f + Vector3(0.54, -0.25, -0.045), f + Vector3(0.74, 0.25, 0.045), YardParts.tint(c, 0.82), true)
	m.box(f + Vector3(-0.25, 0.24, -0.04), f + Vector3(0.1, 0.34, 0.04), YardParts.tint(c, 0.82), true)
	if detail:
		m.box(f + Vector3(-0.5, 0.03, -0.075), f + Vector3(-0.4, 0.13, 0.075), CREAM, true)
		m.box(f + Vector3(-0.47, 0.05, -0.085), f + Vector3(-0.42, 0.1, 0.085), IRON, true)
		m.box(f + Vector3(-0.63, -0.09, -0.055), f + Vector3(-0.46, -0.06, 0.07), IRON, true)
		for x: float in [-0.2, 0.0]:
			m.box(f + Vector3(x, -0.1, -0.07), f + Vector3(x + 0.05, 0.16, 0.07), YardParts.tint(c, 0.86), true)
	else:
		m.box(f + Vector3(-0.5, 0.03, -0.075), f + Vector3(-0.4, 0.13, 0.075), CREAM, true)


static func bell() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.05, -0.06, -0.05), Vector3(0.05, 0.06, 0.05), IRON, true)
	m.box(Vector3(-0.13, -0.2, -0.13), Vector3(0.13, -0.05, 0.13), GILT, true)
	m.box(Vector3(-0.17, -0.34, -0.17), Vector3(0.17, -0.2, 0.17), GILT, true)
	m.box(Vector3(-0.23, -0.4, -0.23), Vector3(0.23, -0.33, 0.23), YardParts.tint(GILT, 0.9), true)
	m.box(Vector3(-0.04, -0.47, -0.04), Vector3(0.04, -0.38, 0.04), IRON, true)
	return m.build()


## Where a gull sits and waits for its chance: on the edge of the roof, on the sign, on the stall.
static func perches() -> Array[Vector3]:
	return [SIGN + Vector3(1.5, PAVING + 3.17, 0), HALL + Vector3(0, CAP - 0.1, 0) + Vector3(TURRET + 0.25, -0.92, 0.3), counter(1) * Vector3(1.4, 2.72, -1.4), SIGN + Vector3(0, PAVING + 3.3, 0)]
