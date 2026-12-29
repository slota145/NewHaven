class_name IronModels
extends RefCounted
## The iron works after assets/concepts/buildings/iron_works_v01.jpg: a tall furnace of grey stone with iron bands, a ramp up to
## its charging door, a treadwheel under a slate roof that works a big pair of bellows, a hut for the people, and a bed of
## sand with moulds before the mouth. The wheel, the bellows, the barrow, the glowing iron and the bars are drawn by
## CitizensView (IronWork).

const WORKS := &"iron_works"
const PLOTS: Array[Rect2] = [Rect2(-3.9, -5.9, 7.8, 11.8), Rect2(-6.9, -2.95, 3.0, 8.85), Rect2(3.9, -5.9, 3.0, 8.85)]
## The furnace: its middle, and its rings: [from, to, radius].
const FURNACE := Vector2(-0.3, -3.8)
const RINGS: Array[Vector3] = [Vector3(0.25, 0.7, 1.85), Vector3(0.7, 1.5, 1.72), Vector3(1.5, 2.3, 1.6), Vector3(2.3, 3.1, 1.47), Vector3(3.1, 3.85, 1.33), Vector3(3.85, 4.55, 1.19), Vector3(4.55, 5.15, 1.07), Vector3(5.15, 5.45, 1.2)]
const SMOKE := Vector3(-0.3, 5.45, -3.8)
## The mouth from which iron flows, and the trough to the moulds.
const ARCH := Vector3(-0.3, 0.95, -2.0)
const TROUGH := Vector2(-2.0, -0.1)
const BED := Rect2(-2.5, -0.05, 4.4, 2.35)
## Ramp and landing (x is the same for both), how high it is there.
const RAMP := Rect2(1.95, -3.1, 1.35, 4.7)
const DECK := Rect2(1.35, -4.65, 1.95, 1.55)
const UP := 2.25
const WHEEL := Vector3(-5.25, 1.8, -1.2)
const WHEEL_R := 1.5
const WHEEL_WIDE := 1.4
const SHED := Rect2(-6.75, -2.9, 2.95, 3.5)
const SHED_TOP := 3.5
const BELLOWS := Vector3(-3.55, 0.75, -3.75)
const HUT := Rect2(3.75, -5.6, 3.0, 3.4)
const TOP := 2.35
const PITCH := 0.62
const HEAP := Vector3(5.35, 0, 0.75)
const RACK := Vector3(-5.2, 0, 4.2)
const SLATE: Array[Color] = [Color("#5d6872", 0.0), Color("#6a7680", 0.0), Color("#525c66", 0.0), Color("#76828c", 0.0)]
const HOT := Color("#ff9a30", HouseModels.GLOWS)
const HOTTER := Color("#ffc552", HouseModels.GLOWS)
const EMBER := Color("#d8481f", HouseModels.GLOWS)
const COOL := Color("#5a4038", 0.0)
const BAR := Color("#7d858e", 0.0)
const SAND := Color("#b99b6b", 0.0)
const BLACK := Color("#38363a", 0.0)


static func has(def: BuildingDef) -> bool:
	return def.id == WORKS


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.boards = true
	s.plaster = WorkshopModels.WOOD
	s.timber = WorkshopModels.TIMBER
	s.roof = SLATE
	s.shutter = Color("#8a3b2c", 0.0) if which == 0 else Color("#3f5f78", 0.0)


static func chimney_top() -> Vector3:
	return SMOKE


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	for side: int in 4:
		_walls(m, s, side, detail, 1.0)
	furnace(m, detail, 1.0)
	_ramp(m, detail, 1.0)
	_shed(m, detail, 1.0)
	_yard(m, detail)
	_shed_roof(m, s, detail, 1.0)
	_roof(m, s, detail, 1.0)
	if not detail:
		# what turns there is drawn only near by
		m.box(WHEEL + Vector3(-0.6, -1.3, -1.3), WHEEL + Vector3(0.6, 1.2, 1.3), WorkshopModels.LIGHT)


