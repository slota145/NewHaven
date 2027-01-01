class_name YachtLook
extends HullLook
## The governor's yacht (assets/concepts/ships/yacht_v01.jpg): 9 × 3 m, deep blue with golden scrolls and a white rail, one tall mast, a
## tiny white cabin, an armchair at the wheel, a table with a map and a teapot, a rod, a hook for crates that drift
## by, a striped awning for lazy hours at a pier, and a gull at the bow that wears the governor's hat.

const DECK := 0.9
const RAIL_HIGH := 0.6
const MAST_Z := 0.95
const MAST_TOP := 9.3
const BOOM := 3.1
const SPRIT := Vector3(0, 2.15, 6.5)
const SPRIT_FOOT := Vector3(0, 1.45, 3.2)
## The cabin.
const ROOM_LO := Vector3(-0.72, DECK, -2.25)
const ROOM_HI := Vector3(0.72, DECK + 1.02, -0.75)
const WHEEL := Vector3(0, DECK + 0.72, -2.95)
const SEAT := DECK + 0.47
const CHAIR_Z := -3.65
const NAVY := SchoonerLook.NAVY
const TRIM := SchoonerLook.TRIM
const TRIM_DARK := SchoonerLook.TRIM_DARK
const TRIM_LIGHT := SchoonerLook.TRIM_LIGHT
const WHITE: Array[Color] = [Color("#f2efe6", 0.0), Color("#e9e5da", 0.0), Color("#f8f6ef", 0.0)]
const PLANK := Color("#935f39", 0.0)
## A golden curl, rolled in at both ends.
const SCROLL: Array[Vector2] = [Vector2(-0.14, 0.0), Vector2(-0.19, 0.04), Vector2(-0.26, 0.01), Vector2(-0.27, -0.06), Vector2(-0.19, -0.1), Vector2(-0.08, -0.07), Vector2(0.03, 0.03), Vector2(0.13, 0.09), Vector2(0.24, 0.07), Vector2(0.27, -0.01), Vector2(0.2, -0.06), Vector2(0.14, -0.01)]
const CUSHION := Color("#2f5aa6", 0.0)
const FEATHER := Color("#8d99a6", 0.0)
const AWNING_BLUE := Color("#2f5796", 1.0)


func _init() -> void:
	keel = -0.9
	foot = -1.1
	stern_end = -4.5
	bow_end = 4.5
	keel_ends = Vector2(-3.6, 2.6)
	highest = 2.1
	ribs = 14
	# nobody but the governor dares to sit down in it: the helmsman stands beside it
	helm = Vector3(0.66, DECK, -3.5)
	armchair = Vector3(0, SEAT, CHAIR_Z)
	angler = Vector3(0.98, DECK, -0.1)
	hooker = Vector3(-0.85, DECK, 1.9)
	crates = [Vector3(0.0, DECK, 2.95), Vector3(0.62, DECK, 2.2), Vector3(-0.1, DECK + 0.62, 2.8)]
	bow_hand = hooker
	lantern = Vector3(0, 2.5, -4.5)
	rail = 1.5
	tie_ends = Vector2(3.2, -3.9)
	wake = 0.35
	tar_top = 0.5
	tall = 1.0
	sun = Vector3(0, 1.3, 4.95)
	sun_size = 0.55
	name_width = 1.3
	streamer = Vector3(0, MAST_TOP - 0.3, MAST_Z)
	mast_breaks = Vector3(6.0, MAST_Z - 0.8, MAST_Z + 0.8)
	mast_ropes = Vector2(-7.0, 3.0)
	loose_ropes = Vector2(-5.0, -2.6)
	figure = Vector3(0, 0.85, 4.62)
	figure_size = 0.6
	figure_box = AABB(Vector3(-0.75, 0.75, 4.53), Vector3(1.5, 1.4, 1.2))
	lamps = [Vector3(0, 2.08, -4.52)]
	lamp_size = 0.75
	lamp_boxes = [AABB(Vector3(-0.22, 2.09, -4.75), Vector3(0.44, 0.6, 0.46))]
	board = Vector3(0.95, -4.66, 1.5)


