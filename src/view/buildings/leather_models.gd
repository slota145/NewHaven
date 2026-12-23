class_name LeatherModels
extends RefCounted
## What only the tannery and the shoemaker's have, after assets/concepts/buildings/tannery_v01.jpg and shoemaker_v01.jpg:
## roofs with the ridge along the front, the vats, the beam and the frame, the shop window, the big boot over the door and
## the lean-to with the shoemaker's stool. WorkshopModels puts them together; hides, leather and shoes are drawn by
## CitizensView, only as many as there really are (places in LeatherWork).

const TANNERY := &"tannery"
const SHOEMAKER := &"shoemaker"
const LIQUOR := Color("#a8503a", 0.0)
const PLUM := Color("#7c3f68", 0.0)
const HIDE := Color("#a8683c", 0.0)
const LEATHER := Color("#b06a38", 0.0)
## The vats: middle on the ground, radius and height.
const VATS: Array[Vector3] = [Vector3(-2.85, 0, 2.95), Vector3(-1.05, 0, 2.95)]
const VAT := 0.76
const VAT_HIGH := 0.62
## Before the shoemaker's: the shop window (along the wall from its middle), height of the counter.
const SHOP_FROM := -2.2
const SHOP_TO := -0.45
const COUNTER := 1.05
const STOOL := 0.42


static func has(def: BuildingDef) -> bool:
	return def.id in [TANNERY, SHOEMAKER, TailorModels.TAILOR]


static func look(s: WorkshopModels.Look, id: StringName, which: int) -> void:
	if id == TailorModels.TAILOR:
		TailorModels.look(s, which)
	elif id == TANNERY:
		s.plaster = Color("#dba64c", 0.0) if which == 0 else Color("#7d6a58", 0.0)
		s.boards = which == 1
		s.paint = Color("#8f7c69", 0.0)
		s.roof = _shingles([Color("#6d7f3a"), Color("#7a8c42"), Color("#617233"), Color("#86964c")] if which == 0
			else [Color("#a8452f"), Color("#b55338"), Color("#983c29"), Color("#bd6042")])
		s.timber = HouseModels.TIMBER
	else:
		s.plaster = Color("#6fa3a4", 0.0) if which == 0 else Color("#efe2c2", 0.0)
		s.roof = _shingles([Color("#9a5433"), Color("#a8613c"), Color("#8b492c"), Color("#b36d46")] if which == 0
			else [Color("#d9b25a"), Color("#e0be6c"), Color("#cca34b"), Color("#e6cc7a")])
		s.thatch = which == 1
		s.shutter = WorkshopModels.LIGHT if which == 0 else PLUM


static func _shingles(all: Array) -> Array[Color]:
	var out: Array[Color] = []
	for c: Color in all:
		out.append(Color(c, 0.0))
	return out


static func hearth(def: BuildingDef) -> Vector3:
	var r := BuildingModels.covered(def)
	return Vector3(1.9 if def.id == TANNERY else 0.9, BuildingModels.FLOOR_Y, r.position.y + 0.6)


static func door_u(def: BuildingDef) -> float:
	return 2.25 if def.id == TANNERY else 0.95


static func panes(def: BuildingDef, wall: int) -> Array[Vector3]:
	if def.id == TANNERY:
		return [Vector3(-1.9, 1.3, 0.7), Vector3(0.4, 1.3, 0.7)] if wall == 3 else []
	if wall == 3:
		return [Vector3(-1.4, 1.35, 0.8)]
	return [Vector3(1.1, 1.35, 0.75)] if wall == 0 else []


# --- roofs -------------------------------------------------------------------------------------------------

## Turns what is built with its ridge along z so that the ridge runs along the front of the plot.
static func _across(def: BuildingDef) -> Transform3D:
	var c := BuildingModels.covered(def).get_center()
	return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(c.x, 0, c.y))


