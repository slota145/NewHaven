class_name ShipyardModels
extends RefCounted
## The shipyard after assets/concepts/port/shipyard_beach_v01.jpg and shipyard_quay_v01.jpg: a slipway running into the
## water in the middle, an open shed, a crane, the workbench, the steam box, the tar furnace and stacks of timber. On a
## beach it stands on the ground itself, beside a quay it brings its own paving (Building.paved).
## Local space: +z is the water, y = 0 the building's base; the yard's floor is FLOOR_Y above it.

const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const TIMBER := HouseModels.TIMBER
const PALE := HouseModels.PALE
const ROPE := HouseModels.ROPE
const IRON := HouseModels.IRON
const PLANK := WorkshopModels.PLANK
const SAND := Color("#dcc391", 0.0)
const PAVING: Array[Color] = [Color("#8f8b84", 0.0), Color("#9b968e", 0.0), Color("#a6a198", 0.0), Color("#878279", 0.0)]
const TAR := Color("#1d1a19", 0.0)
## x and z of the posts of the shed.
const SHED := Rect2(-7.4, -6.6, 4.0, 4.9)
const EAVES := 2.55
const RIDGE := 4.2
const FURNACE := Vector3(6.6, 0, -4.2)
## The crane: its mast, reach and the height of the arm's end; where planks lie for it, and where it brings them.
const CRANE := Vector3(-4.5, 0, 0.6)
const PICK := Vector3(-6.5, 0, 2.85)
const STACK := Rect2(4.1, 1.3, 3.1, 1.2)
const BEAM := Vector3(4.9, 0, -2.3)
const STEAM := Vector3(5.0, 0, -5.9)
## Boards along both sides of the ship to stand on: from x to x, their top over the floor, and their ends.
const BOARDS := Vector2(2.1, 2.8)
const BOARD_Y := 0.75
const BOARD_ENDS := Vector2(-4.7, 3.0)


## How high the yard is over the water (m).
static func high_of(b: Building) -> float:
	return b.over_water * RegionMap.HEIGHT_STEP


## Height of the floor at a place over the building's base.
static func floor_y(high: float, paved: bool, x: float, z: float) -> float:
	var step := ShoreFace.step_at(roundi(high / RegionMap.HEIGHT_STEP), paved, clampi(floori(x) + 8, 0, 15), clampi(floori(z) + 7, 0, ShoreFace.DEEP - 1))
	return BuildingModels.FLOOR_Y - high + step * RegionMap.HEIGHT_STEP


## Top of the slipway's rails over the building's base.
static func rail_y(high: float, z: float) -> float:
	return ShoreFace.slip_y(high, z) - high + BuildingModels.FLOOR_Y