func bow_at(y: float) -> float:
	return lerpf(2.55, bow_end, pow(clampf((y - keel) / 2.6, 0.0, 1.0), 0.55))


func stern_at(y: float) -> float:
	return lerpf(-3.65, stern_end, pow(clampf((y - keel) / 2.3, 0.0, 1.0), 0.8))


func side(y: float, z: float) -> float:
	var bow := bow_at(y)
	var stern := stern_at(y)
	if z > bow or z < stern:
		return 0.0
	var w := 1.5
	if z > -0.3:
		w *= pow(1.0 - pow((z + 0.3) / (bow + 0.3), 2.2), 0.7)
	else:
		var t := (z + 0.3) / (stern + 0.3)
		w *= 1.0 - pow(t, 2.2) * lerpf(0.85, 0.25, smoothstep(-0.7, 0.7, y))
	if y < 0.0:
		w *= sqrt(maxf(1.0 - pow(-y / 0.95, 1.9), 0.0))
	return maxf(w, 0.0)


func deck(_z: float) -> float:
	return DECK


func top(z: float) -> float:
	var up := 0.32 * smoothstep(1.6, 4.0, z) + 0.34 * smoothstep(-2.2, -3.6, z)
	return DECK + RAIL_HIGH + floorf(up / V + 0.5) * V


func paint(y: float, z: float, row: int) -> Color:
	var down := ceili((top(z) - y) / V - 0.05) - 1
	if down == 0:
		return WHITE[row % 3]
	return TRIM if down == 5 else NAVY[row % 3]


func fittings(m: MeshBuilder, k: float) -> void:
	_cabin(m)
	if k < 0.6:
		return
	_wheel(m)
	_rudder(m)
	if k < 0.75:
		return
	_scrolls(m)
	_gear(m)
	if k < 0.88:
		return
	_chair(m)
	_gull(m)


## White, with golden edges, a door to the mast and two round windows on each side.
func _cabin(m: MeshBuilder) -> void:
	var lo := ROOM_LO
	var hi := ROOM_HI
	m.box(lo, hi, WHITE[0])
	m.box(Vector3(lo.x - 0.1, hi.y, lo.z - 0.1), Vector3(hi.x + 0.1, hi.y + 0.09, hi.z + 0.1), TRIM, true)
	m.box(Vector3(lo.x - 0.02, hi.y + 0.09, lo.z - 0.02), Vector3(hi.x + 0.02, hi.y + 0.13, hi.z + 0.02), ShipMesh.DECK_COLORS[0])
	m.box(Vector3(-0.28, hi.y + 0.13, -1.75), Vector3(0.28, hi.y + 0.22, -1.25), RAIL)
	for x: float in [lo.x, hi.x]:
		for z: float in [lo.z, hi.z]:
			m.box(Vector3(x - 0.05, DECK, z - 0.05), Vector3(x + 0.05, hi.y, z + 0.05), TRIM)
			m.box(Vector3(x - 0.07, hi.y + 0.09, z - 0.07), Vector3(x + 0.07, hi.y + 0.24, z + 0.07), TRIM_LIGHT)
	m.box(Vector3(-0.27, DECK, hi.z), Vector3(0.27, hi.y - 0.1, hi.z + 0.05), TRIM)
	m.box(Vector3(-0.21, DECK, hi.z + 0.02), Vector3(0.21, hi.y - 0.16, hi.z + 0.08), PLANK)
	m.box(Vector3(0.1, DECK + 0.4, hi.z + 0.08), Vector3(0.15, DECK + 0.46, hi.z + 0.11), TRIM_LIGHT, true)
	for s: int in [-1, 1]:
		for z: float in [-1.15, -1.85]:
			_porthole(m, Vector3(s * 0.72, DECK + 0.58, z), s)


