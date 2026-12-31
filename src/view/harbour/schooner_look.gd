class_name SchoonerLook
extends HullLook
## The schooner (assets/concepts/ships/schooner_v01.jpg): 12 × 3.4 m, low and slim, two tall masts that lean back, a long
## bowsprit, a blue stripe between golden ones, a golden dolphin that leaps out of the bow. As a warship it has two ports a side.

const DECK := 1.05
const STERN_DECK := 1.35
const STERN_FROM := -3.3
const RAIL_HIGH := 0.75
const RAKE := 0.07
## Foot (z) and height of the masts, and where the booms begin.
const FORE := Vector2(2.85, 10.2)
const MAIN := Vector2(-2.15, 11.9)
const FORE_BOOM := 2.75
const MAIN_BOOM := 3.0
const TOPSAIL_Y := 9.3
const LOW_YARD := 7.15
const SPRIT := Vector3(0, 2.85, 9.3)
const NAVY: Array[Color] = [Color("#27427c", 0.0), Color("#233b70", 0.0), Color("#2b4886", 0.0)]
const PLANKS: Array[Color] = [Color("#a0683f", 0.0), Color("#935f39", 0.0), Color("#ab6f46", 0.0)]
const TRIM := Color("#d9a83a", 0.0)
const TRIM_DARK := Color("#b98a2e", 0.0)
const TRIM_LIGHT := Color("#efc65a", 0.0)


func _init() -> void:
	keel = -1.2
	foot = -1.4
	stern_end = -6.0
	bow_end = 6.15
	keel_ends = Vector2(-4.7, 3.6)
	highest = 2.7
	hatch = Rect2(-0.9, -1.0, 1.8, 2.1)
	helm = Vector3(0, STERN_DECK, -5.3)
	bow_hand = Vector3(-0.7, DECK, 3.6)
	more_hands = [Vector3(0.95, DECK, -1.75)]
	lantern = Vector3(0.0, 2.9, -4.3)
	rail = 1.75
	tie_ends = Vector2(4.4, -5.0)
	wake = 0.6
	tar_top = 0.7
	tall = 2.0
	sun = Vector3(0, 1.75, 6.75)
	sun_size = 0.7
	name_width = 1.6
	gun_eye = Vector3(0.6, 5.0, 0.2)
	streamer = mast_at(FORE, FORE.y - 0.35)
	mast_breaks = Vector3(8.0, mast_at(MAIN, 9.0).z - 0.9, mast_at(MAIN, 9.0).z + 0.9)
	mast_ropes = Vector2(-8.0, 3.0)
	loose_ropes = Vector2(-7.0, -3.6)
	figure = Vector3(0, 1.35, 6.35)
	figure_size = 0.75
	figure_box = AABB(Vector3(-0.5, 0.9, 6.06), Vector3(1.0, 1.5, 1.8))
	lamps = [Vector3(0, 2.62, -6.02)]
	lamp_size = 0.9
	lamp_boxes = [AABB(Vector3(-0.2, 2.63, -6.25), Vector3(0.4, 0.42, 0.44))]
	board = Vector3(1.55, -6.12, 1.6)


## A place on a mast, so high over the water.
static func mast_at(mast: Vector2, y: float) -> Vector3:
	return Vector3(0, y, mast.x - (y - DECK) * tan(RAKE))


func bow_at(y: float) -> float:
	return lerpf(3.4, bow_end, pow(clampf((y - keel) / 3.4, 0.0, 1.0), 0.62))


func stern_at(y: float) -> float:
	return lerpf(-4.75, stern_end, pow(clampf((y - keel) / 3.2, 0.0, 1.0), 0.8))


func side(y: float, z: float) -> float:
	var bow := bow_at(y)
	var stern := stern_at(y)
	if z > bow or z < stern:
		return 0.0
	var w := 1.68
	if z > -0.6:
		# a long sharp bow
		w *= pow(1.0 - pow((z + 0.6) / (bow + 0.6), 2.0), 0.72)
	else:
		var t := (z + 0.6) / (stern + 0.6)
		w *= 1.0 - pow(t, 2.2) * lerpf(0.9, 0.34, smoothstep(-0.8, 0.9, y))
	if y < 0.0:
		w *= sqrt(maxf(1.0 - pow(-y / 1.27, 1.9), 0.0))
	return maxf(w, 0.0)


func deck(z: float) -> float:
	return STERN_DECK if z < STERN_FROM else DECK


