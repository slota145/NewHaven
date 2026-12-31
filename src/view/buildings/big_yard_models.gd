class_name BigYardModels
extends RefCounted
## The big shipyard after assets/concepts/port/shipyard_big_v01.jpg: a stone yard with a slipway running under the water
## in its middle, a long hall with a loft on the left, the sail loft behind the slip, a smithy, a crane with a treadwheel,
## the saw pit, the steam box and a pond where masts lie. Same local space as ShipyardModels: +z is the water.

const WIDE := 28
const DEEP := ShoreFace.BIG_DEEP
const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const TIMBER := HouseModels.TIMBER
const ROPE := HouseModels.ROPE
const IRON := HouseModels.IRON
const PLANK := WorkshopModels.PLANK
const SAND := ShipyardModels.SAND
const NAVY := Color("#22396b", 0.0)
const GOLD := ShipMesh.GOLD
## The long hall (x, z), its floors and roof over the yard.
const HALL := Rect2(-13.6, -17.6, 6.2, 25.0)
const LOFT := 3.1
const EAVE := 5.5
const RIDGE := 8.7
## The sail loft on posts behind the slip.
const SAILS := Rect2(-7.4, -17.6, 9.6, 5.0)
const SAIL_FLOOR := 2.4
const SAIL_EAVE := 4.7
const SAIL_RIDGE := 7.1
const SMITHY := Rect2(8.6, -17.4, 5.0, 4.8)
const ANVIL := Vector3(9.3, 0, -10.2)
const HEARTH := Vector3(11.0, 0, -13.4)
## The crane: its mast, the height and reach of its arm, the middle of its wheel; where it takes timber from.
const CRANE := Vector3(6.5, 0, -5.0)
const ARM_Y := 9.0
const REACH := 6.4
const WHEEL := Vector3(8.6, 2.0, -5.0)
const WHEEL_RADIUS := 1.75
const PICK := Vector3(6.9, 0, 1.2)
const PIT := Vector3(8.0, 0, 7.4)
## Where ships are hauled up: the capstan, and the block at the head of the slip.
const CAPSTAN := Vector3(6.1, BuildingModels.FLOOR_Y, -14.4)
const HEAD_BLOCK := Vector3(0.0, BuildingModels.FLOOR_Y, -12.9)
const POND := Rect2(10.6, -8.6, 2.8, 15.6)
const STEAM := Vector3(7.2, 0, 12.2)
## Boards beside the ship to stand on, over the rails (where they are: ShipLook.boards_at).
const LEVELS: Array[float] = [2.7, 4.8]

static var _wheel: ArrayMesh


## Height of the yard's floor at a place over the building's base; under water in the slip.
static func floor_y(high: float, x: float, z: float) -> float:
	var step := ShoreFace.step_at(roundi(high / RegionMap.HEIGHT_STEP), true, clampi(floori(x) + WIDE / 2, 0, WIDE - 1), clampi(floori(z) + DEEP / 2, 0, DEEP - 1), DEEP)
	return BuildingModels.FLOOR_Y - high + step * RegionMap.HEIGHT_STEP


## How far down the slip one walks with dry feet, or nearly (z).
static func dry_to(high: float) -> float:
	var water := BuildingModels.FLOOR_Y - high - 0.1
	var z := -6
	while z < 5 and floor_y(high, 1.35, z + 1) > water - 0.2:
		z += 1
	return z + 0.5


static func rail_y(high: float, z: float) -> float:
	return ShoreFace.slip_y(high, z, DEEP) - high + BuildingModels.FLOOR_Y


static func board_y(high: float, z: float, level := 0) -> float:
	return rail_y(high, z) + LEVELS[level]


static func wheel() -> ArrayMesh:
	if _wheel == null:
		_wheel = YardParts.treadwheel(WHEEL_RADIUS, 1.5)
	return _wheel


static func chimney_top() -> Vector3:
	return Vector3(SMITHY.end.x - 0.9, BuildingModels.FLOOR_Y + 6.1, SMITHY.position.y + 1.2)


