class_name CaravelLook
extends CogLook
## The mail caravel (assets/concepts/ships/caravel_sheet_v01.jpg): built like the cog but slimmer, with a blue stripe, a
## little cabin on the stern, three masts with slanting yards, a golden swallow at the bow, a letter chest and pigeons.

const BLUES: Array[Color] = [Color("#404d63", 0.0), Color("#3a475b", 0.0), Color("#47556d", 0.0)]
const PLANKS: Array[Color] = [Color("#9a6a40", 0.0), Color("#8c5f38", 0.0), Color("#a5744a", 0.0)]
const BRASS := Color("#c4954a", 0.0)
const PAPER := Color("#f1e6cb", 0.0)
## Masts: place along the ship, top, height of the middle of the yard.
const MAIN := Vector3(1.0, 10.4, 7.1)
const FORE := Vector3(3.95, 7.7, 5.5)
const MIZZEN := Vector3(-3.7, 8.2, 6.2)
const CHEST := Vector3(-1.05, DECK, -1.75)


func _init() -> void:
	super()
	beam = 1.9
	hatch = Rect2()
	helm = Vector3(0.75, CASTLE, -3.3)
	bow_hand = Vector3(-0.75, DECK, 3.0)
	lantern = Vector3(0.0, 4.0, -5.75)
	wake = 0.55
	tall = 0.5
	mast_breaks = Vector3(8.0, MAIN.x - 1.0, MAIN.x + 1.0)
	figure = Vector3(0, 1.72, 6.5)
	figure_box = AABB(Vector3(-0.7, 1.7, 5.95), Vector3(1.4, 1.0, 1.5))
	lamps = [Vector3(0, 3.75, stern_end + 0.12)]
	lamp_boxes = [AABB(Vector3(-0.2, 3.76, stern_end - 0.1), Vector3(0.4, 0.4, 0.44))]
	board = Vector3(2.12, stern_end - 0.12, 1.8)


func side(y: float, z: float) -> float:
	var w := super.side(y, z)
	# a longer, sharper bow
	return w * (1.0 - 0.12 * smoothstep(1.5, 4.5, z))


func paint(y: float, z: float, row: int) -> Color:
	if z < CASTLE_FROM + 0.9 and y > 1.6:
		return BRASS if absf(y - 2.1) < 0.08 or y > 2.5 else BLUES[row % 3]
	if absf(y - 0.75) < 0.08 or absf(y - 1.5) < 0.08:
		return BRASS
	if y > 0.8 and y < 1.45:
		return BLUES[row % 3]
	return PLANKS[row % 3]


func fittings(m: MeshBuilder, k: float) -> void:
	# a small hatch with a grating
	m.box(Vector3(-0.6, DECK, -0.75), Vector3(0.6, DECK + 0.16, 0.35), RAIL)
	m.box(Vector3(-0.48, DECK + 0.16, -0.63), Vector3(0.48, DECK + 0.17, 0.23), DARK)
	for i: int in 4:
		m.box(Vector3(-0.42 + i * 0.25, DECK + 0.15, -0.63), Vector3(-0.32 + i * 0.25, DECK + 0.2, 0.23), PLANKS[2])
	if k < 0.7:
		return
	_front(m)
	_stern_rail(m)
	_cabin(m)
	_rudder(m)
	if k < 0.85:
		return
	_post(m)
	_anchors(m)
	_swallow(m)