static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	furnace(base, true, 1.0)
	_ramp(base, true, 1.0)
	_shed(base, true, 1.0)
	_yard(base, true)
	_inside(base)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true, 1.0)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_roof(roof, s, true, 1.0)
	_shed_roof(roof, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	_ground(m, b, true)
	if progress < 0.12:
		return
	furnace(m, true, clampf(progress / 0.75, 0.2, 1.0))
	if progress >= 0.3:
		_shed(m, true, clampf((progress - 0.25) / 0.3, 0.3, 1.0))
		for i: int in 4:
			_walls(m, s, i, true, clampf((progress - 0.25) / 0.4, 0.25, 1.0))
	if progress >= 0.45:
		_ramp(m, true, clampf((progress - 0.4) / 0.35, 0.2, 1.0))
		# two poles with a rope: the stones have to get up there
		for side: float in [-1.0, 1.0]:
			m.beam(Vector3(FURNACE.x + side * 2.2, 0.25, FURNACE.y + 0.5), Vector3(FURNACE.x + side * 0.1, 6.1, FURNACE.y), 0.12, WorkshopModels.PALE)
		m.box(Vector3(FURNACE.x - 0.02, 4.9, FURNACE.y - 0.02), Vector3(FURNACE.x + 0.02, 6.0, FURNACE.y + 0.02), HouseModels.ROPE)
	if progress >= 0.7:
		_shed_roof(m, s, true, clampf((progress - 0.6) / 0.35, 0.3, 0.9))
		_roof(m, s, true, clampf((progress - 0.6) / 0.35, 0.3, 0.9))


## The floor under somebody's feet: up the ramp, on the landing and in the wheel.
static func floor_at(at: Vector2) -> float:
	var y := BuildingModels.FLOOR_Y
	if RAMP.has_point(at):
		return lerpf(UP, y, (at.y - RAMP.position.y) / RAMP.size.y)
	if DECK.grow(0.05).has_point(at):
		return UP
	if absf(at.x - WHEEL.x) < WHEEL_WIDE * 0.5 and absf(at.y - WHEEL.z) < 0.5:
		return WHEEL.y - WHEEL_R + 0.1
	return y


# --- pieces ---------------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for i: int in 3:
		AnnexModels.plot_ground(m, PLOTS[i], b, y, [-1, 0, 1][i], detail)
	if not detail:
		return
	var rng := HouseModels._dice(71, 3)
	for g: Rect2 in [Rect2(-6.8, 5.2, 4.5, 0.65), Rect2(-6.8, 1.2, 0.8, 1.6), Rect2(2.9, 3.4, 0.95, 2.4), Rect2(-3.8, -5.85, 1.9, 0.9), Rect2(1.4, -5.85, 2.2, 0.9), Rect2(6.2, -2.0, 0.65, 1.7)]:
		m.level(g.position, g.end, y + 0.006, WorkshopModels._tint(WorkshopModels.GRASS, rng.randf_range(0.9, 1.04)))
	for i: int in 24:
		var at := Vector2(rng.randf_range(-3.6, 3.4), rng.randf_range(-1.7, 3.6))
		m.level(at, at + Vector2(rng.randf_range(0.2, 0.5), rng.randf_range(0.15, 0.4)), y + 0.009 + 0.001 * (i % 4), WorkshopModels._tint(HouseModels.EARTH if i % 3 else BLACK, rng.randf_range(0.65, 0.85)))


## Up to a share of its height.
static func furnace(m: MeshBuilder, detail: bool, up: float) -> void:
	var at := Vector3(FURNACE.x, 0, FURNACE.y)
	var n := ceili(RINGS.size() * up)
	if not detail:
		for r: Vector3 in [Vector3(0.25, 1.5, 1.75), Vector3(1.5, 3.1, 1.52), Vector3(3.1, 5.45, 1.2)]:
			m.box(at + Vector3(-r.z * 0.93, r.x, -r.z * 0.93), at + Vector3(r.z * 0.93, r.y, r.z * 0.93), HouseModels.STONES[1])
	for i: int in n if detail else 0:
		var r := RINGS[i]
		BreweryModels._ring(m, at, r.x, r.y, r.z, HouseModels.STONES[[1, 0, 3, 1, 0, 3, 1, 0][i]])
		if i in [2, 4, 6]:
			BreweryModels._ring(m, at, r.y - 0.07, r.y + 0.09, r.z + 0.045, HouseModels.IRON)
		# single stones stand out a little
		for k: int in 8:
			if (k * 5 + i * 3) % 4 == 0 or i == 7:
				continue
			var one := MeshBuilder.new()
			var wide := r.z * tan(PI / 8.0)
			var u := -wide * 0.8 + 0.22 * ((k * 3 + i) % 4) * wide
			var h := lerpf(r.x + 0.08, r.y - 0.4, ((k + i) % 3) * 0.5)
			one.box(Vector3(u, h, r.z - 0.02), Vector3(u + wide * 0.75, h + 0.27, r.z + 0.04), HouseModels.STONES[(k + i) % 4])
			m.append(one, Transform3D(Basis(Vector3.UP, k * PI / 4.0), at))
	if up < 1.0:
		return
	m.level(FURNACE - Vector2(0.7, 0.7), FURNACE + Vector2(0.7, 0.7), RINGS[7].y + 0.008, HouseModels.HOLE)
	m.level(FURNACE - Vector2(0.4, 0.4), FURNACE + Vector2(0.4, 0.4), RINGS[7].y + 0.014, EMBER)
	# the mouth in front: an arch, dark inside
	var y := BuildingModels.FLOOR_Y
	var f := HouseModels.Face.new(Rect2(FURNACE.x - 1.0, FURNACE.y - 1.0, 2.0, 2.78), 2)
	HouseModels._plate(m, f, -0.62, 0.62, y, 1.35, -0.1, 0.06, HouseModels.HOLE)
	HouseModels._plate(m, f, -0.42, 0.42, 1.3, 1.62, -0.1, 0.06, HouseModels.HOLE)
	for stone: Array in [[-0.9, -0.6, 0.25, 0.8], [0.6, 0.9, 0.25, 0.8], [-0.86, -0.6, 0.82, 1.35], [0.6, 0.86, 0.82, 1.35], [-0.72, -0.4, 1.36, 1.72], [0.4, 0.72, 1.36, 1.72], [-0.38, 0.38, 1.6, 1.92]] if detail else []:
		HouseModels._plate(m, f, stone[0], stone[1], stone[2], stone[3], -0.15, 0.16, HouseModels.STONES[3] if (stone[2] as float) > 1.5 else HouseModels.STONES[1])
	# the door above the landing
	var g := HouseModels.Face.new(Rect2(FURNACE.x - 1.0, FURNACE.y - 1.0, 2.47, 2.0), 1)
	HouseModels._plate(m, g, -0.5, 0.5, UP + 0.15, UP + 1.1, -0.3, 0.03, HouseModels.IRON)
	HouseModels._plate(m, g, -0.36, 0.36, UP + 0.28, UP + 0.95, -0.3, 0.05, EMBER)


static func _ramp(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := RAMP
	var n := 15 if detail else 4
	for i: int in n:
		if i > n * up:
			break
		var z1 := r.end.y - r.size.y * i / n
		var z0 := r.end.y - r.size.y * (i + 1) / n
		var h0 := lerpf(y, UP, float(i) / n)
		var h1 := lerpf(y, UP, (i + 1.0) / n)
		var c := WorkshopModels._tint(WorkshopModels.LIGHT, 0.95 + 0.07 * (i % 3))
		m.quad(Vector3(r.position.x, h0, z1), Vector3(r.end.x, h0, z1), Vector3(r.end.x, h1, z0), Vector3(r.position.x, h1, z0), Vector3(0, 0.9, 0.43).normalized(), c)
		if detail:
			# a lath across, for the feet
			m.box(Vector3(r.position.x + 0.1, h0, z1 - 0.05), Vector3(r.end.x - 0.1, h0 + 0.035, z1 + 0.02), WorkshopModels._tint(WorkshopModels.WOOD, 1.1))
		for x: float in [r.position.x, r.end.x]:
			m.box(Vector3(x - 0.05, maxf(h0 - 0.22, y), z0), Vector3(x + 0.05, h1 - 0.0, z1), WorkshopModels.WOOD, true)
	for k: int in 4 if detail else 2:
		var t := (k + 1.0) / 4.4 if detail else (k + 1.0) / 2.2
		if t > up:
			break
		var z := r.end.y - r.size.y * t
		var h := lerpf(y, UP, t)
		for x: float in [r.position.x + 0.03, r.end.x - 0.03]:
			m.box(Vector3(x - 0.09, y, z - 0.09), Vector3(x + 0.09, h - 0.05, z + 0.09), WorkshopModels.WOOD)
		if detail and k > 1:
			m.beam(Vector3(r.position.x, y + 0.1, z), Vector3(r.end.x, h - 0.2, z), 0.09, WorkshopModels.WOOD)
	if up < 1.0:
		return
	# the landing, and a rail on its outer side
	m.box(Vector3(DECK.position.x, UP - 0.12, DECK.position.y), Vector3(DECK.end.x, UP, DECK.end.y), WorkshopModels.LIGHT, true)
	for x: float in [DECK.position.x + 0.45, DECK.end.x - 0.1]:
		for z: float in [DECK.position.y + 0.1, DECK.end.y - 0.1]:
			m.box(Vector3(x - 0.1, y, z - 0.1), Vector3(x + 0.1, UP - 0.1, z + 0.1), WorkshopModels.WOOD)
	if not detail:
		return
	for k: int in 6:
		m.box(Vector3(DECK.position.x + 0.33 * k, UP + 0.001, DECK.position.y), Vector3(DECK.position.x + 0.33 * k + 0.02, UP + 0.004, DECK.end.y), WorkshopModels.WOOD)
	for z: float in [DECK.position.y + 0.05, DECK.end.y - 0.05]:
		m.box(Vector3(DECK.end.x - 0.1, UP, z - 0.05), Vector3(DECK.end.x, UP + 0.95, z + 0.05), WorkshopModels.WOOD)
	m.box(Vector3(DECK.end.x - 0.08, UP + 0.85, DECK.position.y), Vector3(DECK.end.x - 0.02, UP + 0.95, DECK.end.y), WorkshopModels.LIGHT, true)
	m.box(Vector3(DECK.end.x - 0.08, UP + 0.4, DECK.position.y), Vector3(DECK.end.x - 0.02, UP + 0.48, DECK.end.y), WorkshopModels.LIGHT, true)
	m.beam(Vector3(r.end.x, UP + 0.9, r.position.y), Vector3(r.end.x, y + 0.9, r.end.y - 0.2), 0.08, WorkshopModels.LIGHT)
	m.box(Vector3(r.end.x - 0.05, y, r.end.y - 0.25), Vector3(r.end.x + 0.05, y + 0.95, r.end.y - 0.15), WorkshopModels.WOOD)


static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var f := HouseModels.Face.new(HUT, side)
	var top := lerpf(y + 0.3, TOP, up)
	var a := f.at(-f.half, y, -BuildingModels.WALL)
	var b := f.at(f.half, top, 0.0)
	m.box(a.min(b), a.max(b), WorkshopModels._tint(WorkshopModels.WOOD, 0.95))
	WorkshopModels._boards(m, f, y, top, detail, WorkshopModels.WOOD)
	if detail:
		HouseModels._stones(m, f, f.half, y, WorkshopModels.BASE, 0.1, 0.2, HouseModels._dice(side, 19))
	if up < 1.0:
		return
	if side == 2:
		HouseModels._plate(m, f, -0.95, 0.1, y, 1.95, 0.0, 0.12, s.timber)
		HouseModels._plate(m, f, -0.85, 0.0, y + 0.02, 1.85, 0.0, 0.14, WorkshopModels.LIGHT)
		if detail:
			for h: float in [0.7, 1.45]:
				HouseModels._plate(m, f, -0.83, -0.2, h, h + 0.07, 0.0, 0.16, HouseModels.IRON)
		HouseModels._window(m, f, 0.75, 1.05, 0.5, 0.55, s, false, detail)
	elif side == 0:
		HouseModels._window(m, f, 0.0, 1.05, 0.55, 0.55, s, false, detail)


static func _inside(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	WorkshopModels._bench(m, Vector3(4.1, y, -5.3), Vector3(5.6, y + 0.75, -4.7))
	WorkshopModels._basket(m, Vector3(4.5, y + 0.75, -5.0), 0.2, WorkshopModels.CRUST)
	WorkshopModels._barrel(m, Vector3(6.2, y, -5.05), 0.28, 0.8)
	WorkshopModels._stump(m, Vector3(5.0, y, -4.2), 0.2, 0.42)
	WorkshopModels._stump(m, Vector3(5.7, y, -4.3), 0.2, 0.42)


## Posts around the wheel and the blocks its axle lies on.
static func _shed(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := SHED
	for x: float in [r.position.x + 0.1, r.end.x - 0.1]:
		for z: float in [r.position.y + 0.1, r.end.y - 0.1]:
			m.box(Vector3(x - 0.11, y, z - 0.11), Vector3(x + 0.11, lerpf(y, SHED_TOP, up), z + 0.11), WorkshopModels.WOOD)
			if detail and up >= 1.0:
				var d := 1.0 if z < r.get_center().y else -1.0
				m.beam(Vector3(x, SHED_TOP - 0.7, z), Vector3(x, SHED_TOP - 0.08, z + d * 0.6), 0.1, WorkshopModels.LIGHT)
	if up < 1.0:
		return
	for x: float in [r.position.x + 0.1, r.end.x - 0.1]:
		m.box(Vector3(x - 0.1, SHED_TOP - 0.18, r.position.y - 0.1), Vector3(x + 0.1, SHED_TOP, r.end.y + 0.1), WorkshopModels.LIGHT, true)
		# trestles for the axle
		for d: float in [-1.0, 1.0]:
			m.beam(Vector3(x, y, WHEEL.z + d * 0.55), Vector3(x, WHEEL.y - 0.1, WHEEL.z + d * 0.07), 0.13, WorkshopModels.WOOD)
	for z: float in [r.position.y + 0.1, r.end.y - 0.1]:
		m.box(Vector3(r.position.x - 0.1, SHED_TOP - 0.17, z - 0.09), Vector3(r.end.x + 0.1, SHED_TOP - 0.01, z + 0.09), WorkshopModels.LIGHT, true)


static func _shed_roof(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	var half := SHED.size.x * 0.5 + 0.25
	HouseModels._slopes(one, s, half, SHED_TOP - 0.05, SHED.size.y * 0.5 + 0.25, 0.0, 0.55, detail, share, HouseModels._dice(9, 5), 0.24)
	m.append(one, GranaryModels._roof_place(SHED, false))
	for side: int in [2, 3]:
		_gable(m, SHED, side, SHED_TOP, 0.55, detail)


static func _roof(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	var out := 0.26
	HouseModels._slopes(one, s, HUT.size.x * 0.5 + out, TOP - out * PITCH + 0.06, HUT.size.y * 0.5 + 0.25, 0.0, PITCH, detail, share, HouseModels._dice(8, 5), 0.2)
	m.append(one, GranaryModels._roof_place(HUT, false))
	for side: int in [2, 3]:
		_gable(m, HUT, side, TOP, PITCH, detail)


static func _gable(m: MeshBuilder, r: Rect2, side: int, top: float, pitch: float, detail: bool) -> void:
	var f := HouseModels.Face.new(r, side)
	var n := 5 if detail else 2
	for i: int in n:
		var high := f.half * pitch * (i + 1.0) / n
		var wide := f.half * (1.0 - float(i) / n)
		HouseModels._plate(m, f, -wide, wide, top + high - f.half * pitch / n, top + high, -0.12, 0.03, WorkshopModels._tint(WorkshopModels.WOOD, 0.95 + 0.08 * (i % 2)))


static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	# the bed of sand in its frame
	m.level(BED.position, BED.end, y + 0.1, SAND)
	for z: float in [BED.position.y, BED.end.y]:
		m.box(Vector3(BED.position.x - 0.08, y, z - 0.07), Vector3(BED.end.x + 0.08, y + 0.17, z + 0.07), WorkshopModels.WOOD)
	for x: float in [BED.position.x, BED.end.x]:
		m.box(Vector3(x - 0.07, y, BED.position.y), Vector3(x + 0.07, y + 0.16, BED.end.y), WorkshopModels.WOOD)
	# the trough on two stones
	for s: float in [-1.0, 1.0]:
		m.beam(Vector3(ARCH.x + s * 0.17, 0.72, TROUGH.x - 0.1), Vector3(ARCH.x + s * 0.17, 0.55, TROUGH.y + 0.25), 0.1, HouseModels.STONES[2])
	m.beam(Vector3(ARCH.x, 0.6, TROUGH.x - 0.1), Vector3(ARCH.x, 0.43, TROUGH.y + 0.25), 0.28, HouseModels.STONES[0])
	m.box(Vector3(ARCH.x - 0.25, y, -1.0), Vector3(ARCH.x + 0.25, 0.5, -0.75), HouseModels.STONES[1])
	# a sleeper under the bars
	for s: float in [-0.5, 0.5]:
		m.box(Vector3(RACK.x - 1.1, y, RACK.z + s - 0.09), Vector3(RACK.x + 1.1, y + 0.14, RACK.z + s + 0.09), WorkshopModels.WOOD)
	# the fixed half of the bellows on its legs, its nose in the furnace
	var w := BELLOWS
	m.box(w + Vector3(-0.75, -0.06, -0.62), w + Vector3(0.75, 0.04, 0.62), WorkshopModels.LIGHT, true)
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.45, 0.45]:
			m.box(Vector3(w.x + x - 0.07, y, w.z + z - 0.07), Vector3(w.x + x + 0.07, w.y - 0.05, w.z + z + 0.07), WorkshopModels.WOOD)
	m.beam(w + Vector3(0.7, 0.08, 0), Vector3(FURNACE.x - 1.6, w.y - 0.05, w.z), 0.2, HouseModels.IRON)
	if not detail:
		return
	for i: int in 8:
		mould(m, i)
	# lime by the ore, slag by the furnace, buckets of water in case of toast
	WorkshopModels._heap(m, Vector3(4.6, y, 2.35), 0.5, 0.4, Color("#d8d2c2", 0.0))
	WorkshopModels._heap(m, Vector3(-2.6, y, -5.2), 0.5, 0.45, BLACK)
	for x: float in [2.35, 2.75]:
		CoopWork._round(m, Vector3(x, y, 2.55), 0.15, 0.27, WorkshopModels.LIGHT)
		CoopWork._round(m, Vector3(x, y + 0.27, 2.55), 0.12, 0.004, WorkshopModels.WATER)
	WorkshopModels._stump(m, Vector3(1.35, y, -1.25), 0.24, 0.4)
	WorkshopModels._basket(m, Vector3(1.1, y, -0.65), 0.2, WorkshopModels.CRUST)
	WorkshopModels._barrel(m, Vector3(6.3, y, -1.75), 0.28, 0.75)
	# tongs and a long hook lean at the ramp
	m.beam(Vector3(1.75, y, 0.9), Vector3(1.95, 1.3, 0.75), 0.045, HouseModels.IRON)
	m.beam(Vector3(1.75, y, 0.6), Vector3(1.95, 1.5, 0.45), 0.045, HouseModels.IRON)


## Moulds in two rows: the hollow in the sand.
static func mould_at(i: int) -> Vector3:
	@warning_ignore("integer_division")
	return Vector3(BED.position.x + 0.65 + 1.03 * (i % 4), BuildingModels.FLOOR_Y + 0.1, BED.position.y + 0.65 + 1.05 * (i / 4))


static func mould(m: MeshBuilder, i: int) -> void:
	var at := mould_at(i)
	m.level(Vector2(at.x - 0.2, at.z - 0.4), Vector2(at.x + 0.2, at.z + 0.4), at.y + 0.004, WorkshopModels._tint(SAND, 0.55))
	for s: float in [-1.0, 1.0]:
		m.box(at + Vector3(minf(s * 0.2, s * 0.27), 0, -0.46), at + Vector3(maxf(s * 0.2, s * 0.27), 0.07, 0.46), WorkshopModels._tint(SAND, 1.06))
