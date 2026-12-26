class_name PortMeshes
extends RefCounted
## Things that stand around in a harbour (assets/concepts/port/decorations_v01.jpg), a rowing boat, a gull and
## a fishing rod. Large things are 3 × 2 m around the origin, small ones fit a cell; y = 0 is the deck.
## COLOR.a = 0: not alive (terrain.gdshader), so snow lies on them.

const WOOD := Color("#a87a4c", 0.0)
const WOOD_LIGHT := Color("#c29766", 0.0)
const WOOD_DARK := Color("#6d4a2d", 0.0)
const BEAM := Color("#5a3a22", 0.0)
const IRON := Color("#3d3c3e", 0.0)
const CLOTH := Color("#d8cba6", 0.0)
const CLOTH_DARK := Color("#bfae84", 0.0)
const SACK := Color("#c9ad78", 0.0)
const ROPE := Color("#cdb07a", 0.0)
const STONE := Color("#a39c90", 0.0)
const STONE_LIGHT := Color("#c4bcab", 0.0)
const GOLD := Color("#d9a83a", 0.0)
const RED := Color("#b33a30", 0.0)
const BLUE := Color("#3f6fb0", 0.0)
const WHITE := Color("#f0ead8", 0.0)
const FISH := Color("#8fa3b0", 0.0)
const FISH_RED := Color("#c9785a", 0.0)
const NET := Color("#7f9070", 0.0)
const GLOW := Color("#ffd98a", 0.5)

const LANTERN_HEIGHT := 2.75
## Where the light of a lantern is, from its foot (the arm points to +z).
const LAMP := Vector3(0, 2.2, 0.5)
const FLAG_POLE := Vector3(1.15, 6.2, -0.7)


static func prop(what: int) -> MeshBuilder:
	var m := MeshBuilder.new()
	match what:
		PortLayout.Prop.CARGO:
			_cargo(m)
		PortLayout.Prop.NETS:
			_nets(m, false)
			_mending_things(m)
			_basket(m, Vector3(0.55, 0, -0.72))
		PortLayout.Prop.HANDCART:
			_handcart(m)
		PortLayout.Prop.BOAT:
			_boat_on_trestles(m)
		PortLayout.Prop.BARRELS:
			_barrels(m)
		PortLayout.Prop.MONUMENT:
			_monument(m)
		PortLayout.Prop.SAIL:
			_sail(m)
			_mending_things(m)
			_coil(m, Vector3(1.05, 0, -0.62), 0.3)
	return m


static func small(what: int) -> MeshBuilder:
	var m := MeshBuilder.new()
	match what:
		PortLayout.Small.COIL:
			_coil(m, Vector3(0, 0, 0), 0.36)
		PortLayout.Small.BARREL:
			_barrel(m, Vector3(-0.05, 0, 0.05))
			_coil(m, Vector3(-0.05, 0.86, 0.05), 0.22)
		PortLayout.Small.POTS:
			_pot(m, Vector3(-0.02, 0, 0.05))
			_pot(m, Vector3(0.06, 0.42, 0.0))
		PortLayout.Small.CRATE:
			_crate(m, Vector3(0, 0, 0), 0.7)
			_fish_heap(m, Vector3(0, 0.62, 0), 0.26, FISH)
		PortLayout.Small.BUCKETS:
			for at: Vector3 in [Vector3(-0.2, 0, 0.1), Vector3(0.22, 0, -0.08)]:
				_bucket(m, at)
	return m


## Wooden or iron, with an arm towards +z; the glass is not in it (lamp_glass).
static func lantern(iron: bool) -> MeshBuilder:
	var m := MeshBuilder.new()
	var c := IRON if iron else WOOD_DARK
	var t := 0.06 if iron else 0.11
	if iron:
		m.box(Vector3(-0.17, 0, -0.17), Vector3(0.17, 0.18, 0.17), c)
		m.box(Vector3(-0.11, 0.18, -0.11), Vector3(0.11, 0.6, 0.11), c)
	m.box(Vector3(-t, 0, -t), Vector3(t, LANTERN_HEIGHT, t), c)
	m.box(Vector3(-t - 0.04, LANTERN_HEIGHT, -t - 0.04), Vector3(t + 0.04, LANTERN_HEIGHT + 0.08, t + 0.04), c, true)
	m.box(Vector3(-t * 0.8, LANTERN_HEIGHT - 0.2, -0.15), Vector3(t * 0.8, LANTERN_HEIGHT - 0.2 + t * 1.6, 0.62), c, true)
	m.beam(Vector3(0, LANTERN_HEIGHT - 0.65, 0), Vector3(0, LANTERN_HEIGHT - 0.18, 0.42), t * 1.3, c)
	m.box(LAMP + Vector3(-0.02, 0.22, -0.02), LAMP + Vector3(0.02, 0.4, 0.02), IRON)
	m.box(LAMP + Vector3(-0.17, 0.14, -0.17), LAMP + Vector3(0.17, 0.2, 0.17), IRON, true)
	m.box(LAMP + Vector3(-0.1, 0.2, -0.1), LAMP + Vector3(0.1, 0.26, 0.1), IRON)
	m.box(LAMP + Vector3(-0.15, -0.23, -0.15), LAMP + Vector3(0.15, -0.18, 0.15), IRON, true)
	for x: float in [-0.13, 0.13]:
		for z: float in [-0.13, 0.13]:
			m.box(LAMP + Vector3(x - 0.02, -0.18, z - 0.02), LAMP + Vector3(x + 0.02, 0.14, z + 0.02), IRON)
	return m


