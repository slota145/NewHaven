class_name ShipMesh
extends RefCounted
## The merchant brig (assets/concepts/ships/brig_sheet_v01.jpg), built from 20 cm voxels: hull 20 × 6 m, deck 2 m
## above the water, main mast 18 m. It looks towards +z; y = 0 is the waterline. Sails and flags are meshes of
## their own, so they can be furled and wave.

const V := 0.2
const DECK := 2.0
const STERN_DECK := 3.6
const BOW_DECK := 2.6
const STERN_FROM := -5.0
const BOW_FROM := 6.0
const KEEL := -2.6
const FORE_MAST := 4.6
const MAIN_MAST := -2.6
## Middle of the open gate in the bulwark, for the gangplank.
const GATE := 0.7
## The sail behind the main mast: its place among the sails, and the ends of its upper edge.
const SPANKER := 4
const THROAT := Vector3(0, 3.3, 0)
const PEAK := Vector3(0, 5.7, -5.1)

const HULL: Array[Color] = [Color("#7d4f30", 0.0), Color("#734729", 0.0), Color("#865737", 0.0)]
const BOTTOM := Color("#5d3a24", 0.0)
const BLUE := Color("#28406e", 0.0)
const GOLD := Color("#d9a83a", 0.0)
const GOLD_LIGHT := Color("#f2cf62", 0.0)
const RAIL := Color("#5a3822", 0.0)
const DECK_COLORS: Array[Color] = [Color("#d9b983", 0.0), Color("#cfad76", 0.0), Color("#e0c390", 0.0)]
const MAST := Color("#6d4528", 0.0)
const YARD := Color("#5e3a22", 0.0)
const ROPE := Color("#4a3a2a", 0.0)
const DARK := Color("#33241a", 0.0)
const IRON := Color("#3d3c3e", 0.0)
const CLOTH: Array[Color] = [Color("#efe5cb", 1.0), Color("#e6dabb", 1.0), Color("#f5edd8", 1.0)]
const LIGHT := Color("#ffd98a", 0.5)
const FLAG_BLUE := Color("#22396b", 1.0)
const FLAG_GOLD := Color("#e2b544", 1.0)

## A small crowned ship and a sun (rows from the top).
const EMBLEM: Array[String] = [
	".....#..........#...",
	"....###.......#.#.#.",
	".....#.........###..",
	"...#####......#####.",
	"...#####.......###..",
	".....#........#.#.#.",
	"..#######.......#...",
	"..#######...........",
	".....#..............",
	"###########.........",
	".#########..........",
	"..#######...........",
]


## Half of the hull's width at a place (0 = outside of the hull).
static func half_width(y: float, z: float) -> float:
	var bow := lerpf(7.0, 10.0, smoothstep(KEEL, 2.4, y))
	var stern := lerpf(-8.2, -9.4, clampf((y - KEEL) / 2.8, 0.0, 1.0)) if y < 0.2 else lerpf(-9.4, -10.0, clampf((y - 0.2) / 3.0, 0.0, 1.0))
	if z > bow or z < stern:
		return 0.0
	var w := 3.0
	if z > 0.5:
		w *= pow(1.0 - pow((z - 0.5) / (bow - 0.5), 2.3), 0.62)
	elif z < -4.0:
		var t := (-4.0 - z) / 6.0
		w -= t * 0.7 if y > 0.0 else t * t * lerpf(0.7, 2.4, clampf(-y / 1.6, 0.0, 1.0))
	if y < 0.0:
		w *= sqrt(maxf(1.0 - pow(-y / 2.75, 2.6), 0.0))
	else:
		w *= 1.0 - 0.025 * maxf(y - 1.0, 0.0)
	return maxf(roundf(w / V) * V, V)


## Height of the bulwark's top.
static func top(z: float) -> float:
	if z < STERN_FROM:
		return 4.0
	if absf(z) < GATE:
		return DECK
	return 2.8 + maxf(ceilf((z - BOW_FROM + 1.0) * 1.2) * V * 0.5, 0.0)


