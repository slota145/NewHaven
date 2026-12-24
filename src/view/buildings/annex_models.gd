class_name AnnexModels
extends RefCounted
## What makes a plain house or workshop an L or a T (assets/concepts/buildings/building_shapes_v01.jpg): a lower wing at
## the medium house, a round tower at the large one, the oven's own round house at the bakery, two sheds at the
## storehouse (StoreWings), a lean-to at the sawmill (SawmillModels) and at the woodcutters' hut (HutModels), a deck
## at the fishers' (FisherModels). The building itself stays as it was (BuildingDef.body), so those of older saves, which have no annex, look and work as before.
## Same local space as BuildingModels: 0 is the middle of the body.

const HOUSE := &"house_medium"
const TOWER_HOUSE := &"house_large"
const OVEN := &"bakery"
## The wing: its walls (open towards the house), their top, and the plot under it.
const WING := Rect2(-5.55, -3.05, 3.0, 3.1)
const WING_TOP := 2.35
const WING_PLOT := Rect2(-5.95, -3.45, 3.0, 3.9)
const TOWER := Vector3(-3.95, 0.0, 1.5)
const TOWER_R := 1.12
const TOWER_TOP := 5.55
const TOWER_PLOT := Rect2(-5.45, 0.05, 2.0, 2.9)
const OVEN_AT := Vector3(3.45, 0.0, -1.5)
const OVEN_R := 1.15
const OVEN_TOP := 2.4
const OVEN_PLOT := Rect2(2.95, -2.95, 2.0, 2.9)
const BRASS := Color("#d9a93c", 0.0)


## This one has its annex (those of older saves have none).
static func has(def: BuildingDef, b: Building) -> bool:
	return def.body.size.x > 0 and not b.shape.is_empty() and not b.adding


## Only the annex, for a building that has none yet.
static func alone(def: BuildingDef, b: Building, progress: float, alpha: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var s: HouseModels.Look = HouseModels.look(def, HouseModels.look_of(b)) if HouseModels.is_house(def) else WorkshopModels.look(def, WorkshopModels.look_of(def, b))
	if progress < 1.0:
		site(m, def, b, s, progress)
	else:
		ground(m, def, b, true)
		base(m, def, true)
		for direction: int in 4:
			wall(m, def, s, direction, true, false)
		roof(m, def, s, true, 1.0)
	if alpha >= 0.0:
		for i: int in m.colors.size():
			m.colors[i].a = alpha
	return m.build()


## The window of a wall (along it) that would look into the annex.
static func hides(def_id: StringName, wall: int, u: float) -> bool:
	return wall == 1 and (def_id == HOUSE and u < 0.0 or def_id == TOWER_HOUSE and u > 0.0)


## The ground it stands on, beside the building's own.
static func plots(def: BuildingDef) -> Array[Rect2]:
	if def.id == StoreWings.STORE:
		return StoreWings.PLOTS
	if def.id == SawmillModels.MILL:
		return [SawmillModels.PLOT]
	if def.id == HutModels.HUT:
		return [HutModels.PLOT]
	if def.id == FisherModels.HUT:
		return [FisherModels.PLOT]
	return [WING_PLOT if def.id == HOUSE else TOWER_PLOT if def.id == TOWER_HOUSE else OVEN_PLOT]


static func ground(m: MeshBuilder, def: BuildingDef, b: Building, detail: bool) -> void:
	if def.id == StoreWings.STORE:
		StoreWings.ground(m, b, detail)
		return
	if def.id == SawmillModels.MILL:
		SawmillModels.ground(m, b, detail)
		return
	if def.id == HutModels.HUT:
		HutModels.ground(m, b, detail)
		return
	if def.id == FisherModels.HUT:
		FisherModels.ground(m, b, detail)
		return
	var y := BuildingModels.FLOOR_Y if def.id == OVEN else HouseModels.SLAB
	plot_ground(m, plots(def)[0], b, y, 1 if def.id == OVEN else 0, detail)
	if detail and def.id == OVEN:
		# split logs for the oven
		for i: int in 5:
			var at := Vector3(4.12 + (i % 3) * 0.19 + (0.1 if i > 2 else 0.0), y + (0.16 if i > 2 else 0.0), -0.45)
			m.box(at, at + Vector3(0.17, 0.15, 0.4), WorkshopModels.PALE if i % 2 else WorkshopModels.LIGHT)


## Earth on a stone foundation; inner: the side where the building is (-1 = none).
static func plot_ground(m: MeshBuilder, r: Rect2, b: Building, y: float, inner: int, detail: bool) -> void:
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	if not detail:
		m.box(Vector3(r.position.x, drop, r.position.y), Vector3(r.end.x, y - 0.02, r.end.y), HouseModels.STONES[0])
	m.quad(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y), Vector3.UP, HouseModels.EARTH)
	if not detail:
		return
	var rng := HouseModels._dice(roundi(r.size.x * 7.0), 21)
	for wall: int in 4:
		if wall != inner:
			var f := HouseModels.Face.new(r, wall)
			HouseModels._stones(m, f, f.half, drop, y, 0.0, 0.3, rng)
			for i: int in roundi(f.half * 3.0):
				var u := lerpf(-f.half, f.half - 0.3, rng.randf())
				HouseModels._plate(m, f, u, u + rng.randf_range(0.12, 0.3), y, y + rng.randf_range(0.04, 0.14), -0.16, 0.0, WorkshopModels._tint(WorkshopModels.GRASS, rng.randf_range(0.85, 1.05)))


