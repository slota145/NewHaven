class_name HouseModels
extends RefCounted
## Voxel models of the dwelling houses, after the concepts in assets/concepts/buildings: small, medium and large,
## three looks each. Drawn from the sizes in the definitions; same local space and pieces as BuildingModels.
## Every house also has a simple form for the distance (detail = false) and five stages of its construction:
## marked plot, stone base, timber frame, walls with scaffolding, half covered roof.
## Vertex alpha for terrain.gdshader: 0 not alive, GLASS shines at night when somebody is up, LEAF turns with the seasons.

const GLASS := 0.1
const GLOWS := 0.03
const LEAF := 1.0
const LOOKS := 3
const PLASTER := Color("#f5dfb3", 0.0)
const TIMBER := Color("#5a3a22", 0.0)
const WOOD := Color("#7a5232", 0.0)
const WOOD_LIGHT := Color("#9c6e45", 0.0)
const PALE := Color("#c09062", 0.0)
const IRON := Color("#2e3036", 0.0)
const PANE := Color("#3f566c", GLASS)
const LAMP := Color("#ffd98a", GLASS)
const EARTH := Color("#94805a", 0.0)
const ROPE := Color("#c9b083", 0.0)
const HOLE := Color("#1c1a1a", 0.0)
const LINEN := Color("#f3ead6", 0.0)
const STONES: Array[Color] = [Color("#88837c", 0.0), Color("#99948c", 0.0), Color("#77736d", 0.0), Color("#a7a298", 0.0)]
const QUILT: Array[Color] = [Color("#b33a30", 0.0), Color("#c9a23e", 0.0), Color("#3f6fb0", 0.0), Color("#4f6f3e", 0.0), Color("#e8c9a0", 0.0)]
const PETALS: Array[Color] = [Color("#f6e7a8", 0.0), Color("#d8453a", 0.0), Color("#e3a3bd", 0.0), Color("#f2b933", 0.0), Color("#ffffff", 0.0)]
const GREEN := Color("#5c7f2c", LEAF)
const GREEN_DARK := Color("#4a6b2a", LEAF)
## The ground slab of the plot, the stone base of the walls and the roof beyond the walls (m).
const SLAB := 0.06
const BASE := 0.6
const EAVES := 0.38
## How far the upper storey of a large house stands out, where it starts, and the gallery with the beds inside.
const OVERHANG := 0.14
const STOREY := 2.65
const GALLERY := 2.7
## Kept finished meshes: houses of the same look on the same ground share one.
const KEPT := 160

static var _kept: Dictionary[String, ArrayMesh] = {}


class Look:
	## 0 small, 1 medium, 2 large.
	var size := 0
	var roof: Array[Color] = []
	var plaster := PLASTER
	var timber := TIMBER
	var shutter := WOOD_LIGHT
	## The colour of the door, if it was painted.
	var door := Color(-1, 0, 0, 0)
	var logs := false
	var thatch := false
	## Roof over the door: 0 none, 1 only the door, 2 the whole front.
	var porch := 0
	var bench := false
	## A small roof with firewood at the side.
	var lean_to := false
	var ivy := false
	var roses := false
	var bay := false
	## Something was added to it (AnnexModels).
	var annex := &""


## A wall seen from outside: u along it, y up, d away from it.
class Face:
	var origin: Vector3
	var u: Vector3
	var n: Vector3
	var half: float

	func _init(r: Rect2, wall: int, out := 0.0) -> void:
		var d := BuildingModels.WALL_DIRS[wall]
		n = Vector3(d.x, 0, d.y)
		u = Vector3.UP.cross(n)
		half = (r.size.x if wall >= 2 else r.size.y) * 0.5 + out
		var c := r.get_center()
		origin = Vector3(c.x + d.x * (r.size.x * 0.5 + out), 0, c.y + d.y * (r.size.y * 0.5 + out))

	func at(a: float, y: float, d: float) -> Vector3:
		return origin + u * a + Vector3(0, y, 0) + n * d

	## The same wall from the inside; u stays, so windows are at the same places.
	func inner() -> Face:
		var f := Face.new(Rect2(0, 0, 1, 1), 0)
		f.origin = origin - n * BuildingModels.WALL
		f.u = u
		f.n = -n
		f.half = half - BuildingModels.WALL
		return f


static func is_house(def: BuildingDef) -> bool:
	return not def.dwellings.is_empty()


## Which of the looks the building has: always the same for the same building.
static func look_of(b: Building) -> int:
	return absi(hash(Vector2i(b.id, 7))) % LOOKS


static func look(def: BuildingDef, which: int) -> Look:
	if TownModels.has(def):
		return TownModels.look(which)
	var s := Look.new()
	s.size = clampi(BuildingModels.bed_count(def) - 4, 0, 2)
	var red: Array[Color] = [Color("#b4432f", 0.0), Color("#c25238", 0.0), Color("#a63a29", 0.0), Color("#cb6040", 0.0)]
	var straw: Array[Color] = [Color("#d9b25a", 0.0), Color("#e0be6c", 0.0), Color("#cca34b", 0.0), Color("#e6cc7a", 0.0)]
	var moss: Array[Color] = [Color("#6d5a33", 0.0), Color("#6b6a35", 0.0), Color("#7a6238", 0.0), Color("#5f642f", 0.0)]
	var ochre: Array[Color] = [Color("#b8832a", 0.0), Color("#c99636", 0.0), Color("#a8761f", 0.0), Color("#d0a044", 0.0)]
	var brown: Array[Color] = [Color("#6b4329", 0.0), Color("#7a4e30", 0.0), Color("#5f3a24", 0.0), Color("#845839", 0.0)]
	var slate: Array[Color] = [Color("#4c5a70", 0.0), Color("#56657c", 0.0), Color("#434f63", 0.0), Color("#617088", 0.0)]
	var crimson: Array[Color] = [Color("#9c2f24", 0.0), Color("#a93a2c", 0.0), Color("#8a291f", 0.0), Color("#b4452f", 0.0)]
	match s.size * LOOKS + which:
		0:
			s.roof = red
			s.porch = 2
		1:
			s.roof = straw
			s.thatch = true
			s.lean_to = true
		2:
			s.roof = moss
			s.logs = true
			s.plaster = Color("#7a5232", 0.0)
		3:
			s.roof = red
			s.porch = 2
			s.shutter = Color("#4f7a3e", 0.0)
		4:
			s.roof = ochre
			s.porch = 1
			s.bench = true
			s.shutter = Color("#3f6fb0", 0.0)
		5:
			s.roof = brown
			s.porch = 1
			s.lean_to = true
			s.ivy = true
		6:
			s.roof = slate
			s.shutter = Color("#3a5f96", 0.0)
		7:
			s.roof = crimson
			s.timber = Color("#cdb98f", 0.0)
			s.shutter = Color("#ddcba4", 0.0)
		8:
			s.roof = slate
			s.roses = true
			s.bay = true
	return s


static func _look_with(def: BuildingDef, b: Building) -> Look:
	var s := look(def, TownModels.look_of(b) if TownModels.has(def) else look_of(b))
	if AnnexModels.has(def, b):
		s.annex = def.id
	if painted.has(b.id):
		s.shutter = PAINT[b.id % 2]
		s.door = PAINT[1 - b.id % 2]
	if tiled.has(b.id):
		s.roof.assign(TILES[tiled[b.id]])
		s.thatch = false
	return s


