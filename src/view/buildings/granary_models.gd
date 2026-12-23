class_name GranaryModels
extends RefCounted
## The granary after assets/concepts/buildings/granary_v01.jpg: the first building that is not a rectangle. A long main
## wing with a loft along the back, a lower wing coming forward at the left, a grain tower in the corner between them and
## a strip of yard; the free corner at the front right (BuildingDef.gaps) belongs to whoever builds there.
## Grain, sacks, vegetables and the cats are drawn by CitizensView, as much as there really is (GranaryWork).

const GRANARY := &"granary"
## The walls of both wings (the lower one is open towards the main one) and the parts of the plot they stand on.
const MAIN := Rect2(-4.7, -4.7, 9.4, 4.5)
const WING := Rect2(-4.7, -0.2, 3.5, 4.9)
const PLOT_BACK := Rect2(-4.95, -4.95, 9.9, 5.9)
const PLOT_WING := Rect2(-4.95, 0.95, 4.9, 4.0)
const MAIN_TOP := 3.75
const WING_TOP := 2.6
const TOWER := Vector3(-1.3, 0.0, -0.1)
const TOWER_R := 1.25
const TOWER_TOP := 5.7
const TOWER_ROOF := 2.3
const BASE := WorkshopModels.BASE
const DOOR := 2.55
## The hatch over the door, its beam, and where the rope hangs.
const HATCH_LOW := 3.0
const HATCH_HIGH := 4.2
const BEAM_Y := 4.6
const ROPE_Z := 0.72
## The loft under the hatch.
const LOFT := 2.72
const LOFT_AREA := Rect2(1.2, -2.5, 3.3, 2.12)
## Bins along the back wall: middle of each, half its size and height; and two boxes in the yard.
const BINS: Array[Vector3] = [Vector3(-3.8, 0.25, -3.85), Vector3(-2.45, 0.25, -3.85), Vector3(-1.1, 0.25, -3.85), Vector3(0.25, 0.25, -3.85)]
const BIN := Vector3(0.6, 0.85, 0.6)
const BOXES: Array[Vector3] = [Vector3(-0.62, 0.25, 1.95), Vector3(-0.62, 0.25, 4.3)]
const BOX := Vector3(0.46, 0.5, 0.46)
const GREEN_PAINT := Color("#58843f", 0.0)
const SHELF_X := -4.2


static func has(def: BuildingDef) -> bool:
	return def.id == GRANARY


static func look(s: WorkshopModels.Look, which: int) -> void:
	var red := LeatherModels._shingles([Color("#a8482f"), Color("#b55639"), Color("#983d29"), Color("#bf6243")])
	var straw := LeatherModels._shingles([Color("#d9b25a"), Color("#e0be6c"), Color("#cca34b"), Color("#e6cc7a")])
	s.roof = red if which == 0 else straw
	s.thatch = which > 0
	s.plaster = [Color("#e0b45c", 0.0), Color("#efe6d3", 0.0), Color("#7a5c44", 0.0)][which]
	s.boards = which == 2
	s.paint = Color("#86664b", 0.0)
	s.shutter = GREEN_PAINT if which == 2 else WorkshopModels.WOOD


static func finished(m: MeshBuilder, s: WorkshopModels.Look, which: int, b: Building, detail: bool) -> void:
	ground(m, b, detail)
	_bases(m, s, detail)
	for side: int in 4:
		_walls(m, s, side, detail, false)
	_roofs(m, s, which, detail, 1.0)
	if detail:
		_yard(m)
	_steps(m)