static func finished(b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	if ShoreFace.yard(b).big:
		return BigYardModels.finished(b, detail, alpha)
	var m := MeshBuilder.new()
	var high := high_of(b)
	_ground(m, b, high, detail)
	_slipway(m, high, 1.0)
	_shed(m, high, b.paved, detail, 1.0)
	_furnace(m, high, b.paved)
	_crane_foot(m, high, b.paved)
	if not detail or alpha >= 0.0:
		var arm := MeshBuilder.new()
		_arm(arm)
		m.append(arm, Transform3D(Basis(Vector3.UP, 1.0), Vector3(CRANE.x, floor_y(high, b.paved, CRANE.x, CRANE.z), CRANE.z)))
	_stacks(m, high, b.paved, detail)
	if detail:
		_things(m, high, b.paved)
	if alpha >= 0.0:
		for i: int in m.colors.size():
			m.colors[i].a = alpha
	return m.build()


## The building site: first stakes and ropes, then the slipway from the land to the water, then the shed.
static func site(b: Building, progress: float) -> ArrayMesh:
	if ShoreFace.yard(b).big:
		return BigYardModels.site(b, progress)
	var m := MeshBuilder.new()
	var high := high_of(b)
	_ground(m, b, high, true)
	for x: float in [-7.8, 7.7]:
		for z: float in [-6.8, 0.5]:
			var y := floor_y(high, b.paved, x, z)
			m.box(Vector3(x, y, z), Vector3(x + 0.12, y + 0.9, z + 0.12), WOOD)
		m.beam(Vector3(x + 0.06, 1.0, -6.7), Vector3(x + 0.06, floor_y(high, b.paved, x, 0.5) + 0.75, 0.56), 0.05, ROPE)
	if progress > 0.1:
		_slipway(m, high, clampf((progress - 0.1) / 0.45, 0.0, 1.0))
	if progress > 0.45:
		_shed(m, high, b.paved, false, clampf((progress - 0.45) / 0.45, 0.0, 1.0))
	if progress < 0.95:
		_logs(m, high, b.paved)
	if progress > 0.75:
		_furnace(m, high, b.paved)
	return m.build()


static func _tint(c: Color, k: float) -> Color:
	return HouseModels._shade(c, k)


static func _r(i: int, k: int) -> float:
	return RegionGenerator.hash01(407, i, k)


# --- ground -------------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, high: float, detail: bool) -> void:
	if b.paved:
		_paving(m, b, high, detail)
		return
	# trodden sand with ragged edges, shavings by the slipway
	var size := 0.5 if detail else 1.0
	for i: int in roundi(15.0 / size):
		for k: int in roundi(12.0 / size):
			var x := -7.5 + i * size
			var z := -7.0 + k * size
			var r := _r(i, k)
			var edge := maxf(absf(x + size * 0.5) / 7.6, maxf(-(z + size * 0.5) / 7.2, 0.0))
			var y := floor_y(high, false, x + size * 0.5, z + size * 0.5)
			if _wet(b, floori(x) + 8, floori(z) + 7) or y < BuildingModels.FLOOR_Y - high + 0.2 or r > 1.12 - smoothstep(0.7, 1.05, edge):
				continue
			m.quad(Vector3(x, y + 0.012, z), Vector3(x + size, y + 0.012, z), Vector3(x + size, y + 0.012, z + size), Vector3(x, y + 0.012, z + size), Vector3.UP, _tint(SAND, 0.93 + 0.12 * _r(k, i)))
	_banks(m, b, high)
	if _wet(b, 1, 9) or _wet(b, 1, 10) or _wet(b, 1, 11):
		# the planks for the crane lie on a small stage over the water
		var top := floor_y(high, false, PICK.x, PICK.z)
		m.box(Vector3(PICK.x - 0.6, top - 0.1, PICK.z - 1.5), Vector3(PICK.x + 0.6, top, PICK.z + 1.5), WOOD, true)
		for s: int in [-1, 1]:
			for x: float in [-0.5, 0.5]:
				m.box(Vector3(PICK.x + x - 0.07, top - 2.0, PICK.z + s * 1.3 - 0.07), Vector3(PICK.x + x + 0.07, top, PICK.z + s * 1.3 + 0.07), TIMBER)
	if detail:
		for i: int in 60:
			var x := lerpf(-4.0, 5.6, _r(i, 71))
			var z := lerpf(-6.0, 3.0, _r(i, 72))
			var y := floor_y(high, false, x, z) + 0.02
			m.box(Vector3(x, y, z), Vector3(x + 0.12, y + 0.015, z + 0.07), PLANK)


static func _wet(b: Building, u: int, row: int) -> bool:
	return row >= 0 and row < b.wet.size() and b.wet[row] >> u & 1 == 1


## Sides of the steps in the sand: sand too, or boards where the ground is held up beside the slipway.
static func _banks(m: MeshBuilder, b: Building, high: float) -> void:
	for u: int in 16:
		for row: int in ShoreFace.DEEP:
			var y := floor_y(high, false, u - 7.5, row - 6.5)
			for d: Vector2i in PathGrid.NEIGHBOURS:
				if u + d.x < 0 or u + d.x > 15 or row + d.y < 0 or row + d.y >= ShoreFace.DEEP:
					continue
				if _wet(b, u, row) or _wet(b, u + d.x, row + d.y):
					continue
				var low := floor_y(high, false, u + d.x - 7.5, row + d.y - 6.5)
				if low > y - 0.1:
					continue
				var out := Vector3(d.x, 0, d.y)
				var along := Vector3(absi(d.y), 0, absi(d.x)) * 0.5
				var face := Vector3(u - 7.5, 0, row - 6.5) + out * 0.512
				var boards := d.x != 0 and y - low > 0.3
				var rows := ceili((y - low) / 0.25)
				for i: int in rows:
					var a0 := lerpf(low, y + 0.012, i / float(rows))
					var b0 := lerpf(low, y + 0.012, (i + 1) / float(rows))
					m.quad(face - along + Vector3(0, a0, 0), face + along + Vector3(0, a0, 0), face + along + Vector3(0, b0, 0), face - along + Vector3(0, b0, 0), out,
						_tint(WOOD, 0.85 + 0.2 * _r(u + row, i)) if boards else _tint(SAND, 0.86 + 0.08 * _r(u, row + i)))
				if boards and row % 2 == 0:
					m.box(face + Vector3(-0.07, low, -0.07), face + Vector3(0.07, y + 0.12, 0.07), TIMBER)


## Stone on the level of the quay beside it, with the slip cut into it.
static func _paving(m: MeshBuilder, b: Building, high: float, detail: bool) -> void:
	var low := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.4
	for u: int in 16:
		for row: int in ShoreFace.DEEP:
			var x := u - 8.0
			var z := row - 7.0
			var y := floor_y(high, true, x + 0.5, z + 0.5)
			var in_lane := u >= ShoreFace.LANE and u < ShoreFace.LANE + ShoreFace.LANE_WIDE
			# two stones and a bit in each cell
			var split := 0.35 + 0.3 * _r(u, row)
			for part: int in 2 if detail else 1:
				var x0 := x if part == 0 else x + split
				var x1 := x + 1.0 if part == 1 or not detail else x + split
				var gap := 0.025 if detail else 0.0
				m.quad(Vector3(x0 + gap, y, z + gap), Vector3(x1 - gap, y, z + gap), Vector3(x1 - gap, y, z + 1.0 - gap), Vector3(x0 + gap, y, z + 1.0 - gap), Vector3.UP, PAVING[floori(_r(u * 2 + part, row) * 3.99)])
			if detail:
				m.quad(Vector3(x, y - 0.02, z), Vector3(x + 1, y - 0.02, z), Vector3(x + 1, y - 0.02, z + 1), Vector3(x, y - 0.02, z + 1), Vector3.UP, _tint(PAVING[3], 0.78))
			# walls where it falls: at the edges, into the slip and down its steps
			for side: Vector2i in PathGrid.NEIGHBOURS:
				var nu := u + side.x
				var nr := row + side.y
				var down := low
				if nu >= 0 and nu < 16 and nr >= 0 and nr < ShoreFace.DEEP:
					down = floor_y(high, true, nu - 7.5, nr - 6.5)
				elif in_lane and nr >= ShoreFace.DEEP:
					down = low
				if down < y - 0.05:
					_wall(m, Vector3(x + 0.5, y, z + 0.5), side, down, u * 31 + row, detail)
	if detail:
		for at: Vector2 in [Vector2(-7.2, 6.3), Vector2(-3.7, 6.3), Vector2(3.7, 6.3), Vector2(7.2, 6.3)]:
			m.box(Vector3(at.x - 0.17, 0.25, at.y - 0.17), Vector3(at.x + 0.17, 0.7, at.y + 0.17), IRON)
			m.box(Vector3(at.x - 0.24, 0.7, at.y - 0.24), Vector3(at.x + 0.24, 0.82, at.y + 0.24), IRON, true)


## One metre of wall under the edge of a cell, in courses of stone.
static func _wall(m: MeshBuilder, top: Vector3, side: Vector2i, down: float, dice: int, detail: bool) -> void:
	var out := Vector3(side.x, 0, side.y)
	var along := Vector3(absi(side.y), 0, absi(side.x))
	var face := top + out * 0.5
	var y := top.y
	var row := 0
	while y > down + 0.01:
		var to := maxf(y - (0.42 if detail else 1.2), down)
		m.quad(face - along * 0.5 + Vector3(0, y - top.y, 0), face + along * 0.5 + Vector3(0, y - top.y, 0), face + along * 0.5 + Vector3(0, to - top.y, 0), face - along * 0.5 + Vector3(0, to - top.y, 0),
			out, _tint(PAVING[floori(_r(dice, row) * 3.99)], 0.9))
		y = to
		row += 1


# --- slipway ------------------------------------------------------------------------------------------------

static func _slipway(m: MeshBuilder, high: float, share: float) -> void:
	const FROM := -6.7
	const TO := 13.0
	var end := lerpf(FROM, TO, share)
	for s: int in [-1, 1]:
		m.beam(Vector3(s * 1.0, rail_y(high, FROM) - 0.12, FROM), Vector3(s * 1.0, rail_y(high, end) - 0.12, end), 0.26, LIGHT)
	var z := FROM + 0.4
	while z < end:
		var y := rail_y(high, z) - 0.3
		m.box(Vector3(-1.5, y - 0.12, z), Vector3(1.5, y + 0.1, z + 0.24), WOOD, true)
		z += 1.15


# --- buildings ----------------------------------------------------------------------------------------------

static func _shed(m: MeshBuilder, high: float, paved: bool, detail: bool, share: float) -> void:
	var x0 := SHED.position.x
	var x1 := SHED.end.x
	var middle := (x0 + x1) * 0.5
	var base := BuildingModels.FLOOR_Y
	var rows := 3
	for i: int in rows:
		var z := lerpf(SHED.position.y, SHED.end.y, i / float(rows - 1))
		if i / float(rows) > share * 1.6:
			break
		for x: float in [x0, x1]:
			var y := floor_y(high, paved, x, z)
			m.box(Vector3(x - 0.2, y, z - 0.2), Vector3(x + 0.2, y + 0.22, z + 0.2), HouseModels.STONES[i])
			m.box(Vector3(x - 0.11, y, z - 0.11), Vector3(x + 0.11, base + EAVES, z + 0.11), TIMBER)
			var inwards := 0.7 if x == x0 else -0.7
			m.beam(Vector3(x, base + EAVES - 0.75, z), Vector3(x + inwards, base + EAVES, z), 0.12, WOOD)
		m.beam(Vector3(x0 - 0.2, base + EAVES, z), Vector3(x1 + 0.2, base + EAVES, z), 0.2, TIMBER)
		for x: float in [x0, x1]:
			m.beam(Vector3(x, base + EAVES, z), Vector3(middle, base + RIDGE - 0.12, z), 0.14, WOOD)
		m.beam(Vector3(middle, base + EAVES, z), Vector3(middle, base + RIDGE - 0.1, z), 0.14, WOOD)
	if share < 0.55:
		return
	for x: float in [x0, x1]:
		m.beam(Vector3(x, base + EAVES + 0.03, SHED.position.y - 0.3), Vector3(x, base + EAVES + 0.03, SHED.end.y + 0.3), 0.18, TIMBER)
	# boards of the roof, from the eaves to the ridge
	var from := SHED.position.y - 0.45
	var to := SHED.end.y + 0.45
	var half := (x1 - x0) * 0.5 + 0.55
	var pitch := (RIDGE - EAVES) / ((x1 - x0) * 0.5)
	var boards := 7
	for s: int in [-1, 1]:
		for i: int in boards:
			if i / float(boards) > (share - 0.5) * 2.2:
				break
			var a := half * (1.0 - i / float(boards))
			var b := half * (1.0 - (i + 1) / float(boards)) - 0.05
			var ya := base + RIDGE - a * pitch
			var yb := base + RIDGE - b * pitch
			var z := from
			var k := 0
			while z < to - 0.01:
				var next := minf(z + (1.5 + 0.9 * _r(i + s * 9, k)) if detail else to, to)
				var c := _tint([LIGHT, WOOD, Color("#8a6038", 0.0)][floori(_r(i + s * 20, k) * 2.99)], 0.95 + 0.12 * _r(k, i))
				var lift := 0.05 * (i % 2)
				var p := [Vector3(middle + s * a, ya + 0.06, z), Vector3(middle + s * maxf(b, 0.0), yb + 0.06 + lift * 0.4, z)]
				var n := Vector3(s * pitch, 1, 0).normalized()
				m.quad(p[0], p[1], p[1] + Vector3(0, 0, next - z), p[0] + Vector3(0, 0, next - z), n, c)
				# the lower edge and the underside
				m.quad(p[0], p[0] + Vector3(0, 0, next - z), p[0] + Vector3(0, -0.08, next - z), p[0] - Vector3(0, 0.08, 0), Vector3(s, 0, 0), _tint(c, 0.8))
				m.quad(p[0] - Vector3(0, 0.08, 0), p[1] - Vector3(0, 0.08, 0), p[1] + Vector3(0, -0.08, next - z), p[0] + Vector3(0, -0.08, next - z), -n, _tint(c, 0.6))
				for end: float in [z, next]:
					if end == from or end == to:
						var o := Vector3(0, 0, end - z)
						m.quad(p[0] + o, p[1] + o, p[1] + o - Vector3(0, 0.08, 0), p[0] + o - Vector3(0, 0.08, 0), Vector3(0, 0, -1 if end == from else 1), _tint(c, 0.8))
				z = next
				k += 1
	m.box(Vector3(middle - 0.12, base + RIDGE, from - 0.05), Vector3(middle + 0.12, base + RIDGE + 0.14, to + 0.05), WOOD, true)
	if not detail:
		return
	# inside: benches with tools, ribs leaning at the back, a rolled sail and ropes
	WorkshopModels._bench(m, Vector3(-7.2, base, -4.9), Vector3(-6.45, base + 0.85, -2.6))
	for i: int in 4:
		m.box(Vector3(-7.05 + 0.1 * (i % 2), base + 0.85, -4.7 + i * 0.5), Vector3(-6.7, base + 0.91, -4.6 + i * 0.5), IRON if i % 2 else LIGHT)
	m.beam(Vector3(-7.3, base + 1.75, -6.4), Vector3(-7.3, base + 1.75, -1.9), 0.07, WOOD)
	for i: int in 7:
		var z := -6.1 + i * 0.62
		m.box(Vector3(-7.33, base + 1.2 + 0.1 * (i % 3), z), Vector3(-7.27, base + 1.75, z + 0.06), LIGHT)
		m.box(Vector3(-7.36, base + 1.08 + 0.1 * (i % 3), z - 0.09), Vector3(-7.24, base + 1.24 + 0.1 * (i % 3), z + 0.15), IRON, true)
	for i: int in 4:
		# ribs in a rack
		var x := -5.9 + i * 0.45
		var last := Vector3(x, base + 0.1, -5.5)
		for k: int in range(1, 7):
			var a := k / 6.0 * 1.45
			var p := Vector3(x, base + 0.1 + 1.65 * (1.0 - cos(a)), -5.5 - 0.95 * sin(a))
			m.beam(last, p, 0.11, WOOD if i % 2 else LIGHT)
			last = p
	m.box(Vector3(-6.0, base, -5.62), Vector3(-4.3, base + 0.12, -5.4), TIMBER)
	WorkshopModels._log(m, Vector3(-5.9, base + 0.2, -4.4), Vector3(-5.9, base + 0.2, -2.3), 0.2)
	m.box(Vector3(-5.35, base, -4.5), Vector3(-5.0, base + 0.3, -2.4), HouseModels.LINEN)
	for z: float in [-4.0, -3.4, -2.9]:
		m.box(Vector3(-5.37, base, z), Vector3(-4.98, base + 0.32, z + 0.07), ROPE)
	_coil(m, Vector3(-4.2, base, -4.7), 0.42)
	_coil(m, Vector3(-4.25, base, -3.6), 0.34)
	for at: Vector3 in [Vector3(-2.95, 0, -6.45), Vector3(-7.55, 0, 1.0), Vector3(-7.5, 0, 0.2)]:
		WorkshopModels._barrel(m, Vector3(at.x, floor_y(high, paved, at.x, at.z), at.z), 0.32, 0.85)


static func _coil(m: MeshBuilder, at: Vector3, radius: float) -> void:
	for i: int in 3:
		var k := radius * (1.0 - 0.08 * i)
		for way: int in 2:
			var x := k if way == 0 else k * 0.68
			var z := k * 0.68 if way == 0 else k
			m.box(at + Vector3(-x, i * 0.09, -z), at + Vector3(x, i * 0.09 + 0.08, z), ROPE if i % 2 else _tint(ROPE, 0.85))
	m.box(at + Vector3(-radius * 0.4, 0.25, -radius * 0.4), at + Vector3(radius * 0.4, 0.265, radius * 0.4), _tint(ROPE, 0.4))


## Top of the furnace's chimney, for the smoke. Everything on the flat part of the yard, so it needs no height.
static func chimney_top() -> Vector3:
	return Vector3(FURNACE.x + 0.45, BuildingModels.FLOOR_Y + 2.0, FURNACE.z - 0.55)


static func _furnace(m: MeshBuilder, high: float, paved: bool) -> void:
	var y := floor_y(high, paved, FURNACE.x, FURNACE.z)
	var at := Vector3(FURNACE.x, y, FURNACE.z)
	for i: int in 4:
		for k: int in 4:
			var c := WorkshopModels.BRICKS[floori(_r(i, k + 40) * 3.99)]
			m.box(at + Vector3(-0.75 + k * 0.37, i * 0.22, -0.7), at + Vector3(-0.75 + (k + 1) * 0.37, (i + 1) * 0.22, 0.7), c)
	m.box(at + Vector3(-0.3, 0.05, 0.7), at + Vector3(0.3, 0.5, 0.72), HouseModels.HOLE)
	m.box(at + Vector3(-0.2, 0.05, 0.71), at + Vector3(0.2, 0.25, 0.74), Color(WorkshopModels.FIRE, HouseModels.GLASS))
	for i: int in 5:
		m.box(at + Vector3(0.2, 0.88 + i * 0.22, -0.8), at + Vector3(0.7, 1.1 + i * 0.22, -0.3), WorkshopModels.BRICKS[i % 4])
	# the cauldron
	for way: int in 2:
		var x := 0.52 if way == 0 else 0.36
		var z := 0.36 if way == 0 else 0.52
		m.box(at + Vector3(-0.15 - x, 0.88, 0.15 - z), at + Vector3(-0.15 + x, 1.38, 0.15 + z), IRON)
		m.box(at + Vector3(-0.15 - x * 0.85, 1.38, 0.15 - z * 0.85), at + Vector3(-0.15 + x * 0.85, 1.4, 0.15 + z * 0.85), TAR)


# --- crane --------------------------------------------------------------------------------------------------

const ARM_REACH := 3.0
const ARM_Y := 4.1


static func _crane_foot(m: MeshBuilder, high: float, paved: bool) -> void:
	var at := Vector3(CRANE.x, floor_y(high, paved, CRANE.x, CRANE.z), CRANE.z)
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		m.beam(at + Vector3(0, 0.12, 0), at + d * 0.95 + Vector3(0, 0.12, 0), 0.2, WOOD)
		m.beam(at + d * 0.8 + Vector3(0, 0.15, 0), at + Vector3(0, 1.0, 0), 0.12, LIGHT)
	m.box(at + Vector3(-0.15, 0, -0.15), at + Vector3(0.15, 2.9, 0.15), TIMBER)


## What turns: the arm along +z of its own space, with its prop and the winch behind.
static func _arm(m: MeshBuilder) -> void:
	m.box(Vector3(-0.2, 1.0, -0.2), Vector3(0.2, 1.12, 0.2), IRON, true)
	m.beam(Vector3(0, 1.7, 0.1), Vector3(0, ARM_Y, ARM_REACH), 0.2, LIGHT)
	m.beam(Vector3(0, 2.95, 0), Vector3(0, ARM_Y - 0.06, ARM_REACH - 0.15), 0.05, ROPE)
	m.box(Vector3(-0.18, 2.7, -0.18), Vector3(0.18, 2.95, 0.18), WOOD)
	# the winch
	for s: int in [-1, 1]:
		m.beam(Vector3(s * 0.3, 1.05, 0.0), Vector3(s * 0.3, 1.05, -0.75), 0.12, WOOD)
	m.beam(Vector3(0, 1.1, -0.6), Vector3(0, 2.8, 0), 0.05, ROPE)
	m.box(Vector3(-0.12, ARM_Y - 0.12, ARM_REACH - 0.12), Vector3(0.12, ARM_Y + 0.12, ARM_REACH + 0.12), IRON, true)


static func arm_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	_arm(m)
	return m.build()


## The drum with cranks on both sides, turning around x.
static func drum_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.24, -0.15, -0.15), Vector3(0.24, 0.15, 0.15), ROPE, true)
	m.beam(Vector3(-0.55, 0, 0), Vector3(0.55, 0, 0), 0.08, IRON)
	for s: int in [-1, 1]:
		m.beam(Vector3(s * 0.52, 0, 0), Vector3(s * 0.52, 0.32 * s, 0), 0.07, IRON)
		m.beam(Vector3(s * 0.5, 0.32 * s, 0), Vector3(s * 0.8, 0.32 * s, 0), 0.08, LIGHT)
	return m.build()


