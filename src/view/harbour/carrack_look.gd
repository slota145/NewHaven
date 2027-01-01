class_name CarrackLook
extends SlimLook
## The carrack (assets/concepts/ships/carrack_v01.jpg): an old castle that swims. 26 m long and 8 m wide, very round; a castle of
## two floors at the bow that leans out over the water, one of three floors at the stern with a little tiled house on top, both with
## battlements; ribs outside of the planks, blue shields with a golden sun along the rails, one giant sail on its main mast, and a
## golden bear asleep on the beak. As a warship it has six guns on each side and small ones on its castles.

const OAK: Array[Color] = [Color("#744829", 0.0), Color("#6a4125", 0.0), Color("#7c4e2d", 0.0)]
const RIB := Color("#573620", 0.0)
const SHIELD := Color("#24438a", 0.0)
const PLASTER := Color("#e9e0cc", 0.0)
const TILES: Array[Color] = [Color("#a5533a", 0.0), Color("#974a33", 0.0), Color("#b05c40", 0.0)]
## The floors of the castles (main_deck and stern_deck are below them) and where these begin.
const FORE_DECK := 5.4
const FORE_FROM := 7.2
const POOP := 5.7
const POOP_FROM := -8.2
const RAIL_UP := 0.7
## The little house on top: from where to where, half of its width, its walls.
const HOUSE := Vector2(-11.9, -9.7)
const HOUSE_HALF := 1.25
const WALLS := 1.5
## The boards of the beak, on which the bear lies.
const BEAK := 2.95
## Gold, then blue, then the sun on it: [from, to (across), from, to (down), how thick, colour], in cells.
const SUN_SHIELD: Array[Array] = [[-3.5, 3.5, 0, 5, 1.0, TRIM], [-2.5, 2.5, 5, 6, 1.0, TRIM], [-1.5, 1.5, 6, 7, 1.0, TRIM], [-0.5, 0.5, 7, 8, 1.0, TRIM],
	[-2.5, 2.5, 1, 5, 1.25, SHIELD], [-1.5, 1.5, 5, 6, 1.25, SHIELD], [-1.5, 1.5, 2, 3, 1.5, TRIM_LIGHT], [-0.5, 0.5, 1, 4, 1.5, TRIM_LIGHT]]
const CELL := 0.115

var _armed := false


func _init() -> void:
	beam = 3.95
	main_deck = 2.25
	stern_deck = 3.9
	stern_from = -4.6
	rail_high = 0.75
	bow_low = 8.9
	stern_low = -10.9
	blue_rows = 0
	planks = OAK
	panel = OAK
	foot = -2.95
	keel = -2.7
	stern_end = -12.6
	bow_end = 13.8
	keel_ends = Vector2(-10.8, 8.2)
	highest = 6.6
	ribs = 32
	hatch = Rect2(-1.2, 1.7, 2.4, 2.7)
	masts = [Vector3(9.0, 18.8, 12.6), Vector3(-0.7, 24.2, 15.6), Vector3(-7.4, 17.4, 12.0)]
	sprit_foot = Vector3(0, 5.5, 10.6)
	sprit = Vector3(0, 9.0, 19.5)
	lights = [0.0]
	squares = [[masts[1], 14.7, 6.0, 6.3, 8.9, 2.1], [masts[0], 11.8, 3.9, 4.0, 4.9, 1.25], [masts[1], 20.9, 3.3, 4.6, 4.3, 0.0]]
	lateen = [Vector3(0, 12.0, masts[2].x), Vector2(3.0, -3.2), Vector2(-3.7, 3.4), Vector2(2.6, -3.9), Vector2(-4.0, -2.3), 0.7]
	heads = [[Vector3(0, 8.7, 18.9), Vector3(0, 8.0, -8.9), Vector3(0, -1.0, -6.6)]]
	bow_hand = Vector3(1.6, FORE_DECK, 10.6)
	more_hands = [Vector3(-2.3, main_deck, -2.6), Vector3(2.4, main_deck, 5.4), Vector3(-2.5, main_deck, 3.2), Vector3(-1.5, FORE_DECK, 8.2), Vector3(1.9, POOP, -8.9)]
	capstan = Vector3(0, main_deck, -3.0)
	tie_ends = Vector2(9.4, -10.6)
	wake = 1.35
	tall = 12.0
	boards_at = Vector2(4.3, 5.5)
	board_ends = Vector2(-8.6, 13.4)
	keel_from = -8.3
	keel_to = 7.6
	seaward = 7.2
	gun_eye = Vector3(0.5, 7.4, 3.4)
	figure = Vector3(0, BEAK + 0.45, 14.5)
	figure_size = 1.5
	figure_box = AABB(Vector3(-0.8, BEAK + 0.02, 13.55), Vector3(1.6, 1.5, 2.6))
	sun = Vector3(0, 4.9, 15.0)
	sun_size = 1.15
	lamp_size = 1.5
	_derive()
	name_width = 3.0
	lamp_boxes = [AABB(Vector3(-0.5, _crest(), stern_end - 0.75), Vector3(1.0, 1.5, 0.9))]
	board = Vector3(5.0, stern_end - 0.16, 3.4)


