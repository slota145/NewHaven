class_name GalleonLook
extends HullLook
## The royal galleon (assets/concepts/ships/galleon_sheet_v01.jpg, galleon_details_v01.jpg): 28 m from the stern to the
## stem, a forecastle, two raised decks behind, three masts, a golden sea horse at the bow, a gallery and three golden
## lanterns at the stern.

const DECK := 2.4
const FORE_DECK := 3.6
const STERN_DECK := 4.2
const POOP := 5.3
const FORE_FROM := 7.2
const STERN_FROM := -5.4
const POOP_FROM := -10.0
const BEAM := 3.8
const BLUE := ShipMesh.BLUE
const GOLD_LIGHT := ShipMesh.GOLD_LIGHT
## Masts: place along the ship, top, height of the crow's nest.
const MAIN := Vector3(-1.0, 23.0, 12.6)
const FORE := Vector3(8.6, 19.4, 10.9)
const MIZZEN := Vector3(-8.4, 14.6, 0.0)
const BOWSPRIT := Vector3(0, 8.3, 19.4)
const HOLD_FLOOR := 1.3


func _init() -> void:
	foot = -2.95
	sun = Vector3(0, 5.75, 15.6)
	sun_size = 1.2
	keel = -2.7
	stern_end = -13.9
	bow_end = 12.6
	keel_ends = Vector2(-11.9, 8.6)
	highest = 5.9
	ribs = 34
	hatch = Rect2(-1.2, 1.0, 2.4, 2.6)
	helm = Vector3(0, STERN_DECK, -7.5)
	bow_hand = Vector3(1.5, FORE_DECK, 9.8)
	more_hands = [Vector3(-1.8, DECK, -1.9), Vector3(1.9, DECK, -4.2), Vector3(2.4, DECK, 4.4), Vector3(-1.6, DECK, 6.2), Vector3(1.4, POOP, -11.6)]
	nest = Vector3(0.52, MAIN.z + 0.06, MAIN.x)
	capstan = Vector3(0, DECK, -3.3)
	lantern = Vector3(0, 8.0, -14.1)
	rail = 3.3
	tie_ends = Vector2(10.0, -11.5)
	wake = 1.35
	tall = 11.0
	name_width = 3.2
	gun_eye = Vector3(0.5, 7.0, 4.2)
	mast_breaks = Vector3(14.6, -2.9, 1.6)
	mast_ropes = Vector2(-15.0, 7.6)
	loose_ropes = Vector2.ZERO
	streamer = Vector3(0, MIZZEN.y, MIZZEN.x)
	boards_at = Vector2(4.15, 5.35)
	board_ends = Vector2(-8.6, 13.4)
	keel_from = -8.5
	keel_to = 8.0
	seaward = 7.2
	figure = Vector3(0, 3.35, 14.85)
	figure_size = 1.6
	figure_box = AABB(Vector3(-0.8, 2.6, 14.32), Vector3(1.6, 2.6, 2.2))
	lamps = [Vector3(-1.75, 6.8, stern_end - 0.2), Vector3(0, 7.0, stern_end - 0.2), Vector3(1.75, 6.8, stern_end - 0.2)]
	lamp_size = 1.7
	lamp_boxes = [AABB(Vector3(-2.3, 6.79, stern_end - 0.6), Vector3(4.6, 1.7, 0.9))]
	board = Vector3(4.6, stern_end - 0.22, 4.4)


# --- lines ----------------------------------------------------------------------------------------------------

func bow_at(y: float) -> float:
	return lerpf(8.6, 12.6, smoothstep(keel, 2.8, y))


func stern_at(y: float) -> float:
	return lerpf(-11.8, -12.4, clampf((y - keel) / 2.9, 0.0, 1.0)) if y < 0.2 else lerpf(-12.4, -13.9, clampf((y - 0.2) / 2.5, 0.0, 1.0))


func side(y: float, z: float) -> float:
	var bow := bow_at(y)
	if z > bow or z < stern_at(y):
		return 0.0
	var w := BEAM
	if z > 1.5:
		w *= pow(1.0 - pow((z - 1.5) / (bow - 1.5), 2.5), 0.58)
	elif z < -4.5:
		var t := (-4.5 - z) / 9.4
		w -= t * 0.75 if y > 0.0 else t * t * lerpf(0.75, 3.3, clampf(-y / 1.8, 0.0, 1.0))
	if y < 0.0:
		w *= sqrt(maxf(1.0 - pow(-y / 2.85, 2.7), 0.0))
	else:
		w *= 1.0 - 0.045 * maxf(y - 1.5, 0.0)
	return maxf(w, V)


