class_name ShoreFace
extends RefCounted
## A shipyard at the shore: its back is on the land, its front (the +z side) at deep water, and a slipway runs down its
## middle into the sea. On a beach the ground itself is levelled and slopes to the water; beside a stone quay the yard is
## paved on the level of that quay (Building.paved) and may stand over the water.
## Rows and u as in RockFace. z = metres from the middle of the yard towards the water.

## Rows from the back that must be land on a beach.
const LAND := 9
## Rows in all.
const DEEP := 14
## The slipway's cells across the yard: from this u on, so many.
const LANE := 5
const LANE_WIDE := 6
## How much higher or lower than the yard the ground under it may be (steps).
const MAX_CUT := 9
const MAX_FILL := 5
## Deepest water a paved yard may stand in (steps).
const MAX_DEEP := 22
## The middle of a ship on the stocks (z), and the middle of the nearest place where it can float.
const STOCKS := -0.6
const FLOAT_FROM := 13
const FLOAT_TO := 34
## Water a cutter needs, with some to spare (m), half its length and width (cells).
const DEPTH := 1.5
const HALF_LONG := 6
const HALF_WIDE := 3


## What a yard at a place would be like.
class Site:
	extends RefCounted
	var problem := BuildingSystem.Problem.NO_SHORE
	var paved := false
	## Level of its ground (steps).
	var ground := 0
	## Cells that stay water: for each row a bit for every column (empty = none).
	var wet: Array[int] = []
	## Where the launched ship comes to rest: z of its middle.
	var afloat := 0


static func cell_at(rect: Rect2i, rotation: int, u: int, row: int) -> Vector2i:
	return RockFace.cell_at(rect, rotation, u, row)


## Height of the slipway over the water at z, for a yard so high above the water (m).
static func slip_y(high: float, z: float) -> float:
	return lerpf(high + 0.3, 0.1, (z + 6.5) / 13.5)


## A place in the yard (x across, z towards the water, from its middle) in metres on the map.
static func at(b: Building, x: float, z: float) -> Vector2:
	return Vector2(b.origin) + Vector2(b.size) * 0.5 + Vector2(x, z).rotated(-b.rotation * PI * 0.5)


static func survey(sim: Simulation, rect: Rect2i, rotation: int) -> Site:
	var s := Site.new()
	var map := sim.region
	var wide := RockFace._width(rect, rotation)
	var deep := RockFace._depth(rect, rotation)
	@warning_ignore("integer_division")
	var mid := wide / 2
	# the quick answers first: water before the front, a way in at the back
	var door := cell_at(rect, rotation, mid, -1)
	if not _open_water(sim, cell_at(rect, rotation, mid, deep)) or not _open_water(sim, cell_at(rect, rotation, mid, deep + 6)) \
			or not map.in_bounds(door.x, door.y) or not sim.paths.can_stand(door.x, door.y):
		return s
	var quay := _quay_beside(sim, rect)
	s.paved = quay > 0
	var heights: Array[int] = []
	for row: int in deep:
		for u: int in wide:
			var p := cell_at(rect, rotation, u, row)
			if not map.in_bounds(p.x, p.y):
				return s
			if map.is_water(p.x, p.y):
				s.wet.resize(deep)
				s.wet[row] |= 1 << u
				if (not s.paved and row < LAND) or map.water_level - map.height(p.x, p.y) > MAX_DEEP:
					return s
			elif row < LAND:
				heights.append(map.height(p.x, p.y))
	if s.paved:
		s.ground = quay
	else:
		heights.sort()
		@warning_ignore("integer_division")
		s.ground = clampi(heights[heights.size() / 2], map.water_level + 2, map.water_level + 5)
		if s.ground - heights[0] > MAX_FILL:
			return s
	if absi(map.height(door.x, door.y) - s.ground) > 5:
		s.problem = BuildingSystem.Problem.STEEP
		return s
	for row: int in deep:
		for u: int in wide:
			var p := cell_at(rect, rotation, u, row)
			if not map.is_water(p.x, p.y) and map.height(p.x, p.y) - s.ground > MAX_CUT:
				s.problem = BuildingSystem.Problem.STEEP
				return s
	s.afloat = float_place(sim, rect, rotation)
	if s.afloat and _reaches_sea(sim, rect, rotation, s.afloat):
		s.problem = BuildingSystem.Problem.NONE
	return s


## Level of a stone quay right beside the yard, in steps (0 = none).
static func _quay_beside(sim: Simulation, rect: Rect2i) -> int:
	if sim.roads.decks.is_empty():
		return 0
	var around := rect.grow(1)
	for z: int in range(around.position.y, around.end.y):
		for x: int in range(around.position.x, around.end.x):
			if rect.has_point(Vector2i(x, z)) or not sim.region.in_bounds(x, z):
				continue
			var cell := sim.region.index(x, z)
			var kind: int = sim.roads.kinds.get(cell, RoadSystem.Kind.NONE)
			if RoadSystem.is_quay(kind) and sim.roads.decks[cell] == sim.roads.level_of(kind):
				return roundi(sim.roads.decks[cell] / 100.0 / RegionMap.HEIGHT_STEP)
	return 0


## From there the ship can sail out to the open sea.
static func _reaches_sea(sim: Simulation, rect: Rect2i, rotation: int, afloat: int) -> bool:
	var p := Vector2(rect.position) + Vector2(rect.size) * 0.5 + Vector2(0, afloat).rotated(-rotation * PI * 0.5)
	return sim.fleet.chart().point_near(p).x >= 0