static func deck(z: float) -> float:
	return STERN_DECK if z < STERN_FROM else BOW_DECK if z > BOW_FROM else DECK


static func hull() -> ArrayMesh:
	var m := MeshBuilder.new()
	_shell(m)
	_decks(m)
	_stern(m)
	_bow(m)
	_on_deck(m)
	return m.build()


static func _shell(m: MeshBuilder) -> void:
	const FROM := -51
	const TO := 51
	var rows := roundi((4.0 - KEEL) / V)
	# half widths of the row below, this and the next one
	var below := PackedFloat32Array()
	var here := PackedFloat32Array()
	below.resize(TO - FROM + 1)
	for r: int in rows + 1:
		var y := KEEL + r * V
		here = PackedFloat32Array()
		for i: int in range(FROM, TO + 1):
			var z := (i + 0.5) * V
			here.append(half_width(y + V * 0.5, z) if y + 0.01 < top(z) and r < rows else 0.0)
		var color := _plank(y, r)
		var start := 0
		for k: int in here.size():
			var w := here[k]
			var z := (FROM + k) * V
			# sides, in runs of the same width
			if k + 1 == here.size() or here[k + 1] != w:
				if w > 0.0:
					var z0 := (FROM + start) * V
					var z1 := z + V
					for s: int in [-1, 1]:
						m.quad(Vector3(s * w, y, z0), Vector3(s * w, y, z1), Vector3(s * w, y + V, z1), Vector3(s * w, y + V, z0), Vector3(s, 0, 0), color)
						var floor_y := deck((z0 + z1) * 0.5)
						if y + 0.01 > floor_y:  # the inner side of the bulwark
							m.quad(Vector3(s * (w - V), y, z0), Vector3(s * (w - V), y, z1), Vector3(s * (w - V), y + V, z1), Vector3(s * (w - V), y + V, z0), Vector3(-s, 0, 0), RAIL)
				start = k + 1
			# faces looking ahead and back where the hull gets narrower
			var next := here[k + 1] if k + 1 < here.size() else 0.0
			if next != w:
				var wide := maxf(w, next)
				var narrow := minf(w, next)
				# a step or a gate in the bulwark: only the bulwark, not across the deck
				if y + 0.01 > deck(z) and half_width(y + V * 0.5, z + V * 0.5) > 0.0 and half_width(y + V * 0.5, z + V * 1.5) > 0.0:
					narrow = maxf(narrow, wide - V)
				for s: int in [-1, 1]:
					m.quad(Vector3(s * narrow, y, z + V), Vector3(s * wide, y, z + V), Vector3(s * wide, y + V, z + V), Vector3(s * narrow, y + V, z + V),
						Vector3(0, 0, 1 if w > next else -1), color)
			# ledges between the rows
			var under := below[k]
			if under != w:
				var wide := maxf(w, under)
				var narrow := maxf(minf(w, under), wide - V if under > w and w == 0.0 else 0.0)
				for s: int in [-1, 1]:
					m.quad(Vector3(s * narrow, y, z), Vector3(s * wide, y, z), Vector3(s * wide, y, z + V), Vector3(s * narrow, y, z + V),
						Vector3.UP if under > w else Vector3.DOWN, RAIL if y > 1.9 else color)
		below = here
	# the keel
	m.box(Vector3(-0.15, KEEL - 0.25, -8.4), Vector3(0.15, KEEL + 0.1, 7.0), BOTTOM, true)


static func _plank(y: float, row: int) -> Color:
	if y < -0.01:
		return BOTTOM if row % 3 else BOTTOM.lightened(0.05)
	if absf(y - 0.8) < 0.05 or absf(y - 1.6) < 0.05:
		return GOLD
	if y > 0.85 and y < 1.55:
		return BLUE
	return HULL[row % 3]