func deck(z: float) -> float:
	return POOP if z < POOP_FROM else STERN_DECK if z < STERN_FROM else FORE_DECK if z > FORE_FROM else DECK


func top(z: float) -> float:
	if z < POOP_FROM:
		return 5.9
	if z < STERN_FROM:
		return 4.8
	return 4.2 if z > FORE_FROM else 3.3


func paint(y: float, z: float, row: int) -> Color:
	if absf(y - 0.75) < 0.08 or absf(y - 1.65) < 0.08:
		return GOLD
	if y > 0.8 and y < 1.6:
		return BLUE.lightened(0.04 * (row % 3))
	var high := top(z)
	if high > 4.0:
		if y > high - 0.2 or absf(y - (high - 1.05)) < 0.08:
			return GOLD
		if y > high - 1.05:
			return BLUE.lightened(0.04 * (row % 3))
	elif y > high - 0.2:
		return RAIL
	return HULL[row % 3]


# --- on board -------------------------------------------------------------------------------------------------

func fittings(m: MeshBuilder, k: float) -> void:
	_hatch(m, DECK, HOLD_FLOOR)
	_bulkheads(m)
	if k < 0.7:
		return
	_balusters(m)
	_stern(m)
	_sides(m)
	if k < 0.85:
		return
	_deck_things(m)
	_beak(m)


## The fronts of the raised decks, with doors, small windows and stairs.
func _bulkheads(m: MeshBuilder) -> void:
	for wall: Array in [[STERN_FROM, DECK, STERN_DECK, 1], [POOP_FROM, STERN_DECK, POOP, 1], [FORE_FROM, DECK, FORE_DECK, -1]]:
		var z: float = wall[0]
		var low: float = wall[1]
		var high: float = wall[2]
		var s: int = wall[3]
		var w := half_width(high, z) - V
		m.box(Vector3(-w, low, z - 0.1), Vector3(w, high + 0.02, z + 0.1), HULL[1])
		m.box(Vector3(-w, high - 0.12, z - 0.14), Vector3(w, high + 0.06, z + 0.14), GOLD, true)
		var steps := roundi((high - low) / 0.3)
		for side_: int in [-1, 1]:
			var x := side_ * (w - 0.65)
			for i: int in steps:
				var far := (steps - i) * 0.3
				m.box(Vector3(x - 0.5, low, minf(z + s * 0.1, z + s * (0.1 + far))), Vector3(x + 0.5, low + (i + 1) * (high - low) / steps, maxf(z + s * 0.1, z + s * (0.1 + far))), ShipMesh.DECK_COLORS[i % 3])
	# the captain's door between two lit windows
	var d := STERN_FROM + 0.1
	m.box(Vector3(-0.5, DECK, d), Vector3(0.5, DECK + 1.55, d + 0.05), GOLD)
	m.box(Vector3(-0.4, DECK, d + 0.03), Vector3(0.4, DECK + 1.45, d + 0.08), RAIL.darkened(0.2))
	m.box(Vector3(0.2, DECK + 0.65, d + 0.08), Vector3(0.28, DECK + 0.75, d + 0.13), GOLD_LIGHT)
	for s: int in [-1, 1]:
		_window(m, Vector3(s * 1.15, DECK + 1.0, d), Vector3.BACK, 0.5, 0.62)
	m.box(Vector3(-0.35, DECK, FORE_FROM - 0.15), Vector3(0.35, FORE_DECK - 0.15, FORE_FROM - 0.1), RAIL.darkened(0.25))


## A lit window in a golden frame, looking along `out` (an axis).
static func _window(m: MeshBuilder, at: Vector3, out: Vector3, wide: float, high: float) -> void:
	var across := Vector3(absf(out.z), 0, absf(out.x))
	var half := across * wide * 0.5 + Vector3(0, high * 0.5, 0)
	var thick := out.abs() * 0.06
	m.box(at - half - thick, at + half + thick, GOLD, true)
	var inner := across * (wide * 0.5 - 0.08) + Vector3(0, high * 0.5 - 0.08, 0)
	m.box(at - inner - thick * 1.5, at + inner + thick * 1.5, LIGHT, true)
	m.box(at - across * 0.03 - Vector3(0, high * 0.5 - 0.05, 0) - thick * 2.0, at + across * 0.03 + Vector3(0, high * 0.5 - 0.05, 0) + thick * 2.0, GOLD, true)
	m.box(at - across * (wide * 0.5 - 0.05) - Vector3(0, 0.03, 0) - thick * 2.0, at + across * (wide * 0.5 - 0.05) + Vector3(0, 0.03, 0) + thick * 2.0, GOLD, true)