## The rail swings up a little to both ends.
func top(z: float) -> float:
	var up := 0.45 * pow(clampf((z - 1.0) / 5.0, 0.0, 1.0), 1.6) + 0.45 * pow(clampf((-1.8 - z) / 4.0, 0.0, 1.0), 1.3)
	return DECK + RAIL_HIGH + ceilf(up / V - 0.3) * V


func paint(y: float, z: float, row: int) -> Color:
	# the stripes follow the rail
	var down := top(z) - y
	if down < 0.2 or down > 0.8 and down < 0.95:
		return TRIM
	return NAVY[row % 3] if down < 0.8 else PLANKS[row % 3]


func fittings(m: MeshBuilder, k: float) -> void:
	_hatch(m, DECK, 0.35)
	m.box(Vector3(-half_width(STERN_DECK, STERN_FROM) + V, DECK, STERN_FROM - 0.02), Vector3(half_width(STERN_DECK, STERN_FROM) - V, STERN_DECK, STERN_FROM + 0.05), PLANKS[1])
	if k < 0.7:
		return
	_cabin(m)
	_wheel(m)
	_rudder(m)
	if k < 0.85:
		return
	_gear(m)
	_dolphin(m)


## The low house between the main mast and the wheel.
func _cabin(m: MeshBuilder) -> void:
	var lo := Vector3(-0.62, STERN_DECK, -4.55)
	var hi := Vector3(0.62, STERN_DECK + 0.8, -3.45)
	m.box(lo, hi, PLANKS[1])
	m.box(Vector3(lo.x - 0.12, hi.y, lo.z - 0.12), Vector3(hi.x + 0.12, hi.y + 0.1, hi.z + 0.12), RAIL)
	m.box(Vector3(lo.x + 0.05, hi.y + 0.1, lo.z + 0.05), Vector3(hi.x - 0.05, hi.y + 0.18, hi.z - 0.05), HULL[0])
	m.box(Vector3(-0.22, STERN_DECK, hi.z), Vector3(0.22, hi.y - 0.06, hi.z + 0.05), RAIL.darkened(0.2))
	m.box(Vector3(0.1, STERN_DECK + 0.36, hi.z + 0.05), Vector3(0.16, STERN_DECK + 0.43, hi.z + 0.08), TRIM)
	for s: int in [-1, 1]:
		for z: float in [-4.25, -3.75]:
			var x := s * 0.62
			m.box(Vector3(x - 0.03, STERN_DECK + 0.3, z - 0.17), Vector3(x + 0.03, STERN_DECK + 0.68, z + 0.17), TRIM_DARK, true)
			m.box(Vector3(x - 0.05, STERN_DECK + 0.35, z - 0.12), Vector3(x + 0.05, STERN_DECK + 0.63, z + 0.12), LIGHT, true)
	# a coil of rope on the roof
	m.box(Vector3(0.1, hi.y + 0.18, -4.3), Vector3(0.48, hi.y + 0.3, -3.9), ROPE)
	m.box(Vector3(0.2, hi.y + 0.3, -4.2), Vector3(0.38, hi.y + 0.31, -4.0), DARK)


func _wheel(m: MeshBuilder) -> void:
	var c := Vector3(0, STERN_DECK + 0.92, -4.85)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.16 - 0.05, STERN_DECK, c.z - 0.06), Vector3(s * 0.16 + 0.05, c.y + 0.12, c.z + 0.18), RAIL)
	for i: int in 8:
		var a := i * TAU / 8.0
		var b := (i + 1) * TAU / 8.0
		m.beam(c + Vector3(cos(a), sin(a), 0) * 0.34, c + Vector3(cos(b), sin(b), 0) * 0.34, 0.07, PLANKS[0])
		m.beam(c, c + Vector3(cos(a), sin(a), 0) * 0.48, 0.045, PLANKS[2])
	m.box(c - Vector3(0.07, 0.07, 0.07), c + Vector3(0.07, 0.07, 0.07), TRIM, true)


func _rudder(m: MeshBuilder) -> void:
	m.box(Vector3(-0.08, foot + 0.1, -5.75), Vector3(0.08, 0.6, -5.05), PLANKS[1], true)
	m.box(Vector3(-0.08, 0.4, -6.12), Vector3(0.08, 1.5, -5.7), PLANKS[1], true)
	for y: float in [-0.8, 0.1, 0.95]:
		m.box(Vector3(-0.1, y, -6.0 if y > 0.5 else -5.7), Vector3(0.1, y + 0.1, -5.2), IRON, true)