static func _decks(m: MeshBuilder) -> void:
	for i: int in range(-50, 50):
		var z := (i + 0.5) * V
		var y := deck(z)
		var w := half_width(y + 0.1, z) - (V if absf(z) >= GATE else 0.0)
		if w <= 0.0:
			continue
		# planks along the ship, 40 cm wide
		var x := -w
		while x < w - 0.01:
			var to := minf((floorf(x / 0.4 + 0.001) + 1.0) * 0.4, w)
			var c := DECK_COLORS[absi(hash(Vector2i(roundi(floorf(x / 0.4 + 0.001)), floori((i + 200) / 14.0)))) % 3]
			m.quad(Vector3(x, y, i * V), Vector3(to, y, i * V), Vector3(to, y, (i + 1) * V), Vector3(x, y, (i + 1) * V), Vector3.UP, c)
			x = to


static func _stern(m: MeshBuilder) -> void:
	# the front of the cabin under the stern deck, with a door and steps on both sides
	var w := half_width(3.0, STERN_FROM) - V
	m.box(Vector3(-w, DECK, STERN_FROM - 0.1), Vector3(w, STERN_DECK + 0.1, STERN_FROM + 0.1), HULL[1])
	m.box(Vector3(-0.4, DECK, STERN_FROM + 0.1), Vector3(0.4, DECK + 1.35, STERN_FROM + 0.16), RAIL)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.95 - 0.2, DECK + 0.75, STERN_FROM + 0.1), Vector3(s * 0.95 + 0.2, DECK + 1.2, STERN_FROM + 0.15), LIGHT)
		for i: int in 5:
			var y := DECK + 0.32 * (i + 1)
			m.box(Vector3(s * 1.95 - 0.5, DECK, STERN_FROM + 0.1), Vector3(s * 1.95 + 0.5, y, STERN_FROM + 1.7 - i * 0.32), DECK_COLORS[i % 3])
	# railing around the stern deck
	for s: int in [-1, 1]:
		for i: int in 9:
			var z := -9.8 + i * 0.58
			var x := s * (half_width(3.9, z) - 0.1)
			m.box(Vector3(x - 0.06, 4.0, z - 0.06), Vector3(x + 0.06, 4.45, z + 0.06), RAIL)
			if i < 8:
				_beam(m, Vector3(x, 4.5, z), Vector3(s * (half_width(3.9, z + 0.58) - 0.1), 4.5, z + 0.58), 0.12, HULL[2])
	for i: int in 7:
		m.box(Vector3(-1.9 + i * 0.63 - 0.06, 4.0, -9.95), Vector3(-1.9 + i * 0.63 + 0.06, 4.45, -9.83), RAIL)
	m.box(Vector3(-2.2, 4.44, -10.0), Vector3(2.2, 4.58, -9.8), HULL[2], true)
	m.box(Vector3(-2.2, 3.6, -10.0), Vector3(2.2, 4.0, -9.8), HULL[0])
	# windows at the back with golden frames, a golden board under them
	m.box(Vector3(-2.2, 1.6, -10.06), Vector3(2.2, 1.8, -9.9), GOLD)
	m.box(Vector3(-2.1, 3.35, -10.08), Vector3(2.1, 3.5, -9.9), GOLD)
	for i: int in 3:
		var x := (i - 1) * 1.25
		m.box(Vector3(x - 0.42, 2.15, -10.1), Vector3(x + 0.42, 3.2, -9.9), GOLD, true)
		m.box(Vector3(x - 0.3, 2.27, -10.14), Vector3(x + 0.3, 3.08, -10.0), LIGHT)
		m.box(Vector3(x - 0.04, 2.27, -10.17), Vector3(x + 0.04, 3.08, -10.1), GOLD)
	for s: int in [-1, 1]:
		for z: float in [-8.7, -7.4]:
			var x := half_width(2.6, z)
			m.box(Vector3(s * x - 0.08, 2.2, z - 0.42), Vector3(s * x + 0.08, 3.05, z + 0.42), GOLD, true)
			m.box(Vector3(s * x - 0.11, 2.3, z - 0.31), Vector3(s * x + 0.11, 2.95, z + 0.31), LIGHT, true)
		# round windows in the blue stripe
		for z: float in [-3.4, -1.2, 2.2, 4.4]:
			var x := half_width(1.2, z)
			m.box(Vector3(s * x - 0.07, 0.98, z - 0.24), Vector3(s * x + 0.07, 1.46, z + 0.24), GOLD, true)
			m.box(Vector3(s * x - 0.09, 1.08, z - 0.14), Vector3(s * x + 0.09, 1.36, z + 0.14), DARK, true)
		# stern lanterns
		m.box(Vector3(s * 1.75 - 0.05, 4.5, -10.05), Vector3(s * 1.75 + 0.05, 5.0, -9.95), IRON)
		m.box(Vector3(s * 1.75 - 0.2, 5.0, -10.2), Vector3(s * 1.75 + 0.2, 5.08, -9.8), GOLD, true)
		m.box(Vector3(s * 1.75 - 0.15, 5.08, -10.15), Vector3(s * 1.75 + 0.15, 5.45, -9.85), LIGHT)
		m.box(Vector3(s * 1.75 - 0.2, 5.45, -10.2), Vector3(s * 1.75 + 0.2, 5.55, -9.8), GOLD, true)
		m.box(Vector3(s * 1.75 - 0.08, 5.55, -10.08), Vector3(s * 1.75 + 0.08, 5.68, -9.92), GOLD)
	# the rudder
	m.box(Vector3(-0.12, KEEL, -9.9), Vector3(0.12, 0.6, -8.9), HULL[1], true)
	m.box(Vector3(-0.1, 0.6, -10.1), Vector3(0.1, 1.5, -9.4), HULL[1], true)
	# the wheel
	m.box(Vector3(-0.12, STERN_DECK, -6.75), Vector3(0.12, STERN_DECK + 0.95, -6.5), RAIL)
	for i: int in 8:
		var a := i * PI / 4.0
		var d := Vector3(cos(a), sin(a), 0.0)
		_beam(m, Vector3(0, STERN_DECK + 0.95, -6.4), Vector3(0, STERN_DECK + 0.95, -6.4) + d * 0.62, 0.07, RAIL)
		var e := Vector3(cos(a + PI / 4.0), sin(a + PI / 4.0), 0.0)
		_beam(m, Vector3(0, STERN_DECK + 0.95, -6.4) + d * 0.45, Vector3(0, STERN_DECK + 0.95, -6.4) + e * 0.45, 0.09, HULL[2])