static func _porthole(m: MeshBuilder, at: Vector3, s: int) -> void:
	for r: Vector3 in [Vector3(0.05, 0.21, 0.12), Vector3(0.05, 0.12, 0.21), Vector3(0.05, 0.175, 0.175)]:
		m.box(at - r, at + r, TRIM, true)
	var out := at + Vector3(s * 0.025, 0, 0)
	for r: Vector3 in [Vector3(0.05, 0.14, 0.08), Vector3(0.05, 0.08, 0.14)]:
		m.box(out - r, out + r, LIGHT, true)


func _wheel(m: MeshBuilder) -> void:
	var c := WHEEL
	m.box(Vector3(-0.09, DECK, c.z + 0.04), Vector3(0.09, c.y + 0.1, c.z + 0.2), RAIL)
	m.box(Vector3(-0.15, DECK, c.z), Vector3(0.15, DECK + 0.1, c.z + 0.28), TRIM_DARK)
	for i: int in 8:
		var a := i * TAU / 8.0
		var b := (i + 1) * TAU / 8.0
		m.beam(c + Vector3(cos(a), sin(a), 0) * 0.3, c + Vector3(cos(b), sin(b), 0) * 0.3, 0.07, PLANK)
		m.beam(c, c + Vector3(cos(a), sin(a), 0) * 0.43, 0.045, TRIM)
	m.box(c - Vector3(0.07, 0.07, 0.07), c + Vector3(0.07, 0.07, 0.07), TRIM_LIGHT, true)


func _chair(m: MeshBuilder) -> void:
	var c := Vector3(0, DECK, CHAIR_Z)
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.24, 0.28]:
			m.box(c + Vector3(x - 0.05, 0, z - 0.05), c + Vector3(x + 0.05, 0.3, z + 0.05), TRIM)
	m.box(c + Vector3(-0.36, 0.28, -0.3), c + Vector3(0.36, 0.36, 0.34), TRIM)
	m.box(c + Vector3(-0.31, 0.36, -0.25), c + Vector3(0.31, 0.47, 0.32), CUSHION)
	# a back with a crest, buttons on its cushion
	m.box(c + Vector3(-0.36, 0.36, -0.36), c + Vector3(0.36, 1.2, -0.26), TRIM)
	m.box(c + Vector3(-0.29, 0.47, -0.27), c + Vector3(0.29, 1.12, -0.2), CUSHION)
	for p: Vector2 in [Vector2(-0.15, 0.95), Vector2(0.15, 0.95), Vector2(0.0, 0.78), Vector2(-0.15, 0.62), Vector2(0.15, 0.62)]:
		m.box(c + Vector3(p.x - 0.025, p.y - 0.025, -0.2), c + Vector3(p.x + 0.025, p.y + 0.025, -0.185), TRIM_LIGHT, true)
	m.box(c + Vector3(-0.22, 1.2, -0.36), c + Vector3(0.22, 1.29, -0.26), TRIM_LIGHT)
	m.box(c + Vector3(-0.09, 1.29, -0.36), c + Vector3(0.09, 1.4, -0.26), TRIM_LIGHT)
	for s: int in [-1, 1]:
		m.box(c + Vector3(s * 0.34 - 0.055, 0.36, 0.16), c + Vector3(s * 0.34 + 0.055, 0.64, 0.27), TRIM)
		m.box(c + Vector3(s * 0.34 - 0.07, 0.62, -0.26), c + Vector3(s * 0.34 + 0.07, 0.7, 0.3), TRIM_LIGHT, true)
		m.box(c + Vector3(s * 0.34 - 0.06, 0.7, -0.18), c + Vector3(s * 0.34 + 0.06, 0.74, 0.2), CUSHION)


func _rudder(m: MeshBuilder) -> void:
	m.box(Vector3(-0.07, foot + 0.1, -4.45), Vector3(0.07, 0.45, -3.75), PLANK, true)
	m.box(Vector3(-0.07, 0.25, -4.68), Vector3(0.07, 0.8, -4.35), PLANK, true)
	for y: float in [-0.5, 0.3]:
		m.box(Vector3(-0.09, y, -4.5), Vector3(0.09, y + 0.08, -3.9), IRON, true)


