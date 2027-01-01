class_name EngineModels
extends RefCounted
## The engines of the castle after assets/concepts/military/castle_engines_v01.jpg, as parts that EnginesView moves: a ballista
## on a post with crossed feet, a mangonel on wheels with its bundle of twisted rope, a trebuchet on a round turntable with an
## eight-sided box of stones, the gun of the battery. Then what they throw and what lies beside them. All look towards +z and
## stand on 0; parts that turn have their pivot in the middle.

const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const IRON := Color("#3b3f46", 0.0)
const STEEL := Color("#8f979e", 0.0)
const ROPE := Color("#d5bd84", 0.0)
const ROPE_DARK := Color("#a98f5c", 0.0)
const STONE: Array[Color] = [Color("#a9a69e", 0.0), Color("#bcb8ae", 0.0), Color("#93908a", 0.0)]
const BLUE := Color("#27508f", 0.0)
const GOLD := Color("#e9b44c", 0.0)
const CLOTH := Color("#8c8468", 0.0)
const STRAW: Array[Color] = [Color("#e0bb62", 0.0), Color("#cda64e", 0.0), Color("#ecd083", 0.0)]
const SCARF := Color("#3f7d4a", 0.0)
## Pivots.
const TOP := Vector3(0, 1.02, 0)
const BOW := Vector3(0.34, 0.16, 0.66)
const BOW_LONG := 0.8
const NUT := -0.62
const SPOON := Vector3(0, 0.5, 0.12)
const SPOON_LONG := 1.72
const AXLE := Vector3(0, 3.25, 0)
const LONG := 3.45
const SHORT := 1.05
const SLING := 1.5
const FLOOR := 0.27

static var _kept: Dictionary[StringName, ArrayMesh] = {}


static func mesh(what: StringName) -> ArrayMesh:
	if not _kept.has(what):
		var m := MeshBuilder.new()
		part(m, what)
		for i: int in m.colors.size():
			m.colors[i].a = 0.0
		_kept[what] = m.build()
	return _kept[what]