static func finished(b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var m := MeshBuilder.new()
	var high := ShipyardModels.high_of(b)
	_ground(m, b, high, detail)
	_slipway(m, high, 1.0, detail)
	_hall(m, detail, 1.0)
	_sail_loft(m, detail, 1.0)
	_smithy(m, detail, 1.0)
	_crane_frame(m)
	if not detail or alpha >= 0.0:
		var arm := MeshBuilder.new()
		_arm(arm)
		m.append(arm, Transform3D(Basis(Vector3.UP, BigYardWork.arm(0.0)), Vector3(CRANE.x, BuildingModels.FLOOR_Y, CRANE.z)))
	_pond(m, detail)
	_yard(m, high, detail)
	if alpha >= 0.0:
		for i: int in m.colors.size():
			m.colors[i].a = alpha
	return m.build()


## The building site: walls of the yard and its paving, then the slipway, the frames of the houses, the roofs.
static func site(b: Building, progress: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var high := ShipyardModels.high_of(b)
	_ground(m, b, high, true, clampf(progress / 0.35, 0.05, 1.0))
	if progress > 0.3:
		_slipway(m, high, clampf((progress - 0.3) / 0.3, 0.0, 1.0), true)
	if progress > 0.4:
		_hall(m, true, clampf((progress - 0.4) / 0.4, 0.0, 0.99))
	if progress > 0.55:
		_sail_loft(m, true, clampf((progress - 0.55) / 0.35, 0.0, 0.99))
	if progress > 0.65:
		_smithy(m, true, clampf((progress - 0.65) / 0.3, 0.0, 0.99))
	if progress > 0.85:
		_crane_frame(m)
	if progress > 0.15:
		_logs(m, Vector3(8.8, BuildingModels.FLOOR_Y, 2.2))
	return m.build()


# --- ground -------------------------------------------------------------------------------------------------

## Stone at the edges and around the slip, trodden sand between, walls down into the water. share: rows laid from the back.
static func _ground(m: MeshBuilder, b: Building, high: float, detail: bool, share := 1.0) -> void:
	var low := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.4
	var kind := ShoreFace.yard_of(DEEP)
	@warning_ignore("integer_division")
	var hx := WIDE / 2
	@warning_ignore("integer_division")
	var hz := DEEP / 2
	for u: int in WIDE:
		for row: int in roundi(DEEP * share):
			var x := float(u - hx)
			var z := float(row - hz)
			var y := floor_y(high, x + 0.5, z + 0.5)
			var in_lane := u >= kind.lane and u < kind.lane + kind.lane_wide
			var stone := in_lane or u == 0 or u == WIDE - 1 or row == 0 or row >= DEEP - 2 or u == kind.lane - 1 or u == kind.lane + kind.lane_wide
			if stone:
				var split := 0.35 + 0.3 * YardParts.dice(u, row)
				for part: int in 2 if detail else 1:
					var x0 := x if part == 0 else x + split
					var x1 := x + 1.0 if part == 1 or not detail else x + split
					var gap := 0.025 if detail else 0.0
					m.quad(Vector3(x0 + gap, y, z + gap), Vector3(x1 - gap, y, z + gap), Vector3(x1 - gap, y, z + 1.0 - gap), Vector3(x0 + gap, y, z + 1.0 - gap), Vector3.UP,
						YardParts.tint(ShipyardModels.PAVING[floori(YardParts.dice(u * 2 + part, row) * 3.99)], 0.8 if in_lane and y < BuildingModels.FLOOR_Y - high + 0.3 else 1.0))
				if detail:
					m.quad(Vector3(x, y - 0.02, z), Vector3(x + 1, y - 0.02, z), Vector3(x + 1, y - 0.02, z + 1), Vector3(x, y - 0.02, z + 1), Vector3.UP, YardParts.tint(ShipyardModels.PAVING[3], 0.78))
			else:
				var parts := 2 if detail else 1
				for i: int in parts:
					for k: int in parts:
						var s := 1.0 / parts
						m.quad(Vector3(x + i * s, y, z + k * s), Vector3(x + (i + 1) * s, y, z + k * s), Vector3(x + (i + 1) * s, y, z + (k + 1) * s), Vector3(x + i * s, y, z + (k + 1) * s), Vector3.UP,
							YardParts.tint(SAND, 0.9 + 0.13 * YardParts.dice(u * 2 + i, row * 2 + k)))
			for side: Vector2i in PathGrid.NEIGHBOURS:
				var nu := u + side.x
				var nr := row + side.y
				var down := low
				if nu >= 0 and nu < WIDE and nr >= 0 and nr < DEEP:
					down = floor_y(high, nu - hx + 0.5, nr - hz + 0.5)
				if down < y - 0.05:
					ShipyardModels._wall(m, Vector3(x + 0.5, y, z + 0.5), side, down, u * 31 + row, detail)


# --- slipway ------------------------------------------------------------------------------------------------

static func _slipway(m: MeshBuilder, high: float, share: float, detail: bool) -> void:
	const FROM := -15.5
	const TO := 24.0
	var end := lerpf(FROM, TO, share)
	for s: int in [-1, 1]:
		m.beam(Vector3(s * 1.9, rail_y(high, FROM) - 0.14, FROM), Vector3(s * 1.9, rail_y(high, end) - 0.14, end), 0.34, LIGHT)
	var z := FROM + 0.4
	var i := 0
	while z < end:
		var y := rail_y(high, z) - 0.36
		if detail or i % 3 == 0:
			m.box(Vector3(-2.9, y - 0.16, z), Vector3(2.9, y + 0.1, z + 0.3), WOOD, true)
		if z < 2.0 and i % 2 == 0:  # blocks for the keel
			m.box(Vector3(-0.42, y + 0.1, z - 0.05), Vector3(0.42, rail_y(high, z) + 0.12, z + 0.4), PLANK, true)
		z += 1.3
		i += 1


# --- buildings ----------------------------------------------------------------------------------------------

static func _posts(m: MeshBuilder, x: float, zs: Array, top: float, brace: float) -> void:
	var base := BuildingModels.FLOOR_Y
	for z: float in zs:
		m.box(Vector3(x - 0.24, base, z - 0.24), Vector3(x + 0.24, base + 0.28, z + 0.24), HouseModels.STONES[1])
		m.box(Vector3(x - 0.14, base, z - 0.14), Vector3(x + 0.14, base + top, z + 0.14), TIMBER)
		if brace != 0.0:
			for s: int in [-1, 1]:
				m.beam(Vector3(x, base + top - 0.9, z), Vector3(x, base + top - 0.05, z + s * 0.85), 0.13, WOOD)


static func _hall(m: MeshBuilder, detail: bool, share: float) -> void:
	var base := BuildingModels.FLOOR_Y
	var x0 := HALL.position.x
	var x1 := HALL.end.x
	var z0 := HALL.position.y
	var z1 := HALL.end.y
	var zs: Array = []
	for i: int in 8:
		zs.append(lerpf(z0 + 0.2, z1 - 0.2, i / 7.0))
	_posts(m, x1, zs, LOFT if share < 0.5 else EAVE, 1.0)
	_posts(m, x0 + 0.1, zs, EAVE, 0.0)
	if share > 0.3:
		YardParts.floor_boards(m, Rect2(x0, z0, HALL.size.x + 0.2, HALL.size.y), base + LOFT, detail)
		m.beam(Vector3(x1 + 0.05, base + LOFT - 0.2, z0), Vector3(x1 + 0.05, base + LOFT - 0.2, z1), 0.26, TIMBER)
	if share > 0.5:
		# stone below, plaster above at the back; the loft looks over the slip between its posts
		YardParts.stones(m, Vector2(x0, z0), Vector2(x0, z1), base, base + LOFT - 0.1, Vector3.LEFT, detail, 1)
		m.quad(Vector3(x0 + 0.02, base, z0), Vector3(x0 + 0.02, base, z1), Vector3(x0 + 0.02, base + LOFT - 0.1, z1), Vector3(x0 + 0.02, base + LOFT - 0.1, z0), Vector3.RIGHT, YardParts.tint(HouseModels.STONES[1], 0.85))
		YardParts.wall(m, Vector2(x0, z0), Vector2(x0, z1), base + LOFT, base + EAVE, Vector3.LEFT, [0.08, 0.25, 0.42, 0.58, 0.75, 0.92], detail)
		for t: float in [0.2, 0.36, 0.52, 0.68, 0.84]:
			YardParts.window(m, Vector3(x0 + 0.1, base + LOFT + 1.3, lerpf(z0, z1, t)), Vector3.BACK, Vector3.RIGHT, 1.0, 0.95)
		YardParts.wall(m, Vector2(x0, z0), Vector2(x1, z0), base + LOFT, base + EAVE, Vector3.FORWARD, [0.3, 0.7], detail)
		YardParts.stones(m, Vector2(x0, z0), Vector2(x1, z0), base, base + LOFT - 0.1, Vector3.FORWARD, detail, 2)
		YardParts.wall(m, Vector2(x0, z1), Vector2(x1, z1), base + LOFT, base + EAVE, Vector3.BACK, [0.22], detail)
		m.box(Vector3(x1 - 2.6, base + LOFT, z1 - 0.05), Vector3(x1 - 1.4, base + LOFT + 2.0, z1 + 0.08), WOOD)
		YardParts.railing(m, Vector3(x1, base + LOFT, SAILS.end.y + 0.2), Vector3(x1, base + LOFT, z1 - 0.3))
	if share > 0.65:
		var out := 0.55
		YardParts.roof(m, Rect2(x0 - out, z0 - 0.4, HALL.size.x + out * 2.0, HALL.size.y + 1.0), base + EAVE - 0.15, base + RIDGE, true, YardParts.SHINGLES, detail, clampf((share - 0.65) / 0.33, 0.05, 1.0))
		for end: Array in [[z0, -1], [z1, 1]]:
			YardParts.gable(m, HALL.get_center().x, HALL.size.x * 0.5 + 0.1, base + EAVE, base + RIDGE - 0.15, end[0], end[1], true)
	if share < 1.0:
		return
	_balcony(m)
	if not detail:
		return
	# below: benches, ribs in a rack, ropes; stairs up; above: patterns, tables, coils
	for z: float in [-9.0, -2.0]:
		WorkshopModels._bench(m, Vector3(x0 + 0.5, base, z), Vector3(x0 + 1.4, base + 0.85, z + 2.6))
		for i: int in 5:
			m.box(Vector3(x0 + 0.65 + 0.1 * (i % 2), base + 0.85, z + 0.2 + i * 0.45), Vector3(x0 + 1.15, base + 0.92, z + 0.3 + i * 0.45), IRON if i % 2 else PLANK)
	for i: int in 5:
		var z := -14.6 + i * 0.5
		var last := Vector3(-9.6, base + 0.1, z)
		for k: int in range(1, 8):
			var a := k / 7.0 * 1.5
			var p := Vector3(-9.6 - 2.2 * sin(a), base + 0.1 + 2.5 * (1.0 - cos(a)), z)
			m.beam(last, p, 0.17, WOOD if i % 2 else LIGHT)
			last = p
	for i: int in 9:  # stairs to the loft
		m.box(Vector3(x0 + 0.4, base + 0.34 * i, 2.0 + i * 0.36), Vector3(x0 + 1.7, base + 0.34 * (i + 1), 2.45 + i * 0.36), YardParts.tint(LIGHT, 0.95), true)
	for i: int in 3:
		ShipyardModels._coil(m, Vector3(-8.6 - 0.2 * (i % 2), base, 4.0 + i * 1.1), 0.42)
	for z: float in [-10.0, -4.5, 1.5]:
		WorkshopModels._bench(m, Vector3(-11.4, base + LOFT, z), Vector3(-9.8, base + LOFT + 0.85, z + 2.6))
		m.box(Vector3(-11.2, base + LOFT + 0.85, z + 0.3), Vector3(-10.0, base + LOFT + 0.88, z + 2.0), HouseModels.LINEN)
	for i: int in 3:
		m.box(Vector3(-8.6, base + LOFT, -9.0 + i * 5.0), Vector3(-8.0, base + LOFT + 0.5, -8.2 + i * 5.0), PLANK)


## At the water: a balcony on posts with the flag and the bell that is rung at launches.
static func _balcony(m: MeshBuilder) -> void:
	var base := BuildingModels.FLOOR_Y
	var r := Rect2(HALL.position.x + 0.3, HALL.end.y, HALL.size.x - 0.6, 3.4)
	YardParts.floor_boards(m, r, base + LOFT)
	for x: float in [r.position.x + 0.15, r.end.x - 0.15]:
		m.box(Vector3(x - 0.13, base, r.end.y - 0.28), Vector3(x + 0.13, base + LOFT + 1.0, r.end.y - 0.02), TIMBER)
		m.beam(Vector3(x, base + LOFT - 0.9, r.end.y - 0.15), Vector3(x, base + LOFT - 0.15, r.end.y - 1.0), 0.13, WOOD)
	YardParts.railing(m, Vector3(r.position.x, base + LOFT, r.end.y - 0.1), Vector3(r.end.x, base + LOFT, r.end.y - 0.1))
	for x: float in [r.position.x + 0.1, r.end.x - 0.1]:
		YardParts.railing(m, Vector3(x, base + LOFT, r.position.y + 0.3), Vector3(x, base + LOFT, r.end.y - 0.1))
	var pole := Vector3(r.position.x + 0.2, base + LOFT, r.end.y - 0.2)
	m.beam(pole, pole + Vector3(0, 5.2, 0), 0.13, LIGHT)
	m.box(pole + Vector3(-0.1, 5.2, -0.1), pole + Vector3(0.1, 5.4, 0.1), GOLD, true)
	# the bell under a small beam
	var bell := Vector3(r.end.x - 0.9, base + LOFT, r.end.y - 0.15)
	m.beam(bell + Vector3(0, 0.9, 0), bell + Vector3(0, 2.3, 0), 0.13, WOOD)
	m.beam(bell + Vector3(-0.05, 2.25, 0), bell + Vector3(-0.8, 2.25, 0), 0.12, WOOD)
	m.box(bell + Vector3(-0.78, 1.65, -0.17), bell + Vector3(-0.44, 1.95, 0.17), GOLD, true)
	m.box(bell + Vector3(-0.84, 1.55, -0.23), bell + Vector3(-0.38, 1.68, 0.23), ShipMesh.GOLD_LIGHT, true)
	m.box(bell + Vector3(-0.68, 1.95, -0.08), bell + Vector3(-0.54, 2.2, 0.08), IRON)


## Where the flag flies (its upper corner).
static func flag_place() -> Vector3:
	return Vector3(HALL.position.x + 0.5, BuildingModels.FLOOR_Y + LOFT + 5.1, HALL.end.y + 3.25)


## Windows all around for the light: here the sails are sewn. Its end by the slip is round. One walks in under it.
static func _sail_loft(m: MeshBuilder, detail: bool, share: float) -> void:
	var base := BuildingModels.FLOOR_Y
	var r := SAILS
	var c := r.get_center().y
	var half := r.size.y * 0.5
	for z: float in [r.position.y + 0.15, r.end.y - 0.15]:
		var xs: Array = [-4.4, -1.4, r.end.x]
		for x: float in xs:
			m.box(Vector3(x - 0.24, base, z - 0.24), Vector3(x + 0.24, base + 0.28, z + 0.24), HouseModels.STONES[1])
			m.box(Vector3(x - 0.14, base, z - 0.14), Vector3(x + 0.14, base + SAIL_FLOOR, z + 0.14), TIMBER)
			for s: int in [-1, 1]:
				m.beam(Vector3(x, base + SAIL_FLOOR - 0.75, z), Vector3(x + s * 0.7, base + SAIL_FLOOR - 0.05, z), 0.12, WOOD)
	if share < 0.35:
		return
	m.box(Vector3(r.position.x, base + SAIL_FLOOR - 0.2, r.position.y), Vector3(r.end.x, base + SAIL_FLOOR, r.end.y), LIGHT, true)
	for s: int in [-1, 1]:
		var z := c + s * half
		YardParts.wall(m, Vector2(r.position.x, z), Vector2(r.end.x, z), base + SAIL_FLOOR, base + SAIL_EAVE, Vector3(0, 0, s), [0.12, 0.31, 0.5, 0.69, 0.88], detail, s > 0)
	# the round end: three sides of an octagon
	var corners: Array[Vector2] = [Vector2(r.end.x, c - half), Vector2(r.end.x + 1.8, c - half * 0.45), Vector2(r.end.x + 1.8, c + half * 0.45), Vector2(r.end.x, c + half)]
	for i: int in 3:
		var a := corners[i]
		var b := corners[i + 1]
		var n := Vector2(b.y - a.y, -(b.x - a.x)).normalized()
		var out := Vector3(n.x, 0, n.y)
		YardParts.wall(m, a, b, base + SAIL_FLOOR, base + SAIL_EAVE, out, [0.5], false)
		var floor_mid := Vector3(r.end.x, base + SAIL_FLOOR - 0.02, c)
		m.quad(Vector3(a.x, base + SAIL_FLOOR - 0.2, a.y), Vector3(b.x, base + SAIL_FLOOR - 0.2, b.y), floor_mid, floor_mid, Vector3.DOWN, WOOD)
		m.beam(Vector3(a.x, base, a.y), Vector3(a.x, base + SAIL_FLOOR, a.y), 0.24, TIMBER)
	if share < 0.6:
		return
	var o := 0.5
	YardParts.roof(m, Rect2(r.position.x, r.position.y - o, r.size.x, r.size.y + o * 2.0), base + SAIL_EAVE - 0.15, base + SAIL_RIDGE, false, YardParts.SHINGLES, detail, clampf((share - 0.6) / 0.38, 0.05, 1.0))
	if share < 0.99:
		return
	var tip := Vector3(r.end.x, base + SAIL_RIDGE + 0.05, c)
	var rows := 9 if detail else 2
	for i: int in 3:
		var a := Vector3(r.end.x + (corners[i].x - r.end.x) * 1.25, base + SAIL_EAVE - 0.12, c + (corners[i].y - c) * 1.2)
		var b := Vector3(r.end.x + (corners[i + 1].x - r.end.x) * 1.25, base + SAIL_EAVE - 0.12, c + (corners[i + 1].y - c) * 1.2)
		var n := (b - a).cross(tip - a).normalized()
		n = n if n.y > 0.0 else -n
		for k: int in rows:
			var t0 := k / float(rows)
			var t1 := (k + 1) / float(rows)
			m.quad(a.lerp(tip, t0) + Vector3(0, 0.04, 0), b.lerp(tip, t0) + Vector3(0, 0.04, 0), b.lerp(tip, t1), a.lerp(tip, t1), n, YardParts.tint(YardParts.SHINGLES[(k + i) % 3], 0.95 + 0.1 * YardParts.dice(i, k)))
		m.quad(a, b, tip - Vector3(0, 0.1, 0), tip - Vector3(0, 0.1, 0), -n, YardParts.tint(WOOD, 0.75))
	if detail:
		# barrels under it, away from the way in
		for i: int in 5:
			WorkshopModels._barrel(m, Vector3(1.0 + (i % 3) * 0.85, base, -16.9 + (i / 3) * 0.85), 0.36, 0.95)
		WorkshopModels._crate(m, Vector3(-6.4, base, -16.8), 0.9)
		WorkshopModels._crate(m, Vector3(-5.3, base, -16.9), 0.7)


static func _smithy(m: MeshBuilder, detail: bool, share: float) -> void:
	var base := BuildingModels.FLOOR_Y
	var r := SMITHY
	var tall := 2.7 * clampf(share * 1.8, 0.1, 1.0)
	var thick := 0.4
	# three walls and two corners; open to the yard
	for w: Rect2 in [Rect2(r.position.x, r.position.y, r.size.x, thick), Rect2(r.position.x, r.position.y, thick, r.size.y), Rect2(r.end.x - thick, r.position.y, thick, r.size.y),
			Rect2(r.position.x, r.end.y - thick, 0.9, thick), Rect2(r.end.x - 0.9, r.end.y - thick, 0.9, thick)]:
		YardParts.block(m, Vector3(w.position.x, base, w.position.y), Vector3(w.end.x, base + tall, w.end.y), detail, roundi(w.position.x * 3.0 + w.size.x))
	var stack := Vector3(r.end.x - 0.9, base, r.position.y + 1.2)
	YardParts.block(m, stack + Vector3(-0.55, 0, -0.55), stack + Vector3(0.55, 5.9 * clampf(share * 1.3, 0.1, 1.0), 0.55), detail, 5)
	if share < 0.6:
		return
	m.box(Vector3(r.position.x, base + 2.7, r.end.y - 0.3), Vector3(r.end.x, base + 2.95, r.end.y), TIMBER, true)
	YardParts.roof(m, Rect2(r.position.x - 0.4, r.position.y - 0.4, r.size.x + 0.8, r.size.y + 0.8), base + 2.65, base + 4.7, true, YardParts.SLATES, detail, clampf((share - 0.6) / 0.38, 0.05, 1.0))
	if share < 0.99:
		return
	for end: Array in [[r.position.y, -1], [r.end.y - 0.1, 1]]:
		YardParts.gable(m, r.get_center().x, r.size.x * 0.5, base + 2.75, base + 4.55, end[0], end[1], true, HouseModels.STONES[1])
	# the hearth glows inside
	YardParts.block(m, Vector3(HEARTH.x - 1.1, base, r.position.y + 0.5), Vector3(HEARTH.x + 1.1, base + 0.9, r.position.y + 1.7), detail, 8)
	m.box(Vector3(HEARTH.x - 0.7, base + 0.9, r.position.y + 0.7), Vector3(HEARTH.x + 0.7, base + 1.05, r.position.y + 1.5), Color(WorkshopModels.FIRE, HouseModels.GLASS))
	if not detail:
		return
	for i: int in 4:
		m.box(Vector3(r.position.x + 0.42, base + 1.5, r.position.y + 1.0 + i * 0.6), Vector3(r.position.x + 0.5, base + 2.2, r.position.y + 1.08 + i * 0.6), IRON)
	m.box(Vector3(r.position.x + 0.5, base, -13.9), Vector3(r.position.x + 1.3, base + 0.6, -13.2), WOOD)
	m.box(Vector3(r.position.x + 0.58, base + 0.55, -13.82), Vector3(r.position.x + 1.22, base + 0.61, -13.28), WorkshopModels.WATER)


# --- crane --------------------------------------------------------------------------------------------------

## What stands still: the feet of the mast and the frame of the wheel with its small roof.
static func _crane_frame(m: MeshBuilder) -> void:
	var at := Vector3(CRANE.x, BuildingModels.FLOOR_Y, CRANE.z)
	m.box(at + Vector3(-0.8, 0, -1.6), at + Vector3(3.5, 0.14, 1.6), WOOD)
	m.box(at + Vector3(-0.24, 0, -0.24), at + Vector3(0.24, 6.0, 0.24), TIMBER)
	for d: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0)]:
		m.beam(at + d * 1.3 + Vector3(0, 0.15, 0), at + Vector3(0, 2.6, 0), 0.18, LIGHT)
	for s: int in [-1, 1]:
		var x := WHEEL.x - at.x + s * 1.05
		for z: float in [-1.0, 1.0]:
			m.beam(at + Vector3(x, 0.1, z), at + Vector3(x, WHEEL.y, 0), 0.17, TIMBER)
			m.beam(at + Vector3(x, 0.1, z * 1.55), at + Vector3(x, 4.4, z * 1.55), 0.15, TIMBER)
		m.beam(at + Vector3(x, 4.4, -1.7), at + Vector3(x, 4.4, 1.7), 0.15, TIMBER)
	YardParts.roof(m, Rect2(WHEEL.x - 1.5, WHEEL.z - 2.0, 3.0, 4.0), at.y + 4.35, at.y + 5.5, true, YardParts.SHINGLES, true)