func _stern_rail(m: MeshBuilder) -> void:
	var from := CASTLE + 0.3
	for s: int in [-1, 1]:
		var last := Vector3.INF
		for i: int in 7:
			var z := lerpf(CASTLE_FROM - 0.1, stern_end + 0.12, i / 6.0)
			var p := Vector3(s * (half_width(CASTLE + 0.2, z) - 0.075), from + 0.4, z)
			m.box(Vector3(p.x - 0.05, from, z - 0.05), Vector3(p.x + 0.05, p.y, z + 0.05), PLANKS[0])
			if last != Vector3.INF:
				m.beam(last, p, 0.1, BRASS)
			last = p
	var w := half_width(CASTLE + 0.2, stern_end + 0.12) - 0.075
	m.box(Vector3(-w, from + 0.35, stern_end + 0.07), Vector3(w, from + 0.45, stern_end + 0.17), BRASS, true)
	for i: int in 5:
		var x := lerpf(-w, w, (i + 0.5) / 5.0)
		m.box(Vector3(x - 0.05, from, stern_end + 0.07), Vector3(x + 0.05, from + 0.36, stern_end + 0.17), PLANKS[0])
	# windows below, the lantern above
	var back := floorf(stern_at(1.8) / V) * V
	for i: int in 3:
		var x := (i - 1) * 0.72
		m.box(Vector3(x - 0.24, 1.62, back - 0.05), Vector3(x + 0.24, 2.05, back + 0.3), BRASS, true)
		m.box(Vector3(x - 0.17, 1.69, back - 0.08), Vector3(x + 0.17, 1.98, back), LIGHT)
	m.box(Vector3(-0.05, from + 0.4, stern_end + 0.07), Vector3(0.05, 3.75, stern_end + 0.17), IRON)
	_lamp(m, Vector3(0, 3.75, stern_end + 0.12))


func _cabin(m: MeshBuilder) -> void:
	var lo := Vector3(-0.75, CASTLE, -5.35)
	var hi := Vector3(0.75, CASTLE + 1.15, -4.2)
	m.box(lo, hi, PLANKS[1])
	for i: int in 3:
		m.box(Vector3(lo.x - 0.15 + i * 0.2, hi.y + i * 0.1, lo.z - 0.15), Vector3(hi.x + 0.15 - i * 0.2, hi.y + 0.1 + i * 0.1, hi.z + 0.15), RAIL if i % 2 else HULL[0])
	# a door towards the helm, lit windows on both sides
	m.box(Vector3(-0.25, CASTLE, hi.z), Vector3(0.25, CASTLE + 0.95, hi.z + 0.05), RAIL.darkened(0.2))
	m.box(Vector3(0.12, CASTLE + 0.45, hi.z + 0.05), Vector3(0.18, CASTLE + 0.53, hi.z + 0.08), BRASS)
	for s: int in [-1, 1]:
		var x := s * 0.75
		m.box(Vector3(x - 0.04, CASTLE + 0.42, -5.02), Vector3(x + 0.04, CASTLE + 0.92, -4.52), BRASS, true)
		m.box(Vector3(x - 0.06, CASTLE + 0.48, -4.96), Vector3(x + 0.06, CASTLE + 0.86, -4.58), LIGHT, true)
		m.box(Vector3(x - 0.08, CASTLE + 0.48, -4.8), Vector3(x + 0.08, CASTLE + 0.86, -4.74), BRASS, true)


