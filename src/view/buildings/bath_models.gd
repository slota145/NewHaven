class_name BathModels
extends RefCounted
## The hot spring and its bathhouse after assets/concepts/buildings/bathhouse_v01.jpg: a steaming pool in a ring of grey boulders
## with a pale rim of minerals, as it is in the wild, and the same pool with steps, a deck along it, a hall with eight sides
## and arches under a red roof with a lantern, a long wing with an arcade, a little annex at the left and a shed for wooden
## shoes at the right. The corners at the back left and at the front right belong to whoever builds there.
## Water, steam and people are drawn by BathView (BathWork says where they are).

const HOUSE := &"bathhouse"
const PLOTS: Array[Rect2] = [Rect2(-7.95, -4.45, 2.95, 10.9), Rect2(-5.0, -6.45, 11.0, 12.9), Rect2(6.0, -6.45, 1.95, 7.9)]
## The middle of the pool, the level of the water, and its outline: the distance at every sixteenth of the round, from +x to +z.
const POOL := Vector2(-3.5, 3.0)
const WATER := 0.7
const OUTLINE: Array[float] = [2.75, 2.7, 2.55, 2.35, 2.25, 2.35, 2.6, 2.72, 2.65, 2.5, 2.5, 2.35, 2.3, 2.2, 2.35, 2.6]
## Too warm for snow.
const RIM: Array[Color] = [Color("#e9dfc4", 0.25), Color("#f3ecd8", 0.25), Color("#d9ccab", 0.25)]
const GREY: Array[Color] = [Color("#8f8f8c", 0.0), Color("#a3a29e", 0.0), Color("#7f807e", 0.0), Color("#b1afa9", 0.0)]
const HALL := Vector3(-2.2, 0.0, -3.55)
const HALL_R := 2.45
const HALL_TOP := 4.35
const WING := Rect2(0.2, -5.9, 5.65, 4.2)
const WING_TOP := 2.95
const ANNEX := Rect2(-6.9, -4.3, 2.4, 2.6)
const SHED := Rect2(5.85, -5.0, 1.75, 3.1)
const PITCH := 0.62
## The deck and the floor inside.
const FLOOR := 0.8
const DECK := Rect2(0.35, -1.75, 5.5, 3.95)
const TONGUE := Rect2(-0.95, 0.4, 1.3, 1.8)
const STAIRS := Rect2(4.75, 2.2, 1.1, 0.7)
## Stone steps up to the water: x from, x to, and [z from, z to, height].
const STEPS := Vector2(-4.5, -2.5)
const STEP: Array[Vector3] = [Vector3(5.95, 6.3, 0.43), Vector3(5.6, 5.95, 0.61), Vector3(5.02, 5.6, 0.79)]
const CHANNEL := Rect2(2.95, 2.2, 0.62, 4.2)
const CHANNEL_WATER := 0.5
const BRIDGE := Rect2(2.75, 5.75, 1.02, 0.7)
const STOVE := Vector3(5.2, 0.0, -0.95)
const STOVE_TOP := 1.55
const TABLE := Vector3(1.4, 0.0, -1.2)
const TABLE_TOP := 1.55
const BENCH := Vector3(1.65, 0.0, 1.8)
const TUB_R := 1.2
const TUB_TOP := 1.45
const CHIMNEY := Vector2(4.6, -4.4)
const CHIMNEY_TOP := 5.35
const LANTERN := 6.95
const SAND: Array[Color] = [Color("#e6cf9f", 0.0), Color("#d6bb86", 0.0), Color("#c9ab76", 0.0), Color("#efdcb4", 0.0)]


static func has(def: BuildingDef) -> bool:
	return def.id == HOUSE


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.boards = false
	s.plaster = Color("#e3cc9b", 0.0) if which == 0 else Color("#ead9b2", 0.0)
	s.timber = WorkshopModels.TIMBER
	s.roof = [Color("#bd4a30", 0.0), Color("#ca5a3c", 0.0), Color("#ab3f2a", 0.0), Color("#d36846", 0.0)]


static func chimney_top() -> Vector3:
	return Vector3(CHIMNEY.x, CHIMNEY_TOP + 0.05, CHIMNEY.y)


## How far the water reaches from the middle of the pool at an angle.
static func shore(angle: float) -> float:
	var at := fposmod(angle / TAU, 1.0) * OUTLINE.size()
	var i := floori(at) % OUTLINE.size()
	return lerpf(OUTLINE[i], OUTLINE[(i + 1) % OUTLINE.size()], at - floorf(at))


## Height of the floor at a place of the plot: the deck, its stairs, the steps at the pool, or the ground.
static func floor_at(p: Vector2) -> float:
	if p.x >= STEPS.x and p.x <= STEPS.y and p.y > 4.9 and p.y < 6.4:
		for s: Vector3 in STEP:
			if p.y >= s.x:
				return s.z
		return STEP[2].z
	if STAIRS.has_point(p):
		return lerpf(FLOOR, BuildingModels.FLOOR_Y, (p.y - STAIRS.position.y) / STAIRS.size.y)
	if DECK.grow(0.05).has_point(p) or TONGUE.grow(0.1).has_point(p) or p.y < DECK.position.y and p.x > -5.0 and p.x < 5.9:
		return FLOOR
	if BRIDGE.has_point(p):
		return BuildingModels.FLOOR_Y + 0.24
	return BuildingModels.FLOOR_Y


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	pool(m, detail, false)
	_floors(m, detail)
	for side: int in 4:
		_walls(m, s, side, detail)
	_shed(m, s, detail, 1.0)
	_yard(m, detail)
	if detail:
		_inside(m)
	_roofs(m, s, detail, 1.0)