static func roof(m: MeshBuilder, def: BuildingDef, s: WorkshopModels.Look, detail: bool, share: float, low: float, top: float) -> void:
	var r := BuildingModels.covered(def)
	var one := MeshBuilder.new()
	HouseModels._slopes(one, s, r.size.y * 0.5 + HouseModels.EAVES, low, r.size.x * 0.5 + 0.3, 0.0, s.pitch, detail, share, HouseModels._dice(def.footprint.x, 5))
	var ridge := low + (r.size.y * 0.5 + HouseModels.EAVES) * s.pitch
	if s.thatch and detail and share >= 1.0:
		for i: int in 6:
			var z := lerpf(-r.size.x * 0.5 - 0.1, r.size.x * 0.5 + 0.1, i / 5.0)
			for side: float in [-1.0, 1.0]:
				one.beam(Vector3(side * 0.6, ridge - 0.44, z), Vector3(-side * 0.24, ridge + 0.4, z), 0.09, WorkshopModels.WOOD)
	m.append(one, _across(def))
	for wall: int in 2:
		HouseModels._gable(m, s, HouseModels.Face.new(r, wall), top, detail, false)
	if share >= 0.7:
		var at := hearth(def)
		HouseModels._chimney(m, Vector2(at.x, at.z), top, ridge + 0.5, detail)


## The timber frame of the roof while it is being built.
static func rafters(m: MeshBuilder, def: BuildingDef, top: float) -> void:
	var r := BuildingModels.covered(def)
	var half := r.size.y * 0.5
	var one := MeshBuilder.new()
	for i: int in 5:
		var z := lerpf(-r.size.x * 0.5 + 0.1, r.size.x * 0.5 - 0.1, i / 4.0)
		for side: float in [-1.0, 1.0]:
			one.beam(Vector3(side * (half + 0.15), top - 0.2, z), Vector3(0, top + half - 0.05, z), 0.13, WorkshopModels.LIGHT)
		one.beam(Vector3(-half * 0.5, top + half * 0.45, z), Vector3(half * 0.5, top + half * 0.45, z), 0.11, WorkshopModels.WOOD)
	one.beam(Vector3(0, top + half - 0.1, -r.size.x * 0.5), Vector3(0, top + half - 0.1, r.size.x * 0.5), 0.14, WorkshopModels.WOOD)
	m.append(one, _across(def))


# --- walls -------------------------------------------------------------------------------------------------

static func wall(m: MeshBuilder, def: BuildingDef, s: WorkshopModels.Look, f: HouseModels.Face, side: int, detail: bool) -> void:
	if def.id == TANNERY:
		return
	if def.id == TailorModels.TAILOR:
		TailorModels.wall(m, def, s, f, side, detail)
		return
	if side == 2:
		_shop_window(m, f, s, detail)
		if s.shutter == PLUM:
			painted_door(m, f, door_u(def), PLUM, detail)
		_boot_sign(m, f, door_u(def))
		if detail:
			_lantern(m, f, door_u(def) + 0.85)
	elif side == 0:
		_lean_to(m, f, s, detail)


## The porch under the eaves: hides wait on it, folded leather lies on the bench below.
static func _rack(m: MeshBuilder, f: HouseModels.Face, detail: bool) -> void:
	var wood := WorkshopModels.WOOD
	var low := BuildingModels.FLOOR_Y
	for u: float in [-3.3, 0.55]:
		HouseModels._plate(m, f, u - 0.08, u + 0.08, low, 2.12, 0.92, 1.08, wood)
	m.beam(f.at(-3.5, 2.16, 1.0), f.at(0.75, 2.16, 1.0), 0.14, wood)
	var n := 9 if detail else 4
	for i: int in n:
		var u := lerpf(-3.35, 0.6, i / (n - 1.0))
		m.beam(f.at(u, 2.38, 0.0), f.at(u, 2.2, 1.2), 0.09, WorkshopModels.LIGHT)
	m.beam(f.at(-3.4, 2.02, 0.5), f.at(0.65, 2.02, 0.5), 0.07, wood)
	if detail:
		WorkshopModels._bench(m, f.at(-3.05, low, 0.12), f.at(-0.55, 0.72, 0.68))


static func painted_door(m: MeshBuilder, f: HouseModels.Face, u: float, color: Color, detail: bool) -> void:
	HouseModels._plate(m, f, u - 0.43, u + 0.43, BuildingModels.FLOOR_Y, 2.18, 0.0, 0.112, color)
	if detail:
		for y: float in [0.6, 1.75]:
			HouseModels._plate(m, f, u - 0.43, u + 0.25, y, y + 0.07, 0.11, 0.135, HouseModels.IRON)
		HouseModels._plate(m, f, u + 0.27, u + 0.34, 1.1, 1.27, 0.11, 0.17, HouseModels.IRON)