static func _bow(m: MeshBuilder) -> void:
	# the front of the raised bow deck
	var w := half_width(2.3, BOW_FROM) - V
	m.box(Vector3(-w, DECK, BOW_FROM - 0.05), Vector3(w, BOW_DECK, BOW_FROM + 0.1), HULL[1])
	# the golden sun
	var c := Vector3(0, 2.55, 10.35)
	m.box(c - Vector3(0.3, 0.3, 0.12), c + Vector3(0.3, 0.3, 0.16), GOLD_LIGHT, true)
	m.box(c - Vector3(0.18, 0.18, 0.12), c + Vector3(0.18, 0.18, 0.24), GOLD, true)
	for i: int in 8:
		var a := i * PI / 4.0
		var d := Vector3(cos(a), sin(a), 0.0)
		var p := c + d * (0.55 if i % 2 else 0.62)
		m.box(p - Vector3(0.09, 0.09, 0.08), p + Vector3(0.09, 0.09, 0.08), GOLD, true)
	_beam(m, Vector3(0, 1.4, 8.8), Vector3(0, 2.4, 10.3), 0.35, HULL[1])
	for s: int in [-1, 1]:
		# golden scrolls along the bow, the anchor
		for i: int in 7:
			var z := 9.7 - i * 0.34
			var x := half_width(2.1, z)
			m.box(Vector3(s * x - 0.08, 2.05 + 0.12 * sin(i * 1.2), z - 0.17), Vector3(s * x + 0.08, 2.3 + 0.12 * sin(i * 1.2), z + 0.17), GOLD, true)
		var z := 6.9
		var x := half_width(1.8, z) + 0.12
		m.box(Vector3(s * x - 0.07, 0.75, z - 0.07), Vector3(s * x + 0.07, 2.2, z + 0.07), IRON, true)
		m.box(Vector3(s * x - 0.07, 0.75, z - 0.5), Vector3(s * x + 0.07, 0.92, z + 0.5), IRON, true)
		m.box(Vector3(s * x - 0.07, 0.9, z - 0.55), Vector3(s * x + 0.07, 1.15, z - 0.42), IRON, true)
		m.box(Vector3(s * x - 0.07, 0.9, z + 0.42), Vector3(s * x + 0.07, 1.15, z + 0.55), IRON, true)
		m.box(Vector3(s * x - 0.07, 1.95, z - 0.35), Vector3(s * x + 0.07, 2.08, z + 0.35), RAIL, true)
	# the bowsprit
	_beam(m, Vector3(0, 3.0, 8.0), Vector3(0, 5.3, 14.2), 0.32, MAST)