static func base(m: MeshBuilder, def: BuildingDef, detail: bool) -> void:
	if def.id == StoreWings.STORE:
		StoreWings.base(m, detail)
		return
	if def.id == SawmillModels.MILL:
		SawmillModels.base(m, detail)
		return
	if def.id == HutModels.HUT:
		HutModels.base(m, detail)
		return
	if def.id == FisherModels.HUT:
		FisherModels.base(m, detail)
		return
	if def.id == HOUSE:
		var rng := HouseModels._dice(1, 22)
		for wall: int in [1, 2, 3]:
			var f := HouseModels.Face.new(WING, wall)
			if detail:
				HouseModels._stones(m, f, f.half + 0.06, HouseModels.SLAB, HouseModels.BASE, 0.06, 0.18, rng)
				HouseModels._plate(m, f, -f.half - 0.06, f.half + 0.06, HouseModels.BASE - 0.02, HouseModels.BASE, -BuildingModels.WALL, 0.06, HouseModels.STONES[3])
				HouseModels._flat(m, f.inner(), -f.half, f.half, HouseModels.SLAB, HouseModels.BASE, 0.0, HouseModels.STONES[1])
			else:
				HouseModels._plate(m, f, -f.half - 0.06, f.half + 0.06, HouseModels.SLAB, HouseModels.BASE, -0.1, 0.06, HouseModels.STONES[1])
		return
	var c := TOWER if def.id == TOWER_HOUSE else OVEN_AT
	var r := (TOWER_R if def.id == TOWER_HOUSE else OVEN_R) + 0.07
	for side: int in 8:
		var f := _side(c, r, side)
		if detail:
			HouseModels._stones(m, f, f.half, HouseModels.SLAB, HouseModels.BASE, 0.0, 0.18, HouseModels._dice(side, 23))
			HouseModels._plate(m, f, -f.half, f.half, HouseModels.BASE - 0.02, HouseModels.BASE, -0.25, 0.0, HouseModels.STONES[3])
		else:
			HouseModels._flat(m, f, -f.half, f.half, HouseModels.SLAB, HouseModels.BASE, 0.0, HouseModels.STONES[1])


## The walls that face one way (BuildingModels.WALL_DIRS); high: how much of them stands already.
static func wall(m: MeshBuilder, def: BuildingDef, s: HouseModels.Look, direction: int, detail: bool, inside: bool, high := 1.0) -> void:
	match def.id:
		HOUSE:
			if direction == 1:
				_door_through(m, detail)
			if direction > 0:
				_wing_wall(m, s, direction, detail, inside)
		TOWER_HOUSE:
			_tower(m, s, direction, detail, high)
		OVEN:
			_oven_wall(m, direction, detail)
		StoreWings.STORE:
			StoreWings.wall(m, s, direction, detail)
		SawmillModels.MILL:
			SawmillModels.wall(m, direction, detail)
		HutModels.HUT:
			HutModels.wall(m, s as WorkshopModels.Look, direction, detail)