static func part(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"ballista_foot":
			_ballista_foot(m)
		&"ballista_top":
			_ballista_top(m)
		&"bow":
			_bow(m)
		&"bolt":
			_bolt(m)
		&"mangonel_frame":
			_mangonel_frame(m)
		&"spoon":
			_spoon(m)
		&"turntable":
			_turntable(m)
		&"trebuchet_frame":
			_trebuchet_frame(m)
		&"beam":
			_throwing_beam(m)
		&"weight":
			_weight(m)
		&"winch":
			_winch(m)
		&"rope":
			# one metre along +z
			m.box(Vector3(-0.022, -0.022, 0), Vector3(0.022, 0.022, 1), ROPE, true)
		&"pouch":
			m.box(Vector3(-0.2, -0.05, -0.2), Vector3(0.2, 0.0, 0.2), BatteryModels._tint(ROPE_DARK, 0.8), true)
		&"stone":
			_stone(m, 0.13, 0)
		&"big_stone":
			_stone(m, 0.3, 1)
		&"ball":
			_stone(m, 0.13, 2)
		&"cheese":
			_cheese(m)
		&"bolts":
			_bolts(m)
		&"pile":
			_pile(m)
		&"grease":
			_grease(m)
		&"coil":
			for i: int in 3:
				var r := 0.26 - 0.03 * i
				for k: int in 8:
					var a := k * TAU / 8.0
					var b := (k + 1) * TAU / 8.0
					m.beam(Vector3(cos(a) * r, 0.05 + i * 0.08, sin(a) * r), Vector3(cos(b) * r, 0.05 + i * 0.08, sin(b) * r), 0.09, ROPE if i % 2 == 0 else ROPE_DARK)
		&"basket":
			_basket(m)
		&"ladder":
			# one metre of it, upwards
			for s: int in [-1, 1]:
				m.box(Vector3(s * 0.25 - 0.035, 0, -0.035), Vector3(s * 0.25 + 0.035, 1.0, 0.035), LIGHT, true)
			for k: int in 3:
				m.box(Vector3(-0.25, 0.13 + k * 0.333, -0.03), Vector3(0.25, 0.19 + k * 0.333, 0.03), WOOD, true)
		&"raft":
			_raft(m)
		&"straw_raven":
			straw_raven(m)
		&"pot":
			_pot(m)
		&"cut_ship":
			_cut_ship(m)
		&"timber":
			_timber(m)
		&"ring":
			for i: int in 32:
				if i % 4 == 3:
					continue
				var a := Vector2.from_angle(i * TAU / 32.0)
				var b := Vector2.from_angle((i + 1) * TAU / 32.0)
				m.quad(Vector3(a.x * 0.84, 0, a.y * 0.84), Vector3(b.x * 0.84, 0, b.y * 0.84), Vector3(b.x, 0, b.y), Vector3(a.x, 0, a.y), Vector3.UP, Color.WHITE)
		&"cover_0", &"cover_1", &"cover_2", &"cover_3":
			_cover(m, String(what).right(1).to_int())


static func _octagon(m: MeshBuilder, mid: Vector3, r: float, low: float, high: float, c: Color, lid: Color) -> void:
	for k: int in 8:
		var a := Vector2.from_angle((k + 0.5) * TAU / 8.0) * r
		var b := Vector2.from_angle((k + 1.5) * TAU / 8.0) * r
		var n := (a + b).normalized()
		var side := BatteryModels._tint(c, 0.94 + 0.05 * (k % 3))
		m.quad(mid + Vector3(a.x, low, a.y), mid + Vector3(b.x, low, b.y), mid + Vector3(b.x, high, b.y), mid + Vector3(a.x, high, a.y), Vector3(n.x, 0, n.y), side)
		m.quad(mid + Vector3(0, high, 0), mid + Vector3(a.x, high, a.y), mid + Vector3(b.x, high, b.y), mid + Vector3(0, high, 0), Vector3.UP, lid)


# --- ballista ------------------------------------------------------------------------------------------------

static func _ballista_foot(m: MeshBuilder) -> void:
	for a: float in [PI * 0.25, PI * 0.75]:
		var d := Vector3(cos(a), 0, sin(a)) * 0.78
		m.beam(-d + Vector3(0, 0.08, 0), d + Vector3(0, 0.08, 0), 0.16, WOOD)
		for s: int in [-1, 1]:
			m.beam(d * s * 0.86 + Vector3(0, 0.14, 0), Vector3(0, 0.68, 0) + d * s * 0.1, 0.1, LIGHT)
			m.box(d * s - Vector3(0.11, 0, 0.11), d * s + Vector3(0.11, 0.18, 0.11), IRON)
	m.box(Vector3(-0.12, 0.1, -0.12), Vector3(0.12, 0.9, 0.12), LIGHT)
	for y: float in [0.3, 0.74]:
		m.box(Vector3(-0.145, y, -0.145), Vector3(0.145, y + 0.08, 0.145), IRON, true)
	_octagon(m, Vector3.ZERO, 0.2, 0.9, 0.99, IRON, STEEL)


static func _ballista_top(m: MeshBuilder) -> void:
	# the stock with its groove
	m.box(Vector3(-0.13, 0.0, -1.1), Vector3(0.13, 0.14, 0.98), LIGHT, true)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.1 - 0.035, 0.14, -0.72), Vector3(s * 0.1 + 0.035, 0.21, 0.98), WOOD, true)
		m.box(Vector3(s * 0.135 - 0.01, 0.03, -0.9), Vector3(s * 0.135 + 0.01, 0.07, 0.8), IRON, true)
	m.box(Vector3(-0.14, -0.02, 0.92), Vector3(0.14, 0.17, 1.0), IRON, true)
	# the frame with two bundles of rope
	for y: float in [-0.16, 0.42]:
		m.box(Vector3(-0.52, y, 0.52), Vector3(0.52, y + 0.11, 0.8), WOOD, true)
		for s: int in [-1, 1]:
			m.box(Vector3(s * 0.34 - 0.13, y - 0.02, 0.53), Vector3(s * 0.34 + 0.13, y + 0.13, 0.79), IRON, true)
			m.box(Vector3(s * 0.34 - 0.09, y + (0.11 if y > 0.0 else -0.07), 0.57), Vector3(s * 0.34 + 0.09, y + (0.17 if y > 0.0 else 0.0), 0.75), BatteryModels.BRONZE, true)
	for s: int in [-1, 1]:
		for k: int in 3:
			m.box(Vector3(s * 0.34 - 0.075 + 0.05 * k, -0.05, 0.6 + 0.02 * (k % 2)), Vector3(s * 0.34 - 0.03 + 0.05 * k, 0.42, 0.72 + 0.02 * (k % 2)), ROPE if k % 2 == 0 else ROPE_DARK, true)
		m.box(Vector3(s * 0.52 - 0.03, -0.16, 0.56), Vector3(s * 0.52 + 0.03, 0.53, 0.76), LIGHT, true)
	# a little shield with our sun
	m.box(Vector3(-0.17, 0.53, 0.62), Vector3(0.17, 0.82, 0.68), BLUE, true)
	for s: int in [-1, 1]:
		m.box(Vector3(-0.07, 0.61, 0.65 + s * 0.035 - 0.008), Vector3(0.07, 0.75, 0.65 + s * 0.035 + 0.008), GOLD, true)
		m.box(Vector3(-0.11, 0.665, 0.65 + s * 0.035 - 0.006), Vector3(0.11, 0.695, 0.65 + s * 0.035 + 0.006), GOLD, true)
	# where the winch sits
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.17 - 0.03, -0.03, -1.05), Vector3(s * 0.17 + 0.03, 0.26, -0.87), WOOD, true)