static func _on_deck(m: MeshBuilder) -> void:
	# the cargo hatch
	m.box(Vector3(-1.1, DECK, 1.2), Vector3(1.1, DECK + 0.3, 3.4), RAIL)
	m.box(Vector3(-0.95, DECK + 0.3, 1.35), Vector3(0.95, DECK + 0.32, 3.25), DARK)
	for i: int in 5:
		m.box(Vector3(-0.95, DECK + 0.3, 1.45 + i * 0.4), Vector3(0.95, DECK + 0.38, 1.6 + i * 0.4), HULL[2])
	for i: int in 3:
		m.box(Vector3(-0.68 + i * 0.6, DECK + 0.3, 1.35), Vector3(-0.53 + i * 0.6, DECK + 0.37, 3.25), HULL[2])
	# the rowing boat
	for s: int in [-1, 1]:
		m.box(Vector3(1.85 + s * 0.42 - 0.07, DECK + 0.1, 1.3), Vector3(1.85 + s * 0.42 + 0.07, DECK + 0.6, 3.6), HULL[2], true)
	m.box(Vector3(1.45, DECK + 0.1, 1.2), Vector3(2.25, DECK + 0.22, 3.7), HULL[0], true)
	m.box(Vector3(1.45, DECK + 0.1, 1.2), Vector3(2.25, DECK + 0.6, 1.34), HULL[2], true)
	m.box(Vector3(1.6, DECK + 0.1, 3.6), Vector3(2.1, DECK + 0.64, 3.85), HULL[2], true)
	for z: float in [1.9, 2.8]:
		m.box(Vector3(1.45, DECK + 0.42, z), Vector3(2.25, DECK + 0.5, z + 0.22), DECK_COLORS[0], true)
	# the capstan, barrels and crates
	m.box(Vector3(-0.28, DECK, -4.2), Vector3(0.28, DECK + 0.75, -3.64), RAIL)
	m.box(Vector3(-0.38, DECK + 0.75, -4.3), Vector3(0.38, DECK + 0.92, -3.54), HULL[2], true)
	for at: Vector3 in [Vector3(-2.2, DECK, -2.0), Vector3(-2.2, DECK, -2.7), Vector3(2.2, DECK, -2.3)]:
		m.box(at - Vector3(0.27, 0, 0.27), at + Vector3(0.27, 0.72, 0.27), HULL[2])
		for y: float in [0.12, 0.5]:
			m.box(at + Vector3(-0.3, y, -0.3), at + Vector3(0.3, y + 0.09, 0.3), IRON, true)
	m.box(Vector3(-2.4, DECK, 3.9), Vector3(-1.7, DECK + 0.65, 4.6), DECK_COLORS[1])
	m.box(Vector3(-2.44, DECK + 0.52, 3.86), Vector3(-1.66, DECK + 0.66, 4.64), HULL[2], true)
	m.box(Vector3(-0.3, BOW_DECK, 7.3), Vector3(0.3, BOW_DECK + 0.4, 7.7), RAIL)