static func _shop_window(m: MeshBuilder, f: HouseModels.Face, s: WorkshopModels.Look, detail: bool) -> void:
	var a := SHOP_FROM
	var b := SHOP_TO
	HouseModels._flat(m, f, a, b, COUNTER, 2.0, 0.06, HouseModels.HOLE)
	# the shutter is lifted and held by two sticks
	var one := MeshBuilder.new()
	var n := 7 if detail else 1
	for i: int in n:
		var u0 := lerpf(a - 0.1, b + 0.1, float(i) / n)
		one.box(Vector3(u0 + 0.008, 0.0, 0.0), Vector3(lerpf(a - 0.1, b + 0.1, (i + 1.0) / n) - 0.008, 0.06, 0.8), WorkshopModels._tint(s.shutter, 0.94 + 0.08 * (i % 2)), true)
	m.append(one, Transform3D(Basis(f.u, Vector3.UP, f.n) * Basis(Vector3.RIGHT, 0.42), f.at(0, 2.26, 0.06)))
	if not detail:
		return
	for u: float in [a, b]:
		m.beam(f.at(u, 1.5, 0.05), f.at(u, 1.98, 0.68), 0.05, WorkshopModels.WOOD)
		HouseModels._plate(m, f, u - 0.06, u + 0.06, COUNTER, 2.1, 0.0, 0.12, s.timber)
	HouseModels._plate(m, f, a - 0.06, b + 0.06, 2.0, 2.12, 0.0, 0.14, s.timber)


## A boot as tall as a child, on an iron arm over the door; its toe points to the street.
static func _boot_sign(m: MeshBuilder, f: HouseModels.Face, u: float) -> void:
	m.beam(f.at(u, 3.32, -0.35), f.at(u, 3.32, 1.62), 0.08, HouseModels.IRON)
	m.beam(f.at(u, 2.95, 0.36), f.at(u, 3.32, 0.75), 0.06, HouseModels.IRON)
	for d: float in [0.92, 1.18]:
		m.beam(f.at(u, 3.12, d), f.at(u, 3.32, d), 0.03, HouseModels.IRON)
	var c := Color("#c98a4c", 0.0)
	var dark := Color("#7a4a28", 0.0)
	for part: Array in [[2.52, 3.02, 0.84, 1.24, 0.15, c], [3.0, 3.14, 0.8, 1.28, 0.18, WorkshopModels._tint(c, 1.12)], [2.4, 2.66, 0.84, 1.42, 0.155, c],
			[2.4, 2.58, 1.4, 1.62, 0.145, WorkshopModels._tint(c, 0.95)], [2.31, 2.4, 0.82, 1.64, 0.165, dark], [2.24, 2.32, 0.82, 1.0, 0.16, dark]]:
		HouseModels._plate(m, f, u - float(part[4]), u + float(part[4]), part[0], part[1], part[2], part[3], part[5])
		HouseModels._plate(m, f, u - float(part[4]), u + float(part[4]), part[0], part[1], part[3], part[2], part[5])
	for i: int in 4:
		HouseModels._plate(m, f, u - 0.08, u + 0.08, 2.62 + i * 0.1, 2.65 + i * 0.1, 1.2, 1.26, HouseModels.LINEN)


static func _lantern(m: MeshBuilder, f: HouseModels.Face, u: float) -> void:
	m.beam(f.at(u, 2.12, 0.0), f.at(u, 2.12, 0.3), 0.04, HouseModels.IRON)
	HouseModels._plate(m, f, u - 0.09, u + 0.09, 1.98, 2.06, 0.16, 0.34, HouseModels.IRON)
	HouseModels._plate(m, f, u - 0.06, u + 0.06, 1.74, 1.98, 0.19, 0.31, HouseModels.LAMP)
	HouseModels._plate(m, f, u - 0.09, u + 0.09, 1.69, 1.75, 0.16, 0.34, HouseModels.IRON)


