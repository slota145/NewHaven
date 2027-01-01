class_name FluytLook
extends SlimLook
## The fluyt (assets/concepts/ships/fluyt_v01.jpg): 24 m long, 7 m wide at the water but only 4.4 m on deck, so that it looks like a
## pear from the front; a blunt bow, a high narrow stern with a cosy cabin whose chimney smokes, a crane over a very
## large hatch, a wheel of cheese on its main sail and a fat happy golden herring at the bow. As a warship it has six ports on
## each side, four of them with guns.

## No redder and no more golden than that, or the painters take them for something else (ShipPaint).
const HONEY: Array[Color] = [Color("#b0703a", 0.0), Color("#a66934", 0.0), Color("#b6753c", 0.0)]
const CREAM: Array[Color] = [Color("#eadfbd", 0.0), Color("#e2d5b0", 0.0), Color("#f0e7c9", 0.0)]
## The roof of the cabin and its front; its windows.
const POOP := 5.05
const POOP_FROM := -9.3
const FLOWERS: Array[Color] = [Color("#e07a9a", 0.0), Color("#f2c94c", 0.0), Color("#f4efe2", 0.0), Color("#b46ac0", 0.0)]
const LEAVES := Color("#5d8a45", 0.0)
const CURTAIN := Color("#d98c8c", 0.0)
## The post of its crane, and how far that reaches over the hatch.
const CRANE := Vector3(0.55, 0, 4.15)
const REACH := 2.2
const CRANE_TOP := 2.75


func _init() -> void:
	beam = 3.5
	main_deck = 2.4
	stern_deck = 3.3
	stern_from = -5.4
	rail_high = 0.75
	rises = Vector2(0.3, 0.6)
	bow_low = 9.3
	stern_low = -10.9
	blue_rows = 0
	planks = HONEY
	panel = HONEY
	sill = 1.65
	windows = 3
	foot = -2.5
	keel = -2.25
	stern_end = -12.7
	bow_end = 11.3
	keel_ends = Vector2(-10.8, 8.2)
	highest = 6.0
	ribs = 30
	hatch = Rect2(-1.2, -0.5, 2.4, 3.7)
	masts = [Vector3(6.0, 16.4, 8.3), Vector3(-2.0, 18.6, 9.0), Vector3(-6.5, 13.6, 9.0)]
	sprit_foot = Vector3(0, 3.5, 8.9)
	sprit = Vector3(0, 6.5, 16.2)
	lights = [0.0]
	squares = [[masts[0], 7.9, 3.6, 3.7, 4.0, 0.0], [masts[1], 8.5, 4.1, 4.2, 4.5, 0.0], [masts[0], 13.4, 2.6, 3.4, 4.8, 0.0], [masts[1], 15.2, 3.2, 4.0, 5.9, -1.25]]
	lateen = [Vector3(0, 9.4, masts[2].x), Vector2(2.7, -2.5), Vector2(-3.1, 2.6), Vector2(2.3, -3.1), Vector2(-3.3, -2.5), 0.6]
	heads = [[Vector3(0, 6.3, 15.8), Vector3(0, 7.4, -8.7), Vector3(0, -0.6, -5.3)]]
	bow_hand = Vector3(0.9, main_deck, 7.6)
	more_hands = [Vector3(-1.5, main_deck, 3.9), Vector3(1.5, main_deck, -3.6)]
	tie_ends = Vector2(8.6, -10.2)
	wake = 1.15
	seaward = 4.5
	leans = 2.3
	tall = 8.0
	boards_at = Vector2(3.85, 5.05)
	board_ends = Vector2(-9.6, 10.0)
	keel_from = -8.5
	keel_to = 7.6
	gun_eye = Vector3(0.5, 6.2, 2.6)
	figure = Vector3(0, 2.75, 11.6)
	figure_size = 1.0
	figure_box = AABB(Vector3(-0.8, 1.9, 11.42), Vector3(1.6, 2.2, 2.2))
	sun = Vector3(0, 3.6, 12.3)
	sun_size = 0.95
	lamp_size = 1.3
	_derive()
	chimney = Vector3(-0.75, POOP + 1.75, -11.3)
	lamp_boxes = [AABB(Vector3(-0.5, _crest(), stern_end - 0.6), Vector3(1.0, 1.5, 0.9))]
	board = Vector3(5.05, stern_end - 0.14, 2.2)