## From the bundle outwards along +x.
static func _bow(m: MeshBuilder) -> void:
	m.beam(Vector3(-0.12, 0, 0), Vector3(0.42, 0, 0.03), 0.1, LIGHT)
	m.beam(Vector3(0.38, 0, 0.03), Vector3(BOW_LONG, 0, -0.04), 0.075, LIGHT)
	m.box(Vector3(0.36, -0.06, -0.04), Vector3(0.43, 0.06, 0.09), IRON, true)
	m.box(Vector3(BOW_LONG - 0.05, -0.06, -0.1), Vector3(BOW_LONG + 0.03, 0.06, 0.02), IRON, true)


static func _bolt(m: MeshBuilder) -> void:
	m.box(Vector3(-0.03, -0.03, -0.6), Vector3(0.03, 0.03, 0.55), LIGHT, true)
	m.box(Vector3(-0.055, -0.055, 0.5), Vector3(0.055, 0.055, 0.62), IRON, true)
	m.box(Vector3(-0.03, -0.03, 0.62), Vector3(0.03, 0.03, 0.78), STEEL, true)
	m.box(Vector3(-0.13, -0.01, -0.58), Vector3(0.13, 0.01, -0.34), BLUE, true)
	m.box(Vector3(-0.01, -0.01, -0.58), Vector3(0.01, 0.13, -0.34), GOLD, true)


# --- mangonel ------------------------------------------------------------------------------------------------

static func _mangonel_frame(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.56 - 0.1, 0.26, -1.25), Vector3(s * 0.56 + 0.1, 0.5, 1.2), LIGHT, true)
		for z: float in [-0.95, 0.85]:
			BatteryModels.wheel(m, Vector3(s * 0.76, 0.25, z), 0.25, s)
		# uprights with struts
		m.box(Vector3(s * 0.56 - 0.09, 0.5, 0.36), Vector3(s * 0.56 + 0.09, 1.72, 0.56), LIGHT)
		m.beam(Vector3(s * 0.56, 0.5, 1.12), Vector3(s * 0.56, 1.46, 0.5), 0.13, WOOD)
		m.beam(Vector3(s * 0.56, 0.5, -0.5), Vector3(s * 0.56, 1.2, 0.4), 0.11, WOOD)
		for y: float in [0.62, 1.36]:
			m.box(Vector3(s * 0.56 - 0.11, y, 0.34), Vector3(s * 0.56 + 0.11, y + 0.07, 0.58), IRON, true)
		# the iron plates that hold the bundle
		m.box(Vector3(s * 0.67 - 0.03, 0.3, -0.1), Vector3(s * 0.67 + 0.03, 0.72, 0.34), IRON, true)
		m.box(Vector3(s * 0.72 - 0.05, 0.42, 0.02), Vector3(s * 0.72 + 0.05, 0.6, 0.22), BatteryModels.BRONZE, true)
		m.box(Vector3(s * 0.56 - 0.11, 0.25, -1.28), Vector3(s * 0.56 + 0.11, 0.52, -1.14), IRON, true)
	for z: float in [-1.12, 1.08]:
		m.box(Vector3(-0.5, 0.28, z - 0.1), Vector3(0.5, 0.48, z + 0.1), WOOD, true)
	for z: float in [-0.95, 0.85]:
		m.box(Vector3(-0.72, 0.19, z - 0.06), Vector3(0.72, 0.29, z + 0.06), WOOD, true)
	# the bar the arm strikes, padded with a sack
	m.box(Vector3(-0.7, 1.58, 0.34), Vector3(0.7, 1.8, 0.58), LIGHT, true)
	m.box(Vector3(-0.26, 1.52, 0.2), Vector3(0.26, 1.86, 0.4), Color("#c5ad7a"), true)
	for x: float in [-0.2, 0.14]:
		m.box(Vector3(x, 1.5, 0.18), Vector3(x + 0.06, 1.88, 0.62), ROPE_DARK, true)
	# the twisted bundle
	for k: int in 11:
		var a := k * 0.55
		for j: int in 2:
			var d := Vector2.from_angle(a + j * PI) * 0.09
			m.box(Vector3(-0.47 + k * 0.085, 0.43 + d.x, 0.05 + d.y), Vector3(-0.38 + k * 0.085, 0.57 + d.x, 0.19 + d.y), ROPE if (k + j) % 2 else ROPE_DARK, true)
	# our colours on the sides
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.67 - 0.012, 0.32, -0.72), Vector3(s * 0.67 + 0.012, 0.47, -0.42), BLUE, true)
		m.box(Vector3(s * 0.67 - 0.02, 0.36, -0.62), Vector3(s * 0.67 + 0.02, 0.43, -0.52), GOLD, true)