# --- lines ----------------------------------------------------------------------------------------------------

## Round at the water, and above that the castle leans out.
func bow_at(y: float) -> float:
	return lerpf(bow_low, 12.3, pow(clampf((y - keel) / (2.9 - keel), 0.0, 1.0), 0.62)) + (bow_end - 12.3) * smoothstep(3.0, 5.1, y)


func stern_at(y: float) -> float:
	return lerpf(stern_low, -11.5, clampf((y - keel) / -keel, 0.0, 1.0)) if y < 0.2 else lerpf(-11.5, stern_end, clampf((y - 0.2) / 3.8, 0.0, 1.0))


func side(y: float, z: float) -> float:
	var bow := bow_at(y)
	if z > bow or z < stern_at(y):
		return 0.0
	# the castles are as wide as the belly again
	var w := beam - (0.15 if y > 1.9 and y < 3.15 else 0.0)
	if z > 1.5:
		var castle := smoothstep(3.0, 4.2, y)
		w *= pow(1.0 - pow((z - 1.5) / (bow - 1.5), lerpf(2.7, 4.2, castle)), 0.55)
	elif z < -4.0:
		var t := (-4.0 - z) / (-4.0 - stern_end)
		w *= 1.0 - pow(t, 1.9) * (lerpf(0.34, 0.24, clampf(y / 3.0, 0.0, 1.0)) if y > 0.0 else lerpf(0.34, 0.96, clampf(-y / 1.7, 0.0, 1.0)))
	if y < 0.0:
		w *= sqrt(maxf(1.0 - pow(y / (keel - 0.12), 2.9), 0.0))
	return maxf(w, V)


func deck(z: float) -> float:
	return POOP if z < POOP_FROM else stern_deck if z < stern_from else FORE_DECK if z > FORE_FROM else main_deck


func top(z: float) -> float:
	if z > FORE_FROM or z < stern_from:
		return deck(z) + RAIL_UP
	# towards the castles the rail rises in steps
	var near := maxf(z - 5.9, -3.3 - z)
	return main_deck + rail_high + (0.3 if near > 0.65 else 0.15 if near > 0.0 else 0.0)


func paint(y: float, z: float, row: int) -> Color:
	var high := top(z)
	if y > high - V - 0.02:
		return RAIL
	# golden mouldings where the floors of the castles are
	for level: float in [stern_deck - 0.2, POOP - 0.2] if z < stern_from else [3.15, FORE_DECK - 0.2] if z > FORE_FROM else []:
		if y > level - V * 0.5 and y <= level + V * 0.5:
			return TRIM
	return planks[row % 3]


func _wheel_z() -> float:
	return -5.55


func _crest() -> float:
	return POOP + RAIL_UP + 0.15


func _shroud_z(i: int) -> Array[float]:
	var out: Array[float] = []
	for n: int in 3 if i == 2 else 4:
		out.append([7.65, -2.45, -8.0][i] + n * 0.5)
	return out


# --- on board -------------------------------------------------------------------------------------------------