static func lamp_glass() -> MeshBuilder:
	var m := MeshBuilder.new()
	m.box(LAMP + Vector3(-0.11, -0.18, -0.11), LAMP + Vector3(0.11, 0.14, 0.11), GLOW, true, 1.0)
	return m


# --- large ---------------------------------------------------------------------------------------------------

static func _cargo(m: MeshBuilder) -> void:
	# a big pile under a sheet tied with ropes
	m.box(Vector3(-1.2, 0, -0.75), Vector3(0.35, 1.25, 0.65), WOOD)
	m.box(Vector3(-1.27, 0.75, -0.82), Vector3(0.42, 1.32, 0.72), CLOTH, true)
	for i: int in 6:
		var x := -1.27 + i * 0.29
		m.box(Vector3(x, 0.45 + 0.1 * (i % 3), 0.7), Vector3(x + 0.24, 0.8, 0.74), CLOTH_DARK if i % 2 else CLOTH, true)
		m.box(Vector3(x, 0.5 + 0.1 * ((i + 1) % 3), -0.84), Vector3(x + 0.24, 0.8, -0.8), CLOTH_DARK if i % 2 else CLOTH, true)
	m.box(Vector3(-1.0, 1.3, -0.5), Vector3(0.1, 1.5, 0.4), CLOTH)
	m.box(Vector3(-0.5, 0.4, -0.86), Vector3(-0.42, 1.53, 0.76), ROPE)
	m.box(Vector3(-1.31, 0.4, -0.1), Vector3(0.46, 1.53, -0.02), ROPE)
	# a pallet with sacks, a crate, a barrel, a coil
	m.box(Vector3(0.55, 0, -0.85), Vector3(1.45, 0.14, 0.05), WOOD_LIGHT)
	_sacks(m, Vector3(1.0, 0.14, -0.4))
	_crate(m, Vector3(0.95, 0, 0.55), 0.62)
	_barrel(m, Vector3(-1.2, 0, 0.98) + Vector3(0.0, 0, -0.03))
	_coil(m, Vector3(0.1, 0, 0.98), 0.3)


## fish: some hang beside the net and in baskets; otherwise there is a second net.
static func _nets(m: MeshBuilder, fish := true) -> void:
	# two trestles with a pole, the net hanging over it, floats and fish drying
	for x: float in [-1.35, 0.1, 1.35]:
		for z: int in [-1, 1]:
			m.beam(Vector3(x, 0, z * 0.5 - 0.2), Vector3(x, 2.05, -0.2 - z * 0.08), 0.1, WOOD_DARK)
	m.beam(Vector3(-1.5, 1.92, -0.2), Vector3(1.5, 1.92, -0.2), 0.1, WOOD)
	for i: int in 13:
		var x := -1.25 + i * 0.1
		var drop := 1.35 + 0.25 * sin(i * 0.9)
		m.box(Vector3(x, 1.92 - drop, -0.13), Vector3(x + 0.025, 1.98, -0.1), NET, true)
	for i: int in 11:
		var y := 1.85 - i * 0.12
		m.box(Vector3(-1.25, y, -0.125), Vector3(0.0, y + 0.025, -0.105), NET, true)
	for i: int in 3:
		var c: Color = [BLUE, RED, WHITE][i]
		var at := Vector3(-1.3 + i * 0.12, 1.3 - i * 0.24, 0.0)
		m.box(at - Vector3.ONE * 0.11, at + Vector3.ONE * 0.11, c, true)
	if not fish:
		for i: int in 11:
			var x := 0.22 + i * 0.1
			m.box(Vector3(x, 0.75 + 0.2 * sin(i * 1.3), -0.13), Vector3(x + 0.025, 1.98, -0.1), SACK, true)
		for i: int in 9:
			m.box(Vector3(0.22, 1.85 - i * 0.12, -0.125), Vector3(1.25, 1.875 - i * 0.12, -0.105), SACK, true)
		return
	for i: int in 5:
		_fish(m, Vector3(0.35 + i * 0.2, 1.87, -0.2), FISH if i % 3 else FISH_RED)
	_pot(m, Vector3(-1.05, 0, 0.65))
	_pot(m, Vector3(-0.4, 0, 0.72))
	_basket(m, Vector3(0.45, 0, 0.6))
	_basket(m, Vector3(1.05, 0, 0.5))


