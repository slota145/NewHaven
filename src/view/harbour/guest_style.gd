class_name GuestStyle
extends RefCounted
## The colours, the flag and the deck of a merchant from far away. All flags are made up; ours are blue and gold, so
## nobody else's are.

const FLAG := Vector2i(18, 12)
const PIXEL := 0.12

static var _dyed: Dictionary[String, ArrayMesh] = {}

var kind := &""
var three_masts := false
## The merchant and the crew are women.
var female := false
## The belt around the hull, its edges and the planks.
var belt := Color.WHITE
var trim := Color.WHITE
var planks: Array[Color] = []
## The sails: cloth and stripes.
var cloth := Color.WHITE
var stripe := Color.WHITE
## The letters of `pattern` as colours; "." = the first one.
var colours: Dictionary[String, Color] = {}
var pattern: Array[String] = []


static func of(ship: StringName) -> GuestStyle:
	var s := GuestStyle.new()
	s.kind = ship
	match ship:
		&"guest_spice":
			s.three_masts = true
			s.belt = Color("#b5472a")
			s.trim = Color("#e8b13c")
			s.planks = [Color("#a5683a"), Color("#97592f"), Color("#b07444")]
			s.cloth = Color("#f3dfae")
			s.stripe = Color("#df8a2b")
			s.colours = {".": Color("#df8a2b"), "p": Color("#6d2743"), "w": Color("#fbeecb"), "y": Color("#f3c74a")}
			# a clove flower between two dark borders
			s.pattern = ["pppppppppppppppppp", "pppppppppppppppppp", "..................", "........ww........", "......wwwwww......", "......wwyyww......",
				"......wwyyww......", "......wwwwww......", "........ww........", "..................", "pppppppppppppppppp", "pppppppppppppppppp"]
		&"guest_glass":
			s.three_masts = true
			s.female = true
			s.belt = Color("#2d9a9c")
			s.trim = Color("#e9f2ee")
			s.planks = [Color("#b08a5e"), Color("#a37e53"), Color("#bb966a")]
			s.cloth = Color("#f4f6f0")
			s.stripe = Color("#63c0c0")
			s.colours = {".": Color("#eef5f1"), "t": Color("#2d9a9c"), "c": Color("#ee7f63"), "a": Color("#9ad9d6"), "y": Color("#f2ca5c")}
			# a window of six panes
			s.pattern = ["..................", ".tttt..yyyy..aaaa.", ".tttt..yyyy..aaaa.", ".tttt..yyyy..aaaa.", ".tttt..yyyy..aaaa.", "..................",
				"..................", ".cccc..aaaa..tttt.", ".cccc..aaaa..tttt.", ".cccc..aaaa..tttt.", ".cccc..aaaa..tttt.", ".................."]
		&"guest_garden":
			s.female = true
			s.belt = Color("#c9839c")
			s.trim = Color("#f3e6c8")
			s.planks = [Color("#b98f63"), Color("#ab8258"), Color("#c49a6d")]
			s.cloth = Color("#f8f0dc")
			s.stripe = Color("#dc9bb1")
			s.colours = {".": Color("#f6ecd2"), "r": Color("#d5718f"), "g": Color("#5b9350"), "l": Color("#a48bc4")}
			# a tulip on a lavender meadow
			s.pattern = ["..................", "......r..rr..r....", "......rr.rr.rr....", "......rrrrrrrr....", "......rrrrrrrr....", ".......rrrrrr.....",
				".........gg.......", ".....gg..gg..gg...", "......gggggggg....", "llllllllgglllllll.", "llllllllllllllllll", "llllllllllllllllll"]
			s.pattern[9] = "lllllllllgglllllll"
		&"guest_north":
			s.belt = Color("#6f8ba3")
			s.trim = Color("#d9e2e6")
			s.planks = [Color("#5c4a3e"), Color("#514136"), Color("#665347")]
			s.cloth = Color("#eceeea")
			s.stripe = Color("#7d97ad")
			s.colours = {".": Color("#7d97ad"), "w": Color("#f4f6f4"), "d": Color("#4a6076")}
			# the paw of a white bear
			s.pattern = ["dddddddddddddddddd", "d................d", "d.....ww..ww.....d", "d..ww.ww..ww.ww..d", "d..ww........ww..d", "d.....wwwwww.....d",
				"d....wwwwwwww....d", "d....wwwwwwww....d", "d.....ww..ww.....d", "d................d", "d................d", "dddddddddddddddddd"]
		_:
			return null
	return s


func pixel(c: int, r: int) -> Color:
	return colours[pattern[r][c]]


## Its flag for the interface, small and with sharp pixels.
func picture() -> ImageTexture:
	var image := Image.create_empty(FLAG.x, FLAG.y, false, Image.FORMAT_RGBA8)
	for r: int in FLAG.y:
		for c: int in FLAG.x:
			image.set_pixel(c, r, pixel(c, r))
	return ImageTexture.create_from_image(image)