func _gear(m: MeshBuilder) -> void:
	# a barrel and a bucket by the fore mast, the anchor winch, coils of rope
	_barrel(m, Vector3(-1.05, DECK, 1.85), 0.22, 0.56)
	m.box(Vector3(0.85, DECK, 2.0), Vector3(1.13, DECK + 0.26, 2.28), HULL[2])
	m.box(Vector3(0.9, DECK + 0.26, 2.05), Vector3(1.08, DECK + 0.27, 2.23), Color("#4c7d9c", 0.0))
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.45 - 0.07, DECK, 4.25), Vector3(s * 0.45 + 0.07, DECK + 0.5, 4.5), FRAME_DARK)
	m.box(Vector3(-0.4, DECK + 0.2, 4.25), Vector3(0.4, DECK + 0.45, 4.5), ROPE, true)
	m.box(Vector3(0.75, DECK, -2.6), Vector3(1.15, DECK + 0.13, -2.2), ROPE)
	m.box(Vector3(0.86, DECK + 0.13, -2.49), Vector3(1.04, DECK + 0.14, -2.31), DARK)
	# golden ropes that hang along the bow, an anchor on each side
	for s: int in [-1, 1]:
		for i: int in 3:
			var a := 4.0 + i * 0.62
			var b := a + 0.62
			var last := Vector3(s * (side(1.5, a) + 0.07), top(a) - 0.08, a)
			for n: int in range(1, 5):
				var u := n / 4.0
				var z := lerpf(a, b, u)
				var y := lerpf(top(a), top(b), u) - 0.08 - 0.26 * sin(PI * u)
				var p := Vector3(s * (side(y, z) + 0.07), y, z)
				m.beam(last, p, 0.055, TRIM_LIGHT)
				last = p
		var x := s * (side(0.8, 3.7) + 0.1)
		m.box(Vector3(x - 0.045, 0.35, 3.66), Vector3(x + 0.045, 1.35, 3.74), IRON, true)
		m.box(Vector3(x - 0.045, 0.3, 3.4), Vector3(x + 0.045, 0.42, 4.0), IRON, true)
		for z: float in [3.36, 3.93]:
			m.box(Vector3(x - 0.045, 0.38, z), Vector3(x + 0.045, 0.6, z + 0.1), IRON, true)
		m.box(Vector3(x - 0.05, 1.12, 3.48), Vector3(x + 0.05, 1.21, 3.92), RAIL, true)
	# the lantern over the stern, two little windows below it
	m.box(Vector3(-0.04, 2.0, -6.06), Vector3(0.04, 2.62, -5.98), IRON)
	_lamp(m, Vector3(0, 2.62, -6.02))


## It leaps out of the bow: a curved golden back, a beak, a fin and its tail on the planks.
func _dolphin(m: MeshBuilder) -> void:
	var back: Array[Vector3] = [Vector3(0, 1.0, 6.08), Vector3(0, 1.38, 6.3), Vector3(0, 1.68, 6.62), Vector3(0, 1.76, 6.98), Vector3(0, 1.6, 7.3), Vector3(0, 1.4, 7.5)]
	var thick: Array[float] = [0.2, 0.3, 0.38, 0.4, 0.34]
	for i: int in thick.size():
		m.beam(back[i], back[i + 1], thick[i], TRIM_LIGHT if i % 2 else TRIM)
		# the belly is lighter
		m.beam(back[i] + Vector3(0, -0.1, 0.03), back[i + 1] + Vector3(0, -0.12, 0.02), thick[i] * 0.72, TRIM_LIGHT.lightened(0.2))
	m.box(Vector3(-0.07, 1.27, 7.42), Vector3(0.07, 1.42, 7.75), TRIM_LIGHT)
	m.box(Vector3(-0.045, 1.85, 6.72), Vector3(0.045, 2.12, 6.92), TRIM)
	m.box(Vector3(-0.045, 2.0, 6.64), Vector3(0.045, 2.2, 6.8), TRIM)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.19 - 0.025, 1.6, 7.24), Vector3(s * 0.19 + 0.025, 1.67, 7.31), DARK, true)
		m.beam(Vector3(s * 0.16, 1.5, 6.9), Vector3(s * 0.42, 1.24, 6.72), 0.1, TRIM_DARK)
		m.beam(Vector3(s * 0.04, 1.02, 6.12), Vector3(s * 0.34, 0.96, 6.3), 0.13, TRIM)