func _step(m: MeshBuilder) -> void:
	for wall: Array in [[stern_from, main_deck, stern_deck, 1], [POOP_FROM, stern_deck, POOP, 1], [FORE_FROM, main_deck, FORE_DECK, -1]]:
		var z: float = wall[0]
		var low: float = wall[1]
		var high: float = wall[2]
		var s: int = wall[3]
		var w := half_width(high - 0.1, z - s * 0.1) - V
		m.box(Vector3(-w, low, z - 0.1), Vector3(w, high + 0.02, z + 0.1), OAK[1])
		m.box(Vector3(-w, high - 0.12, z - 0.15), Vector3(w, high + 0.05, z + 0.15), TRIM, true)
		_arch(m, Vector3(0, low + 0.72, z + s * 0.11), Vector3(0, 0, s), 0.8, 1.44, true)
		for x: float in [-1.25, 1.25]:
			_arch(m, Vector3(x, low + 1.0, z + s * 0.11), Vector3(0, 0, s), 0.42, 0.66)
		if s < 0:
			for x: float in [-0.8, 0.8]:
				_arch(m, Vector3(x, low + 2.35, z + s * 0.11), Vector3(0, 0, s), 0.42, 0.62)
		# a ladder on each side
		for e: int in [-1, 1]:
			var x := e * (w - 0.6)
			var from := Vector3(x, low, z + s * (0.55 + (high - low) * 0.22))
			var to := Vector3(x, high + 0.1, z + s * 0.16)
			for r: int in [-1, 1]:
				m.beam(from + Vector3(r * 0.27, 0, 0), to + Vector3(r * 0.27, 0, 0), 0.09, RAIL)
			for i: int in range(1, roundi((high - low) / 0.3)):
				var at := from.lerp(to, i * 0.3 / (high - low))
				m.box(at - Vector3(0.24, 0.035, 0.06), at + Vector3(0.24, 0.035, 0.06), FRAME, true)
		# and battlements between them
		for i: int in 5:
			var x := (i - 2) * 0.85
			m.box(Vector3(x - 0.24, high, z - 0.1), Vector3(x + 0.24, high + (0.95 if i % 2 == 0 else 0.6), z + 0.1), OAK[i % 3])
		m.box(Vector3(-1.94, high, z - 0.1), Vector3(1.94, high + 0.55, z + 0.1), OAK[2])


## A window or a door with a pointed arch, looking along `out` (an axis).
func _arch(m: MeshBuilder, at: Vector3, out: Vector3, wide: float, high: float, door := false) -> void:
	var across := Vector3(absf(out.z), 0, absf(out.x))
	var thick := out.abs() * 0.05
	for layer: Array in [[0.09, 1.0, RIB], [0.0, 1.7, RAIL.darkened(0.15) if door else LIGHT]]:
		var more: float = layer[0]
		var t := thick * float(layer[1])
		for part_: Array in [[0.5, -0.5, 0.22], [0.34, 0.22, 0.37], [0.17, 0.37, 0.5]]:
			var half := across * (wide * float(part_[0]) + more) + t
			m.box(at - half + Vector3(0, high * float(part_[1]) - (more if part_[1] == -0.5 and not door else 0.0), 0), at + half + Vector3(0, high * float(part_[2]) + more, 0), layer[2], true)
	if door:
		m.box(at + across * wide * 0.28 - Vector3(0.05, 0.05, 0.05) + out * 0.1, at + across * wide * 0.28 + Vector3(0.05, 0.05, 0.05) + out * 0.1, TRIM_LIGHT, true)
	else:
		m.box(at - across * 0.03 - Vector3(0, high * 0.5, 0) - thick * 2.2, at + across * 0.03 + Vector3(0, high * 0.42, 0) + thick * 2.2, RIB, true)


## Blue with a golden sun, flat against the planks.
func _shield(m: MeshBuilder, at: Vector3, out: Vector3) -> void:
	var across := Vector3(absf(out.z), 0, absf(out.x))
	var thick := out.abs() * 0.07
	for b: Array in SUN_SHIELD:
		var half := thick * float(b[4])
		m.box(at + across * float(b[0]) * CELL - half + Vector3(0, (4.0 - float(b[3])) * CELL, 0), at + across * float(b[1]) * CELL + half + Vector3(0, (4.0 - float(b[2])) * CELL, 0), b[5], true)


