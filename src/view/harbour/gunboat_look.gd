class_name GunboatLook
extends HullLook
## The gunboat (assets/concepts/ships/gunboat_v01.jpg): 10 × 3.6 m, stubby and flat, with one gun far too big for it on a
## slide at the bow (BowGun), one mast, two benches with long oars, and an angry little golden sparrow under the muzzle.

const DECK := 0.8
const RAIL_HIGH := 0.6
const MAST_Z := -0.15
const MAST_TOP := 8.6
const BOOM := 2.95
const BENCHES: Array[float] = [-2.35, -1.2]
const BENCH_TOP := DECK + 0.44
## The slide of the gun: from z to z, half its width, its top.
const SLIDE := Vector2(0.55, 4.35)
const SLIDE_X := 0.62
const SLIDE_TOP := DECK + 0.3
const NAVY := SchoonerLook.NAVY
const TRIM := SchoonerLook.TRIM
const TRIM_DARK := SchoonerLook.TRIM_DARK
const TRIM_LIGHT := SchoonerLook.TRIM_LIGHT
const PLANKS := SchoonerLook.PLANKS


func _init() -> void:
	keel = -0.9
	foot = -1.1
	stern_end = -5.0
	bow_end = 5.05
	keel_ends = Vector2(-4.2, 3.2)
	highest = 1.95
	ribs = 15
	helm = Vector3(-0.42, DECK, -3.75)
	bow_hand = Vector3(-1.15, DECK, 1.5)
	rowers = [Vector3(0, BENCH_TOP, BENCHES[0]), Vector3(0, BENCH_TOP, BENCHES[1])]
	more_hands = rowers.duplicate()
	lantern = Vector3(0.0, 2.4, -4.6)
	rail = 1.4
	tie_ends = Vector2(3.4, -4.3)
	wake = 0.3
	tar_top = 0.6
	tall = 0.6
	sun = Vector3(0, 1.1, 5.4)
	sun_size = 0.6
	name_width = 1.5
	gun_eye = Vector3(0, 5.0, 0)
	streamer = Vector3(0, MAST_TOP - 0.3, MAST_Z)
	mast_breaks = Vector3(6.2, MAST_Z - 0.8, MAST_Z + 0.8)
	mast_ropes = Vector2(-7.0, 3.0)
	loose_ropes = Vector2(-6.0, -2.6)
	figure = Vector3(0, 0.75, 5.12)
	figure_size = 0.62
	figure_box = AABB(Vector3(-0.45, 0.78, 5.0), Vector3(0.9, 0.98, 0.95))
	lamps = [Vector3(0, 1.98, -4.9)]
	lamp_size = 0.7
	lamp_boxes = [AABB(Vector3(-0.2, 1.99, -5.1), Vector3(0.4, 0.42, 0.4))]
	board = Vector3(1.4, -5.27, 1.25)


func bow_at(y: float) -> float:
	return lerpf(3.1, bow_end, pow(clampf((y - keel) / 2.2, 0.0, 1.0), 0.5))


func stern_at(y: float) -> float:
	return lerpf(-4.25, stern_end, pow(clampf((y - keel) / 2.2, 0.0, 1.0), 0.7))


func side(y: float, z: float) -> float:
	var bow := bow_at(y)
	var stern := stern_at(y)
	if z > bow or z < stern:
		return 0.0
	var w := 1.78
	if z > 0.4:
		# round cheeks
		w *= pow(1.0 - pow((z - 0.4) / (bow - 0.4), 2.7), 0.62)
	elif z < -1.2:
		w *= 1.0 - pow((z + 1.2) / (stern + 1.2), 2.3) * lerpf(0.75, 0.3, smoothstep(-0.6, 0.7, y))
	if y < 0.0:
		w *= sqrt(maxf(1.0 - pow(-y / 0.95, 2.2), 0.0))
	return maxf(w, 0.0)


func deck(_z: float) -> float:
	return DECK


## Low in the middle for the oars, and before the muzzle.
func top(z: float) -> float:
	var up := 0.3 * smoothstep(1.2, 3.4, z) + 0.45 * smoothstep(-2.6, -4.2, z)
	return DECK + RAIL_HIGH + floorf(up / V + 0.5) * V


func paint(y: float, z: float, row: int) -> Color:
	var down := top(z) - y
	if down < 0.2 or down > 0.65 and down < 0.8:
		return TRIM
	return NAVY[row % 3] if down < 0.65 else PLANKS[row % 3]


func fittings(m: MeshBuilder, k: float) -> void:
	# benches for the rowers
	for z: float in BENCHES:
		var w := half_width(DECK + 0.3, z) - V
		m.box(Vector3(-w, BENCH_TOP - 0.09, z - 0.19), Vector3(w, BENCH_TOP, z + 0.19), PLANKS[2], true)
		for s: int in [-1, 1]:
			m.box(Vector3(s * 0.75 - 0.05, DECK, z - 0.12), Vector3(s * 0.75 + 0.05, BENCH_TOP - 0.09, z + 0.12), RAIL)
	if k < 0.55:
		return
	_slide(m)
	if k < 0.75:
		return
	_stern(m)
	_gear(m)
	_sparrow(m)