static func roof(m: MeshBuilder, def: BuildingDef, s: HouseModels.Look, detail: bool, share: float) -> void:
	match def.id:
		HOUSE:
			_wing_roof(m, _other(s), detail, share)
			HouseModels._gable(m, s, HouseModels.Face.new(WING, 1), WING_TOP, detail, false)
		TOWER_HOUSE:
			_cone(m, s, TOWER, TOWER_R + 0.29, TOWER_TOP - 0.1, 2.15, 11 if detail else 5, detail)
			var peak := TOWER + Vector3(0, TOWER_TOP + 2.0, 0)
			m.box(peak + Vector3(-0.13, 0, -0.13), peak + Vector3(0.13, 0.17, 0.13), s.roof[2])
			m.beam(peak, peak + Vector3(0, 0.75, 0), 0.05, HouseModels.IRON)
			if detail:
				# a small ship as the weather vane
				var at := peak + Vector3(0, 0.62, 0)
				m.box(at + Vector3(-0.26, 0, -0.02), at + Vector3(0.24, 0.07, 0.02), HouseModels.IRON, true)
				m.box(at + Vector3(-0.02, 0.07, -0.015), at + Vector3(0.02, 0.36, 0.015), HouseModels.IRON, true)
				m.box(at + Vector3(0.03, 0.1, -0.015), at + Vector3(0.18, 0.31, 0.015), HouseModels.IRON, true)
				m.box(at + Vector3(-0.17, 0.1, -0.015), at + Vector3(-0.04, 0.27, 0.015), HouseModels.IRON, true)
		OVEN:
			_cone(m, s, OVEN_AT, OVEN_R + 0.27, OVEN_TOP - 0.06, 1.5, 7 if detail else 4, detail)
		StoreWings.STORE:
			StoreWings.roof(m, s, detail, share)
		SawmillModels.MILL:
			SawmillModels.roof(m, detail, share)
		HutModels.HUT:
			HutModels.roof(m, s, detail, share)