static func rope_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.025, -1, -0.025), Vector3(0.025, 0, 0.025), ROPE)
	return m.build()


## A few planks in a sling, hanging from the hook at the origin.
static func sling_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	for s: int in [-1, 1]:
		m.beam(Vector3.ZERO, Vector3(0, -0.6, s * 0.7), 0.04, ROPE)
		m.box(Vector3(-0.2, -0.84, s * 0.7 - 0.03), Vector3(0.2, -0.58, s * 0.7 + 0.03), ROPE, true)
	for i: int in 3:
		for k: int in 2:
			m.box(Vector3(-0.17 + k * 0.175, -0.82 + i * 0.075, -1.3 + 0.1 * i), Vector3(-0.01 + k * 0.175, -0.76 + i * 0.075, 1.3 - 0.06 * k), [PLANK, _tint(PLANK, 0.93), _tint(PLANK, 1.05)][(i + k) % 3], true)
	return m.build()


static func hook_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.07, -0.16, -0.07), Vector3(0.07, 0.04, 0.07), IRON, true)
	return m.build()


# --- things -------------------------------------------------------------------------------------------------

static func _logs(m: MeshBuilder, high: float, paved: bool) -> void:
	for i: int in 6:
		var row := 0 if i < 3 else 1 if i < 5 else 2
		var in_row := i if i < 3 else i - 3 if i < 5 else 0
		var z := -0.95 + in_row * 0.46 + row * 0.23
		var y := floor_y(high, paved, 5.8, -0.5) + 0.23 + row * 0.4
		WorkshopModels._log(m, Vector3(4.5 + 0.1 * (i % 3), y, z), Vector3(7.1 - 0.12 * (i % 2), y, z), 0.23)