# --- lines ----------------------------------------------------------------------------------------------------

func bow_at(y: float) -> float:
	return lerpf(bow_low, bow_end, pow(clampf((y - keel) / (3.9 - keel), 0.0, 1.0), 0.6))


## Round below, then leaning in to the deck like a pear, and steep again above that.
func side(y: float, z: float) -> float:
	var bow := bow_at(y)
	if z > bow or z < stern_at(y):
		return 0.0
	var w := lerpf(beam, 2.5, smoothstep(0.55, 1.45, y)) - 0.16 * maxf(y - 1.45, 0.0)
	if y > 3.2:
		w += 0.1 * (y - 3.2)  # the cabin is not as narrow as all that
	if z > 1.5:
		w *= pow(1.0 - pow((z - 1.5) / (bow - 1.5), 2.9), 0.55)
	elif z < -4.0:
		var t := (-4.0 - z) / (-4.0 - stern_end)
		w *= 1.0 - pow(t, 2.1) * (lerpf(0.5, 0.24, clampf(y / 3.0, 0.0, 1.0)) if y > 0.0 else lerpf(0.5, 0.97, clampf(-y / 1.4, 0.0, 1.0)))
	if y < 0.0:
		w *= sqrt(maxf(1.0 - pow(y / (keel - 0.1), 2.5), 0.0))
	return maxf(w, V)


func deck(z: float) -> float:
	return POOP if z < POOP_FROM else super(z)


func top(z: float) -> float:
	if z < POOP_FROM:
		return POOP + 0.15 + floorf(0.45 * clampf((POOP_FROM - z) / 3.4, 0.0, 1.0) / V) * V
	return super(z)


func paint(y: float, z: float, row: int) -> Color:
	var down := ceili((top(z) - y) / V - 0.05) - 1
	if down == 0:
		return TRIM if z < POOP_FROM else RAIL
	# the cream stripe goes along the rail and round the cabin's feet
	var from := ceili((super.top(z) - y) / V - 0.05) - 1 if z < POOP_FROM else down
	if from >= 1 and from < 4:
		return CREAM[row % 3]
	if y > 0.7 and y < 0.85:
		return BLUE[row % 3]
	return planks[row % 3]


func _wheel_z() -> float:
	return -7.55


# --- on board -------------------------------------------------------------------------------------------------

func _gear(m: MeshBuilder) -> void:
	_cabin(m)
	_crane(m)
	for p: Vector3 in [Vector3(-1.75, 0, -2.6), Vector3(-1.72, 0, -3.3), Vector3(-1.2, 0, -3.05), Vector3(1.7, 0, 5.0), Vector3(1.45, 0, 5.65)]:
		_barrel(m, p + Vector3(0, main_deck, 0), 0.27, 0.74)
	# the lid of the hatch leans on the rail, round cheeses wait for somebody hungry
	m.box(Vector3(-1.95, main_deck, 0.4), Vector3(-1.83, main_deck + 0.95, 2.9), planks[1])
	for z: float in [0.75, 2.45]:
		m.box(Vector3(-1.83, main_deck + 0.06, z - 0.09), Vector3(-1.78, main_deck + 0.9, z + 0.09), RAIL)
	for i: int in 3:
		var c := Vector3(1.72, main_deck + i * 0.22, -1.1 - 0.07 * (i % 2))
		m.box(c + Vector3(-0.2, 0, -0.31), c + Vector3(0.2, 0.2, 0.31), TRIM_LIGHT)
		m.box(c + Vector3(-0.31, 0, -0.2), c + Vector3(0.31, 0.2, 0.2), TRIM_LIGHT)
		m.box(c + Vector3(-0.315, 0.06, -0.205), c + Vector3(0.315, 0.14, 0.205), TRIM)
	# the ship's bell
	var b := Vector3(0, main_deck, masts[0].x + 1.26)
	for s: int in [-1, 1]:
		m.box(b + Vector3(s * 0.38 - 0.06, 0, -0.06), b + Vector3(s * 0.38 + 0.06, 1.2, 0.06), RAIL)
	m.box(b + Vector3(-0.5, 1.15, -0.09), b + Vector3(0.5, 1.27, 0.09), RAIL, true)
	m.box(b + Vector3(-0.15, 0.78, -0.15), b + Vector3(0.15, 1.1, 0.15), TRIM_LIGHT, true)
	m.box(b + Vector3(-0.2, 0.72, -0.2), b + Vector3(0.2, 0.82, 0.2), TRIM, true)