## "base", "walls" and "roof" for BuildingModels.parts().
static func parts(s: WorkshopModels.Look, which: int, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	ground(base, b, true)
	_bases(base, s, true)
	_yard(base)
	_steps(base)
	var from := base.colors.size()
	_inside(base)
	WorkshopModels._mark(base, from)
	var walls: Array[ArrayMesh] = []
	for side: int in 4:
		var m := MeshBuilder.new()
		_walls(m, s, side, true, true)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_roofs(roof, s, which, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func site(m: MeshBuilder, s: WorkshopModels.Look, which: int, b: Building, progress: float) -> void:
	ground(m, b, true)
	if progress < 0.15:
		for r: Rect2 in [MAIN, WING]:
			var plot := MeshBuilder.new()
			HouseModels._plot(plot, r)
			m.append(plot, Transform3D(Basis.IDENTITY, Vector3(0, BuildingModels.FLOOR_Y - HouseModels.SLAB, 0)))
		return
	_bases(m, s, true)
	if progress >= 0.3 and progress < 0.85:
		_frame(m, MAIN, MAIN_TOP, progress >= 0.45, true)
		_frame(m, WING, WING_TOP, progress >= 0.45, false)
	if progress >= 0.5:
		_tower(m, s, -1, true, clampf((progress - 0.4) / 0.4, 0.2, 1.0))
	if progress >= 0.58:
		for side: int in [3, 1, 0, 2]:
			if progress >= 0.58 + 0.04 * [3, 1, 0, 2].find(side):
				_walls(m, s, side, true, false, false)
	if progress >= 0.78:
		_roofs(m, s, which, true, clampf((progress - 0.68) / 0.3, 0.3, 0.8))


# --- ground ------------------------------------------------------------------------------------------------

static func ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	var y := BuildingModels.FLOOR_Y
	for r: Rect2 in [PLOT_BACK, PLOT_WING]:
		if not detail:
			m.box(Vector3(r.position.x, drop, r.position.y), Vector3(r.end.x, y - 0.02, r.end.y), HouseModels.STONES[0])
		m.quad(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y),
			Vector3.UP, HouseModels.EARTH)
	if not detail:
		return
	var rng := HouseModels._dice(110, 1)
	# every outer side of the L
	var front := Rect2(PLOT_WING.end.x, PLOT_BACK.position.y, PLOT_BACK.end.x - PLOT_WING.end.x, PLOT_BACK.size.y)
	for edge: Array in [[PLOT_BACK, 0], [PLOT_BACK, 1], [front, 2], [PLOT_BACK, 3], [PLOT_WING, 0], [PLOT_WING, 1], [PLOT_WING, 2]]:
		var f := HouseModels.Face.new(edge[0], edge[1])
		HouseModels._stones(m, f, f.half, drop, y, 0.0, 0.3, rng)
		for i: int in roundi(f.half * 2.0):
			if rng.randf() < 0.55 and not (edge[1] == 2 and edge[0] == front):
				var u := lerpf(-f.half, f.half - 0.3, rng.randf())
				HouseModels._plate(m, f, u, u + rng.randf_range(0.15, 0.4), y, y + rng.randf_range(0.03, 0.13), -rng.randf_range(0.1, 0.22), 0.0,
					WorkshopModels._tint(WorkshopModels.GRASS, rng.randf_range(0.85, 1.05)))
	# flagstones along the front
	for part: Rect2 in [Rect2(-0.05, -0.1, 4.95, 1.0), Rect2(-1.1, 1.1, 1.0, 3.8)]:
		for z: int in ceili(part.size.y / 0.5):
			var x := part.position.x + 0.25 * (z % 2)
			while x < part.end.x - 0.2:
				var w := minf(rng.randf_range(0.4, 0.75), part.end.x - x)
				var at := Vector2(x + 0.03, part.position.y + z * 0.5 + 0.03)
				if rng.randf() < 0.85:
					m.box(Vector3(at.x, y - 0.01, at.y), Vector3(x + w - 0.03, y + 0.018, minf(at.y + 0.44, part.end.y)), WorkshopModels._tint(HouseModels.STONES[rng.randi() % 4], rng.randf_range(1.0, 1.12)))
				x += w


static func _bases(m: MeshBuilder, s: WorkshopModels.Look, detail: bool) -> void:
	var rng := HouseModels._dice(s.size, 2)
	var front := Rect2(WING.end.x, MAIN.position.y, MAIN.end.x - WING.end.x, MAIN.size.y)
	for edge: Array in [[MAIN, 0], [MAIN, 1], [front, 2], [MAIN, 3], [WING, 0], [WING, 1], [WING, 2]]:
		var f := HouseModels.Face.new(edge[0], edge[1])
		if detail:
			HouseModels._stones(m, f, f.half + 0.07, HouseModels.SLAB, BASE, 0.07, 0.18, rng)
			HouseModels._plate(m, f, -f.half - 0.07, f.half + 0.07, BASE - 0.02, BASE, -BuildingModels.WALL, 0.07, HouseModels.STONES[3])
			HouseModels._flat(m, f.inner(), -f.half, f.half, HouseModels.SLAB, BASE, 0.0, HouseModels.STONES[1])
		else:
			HouseModels._plate(m, f, -f.half - 0.07, f.half + 0.07, HouseModels.SLAB, BASE, -0.1, 0.07, HouseModels.STONES[1])
	for i: int in 8:
		var f := WorkshopModels.Slant.new(i, TOWER_R + 0.08, TOWER_R + 0.08, 0.0, 1.0)
		if detail:
			HouseModels._stones(m, _shifted(f), f.half, HouseModels.SLAB, BASE + 0.1, 0.0, 0.2, rng)
		else:
			HouseModels._flat(m, _shifted(f), -f.half, f.half, HouseModels.SLAB, BASE + 0.1, 0.0, HouseModels.STONES[1])


## A side of the tower as a plain wall at its place.
static func _shifted(f: WorkshopModels.Slant) -> HouseModels.Face:
	var out := HouseModels.Face.new(Rect2(0, 0, 1, 1), 0)
	out.n = f.n
	out.u = f.u
	out.half = f.half
	out.origin = TOWER + f.n * f.low
	return out


static func _steps(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	m.box(Vector3(DOOR - 1.05, y, -0.2), Vector3(DOOR + 1.05, y + 0.1, 0.32), WorkshopModels.LIGHT)
	m.box(Vector3(DOOR - 0.95, y + 0.1, -0.2), Vector3(DOOR + 0.95, y + 0.2, 0.08), WorkshopModels.PALE)


# --- walls -------------------------------------------------------------------------------------------------

## The walls that face one way (0 right, 1 left, 2 front, 3 back), with their part of the tower.
static func _walls(m: MeshBuilder, s: WorkshopModels.Look, side: int, detail: bool, inside: bool, tower := true) -> void:
	match side:
		0:
			var f := _wall(m, s, MAIN, 0, BASE, MAIN_TOP, detail, inside)
			_vent(m, f, 0.0, 1.25, s, detail)
			_wall(m, s, WING, 0, BASE, WING_TOP, detail, inside)
			_vent(m, HouseModels.Face.new(WING, 0), -1.0, 1.15, s, detail)
		1:
			_vent(m, _wall(m, s, MAIN, 1, BASE, MAIN_TOP, detail, inside), 0.3, 1.25, s, detail)
			_vent(m, _wall(m, s, WING, 1, BASE, WING_TOP, detail, inside), 0.0, 1.15, s, detail)
		2:
			var front := Rect2(WING.end.x, MAIN.position.y, MAIN.end.x - WING.end.x, MAIN.size.y)
			var f := _wall(m, s, front, 2, BASE, MAIN_TOP, detail, inside)
			_gate(m, f, DOOR - front.get_center().x, s, detail)
			# over the way into the lower wing
			var over := Rect2(MAIN.position.x, MAIN.position.y, WING.size.x, MAIN.size.y)
			_wall(m, s, over, 2, WING_TOP - 0.3, MAIN_TOP, detail, inside)
			_vent(m, _wall(m, s, WING, 2, BASE, WING_TOP, detail, inside), 0.0, 1.15, s, detail)
		3:
			var f := _wall(m, s, MAIN, 3, BASE, MAIN_TOP, detail, inside)
			for u: float in [-3.1, 3.1]:
				_vent(m, f, u, 1.25, s, detail)
	if tower:
		_tower(m, s, side, detail, 1.0)


static func _wall(m: MeshBuilder, s: WorkshopModels.Look, r: Rect2, side: int, y0: float, y1: float, detail: bool, inside: bool) -> HouseModels.Face:
	var f := HouseModels.Face.new(r, side)
	var a := f.at(-f.half, y0 if y0 > BASE else BuildingModels.FLOOR_Y, -BuildingModels.WALL)
	var b := f.at(f.half, y1, 0.0)
	m.box(a.min(b), a.max(b), s.plaster, y0 > BASE)
	if s.boards:
		WorkshopModels._boards(m, f, y0, y1, detail, s.paint, s.timber)
	else:
		HouseModels._timber(m, s, f, y0, y1, side, detail)
	if y1 > 3.0 and y0 <= BASE:
		HouseModels._plate(m, f, -f.half, f.half, 2.42, 2.57, 0.0, 0.055 if not s.boards else 0.1, s.timber)
		if detail and not s.boards:
			for i: int in roundi(f.half * 1.3):
				var u := lerpf(-f.half, f.half, (i + 0.5) / roundi(f.half * 1.3))
				HouseModels._plate(m, f, u - 0.06, u + 0.06, 2.57, y1 - 0.18, 0.0, 0.035, s.timber)
	if inside:
		var from := m.colors.size()
		var g := f.inner()
		for u: float in [-g.half + 0.08, -g.half * 0.33, g.half * 0.33, g.half - 0.08]:
			HouseModels._plate(m, g, u - 0.08, u + 0.08, y0, y1, 0.0, 0.05, s.timber)
		HouseModels._plate(m, g, -g.half, g.half, y1 - 0.15, y1, 0.0, 0.07, s.timber)
		WorkshopModels._mark(m, from)
	return f


## An opening with slats, so that air comes in and no gulls; in the wooden one a window with shutters.
static func _vent(m: MeshBuilder, f: HouseModels.Face, u: float, y: float, s: WorkshopModels.Look, detail: bool) -> void:
	if s.boards:
		HouseModels._window(m, f, u, y, 0.8, 0.8, s, false, detail)
		return
	var w := 0.48
	var h := 0.78
	HouseModels._flat(m, f, u - w, u + w, y, y + h, 0.05, HouseModels.HOLE)
	if detail:
		for i: int in 5:
			HouseModels._plate(m, f, u - w, u + w, y + 0.04 + i * 0.15, y + 0.12 + i * 0.15, 0.03, 0.09, WorkshopModels._tint(WorkshopModels.WOOD, 1.0 + 0.1 * (i % 2)))
	for side: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, u + side * (w + 0.05) - 0.06, u + side * (w + 0.05) + 0.06, y - 0.08, y + h + 0.08, 0.0, 0.11, s.timber)
	for at: float in [y - 0.09, y + h]:
		HouseModels._plate(m, f, u - w - 0.13, u + w + 0.13, at, at + 0.1, 0.0, 0.13, s.timber)


static func _gate(m: MeshBuilder, f: HouseModels.Face, u: float, s: WorkshopModels.Look, detail: bool) -> void:
	var low := BuildingModels.FLOOR_Y + 0.2
	var high := 2.4
	var paint := s.shutter if s.boards else WorkshopModels.WOOD
	HouseModels._plate(m, f, u - 0.8, u + 0.8, low, high, 0.0, 0.1, paint)
	if not detail:
		return
	for side: float in [-1.0, 1.0]:
		HouseModels._plate(m, f, u + side * 0.87 - 0.08, u + side * 0.87 + 0.08, low - 0.2, high, 0.0, 0.16, s.timber)
		for bar: float in [0.3, 1.45]:
			HouseModels._plate(m, f, minf(u + side * 0.18, u + side * 0.76), maxf(u + side * 0.18, u + side * 0.76), low + bar, low + bar + 0.08, 0.1, 0.13, HouseModels.IRON)
		HouseModels._plate(m, f, u + side * 0.1 - 0.03, u + side * 0.1 + 0.03, 1.25, 1.45, 0.1, 0.16, HouseModels.IRON)
		for i: int in 2:
			var at := u + side * (0.27 + i * 0.27)
			HouseModels._plate(m, f, at - 0.012, at + 0.012, low, high, 0.1, 0.107, WorkshopModels._tint(paint, 0.62))
	HouseModels._plate(m, f, u - 0.02, u + 0.02, low, high, 0.1, 0.11, HouseModels.HOLE)
	HouseModels._plate(m, f, u - 1.05, u + 1.05, high, high + 0.17, 0.0, 0.19, s.timber)


## The sides of the tower that go with the walls of one direction (-1 = all), up to a share of its height.
static func _tower(m: MeshBuilder, s: WorkshopModels.Look, direction: int, detail: bool, share: float) -> void:
	var top := lerpf(BASE, TOWER_TOP, share)
	for i: int in 8:
		if direction >= 0 and WorkshopModels.MILL_SIDES[i] != direction:
			continue
		var f := _shifted(WorkshopModels.Slant.new(i, TOWER_R, TOWER_R, 0.0, 1.0))
		HouseModels._flat(m, f, -f.half, f.half, BuildingModels.FLOOR_Y, top, 0.0, s.plaster)
		var g := _shifted(WorkshopModels.Slant.new(i, TOWER_R - 0.12, TOWER_R - 0.12, 0.0, 1.0))
		g.n = -g.n
		HouseModels._flat(m, g, -g.half, g.half, BuildingModels.FLOOR_Y, top, 0.0, Color(WorkshopModels.PALE, BuildingModels.INSIDE))
		m.quad(f.at(-f.half, top, 0.0), f.at(f.half, top, 0.0), g.at(g.half, top, 0.0), g.at(-g.half, top, 0.0), Vector3.UP, s.timber)
		if s.boards:
			for k: int in 3 if detail else 2:
				var n := 3 if detail else 2
				HouseModels._plate(m, f, lerpf(-f.half, f.half, float(k) / n) + 0.01, lerpf(-f.half, f.half, (k + 1.0) / n) - 0.01, BASE, top, 0.0, 0.04, WorkshopModels._tint(s.paint, [0.92, 1.05, 0.97, 1.1][k]))
		HouseModels._plate(m, f, -f.half - 0.03, -f.half + 0.09, BASE, top, 0.0, 0.07, s.timber)
		HouseModels._plate(m, f, f.half - 0.09, f.half + 0.03, BASE, top, 0.0, 0.07, s.timber)
		for y: float in [2.42, 3.95, TOWER_TOP - 0.17]:
			if y + 0.15 <= top:
				HouseModels._plate(m, f, -f.half, f.half, y, y + 0.15, 0.0, 0.06, s.timber)
		# small windows where the tower can be seen, one above the other
		if i in [0, 1, 2, 3]:
			for y: float in [1.3, 4.5]:
				if y + 0.7 < top and (y > 3.0 or i in [1, 2]):
					HouseModels._flat(m, f, -0.15, 0.15, y, y + 0.55, 0.045, HouseModels.PANE)
					if detail:
						for side: float in [-0.19, 0.19]:
							HouseModels._plate(m, f, side - 0.045, side + 0.045, y - 0.05, y + 0.6, 0.0, 0.08, s.timber)
						for at: float in [y - 0.08, y + 0.55]:
							HouseModels._plate(m, f, -0.25, 0.25, at, at + 0.08, 0.0, 0.1, s.timber)


static func _frame(m: MeshBuilder, r: Rect2, top: float, rafters: bool, across: bool) -> void:
	for wall: int in 4:
		var f := HouseModels.Face.new(r, wall)
		m.beam(f.at(-f.half, top - 0.1, -0.09), f.at(f.half, top - 0.1, -0.09), 0.17, WorkshopModels.WOOD)
		for t: float in [-1.0, -0.33, 0.33]:
			m.beam(f.at(t * (f.half - 0.09), BASE - 0.05, -0.09), f.at(t * (f.half - 0.09), top - 0.1, -0.09), 0.17, WorkshopModels.LIGHT)
		m.beam(f.at(-f.half + 0.1, BASE, -0.09), f.at(-f.half * 0.35, top - 0.2, -0.09), 0.11, WorkshopModels.LIGHT)
	if not rafters:
		return
	var one := MeshBuilder.new()
	var half := (r.size.y if across else r.size.x) * 0.5
	var long := (r.size.x if across else r.size.y) * 0.5
	for i: int in 6:
		var z := lerpf(-long + 0.1, long - 0.1, i / 5.0)
		for side: float in [-1.0, 1.0]:
			one.beam(Vector3(side * (half + 0.15), top - 0.2, z), Vector3(0, top + half - 0.05, z), 0.13, WorkshopModels.LIGHT)
	one.beam(Vector3(0, top + half - 0.1, -long), Vector3(0, top + half - 0.1, long), 0.14, WorkshopModels.WOOD)
	m.append(one, _roof_place(r, across))


# --- roofs -------------------------------------------------------------------------------------------------

static func _roof_place(r: Rect2, across: bool) -> Transform3D:
	var c := r.get_center()
	return Transform3D(Basis(Vector3.UP, PI * 0.5) if across else Basis.IDENTITY, Vector3(c.x, 0, c.y))


static func _roofs(m: MeshBuilder, s: WorkshopModels.Look, which: int, detail: bool, share: float) -> void:
	var eaves := HouseModels.EAVES - (0.09 if s.thatch else 0.0)  # straw stands out unevenly
	var one := MeshBuilder.new()
	var half := MAIN.size.y * 0.5
	HouseModels._slopes(one, s, half + eaves, MAIN_TOP - eaves + 0.08, MAIN.size.x * 0.5 + 0.3, 0.0, 1.0, detail, share, HouseModels._dice(11, 5), 0.29 if s.thatch else 0.26)
	_ropes(one, s, half, MAIN_TOP + half + 0.08, MAIN.size.x * 0.5 + 0.1, 0.0, 5, detail and share >= 1.0)
	m.append(one, _roof_place(MAIN, true))
	# the lower roof runs into the slope of the higher one
	var low := MeshBuilder.new()
	var w := WING.size.x * 0.5
	var ridge := WING_TOP + w + 0.08
	var back := MAIN.get_center().y + (MAIN_TOP + half + 0.08 - ridge) - 0.1
	var front := WING.end.y + 0.3
	HouseModels._slopes(low, s, w + eaves, WING_TOP - eaves + 0.08, (front - back) * 0.5, 0.0, 1.0, detail, share, HouseModels._dice(12, 5), 0.29 if s.thatch else 0.26)
	_ropes(low, s, w, ridge, (front - back) * 0.5 - 0.2, 0.0, 3, detail and share >= 1.0)
	m.append(low, Transform3D(Basis.IDENTITY, Vector3(WING.get_center().x, 0, (front + back) * 0.5)))
	for wall: int in 2:
		HouseModels._gable(m, s, HouseModels.Face.new(MAIN, wall), MAIN_TOP, detail, false)
	HouseModels._gable(m, s, HouseModels.Face.new(WING, 2), WING_TOP, detail, false)
	_side_hatch(m, HouseModels.Face.new(MAIN, 0), s, detail)
	if share < 1.0:
		return
	_dormer(m, s, detail)
	var hood := WorkshopModels.Look.new()
	look(hood, 0 if which == 1 else which)
	_tower_roof(m, hood, detail)


## Sticks that hold the straw at the ridge.
static func _ropes(m: MeshBuilder, s: WorkshopModels.Look, _half: float, ridge: float, long: float, x: float, n: int, shown: bool) -> void:
	if not s.thatch or not shown:
		return
	for i: int in n:
		var z := lerpf(-long, long, i / (n - 1.0))
		for side: float in [-1.0, 1.0]:
			m.beam(Vector3(x + side * 0.55, ridge - 0.4, z), Vector3(x - side * 0.2, ridge + 0.36, z), 0.085, WorkshopModels.WOOD)


static func _side_hatch(m: MeshBuilder, f: HouseModels.Face, s: WorkshopModels.Look, detail: bool) -> void:
	HouseModels._flat(m, f, -0.45, 0.45, 3.3, 4.4, 0.06, HouseModels.HOLE)
	for side: float in [-0.5, 0.5]:
		HouseModels._plate(m, f, side - 0.07, side + 0.07, 3.2, 4.5, 0.0, 0.12, s.timber)
	HouseModels._plate(m, f, -0.62, 0.62, 4.4, 4.53, 0.0, 0.14, s.timber)
	HouseModels._plate(m, f, -0.75, 0.75, 3.12, 3.24, 0.0, 0.38, WorkshopModels.LIGHT)
	if detail:
		for u: float in [-0.6, 0.6]:
			m.beam(f.at(u, 2.72, 0.02), f.at(u, 3.12, 0.32), 0.08, s.timber)
		for p: Vector2 in [Vector2(-0.24, 3.24), Vector2(0.26, 3.24)]:
			WorkshopModels._sack(m, f.at(p.x, p.y, 0.17), 0.21, 0.44)
		WorkshopModels._sack(m, f.at(0.02, 3.66, 0.17), 0.2, 0.36)


## The little roof over the hatch, with the beam and the pulley.
static func _dormer(m: MeshBuilder, s: WorkshopModels.Look, detail: bool) -> void:
	var z := MAIN.end.y + 0.02
	var half := 0.72
	var top := 4.42
	var f := HouseModels.Face.new(Rect2(DOOR - half, z - 1.0, half * 2.0, 1.0), 2)
	for side: float in [-1.0, 1.0]:
		var a := Vector3(DOOR + side * half - 0.09, MAIN_TOP - 0.5, z - 1.4)
		m.box(a, Vector3(a.x + 0.18, top, z), s.plaster)
		HouseModels._plate(m, f, side * 0.58 - 0.13, side * 0.58 + 0.13, HATCH_LOW - 0.1, top, 0.0, 0.07, s.timber)
	HouseModels._flat(m, f, -0.46, 0.46, HATCH_LOW, HATCH_HIGH, 0.07, HouseModels.HOLE)
	HouseModels._plate(m, f, -half, half, HATCH_HIGH, top, 0.0, 0.05, s.plaster)
	HouseModels._plate(m, f, -0.6, 0.6, HATCH_LOW - 0.12, HATCH_LOW, 0.0, 0.22, s.timber)
	m.quad(f.at(-half, top, 0.03), f.at(half, top, 0.03), f.at(0, top + half, 0.03), f.at(0, top + half, 0.03), f.n, HouseModels._shade(s.plaster, 0.88))
	var one := MeshBuilder.new()
	HouseModels._slopes(one, s, half + 0.24, top - 0.16, 1.05, 0.0, 1.0, detail, 1.0, HouseModels._dice(13, 5))
	m.append(one, Transform3D(Basis.IDENTITY, Vector3(DOOR, 0, z - 0.72)))
	m.beam(Vector3(DOOR, BEAM_Y, z - 0.6), Vector3(DOOR, BEAM_Y, ROPE_Z + 0.2), 0.16, s.timber)
	if detail:
		m.beam(Vector3(DOOR, 4.2, z), Vector3(DOOR, BEAM_Y, z + 0.5), 0.09, s.timber)
		m.box(Vector3(DOOR - 0.05, BEAM_Y - 0.32, ROPE_Z - 0.11), Vector3(DOOR + 0.05, BEAM_Y - 0.08, ROPE_Z + 0.11), HouseModels.IRON, true)


static func _tower_roof(m: MeshBuilder, s: WorkshopModels.Look, detail: bool) -> void:
	var rows := 12 if detail else 5
	var step := TOWER_ROOF / rows
	var rng := HouseModels._dice(31, 6)
	var y0 := TOWER_TOP - 0.12
	for i: int in rows:
		var away := lerpf(TOWER_R + 0.42, 0.14, float(i) / rows)
		var next := maxf(lerpf(TOWER_R + 0.42, 0.14, (i + 1.0) / rows) - 0.1, 0.0)
		var y := y0 + i * step
		for side: int in 8:
			var f := WorkshopModels.Slant.new(side, away, away, 0.0, 1.0)
			var back := WorkshopModels.Slant.new(side, next, next, 0.0, 1.0)
			var tiles := maxi(1, roundi(f.half * 2.0 / 0.5)) if detail else 1
			for k: int in tiles:
				var a := lerpf(-1.0, 1.0, float(k) / tiles)
				var b := lerpf(-1.0, 1.0, (k + 1.0) / tiles)
				var c := s.roof[rng.randi() % s.roof.size()] if detail else s.roof[i % 2]
				m.quad(TOWER + f.corner(a, y), TOWER + f.corner(b, y), TOWER + f.corner(b, y + step), TOWER + f.corner(a, y + step), f.n, HouseModels._shade(c, 0.86))
				m.quad(TOWER + back.corner(a, y + step), TOWER + back.corner(b, y + step), TOWER + f.corner(b, y + step), TOWER + f.corner(a, y + step), Vector3.UP, c)
			if i == 0:
				m.quad(TOWER + Vector3(0, y, 0), TOWER + f.corner(-1.0, y), TOWER + f.corner(1.0, y), TOWER + Vector3(0, y, 0), Vector3.DOWN, HouseModels._shade(s.roof[2], 0.6))
	var peak := y0 + TOWER_ROOF
	m.box(TOWER + Vector3(-0.17, peak - 0.1, -0.17), TOWER + Vector3(0.17, peak + 0.1, 0.17), s.roof[2])
	# a weathercock, but a cat
	m.beam(TOWER + Vector3(0, peak, 0), TOWER + Vector3(0, peak + 0.6, 0), 0.05, HouseModels.IRON)
	if detail:
		var c := TOWER + Vector3(0, peak + 0.6, 0)
		for part: Array in [[-0.28, 0.2, 0.08, 0.24], [0.14, 0.34, 0.2, 0.4], [0.15, 0.2, 0.4, 0.47], [0.28, 0.33, 0.4, 0.47], [-0.25, -0.19, 0.0, 0.1], [0.1, 0.16, 0.0, 0.1],
				[-0.36, -0.28, 0.18, 0.44], [-0.44, -0.33, 0.4, 0.46]]:
			m.box(c + Vector3(part[0], part[2], -0.02), c + Vector3(part[1], part[3], 0.02), HouseModels.IRON, true)


# --- yard and inside ---------------------------------------------------------------------------------------

static func bin(m: MeshBuilder, at: Vector3, half: Vector3) -> void:
	var c := WorkshopModels.LIGHT
	for wall: int in 4:
		var f := HouseModels.Face.new(Rect2(at.x - half.x, at.z - half.z, half.x * 2.0, half.z * 2.0), wall)
		var n := maxi(roundi(half.y / 0.22), 2)
		for i: int in n:
			HouseModels._plate(m, f, -f.half, f.half, at.y + half.y * i / n + 0.008, at.y + half.y * (i + 1.0) / n - 0.008, -0.05, 0.0, WorkshopModels._tint(c, [0.94, 1.05, 0.88, 1.0][(i + wall) % 4]))
		HouseModels._flat(m, f.inner(), -f.half, f.half, at.y, at.y + half.y, 0.13, WorkshopModels._tint(c, 0.7))
		for u: float in [-f.half, f.half - 0.1]:
			HouseModels._plate(m, f, u, u + 0.1, at.y, at.y + half.y + 0.05, -0.06, 0.03, WorkshopModels.WOOD)
	m.quad(at + Vector3(-half.x, 0.02, -half.z), at + Vector3(half.x, 0.02, -half.z), at + Vector3(half.x, 0.02, half.z), at + Vector3(-half.x, 0.02, half.z), Vector3.UP, WorkshopModels._tint(c, 0.62))


static func _yard(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	for at: Vector3 in BOXES:
		bin(m, at, BOX)
	_scales(m, Vector3(0.75, y, 0.42))
	WorkshopModels._barrel(m, Vector3(1.32, y, 0.12), 0.24, 0.72)
	# sacks for the cat and for company
	var seat := GranaryWork.CAT_SACK
	_soft_sack(m, Vector3(seat.x, y, seat.z), seat.y - y)
	WorkshopModels._sack(m, Vector3(4.6, y, -0.02), 0.2, 0.62)


## A full sack lying on its side, with a hollow somebody has slept into it.
static func _soft_sack(m: MeshBuilder, at: Vector3, high: float) -> void:
	var c := WorkshopModels.SACKING
	m.box(at + Vector3(-0.3, 0, -0.27), at + Vector3(0.3, high * 0.5, 0.27), WorkshopModels._tint(c, 0.94))
	m.box(at + Vector3(-0.27, high * 0.5, -0.24), at + Vector3(0.27, high, 0.24), c)
	m.box(at + Vector3(-0.36, high * 0.55, -0.12), at + Vector3(-0.27, high * 0.85, 0.12), WorkshopModels._tint(c, 1.06), true)


static func _scales(m: MeshBuilder, at: Vector3) -> void:
	var iron := Color("#565a63", 0.0)
	m.box(at + Vector3(-0.2, 0, -0.16), at + Vector3(0.2, 0.07, 0.16), WorkshopModels.WOOD)
	m.box(at + Vector3(-0.05, 0.07, -0.05), at + Vector3(0.05, 1.3, 0.05), iron)
	m.beam(at + Vector3(-0.42, 1.2, 0), at + Vector3(0.42, 1.36, 0), 0.06, iron)
	for side: float in [-1.0, 1.0]:
		var top := at + Vector3(side * 0.42, 1.28 + side * 0.08, 0)
		for k: int in 3:
			var d := Vector2.from_angle(k * TAU / 3.0) * 0.15
			m.beam(top, top + Vector3(d.x, -0.55, d.y), 0.018, iron)
		m.box(top + Vector3(-0.17, -0.6, -0.17), top + Vector3(0.17, -0.55, 0.17), iron, true)
	m.box(at + Vector3(-0.5, 0.65, -0.08), at + Vector3(-0.34, 0.79, 0.08), HouseModels.IRON)


static func _inside(m: MeshBuilder) -> void:
	var y := BuildingModels.FLOOR_Y
	var a := MAIN.position + Vector2(0.18, 0.18)
	HouseModels._planks(m, a, Vector2(MAIN.end.x - 0.18, MAIN.end.y - 0.1), y + 0.012)
	HouseModels._planks(m, Vector2(WING.position.x + 0.18, WING.position.y - 0.1), Vector2(WING.end.x - 0.18, WING.end.y - 0.18), y + 0.012)
	for at: Vector3 in BINS:
		bin(m, at, BIN)
	# the loft at the hatch, on posts, and its ladder
	var l := LOFT_AREA
	m.box(Vector3(l.position.x, LOFT - 0.16, l.position.y), Vector3(l.end.x, LOFT - 0.012, l.end.y), WorkshopModels.WOOD, true)
	HouseModels._planks(m, l.position, l.end, LOFT)
	for x: float in [l.position.x, l.end.x - 0.13]:
		m.box(Vector3(x, y, l.position.y), Vector3(x + 0.13, LOFT - 0.16, l.position.y + 0.13), WorkshopModels.TIMBER)
	var foot := Vector3(l.position.x - 0.75, y, -1.6)
	var head := Vector3(l.position.x + 0.05, LOFT + 0.35, -1.6)
	for z: float in [-0.22, 0.22]:
		m.beam(foot + Vector3(0, 0, z), head + Vector3(0, 0, z), 0.08, WorkshopModels.LIGHT)
	for i: int in 9:
		var p := foot.lerp(head, (i + 0.7) / 9.6)
		m.beam(p + Vector3(0, 0, -0.22), p + Vector3(0, 0, 0.22), 0.055, WorkshopModels.PALE)
	# shelves along the left wall of the lower wing, a table at its right
	for level: int in 3:
		var high := GranaryWork.SHELF_LOW + level * GranaryWork.SHELF_STEP
		m.box(Vector3(-4.52, high - 0.06, 0.0), Vector3(-3.9, high, 4.5), WorkshopModels.LIGHT, true)
	for i: int in 4:
		var z := 0.0 + i * 1.46
		m.box(Vector3(-3.97, y, z), Vector3(-3.88, 2.05, z + 0.09), WorkshopModels.WOOD)
	WorkshopModels._bench(m, Vector3(-2.05, y, 1.5), Vector3(-1.42, GranaryWork.TABLE, 4.4))
	# poles under the roof beams, for onions, fish and meat
	for x: float in GranaryWork.POLES:
		m.beam(Vector3(x, GranaryWork.POLE, 0.0), Vector3(x, GranaryWork.POLE, 4.5), 0.06, WorkshopModels.WOOD)
