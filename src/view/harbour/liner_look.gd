class_name LinerLook
extends SlimLook
## The ship of the line (assets/concepts/ships/ship_of_the_line_v01.jpg): 32 m of hull and 9 m wide, the biggest ship of all. Two rows
## of twelve ports on each side, eight of each with guns, two blue belts, four sails on every mast and four before them, a crowned ship on
## its main sail; two galleries with balconies at the stern, three great lanterns, and a golden lion with a crown that holds a soup
## ladle. The admiral lives here (WarHull.admiral), and so does the best cook of the fleet.

const WALNUT: Array[Color] = [Color("#80502c", 0.0), Color("#764927", 0.0), Color("#885531", 0.0)]
const SILVER := Color("#c9ced2", 0.0)
const SOUP := Color("#c9772e", 0.0)
## The decks over the main one (stern_deck is the one of the helm), and where they begin.
const POOP := 6.6
const POOP_FROM := -12.45
const FORE_DECK := 4.95
const FORE_FROM := 9.6
## Lower edges of the blue belts, and the middles of the two rows of ports.
const BELTS: Array[float] = [1.8, 3.6]
const ROWS: Array[float] = [1.35, 3.0]
const PORTS := 12
const FIRST_PORT := -12.6
const PORT_EACH := 2.0
## The first of the eight columns with guns.
const GUNS_FROM := 3
## Middles of the windows of both galleries.
const GALLERIES: Array[float] = [4.5, 5.95]
## On the main sail: a ship under a crown.
const CROWNED: Array[String] = [
	"....#...#...#....",
	"....##.###.##....",
	"....#########....",
	"....#########....",
	".................",
	"........#........",
	"...####.#.####...",
	"..#####.#.#####..",
	"..#####.#.#####..",
	"...####.#.####...",
	"........#........",
	"#...............#",
	"#################",
	".###############.",
	"..#############..",
	"...###########...",
]


func _init() -> void:
	beam = 4.5
	main_deck = 3.9
	stern_deck = 5.25
	stern_from = -7.2
	rail_high = 0.95
	bow_low = 10.6
	stern_low = -14.6
	planks = WALNUT
	foot = -2.75
	keel = -2.55
	stern_end = -16.8
	bow_end = 15.45
	keel_ends = Vector2(-14.4, 10.2)
	highest = 7.5
	ribs = 40
	hatch = Rect2(-1.3, 1.1, 2.6, 2.9)
	masts = [Vector3(8.0, 26.4, 12.7), Vector3(-1.1, 29.8, 14.0), Vector3(-11.0, 23.4, 12.8)]
	sprit_foot = Vector3(0, 6.1, 12.4)
	sprit = Vector3(0, 10.8, 22.6)
	lights = [-1.9, 0.0, 1.9]
	squares = [[masts[0], 11.9, 4.9, 5.0, 5.7, 0.0], [masts[1], 13.1, 5.5, 5.6, 6.9, 0.0, CROWNED],
		[masts[0], 17.8, 3.9, 4.7, 5.6, 1.15], [masts[1], 19.6, 4.5, 5.3, 6.2, 1.35], [masts[2], 16.3, 3.0, 3.6, 4.1, 0.0],
		[masts[0], 21.9, 2.9, 3.7, 3.9, 0.0], [masts[1], 24.3, 3.3, 4.3, 4.5, 0.0], [masts[2], 19.6, 2.3, 2.9, 3.1, 0.0],
		[masts[0], 24.9, 2.1, 2.8, 2.8, 0.0], [masts[1], 27.9, 2.4, 3.2, 3.3, 0.0], [masts[2], 22.1, 1.7, 2.2, 2.3, 0.0]]
	boom = 7.9
	gaff = [3.6, Vector2(4.9, -3.7), Vector2(0.5, -5.3)]
	heads = [[Vector3(0, 10.55, 22.1), Vector3(0, 12.9, -12.3), Vector3(0, 0.1, -6.0)], [Vector3(-0.2, 9.35, 19.5), Vector3(0, 10.0, -9.9), Vector3(0, -0.1, -5.1)],
		[Vector3(-0.4, 8.35, 17.2), Vector3(0, 7.3, -7.8), Vector3(0, 0.0, -4.2)], [Vector3(-0.6, 7.4, 15.2), Vector3(0, 4.7, -5.8), Vector3(0, 0.1, -3.2)]]
	bow_hand = Vector3(-1.5, FORE_DECK, 12.0)
	more_hands = [Vector3(-2.3, main_deck, -2.4), Vector3(2.7, main_deck, 6.0), Vector3(2.5, main_deck, -4.9), Vector3(1.2, FORE_DECK, 13.0), Vector3(1.7, POOP, -14.2), Vector3(-2.2, stern_deck, -10.3)]
	capstan = Vector3(0, main_deck, -3.5)
	leans = 7.5
	tie_ends = Vector2(11.2, -13.4)
	wake = 1.6
	tall = 17.0
	gun_eye = Vector3(0.5, 8.6, 3.4)
	boards_at = Vector2(4.85, 6.05)
	board_ends = Vector2(-8.2, 16.8)
	keel_from = -9.8
	keel_to = 9.4
	seaward = 10.5
	figure = Vector3(0, 4.15, 16.6)
	figure_size = 1.5
	figure_box = AABB(Vector3(-1.3, 4.12, 15.55), Vector3(2.6, 2.9, 2.8))
	sun = Vector3(0, 2.6, 14.75)
	sun_size = 1.2
	lamp_size = 1.6
	_derive()
	name_width = 3.0
	chimney = Vector3(1.6, FORE_DECK + 1.75, 10.9)
	lamp_boxes = [AABB(Vector3(-2.5, _crest() - 0.02, stern_end - 0.75), Vector3(5.0, 1.7, 1.0))]
	board = Vector3(6.72, stern_end - 0.16, 4.6)


