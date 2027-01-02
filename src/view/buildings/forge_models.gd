class_name ForgeModels
extends RefCounted
## The forge after assets/concepts/buildings/mine_forge_v01.jpg, on an L: a house of fieldstone with a timbered gable under
## dark slate, a hearth with a tall chimney before it, a lean-to with a big pair of bellows on one side and an open smithy on
## the other, a sign shaped like a horseshoe, and a yard with an anvil and a post where horses are shod. What moves, burns
## and lies there is drawn by CitizensView (ForgeWork).

const FORGE := &"forge"
const PLOTS: Array[Rect2] = [Rect2(-3.5, -5.4, 7.9, 10.8), Rect2(-6.4, -5.4, 2.9, 7.8), Rect2(4.4, -1.4, 2.0, 6.8)]
const HOUSE := Rect2(-4.3, -5.2, 3.9, 5.0)
const BAY := Rect2(-0.4, -5.2, 4.7, 3.6)
const TOP := 2.5
const PITCH := 0.75
## The hearth before the gable: its block, the height of the fire and the chimney.
const HEARTH := Rect2(-3.7, -0.2, 1.6, 1.05)
const FIRE_Y := 0.82
const CHIMNEY := Rect2(-3.27, -0.2, 0.74, 0.66)
const CHIMNEY_TOP := 5.15
const SHED := Rect2(-6.2, -0.95, 1.9, 2.1)
const SHED_TOP := 2.15
const BELLOWS := Vector3(-5.15, 0.75, 0.32)
const ANVIL := Vector3(-1.55, 0.86, 2.0)
const BARREL := Vector3(-0.2, 0.1, 1.25)
## The grindstone (ForgeWork turns it); one sits on the stump behind it.
const WHEEL := Vector3(-2.35, 0.95, 4.35)
const TABLE := Rect2(0.7, -2.7, 2.0, 0.7)
const HIGH := 0.85
const BARS := Vector3(-5.35, 0, -3.3)
const TOOL_RACK := Vector3(5.75, 0, -0.55)
const BOXES := Vector3(5.6, 0, 4.2)
## Where a horse stands, and the post before it with somebody's hat.
const HORSE := Vector2(3.0, 1.75)
const POST := Vector3(4.85, 1.72, 1.75)
const RUBBLE: Array[Color] = [Color("#b9ad94", 0.0), Color("#a89d87", 0.0), Color("#c6baa0", 0.0), Color("#978f80", 0.0)]


static func has(def: BuildingDef) -> bool:
	return def.id == FORGE


static func look(s: WorkshopModels.Look, which: int) -> void:
	s.boards = false
	s.plaster = Color("#eadfc4", 0.0) if which == 0 else Color("#dccaa4", 0.0)
	s.timber = WorkshopModels.TIMBER
	s.roof = [Color("#454c57", 0.0), Color("#505865", 0.0), Color("#3c434d", 0.0), Color("#5a6270", 0.0)]
	s.shutter = Color("#7a3b2c", 0.0) if which == 0 else Color("#3f5a4a", 0.0)


static func chimney_top() -> Vector3:
	var c := CHIMNEY.get_center()
	return Vector3(c.x, CHIMNEY_TOP + 0.05, c.y)