## What is seen when the roof is off.
static func inside(m: MeshBuilder, def: BuildingDef, which: int) -> void:
	var y := BuildingModels.FLOOR_Y
	match def.id:
		HOUSE:
			var a := WING.position + Vector2(BuildingModels.WALL, BuildingModels.WALL)
			var b := WING.end - Vector2(0.0, BuildingModels.WALL)
			HouseModels._planks(m, a, b, y + 0.02)
			# a larder: shelves with jars, a barrel, a sack, and the warmest place of the house, which is taken
			for level: int in 3:
				var h := 0.75 + level * 0.5
				m.box(Vector3(a.x, h - 0.05, a.y), Vector3(b.x - 0.75, h, a.y + 0.4), HouseModels.WOOD_LIGHT, true)
				for i: int in 6:
					var at := Vector3(a.x + 0.14 + i * 0.33, h, a.y + 0.1)
					var c: Color = [HouseModels.PALE, Color("#cf6a45", 0.0), HouseModels.LINEN, HouseModels.STONES[3], Color("#8a9f45", 0.0)][(i * 2 + level + which) % 5]
					m.box(at, at + Vector3(0.2, 0.18 + 0.07 * ((i + level) % 2), 0.2), c)
			WorkshopModels._barrel(m, Vector3(a.x + 0.35, y, b.y - 0.4), 0.27, 0.78)
			WorkshopModels._sack(m, Vector3(a.x + 0.95, y, b.y - 0.32), 0.22, 0.6)
			m.box(Vector3(b.x - 1.15, y + 0.02, -1.25), Vector3(b.x - 0.45, y + 0.12, -0.65), HouseModels.QUILT[which])
			m.box(Vector3(b.x - 1.08, y + 0.12, -1.19), Vector3(b.x - 0.52, y + 0.16, -0.71), HouseModels.LINEN)
			var cat := MeshBuilder.new()
			CatMeshes.add(cat, "sleep", which)
			m.append(cat, Transform3D(Basis(Vector3.UP, 0.6), Vector3(b.x - 0.8, y + 0.16, -0.95)))
		TOWER_HOUSE:
			# stairs around the middle, and upstairs a telescope to see whose ship comes
			var r := TOWER_R - 0.14
			for side: int in 8:
				var f := _side(TOWER, r, side)
				for h: float in [y + 0.02, HouseModels.GALLERY]:
					m.quad(TOWER + Vector3(0, h, 0), f.at(-f.half, h, 0.0), f.at(f.half, h, 0.0), TOWER + Vector3(0, h, 0), Vector3.UP, HouseModels._shade(HouseModels.WOOD, 0.95 + 0.08 * (side % 2)))
			for i: int in 9:
				var a := i * 0.62
				var at := TOWER + Vector3(cos(a) * 0.6, y + 0.18 + i * 0.25, sin(a) * 0.6)
				m.box(at - Vector3(0.24, 0.07, 0.24), at + Vector3(0.24, 0.0, 0.24), HouseModels.WOOD_LIGHT, true)
			m.box(TOWER + Vector3(-0.08, y, -0.08), TOWER + Vector3(0.08, HouseModels.GALLERY, 0.08), HouseModels.TIMBER)
			var eye := TOWER + Vector3(-0.1, HouseModels.GALLERY + 1.0, 0.1)
			for k: int in 3:
				var d := Vector2.from_angle(k * TAU / 3.0) * 0.32
				m.beam(eye, eye + Vector3(d.x, -1.0, d.y), 0.045, HouseModels.WOOD)
			m.beam(eye + Vector3(0.3, -0.08, -0.3), eye + Vector3(-0.1, 0.03, 0.1), 0.1, BRASS)
			m.beam(eye + Vector3(-0.1, 0.03, 0.1), eye + Vector3(-0.4, 0.11, 0.4), 0.14, HouseModels._shade(BRASS, 0.85))
		OVEN:
			# the brick dome behind the mouth of the oven
			var rng := HouseModels._dice(8, 24)
			for i: int in 6:
				var r := sqrt(maxf(1.0 - pow(i / 6.2, 2.0), 0.0)) * (OVEN_R - 0.2)
				for side: int in 8:
					var f := _side(OVEN_AT, r, side)
					var low := y + i * 0.3
					HouseModels._flat(m, f, -f.half, f.half, low, low + 0.3, 0.0, WorkshopModels._tint(WorkshopModels.BRICKS[rng.randi() % 4], rng.randf_range(0.9, 1.1)))
					m.quad(OVEN_AT + Vector3(0, low + 0.3, 0), f.at(-f.half, low + 0.3, 0.0), f.at(f.half, low + 0.3, 0.0), OVEN_AT + Vector3(0, low + 0.3, 0), Vector3.UP, WorkshopModels.BRICKS[3])


## The annex of a building site.
static func site(m: MeshBuilder, def: BuildingDef, b: Building, s: HouseModels.Look, progress: float) -> void:
	if def.id == StoreWings.STORE:
		StoreWings.site(m, b, s, progress)
		return
	if def.id == SawmillModels.MILL:
		SawmillModels.site(m, b, progress)
		return
	if def.id == HutModels.HUT:
		HutModels.site(m, b, s as WorkshopModels.Look, progress)
		return
	if def.id == FisherModels.HUT:
		FisherModels.site(m, b, progress)
		return
	ground(m, def, b, true)
	if progress < 0.15:
		return
	base(m, def, true)
	if def.id == HOUSE and progress >= 0.3 and progress < 0.85:
		for wall_: int in [1, 2, 3]:
			var f := HouseModels.Face.new(WING, wall_)
			m.beam(f.at(-f.half, WING_TOP - 0.1, -0.09), f.at(f.half, WING_TOP - 0.1, -0.09), 0.16, HouseModels.WOOD)
			for u: float in [-f.half + 0.09, 0.0, f.half - 0.09]:
				m.beam(f.at(u, HouseModels.BASE - 0.05, -0.09), f.at(u, WING_TOP - 0.1, -0.09), 0.16, HouseModels.WOOD_LIGHT)
	if progress >= 0.45 if def.id != HOUSE else progress >= 0.62:
		for direction: int in 4:
			wall(m, def, s, direction, true, false, clampf((progress - 0.35) / 0.4, 0.2, 1.0))
	if progress >= 0.85:
		roof(m, def, s, true, 0.7)