static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	pool(base, true, false)
	_floors(base, true)
	_yard(base, true)
	_inside(base)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true)
		if side == 0:
			_shed(m, s, true, 1.0)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_roofs(roof, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


## First the steps at the pool and the deck, then the hall grows ring by ring.
static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	_ground(m, b, true)
	pool(m, true, false)
	if progress >= 0.12:
		_floors(m, true)
	if progress >= 0.3 and progress < 0.85:
		GranaryModels._frame(m, WING, WING_TOP, progress >= 0.45, true)
	for i: int in 4:
		if progress >= 0.25 + 0.1 * i:
			_walls(m, s, [3, 1, 0, 2][i], true, clampf((progress - 0.25 - 0.1 * i) / 0.25, 0.25, 1.0))
	if progress >= 0.7:
		_shed(m, s, true, 0.5)
	if progress >= 0.76:
		_roofs(m, s, true, clampf((progress - 0.66) / 0.3, 0.3, 0.8))


# --- the spring ---------------------------------------------------------------------------------------------

## The rim and its boulders; wild: without a house around it, on ground that may fall away a little.
static func pool(m: MeshBuilder, detail: bool, wild: bool) -> void:
	var y0 := BuildingModels.FLOOR_Y
	var low := y0 - 0.6 if wild else y0
	var c := 0.31 if detail else 0.62
	var n := ceili(3.5 / c)
	# terraces of minerals around the water, the innermost the highest
	var high: Dictionary[Vector2i, float] = {}
	for x: int in range(-n, n):
		for z: int in range(-n, n):
			var p := (Vector2(x, z) + Vector2(0.5, 0.5)) * c
			var d := p.length() - shore(p.angle())
			if d < -0.02:
				continue
			var h := WATER + 0.05 if d < 0.3 else y0 + 0.24 if d < 0.55 else 0.0
			if h > 0.0 and (wild or not _covered(POOL + p)):
				high[Vector2i(x, z)] = h + 0.012 * (absi(hash(Vector2i(x, z))) % 3)
	for at: Vector2i in high:
		var h := high[at]
		var p := POOL + Vector2(at) * c
		m.level(p, p + Vector2(c, c), h, WorkshopModels._tint(RIM[absi(hash(at)) % 3], 1.0 if h > WATER else 0.93))
		for k: int in 4:
			var d := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][k] as Vector2i
			var other: float = high.get(at + d, 0.0)
			if other >= h - 0.03:
				continue
			var inner := Vector2(at + d).length() < Vector2(at).length() and other == 0.0
			var to := WATER - 0.1 if inner else maxf(other, low)
			var lo := Vector3(p.x, to, p.y)
			var hi := Vector3(p.x + c, h, p.y + c)
			var shade := WorkshopModels._tint(RIM[2], 0.92)
			match k:
				0: m.quad(Vector3(hi.x, to, lo.z), Vector3(hi.x, to, hi.z), Vector3(hi.x, h, hi.z), Vector3(hi.x, h, lo.z), Vector3.RIGHT, shade)
				1: m.quad(Vector3(lo.x, to, hi.z), Vector3(lo.x, to, lo.z), Vector3(lo.x, h, lo.z), Vector3(lo.x, h, hi.z), Vector3.LEFT, shade)
				2: m.quad(Vector3(lo.x, to, hi.z), Vector3(hi.x, to, hi.z), Vector3(hi.x, h, hi.z), Vector3(lo.x, h, hi.z), Vector3.BACK, shade)
				3: m.quad(Vector3(hi.x, to, lo.z), Vector3(lo.x, to, lo.z), Vector3(lo.x, h, lo.z), Vector3(hi.x, h, lo.z), Vector3.FORWARD, shade)
	var rng := HouseModels._dice(61, 9)
	var angle := 0.1
	while angle < TAU - 0.12:
		# the big ones stand at the back
		var back := 0.5 - 0.5 * sin(angle)
		var r := lerpf(0.42, 0.66, back) * rng.randf_range(0.7, 1.15)
		var tall := lerpf(0.72, 1.45, back) * rng.randf_range(0.75, 1.15) * (0.6 if rng.randf() < 0.3 else 1.0)
		var at := POOL + Vector2.from_angle(angle) * minf(shore(angle) + 0.3 + r * 0.45, 3.45 - r * 0.5)
		if wild or not _covered(at, r * 0.8):
			boulder(m, Vector3(at.x, low, at.y), r, tall + y0 - low, rng, detail)
			if detail and rng.randf() < 0.6:
				var by := POOL + Vector2.from_angle(angle + 0.22) * minf(shore(angle) + 0.75, 3.35)
				if wild or not _covered(by, 0.3):
					boulder(m, Vector3(by.x, low, by.y), r * 0.45, tall * 0.42 + y0 - low, rng, true)
		angle += (r * 1.75) / 2.9
	if not detail:
		return
	for i: int in 9:
		var a: float = [0.45, 0.8, 2.25, 2.7, 3.2, 3.75, 4.2, 5.2, 5.75][i]
		var at := POOL + Vector2.from_angle(a) * 3.35
		if absf(at.x - POOL.x) < 3.4 and absf(at.y - POOL.y) < 3.4 and (wild or not _covered(at, 0.3)):
			fern(m, Vector3(at.x, y0 - (0.1 if wild else 0.0), at.y), 0.42 + 0.1 * (i % 3), i)


## The water without its movement, for the picture in the chest.
static func still_water() -> ArrayMesh:
	var m := MeshBuilder.new()
	for x: int in range(-14, 14):
		for z: int in range(-14, 14):
			var p := (Vector2(x, z) + Vector2(0.5, 0.5)) * 0.2
			if p.length() < shore(p.angle()) + 0.1:
				var c := Color("#8fdcd6").lerp(Color("#3fa9bd"), smoothstep(0.2, 1.0, 1.0 - p.length() / 2.7) + 0.05 * (absi(hash(Vector2i(x, z))) % 3))
				m.level(POOL + p - Vector2(0.1, 0.1), POOL + p + Vector2(0.1, 0.1), WATER, Color(c, 0.0))
	return m.build()