static func _stacks(m: MeshBuilder, high: float, paved: bool, detail: bool) -> void:
	_logs(m, high, paved)
	var y := floor_y(high, paved, STACK.get_center().x, STACK.end.y)
	var top := maxf(floor_y(high, paved, STACK.get_center().x, STACK.position.y), y) + 0.12
	for x: float in [STACK.position.x + 0.3, STACK.end.x - 0.45]:
		m.box(Vector3(x, y, STACK.position.y), Vector3(x + 0.15, top, STACK.end.y), WOOD)
	for i: int in 5 if detail else 1:
		for k: int in 4 if detail else 1:
			var wide := STACK.size.y / (4.0 if detail else 1.0)
			var tall := 0.09 if detail else 0.45
			m.box(Vector3(STACK.position.x + 0.12 * _r(i, k + 9), top + i * tall, STACK.position.y + k * wide), Vector3(STACK.end.x - 0.12 * _r(k, i + 9), top + (i + 1) * tall - 0.012, STACK.position.y + (k + 1) * wide - 0.02), _tint(PLANK, 0.92 + 0.13 * _r(i * 4 + k, 5)))


static func _things(m: MeshBuilder, high: float, paved: bool) -> void:
	# the steam box in which planks are made to bend
	var y := floor_y(high, paved, STEAM.x, STEAM.z)
	var s := Vector3(STEAM.x, y, STEAM.z)
	for x: float in [-1.0, 0.9]:
		m.box(s + Vector3(x, 0, -0.35), s + Vector3(x + 0.14, 0.4, 0.35), WOOD)
	m.box(s + Vector3(-1.35, 0.4, -0.35), s + Vector3(1.35, 1.0, 0.35), LIGHT, true)
	for x: float in [-1.1, 0.0, 1.0]:
		m.box(s + Vector3(x, 0.38, -0.38), s + Vector3(x + 0.08, 1.03, 0.38), IRON, true)
	m.box(s + Vector3(1.05, 1.0, -0.08), s + Vector3(1.2, 1.45, 0.08), IRON)
	m.box(s + Vector3(1.05, 1.35, -0.08), s + Vector3(1.4, 1.48, 0.08), IRON, true)
	# the beam being squared on its trestles
	y = floor_y(high, paved, BEAM.x, BEAM.z)
	for dz: float in [-0.9, 0.9]:
		m.box(Vector3(BEAM.x - 0.35, y, BEAM.z + dz - 0.1), Vector3(BEAM.x + 0.35, y + 0.14, BEAM.z + dz + 0.1), WOOD)
	m.box(Vector3(BEAM.x - 0.17, y + 0.14, BEAM.z - 1.35), Vector3(BEAM.x + 0.17, y + 0.42, BEAM.z + 1.35), PALE, true)
	WorkshopModels._heap(m, Vector3(BEAM.x + 0.75, y, BEAM.z - 0.2), 0.4, 0.16, PLANK)
	# the workbench by the crane, ropes, a bucket of tar at the furnace
	y = floor_y(high, paved, -6.6, -0.8)
	WorkshopModels._bench(m, Vector3(-7.5, y, -1.2), Vector3(-6.0, y + 0.85, -0.5))
	m.box(Vector3(-7.3, y + 0.85, -1.0), Vector3(-7.0, y + 1.0, -0.7), IRON)
	m.box(Vector3(-6.7, y + 0.85, -1.05), Vector3(-6.2, y + 0.91, -0.95), LIGHT)
	_coil(m, Vector3(3.6, floor_y(high, paved, 3.6, -6.2), -6.2), 0.36)
	_bucket(m, Vector3(FURNACE.x - 1.15, floor_y(high, paved, 5.4, FURNACE.z), FURNACE.z + 0.5))
	# planks waiting for the crane
	y = floor_y(high, paved, PICK.x, PICK.z)
	for i: int in 3:
		for k: int in 3:
			m.box(Vector3(PICK.x - 0.3 + k * 0.2, y + i * 0.08, PICK.z - 1.35 + 0.08 * k), Vector3(PICK.x - 0.12 + k * 0.2, y + i * 0.08 + 0.07, PICK.z + 1.35 - 0.06 * i), _tint(PLANK, 0.93 + 0.05 * ((i + k) % 3)))


