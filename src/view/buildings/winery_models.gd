class_name WineryModels
extends RefCounted
## The press house after assets/concepts/buildings/vineyard_v01.jpg, on an L: warm walls under red tiles with a lower wing,
## an arched door to the cellar, and a pergola with vines over the press and the trays with raisins. Before it stands the
## great tub in which grapes are trodden. The corners at the back left and at the front right belong to whoever builds
## there. Grapes, juice, barrels and whatever moves is drawn by CitizensView (WineWork).

const WINERY := &"winery"
const PLOTS: Array[Rect2] = [Rect2(-6.4, -2.4, 2.95, 7.8), Rect2(-3.45, -5.4, 5.85, 10.8), Rect2(2.4, -5.4, 4.0, 7.8)]
const HOUSE := Rect2(-3.2, -5.2, 9.3, 4.0)
const WING := Rect2(2.5, -1.2, 3.6, 3.2)
const TOP := 2.7
const PITCH := 0.72
const DOOR := 0.45
## The tub: its middle, how wide and high it is, and how high its bottom lies.
const TUB := Vector3(-3.95, 0.0, 3.5)
const TUB_R := 1.3
const TUB_HIGH := 0.82
const TUB_FLOOR := 0.42
## The press as at the brewery, but here.
const PRESS := Vector3(-2.35, 0.0, 0.25)
const PERGOLA := Rect2(-6.1, -1.0, 5.5, 2.65)
const PERGOLA_TOP := 2.4
## The rack with trays: along z, and the heights of its boards.
const TRAYS := Rect2(-6.05, -0.8, 0.85, 2.3)
const BOARDS: Array[float] = [0.5, 0.9, 1.3]
## Two storeys for barrels along the wall of the wing: the middle of the first one.
const RACK := Vector3(2.1, 0.38, -0.55)
const RACK_STEP := 0.52
const RACK_UP := 0.52
const CHIMNEY := Vector2(-2.2, -4.35)
const CHIMNEY_TOP := 4.75
const SANDSTONE: Array[Color] = [Color("#c08f55", 0.0), Color("#edcb92", 0.0), Color("#cf9f62", 0.0), Color("#b3834c", 0.0)]


static func has(def: BuildingDef) -> bool:
	return def.id == WINERY


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.boards = false
	s.plaster = Color("#dba765", 0.0) if which == 0 else Color("#e2bd85", 0.0)
	s.timber = WorkshopModels.TIMBER
	s.roof = [Color("#b8492f", 0.0), Color("#c65539", 0.0), Color("#a83f2a", 0.0), Color("#cf6442", 0.0)]
	if which:
		s.roof = [Color("#a4442f", 0.0), Color("#b1523a", 0.0), Color("#963928", 0.0), Color("#bb6247", 0.0)]
	s.shutter = Color("#6b3550", 0.0) if which == 0 else Color("#5b7a4a", 0.0)