## The roof of a lean-to that slopes away to the right (r: its posts, x and z), in rows as roofs are laid, from the eaves up.
static func lean_roof(m: MeshBuilder, r: Rect2, high: float, low: float, colors: Array[Color], detail: bool, share: float, rows_near: int) -> void:
	var rows := rows_near if detail else 4
	var rng := HouseModels._dice(33, 5)
	var from := r.position.x - 0.12
	var to := r.end.x + 0.32
	var drop := (high - low) / r.size.x
	for i: int in rows:
		if float(i) / rows >= share:
			break
		var x1 := lerpf(to, from, float(i) / rows)
		var x0 := lerpf(to, from, (i + 1.0) / rows)
		var y := high - (x1 - r.position.x) * drop + 0.03
		var z := r.position.y - 0.3
		while z < r.end.y + 0.29:
			var next := r.end.y + 0.3
			if detail:
				next = minf(z + rng.randf_range(0.7, 1.5), r.end.y + 0.3)
				if r.end.y + 0.3 - next < 0.4:
					next = r.end.y + 0.3
			var c := WorkshopModels._tint(colors[rng.randi() % colors.size()], rng.randf_range(0.95, 1.12))
			m.box(Vector3(maxf(x0 - 0.06, from), y, z), Vector3(x1, y + 0.14, next), c, true)
			z = next


# --- pieces ------------------------------------------------------------------------------------------------

## One of the eight sides around a middle.
static func _side(c: Vector3, r: float, side: int) -> HouseModels.Face:
	var slant := WorkshopModels.Slant.new(side, r, r, 0.0, 1.0)
	var f := HouseModels.Face.new(Rect2(0, 0, 1, 1), 0)
	f.n = slant.n
	f.u = slant.u
	f.half = slant.half
	f.origin = c + f.n * r
	return f


## The wing has a roof of another colour, as if it had been added later.
static func _other(s: HouseModels.Look) -> HouseModels.Look:
	var w := HouseModels.Look.new()
	w.plaster = s.plaster
	w.timber = s.timber
	w.shutter = s.shutter
	w.size = 1
	if s.lean_to:
		w.thatch = true
		w.roof = [Color("#d9b25a", 0.0), Color("#e0be6c", 0.0), Color("#cca34b", 0.0), Color("#e6cc7a", 0.0)]
	elif s.bench:
		w.roof = [Color("#a5472f", 0.0), Color("#b35538", 0.0), Color("#983d29", 0.0), Color("#bd6040", 0.0)]
	else:
		w.roof = [Color("#66803a", 0.0), Color("#718c42", 0.0), Color("#5b7433", 0.0), Color("#7c974b", 0.0)]
	return w


static func _wing_wall(m: MeshBuilder, s: HouseModels.Look, direction: int, detail: bool, inner: bool) -> void:
	var f := HouseModels.Face.new(WING, direction)
	var a := f.at(-f.half, BuildingModels.FLOOR_Y, -BuildingModels.WALL)
	var b := f.at(f.half, WING_TOP, 0.0)
	m.box(a.min(b), a.max(b), s.plaster)
	HouseModels._timber(m, s, f, HouseModels.BASE, WING_TOP, direction, detail)
	if direction < 3:
		HouseModels._window(m, f, 0.62 if direction == 1 else 0.1, 1.12, 0.6, 0.72, s, direction == 2, detail)
	if inner:
		var from := m.colors.size()
		var g := f.inner()
		for u: float in [-g.half + 0.07, g.half - 0.07]:
			HouseModels._plate(m, g, u - 0.07, u + 0.07, HouseModels.BASE, WING_TOP, 0.0, 0.04, s.timber)
		HouseModels._plate(m, g, -g.half, g.half, WING_TOP - 0.14, WING_TOP, 0.0, 0.06, s.timber)
		WorkshopModels._mark(m, from)