## Whether the deck or the steps are there.
static func _covered(p: Vector2, r := 0.0) -> bool:
	return TONGUE.grow(r).has_point(p) or DECK.grow(r).has_point(p) or Rect2(STEPS.x - 0.1, 5.0, STEPS.y - STEPS.x + 0.2, 1.5).grow(r).has_point(p)


static func boulder(m: MeshBuilder, at: Vector3, r: float, tall: float, rng: RandomNumberGenerator, detail: bool) -> void:
	var c := WorkshopModels._tint(GREY[rng.randi() % 4], rng.randf_range(0.92, 1.05))
	var one := MeshBuilder.new()
	one.box(Vector3(-r, 0, -r * 0.72), Vector3(r, tall * 0.72, r * 0.72), c)
	if detail:
		one.box(Vector3(-r * 0.74, 0, -r), Vector3(r * 0.74, tall * 0.66, r), WorkshopModels._tint(c, 0.95))
		one.box(Vector3(-r * 0.7, tall * 0.66, -r * 0.62), Vector3(r * 0.66, tall, r * 0.6), WorkshopModels._tint(c, 1.06))
		one.box(Vector3(-r * 0.86, tall * 0.6, -r * 0.42), Vector3(r * 0.84, tall * 0.86, r * 0.46), WorkshopModels._tint(c, 1.02))
		if rng.randf() < 0.4:
			# moss
			one.box(Vector3(-r * 0.55, tall, -r * 0.5), Vector3(r * 0.5, tall + 0.035, r * 0.3), HouseModels.GREEN_DARK)
			one.box(Vector3(-r * 0.5, tall * 0.7, r * 0.6), Vector3(r * 0.1, tall * 0.76, r * 0.99), HouseModels.GREEN)
	m.append(one, Transform3D(Basis(Vector3.UP, rng.randf() * PI), at))


static func fern(m: MeshBuilder, at: Vector3, size: float, salt: int) -> void:
	for i: int in 7:
		var a := i * TAU / 7.0 + salt
		var out := Vector3(cos(a), 0, sin(a))
		var tip := at + out * size + Vector3(0, size * 0.55, 0)
		var c := HouseModels.GREEN if (i + salt) % 2 else HouseModels.GREEN_DARK
		m.beam(at, at + out * size * 0.55 + Vector3(0, size * 0.72, 0), 0.07, c)
		m.beam(at + out * size * 0.55 + Vector3(0, size * 0.72, 0), tip, 0.09, c)
	if salt % 3 == 0:
		for i: int in 3:
			var p := at + Vector3(0.22 * i - 0.2, 0.0, 0.2)
			m.box(p, p + Vector3(0.03, 0.2, 0.03), HouseModels.GREEN)
			m.box(p + Vector3(-0.03, 0.2, -0.03), p + Vector3(0.06, 0.28, 0.06), HouseModels.PETALS[(i + salt) % 5])


# --- floors -------------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for i: int in 3:
		AnnexModels.plot_ground(m, PLOTS[i], b, y, [0, -1, 1][i], detail)
	if not detail:
		return
	var rng := HouseModels._dice(47, 3)
	# grass wherever nobody walks, flat stones where they do
	for g: Rect2 in [Rect2(-7.9, -4.4, 1.0, 10.8), Rect2(-6.9, -1.7, 1.2, 1.4), Rect2(-0.6, 2.5, 3.4, 3.1), Rect2(-7.0, 5.6, 1.3, 0.8), Rect2(6.1, -6.4, 1.8, 1.3), Rect2(-4.9, -6.4, 10.8, 0.4), Rect2(6.1, -1.6, 1.8, 2.9)]:
		m.level(g.position, g.end, y + 0.006, WorkshopModels.GRASS)
	for i: int in 40:
		var row := i < 17
		var at := Vector2(lerpf(5.0, 5.75, rng.randf()), 2.95 + i * 0.2) if row else Vector2(5.0 - (i - 17) * 0.4, 6.1 + 0.22 * (i % 2 - 0.5))
		if absf(at.x - CHANNEL.get_center().x) < 0.6 or at.x > STEPS.x and at.x < STEPS.y + 0.1 and at.y < 6.3:
			continue
		var h := Vector2(rng.randf_range(0.13, 0.22), rng.randf_range(0.09, 0.14))
		m.level(at - h, at + h, y + 0.012, WorkshopModels._tint(GREY[i % 4], rng.randf_range(0.95, 1.1)))
	for i: int in 11:
		fern(m, Vector3([-7.5, -7.4, -7.55, -6.2, 0.4, 1.6, 2.3, -0.2, 7.4, 6.5, 7.3][i], y, [-3.8, -1.2, 1.0, -0.9, 3.3, 2.9, 4.6, 4.9, -5.9, 0.7, 0.2][i]), 0.34 + 0.07 * (i % 3), i)