## Whether it is winter: then no flowers grow at the windows (BuildingsView).
static var winter := false
## Houses with coloured glass in their windows (the same dictionary as HomeComforts.glazed).
static var glazed: Dictionary[int, bool] = {}
static var _coloured := false
## Houses with blue doors and shutters (the same dictionary as HomeComforts.painted).
static var painted: Dictionary[int, bool] = {}
const PAINT: Array[Color] = [Color("#2c56a6", 0.0), Color("#3a6cc0", 0.0)]
## Houses under a roof of glazed tiles, and its colour (the same dictionary as HomeComforts.roofs); TILES: in the order of HomeComforts.ROOFS.
static var tiled: Dictionary[int, int] = {}
const TILES: Array[Array] = [[Color("#c8452e", 0.0), Color("#d5553a", 0.0), Color("#b93a27", 0.0), Color("#dd6a48", 0.0)],
	[Color("#26436f", 0.0), Color("#2f5080", 0.0), Color("#203a61", 0.0), Color("#3a5f92", 0.0)],
	[Color("#3f7d5c", 0.0), Color("#4c8d69", 0.0), Color("#356c4f", 0.0), Color("#5d9e79", 0.0)]]
const PANES: Array[Color] = [Color("#5fb6b9", GLASS), Color("#e0a94a", GLASS), Color("#cf7a5e", GLASS), Color("#8fc4a4", GLASS)]