static func finished(m: MeshBuilder, s: WorkshopModels.Look, b: Building, detail: bool) -> void:
	_ground(m, b, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_hearth(m, detail, 1.0)
	_shed(m, detail, 1.0)
	_yard(m, detail)
	_roofs(m, s, detail, 1.0)


static func parts(s: WorkshopModels.Look, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_hearth(base, true, 1.0)
	_shed(base, true, 1.0)
	_yard(base, true)
	_inside(base)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true, true)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_roofs(roof, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func site(m: MeshBuilder, s: WorkshopModels.Look, b: Building, progress: float) -> void:
	_ground(m, b, true)
	if progress < 0.12:
		for r: Rect2 in [HOUSE, BAY]:
			var plot := MeshBuilder.new()
			HouseModels._plot(plot, r)
			m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	_hearth(m, true, clampf((progress - 0.05) / 0.6, 0.15, 1.0))
	if progress >= 0.25 and progress < 0.8:
		GranaryModels._frame(m, HOUSE, TOP, progress >= 0.45, false)
		GranaryModels._frame(m, BAY, TOP, progress >= 0.45, true)
	for i: int in 4:
		if progress >= 0.5 + 0.06 * i:
			_walls(m, s, [3, 1, 0, 2][i], true, false)
	if progress >= 0.6:
		_shed(m, true, clampf((progress - 0.5) / 0.4, 0.2, 1.0))
	if progress >= 0.75:
		_roofs(m, s, true, clampf((progress - 0.65) / 0.33, 0.3, 0.85))


# --- pieces -------------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	for i: int in 3:
		AnnexModels.plot_ground(m, PLOTS[i], b, y, [-1, 0, 1][i], detail)
	if not detail:
		return
	var rng := HouseModels._dice(23, 5)
	for g: Rect2 in [Rect2(-6.3, -5.3, 1.9, 0.9), Rect2(-6.3, 1.7, 1.2, 0.6), Rect2(-3.4, 4.5, 2.4, 0.8), Rect2(4.9, 5.0, 1.4, 0.35), Rect2(5.9, 0.6, 0.45, 2.6)]:
		m.level(g.position, g.end, y + 0.006, WorkshopModels._tint(WorkshopModels.GRASS, rng.randf_range(0.9, 1.04)))
	# flagstones in the smithy, soot around the anvil and straw for the horses
	for i: int in 24:
		@warning_ignore("integer_division")
		var at := Vector2(BAY.position.x + 0.2 + 0.74 * (i % 6), BAY.position.y + 0.25 + 0.85 * (i / 6))
		m.level(at, at + Vector2(0.69, 0.79), y + 0.01 + 0.003 * (i % 3), WorkshopModels._tint(HouseModels.STONES[(i * 3 + 1) % 4], 1.03))
	for i: int in 16:
		var at := Vector2(rng.randf_range(-3.3, -0.1), rng.randf_range(0.9, 3.2))
		m.level(at, at + Vector2(rng.randf_range(0.15, 0.45), rng.randf_range(0.12, 0.35)), y + 0.009 + 0.001 * (i % 4), WorkshopModels._tint(IronModels.BLACK if i % 3 == 0 else HouseModels.EARTH, rng.randf_range(0.7, 0.9)))
	for i: int in 14:
		var at := Vector2(rng.randf_range(1.7, 4.3), rng.randf_range(0.9, 2.7))
		m.level(at, at + Vector2(rng.randf_range(0.1, 0.4), rng.randf_range(0.05, 0.14)), y + 0.012 + 0.001 * (i % 4), WorkshopModels._tint(WorkshopModels.HAY, rng.randf_range(0.8, 1.0)))


## Fieldstone with a timber frame at the corners and under the roof.
static func _stone_wall(m: MeshBuilder, s: WorkshopModels.Look, r: Rect2, side: int, detail: bool, inside: bool) -> HouseModels.Face:
	var f := HouseModels.Face.new(r, side)
	var y := BuildingModels.FLOOR_Y
	var a := f.at(-f.half, y, -BuildingModels.WALL)
	var b := f.at(f.half, TOP, 0.0)
	m.box(a.min(b), a.max(b), RUBBLE[1])
	if detail:
		var rng := HouseModels._dice(side + roundi(r.size.x * 3.0), 33)
		var high := 0
		var low := y
		while low < TOP - 0.2:
			var top := minf(low + 0.33, TOP - 0.15)
			var u := -f.half + 0.12
			while u < f.half - 0.13:
				var to := u + rng.randf_range(0.4, 0.85)
				if to > f.half - 0.4:
					to = f.half - 0.12
				HouseModels._flat(m, f, u, to, low, top, 0.012, WorkshopModels._tint((HouseModels.STONES if high < 2 else RUBBLE)[rng.randi() % 4], rng.randf_range(0.95, 1.05)))
				u = to
			low = top
			high += 1
	for u: float in [-f.half + 0.09, f.half - 0.09]:
		HouseModels._plate(m, f, u - 0.09, u + 0.09, y, TOP, -0.05, 0.05, s.timber)
	HouseModels._plate(m, f, -f.half, f.half, TOP - 0.18, TOP, -0.05, 0.07, s.timber)
	if inside:
		var from := m.colors.size()
		var g := f.inner()
		for u: float in [-g.half + 0.08, 0.0, g.half - 0.08]:
			HouseModels._plate(m, g, u - 0.07, u + 0.07, y, TOP, 0.0, 0.05, s.timber)
		WorkshopModels._mark(m, from)
	return f


static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	match side:
		0:
			_stone_wall(m, s, BAY, 0, detail, inside)
			# the part of the house that stands before the smithy
			_stone_wall(m, s, Rect2(HOUSE.position.x, BAY.end.y, HOUSE.size.x, HOUSE.end.y - BAY.end.y), 0, detail, false)
			_sign(m, detail)
		1:
			var f := _stone_wall(m, s, HOUSE, 1, detail, inside)
			HouseModels._window(m, f, -1.0, 1.15, 0.6, 0.65, s, false, detail)
		2:
			var f := _stone_wall(m, s, HOUSE, 2, detail, inside)
			# the door beside the hearth, under an arch of stones
			HouseModels._plate(m, f, 0.62, 1.5, y, 1.75, 0.0, 0.03, HouseModels.HOLE)
			HouseModels._plate(m, f, 0.78, 1.34, 1.75, 1.95, 0.0, 0.03, HouseModels.HOLE)
			HouseModels._plate(m, f, 0.66, 1.2, y, 1.72, 0.0, 0.05, WorkshopModels.LIGHT)
			for stone: Array in [[0.44, 0.62, 0.3, 0.9], [1.5, 1.68, 0.3, 0.9], [0.44, 0.62, 0.92, 1.6], [1.5, 1.68, 0.92, 1.6], [0.5, 0.78, 1.62, 1.98], [1.34, 1.62, 1.62, 1.98], [0.8, 1.32, 1.95, 2.18]] if detail else []:
				HouseModels._plate(m, f, stone[0], stone[1], stone[2], stone[3], 0.0, 0.09, HouseModels.STONES[1 if (stone[2] as float) < 1.0 else 3])
			# the open front of the smithy: posts, a beam and braces
			var z := BAY.end.y - 0.1
			for x: float in [1.9, BAY.end.x - 0.1]:
				m.box(Vector3(x - 0.14, y, z - 0.14), Vector3(x + 0.14, 0.42, z + 0.14), HouseModels.STONES[1])
				m.box(Vector3(x - 0.09, 0.42, z - 0.09), Vector3(x + 0.09, TOP - 0.18, z + 0.09), s.timber)
				if detail:
					for d: float in [-1.0, 1.0] if x < 3.0 else [-1.0]:
						m.beam(Vector3(x, TOP - 0.75, z), Vector3(x + d * 0.5, TOP - 0.18, z), 0.09, s.timber)
			m.box(Vector3(BAY.position.x, TOP - 0.2, z - 0.1), Vector3(BAY.end.x, TOP, z + 0.1), s.timber, true)
		3:
			HouseModels._window(m, _stone_wall(m, s, HOUSE, 3, detail, inside), 0.0, 1.15, 0.6, 0.65, s, false, detail)
			_stone_wall(m, s, BAY, 3, detail, inside)
			if detail:
				_on_the_wall(m)


## Tools, shoes and an unlucky first try on the back wall of the smithy.
static func _on_the_wall(m: MeshBuilder) -> void:
	var f := HouseModels.Face.new(BAY, 3).inner()
	WorkshopModels._tools(m, f, 1.0, 1.75)
	HouseModels._plate(m, f, -1.9, -0.25, 1.87, 1.95, 0.0, 0.08, WorkshopModels.LIGHT)
	for i: int in 5:
		var one := MeshBuilder.new()
		horseshoe(one, 0.13 if i != 3 else 0.2, WorkshopModels._tint(IronModels.BAR, 0.8 + 0.08 * (i % 3)))
		m.append(one, Transform3D(Basis(Vector3.BACK, PI if i == 3 else 0.0), f.at(-1.7 + i * 0.33, 1.72, 0.08)))


## A horseshoe in the plane x, y around 0, open below.
static func horseshoe(m: MeshBuilder, r: float, c: Color) -> void:
	const N := 7
	for i: int in N:
		var a := lerpf(-0.75, PI + 0.75, float(i) / N)
		var b := lerpf(-0.75, PI + 0.75, (i + 1.0) / N)
		m.beam(Vector3(cos(a), sin(a), 0) * r, Vector3(cos(b), sin(b), 0) * r, r * 0.36, c)


static func _sign(m: MeshBuilder, detail: bool) -> void:
	var at := Vector3(BAY.end.x, 2.3, BAY.end.y - 0.1)
	m.box(at + Vector3(0, -0.04, -0.04), at + Vector3(0.95, 0.04, 0.04), HouseModels.IRON, true)
	if not detail:
		return
	m.beam(at + Vector3(0, -0.4, 0), at + Vector3(0.4, 0, 0), 0.05, HouseModels.IRON)
	for x: float in [0.45, 0.75]:
		m.box(at + Vector3(x - 0.015, -0.25, -0.015), at + Vector3(x + 0.015, 0, 0.015), HouseModels.IRON)
	var one := MeshBuilder.new()
	horseshoe(one, 0.24, IronModels.BAR)
	m.append(one, Transform3D(Basis.IDENTITY, at + Vector3(0.6, -0.42, 0)))


## The hearth stone by stone, then its chimney.
static func _hearth(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var h := HEARTH
	var c := CHIMNEY
	var foot := minf(FIRE_Y, lerpf(y + 0.1, 3.0, up))
	m.box(Vector3(h.position.x, y, h.position.y), Vector3(h.end.x, foot, h.end.y), HouseModels.STONES[1])
	if detail:
		for side: int in 3:
			HouseModels._stones(m, HouseModels.Face.new(h, side), HouseModels.Face.new(h, side).half, y, foot, 0.012, 0.25, HouseModels._dice(side, 71))
	if up < 0.4:
		return
	# cheeks, a hood in steps, and the fire between them
	for x: float in [h.position.x, h.end.x - 0.28]:
		m.box(Vector3(x, FIRE_Y, h.position.y), Vector3(x + 0.28, 1.45, h.end.y - 0.06), HouseModels.STONES[3])
	m.box(Vector3(h.position.x + 0.28, FIRE_Y, h.position.y), Vector3(h.end.x - 0.28, 1.45, h.position.y + 0.3), HouseModels.HOLE)
	m.level(Vector2(h.position.x + 0.28, h.position.y + 0.3), Vector2(h.end.x - 0.28, h.end.y - 0.1), FIRE_Y + 0.02, IronModels.BLACK)
	var n := 4
	for i: int in n:
		var t := i / float(n)
		var a := h.position.lerp(c.position, t)
		var e := (h.end - Vector2(0, 0.06)).lerp(c.end, t)
		m.box(Vector3(a.x, 1.45 + 0.23 * i, a.y), Vector3(e.x, 1.68 + 0.23 * i, e.y), HouseModels.STONES[[0, 1, 3, 1][i]], i == 0)
	if up < 0.7:
		return
	var top := lerpf(2.5, CHIMNEY_TOP, clampf((up - 0.6) / 0.4, 0.0, 1.0))
	m.box(Vector3(c.position.x, 2.3, c.position.y), Vector3(c.end.x, top - 0.16, c.end.y), HouseModels.STONES[1])
	if detail:
		for side: int in 4:
			var f := HouseModels.Face.new(c, side)
			HouseModels._stones(m, f, f.half, 2.37, top - 0.16, 0.012, 0.3, HouseModels._dice(side, 73))
	m.box(Vector3(c.position.x - 0.08, top - 0.16, c.position.y - 0.08), Vector3(c.end.x + 0.08, top, c.end.y + 0.08), HouseModels.STONES[2], true)
	m.level(c.position + Vector2(0.14, 0.14), c.end - Vector2(0.14, 0.14), top + 0.004, HouseModels.HOLE)


## The lean-to over the bellows.
static func _shed(m: MeshBuilder, detail: bool, up: float) -> void:
	var y := BuildingModels.FLOOR_Y
	var r := SHED
	for z: float in [r.position.y + 0.08, r.end.y - 0.08]:
		m.box(Vector3(r.position.x + 0.02, y, z - 0.08), Vector3(r.position.x + 0.18, lerpf(y, SHED_TOP - 0.3, up), z + 0.08), WorkshopModels.WOOD)
	m.box(Vector3(r.end.x - 0.02, y, r.end.y - 0.16), Vector3(r.end.x + 0.14, lerpf(y, SHED_TOP + 0.05, up), r.end.y), WorkshopModels.WOOD)
	# the fixed half of the bellows on its legs, its nose in the hearth
	var w := BELLOWS
	m.box(w + Vector3(-0.75, -0.06, -0.62), w + Vector3(0.75, 0.04, 0.62), WorkshopModels.LIGHT, true)
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.45, 0.45]:
			m.box(Vector3(w.x + x - 0.07, y, w.z + z - 0.07), Vector3(w.x + x + 0.07, w.y - 0.05, w.z + z + 0.07), WorkshopModels.WOOD)
	m.beam(w + Vector3(0.7, 0.08, 0), Vector3(HEARTH.position.x + 0.05, FIRE_Y + 0.05, w.z), 0.17, HouseModels.IRON)
	if up < 0.95:
		return
	for z: float in [r.position.y + 0.08, r.end.y - 0.08]:
		m.beam(Vector3(r.position.x + 0.05, SHED_TOP - 0.3, z), Vector3(r.end.x + 0.1, SHED_TOP + 0.12, z), 0.11, WorkshopModels.LIGHT)
	var n := 8 if detail else 2
	for i: int in n:
		var a := lerpf(r.position.y - 0.12, r.end.y + 0.12, float(i) / n)
		var e := lerpf(r.position.y - 0.12, r.end.y + 0.12, (i + 1.0) / n)
		var c := WorkshopModels._tint(WorkshopModels.WOOD, 1.05 + 0.12 * (i % 3))
		for k: int in 3:
			var x := lerpf(r.position.x - 0.12, r.end.x, k / 3.0)
			var h := SHED_TOP - 0.24 + 0.15 * k
			m.box(Vector3(x, h, a + 0.01), Vector3(x + r.size.x / 3.0 + 0.1, h + 0.07, e - 0.01), c, true)


static func _yard(m: MeshBuilder, detail: bool) -> void:
	var y := BuildingModels.FLOOR_Y
	# the anvil on its block
	var a := ANVIL
	CoopWork._round(m, Vector3(a.x, y, a.z), 0.27, 0.4, WorkshopModels.LIGHT)
	m.box(Vector3(a.x - 0.2, 0.5, a.z - 0.13), Vector3(a.x + 0.2, 0.58, a.z + 0.13), HouseModels.IRON)
	m.box(Vector3(a.x - 0.1, 0.58, a.z - 0.08), Vector3(a.x + 0.1, 0.7, a.z + 0.08), HouseModels.IRON)
	m.box(Vector3(a.x - 0.25, 0.7, a.z - 0.11), Vector3(a.x + 0.25, a.y, a.z + 0.11), WorkshopModels._tint(HouseModels.IRON, 1.35), true)
	m.box(Vector3(a.x + 0.25, 0.75, a.z - 0.07), Vector3(a.x + 0.42, a.y - 0.01, a.z + 0.07), WorkshopModels._tint(HouseModels.IRON, 1.3), true)
	m.box(Vector3(a.x + 0.42, 0.79, a.z - 0.035), Vector3(a.x + 0.54, a.y - 0.02, a.z + 0.035), WorkshopModels._tint(HouseModels.IRON, 1.3), true)
	WorkshopModels._bench(m, Vector3(TABLE.position.x, y, TABLE.position.y), Vector3(TABLE.end.x, HIGH, TABLE.end.y))
	# the post and the rail where horses are tied
	m.box(Vector3(POST.x - 0.07, y, POST.z - 0.07), Vector3(POST.x + 0.07, POST.y, POST.z + 0.07), WorkshopModels.WOOD)
	m.box(Vector3(POST.x - 0.06, y, POST.z - 1.45), Vector3(POST.x + 0.06, 1.0, POST.z - 1.33), WorkshopModels.WOOD)
	m.box(Vector3(POST.x - 0.045, 0.85, POST.z - 1.4), Vector3(POST.x + 0.045, 0.95, POST.z), WorkshopModels.LIGHT, true)
	# the rack for tools, a sleeper under the bars
	var r := TOOL_RACK
	for x: float in [-0.5, 0.5]:
		m.box(Vector3(r.x + x - 0.06, y, r.z - 0.06), Vector3(r.x + x + 0.06, 1.0, r.z + 0.06), WorkshopModels.WOOD)
	for h: float in [0.42, 0.92]:
		m.box(Vector3(r.x - 0.56, h, r.z - 0.05), Vector3(r.x + 0.56, h + 0.08, r.z + 0.05), WorkshopModels.LIGHT, true)
	for s: float in [-0.5, 0.5]:
		m.box(Vector3(BARS.x - 0.9, y, BARS.z + s - 0.08), Vector3(BARS.x + 0.9, y + 0.14, BARS.z + s + 0.08), WorkshopModels.WOOD)
	if not detail:
		return
	for at: Vector3 in [BARREL, Vector3(4.1, y, -1.05)]:
		CoopWork._round(m, at, 0.31, 0.72, WorkshopModels.LIGHT)
		for h: float in [0.12, 0.52]:
			CoopWork._round(m, at + Vector3(0, h, 0), 0.325, 0.07, HouseModels.IRON)
		CoopWork._round(m, at + Vector3(0, 0.72, 0), 0.25, 0.004, WorkshopModels.WATER)
	# coal, a bucket for the horse, and hay for good behaviour
	WorkshopModels._heap(m, Vector3(-4.55, y, 1.85), 0.42, 0.4, IronModels.BLACK)
	WorkshopModels._basket(m, Vector3(4.5, y, 2.75), 0.24, WorkshopModels.HAY)
	WorkshopModels._stump(m, Vector3(0.4, y, 2.9), 0.24, 0.42)
	var w := WHEEL
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.25, 0.25]:
			m.box(Vector3(w.x + x - 0.05, y, w.z + z - 0.06), Vector3(w.x + x + 0.05, w.y - 0.03, w.z + z + 0.06), WorkshopModels.LIGHT)
		m.box(Vector3(w.x + x - 0.06, w.y - 0.11, w.z - 0.36), Vector3(w.x + x + 0.06, w.y - 0.01, w.z + 0.36), WorkshopModels.WOOD, true)
	WorkshopModels._stump(m, Vector3(w.x, y, w.z + SawWork.AT_STONE.y - SawmillModels.STONE.z), 0.24, SawWork.STUMP)


static func _inside(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	WorkshopModels._bench(m, Vector3(-4.0, y, -4.9), Vector3(-2.4, y + 0.75, -4.3))
	WorkshopModels._basket(m, Vector3(-3.5, y + 0.75, -4.6), 0.2, WorkshopModels.CRUST)
	WorkshopModels._barrel(m, Vector3(-1.0, y, -4.7), 0.28, 0.8)
	WorkshopModels._crate(m, Vector3(-3.7, y, -1.2), 0.6)
	WorkshopModels._stump(m, Vector3(-3.1, y, -3.8), 0.2, 0.42)


static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, detail: bool, share: float) -> void:
	const OUT := 0.26
	var one := MeshBuilder.new()
	HouseModels._slopes(one, s, HOUSE.size.x * 0.5 + OUT, TOP - OUT * PITCH + 0.06, HOUSE.size.y * 0.5 + 0.25, 0.0, PITCH, detail, share, HouseModels._dice(31, 5), 0.2)
	m.append(one, GranaryModels._roof_place(HOUSE, false))
	# the lower roof runs into the slope of the higher one
	var r := Rect2(HOUSE.get_center().x + 0.45, BAY.position.y, BAY.end.x - HOUSE.get_center().x - 0.45, BAY.size.y)
	var two := MeshBuilder.new()
	HouseModels._slopes(two, s, r.size.y * 0.5 + OUT, TOP - OUT * PITCH + 0.05, r.size.x * 0.5 + 0.12, 0.0, PITCH, detail, share, HouseModels._dice(32, 5), 0.2)
	m.append(two, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(r.get_center().x + 0.12, 0, r.get_center().y)))
	for g: Array in [[HOUSE, 2], [HOUSE, 3], [BAY, 0]]:
		_gable(m, s, g[0], g[1], detail)


## Plaster between timbers.
static func _gable(m: MeshBuilder, s: WorkshopModels.Look, r: Rect2, side: int, detail: bool) -> void:
	var f := HouseModels.Face.new(r, side)
	var n := 7 if detail else 3
	var high := f.half * PITCH
	for i: int in n:
		var wide := f.half * (1.0 - float(i) / n)
		HouseModels._plate(m, f, -wide, wide, TOP + high * i / n, TOP + high * (i + 1.0) / n, -0.12, 0.0, s.plaster)
	if not detail:
		return
	HouseModels._plate(m, f, -0.07, 0.07, TOP, TOP + high - 0.12, 0.0, 0.05, s.timber)
	for d: float in [-1.0, 1.0]:
		m.beam(f.at(d * f.half * 0.62, TOP, 0.02), f.at(0, TOP + high * 0.6, 0.02), 0.1, s.timber)