## Two stools and what lies between them: a box with thread, floats and a needle as long as a hand.
static func _mending_things(m: MeshBuilder) -> void:
	for at: Vector2 in HarbourWork.SEATS:
		var top := HarbourWork.STOOL
		m.box(Vector3(at.x - 0.2, top - 0.07, at.y - 0.17), Vector3(at.x + 0.2, top, at.y + 0.17), WOOD_LIGHT, true)
		for x: float in [-0.15, 0.15]:
			for z: float in [-0.12, 0.12]:
				m.beam(Vector3(at.x + x * 1.2, 0, at.y + z * 1.2), Vector3(at.x + x, top - 0.06, at.y + z), 0.06, WOOD_DARK)
	m.box(Vector3(-0.22, 0, 0.52), Vector3(0.2, 0.2, 0.82), WOOD_DARK)
	m.box(Vector3(-0.17, 0.2, 0.56), Vector3(-0.03, 0.32, 0.7), ROPE)
	m.box(Vector3(0.0, 0.2, 0.64), Vector3(0.12, 0.29, 0.76), BLUE)
	m.box(Vector3(0.03, 0.2, 0.55), Vector3(0.16, 0.25, 0.6), IRON)


## A sail over a pole, its lower half on the knees of whoever mends it: cream with two blue stripes, and patches of an older sail.
static func _sail(m: MeshBuilder) -> void:
	for x: float in [-1.38, 1.38]:
		for z: int in [-1, 1]:
			m.beam(Vector3(x, 0, -0.5 + z * 0.4), Vector3(x, 1.72, -0.5 - z * 0.06), 0.1, WOOD_DARK)
	m.beam(Vector3(-1.5, 1.6, -0.5), Vector3(1.5, 1.6, -0.5), 0.1, WOOD)
	# down behind, over the pole, forward to the knees, and down to the ground
	var line: Array[Vector2] = [Vector2(0.62, -0.72), Vector2(1.2, -0.64), Vector2(1.67, -0.5), Vector2(1.34, -0.3), Vector2(0.98, -0.08), Vector2(0.72, 0.16), Vector2(0.66, 0.34), Vector2(0.3, 0.4), Vector2(0.03, 0.46)]
	for i: int in 13:
		var x := -1.3 + i * 0.2
		var c := BLUE if i in [2, 10] else WHITE if i % 2 else Color("#e6dcc2", 0.0)
		for k: int in line.size() - 1:
			var a := line[k]
			var b := line[k + 1]
			var sag := 0.05 * sin(i * 1.3 + k)
			var n := Vector3(0, b.y - a.y, a.x - b.x).normalized()
			var corners: Array[Vector3] = [Vector3(x, a.x + sag, a.y), Vector3(x + 0.2, a.x + sag, a.y), Vector3(x + 0.2, b.x + sag, b.y), Vector3(x, b.x + sag, b.y)]
			m.quad(corners[0], corners[1], corners[2], corners[3], n, c)
			var under := -n * 0.02
			m.quad(corners[0] + under, corners[1] + under, corners[2] + under, corners[3] + under, -n, c.darkened(0.15) * Color(1, 1, 1, 0))
	for patch: Array in [[-0.95, 3, GOLD], [0.6, 4, SACK]]:
		var a: Vector2 = line[patch[1]]
		var b: Vector2 = line[patch[1] + 1]
		var x: float = patch[0]
		var c: Color = patch[2]
		m.quad(Vector3(x, a.x + 0.09, a.y + 0.03), Vector3(x + 0.38, a.x + 0.09, a.y + 0.03), Vector3(x + 0.38, b.x + 0.09, b.y + 0.03), Vector3(x, b.x + 0.09, b.y + 0.03), Vector3(0, 0.6, 0.8), c)


