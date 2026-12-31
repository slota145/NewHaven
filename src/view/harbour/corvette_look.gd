class_name CorvetteLook
extends SlimLook
## The corvette (assets/concepts/ships/corvette_v01.jpg): shorter, lower and lighter than the frigate, 22 m long, a flat deck, light
## planks with one narrow blue band, six ports on each side, four of them with guns, and a golden swallow that dives before the bow.


func _init() -> void:
	beam = 2.9
	main_deck = 1.65
	stern_deck = 1.65
	stern_from = -4.6
	rail_high = 0.75
	rises = Vector2(0.45, 0.45)
	bow_low = 6.2
	stern_low = -9.2
	blue_rows = 2
	planks = [Color("#ae794a", 0.0), Color("#a37044", 0.0), Color("#b58050", 0.0)]
	foot = -2.35
	keel = -2.1
	stern_end = -11.0
	bow_end = 10.0
	keel_ends = Vector2(-9.1, 6.0)
	highest = 3.0
	ribs = 28
	hatch = Rect2(-0.95, 0.7, 1.9, 2.1)
	masts = [Vector3(5.4, 15.6, 7.5), Vector3(-0.9, 17.4, 8.2), Vector3(-7.1, 13.4, 7.0)]
	sprit_foot = Vector3(0, 2.4, 7.9)
	sprit = Vector3(0, 5.1, 15.2)
	windows = 3
	lights = [0.0]
	squares = [[masts[0], 7.0, 3.3, 3.4, 3.8, 0.0], [masts[1], 7.7, 3.6, 3.7, 4.3, 0.0],
		[masts[0], 12.7, 2.4, 3.2, 4.9, 0.0], [masts[1], 14.2, 2.7, 3.5, 5.6, 1.05], [masts[2], 11.0, 2.0, 2.6, 3.7, 0.0]]
	boom = 3.4
	gaff = [2.9, Vector2(4.1, -2.9), Vector2(0.45, -4.0)]
	heads = [[Vector3(0, 5.0, 14.8), Vector3(0, 8.6, -8.8), Vector3(0, 0.0, -5.0)], [Vector3(-0.18, 4.05, 12.2), Vector3(0, 6.2, -6.2), Vector3(0, -0.2, -4.3)],
		[Vector3(-0.36, 3.2, 9.9), Vector3(0, 3.9, -4.1), Vector3(0, 0.1, -3.2)]]
	bow_hand = Vector3(1.1, main_deck, 7.0)
	more_hands = [Vector3(-1.5, main_deck, 0.3), Vector3(1.6, main_deck, -3.4), Vector3(-1.6, main_deck, 4.0)]
	tie_ends = Vector2(7.6, -8.8)
	wake = 1.0
	seaward = 3.4
	tall = 6.5
	gun_eye = Vector3(0.5, 5.6, 2.4)
	figure = Vector3(0, 2.25, 10.35)
	figure_size = 0.85
	figure_box = AABB(Vector3(-2.1, 1.2, 10.12), Vector3(4.2, 2.6, 2.4))
	sun = Vector3(0, 2.9, 11.0)
	sun_size = 0.9
	lamp_size = 1.4
	_derive()
	lamp_boxes = [AABB(Vector3(-0.5, _crest(), stern_end - 0.6), Vector3(1.0, 1.5, 0.9))]
	board = Vector3(2.6, stern_end - 0.14, 2.9)


func name_board(s: int) -> Transform3D:
	return _board_at(s, 1.75, 5.9, 8.1)


func gun_ports() -> Array[Vector3]:
	return _ports(1.12, [-4.9, -2.2, 0.5, 3.2])


func painted_ports() -> Array[Vector3]:
	return _ports(1.12, [-7.6, 5.5])


## Diving: long pointed wings swept back, a forked tail, a light throat.
func _figurehead(m: MeshBuilder) -> void:
	var g := TRIM_LIGHT
	m.beam(Vector3(0, 2.5, 10.5), Vector3(0, 2.2, 11.1), 0.3, TRIM)
	m.beam(Vector3(0, 2.24, 11.0), Vector3(0, 1.84, 11.6), 0.38, g)
	m.beam(Vector3(0, 2.1, 11.1), Vector3(0, 1.74, 11.62), 0.3, g.lightened(0.25))
	m.box(Vector3(-0.17, 1.58, 11.56), Vector3(0.17, 1.92, 11.92), TRIM)
	m.beam(Vector3(0, 1.72, 11.9), Vector3(0, 1.58, 12.16), 0.11, TRIM_DARK)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.175 - 0.02, 1.76, 11.72), Vector3(s * 0.175 + 0.02, 1.83, 11.8), DARK, true)
		# feathers: every one a little farther out, higher and farther back
		for i: int in 6:
			var a := Vector3(s * (0.15 + i * 0.27), 2.28 + i * 0.14, 11.32 - 0.019 * i * i)
			var b := Vector3(s * (0.15 + (i + 1) * 0.27), 2.28 + (i + 1) * 0.14, 11.32 - 0.019 * (i + 1) * (i + 1))
			m.beam(a, b, 0.15, TRIM if i % 2 else g)
			m.beam((a + b) * 0.5, (a + b) * 0.5 + Vector3(s * 0.06, 0.05, -0.5 + i * 0.06), 0.12, TRIM_DARK if i % 2 else TRIM)
		m.beam(Vector3(s * 0.06, 2.52, 10.62), Vector3(s * 0.34, 2.98, 10.5), 0.1, TRIM)