## Golden curls along the stern and the bow, garlands, little golden frames between them, a golden board at the stern.
func _scrolls(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		for curl: Array in [[-3.72, 1.0], [-3.02, -1.0]]:
			var last := Vector3.INF
			for i: int in SCROLL.size():
				var p := SCROLL[i] * Vector2(1.15, float(curl[1]) * 1.5)
				var z: float = curl[0] + p.x
				var y := top(z) - 0.46 + p.y
				var at := Vector3(s * (side(y, z) + 0.05), y, z)
				if last != Vector3.INF:
					m.beam(last, at, 0.055, TRIM_LIGHT if i % 2 else TRIM)
				last = at
		for i: int in 3:
			var a := 2.65 + i * 0.5
			var last := Vector3(s * (side(1.4, a) + 0.05), top(a) - 0.16, a)
			for n: int in range(1, 5):
				var u := n / 4.0
				var z := a + 0.5 * u
				var y := lerpf(top(a), top(a + 0.5), u) - 0.16 - 0.2 * sin(PI * u)
				var at := Vector3(s * (side(y, z) + 0.05), y, z)
				m.beam(last, at, 0.05, TRIM_LIGHT)
				last = at
		for z: float in [-2.25, -1.4, -0.55, 0.3]:
			var x := s * (side(0.95, z) + 0.01)
			for y: float in [-0.17, 0.13]:
				m.box(Vector3(x - 0.05, 0.96 + y, z - 0.17), Vector3(x + 0.05, 1.0 + y, z + 0.17), TRIM, true)
			for dz: float in [-0.17, 0.13]:
				m.box(Vector3(x - 0.05, 0.8, z + dz), Vector3(x + 0.05, 1.12, z + dz + 0.04), TRIM, true)
			m.box(Vector3(x - 0.03, 0.83, z - 0.13), Vector3(x + 0.03, 1.09, z + 0.13), DARK, true)
	var half := half_width(1.1, -4.4) - 0.05
	for y: float in [0.72, 1.62]:
		m.box(Vector3(-half, y, -4.62), Vector3(half, y + 0.08, -4.45), TRIM, true)
	for s: int in [-1, 1]:
		m.box(Vector3(s * half - 0.05, 0.72, -4.62), Vector3(s * half + 0.05, 1.7, -4.45), TRIM, true)
		m.beam(Vector3(s * 0.15, 1.16, -4.59), Vector3(s * 0.5, 1.34, -4.59), 0.07, TRIM_LIGHT)
		m.beam(Vector3(s * 0.5, 1.34, -4.59), Vector3(s * 0.72, 1.1, -4.59), 0.07, TRIM)
		m.beam(Vector3(s * 0.15, 1.16, -4.59), Vector3(s * 0.4, 0.98, -4.59), 0.06, TRIM)
	m.box(Vector3(-0.13, 1.03, -4.64), Vector3(0.13, 1.29, -4.5), TRIM_LIGHT, true)


func _gear(m: MeshBuilder) -> void:
	# the table: a map of the bay, held down by a teapot, and a cup
	var t := Vector3(0.45, DECK, 1.75)
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.2, 0.2]:
			m.box(t + Vector3(x - 0.04, 0, z - 0.04), t + Vector3(x + 0.04, 0.5, z + 0.04), RAIL)
	m.box(t + Vector3(-0.38, 0.5, -0.28), t + Vector3(0.38, 0.57, 0.28), PLANK)
	m.box(t + Vector3(-0.3, 0.57, -0.2), t + Vector3(0.14, 0.58, 0.2), Color("#ead9ae", 0.0))
	m.box(t + Vector3(-0.2, 0.58, -0.12), t + Vector3(0.0, 0.585, 0.08), Color("#6fb3c0", 0.0))
	m.box(t + Vector3(-0.06, 0.58, 0.02), t + Vector3(0.06, 0.586, 0.12), Color("#8fae68", 0.0))
	var pot := t + Vector3(0.24, 0.57, 0.02)
	m.box(pot + Vector3(-0.09, 0, -0.09), pot + Vector3(0.09, 0.15, 0.09), WHITE[2])
	m.box(pot + Vector3(-0.06, 0.15, -0.06), pot + Vector3(0.06, 0.18, 0.06), CUSHION)
	m.box(pot + Vector3(-0.02, 0.18, -0.02), pot + Vector3(0.02, 0.22, 0.02), TRIM)
	m.beam(pot + Vector3(0, 0.06, -0.08), pot + Vector3(0, 0.15, -0.19), 0.045, WHITE[1])
	m.beam(pot + Vector3(0, 0.04, 0.09), pot + Vector3(0, 0.13, 0.15), 0.035, WHITE[1])
	m.box(t + Vector3(0.14, 0.57, -0.22), t + Vector3(0.22, 0.64, -0.14), WHITE[2])
	# a small grating before the door, a coil of rope
	m.box(Vector3(-0.35, DECK, -0.35), Vector3(0.35, DECK + 0.08, 0.35), RAIL)
	for i: int in 4:
		m.box(Vector3(-0.29 + i * 0.155, DECK + 0.08, -0.29), Vector3(-0.19 + i * 0.155, DECK + 0.1, 0.29), PLANK)
	m.box(Vector3(-1.15, DECK, 0.0), Vector3(-0.8, DECK + 0.12, 0.35), ROPE)
	m.box(Vector3(-1.05, DECK + 0.12, 0.1), Vector3(-0.9, DECK + 0.13, 0.25), DARK)
	# a hook hangs on the rail, the spare rod leans at the stern
	hook(m, Vector3(-half_width(1.5, 0.0) - 0.05, 1.47, -1.9), Vector3(-half_width(1.5, 1.2) - 0.06, 1.47, 1.5))
	m.beam(Vector3(-1.0, DECK, -3.2), Vector3(-1.45, 3.0, -4.9), 0.045, Color("#a98250", 0.0))
	m.beam(Vector3(-1.45, 3.0, -4.9), Vector3(-1.5, 1.9, -5.05), 0.018, Color("#e9e5da", 0.0))
	m.box(Vector3(-1.54, 1.8, -5.09), Vector3(-1.46, 1.92, -5.01), Color("#c9604c", 0.0))
	for s: int in [-1, 1]:
		# small anchors
		var x := s * (side(0.9, 3.0) + 0.09)
		m.box(Vector3(x - 0.035, 0.5, 2.97), Vector3(x + 0.035, 1.1, 3.03), IRON, true)
		m.box(Vector3(x - 0.035, 0.46, 2.78), Vector3(x + 0.035, 0.55, 3.22), IRON, true)
	m.box(Vector3(-0.03, 1.7, -4.56), Vector3(0.03, 2.08, -4.48), TRIM_DARK)
	var lamp := Vector3(0, 2.1, -4.52)
	m.box(lamp + Vector3(-0.15, 0, -0.15), lamp + Vector3(0.15, 0.06, 0.15), TRIM, true)
	m.box(lamp + Vector3(-0.11, 0.06, -0.11), lamp + Vector3(0.11, 0.34, 0.11), LIGHT)
	for x: float in [-0.11, 0.11]:
		for z: float in [-0.11, 0.11]:
			m.box(lamp + Vector3(x - 0.02, 0.06, z - 0.02), lamp + Vector3(x + 0.02, 0.34, z + 0.02), TRIM_DARK)
	m.box(lamp + Vector3(-0.16, 0.34, -0.16), lamp + Vector3(0.16, 0.4, 0.16), TRIM, true)
	m.box(lamp + Vector3(-0.08, 0.4, -0.08), lamp + Vector3(0.08, 0.48, 0.08), TRIM_LIGHT)