## The finished house as one mesh, shared by all that look the same.
static func finished(def: BuildingDef, b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var key := "%s %s %d %d %s %.1f" % [def.id, AnnexModels.has(def, b), look_of(b), b.base_height - b.ground_low, detail, alpha]
	if TownModels.has(def):
		key += " town%d" % TownModels.look_of(b)
	if tiled.has(b.id):
		key += " tiles%d" % tiled[b.id]
	if painted.has(b.id):
		key += " blue%d" % (b.id % 2)
	if winter:
		key += " winter"
	_coloured = glazed.has(b.id)
	if _coloured:
		key += " glass"
	if not _kept.has(key):
		if _kept.size() >= KEPT:
			_kept.clear()
		var m := MeshBuilder.new()
		var s := _look_with(def, b)
		if TownModels.has(def):
			TownModels.finished(m, s, TownModels.look_of(b), b, detail)
		else:
			_whole(m, def, b, s, detail)
		if s.annex:
			AnnexModels.ground(m, def, b, detail)
			AnnexModels.base(m, def, detail)
			for wall: int in 4:
				AnnexModels.wall(m, def, s, wall, detail, false)
			AnnexModels.roof(m, def, s, detail, 1.0)
		if alpha >= 0.0:
			for i: int in m.colors.size():
				m.colors[i].a = alpha
		_kept[key] = m.build()
	return _kept[key]


static func _whole(m: MeshBuilder, def: BuildingDef, b: Building, s: Look, detail: bool) -> void:
	var r := BuildingModels.covered(def)
	_ground(m, def, b, detail)
	_base(m, s, r, BASE, detail)
	_outside(m, s, r, detail)
	for wall: int in 4:
		_wall(m, def, s, wall, detail, false)
	_roof(m, def, s, detail, 1.0)


## Forgets the shared meshes.
static func clear() -> void:
	_kept.clear()
	BuildingModels._mirrors.clear()


## Pieces for looking inside, like BuildingModels.parts().
static func parts(def: BuildingDef, b: Building) -> Dictionary:
	_coloured = glazed.has(b.id)
	var s := _look_with(def, b)
	if TownModels.has(def):
		return TownModels.parts(s, TownModels.look_of(b), b)
	var r := BuildingModels.covered(def)
	var base := MeshBuilder.new()
	_ground(base, def, b, true)
	_base(base, s, r, BASE, true)
	_outside(base, s, r, true)
	if s.annex:
		AnnexModels.ground(base, def, b, true)
		AnnexModels.base(base, def, true)
	var from := base.colors.size()
	_inside(base, def, s, r)
	if s.annex:
		AnnexModels.inside(base, def, look_of(b))
	for i: int in range(from, base.colors.size()):
		base.colors[i].a = BuildingModels.INSIDE
	var walls: Array[ArrayMesh] = []
	for wall: int in 4:
		var m := MeshBuilder.new()
		_wall(m, def, s, wall, true, true)
		if s.annex:
			AnnexModels.wall(m, def, s, wall, true, true)
		walls.append(m.build())
	var roof := MeshBuilder.new()
	_roof(roof, def, s, true, 1.0)
	if s.annex:
		AnnexModels.roof(roof, def, s, true, 1.0)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


## A house being built.
static func site(def: BuildingDef, b: Building, progress: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var s := _look_with(def, b)
	if TownModels.has(def):
		_coloured = false
		TownModels.site(m, s, TownModels.look_of(b), b, progress)
		return m.build()
	var r := BuildingModels.covered(def)
	_ground(m, def, b, true)
	if s.annex:
		AnnexModels.site(m, def, b, s, progress)
	if progress < 0.15:
		_plot(m, r)
	else:
		_base(m, s, r, lerpf(0.3, BASE, clampf((progress - 0.15) / 0.1, 0.0, 1.0)), true)
	if progress >= 0.3:
		_frame(m, def, r, progress >= 0.45)
	if progress >= 0.58:
		for wall: int in 4:
			if wall == 1 or wall == 3 or progress >= 0.68:
				_wall(m, def, s, wall, true, false)
		_scaffold(m, def, r)
	if progress >= 0.78:
		_roof(m, def, s, true, clampf((progress - 0.68) / 0.3, 0.3, 0.8))
	return m.build()


static func chimney_top(def: BuildingDef) -> Vector3:
	if TownModels.has(def):
		return TownModels.chimney_top()
	var at := BuildingModels.hearth(def)
	return Vector3(at.x, _eave_y(def) + _roof_half(def) + 0.95, at.z)


## Height of the beds above the floor: upstairs in a large house.
static func bed_level(def: BuildingDef) -> float:
	if TownModels.has(def):
		return TownModels.UP - BuildingModels.FLOOR_Y
	return GALLERY - BuildingModels.FLOOR_Y if BuildingModels.bed_count(def) >= 6 else 0.0


# --- helpers -----------------------------------------------------------------------------------------------

static func _dice(def_size: int, salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = def_size * 1000 + salt
	return rng


static func _shade(c: Color, k: float) -> Color:
	return Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0), c.a)


## A flat piece on a wall: front, top, bottom and both sides (nobody sees its back).
static func _plate(m: MeshBuilder, f: Face, u0: float, u1: float, y0: float, y1: float, d0: float, d1: float, c: Color) -> void:
	var dark := _shade(c, 0.88)
	m.quad(f.at(u0, y0, d1), f.at(u1, y0, d1), f.at(u1, y1, d1), f.at(u0, y1, d1), f.n, dark)
	m.quad(f.at(u0, y1, d0), f.at(u1, y1, d0), f.at(u1, y1, d1), f.at(u0, y1, d1), Vector3.UP, c)
	m.quad(f.at(u0, y0, d0), f.at(u1, y0, d0), f.at(u1, y0, d1), f.at(u0, y0, d1), Vector3.DOWN, _shade(c, 0.7))
	m.quad(f.at(u0, y0, d0), f.at(u0, y0, d1), f.at(u0, y1, d1), f.at(u0, y1, d0), -f.u, dark)
	m.quad(f.at(u1, y0, d0), f.at(u1, y0, d1), f.at(u1, y1, d1), f.at(u1, y1, d0), f.u, dark)


static func _flat(m: MeshBuilder, f: Face, u0: float, u1: float, y0: float, y1: float, d: float, c: Color) -> void:
	m.quad(f.at(u0, y0, d), f.at(u1, y0, d), f.at(u1, y1, d), f.at(u0, y1, d), f.n, _shade(c, 0.88))


## Rough masonry: courses of stones in several greys, from the top down.
static func _stones(m: MeshBuilder, f: Face, half: float, y0: float, y1: float, d: float, course: float, rng: RandomNumberGenerator) -> void:
	var y := y1
	while y > y0 + 0.01:
		var low := maxf(y - course, y0)
		var u := -half
		while u < half - 0.01:
			var to := u + rng.randf_range(0.28, 0.6)
			if to > half - 0.2:
				to = half
			_flat(m, f, u, to, low, y, d, _shade(STONES[rng.randi() % STONES.size()], rng.randf_range(0.94, 1.06)))
			u = to
		y = low


static func _wall_top(def: BuildingDef) -> float:
	return BuildingModels.FLOOR_Y + def.wall_height


static func _out(def: BuildingDef) -> float:
	return OVERHANG if def.wall_height > 4.0 else 0.0


## Half the width of the roof, and the height of its lower edge.
static func _roof_half(def: BuildingDef) -> float:
	return BuildingModels.covered(def).size.x * 0.5 + _out(def) + EAVES


static func _eave_y(def: BuildingDef) -> float:
	return _wall_top(def) - 0.3


# --- outside -----------------------------------------------------------------------------------------------

## The levelled plot: beaten earth held by stones on the lower side.
static func _ground(m: MeshBuilder, def: BuildingDef, b: Building, detail: bool) -> void:
	var half := Vector2(def.plot()) * 0.5 - Vector2(0.05, 0.05)
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	if not detail:
		m.box(Vector3(-half.x, drop, -half.y), Vector3(half.x, SLAB - 0.02, half.y), STONES[0])
	m.quad(Vector3(-half.x, SLAB, -half.y), Vector3(half.x, SLAB, -half.y), Vector3(half.x, SLAB, half.y),
		Vector3(-half.x, SLAB, half.y), Vector3.UP, EARTH)
	if detail:
		var rng := _dice(def.plot().x, 1)
		for wall: int in 4:
			var f := Face.new(Rect2(-half, half * 2.0), wall)
			_stones(m, f, f.half, drop, SLAB, 0.0, 0.3, rng)


static func _base(m: MeshBuilder, s: Look, r: Rect2, top: float, detail: bool) -> void:
	var rng := _dice(s.size, 2)
	for wall: int in 4:
		var f := Face.new(r, wall)
		if detail:
			_stones(m, f, f.half + 0.07, SLAB, top, 0.07, 0.18, rng)
			# the ledge, and the inner side for looking inside
			_plate(m, f, -f.half - 0.07, f.half + 0.07, top - 0.02, top, -BuildingModels.WALL, 0.07, STONES[3])
			_flat(m, f.inner(), -f.half, f.half, SLAB, top, 0.0, STONES[1])
		else:
			_plate(m, f, -f.half - 0.07, f.half + 0.07, SLAB, top, -0.1, 0.07, STONES[1])


## Where the door is, along the front.
static func _door_u(s: Look) -> float:
	return [0.68, 0.85, 0.75][s.size]


## Things standing around the house: the step, a bench, firewood.
static func _outside(m: MeshBuilder, s: Look, r: Rect2, detail: bool) -> void:
	var f := Face.new(r, 2)
	var door := _door_u(s)
	var steps := 0.7 if s.size == 2 else 0.58
	_plate(m, f, door - steps, door + steps, SLAB, 0.15, 0.05, 0.42, STONES[3])
	_plate(m, f, door - steps + 0.1, door + steps - 0.1, 0.15, BuildingModels.FLOOR_Y, 0.05, 0.25, STONES[1])
	if s.porch == 2:
		# a wooden floor beside the step
		_plate(m, f, -f.half, door - steps, SLAB, 0.2, 0.07, 0.42, WOOD_LIGHT)
	if not detail:
		return
	if s.bench:
		for u: float in [-1.75, -0.8]:
			_plate(m, f, u, u + 0.08, SLAB, 0.5, 0.1, 0.4, WOOD)
		_plate(m, f, -1.85, -0.62, 0.48, 0.55, 0.08, 0.42, WOOD_LIGHT)
		_plate(m, f, -1.85, -0.62, 0.7, 0.92, 0.08, 0.13, WOOD_LIGHT)
	if s.lean_to:
		# split logs: their pale ends look outwards
		var side := Face.new(r, 0)
		for row: int in 5:
			for i: int in 9 - row:
				var u := 0.35 + i * 0.2 + row * 0.1
				_plate(m, side, u, u + 0.18, SLAB + row * 0.18, SLAB + row * 0.18 + 0.17, 0.08, 0.38, PALE if (i * 3 + row) % 4 else WOOD_LIGHT)


## One wall with everything on it. inside: also its inner side with beams and shelves.
static func _wall(m: MeshBuilder, def: BuildingDef, s: Look, wall: int, detail: bool, inside: bool) -> void:
	var r := BuildingModels.covered(def)
	var f := Face.new(r, wall)
	var top := _wall_top(def)
	var box := BuildingModels._wall_box(def, wall)
	m.box(Vector3(box.position.x, BuildingModels.FLOOR_Y, box.position.y), Vector3(box.end.x, top, box.end.y), s.plaster)
	var door := _door_u(s)
	if s.logs:
		_logs(m, f, top, detail)
	elif s.size == 2:
		_timber(m, s, f, BASE, STOREY, wall, detail)
		var up := Face.new(r, wall, OVERHANG)
		_plate(m, up, -up.half, up.half, STOREY, top, -OVERHANG - 0.02, 0.0, s.plaster)
		_timber(m, s, up, STOREY, top, wall, detail)
		if detail:
			for i: int in 9:
				var u := lerpf(-f.half + 0.1, f.half - 0.1, i / 8.0)
				_plate(m, f, u - 0.07, u + 0.07, STOREY - 0.16, STOREY, 0.0, OVERHANG + 0.05, s.timber)
		_large_windows(m, s, f, up, wall, detail)
	else:
		_timber(m, s, f, BASE, top, wall, detail)
	if s.size < 2:
		var w := 0.66 if s.size == 0 else 0.76
		if wall == 2:
			_window(m, f, -f.half * 0.48, 1.15, w, 0.85, s, not s.logs, detail)
		elif wall < 2:
			for u: float in [-f.half * 0.46, f.half * 0.46]:
				if not (wall == 0 and s.lean_to and u > 0.0) and not AnnexModels.hides(s.annex, wall, u):
					_window(m, f, u, 1.15, w, 0.85, s, not s.logs, detail)
	if wall == 2:
		_door(m, f, door, s, detail)
		_porch(m, f, s, top, detail)
	if wall == 0 and s.lean_to:
		_lean_to(m, f, detail)
	if (s.ivy or s.roses) and (wall == 0 or wall == 2):
		_climber(m, f, -1.0 if wall == 0 else 1.0, top, s.roses, detail)
	if inside:
		_inner_wall(m, def, s, f.inner(), wall, top)


static func _logs(m: MeshBuilder, f: Face, top: float, detail: bool) -> void:
	var course := 0.225 if detail else 0.45
	var y := BASE
	var i := 0
	while y < top - 0.05:
		var c := WOOD if i % 2 else WOOD_LIGHT
		# every other log sticks out at the corner, crossing those of the next wall
		var reach := f.half + (0.16 if (i % 2 == 0) == (absf(f.n.x) > 0.5) else 0.0)
		_plate(m, f, -reach, reach, y + 0.02, minf(y + course, top), 0.0, 0.09, _shade(c, 0.86 + 0.05 * (i % 3)))
		y += course
		i += 1


## The timber frame of one storey on a wall.
static func _timber(m: MeshBuilder, s: Look, f: Face, y0: float, y1: float, wall: int, detail: bool) -> void:
	var c := s.timber
	var h := f.half
	for side: float in [-1.0, 1.0]:
		_plate(m, f, minf(side * (h - 0.2), side * (h + 0.05)), maxf(side * (h - 0.2), side * (h + 0.05)), y0, y1, 0.0, 0.05, c)
	_plate(m, f, -h, h, y0, y0 + 0.14, 0.0, 0.045, c)
	_plate(m, f, -h, h, y1 - 0.18, y1, 0.0, 0.045, c)
	_plate(m, f, -0.08, 0.08, y0 + 0.14, y1 - 0.18, 0.0, 0.04, c)
	if not detail:
		return
	if wall == 3:
		for side: float in [-1.0, 1.0]:
			_plate(m, f, side * h * 0.45 - 0.07, side * h * 0.45 + 0.07, y0 + 0.14, y1 - 0.18, 0.0, 0.04, c)
			m.beam(f.at(side * (h - 0.2), y0 + 0.2, 0.0), f.at(side * h * 0.48, y1 - 0.25, 0.0), 0.13, c)
	elif wall < 2:
		for side: float in [-1.0, 1.0]:
			m.beam(f.at(side * (h - 0.12), y1 - 0.25, 0.0), f.at(side * (h - 0.5), y0 + 0.1, 0.0), 0.12, c)


static func _large_windows(m: MeshBuilder, s: Look, f: Face, up: Face, wall: int, detail: bool) -> void:
	if wall == 2:
		_window(m, f, -1.55, 1.05, 0.8, 1.0, s, true, detail)
		_window(m, f, 2.2, 1.05, 0.55, 1.0, s, true, detail)
		for u: float in [-1.95, 1.95]:
			_window(m, up, u, 3.45, 0.7, 0.95, s, true, detail)
		# the balcony with its door
		_window(m, up, 0.0, STOREY + 0.22, 0.8, 1.75, s, false, detail)
		_plate(m, up, -0.95, 0.95, STOREY + 0.05, STOREY + 0.15, 0.0, 0.5, s.timber)
		_plate(m, up, -0.95, 0.95, STOREY + 0.78, STOREY + 0.86, 0.43, 0.5, s.timber)
		if detail:
			for i: int in 8:
				var u := lerpf(-0.92, 0.86, i / 7.0)
				_plate(m, up, u, u + 0.06, STOREY + 0.15, STOREY + 0.78, 0.44, 0.49, s.timber)
			for u: float in [-0.95, 0.88]:
				_plate(m, up, u, u + 0.07, STOREY + 0.78, STOREY + 0.86, 0.05, 0.43, s.timber)
			_flowers(m, up, 0.0, STOREY + 0.8, 1.7, 0.5)
			# a lantern by the door
			_plate(m, f, -0.12, 0.0, 2.2, 2.26, 0.0, 0.26, IRON)
			_plate(m, f, -0.14, 0.02, 1.86, 2.08, 0.12, 0.28, LAMP)
			_plate(m, f, -0.16, 0.04, 2.08, 2.14, 0.1, 0.3, IRON)
	elif wall < 2:
		for u: float in [-1.65, 1.65]:
			if AnnexModels.hides(s.annex, wall, u):
				continue
			if s.bay and wall == 0 and u < 0.0:
				_bay(m, f, u, s, detail)
			else:
				_window(m, f, u, 1.05, 0.8, 1.0, s, true, detail)
			_window(m, up, u, 3.45, 0.75, 0.95, s, false, detail)
	else:
		_window(m, up, 0.95, 3.45, 0.7, 0.95, s, false, detail)


## A window: panes, frame and bars, shutters, a box with flowers.
static func _window(m: MeshBuilder, f: Face, u: float, y: float, w: float, h: float, s: Look, flowers: bool, detail: bool) -> void:
	var a := u - w * 0.5
	var b := u + w * 0.5
	var out := 0.05 if not s.logs else 0.1
	if _coloured:
		for i: int in 4:
			@warning_ignore("integer_division")
			_flat(m, f, u if i % 2 else a, b if i % 2 else u, y + h * 0.5 * (i / 2), y + h * 0.5 * (i / 2 + 1), out, PANES[(i + roundi(u * 2.0 + 20.0)) % 4])
	else:
		_flat(m, f, a, b, y, y + h, out, PANE)
	var shutter := w * 0.36
	var deep := 0.09 if not s.logs else 0.13
	_plate(m, f, a - 0.06 - shutter, a - 0.06, y - 0.02, y + h + 0.02, 0.0, deep, s.shutter)
	_plate(m, f, b + 0.06, b + 0.06 + shutter, y - 0.02, y + h + 0.02, 0.0, deep, s.shutter)
	if not detail:
		return
	var c := s.timber if not s.logs else TIMBER
	_plate(m, f, a - 0.07, a, y, y + h, 0.0, deep + 0.02, c)
	_plate(m, f, b, b + 0.07, y, y + h, 0.0, deep + 0.02, c)
	_plate(m, f, a - 0.1, b + 0.1, y + h, y + h + 0.1, 0.0, deep + 0.05, c)
	_plate(m, f, a - 0.1, b + 0.1, y - 0.08, y, 0.0, deep + 0.06, c)
	_plate(m, f, u - 0.03, u + 0.03, y, y + h, 0.0, deep, c)
	_plate(m, f, a, b, y + h * 0.5 - 0.03, y + h * 0.5 + 0.03, 0.0, deep - 0.01, c)
	for side: float in [a - 0.06 - shutter, b + 0.06]:
		for bar: float in [0.16, 0.78]:
			_plate(m, f, side + 0.02, side + shutter - 0.02, y + h * bar, y + h * bar + 0.07, 0.0, deep + 0.025, _shade(s.shutter, 0.8))
	if flowers:
		_plate(m, f, a - 0.04, b + 0.04, y - 0.24, y - 0.06, 0.0, 0.3, WOOD)
		_flowers(m, f, u, y - 0.06, w, 0.28)


static func _flowers(m: MeshBuilder, f: Face, u: float, y: float, w: float, d: float) -> void:
	if winter:
		_plate(m, f, u - w * 0.5, u + w * 0.5, y, y + 0.02, d - 0.18, d - 0.02, EARTH)
		return
	_plate(m, f, u - w * 0.5, u + w * 0.5, y, y + 0.08, d - 0.18, d - 0.02, GREEN)
	var n := roundi(w / 0.16)
	for i: int in n:
		var at := u - w * 0.5 + (i + 0.5) * w / n
		var high := 0.1 + 0.06 * (i % 2)
		_plate(m, f, at - 0.05, at + 0.05, y + high - 0.04, y + high + 0.06, d - 0.15 + 0.05 * (i % 3), d - 0.05 + 0.05 * (i % 3), PETALS[(i + roundi(u * 3.0) + 9) % PETALS.size()])


static func _door(m: MeshBuilder, f: Face, u: float, s: Look, detail: bool) -> void:
	var w := 0.44 if s.size < 2 else 0.56
	var low := BuildingModels.FLOOR_Y
	var high := low + 1.95
	var c := s.door if s.door.r >= 0.0 else WOOD if s.size < 2 else WOOD_LIGHT
	_plate(m, f, u - w, u + w, low, high, 0.0, 0.1, c)
	if not detail:
		return
	for side: float in [-1.0, 1.0]:
		_plate(m, f, u + side * (w + 0.07) - 0.07, u + side * (w + 0.07) + 0.07, low, high, 0.0, 0.14, s.timber)
	_plate(m, f, u - w - 0.2, u + w + 0.2, high, high + 0.14, 0.0, 0.17, s.timber)
	for i: int in range(1, 4):
		var at := u - w + i * w * 0.5
		_plate(m, f, at - 0.012, at + 0.012, low, high, 0.1, 0.106, _shade(c, 0.62))
	for y: float in [low + 0.35, high - 0.4]:
		_plate(m, f, u - w, u + w * 0.6, y, y + 0.07, 0.1, 0.125, IRON)
	_plate(m, f, u + w - 0.16, u + w - 0.09, low + 0.85, low + 1.02, 0.1, 0.16, IRON)


static func _porch(m: MeshBuilder, f: Face, s: Look, _top: float, detail: bool) -> void:
	if s.porch == 0:
		return
	var a := -f.half if s.porch == 2 else _door_u(s) - 0.75
	var b := f.half if s.porch == 2 else _door_u(s) + 0.75
	for i: int in 3:
		_plate(m, f, a - 0.08, b + 0.08, 2.6 - i * 0.12, 2.76 - i * 0.12, i * 0.2, i * 0.2 + 0.24, s.roof[i])
	for u: float in [a, b - 0.12]:
		_plate(m, f, u, u + 0.12, SLAB, 2.38, 0.3, 0.42, WOOD)
	if s.porch == 2 and detail:
		var end := _door_u(s) - 0.72
		_plate(m, f, end - 0.1, end, SLAB, 2.38, 0.3, 0.42, WOOD)
		_plate(m, f, a, end, 0.88, 0.96, 0.33, 0.41, WOOD)
		var n := roundi((end - a) / 0.25)
		for i: int in range(1, n):
			var u := lerpf(a, end, float(i) / n)
			_plate(m, f, u - 0.03, u + 0.03, 0.2, 0.88, 0.34, 0.4, WOOD_LIGHT)


static func _lean_to(m: MeshBuilder, f: Face, detail: bool) -> void:
	for i: int in 3:
		_plate(m, f, 0.2, 2.25, 1.86 - i * 0.12, 1.98 - i * 0.12, i * 0.17, i * 0.17 + 0.2, _shade(WOOD, 1.0 - 0.08 * (i % 2)))
	if detail:
		for u: float in [0.25, 2.1]:
			_plate(m, f, u, u + 0.1, SLAB, 1.64, 0.32, 0.42, TIMBER)


## A window standing out from the wall, with its own small roof.
static func _bay(m: MeshBuilder, f: Face, u: float, s: Look, detail: bool) -> void:
	_plate(m, f, u - 0.75, u + 0.75, SLAB, 0.95, 0.0, 0.36, STONES[1])
	_plate(m, f, u - 0.7, u + 0.7, 0.95, 2.15, 0.0, 0.3, PANE)
	for i: int in 3:
		_plate(m, f, u - 0.85 + i * 0.12, u + 0.85 - i * 0.12, 2.15 + i * 0.13, 2.28 + i * 0.13, 0.0, 0.42 - i * 0.12, s.roof[i])
	if detail:
		for i: int in 5:
			var at := lerpf(u - 0.7, u + 0.62, i / 4.0)
			_plate(m, f, at, at + 0.08, 0.95, 2.15, 0.0, 0.35, s.timber)
		for y: float in [0.95, 1.5, 2.07]:
			_plate(m, f, u - 0.7, u + 0.7, y, y + 0.07, 0.0, 0.34, s.timber)


## Ivy or roses climbing from the ground at a corner; side: at which end of the wall.
static func _climber(m: MeshBuilder, f: Face, side: float, top: float, roses: bool, detail: bool) -> void:
	var rng := _dice(3 if roses else 4, 3 + roundi(side))
	var n := 46 if detail else 12
	var size := 0.2 if detail else 0.42
	for i: int in n:
		var t := float(i) / n
		var y := lerpf(SLAB, top - 0.25, t)
		var spread := lerpf(0.75, 0.3, t)
		var u := side * (f.half + 0.02 - rng.randf() * spread - size * 0.5)
		var d := rng.randf_range(0.1, 0.19)
		var s := size * rng.randf_range(0.7, 1.2) * 0.5
		_plate(m, f, u - s, u + s, y, y + s * 2.0, 0.0, d, GREEN if i % 3 else GREEN_DARK)
		if roses and detail and not winter and i % 3 == 0:
			_plate(m, f, u - 0.05, u + 0.05, y + s, y + s + 0.1, d, d + 0.05, PETALS[1] if i % 2 else PETALS[2])


## The roof with gables, dormers and chimneys. share: how much of it is covered already, from the eaves up.
static func _roof(m: MeshBuilder, def: BuildingDef, s: Look, detail: bool, share: float) -> void:
	var r := BuildingModels.covered(def)
	var out := _out(def)
	var top := _wall_top(def)
	var half := _roof_half(def)
	var low := _eave_y(def)
	_slopes(m, s, half, low, r.size.y * 0.5 + 0.35 + out, r.get_center().y, 1.0, detail, share, _dice(s.size, 5))
	for wall: int in [2, 3]:
		_gable(m, s, Face.new(r, wall, out), top, detail)
	if share < 0.7:
		return
	var at := BuildingModels.hearth(def)
	_chimney(m, Vector2(at.x, at.z), low + half - absf(at.x) - 0.3, low + half + 0.7, detail)
	if share < 1.0:
		return
	if s.size >= 1:
		_dormer(m, s, r.get_center().y - 1.15, 1.0, half, low, detail)
	if s.size == 2:
		_dormer(m, s, r.get_center().y + 1.0, -1.0, half, low, detail)
		_chimney(m, Vector2(-at.x, r.get_center().y - 1.7), low + half - absf(at.x) - 0.3, low + half + 0.5, detail)


## Both slopes of a stepped roof whose ridge runs along z. half: half its width; pitch: rise per metre.
static func _slopes(m: MeshBuilder, s: Look, half: float, low: float, length: float, z: float, pitch: float, detail: bool,
		share: float, rng: RandomNumberGenerator, row := 0.2) -> void:
	var step := row if detail else 0.5
	var run := step / pitch
	var layers := ceili(half / run)
	for i: int in layers:
		if i >= layers * share:
			break
		var y0 := low + i * step
		var y1 := y0 + step
		for side: float in [-1.0, 1.0]:
			var x0 := half - i * run
			var x1 := maxf(x0 - run, 0.0)
			var x2 := maxf(x0 - run - 0.22, 0.0)
			var n := Vector3(side, 0, 0)
			var from := -length
			while from < length - 0.01:
				var to := length
				var c := _shade(s.roof[0], 1.0 - 0.06 * (i % 2))
				var bulge := 0.0
				if detail:
					to = from + rng.randf_range(0.4, 0.95)
					if to > length - 0.3:
						to = length
					c = _shade(s.roof[rng.randi() % s.roof.size()], rng.randf_range(0.96, 1.04))
					bulge = rng.randf_range(0.0, 0.09) if s.thatch else 0.0
				var edge := x0 + bulge
				m.quad(Vector3(side * edge, y1, z + from), Vector3(side * edge, y1, z + to), Vector3(side * x1, y1, z + to),
					Vector3(side * x1, y1, z + from), Vector3.UP, c)
				m.quad(Vector3(side * edge, y0, z + from), Vector3(side * edge, y0, z + to), Vector3(side * edge, y1, z + to),
					Vector3(side * edge, y1, z + from), n, _shade(c, 0.86))
				if bulge > 0.0:
					# behind it, where its neighbour stands out less
					m.quad(Vector3(side * x0, y0, z + from), Vector3(side * x0, y0, z + to), Vector3(side * x0, y1, z + to),
						Vector3(side * x0, y1, z + from), n, _shade(c, 0.8))
				from = to
			var under := _shade(s.roof[2], 0.6)
			if detail:
				m.quad(Vector3(side * x0, y0, z - length), Vector3(side * x0, y0, z + length), Vector3(side * x2, y0, z + length),
					Vector3(side * x2, y0, z - length), Vector3.DOWN, under)
			for way: float in [-1.0, 1.0]:
				m.quad(Vector3(side * x0, y0, z + way * length), Vector3(side * x0, y1, z + way * length), Vector3(side * x2, y1, z + way * length),
					Vector3(side * x2, y0, z + way * length), Vector3(0, 0, way), _shade(s.roof[i % 3], 0.88))
	var ridge := low + layers * step
	if share >= 1.0:
		m.box(Vector3(-0.16, ridge - 0.12, z - length - 0.03), Vector3(0.16, ridge + 0.06, z + length + 0.03), _shade(s.roof[2], 0.95), true)


## The wall under the roof at the front or back, with a small window.
static func _gable(m: MeshBuilder, s: Look, f: Face, top: float, detail: bool, window := true) -> void:
	var h := f.half
	for d: float in [0.0, -BuildingModels.WALL]:
		m.quad(f.at(-h, top, d), f.at(h, top, d), f.at(0, top + h, d), f.at(0, top + h, d), f.n if d == 0.0 else -f.n, _shade(s.plaster, 0.88))
	if s.logs:
		var y := top
		var i := 0
		while y < top + h - 0.3:
			var w := h - (y - top) - 0.1
			_plate(m, f, -w, w, y + 0.02, y + (0.225 if detail else 0.45), 0.0, 0.08, _shade(WOOD if i % 2 else WOOD_LIGHT, 0.9))
			y += 0.225 if detail else 0.45
			i += 1
	else:
		_plate(m, f, -h * 0.42 - 0.07, -h * 0.42 + 0.07, top, top + h * 0.6, 0.0, 0.04, s.timber)
		_plate(m, f, h * 0.42 - 0.07, h * 0.42 + 0.07, top, top + h * 0.6, 0.0, 0.04, s.timber)
		_plate(m, f, -0.07, 0.07, top + h * 0.6, top + h * 0.95, 0.0, 0.04, s.timber)
		_plate(m, f, -h * 0.42, h * 0.42, top + h * 0.56, top + h * 0.56 + 0.13, 0.0, 0.045, s.timber)
	if not window:
		return
	var high := 0.6
	var y0 := top + h * 0.56 - high - 0.1
	if s.size == 0:
		_flat(m, f, -0.25, 0.25, y0, y0 + high, 0.1, PANE)
		if detail:
			for side: float in [-0.29, 0.29]:
				_plate(m, f, side - 0.05, side + 0.05, y0 - 0.05, y0 + high + 0.05, 0.0, 0.13, TIMBER)
			for y: float in [y0 - 0.08, y0 + high]:
				_plate(m, f, -0.36, 0.36, y, y + 0.09, 0.0, 0.14, TIMBER)
	else:
		_window(m, f, 0.0, y0, 0.6, high, s, false, detail)


static func _chimney(m: MeshBuilder, at: Vector2, y0: float, y1: float, detail: bool) -> void:
	var half := 0.31
	var r := Rect2(at.x - half, at.y - half, half * 2.0, half * 2.0)
	if detail:
		var rng := _dice(9, 9)
		for wall: int in 4:
			_stones(m, Face.new(r, wall), half, y0, y1, 0.0, 0.2, rng)
	else:
		m.box(Vector3(at.x - half, y0, at.y - half), Vector3(at.x + half, y1, at.y + half), STONES[1])
	m.box(Vector3(at.x - half - 0.07, y1, at.y - half - 0.07), Vector3(at.x + half + 0.07, y1 + 0.16, at.y + half + 0.07), STONES[3], true)
	m.quad(Vector3(at.x - 0.17, y1 + 0.165, at.y - 0.17), Vector3(at.x + 0.17, y1 + 0.165, at.y - 0.17), Vector3(at.x + 0.17, y1 + 0.165, at.y + 0.17),
		Vector3(at.x - 0.17, y1 + 0.165, at.y + 0.17), Vector3.UP, HOLE)


## A window with its own little roof on the slope.
static func _dormer(m: MeshBuilder, s: Look, z: float, side: float, half: float, low: float, detail: bool) -> void:
	var x := half - 0.75
	var y0 := low + 0.6
	var y1 := low + 1.85
	var inner := maxf(half - 2.7, 0.1)
	m.box(Vector3(minf(side * inner, side * x), y0, z - 0.55), Vector3(maxf(side * inner, side * x), y1, z + 0.55), s.plaster)
	var step := 0.16 if detail else 0.27
	for i: int in ceili(0.8 / step):
		var h := 0.8 - i * step
		m.box(Vector3(minf(side * inner, side * (x + 0.2)), y1 - 0.1 + i * step, z - h), Vector3(maxf(side * inner, side * (x + 0.2)), y1 - 0.1 + (i + 1) * step, z + h),
			_shade(s.roof[i % s.roof.size()], 1.0), true)
	var f := Face.new(Rect2(-x, z - 0.55, x * 2.0, 1.1), 0 if side > 0.0 else 1)
	_flat(m, f, -0.27, 0.27, y0 + 0.38, y0 + 1.05, 0.03, PANE)
	if detail:
		for u: float in [-0.5, 0.5, -0.31, 0.31]:
			_plate(m, f, u - 0.05, u + 0.05, y0, y1 - 0.1, 0.0, 0.06, s.timber)
		_plate(m, f, -0.36, 0.36, y0 + 0.28, y0 + 0.38, 0.0, 0.1, s.timber)
		_plate(m, f, -0.03, 0.03, y0 + 0.38, y0 + 1.05, 0.0, 0.06, s.timber)


# --- inside ------------------------------------------------------------------------------------------------

static func _inner_wall(m: MeshBuilder, def: BuildingDef, s: Look, f: Face, wall: int, top: float) -> void:
	var from := m.colors.size()
	var c := s.timber if not s.logs else TIMBER
	for u: float in [-f.half + 0.08, 0.0, f.half - 0.08]:
		_plate(m, f, u - 0.08, u + 0.08, BASE, top, 0.0, 0.04, c)
	_plate(m, f, -f.half, f.half, top - 0.15, top, 0.0, 0.06, c)
	if s.size == 2:
		_plate(m, f, -f.half, f.half, STOREY - 0.1, STOREY + 0.05, 0.0, 0.05, c)
	var panes: Array[Vector2] = []
	if wall < 2:
		panes = [Vector2(-f.half * 0.5, 1.15), Vector2(f.half * 0.5, 1.15)]
		if s.size == 2:
			panes.append_array([Vector2(-1.65, 3.45), Vector2(1.65, 3.45)])
	elif wall == 2:
		panes = [Vector2(-f.half * 0.5, 1.15)]
		_plate(m, f, _door_u(s) - 0.45, _door_u(s) + 0.45, BuildingModels.FLOOR_Y, 2.2, 0.0, 0.06, WOOD)
	for p: Vector2 in panes:
		if wall == 0 and s.lean_to and p.x > 0.0 or AnnexModels.hides(s.annex, wall, p.x):
			continue
		_plate(m, f, p.x - 0.42, p.x + 0.42, p.y - 0.07, p.y + 0.92, 0.0, 0.05, c)
		for a: float in [-0.34, 0.03]:
			for y: float in [0.0, 0.45]:
				_flat(m, f, p.x + a, p.x + a + 0.31, p.y + y, p.y + y + 0.4, 0.06, Color("#a9c3d1", 0.0))
	if wall == 3:
		# shelves with pots over the beds
		var y := 1.65 + bed_level(def)
		for u: float in [-f.half * 0.5, f.half * 0.5]:
			_plate(m, f, u - 0.6, u + 0.6, y, y + 0.06, 0.0, 0.28, WOOD_LIGHT)
			for i: int in 4:
				_plate(m, f, u - 0.5 + i * 0.27, u - 0.32 + i * 0.27, y + 0.06, y + 0.2 + 0.05 * (i % 2), 0.05, 0.22, [PALE, STONES[3], Color("#cf6a45", 0.0), LINEN][i])
	for i: int in range(from, m.colors.size()):
		m.colors[i].a = BuildingModels.INSIDE


static func _inside(m: MeshBuilder, def: BuildingDef, s: Look, r: Rect2) -> void:
	var y := BuildingModels.FLOOR_Y
	var a := r.position + Vector2(BuildingModels.WALL, BuildingModels.WALL)
	var b := r.end - Vector2(BuildingModels.WALL, BuildingModels.WALL)
	_planks(m, a, b, y + 0.02)
	_hearth(m, BuildingModels.hearth(def), b.x)
	# the table with its benches and dishes
	var t := BuildingModels._table(def)
	m.box(Vector3(t.x - 0.85, 0.92, t.y - 0.38), Vector3(t.x + 0.85, 1.0, t.y + 0.38), PALE, true)
	for x: float in [-0.72, 0.6]:
		m.box(Vector3(t.x + x, y, t.y - 0.28), Vector3(t.x + x + 0.12, 0.92, t.y + 0.28), WOOD)
	for side: float in [-1.0, 1.0]:
		var z := t.y + side * 0.75
		m.box(Vector3(t.x - 0.85, 0.6, z - 0.15), Vector3(t.x + 0.85, 0.68, z + 0.15), WOOD_LIGHT, true)
		for x: float in [-0.75, 0.65]:
			m.box(Vector3(t.x + x, y, z - 0.12), Vector3(t.x + x + 0.1, 0.6, z + 0.12), WOOD)
	m.box(Vector3(t.x - 0.15, 1.0, t.y - 0.12), Vector3(t.x + 0.15, 1.12, t.y + 0.12), Color("#cf6a45"))
	for x: float in [-0.55, 0.5]:
		m.box(Vector3(t.x + x - 0.1, 1.0, t.y - 0.1), Vector3(t.x + x + 0.1, 1.03, t.y + 0.1), LINEN)
	# a chest by the front wall, a rug by the door
	m.box(Vector3(a.x + 0.05, y, b.y - 0.55), Vector3(a.x + 0.85, 0.72, b.y - 0.08), WOOD)
	m.box(Vector3(a.x + 0.02, 0.72, b.y - 0.58), Vector3(a.x + 0.88, 0.86, b.y - 0.05), WOOD_LIGHT, true)
	m.box(Vector3(a.x + 0.4, 0.6, b.y - 0.6), Vector3(a.x + 0.52, 0.76, b.y - 0.54), QUILT[1])
	var rug := Vector2(b.x - 0.65, t.y + 0.55)
	for i: int in 5:
		m.box(Vector3(rug.x - 0.5, y + 0.02, rug.y - 0.4 + i * 0.2), Vector3(rug.x + 0.5, y + 0.05, rug.y - 0.2 + i * 0.2), QUILT[[0, 4, 1, 4, 0][i]])
	if s.size == 2:
		_gallery(m, a, b)
	_beds(m, def, r, bed_level(def))


## The fireplace with its fire, against the wall at x = wall.
static func _hearth(m: MeshBuilder, at: Vector3, wall: float) -> void:
	var y := BuildingModels.FLOOR_Y
	m.box(Vector3(at.x - 0.4, y, at.z - 0.6), Vector3(wall, 0.42, at.z + 0.6), STONES[0])
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(at.x - 0.3, 0.42, at.z + side * 0.45 - 0.13), Vector3(wall, 1.2, at.z + side * 0.45 + 0.13), STONES[1])
	m.box(Vector3(at.x - 0.36, 1.2, at.z - 0.64), Vector3(wall, 1.34, at.z + 0.64), WOOD, true)
	m.box(Vector3(at.x - 0.2, 1.34, at.z - 0.42), Vector3(wall, 2.1, at.z + 0.42), STONES[3])
	m.box(Vector3(wall - 0.06, 0.42, at.z - 0.32), Vector3(wall - 0.02, 1.2, at.z + 0.32), HOLE)
	for i: int in 3:
		m.box(Vector3(at.x - 0.12, 0.42, at.z - 0.25 + i * 0.18), Vector3(at.x + 0.2, 0.54, at.z - 0.13 + i * 0.18), WOOD)
	m.box(Vector3(at.x - 0.05, 0.54, at.z - 0.2), Vector3(at.x + 0.15, 0.74, at.z + 0.2), Color("#e8762c"))
	m.box(Vector3(at.x, 0.7, at.z - 0.1), Vector3(at.x + 0.1, 0.95, at.z + 0.1), Color("#ffd05a"))