## Two stout rails on which the gun runs back, greased where it runs most.
func _slide(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		m.box(Vector3(s * SLIDE_X - 0.13, DECK, SLIDE.x), Vector3(s * SLIDE_X + 0.13, SLIDE_TOP, SLIDE.y), FRAME)
		m.box(Vector3(s * SLIDE_X - 0.05, SLIDE_TOP, SLIDE.x + 0.12), Vector3(s * SLIDE_X + 0.05, SLIDE_TOP + 0.012, SLIDE.y - 0.12), DARK)
		m.box(Vector3(s * SLIDE_X - 0.15, SLIDE_TOP, SLIDE.x - 0.02), Vector3(s * SLIDE_X + 0.15, SLIDE_TOP + 0.2, SLIDE.x + 0.14), IRON)
	for z: float in [SLIDE.x + 0.1, 1.9, 3.2, SLIDE.y - 0.3]:
		m.box(Vector3(-SLIDE_X, DECK, z), Vector3(SLIDE_X, DECK + 0.16, z + 0.2), FRAME_DARK)


## The bench of the helmsman, the tiller and the rudder, a lantern.
func _stern(m: MeshBuilder) -> void:
	var w := half_width(DECK + 0.3, -4.4) - V
	m.box(Vector3(-w, DECK, -4.75), Vector3(w, DECK + 0.4, -4.25), PLANKS[1])
	m.box(Vector3(-w, DECK + 0.4, -4.78), Vector3(w, DECK + 0.48, -4.2), RAIL)
	m.box(Vector3(-0.075, foot + 0.1, -5.05), Vector3(0.075, 0.5, -4.35), PLANKS[1], true)
	m.box(Vector3(-0.075, 0.3, -5.24), Vector3(0.075, 0.8, -4.96), PLANKS[1], true)
	m.box(Vector3(-0.075, DECK + 0.4, -4.76), Vector3(0.075, 1.75, -4.58), PLANKS[1])  # its head is inside: carvings go on the stern
	for y: float in [-0.5, 0.35]:
		m.box(Vector3(-0.095, y, -5.06), Vector3(0.095, y + 0.09, -4.4), IRON, true)
	m.beam(Vector3(0, 1.72, -4.7), Vector3(-0.1, 1.72, -3.5), 0.09, FRAME)
	m.box(Vector3(-0.17, 1.66, -3.56), Vector3(-0.03, 1.79, -3.4), TRIM, true)
	m.box(Vector3(-0.035, 1.5, -4.95), Vector3(0.035, 1.98, -4.87), IRON)
	_lamp(m, Vector3(0, 1.98, -4.9))


func _gear(m: MeshBuilder) -> void:
	# a heap of balls in its frame, a bucket for the wet mop, a keg, rope
	var at := Vector3(1.12, DECK, 0.75)
	m.box(at + Vector3(-0.3, 0, -0.42), at + Vector3(0.3, 0.1, 0.42), RAIL)
	for row: int in 2:
		for i: int in 3 - row:
			for j: int in 2 - row:
				var c := at + Vector3((j - (1 - row) * 0.5) * 0.27, 0.22 + row * 0.2, (i - (2 - row) * 0.5) * 0.27)
				m.box(c - Vector3(0.125, 0.085, 0.085), c + Vector3(0.125, 0.085, 0.085), IRON, true)
				m.box(c - Vector3(0.085, 0.125, 0.085), c + Vector3(0.085, 0.125, 0.085), IRON.lightened(0.05), true)
				m.box(c - Vector3(0.085, 0.085, 0.125), c + Vector3(0.085, 0.085, 0.125), IRON.lightened(0.03), true)
	m.box(Vector3(-1.38, DECK, 0.52), Vector3(-1.1, DECK + 0.28, 0.8), HULL[2])
	m.box(Vector3(-1.33, DECK + 0.28, 0.57), Vector3(-1.15, DECK + 0.29, 0.75), Color("#4c7d9c", 0.0))
	_barrel(m, Vector3(1.2, DECK, -0.35), 0.17, 0.42)
	m.box(Vector3(-1.35, DECK, -0.6), Vector3(-0.95, DECK + 0.12, -0.2), ROPE)
	m.box(Vector3(-1.24, DECK + 0.12, -0.49), Vector3(-1.06, DECK + 0.13, -0.31), DARK)
	for s: int in [-1, 1]:
		# holders of the oars, rings for the ropes of the gun
		for z: float in BENCHES:
			var x := s * (half_width(top(z) - 0.1, z) - V * 0.5)
			for dz: float in [-0.12, 0.12]:
				m.box(Vector3(x - 0.04, top(z), z + 0.5 + dz - 0.03), Vector3(x + 0.04, top(z) + 0.2, z + 0.5 + dz + 0.03), IRON)
		var x := s * (half_width(1.2, 2.9) - V - 0.02)
		m.box(Vector3(x - 0.06, 1.2, 2.82), Vector3(x + 0.06, 1.38, 3.0), IRON, true)
		# an anchor on each cheek
		x = s * (side(0.7, 3.0) + 0.1)
		m.box(Vector3(x - 0.04, 0.3, 2.97), Vector3(x + 0.04, 1.05, 3.04), IRON, true)
		m.box(Vector3(x - 0.04, 0.25, 2.74), Vector3(x + 0.04, 0.36, 3.27), IRON, true)
		m.box(Vector3(x - 0.045, 0.9, 2.82), Vector3(x + 0.045, 0.98, 3.19), RAIL, true)
	# an iron ring in the bow, on which the muzzle does not quite rest
	m.box(Vector3(-0.5, 1.6, 4.72), Vector3(0.5, 1.72, 4.98), IRON)


## It is furious, for it sits right under the muzzle.
func _sparrow(m: MeshBuilder) -> void:
	var c := Vector3(0, 1.18, 5.35)
	m.box(c + Vector3(-0.2, -0.24, -0.34), c + Vector3(0.2, 0.12, 0.12), TRIM, true)
	m.box(c + Vector3(-0.15, -0.3, -0.2), c + Vector3(0.15, -0.05, 0.17), TRIM_LIGHT, true)
	m.box(c + Vector3(-0.18, 0.08, -0.1), c + Vector3(0.18, 0.4, 0.24), TRIM_LIGHT, true)
	m.box(c + Vector3(-0.055, 0.14, 0.24), c + Vector3(0.055, 0.24, 0.42), TRIM_DARK, true)
	m.box(c + Vector3(-0.06, 0.4, -0.06), c + Vector3(0.06, 0.5, 0.1), TRIM, true)
	for s: int in [-1, 1]:
		# brows that run down to the beak
		m.beam(c + Vector3(s * 0.17, 0.37, 0.25), c + Vector3(s * 0.035, 0.27, 0.26), 0.055, DARK)
		m.box(c + Vector3(s * 0.1 - 0.035, 0.2, 0.22), c + Vector3(s * 0.1 + 0.035, 0.28, 0.255), Color("#f4efe2", 0.0), true)
		m.box(c + Vector3(s * 0.085 - 0.018, 0.21, 0.25), c + Vector3(s * 0.085 + 0.018, 0.255, 0.262), DARK, true)
		# wings half open
		m.beam(c + Vector3(s * 0.2, 0.0, -0.02), c + Vector3(s * 0.42, 0.14, -0.26), 0.13, TRIM)
		m.beam(c + Vector3(s * 0.22, -0.1, -0.06), c + Vector3(s * 0.36, -0.02, -0.3), 0.1, TRIM_DARK)


func rigging(k: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var high := lerpf(DECK + 1.2, MAST_TOP, clampf(k * 1.8, 0.0, 1.0))
	m.box(Vector3(-0.15, DECK, MAST_Z - 0.15), Vector3(0.15, minf(high, 6.6), MAST_Z + 0.15), MAST)
	if high > 6.6:
		m.box(Vector3(-0.1, 6.6, MAST_Z - 0.1), Vector3(0.1, high, MAST_Z + 0.1), MAST)
		m.box(Vector3(-0.2, 6.4, MAST_Z - 0.2), Vector3(0.2, 6.62, MAST_Z + 0.2), FRAME_DARK, true)
	m.box(Vector3(-0.26, DECK, MAST_Z - 0.26), Vector3(0.26, DECK + 0.12, MAST_Z + 0.26), FRAME_DARK)
	for y: float in [1.9, 3.8, 5.4]:
		if y < high:
			m.box(Vector3(-0.18, y, MAST_Z - 0.18), Vector3(0.18, y + 0.1, MAST_Z + 0.18), ROPE, true)
	if k < 0.7:
		return m.build()
	for s: int in [-1, 1]:
		var to := Vector3(s * 0.14, 6.45, MAST_Z)
		var feet: Array[Vector3] = []
		for n: int in 3:
			var z := MAST_Z - 0.45 + n * 0.42
			var at := Vector3(s * (side(1.2, z) + 0.05), top(z) - 0.08, z)
			feet.append(at)
			m.beam(at, to, 0.045, ROPE)
			m.box(at - Vector3(0.05, 0.3, 0.06), at + Vector3(0.05, 0.1, 0.06), FRAME_DARK, true)
		for r: int in 8:
			var t := 0.1 + r * 0.1
			m.beam(feet[0].lerp(to, t), feet[2].lerp(to, t), 0.03, ROPE)
		m.beam(Vector3(s * 1.0, top(-4.3), -4.3), Vector3(0, MAST_TOP - 0.7, MAST_Z), 0.035, ROPE)
	# the forestay goes past the gun, to the rail on one side
	m.beam(Vector3(GunboatRig.TACK_X + 0.12, top(4.2) - 0.05, 4.35), Vector3(0, MAST_TOP - 1.2, MAST_Z + 0.12), 0.045, ROPE)
	return m.build()


func rig() -> ShipRig:
	return GunboatRig.new()


func guns() -> ShipGuns:
	return BowGun.new()


func name_board(s: int) -> Transform3D:
	return _board_at(s, 1.0, 1.55, 3.0)
