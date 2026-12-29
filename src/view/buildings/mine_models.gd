class_name MineModels
extends RefCounted
## The ore mine after assets/concepts/buildings/mine_forge_v01.jpg: an outcrop of grey rock with veins of ore and a timbered
## mouth, rails out of it for one cart, a shaft with a winch under a small roof, and a lean-to for tools. The cart, the bucket
## and the ore itself are drawn by CitizensView (MineWork).

const MINE := &"ore_mine"
## The ground in pieces, and which edges of each are really edges.
const PLOTS: Array[Rect2] = [Rect2(-4.4, -5.4, 7.8, 10.8), Rect2(-6.4, -3.4, 2.0, 8.8), Rect2(3.4, -5.4, 3.0, 7.8)]
## The outcrop: edges of its columns and rows, and how high each column is.
const COLUMNS: Array[float] = [-6.1, -4.4, -3.4, -2.35, -0.65, 0.5, 1.75, 3.0]
const ROWS: Array[float] = [-5.3, -4.3, -3.25, -2.2, -1.2]
const HEIGHTS: Array[Array] = [[0.0, 2.7, 3.5, 4.3, 4.6, 4.0, 3.1, 2.1], [0.0, 2.4, 3.6, 4.2, 4.7, 4.3, 2.9, 1.9], [1.3, 2.1, 3.0, 3.7, 4.0, 3.5, 2.6, 1.5], [0.7, 1.5, 2.3, 3.0, 3.2, 2.75, 2.2, 1.0]]
const TOP := 4.7
## The mouth: the middle and half the width of it, and its height.
const MOUTH := -1.5
const HALF := 0.85
const HIGH := 2.2
const FRONT := -1.2
const RAILS := Vector2(-4.2, 3.2)
const GAUGE := 0.33
## The shaft: its middle and the height of the drum.
const SHAFT := Vector3(4.2, 1.1, -0.6)
const RIM := 0.68
const SHED := Rect2(3.7, -5.2, 2.5, 1.9)
const HEAP := Vector3(-3.35, 0, 2.3)
const ROCK: Array[Color] = [Color("#8d8983", 0.0), Color("#9a968f", 0.0), Color("#7f7b75", 0.0), Color("#a5a199", 0.0)]
const ORE: Array[Color] = [Color("#b0582a", 0.0), Color("#c8743a", 0.0), Color("#8f4524", 0.0)]
const DARK := Color("#4d4643", 0.0)
const MOSS := Color("#7b9446", 0.0)


static func has(def: BuildingDef) -> bool:
	return def.id == MINE


static func look(s: WorkshopModels.Look, _which: int) -> void:
	s.boards = true
	s.timber = WorkshopModels.TIMBER
	s.roof = [Color("#8a6238", 0.0), Color("#9a7044", 0.0), Color("#7a5530", 0.0), Color("#a57c50", 0.0)]


static func chimney_top() -> Vector3:
	return Vector3(MOUTH, TOP, -3.8)


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	rock(m, detail, 1.0)
	_mouth(m, detail)
	_rails(m, detail, 1.0)
	_shaft(m, detail, 1.0)
	_shed(m, s, detail, 1.0)
	_yard(m, detail)


## No walls: the work is always to be seen.
static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	finished(base, s, b, true)
	var walls: Array[ArrayMesh] = []
	return {"base": base.build(), "walls": walls, "roof": MeshBuilder.new().build()}


## The outcrop is uncovered bit by bit, then propped up.
static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	_ground(m, b, true)
	rock(m, true, clampf(0.12 + progress * 1.5, 0.15, 1.0))
	if progress < 0.12:
		return
	if progress >= 0.5:
		_mouth(m, true)
	_shaft(m, true, clampf((progress - 0.1) / 0.7, 0.2, 0.95))
	if progress >= 0.6:
		_rails(m, true, (progress - 0.5) * 2.0)
		_shed(m, s, true, clampf((progress - 0.5) / 0.4, 0.3, 1.0))
	# earth that was dug out
	WorkshopModels._heap(m, HEAP + Vector3(0, BuildingModels.FLOOR_Y, 0), 1.0, 0.7, WorkshopModels._tint(HouseModels.EARTH, 0.85))