func _stern(m: MeshBuilder) -> void:
	var back := func(y: float) -> float: return stern_at(y) - 0.06
	# the gallery: a row of windows between golden mouldings
	var mid := 3.05
	var half := half_width(mid, stern_at(mid) + 0.15) - 0.05
	var z: float = back.call(mid + 0.5)
	m.box(Vector3(-half - 0.1, mid - 0.58, z - 0.2), Vector3(half + 0.1, mid - 0.44, z + 0.3), TRIM, true)
	m.box(Vector3(-half, mid - 0.44, z - 0.1), Vector3(half, mid + 0.44, z + 0.3), SHIELD)
	m.box(Vector3(-half - 0.1, mid + 0.42, z - 0.2), Vector3(half + 0.1, mid + 0.56, z + 0.3), TRIM, true)
	for i: int in 5:
		_arch(m, Vector3(lerpf(-half, half, (i + 0.5) / 5.0), mid - 0.02, z - 0.11), Vector3.FORWARD, 0.46, 0.68)
	for i: int in 3:
		_shield(m, Vector3((i - 1) * 1.35, 4.72, float(back.call(5.0)) - 0.08), Vector3.FORWARD)
	for x: float in [-1.3, 1.3]:
		_arch(m, Vector3(x, 1.5, float(back.call(1.5)) - 0.04), Vector3.FORWARD, 0.4, 0.56)
	# the rail at the back and its lantern
	var w := half_width(POOP + 0.3, stern_end + 0.1)
	for i: int in 5:
		var x := lerpf(-w + 0.28, w - 0.28, i / 4.0)
		m.box(Vector3(x - 0.27, POOP + RAIL_UP, stern_end - 0.02), Vector3(x + 0.27, POOP + RAIL_UP + 0.42, stern_end + 0.2), OAK[i % 3], true)
	m.box(Vector3(-0.07, POOP + RAIL_UP - 0.25, stern_end - 0.42), Vector3(0.07, POOP + RAIL_UP - 0.1, stern_end + 0.05), IRON, true)
	GalleonLook._great_lantern(m, Vector3(0, _crest() - 0.02, stern_end - 0.3), 0.95)
	# the rudder with its irons
	m.box(Vector3(-0.15, foot + 0.05, stern_low - 1.45), Vector3(0.15, 0.6, stern_low - 0.1), OAK[1], true)
	m.box(Vector3(-0.12, 0.5, -12.3), Vector3(0.12, mid - 0.75, -11.6), OAK[1], true)
	for y: float in [keel + 0.6, keel + 1.7, 0.45, 1.7]:
		m.box(Vector3(-0.19, y, stern_low - 1.25), Vector3(0.19, y + 0.12, stern_low), IRON, true)


func _sides(m: MeshBuilder) -> void:
	_outer_ribs(m)
	_battlements(m)
	for s: int in [-1, 1]:
		var out := Vector3(s, 0, 0)
		for i: int in 5:
			var z := -5.45 - i * 1.5
			_shield(m, Vector3(s * (_out_to(3.9, 4.9, z) + 0.08), 4.42 if i < 2 else 4.55, z), out)
		for i: int in 3:
			var z := -8.95 - i * 1.3
			_shield(m, Vector3(s * (_out_to(5.7, 6.4, z) + 0.08), 6.05, z), out)
		for z: float in [-10.3, -11.5]:
			_arch(m, Vector3(s * (_out_to(2.6, 3.4, z) + 0.01), 3.02, z), out, 0.44, 0.66)
		for z: float in [8.3, 9.9]:
			_arch(m, Vector3(s * (_out_to(3.7, 4.5, z) + 0.01), 4.1, z), out, 0.46, 0.76)
		for z: float in [9.1, 10.7]:
			_arch(m, Vector3(s * (_out_to(1.6, 2.2, z) + 0.01), 1.95, z), out, 0.36, 0.5)
		for i: int in 3:
			for z: float in _shroud_z(i):
				var y := _tied(z)
				var w := half_width(y + 0.1, z)
				m.box(Vector3(s * (w + 0.12) - 0.18, y - 0.12, z - 0.2), Vector3(s * (w + 0.12) + 0.18, y, z + 0.2), FRAME_DARK, true)
		for n: int in 6:
			var up := 0.3 + n * 0.36
			var w := half_width(up, 0.95)
			m.box(Vector3(s * w - 0.07, up, 0.65), Vector3(s * w + 0.07, up + 0.08, 1.25), RAIL, true)
		_anchor(m, s)