static func _handcart(m: MeshBuilder) -> void:
	m.box(Vector3(-0.85, 0.5, -0.55), Vector3(0.75, 0.6, 0.4), WOOD, true)
	for z: float in [-0.55, 0.34]:
		m.box(Vector3(-0.85, 0.6, z), Vector3(0.75, 0.9, z + 0.06), WOOD_LIGHT)
		m.beam(Vector3(0.6, 0.52, z + 0.03), Vector3(1.5, 0.06, z + 0.03), 0.07, WOOD_DARK)
	m.box(Vector3(-0.88, 0.6, -0.55), Vector3(-0.82, 0.95, 0.4), WOOD_LIGHT)
	for z: float in [-0.68, 0.5]:
		var hub := Vector3(-0.2, 0.42, z)
		for i: int in 8:
			var a := i * PI / 4.0
			var b := a + PI / 4.0
			m.beam(hub + Vector3(cos(a), sin(a), 0) * 0.4, hub + Vector3(cos(b), sin(b), 0) * 0.4, 0.07, BEAM)
			if i < 4:
				m.beam(hub - Vector3(cos(a), sin(a), 0) * 0.38, hub + Vector3(cos(a), sin(a), 0) * 0.38, 0.045, WOOD_LIGHT)
	# luggage
	m.box(Vector3(-0.75, 0.6, -0.42), Vector3(-0.1, 1.05, 0.25), Color("#7a4028", 0.0))
	for x: float in [-0.62, -0.28]:
		m.box(Vector3(x, 0.6, -0.44), Vector3(x + 0.07, 1.07, 0.27), GOLD)
	m.box(Vector3(0.0, 0.6, -0.4), Vector3(0.6, 1.2, 0.2), SACK)
	m.box(Vector3(0.27, 0.6, -0.42), Vector3(0.33, 1.22, 0.22), ROPE)
	m.box(Vector3(-0.6, 1.05, -0.3), Vector3(-0.15, 1.3, 0.1), Color("#7d8fae", 0.0))
	_crate(m, Vector3(-1.2, 0, 0.3), 0.55)
	_coil(m, Vector3(0.9, 0, 0.75), 0.28)


static func _boat_on_trestles(m: MeshBuilder) -> void:
	for x: float in [-0.95, 0.55]:
		m.box(Vector3(x, 0.5, -0.75), Vector3(x + 0.12, 0.6, 0.35), WOOD_DARK, true)
		for z: float in [-0.65, 0.25]:
			m.beam(Vector3(x - 0.15, 0, z), Vector3(x + 0.06, 0.52, z), 0.09, WOOD_DARK)
			m.beam(Vector3(x + 0.27, 0, z), Vector3(x + 0.06, 0.52, z), 0.09, WOOD_DARK)
	# keel up
	m.append(rowboat(), Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, PI), Vector3(-0.15, 1.0, -0.2)))
	# oars on a rack
	for x: float in [-1.3, 1.3]:
		m.box(Vector3(x - 0.05, 0, 0.75), Vector3(x + 0.05, 1.3, 0.85), WOOD_DARK)
	for y: float in [0.4, 1.1]:
		m.box(Vector3(-1.35, y, 0.76), Vector3(1.35, y + 0.08, 0.84), WOOD)
	for i: int in 4:
		var x := -0.9 + i * 0.5
		m.box(Vector3(x - 0.03, 0.02, 0.86), Vector3(x + 0.03, 1.5, 0.92), WOOD_LIGHT)
		m.box(Vector3(x - 0.08, 1.4, 0.87), Vector3(x + 0.08, 1.95, 0.91), RED if i % 2 else WOOD_LIGHT, true)


static func _barrels(m: MeshBuilder) -> void:
	for at: Vector3 in [Vector3(-1.1, 0, -0.5), Vector3(-0.4, 0, -0.55), Vector3(-0.8, 0, 0.12)]:
		_barrel(m, at)
	# one lying on top
	_barrel(m, Vector3(-0.75, 0.86, -0.4))
	_crate(m, Vector3(0.45, 0, -0.4), 0.8)
	_crate(m, Vector3(0.5, 0.8, -0.45), 0.5)
	_crate(m, Vector3(1.15, 0, 0.1), 0.6)
	_sacks(m, Vector3(0.3, 0, 0.6))
	_bucket(m, Vector3(-0.4, 0, 0.75))


