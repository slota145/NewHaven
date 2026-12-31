class_name FrigateLook
extends SlimLook
## The frigate (assets/concepts/ships/frigate_v01.jpg): 28 m long and only 6.8 m wide, one row of nine ports on each side, eight
## of them with guns, eleven sails, two golden lanterns, and a golden greyhound that runs before the bow.


func _init() -> void:
	foot = -2.8
	keel = -2.55
	stern_end = -14.0
	bow_end = 12.6
	keel_ends = Vector2(-11.7, 8.0)
	highest = 4.35
	ribs = 34
	hatch = Rect2(-1.05, 0.9, 2.1, 2.5)
	masts = [Vector3(7.0, 20.2, 9.4), Vector3(-1.1, 22.6, 10.4), Vector3(-9.0, 17.6, 8.9)]
	sprit_foot = Vector3(0, 3.3, 9.9)
	sprit = Vector3(0, 6.5, 18.4)
	lights = [-1.7, 1.7]
	squares = [[masts[0], 8.9, 3.9, 4.0, 4.5, 0.0], [masts[1], 9.9, 4.4, 4.5, 5.2, 0.0],
		[masts[0], 14.4, 3.1, 3.8, 4.9, 0.0], [masts[1], 15.9, 3.5, 4.2, 5.4, 1.2], [masts[2], 13.0, 2.6, 3.2, 3.9, 0.0],
		[masts[0], 18.2, 2.2, 2.9, 3.3, 0.0], [masts[1], 20.3, 2.5, 3.3, 3.9, 0.0], [masts[2], 16.2, 1.9, 2.5, 2.8, 0.0]]
	boom = 4.9
	gaff = [3.3, Vector2(4.7, -3.5), Vector2(0.5, -4.9)]
	heads = [[Vector3(0, 6.35, 17.9), Vector3(0, 10.6, -10.2), Vector3(0, 0.1, -5.4)], [Vector3(-0.2, 5.3, 15.1), Vector3(0, 7.9, -7.3), Vector3(0, -0.1, -4.6)],
		[Vector3(-0.4, 4.35, 12.6), Vector3(0, 4.7, -4.9), Vector3(0, 0.2, -3.7)]]
	bow_hand = Vector3(1.3, main_deck, 9.0)
	more_hands = [Vector3(-1.7, main_deck, 0.2), Vector3(1.9, main_deck, -4.4), Vector3(2.2, main_deck, 4.4), Vector3(-1.9, main_deck, 5.2), Vector3(1.4, stern_deck, -11.6)]
	capstan = Vector3(0, main_deck, -3.6)
	tie_ends = Vector2(9.6, -11.5)
	wake = 1.3
	tall = 11.0
	gun_eye = Vector3(0.5, 6.4, 3.2)
	boards_at = Vector2(3.85, 5.05)
	board_ends = Vector2(-8.6, 13.4)
	keel_from = -8.5
	keel_to = 7.6
	seaward = 7.2
	figure = Vector3(0, 2.95, 13.0)
	figure_size = 1.05
	figure_box = AABB(Vector3(-0.7, 2.2, 13.35), Vector3(1.4, 2.4, 3.6))
	sun = Vector3(0, 3.9, 13.9)
	sun_size = 1.0
	lamp_size = 1.4
	_derive()
	lamp_boxes = [AABB(Vector3(-2.2, _crest(), stern_end - 0.6), Vector3(4.4, 1.5, 0.9))]
	board = Vector3(3.5, stern_end - 0.14, 3.6)


func gun_ports() -> Array[Vector3]:
	return _ports(1.5, [-11.0, -8.6, -6.2, -3.8, -1.4, 1.0, 3.4, 5.8])


func painted_ports() -> Array[Vector3]:
	return _ports(1.5, [8.2])


func _gratings() -> Array[float]:
	return [-5.3, 5.4]


## At full run: a deep chest, a thin waist, all four legs stretched out, ears laid back.
func _figurehead(hull_: MeshBuilder) -> void:
	var m := MeshBuilder.new()
	var g := TRIM_LIGHT
	m.beam(Vector3(0, 3.12, 13.35), Vector3(0, 3.22, 13.75), 0.42, TRIM)
	m.beam(Vector3(0, 3.22, 13.7), Vector3(0, 3.2, 14.35), 0.32, g)
	m.beam(Vector3(0, 3.16, 14.3), Vector3(0, 3.26, 14.75), 0.44, TRIM)
	m.beam(Vector3(0, 3.18, 14.65), Vector3(0, 3.36, 15.1), 0.46, g)
	m.beam(Vector3(0, 3.42, 15.0), Vector3(0, 3.82, 15.4), 0.27, g)
	m.beam(Vector3(0, 3.8, 15.32), Vector3(0, 3.8, 15.72), 0.25, TRIM)
	m.beam(Vector3(0, 3.75, 15.7), Vector3(0, 3.69, 16.12), 0.15, g)
	m.box(Vector3(-0.05, 3.67, 16.08), Vector3(0.05, 3.77, 16.18), DARK, true)
	for s: int in [-1, 1]:
		m.beam(Vector3(s * 0.1, 3.9, 15.38), Vector3(s * 0.16, 4.0, 15.05), 0.09, TRIM_DARK)
		m.box(Vector3(s * 0.125 - 0.02, 3.82, 15.56), Vector3(s * 0.125 + 0.02, 3.88, 15.64), DARK, true)
		m.beam(Vector3(s * 0.17, 3.1, 14.95), Vector3(s * 0.2, 2.8, 15.45), 0.15, TRIM)
		m.beam(Vector3(s * 0.2, 2.8, 15.42), Vector3(s * 0.2, 2.92 + 0.1 * s, 16.0), 0.11, g)
		m.beam(Vector3(s * 0.17, 3.05, 13.6), Vector3(s * 0.24, 2.72, 13.3), 0.18, TRIM)
		m.beam(Vector3(s * 0.24, 2.74, 13.35), Vector3(s * 0.26, 2.42, 13.32), 0.11, g)
	# a blue collar
	m.beam(Vector3(0, 3.5, 15.1), Vector3(0, 3.6, 15.2), 0.31, BLUE[2])
	hull_.append(m, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.12)))