## The widest place of the planks between two heights.
func _out_to(from: float, to: float, z: float) -> float:
	var w := 0.0
	for i: int in 4:
		w = maxf(w, half_width(lerpf(from, to, i / 3.0), z))
	return w


## Strong timbers over the planks, from the water to the rail.
func _outer_ribs(m: MeshBuilder) -> void:
	for z: float in [-11.05, -9.0, -6.45, -4.35, -2.25, -0.15, 1.5, 3.6, 5.7, 7.35, 9.0, 10.8, 12.0]:
		var from := INF
		var last := 0.0
		var high := top(z) - V
		var y := keel + ceilf(-keel / V) * V + 0.02
		while y < high + V:
			var w := half_width(y + V * 0.5, z) if y < high else 0.0
			if w != last:
				if last > V and from < y:
					for s: int in [-1, 1]:
						m.box(Vector3(s * last - 0.1, from, z - 0.13), Vector3(s * last + 0.11, y, z + 0.13), RIB, true)
				from = y
				last = w
			y += V


func _battlements(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		for part_: Array in [[stern_from - 0.45, POOP_FROM + 0.3, stern_deck], [POOP_FROM - 0.4, stern_end + 0.5, POOP]]:
			var from: float = part_[0]
			var to: float = part_[1]
			var y: float = float(part_[2]) + RAIL_UP
			var n := roundi(absf(to - from) / 0.95)
			for i: int in n + 1:
				var z := lerpf(from, to, i / float(n))
				var w := half_width(y - 0.1, z)
				m.box(Vector3(s * (w - 0.1) - 0.12, y, z - 0.27), Vector3(s * (w - 0.1) + 0.12, y + 0.42, z + 0.27), OAK[i % 3], true)
	# round the bow, one after another along the rail
	var y := FORE_DECK + RAIL_UP
	var last := Vector2(half_width(y - 0.1, FORE_FROM + 0.4), FORE_FROM + 0.4)
	var run := 0.95
	var i := 0
	for k: int in 400:
		var p := Vector2(side(y - 0.1, last.y + 0.02), last.y + 0.02)
		if p.x <= 0.3:
			break
		run += p.distance_to(last)
		last = p
		if run >= 0.95:
			run = 0.0
			i += 1
			for s: int in [-1, 1]:
				m.box(Vector3(s * (p.x - 0.14) - 0.16, y, p.y - 0.25), Vector3(s * (p.x - 0.14) + 0.16, y + 0.42, minf(p.y + 0.25, bow_end)), OAK[i % 3], true)
	m.box(Vector3(-0.3, y, bow_end - 0.35), Vector3(0.3, y + 0.5, bow_end - 0.05), OAK[1], true)


func _anchor(m: MeshBuilder, s: int) -> void:
	var z := 11.35
	var w := half_width(2.4, z) + 0.15
	m.box(Vector3(s * w - 0.07, 0.75, z - 0.08), Vector3(s * w + 0.07, 2.7, z + 0.08), IRON, true)
	m.box(Vector3(s * w - 0.07, 0.68, z - 0.6), Vector3(s * w + 0.07, 0.87, z + 0.6), IRON, true)
	for e: float in [-0.67, 0.52]:
		m.box(Vector3(s * w - 0.07, 0.82, z + e), Vector3(s * w + 0.07, 1.15, z + e + 0.15), IRON, true)
	m.box(Vector3(s * w - 0.08, 2.3, z - 0.45), Vector3(s * w + 0.08, 2.45, z + 0.45), RAIL, true)
	m.beam(Vector3(s * w, 2.7, z), Vector3(s * (half_width(3.3, z) + 0.05), 3.3, z), 0.06, ROPE)


func _gear(m: MeshBuilder) -> void:
	_house(m)
	for z: float in [-2.05, 5.5]:
		m.box(Vector3(-0.7, main_deck, z - 0.5), Vector3(0.7, main_deck + 0.15, z + 0.5), RAIL)
		m.box(Vector3(-0.58, main_deck + 0.15, z - 0.38), Vector3(0.58, main_deck + 0.16, z + 0.38), DARK)
		for i: int in 5:
			m.box(Vector3(-0.54 + i * 0.25, main_deck + 0.15, z - 0.38), Vector3(-0.45 + i * 0.25, main_deck + 0.2, z + 0.38), OAK[2])
	for p: Vector3 in [Vector3(-3.1, 0, -3.5), Vector3(-2.5, 0, -3.75), Vector3(3.1, 0, 6.3), Vector3(-3.0, 0, 6.35)]:
		_barrel(m, p + Vector3(0, main_deck, 0), 0.28, 0.76)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 2.2 - 0.3, FORE_DECK, 7.95), Vector3(s * 2.2 + 0.3, FORE_DECK + 0.15, 8.55), ROPE)
	# the ship's bell hangs under its own small roof on the castle
	var b := Vector3(0, FORE_DECK, 7.75)
	for s: int in [-1, 1]:
		m.box(b + Vector3(s * 0.4 - 0.06, 0, -0.06), b + Vector3(s * 0.4 + 0.06, 1.25, 0.06), RAIL)
	m.box(b + Vector3(-0.55, 1.2, -0.16), b + Vector3(0.55, 1.34, 0.16), TILES[0], true)
	m.box(b + Vector3(-0.15, 0.82, -0.15), b + Vector3(0.15, 1.14, 0.15), TRIM_LIGHT, true)
	m.box(b + Vector3(-0.2, 0.76, -0.2), b + Vector3(0.2, 0.86, 0.2), TRIM, true)
	if _armed:
		for s: int in [-1, 1]:
			_small_gun(m, Vector3(s * 3.0, FORE_DECK, 9.55), s)
			_small_gun(m, Vector3(s * 3.0, FORE_DECK, 11.15), s)
			_small_gun(m, Vector3(s * 3.15, stern_deck, -6.05), s)
			_small_gun(m, Vector3(s * 3.1, stern_deck, -7.5), s)