## What turns with the load: along +z of its own space.
static func _arm(m: MeshBuilder) -> void:
	m.box(Vector3(-0.32, 5.2, -0.32), Vector3(0.32, 5.4, 0.32), IRON, true)
	m.box(Vector3(-0.2, 5.4, -0.2), Vector3(0.2, 7.2, 0.2), WOOD)
	m.beam(Vector3(0, 5.6, 0.1), Vector3(0, ARM_Y, REACH), 0.3, LIGHT)
	m.beam(Vector3(0, 7.1, 0), Vector3(0, ARM_Y - 0.1, REACH - 0.3), 0.08, ROPE)
	m.beam(Vector3(0, 5.6, 0), Vector3(0, 5.5, -1.9), 0.26, LIGHT)
	m.beam(Vector3(0, 7.1, 0), Vector3(0, 5.55, -1.8), 0.08, ROPE)
	m.box(Vector3(-0.45, 4.9, -2.3), Vector3(0.45, 5.7, -1.5), HouseModels.STONES[1], true)
	m.beam(Vector3(0, 5.6, 1.3), Vector3(0, 7.05, 2.6), 0.16, WOOD)
	m.box(Vector3(-0.16, ARM_Y - 0.2, REACH - 0.2), Vector3(0.16, ARM_Y + 0.15, REACH + 0.2), IRON, true)