## Railings around the raised decks.
func _balusters(m: MeshBuilder) -> void:
	for part_: Array in [[POOP_FROM - 0.1, stern_end + 0.15, 5.9], [STERN_FROM - 0.1, POOP_FROM + 0.1, 4.8], [FORE_FROM + 0.1, 11.9, 4.2]]:
		var from: float = part_[0]
		var to: float = part_[1]
		var y: float = part_[2]
		var n := ceili(absf(to - from) / 0.55)
		for s: int in [-1, 1]:
			var last := Vector3.INF
			for i: int in n + 1:
				var z := lerpf(from, to, i / float(n))
				var p := Vector3(s * maxf(half_width(y - 0.1, z) - 0.09, 0.05), y + 0.55, z)
				m.box(Vector3(p.x - 0.05, y, z - 0.05), Vector3(p.x + 0.05, p.y, z + 0.05), HULL[2])
				if last != Vector3.INF:
					m.beam(last, p, 0.13, GOLD)
				last = p
	# across: before the helm and the poop, with gaps for the stairs, and at the very back
	for row: Array in [[STERN_FROM - 0.05, STERN_DECK, 1.95], [POOP_FROM - 0.05, POOP, 1.7], [FORE_FROM + 0.05, FORE_DECK, 1.7], [stern_end + 0.12, 5.9, 2.35]]:
		var w: float = row[2]
		var y: float = row[1]
		var tall_ := 0.55 if y == 5.9 else 0.85
		for i: int in 9:
			var x := lerpf(-w, w, i / 8.0)
			m.box(Vector3(x - 0.05, y, row[0] - 0.05), Vector3(x + 0.05, y + tall_, row[0] + 0.05), HULL[2])
		m.box(Vector3(-w - 0.06, y + tall_ - 0.06, row[0] - 0.08), Vector3(w + 0.06, y + tall_ + 0.07, row[0] + 0.08), GOLD, true)


## The back: windows over a golden gallery, the painted board with its sun, the lanterns and the rudder.
func _stern(m: MeshBuilder) -> void:
	var z := stern_end - 0.05
	# the gallery
	m.box(Vector3(-2.95, 2.75, z - 0.75), Vector3(2.95, 2.95, z + 0.2), HULL[0], true)
	m.box(Vector3(-3.0, 2.7, z - 0.8), Vector3(3.0, 2.82, z + 0.1), GOLD, true)
	for i: int in 15:
		var x := lerpf(-2.85, 2.85, i / 14.0)
		m.box(Vector3(x - 0.06, 2.95, z - 0.76), Vector3(x + 0.06, 3.5, z - 0.64), GOLD if i % 2 else GOLD_LIGHT)
	m.box(Vector3(-3.0, 3.48, z - 0.8), Vector3(3.0, 3.62, z - 0.58), GOLD, true)
	for i: int in 4:
		m.box(Vector3(-2.4 + i * 1.5, 2.3, z - 0.5), Vector3(-2.2 + i * 1.5, 2.72, z + 0.1), GOLD, true)
	for i: int in 3:
		_window(m, Vector3((i - 1) * 1.45, 3.95, z), Vector3.FORWARD, 1.0, 1.15)
	# blue with a golden sun between two scrolls, rounded at its top
	for i: int in 4:
		var w := 2.6 - 0.32 * i * i * 0.5
		m.box(Vector3(-w, 4.75 + i * 0.45, z - 0.06), Vector3(w, 5.2 + i * 0.45, z + 0.12), BLUE)
		m.box(Vector3(-w - 0.1, 5.1 + i * 0.45, z - 0.1), Vector3(w + 0.1, 5.24 + i * 0.45, z + 0.14), GOLD, true)
		if i:
			continue
		m.box(Vector3(-w - 0.1, 4.62, z - 0.1), Vector3(w + 0.1, 4.78, z + 0.1), GOLD, true)
	var c := Vector3(0, 5.75, z - 0.1)
	m.box(c - Vector3(0.34, 0.34, 0.08), c + Vector3(0.34, 0.34, 0.08), GOLD_LIGHT, true)
	for i: int in 8:
		var a := i * PI / 4.0
		var p := c + Vector3(cos(a), sin(a), 0) * (0.62 if i % 2 == 0 else 0.56)
		m.box(p - Vector3(0.1, 0.1, 0.06), p + Vector3(0.1, 0.1, 0.06), GOLD, true)
	for s: int in [-1, 1]:
		for spot: Array in [[1.05, 5.6, 0.28, 0.12], [1.35, 5.72, 0.12, 0.3], [1.6, 5.86, 0.3, 0.1], [1.75, 5.5, 0.12, 0.24]]:
			var at := Vector3(s * float(spot[0]), spot[1], z - 0.08)
			m.box(at - Vector3(float(spot[2]) * 0.5, float(spot[3]) * 0.5, 0.05), at + Vector3(float(spot[2]) * 0.5, float(spot[3]) * 0.5, 0.05), GOLD, true)
	for i: int in 3:
		_great_lantern(m, Vector3((i - 1) * 1.75, 6.5 if i % 2 == 0 else 6.65, z - 0.15), 1.0 if i % 2 == 0 else 1.25)
	# two small windows low down, the rudder with its irons
	for s: int in [-1, 1]:
		_window(m, Vector3(s * 1.35, 2.0, stern_at(1.8) - 0.03), Vector3.FORWARD, 0.5, 0.5)
	m.box(Vector3(-0.13, foot + 0.05, -13.3), Vector3(0.13, 0.7, -11.9), HULL[1], true)
	m.box(Vector3(-0.11, 0.7, -13.75), Vector3(0.11, 2.6, -12.9), HULL[1], true)
	for y: float in [-2.0, -0.7, 0.5, 1.6]:
		m.box(Vector3(-0.16, y, -13.1 if y < 0.6 else -13.6), Vector3(0.16, y + 0.12, -11.8 if y < 0.6 else -12.8), IRON, true)