static func _planks(m: MeshBuilder, a: Vector2, b: Vector2, y: float) -> void:
	for i: int in ceili((b.x - a.x) / 0.3):
		var x := a.x + i * 0.3
		m.quad(Vector3(x, y, a.y), Vector3(minf(x + 0.3, b.x), y, a.y), Vector3(minf(x + 0.3, b.x), y, b.y), Vector3(x, y, b.y), Vector3.UP,
			_shade(WOOD, [0.96, 1.06, 0.9, 1.02][i % 4]))


## Upstairs: a floor for the beds over the back of the room, a railing and the stairs.
static func _gallery(m: MeshBuilder, a: Vector2, b: Vector2) -> void:
	var edge := a.y + BuildingModels.BED_LENGTH + 0.45
	m.box(Vector3(a.x, GALLERY - 0.18, a.y), Vector3(b.x, GALLERY - 0.01, edge), WOOD, true)
	_planks(m, a, Vector2(b.x, edge), GALLERY + 0.005)
	for x: float in [a.x + 1.0, 0.0, b.x - 0.12]:
		m.box(Vector3(x, BuildingModels.FLOOR_Y, edge - 0.14), Vector3(x + 0.12, GALLERY - 0.18, edge - 0.02), TIMBER)
	m.box(Vector3(a.x + 0.9, GALLERY + 0.75, edge - 0.09), Vector3(b.x, GALLERY + 0.83, edge - 0.02), WOOD_LIGHT, true)
	for i: int in 14:
		var x := lerpf(a.x + 0.9, b.x - 0.07, i / 13.0)
		m.box(Vector3(x, GALLERY, edge - 0.08), Vector3(x + 0.06, GALLERY + 0.75, edge - 0.03), WOOD_LIGHT)
	var steps := 10
	for i: int in steps:
		var h := lerpf(GALLERY, BuildingModels.FLOOR_Y, (i + 1.0) / (steps + 1.0))
		var z := edge + i * 0.24
		m.box(Vector3(a.x + 0.02, h - 0.1, z), Vector3(a.x + 0.82, h, z + 0.28), WOOD_LIGHT, true)
	m.beam(Vector3(a.x + 0.84, GALLERY - 0.15, edge), Vector3(a.x + 0.84, BuildingModels.FLOOR_Y + 0.05, edge + steps * 0.24), 0.1, WOOD)
	# chests and a barrel under it
	for i: int in 3:
		var x := a.x + 1.4 + i * 1.2
		m.box(Vector3(x, BuildingModels.FLOOR_Y, a.y + 0.1), Vector3(x + 0.8, 0.8, a.y + 0.65), WOOD if i % 2 else WOOD_LIGHT)
		m.box(Vector3(x - 0.02, 0.62, a.y + 0.08), Vector3(x + 0.82, 0.68, a.y + 0.67), IRON)