## On a post behind the rail, its mouth between two battlements.
func _small_gun(m: MeshBuilder, at: Vector3, s: int) -> void:
	var y := at.y + RAIL_UP + 0.24
	var x := half_width(y - 0.4, at.z) - 0.35
	m.box(Vector3(s * x - 0.09, at.y, at.z - 0.09), Vector3(s * x + 0.09, y - 0.1, at.z + 0.09), RAIL)
	m.box(Vector3(s * (x + 0.05) - 0.55, y - 0.1, at.z - 0.11), Vector3(s * (x + 0.05) + 0.55, y + 0.12, at.z + 0.11), IRON, true)
	m.box(Vector3(s * (x + 0.58) - 0.07, y - 0.14, at.z - 0.15), Vector3(s * (x + 0.58) + 0.07, y + 0.16, at.z + 0.15), IRON.lightened(0.08), true)
	m.box(Vector3(s * (x - 0.56) - 0.07, y - 0.05, at.z - 0.06), Vector3(s * (x - 0.56) + 0.07, y + 0.07, at.z + 0.06), IRON, true)


## White walls, red tiles and a pot of flowers by the door: the captain is at home.
func _house(m: MeshBuilder) -> void:
	var z0 := HOUSE.x
	var z1 := HOUSE.y
	var w := HOUSE_HALF
	m.box(Vector3(-w, POOP, z0), Vector3(w, POOP + WALLS, z1), PLASTER)
	for s: int in [-1, 1]:
		for z: float in [z0, z1]:
			m.box(Vector3(s * w - 0.09, POOP, z - 0.09), Vector3(s * w + 0.09, POOP + WALLS, z + 0.09), RIB)
		_arch(m, Vector3(s * (w + 0.01), POOP + 0.82, (z0 + z1) * 0.5), Vector3(s, 0, 0), 0.5, 0.68)
	_arch(m, Vector3(-0.42, POOP + 0.6, z1 + 0.01), Vector3.BACK, 0.66, 1.2, true)
	_arch(m, Vector3(0.62, POOP + 0.82, z1 + 0.01), Vector3.BACK, 0.42, 0.6)
	_arch(m, Vector3(0, POOP + 0.82, z0 - 0.01), Vector3.FORWARD, 0.5, 0.68)
	# the gables, and tiles laid in rows
	const ROWS := 6
	for r: int in ROWS:
		var y := POOP + WALLS + r * 0.2
		var half := (w + 0.28) * (1.0 - r / float(ROWS))
		var inner := (w + 0.28) * (1.0 - (r + 1) / float(ROWS))
		if r < ROWS - 1:
			m.box(Vector3(-inner, y, z0 + 0.04), Vector3(inner, y + 0.2, z1 - 0.04), PLASTER)
		for s: int in [-1, 1]:
			for i: int in 5:
				var a := lerpf(z0 - 0.25, z1 + 0.25, i / 5.0)
				var b := lerpf(z0 - 0.25, z1 + 0.25, (i + 1) / 5.0)
				var x := s * half
				var q := s * maxf(inner - 0.08, 0.0)
				m.box(Vector3(minf(x, q), y - 0.05, a), Vector3(maxf(x, q), y + 0.2, b), TILES[absi(hash(Vector3i(r, i, s))) % 3], true)
	var ridge := POOP + WALLS + ROWS * 0.2
	m.box(Vector3(-0.13, ridge - 0.08, z0 - 0.28), Vector3(0.13, ridge + 0.08, z1 + 0.28), TILES[1], true)
	# a golden sun turns on the roof with the wind
	m.box(Vector3(-0.03, ridge, z1 - 0.03), Vector3(0.03, ridge + 0.55, z1 + 0.03), IRON)
	m.box(Vector3(-0.05, ridge + 0.5, z1 - 0.2), Vector3(0.05, ridge + 0.9, z1 + 0.2), TRIM_LIGHT, true)
	m.box(Vector3(-0.045, ridge + 0.65, z1 - 0.34), Vector3(0.045, ridge + 0.75, z1 + 0.34), TRIM, true)
	m.box(Vector3(-0.045, ridge + 0.36, z1 - 0.05), Vector3(0.045, ridge + 1.04, z1 + 0.05), TRIM, true)
	m.box(Vector3(-1.0, POOP, z1 + 0.12), Vector3(-0.76 - 0.1, POOP + 0.24, z1 + 0.36), TILES[2])
	m.box(Vector3(-1.06, POOP + 0.24, z1 + 0.08), Vector3(-0.8, POOP + 0.45, z1 + 0.4), FluytLook.LEAVES)
	for i: int in 3:
		m.box(Vector3(-1.05 + i * 0.09, POOP + 0.42, z1 + 0.1 + 0.1 * (i * 2 % 3)), Vector3(-0.97 + i * 0.09, POOP + 0.52, z1 + 0.19 + 0.1 * (i * 2 % 3)), FluytLook.FLOWERS[i])