static func _floors(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var boards := 0.23 if detail else 1.0
	for r: Rect2 in [DECK, TONGUE]:
		var x := r.position.x
		var i := 0
		while x < r.end.x - 0.01:
			var to := minf(x + boards, r.end.x)
			m.box(Vector3(x + 0.006, FLOOR - 0.09, r.position.y), Vector3(to - 0.006, FLOOR, r.end.y + 0.03 * (i % 2)), WorkshopModels._tint(WorkshopModels.PALE, 0.86 + 0.06 * (i * 5 % 3)), true)
			x = to
			i += 1
	# what holds it up
	for p: Vector2 in [Vector2(-0.85, 0.55), Vector2(-0.85, 2.05), Vector2(0.55, 2.05), Vector2(2.7, 2.1), Vector2(3.8, 2.1), Vector2(4.65, 2.1), Vector2(5.72, 2.1)]:
		m.box(Vector3(p.x - 0.09, y, p.y - 0.09), Vector3(p.x + 0.09, FLOOR - 0.09, p.y + 0.09), WorkshopModels.TIMBER)
	m.box(Vector3(DECK.position.x, FLOOR - 0.2, DECK.end.y - 0.12), Vector3(DECK.end.x, FLOOR - 0.09, DECK.end.y - 0.02), WorkshopModels.WOOD, true)
	for i: int in 2:
		var z := STAIRS.position.y + i * 0.35
		m.box(Vector3(STAIRS.position.x, y, z), Vector3(STAIRS.end.x, lerpf(FLOOR, y, (i + 1) / 3.0), z + 0.36), WorkshopModels._tint(WorkshopModels.LIGHT, 1.0 - 0.06 * i))
	# short posts with rope at the edge towards the steps
	for x: float in [0.6, 2.65, 4.6] if detail else []:
		m.box(Vector3(x - 0.07, FLOOR, 2.02), Vector3(x + 0.07, FLOOR + 0.42, 2.16), WorkshopModels.WOOD)
	# stone under the walls
	var tiles := MeshBuilder.new()
	for side: int in 8:
		var f := WorkshopModels.Slant.new(side, HALL_R, HALL_R, 0.0, 1.0)
		tiles.quad(Vector3(0, FLOOR, 0), f.corner(-1.0, FLOOR), f.corner(1.0, FLOOR), Vector3(0, FLOOR, 0), Vector3.UP, GREY[side % 2 + 1])
		if detail:
			HouseModels._stones(tiles, f, f.half, y, FLOOR, 0.05, 0.3, HouseModels._dice(48, side))
		else:
			HouseModels._flat(tiles, f, -f.half, f.half, y, FLOOR, 0.05, HouseModels.STONES[1])
	m.append(tiles, Transform3D(Basis.IDENTITY, HALL))
	for r: Rect2 in [WING, ANNEX]:
		m.level(r.position, r.end, FLOOR, WorkshopModels._tint(WorkshopModels.PALE, 0.8))
		for side: int in 4:
			var f := HouseModels.Face.new(r, side)
			if detail:
				HouseModels._stones(m, f, f.half, y, FLOOR, 0.05, 0.3, HouseModels._dice(49, side))
			else:
				HouseModels._flat(m, f, -f.half, f.half, y, FLOOR, 0.05, HouseModels.STONES[1])
	# the steps at the pool
	for i: int in 3:
		var s := STEP[i]
		var n := 4 if detail else 1
		for k: int in n:
			var x0 := lerpf(STEPS.x, STEPS.y, float(k) / n)
			m.box(Vector3(x0, y, 5.02), Vector3(lerpf(STEPS.x, STEPS.y, (k + 1.0) / n) - 0.012, s.z - 0.004 * (k % 2), s.y - 0.012), Color(WorkshopModels._tint(SAND[(k + i) % 2 * 3], 0.98 - 0.03 * i), BuildingModels.INSIDE))


# --- walls --------------------------------------------------------------------------------------------------

## A wall with a round arch in it: from u - w to u + w, up to `spring` and the bow above.
static func _arch(m: MeshBuilder, f: HouseModels.Face, u: float, w: float, half: float, spring: float, top: float, s: WorkshopModels.Look, detail: bool) -> void:
	var t := BuildingModels.WALL
	HouseModels._plate(m, f, u - half, u - w, FLOOR, top, -t, 0.0, s.plaster)
	HouseModels._plate(m, f, u + w, u + half, FLOOR, top, -t, 0.0, s.plaster)
	var n := 5 if detail else 3
	for i: int in n:
		var y0 := spring + w * i / n
		var y1 := spring + w * (i + 1.0) / n
		var open := w * sqrt(maxf(1.0 - pow((i + 0.5) / n, 2.0), 0.0))
		for way: float in [-1.0, 1.0]:
			HouseModels._plate(m, f, minf(u + way * open, u + way * w), maxf(u + way * open, u + way * w), y0, y1, -t, 0.0, s.plaster)
			if detail:
				HouseModels._plate(m, f, minf(u + way * open, u + way * (open + 0.17)), maxf(u + way * open, u + way * (open + 0.17)), y0, y1 - 0.01, 0.0, 0.05, SAND[i % 2 * 3])
	HouseModels._plate(m, f, u - w, u + w, spring + w, top, -t, 0.0, s.plaster)
	if detail:
		HouseModels._plate(m, f, u - 0.13, u + 0.13, spring + w - 0.06, spring + w + 0.2, 0.0, 0.08, SAND[3])
		for way: float in [-1.0, 1.0]:
			# capitals and feet of the pillars
			for y: float in [FLOOR, spring - 0.12]:
				HouseModels._plate(m, f, u + way * w - 0.12, u + way * w + 0.12, y, y + 0.14, -t - 0.03, 0.06, SAND[3])


static func _blocks(m: MeshBuilder, f: HouseModels.Face, half: float, y0: float, y1: float, salt: int) -> void:
	var rng := HouseModels._dice(salt, 83)
	for i: int in roundi(half * (y1 - y0) * 3.2):
		var u := rng.randf_range(-half + 0.05, half - 0.5)
		var y := y0 + 0.17 * rng.randi_range(0, maxi(floori((y1 - y0) / 0.17) - 1, 0))
		HouseModels._plate(m, f, u, minf(u + rng.randf_range(0.2, 0.42), half), y, y + 0.15, 0.0, 0.016, SAND[1 + rng.randi() % 2])


static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, up := 1.0) -> void:
	_hall(m, s, side, detail, up)
	var top := lerpf(FLOOR, WING_TOP, up)
	match side:
		0:
			var f := HouseModels.Face.new(WING, 0)
			HouseModels._plate(m, f, -f.half, f.half, FLOOR, top, -BuildingModels.WALL, 0.0, s.plaster)
			if detail:
				_blocks(m, f, f.half, FLOOR, top, 5)
		1:
			var f := HouseModels.Face.new(ANNEX, 1)
			var low := lerpf(FLOOR, 2.3, up)
			HouseModels._plate(m, f, -f.half, f.half, FLOOR, low, -BuildingModels.WALL, 0.0, WorkshopModels.WOOD)
			if detail:
				WorkshopModels._boards(m, f, FLOOR, low, true)
		2:
			var f := HouseModels.Face.new(WING, 2)
			if up >= 1.0:
				for i: int in 3:
					_arch(m, f, -1.88 + i * 1.88, 0.68, 0.94, 1.95, WING_TOP, s, detail)
			else:
				for i: int in 4:
					HouseModels._plate(m, f, -2.82 + i * 1.88 - 0.24, -2.82 + i * 1.88 + 0.24, FLOOR, top, -BuildingModels.WALL, 0.0, s.plaster)
			var g := HouseModels.Face.new(ANNEX, 2)
			HouseModels._plate(m, g, -g.half, g.half, FLOOR, lerpf(FLOOR, 2.4, up), -BuildingModels.WALL, 0.0, s.plaster)
			if up >= 1.0:
				_slope_fill(m, g, s)
				HouseModels._window(m, g, 0.0, 1.35, 0.6, 0.62, s, true, detail)
		3:
			var f := HouseModels.Face.new(WING, 3)
			HouseModels._plate(m, f, -f.half, f.half + 1.4, BuildingModels.FLOOR_Y, top, -BuildingModels.WALL, 0.0, s.plaster)
			HouseModels._flat(m, f, f.half, f.half + 1.35, BuildingModels.FLOOR_Y, FLOOR, 0.02, HouseModels.STONES[1])
			var g := HouseModels.Face.new(ANNEX, 3)
			HouseModels._plate(m, g, -g.half, g.half, FLOOR, lerpf(FLOOR, 2.4, up), -BuildingModels.WALL, 0.0, s.plaster)
			if up >= 1.0:
				_slope_fill(m, g, s)
				for u: float in [-1.4, 1.2]:
					HouseModels._window(m, f, u, 1.5, 0.6, 0.66, s, false, detail)
			if detail:
				_blocks(m, f, f.half, FLOOR, top, 6)