# --- lines ----------------------------------------------------------------------------------------------------

func bow_at(y: float) -> float:
	return lerpf(bow_low, bow_end, pow(clampf((y - keel) / (5.4 - keel), 0.0, 1.0), 0.62))


## Round and fat below, and narrower from the lower guns up.
func side(y: float, z: float) -> float:
	var bow := bow_at(y)
	if z > bow or z < stern_at(y):
		return 0.0
	var w := beam
	if z > 1.0:
		w *= pow(1.0 - pow((z - 1.0) / (bow - 1.0), 2.7), 0.6)
	elif z < -4.0:
		var t := (-4.0 - z) / (-4.0 - stern_end)
		w *= 1.0 - pow(t, 1.9) * (lerpf(0.34, 0.2, clampf(y / 3.0, 0.0, 1.0)) if y > 0.0 else lerpf(0.34, 0.95, clampf(-y / 1.8, 0.0, 1.0)))
	if y < 0.0:
		w *= sqrt(maxf(1.0 - pow(y / (keel - 0.12), 2.6), 0.0))
	else:
		w *= 1.0 - 0.03 * maxf(y - 1.8, 0.0)
	return maxf(w, V)


func deck(z: float) -> float:
	return POOP if z < POOP_FROM else stern_deck if z < stern_from else FORE_DECK if z > FORE_FROM else main_deck


func top(z: float) -> float:
	if z < POOP_FROM:
		return POOP + 0.75
	if z < stern_from:
		return stern_deck + 0.9
	return FORE_DECK + 0.75 + (0.15 if z > 13.2 else 0.0) if z > FORE_FROM else main_deck + rail_high


func paint(y: float, z: float, row: int) -> Color:
	if y > top(z) - V - 0.02:
		return TRIM
	for from: float in BELTS:
		var up := roundi((y - from) / V)
		if up >= 0 and up <= 3:
			return TRIM if up == 3 else BLUE[row % 3]
	# the high stern is blue as well
	return BLUE[row % 3] if z < stern_from and y > main_deck + 0.3 else planks[row % 3]


func _wheel_z() -> float:
	return -8.6


# --- on board -------------------------------------------------------------------------------------------------