## The door between the house and its wing, on both sides of the wall.
static func _door_through(m: MeshBuilder, detail: bool) -> void:
	if not detail:
		return
	var from := m.colors.size()
	var f := HouseModels.Face.new(Rect2(-2.55, -3.05, 5.1, 6.1), 1)
	for g: HouseModels.Face in [f, f.inner()]:
		HouseModels._plate(m, g, -1.95, -1.1, BuildingModels.FLOOR_Y, 2.1, 0.0, 0.07, HouseModels.WOOD_LIGHT)
		HouseModels._plate(m, g, -1.25, -1.18, 1.1, 1.22, 0.07, 0.12, HouseModels.IRON)
	WorkshopModels._mark(m, from)


static func _wing_roof(m: MeshBuilder, s: HouseModels.Look, detail: bool, share: float) -> void:
	var one := MeshBuilder.new()
	# its ridge runs into the slope of the house
	var back := -1.72
	var front := WING.position.x - 0.32
	var eaves := HouseModels.EAVES - (0.09 if s.thatch else 0.0)
	HouseModels._slopes(one, s, WING.size.y * 0.5 + eaves, WING_TOP - eaves + 0.08, (back - front) * 0.5, 0.0, 1.0, detail, share, HouseModels._dice(14, 5), 0.24)
	m.append(one, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3((front + back) * 0.5, 0, WING.get_center().y)))


static func _tower(m: MeshBuilder, s: HouseModels.Look, direction: int, detail: bool, high: float) -> void:
	var top := lerpf(HouseModels.BASE, TOWER_TOP, high)
	var stone := minf(HouseModels.STOREY, top)
	for side: int in 8:
		if WorkshopModels.MILL_SIDES[side] != direction or side == 0:
			continue
		var f := _side(TOWER, TOWER_R, side)
		HouseModels._flat(m, f, -f.half, f.half, BuildingModels.FLOOR_Y, top, 0.0, s.plaster)
		var g := _side(TOWER, TOWER_R - 0.12, side)
		g.n = -g.n
		HouseModels._flat(m, g, -g.half, g.half, BuildingModels.FLOOR_Y, top, 0.0, Color(HouseModels.LINEN, BuildingModels.INSIDE))
		m.quad(f.at(-f.half, top, 0.0), f.at(f.half, top, 0.0), g.at(g.half, top, 0.0), g.at(-g.half, top, 0.0), Vector3.UP, s.timber)
		# stone below, with some plaster left on it, a timber frame above
		if detail:
			HouseModels._stones(m, f, f.half, HouseModels.BASE, stone, 0.025, 0.24, HouseModels._dice(side, 25))
		else:
			HouseModels._flat(m, f, -f.half, f.half, HouseModels.BASE, stone, 0.02, HouseModels.STONES[1])
		for edge: float in [-f.half, f.half - 0.1]:
			HouseModels._plate(m, f, edge, edge + 0.1, HouseModels.BASE, top, 0.0, 0.07, s.timber)
		for y: float in [HouseModels.STOREY - 0.08, TOWER_TOP - 0.18]:
			if y + 0.18 <= top + 0.01:
				HouseModels._plate(m, f, -f.half, f.half, y, y + 0.18, 0.0, 0.08, s.timber)
		if high < 1.0 or side % 2 == 1 and side != 3:
			continue
		# windows to all sides upstairs, one below
		for y: float in [3.5, 1.2]:
			if y < 2.0 and side != 3:
				continue
			HouseModels._flat(m, f, -0.2, 0.2, y, y + 0.95, 0.05, HouseModels.PANE)
			if detail:
				for u: float in [-0.24, 0.24]:
					HouseModels._plate(m, f, u - 0.045, u + 0.045, y - 0.04, y + 1.0, 0.0, 0.1, s.timber)
				for at: float in [y - 0.09, y + 0.95]:
					HouseModels._plate(m, f, -0.32, 0.32, at, at + 0.1, 0.0, 0.13, s.timber)
				HouseModels._plate(m, f, -0.2, 0.2, y + 0.45, y + 0.5, 0.05, 0.08, s.timber)