## Upwards along +y, its bowl open towards +z: lying back it looks up.
static func _spoon(m: MeshBuilder) -> void:
	m.box(Vector3(-0.085, -0.16, -0.075), Vector3(0.085, 1.0, 0.075), LIGHT, true)
	m.box(Vector3(-0.07, 1.0, -0.06), Vector3(0.07, SPOON_LONG - 0.1, 0.06), LIGHT, true)
	for y: float in [0.42, 0.98]:
		m.box(Vector3(-0.1, y, -0.09), Vector3(0.1, y + 0.07, 0.09), IRON, true)
	var mid := Vector3(0, SPOON_LONG + 0.1, 0)
	m.box(mid + Vector3(-0.24, -0.24, -0.1), mid + Vector3(0.24, 0.24, -0.03), STONE[2], true)
	for s: int in [-1, 1]:
		m.box(mid + Vector3(s * 0.25 - 0.045, -0.2, -0.07), mid + Vector3(s * 0.25 + 0.045, 0.2, 0.12), STONE[0], true)
		m.box(mid + Vector3(-0.2, s * 0.25 - 0.045, -0.07), mid + Vector3(0.2, s * 0.25 + 0.045, 0.12), STONE[1], true)


# --- trebuchet -----------------------------------------------------------------------------------------------

static func _turntable(m: MeshBuilder) -> void:
	_octagon(m, Vector3.ZERO, 2.2, 0.0, 0.12, WOOD, BatteryModels._tint(WOOD, 1.08))
	_octagon(m, Vector3.ZERO, 2.02, 0.12, 0.24, LIGHT, LIGHT)
	for i: int in 10:
		var x := -1.75 + i * 0.35
		var half := sqrt(maxf(1.86 * 1.86 - absf(x + 0.17) * absf(x + 0.17), 0.05))
		m.box(Vector3(x + 0.015, 0.24, -half), Vector3(x + 0.335, 0.27, half), BatteryModels._tint(LIGHT, [0.95, 1.06, 1.0, 1.1][i % 4]))
	for k: int in 8:
		var a := Vector2.from_angle(k * TAU / 8.0) * 2.06
		m.box(Vector3(a.x - 0.07, 0.1, a.y - 0.07), Vector3(a.x + 0.07, 0.27, a.y + 0.07), IRON)