## Walls with a door and windows before the raised decks, railings on them, a broad stair on each side.
func _step(m: MeshBuilder) -> void:
	for wall: Array in [[stern_from, main_deck, stern_deck, 1], [POOP_FROM, stern_deck, POOP, 1], [FORE_FROM, main_deck, FORE_DECK, -1]]:
		var z: float = wall[0]
		var low: float = wall[1]
		var high: float = wall[2]
		var s: int = wall[3]
		var w := half_width(high - 0.1, z - s * 0.1) - V
		m.box(Vector3(-w, low, z - 0.08), Vector3(w, high + 0.02, z + 0.08), BLUE[1])
		m.box(Vector3(-w, high - 0.12, z - 0.14), Vector3(w, high + 0.05, z + 0.14), TRIM, true)
		var tall_ := high - low
		for x: float in [-1.45, 1.45]:
			GalleonLook._window(m, Vector3(x, low + tall_ * 0.52, z + s * 0.08), Vector3(0, 0, s), 0.72, tall_ * 0.5)
		if s > 0:
			m.box(Vector3(-0.44, low, z + 0.04), Vector3(0.44, high - 0.14, z + 0.13), TRIM)
			m.box(Vector3(-0.36, low, z + 0.06), Vector3(0.36, high - 0.2, z + 0.16), planks[0])
			m.box(Vector3(0.2, low + 0.6, z + 0.15), Vector3(0.28, low + 0.68, z + 0.2), TRIM_LIGHT, true)
		for e: int in [-1, 1]:
			var n := roundi(tall_ / 0.27)
			for i: int in n - 1:
				var far := z + s * (0.08 + (n - 1 - i) * 0.26)
				m.box(Vector3(e * (w - 0.62) - 0.5, low, minf(z, far)), Vector3(e * (w - 0.62) + 0.5, low + (i + 1) * tall_ / n, maxf(z, far)), ShipMesh.DECK_COLORS[i % 3])
		# the railing leaves the stairs free
		var half := w - 1.2
		var posts := roundi(half / 0.24)
		for i: int in posts + 1:
			var x := lerpf(-half, half, i / float(posts))
			m.box(Vector3(x - 0.05, high, z - 0.05), Vector3(x + 0.05, high + 0.78, z + 0.05), TRIM)
		m.box(Vector3(-half - 0.08, high + 0.76, z - 0.09), Vector3(half + 0.08, high + 0.88, z + 0.09), RAIL, true)


func _stern(m: MeshBuilder) -> void:
	var z := stern_end - 0.04
	for i: int in 2:
		_gallery(m, GALLERIES[i], z, 7 if i == 0 else 6)
	# the board over them, rounded, with the sun and a crown on each side
	var half := half_width(6.4, stern_end + 0.1)
	var high := top(stern_end + 0.1)
	for i: int in 3:
		var y0 := GALLERIES[1] + 0.55 if i == 0 else high + (i - 1) * 0.26
		var y1 := high + i * 0.26
		var w := half - 0.04 - [0.0, 0.5, 1.3][i] as float
		m.box(Vector3(-w, y0, z - 0.06), Vector3(w, y1, z + 0.14), BLUE[i])
		m.box(Vector3(-w - 0.07, y1 - 0.08, z - 0.12), Vector3(w + 0.07, y1 + 0.06, z + 0.18), TRIM, true)
	var c := Vector3(0, high - 0.24, z - 0.1)
	for i: int in 12:
		var a := i * TAU / 12.0
		m.beam(c + Vector3(cos(a), sin(a), 0) * 0.3, c + Vector3(cos(a), sin(a), 0) * (0.66 if i % 2 == 0 else 0.5), 0.1, TRIM)
	m.box(c - Vector3(0.3, 0.18, 0.05), c + Vector3(0.3, 0.18, 0.06), TRIM_LIGHT, true)
	m.box(c - Vector3(0.18, 0.3, 0.05), c + Vector3(0.18, 0.3, 0.06), TRIM_LIGHT, true)
	for s: int in [-1, 1]:
		_crown(m, Vector3(s * 1.12, high - 0.4, z - 0.1), 0.56)
	for x: float in lights:
		GalleonLook._great_lantern(m, Vector3(x, _crest() - 0.02, z - 0.1), 1.1 if x == 0.0 else 0.95)
	# the rudder with its irons
	m.box(Vector3(-0.16, foot + 0.05, stern_low - 1.5), Vector3(0.16, 0.6, stern_low - 0.1), planks[1], true)
	m.box(Vector3(-0.13, 0.5, stern_end + 0.55), Vector3(0.13, 3.5, stern_low - 0.5), planks[1], true)
	for y: float in [keel + 0.6, keel + 1.7, 0.45, 1.6]:
		m.box(Vector3(-0.2, y, stern_low - 1.3), Vector3(0.2, y + 0.13, stern_low), IRON, true)