## The flag flying along -z from its pole at the origin.
func flag() -> ArrayMesh:
	var m := MeshBuilder.new()
	for r: int in FLAG.y:
		for c: int in FLAG.x:
			var y := 0.5 - r * PIXEL
			var z := -c * PIXEL
			m.quad(Vector3(0, y, z), Vector3(0, y, z - PIXEL), Vector3(0, y - PIXEL, z - PIXEL), Vector3(0, y - PIXEL, z), Vector3.RIGHT, Color(pixel(c, r), 1.0))
	return m.build()


## The same cloth in the colours of this ship.
func dyed(mesh: ArrayMesh) -> ArrayMesh:
	var key := "%s %d" % [kind, mesh.get_instance_id()]
	if _dyed.has(key):
		return _dyed[key]
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i: int in colors.size():
		var to := _dye(colors[i])
		if to.a > 0.0:
			colors[i] = Color(to.r, to.g, to.b, colors[i].a)
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_dyed[key] = out
	return out


func _dye(c: Color) -> Color:
	for i: int in 3:
		if _same(c, CogLook.GREEN[i].lightened(0.12)) or three_masts and _same(c, ShipMesh.CLOTH[2]):
			return stripe.darkened(0.04 * (i % 2))
	for i: int in 3:
		if _same(c, ShipMesh.CLOTH[i]):
			return cloth.darkened(0.035 * i)
	return Color.TRANSPARENT


