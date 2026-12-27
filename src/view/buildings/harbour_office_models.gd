class_name HarbourOfficeModels
extends RefCounted
## The harbour master's office: an eight-sided tower on a stone foot with a gallery all around its lookout, a low wing with
## the map room, a mast for flags and, before all of it, the board with the ships. The corners of the plot that stay free
## (BuildingDef.gaps) belong to whoever builds there. What is written on the board, the flags and what the harbour master
## holds are drawn by OfficeView. Same local space as BuildingModels (+z = the front).

const OFFICE := &"harbour_office"
const FLOOR := 0.25
const PAVING := 0.06
const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const TIMBER := HouseModels.TIMBER
const IRON := HouseModels.IRON
const ROOF: Array[Color] = [Color("#3f5478", 0.0), Color("#4a6087", 0.0), Color("#374a6b", 0.0), Color("#556c93", 0.0)]
const BLUE := Color("#2f4d86", 0.0)
const PLASTER := Color("#f0e6cc", 0.0)
const GILT := Color("#e3b23f", 0.0)
const SLATE := Color("#2c3431", 0.0)
const CHALK := Color("#eceade", 0.0)
## The tower: its middle, the way out to the walls at the foot and above it, and heights.
const TOWER := Vector3(-2.2, 0, -2.0)
const FOOT := 1.85
const SHAFT := 1.62
const STONE_TOP := 3.1
const GALLERY := 5.3
const REACH := 2.95
const LOOKOUT := 1.28
const EAVE := 7.65
const EAVES := 1.8
const PEAK := 10.3
## Where the harbour master walks on the gallery, and at which side its door is (WorkshopModels.Slant).
const ROUND := 2.3
const GALLERY_DOOR := 1
const DOOR_HALF := 0.5
const DOOR_TOP := 2.3
const WING := Rect2(-0.8, -4.3, 5.3, 3.9)
const WING_TOP := 2.75
const RIDGE := 4.55
const MAST := Vector3(-4.35, 0, 1.75)
const MAST_TOP := 9.0
## The board: the middle of its foot, half of the slate, and its edges above the ground.
const BOARD := Vector3(0.95, 0, 1.5)
const BOARD_HALF := 1.35
const BOARD_LOW := 0.72
const BOARD_HIGH := 2.12
const ROWS := 6

static var _kept: Dictionary[String, ArrayMesh] = {}


static func has(def: BuildingDef) -> bool:
	return def.id == OFFICE