## Between the level top of the annex and its slanting roof.
static func _slope_fill(m: MeshBuilder, f: HouseModels.Face, s: WorkshopModels.Look) -> void:
	# the hall is at the right as seen from the front, at the left as seen from the back
	var high := f.half if f.u.x > 0.0 else -f.half
	for d: float in [0.0, -BuildingModels.WALL]:
		m.quad(f.at(-high, 2.39, d), f.at(high, 2.39, d), f.at(high, 3.05, d), f.at(high, 3.05, d), f.n if d == 0.0 else -f.n, s.plaster)


## The walls of the hall that belong to a side of the building: the slanting ones to the front and to the back.
static func _hall(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, up: float) -> void:
	var one := MeshBuilder.new()
	var top := lerpf(FLOOR + 0.2, HALL_TOP, up)
	for k: int in [[0], [4], [1, 2, 3], [5, 6, 7]][side]:
		var f := WorkshopModels.Slant.new(k, HALL_R, HALL_R, 0.0, 1.0)
		var h := f.half
		if side == 2 and up >= 1.0:
			_arch(one, f, 0.0, 0.66, h, 2.0, 2.95, s, detail)
			HouseModels._plate(one, f, -h, h, 2.95, top, -BuildingModels.WALL, 0.0, s.plaster)
		else:
			HouseModels._plate(one, f, -h, h, FLOOR, top, -BuildingModels.WALL, 0.0, s.plaster)
		if detail:
			_blocks(one, f, h, 3.0 if side == 2 else FLOOR, top, 20 + k)
			one.beam(f.corner(1.0, FLOOR, -0.03), f.corner(1.0, top, -0.03), 0.2, SAND[3])
		if up < 1.0:
			continue
		HouseModels._plate(one, f, -h - 0.03, h + 0.03, 2.95, 3.07, 0.0, 0.09, SAND[3])
		HouseModels._plate(one, f, -h - 0.03, h + 0.03, top - 0.12, top, 0.0, 0.1, SAND[3])
		# little windows under the roof, with light in the evening
		HouseModels._flat(one, f, -0.2, 0.2, 3.35, 3.92, 0.03, HouseModels.PANE)
		if detail:
			for u: float in [-0.29, 0.2]:
				HouseModels._plate(one, f, u, u + 0.09, 3.3, 3.95, 0.0, 0.07, SAND[3])
			HouseModels._plate(one, f, -0.29, 0.29, 3.92, 4.04, 0.0, 0.07, SAND[3])
			HouseModels._plate(one, f, -0.34, 0.34, 3.22, 3.32, 0.0, 0.12, SAND[3])
			HouseModels._plate(one, f, -0.02, 0.02, 3.32, 3.92, 0.0, 0.05, s.timber)
	m.append(one, Transform3D(Basis.IDENTITY, HALL))


# --- roofs --------------------------------------------------------------------------------------------------