static func _same(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.02


func hull_colour(y: float, high: bool, row: int) -> Color:
	var c := planks[row % 3]
	if absf(y - 0.75) < 0.08 or absf(y - (1.5 if three_masts else 1.35)) < 0.08 or high and absf(y - 2.1) < 0.08:
		c = trim
	elif high and y > 1.6 or y > 0.8 and y < (1.45 if three_masts else 1.3):
		c = belt.darkened(0.05 * (row % 3))
	return Color(c, 0.0)


# --- what stands on deck ------------------------------------------------------------------------------------------

## look: says how wide the ship is.
func on_deck(m: MeshBuilder, look: CogLook) -> void:
	match kind:
		&"guest_spice":
			_spices(m, look)
		&"guest_glass":
			_glass(m, look)
		&"guest_garden":
			_garden(m, look)
		&"guest_north":
			_north(m, look)


const D := CogLook.DECK
const C := CogLook.CASTLE


static func _c(hex: String) -> Color:
	return Color(Color(hex), 0.0)


## Sacks with coloured heaps, big jars, and strings of dried peppers in the ropes.
func _spices(m: MeshBuilder, look: CogLook) -> void:
	var heaps: Array[Color] = [_c("#c23b1e"), _c("#efb01f"), _c("#7a3f1f"), _c("#d9782a"), _c("#6f8a2f")]
	for i: int in 6:
		var s := 1.0 if i % 2 else -1.0
		@warning_ignore("integer_division")
		var z := -1.35 + (i / 2) * 0.62
		var at := Vector3(s * minf(1.36, look.half_width(D, z) - 0.42), D, z)
		m.box(at + Vector3(-0.24, 0, -0.24), at + Vector3(0.24, 0.42, 0.24), _c("#d9c49a") if i % 3 else _c("#c7ad7e"))
		m.box(at + Vector3(-0.27, 0.36, -0.27), at + Vector3(0.27, 0.46, 0.27), _c("#e8d9b4"), true)
		m.box(at + Vector3(-0.21, 0.46, -0.21), at + Vector3(0.21, 0.52, 0.21), heaps[i % 5])
		m.box(at + Vector3(-0.12, 0.52, -0.12), at + Vector3(0.12, 0.61, 0.12), heaps[i % 5].lightened(0.1))
	for x: float in [-0.95, 0.9]:
		var at := Vector3(x, D, 2.35)
		for part: Array in [[0.12, 0.0, 0.1], [0.24, 0.1, 0.5], [0.17, 0.5, 0.62], [0.1, 0.62, 0.74], [0.15, 0.74, 0.8]]:
			m.box(at + Vector3(-part[0], part[1], -part[0]), at + Vector3(part[0], part[2], part[0]), _c("#b9683c") if part[1] != 0.5 else _c("#e8b13c"), true)
	# peppers on a line between the masts
	for i: int in 9:
		var z := 1.35 + i * 0.27
		var y := D + 2.45 - 0.35 * sin(PI * i / 8.0)
		m.box(Vector3(-0.05, y - 0.26, z - 0.05), Vector3(0.05, y, z + 0.05), heaps[0] if i % 3 else heaps[1], true)
		if i < 8:
			m.beam(Vector3(0, y, z), Vector3(0, D + 2.45 - 0.35 * sin(PI * (i + 1) / 8.0), z + 0.27), 0.03, CutterMesh.ROPE)


## Panes in a rack full of straw, crates of bottles, and one very big bottle.
func _glass(m: MeshBuilder, look: CogLook) -> void:
	var tints: Array[Color] = [_c("#8fd6da"), _c("#f0a08c"), _c("#b9e6df"), _c("#f3d277"), _c("#6fbfc6")]
	for s: int in [-1, 1]:
		var x := s * minf(1.36, look.half_width(D, -1.2) - 0.42)
		m.box(Vector3(x - 0.28, D, -1.5), Vector3(x + 0.28, D + 0.14, 0.35), _c("#8a6238"))
		m.box(Vector3(x - 0.22, D + 0.14, -1.45), Vector3(x + 0.22, D + 0.2, 0.3), _c("#e3c063"))
		for i: int in 6:
			var z := -1.35 + i * 0.29
			m.box(Vector3(x - 0.22, D + 0.16, z), Vector3(x + 0.22, D + 0.78, z + 0.05), tints[(i + (2 if s > 0 else 0)) % 5])
		for z: float in [-1.5, 0.28]:
			m.box(Vector3(x - 0.28, D + 0.14, z), Vector3(x + 0.28, D + 0.5, z + 0.07), _c("#a87846"))
	# in a wicker basket, as tall as a child
	var b := Vector3(-0.95, D, 2.3)
	for part: Array in [[0.32, 0.0, 0.32, "#a87846"], [0.3, 0.32, 0.66, "#4fa386"], [0.2, 0.66, 0.8, "#5cb293"], [0.09, 0.8, 1.06, "#5cb293"], [0.07, 1.06, 1.16, "#8a6238"]]:
		m.box(b + Vector3(-part[0], part[1], -part[0]), b + Vector3(part[0], part[2], part[0]), _c(part[3]), true)
	var crate := Vector3(0.85, D, 2.35)
	m.box(crate + Vector3(-0.32, 0, -0.32), crate + Vector3(0.32, 0.34, 0.32), _c("#a87846"))
	for i: int in 9:
		@warning_ignore("integer_division")
		var p := crate + Vector3((i % 3 - 1) * 0.19, 0.34, (i / 3 - 1) * 0.19)
		m.box(p + Vector3(-0.06, 0, -0.06), p + Vector3(0.06, 0.12, 0.06), tints[(i * 2) % 5].darkened(0.15))
		m.box(p + Vector3(-0.025, 0.12, -0.025), p + Vector3(0.025, 0.24, 0.025), tints[(i * 2) % 5])
	# coloured windows in the cabin
	for s: int in [-1, 1]:
		for i: int in 4:
			@warning_ignore("integer_division")
			var at := Vector3(s * 0.82, C + 0.48 + (i / 2) * 0.2, -4.96 + (i % 2) * 0.2)
			m.box(at - Vector3(0.02, 0, 0), at + Vector3(0.02, 0.18, 0.17), tints[i], true)


## Troughs of flowers along the rails, little trees in tubs, and more flowers on the castle.
func _garden(m: MeshBuilder, look: CogLook) -> void:
	var leaves: Array[Color] = [_c("#5b9350"), _c("#6fa65c"), _c("#4d8246")]
	var blooms: Array[Color] = [_c("#d5718f"), _c("#f4e3a0"), _c("#a48bc4"), _c("#f0f0ea"), _c("#e58a55")]
	for s: int in [-1, 1]:
		for i: int in 7:
			var z := -1.4 + i * 0.32
			var x := s * (look.half_width(D + 0.3, z) - 0.38)
			_plant(m, Vector3(x, D, z), 0.34, leaves[i % 3], blooms[(i * 2 + (1 if s > 0 else 0)) % 5], i)
		for i: int in 5:
			# hanging outside of the castle
			var z := -3.1 - i * 0.55
			var x := s * (look.half_width(C - 0.1, z) + 0.13)
			m.box(Vector3(x - 0.13, C - 0.05, z - 0.24), Vector3(x + 0.13, C + 0.15, z + 0.24), _c("#a87846"), true)
			m.box(Vector3(x - 0.17, C + 0.12, z - 0.24), Vector3(x + 0.17, C + 0.32, z + 0.24), leaves[i % 3])
			for k: int in 3:
				var at := Vector3(x + (k - 1) * 0.09, C + 0.3, z + (k % 2) * 0.2 - 0.12)
				m.box(at - Vector3(0.06, 0.02, 0.06), at + Vector3(0.06, 0.09, 0.06), blooms[(i + k) % 5])
	for at: Vector3 in [Vector3(-0.95, D, 2.5), Vector3(0.05, D, 3.1), Vector3(-0.95, C, -5.2)]:
		m.box(at + Vector3(-0.24, 0, -0.24), at + Vector3(0.24, 0.36, 0.24), _c("#b9683c"))
		m.box(at + Vector3(-0.28, 0.32, -0.28), at + Vector3(0.28, 0.4, 0.28), _c("#cf7d4d"), true)
		m.box(at + Vector3(-0.05, 0.4, -0.05), at + Vector3(0.05, 1.0, 0.05), _c("#7a5a3c"))
		m.box(at + Vector3(-0.36, 0.95, -0.36), at + Vector3(0.36, 1.35, 0.36), leaves[0], true)
		m.box(at + Vector3(-0.24, 1.35, -0.24), at + Vector3(0.24, 1.6, 0.24), leaves[1])
		for k: int in 6:
			var a := k * TAU / 6.0
			var p := at + Vector3(cos(a) * 0.36, 1.05 + 0.12 * (k % 3), sin(a) * 0.36)
			m.box(p - Vector3.ONE * 0.06, p + Vector3.ONE * 0.06, blooms[4] if at.x < 0.0 else blooms[1], true)


static func _plant(m: MeshBuilder, at: Vector3, wide: float, leaf: Color, bloom: Color, i: int) -> void:
	m.box(at + Vector3(-0.17, 0, -wide * 0.5), at + Vector3(0.17, 0.26, wide * 0.5), _c("#a87846"))
	var tall := 0.46 + 0.1 * (i * 5 % 3)
	m.box(at + Vector3(-0.16, 0.26, -wide * 0.46), at + Vector3(0.16, tall, wide * 0.46), leaf)
	for k: int in 3:
		var p := at + Vector3((k - 1) * 0.1, tall, (k % 2) * 0.16 - 0.07)
		m.box(p - Vector3(0.055, 0, 0.055), p + Vector3(0.055, 0.12, 0.055), bloom)


## Round shields along the rail, casks, a line of dried fish, and the ship's cold nose.
func _north(m: MeshBuilder, look: CogLook) -> void:
	var paints: Array[Color] = [_c("#d9e2e6"), _c("#6f8ba3"), _c("#a34a38"), _c("#e0c27a")]
	for s: int in [-1, 1]:
		for i: int in 6:
			var z := -1.75 + i * 0.86
			var y := look.top(z) - 0.12
			var x := s * (look.half_width(y - 0.2, z) + 0.04)
			var c := paints[i % 4]
			for part: Array in [[0.36, 0.18], [0.29, 0.29], [0.18, 0.36]]:
				m.box(Vector3(x - 0.05, y - part[1], z - part[0]), Vector3(x + 0.05, y + part[1], z + part[0]), c, true)
			m.box(Vector3(x - 0.09, y - 0.1, z - 0.1), Vector3(x + 0.09, y + 0.1, z + 0.1), _c("#8f9498"), true)
			m.box(Vector3(x - 0.065, y - 0.3, z - 0.04), Vector3(x + 0.065, y + 0.3, z + 0.04), c.darkened(0.3), true)
	for at: Vector3 in [Vector3(-0.85, D, 2.4), Vector3(-0.3, D, 2.75), Vector3(-0.9, D, 3.0)]:
		HullLook._barrel(m, at, 0.23, 0.6)
	# fish drying over the hatch
	for z: float in [-1.45, 0.75]:
		m.box(Vector3(1.28, D, z - 0.05), Vector3(1.38, D + 1.35, z + 0.05), HullLook.FRAME_DARK)
	m.beam(Vector3(1.33, D + 1.3, -1.5), Vector3(1.33, D + 1.3, 0.8), 0.06, HullLook.FRAME)
	for i: int in 7:
		var z := -1.25 + i * 0.29
		m.box(Vector3(1.3, D + 0.78, z - 0.07), Vector3(1.36, D + 1.25, z + 0.07), _c("#b9c3c4") if i % 2 else _c("#a3b0b3"), true)
	# a white bear looks ahead
	var n := Vector3(0, 2.2, 6.45)
	var fur := _c("#eef0ea")
	m.box(n + Vector3(-0.3, -0.15, -0.35), n + Vector3(0.3, 0.45, 0.3), fur, true)
	m.box(n + Vector3(-0.17, -0.12, 0.3), n + Vector3(0.17, 0.16, 0.6), fur.darkened(0.06), true)
	m.box(n + Vector3(-0.1, 0.03, 0.6), n + Vector3(0.1, 0.18, 0.68), _c("#2b2f36"), true)
	for s: int in [-1, 1]:
		m.box(n + Vector3(s * 0.24 - 0.09, 0.42, -0.12), n + Vector3(s * 0.24 + 0.09, 0.6, 0.02), fur, true)
		m.box(n + Vector3(s * 0.15 - 0.04, 0.2, 0.29), n + Vector3(s * 0.15 + 0.04, 0.29, 0.32), _c("#2b2f36"), true)