static func _trebuchet_frame(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		var x := s * 0.78
		m.box(Vector3(x - 0.11, 0.27, -1.6), Vector3(x + 0.11, 0.47, 1.6), LIGHT, true)
		m.beam(Vector3(x, 0.4, -1.42), Vector3(x, AXLE.y, -0.05), 0.19, LIGHT)
		m.beam(Vector3(x, 0.4, 1.42), Vector3(x, AXLE.y, 0.05), 0.19, LIGHT)
		m.box(Vector3(x - 0.07, 1.42, -0.95), Vector3(x + 0.07, 1.58, 0.95), WOOD, true)
		m.beam(Vector3(x, 0.47, 0), Vector3(x, 1.45, 0), 0.13, WOOD)
		# struts to the sides
		m.beam(Vector3(s * 1.5, 0.34, -0.25), Vector3(x + s * 0.02, 2.3, -0.3), 0.12, WOOD)
		m.box(Vector3(x - 0.16, AXLE.y - 0.17, -0.17), Vector3(x + 0.16, AXLE.y + 0.17, 0.17), IRON, true)
		m.box(Vector3(x + s * 0.16 - 0.05, AXLE.y - 0.07, -0.07), Vector3(x + s * 0.16 + 0.05, AXLE.y + 0.07, 0.07), BatteryModels.BRONZE, true)
		m.box(Vector3(x - 0.13, 0.25, -1.64), Vector3(x + 0.13, 0.5, -1.5), IRON, true)
		m.box(Vector3(x - 0.13, 0.25, 1.5), Vector3(x + 0.13, 0.5, 1.64), IRON, true)
	for z: float in [-1.42, 1.3]:
		m.box(Vector3(-0.7, 0.28, z - 0.09), Vector3(0.7, 0.44, z + 0.09), WOOD, true)
	m.box(Vector3(-0.95, AXLE.y - 0.06, -0.06), Vector3(0.95, AXLE.y + 0.06, 0.06), IRON, true)
	# the trough for the sling
	m.box(Vector3(-0.24, 0.27, -1.5), Vector3(0.24, 0.31, 1.2), BatteryModels._tint(WOOD, 0.9))
	# a flag on top of one side
	m.box(Vector3(0.75, AXLE.y + 0.17, -0.03), Vector3(0.81, AXLE.y + 1.15, 0.03), LIGHT)
	for k: int in 3:
		m.box(Vector3(0.768, AXLE.y + 0.72 + 0.05 * k, -0.06 - 0.17 * (k + 1)), Vector3(0.792, AXLE.y + 1.12 - 0.05 * k, -0.03 - 0.17 * k), BLUE if k != 1 else GOLD, true)


## The long end upwards, the short one with the weight down.
static func _throwing_beam(m: MeshBuilder) -> void:
	m.box(Vector3(-0.13, -SHORT - 0.1, -0.13), Vector3(0.13, 0.9, 0.13), LIGHT, true)
	m.box(Vector3(-0.1, 0.9, -0.1), Vector3(0.1, 2.2, 0.1), LIGHT, true)
	m.box(Vector3(-0.07, 2.2, -0.07), Vector3(0.07, LONG, 0.07), LIGHT, true)
	for y: float in [-0.8, -0.3, 0.3, 0.84]:
		m.box(Vector3(-0.15, y, -0.15), Vector3(0.15, y + 0.09, 0.15), IRON, true)
	for y: float in [1.5, 2.16, 2.8]:
		m.box(Vector3(-0.115, y, -0.115), Vector3(0.115, y + 0.12, 0.115), ROPE, true)
	m.box(Vector3(-0.03, LONG, -0.03), Vector3(0.03, LONG + 0.16, 0.03), IRON, true)


## Hangs from 0.
static func _weight(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.2 - 0.03, -0.42, -0.06), Vector3(s * 0.2 + 0.03, 0.08, 0.06), IRON, true)
	m.box(Vector3(-0.24, -0.04, -0.04), Vector3(0.24, 0.04, 0.04), IRON, true)
	# six sides, seen from the side
	var ring: Array[Vector2] = []
	for k: int in 6:
		ring.append(Vector2.from_angle(k * TAU / 6.0) * 0.62 + Vector2(0, -0.95))
	for k: int in 6:
		var a := ring[k]
		var b := ring[(k + 1) % 6]
		var n := ((a + b) * 0.5 - Vector2(0, -0.95)).normalized()
		m.quad(Vector3(-0.5, a.y, a.x), Vector3(0.5, a.y, a.x), Vector3(0.5, b.y, b.x), Vector3(-0.5, b.y, b.x), Vector3(0, n.y, n.x), BatteryModels._tint(WOOD, 0.95 + 0.06 * (k % 3)))
		for s: int in [-1, 1]:
			m.quad(Vector3(s * 0.5, -0.95, 0), Vector3(s * 0.5, a.y, a.x), Vector3(s * 0.5, b.y, b.x), Vector3(s * 0.5, -0.95, 0), Vector3(s, 0, 0), BatteryModels._tint(LIGHT, 0.96 + 0.05 * (k % 2)))
			m.beam(Vector3(s * 0.5, a.y, a.x), Vector3(s * 0.5, b.y, b.x), 0.08, IRON)
	# stones look out of it, and our sun is on it
	for k: int in 5:
		m.box(Vector3(-0.42 + k * 0.17, -0.44, -0.2 + 0.08 * (k % 3)), Vector3(-0.26 + k * 0.17, -0.34 + 0.03 * (k % 2), 0.04 + 0.08 * (k % 3)), STONE[k % 3])
	for s: int in [-1, 1]:
		for r: int in 4:
			var ray := MeshBuilder.new()
			ray.box(Vector3(-0.01, -0.035, -0.26), Vector3(0.01, 0.035, 0.26), GOLD, true)
			m.append(ray, Transform3D(Basis(Vector3.RIGHT, r * PI / 4.0), Vector3(s * 0.51, -0.95, 0)))
		m.box(Vector3(s * 0.52 - 0.012, -1.07, -0.12), Vector3(s * 0.52 + 0.012, -0.83, 0.12), GOLD, true)


# --- what belongs to them -------------------------------------------------------------------------------------