## Front wall with a door and two windows, a railing on its roof and the cook's chimney.
func _cabin(m: MeshBuilder) -> void:
	var z := POOP_FROM
	var w := half_width(4.4, z - 0.1) - V
	m.box(Vector3(-w, stern_deck, z - 0.1), Vector3(w, POOP, z + 0.02), planks[2])
	m.box(Vector3(-w - 0.1, POOP - 0.06, z - 0.15), Vector3(w + 0.1, POOP + 0.09, z + 0.16), TRIM, true)
	m.box(Vector3(-0.42, stern_deck, z), Vector3(0.42, stern_deck + 1.5, z + 0.07), TRIM_DARK)
	m.box(Vector3(-0.34, stern_deck, z + 0.02), Vector3(0.34, stern_deck + 1.42, z + 0.1), BLUE[1])
	m.box(Vector3(0.2, stern_deck + 0.66, z + 0.1), Vector3(0.28, stern_deck + 0.74, z + 0.14), TRIM_LIGHT, true)
	for s: int in [-1, 1]:
		_cosy(m, Vector3(s * (w * 0.5 + 0.3), stern_deck + 0.95, z + 0.04), Vector3(0, 0, 1), 0.66, 0.62)
	for i: int in 9:
		var x := lerpf(-w, w, i / 8.0)
		m.box(Vector3(x - 0.04, POOP, z - 0.1), Vector3(x + 0.04, POOP + 0.62, z - 0.02), HONEY[0])
	m.box(Vector3(-w - 0.05, POOP + 0.6, z - 0.14), Vector3(w + 0.05, POOP + 0.71, z + 0.02), RAIL, true)
	var c := Vector3(chimney.x, POOP, chimney.z)
	m.box(c + Vector3(-0.3, 0, -0.3), c + Vector3(0.3, 0.35, 0.3), Color("#a8664a", 0.0))
	m.box(c + Vector3(-0.17, 0.35, -0.17), c + Vector3(0.17, 1.4, 0.17), IRON)
	m.box(c + Vector3(-0.24, 1.4, -0.24), c + Vector3(0.24, 1.5, 0.24), IRON.lightened(0.1), true)
	for s: int in [-1, 1]:
		m.box(c + Vector3(s * 0.17 - 0.03, 1.5, -0.03), c + Vector3(s * 0.17 + 0.03, 1.68, 0.03), IRON)
	m.box(c + Vector3(-0.26, 1.66, -0.26), c + Vector3(0.26, 1.74, 0.26), IRON.lightened(0.1), true)
	# a tub of herbs for the soup beside it
	m.box(Vector3(0.45, POOP, c.z - 0.3), Vector3(1.05, POOP + 0.3, c.z + 0.3), HONEY[1])
	for i: int in 5:
		var p := Vector3(0.56 + 0.1 * i, POOP + 0.3, c.z - 0.18 + 0.17 * (i * 2 % 3))
		m.box(p, p + Vector3(0.13, 0.2 + 0.05 * (i % 2), 0.13), LEAVES.lightened(0.07 * (i % 3)))