## The parents' wide bed and one for each of the others, under patchwork quilts.
static func _beds(m: MeshBuilder, def: BuildingDef, r: Rect2, up: float) -> void:
	var count := BuildingModels.bed_count(def)
	var pitch := r.size.x / count
	var back := r.position.y + BuildingModels.WALL
	var length := BuildingModels.BED_LENGTH
	var w := minf(pitch * 0.5 - 0.06, 0.42)
	var i := 0
	while i < count:
		var wide := 2 if i == 0 and count > 1 else 1
		var x0 := r.position.x + pitch * (i + 0.5) - w
		var x1 := r.position.x + pitch * (i + wide - 0.5) + w
		if i == 0:
			x0 = maxf(x0, r.position.x + BuildingModels.WALL)
		var floor_y := BuildingModels.FLOOR_Y + up
		m.box(Vector3(x0, floor_y, back), Vector3(x1, floor_y + 0.35, back + length), WOOD_LIGHT)
		m.box(Vector3(x0 - 0.02, floor_y, back), Vector3(x1 + 0.02, floor_y + 0.75, back + 0.07), WOOD)
		m.box(Vector3(x0 - 0.02, floor_y, back + length), Vector3(x1 + 0.02, floor_y + 0.62, back + length + 0.07), WOOD)
		for k: int in wide:
			var mid := r.position.x + pitch * (i + k + 0.5)
			m.box(Vector3(mid - w + 0.08, floor_y + 0.35, back + 0.1), Vector3(mid + w - 0.08, floor_y + 0.39, back + 0.5), LINEN)
		var y := floor_y + 0.54
		m.box(Vector3(x0 - 0.01, floor_y + 0.3, back + 0.6), Vector3(x1 + 0.01, y, back + length + 0.01), QUILT[i % QUILT.size()])
		var columns := 5 if wide == 2 else 3
		for cx: int in columns:
			for cz: int in 4:
				m.quad(Vector3(lerpf(x0, x1, float(cx) / columns), y + 0.004, back + 0.6 + cz * 0.3), Vector3(lerpf(x0, x1, (cx + 1.0) / columns), y + 0.004, back + 0.6 + cz * 0.3),
					Vector3(lerpf(x0, x1, (cx + 1.0) / columns), y + 0.004, back + 0.9 + cz * 0.3), Vector3(lerpf(x0, x1, float(cx) / columns), y + 0.004, back + 0.9 + cz * 0.3),
					Vector3.UP, QUILT[(i + cx * 2 + cz * 3) % QUILT.size()])
		i += wide