## A row of windows across the stern and round its corners, with a balcony before it.
func _gallery(m: MeshBuilder, mid: float, z: float, panes: int) -> void:
	var half := half_width(mid, stern_end + 0.1)
	m.box(Vector3(-half, mid - 0.5, z - 0.05), Vector3(half, mid + 0.5, z + 0.05), BLUE[1])
	for i: int in panes:
		GalleonLook._window(m, Vector3(lerpf(-half, half, (i + 0.5) / panes), mid + 0.06, z - 0.04), Vector3.FORWARD, half * 2.0 / panes - 0.16, 0.84)
	m.box(Vector3(-half - 0.1, mid + 0.47, z - 0.2), Vector3(half + 0.1, mid + 0.6, z + 0.1), TRIM, true)
	# the balcony: a floor, and a railing one looks over
	var out := z - 0.62
	m.box(Vector3(-half - 0.45, mid - 0.68, out), Vector3(half + 0.45, mid - 0.52, z + 0.1), TRIM, true)
	m.box(Vector3(-half - 0.36, mid - 0.55, out + 0.12), Vector3(half + 0.36, mid - 0.49, z), WALNUT[2])
	m.box(Vector3(-half * 0.8, mid - 0.84, out + 0.16), Vector3(half * 0.8, mid - 0.68, z + 0.1), TRIM_DARK, true)
	var posts := 15
	for i: int in posts:
		var x := lerpf(-half - 0.38, half + 0.38, i / (posts - 1.0))
		m.box(Vector3(x - 0.04, mid - 0.52, out + 0.03), Vector3(x + 0.04, mid - 0.16, out + 0.11), TRIM)
	m.box(Vector3(-half - 0.45, mid - 0.18, out), Vector3(half + 0.45, mid - 0.08, out + 0.14), TRIM_LIGHT, true)
	# along both sides
	for s: int in [-1, 1]:
		const FROM := -16.6
		const TO := -13.1
		var x := half_width(mid, -14.2) + 0.42
		var lo := Vector3(minf(s * (half - 0.3), s * x), mid - 0.5, FROM)
		var hi := Vector3(maxf(s * (half - 0.3), s * x), mid + 0.48, TO)
		m.box(lo, hi, BLUE[1], true)
		m.box(Vector3(lo.x, mid - 0.68, FROM) - Vector3(0.08, 0, 0.08), Vector3(hi.x, mid - 0.5, TO) + Vector3(0.08, 0, 0.08), TRIM, true)
		m.box(Vector3(lo.x, mid + 0.46, FROM) - Vector3(0.08, 0, 0.08), Vector3(hi.x, mid + 0.6, TO) + Vector3(0.08, 0, 0.08), TRIM, true)
		# a blue roof, or the floor of the next one
		m.box(Vector3(lo.x + 0.05, mid + 0.55, FROM + 0.05), Vector3(hi.x - 0.05, mid + 0.64, TO - 0.05), BLUE[2])
		for i: int in 4:
			GalleonLook._window(m, Vector3(s * x, mid, lerpf(FROM, TO, (i + 0.5) / 4.0)), Vector3(s, 0, 0), 0.68, 0.8)


## Gold, flat on a board, seen from behind.
static func _crown(m: MeshBuilder, at: Vector3, wide: float) -> void:
	m.box(at + Vector3(-wide * 0.5, 0, -0.03), at + Vector3(wide * 0.5, 0.14, 0.05), TRIM_LIGHT, true)
	for i: int in 3:
		var x := (i - 1) * wide * 0.4
		m.box(at + Vector3(x - 0.07, 0.14, -0.03), at + Vector3(x + 0.07, 0.3 if i == 1 else 0.25, 0.05), TRIM, true)


func _sides(m: MeshBuilder) -> void:
	super(m)
	# carving along the bow
	for s: int in [-1, 1]:
		for i: int in 6:
			var z := 10.4 + i * 0.62
			var y := 4.45
			m.box(Vector3(s * (half_width(y, z) + 0.02) - 0.06, y - 0.09, z - 0.09), Vector3(s * (half_width(y, z) + 0.02) + 0.06, y + 0.09, z + 0.09), TRIM_LIGHT if i % 2 else TRIM, true)