static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var out := 0.27
	var low := MeshBuilder.new()
	var from := HALL.x + 1.2
	var to := WING.end.x + 0.2
	HouseModels._slopes(low, s, WING.size.y * 0.5 + out, WING_TOP - out * PITCH + 0.06, (to - from) * 0.5, 0.0, PITCH, detail, share, HouseModels._dice(33, 5), 0.2)
	m.append(low, GranaryModels._roof_place(Rect2(from, WING.position.y, to - from, WING.size.y), true))
	OilMillModels._gable(m, s, HouseModels.Face.new(WING, 0), WING_TOP, detail)
	# the annex leans on the hall: shingles that run up to the right
	var lean := MeshBuilder.new()
	InnModels._lean_roof(lean, s, -ANNEX.size.y * 0.5 - 0.2, ANNEX.size.y * 0.5 + 0.2, Vector2(-1.15, 3.15), Vector2(1.45, 2.32), detail)
	m.append(lean, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(ANNEX.get_center().x, 0, ANNEX.get_center().y)))
	# eight slopes and the lantern on top of them
	var one := MeshBuilder.new()
	var rng := HouseModels._dice(34, 5)
	var rows := 9 if detail else 4
	var tall := 1.62 / rows
	for i: int in rows:
		if i >= rows * share:
			break
		var away := lerpf(HALL_R + 0.36, 0.62, float(i) / rows)
		var next := lerpf(HALL_R + 0.36, 0.62, (i + 1.0) / rows) - 0.06
		var y := HALL_TOP - 0.08 + i * tall
		for side: int in 8:
			var f := WorkshopModels.Slant.new(side, away, away, 0.0, 1.0)
			var back := WorkshopModels.Slant.new(side, next, next, 0.0, 1.0)
			var tiles := maxi(1, roundi(f.half * 2.0 / 0.45)) if detail else 1
			for k: int in tiles:
				var a := lerpf(-1.0, 1.0, float(k) / tiles)
				var b := lerpf(-1.0, 1.0, (k + 1.0) / tiles)
				var c := HouseModels._shade(s.roof[rng.randi() % s.roof.size()], rng.randf_range(0.95, 1.05)) if detail else s.roof[i % 2]
				one.quad(f.corner(a, y), f.corner(b, y), f.corner(b, y + tall), f.corner(a, y + tall), f.n, HouseModels._shade(c, 0.86))
				one.quad(back.corner(a, y + tall), back.corner(b, y + tall), f.corner(b, y + tall), f.corner(a, y + tall), Vector3.UP, c)
			if i == 0:
				one.quad(Vector3(0, y, 0), f.corner(-1.0, y), f.corner(1.0, y), Vector3(0, y, 0), Vector3.DOWN, HouseModels._shade(s.roof[2], 0.6))
			if detail:
				# ridges
				one.beam(f.corner(1.0, y + tall * 0.6), back.corner(1.0, y + tall * 1.7), 0.13, HouseModels._shade(s.roof[2], 0.95))
	if share >= 1.0:
		var y := HALL_TOP + 1.5
		CoopWork._round(one, Vector3(0, y, 0), 0.66, 0.16, HouseModels.STONES[1])
		CoopWork._round(one, Vector3(0, y + 0.16, 0), 0.4, 0.62, HouseModels.LAMP)
		for k: int in 8:
			var f := WorkshopModels.Slant.new(k, 0.47, 0.47, 0.0, 1.0)
			one.beam(f.corner(1.0, y + 0.1), f.corner(1.0, y + 0.8), 0.09, HouseModels.STONES[2])
		for ring: Array in [[0.62, 0.14], [0.46, 0.14], [0.28, 0.14], [0.12, 0.2]]:
			CoopWork._round(one, Vector3(0, y + 0.78 + (0.62 - float(ring[0])) * 0.8, 0), ring[0], ring[1], HouseModels.STONES[2])
	m.append(one, Transform3D(Basis.IDENTITY, HALL))
	if share < 1.0:
		return
	var c := CHIMNEY
	m.box(Vector3(c.x - 0.3, WING_TOP, c.y - 0.3), Vector3(c.x + 0.3, CHIMNEY_TOP - 0.16, c.y + 0.3), SAND[1])
	m.box(Vector3(c.x - 0.38, CHIMNEY_TOP - 0.18, c.y - 0.38), Vector3(c.x + 0.38, CHIMNEY_TOP, c.y + 0.38), SAND[3], true)
	m.level(Vector2(c.x - 0.2, c.y - 0.2), Vector2(c.x + 0.2, c.y + 0.2), CHIMNEY_TOP + 0.004, HouseModels.HOLE)