static func _great_lantern(m: MeshBuilder, at: Vector3, size: float) -> void:
	m.box(at + Vector3(-0.06, -0.6, -0.06), at + Vector3(0.06, 0.3, 0.06), GOLD)
	for part_: Array in [[0.3, 0.38, 0.2, GOLD], [0.38, 0.9, 0.24, LIGHT], [0.9, 1.0, 0.32, GOLD], [1.0, 1.12, 0.22, GOLD_LIGHT], [1.12, 1.32, 0.08, GOLD]]:
		var w := float(part_[2]) * size
		m.box(at + Vector3(-w, float(part_[0]) * size, -w), at + Vector3(w, float(part_[1]) * size, w), part_[3], true)
	for x: float in [-0.24, 0.24]:
		for z: float in [-0.24, 0.24]:
			m.box(at + Vector3(x * size - 0.035, 0.38 * size, z * size - 0.035), at + Vector3(x * size + 0.035, 0.9 * size, z * size + 0.035), GOLD)


## Along the sides: galleries, windows, the ladder, anchors and the boards the shrouds are tied to.
func _sides(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		# the gallery by the captain's cabin
		var x := s * half_width(4.0, -12.0)
		var lo := Vector3(minf(x - s * 0.3, x + s * 0.55), 2.95, -13.6)
		var hi := Vector3(maxf(x - s * 0.3, x + s * 0.55), 4.75, -10.9)
		m.box(lo, hi, BLUE, true)
		for y: float in [2.85, 3.55, 4.7]:
			m.box(Vector3(lo.x - 0.06, y, lo.z - 0.06), Vector3(hi.x + 0.06, y + 0.14, hi.z + 0.06), GOLD, true)
		m.box(Vector3(lo.x + 0.15, 2.45, lo.z + 0.4), Vector3(hi.x - 0.15, 2.88, hi.z - 0.4), GOLD, true)
		for i: int in 3:
			_window(m, Vector3(x + s * 0.55, 4.18, -13.05 + i * 0.8), Vector3(s, 0, 0), 0.6, 0.8)
		for i: int in 8:
			m.box(Vector3(x + s * 0.55 - 0.06, 2.95, -13.45 + i * 0.34), Vector3(x + s * 0.55 + 0.06, 3.56, -13.33 + i * 0.34), GOLD)
		# little square windows above the blue belt
		for z: float in [-9.2, -7.4, -3.4, 1.4, 3.4, 5.6]:
			var w := half_width(2.2, z)
			m.box(Vector3(s * w - 0.05, 1.98, z - 0.25), Vector3(s * w + 0.05, 2.48, z + 0.25), RAIL, true)
			m.box(Vector3(s * w - 0.08, 2.05, z - 0.17), Vector3(s * w + 0.08, 2.41, z + 0.17), LIGHT if z < -6.0 else DARK, true)
		# steps up the side
		for i: int in 8:
			var y := 0.35 + i * 0.36
			var w := half_width(y, 0.55)
			m.box(Vector3(s * w - 0.08, y, 0.2), Vector3(s * w + 0.08, y + 0.09, 0.9), RAIL, true)
		# boards for the shrouds of both masts
		for mast: Vector3 in [MAIN, FORE]:
			for i: int in 5:
				var z := mast.x - 2.0 + i * 0.5
				var w := half_width(3.0, z)
				m.box(Vector3(s * (w + 0.12) - 0.2, 2.9, z - 0.26), Vector3(s * (w + 0.12) + 0.2, 3.02, z + 0.26), FRAME_DARK, true)
				m.box(Vector3(s * (w + 0.25) - 0.05, 2.35, z - 0.04), Vector3(s * (w + 0.25) + 0.05, 2.95, z + 0.04), IRON, true)
		# the anchor
		var z := 10.4
		var w := half_width(2.4, z) + 0.14
		m.box(Vector3(s * w - 0.07, 0.9, z - 0.08), Vector3(s * w + 0.07, 2.9, z + 0.08), IRON, true)
		m.box(Vector3(s * w - 0.07, 0.85, z - 0.65), Vector3(s * w + 0.07, 1.05, z + 0.65), IRON, true)
		for e: float in [-0.72, 0.56]:
			m.box(Vector3(s * w - 0.07, 1.0, z + e), Vector3(s * w + 0.07, 1.35, z + e + 0.16), IRON, true)
		m.box(Vector3(s * w - 0.08, 2.55, z - 0.45), Vector3(s * w + 0.08, 2.7, z + 0.45), RAIL, true)


func _deck_things(m: MeshBuilder) -> void:
	# the wheel
	var at := Vector3(0, STERN_DECK + 0.95, -6.75)
	m.box(Vector3(-0.14, STERN_DECK, -7.05), Vector3(0.14, STERN_DECK + 0.95, -6.8), RAIL)
	for i: int in 8:
		var a := i * PI / 4.0
		var d := Vector3(cos(a), sin(a), 0)
		var e := Vector3(cos(a + PI / 4.0), sin(a + PI / 4.0), 0)
		m.beam(at, at + d * 0.72, 0.07, RAIL)
		m.beam(at + d * 0.5, at + e * 0.5, 0.1, HULL[2])
	m.box(at - Vector3(0.1, 0.1, 0.12), at + Vector3(0.1, 0.1, 0.1), GOLD, true)
	# two gratings, one on each side of the open hold
	for z: float in [4.5, 0.0]:
		var long := 1.7 if z > 1.0 else 0.7
		m.box(Vector3(-0.95, DECK, z), Vector3(0.95, DECK + 0.18, z + long), RAIL)
		m.box(Vector3(-0.82, DECK + 0.18, z + 0.12), Vector3(0.82, DECK + 0.19, z + long - 0.12), DARK)
		for i: int in 6:
			m.box(Vector3(-0.78 + i * 0.28, DECK + 0.18, z + 0.12), Vector3(-0.68 + i * 0.28, DECK + 0.23, z + long - 0.12), HULL[2])
		for i: int in floori(long / 0.3):
			m.box(Vector3(-0.82, DECK + 0.18, z + 0.18 + i * 0.3), Vector3(0.82, DECK + 0.24, z + 0.27 + i * 0.3), HULL[0])
	# the rowing boat on its chocks
	var b := Vector3(2.35, DECK, 5.6)
	for i: int in 9:
		var z := -1.3 + i * 0.325
		var w := 0.5 * sqrt(maxf(1.0 - pow(absf(z) / 1.5, 2.4), 0.05))
		m.box(b + Vector3(-w, 0.14, z - 0.165), b + Vector3(w, 0.24, z + 0.165), HULL[0], true)
		for s: int in [-1, 1]:
			m.box(b + Vector3(s * w - 0.05, 0.2, z - 0.165), b + Vector3(s * w + 0.05, 0.62, z + 0.165), BLUE if i % 8 else HULL[2], true)
	for z: float in [-0.6, 0.35]:
		m.box(b + Vector3(-0.48, 0.42, z), b + Vector3(0.48, 0.49, z + 0.22), ShipMesh.DECK_COLORS[0], true)
	# barrels, a bell on its frame, the ship's bench on the poop, coils of rope
	for p: Vector3 in [Vector3(-2.9, DECK, -4.6), Vector3(-2.25, DECK, -4.75), Vector3(1.75, FORE_DECK, 8.0)]:
		_barrel(m, p, 0.28, 0.78)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.4 - 0.06, FORE_DECK, 7.55), Vector3(s * 0.4 + 0.06, FORE_DECK + 1.2, 7.67), RAIL)
		m.box(Vector3(s * 1.5 - 0.3, FORE_DECK, 10.6 - 0.3), Vector3(s * 1.5 + 0.3, FORE_DECK + 0.16, 10.6 + 0.3), ROPE)
	m.box(Vector3(-0.5, FORE_DECK + 1.15, 7.52), Vector3(0.5, FORE_DECK + 1.27, 7.7), RAIL, true)
	m.box(Vector3(-0.17, FORE_DECK + 0.75, 7.44), Vector3(0.17, FORE_DECK + 1.1, 7.78), GOLD_LIGHT, true)
	m.box(Vector3(-0.22, FORE_DECK + 0.7, 7.39), Vector3(0.22, FORE_DECK + 0.8, 7.83), GOLD, true)
	m.box(Vector3(-1.2, POOP + 0.32, -13.3), Vector3(1.2, POOP + 0.42, -12.85), HULL[2], true)
	for x: float in [-1.05, 0.95]:
		m.box(Vector3(x, POOP, -13.25), Vector3(x + 0.1, POOP + 0.34, -12.9), RAIL)