# --- pieces ---------------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for i: int in 3:
		AnnexModels.plot_ground(m, PLOTS[i], b, y, [-1, 0, 1][i], detail)
	if not detail:
		return
	var rng := HouseModels._dice(61, 3)
	for g: Rect2 in [Rect2(-6.3, 3.6, 1.6, 1.7), Rect2(-4.4, 4.7, 2.0, 0.6), Rect2(1.9, 3.4, 1.4, 1.9), Rect2(5.4, 1.4, 0.95, 0.9), Rect2(-6.3, -3.3, 1.6, 1.0), Rect2(3.1, -5.35, 0.5, 2.2)]:
		m.level(g.position, g.end, y + 0.006, WorkshopModels._tint(WorkshopModels.GRASS, rng.randf_range(0.9, 1.04)))
	# gravel and rusty dust where the cart runs and is emptied
	for i: int in 26:
		var at := Vector2(rng.randf_range(-3.9, 2.4), rng.randf_range(-0.9, 3.3))
		m.level(at, at + Vector2(rng.randf_range(0.15, 0.45), rng.randf_range(0.12, 0.35)), y + 0.009 + 0.001 * (i % 4), WorkshopModels._tint(ORE[2] if i % 4 == 0 else ROCK[i % 4], rng.randf_range(0.8, 1.0)))