## Boards on two strong arms, with a little rail: somebody sleeps there.
func _beak(m: MeshBuilder) -> void:
	for i: int in 5:
		var z0 := 11.9 + i * 0.84
		var w := lerpf(1.15, 0.72, i / 4.0)
		m.box(Vector3(-w, BEAK - 0.16, z0), Vector3(w, BEAK, z0 + 0.84), OAK[i % 3], true)
		for s: int in [-1, 1]:
			m.box(Vector3(s * w - 0.07, BEAK - 0.22, z0), Vector3(s * w + 0.07, BEAK + 0.1, z0 + 0.84), TRIM_DARK, true)
	m.box(Vector3(-0.72, BEAK - 0.22, 16.06), Vector3(0.72, BEAK + 0.1, 16.18), TRIM, true)
	for s: int in [-1, 1]:
		var last := Vector3(s * 0.5, 0.95, bow_at(0.95) - 0.15)
		for i: int in range(1, 7):
			var t := i / 6.0
			var p := Vector3(s * lerpf(0.5, 0.4, t), lerpf(0.95, BEAK - 0.25, t) - 0.38 * sin(PI * t), lerpf(last.z if i == 1 else bow_at(0.95) - 0.15, 15.7, t))
			m.beam(last, p, 0.26, RIB)
			last = p