## The head of the ship: a golden sea horse carried forwards by curved rails, its tail curled under them.
func _beak(m: MeshBuilder) -> void:
	m.beam(Vector3(0, 2.0, 12.3), Vector3(0, 3.0, 15.0), 0.4, HULL[1])
	m.beam(Vector3(0, 2.75, 12.4), Vector3(0, 3.35, 14.7), 0.34, HULL[0])
	for s: int in [-1, 1]:
		for rail_: Array in [[3.75, 4.0, 0.16], [3.0, 3.3, 0.14]]:
			var last := Vector3(s * half_width(3.0, 11.3), rail_[0], 11.3)
			for i: int in range(1, 9):
				var t := i / 8.0
				var p := Vector3(s * lerpf(half_width(3.0, 11.3), 0.16, pow(t, 0.8)), float(rail_[0]) - 0.45 * sin(PI * t) + (float(rail_[1]) - float(rail_[0])) * t, lerpf(11.3, 14.9, t))
				m.beam(last, p, rail_[2], GOLD)
				if i % 2 == 0 and rail_[0] == 3.75:
					m.beam(p, Vector3(p.x, p.y - 0.62, p.z), 0.09, GOLD)
				last = p
	# chest, neck, head and crest
	var g := GOLD_LIGHT
	m.box(Vector3(-0.26, 2.7, 14.7), Vector3(0.26, 3.5, 15.35), GOLD, true)
	m.box(Vector3(-0.22, 3.4, 14.85), Vector3(0.22, 4.0, 15.4), g, true)
	m.box(Vector3(-0.19, 3.9, 15.0), Vector3(0.19, 4.45, 15.5), g, true)
	m.box(Vector3(-0.2, 4.35, 15.05), Vector3(0.2, 4.85, 15.65), g, true)
	m.box(Vector3(-0.14, 4.32, 15.6), Vector3(0.14, 4.62, 16.05), GOLD, true)
	m.box(Vector3(-0.16, 4.28, 15.95), Vector3(0.16, 4.52, 16.15), g, true)
	for i: int in 5:
		m.box(Vector3(-0.07, 3.35 + i * 0.32, 14.62 + i * 0.09), Vector3(0.07, 3.62 + i * 0.32, 14.92 + i * 0.09), GOLD, true)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.15 - 0.06, 4.8, 15.1), Vector3(s * 0.15 + 0.06, 5.05, 15.25), GOLD, true)
		m.box(Vector3(s * 0.21 - 0.03, 4.58, 15.42), Vector3(s * 0.21 + 0.03, 4.7, 15.54), DARK, true)
		m.beam(Vector3(s * 0.22, 3.3, 15.0), Vector3(s * 0.75, 3.7, 14.4), 0.16, GOLD)  # fins
		m.beam(Vector3(s * 0.22, 3.05, 14.9), Vector3(s * 0.6, 3.25, 14.35), 0.13, GOLD)
	var tail: Array[Vector2] = [Vector2(2.75, 14.9), Vector2(2.3, 14.5), Vector2(1.9, 13.9), Vector2(1.55, 13.2), Vector2(1.2, 12.75), Vector2(0.75, 12.6), Vector2(0.5, 12.85), Vector2(0.65, 13.15), Vector2(0.9, 13.1)]
	for i: int in tail.size() - 1:
		m.beam(Vector3(0, tail[i].x, tail[i].y), Vector3(0, tail[i + 1].x, tail[i + 1].y), 0.42 - i * 0.03, GOLD if i % 2 else g)