## What makes it a post office: the letter chest, a table with a map, a spyglass and the pigeons.
func _post(m: MeshBuilder) -> void:
	var c := CHEST
	m.box(c + Vector3(-0.42, 0, -0.27), c + Vector3(0.42, 0.38, 0.27), HULL[1])
	m.box(c + Vector3(-0.42, 0.38, -0.27), c + Vector3(0.42, 0.52, 0.27), HULL[2])
	m.box(c + Vector3(-0.42, 0.52, -0.17), c + Vector3(0.42, 0.6, 0.17), HULL[2])
	for x: float in [-0.43, -0.05, 0.33]:
		m.box(c + Vector3(x, -0.0, -0.29), c + Vector3(x + 0.1, 0.54, 0.29), BRASS, true)
		m.box(c + Vector3(x, 0.5, -0.19), c + Vector3(x + 0.1, 0.62, 0.19), BRASS, true)
	m.box(c + Vector3(-0.09, 0.26, 0.27), c + Vector3(0.09, 0.46, 0.33), BRASS.lightened(0.15))
	# the map
	for x: float in [0.85, 1.4]:
		for z: float in [-0.35, 0.35]:
			m.box(Vector3(x - 0.04, DECK, z - 0.04), Vector3(x + 0.04, DECK + 0.62, z + 0.04), RAIL)
	m.box(Vector3(0.75, DECK + 0.62, -0.5), Vector3(1.5, DECK + 0.7, 0.5), PLANKS[0])
	m.box(Vector3(0.83, DECK + 0.7, -0.4), Vector3(1.42, DECK + 0.72, 0.4), PAPER)
	for spot: Array in [[0.95, -0.25, 0.2, 0.22], [1.12, 0.05, 0.22, 0.25]]:
		m.box(Vector3(spot[0], DECK + 0.72, spot[1]), Vector3(spot[0] + spot[2], DECK + 0.727, spot[1] + spot[3]), GREEN[2])
	m.box(Vector3(0.88, DECK + 0.72, 0.36), Vector3(1.4, DECK + 0.8, 0.44), PAPER.darkened(0.12), true)
	# the spyglass on its three legs
	var t := Vector3(-1.05, DECK, 2.1)
	for i: int in 3:
		var a := i * TAU / 3.0
		m.beam(t + Vector3(cos(a) * 0.24, 0, sin(a) * 0.24), t + Vector3(0, 0.75, 0), 0.06, RAIL)
	m.beam(t + Vector3(0.12, 0.72, -0.35), t + Vector3(-0.15, 0.95, 0.4), 0.13, BRASS)
	m.beam(t + Vector3(-0.15, 0.95, 0.4), t + Vector3(-0.22, 1.01, 0.62), 0.17, BRASS.darkened(0.15))
	# two pigeons in their coop
	var p := Vector3(0.95, DECK, 2.35)
	m.box(p + Vector3(-0.36, 0, -0.3), p + Vector3(0.36, 0.08, 0.3), HULL[1])
	m.box(p + Vector3(-0.4, 0.6, -0.34), p + Vector3(0.4, 0.68, 0.34), HULL[2], true)
	for i: int in 5:
		for s: int in [-1, 1]:
			var x := -0.32 + i * 0.16
			m.box(p + Vector3(x - 0.02, 0.08, s * 0.27 - 0.02), p + Vector3(x + 0.02, 0.6, s * 0.27 + 0.02), HULL[2])
			if i < 4:
				m.box(p + Vector3(s * 0.33 - 0.02, 0.08, -0.2 + i * 0.13), p + Vector3(s * 0.33 + 0.02, 0.6, -0.16 + i * 0.13), HULL[2])
	for s: int in [-1, 1]:
		var at := p + Vector3(s * 0.15, 0.08, 0.04 * s)
		var grey := Color("#aab2bd", 0.0) if s > 0 else Color("#e9ebee", 0.0)
		m.box(at + Vector3(-0.07, 0.04, -0.13), at + Vector3(0.07, 0.19, 0.1), grey)
		m.box(at + Vector3(-0.05, 0.17, 0.05), at + Vector3(0.05, 0.29, 0.15), grey.darkened(0.15))
		m.box(at + Vector3(-0.02, 0.2, 0.15), at + Vector3(0.02, 0.23, 0.2), BRASS)


## The golden swallow under the bowsprit, on its scroll.
func _swallow(m: MeshBuilder) -> void:
	for i: int in 5:
		var y := 0.75 + i * 0.24
		var z := bow_at(y) + 0.12 + 0.05 * i
		m.box(Vector3(-0.08, y, z - 0.12), Vector3(0.08, y + 0.26, z + 0.12), BRASS, true)
	m.beam(Vector3(0, 2.0, 6.1), Vector3(0, 2.35, 7.0), 0.24, BRASS.lightened(0.1))
	m.box(Vector3(-0.12, 2.3, 6.9), Vector3(0.12, 2.54, 7.14), BRASS.lightened(0.18))
	m.box(Vector3(-0.04, 2.38, 7.14), Vector3(0.04, 2.45, 7.28), BRASS.darkened(0.2))
	for s: int in [-1, 1]:
		# wings laid back, a forked tail
		m.beam(Vector3(s * 0.12, 2.25, 6.75), Vector3(s * 0.62, 2.42, 6.05), 0.13, BRASS)
		m.beam(Vector3(s * 0.12, 2.18, 6.6), Vector3(s * 0.45, 2.3, 5.95), 0.12, BRASS.darkened(0.08))
		m.beam(Vector3(s * 0.05, 2.0, 6.2), Vector3(s * 0.16, 1.75, 5.85), 0.09, BRASS)