## Boards under a low roof at the right, with pegs, ladles and wooden shoes.
static func _shed(m: MeshBuilder, _s: WorkshopModels.Look, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	for z: float in [SHED.position.y + 0.1, SHED.end.y - 0.1]:
		m.box(Vector3(SHED.end.x - 0.2, y, z - 0.08), Vector3(SHED.end.x - 0.04, 1.95, z + 0.08), WorkshopModels.TIMBER)
	if up < 1.0:
		return
	m.box(Vector3(SHED.end.x - 0.2, 1.88, SHED.position.y - 0.1), Vector3(SHED.end.x - 0.04, 2.02, SHED.end.y + 0.1), WorkshopModels.TIMBER)
	var n := 11 if detail else 1
	for i: int in n:
		var z0 := lerpf(SHED.position.y - 0.12, SHED.end.y + 0.12, float(i) / n)
		var z1 := lerpf(SHED.position.y - 0.12, SHED.end.y + 0.12, (i + 1.0) / n) - 0.012
		var c := WorkshopModels._tint(WorkshopModels.WOOD, 0.95 + 0.07 * (i * 5 % 3))
		var a := Vector3(SHED.position.x, 2.6, z0)
		var b := Vector3(SHED.end.x + 0.12, 1.98, z0)
		var d := Vector3(0, 0, z1 - z0)
		m.quad(a, a + d, b + d, b, Vector3(0.36, 0.93, 0), c)
		m.quad(b - Vector3(0, 0.07, 0), b + d - Vector3(0, 0.07, 0), a + d - Vector3(0, 0.07, 0), a - Vector3(0, 0.07, 0), Vector3(-0.36, -0.93, 0), WorkshopModels._tint(c, 0.75))
		m.quad(b, b + d, b + d - Vector3(0, 0.07, 0), b - Vector3(0, 0.07, 0), Vector3.RIGHT, c)
	if not detail:
		return
	var f := HouseModels.Face.new(WING, 0)
	var mid := SHED.get_center().y - WING.get_center().y
	WorkshopModels._boards(m, _cut(f, mid, SHED.size.y * 0.5), y, 2.3, true)
	for i: int in 4:
		var u := -mid - 1.1 + i * 0.7
		HouseModels._plate(m, f, u, u + 0.05, 1.72, 1.78, 0.05, 0.22, WorkshopModels.LIGHT)
		if i % 2:
			HouseModels._plate(m, f, u - 0.14, u + 0.2, 1.1, 1.74, 0.09, 0.14, HouseModels.LINEN)
		else:
			HouseModels._plate(m, f, u, u + 0.05, 1.2, 1.74, 0.1, 0.14, WorkshopModels.LIGHT)
			HouseModels._plate(m, f, u - 0.07, u + 0.12, 1.05, 1.22, 0.07, 0.2, WorkshopModels.WOOD)
	# a rack of wooden shoes, one pair stands beside it
	for h: float in [0.3, 0.62]:
		m.box(Vector3(5.95, y + h - 0.05, -4.6), Vector3(6.35, y + h, -2.5), WorkshopModels.LIGHT, true)
	for z: float in [-4.6, -3.55, -2.55]:
		m.box(Vector3(5.97, y, z), Vector3(6.33, y + 0.62, z + 0.06), WorkshopModels.WOOD)
	for i: int in 9:
		@warning_ignore("integer_division")
		clogs(m, Vector3(6.17, y + (0.3 if i < 5 else 0.62), -4.35 + (i % 5) * 0.42), PI * 0.5)
	clogs(m, Vector3(6.9, y, -2.2), 0.7)


## Part of a wall as a wall of its own.
static func _cut(f: HouseModels.Face, along: float, half: float) -> HouseModels.Face:
	var g := HouseModels.Face.new(Rect2(0, 0, 1, 1), 0)
	g.origin = f.origin + Vector3(0, 0, along)
	g.u = f.u
	g.n = f.n
	g.half = half
	return g


static func clogs(m: MeshBuilder, at: Vector3, turn: float) -> void:
	var one := MeshBuilder.new()
	for x: float in [-0.09, 0.09]:
		one.box(Vector3(x - 0.055, 0, -0.13), Vector3(x + 0.055, 0.07, 0.13), WorkshopModels.PALE)
		one.box(Vector3(x - 0.055, 0.07, 0.0), Vector3(x + 0.055, 0.12, 0.12), WorkshopModels._tint(WorkshopModels.PALE, 1.08))
		one.box(Vector3(x - 0.03, 0.071, -0.11), Vector3(x + 0.03, 0.075, 0.0), HouseModels.HOLE)
	m.append(one, Transform3D(Basis(Vector3.UP, turn), at))


# --- things that stand there ----------------------------------------------------------------------------------

static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	# the channel that carries warm water away, with two boards across it
	for x: float in [CHANNEL.position.x, CHANNEL.end.x - 0.1]:
		m.box(Vector3(x, y, CHANNEL.position.y), Vector3(x + 0.1, y + 0.34, CHANNEL.end.y), WorkshopModels.WOOD)
	m.box(Vector3(CHANNEL.position.x, y, CHANNEL.end.y - 0.08), Vector3(CHANNEL.end.x, y + 0.2, CHANNEL.end.y), WorkshopModels.WOOD)
	m.level(CHANNEL.position + Vector2(0.1, 0), CHANNEL.end - Vector2(0.1, 0.08), y + 0.02, WorkshopModels.WATER)
	for i: int in 2:
		m.box(Vector3(BRIDGE.position.x, y + 0.34, BRIDGE.position.y + i * 0.34), Vector3(BRIDGE.end.x, y + 0.4, BRIDGE.position.y + i * 0.34 + 0.3), WorkshopModels.LIGHT, true)
	# the stove of grey stones with hot ones on top
	var s := STOVE
	m.box(s + Vector3(-0.42, FLOOR, -0.42), s + Vector3(0.42, STOVE_TOP - 0.12, 0.42), GREY[2])
	for side: int in 4 if detail else 0:
		var f := HouseModels.Face.new(Rect2(s.x - 0.42, s.z - 0.42, 0.84, 0.84), side)
		HouseModels._stones(m, f, f.half, FLOOR, STOVE_TOP - 0.1, 0.0, 0.2, HouseModels._dice(50, side))
	for i: int in 9 if detail else 1:
		@warning_ignore("integer_division")
		var at := s + Vector3(-0.24 + 0.24 * (i % 3), STOVE_TOP - 0.12, -0.24 + 0.24 * (i / 3))
		var r := 0.12 if detail else 0.36
		m.box(at - Vector3(r, 0, r), at + Vector3(r, 0.13 + 0.05 * (i * 5 % 3), r), Color("#b4583a", HouseModels.GLOWS) if i % 2 else Color("#8c6a5a", 0.0))
	# the table for towels
	m.box(TABLE + Vector3(-0.75, TABLE_TOP - 0.07, -0.26), TABLE + Vector3(0.75, TABLE_TOP, 0.26), WorkshopModels.LIGHT, true)
	for x: float in [-0.68, 0.58]:
		m.box(TABLE + Vector3(x, FLOOR, -0.22), TABLE + Vector3(x + 0.1, TABLE_TOP - 0.07, 0.22), WorkshopModels.WOOD)
	WorkshopModels._bench(m, BENCH + Vector3(-0.75, FLOOR, -0.18), BENCH + Vector3(0.75, FLOOR + 0.43, 0.18))
	# the lantern at the gate
	var at := Vector3(4.35, y, 5.2)
	m.box(at + Vector3(-0.07, 0, -0.07), at + Vector3(0.07, 2.25, 0.07), WorkshopModels.TIMBER)
	m.box(at + Vector3(-0.07, 2.1, -0.05), at + Vector3(0.6, 2.2, 0.05), WorkshopModels.TIMBER, true)
	if not detail:
		return
	m.beam(at + Vector3(0, 1.75, 0), at + Vector3(0.4, 2.1, 0), 0.07, WorkshopModels.TIMBER)
	m.box(at + Vector3(0.49, 1.95, -0.01), at + Vector3(0.51, 2.1, 0.01), HouseModels.IRON)
	TavernModels._lamp(m, at + Vector3(0.5, 2.02, 0), true)
	towel(m, TABLE + Vector3(-0.5, TABLE_TOP, 0), 0.14, 4)
	towel(m, TABLE + Vector3(0.5, TABLE_TOP, 0.02), 0.14, 2)
	towel(m, BENCH + Vector3(-0.45, FLOOR + 0.43, 0), 0.15, 2)
	clogs(m, BENCH + Vector3(0.3, FLOOR, -0.42), 0.2)
	bucket(m, STOVE + Vector3(-0.1, FLOOR, 0.72), true)


static func bucket(m: MeshBuilder, at: Vector3, full: bool) -> void:
	CowModels._staves(m, at, 0.17, 0.3)
	if full:
		CoopWork._round(m, at + Vector3(0, 0.24, 0), 0.14, 0.02, WorkshopModels.WATER)


## Folded towels, one on top of the other.
static func towel(m: MeshBuilder, at: Vector3, r: float, count: int) -> void:
	for i: int in count:
		var y := i * 0.085
		m.box(at + Vector3(-r * 1.25, y, -r), at + Vector3(r * 1.25, y + 0.08, r), WorkshopModels._tint(HouseModels.LINEN, 1.0 - 0.05 * (i % 2)))
		m.box(at + Vector3(-r * 1.28, y + 0.03, -r * 0.98), at + Vector3(r * 1.28, y + 0.045, r * 1.02), WorkshopModels._tint(HouseModels.LINEN, 0.84))


static func _inside(m: MeshBuilder) -> void:
	var from := m.colors.size()
	# the round tub in the hall, with water from the wall
	var h := HALL
	for k: int in 14:
		var a := k * TAU / 14.0
		var one := MeshBuilder.new()
		one.box(Vector3(-0.27, FLOOR, -0.05), Vector3(0.27, TUB_TOP + 0.02 * (k % 2), 0.05), WorkshopModels._tint(WorkshopModels.LIGHT, 0.94 + 0.08 * (k % 3)))
		one.box(Vector3(-0.28, FLOOR + 0.14, 0.05), Vector3(0.28, FLOOR + 0.2, 0.065), WorkshopModels.IRON)
		m.append(one, Transform3D(Basis(Vector3.UP, a), h + Vector3(sin(a), 0, cos(a)) * TUB_R))
	CoopWork._round(m, h + Vector3(0, TUB_TOP - 0.16, 0), TUB_R - 0.16, 0.02, WorkshopModels.WATER)
	m.box(h + Vector3(-0.16, 2.3, -HALL_R + 0.2), h + Vector3(0.16, 2.55, -HALL_R + 0.55), GREY[1], true)
	m.box(h + Vector3(-0.08, TUB_TOP - 0.15, -HALL_R + 1.42), h + Vector3(0.08, 2.34, -HALL_R + 1.48), Color("#a5e0de", 0.0))
	m.box(h + Vector3(-0.08, 2.3, -HALL_R + 0.55), h + Vector3(0.08, 2.36, -HALL_R + 1.48), Color("#a5e0de", 0.0))
	# tubs, a stove and shelves with towels in the wing
	for p: Vector2 in [Vector2(1.5, -4.7), Vector2(2.55, -3.6), Vector2(3.4, -4.8)]:
		CowModels._staves(m, Vector3(p.x, FLOOR, p.y), 0.5, 0.62)
		CoopWork._round(m, Vector3(p.x, FLOOR + 0.5, p.y), 0.44, 0.02, WorkshopModels.WATER)
	HouseModels._hearth(m, Vector3(CHIMNEY.x, FLOOR, CHIMNEY.y), WING.end.x - 0.2)
	for y: float in [1.3, 1.75, 2.2]:
		m.box(Vector3(0.7, y, WING.position.y + 0.2), Vector3(5.4, y + 0.05, WING.position.y + 0.55), WorkshopModels.LIGHT, true)
		for i: int in 7:
			if (i + roundi(y * 3.0)) % 3:
				towel(m, Vector3(1.05 + i * 0.66, y + 0.05, WING.position.y + 0.38), 0.14, 2 + i % 2)
	WorkshopModels._bench(m, Vector3(ANNEX.position.x + 0.3, FLOOR, ANNEX.position.y + 0.3), Vector3(ANNEX.position.x + 1.7, FLOOR + 0.43, ANNEX.position.y + 0.65))
	WorkshopModels._mark(m, from)