# --- masts ----------------------------------------------------------------------------------------------------

func rigging(k: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var masts: Array[Vector3] = [MAIN, FORE, MIZZEN]
	for i: int in 3:
		var mast := masts[i]
		var grown := clampf((k - i * 0.18) * 2.4, 0.0, 1.0)
		if grown <= 0.0:
			continue
		var from := deck(mast.x)
		var high := lerpf(from + 1.5, mast.y, grown)
		var thick := 0.26 if i == 0 else 0.23 if i == 1 else 0.17
		var middle := mast.z if mast.z > 0.0 else 9.8
		m.box(Vector3(-thick, from, mast.x - thick), Vector3(thick, minf(high, middle + 0.6), mast.x + thick), MAST)
		m.box(Vector3(-thick - 0.16, from, mast.x - thick - 0.16), Vector3(thick + 0.16, from + 0.16, mast.x + thick + 0.16), FRAME_DARK)
		if high > middle:
			var thin := thick * 0.68
			m.box(Vector3(-thin, middle, mast.x - thin), Vector3(thin, high, mast.x + thin), MAST)
		for y: float in [from + 1.6, from + 3.6, middle - 1.0]:
			if y < high:
				m.box(Vector3(-thick - 0.05, y, mast.x - thick - 0.05), Vector3(thick + 0.05, y + 0.14, mast.x + thick + 0.05), IRON, true)
		if grown >= 1.0:
			m.box(Vector3(-0.2, mast.y, mast.x - 0.2), Vector3(0.2, mast.y + 0.2, mast.x + 0.2), GOLD, true)
		if k > 0.5 and mast.z > 0.0:
			_nest(m, Vector3(0, mast.z, mast.x), 0.95 if i == 0 else 0.8)
		if k > 0.7:
			_shrouds(m, mast, i)
	if k >= 0.4:
		m.beam(Vector3(0, 3.9, 10.6), BOWSPRIT, 0.36, MAST)
		m.box(Vector3(-0.24, 5.6, 14.1), Vector3(0.24, 6.1, 14.35), ROPE, true)
	if k >= 0.85:
		for stay: Array in [[BOWSPRIT + Vector3(0, -0.1, -0.5), Vector3(0, FORE.y - 0.9, FORE.x)], [Vector3(0, 6.7, 15.8), Vector3(0, FORE.z - 0.4, FORE.x)],
				[Vector3(0, FORE.z - 0.2, FORE.x), Vector3(0, MAIN.y - 1.2, MAIN.x)], [Vector3(0, FORE_DECK + 0.4, FORE.x - 0.6), Vector3(0, MAIN.z - 0.4, MAIN.x)],
				[Vector3(0, STERN_DECK + 1.0, STERN_FROM), Vector3(0, 9.6, MIZZEN.x)], [Vector3(0, MAIN.z - 0.4, MAIN.x), Vector3(0, MIZZEN.y - 0.4, MIZZEN.x)]]:
			m.beam(stay[0], stay[1], 0.07, ROPE)
		for s: int in [-1, 1]:
			m.beam(Vector3(s * 2.4, 5.9, -12.6), Vector3(0, MAIN.y - 1.4, MAIN.x), 0.06, ROPE)
	return m.build()


## A round basket with a railing.
static func _nest(m: MeshBuilder, at: Vector3, r: float) -> void:
	m.box(at + Vector3(-r * 0.72, -0.1, -r * 0.72), at + Vector3(r * 0.72, 0.05, r * 0.72), RAIL, true)
	for i: int in 10:
		var a := i * TAU / 10.0
		var b := (i + 1) * TAU / 10.0
		var p := at + Vector3(cos(a), 0, sin(a)) * r
		var q := at + Vector3(cos(b), 0, sin(b)) * r
		m.beam(at + Vector3(cos(a), 0, sin(a)) * r * 0.3 - Vector3(0, 0.55, 0), p * 1.0, 0.09, FRAME_DARK)
		m.beam(p, q, 0.16, RAIL)
		m.beam(p, p + Vector3(cos(a), 0, sin(a)) * 0.08 + Vector3(0, 0.75, 0), 0.08, HULL[2])
		m.beam(p + Vector3(cos(a) * 0.08, 0.75, sin(a) * 0.08), q + Vector3(cos(b) * 0.08, 0.75, sin(b) * 0.08), 0.13, HULL[0])


func _shrouds(m: MeshBuilder, mast: Vector3, which: int) -> void:
	for s: int in [-1, 1]:
		var feet: Array[Vector3] = []
		var n := 3 if which == 2 else 5
		var foot_y := top(mast.x) + 0.4 if which == 2 else 3.0
		var to := Vector3(s * (0.2 if which == 2 else 0.5), 9.6 if which == 2 else mast.z - 0.1, mast.x - 0.05)
		for i: int in n:
			var z := mast.x - (1.0 if which == 2 else 2.0) + i * 0.5
			var p := Vector3(s * (side(3.0 if which < 2 else 4.6, z) + (0.25 if which < 2 else -0.05)), foot_y, z)
			feet.append(p)
			m.beam(p, to + Vector3(0, 0, (i - n * 0.5) * 0.06), 0.065, ROPE)
			if which < 2:
				m.box(p - Vector3(0.07, 0, 0.07), p + Vector3(0.07, 0.24, 0.07), FRAME_DARK, true)
		var rows := 8 if which == 2 else 16
		for r: int in rows:
			var t := 0.06 + r * (0.86 / rows)
			m.beam(feet[0].lerp(to, t), feet[-1].lerp(to, t), 0.04, ROPE)
		if which < 2:
			m.beam(Vector3(s * 0.7, mast.z + 0.1, mast.x), Vector3(s * 0.12, mast.y - 1.3, mast.x), 0.05, ROPE)


func rig() -> ShipRig:
	return GalleonRig.new()


func name_board(s: int) -> Transform3D:
	return _board_at(s, 2.75, 6.6, 9.6)


## Bars and drum of the capstan, its middle on deck at the origin.
static func capstan_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.42, 0, -0.42), Vector3(0.42, 0.14, 0.42), RAIL)
	for i: int in 8:
		var a := i * PI / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		m.beam(d * 0.34 + Vector3(0, 0.14, 0), d * 0.2 + Vector3(0, 0.8, 0), 0.17, HULL[i % 3])
	m.box(Vector3(-0.36, 0.78, -0.36), Vector3(0.36, 1.08, 0.36), FRAME_DARK, true)
	m.box(Vector3(-0.28, 1.08, -0.28), Vector3(0.28, 1.14, 0.28), GOLD)
	for i: int in 4:
		var d := Vector3(cos(i * PI * 0.5), 0, sin(i * PI * 0.5))
		m.beam(d * 0.3 + Vector3(0, 0.92, 0), d * 1.35 + Vector3(0, 0.92, 0), 0.1, HULL[2])
	return m.build()