## A window with curtains and a box of flowers under it.
func _cosy(m: MeshBuilder, at: Vector3, out: Vector3, wide: float, high: float) -> void:
	GalleonLook._window(m, at, out, wide, high)
	var across := Vector3(absf(out.z), 0, absf(out.x))
	for s: int in [-1, 1]:
		var p := at + across * s * (wide * 0.5 - 0.13) + out * 0.11
		var half := across * 0.06 + Vector3(0, high * 0.5 - 0.09, 0) + out.abs() * 0.02
		m.box(p - half, p + half, CURTAIN, true)
	flower_box(m, at, out, wide, high)


## Under a window of that size.
static func flower_box(m: MeshBuilder, at: Vector3, out: Vector3, wide: float, high: float) -> void:
	var across := Vector3(absf(out.z), 0, absf(out.x))
	var c := at + out * 0.14 - Vector3(0, high * 0.5 + 0.1, 0)
	var box := across * (wide * 0.5 + 0.03) + Vector3(0, 0.08, 0) + out.abs() * 0.12
	m.box(c - box, c + box, HONEY[1], true)
	for i: int in 5:
		var p := c + across * (i - 2) * wide * 0.21 + Vector3(0, 0.08, 0) + out * (0.03 if i % 2 else -0.03)
		m.box(p - across * 0.07 - out.abs() * 0.07, p + across * 0.07 + out.abs() * 0.07 + Vector3(0, 0.07, 0), LEAVES)
		m.box(p - across * 0.05 - out.abs() * 0.05 + Vector3(0, 0.07, 0), p + across * 0.05 + out.abs() * 0.05 + Vector3(0, 0.15, 0), FLOWERS[i % 4])


## A small crane of its own: it is always ready when a big one has its break.
func _crane(m: MeshBuilder) -> void:
	var at := CRANE + Vector3(0, main_deck, 0)
	m.box(at + Vector3(-0.35, 0, -0.35), at + Vector3(0.35, 0.16, 0.35), FRAME_DARK)
	m.box(at + Vector3(-0.13, 0.1, -0.13), at + Vector3(0.13, CRANE_TOP, 0.13), FRAME)
	var end := at + Vector3(-0.35, CRANE_TOP + 0.25, -REACH)
	m.beam(at + Vector3(0.06, CRANE_TOP - 0.1, 0.45), end, 0.2, FRAME)
	m.beam(at + Vector3(0, 1.4, -0.1), at.lerp(end, 0.55) + Vector3(0, 1.28, 0), 0.14, FRAME)
	m.beam(at + Vector3(0, 0.75, 0.3), at + Vector3(0.06, CRANE_TOP - 0.1, 0.45), 0.05, ROPE)
	m.box(end - Vector3(0.1, 0.18, 0.12), end + Vector3(0.1, 0.12, 0.12), IRON, true)
	m.box(end + Vector3(-0.025, -1.0, -0.025), end + Vector3(0.025, -0.1, 0.025), ROPE)
	m.box(end + Vector3(-0.08, -1.14, -0.05), end + Vector3(0.08, -1.0, 0.05), IRON, true)
	m.box(end + Vector3(-0.08, -1.34, -0.04), end + Vector3(-0.02, -1.14, 0.04), IRON, true)
	m.box(end + Vector3(-0.08, -1.4, -0.04), end + Vector3(0.1, -1.32, 0.04), IRON, true)
	# its drum with a handle
	m.box(at + Vector3(-0.24, 0.5, 0.13), at + Vector3(0.24, 0.84, 0.47), ROPE, true)
	for s: int in [-1, 1]:
		m.box(at + Vector3(s * 0.28 - 0.04, 0.16, 0.14), at + Vector3(s * 0.28 + 0.04, 0.95, 0.46), FRAME_DARK)
	m.box(at + Vector3(0.32, 0.63, 0.26), at + Vector3(0.5, 0.71, 0.34), IRON, true)
	m.box(at + Vector3(0.44, 0.34, 0.26), at + Vector3(0.52, 0.71, 0.34), IRON, true)