## A pole with an iron hook at its end.
static func hook(m: MeshBuilder, from: Vector3, to: Vector3) -> void:
	var way := (to - from).normalized()
	m.beam(from, to, 0.05, Color("#a98250", 0.0))
	m.beam(to - way * 0.15, to + way * 0.16, 0.05, IRON)
	m.beam(to, to - way * 0.06 + Vector3(0, -0.2, 0), 0.045, IRON)
	m.beam(to - way * 0.06 + Vector3(0, -0.2, 0), to - way * 0.18 + Vector3(0, -0.2, 0), 0.04, IRON)


## White, wings back, a yellow beak, and a hat with three corners that it has not asked anybody for.
func _gull(m: MeshBuilder) -> void:
	var c := Vector3(0, 1.28, 4.85)
	m.box(Vector3(-0.1, 0.8, 4.5), Vector3(0.1, 1.15, 4.8), TRIM, true)
	m.beam(c + Vector3(0, -0.1, -0.2), c + Vector3(0, 0.02, 0.12), 0.32, WHITE[0])
	m.beam(c + Vector3(0, -0.14, -0.16), c + Vector3(0, -0.05, 0.16), 0.26, WHITE[2])
	m.box(c + Vector3(-0.14, 0.02, 0.1), c + Vector3(0.14, 0.3, 0.4), WHITE[2], true)
	m.beam(c + Vector3(0, 0.13, 0.38), c + Vector3(0, 0.1, 0.62), 0.09, Color("#eba63a", 0.0))
	m.box(c + Vector3(-0.035, 0.0, 0.56), c + Vector3(0.035, 0.09, 0.65), Color("#d9822b", 0.0), true)
	for s: int in [-1, 1]:
		m.box(c + Vector3(s * 0.145 - 0.015, 0.16, 0.26), c + Vector3(s * 0.145 + 0.015, 0.22, 0.32), DARK, true)
		for i: int in 4:
			var a := c + Vector3(s * (0.15 + i * 0.13), 0.02 + i * 0.07, -0.02 - i * 0.05)
			var b := c + Vector3(s * (0.15 + (i + 1) * 0.13), 0.02 + (i + 1) * 0.07, -0.02 - (i + 1) * 0.05)
			m.beam(a, b, 0.1, WHITE[i % 2])
			m.beam((a + b) * 0.5, (a + b) * 0.5 + Vector3(s * 0.02, 0.02, -0.17), 0.1, FEATHER if i > 1 else WHITE[1])
	# the hat
	m.box(c + Vector3(-0.13, 0.36, 0.1), c + Vector3(0.13, 0.48, 0.36), NAVY[1])
	var corners: Array[Vector3] = [Vector3(0, 0.33, 0.58), Vector3(-0.3, 0.36, 0.06), Vector3(0.3, 0.36, 0.06)]
	for i: int in 3:
		var a := c + corners[i]
		var b := c + corners[(i + 1) % 3]
		var middle := (a + b) * 0.5 * 0.86 + (c + Vector3(0, 0.36, 0.23)) * 0.14 + Vector3(0, 0.06, 0)
		for p: Array in [[a, middle], [middle, b]]:
			m.beam(p[0], p[1], 0.1, NAVY[1])
			m.beam((p[0] as Vector3) + Vector3(0, 0.065, 0), (p[1] as Vector3) + Vector3(0, 0.065, 0), 0.04, TRIM_LIGHT)
	m.box(c + Vector3(0.1, 0.4, 0.24), c + Vector3(0.17, 0.47, 0.33), TRIM_LIGHT, true)