## Asleep since the day it was carved. Nobody has the heart to wake it.
func _figurehead(m: MeshBuilder) -> void:
	var c := Vector3(0, BEAK + 0.02, 14.4)
	var g := TRIM_LIGHT
	for part_: Array in [
			# its back, its bottom and the round belly
			[Vector3(-0.5, 0, -0.75), Vector3(0.5, 0.62, 0.55), TRIM], [Vector3(-0.42, 0.5, -0.65), Vector3(0.42, 0.85, 0.3), g], [Vector3(-0.56, 0.05, -0.8), Vector3(0.56, 0.55, -0.15), g],
			[Vector3(-0.3, 0.8, -0.45), Vector3(0.3, 0.95, 0.1), g], [Vector3(-0.1, 0.3, -0.88), Vector3(0.1, 0.48, -0.76), TRIM_DARK],
			# arms before it, the head upon them
			[Vector3(-0.56, 0, 0.5), Vector3(-0.28, 0.22, 1.5), TRIM], [Vector3(0.28, 0, 0.5), Vector3(0.56, 0.22, 1.5), TRIM], [Vector3(-0.28, 0, 1.05), Vector3(0.28, 0.16, 1.45), TRIM],
			[Vector3(-0.38, 0.18, 0.45), Vector3(0.38, 0.78, 1.15), g], [Vector3(-0.3, 0.7, 0.55), Vector3(0.3, 0.86, 1.05), g], [Vector3(-0.19, 0.17, 1.15), Vector3(0.19, 0.44, 1.5), g.lightened(0.3)],
			[Vector3(-0.09, 0.36, 1.46), Vector3(0.09, 0.47, 1.55), DARK]]:
		m.box(c + part_[0], c + part_[1], part_[2], true)
	for s: int in [-1, 1]:
		m.box(c + Vector3(s * 0.33 - 0.12, 0.78, 0.66), c + Vector3(s * 0.33 + 0.12, 1.02, 0.8), TRIM, true)
		m.box(c + Vector3(s * 0.33 - 0.06, 0.82, 0.78), c + Vector3(s * 0.33 + 0.06, 0.95, 0.83), TRIM_DARK, true)
		# eyes shut
		m.box(c + Vector3(s * 0.23 - 0.09, 0.47, 1.13), c + Vector3(s * 0.23 + 0.09, 0.51, 1.17), DARK, true)
		m.box(c + Vector3(s * 0.42 - 0.13, 0, 1.44), c + Vector3(s * 0.42 + 0.13, 0.14, 1.54), TRIM_DARK, true)
		m.box(c + Vector3(s * 0.5 - 0.12, 0, -0.5), c + Vector3(s * 0.5 + 0.16, 0.3, 0.1), TRIM, true)


# --- masts ----------------------------------------------------------------------------------------------------

## Small round towers with battlements.
func _mast_top(m: MeshBuilder, i: int) -> void:
	if i == 2:
		return
	var at := Vector3(0, masts[i].z, masts[i].x)
	var r: float = [0.85, 1.05][i]
	m.box(at + Vector3(-r * 0.75, -0.12, -r * 0.75), at + Vector3(r * 0.75, 0.05, r * 0.75), RAIL, true)
	const N := 12
	for k: int in N:
		var a := k * TAU / N
		var b := (k + 1) * TAU / N
		var p := at + Vector3(cos(a), 0, sin(a)) * r
		var q := at + Vector3(cos(b), 0, sin(b)) * r
		for row: int in 4:
			m.beam(p + Vector3(0, row * 0.17, 0), q + Vector3(0, row * 0.17, 0), 0.18, OAK[(k + row) % 3])
		m.beam(p + Vector3(0, -0.05, 0), at + Vector3(cos(a) * 0.3, -0.75, sin(a) * 0.3), 0.1, RIB)
		if k % 2 == 0:
			var c := (p + q) * 0.5
			m.box(c + Vector3(-0.17, 0.55, -0.17), c + Vector3(0.17, 0.88, 0.17), OAK[k % 3], true)


func name_board(s: int) -> Transform3D:
	return _board_at(s, 2.55, 3.75, 6.95)


func gun_ports() -> Array[Vector3]:
	return _ports(1.35, [-7.5, -5.4, -3.3, -1.2, 2.55, 4.65])


func _repainted() -> ArrayMesh:
	_armed = true
	var out := hull(7.0)
	_armed = false
	return out