## A drum along x with a cross of bars at both ends, half a metre wide.
static func _winch(m: MeshBuilder) -> void:
	m.box(Vector3(-0.26, -0.07, -0.05), Vector3(0.26, 0.07, 0.05), LIGHT, true)
	m.box(Vector3(-0.26, -0.05, -0.07), Vector3(0.26, 0.05, 0.07), LIGHT, true)
	for x: float in [-0.12, -0.04, 0.04]:
		m.box(Vector3(x, -0.085, -0.085), Vector3(x + 0.06, 0.085, 0.085), ROPE, true)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.27 - 0.03, -0.05, -0.05), Vector3(s * 0.27 + 0.03, 0.05, 0.05), IRON, true)
		m.box(Vector3(s * 0.31 - 0.02, -0.34, -0.022), Vector3(s * 0.31 + 0.02, 0.34, 0.022), WOOD, true)
		m.box(Vector3(s * 0.31 - 0.02, -0.022, -0.34), Vector3(s * 0.31 + 0.02, 0.022, 0.34), WOOD, true)


static func _stone(m: MeshBuilder, r: float, shade: int) -> void:
	var c := STONE[1] if shade < 2 else BatteryModels.IRON
	m.box(Vector3(-r, -r * 0.6, -r * 0.6), Vector3(r, r * 0.6, r * 0.6), c, true)
	m.box(Vector3(-r * 0.6, -r, -r * 0.6), Vector3(r * 0.6, r, r * 0.6), BatteryModels._tint(c, 1.08), true)
	m.box(Vector3(-r * 0.6, -r * 0.6, -r), Vector3(r * 0.6, r * 0.6, r), BatteryModels._tint(c, 0.94), true)
	m.box(Vector3(-r * 0.82, -r * 0.82, -r * 0.82), Vector3(r * 0.82, r * 0.82, r * 0.82), c, true)


static func _cheese(m: MeshBuilder) -> void:
	var yellow := Color("#f2c445")
	for w: Vector2 in [Vector2(0.36, 0.15), Vector2(0.27, 0.27), Vector2(0.15, 0.36)]:
		m.box(Vector3(-w.x, -0.15, -w.y), Vector3(w.x, 0.15, w.y), yellow, true)
	for hole: Vector3 in [Vector3(-0.2, 0.155, 0.04), Vector3(0.09, 0.155, -0.16), Vector3(0.12, 0.155, 0.17), Vector3(-0.06, 0.155, -0.03)]:
		m.box(hole - Vector3(0.05, 0.02, 0.05), hole + Vector3(0.05, 0.004, 0.05), Color("#c9942a"))
	for s: int in [-1, 1]:
		m.box(Vector3(-0.1, -0.06, s * 0.363 - 0.004), Vector3(-0.02, 0.03, s * 0.363 + 0.004), Color("#c9942a"), true)


static func _bolts(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		for z: float in [-0.2, 0.2]:
			m.box(Vector3(s * 0.3 - 0.035, 0, z - 0.035), Vector3(s * 0.3 + 0.035, 0.62, z + 0.035), WOOD)
		m.box(Vector3(s * 0.3 - 0.03, 0.44, -0.24), Vector3(s * 0.3 + 0.03, 0.51, 0.24), LIGHT)
	for z: float in [-0.2, 0.2]:
		m.box(Vector3(-0.3, 0.1, z - 0.025), Vector3(0.3, 0.16, z + 0.025), LIGHT)
		m.box(Vector3(-0.3, 0.46, z - 0.025), Vector3(0.3, 0.52, z + 0.025), LIGHT)
	for i: int in 5:
		var one := MeshBuilder.new()
		_bolt(one)
		m.append(one, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.1), Vector3(-0.22 + i * 0.11, 0.62, -0.06 + 0.07 * (i % 2))))


static func _pile(m: MeshBuilder) -> void:
	for at: Vector3 in [Vector3(-0.3, 0.16, -0.18), Vector3(0.02, 0.16, -0.2), Vector3(0.33, 0.16, -0.16), Vector3(-0.15, 0.16, 0.12), Vector3(0.18, 0.16, 0.1), Vector3(-0.14, 0.42, -0.1), Vector3(0.17, 0.42, -0.1), Vector3(0.02, 0.66, -0.07)]:
		var one := MeshBuilder.new()
		_stone(one, 0.165, 0)
		m.append(one, Transform3D(Basis(Vector3.UP, at.x * 7.0), at))


static func _grease(m: MeshBuilder) -> void:
	_octagon(m, Vector3.ZERO, 0.19, 0.0, 0.34, WOOD, Color("#e7d9a2"))
	_octagon(m, Vector3.ZERO, 0.205, 0.07, 0.12, IRON, IRON)
	_octagon(m, Vector3.ZERO, 0.205, 0.25, 0.3, IRON, IRON)
	m.level(Vector2(-0.15, -0.15), Vector2(0.15, 0.15), 0.345, Color("#efe2ad"))
	m.beam(Vector3(0.05, 0.3, 0.02), Vector3(0.3, 0.72, 0.06), 0.05, LIGHT)