func gun_ports() -> Array[Vector3]:
	return _ports(1.2, [-6.5, -4.0, -1.5, 2.1, 4.4, 6.7])


## Guns are dear: the upper row is paint and carpentry. From afar nobody can tell.
func painted_ports() -> Array[Vector3]:
	return _ports(2.23, [5.6, 3.4, 1.4, -3.75])


func _repainted() -> ArrayMesh:
	return ShipGuns.painted(hull(7.0), BLUE, 0.0)


func cargo(pieces: Array[StringName]) -> ArrayMesh:
	var piles: Array[Vector3] = []
	for x: float in [-0.65, 0.65]:
		for z: float in [1.65, 2.95]:
			piles.append(Vector3(x, HOLD_FLOOR, z))
	for z: float in [0.7, 1.8, 2.9, 4.0, 5.1]:
		piles.append(Vector3(-2.55, DECK, z))
	for z: float in [0.7, 1.8, 2.9]:
		piles.append(Vector3(2.55, DECK, z))
	for z: float in [-2.9, -1.8, -0.6]:
		piles.append(Vector3(-2.75, DECK, z))
		piles.append(Vector3(2.75, DECK, z))
	return BrigLook.stacked(pieces, piles, Vector3(0, DECK + 0.5, 5.3))


func dressing() -> Array[ArrayMesh]:
	var ropes := MeshBuilder.new()
	var cloth := MeshBuilder.new()
	var posts: Array[Vector3] = [BOWSPRIT, Vector3(0, FORE.y - 0.2, FORE.x), Vector3(0, MAIN.y - 0.2, MAIN.x), Vector3(0, MIZZEN.y - 0.1, MIZZEN.x), Vector3(0, 7.4, stern_end)]
	ShipyardModels.pennants(ropes, cloth, posts)
	return [ropes.build(), cloth.build()]