## An anchor of an old ship and a bell on stone steps, the flag of the Old Kingdom behind (its cloth: PortLifeView).
static func _monument(m: MeshBuilder) -> void:
	m.box(Vector3(-1.45, 0, -0.95), Vector3(1.45, 0.2, 0.95), STONE)
	m.box(Vector3(-1.15, 0.2, -0.7), Vector3(0.75, 0.4, 0.7), STONE_LIGHT)
	for x: float in [-1.35, 1.35]:
		for z: float in [-0.85, 0.85]:
			m.box(Vector3(x - 0.09, 0.2, z - 0.09), Vector3(x + 0.09, 0.75, z + 0.09), STONE_LIGHT)
	for z: float in [-0.85, 0.85]:
		var last := Vector3(-1.35, 0.65, z)
		for i: int in 6:
			var k := (i + 1) / 6.0
			var p := Vector3(lerpf(-1.35, 1.35, k), 0.65 - 0.9 * k * (1.0 - k), z)
			m.beam(last, p, 0.05, IRON)
			last = p
	# the anchor, leaning
	var foot := Vector3(-0.55, 0.45, 0.0)
	var head := Vector3(-0.25, 2.1, 0.0)
	m.beam(foot, head, 0.16, IRON)
	m.beam(head + Vector3(-0.04, -0.28, -0.5), head + Vector3(-0.04, -0.28, 0.5), 0.12, WOOD_DARK)
	m.box(head + Vector3(-0.14, 0.0, -0.05), head + Vector3(0.16, 0.25, 0.05), IRON, true)
	for s: int in [-1, 1]:
		var bend := foot + Vector3(0.05, 0.12, s * 0.45)
		var tip := foot + Vector3(0.18, 0.55, s * 0.68)
		m.beam(foot, bend, 0.15, IRON)
		m.beam(bend, tip, 0.13, IRON)
		m.box(tip - Vector3(0.05, 0.1, 0.13), tip + Vector3(0.05, 0.12, 0.1), IRON, true)
	# the bell
	for z: float in [-0.35, 0.35]:
		m.box(Vector3(0.4, 0.4, z - 0.05), Vector3(0.52, 1.7, z + 0.05), WOOD_DARK)
	m.box(Vector3(0.36, 1.7, -0.5), Vector3(0.56, 1.82, 0.5), WOOD_DARK, true)
	m.box(Vector3(0.34, 1.35, -0.12), Vector3(0.58, 1.68, 0.12), GOLD, true)
	m.box(Vector3(0.28, 1.24, -0.18), Vector3(0.64, 1.37, 0.18), GOLD, true)
	m.box(Vector3(0.43, 1.16, -0.03), Vector3(0.49, 1.26, 0.03), IRON, true)
	# the pole
	var p := FLAG_POLE
	m.box(Vector3(p.x - 0.13, 0.2, p.z - 0.13), Vector3(p.x + 0.13, 0.6, p.z + 0.13), STONE_LIGHT)
	m.box(Vector3(p.x - 0.05, 0.6, p.z - 0.05), Vector3(p.x + 0.05, p.y + 0.1, p.z + 0.05), WOOD)
	m.box(Vector3(p.x - 0.09, p.y + 0.1, p.z - 0.09), Vector3(p.x + 0.09, p.y + 0.28, p.z + 0.09), GOLD, true)


# --- parts ----------------------------------------------------------------------------------------------------

static func _barrel(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.26, 0, -0.2), at + Vector3(0.26, 0.85, 0.2), WOOD)
	m.box(at + Vector3(-0.2, 0, -0.26), at + Vector3(0.2, 0.85, 0.26), WOOD)
	m.box(at + Vector3(-0.3, 0.25, -0.22), at + Vector3(0.3, 0.6, 0.22), WOOD)
	m.box(at + Vector3(-0.22, 0.25, -0.3), at + Vector3(0.22, 0.6, 0.3), WOOD)
	for y: float in [0.12, 0.66]:
		m.box(at + Vector3(-0.275, y, -0.215), at + Vector3(0.275, y + 0.07, 0.215), IRON, true)
		m.box(at + Vector3(-0.215, y, -0.275), at + Vector3(0.215, y + 0.07, 0.275), IRON, true)


static func _crate(m: MeshBuilder, at: Vector3, size: float) -> void:
	var h := size * 0.5
	m.box(at + Vector3(-h, 0, -h), at + Vector3(h, size * 0.9, h), WOOD_LIGHT)
	for y: float in [0.0, size * 0.78]:
		m.box(at + Vector3(-h - 0.03, y, -h - 0.03), at + Vector3(h + 0.03, y + size * 0.12, h + 0.03), WOOD_DARK, true)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			m.box(at + Vector3(x * h - 0.045, 0, z * h - 0.045), at + Vector3(x * h + 0.045, size * 0.9, z * h + 0.045), WOOD_DARK)


static func _sacks(m: MeshBuilder, at: Vector3) -> void:
	for i: int in 3:
		var y := i * 0.2
		m.box(at + Vector3(-0.36 + i * 0.03, y, -0.27), at + Vector3(0.34 - i * 0.02, y + 0.18, 0.25), SACK, true)
		m.box(at + Vector3(-0.3 + i * 0.03, y + 0.02, -0.31), at + Vector3(0.28, y + 0.15, 0.29), CLOTH_DARK, true)