## The nearest z where the whole ship floats, with free water all the way there (0 = none).
static func float_place(sim: Simulation, rect: Rect2i, rotation: int) -> int:
	var deep := RockFace._depth(rect, rotation)
	@warning_ignore("integer_division")
	var half := deep / 2
	var good := 0
	for z: int in range(half, FLOAT_TO + HALF_LONG + 1):
		var wet := true
		var float_here := true
		for u: int in range(LANE, LANE + LANE_WIDE):
			var p := cell_at(rect, rotation, u, z + half)
			wet = wet and _open_water(sim, p)
			float_here = float_here and depth_m(sim, p) >= DEPTH
		if not wet:
			return 0
		good = good + 1 if float_here else 0
		if good >= HALF_LONG * 2 + 1 and z - HALF_LONG >= FLOAT_FROM:
			return z - HALF_LONG
	return 0


## Depth of the water there; the open sea south of the region is deep, the land has none (m).
static func depth_m(sim: Simulation, p: Vector2i) -> float:
	var map := sim.region
	if p.y >= map.size:
		return 9.0
	if not map.in_bounds(p.x, p.y) or not map.is_water(p.x, p.y):
		return 0.0
	return map.water_level_m() - map.height_m(p.x, p.y)


static func _open_water(sim: Simulation, p: Vector2i) -> bool:
	if p.y >= sim.region.size:
		return true
	return sim.region.in_bounds(p.x, p.y) and sim.region.is_water(p.x, p.y) and not sim.roads.has(sim.region.index(p.x, p.y)) \
		and sim.buildings.occupancy[sim.region.index(p.x, p.y)] == 0


## Levels the ground of the yard: even at the back, down to the water at the front, and lower under the slipway.
static func carve(map: RegionMap, rect: Rect2i, rotation: int, site: Site) -> void:
	var deep := RockFace._depth(rect, rotation)
	for row: int in deep:
		for u: int in RockFace._width(rect, rotation):
			var p := cell_at(rect, rotation, u, row)
			if map.is_water(p.x, p.y):
				continue
			var to := map.water_level + step_at(site.ground - map.water_level, site.paved, u, row)
			map.set_height(p.x, p.y, mini(to - 1, map.height(p.x, p.y)) if site.paved else to)


## Height of the yard's floor in steps over the water, for a yard so many steps high.
static func step_at(high: int, paved: bool, u: int, row: int) -> int:
	var to := high
	if not paved and row > LAND:
		to = roundi(lerpf(high, 1.0, (row - LAND) / float(DEEP - 1 - LAND)))
	if u >= LANE and u < LANE + LANE_WIDE:
		to = mini(to, maxi(floori((slip_y(high * RegionMap.HEIGHT_STEP, row + 0.5 - DEEP * 0.5) - 0.2) / RegionMap.HEIGHT_STEP), 0))
	return to


## Water a yard keeps free for its launches.
static func lane(b: Building, afloat: int, map: RegionMap) -> PackedInt32Array:
	var out := PackedInt32Array()
	@warning_ignore("integer_division")
	var half := RockFace._depth(b.rect(), b.rotation) / 2
	for row: int in range(half * 2, afloat + HALF_LONG + half + 1):
		for u: int in range(LANE - 1, LANE + LANE_WIDE + 1):
			var p := cell_at(b.rect(), b.rotation, u, row)
			if map.in_bounds(p.x, p.y):
				out.append(map.index(p.x, p.y))
	return out


## The nearest place for a yard whose middle should be at `centre`, like RockFace.nearest.
static func nearest(sim: Simulation, def: BuildingDef, centre: Vector2i, reach: int, only := -1) -> Vector3i:
	var best := Vector3i(0, 0, -1)
	var best_d := reach * reach + 1
	for r: int in reach + 1:
		if r * r >= best_d:
			break
		for dz: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1, 1 if absi(dz) == r else maxi(2 * r, 1)):
				var d := dx * dx + dz * dz
				if d >= best_d:
					continue
				for turn: int in 4:
					if only >= 0 and turn != only:
						continue
					var size := BuildingSystem.rotated_size(def, turn)
					@warning_ignore("integer_division")
					var from := centre + Vector2i(dx, dz) - size / 2
					if _promising(sim, Rect2i(from, size), turn) and sim.buildings.check(def.id, from, turn) in [BuildingSystem.Problem.NONE, BuildingSystem.Problem.COST]:
						best = Vector3i(from.x, from.y, turn)
						best_d = d
						break
	return best


## False where a look at a few cells already tells that no yard can stand (the search asks for hundreds of places).
static func _promising(sim: Simulation, rect: Rect2i, rotation: int) -> bool:
	var map := sim.region
	var wide := RockFace._width(rect, rotation)
	var deep := RockFace._depth(rect, rotation)
	for ahead: int in [0, 6, 12]:
		for u: int in [LANE, LANE + LANE_WIDE - 1]:
			if not _open_water(sim, cell_at(rect, rotation, u, deep + ahead)):
				return false
	if sim.roads.decks.is_empty():  # so it can only be a beach
		var high := -1
		for row: int in [0, 4, LAND - 1]:
			for u: int in [0, 4, 8, 12, wide - 1]:
				var p := cell_at(rect, rotation, u, row)
				if not map.in_bounds(p.x, p.y) or map.is_water(p.x, p.y):
					return false
				high = maxi(high, map.height(p.x, p.y))
		if high > map.water_level + 5 + MAX_CUT:
			return false
	for row: int in [0, 4, LAND - 1]:
		for u: int in [0, 4, 8, 12, wide - 1]:
			var p := cell_at(rect, rotation, u, row)
			if map.in_bounds(p.x, p.y) and sim.buildings.occupancy[map.index(p.x, p.y)] != 0:
				return false
	return true