func _gratings() -> Array[float]:
	return [-5.5, 5.5]


func _gear(m: MeshBuilder) -> void:
	super(m)
	# the galley is below the foredeck, and it is always time for soup
	var c := Vector3(chimney.x, FORE_DECK, chimney.z)
	m.box(c + Vector3(-0.34, 0, -0.34), c + Vector3(0.34, 0.3, 0.34), Color("#a8664a", 0.0))
	m.box(c + Vector3(-0.19, 0.3, -0.19), c + Vector3(0.19, 1.45, 0.19), IRON)
	m.box(c + Vector3(-0.27, 1.45, -0.27), c + Vector3(0.27, 1.56, 0.27), IRON.lightened(0.1), true)
	for s: int in [-1, 1]:
		m.box(c + Vector3(s * 0.19 - 0.03, 1.56, -0.03), c + Vector3(s * 0.19 + 0.03, 1.74, 0.03), IRON)
	m.box(c + Vector3(-0.29, 1.72, -0.29), c + Vector3(0.29, 1.8, 0.29), IRON.lightened(0.1), true)
	_boat(m, Vector3(-2.55, main_deck, 2.6))
	_boat(m, Vector3(2.55, main_deck, 2.6))


## The guns stand on the two decks below.
func _carriages(_m: MeshBuilder) -> void:
	pass


## A rowing boat, upside down on two blocks.
func _boat(m: MeshBuilder, at: Vector3) -> void:
	for z: float in [-1.1, 1.1]:
		m.box(at + Vector3(-0.5, 0, z - 0.1), at + Vector3(0.5, 0.2, z + 0.1), FRAME_DARK)
	for row: int in 4:
		var wide: float = [0.72, 0.66, 0.5, 0.26][row]
		var long: float = [1.95, 1.8, 1.55, 1.2][row]
		var color: Color = [TRIM, BLUE[0], WALNUT[2], WALNUT[0]][row]
		var y := at.y + 0.2 + row * 0.15
		m.box(Vector3(at.x - wide, y, at.z - long * 0.72), Vector3(at.x + wide, y + 0.15, at.z + long * 0.72), color, row == 0)
		for s: int in [-1, 1]:
			m.box(Vector3(at.x - wide * 0.62, y, minf(at.z + s * long * 0.72, at.z + s * long)), Vector3(at.x + wide * 0.62, y + 0.15, maxf(at.z + s * long * 0.72, at.z + s * long)), color, row == 0)
	m.box(at + Vector3(-0.07, 0.8, -1.5), at + Vector3(0.07, 0.88, 1.5), FRAME_DARK, true)


func _beak(m: MeshBuilder) -> void:
	super(m)
	m.box(Vector3(-0.72, 3.94, 15.2), Vector3(0.72, 4.12, 18.0), TRIM, true)
	m.box(Vector3(-0.55, 3.76, 15.2), Vector3(0.55, 3.94, 17.7), TRIM_DARK, true)