static func _coil(m: MeshBuilder, at: Vector3, radius: float) -> void:
	for ring: int in 2:
		var r := radius - ring * 0.04
		for i: int in 8:
			var a := i * PI / 4.0
			var b := a + PI / 4.0
			var up := Vector3(0, 0.05 + ring * 0.09, 0)
			m.beam(at + up + Vector3(cos(a), 0, sin(a)) * r, at + up + Vector3(cos(b), 0, sin(b)) * r, 0.1, ROPE)


## A lobster pot: an arched cage of laths.
static func _pot(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.3, 0, -0.22), at + Vector3(0.3, 0.05, 0.22), WOOD_DARK)
	for x: float in [-0.28, -0.02, 0.24]:
		m.box(at + Vector3(x, 0.05, -0.22), at + Vector3(x + 0.04, 0.3, -0.18), WOOD)
		m.box(at + Vector3(x, 0.05, 0.18), at + Vector3(x + 0.04, 0.3, 0.22), WOOD)
		m.box(at + Vector3(x, 0.3, -0.16), at + Vector3(x + 0.04, 0.4, 0.16), WOOD, true)
	for z: float in [-0.21, -0.1, 0.0, 0.1, 0.19]:
		var y := 0.38 if absf(z) < 0.15 else 0.26
		m.box(at + Vector3(-0.3, y, z), at + Vector3(0.3, y + 0.03, z + 0.03), WOOD_LIGHT, true)
	for z: float in [-0.22, 0.2]:
		m.box(at + Vector3(-0.3, 0.14, z), at + Vector3(0.3, 0.17, z + 0.02), WOOD_LIGHT, true)


static func _bucket(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.15, 0, -0.15), at + Vector3(0.15, 0.34, 0.15), WOOD_LIGHT)
	m.box(at + Vector3(-0.165, 0.2, -0.165), at + Vector3(0.165, 0.25, 0.165), IRON, true)
	m.box(at + Vector3(-0.11, 0.34, -0.11), at + Vector3(0.11, 0.345, 0.11), Color("#4b7f96", 0.0))


static func _basket(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.2, 0, -0.2), at + Vector3(0.2, 0.2, 0.2), CLOTH_DARK)
	m.box(at + Vector3(-0.25, 0.2, -0.25), at + Vector3(0.25, 0.42, 0.25), SACK, true)
	_fish_heap(m, at + Vector3(0, 0.42, 0), 0.2, FISH)


static func _fish_heap(m: MeshBuilder, at: Vector3, size: float, color: Color) -> void:
	for i: int in 6:
		var x := ((i * 7) % 5 - 2) * size * 0.4
		var z := ((i * 3) % 5 - 2) * size * 0.35
		m.box(at + Vector3(x - 0.13, 0, z - 0.04), at + Vector3(x + 0.13, 0.06 + 0.02 * (i % 3), z + 0.04), color if i % 2 else color.lightened(0.15))


## A fish hanging by its tail.
static func _fish(m: MeshBuilder, at: Vector3, color: Color) -> void:
	m.box(at + Vector3(-0.01, -0.12, -0.01), at + Vector3(0.01, 0, 0.01), ROPE)
	m.box(at + Vector3(-0.06, -0.2, -0.02), at + Vector3(0.06, -0.12, 0.02), color, true)
	m.box(at + Vector3(-0.055, -0.5, -0.035), at + Vector3(0.055, -0.2, 0.035), color, true)
	m.box(at + Vector3(-0.035, -0.58, -0.025), at + Vector3(0.035, -0.5, 0.025), color.lightened(0.2), true)


# --- on the water -----------------------------------------------------------------------------------------------

## Top of a rowing boat's floor: above the waterline also when it rocks, or the sea would be seen inside.
const BOAT_FLOOR := 0.16
## Where the catch lies in the boat, near the bow.
const BOAT_FISH := Vector3(0, BOAT_FLOOR + 0.12, 1.22)
## Where the rower sits (top of the bench), and where the oars rest on the side.
const BOAT_SEAT := Vector3(0, 0.33, -0.15)
const OAR_AT := Vector3(0.6, 0.58, -0.6)


## A rowing boat, 3.4 m along z (bow to +z); y = 0 is the waterline. oars: laid inside (not while somebody rows).
## The rope from the bow of a rowing boat to a post of the stage beside it, in the space of the boat.
static func mooring(side: int) -> ArrayMesh:
	var m := MeshBuilder.new()
	var from := Vector3(0, 0.62, 1.84)
	var to := Vector3(side * 0.92, 0.62, 2.2)
	var last := from
	for i: int in range(1, 5):
		var t := i / 4.0
		var p := from.lerp(to, t) - Vector3(0, sin(t * PI) * 0.16, 0)
		m.beam(last, p, 0.045, HouseModels.ROPE)
		last = p
	return m.build()