static func arm_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	_arm(m)
	return m.build()


## Long planks in slings, or the lower mast; hanging from the hook at the origin, along z.
static func sling_mesh(mast: bool) -> ArrayMesh:
	var m := MeshBuilder.new()
	var y := -1.55
	for s: int in [-1, 1]:
		m.beam(Vector3.ZERO, Vector3(0, y + 0.35, s * 1.3), 0.06, ROPE)
		m.box(Vector3(-0.36, y - 0.05, s * 1.3 - 0.05), Vector3(0.36, y + 0.4, s * 1.3 + 0.05), ROPE, true)
	if mast:
		m.box(Vector3(-0.2, y, -4.0), Vector3(0.2, y + 0.4, 4.0), ShipMesh.MAST, true)
		m.box(Vector3(-0.23, y - 0.03, 2.4), Vector3(0.23, y + 0.43, 2.6), IRON, true)
		return m.build()
	for i: int in 3:
		for k: int in 3:
			m.box(Vector3(-0.31 + k * 0.21, y + i * 0.12, -2.3 + 0.12 * i), Vector3(-0.12 + k * 0.21, y + i * 0.12 + 0.1, 2.3 - 0.1 * k), YardParts.tint(PLANK, 0.92 + 0.05 * ((i + k) % 3)), true)
	return m.build()