## A small roof at the side; the shoemaker sits below, by daylight.
static func _lean_to(m: MeshBuilder, f: HouseModels.Face, s: WorkshopModels.Look, detail: bool) -> void:
	# along the wall u runs towards -z
	var a := -1.7
	var b := 1.35
	var out := 1.72
	var n := 8 if detail else 1
	var one := MeshBuilder.new()
	for i: int in n:
		one.box(Vector3(lerpf(a, b, float(i) / n) + 0.008, 0, 0), Vector3(lerpf(a, b, (i + 1.0) / n) - 0.008, 0.07, 1.86),
			WorkshopModels._tint(WorkshopModels.PALE, 0.86 + 0.07 * ((i * 3) % 4)), true)
	m.append(one, Transform3D(Basis(f.u, Vector3.UP, f.n) * Basis(Vector3.RIGHT, 0.3), f.at(0, 2.62, 0.0)))
	for u: float in [a + 0.12, b - 0.12]:
		HouseModels._plate(m, f, u - 0.07, u + 0.07, BuildingModels.FLOOR_Y, 2.06, out - 0.2, out - 0.06, s.timber)
		if detail:
			m.beam(f.at(u, 1.7, out - 0.13), f.at(u, 2.24, out - 0.65), 0.07, s.timber)
	m.beam(f.at(a, 2.07, out - 0.13), f.at(b, 2.07, out - 0.13), 0.12, s.timber)


# --- in front ----------------------------------------------------------------------------------------------

## Also the porch and the counter, so that goods have something to lie on when the front wall is taken away.
static func yard(m: MeshBuilder, def: BuildingDef) -> void:
	var f := HouseModels.Face.new(BuildingModels.covered(def), 2)
	if def.id == TailorModels.TAILOR:
		TailorModels.yard(m)
	elif def.id == TANNERY:
		_rack(m, f, true)
		_tannery_yard(m)
	else:
		HouseModels._plate(m, f, SHOP_FROM - 0.12, SHOP_TO + 0.12, COUNTER - 0.1, COUNTER, 0.0, 0.52, WorkshopModels.LIGHT)
		for u: float in [SHOP_FROM, SHOP_TO]:
			HouseModels._plate(m, f, u - 0.05, u + 0.05, BuildingModels.FLOOR_Y, COUNTER - 0.1, 0.38, 0.48, WorkshopModels.WOOD)
		_shoemaker_yard(m)


static func _tannery_yard(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	for v: Vector3 in VATS:
		_vat(m, v + Vector3(0, y, 0))
	# the beam: half a log on legs, high at the tanner's end
	var hi := LeatherWork.BEAM_HIGH
	var lo := LeatherWork.BEAM_LOW
	WorkshopModels._log(m, hi, lo, 0.17)
	for k: float in [0.14, 0.86]:
		var p := hi.lerp(lo, k)
		for side: float in [-1.0, 1.0]:
			m.beam(Vector3(p.x + side * 0.3, y, p.z), Vector3(p.x + side * 0.06, p.y, p.z), 0.09, WorkshopModels.LIGHT)
	# the frame a hide is stretched on, across x
	var at := LeatherWork.FRAME
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(at.x - 0.06, y, at.z + side * 0.74 - 0.06), Vector3(at.x + 0.06, 2.2, at.z + side * 0.74 + 0.06), WorkshopModels.WOOD)
		m.beam(Vector3(at.x - 0.38, y + 0.04, at.z + side * 0.74), Vector3(at.x + 0.28, y + 0.04, at.z + side * 0.74), 0.1, WorkshopModels.WOOD)
		m.beam(Vector3(at.x - 0.34, y + 0.05, at.z + side * 0.74), Vector3(at.x, 0.8, at.z + side * 0.74), 0.07, WorkshopModels.WOOD)
	for h: float in [0.36, 2.0]:
		m.box(Vector3(at.x - 0.045, h, at.z - 0.88), Vector3(at.x + 0.045, h + 0.09, at.z + 0.88), WorkshopModels.LIGHT, true)
	# bark for the liquor, barrels, a bucket of water
	for row: int in 3:
		for i: int in 4 - row:
			WorkshopModels._log(m, Vector3(2.45, y + 0.12 + row * 0.2, 3.05 + i * 0.25 + row * 0.12), Vector3(3.6, y + 0.12 + row * 0.2, 3.05 + i * 0.25 + row * 0.12), 0.12)
	WorkshopModels._barrel(m, Vector3(-3.6, y, 1.55), 0.27, 0.8)
	WorkshopModels._barrel(m, Vector3(1.25, y, 0.35), 0.28, 0.82)
	WorkshopModels._barrel(m, Vector3(3.45, y, 0.4), 0.28, 0.82)
	_bucket(m, Vector3(-1.95, y, 2.1))
	_bucket(m, Vector3(0.05, y, 1.5))
	var rng := HouseModels._dice(8, 31)
	for i: int in 14:  # scrapings under the beam
		var p := Vector3(rng.randf_range(0.75, 1.7), y, rng.randf_range(2.5, 3.8))
		m.box(p, p + Vector3(rng.randf_range(0.05, 0.12), 0.02, rng.randf_range(0.04, 0.08)), Color("#d9b48c", 0.0))