static func _oven_wall(m: MeshBuilder, direction: int, detail: bool) -> void:
	for side: int in 8:
		if WorkshopModels.MILL_SIDES[side] != direction or side == 4:
			continue
		var f := _side(OVEN_AT, OVEN_R, side)
		if detail:
			HouseModels._stones(m, f, f.half, HouseModels.BASE, OVEN_TOP, 0.0, 0.24, HouseModels._dice(side, 26))
		else:
			HouseModels._flat(m, f, -f.half, f.half, HouseModels.BASE, OVEN_TOP, 0.0, HouseModels.STONES[1])
		var g := _side(OVEN_AT, OVEN_R - 0.1, side)
		g.n = -g.n
		HouseModels._flat(m, g, -g.half, g.half, BuildingModels.FLOOR_Y, OVEN_TOP, 0.0, Color(HouseModels.STONES[1], BuildingModels.INSIDE))
		if side == 1:
			# the fire hole to the yard
			HouseModels._flat(m, f, -0.27, 0.27, 0.8, 1.32, 0.02, HouseModels.HOLE)
			HouseModels._flat(m, f, -0.17, 0.17, 1.32, 1.46, 0.02, HouseModels.HOLE)
			HouseModels._flat(m, f, -0.2, 0.2, 0.82, 1.0, 0.03, Color("#f08a34", HouseModels.GLASS))
			if detail:
				for i: int in 7:
					var a := PI * (i + 0.5) / 7.0
					var at := Vector2(cos(a) * 0.33, 1.2 + sin(a) * 0.34)
					HouseModels._plate(m, f, at.x - 0.075, at.x + 0.075, at.y - 0.075, at.y + 0.075, 0.0, 0.07, WorkshopModels.BRICKS[i % 4])
				for u: float in [-0.34, 0.34]:
					HouseModels._plate(m, f, u - 0.07, u + 0.07, 0.74, 1.16, 0.0, 0.07, WorkshopModels.BRICKS[1])
			HouseModels._plate(m, f, -0.4, 0.4, 0.68, 0.78, 0.0, 0.16, HouseModels.STONES[3])


## A stepped roof with eight sides.
static func _cone(m: MeshBuilder, s: HouseModels.Look, c: Vector3, r: float, y0: float, high: float, rows: int, detail: bool) -> void:
	var step := high / rows
	var rng := HouseModels._dice(32, 6)
	for i: int in rows:
		var away := lerpf(r, 0.12, float(i) / rows)
		var next := maxf(lerpf(r, 0.12, (i + 1.0) / rows) - 0.1, 0.0)
		var y := y0 + i * step
		for side: int in 8:
			var f := _side(c, away, side)
			var g := _side(c, next, side)
			var tiles := maxi(1, roundi(f.half * 2.0 / 0.5)) if detail else 1
			for k: int in tiles:
				var a := lerpf(-1.0, 1.0, float(k) / tiles)
				var b := lerpf(-1.0, 1.0, (k + 1.0) / tiles)
				var t := s.roof[rng.randi() % s.roof.size()] if detail else s.roof[i % 2]
				m.quad(f.at(a * f.half, y, 0.0), f.at(b * f.half, y, 0.0), f.at(b * f.half, y + step, 0.0), f.at(a * f.half, y + step, 0.0), f.n, HouseModels._shade(t, 0.86))
				m.quad(g.at(a * g.half, y + step, 0.0), g.at(b * g.half, y + step, 0.0), f.at(b * f.half, y + step, 0.0), f.at(a * f.half, y + step, 0.0), Vector3.UP, t)
			if i == 0:
				m.quad(c + Vector3(0, y, 0), f.at(-f.half, y, 0.0), f.at(f.half, y, 0.0), c + Vector3(0, y, 0), Vector3.DOWN, HouseModels._shade(s.roof[2], 0.6))