## A gun without its carriage, on its way into the ship.
static func gun_sling() -> ArrayMesh:
	var m := MeshBuilder.new()
	for s: int in [-1, 1]:
		m.beam(Vector3.ZERO, Vector3(0, -1.1, s * 0.55), 0.06, ROPE)
		m.box(Vector3(-0.29, -1.62, s * 0.55 - 0.05), Vector3(0.29, -1.05, s * 0.55 + 0.05), ROPE, true)
	var barrel := MeshBuilder.new()
	BatteryModels.barrel(barrel)
	m.append(barrel, Transform3D(Basis.IDENTITY, Vector3(0, -1.34, -0.18)))
	return m.build()


## A stout post with a wheel for the rope.
static func block_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.3 - 0.12, 0, -0.2), Vector3(s * 0.3 + 0.12, 0.95, 0.2), WOOD)
	m.box(Vector3(-0.42, 0.85, -0.16), Vector3(0.42, 1.05, 0.16), TIMBER)
	m.box(Vector3(-0.17, 0.32, -0.2), Vector3(0.17, 0.72, 0.2), IRON, true)
	m.box(Vector3(-0.1, 0.38, -0.24), Vector3(0.1, 0.66, 0.24), LIGHT, true)
	return m.build()


# --- things -------------------------------------------------------------------------------------------------