## A round tub of staves with an iron hoop.
static func _vat(m: MeshBuilder, at: Vector3) -> void:
	var n := 14
	for i: int in n:
		var a := i * TAU / n
		var out := Vector3(cos(a), 0, sin(a))
		var one := MeshBuilder.new()
		var w := VAT * tan(PI / n) + 0.012
		one.box(Vector3(-w, 0, -0.055), Vector3(w, VAT_HIGH + 0.03 * (i % 2), 0.045), WorkshopModels.LIGHT if i % 2 else WorkshopModels.WOOD)
		one.box(Vector3(-w - 0.01, 0.3, 0.02), Vector3(w + 0.01, 0.39, 0.065), WorkshopModels.STEEL)
		m.append(one, Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), at + out * VAT))
	for k: int in 3:
		var a := k * PI / 6.0
		var one := MeshBuilder.new()
		var r := (VAT - 0.03) * 0.97
		var h := r * 0.268
		one.quad(Vector3(-r, 0, -h), Vector3(r, 0, -h), Vector3(r, 0, h), Vector3(-r, 0, h), Vector3.UP, LIQUOR)
		one.quad(Vector3(-h, 0, -r), Vector3(h, 0, -r), Vector3(h, 0, r), Vector3(-h, 0, r), Vector3.UP, LIQUOR)
		m.append(one, Transform3D(Basis(Vector3.UP, a), at + Vector3(0, VAT_HIGH - 0.13 + k * 0.001, 0)))


static func _bucket(m: MeshBuilder, at: Vector3) -> void:
	WorkshopModels._barrel(m, at, 0.17, 0.36)
	m.box(at + Vector3(-0.11, 0.355, -0.11), at + Vector3(0.11, 0.365, 0.11), WorkshopModels.WATER)


static func _stool(m: MeshBuilder, at: Vector3) -> void:
	for k: int in 2:
		var x := 0.2 if k == 0 else 0.14
		var z := 0.14 if k == 0 else 0.2
		m.box(at + Vector3(-x, STOOL - 0.07, -z), at + Vector3(x, STOOL, z), WorkshopModels.LIGHT, true)
	for i: int in 3:
		var a := i * TAU / 3.0 + 0.5
		m.beam(at + Vector3(cos(a) * 0.19, 0, sin(a) * 0.19), at + Vector3(cos(a) * 0.09, STOOL - 0.05, sin(a) * 0.09), 0.055, WorkshopModels.WOOD)


static func _flower_pot(m: MeshBuilder, at: Vector3, petal: int) -> void:
	m.box(at + Vector3(-0.13, 0, -0.13), at + Vector3(0.13, 0.22, 0.13), Color("#b8623c", 0.0))
	m.box(at + Vector3(-0.17, 0.22, -0.17), at + Vector3(0.17, 0.3, 0.17), Color("#c9724a", 0.0))
	m.box(at + Vector3(-0.18, 0.3, -0.16), at + Vector3(0.18, 0.44, 0.16), HouseModels.GREEN)
	for i: int in 6:
		var p := at + Vector3(-0.12 + (i % 3) * 0.12, 0.44 + 0.05 * (i % 2), -0.08 + 0.15 * (i % 2))
		m.box(p - Vector3(0.05, 0.02, 0.05), p + Vector3(0.05, 0.07, 0.05), HouseModels.PETALS[petal if i % 3 else 4])


