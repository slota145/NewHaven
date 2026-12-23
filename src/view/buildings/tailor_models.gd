class_name TailorModels
extends RefCounted
## The tailor's workshop after assets/concepts/buildings/tailor_v01.jpg: a big window with a coat on a dress form, scissors
## over the door, a lean-to with the low table the tailor sits on, and a table for cutting hides in front.
## LeatherModels builds the house (it is the same kind); hides, leather and coats are drawn by CitizensView (TailorWork).

const TAILOR := &"tailor"
const FUR := Color("#e9dcc0", 0.0)
const COAT := Color("#8f5f38", 0.0)
const WOODEN := Color("#c98a4c", 0.0)


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.plaster = Color("#c98583", 0.0) if which == 0 else Color("#ecdfbf", 0.0)
	s.roof = LeatherModels._shingles([Color("#46607f"), Color("#51708f"), Color("#3e5672"), Color("#5a7898")] if which == 0
		else [Color("#a8402c"), Color("#b54e36"), Color("#983726"), Color("#bd5a40")])
	s.shutter = Color("#5a7898", 0.0) if which == 0 else Color("#55803f", 0.0)


static func wall(m: MeshBuilder, def: BuildingDef, s: WorkshopModels.Look, f: HouseModels.Face, side: int, detail: bool) -> void:
	if side == 2:
		_window(m, f, s, detail)
		if s.roof[0].r > s.roof[0].b:  # the red roof: a green door
			LeatherModels.painted_door(m, f, LeatherModels.door_u(def), s.shutter, detail)
		_scissors(m, f, LeatherModels.door_u(def))
		if detail:
			LeatherModels._lantern(m, f, LeatherModels.door_u(def) + 0.85)
	elif side == 0:
		LeatherModels._lean_to(m, f, s, detail)


static func _window(m: MeshBuilder, f: HouseModels.Face, s: WorkshopModels.Look, detail: bool) -> void:
	var a := -2.35
	var b := -0.35
	var y0 := 0.95
	var y1 := 2.05
	HouseModels._flat(m, f, a, b, y0, y1, 0.05, Color("#4b3c33", 0.0))
	if detail:
		# the coat on its form
		var c := -1.35
		HouseModels._plate(m, f, c - 0.2, c + 0.2, y0 + 0.02, y1 - 0.2, 0.05, 0.1, COAT)
		HouseModels._plate(m, f, c - 0.31, c - 0.2, y0 + 0.3, y1 - 0.25, 0.05, 0.09, COAT)
		HouseModels._plate(m, f, c + 0.2, c + 0.31, y0 + 0.3, y1 - 0.25, 0.05, 0.09, COAT)
		HouseModels._plate(m, f, c - 0.04, c + 0.04, y0 + 0.02, y1 - 0.2, 0.1, 0.115, FUR)
		HouseModels._plate(m, f, c - 0.16, c + 0.16, y1 - 0.3, y1 - 0.18, 0.05, 0.12, FUR)
		HouseModels._plate(m, f, c - 0.05, c + 0.05, y1 - 0.18, y1 - 0.08, 0.05, 0.09, WOODEN)
		for i: int in 5:
			var u := lerpf(a, b, (i + 1) / 6.0)
			HouseModels._plate(m, f, u - 0.018, u + 0.018, y0, y1, 0.12, 0.15, s.timber)
		HouseModels._plate(m, f, a, b, 1.48, 1.52, 0.12, 0.15, s.timber)
		HouseModels._plate(m, f, a - 0.1, a, y0 - 0.05, y1 + 0.05, 0.0, 0.17, s.timber)
		HouseModels._plate(m, f, b, b + 0.1, y0 - 0.05, y1 + 0.05, 0.0, 0.17, s.timber)
	HouseModels._plate(m, f, a - 0.16, b + 0.16, y0 - 0.12, y0, 0.0, 0.26, s.timber)
	var n := 7 if detail else 1
	var one := MeshBuilder.new()
	for i: int in n:
		one.box(Vector3(lerpf(a - 0.14, b + 0.14, float(i) / n) + 0.008, 0.0, 0.0), Vector3(lerpf(a - 0.14, b + 0.14, (i + 1.0) / n) - 0.008, 0.06, 0.5),
			WorkshopModels._tint(s.shutter, 0.92 + 0.08 * (i % 2)), true)
	m.append(one, Transform3D(Basis(f.u, Vector3.UP, f.n) * Basis(Vector3.RIGHT, 0.5), f.at(0, 2.24, 0.04)))


## Open wooden scissors on an iron arm; they can be read from both sides of the street.
static func _scissors(m: MeshBuilder, f: HouseModels.Face, u: float) -> void:
	m.beam(f.at(u, 3.32, -0.35), f.at(u, 3.32, 1.72), 0.08, HouseModels.IRON)
	m.beam(f.at(u, 2.95, 0.36), f.at(u, 3.32, 0.75), 0.06, HouseModels.IRON)
	for d: float in [0.9, 1.4]:
		m.beam(f.at(u, 3.02, d), f.at(u, 3.32, d), 0.03, HouseModels.IRON)
	var cross := Vector2(1.14, 2.86)
	for side: float in [-1.0, 1.0]:
		var way := Vector2(1.0, 0.42 * side).normalized()
		var tip := cross + way * 0.62
		var back := cross - way * 0.24
		m.beam(f.at(u + side * 0.03, back.y, back.x), f.at(u + side * 0.03, tip.y, tip.x), 0.11, WOODEN if side > 0.0 else WorkshopModels._tint(WOODEN, 1.1))
		# the ring for the fingers
		var eye := cross - way * 0.42
		for i: int in 6:
			var p := eye + Vector2.from_angle(i * TAU / 6.0) * 0.16
			var q := eye + Vector2.from_angle((i + 1) * TAU / 6.0) * 0.16
			m.beam(f.at(u, p.y, p.x), f.at(u, q.y, q.x), 0.075, WorkshopModels._tint(WOODEN, 0.9))
	HouseModels._plate(m, f, u - 0.09, u + 0.09, cross.y - 0.05, cross.y + 0.05, cross.x - 0.05, cross.x + 0.05, HouseModels.IRON)