static func chimney_top() -> Vector3:
	return Vector3(CHIMNEY.x, CHIMNEY_TOP + 0.05, CHIMNEY.y)


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	_foot(m, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_yard(m, detail)
	_pergola(m, detail, 1.0)
	_roofs(m, s, detail, 1.0)


static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_foot(base, true)
	_yard(base, true)
	_pergola(base, true, 1.0)
	_inside(base)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true, true)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_roofs(roof, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


## The tub comes early: somebody has to try it.
static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	_ground(m, b, true)
	if progress < 0.12:
		var plot := MeshBuilder.new()
		HouseModels._plot(plot, HOUSE)
		m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	_foot(m, true)
	if progress >= 0.25 and progress < 0.85:
		GranaryModels._frame(m, HOUSE, TOP, progress >= 0.45, true)
	if progress >= 0.3:
		_tub(m, true)
	if progress >= 0.4:
		_pergola(m, true, clampf((progress - 0.35) / 0.4, 0.2, 0.9))
	for i: int in 4:
		if progress >= 0.55 + 0.05 * i:
			_walls(m, s, [3, 1, 0, 2][i], true, false)
	if progress >= 0.78:
		_roofs(m, s, true, clampf((progress - 0.68) / 0.3, 0.3, 0.8))


## The floor under somebody's feet: inside the tub it is higher.
static func floor_at(at: Vector2) -> float:
	return TUB_FLOOR if at.distance_to(Vector2(TUB.x, TUB.z)) < TUB_R - 0.1 else BuildingModels.FLOOR_Y


# --- pieces ---------------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for i: int in 3:
		AnnexModels.plot_ground(m, PLOTS[i], b, y, [0, -1, 1][i], detail)
	if not detail:
		return
	var rng := HouseModels._dice(44, 3)
	# stones from the door to the gate, grass where nobody walks
	for z: int in 9:
		var x := -0.75 + 0.2 * (z % 2)
		while x < 1.5:
			var w := rng.randf_range(0.4, 0.75)
			if rng.randf() < 0.86:
				m.level(Vector2(x + 0.03, -1.0 + z * 0.68), Vector2(minf(x + w, 1.6) - 0.03, -0.4 + z * 0.68), y + 0.012, WorkshopModels._tint(SANDSTONE[rng.randi() % 4], rng.randf_range(0.86, 0.98)))
			x += w
	for g: Rect2 in [Rect2(-6.3, 1.9, 0.7, 3.4), Rect2(-5.6, 5.0, 3.6, 0.32), Rect2(-6.3, -2.3, 2.9, 1.2), Rect2(2.6, 2.05, 3.6, 0.28), Rect2(1.75, 3.2, 0.55, 2.1)]:
		m.level(g.position, g.end, y + 0.006, WorkshopModels.GRASS)


static func _foot(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for one: Array in [[HOUSE, 0], [HOUSE, 1], [HOUSE, 3], [WING, 0], [WING, 1], [WING, 2], [Rect2(HOUSE.position, Vector2(WING.position.x - HOUSE.position.x, HOUSE.size.y)), 2]]:
		var f := HouseModels.Face.new(one[0], one[1])
		if detail:
			HouseModels._stones(m, f, f.half, y, WorkshopModels.BASE, 0.07, 0.24, HouseModels._dice(roundi(f.half * 10.0), 15 + int(one[1])))
		else:
			HouseModels._flat(m, f, -f.half, f.half, y, WorkshopModels.BASE, 0.07, HouseModels.STONES[1])


static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool) -> void:
	match side:
		0:
			var f := GranaryModels._wall(m, s, HOUSE, 0, WorkshopModels.BASE, TOP, detail, inside)
			_blocks(m, f, 1, detail)
			HouseModels._window(m, f, 0.4, 1.25, 0.62, 0.7, s, false, detail)
			var g := GranaryModels._wall(m, s, WING, 0, WorkshopModels.BASE, TOP, detail, inside)
			_blocks(m, g, 2, detail)
		1:
			var f := GranaryModels._wall(m, s, HOUSE, 1, WorkshopModels.BASE, TOP, detail, inside)
			_blocks(m, f, 3, detail)
			HouseModels._window(m, f, 0.0, 1.25, 0.62, 0.7, s, false, detail)
			_blocks(m, GranaryModels._wall(m, s, WING, 1, WorkshopModels.BASE, TOP, detail, inside), 4, detail)
		2:
			var front := Rect2(HOUSE.position, Vector2(WING.position.x - HOUSE.position.x, HOUSE.size.y))
			var f := GranaryModels._wall(m, s, front, 2, WorkshopModels.BASE, TOP, detail, inside)
			_blocks(m, f, 5, detail)
			_cellar_door(m, f, DOOR - front.get_center().x, detail)
			HouseModels._window(m, f, -1.75, 1.2, 0.62, 0.7, s, false, detail)
			var g := GranaryModels._wall(m, s, WING, 2, WorkshopModels.BASE, TOP, detail, inside)
			_blocks(m, g, 6, detail)
			HouseModels._window(m, g, 0.35, 1.2, 0.68, 0.75, s, true, detail)
			_climber(m, g, detail)
		3:
			var f := GranaryModels._wall(m, s, HOUSE, 3, WorkshopModels.BASE, TOP, detail, inside)
			_blocks(m, f, 7, detail)
			for u: float in [-2.6, 2.6]:
				HouseModels._window(m, f, u, 1.25, 0.62, 0.7, s, false, detail)


## Bare sandstone here and there between the plaster.
static func _blocks(m: MeshBuilder, f: HouseModels.Face, salt: int, detail: bool) -> void:
	if not detail:
		return
	var rng := HouseModels._dice(salt, 77)
	for i: int in roundi(f.half * 5.0):
		var u := rng.randf_range(-f.half + 0.2, f.half - 0.6)
		var y := WorkshopModels.BASE + 0.1 + 0.17 * rng.randi_range(0, 9)
		HouseModels._plate(m, f, u, u + rng.randf_range(0.22, 0.42), y, y + 0.14, 0.0, 0.018, SANDSTONE[rng.randi() % 4])


## Oak boards under an arch of grey stones.
static func _cellar_door(m: MeshBuilder, f: HouseModels.Face, u: float, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	HouseModels._plate(m, f, u - 0.48, u + 0.48, y, 1.55, 0.0, 0.08, WorkshopModels.WOOD)
	for step: Array in [[0.42, 1.55, 1.75], [0.3, 1.75, 1.9], [0.15, 1.9, 1.98]]:
		HouseModels._plate(m, f, u - float(step[0]), u + float(step[0]), step[1], step[2], 0.0, 0.08, WorkshopModels.WOOD)
	if not detail:
		return
	for i: int in 5:
		HouseModels._plate(m, f, u - 0.46 + i * 0.19, u - 0.3 + i * 0.19, y, 1.55, 0.08, 0.1, WorkshopModels._tint(WorkshopModels.WOOD, 1.08 + 0.07 * (i % 2)))
	for h: float in [0.55, 1.4]:
		HouseModels._plate(m, f, u - 0.46, u + 0.24, h, h + 0.08, 0.1, 0.12, WorkshopModels.IRON)
	HouseModels._plate(m, f, u + 0.27, u + 0.36, 0.98, 1.1, 0.1, 0.15, WorkshopModels.IRON)
	for s: float in [-1.0, 1.0]:
		var stones: Array[Array] = [[0.48, 0.72, y, 0.5], [0.48, 0.68, 0.5, 0.84], [0.48, 0.72, 0.84, 1.2], [0.48, 0.68, 1.2, 1.55], [0.43, 0.66, 1.55, 1.82], [0.3, 0.55, 1.78, 2.04], [0.08, 0.34, 1.95, 2.17]]
		for i: int in stones.size():
			var a := u + s * float(stones[i][0])
			var b := u + s * float(stones[i][1])
			HouseModels._plate(m, f, minf(a, b), maxf(a, b), stones[i][2], stones[i][3], 0.0, 0.13, HouseModels.STONES[(i + int(s > 0.0)) % 4])
	HouseModels._plate(m, f, u - 0.1, u + 0.1, 1.98, 2.24, 0.0, 0.16, HouseModels.STONES[3])


## A vine up the wall of the wing.
static func _climber(m: MeshBuilder, f: HouseModels.Face, detail: bool) -> void:
	if not detail:
		return
	var from := f.at(-1.35, BuildingModels.FLOOR_Y, 0.1)
	var last := from
	for p: Vector2 in [Vector2(-1.25, 0.8), Vector2(-1.4, 1.5), Vector2(-1.2, 2.3)]:
		var next := f.at(p.x, p.y, 0.1)
		m.beam(last, next, 0.07, VineModels.WOOD_DARK)
		last = next
	for i: int in 16:
		var p := f.at(-1.32 + 0.3 * sin(i * 2.1), 0.75 + i * 0.105, 0.13)
		_leaf(m, p, i)
	VineModels.bunch(m, f.at(-1.0, 1.9, 0.2), 0.9)


static func _leaf(m: MeshBuilder, p: Vector3, i: int) -> void:
	var r := 0.1 + 0.03 * (i % 3)
	m.box(p - Vector3(r, r * 0.6, r), p + Vector3(r, r * 0.6, r), VineModels.LEAF[i % 3], i % 2 == 0)


static func _yard(m: MeshBuilder, detail: bool) -> void:
	_tub(m, detail)
	var y := BuildingModels.FLOOR_Y
	# the press of the brewery's kind
	var press := MeshBuilder.new()
	BreweryModels._press(press, detail)
	m.append(press, Transform3D(Basis.IDENTITY, PRESS - BreweryModels.PRESS))
	# boards for trays and beams for barrels
	for z: float in [TRAYS.position.y + 0.06, TRAYS.end.y - 0.06]:
		for x: float in [TRAYS.position.x + 0.06, TRAYS.end.x - 0.06]:
			m.box(Vector3(x - 0.05, y, z - 0.05), Vector3(x + 0.05, BOARDS[2] + 0.1, z + 0.05), WorkshopModels.WOOD)
	for h: float in BOARDS if detail else ([BOARDS[2]] as Array[float]):
		for x: float in [TRAYS.position.x + 0.08, TRAYS.end.x - 0.16]:
			m.box(Vector3(x, h - 0.06, TRAYS.position.y), Vector3(x + 0.08, h, TRAYS.end.y), WorkshopModels.LIGHT, true)
	var z0 := RACK.z - 0.3
	var z1 := RACK.z + 3.55 * RACK_STEP
	for level: int in 2 if detail else 1:
		var h := RACK.y - 0.22 + level * RACK_UP
		for x: float in [-0.18, 0.18]:
			m.box(Vector3(RACK.x + x - 0.05, h - 0.09, z0), Vector3(RACK.x + x + 0.05, h, z1), WorkshopModels.LIGHT, true)
	for z: float in [z0, z1 - 0.08]:
		for x: float in [-0.3, 0.24]:
			m.box(Vector3(RACK.x + x, y, z), Vector3(RACK.x + x + 0.07, RACK.y + RACK_UP, z + 0.08), WorkshopModels.WOOD)
	if not detail:
		return
	# a jug and two mugs on an upturned barrel, for whoever only wants to try
	WorkshopModels._barrel(m, Vector3(1.75, y, 2.55), 0.27, 0.72)
	PotteryWork.jug(m, Vector3(1.7, y + 0.74, 2.5), 0.85, PotteryModels.FIRED)
	CoopWork._round(m, Vector3(1.9, y + 0.74, 2.68), 0.05, 0.1, WorkshopModels.PALE)
	# whoever climbs out of the tub leaves these
	for i: int in 7:
		var at := Vector2(-2.45 + i * 0.42, 3.4 + 0.12 * (i % 2) - i * 0.12)
		m.level(at, at + Vector2(0.17, 0.09), y + 0.02, Color("#6b2f58", 0.0))
	# boots beside the tub: nobody treads in boots
	for i: int in 4:
		var at := Vector3(-2.45 + 0.15 * (i % 2) + (0.42 if i > 1 else 0.0), y, 4.95 - 0.1 * floorf(i / 2.0))
		m.box(at + Vector3(-0.055, 0, -0.06), at + Vector3(0.055, 0.24, 0.05), WorkshopModels._tint(WorkshopModels.BARK, 0.9 + 0.25 * floorf(i / 2.0)))
		m.box(at + Vector3(-0.055, 0, 0.05), at + Vector3(0.055, 0.09, 0.15), WorkshopModels._tint(WorkshopModels.BARK, 0.85 + 0.25 * floorf(i / 2.0)))


## Twelve staves and two hoops; open at the top.
static func _tub(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	var n := 16 if detail else 8
	for i: int in n:
		var one := MeshBuilder.new()
		var w := TUB_R * tan(PI / n) + 0.006
		one.box(Vector3(-w, y, TUB_R - 0.09), Vector3(w, y + TUB_HIGH + 0.02 * (i % 2), TUB_R), WorkshopModels._tint(WorkshopModels.LIGHT, 0.94 + 0.08 * (i % 3)))
		if detail:
			for h: float in [0.16, 0.56]:
				one.box(Vector3(-w - 0.004, y + h, TUB_R - 0.02), Vector3(w + 0.004, y + h + 0.07, TUB_R + 0.025), WorkshopModels.IRON, true)
		m.append(one, Transform3D(Basis(Vector3.UP, i * TAU / n), TUB))
	CoopWork._round(m, TUB + Vector3(0, y, 0), TUB_R - 0.13, TUB_FLOOR - y - 0.03, Color("#5a3a2c", 0.0))
	if detail:
		# a step to climb in
		m.box(TUB + Vector3(1.36, y, -0.35), TUB + Vector3(1.72, y + 0.3, 0.35), WorkshopModels.PALE)


## Four posts, beams and laths; the vines keep to the edges, so that one sees who works below.
static func _pergola(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := PERGOLA
	var top := lerpf(y + 0.3, PERGOLA_TOP, clampf(up * 1.6, 0.0, 1.0))
	for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		m.box(Vector3(p.x - 0.09, y, p.y - 0.09), Vector3(p.x + 0.09, top, p.y + 0.09), WorkshopModels.WOOD)
	if up < 0.6:
		return
	for z: float in [r.position.y, r.end.y]:
		m.box(Vector3(r.position.x - 0.25, top, z - 0.08), Vector3(r.end.x + 0.25, top + 0.15, z + 0.08), WorkshopModels.LIGHT, true)
	var n := 8 if detail else 3
	for i: int in n:
		var x := lerpf(r.position.x + 0.1, r.end.x - 0.1, i / (n - 1.0))
		m.box(Vector3(x - 0.05, top + 0.15, r.position.y - 0.25), Vector3(x + 0.05, top + 0.25, r.end.y + 0.25), WorkshopModels._tint(WorkshopModels.LIGHT, 1.05), true)
	if up < 1.0:
		return
	if not detail:
		m.box(Vector3(r.position.x - 0.2, top + 0.2, r.end.y - 0.25), Vector3(r.end.x, top + 0.4, r.end.y + 0.2), VineModels.LEAF[0])
		return
	for p: Vector2 in [Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y)]:
		m.beam(Vector3(p.x + 0.14, y, p.y + 0.05), Vector3(p.x + 0.12, 1.3, p.y + 0.12), 0.08, VineModels.WOOD_DARK)
		m.beam(Vector3(p.x + 0.12, 1.3, p.y + 0.12), Vector3(p.x - 0.05, top + 0.2, p.y + 0.12), 0.07, VineModels.WOOD_DARK)
		for i: int in 7:
			_leaf(m, Vector3(p.x + 0.1 * sin(i * 2.0), 1.0 + i * 0.21, p.y + 0.13), i)
	for i: int in 34:
		var u := (i + 0.5) / 34.0
		_leaf(m, Vector3(lerpf(r.position.x - 0.15, r.end.x + 0.1, u), top + 0.27 + 0.05 * (i % 3), r.end.y + 0.1 - 0.3 * ((i * 7 % 5) / 4.0)), i)
	for i: int in 13:
		_leaf(m, Vector3(r.position.x - 0.05 + 0.16 * (i % 3), top + 0.29, lerpf(r.position.y, r.end.y, (i + 0.5) / 13.0)), i + 2)
	for i: int in 6:
		VineModels.bunch(m, Vector3(r.position.x + 0.5 + i * 0.86, top - 0.02, r.end.y + 0.12), 1.15)


static func _inside(m: MeshBuilder) -> void:
	var from := m.colors.size()
	HouseModels._planks(m, HOUSE.position + Vector2(0.2, 0.2), HOUSE.end - Vector2(0.2, 0.2), BuildingModels.FLOOR_Y + 0.01)
	for i: int in 3:
		WorkshopModels._barrel(m, Vector3(-0.8 + i * 0.95, BuildingModels.FLOOR_Y, -4.55), 0.38, 1.0)
	HouseModels._hearth(m, Vector3(CHIMNEY.x, BuildingModels.FLOOR_Y, CHIMNEY.y + 0.1), HOUSE.position.x + 0.2)
	WorkshopModels._bench(m, Vector3(3.4, BuildingModels.FLOOR_Y, -4.8), Vector3(5.6, 0.85, -4.1))
	WorkshopModels._mark(m, from)


static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	var out := 0.26
	var half := HOUSE.size.y * 0.5
	var one := MeshBuilder.new()
	HouseModels._slopes(one, s, half + out, TOP - out * PITCH + 0.06, HOUSE.size.x * 0.5 + 0.18, 0.0, PITCH, detail, share, HouseModels._dice(21, 5), 0.2)
	m.append(one, GranaryModels._roof_place(HOUSE, true))
	var low := MeshBuilder.new()
	var w := WING.size.x * 0.5
	var back := HOUSE.get_center().y + (half - w) - 0.05
	var front := WING.end.y + 0.22
	HouseModels._slopes(low, s, w + out, TOP - out * PITCH + 0.06, (front - back) * 0.5, 0.0, PITCH, detail, share, HouseModels._dice(22, 5), 0.2)
	m.append(low, Transform3D(Basis.IDENTITY, Vector3(WING.get_center().x, 0, (front + back) * 0.5)))
	for one_: Array in [[HOUSE, 0], [HOUSE, 1], [WING, 2]]:
		_gable(m, s, HouseModels.Face.new(one_[0], one_[1]), detail)
	if share < 1.0:
		return
	var c := CHIMNEY
	m.box(Vector3(c.x - 0.33, TOP - 0.3, c.y - 0.33), Vector3(c.x + 0.33, CHIMNEY_TOP - 0.16, c.y + 0.33), SANDSTONE[2])
	m.box(Vector3(c.x - 0.42, CHIMNEY_TOP - 0.18, c.y - 0.42), Vector3(c.x + 0.42, CHIMNEY_TOP, c.y + 0.42), SANDSTONE[1], true)
	m.level(Vector2(c.x - 0.22, c.y - 0.22), Vector2(c.x + 0.22, c.y + 0.22), CHIMNEY_TOP + 0.004, HouseModels.HOLE)
	if detail:
		for side: int in 4:
			var f := HouseModels.Face.new(Rect2(c.x - 0.33, c.y - 0.33, 0.66, 0.66), side)
			for i: int in 5:
				var u := -0.3 + 0.22 * (i * 2 % 3)
				HouseModels._plate(m, f, u, u + 0.2, TOP + 0.65 + i * 0.22, TOP + 0.8 + i * 0.22, 0.0, 0.02, SANDSTONE[(i + side) % 4])


## Rays of timber in the gable, as in the picture.
static func _gable(m: MeshBuilder, s: WorkshopModels.Look, f: HouseModels.Face, detail: bool) -> void:
	var high := f.half * PITCH
	for d: float in [0.0, -BuildingModels.WALL]:
		m.quad(f.at(-f.half, TOP, d), f.at(f.half, TOP, d), f.at(0, TOP + high, d), f.at(0, TOP + high, d), f.n if d == 0.0 else -f.n, HouseModels._shade(s.plaster, 0.92))
	HouseModels._plate(m, f, -f.half, f.half, TOP - 0.06, TOP + 0.09, 0.0, 0.07, s.timber)
	if not detail:
		return
	HouseModels._plate(m, f, -0.08, 0.08, TOP + 0.08, TOP + high - 0.1, 0.0, 0.055, s.timber)
	for way: float in [-1.0, 1.0]:
		for reach: float in [0.4, 0.72]:
			m.beam(f.at(way * 0.05, TOP + 0.08, 0.02), f.at(way * f.half * reach * 0.8, TOP + 0.05 + high * (1.0 - reach * 0.84) - 0.06, 0.02), 0.1, s.timber)