static func rowboat(oars := true) -> MeshBuilder:
	var m := MeshBuilder.new()
	const STEP := 0.2
	for i: int in range(-9, 9):
		var z := i * STEP
		var mid := z + STEP * 0.5
		var w := _boat_width(mid)
		# the sides are thick enough to meet those of the next, narrower piece
		var inner := minf(w * 0.84, minf(_boat_width(mid + STEP), _boat_width(mid - STEP)) * 0.92)
		var rim := 0.44 + (0.12 if mid > 0.9 else 0.0) + (0.06 if mid > 1.4 else 0.0)
		m.box(Vector3(-w * 0.7, -0.2, z), Vector3(w * 0.7, 0.0, z + STEP), WOOD_DARK, true)
		m.box(Vector3(-w * 0.9, 0.0, z), Vector3(w * 0.9, BOAT_FLOOR, z + STEP), WOOD if i % 2 else WOOD_DARK, true)
		for s: int in [-1, 1]:
			m.box(Vector3(minf(s * w * 0.62, s * w * 0.86), -0.14, z), Vector3(maxf(s * w * 0.62, s * w * 0.86), 0.12, z + STEP), WOOD, true)
			m.box(Vector3(minf(s * inner, s * w), 0.06, z), Vector3(maxf(s * inner, s * w), rim, z + STEP), WOOD_LIGHT, true)
			m.box(Vector3(minf(s * inner * 0.96, s * w * 1.06), rim, z), Vector3(maxf(s * inner * 0.96, s * w * 1.06), rim + 0.06, z + STEP), BLUE, true)
	m.box(Vector3(-0.5, -0.12, -1.82), Vector3(0.5, 0.44, -1.72), WOOD_LIGHT, true)
	m.box(Vector3(-0.1, -0.12, 1.75), Vector3(0.1, 0.72, 1.9), WOOD_DARK, true)
	for z: float in [-1.1, -0.15, 0.8]:
		var w := _boat_width(z) * 0.9
		m.box(Vector3(-w, 0.27, z - 0.13), Vector3(w, 0.33, z + 0.13), WOOD_LIGHT, true)
	if not oars:
		for s: int in [-1, 1]:
			m.box(Vector3(s * 0.6 - 0.05, 0.44, OAR_AT.z - 0.05), Vector3(s * 0.6 + 0.05, 0.6, OAR_AT.z + 0.05), IRON, true)
		return m
	# oars laid inside
	for s: int in [-1, 1]:
		m.beam(Vector3(s * 0.22, 0.37, -1.4), Vector3(s * 0.28, 0.37, 0.9), 0.05, WOOD)
		m.box(Vector3(s * 0.21 - 0.07, 0.35, -1.75), Vector3(s * 0.21 + 0.07, 0.39, -1.35), WOOD, true)
	return m


static func _boat_width(z: float) -> float:
	var t := clampf((z + 0.2) / 2.05, 0.0, 1.0) if z > -0.2 else clampf((-0.2 - z) / 4.5, 0.0, 1.0)
	return maxf(0.64 * sqrt(1.0 - t * t), 0.1)


## An oar from its handle (-x) over the side of the boat (0) to the blade (+x).
static func oar() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.beam(Vector3(-0.5, 0, 0), Vector3(1.35, 0, 0), 0.05, WOOD_LIGHT)
	m.box(Vector3(1.3, -0.09, -0.02), Vector3(1.8, 0.09, 0.02), WOOD, true)
	return m.build()


## A fisher's rod with nothing on it; its line and float (or a fish) are separate, for they follow the water.
static func pole() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.beam(Vector3(0, -0.25, -0.1), POLE_TIP, 0.045, WOOD_LIGHT)
	m.box(Vector3(-0.035, -0.27, -0.14), Vector3(0.035, -0.08, 0.1), WOOD_DARK, true)
	return m.build()


## One metre of line, hanging down.
static func line() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.009, -1, -0.009), Vector3(0.009, 0, 0.009), WHITE, true)
	return m.build()


static func bobber() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.05, -0.05, -0.05), Vector3(0.05, 0.03, 0.05), WHITE, true)
	m.box(Vector3(-0.05, 0.03, -0.05), Vector3(0.05, 0.1, 0.05), RED, true)
	return m.build()


static func caught(red := false) -> ArrayMesh:
	var m := MeshBuilder.new()
	_fish(m, Vector3.ZERO, FISH_RED if red else FISH)
	return m.build()