## It sits as upright as a king, because it is one, and the soup is its sceptre.
func _figurehead(m: MeshBuilder) -> void:
	var c := Vector3(0, 4.12, 16.5)
	var g := TRIM_LIGHT
	for part_: Array in [
			# haunches, back and chest
			[Vector3(-0.56, 0, -0.7), Vector3(0.56, 0.6, 0.2), TRIM], [Vector3(-0.48, 0.5, -0.62), Vector3(0.48, 0.95, 0.25), g], [Vector3(-0.42, 0.85, -0.42), Vector3(0.42, 1.35, 0.4), g],
			[Vector3(-0.34, 0.35, 0.2), Vector3(0.34, 1.2, 0.5), g.lightened(0.15)],
			# the mane, in steps, and the face in it
			[Vector3(-0.66, 1.15, -0.2), Vector3(0.66, 1.95, 0.42), TRIM_DARK], [Vector3(-0.54, 1.0, -0.3), Vector3(0.54, 2.12, 0.34), TRIM_DARK], [Vector3(-0.5, 0.92, 0.1), Vector3(0.5, 1.3, 0.56), TRIM_DARK],
			[Vector3(-0.4, 1.28, 0.3), Vector3(0.4, 1.96, 0.78), g], [Vector3(-0.24, 1.24, 0.72), Vector3(0.24, 1.56, 1.02), g.lightened(0.3)], [Vector3(-0.11, 1.5, 0.96), Vector3(0.11, 1.62, 1.06), DARK],
			[Vector3(-0.13, 1.32, 0.98), Vector3(0.13, 1.36, 1.04), DARK],
			# a paw on the ground
			[Vector3(-0.5, 0, 0.3), Vector3(-0.22, 1.05, 0.62), TRIM], [Vector3(-0.54, 0, 0.5), Vector3(-0.18, 0.2, 0.86), g],
			# the crown: gold, and blue inside
			[Vector3(-0.38, 2.08, -0.2), Vector3(0.38, 2.26, 0.56), g], [Vector3(-0.28, 2.2, -0.1), Vector3(0.28, 2.42, 0.46), BLUE[2]], [Vector3(-0.06, 2.4, 0.12), Vector3(0.06, 2.66, 0.24), g]]:
		m.box(c + part_[0], c + part_[1], part_[2], true)
	for s: int in [-1, 1]:
		m.box(c + Vector3(s * 0.22 - 0.07, 1.68, 0.76), c + Vector3(s * 0.22 + 0.07, 1.8, 0.81), DARK, true)
		m.box(c + Vector3(s * 0.5 - 0.13, 1.92, 0.02), c + Vector3(s * 0.5 + 0.13, 2.16, 0.26), TRIM, true)
		m.box(c + Vector3(s * 0.46 - 0.16, 0, -0.1), c + Vector3(s * 0.46 + 0.16, 0.22, 0.5), g, true)
		for z: float in [-0.14, 0.18, 0.5]:
			m.box(c + Vector3(s * 0.32 - 0.07, 2.26, z - 0.07), c + Vector3(s * 0.32 + 0.07, 2.5, z + 0.07), TRIM, true)
	# the other paw holds the ladle
	var l := c + Vector3(0.88, 0, 0.72)
	m.beam(c + Vector3(0.38, 1.02, 0.3), l + Vector3(0, 0.98, 0), 0.28, TRIM)
	m.box(l + Vector3(-0.17, 0.82, -0.16), l + Vector3(0.17, 1.14, 0.16), g, true)
	m.box(l + Vector3(-0.05, 0.3, -0.05), l + Vector3(0.05, 2.1, 0.05), SILVER, true)
	m.box(l + Vector3(-0.22, 2.06, -0.22), l + Vector3(0.22, 2.2, 0.22), SILVER.darkened(0.1), true)
	m.box(l + Vector3(-0.31, 2.18, -0.31), l + Vector3(0.31, 2.44, 0.31), SILVER, true)
	m.box(l + Vector3(-0.23, 2.42, -0.23), l + Vector3(0.23, 2.47, 0.23), SOUP, true)
	# the tail
	m.beam(c + Vector3(-0.3, 0.2, -0.65), c + Vector3(-0.72, 0.5, -0.8), 0.14, TRIM)
	m.beam(c + Vector3(-0.72, 0.48, -0.8), c + Vector3(-0.74, 1.15, -0.72), 0.13, TRIM)
	m.box(c + Vector3(-0.9, 1.1, -0.86), c + Vector3(-0.6, 1.45, -0.56), TRIM_DARK, true)


# --- guns -----------------------------------------------------------------------------------------------------

## The lower row first (Gunnery.TIER).
func gun_ports() -> Array[Vector3]:
	return _columns(func(i: int) -> bool: return i >= GUNS_FROM and i < GUNS_FROM + Gunnery.TIER)


func painted_ports() -> Array[Vector3]:
	return _columns(func(i: int) -> bool: return i < GUNS_FROM or i >= GUNS_FROM + Gunnery.TIER)


func _columns(wanted: Callable) -> Array[Vector3]:
	var places: Array[float] = []
	for i: int in PORTS:
		if wanted.call(i):
			places.append(FIRST_PORT + i * PORT_EACH)
	return _ports(ROWS[0], places) + _ports(ROWS[1], places)