## The masts lean back, so they and all that hangs on them are beams, not boxes.
func rigging(k: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in 2:
		var mast: Vector2 = [FORE, MAIN][i]
		if k < i * 0.25:
			continue
		var from := DECK
		var high := lerpf(from + 1.5, mast.y, clampf((k - i * 0.25) * 2.5, 0.0, 1.0))
		var step := lerpf(7.3, 8.5, i)
		m.beam(mast_at(mast, from), mast_at(mast, minf(high, step)), 0.28, MAST)
		if high > step:
			m.beam(mast_at(mast, step - 0.7) + Vector3(0, 0, 0.17), mast_at(mast, high) + Vector3(0, 0, 0.1), 0.18, MAST)
			# a small platform where both parts meet
			var p := mast_at(mast, step - 0.55)
			m.box(p + Vector3(-0.42, -0.06, -0.3), p + Vector3(0.42, 0.04, 0.42), FRAME_DARK, true)
		m.box(Vector3(-0.27, from, mast.x - 0.27), Vector3(0.27, from + 0.13, mast.x + 0.27), FRAME_DARK)
		for y: float in [2.3, 4.6, step - 1.2]:
			if y < high:
				var p := mast_at(mast, y)
				m.box(p + Vector3(-0.18, 0, -0.18), p + Vector3(0.18, 0.11, 0.18), ROPE, true)
		if k < 0.7:
			continue
		for s: int in [-1, 1]:
			var to := mast_at(mast, step - 0.6) + Vector3(s * 0.16, 0, 0)
			var feet: Array[Vector3] = []
			for n: int in 3:
				var z := mast.x - 1.15 + n * 0.42
				var at := Vector3(s * (side(1.5, z) + 0.05), top(z) - 0.1, z)
				feet.append(at)
				m.beam(at, to, 0.045, ROPE)
				m.box(at - Vector3(0.05, 0.35, 0.06), at + Vector3(0.05, 0.1, 0.06), FRAME_DARK, true)
			for r: int in 9:
				var t := 0.08 + r * 0.095
				m.beam(feet[0].lerp(to, t), feet[2].lerp(to, t), 0.03, ROPE)
	if k >= 0.45:
		m.beam(Vector3(0, 1.75, 4.6), SPRIT, 0.2, MAST)
		m.box(Vector3(-0.17, 1.92, 5.35), Vector3(0.17, 2.12, 5.5), IRON, true)
	if k >= 0.6:
		# the yard under the topsail, always bare
		var p := mast_at(FORE, LOW_YARD) + Vector3(0, 0, 0.3)
		m.beam(p + Vector3(-2.0, 0, 0), p + Vector3(2.0, 0, 0), 0.13, ShipMesh.YARD)
	if k >= 0.8:
		m.beam(SPRIT, mast_at(FORE, FORE.y - 0.6), 0.045, ROPE)
		m.beam(SPRIT.lerp(Vector3(0, 1.75, 4.6), 0.5), mast_at(FORE, 7.2), 0.045, ROPE)
		m.beam(mast_at(FORE, FORE.y - 0.5), mast_at(MAIN, MAIN.y - 1.2), 0.045, ROPE)
		m.beam(SPRIT - Vector3(0, 0.05, 0.2), Vector3(0, 0.55, bow_at(0.55) + 0.05), 0.045, ROPE)
		for s: int in [-1, 1]:
			m.beam(Vector3(s * 1.0, top(-5.6), -5.6), mast_at(MAIN, MAIN.y - 1.0), 0.04, ROPE)
			m.beam(SPRIT - Vector3(0, 0.05, 0.4), Vector3(s * side(1.8, 4.7), 1.8, 4.7), 0.04, ROPE)
	return m.build()


func rig() -> ShipRig:
	return SchoonerRig.new()


func name_board(s: int) -> Transform3D:
	return _board_at(s, 1.5, 2.2, 3.9)


## The hold is a little lower and farther ahead than that of a cog.
func cargo(pieces: Array[StringName]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(CogLook.stowed(pieces), 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.05, 0.5)))
	return st.commit()


func gun_ports() -> Array[Vector3]:
	return _ports(1.3, [-0.65, 0.95])


## Ports in planks of dark wood, as on the other warships.
func _repainted() -> ArrayMesh:
	return ShipGuns.painted(hull(7.0), PLANKS[0], 0.0)