## A fish lying on its side, along x.
static func fish_lying(red: bool) -> ArrayMesh:
	var m := MeshBuilder.new()
	var c := FISH_RED if red else FISH
	m.box(Vector3(-0.17, 0, -0.055), Vector3(0.12, 0.06, 0.055), c, true)
	m.box(Vector3(-0.1, 0.005, -0.075), Vector3(0.06, 0.05, 0.075), c.lightened(0.2), true)
	m.box(Vector3(0.12, 0.01, -0.03), Vector3(0.17, 0.05, 0.03), c, true)
	m.box(Vector3(0.17, 0.01, -0.08), Vector3(0.23, 0.045, 0.08), c.darkened(0.15), true)
	m.box(Vector3(-0.14, 0.055, 0.0), Vector3(-0.11, 0.068, 0.03), IRON, true)
	return m.build()


## A basket full of fish, held in the arms.
static func fish_basket(full := true) -> ArrayMesh:
	var m := basket_shape()
	if full:
		_fish_heap(m, Vector3(0, 0.08, 0), 0.26, FISH)
	return m.build()


static func basket_shape() -> MeshBuilder:
	var m := MeshBuilder.new()
	# wicker: a bottom, sides in rows of two colours, a rim and two handles
	m.box(Vector3(-0.26, -0.16, -0.18), Vector3(0.26, 0.0, 0.18), WOOD_DARK, true)
	for row: int in 4:
		var y := -0.16 + row * 0.055
		var out := 0.008 * row
		var c := WOOD_LIGHT if row % 2 else WOOD
		for s: int in [-1, 1]:
			m.box(Vector3(-0.27 - out, y, s * (0.19 + out) - 0.02), Vector3(0.27 + out, y + 0.055, s * (0.19 + out) + 0.02), c, true)
			m.box(Vector3(s * (0.27 + out) - 0.02, y, -0.19 - out), Vector3(s * (0.27 + out) + 0.02, y + 0.055, 0.19 + out), c, true)
	for s: int in [-1, 1]:
		m.box(Vector3(-0.33, 0.06, s * 0.225 - 0.025), Vector3(0.33, 0.1, s * 0.225 + 0.025), WOOD_LIGHT, true)
		m.box(Vector3(s * 0.305 - 0.025, 0.06, -0.2), Vector3(s * 0.305 + 0.025, 0.1, 0.2), WOOD_LIGHT, true)
		m.box(Vector3(s * 0.32 - 0.02, 0.1, -0.07), Vector3(s * 0.32 + 0.02, 0.17, 0.07), WOOD_DARK, true)
	return m


## COLOR.a = 0 body, 0.25 legs (only when sitting), 0.5 inner and 1 outer wing (moved by gull.gdshader);
## it flies towards +z.
static func gull() -> ArrayMesh:
	var m := MeshBuilder.new()
	var white := Color("#f4f2ea", 0.0)
	var grey := Color("#aeb6bd")
	m.box(Vector3(-0.08, -0.07, -0.2), Vector3(0.08, 0.08, 0.18), white, true)
	m.box(Vector3(-0.05, -0.03, -0.34), Vector3(0.05, 0.04, -0.2), white, true)
	m.box(Vector3(-0.055, 0.02, 0.14), Vector3(0.055, 0.15, 0.3), white, true)
	m.box(Vector3(-0.02, 0.05, 0.3), Vector3(0.02, 0.09, 0.4), Color("#e8a93a", 0.0), true)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.04 - 0.012, -0.2, -0.02), Vector3(s * 0.04 + 0.012, -0.07, 0.01), Color("#e8a93a", 0.25), true)
		m.box(Vector3(minf(s * 0.07, s * 0.38), 0.03, -0.1), Vector3(maxf(s * 0.07, s * 0.38), 0.06, 0.12), Color(grey, 0.5), true)
		m.box(Vector3(minf(s * 0.38, s * 0.62), 0.03, -0.1), Vector3(maxf(s * 0.38, s * 0.62), 0.055, 0.08), Color(grey, 1.0), true)
		m.box(Vector3(minf(s * 0.62, s * 0.72), 0.03, -0.09), Vector3(maxf(s * 0.62, s * 0.72), 0.05, 0.04), Color(Color("#33363a"), 1.0), true)
	return m.build()


const POLE_TIP := Vector3(0, 0.75, 2.1)


## Held in front of somebody sitting at the edge of a low deck; the line goes down into the water.
static func rod() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.beam(Vector3(0, -0.25, -0.1), Vector3(0, 0.75, 2.1), 0.045, WOOD_LIGHT)
	m.beam(Vector3(0, 0.75, 2.1), Vector3(0, -1.2, 2.3), 0.018, WHITE)
	m.box(Vector3(-0.05, -1.3, 2.25), Vector3(0.05, -1.16, 2.35), RED, true)
	return m.build()