## Paving stones to the door and to the lean-to.
static func paving(m: MeshBuilder, dice: int) -> void:
	var y := BuildingModels.FLOOR_Y
	var rng := HouseModels._dice(7, dice)
	for row: int in 6:
		for i: int in 3 if row > 1 else 7:
			var at := Vector3(-0.5 + i * 0.5 + rng.randf_range(0.0, 0.07), y, 1.02 + row * 0.4)
			m.box(at, at + Vector3(rng.randf_range(0.38, 0.45), 0.02, rng.randf_range(0.31, 0.36)), WorkshopModels._tint(HouseModels.STONES[rng.randi() % 4], 1.06))


static func _shoemaker_yard(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	paving(m, 33)
	# the bench for those who wait
	var b := Vector3(-2.75, y, 2.55)
	m.box(b + Vector3(0, 0.36, 0), b + Vector3(1.5, 0.43, 0.42), WorkshopModels.LIGHT, true)
	m.box(b + Vector3(0, 0.62, 0.4), b + Vector3(1.5, 0.84, 0.46), WorkshopModels.LIGHT, true)
	for x: float in [0.08, 1.32]:
		m.box(b + Vector3(x, 0, 0.04), b + Vector3(x + 0.1, 0.36, 0.12), WorkshopModels.WOOD)
		m.box(b + Vector3(x, 0, 0.36), b + Vector3(x + 0.1, 0.84, 0.46), WorkshopModels.WOOD)
	_flower_pot(m, Vector3(-3.35, y, 1.35), 2)
	_flower_pot(m, Vector3(1.45, y, 1.4), 1)
	WorkshopModels._basket(m, Vector3(3.25, y, 1.75), 0.3, HIDE)
	WorkshopModels._barrel(m, Vector3(3.4, y, -2.75), 0.27, 0.8)
	WorkshopModels._crate(m, Vector3(2.4, y, -2.8), 0.5)
	# under the lean-to: the stool and the low table with tools
	_stool(m, Vector3(LeatherWork.STOOL_AT.x, y, LeatherWork.STOOL_AT.z))
	WorkshopModels._bench(m, Vector3(1.92, y, -1.5), Vector3(2.4, LeatherWork.TABLE, 0.4))
	var t := LeatherWork.TABLE
	m.box(Vector3(2.0, t, -1.35), Vector3(2.3, t + 0.04, -0.95), LEATHER)
	m.box(Vector3(2.05, t, -0.75), Vector3(2.09, t + 0.03, -0.45), WorkshopModels.PALE)
	m.box(Vector3(2.2, t, 0.1), Vector3(2.32, t + 0.14, 0.22), HouseModels.LINEN)
	m.box(Vector3(2.19, t + 0.13, 0.09), Vector3(2.33, t + 0.16, 0.23), WorkshopModels.PALE)


# --- inside ------------------------------------------------------------------------------------------------

static func inside(m: MeshBuilder, def: BuildingDef, a: Vector2, b: Vector2) -> void:
	if def.id == TailorModels.TAILOR:
		TailorModels.inside(m, def, a, b)
		return
	var y := BuildingModels.FLOOR_Y
	_stove(m, hearth(def), a.y)
	if def.id == TANNERY:
		_shelves(m, Vector3(-0.9, y, a.y + 0.04), 1.7, false)
		WorkshopModels._bench(m, Vector3(-2.7, y, -2.1), Vector3(-1.2, 0.95, -1.3))
		for i: int in 2:  # rolls
			m.box(Vector3(-2.5, 0.95 + i * 0.005, -1.95 + i * 0.32), Vector3(-1.4, 1.14, -1.75 + i * 0.32), WorkshopModels._tint(LEATHER, 1.0 + 0.1 * i))
		_hanging(m, Vector3(a.x + 0.12, 2.1, a.y + 0.5), 5)
		WorkshopModels._barrel(m, Vector3(b.x - 0.45, y, -0.65), 0.28, 0.8)
		_bucket(m, Vector3(b.x - 1.0, y, -0.55))
		WorkshopModels._crate(m, Vector3(0.6, y, -0.7), 0.5)
		return
	WorkshopModels._bench(m, Vector3(-2.5, y, -2.05), Vector3(-1.05, 0.98, -1.35))
	m.box(Vector3(-2.38, 0.98, -1.95), Vector3(-2.3, 1.12, -1.87), HouseModels.LINEN)
	m.box(Vector3(-2.355, 1.12, -1.925), Vector3(-2.325, 1.18, -1.895), WorkshopModels.FIRE)
	m.box(Vector3(-1.28, 0.98, -1.9), Vector3(-1.2, 1.0, -1.6), WorkshopModels.STEEL)
	_stool(m, Vector3(-0.6, y, -1.5))
	_shelves(m, Vector3(-1.0, y, a.y + 0.04), 1.5, true)
	_hanging(m, Vector3(a.x + 0.12, 2.1, a.y + 0.9), 4)
	WorkshopModels._basket(m, Vector3(b.x - 0.5, y, 0.2), 0.28, HIDE)
	WorkshopModels._crate(m, Vector3(-3.0, y, 0.35), 0.5)


## Tools on a rail and an iron stove with its pipe.
static func _stove(m: MeshBuilder, at: Vector3, wall: float) -> void:
	var iron := Color("#3a3d44", 0.0)
	m.box(at + Vector3(-0.32, 0.12, -0.24), at + Vector3(0.32, 0.8, 0.26), iron)
	m.box(at + Vector3(-0.37, 0.8, -0.29), at + Vector3(0.37, 0.87, 0.31), WorkshopModels._tint(iron, 1.3), true)
	for x: float in [-0.3, 0.2]:
		for z: float in [-0.22, 0.14]:
			m.box(at + Vector3(x, 0, z), at + Vector3(x + 0.1, 0.12, z + 0.1), iron)
	m.box(at + Vector3(-0.17, 0.3, 0.26), at + Vector3(0.17, 0.58, 0.275), WorkshopModels.FIRE)
	m.box(at + Vector3(-0.09, 0.3, 0.27), at + Vector3(0.09, 0.46, 0.285), Color("#ffd05a", 0.0))
	m.box(at + Vector3(-0.08, 0.87, -0.1), at + Vector3(0.08, 2.6, 0.06), iron)
	m.box(Vector3(at.x - 1.3, 1.9, wall), Vector3(at.x - 0.5, 1.97, wall + 0.08), WorkshopModels.LIGHT, true)
	for i: int in 3:
		m.box(Vector3(at.x - 1.2 + i * 0.26, 1.5 - 0.06 * i, wall + 0.02), Vector3(at.x - 1.12 + i * 0.26, 1.9, wall + 0.06), WorkshopModels.STEEL if i % 2 else WorkshopModels.PALE)


static func _shelves(m: MeshBuilder, at: Vector3, wide: float, lasts: bool) -> void:
	for x: float in [0.0, wide - 0.08]:
		m.box(at + Vector3(x, 0, 0), at + Vector3(x + 0.08, 2.0, 0.42), WorkshopModels.WOOD)
	for level: int in 4:
		var h := 0.3 + level * 0.5
		m.box(at + Vector3(0, h, 0), at + Vector3(wide, h + 0.05, 0.42), WorkshopModels.LIGHT, true)
		for i: int in 4:
			var p := at + Vector3(0.12 + i * (wide - 0.2) / 4.0, h + 0.05, 0.08)
			if lasts and level >= 2:  # wooden feet
				m.box(p, p + Vector3(0.11, 0.09, 0.28), WorkshopModels.PLANK)
				m.box(p, p + Vector3(0.11, 0.19, 0.12), WorkshopModels.PLANK)
			elif i % 2 == 0:
				for k: int in 3:
					m.box(p + Vector3(0, k * 0.07, 0), p + Vector3(wide / 2.4, k * 0.07 + 0.055, 0.3 - 0.03 * (k % 2)), WorkshopModels._tint(LEATHER, 0.88 + 0.08 * ((k + level) % 3)), true)


static func _hanging(m: MeshBuilder, at: Vector3, n: int) -> void:
	m.box(at + Vector3(-0.05, 0, 0), at + Vector3(0.0, 0.05, n * 0.36), WorkshopModels.WOOD, true)
	for i: int in n:
		var z := i * 0.36 + 0.05
		m.box(at + Vector3(-0.04, -0.75, z + 0.03), at + Vector3(0.0, 0.0, z + 0.25), WorkshopModels._tint(HIDE, 0.9 + 0.09 * (i % 3)))
		m.box(at + Vector3(-0.045, -0.22, z), at + Vector3(0.005, -0.06, z + 0.28), WorkshopModels._tint(HIDE, 0.9 + 0.09 * (i % 3)))