# --- construction ------------------------------------------------------------------------------------------

## Stakes and a rope around the plot, stones and planks waiting.
static func _plot(m: MeshBuilder, r: Rect2) -> void:
	var c: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i: int in 4:
		var a := c[i]
		var b := c[(i + 1) % 4]
		m.box(Vector3(a.x - 0.07, SLAB, a.y - 0.07), Vector3(a.x + 0.07, 0.95, a.y + 0.07), WOOD)
		var last := Vector3(a.x, 0.82, a.y)
		for k: int in range(1, 7):
			var t := k / 6.0
			var p := Vector3(lerpf(a.x, b.x, t), 0.82 - 0.9 * t * (1.0 - t), lerpf(a.y, b.y, t))
			m.beam(last, p, 0.05, ROPE)
			last = p
	var rng := _dice(1, 11)
	for i: int in 9:
		var x := r.end.x - 1.3 + (i % 3) * 0.32
		@warning_ignore("integer_division")
		var z := r.end.y - 1.2 + (i / 3 % 2) * 0.32
		var y := SLAB if i < 6 else SLAB + 0.24
		m.box(Vector3(x, y, z), Vector3(x + 0.3, y + 0.24, z + 0.3), _shade(STONES[i % STONES.size()], rng.randf_range(0.9, 1.05)))
	for i: int in 4:
		m.box(Vector3(r.position.x + 0.5, SLAB + i * 0.07, r.position.y + 0.6), Vector3(r.position.x + 2.6, SLAB + 0.06 + i * 0.07, r.position.y + 1.1 - i * 0.05), PALE)