func rigging(k: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var masts: Array[Vector3] = [MAIN, FORE, MIZZEN]
	for i: int in 3:
		var mast := masts[i]
		if k < i * 0.2:
			continue
		var from := CASTLE if mast == MIZZEN else DECK
		var high := lerpf(from + 1.5, mast.y, clampf((k - i * 0.2) * 2.5, 0.0, 1.0))
		var thick := 0.15 if i == 0 else 0.11
		m.box(Vector3(-thick, from, mast.x - thick), Vector3(thick, high, mast.x + thick), MAST)
		m.box(Vector3(-thick - 0.12, from, mast.x - thick - 0.12), Vector3(thick + 0.12, from + 0.12, mast.x + thick + 0.12), FRAME_DARK)
		for y: float in [mast.z - 0.2, mast.y - 1.1]:
			if y < high:
				m.box(Vector3(-thick - 0.05, y, mast.x - thick - 0.05), Vector3(thick + 0.05, y + 0.16, mast.x + thick + 0.05), ROPE, true)
		if k < 0.7 or i == 2:
			continue
		for s: int in [-1, 1]:
			var feet: Array[Vector3] = []
			var to := Vector3(s * 0.14, mast.y - 1.05, mast.x - 0.05)
			for n: int in 4 - i:
				var z := mast.x - 1.1 + n * 0.36
				var at := Vector3(s * (side(1.6, z) + 0.05), 1.75, z)
				feet.append(at)
				m.beam(at, to, 0.045, ROPE)
				m.box(at - Vector3(0.05, 0.3, 0.06), at + Vector3(0.05, 0.12, 0.06), FRAME_DARK, true)
			for r: int in 8 - i * 2:
				var t := 0.09 + r * 0.1
				m.beam(feet[0].lerp(to, t), feet[-1].lerp(to, t), 0.03, ROPE)
	if k >= 0.4:
		m.beam(Vector3(0, 1.9, 4.6), Vector3(0, 3.1, 7.9), 0.2, MAST)
	if k >= 0.8:
		m.beam(Vector3(0, 3.0, 7.7), Vector3(0, FORE.y - 0.4, FORE.x), 0.045, ROPE)
		m.beam(Vector3(0, FORE.y - 0.5, FORE.x), Vector3(0, MAIN.y - 1.0, MAIN.x), 0.045, ROPE)
		m.beam(Vector3(0, MAIN.y - 1.0, MAIN.x), Vector3(0, MIZZEN.y - 0.5, MIZZEN.x), 0.045, ROPE)
		for s: int in [-1, 1]:
			m.beam(Vector3(s * 1.2, CASTLE + 0.6, stern_end + 0.4), Vector3(0, MIZZEN.y - 0.5, MIZZEN.x), 0.04, ROPE)
	return m.build()


func rig() -> ShipRig:
	return CaravelRig.new()


## A full mailbag with letters looking out of it, beside the chest.
static func bag() -> ArrayMesh:
	var m := MeshBuilder.new()
	var at := CHEST + Vector3(0.95, 0, 0.05)
	var cloth := Color("#b98a55", 0.0)
	m.box(at + Vector3(-0.27, 0, -0.22), at + Vector3(0.27, 0.42, 0.22), cloth)
	m.box(at + Vector3(-0.22, 0.42, -0.17), at + Vector3(0.22, 0.54, 0.17), cloth.lightened(0.08))
	m.box(at + Vector3(-0.23, 0.38, -0.19), at + Vector3(0.23, 0.43, 0.19), ROPE, true)
	for i: int in 3:
		var x := -0.16 + i * 0.12
		m.box(at + Vector3(x, 0.5, -0.1 + 0.07 * (i % 2)), at + Vector3(x + 0.16, 0.7 + 0.05 * (i % 2), -0.07 + 0.07 * (i % 2)), PAPER.darkened(0.05 * i))
	# a sealed one on its front
	m.box(at + Vector3(-0.13, 0.14, 0.22), at + Vector3(0.13, 0.31, 0.235), PAPER)
	m.box(at + Vector3(-0.035, 0.19, 0.235), at + Vector3(0.035, 0.26, 0.25), BRASS)
	return m.build()