static func _bucket(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.15, 0, -0.15), at + Vector3(0.15, 0.32, 0.15), WOOD)
	m.box(at + Vector3(-0.12, 0.32, -0.12), at + Vector3(0.12, 0.325, 0.12), TAR)


static func bucket_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	_bucket(m, Vector3.ZERO)
	return m.build()


## A long plank, carried on the shoulder: along z, its middle at the origin.
static func plank_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.11, -0.035, -1.4), Vector3(0.11, 0.035, 1.4), PLANK, true)
	return m.build()


# --- around the ship on the stocks --------------------------------------------------------------------------

## Props that keep it upright, blocks under the keel, and boards on both sides to stand on.
static func staging(built: float, high: float, paved: bool, look: ShipLook = ShipLook.of(&"cutter")) -> ArrayMesh:
	var m := MeshBuilder.new()
	var ship := stocks(high, look.foot)
	if built > 0.0 and built < 7.0:
		for z: float in [-5.0, -3.3, -1.6, 0.1, 1.8, 3.5]:
			m.box(Vector3(-0.35, rail_y(high, z), z - 0.14), Vector3(0.35, rail_y(high, z) + 0.2, z + 0.14), WOOD, true)
	if built > 0.45 and built < 7.0:
		for z: float in [-3.95, 0.0, 3.0]:
			for s: int in [-1, 1]:
				var w := maxf(look.side(0.1, z), 0.25) if built > 1.6 else 0.3
				var hull := ship * Vector3(-s * w, 0.0 if built > 1.6 else -0.7, z)
				var foot := Vector3(s * 2.0, floor_y(high, paved, s * 2.0, hull.z), hull.z)
				m.beam(foot, hull, 0.14, LIGHT)
	if built > 1.0 and built < 7.0:
		for s: int in [-1, 1]:
			var a := BOARDS.x * s
			var b := BOARDS.y * s
			for i: int in 6:
				var z := lerpf(BOARD_ENDS.x + 0.15, BOARD_ENDS.y - 0.15, i / 5.0)
				var y := board_y(high, z)
				for x: float in [a + 0.08 * s, b - 0.08 * s]:
					m.box(Vector3(x - 0.06, floor_y(high, paved, x, z) - 0.2, z - 0.06), Vector3(x + 0.06, y, z + 0.06), WOOD)
			var y0 := board_y(high, BOARD_ENDS.x)
			var y1 := board_y(high, BOARD_ENDS.y)
			for i: int in 3:
				var x := lerpf(minf(a, b), maxf(a, b), i / 3.0)
				m.quad(Vector3(x + 0.01, y0, BOARD_ENDS.x), Vector3(x + 0.22, y0, BOARD_ENDS.x), Vector3(x + 0.22, y1, BOARD_ENDS.y), Vector3(x + 0.01, y1, BOARD_ENDS.y), Vector3.UP, [LIGHT, _tint(LIGHT, 1.08), _tint(LIGHT, 0.94)][i])
			for x: float in [a, b]:
				m.quad(Vector3(x, y0, BOARD_ENDS.x), Vector3(x, y1, BOARD_ENDS.y), Vector3(x, y1 - 0.09, BOARD_ENDS.y), Vector3(x, y0 - 0.09, BOARD_ENDS.x), Vector3(signf(x - (a + b) * 0.5), 0, 0), _tint(LIGHT, 0.8))
	return m.build()