## Masts, yards with rolls of furled sail, the ropes.
static func rigging() -> ArrayMesh:
	var m := MeshBuilder.new()
	for mast: Array in [[FORE_MAST, 15.0, 8.4], [MAIN_MAST, 18.0, 9.2]]:
		var z: float = mast[0]
		var height: float = mast[1]
		var yard: float = mast[2]
		m.box(Vector3(-0.22, DECK, z - 0.22), Vector3(0.22, yard + 0.8, z + 0.22), MAST)
		m.box(Vector3(-0.15, yard + 0.8, z - 0.15), Vector3(0.15, height, z + 0.15), MAST)
		m.box(Vector3(-0.2, height, z - 0.2), Vector3(0.2, height + 0.15, z + 0.2), GOLD, true)
		m.box(Vector3(-0.75, yard + 0.55, z - 0.6), Vector3(0.75, yard + 0.7, z + 0.6), YARD, true)
		for ring: float in [DECK + 1.2, DECK + 3.2, yard - 0.8]:
			m.box(Vector3(-0.26, ring, z - 0.26), Vector3(0.26, ring + 0.12, z + 0.26), IRON, true)
		for y: Array in yards(z):
			var half: float = y[1]
			m.box(Vector3(-half, y[0], z + 0.24), Vector3(half, y[0] + 0.24, z + 0.48), YARD, true)
			for s: int in [-1, 1]:
				_beam(m, Vector3(s * half * 0.92, y[0] + 0.24, z + 0.36), Vector3(0, y[0] + 1.7, z), 0.06, ROPE)
		# shrouds with ratlines on both sides
		for s: int in [-1, 1]:
			var foot_x := half_width(2.7, z) - 0.1
			for i: int in 4:
				_beam(m, Vector3(s * foot_x, 2.7, z - 1.5 + i * 0.6), Vector3(s * 0.4, yard + 0.5, z - 0.25 + i * 0.1), 0.07, ROPE)
			for i: int in 12:
				var k := (i + 1) / 14.0
				var x := s * lerpf(foot_x, 0.4, k)
				var y := lerpf(2.7, yard + 0.5, k)
				m.box(Vector3(x - 0.03, y, lerpf(z - 1.5, z - 0.25, k)), Vector3(x + 0.03, y + 0.06, lerpf(z + 0.3, z + 0.05, k)), ROPE, true)
			_beam(m, Vector3(s * 0.7, yard + 0.7, z), Vector3(s * 0.12, height - 1.2, z), 0.06, ROPE)
	# stays between the bowsprit and the masts
	for stay: Array in [[Vector3(0, 5.2, 14.0), Vector3(0, 14.4, FORE_MAST)], [Vector3(0, 4.4, 11.6), Vector3(0, 9.0, FORE_MAST)],
			[Vector3(0, 9.0, FORE_MAST - 0.2), Vector3(0, 17.0, MAIN_MAST)], [Vector3(0, 2.8, FORE_MAST - 0.6), Vector3(0, 9.9, MAIN_MAST)]]:
		_beam(m, stay[0], stay[1], 0.07, ROPE)
	for s: int in [-1, 1]:
		_beam(m, Vector3(s * 1.9, 4.3, -8.6), Vector3(0, 16.6, MAIN_MAST - 0.1), 0.06, ROPE)
	# the boom of the sail behind the main mast (its gaff moves, see gaff); the pole of the stern flag
	_beam(m, Vector3(0, 5.5, MAIN_MAST - 0.2), Vector3(0, 6.0, -9.2), 0.22, YARD)
	_beam(m, Vector3(0, 4.4, -10.0), Vector3(0, 7.3, -11.0), 0.12, MAST)
	return m.build()


## Yards of a mast: [height, half of the length].
static func yards(mast: float) -> Array[Array]:
	var fore: Array[Array] = [[8.0, 4.2], [12.2, 3.2]]
	var main: Array[Array] = [[8.8, 4.6], [14.2, 3.5]]
	return fore if mast > 0.0 else main


## The upper beam of the sail behind the main mast, from the mast along -z. It comes down when the sail is furled.
static func gaff() -> ArrayMesh:
	var m := MeshBuilder.new()
	_beam(m, Vector3(0, 0, 0.15), Vector3(0, 0, -6.0), 0.2, YARD)
	return m.build()