static func finished(b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var key := "%d %s %.1f" % [b.base_height - b.ground_low, detail, alpha]
	if not _kept.has(key):
		var m := MeshBuilder.new()
		_ground(m, b, detail)
		_foot(m, detail, 1.0)
		_shaft(m, detail)
		_gallery(m, detail)
		_lookout(m, detail)
		_cap(m, detail, 1.0)
		_wing(m, detail, 1.0)
		_wing_roof(m, detail, 1.0)
		_mast(m, detail)
		_board(m, detail)
		if detail:
			_things(m)
		if alpha >= 0.0:
			for i: int in m.colors.size():
				m.colors[i].a = alpha
		if _kept.size() > 24:
			_kept.clear()
		_kept[key] = m.build()
	return _kept[key]


static func site(b: Building, progress: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	_ground(m, b, true)
	_foot(m, true, clampf(progress / 0.4, 0.12, 1.0))
	_wing(m, true, clampf((progress - 0.1) / 0.4, 0.12, 1.0))
	if progress > 0.42:
		_shaft(m, true)
	if progress > 0.5:
		_wing_roof(m, true, clampf((progress - 0.5) / 0.3, 0.1, 0.99))
	if progress > 0.58:
		_gallery(m, true)
	if progress > 0.68:
		_lookout(m, true)
	if progress > 0.78:
		_cap(m, true, clampf((progress - 0.78) / 0.2, 0.1, 0.98))
	if progress > 0.85:
		_mast(m, true)
	PortMeshes._crate(m, Vector3(1.4, PAVING, 1.6), 0.8)
	PortMeshes._crate(m, Vector3(0.2, PAVING, 2.2), 0.6)
	return m.build()


## For looking inside: the pointed roof and that of the wing go away.
static func parts(b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_foot(base, true, 1.0)
	_shaft(base, true)
	_gallery(base, true)
	_lookout(base, true)
	_wing(base, true, 1.0)
	_map_room(base)
	_mast(base, true)
	_board(base, true)
	_things(base)
	var roof := MeshBuilder.new()
	_cap(roof, true, 1.0)
	_wing_roof(roof, true, 1.0)
	var walls: Array[ArrayMesh] = []
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var low := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.1
	var rows: Array[Rect2] = [Rect2(-5.4, -4.9, 10.8, 5.9), Rect2(-5.4, 1.0, 7.9, 2.0), Rect2(-2.45, 3.0, 4.95, 1.9)]
	YardParts.paving(m, rows, low, PAVING, detail)


## Something eight-sided around the middle of the tower, marked as lying under a roof when no snow should lie on it.
static func _put(m: MeshBuilder, one: MeshBuilder, dry := true) -> void:
	if dry:
		for i: int in one.colors.size():
			# lit glass stays what it is
			if one.colors[i].a == 0.0:
				one.colors[i].a = 0.25
	m.append(one, Transform3D(Basis.IDENTITY, TOWER))


## Part of a side between two heights, from p to q (-1..1 along it).
static func _face(one: MeshBuilder, f: WorkshopModels.Slant, p: float, q: float, y0: float, y1: float, c: Color, d := 0.0) -> void:
	one.quad(f.corner(p, y0, d), f.corner(q, y0, d), f.corner(q, y1, d), f.corner(p, y1, d), f.n, c)


## Stone courses, a little narrower towards the top, with the door at the front.
static func _foot(m: MeshBuilder, detail: bool, up: float) -> void:
	var one := MeshBuilder.new()
	var top := lerpf(FLOOR, STONE_TOP, up)
	var rows := 8 if detail else 1
	for side: int in 8:
		var f := WorkshopModels.Slant.new(side, FOOT, SHAFT + 0.08, 0.0, STONE_TOP)
		for i: int in rows:
			var y0 := lerpf(0.0, STONE_TOP, float(i) / rows)
			var y1 := lerpf(0.0, STONE_TOP, (i + 1.0) / rows)
			if y0 >= top:
				break
			var n := 3 if detail else 1
			var from := -1.0
			for k: int in n:
				var to := 1.0 if k == n - 1 else -1.0 + 2.0 * (k + 0.75 + 0.5 * YardParts.dice(i + side * 9, k)) / n
				var c := YardParts.tint(HouseModels.STONES[floori(YardParts.dice(i * 5 + side, k) * 3.99)], 0.96 + 0.1 * YardParts.dice(k + side, i))
				_face(one, f, from, to, y0, y1, c)
				from = to
		if up >= 1.0:
			one.beam(f.corner(-1.0, STONE_TOP, 0.04), f.corner(1.0, STONE_TOP, 0.04), 0.2, HouseModels.STONES[3])
	if up >= 1.0:
		var f := WorkshopModels.Slant.new(2, FOOT, SHAFT + 0.08, 0.0, STONE_TOP)
		HouseModels._plate(one, f, -DOOR_HALF - 0.16, DOOR_HALF + 0.16, 0.0, DOOR_TOP + 0.18, -0.02, 0.07, HouseModels.STONES[3])
		HouseModels._plate(one, f, -DOOR_HALF, DOOR_HALF, 0.0, DOOR_TOP, 0.0, 0.1, BLUE)
		if detail:
			for i: int in 3:
				HouseModels._plate(one, f, -DOOR_HALF + 0.22 + i * 0.25, -DOOR_HALF + 0.24 + i * 0.25, 0.06, DOOR_TOP - 0.05, 0.1, 0.106, YardParts.tint(BLUE, 0.6))
			for y: float in [0.5, 1.8]:
				HouseModels._plate(one, f, -DOOR_HALF + 0.04, DOOR_HALF - 0.12, y, y + 0.08, 0.1, 0.125, IRON)
			HouseModels._plate(one, f, DOOR_HALF - 0.16, DOOR_HALF - 0.08, 1.05, 1.15, 0.1, 0.17, GILT)
			# a golden anchor over the door
			_anchor(one, f, 0.0, DOOR_TOP + 0.3, 0.42, 0.1)
		one.box(Vector3(-0.75, 0.0, FOOT), Vector3(0.75, FLOOR - 0.06, FOOT + 0.42), HouseModels.STONES[3])
		for side: int in [0, 5, 7]:
			var g := WorkshopModels.Slant.new(side, FOOT, SHAFT + 0.08, 0.0, STONE_TOP)
			_slit(one, g, 1.75, detail)
	_put(m, one)


## An anchor lying flat on a wall; its ring is at the top.
static func _anchor(one: MeshBuilder, f: HouseModels.Face, u: float, y: float, high: float, d: float) -> void:
	one.beam(f.at(u, y, d), f.at(u, y + high, d), 0.055, GILT)
	one.beam(f.at(u - high * 0.24, y + high * 0.78, d), f.at(u + high * 0.24, y + high * 0.78, d), 0.05, GILT)
	HouseModels._plate(one, f, u - 0.045, u + 0.045, y + high, y + high + 0.09, d - 0.02, d + 0.03, GILT)
	for s: int in [-1, 1]:
		one.beam(f.at(u, y, d), f.at(u + s * high * 0.27, y + high * 0.1, d), 0.055, GILT)
		one.beam(f.at(u + s * high * 0.27, y + high * 0.1, d), f.at(u + s * high * 0.38, y + high * 0.36, d), 0.05, GILT)


static func _slit(one: MeshBuilder, f: HouseModels.Face, y: float, detail: bool) -> void:
	HouseModels._plate(one, f, -0.24, 0.24, y - 0.42, y + 0.42, -0.05, 0.03, HouseModels.STONES[3])
	HouseModels._flat(one, f, -0.15, 0.15, y - 0.32, y + 0.32, 0.04, HouseModels.PANE)
	if detail:
		HouseModels._plate(one, f, -0.02, 0.02, y - 0.32, y + 0.32, 0.0, 0.055, HouseModels.LINEN)
		HouseModels._plate(one, f, -0.15, 0.15, y - 0.02, y + 0.02, 0.0, 0.055, HouseModels.LINEN)


## Plaster between timbers, blue shutters.
static func _shaft(m: MeshBuilder, detail: bool) -> void:
	var one := MeshBuilder.new()
	for side: int in 8:
		var f := WorkshopModels.Slant.new(side, SHAFT, SHAFT, STONE_TOP, GALLERY)
		_face(one, f, -1.0, 1.0, STONE_TOP, GALLERY, YardParts.tint(PLASTER, 0.97 + 0.03 * (side % 2)))
		one.beam(f.corner(-1.0, STONE_TOP), f.corner(-1.0, GALLERY), 0.2, TIMBER)
		one.beam(f.corner(-1.0, STONE_TOP + 0.14), f.corner(1.0, STONE_TOP + 0.14), 0.18, TIMBER)
		if not detail:
			continue
		if side % 2 == 0:
			var y := 4.1
			HouseModels._plate(one, f, -0.3, 0.3, y - 0.42, y + 0.42, -0.02, 0.05, LIGHT)
			HouseModels._flat(one, f, -0.23, 0.23, y - 0.35, y + 0.35, 0.06, HouseModels.PANE)
			HouseModels._plate(one, f, -0.02, 0.02, y - 0.35, y + 0.35, 0.05, 0.075, HouseModels.LINEN)
			HouseModels._plate(one, f, -0.23, 0.23, y - 0.02, y + 0.02, 0.05, 0.075, HouseModels.LINEN)
			for s: int in [-1, 1]:
				var a := minf(s * 0.31, s * 0.55)
				HouseModels._plate(one, f, a, a + 0.24, y - 0.42, y + 0.42, 0.03, 0.075, BLUE)
		else:
			one.beam(f.corner(-0.9, STONE_TOP + 0.2, 0.02), f.corner(0.9, GALLERY - 0.35, 0.02), 0.12, WOOD)
	_put(m, one)


## Boards on brackets around the tower, with a railing.
static func _gallery(m: MeshBuilder, detail: bool) -> void:
	var one := MeshBuilder.new()
	for side: int in 8:
		var f := WorkshopModels.Slant.new(side, REACH, REACH, 0.0, GALLERY)
		var inner := WorkshopModels.Slant.new(side, SHAFT, SHAFT, 0.0, GALLERY)
		var n := 5 if detail else 1
		for i: int in n:
			# boards along the edge, one behind the other
			var a := lerpf(0.0, REACH, float(i) / n)
			var b := lerpf(0.0, REACH, (i + 1.0) / n)
			var t := tan(PI / 8.0)
			var p := f.n * a
			var q := f.n * b
			var up := Vector3(0, GALLERY, 0)
			one.quad(p - f.u * a * t + up, p + f.u * a * t + up, q + f.u * b * t + up, q - f.u * b * t + up, Vector3.UP, YardParts.tint(LIGHT, 0.9 + 0.12 * YardParts.dice(side * 3, i)))
		_face(one, f, -1.0, 1.0, GALLERY - 0.18, GALLERY, WOOD)
		one.quad(inner.corner(-1.0, GALLERY - 0.17), inner.corner(1.0, GALLERY - 0.17), f.corner(1.0, GALLERY - 0.17), f.corner(-1.0, GALLERY - 0.17), Vector3.DOWN, YardParts.tint(WOOD, 0.7))
		one.beam(inner.corner(-1.0, 4.25), f.corner(-1.0, GALLERY - 0.2, -0.2), 0.16, TIMBER)
		one.beam(f.corner(-1.0, GALLERY, -0.08), f.corner(-1.0, GALLERY + 1.05, -0.08), 0.11, WOOD)
		one.beam(f.corner(-1.0, GALLERY + 0.98, -0.08), f.corner(1.0, GALLERY + 0.98, -0.08), 0.1, LIGHT)
		if not detail:
			continue
		one.beam(f.corner(-1.0, GALLERY + 0.12, -0.08), f.corner(1.0, GALLERY + 0.12, -0.08), 0.07, WOOD)
		for k: int in 5:
			var u := lerpf(-1.0, 1.0, (k + 1.0) / 6.0)
			one.beam(f.corner(u, GALLERY + 0.12, -0.08), f.corner(u, GALLERY + 0.98, -0.08), 0.055, WOOD)
	_put(m, one)


## The open room at the top: posts, a low wall with a gap at the door, and a lantern under the ceiling.
static func _lookout(m: MeshBuilder, detail: bool) -> void:
	var one := MeshBuilder.new()
	for side: int in 8:
		var f := WorkshopModels.Slant.new(side, LOOKOUT, LOOKOUT, GALLERY, EAVE)
		one.beam(f.corner(-1.0, GALLERY), f.corner(-1.0, EAVE), 0.14, HouseModels.LINEN)
		one.beam(f.corner(-1.0, EAVE - 0.1), f.corner(1.0, EAVE - 0.1), 0.16, HouseModels.LINEN)
		if side == GALLERY_DOOR:
			continue
		_face(one, f, -1.0, 1.0, GALLERY, GALLERY + 0.85, BLUE)
		_face(one, f, -1.0, 1.0, GALLERY, GALLERY + 0.85, YardParts.tint(LIGHT, 0.8), -0.06)
		one.beam(f.corner(-1.0, GALLERY + 0.87), f.corner(1.0, GALLERY + 0.87), 0.1, HouseModels.LINEN)
		if detail:
			for u: float in [-0.5, 0.5]:
				one.quad(f.corner(u - 0.4, GALLERY + 0.12, 0.012), f.corner(u + 0.4, GALLERY + 0.12, 0.012), f.corner(u + 0.4, GALLERY + 0.72, 0.012), f.corner(u - 0.4, GALLERY + 0.72, 0.012), f.n, YardParts.tint(BLUE, 1.18))
	# seen by ships at night
	one.beam(Vector3(0, EAVE - 0.35, 0), Vector3(0, EAVE + 0.2, 0), 0.03, IRON)
	one.box(Vector3(-0.17, EAVE - 0.86, -0.17), Vector3(0.17, EAVE - 0.4, 0.17), HouseModels.LAMP, true)
	for y: float in [EAVE - 0.9, EAVE - 0.4]:
		one.box(Vector3(-0.21, y, -0.21), Vector3(0.21, y + 0.06, 0.21), GILT, true)
	_put(m, one)


## The pointed roof with a small golden ship that turns with the wind (or would, if it were not nailed on).
static func _cap(m: MeshBuilder, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	FishMarketModels._tiles(one, EAVES, 0.05, EAVE - 0.08, PEAK, 9 if detail else 3, 0.45 if detail else 9.0, share, 0.82, ROOF)
	for side: int in 8:
		var f := WorkshopModels.Slant.new(side, EAVES - 0.03, 0.05, EAVE - 0.14, PEAK - 0.1)
		if share >= 0.9:
			one.quad(f.corner(-1.0, EAVE - 0.14), f.corner(1.0, EAVE - 0.14), Vector3(0, EAVE + 0.1, 0), Vector3(0, EAVE + 0.1, 0), Vector3.DOWN, YardParts.tint(LIGHT, 0.8))
		if detail:
			one.beam(f.corner(-1.0, EAVE - 0.1), f.corner(1.0, EAVE - 0.1), 0.09, GILT)
	if share >= 1.0:
		var y := PEAK + 0.45
		one.box(Vector3(-0.035, PEAK - 0.1, -0.035), Vector3(0.035, y, 0.035), IRON)
		one.box(Vector3(-0.09, PEAK + 0.02, -0.09), Vector3(0.09, PEAK + 0.18, 0.09), GILT, true)
		one.box(Vector3(-0.3, y, -0.05), Vector3(0.3, y + 0.12, 0.05), GILT, true)
		one.box(Vector3(-0.38, y + 0.1, -0.05), Vector3(0.36, y + 0.18, 0.05), GILT, true)
		one.box(Vector3(0.36, y + 0.14, -0.02), Vector3(0.52, y + 0.19, 0.02), GILT, true)
		one.box(Vector3(-0.02, y + 0.18, -0.02), Vector3(0.02, y + 0.72, 0.02), GILT, true)
		one.box(Vector3(-0.22, y + 0.28, -0.025), Vector3(0.2, y + 0.6, 0.025), YardParts.tint(GILT, 1.08), true)
	for i: int in one.colors.size():
		one.colors[i].a = 0.0
	_put(m, one, false)


## The low house: stone below, plaster and timber above.
static func _wing(m: MeshBuilder, detail: bool, up: float) -> void:
	var one := MeshBuilder.new()
	var r := WING
	var stone := minf(1.0, lerpf(0.15, WING_TOP, up))
	var top := lerpf(0.15, WING_TOP, up)
	var a := r.position
	var b := r.end
	var sides: Array[Array] = [[Vector2(a.x, b.y), b, Vector3.BACK, [0.5, 0.82]], [a, Vector2(b.x, a.y), Vector3.FORWARD, [0.55, 0.85]], [Vector2(b.x, a.y), b, Vector3.RIGHT, [0.5]]]
	for i: int in sides.size():
		var s := sides[i]
		YardParts.stones(one, s[0], s[1], 0.0, stone, s[2], detail, 40 + i * 7)
		if top > 1.05:
			YardParts.wall(one, s[0], s[1], 1.0, top, s[2], s[3] if up >= 1.0 and detail else [], detail)
		if detail and up >= 1.0:
			var p := Vector3((s[0] as Vector2).x, 0, (s[0] as Vector2).y)
			var q := Vector3((s[1] as Vector2).x, 0, (s[1] as Vector2).y)
			var along := (q - p).normalized()
			for t: float in s[3]:
				for way: int in [-1, 1]:
					var at := p.lerp(q, t) + along * way * 0.62 + (s[2] as Vector3) * 0.04
					var half := along.abs() * 0.15 + (s[2] as Vector3).abs() * 0.03
					one.box(at - half + Vector3(0, 1.5, 0), at + half + Vector3(0, 2.45, 0), BLUE, true)
	one.box(Vector3(a.x + 0.1, 0.0, a.y + 0.1), Vector3(b.x - 0.1, FLOOR, b.y - 0.1), YardParts.tint(LIGHT, 0.85))
	if up >= 1.0:
		YardParts.gable(one, r.get_center().y, r.size.y * 0.5, WING_TOP, RIDGE - 0.1, b.x, 1, false, PLASTER)
	WorkshopModels._mark(one, 0)
	m.append(one, Transform3D.IDENTITY)


static func _wing_roof(m: MeshBuilder, detail: bool, share: float) -> void:
	var r := Rect2(WING.position.x - 0.15, WING.position.y - 0.4, WING.size.x + 0.5, WING.size.y + 0.8)
	YardParts.roof(m, r, WING_TOP - 0.15, RIDGE, false, ROOF, detail, share)
	if share < 1.0:
		return
	# the chimney of the small stove
	var at := Vector3(3.4, 0, -3.4)
	YardParts.block(m, at + Vector3(-0.28, 3.2, -0.28), at + Vector3(0.28, 4.95, 0.28), detail, 71)
	m.box(at + Vector3(-0.35, 4.95, -0.35), at + Vector3(0.35, 5.07, 0.35), HouseModels.STONES[3], true)


## What one sees with the roof off: the big map, the books, a stove and a chest of drawers for charts.
static func _map_room(m: MeshBuilder) -> void:
	var one := MeshBuilder.new()
	var y := FLOOR
	var t := Vector3(1.9, y, -2.3)
	one.box(t + Vector3(-1.1, 0.72, -0.65), t + Vector3(1.1, 0.8, 0.65), LIGHT, true)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.55, 0.55]:
			one.box(t + Vector3(x - 0.05, 0, z - 0.05), t + Vector3(x + 0.05, 0.72, z + 0.05), WOOD)
	# sea, land and the way of somebody who took a wrong turn
	one.box(t + Vector3(-0.95, 0.8, -0.52), t + Vector3(0.95, 0.815, 0.52), Color("#e8d9b0", 0.0))
	one.box(t + Vector3(-0.85, 0.815, -0.44), t + Vector3(0.5, 0.82, 0.44), Color("#7fb0b8", 0.0))
	one.box(t + Vector3(-0.85, 0.82, -0.44), t + Vector3(-0.35, 0.825, 0.05), Color("#8fae6b", 0.0))
	one.box(t + Vector3(0.1, 0.82, 0.12), t + Vector3(0.4, 0.825, 0.36), Color("#c9b06a", 0.0))
	for i: int in 6:
		var p := t + Vector3(-0.3 + i * 0.09, 0.822, 0.1 + 0.12 * sin(i * 1.4))
		one.box(p, p + Vector3(0.045, 0.008, 0.03), Color("#b5412f", 0.0))
	one.box(t + Vector3(0.62, 0.815, -0.3), t + Vector3(0.82, 0.87, -0.1), GILT)
	one.box(t + Vector3(-0.98, 0.8, 0.3), t + Vector3(-0.9, 1.02, 0.38), HouseModels.LINEN)
	# shelves with the books of all ships at the back
	for i: int in 3:
		var h := y + 0.4 + i * 0.55
		one.box(Vector3(0.2, h, -4.15), Vector3(2.6, h + 0.05, -3.8), WOOD, true)
		for k: int in 14:
			if YardParts.dice(i, k + 60) < 0.18:
				continue
			var x := 0.26 + k * 0.165
			var c: Color = [BLUE, Color("#8a4f30", 0.0), Color("#6d7a4a", 0.0), Color("#c9b083", 0.0)][floori(YardParts.dice(k, i + 50) * 3.99)]
			one.box(Vector3(x, h + 0.05, -4.1), Vector3(x + 0.13, h + 0.32 + 0.1 * YardParts.dice(k, i), -3.86), c)
	one.box(Vector3(3.05, y, -3.75), Vector3(3.75, y + 0.95, -3.1), IRON)
	one.box(Vector3(3.2, y + 0.3, -3.1), Vector3(3.6, y + 0.6, -3.07), HouseModels.LAMP)
	one.box(Vector3(3.7, y, -1.6), Vector3(4.3, y + 0.8, -0.7), WOOD)
	for i: int in 3:
		one.box(Vector3(3.66, y + 0.1 + i * 0.24, -1.52), Vector3(3.7, y + 0.28 + i * 0.24, -0.78), LIGHT, true)
	WorkshopModels._mark(one, 0)
	m.append(one, Transform3D.IDENTITY)


## A mast with a yard and its ropes; the cloth is OfficeView's.
static func _mast(m: MeshBuilder, detail: bool) -> void:
	var at := MAST + Vector3(0, PAVING, 0)
	m.box(at + Vector3(-0.28, 0, -0.28), at + Vector3(0.28, 0.35, 0.28), HouseModels.STONES[3])
	m.box(at + Vector3(-0.1, 0.35, -0.1), at + Vector3(0.1, 4.6, 0.1), HouseModels.LINEN)
	m.box(at + Vector3(-0.07, 4.4, -0.07), at + Vector3(0.07, MAST_TOP, 0.07), HouseModels.LINEN)
	m.box(at + Vector3(-0.12, MAST_TOP, -0.12), at + Vector3(0.12, MAST_TOP + 0.2, 0.12), GILT, true)
	m.beam(at + Vector3(-0.85, 6.9, 0.35), at + Vector3(0.85, 6.9, -0.35), 0.09, WOOD)
	if not detail:
		return
	m.box(at + Vector3(-0.14, 4.35, -0.14), at + Vector3(0.14, 4.65, 0.14), IRON, true)
	for s: int in [-1, 1]:
		m.beam(at + Vector3(s * 0.75, 6.9, -s * 0.32), at + Vector3(s * 0.1, 1.2, 0.0), 0.025, HouseModels.ROPE)
		m.beam(at + Vector3(s * 0.8, 6.9, -s * 0.33), at + Vector3(0, MAST_TOP - 0.3, 0), 0.025, HouseModels.ROPE)
	m.box(at + Vector3(-0.16, 1.1, -0.03), at + Vector3(0.16, 1.18, 0.03), IRON)


## The board: slate in a frame under its own small roof.
static func _board(m: MeshBuilder, detail: bool) -> void:
	var one := MeshBuilder.new()
	var w := BOARD_HALF
	for s: int in [-1, 1]:
		one.box(Vector3(s * (w + 0.1) - 0.08, 0, -0.08), Vector3(s * (w + 0.1) + 0.08, 2.5, 0.08), TIMBER)
		one.box(Vector3(s * (w + 0.1) - 0.16, 0, -0.16), Vector3(s * (w + 0.1) + 0.16, 0.2, 0.16), HouseModels.STONES[3])
	one.box(Vector3(-w, BOARD_LOW, -0.04), Vector3(w, BOARD_HIGH, 0.04), SLATE, true, 1.0)
	for y: float in [BOARD_LOW - 0.09, BOARD_HIGH]:
		one.box(Vector3(-w - 0.02, y, -0.07), Vector3(w + 0.02, y + 0.09, 0.08), LIGHT, true)
	if detail:
		# a shelf with the chalk and a rag
		one.box(Vector3(-w, BOARD_LOW - 0.12, 0.06), Vector3(w, BOARD_LOW - 0.08, 0.2), LIGHT, true)
		for i: int in 3:
			one.box(Vector3(0.7 + i * 0.12, BOARD_LOW - 0.08, 0.1), Vector3(0.78 + i * 0.12, BOARD_LOW - 0.05, 0.13), CHALK)
		one.box(Vector3(-1.0, BOARD_LOW - 0.08, 0.08), Vector3(-0.78, BOARD_LOW - 0.03, 0.19), Color("#b9a27a", 0.0))
	WorkshopModels._mark(one, 0)
	m.append(one, Transform3D(Basis.IDENTITY, BOARD + Vector3(0, PAVING, 0)))
	var top := MeshBuilder.new()
	YardParts.roof(top, Rect2(-w - 0.35, -0.36, w * 2.0 + 0.7, 0.72), 2.46, 2.86, false, ROOF, detail)
	m.append(top, Transform3D(Basis.IDENTITY, BOARD + Vector3(0, PAVING, 0)))


static func _things(m: MeshBuilder) -> void:
	# a bench at the wall of the wing, an old anchor, a coil and a barrel
	var y := PAVING
	m.box(Vector3(2.9, y + 0.4, -0.32), Vector3(4.4, y + 0.47, 0.1), LIGHT, true)
	for x: float in [3.05, 4.2]:
		m.box(Vector3(x, y, -0.28), Vector3(x + 0.1, y + 0.4, 0.06), WOOD)
	PortMeshes._coil(m, Vector3(-4.4, y, 0.0), 0.32)
	PortMeshes._barrel(m, Vector3(4.85, y, -3.9))
	PortMeshes._barrel(m, Vector3(4.9, y, -3.1))
	PortMeshes._pot(m, Vector3(-1.05, y, 0.35))
	PortMeshes._pot(m, Vector3(-3.35, y, 0.35))
	var a := Vector3(4.7, y, 0.35)
	m.beam(a + Vector3(0, 0.12, 0), a + Vector3(-0.25, 1.75, -0.45), 0.14, IRON)
	m.beam(a + Vector3(-0.65, 1.4, -0.38), a + Vector3(0.25, 1.4, -0.38), 0.11, WOOD)
	for s: int in [-1, 1]:
		m.beam(a + Vector3(0, 0.12, 0), a + Vector3(s * 0.42, 0.2, 0.02), 0.13, IRON)
		m.beam(a + Vector3(s * 0.42, 0.2, 0.02), a + Vector3(s * 0.6, 0.58, -0.05), 0.11, IRON)


# --- what changes --------------------------------------------------------------------------------------------

## The board's own space: z = 0 on the slate, y from the ground.
static func board() -> Transform3D:
	return Transform3D(Basis.IDENTITY, BOARD + Vector3(0, PAVING, 0.05))


## One line for each ship in chalk: a small flag, some letters nobody can read from up here, and an arrow: to the left it
## comes, to the right it is away, a dot: it is here. lines: [where (HarbourOffice.Where), flag (GuestStyle or null = ours),
## salt].
static func chalk(lines: Array[Array]) -> ArrayMesh:
	var m := MeshBuilder.new()
	var stroke := func(a: Vector2, b: Vector2, thick: float, c: Color) -> void:
		var side := (b - a).orthogonal().normalized() * thick * 0.5
		m.quad(Vector3(a.x + side.x, a.y + side.y, 0), Vector3(b.x + side.x, b.y + side.y, 0), Vector3(b.x - side.x, b.y - side.y, 0), Vector3(a.x - side.x, a.y - side.y, 0), Vector3.BACK, c)
	var step := (BOARD_HIGH - BOARD_LOW - 0.1) / ROWS
	for i: int in mini(lines.size(), ROWS):
		var y := BOARD_HIGH - 0.05 - (i + 0.5) * step
		var style: GuestStyle = lines[i][1]
		var x := -BOARD_HALF + 0.08
		# 9 by 6 pixels of the flag
		for r: int in 6:
			for c: int in 9:
				var edge := r == 0 or r == 5 or c == 0 or c == 8
				var colour := style.pixel(c * 2, r * 2) if style else GILT if edge or (r == 2 or r == 3) and (c == 4 or c == 3) else BLUE
				m.quad(Vector3(x + c * 0.029, y + 0.087 - r * 0.029, 0), Vector3(x + (c + 1) * 0.029, y + 0.087 - r * 0.029, 0), Vector3(x + (c + 1) * 0.029, y + 0.058 - r * 0.029, 0), Vector3(x + c * 0.029, y + 0.058 - r * 0.029, 0), Vector3.BACK, Color(colour, 0.25))
		var salt: int = lines[i][2]
		var ink := Color(CHALK, 0.25)
		x += 0.36
		var letters := 9 + posmod(salt, 5)
		for k: int in letters:
			if k == 4 + posmod(salt, 3):
				x += 0.07
				continue
			var h := 0.075 if YardParts.dice(salt, k) < 0.4 else 0.045
			stroke.call(Vector2(x, y - 0.045), Vector2(x, y - 0.045 + h), 0.02, ink)
			stroke.call(Vector2(x, y - 0.045 + h * YardParts.dice(k, salt)), Vector2(x + 0.05, y - 0.045 + 0.045 * YardParts.dice(k + 3, salt)), 0.02, ink)
			x += 0.085
		var at := Vector2(0.72, y)
		match lines[i][0]:
			HarbourOffice.Where.COMING:
				stroke.call(at + Vector2(-0.12, 0), at + Vector2(0.14, 0), 0.028, Color(GILT, 0.25))
				stroke.call(at + Vector2(-0.12, 0), at + Vector2(-0.03, 0.06), 0.028, Color(GILT, 0.25))
				stroke.call(at + Vector2(-0.12, 0), at + Vector2(-0.03, -0.06), 0.028, Color(GILT, 0.25))
			HarbourOffice.Where.HERE:
				stroke.call(at + Vector2(-0.05, 0), at + Vector2(0.05, 0), 0.1, Color("#8fc27a", 0.25))
			_:
				stroke.call(at + Vector2(-0.14, 0), at + Vector2(0.12, 0), 0.028, ink)
				stroke.call(at + Vector2(0.12, 0), at + Vector2(0.03, 0.06), 0.028, ink)
				stroke.call(at + Vector2(0.12, 0), at + Vector2(0.03, -0.06), 0.028, ink)
		# the hour
		for k: int in 4:
			var u := 0.98 + k * 0.075
			stroke.call(Vector2(u, y - 0.04), Vector2(u + 0.02, y + 0.04), 0.02, ink)
			if YardParts.dice(k, salt + 9) < 0.6:
				stroke.call(Vector2(u, y + 0.01), Vector2(u + 0.05, y + 0.035), 0.02, ink)
	return m.build()


## An open book in the left hand.
static func book() -> ArrayMesh:
	var m := MeshBuilder.new()
	for s: int in [-1, 1]:
		var one := MeshBuilder.new()
		one.box(Vector3(minf(0, s * 0.13), -0.014, -0.09), Vector3(maxf(0, s * 0.13), 0.0, 0.09), BLUE, true)
		one.box(Vector3(minf(0, s * 0.12), 0.0, -0.08), Vector3(maxf(0, s * 0.12), 0.016, 0.08), CHALK)
		m.append(one, Transform3D(Basis(Vector3.BACK, s * 0.14), Vector3.ZERO))
	return m.build()