## Top of those boards: along the slipway, so they lie as much down as it does.
static func board_y(high: float, z: float) -> float:
	return rail_y(high, z) + BOARD_Y - 0.2


## Where the ship stands while it is built, in the building's space: with the stern to the water.
static func stocks(high: float, foot := CutterMesh.FOOT) -> Transform3D:
	return on_slip(high, ShoreFace.STOCKS, foot)


## The ship with its middle at z on the slipway, or beyond its end already in the water.
static func on_slip(high: float, z: float, foot := CutterMesh.FOOT) -> Transform3D:
	var tilt := atan((high + 0.2) / 13.5)
	var up := rail_y(high, z) + 0.2 - foot
	var water := BuildingModels.FLOOR_Y - high - 0.1
	var gone := smoothstep(7.0, 12.5, z)
	# the stern floats already while the bow still leaves the slipway: it dips and comes up again
	var pitch := tilt * (1.0 - gone) + 0.13 * sin(PI * clampf((z - 5.0) / 9.0, 0.0, 1.0))
	return Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -pitch), Vector3(0, lerpf(up, water, gone), z))


## Pennants on lines for the launch: from the shed to a pole behind the bow, and along the yard to another one.
static func bunting(high: float, paved: bool) -> Array[ArrayMesh]:
	var poles := MeshBuilder.new()
	var cloth := MeshBuilder.new()
	var posts: Array[Vector3] = [Vector3((SHED.position.x + SHED.end.x) * 0.5, BuildingModels.FLOOR_Y + RIDGE + 0.15, SHED.position.y - 0.4), Vector3(3.3, 0, -6.8), Vector3(7.5, 0, -0.9), Vector3(7.5, 0, 3.6)]
	for i: int in range(1, posts.size()):
		var y := floor_y(high, paved, posts[i].x, posts[i].z)
		posts[i].y = BuildingModels.FLOOR_Y + 4.3
		poles.box(Vector3(posts[i].x - 0.07, y - 1.5, posts[i].z - 0.07), Vector3(posts[i].x + 0.07, posts[i].y + 0.1, posts[i].z + 0.07), LIGHT)
	pennants(poles, cloth, posts)
	return [poles.build(), cloth.build()]


static func pennants(poles: MeshBuilder, cloth: MeshBuilder, posts: Array[Vector3]) -> void:
	var colors: Array[Color] = [Color("#2f55a4", 1.0), Color("#f1ead6", 1.0), Color("#c23b30", 1.0), Color("#e0b23c", 1.0)]
	var n := 0
	for i: int in posts.size() - 1:
		var parts := ceili(posts[i].distance_to(posts[i + 1]) / 0.55)
		var last := posts[i]
		for k: int in range(1, parts + 1):
			var t := k / float(parts)
			var p := posts[i].lerp(posts[i + 1], t) - Vector3(0, 0.7 * 4.0 * t * (1.0 - t), 0)
			poles.beam(last, p, 0.04, ROPE)
			var along := (p - last) * 0.36
			var middle := (p + last) * 0.5
			var side := along.cross(Vector3.UP).normalized()
			cloth.quad(middle - along, middle + along, middle + along * 0.15 - Vector3(0, 0.46, 0), middle - along * 0.15 - Vector3(0, 0.46, 0), side, colors[n % 4])
			last = p
			n += 1