## Posts, braces and plates; rafters too when the walls' tops are joined.
static func _frame(m: MeshBuilder, def: BuildingDef, r: Rect2, rafters: bool) -> void:
	var top := _wall_top(def)
	var levels: Array[float] = [top]
	if _out(def) > 0.0:
		levels.append(STOREY)
	for wall: int in 4:
		var f := Face.new(r, wall)
		for y: float in levels:
			m.beam(f.at(-f.half, y - 0.1, -0.09), f.at(f.half, y - 0.1, -0.09), 0.17, WOOD)
		for t: float in [-1.0, -0.33, 0.33]:
			m.beam(f.at(t * (f.half - 0.09), BASE - 0.05, -0.09), f.at(t * (f.half - 0.09), top - 0.1, -0.09), 0.17, WOOD_LIGHT)
		m.beam(f.at(-f.half + 0.1, BASE, -0.09), f.at(-f.half * 0.35, top - 0.2, -0.09), 0.11, WOOD_LIGHT)
		m.beam(f.at(f.half - 0.1, BASE, -0.09), f.at(f.half * 0.35, top - 0.2, -0.09), 0.11, WOOD_LIGHT)
	if not rafters:
		return
	var half := r.size.x * 0.5 + _out(def)
	for i: int in 5:
		var z := lerpf(r.position.y + 0.1, r.end.y - 0.1, i / 4.0)
		for side: float in [-1.0, 1.0]:
			m.beam(Vector3(side * (half + 0.15), top - 0.2, z), Vector3(0, top + half - 0.05, z), 0.13, WOOD_LIGHT)
		m.beam(Vector3(-half * 0.5, top + half * 0.45, z), Vector3(half * 0.5, top + half * 0.45, z), 0.11, WOOD)
	m.beam(Vector3(0, top + half - 0.1, r.position.y), Vector3(0, top + half - 0.1, r.end.y), 0.14, WOOD)