## up: how much of it can be seen already.
static func rock(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var rng := HouseModels._dice(17, 44)
	if not detail:
		# whole blocks from far away
		m.box(Vector3(-3.4, y, -5.3), Vector3(0.5, 4.3 * up, -2.2), ROCK[0])
		m.box(Vector3(-4.4, y, -5.2), Vector3(-3.3, 2.6 * up, -1.3), ROCK[2])
		m.box(Vector3(0.5, y, -5.2), Vector3(1.75, 2.9 * up, -1.2), ROCK[1])
		m.box(Vector3(1.75, y, -5.1), Vector3(3.0, 1.8 * up, -1.4), ROCK[2])
		m.box(Vector3(-3.4, HIGH, -2.2), Vector3(0.5, maxf(3.0 * up, HIGH + 0.1), -1.2), ROCK[3])
		m.box(Vector3(-6.1, y, -3.2), Vector3(-4.4, 1.2 * up, -1.4), ROCK[1])
		m.box(Vector3(-3.0, TOP - 0.8, -4.8), Vector3(0.2, TOP * up, -3.2), ROCK[1])
		return
	for row: int in 4:
		for i: int in 7:
			var high: float = float(HEIGHTS[row][i + 1 if i > 0 else 0]) * up
			if high < y + 0.1:
				continue
			var x0 := COLUMNS[i]
			var x1 := COLUMNS[i + 1]
			var z1 := ROWS[row + 1] + (rng.randf_range(-0.16, 0.06) if row == 3 and i != 3 else 0.0)
			var from := y
			if i == 3 and row >= 2:
				from = HIGH  # the way in
				if high <= HIGH:
					continue
			var c := WorkshopModels._tint(ROCK[(row * 3 + i * 5) % 4], rng.randf_range(0.94, 1.05))
			m.box(Vector3(x0, from, ROWS[row]), Vector3(x1, high, z1), c, i == 3)
			# a smaller stone on top, and moss
			if high > 1.2 and rng.randf() < 0.75:
				var w := rng.randf_range(0.35, 0.7) * (x1 - x0)
				var x := rng.randf_range(x0, x1 - w)
				var z := rng.randf_range(ROWS[row], z1 - 0.6)
				m.box(Vector3(x, high, z), Vector3(x + w, high + rng.randf_range(0.12, 0.35) * up, z + 0.6), ROCK[(row + i) % 4])
			if up >= 1.0 and rng.randf() < 0.6:
				var x := rng.randf_range(x0, x0 + 0.3)
				m.level(Vector2(x, ROWS[row] + 0.1), Vector2(x + 0.65, z1 - 0.15), high + 0.008, WorkshopModels._tint(MOSS, rng.randf_range(0.9, 1.1)))
	if up < 0.6:
		return
	# ledges at the back and the sides, so it is a rock from there as well
	for i: int in 7:
		var high: float = float(HEIGHTS[0][i + 1 if i > 0 else 0])
		for k: int in 3 if high > 0.0 else 0:
			var x := lerpf(COLUMNS[i], COLUMNS[i + 1] - 0.5, rng.randf())
			var h := high * lerpf(0.2, 0.75, k / 2.0) * rng.randf_range(0.85, 1.05)
			m.box(Vector3(x, y if k == 0 else h - 0.6, ROWS[0] - rng.randf_range(0.03, 0.07)), Vector3(x + rng.randf_range(0.45, 0.9), h, ROWS[0] + 0.1), ROCK[(i + k) % 4], k > 0)
	for k: int in 6:
		var h := rng.randf_range(0.6, 1.4) + 0.12 * k
		var z := -5.0 + 0.55 * k
		m.box(Vector3(2.8, y, z), Vector3(3.0 + rng.randf_range(0.08, 0.28), h, z + 0.5), ROCK[(k * 3) % 4])
	# veins of ore run slanting through the front
	for v: Array in [[1, 0.35, 0.45], [2, 0.5, 0.6], [4, 0.75, 0.6], [5, 0.45, 0.55], [6, 0.35, 0.3], [0, 0.35, 0.2]]:
		var i: int = v[0]
		var wide := COLUMNS[i + 1] - COLUMNS[i]
		for k: int in 5:
			var u := COLUMNS[i] + wide * (0.08 + 0.17 * k)
			var h := float(v[1]) + float(v[2]) * k * 0.55 + rng.randf_range(-0.08, 0.08)
			if h > float(HEIGHTS[3][i + 1 if i > 0 else 0]) * up - 0.2:
				continue
			var size := rng.randf_range(0.14, 0.26)
			m.box(Vector3(u, h, FRONT - 0.2), Vector3(u + size, h + size * 0.75, FRONT + rng.randf_range(0.07, 0.13)), ORE[k % 3] if k % 3 else DARK, true)


## Darkness, thick props and a beam with a lantern.
static func _mouth(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var back := ROWS[2] + 0.02
	m.quad(Vector3(MOUTH - HALF, y, back), Vector3(MOUTH + HALF, y, back), Vector3(MOUTH + HALF, HIGH, back), Vector3(MOUTH - HALF, HIGH, back), Vector3.BACK, HouseModels.HOLE)
	for s: float in [-1.0, 1.0]:
		var x := MOUTH + s * HALF
		m.box(Vector3(minf(x, x - s * 0.02), y, back), Vector3(maxf(x, x - s * 0.02), HIGH, FRONT - 0.3), WorkshopModels._tint(HouseModels.HOLE, 1.6))
	m.level(Vector2(MOUTH - HALF, back), Vector2(MOUTH + HALF, FRONT - 0.5), y + 0.005, WorkshopModels._tint(HouseModels.HOLE, 1.5))
	for z: float in [FRONT + 0.02, FRONT - 0.95] if detail else [FRONT + 0.02] as Array[float]:
		for s: float in [-1.0, 1.0]:
			m.beam(Vector3(MOUTH + s * (HALF + 0.06), y, z), Vector3(MOUTH + s * (HALF - 0.12), HIGH, z), 0.28, WorkshopModels.WOOD)
		m.box(Vector3(MOUTH - HALF - 0.4, HIGH - 0.1, z - 0.16), Vector3(MOUTH + HALF + 0.4, HIGH + 0.2, z + 0.16), WorkshopModels.LIGHT, true)
	if not detail:
		return
	for s: float in [-1.0, 1.0]:
		m.beam(Vector3(MOUTH + s * (HALF + 0.35), y, FRONT + 0.3), Vector3(MOUTH + s * (HALF + 0.12), HIGH - 0.2, FRONT + 0.12), 0.16, WorkshopModels.LIGHT)
		m.box(Vector3(MOUTH + s * (HALF + 0.2) - 0.06, HIGH - 0.02, FRONT + 0.17), Vector3(MOUTH + s * (HALF + 0.2) + 0.06, HIGH + 0.1, FRONT + 0.21), HouseModels.IRON)
	# crossed hammers over the mouth
	for s: float in [-1.0, 1.0]:
		m.beam(Vector3(MOUTH - s * 0.32, HIGH + 0.25, FRONT + 0.12), Vector3(MOUTH + s * 0.28, HIGH + 0.75, FRONT + 0.12), 0.06, WorkshopModels.PALE)
		m.beam(Vector3(MOUTH + s * 0.17, HIGH + 0.82, FRONT + 0.13), Vector3(MOUTH + s * 0.4, HIGH + 0.62, FRONT + 0.13), 0.12, WorkshopModels.STEEL)
	# a lantern under the beam
	var l := Vector3(MOUTH - 0.45, HIGH - 0.42, FRONT + 0.26)
	m.box(l + Vector3(-0.015, 0.26, -0.015), l + Vector3(0.015, 0.45, 0.015), HouseModels.IRON)
	m.box(l + Vector3(-0.09, 0.0, -0.09), l + Vector3(0.09, 0.05, 0.09), HouseModels.IRON, true)
	m.box(l + Vector3(-0.065, 0.05, -0.065), l + Vector3(0.065, 0.2, 0.065), HouseModels.LAMP)
	m.box(l + Vector3(-0.09, 0.2, -0.09), l + Vector3(0.09, 0.26, 0.09), HouseModels.IRON, true)


static func _rails(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var to := lerpf(RAILS.x, RAILS.y, clampf(up, 0.1, 1.0))
	var from := ROWS[2] + 0.05
	if detail:
		for i: int in 14:
			var z := from + 0.2 + i * 0.46
			if z < to:
				m.box(Vector3(MOUTH - 0.55, y, z - 0.07), Vector3(MOUTH + 0.55, y + 0.05, z + 0.07), WorkshopModels._tint(WorkshopModels.WOOD, 0.9 + 0.08 * (i % 3)))
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(MOUTH + s * GAUGE - 0.035, y + 0.04, from), Vector3(MOUTH + s * GAUGE + 0.035, y + 0.11, maxf(to, from + 0.2)), WorkshopModels._tint(WorkshopModels.STEEL, 0.75))
	if up >= 1.0:
		# a buffer, so the cart does not go to the sea by itself
		m.box(Vector3(MOUTH - 0.6, y, RAILS.y), Vector3(MOUTH + 0.6, y + 0.45, RAILS.y + 0.2), WorkshopModels.WOOD)


## The rim of the shaft, the frame of the winch and its roof.
static func _shaft(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var c := SHAFT
	m.level(Vector2(c.x - RIM, c.z - RIM), Vector2(c.x + RIM, c.z + RIM), y + 0.02, HouseModels.HOLE)
	for i: int in 3 if detail else 1:
		var y0 := y + i * 0.17 if detail else y
		var y1 := y0 + (0.15 if detail else 0.5)
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(c.x - RIM - 0.14 * (1 + i % 2), y0, c.z + s * RIM - 0.08), Vector3(c.x + RIM + 0.14 * (1 + i % 2), y1, c.z + s * RIM + 0.08), WorkshopModels._tint(WorkshopModels.LIGHT, 0.92 + 0.08 * i))
			m.box(Vector3(c.x + s * RIM - 0.08, y0 + 0.01, c.z - RIM - 0.1), Vector3(c.x + s * RIM + 0.08, y1 + 0.01, c.z + RIM + 0.1), WorkshopModels._tint(WorkshopModels.LIGHT, 0.86 + 0.08 * i))
	var top := lerpf(y + 0.6, 2.55, up)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(c.x + s * RIM - 0.08, y, c.z - 0.09), Vector3(c.x + s * RIM + 0.08, top, c.z + 0.09), WorkshopModels.WOOD)
		if detail and up > 0.5:
			for d: float in [-1.0, 1.0]:
				m.beam(Vector3(c.x + s * RIM, y + 0.45, c.z + d * 0.62), Vector3(c.x + s * RIM, 1.5, c.z + d * 0.06), 0.09, WorkshopModels.WOOD)
	if up < 0.7:
		return
	# a little roof of boards, its ridge along the drum
	var rows := 4 if detail else 1
	for s: float in [-1.0, 1.0]:
		for i: int in rows:
			var from := float(i) / rows
			var to := (i + 1.0) / rows
			var a := Vector3(0, lerpf(3.05, 2.45, from), s * lerpf(0.0, 0.95, from))
			var b := Vector3(0, lerpf(3.05, 2.45, to), s * lerpf(0.0, 0.95, to))
			m.box(Vector3(c.x - 1.05, minf(a.y, b.y) - 0.02, c.z + minf(a.z, b.z) - 0.03), Vector3(c.x + 1.05 - 0.05 * (i % 2), maxf(a.y, b.y) - (0.03 if detail else 0.25), c.z + maxf(a.z, b.z) + 0.03), WorkshopModels._tint(WorkshopModels.PLANK, 0.72 + 0.07 * ((i + (1 if s > 0 else 0)) % 3)), true)
	m.box(Vector3(c.x - 1.1, 3.0, c.z - 0.08), Vector3(c.x + 1.1, 3.12, c.z + 0.08), WorkshopModels.TIMBER)


static func _shed(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	for x: float in [SHED.position.x + 0.08, SHED.end.x - 0.08]:
		for z: float in [SHED.position.y + 0.08, SHED.end.y - 0.08]:
			var high := 2.25 if x < SHED.get_center().x else 1.8
			m.box(Vector3(x - 0.08, y, z - 0.08), Vector3(x + 0.08, lerpf(y, high, up), z + 0.08), WorkshopModels.WOOD)
	if up < 0.7:
		return
	WorkshopModels._boards(m, HouseModels.Face.new(SHED, 3), y, 1.85, detail)
	AnnexModels.lean_roof(m, SHED, 2.3, 1.85, s.roof, detail, up, 6)
	if not detail:
		return
	# pit props, a bench with a loaf, picks and shovels leaning
	for i: int in 5:
		m.box(Vector3(3.95 + 0.3 * (i % 3), y, -5.05 + 0.0), Vector3(4.17 + 0.3 * (i % 3), 1.2 + 0.12 * (i % 2), -4.85), WorkshopModels._tint(WorkshopModels.LIGHT, 0.9 + 0.07 * (i % 3)))
	WorkshopModels._bench(m, Vector3(4.9, y, -5.0), Vector3(6.0, y + 0.75, -4.45))
	WorkshopModels._basket(m, Vector3(5.25, y + 0.75, -4.72), 0.2, ORE[1])
	m.box(Vector3(5.6, y + 0.75, -4.85), Vector3(5.9, y + 0.87, -4.6), WorkshopModels.CRUST)
	for i: int in 3:
		var x := 4.0 + 0.25 * i
		m.beam(Vector3(x, y, -3.45), Vector3(x + 0.05, 1.45, -3.3), 0.05, WorkshopModels.PALE)
		if i % 2:
			m.box(Vector3(x - 0.08, 1.35, -3.34), Vector3(x + 0.16, 1.65, -3.28), WorkshopModels.STEEL)
		else:
			m.beam(Vector3(x - 0.24, 1.36, -3.3), Vector3(x + 0.32, 1.42, -3.3), 0.07, WorkshopModels.STEEL)


static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	# waste rock beside the mouth and at the shaft
	WorkshopModels._heap(m, Vector3(5.6, y, 1.7), 0.7, 0.45, ROCK[1])
	if not detail:
		return
	var rng := HouseModels._dice(8, 12)
	for i: int in 13:
		var at := [Vector2(2.4, -0.7), Vector2(-5.4, -1.0), Vector2(5.7, 1.6)][i % 3] as Vector2 + Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.2, 0.6))
		var r := rng.randf_range(0.09, 0.2)
		m.box(Vector3(at.x - r, y, at.y - r), Vector3(at.x + r, y + r * 1.3, at.y + r * 0.8), ROCK[i % 4] if i % 5 else ORE[0])
	# a stool, a bottle and lunch in a kerchief by the rock
	WorkshopModels._stump(m, Vector3(2.75, y, 1.1), 0.24, 0.4)
	m.box(Vector3(2.62, y + 0.4, 0.98), Vector3(2.9, y + 0.55, 1.22), Color("#b8463a", 0.0))
	WorkshopModels._barrel(m, Vector3(-5.6, y, 0.4), 0.3, 0.75)
	# spare rails and props
	for i: int in 3:
		m.box(Vector3(-6.1 + 0.22 * i, y, 1.2), Vector3(-5.92 + 0.22 * i, y + 0.16, 3.4), WorkshopModels._tint(WorkshopModels.LIGHT, 0.9 + 0.08 * i))
	m.box(Vector3(-5.98, y + 0.16, 1.3), Vector3(-5.82, y + 0.32, 3.3), WorkshopModels.WOOD)