func _sides(m: MeshBuilder) -> void:
	super(m)
	var y := main_deck + sill
	for s: int in [-1, 1]:
		for i: int in 2:
			var z := stern_end + 0.75 + i * 0.85
			_cosy(m, Vector3(s * (half_width(y, z) + 0.03), y, z), Vector3(s, 0, 0), 0.62, 0.72)


## Round eyes, a belly full of plankton and a grin from gill to gill.
func _figurehead(m: MeshBuilder) -> void:
	var g := TRIM_LIGHT
	var c := Vector3(0, 2.95, 12.35)
	for part_: Array in [[-0.85, 0.2, 0.3], [-0.6, 0.34, 0.46], [-0.3, 0.44, 0.6], [0.0, 0.48, 0.66], [0.3, 0.42, 0.58], [0.55, 0.3, 0.42]]:
		var z: float = part_[0]
		m.box(c + Vector3(-float(part_[1]), -float(part_[2]), z), c + Vector3(part_[1], part_[2], z + 0.31), TRIM if int(z * 10.0) % 2 else g, true)
		m.box(c + Vector3(-float(part_[1]) * 0.75, -float(part_[2]) - 0.05, z + 0.02), c + Vector3(float(part_[1]) * 0.75, -float(part_[2]) * 0.3, z + 0.3), g.lightened(0.3), true)
	# lips, open: it is singing
	m.box(c + Vector3(-0.2, -0.02, 0.84), c + Vector3(0.2, 0.1, 1.0), TRIM_DARK, true)
	m.box(c + Vector3(-0.17, -0.24, 0.84), c + Vector3(0.17, -0.14, 0.96), TRIM_DARK, true)
	m.box(c + Vector3(-0.13, -0.15, 0.84), c + Vector3(0.13, -0.01, 0.9), DARK, true)
	m.box(c + Vector3(-0.05, 0.6, -0.35), c + Vector3(0.05, 0.9, 0.2), TRIM_DARK, true)
	for s: int in [-1, 1]:
		m.box(c + Vector3(s * 0.4 - 0.05, 0.12, 0.42), c + Vector3(s * 0.4 + 0.05, 0.36, 0.66), Color("#f7f2e4", 0.0), true)
		m.box(c + Vector3(s * 0.46 - 0.02, 0.18, 0.5), c + Vector3(s * 0.46 + 0.02, 0.3, 0.62), DARK, true)
		m.beam(c + Vector3(s * 0.45, -0.1, 0.12), c + Vector3(s * 0.74, -0.3, -0.22), 0.13, TRIM_DARK)
		m.beam(c + Vector3(s * 0.05, 0.0, -0.75), c + Vector3(s * 0.12, 0.55 * s, -0.86), 0.16, TRIM)


func name_board(s: int) -> Transform3D:
	return _board_at(s, 2.0, 5.9, 8.4)


func gun_ports() -> Array[Vector3]:
	return _ports(1.95, [-6.4, -3.9, 0.9, 3.4])


func painted_ports() -> Array[Vector3]:
	return _ports(1.95, [-8.9, -1.5])


func cargo(pieces: Array[StringName]) -> ArrayMesh:
	var piles: Array[Vector3] = []
	var low := main_deck - 1.0
	for z: float in [0.15, 1.35, 2.55]:
		for x: float in [-0.58, 0.58]:
			piles.append(Vector3(x, low, z))
	for z: float in [0.0, 1.1, 2.2]:
		piles.append(Vector3(1.72, main_deck, z))
	return BrigLook.stacked(pieces, piles, Vector3(0, main_deck + 0.5, hatch.get_center().y))