func rigging(k: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var high := lerpf(DECK + 1.2, MAST_TOP, clampf(k * 1.8, 0.0, 1.0))
	m.box(Vector3(-0.13, DECK, MAST_Z - 0.13), Vector3(0.13, minf(high, 7.2), MAST_Z + 0.13), MAST)
	if high > 7.2:
		m.box(Vector3(-0.085, 7.2, MAST_Z - 0.085), Vector3(0.085, high, MAST_Z + 0.085), MAST)
		m.box(Vector3(-0.19, 7.0, MAST_Z - 0.19), Vector3(0.19, 7.2, MAST_Z + 0.19), TRIM, true)
	if k >= 0.6:
		m.box(Vector3(-0.13, MAST_TOP, MAST_Z - 0.13), Vector3(0.13, MAST_TOP + 0.16, MAST_Z + 0.13), TRIM_LIGHT, true)
	m.box(Vector3(-0.23, DECK, MAST_Z - 0.23), Vector3(0.23, DECK + 0.11, MAST_Z + 0.23), TRIM_DARK)
	for y: float in [2.2, 4.2, 6.0]:
		if y < high:
			m.box(Vector3(-0.155, y, MAST_Z - 0.155), Vector3(0.155, y + 0.09, MAST_Z + 0.155), TRIM, true)
	if k >= 0.45:
		m.beam(SPRIT_FOOT, SPRIT, 0.16, MAST)
		m.box(SPRIT - Vector3(0.1, 0.1, 0.08), SPRIT + Vector3(0.1, 0.1, 0.08), TRIM, true)
	if k < 0.7:
		return m.build()
	for s: int in [-1, 1]:
		var to := Vector3(s * 0.12, 7.0, MAST_Z)
		var feet: Array[Vector3] = []
		for n: int in 3:
			var z := MAST_Z - 0.5 + n * 0.36
			var at := Vector3(s * (side(1.3, z) + 0.05), top(z) - 0.06, z)
			feet.append(at)
			m.beam(at, to, 0.04, ROPE)
			m.box(at - Vector3(0.05, 0.1, 0.05), at + Vector3(0.05, 0.12, 0.05), TRIM_DARK, true)
		for r: int in 9:
			var t := 0.1 + r * 0.09
			m.beam(feet[0].lerp(to, t), feet[2].lerp(to, t), 0.028, ROPE)
		m.beam(Vector3(s * 1.0, top(-4.0), -4.0), Vector3(0, MAST_TOP - 0.7, MAST_Z), 0.03, ROPE)
	m.beam(SPRIT, Vector3(0, MAST_TOP - 0.6, MAST_Z + 0.1), 0.04, ROPE)
	m.beam(SPRIT.lerp(SPRIT_FOOT, 0.5), Vector3(0, 7.0, MAST_Z + 0.1), 0.04, ROPE)
	return m.build()


func rig() -> ShipRig:
	return YachtRig.new()


func name_board(s: int) -> Transform3D:
	return _board_at(s, 0.62, 1.2, 2.5)


## Blue and white stripes under the boom, on four posts, with a scalloped edge.
func awning() -> ArrayMesh:
	var m := MeshBuilder.new()
	const FROM := -4.35
	const TO := 0.55
	const STRIPES := 14
	var ridge := BOOM - 0.2
	var eaves := 2.72
	var half := 1.5
	for z: float in [FROM + 0.1, TO - 0.1]:
		for s: int in [-1, 1]:
			var x := s * (half_width(1.4, z) - 0.1)
			m.beam(Vector3(x, DECK, z), Vector3(s * (half - 0.06), eaves, z), 0.07, Color(RAIL, 0.0))
		m.beam(Vector3(-half, eaves - 0.01, z), Vector3(half, eaves - 0.01, z), 0.06, Color(RAIL, 0.0))
	for i: int in STRIPES:
		var a := lerpf(FROM, TO, i / float(STRIPES))
		var b := lerpf(FROM, TO, (i + 1) / float(STRIPES))
		var c := AWNING_BLUE if i % 2 else Color("#f4f0e4", 1.0)
		for s: int in [-1, 1]:
			var out := s * half
			m.quad(Vector3(0, ridge, a), Vector3(0, ridge, b), Vector3(out, eaves, b), Vector3(out, eaves, a), Vector3(s * 0.15, 1, 0).normalized(), c)
			m.quad(Vector3(out, eaves, a), Vector3(out, eaves, b), Vector3(out, eaves - 0.16, b), Vector3(out, eaves - 0.16, a), Vector3(s, 0, 0), c)
			m.quad(Vector3(out, eaves - 0.16, a + 0.06), Vector3(out, eaves - 0.16, b - 0.06), Vector3(out, eaves - 0.24, b - 0.12), Vector3(out, eaves - 0.24, a + 0.12), Vector3(s, 0, 0), c)
	return m.build()