static func yard(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	LeatherModels.paving(m, 41)
	# the table for cutting in front, and the one the tailor sits on
	WorkshopModels._bench(m, Vector3(-3.1, y, 2.12), Vector3(-1.65, TailorWork.TABLE, 2.9))
	var t := y + TailorWork.SEAT
	m.box(Vector3(2.02, t - 0.09, -1.62), Vector3(3.42, t, 0.1), WorkshopModels.LIGHT, true)
	for x: float in [2.08, 3.24]:
		for z: float in [-1.54, -0.1]:
			m.box(Vector3(x, y, z), Vector3(x + 0.12, t - 0.09, z + 0.12), WorkshopModels.WOOD)
	# spools of thread beside the tailor
	for i: int in 3:
		m.box(Vector3(2.1, t, -0.3 - i * 0.17), Vector3(2.2, t + 0.13, -0.2 - i * 0.17), [Color("#4f7fb0", 0.0), Color("#b5487a", 0.0), Color("#6f9a45", 0.0)][i])
	# the bar with the finished coats
	var bar := TailorWork.BAR
	m.beam(Vector3(1.9, bar.y, bar.z), Vector3(3.5, bar.y, bar.z), 0.06, WorkshopModels.WOOD)
	WorkshopModels._basket(m, Vector3(3.2, y, 1.7), 0.3, Color("#8a6a48", 0.0))
	for i: int in 3:
		m.box(Vector3(2.98 + i * 0.13, y + 0.3, 1.5 + i * 0.1), Vector3(3.16 + i * 0.13, y + 0.44 + (i % 2) * 0.06, 1.74 + i * 0.07), [FUR, COAT, WorkshopModels._tint(FUR, 0.85)][i], true)
	WorkshopModels._barrel(m, Vector3(3.4, y, -2.95), 0.25, 0.75)
	WorkshopModels._crate(m, Vector3(-1.2, y, 1.02), 0.4)
	LeatherModels._flower_pot(m, Vector3(-3.35, y, 1.3), 3)
	LeatherModels._flower_pot(m, Vector3(1.5, y, 1.35), 2)
	# scraps under the table
	var rng := HouseModels._dice(7, 43)
	for i: int in 9:
		var p := Vector3(rng.randf_range(-3.1, -1.5), y, rng.randf_range(2.0, 3.2))
		m.box(p, p + Vector3(rng.randf_range(0.05, 0.13), 0.02, rng.randf_range(0.04, 0.1)), LeatherModels.HIDE if i % 2 else FUR)


static func inside(m: MeshBuilder, def: BuildingDef, a: Vector2, b: Vector2) -> void:
	var y := BuildingModels.FLOOR_Y
	LeatherModels._stove(m, LeatherModels.hearth(def), a.y)
	LeatherModels._shelves(m, Vector3(-1.2, y, a.y + 0.04), 1.5, false)
	LeatherModels._hanging(m, Vector3(a.x + 0.12, 2.1, a.y + 0.6), 5)
	WorkshopModels._bench(m, Vector3(-2.2, y, -1.5), Vector3(-0.7, 0.98, -0.8))
	for i: int in 2:
		m.box(Vector3(-2.05, 0.98, -1.4 + i * 0.28), Vector3(-1.2, 1.13, -1.22 + i * 0.28), WorkshopModels._tint(LeatherModels.LEATHER, 1.0 + 0.12 * i))
	# a dress form with a half finished coat, a mirror
	var d := Vector3(0.35, y, -0.35)
	m.box(d + Vector3(-0.2, 0, -0.05), d + Vector3(0.2, 0.06, 0.05), WorkshopModels.WOOD)
	m.box(d + Vector3(-0.05, 0, -0.2), d + Vector3(0.05, 0.06, 0.2), WorkshopModels.WOOD)
	m.box(d + Vector3(-0.03, 0, -0.03), d + Vector3(0.03, 0.6, 0.03), WorkshopModels.WOOD)
	m.box(d + Vector3(-0.24, 0.55, -0.16), d + Vector3(0.24, 1.3, 0.16), COAT)
	m.box(d + Vector3(-0.26, 0.5, -0.18), d + Vector3(0.26, 0.6, 0.18), FUR)
	m.box(d + Vector3(-0.17, 1.24, -0.15), d + Vector3(0.17, 1.36, 0.18), FUR)
	m.box(d + Vector3(-0.05, 1.36, -0.05), d + Vector3(0.05, 1.5, 0.05), WOODEN)
	m.box(Vector3(b.x - 0.08, 0.7, -0.6), Vector3(b.x - 0.02, 1.95, 0.0), WorkshopModels.LIGHT, true)
	m.box(Vector3(b.x - 0.1, 0.78, -0.53), Vector3(b.x - 0.08, 1.87, -0.07), Color("#b9d3dc", 0.0))
	WorkshopModels._crate(m, Vector3(-3.0, y, 0.3), 0.45)