## Poles, walkways and a ladder at the front and one side.
static func _scaffold(m: MeshBuilder, def: BuildingDef, r: Rect2) -> void:
	var top := _wall_top(def)
	for wall: int in [2, 1]:
		var f := Face.new(r, wall)
		for t: float in [-1.0, 0.0, 1.0]:
			m.beam(f.at(t * f.half, SLAB, 0.4), f.at(t * f.half, top + 0.5, 0.4), 0.08, WOOD)
		var y := 1.9
		while y < top + 0.2:
			_plate(m, f, -f.half - 0.1, f.half + 0.1, y, y + 0.06, 0.12, 0.45, PALE)
			m.beam(f.at(-f.half, y + 0.55, 0.4), f.at(f.half, y + 0.55, 0.4), 0.05, WOOD_LIGHT)
			y += 1.7
		m.beam(f.at(-f.half, SLAB, 0.42), f.at(0, 1.9, 0.42), 0.06, WOOD_LIGHT)
	var front := Face.new(r, 2)
	for u: float in [-0.75, -0.35]:
		m.beam(front.at(u, SLAB, 0.44), front.at(u, 2.3, 0.44), 0.06, WOOD_LIGHT)
	for i: int in 7:
		m.beam(front.at(-0.75, 0.35 + i * 0.28, 0.44), front.at(-0.35, 0.35 + i * 0.28, 0.44), 0.045, WOOD_LIGHT)
