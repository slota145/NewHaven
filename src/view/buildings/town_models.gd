class_name TownModels
extends RefCounted
## The town house after assets/concepts/buildings/town_house_v01.jpg: two homes one above the other, a ground floor of
## bricks with an arched door, a storey of timber or brick that leans over the street, and blind side walls from edge to edge
## of its plot, so that houses built side by side make a street. Behind it a low wing; the corner beside that is nobody's.
## Five looks: some turn their gable to the street, some their eaves. HouseModels asks this one for everything.

const HOUSE := &"town_house"
const LOOKS := 5
const GABLE := 0
const SLATE := 1
const SHOP := 2
const EAVES := 3
const BRICK := 4
const PLOT_FRONT := Rect2(-3.5, -2.0, 7.0, 8.0)
const PLOT_WING := Rect2(-3.5, -6.0, 4.0, 4.0)
const RECT := Rect2(-3.5, -1.5, 7.0, 6.85)
const WING := Rect2(-3.5, -5.75, 3.9, 4.25)
const WING_TOP := 2.45
const BASE := 0.55
## Where the timber storey begins and ends, and how far it leans over the street.
const STOREY := 2.75
const TOP := 5.55
const LEANS := 0.26
const DOOR_U := 1.9
const STEP := 0.58
const BENCH_U := 0.15
const TILES_U := -1.45
const CHIMNEY := Vector2(2.93, -0.65)
const CHIMNEY_TOP := 9.55
## Six people in each home. The floor of the upper one, which reaches this far to the front.
const EACH := 6
const UP := 2.76
const EDGE := 1.75
const PITCH := 0.72
const BEDS_UP_X := -3.3
const BEDS_DOWN_Z := 0.72
const TABLE_UP := Vector2(2.35, 0.75)
const TABLE_DOWN := Vector2(0.5, 3.1)
const STAIRS_X := 2.5
const BRICKS: Array[Color] = [Color("#a5493a", 0.0), Color("#b25442", 0.0), Color("#974033", 0.0), Color("#bd624c", 0.0)]
## Yellow ones, burnt from another clay.
const PALE: Array[Color] = [Color("#cda66a", 0.0), Color("#d8b47a", 0.0), Color("#bf975c", 0.0), Color("#dfbf8a", 0.0)]
const RUBBLE: Array[Color] = [Color("#a89c86", 0.0), Color("#b5a992", 0.0), Color("#9b907c", 0.0), Color("#bdb29c", 0.0)]


static func has(def: BuildingDef) -> bool:
	return def.id == HOUSE


## By its place, so that the next house along the street, seven cells further, always looks different.
static func look_of(b: Building) -> int:
	return posmod((b.origin.x + b.origin.y) * 3, LOOKS)


static func gabled(which: int) -> bool:
	return which != SLATE and which != EAVES


static func look(which: int) -> HouseModels.Look:
	var s := HouseModels.Look.new()
	s.size = 1
	s.shutter = Color("#7a4e2e", 0.0)
	match which:
		GABLE:
			s.roof = [Color("#b4432f", 0.0), Color("#c25238", 0.0), Color("#a63a29", 0.0), Color("#cb6040", 0.0)]
			s.plaster = Color("#f3e4c2", 0.0)
		SLATE:
			s.roof = [Color("#4c5a70", 0.0), Color("#56657c", 0.0), Color("#434f63", 0.0), Color("#617088", 0.0)]
			s.plaster = Color("#a9c6dc", 0.0)
			s.shutter = Color("#3f5f86", 0.0)
		SHOP:
			s.roof = [Color("#6b4329", 0.0), Color("#7a4e30", 0.0), Color("#5f3a24", 0.0), Color("#845839", 0.0)]
			s.plaster = Color("#e5b45c", 0.0)
		EAVES:
			s.roof = [Color("#8a5a36", 0.0), Color("#966540", 0.0), Color("#7d4f2e", 0.0), Color("#a2714a", 0.0)]
			s.plaster = Color("#efd9c2", 0.0)
			s.shutter = Color("#5b7a4a", 0.0)
		_:
			s.roof = [Color("#a83c2b", 0.0), Color("#b54833", 0.0), Color("#993424", 0.0), Color("#c05640", 0.0)]
			s.plaster = Color("#a94c3c", 0.0)
	return s