## Masts lie in salt water so that they do not crack.
static func _pond(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := POND
	for w: Rect2 in [Rect2(r.position, Vector2(r.size.x, 0.4)), Rect2(r.position.x, r.end.y - 0.4, r.size.x, 0.4), Rect2(r.position, Vector2(0.4, r.size.y)), Rect2(r.end.x - 0.4, r.position.y, 0.4, r.size.y)]:
		YardParts.block(m, Vector3(w.position.x, y, w.position.y), Vector3(w.end.x, y + 0.42, w.end.y), detail, roundi(w.size.x))
	m.quad(Vector3(r.position.x, y + 0.26, r.position.y), Vector3(r.end.x, y + 0.26, r.position.y), Vector3(r.end.x, y + 0.26, r.end.y), Vector3(r.position.x, y + 0.26, r.end.y), Vector3.UP, Color("#3f8fa3", 0.0))
	for i: int in 2:
		var x := r.position.x + 0.95 + i * 0.9
		m.box(Vector3(x - 0.2, y + 0.1, r.position.y + 0.8 + i * 0.5), Vector3(x + 0.2, y + 0.42, r.end.y - 1.5 + i * 0.6), YardParts.tint(HouseModels.PALE, 1.0 - 0.1 * i), true)
	if detail:
		for i: int in 5:
			m.box(Vector3(r.position.x + 0.6 + 0.3 * i, y + 0.262, r.position.y + 1.5 + i * 2.7), Vector3(r.position.x + 1.0 + 0.3 * i, y + 0.267, r.position.y + 1.56 + i * 2.7), Color("#a8dbe0", 0.0))


static func _logs(m: MeshBuilder, at: Vector3) -> void:
	for i: int in 6:
		var row := 0 if i < 3 else 1 if i < 5 else 2
		var in_row := i if i < 3 else i - 3 if i < 5 else 0
		var z := at.z + in_row * 0.62 + row * 0.31
		var y := at.y + 0.3 + row * 0.53
		WorkshopModels._log(m, Vector3(at.x - 1.6 + 0.1 * (i % 3), y, z), Vector3(at.x + 1.6 - 0.15 * (i % 2), y, z), 0.3)


static func _pile(m: MeshBuilder, r: Rect2, rows: int, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for z: float in [r.position.y + 0.4, r.end.y - 0.6]:
		m.box(Vector3(r.position.x, y, z), Vector3(r.end.x, y + 0.14, z + 0.2), WOOD)
	for i: int in rows if detail else 1:
		var tall := 0.12 if detail else 0.12 * rows
		var n := 5 if detail else 1
		for k: int in n:
			m.box(Vector3(r.position.x + r.size.x * k / n, y + 0.14 + i * tall, r.position.y + 0.15 * YardParts.dice(i, k)), Vector3(r.position.x + r.size.x * (k + 1) / n - 0.02, y + 0.14 + (i + 1) * tall - 0.015, r.end.y - 0.15 * YardParts.dice(k, i)),
				YardParts.tint(PLANK, 0.92 + 0.13 * YardParts.dice(i * 4 + k, 5)))


static func _yard(m: MeshBuilder, high: float, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	_pile(m, Rect2(PICK.x - 0.6, PICK.z - 2.3, 1.2, 4.6), 5, detail)
	_pile(m, Rect2(-7.0, 9.0, 1.3, 5.0), 4, detail)
	_logs(m, Vector3(-11.0, y, 12.6))
	# the beam on high trestles, sawn by two along its length
	for z: float in [PIT.z - 1.7, PIT.z + 1.7]:
		WorkshopModels._trestle(m, Vector3(PIT.x, y, z), 0.5, 0.75)
	m.box(Vector3(PIT.x - 0.2, y + 0.75, PIT.z - 2.4), Vector3(PIT.x + 0.2, y + 1.1, PIT.z + 2.4), HouseModels.PALE, true)
	WorkshopModels._heap(m, Vector3(PIT.x + 0.3, y, PIT.z), 0.8, 0.22, WorkshopModels.DUST)
	# the anvil on its block
	var a := Vector3(ANVIL.x, y, ANVIL.z)
	WorkshopModels._stump(m, a, 0.36, 0.55)
	m.box(a + Vector3(-0.14, 0.55, -0.12), a + Vector3(0.14, 0.72, 0.12), IRON)
	m.box(a + Vector3(-0.42, 0.72, -0.16), a + Vector3(0.36, 0.9, 0.16), YardParts.tint(IRON, 1.25))
	# the steam box with its stove
	var s := Vector3(STEAM.x, y, STEAM.z)
	for z: float in [-1.6, 1.4]:
		m.box(s + Vector3(-0.4, 0, z), s + Vector3(0.4, 0.6, z + 0.2), WOOD)
	m.box(s + Vector3(-0.42, 0.6, -2.0), s + Vector3(0.42, 1.35, 2.0), LIGHT, true)
	for z: float in [-1.7, -0.4, 0.9, 1.8]:
		m.box(s + Vector3(-0.46, 0.57, z), s + Vector3(0.46, 1.39, z + 0.1), IRON, true)
	m.box(s + Vector3(-0.3, 0, -2.9), s + Vector3(0.3, 0.8, -2.2), IRON)
	m.box(s + Vector3(-0.17, 0.12, -2.92), s + Vector3(0.17, 0.4, -2.89), Color(WorkshopModels.FIRE, HouseModels.GLASS))
	m.box(s + Vector3(-0.09, 0.8, -2.65), s + Vector3(0.09, 2.1, -2.47), IRON)
	if not detail:
		return
	for i: int in 5:
		WorkshopModels._barrel(m, Vector3(11.6 + (i % 3) * 0.8, y, 15.2 - (i / 3) * 0.85), 0.36, 0.95)
	for at: Vector2 in [Vector2(-13.2, 17.3), Vector2(-5.6, 17.3), Vector2(5.6, 17.3), Vector2(13.2, 17.3), Vector2(-5.6, 12.0), Vector2(5.6, 12.0)]:
		m.box(Vector3(at.x - 0.19, y, at.y - 0.19), Vector3(at.x + 0.19, y + 0.5, at.y + 0.19), IRON)
		m.box(Vector3(at.x - 0.27, y + 0.5, at.y - 0.27), Vector3(at.x + 0.27, y + 0.64, at.y + 0.27), IRON, true)
	# ladders on the wall at the water
	for x: float in [-9.0, 9.5]:
		YardParts.ladder(m, Vector3(x, y - high - 1.0, 18.12), Vector3(x, y + 0.1, 18.12), Vector3.RIGHT)
	# a lantern
	var l := Vector3(6.4, y, 16.6)
	m.beam(l, l + Vector3(0, 3.0, 0), 0.16, WOOD)
	m.beam(l + Vector3(0, 2.9, 0), l + Vector3(-0.8, 2.9, 0), 0.12, WOOD)
	m.box(l + Vector3(-0.92, 2.3, -0.13), l + Vector3(-0.66, 2.65, 0.13), HouseModels.LAMP)
	m.box(l + Vector3(-0.97, 2.65, -0.18), l + Vector3(-0.61, 2.74, 0.18), IRON, true)
	WorkshopModels._trestle(m, Vector3(-8.4, y, 13.5), 0.6, 0.6)
	ShipyardModels._coil(m, Vector3(-8.0, y, 15.6), 0.5)
	ShipyardModels._coil(m, Vector3(9.6, y, 15.8), 0.45)
	for i: int in 90:  # shavings
		var p := Vector2(lerpf(5.4, 9.6, YardParts.dice(i, 71)), lerpf(-3.0, 10.0, YardParts.dice(i, 72)))
		if i % 3 == 0:
			p = Vector2(lerpf(-7.2, -5.3, YardParts.dice(i, 73)), lerpf(-10.0, 9.0, YardParts.dice(i, 74)))
		m.box(Vector3(p.x, y, p.y), Vector3(p.x + 0.15, y + 0.02, p.y + 0.08), PLANK)


# --- around the ship on the stocks --------------------------------------------------------------------------

## Props, and scaffolds with two floors and ladders on both sides.
static func staging(built: float, high: float, look: ShipLook) -> ArrayMesh:
	var m := MeshBuilder.new()
	var ship := stocks(high, look.foot, look.seaward)
	var ends := look.board_ends
	var floor_at := func(x: float, z: float) -> float: return maxf(floor_y(high, x, z), BuildingModels.FLOOR_Y - high - 1.5)
	if built > 0.45 and built < 7.0:
		for i: int in 6:
			for s: int in [-1, 1]:
				var hull_z := lerpf(look.keel_from, look.keel_to, i / 5.0)
				var w := maxf(look.side(-1.0, hull_z), 0.3) if built > 1.6 else 0.3
				var hull := ship * Vector3(-s * w, -1.0 if built > 1.6 else -2.3, hull_z)
				var out := s * minf(absf(hull.x) + 1.1, look.boards_at.x - 0.05)
				m.beam(Vector3(out, floor_at.call(out, hull.z), hull.z), hull, 0.2, LIGHT)
	if built <= 1.0 or built >= 7.0:
		return m.build()
	var b_ := look.boards_at.y
	var floors := 1 if built < 2.4 else 2
	for s: int in [-1, 1]:
		var a := look.boards_at.x * s
		var b := look.boards_at.y * s
		var n := 7
		for i: int in n + 1:
			var z := lerpf(ends.x + 0.2, ends.y - 0.2, i / float(n))
			var top := board_y(high, z, floors - 1)
			for x: float in [a + 0.1 * s, b - 0.1 * s]:
				m.box(Vector3(x - 0.09, floor_at.call(x, z), z - 0.09), Vector3(x + 0.09, top + (0.95 if x == b - 0.1 * s else 0.0), z + 0.09), WOOD)
			if i < n and i % 2 == 0:
				var next := lerpf(ends.x + 0.2, ends.y - 0.2, (i + 1) / float(n))
				m.beam(Vector3(b - 0.1 * s, floor_at.call(b, z) + 0.3, z), Vector3(b - 0.1 * s, board_y(high, next) - 0.1, next), 0.1, LIGHT)
		for level: int in floors:
			var y0 := board_y(high, ends.x, level)
			var y1 := board_y(high, ends.y, level)
			for i: int in 3:
				var x := lerpf(minf(a, b), maxf(a, b), i / 3.0) + 0.23
				m.beam(Vector3(x, y0 - 0.05, ends.x), Vector3(x, y1 - 0.05, ends.y), 0.1, YardParts.tint(LIGHT, 0.95 + 0.06 * i))
				m.quad(Vector3(x - 0.22, y0, ends.x), Vector3(x + 0.22, y0, ends.x), Vector3(x + 0.22, y1, ends.y), Vector3(x - 0.22, y1, ends.y), Vector3.UP, YardParts.tint(LIGHT, 0.97 + 0.08 * (i % 2)))
				m.quad(Vector3(x - 0.22, y0 - 0.1, ends.x), Vector3(x + 0.22, y0 - 0.1, ends.x), Vector3(x + 0.22, y1 - 0.1, ends.y), Vector3(x - 0.22, y1 - 0.1, ends.y), Vector3.DOWN, YardParts.tint(LIGHT, 0.7))
			m.beam(Vector3(b - 0.1 * s, y0 + 0.9, ends.x), Vector3(b - 0.1 * s, y1 + 0.9, ends.y), 0.09, LIGHT)
		# ladders: from the yard to the first floor, and on to the second
		YardParts.ladder(m, Vector3((b_ + 0.85) * s, BuildingModels.FLOOR_Y, -1.0), Vector3((b_ - 0.05) * s, board_y(high, -1.0) + 0.5, -1.0), Vector3.BACK)
		if floors > 1:
			YardParts.ladder(m, Vector3((b_ - 0.45) * s, board_y(high, 4.8), 4.8), Vector3((b_ - 0.45) * s, board_y(high, 3.6, 1) + 0.5, 3.6), Vector3.RIGHT)
	return m.build()


static func stocks(high: float, foot: float, seaward := 0.0) -> Transform3D:
	return on_slip(high, ShoreFace.yard_of(DEEP).stocks + seaward, foot)


## As ShipyardModels.on_slip: on the rails, and further out afloat.
static func on_slip(high: float, z: float, foot: float) -> Transform3D:
	var tilt := atan((high + 0.3 - ShoreFace.yard_of(DEEP).low) / ShoreFace.yard_of(DEEP).run)
	var up := rail_y(high, z) + 0.2 - foot
	var water := BuildingModels.FLOOR_Y - high - 0.1
	var gone := smoothstep(14.0, 28.0, z)
	var pitch := tilt * (1.0 - gone) + 0.03 * sin(PI * clampf((z - 12.0) / 18.0, 0.0, 1.0))
	return Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -pitch), Vector3(0, lerpf(up, water, gone), z))


## Pennants for the launch: on poles along the slip, and from the hall.
static func bunting() -> Array[ArrayMesh]:
	var y := BuildingModels.FLOOR_Y
	var posts: Array[Vector3] = [Vector3(5.4, y + 6.2, -11.5), Vector3(5.4, y + 5.6, 10.0), Vector3(5.4, y + 5.2, 17.4)]
	var others: Array[Vector3] = [Vector3(HALL.end.x, y + EAVE, HALL.end.y), Vector3(-5.6, y + 5.2, 17.4)]
	var poles := MeshBuilder.new()
	var cloth := MeshBuilder.new()
	for p: Vector3 in posts + ([others[1]] as Array[Vector3]):
		poles.box(Vector3(p.x - 0.08, y - 0.1, p.z - 0.08), Vector3(p.x + 0.08, p.y + 0.12, p.z + 0.08), LIGHT)
	ShipyardModels.pennants(poles, cloth, posts)
	ShipyardModels.pennants(poles, cloth, others)
	return [poles.build(), cloth.build()]