## Sails: [mesh, where it hangs, its basis when furled (set: none)].
static func sails() -> Array[Array]:
	var out: Array[Array] = []
	var roll := Basis.from_scale(Vector3(0.97, 0.07, 0.5))
	for mast: float in [FORE_MAST, MAIN_MAST]:
		var y := yards(mast)
		var low := 3.9 if mast > 0.0 else 4.5
		out.append([_square(y[0][1] - 0.25, y[0][1] - 0.05, y[0][0] - low, 1.0), Vector3(0, y[0][0], mast + 0.38), roll])
		out.append([_square(y[1][1] - 0.2, y[0][1] - 0.5, y[1][0] - y[0][0] - 0.5, 0.8), Vector3(0, y[1][0], mast + 0.38), roll])
	# behind the main mast (SPANKER), folded down onto its sloping boom; and two between the fore mast and the bowsprit
	var z := MAIN_MAST - 0.35
	out.append([_sheet([THROAT, PEAK, Vector3(0, 0.2, -6.2), Vector3.ZERO], 0.5), Vector3(0, 5.7, z), Basis(Vector3(0.8, 0, 0), Vector3(0, 0.07, 0), Vector3(0, -0.075, 1))])
	out.append([_sheet([Vector3(0, 0, 0), Vector3(0, 7.6, -7.9), Vector3(0, -0.3, -6.3), Vector3(0, -0.2, -0.4)], 0.6), Vector3(0, 5.3, 13.5), Basis.from_scale(Vector3(0.2, 0.03, 0.25))])
	out.append([_sheet([Vector3(0, 0, 0), Vector3(0, 4.0, -6.2), Vector3(0, -0.4, -4.6), Vector3(0, -0.1, -0.3)], 0.5), Vector3(0, 4.7, 11.3), Basis.from_scale(Vector3(0.2, 0.03, 0.25))])
	return out