static func _basket(m: MeshBuilder) -> void:
	_octagon(m, Vector3.ZERO, 0.3, 0.0, 0.26, Color("#b98d4f"), Color("#8a6431"))
	_octagon(m, Vector3.ZERO, 0.325, 0.2, 0.27, Color("#a07a40"), Color("#8a6431"))
	for k: int in 6:
		var one := MeshBuilder.new()
		_stone(one, 0.115, 2)
		var a := k * TAU / 5.0
		m.append(one, Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.15, 0.3, sin(a) * 0.15) if k < 5 else Vector3(0, 0.44, 0)))


## Goods waiting to become an engine.
static func _timber(m: MeshBuilder) -> void:
	for i: int in 6:
		@warning_ignore("integer_division")
		var y := 0.02 + 0.17 * (i / 3)
		m.box(Vector3(-0.42 + 0.24 * (i % 3), y, -0.8), Vector3(-0.22 + 0.24 * (i % 3), y + 0.15, 0.8), BatteryModels._tint(LIGHT, [1.0, 0.93, 1.07][i % 3]))
	for z: float in [-0.5, 0.45]:
		m.box(Vector3(-0.44, 0.0, z), Vector3(0.28, 0.38, z + 0.07), ROPE)
	_octagon(m, Vector3(0.52, 0, 0.3), 0.2, 0, 0.3, WOOD, IRON)


# --- targets ---------------------------------------------------------------------------------------------------

static func _raft(m: MeshBuilder) -> void:
	for i: int in 9:
		var x := -2.0 + i * 0.45
		m.box(Vector3(x, -0.22, -1.35 + 0.08 * (i % 2)), Vector3(x + 0.4, 0.14, 1.35 - 0.06 * (i % 3)), BatteryModels._tint(WOOD, [1.1, 0.96, 1.18][i % 3]), true)
	for z: float in [-0.9, 0.82]:
		m.box(Vector3(-2.05, 0.14, z), Vector3(2.05, 0.26, z + 0.16), LIGHT)
		for x: float in [-1.4, 0.0, 1.35]:
			m.box(Vector3(x, 0.12, z - 0.04), Vector3(x + 0.1, 0.29, z + 0.2), ROPE)


## A dummy on a pole: a sack of straw with a green scarf and a face somebody took great care with.
static func straw_raven(m: MeshBuilder) -> void:
	m.box(Vector3(-0.05, 0, -0.05), Vector3(0.05, 1.0, 0.05), WOOD)
	m.box(Vector3(-0.72, 1.1, -0.045), Vector3(0.72, 1.19, 0.045), WOOD, true)
	m.box(Vector3(-0.28, 0.62, -0.2), Vector3(0.28, 1.34, 0.2), STRAW[0], true)
	m.box(Vector3(-0.22, 0.52, -0.16), Vector3(0.22, 0.64, 0.16), STRAW[1], true)
	m.box(Vector3(-0.3, 0.84, -0.215), Vector3(0.3, 0.91, 0.215), ROPE_DARK, true)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.48 - 0.2, 1.05, -0.1), Vector3(s * 0.48 + 0.2, 1.25, 0.1), STRAW[2], true)
		for k: int in 3:
			m.box(Vector3(s * (0.7 + 0.03 * k) - 0.05, 1.06 + 0.06 * k, -0.06 + 0.04 * k), Vector3(s * (0.74 + 0.03 * k) + 0.06, 1.1 + 0.06 * k, -0.02 + 0.04 * k), STRAW[k], true)
	m.box(Vector3(-0.2, 1.4, -0.19), Vector3(0.2, 1.78, 0.19), Color("#e8d3a0"), true)
	m.box(Vector3(-0.25, 1.32, -0.24), Vector3(0.25, 1.44, 0.24), SCARF, true)
	m.box(Vector3(0.05, 1.02, -0.27), Vector3(0.19, 1.36, -0.2), SCARF, true)
	# it looks at the castle, as grim as it can
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.09 - 0.03, 1.6, -0.2), Vector3(s * 0.09 + 0.03, 1.67, -0.185), Color("#22201d"), true)
		m.beam(Vector3(s * 0.03, 1.69, -0.195), Vector3(s * 0.15, 1.73, -0.195), 0.025, Color("#22201d"))
	m.box(Vector3(-0.09, 1.5, -0.2), Vector3(0.09, 1.53, -0.185), Color("#22201d"), true)


## Sits on a head at 1.78.
static func _pot(m: MeshBuilder) -> void:
	_octagon(m, Vector3.ZERO, 0.25, 0.0, 0.26, IRON, Color("#4d525a"))
	_octagon(m, Vector3.ZERO, 0.29, -0.03, 0.03, Color("#4d525a"), IRON)
	m.beam(Vector3(0.22, 0.12, 0), Vector3(0.62, 0.16, 0), 0.055, WOOD)