## The whole house into one mesh.
static func finished(m: MeshBuilder, s: HouseModels.Look, which: int, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	_foot(m, detail)
	_outside(m, detail)
	for wall: int in 4:
		_wall(m, s, which, wall, detail, false)
	_wing(m, s, detail, 1.0)
	_roof(m, s, which, detail, 1.0)


static func parts(s: HouseModels.Look, which: int, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_foot(base, true)
	_outside(base, true)
	_wing(base, s, true, 1.0)
	var from := base.colors.size()
	_inside(base)
	for i: int in range(from, base.colors.size()):
		base.colors[i].a = BuildingModels.INSIDE
	var walls: Array[ArrayMesh] = []
	for wall: int in 4:
		var m := MeshBuilder.new()
		_wall(m, s, which, wall, true, true)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_roof(roof, s, which, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


## Built from bricks: the ground floor grows course by course, then the timber storey, then the roof.
static func site(m: MeshBuilder, s: HouseModels.Look, which: int, b: Building, progress: float) -> void:
	_ground(m, b, true)
	if progress < 0.15:
		HouseModels._plot(m, RECT)
		return
	_foot(m, true)
	if progress < 0.75:
		# bricks waiting in the yard, fewer and fewer
		for i: int in ceili((0.75 - progress) * 8.0):
			PotteryWork._bricks(m, Vector3(-2.9 + (i % 2) * 0.8, HouseModels.SLAB, -4.9 + floorf(i / 2.0) * 0.8), 1.3, 4)
	var grown := lerpf(BASE + 0.1, STOREY, clampf((progress - 0.25) / 0.2, 0.0, 1.0))
	if progress >= 0.25:
		for wall: int in 4:
			_masonry(m, which, HouseModels.Face.new(RECT, wall), BASE, grown, true, wall)
			var f := HouseModels.Face.new(RECT, wall).inner()
			HouseModels._flat(m, f, -f.half, f.half, BASE, grown, 0.0, PALE[0] if which == SLATE else BRICKS[0])
			HouseModels._plate(m, HouseModels.Face.new(RECT, wall), -RECT.size.x * 0.5 + 0.02, RECT.size.x * 0.5 - 0.02, grown - 0.04, grown, -BuildingModels.WALL, 0.0, PALE[1] if which == SLATE else BRICKS[1])
	if progress >= 0.45 and progress < 0.8:
		_frame(m, which, progress >= 0.6)
	if progress >= 0.3 and progress < 0.92:
		_scaffold(m, TOP if progress >= 0.45 else STOREY)
	if progress >= 0.65:
		for wall: int in 4:
			if wall != 2 or progress >= 0.72:
				_wall(m, s, which, wall, true, false)
	if progress >= 0.7:
		_wing(m, s, true, 0.0 if progress < 0.8 else 1.0)
	if progress >= 0.8:
		_roof(m, s, which, true, clampf((progress - 0.68) / 0.3, 0.35, 0.8))


# --- people -------------------------------------------------------------------------------------------------

## Beds and seats by the number of a person: the first EACH live below, the others above.
static func bed(index: int) -> Vector3:
	var i := index % EACH
	if upstairs(index):
		return Vector3(BEDS_UP_X + PITCH * (i + 0.5), RECT.position.y + BuildingModels.WALL + BuildingModels.BED_LENGTH, 0.0)
	return Vector3(RECT.position.x + BuildingModels.WALL + BuildingModels.BED_LENGTH, BEDS_DOWN_Z + PITCH * (i + 0.5), PI * 0.5)


static func seat(index: int) -> Vector3:
	var t := TABLE_UP if upstairs(index) else TABLE_DOWN
	var i := index % EACH
	var side := 1.0 if i % 2 == 0 else -1.0
	@warning_ignore("integer_division")
	var along := (i / 2 - 1) * 0.5
	return Vector3(t.x + side * 0.62, t.y + along, -PI * 0.5 * side)


static func upstairs(index: int) -> bool:
	return index % (EACH * 2) >= EACH


static func floor_of(index: int) -> float:
	return UP - BuildingModels.FLOOR_Y if upstairs(index) else 0.0


static func hearth() -> Vector3:
	return Vector3(CHIMNEY.x - 0.2, BuildingModels.FLOOR_Y, CHIMNEY.y)


static func chimney_top() -> Vector3:
	return Vector3(CHIMNEY.x, CHIMNEY_TOP + 0.15, CHIMNEY.y)


# --- outside ------------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	var y := HouseModels.SLAB
	for r: Rect2 in [PLOT_FRONT, PLOT_WING]:
		if not detail:
			m.box(Vector3(r.position.x, drop, r.position.y), Vector3(r.end.x, y - 0.02, r.end.y), HouseModels.STONES[0])
		m.level(r.position, r.end, y, HouseModels.EARTH)
		if detail:
			var rng := HouseModels._dice(6, roundi(r.size.y))
			for wall: int in 4:
				var f := HouseModels.Face.new(r, wall)
				HouseModels._stones(m, f, f.half, drop, y, 0.0, 0.3, rng)


static func _foot(m: MeshBuilder, detail: bool) -> void:
	var rng := HouseModels._dice(6, 2)
	for wall: int in 4:
		var f := HouseModels.Face.new(RECT, wall)
		# nothing stands out at the sides, there the neighbours are
		var out := 0.07 if wall >= 2 else 0.003
		if detail:
			HouseModels._stones(m, f, f.half, HouseModels.SLAB, BASE, out, 0.24, rng)
			HouseModels._plate(m, f, -f.half, f.half, BASE - 0.02, BASE, -BuildingModels.WALL, out, HouseModels.STONES[3])
			HouseModels._flat(m, f.inner(), -f.half, f.half, HouseModels.SLAB, BASE, 0.0, HouseModels.STONES[1])
		else:
			HouseModels._plate(m, f, -f.half, f.half, HouseModels.SLAB, BASE, -0.1, out, HouseModels.STONES[1])


static func _outside(m: MeshBuilder, detail: bool) -> void:
	var f := HouseModels.Face.new(RECT, 2)
	HouseModels._plate(m, f, DOOR_U - STEP - 0.15, DOOR_U + STEP + 0.15, HouseModels.SLAB, 0.15, 0.05, 0.5, HouseModels.STONES[3])
	HouseModels._plate(m, f, DOOR_U - STEP, DOOR_U + STEP, 0.15, BuildingModels.FLOOR_Y, 0.05, 0.3, HouseModels.STONES[1])
	if not detail:
		return
	# paving along the street
	var rng := HouseModels._dice(6, 8)
	var x := -3.45
	while x < 3.3:
		var to := minf(x + rng.randf_range(0.4, 0.75), 3.45)
		m.level(Vector2(x, RECT.end.y + 0.1), Vector2(to - 0.03, PLOT_FRONT.end.y - 0.03), HouseModels.SLAB + 0.008, HouseModels._shade(HouseModels.STONES[rng.randi() % 4], 1.05))
		x = to


## Stones or bricks of the ground floor (and of the whole brick house).
static func _masonry(m: MeshBuilder, which: int, f: HouseModels.Face, y0: float, y1: float, detail: bool, wall: int) -> void:
	var of := PALE if which == SLATE else BRICKS
	if not detail:
		HouseModels._flat(m, f, -f.half, f.half, y0, y1, 0.0, of[0])
		return
	# at the sides, where a neighbour usually hides them, larger pieces
	var course := 0.2 if wall == 2 else 0.4
	var rng := HouseModels._dice(wall, 31)
	var y := y0
	while y < y1 - 0.01:
		var top := minf(y + course, y1)
		var u := -f.half
		while u < f.half - 0.01:
			var to := u + rng.randf_range(0.4, 1.0) * (1.0 if wall == 2 else 1.7)
			if to > f.half - 0.25:
				to = f.half
			HouseModels._flat(m, f, u, to, y, top, 0.0, HouseModels._shade(of[rng.randi() % 4], rng.randf_range(0.95, 1.05)))
			u = to
		y = top
	if wall < 2:
		return
	# corner stones, long and short
	var i := 0
	y = y0
	while y < y1 - 0.05:
		var top := minf(y + 0.3, y1)
		var wide := 0.42 if i % 2 else 0.28
		for side: float in [-1.0, 1.0]:
			HouseModels._plate(m, f, minf(side * f.half, side * (f.half - wide)), maxf(side * f.half, side * (f.half - wide)), y + 0.015, top - 0.015, 0.0, 0.045, HouseModels.STONES[(i + 1) % 4])
		y = top
		i += 1


static func _wall(m: MeshBuilder, s: HouseModels.Look, which: int, wall: int, detail: bool, inside: bool) -> void:
	var f := HouseModels.Face.new(RECT, wall)
	var thick := BuildingModels.WALL
	var a := f.at(-f.half, BuildingModels.FLOOR_Y, -thick)
	var b := f.at(f.half, TOP, -0.004)
	m.box(a.min(b), a.max(b), s.plaster)
	_masonry(m, which, f, BASE, STOREY, detail, wall)
	if wall == 2:
		_front(m, s, which, f, detail)
	else:
		if which == BRICK:
			_masonry(m, which, f, STOREY, TOP, detail, wall)
		HouseModels._plate(m, f, -f.half, f.half, STOREY - 0.12, STOREY + 0.04, 0.0, 0.003 if wall < 2 else 0.06, HouseModels.STONES[3] if which == BRICK else s.timber)
	if wall == 3:
		if which != BRICK:
			HouseModels._timber(m, s, f, STOREY, TOP, wall, detail)
		HouseModels._window(m, f, -2.0, 3.55, 0.75, 1.05, s, true, detail)
		HouseModels._window(m, f, -2.0, 1.1, 0.7, 0.9, s, false, detail)
	if inside:
		_inner_wall(m, s, f.inner(), wall)


static func _front(m: MeshBuilder, s: HouseModels.Look, which: int, f: HouseModels.Face, detail: bool) -> void:
	var up := HouseModels.Face.new(Rect2(RECT.position, RECT.size + Vector2(0, LEANS)), 2)
	_door(m, f, s, detail)
	if which == SHOP:
		_shop(m, f, s, detail)
	else:
		_arched(m, f, -1.55, 1.05, 0.95, 1.05, s, detail)
	HouseModels._plate(m, up, -up.half, up.half, STOREY, TOP, -LEANS - 0.02, -0.006 if which == BRICK else 0.0, s.plaster)
	if which == BRICK:
		_masonry(m, which, up, STOREY, TOP, detail, 2)
		HouseModels._plate(m, up, -up.half, up.half, STOREY - 0.14, STOREY + 0.05, -LEANS, 0.06, HouseModels.STONES[3])
		_bay(m, up, -1.75, s, detail)
		_arched(m, up, 1.45, 3.45, 0.8, 1.3, s, detail)
		if detail:
			HouseModels._plate(m, up, 1.0, 1.9, 3.12, 3.32, 0.0, 0.26, HouseModels.WOOD)
			HouseModels._flowers(m, up, 1.45, 3.32, 0.8, 0.26)
	else:
		HouseModels._timber(m, s, up, STOREY, TOP, 3, detail)
		for u: float in [-1.6, 1.6]:
			HouseModels._window(m, up, u, 3.55, 0.85, 1.15, s, true, detail)
		HouseModels._plate(m, f, -f.half, f.half, STOREY - 0.12, STOREY, 0.0, LEANS + 0.03, s.timber)
	if not detail:
		return
	# carved ends of beams under it, and a lantern
	for i: int in 8:
		var u := lerpf(-f.half + 0.14, f.half - 0.14, i / 7.0)
		HouseModels._plate(m, f, u - 0.08, u + 0.08, STOREY - 0.3, STOREY - 0.12, 0.0, LEANS - 0.02, HouseModels.STONES[1] if which == BRICK else s.timber)
	HouseModels._plate(m, f, 0.92, 1.02, 2.3, 2.36, 0.0, 0.26, HouseModels.IRON)
	HouseModels._plate(m, f, 0.89, 1.05, 1.96, 2.18, 0.12, 0.28, HouseModels.LAMP)
	HouseModels._plate(m, f, 0.87, 1.07, 2.18, 2.24, 0.1, 0.3, HouseModels.IRON)


## A door under an arch of stones.
static func _door(m: MeshBuilder, f: HouseModels.Face, s: HouseModels.Look, detail: bool) -> void:
	var low := BuildingModels.FLOOR_Y
	var w := 0.5
	var c := s.door if s.door.r >= 0.0 else HouseModels.WOOD
	HouseModels._plate(m, f, DOOR_U - w, DOOR_U + w, low, low + 1.65, 0.0, 0.05, c)
	HouseModels._plate(m, f, DOOR_U - w * 0.72, DOOR_U + w * 0.72, low + 1.65, low + 1.9, 0.0, 0.05, c)
	if not detail:
		return
	_arch(m, f, DOOR_U, low, low + 1.6, w, 0.22, 0.12)
	for i: int in range(1, 4):
		var at := DOOR_U - w + i * w * 0.5
		HouseModels._plate(m, f, at - 0.012, at + 0.012, low, low + 1.65, 0.05, 0.057, HouseModels._shade(c, 0.6))
	for y: float in [low + 0.35, low + 1.3]:
		HouseModels._plate(m, f, DOOR_U - w, DOOR_U + w * 0.6, y, y + 0.07, 0.05, 0.08, HouseModels.IRON)
	HouseModels._plate(m, f, DOOR_U + w - 0.16, DOOR_U + w - 0.08, low + 0.8, low + 0.97, 0.05, 0.12, HouseModels.IRON)


## Stones at both sides from y0 up to y1 and in an arch over it. w: half the width of the opening.
static func _arch(m: MeshBuilder, f: HouseModels.Face, u: float, y0: float, y1: float, w: float, stone: float, d: float) -> void:
	var n := maxi(roundi((y1 - y0) / 0.32), 1)
	for i: int in n:
		for side: float in [-1.0, 1.0]:
			var out := u + side * (w + stone * (1.1 if i % 2 else 0.85))
			var inner := u + side * w
			HouseModels._plate(m, f, minf(out, inner), maxf(out, inner), lerpf(y0, y1, float(i) / n) + 0.01, lerpf(y0, y1, (i + 1.0) / n) - 0.01, 0.0, d, HouseModels.STONES[(i + 1) % 4])
	for side: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, minf(u + side * w * 0.72, u + side * (w + stone * 0.7)), maxf(u + side * w * 0.72, u + side * (w + stone * 0.7)), y1, y1 + 0.24, 0.0, d, HouseModels.STONES[2])
		HouseModels._plate(m, f, minf(u + side * w * 0.3, u + side * w), maxf(u + side * w * 0.3, u + side * w), y1 + 0.24, y1 + 0.42, 0.0, d, HouseModels.STONES[1])
	HouseModels._plate(m, f, u - w * 0.3, u + w * 0.3, y1 + 0.28, y1 + 0.5, 0.0, d + 0.03, HouseModels.STONES[3])


## A window under an arch, without shutters.
static func _arched(m: MeshBuilder, f: HouseModels.Face, u: float, y: float, w: float, h: float, s: HouseModels.Look, detail: bool) -> void:
	var half := w * 0.5
	for i: int in 4:
		@warning_ignore("integer_division")
		var row := i / 2
		var c := HouseModels.PANES[(i + roundi(u * 2.0 + 20.0)) % 4] if HouseModels._coloured else HouseModels.PANE
		HouseModels._flat(m, f, u if i % 2 else u - half, u + half if i % 2 else u, y + h * 0.5 * row, y + h * 0.5 * (row + 1), 0.03, c)
	if not detail:
		return
	HouseModels._flat(m, f, u - half * 0.7, u + half * 0.7, y + h, y + h + 0.16, 0.03, HouseModels.PANE)
	HouseModels._plate(m, f, u - half - 0.24, u + half + 0.24, y - 0.12, y, 0.0, 0.16, HouseModels.STONES[3])
	_arch(m, f, u, y, y + h - 0.04, half, 0.2, 0.09)
	for x: float in [u - half, u - 0.03, u + half - 0.06]:
		HouseModels._plate(m, f, x, x + 0.06, y, y + h + 0.1, 0.0, 0.07, s.timber)
	for k: float in [0.0, 0.5, 0.96]:
		HouseModels._plate(m, f, u - half, u + half, y + h * k, y + h * k + 0.05, 0.0, 0.065, s.timber)


## A small shop: a counter under a striped awning, with whatever the family has to show.
static func _shop(m: MeshBuilder, f: HouseModels.Face, s: HouseModels.Look, detail: bool) -> void:
	var a := -2.85
	var b := -0.85
	HouseModels._flat(m, f, a, b, 1.0, 2.05, 0.03, HouseModels.HOLE)
	HouseModels._plate(m, f, a - 0.1, b + 0.1, 0.9, 1.0, 0.0, 0.42, HouseModels.WOOD_LIGHT)
	for i: int in 3:
		for k: int in (8 if detail else 1):
			var u0 := lerpf(a - 0.1, b + 0.1, k / 8.0) if detail else a - 0.1
			var u1 := lerpf(a - 0.1, b + 0.1, (k + 1) / 8.0) if detail else b + 0.1
			HouseModels._plate(m, f, u0, u1, 2.2 - i * 0.11, 2.31 - i * 0.11, i * 0.17, i * 0.17 + 0.2, HouseModels.LINEN if k % 2 else Color("#c9573f", 0.0))
	if not detail:
		return
	for u: float in [a - 0.09, b]:
		HouseModels._plate(m, f, u, u + 0.09, 0.9, 2.15, 0.0, 0.08, s.timber)
		HouseModels._plate(m, f, u, u + 0.09, HouseModels.SLAB, 0.9, 0.28, 0.38, HouseModels.WOOD)
	for i: int in 4:
		var at := f.at(a + 0.3 + i * 0.46, 1.0, 0.2)
		if i % 2:
			m.box(at + Vector3(-0.16, 0, -0.12), at + Vector3(0.16, 0.12, 0.12), HouseModels.WOOD)
			for k: int in 3:
				m.box(at + Vector3(-0.13 + k * 0.09, 0.12, -0.08), at + Vector3(-0.05 + k * 0.09, 0.18, 0.08), HouseModels.PETALS[(i + k) % 4])
		else:
			m.box(at + Vector3(-0.09, 0, -0.09), at + Vector3(0.09, 0.2, 0.09), PotteryModels.FIRED)
			m.box(at + Vector3(-0.05, 0.2, -0.05), at + Vector3(0.05, 0.3, 0.05), HouseModels._shade(PotteryModels.FIRED, 1.1), true)


## A window that stands out over the street, with a small roof of its own.
static func _bay(m: MeshBuilder, f: HouseModels.Face, u: float, s: HouseModels.Look, detail: bool) -> void:
	for i: int in 3:
		HouseModels._plate(m, f, u - 0.6 - i * 0.12, u + 0.6 + i * 0.12, 2.95 + i * 0.13, 3.08 + i * 0.13, 0.0, 0.1 + i * 0.1, HouseModels.STONES[1 + i % 3])
	HouseModels._plate(m, f, u - 0.85, u + 0.85, 3.34, 4.85, 0.0, 0.3, HouseModels.PANE)
	for i: int in 3:
		HouseModels._plate(m, f, u - 0.98 + i * 0.13, u + 0.98 - i * 0.13, 4.85 + i * 0.13, 4.98 + i * 0.13, 0.0, 0.36 - i * 0.11, s.roof[i])
	if detail:
		for i: int in 5:
			var at := lerpf(u - 0.86, u + 0.78, i / 4.0)
			HouseModels._plate(m, f, at, at + 0.08, 3.34, 4.85, 0.0, 0.33, s.timber)
		for y: float in [3.34, 4.05, 4.78]:
			HouseModels._plate(m, f, u - 0.86, u + 0.86, y, y + 0.08, 0.0, 0.33, s.timber)


## The low wing in the yard: a wash-house and a woodshed.
static func _wing(m: MeshBuilder, s: HouseModels.Look, detail: bool, share: float) -> void:
	for wall: int in [0, 1, 3]:
		var f := HouseModels.Face.new(WING, wall)
		var a := f.at(-f.half, HouseModels.SLAB, -0.16)
		var b := f.at(f.half, WING_TOP, -0.004)
		m.box(a.min(b), a.max(b), BRICKS[0])
		_masonry(m, GABLE, f, HouseModels.SLAB, WING_TOP, detail, 0)
	var yard := HouseModels.Face.new(WING, 0)
	HouseModels._plate(m, yard, 0.35, 1.25, HouseModels.SLAB, 2.0, 0.0, 0.05, HouseModels.WOOD_LIGHT)
	HouseModels._flat(m, yard, -1.15, -0.5, 1.1, 1.7, 0.03, HouseModels.PANE)
	if detail:
		HouseModels._plate(m, yard, 0.25, 1.35, 2.0, 2.13, 0.0, 0.09, s.timber)
		HouseModels._plate(m, yard, 0.78, 0.82, HouseModels.SLAB, 2.0, 0.05, 0.057, HouseModels._shade(HouseModels.WOOD, 0.7))
		for y: float in [1.02, 1.37, 1.7]:
			HouseModels._plate(m, yard, -1.22, -0.43, y, y + 0.08, 0.0, 0.07, s.timber)
	if share <= 0.0:
		return
	var one := MeshBuilder.new()
	var half := WING.size.x * 0.5
	HouseModels._slopes(one, s, half + 0.02, WING_TOP - 0.02, WING.size.y * 0.5 + 0.12, 0.0, 0.8, detail, share, HouseModels._dice(6, 12))
	var c := WING.get_center()
	m.append(one, Transform3D(Basis.IDENTITY, Vector3(c.x, 0, c.y)))
	var back := HouseModels.Face.new(WING, 3)
	m.quad(back.at(-half, WING_TOP, 0), back.at(half, WING_TOP, 0), back.at(0, WING_TOP + half * 0.8, 0), back.at(0, WING_TOP + half * 0.8, 0), back.n, s.timber if s.plaster == BRICKS[0] else HouseModels.WOOD)


static func _roof(m: MeshBuilder, s: HouseModels.Look, which: int, detail: bool, share: float) -> void:
	var c := RECT.get_center()
	var low := TOP - 0.02
	if gabled(which):
		var half := RECT.size.x * 0.5
		# behind a stepped gable the roof is shorter
		var front := RECT.end.y + (LEANS - 0.3 if which == BRICK else LEANS + 0.28)
		var back := RECT.position.y - 0.25
		HouseModels._slopes(m, s, half, low, (front - back) * 0.5, (front + back) * 0.5, 1.0, detail, share, HouseModels._dice(6, 5))
		var up := HouseModels.Face.new(Rect2(RECT.position, RECT.size + Vector2(0, LEANS)), 2)
		HouseModels._gable(m, s, HouseModels.Face.new(RECT, 3), TOP, detail, false)
		if which == BRICK:
			_stepped(m, up, detail)
			_arched(m, up, 0.0, TOP + 0.55, 0.7, 0.95, s, detail)
		else:
			HouseModels._gable(m, s, up, TOP, detail, false)
			HouseModels._window(m, up, 0.0, TOP + 0.7, 0.62, 0.8, s, false, detail)
			if share >= 1.0:
				_hoist(m, up, s, detail)
		if share >= 1.0:
			for side: float in [-1.0, 1.0]:
				HouseModels._dormer(m, s, c.y + 1.2 * side, side, half, low, detail)
	else:
		var half := RECT.size.y * 0.5 + 0.32
		var one := MeshBuilder.new()
		HouseModels._slopes(one, s, half, low, RECT.size.x * 0.5 - 0.16, 0.0, 1.0, detail, share, HouseModels._dice(6, 7))
		if share >= 1.0:
			for x: float in [-1.6, 1.6]:
				HouseModels._dormer(one, s, x, -1.0, half, low, detail)
		m.append(one, GranaryModels._roof_place(RECT, true))
		# fire walls between it and the neighbours stand out of the roof
		var rows := 14 if detail else 5
		for side: int in [0, 1]:
			var f := HouseModels.Face.new(RECT, side)
			for i: int in rows:
				var high := half / rows
				var wide := half - i * high
				var y := low + i * high
				HouseModels._plate(m, f, -wide, wide, y - 0.02, y + high + 0.14, -0.2, 0.0, RUBBLE[i % 4])
				if detail:
					for end: float in [-1.0, 1.0]:
						HouseModels._plate(m, f, minf(end * wide, end * (wide - high)), maxf(end * wide, end * (wide - high)), y + high + 0.14, y + high + 0.2, -0.21, 0.01, HouseModels.STONES[3])
	if share < 0.7:
		return
	HouseModels._chimney(m, CHIMNEY, TOP, CHIMNEY_TOP - 0.16, detail)


## A gable of bricks that climbs in steps, each with a stone on top.
static func _stepped(m: MeshBuilder, f: HouseModels.Face, detail: bool) -> void:
	var steps := 6
	var high := 0.62
	for i: int in steps:
		var wide := f.half - i * f.half / (steps + 0.6)
		var y0 := TOP + i * high
		if detail:
			var row := HouseModels.Face.new(Rect2(0, 0, 1, 1), 2)
			row.origin = f.origin
			row.half = wide
			HouseModels._plate(m, f, -wide, wide, y0, y0 + high, -0.32, -0.004, BRICKS[0])
			var y := y0
			var rng := HouseModels._dice(i, 33)
			while y < y0 + high - 0.01:
				var u := -wide
				while u < wide - 0.01:
					var to := u + rng.randf_range(0.4, 1.0)
					if to > wide - 0.25:
						to = wide
					HouseModels._flat(m, row, u, to, y, y + high / 3.0, 0.0, HouseModels._shade(BRICKS[rng.randi() % 4], rng.randf_range(0.95, 1.05)))
					u = to
				y += high / 3.0
		else:
			HouseModels._plate(m, f, -wide, wide, y0, y0 + high, -0.32, 0.0, BRICKS[0])
		var next := f.half - (i + 1) * f.half / (steps + 0.6) if i < steps - 1 else 0.0
		for side: float in [-1.0, 1.0]:
			HouseModels._plate(m, f, minf(side * wide, side * next) - (0.04 if side < 0.0 and i else 0.0), maxf(side * wide, side * next) + (0.04 if side > 0.0 and i else 0.0), y0 + high, y0 + high + 0.1, -0.36, 0.05, HouseModels.STONES[3])
	HouseModels._plate(m, f, -0.1, 0.1, TOP + steps * high + 0.1, TOP + steps * high + 0.42, -0.26, -0.06, HouseModels.STONES[1])


## The beam under the gable, with a rope: nobody carries a wardrobe up those stairs.
static func _hoist(m: MeshBuilder, f: HouseModels.Face, s: HouseModels.Look, detail: bool) -> void:
	HouseModels._plate(m, f, -0.07, 0.07, TOP + 2.35, TOP + 2.5, 0.0, 0.62, s.timber)
	if not detail:
		return
	m.beam(f.at(0, TOP + 1.9, 0.0), f.at(0, TOP + 2.36, 0.42), 0.09, s.timber)
	m.beam(f.at(0, TOP + 2.36, 0.55), f.at(0, TOP + 0.75, 0.55), 0.03, HouseModels.ROPE)
	HouseModels._plate(m, f, -0.05, 0.05, TOP + 0.62, TOP + 0.76, 0.51, 0.59, HouseModels.IRON)


# --- inside -------------------------------------------------------------------------------------------------

static func _inner_wall(m: MeshBuilder, s: HouseModels.Look, f: HouseModels.Face, wall: int) -> void:
	var from := m.colors.size()
	var c := HouseModels.TIMBER
	HouseModels._flat(m, f, -f.half, f.half, BASE, TOP, 0.004, HouseModels.PLASTER if s.plaster.b > s.plaster.r else HouseModels._shade(HouseModels.PLASTER, 0.97))
	for u: float in [-f.half + 0.08, 0.0, f.half - 0.08]:
		HouseModels._plate(m, f, u - 0.08, u + 0.08, BASE, TOP, 0.0, 0.05, c)
	for y: float in [UP - 0.18, TOP - 0.15]:
		HouseModels._plate(m, f, -f.half, f.half, y, y + 0.15, 0.0, 0.06, c)
	var panes: Array[Vector2] = []
	if wall == 2:
		panes = [Vector2(-1.55, 1.05), Vector2(-1.6, 3.55), Vector2(1.6, 3.55)]
		HouseModels._plate(m, f, DOOR_U - 0.5, DOOR_U + 0.5, BuildingModels.FLOOR_Y, 2.1, 0.0, 0.07, HouseModels.WOOD)
	elif wall == 3:
		panes = [Vector2(-2.0, 3.55)]
		HouseModels._plate(m, f, 0.0, 1.5, UP + 1.45, UP + 1.51, 0.0, 0.26, HouseModels.WOOD_LIGHT)
		for i: int in 4:
			HouseModels._plate(m, f, 0.1 + i * 0.34, 0.3 + i * 0.34, UP + 1.51, UP + 1.68 + 0.06 * (i % 2), 0.05, 0.2, [HouseModels.PALE, PotteryModels.FIRED, HouseModels.STONES[3], PotteryModels.FIRED][i])
	elif wall == 1:
		for i: int in 5:
			# a rail with cups and a ladle over the beds
			HouseModels._plate(m, f, -1.9 + i * 0.4, -1.72 + i * 0.4, 1.72, 1.94, 0.0, 0.1, [PotteryModels.FIRED, HouseModels.PALE, HouseModels.QUILT[2], PotteryModels.FIRED, HouseModels.LINEN][i])
		HouseModels._plate(m, f, -2.1, 0.2, 1.94, 2.0, 0.0, 0.08, HouseModels.WOOD_LIGHT)
	for p: Vector2 in panes:
		HouseModels._plate(m, f, p.x - 0.47, p.x + 0.47, p.y - 0.07, p.y + 1.07, 0.0, 0.05, c)
		for a: float in [-0.39, 0.03]:
			for y: float in [0.0, 0.52]:
				HouseModels._flat(m, f, p.x + a, p.x + a + 0.36, p.y + y, p.y + y + 0.46, 0.06, Color("#a9c3d1", 0.0))
	for i: int in range(from, m.colors.size()):
		m.colors[i].a = BuildingModels.INSIDE


static func _inside(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	var a := RECT.position + Vector2(BuildingModels.WALL, BuildingModels.WALL)
	var b := RECT.end - Vector2(BuildingModels.WALL, BuildingModels.WALL)
	HouseModels._planks(m, a, b, y + 0.02)
	HouseModels._hearth(m, hearth(), b.x)
	_table(m, TABLE_DOWN, y)
	# below, at the back: chests, barrels and what the attic does not hold
	for i: int in 3:
		var x := -0.9 + i * 1.0
		m.box(Vector3(x, y, a.y + 0.08), Vector3(x + 0.8, 0.82, a.y + 0.65), HouseModels.WOOD if i % 2 else HouseModels.WOOD_LIGHT)
		m.box(Vector3(x - 0.02, 0.64, a.y + 0.06), Vector3(x + 0.82, 0.7, a.y + 0.67), HouseModels.IRON)
	WorkshopModels._barrel(m, Vector3(-2.6, y, a.y + 0.5), 0.3, 0.8)
	WorkshopModels._barrel(m, Vector3(-1.9, y, a.y + 0.45), 0.26, 0.7)
	for i: int in 5:
		m.box(Vector3(1.5, y + 0.02, 4.0 + i * 0.18), Vector3(2.4, y + 0.05, 4.18 + i * 0.18), HouseModels.QUILT[[2, 4, 1, 4, 2][i]])
	# the floor of the upper home, its railing, posts and the stairs
	m.box(Vector3(a.x, UP - 0.18, a.y), Vector3(b.x, UP - 0.01, EDGE), HouseModels.WOOD, true)
	HouseModels._planks(m, a, Vector2(b.x, EDGE), UP + 0.005)
	for x: float in [-1.2, 1.3, STAIRS_X - 0.14]:
		m.box(Vector3(x, y, EDGE - 0.14), Vector3(x + 0.12, UP - 0.18, EDGE - 0.02), HouseModels.TIMBER)
	m.box(Vector3(a.x, UP + 0.72, EDGE - 0.09), Vector3(STAIRS_X, UP + 0.8, EDGE - 0.02), HouseModels.WOOD_LIGHT, true)
	for i: int in 17:
		var x := lerpf(a.x, STAIRS_X - 0.06, i / 16.0)
		m.box(Vector3(x, UP, EDGE - 0.08), Vector3(x + 0.06, UP + 0.72, EDGE - 0.03), HouseModels.WOOD_LIGHT)
	var steps := 10
	for i: int in steps:
		var h := lerpf(UP, y, (i + 1.0) / (steps + 1.0))
		var z := EDGE + i * 0.24
		m.box(Vector3(STAIRS_X, h - 0.1, z), Vector3(b.x - 0.02, h, z + 0.28), HouseModels.WOOD_LIGHT, true)
	m.beam(Vector3(STAIRS_X, UP - 0.15, EDGE), Vector3(STAIRS_X, y + 0.05, EDGE + steps * 0.24), 0.1, HouseModels.WOOD)
	var high := MeshBuilder.new()
	HouseModels._hearth(high, hearth(), b.x)
	m.append(high, Transform3D(Basis.IDENTITY, Vector3(0, UP - y, 0)))
	_table(m, TABLE_UP, UP)
	# beds: above with their heads to the back, below to the left wall
	_beds(m, Transform3D(Basis.IDENTITY, Vector3(BEDS_UP_X, UP, a.y)), 0)
	_beds(m, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(a.x, y, BEDS_DOWN_Z + EACH * PITCH)), 2)


## A long table (along z) with a bench at each side.
static func _table(m: MeshBuilder, at: Vector2, y: float) -> void:
	m.box(Vector3(at.x - 0.34, y + 0.67, at.y - 0.8), Vector3(at.x + 0.34, y + 0.75, at.y + 0.8), HouseModels.PALE, true)
	for z: float in [-0.7, 0.58]:
		m.box(Vector3(at.x - 0.26, y, at.y + z), Vector3(at.x + 0.26, y + 0.67, at.y + z + 0.12), HouseModels.WOOD)
	for side: float in [-1.0, 1.0]:
		var x := at.x + side * 0.62
		m.box(Vector3(x - 0.14, y + 0.35, at.y - 0.8), Vector3(x + 0.14, y + 0.43, at.y + 0.8), HouseModels.WOOD_LIGHT, true)
		for z: float in [-0.7, 0.6]:
			m.box(Vector3(x - 0.11, y, at.y + z), Vector3(x + 0.11, y + 0.35, at.y + z + 0.1), HouseModels.WOOD)
	PotteryWork.jug(m, Vector3(at.x, y + 0.75, at.y - 0.1), 0.6, PotteryModels.FIRED)
	for z: float in [-0.5, 0.05, 0.55]:
		m.box(Vector3(at.x - 0.28, y + 0.75, at.y + z), Vector3(at.x - 0.08, y + 0.78, at.y + z + 0.18), HouseModels.LINEN)
		m.box(Vector3(at.x + 0.08, y + 0.75, at.y + z), Vector3(at.x + 0.28, y + 0.78, at.y + z + 0.18), HouseModels.LINEN)


## A wide bed and four others in a row along x, heads to z = 0.
static func _beds(m: MeshBuilder, at: Transform3D, quilt: int) -> void:
	var one := MeshBuilder.new()
	var length := BuildingModels.BED_LENGTH
	var w := PITCH * 0.5 - 0.05
	var i := 0
	while i < EACH:
		var wide := 2 if i == 0 else 1
		var x0 := PITCH * (i + 0.5) - w
		var x1 := PITCH * (i + wide - 0.5) + w
		one.box(Vector3(x0, 0, 0), Vector3(x1, 0.35, length), HouseModels.WOOD_LIGHT)
		one.box(Vector3(x0 - 0.02, 0, 0), Vector3(x1 + 0.02, 0.75, 0.07), HouseModels.WOOD)
		one.box(Vector3(x0 - 0.02, 0, length), Vector3(x1 + 0.02, 0.6, length + 0.07), HouseModels.WOOD)
		for k: int in wide:
			var mid := PITCH * (i + k + 0.5)
			one.box(Vector3(mid - w + 0.06, 0.35, 0.1), Vector3(mid + w - 0.06, 0.39, 0.5), HouseModels.LINEN)
		one.box(Vector3(x0 - 0.01, 0.3, 0.6), Vector3(x1 + 0.01, 0.54, length + 0.01), HouseModels.QUILT[(i + quilt) % 5])
		for cx: int in wide * 2:
			for cz: int in 4:
				one.level(Vector2(lerpf(x0, x1, cx / (wide * 2.0)), 0.6 + cz * 0.3), Vector2(lerpf(x0, x1, (cx + 1) / (wide * 2.0)), 0.9 + cz * 0.3), 0.544, HouseModels.QUILT[(i + quilt + cx * 2 + cz * 3) % 5])
		i += wide
	m.append(one, at)


# --- construction -------------------------------------------------------------------------------------------

static func _frame(m: MeshBuilder, which: int, rafters: bool) -> void:
	for wall: int in 4:
		var f := HouseModels.Face.new(RECT, wall)
		for y: float in [STOREY, TOP]:
			m.beam(f.at(-f.half, y - 0.08, -0.09), f.at(f.half, y - 0.08, -0.09), 0.17, HouseModels.WOOD)
		for t: float in [-1.0, -0.33, 0.33]:
			m.beam(f.at(t * (f.half - 0.09), STOREY, -0.09), f.at(t * (f.half - 0.09), TOP, -0.09), 0.17, HouseModels.WOOD_LIGHT)
		m.beam(f.at(-f.half + 0.1, STOREY, -0.09), f.at(-f.half * 0.35, TOP - 0.1, -0.09), 0.11, HouseModels.WOOD_LIGHT)
	if not rafters:
		return
	var across := not gabled(which)
	var half := (RECT.size.y if across else RECT.size.x) * 0.5
	var long := (RECT.size.x if across else RECT.size.y) * 0.5
	var one := MeshBuilder.new()
	for i: int in 5:
		var z := lerpf(-long + 0.1, long - 0.1, i / 4.0)
		for side: float in [-1.0, 1.0]:
			one.beam(Vector3(side * (half - 0.05), TOP, z), Vector3(0, TOP + half - 0.1, z), 0.13, HouseModels.WOOD_LIGHT)
		one.beam(Vector3(-half * 0.5, TOP + half * 0.45, z), Vector3(half * 0.5, TOP + half * 0.45, z), 0.11, HouseModels.WOOD)
	one.beam(Vector3(0, TOP + half - 0.14, -long), Vector3(0, TOP + half - 0.14, long), 0.14, HouseModels.WOOD)
	m.append(one, GranaryModels._roof_place(RECT, across))


## Only before the street, at the sides there may be houses.
static func _scaffold(m: MeshBuilder, top: float) -> void:
	var f := HouseModels.Face.new(RECT, 2)
	for t: float in [-0.97, -0.3, 0.3, 0.97]:
		m.beam(f.at(t * f.half, HouseModels.SLAB, 0.56), f.at(t * f.half, top + 0.4, 0.56), 0.08, HouseModels.WOOD)
	var y := 1.9
	while y < top + 0.2:
		HouseModels._plate(m, f, -f.half + 0.03, f.half - 0.03, y, y + 0.06, 0.3, 0.62, HouseModels.PALE)
		m.beam(f.at(-f.half + 0.05, y + 0.55, 0.56), f.at(f.half - 0.05, y + 0.55, 0.56), 0.05, HouseModels.WOOD_LIGHT)
		y += 1.7
	for u: float in [-0.75, -0.35]:
		m.beam(f.at(u, HouseModels.SLAB, 0.6), f.at(u, 2.3, 0.6), 0.06, HouseModels.WOOD_LIGHT)
	for i: int in 7:
		m.beam(f.at(-0.75, 0.35 + i * 0.28, 0.6), f.at(-0.35, 0.35 + i * 0.28, 0.6), 0.045, HouseModels.WOOD_LIGHT)