## A square sail hanging from y = 0, full of wind from behind.
static func _square(top_half: float, low_half: float, height: float, belly: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	const COLUMNS := 10
	const ROWS := 7
	var at := func(c: int, r: int) -> Vector3:
		var u := c / float(COLUMNS) * 2.0 - 1.0
		var v := r / float(ROWS)
		# the lower edge is cut in an arch
		return Vector3(u * lerpf(top_half, low_half, v), -v * height + (0.45 * (1.0 - u * u) * v),
			belly * sin(PI * minf(v * 0.8 + 0.08, 1.0)) * (1.0 - 0.55 * u * u))
	for r: int in ROWS:
		for c: int in COLUMNS:
			var a: Vector3 = at.call(c, r)
			var b: Vector3 = at.call(c + 1, r)
			var d: Vector3 = at.call(c + 1, r + 1)
			var e: Vector3 = at.call(c, r + 1)
			var normal := (b - a).cross(e - a).normalized()
			m.quad(a, b, d, e, normal if normal.z > 0.0 else -normal, CLOTH[0 if c % 2 else 2] if r != 2 else CLOTH[1])
	return m.build()


## A sail between four corners.
static func _sheet(corners: Array[Vector3], belly: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	const N := 7
	var at := func(c: int, r: int) -> Vector3:
		var u := c / float(N)
		var v := r / float(N)
		return corners[0].lerp(corners[1], u).lerp(corners[3].lerp(corners[2], u), v) + Vector3(belly * sin(PI * u) * sin(PI * v), 0, 0)
	for r: int in N:
		for c: int in N:
			var a: Vector3 = at.call(c, r)
			var b: Vector3 = at.call(c + 1, r)
			var d: Vector3 = at.call(c + 1, r + 1)
			var e: Vector3 = at.call(c, r + 1)
			var normal := (d - a).cross(e - b).normalized()
			if normal != Vector3.ZERO:
				m.quad(a, b, d, e, normal, CLOTH[r % 3])
	return m.build()


## A flag flying along +z from its pole at the origin, 10 cm a pixel; both sides show the ship the right way round.
static func flag() -> ArrayMesh:
	var m := MeshBuilder.new()
	const W := 26
	const H := 16
	for r: int in H:
		var c := 0
		while c < W:
			var gold := _golden(c, r, W, H)
			var to := c + 1
			while to < W and to - c < 3 and _golden(to, r, W, H) == gold:
				to += 1
			var y := -r * 0.1
			m.quad(Vector3(0, y, c * 0.1), Vector3(0, y, to * 0.1), Vector3(0, y - 0.1, to * 0.1), Vector3(0, y - 0.1, c * 0.1), Vector3.RIGHT,
				FLAG_GOLD if gold else FLAG_BLUE)
			c = to
	return m.build()


static func _golden(c: int, r: int, w: int, h: int) -> bool:
	if c == 0 or r == 0 or c == w - 1 or r == h - 1:
		return true
	var x := c - 3
	var y := r - 2
	return y >= 0 and y < EMBLEM.size() and x >= 0 and x < EMBLEM[y].length() and EMBLEM[y][x] == "#"


## Foam along the waterline, lying on the water.
static func foam() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in range(-48, 50):
		var z := i * V
		var w := half_width(0.05, z + V * 0.5)
		if w <= 0.0:
			continue
		var wide := 0.18 + 0.22 * fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		for s: int in [-1, 1]:
			m.quad(Vector3(s * (w - V), 0, z), Vector3(s * (w + wide), 0, z), Vector3(s * (w + wide), 0, z + V), Vector3(s * (w - V), 0, z + V), Vector3.UP, Color(0.93, 0.98, 0.97, 0.75))
	return m.build()


## The wake behind a sailing ship: two spreading lines of foam and churned water between them.
static func wake() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in 90:
		var z := 8.0 - i * 0.4
		var k := i / 90.0
		var side := 1.2 + (8.0 - z) * 0.16
		for s: int in [-1, 1]:
			for j: int in 3:
				var n := fposmod(sin(i * 12.9898 + j * 78.233 + s * 3.1) * 43758.5453, 1.0)
				if n < 0.35 + k * 0.45:
					continue
				var x := s * (side + (j - 1) * 0.4 + n * 0.3)
				m.quad(Vector3(x, 0, z), Vector3(x + 0.4, 0, z), Vector3(x + 0.4, 0, z + 0.4), Vector3(x, 0, z + 0.4), Vector3.UP, Color(0.93, 0.98, 0.97, 0.8 * (1.0 - k)))
		if z < -9.5:
			for j: int in 7:
				var n := fposmod(sin(i * 39.346 + j * 11.135) * 24634.6345, 1.0)
				if n > 0.42 + k * 0.5:
					var x := (j - 3) * 0.5
					m.quad(Vector3(x, 0, z), Vector3(x + 0.4, 0, z), Vector3(x + 0.4, 0, z + 0.4), Vector3(x, 0, z + 0.4), Vector3.UP, Color(0.93, 0.98, 0.97, 0.7 * (1.0 - k)))
	return m.build()


## A square bar between two points.
static func _beam(m: MeshBuilder, a: Vector3, b: Vector3, thick: float, color: Color) -> void:
	var ahead := (b - a).normalized()
	var side := ahead.cross(Vector3.UP if absf(ahead.y) < 0.95 else Vector3.RIGHT).normalized() * thick * 0.5
	var up := side.cross(ahead).normalized() * thick * 0.5
	var dark := Color(color.r * 0.88, color.g * 0.88, color.b * 0.88, color.a)
	for f: Array in [[side + up, side - up, side, dark], [-side + up, -side - up, -side, dark], [side + up, -side + up, up, color], [side - up, -side - up, -up, dark]]:
		m.quad(a + f[0], b + f[0], b + f[1], a + f[1], (f[2] as Vector3).normalized(), f[3])
	m.quad(a + side + up, a - side + up, a - side - up, a + side - up, -ahead, dark)
	m.quad(b + side + up, b - side + up, b - side - up, b + side - up, ahead, dark)