## A ship of boards: the pride of the carpenter.
static func _cut_ship(m: MeshBuilder) -> void:
	for i: int in 4:
		m.box(Vector3(-1.0 - 0.14 * i, 0.3 + i * 0.16, -0.05), Vector3(1.05 + 0.16 * i, 0.45 + i * 0.16, 0.05), BatteryModels._tint(WOOD, 1.0 + 0.09 * (i % 2)), true)
	m.box(Vector3(-1.5, 0.94, -0.05), Vector3(-0.9, 1.2, 0.05), WOOD, true)
	for x: float in [-0.45, 0.5]:
		m.box(Vector3(x - 0.05, 0.9, -0.04), Vector3(x + 0.05, 2.9, 0.04), LIGHT, true)
		for k: int in 2:
			var w := 0.48 - 0.12 * k
			m.box(Vector3(x - w, 1.25 + 0.8 * k, -0.07), Vector3(x + w, 1.9 + 0.75 * k, -0.045), Color("#4b5a4c"), true)
	m.box(Vector3(0.5, 2.75, -0.03), Vector3(0.95, 2.95, 0.03), Color("#2e3a33"), true)
	for s: int in [-1, 1]:
		m.beam(Vector3(s * 0.8, 0.2, 0.6), Vector3(s * 0.8, 0.85, 0.05), 0.07, LIGHT)


# --- rain -------------------------------------------------------------------------------------------------------

## A cloth over it, tied down, with the shape of what is below.
static func _cover(m: MeshBuilder, kind: int) -> void:
	var rows: Array[Vector4] = []  # x, half width low, half width high, height along z
	match kind:
		CastleEngine.Kind.CANNON:
			rows = [Vector4(-1.05, 0.5, 0.3, 0.62), Vector4(-0.5, 0.58, 0.36, 1.02), Vector4(0.4, 0.58, 0.34, 1.04), Vector4(1.4, 0.5, 0.26, 0.98)]
		CastleEngine.Kind.BALLISTA:
			rows = [Vector4(-1.12, 0.35, 0.22, 1.28), Vector4(-0.3, 0.55, 0.25, 1.34), Vector4(0.45, 0.95, 0.5, 1.66), Vector4(1.05, 0.8, 0.45, 1.5)]
		CastleEngine.Kind.MANGONEL:
			rows = [Vector4(-1.4, 0.8, 0.6, 0.66), Vector4(-0.4, 0.86, 0.5, 1.2), Vector4(0.2, 0.86, 0.6, 1.95), Vector4(0.62, 0.86, 0.6, 1.94), Vector4(1.35, 0.84, 0.6, 0.66)]
		_:
			# only the winch and the trough; nobody has so much cloth
			rows = [Vector4(-1.75, 0.5, 0.36, 0.5), Vector4(-1.3, 0.56, 0.36, 0.98), Vector4(-0.9, 0.5, 0.3, 0.6)]
	var low := 0.28 if kind != CastleEngine.Kind.BALLISTA else 0.72
	for i: int in rows.size() - 1:
		var a := rows[i]
		var b := rows[i + 1]
		var c := BatteryModels._tint(CLOTH, 1.0 + 0.07 * (i % 2))
		m.quad(Vector3(-a.z, a.w, a.x), Vector3(a.z, a.w, a.x), Vector3(b.z, b.w, b.x), Vector3(-b.z, b.w, b.x), Vector3.UP, BatteryModels._tint(c, 1.1))
		for s: int in [-1, 1]:
			m.quad(Vector3(s * a.y, low, a.x), Vector3(s * b.y, low, b.x), Vector3(s * b.z, b.w, b.x), Vector3(s * a.z, a.w, a.x), Vector3(s, 0.35, 0).normalized(), BatteryModels._tint(c, 0.93))
	for e: int in [0, rows.size() - 1]:
		var r := rows[e]
		m.quad(Vector3(-r.y, low, r.x), Vector3(r.y, low, r.x), Vector3(r.z, r.w, r.x), Vector3(-r.z, r.w, r.x), Vector3(0, 0, -1 if e == 0 else 1), BatteryModels._tint(CLOTH, 0.88))
	for i: int in range(1, rows.size() - 1):
		var r := rows[i]
		for s: int in [-1, 1]:
			m.beam(Vector3(s * (r.y + 0.02), low, r.x), Vector3(s * (r.z + 0.02), r.w + 0.02, r.x), 0.04, ROPE)
		m.beam(Vector3(-r.z, r.w + 0.02, r.x), Vector3(r.z, r.w + 0.02, r.x), 0.04, ROPE)
