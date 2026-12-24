class_name LandingStage
extends RefCounted
## A fishers' hut at the very shore: its deck may stand in the water, and beside it, just above the water, lies a low
## landing stage (BuildingDef.landing) where the rowing boats of the hut are moored. The stage is there only where it
## fits: over open water, with room for both boats, and with waters to row to.

## The most the floor of the hut may be above the water (steps of height).
const HIGHEST := 6


## Whether buildings of this kind may have one.
static func fits(def: BuildingDef) -> bool:
	return def.landing.size.x > 0


## Its cells there, sorted, whatever is on them (empty = not all in the region).
static func cells(def: BuildingDef, origin: Vector2i, rotation: int, flip: bool, map_size: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for z: int in range(def.landing.position.y, def.landing.end.y):
		for x: int in range(def.landing.position.x, def.landing.end.x):
			var p := origin + BuildingSystem.turned(def, Vector2i(x, z), rotation, flip)
			if p.x < 0 or p.y < 0 or p.x >= map_size or p.y >= map_size:
				return PackedInt32Array()
			out.append(p.y * map_size + p.x)
	out.sort()
	return out


## From the deck out to the water.
static func ahead(def: BuildingDef, rotation: int, flip: bool) -> Vector2i:
	var at := def.landing.position
	return BuildingSystem.turned(def, at + Vector2i(1, 0), rotation, flip) - BuildingSystem.turned(def, at, rotation, flip)


## The cell and direction from which the places of both boats are counted (as FishingGrounds.landing).
static func bank(def: BuildingDef, b: Building, map_size: int) -> Vector4i:
	var own := cells(def, b.origin, b.rotation, b.flip, map_size)
	var out := ahead(def, b.rotation, b.flip)
	@warning_ignore("integer_division")
	return Vector4i(own[1] % map_size, own[1] / map_size, out.x, out.y) if own.size() > 1 else Vector4i.ZERO


## Whether water there is free to build over: no ship needs it.
static func unused(sim: Simulation, cell: int) -> bool:
	return not sim.harbour.lane().has(cell) and not sim.fleet.occupied.has(cell)


## A quick look: only water there, and enough of it before it.
static func open(sim: Simulation, def: BuildingDef, b: Building, taken: Dictionary[Vector2i, bool]) -> bool:
	var size := sim.region.size
	var own := cells(def, b.origin, b.rotation, b.flip, size)
	if own.is_empty():
		return false
	for cell: int in own:
		@warning_ignore("integer_division")
		var p := Vector2i(cell % size, cell / size)
		if not FishingGrounds._open(sim, p) or taken.has(p) or not unused(sim, cell):
			return false
	return FishingGrounds._room_for_boats(sim, bank(def, b, size), 2, taken)


## False where a look at a few cells already tells that the hut cannot stand (the search asks for hundreds of places).
static func _promising(sim: Simulation, def: BuildingDef, b: Building) -> bool:
	var map := sim.region
	for x: int in [def.landing.position.x, def.body.position.x, def.body.end.x - 1]:
		for z: int in [def.body.position.y, def.body.end.y - 1] if x < def.landing.position.x else [def.landing.position.y, def.landing.end.y - 1]:
			var p := b.origin + BuildingSystem.turned(def, Vector2i(x, z), b.rotation, b.flip)
			if not map.in_bounds(p.x, p.y) or map.is_water(p.x, p.y) != (x == def.landing.position.x):
				return false
	return true


## The cells of the stage this building gets, empty when it does not fit there. Its floor must be known.
static func of(sim: Simulation, def: BuildingDef, b: Building) -> PackedInt32Array:
	var high := b.base_height - sim.region.water_level
	if not fits(def) or high < 1 or high > HIGHEST or not open(sim, def, b, FishingGrounds._boats_of_the_port(sim)):
		return PackedInt32Array()
	if not FishingGrounds.reaches_waters(sim, bank(def, b, sim.region.size)):
		return PackedInt32Array()
	return cells(def, b.origin, b.rotation, b.flip, sim.region.size)


## The way of people from the door through the yard and over the deck to the cell the boats are counted from.
static func walkway(sim: Simulation, def: BuildingDef, b: Building) -> PackedInt32Array:
	var size := sim.region.size
	var to := bank(def, b, size)
	var out := PackedInt32Array([sim.routine.door_cell(b)])
	for step: Vector2i in def.landing_way:
		var p := b.origin + BuildingSystem.turned(def, step, b.rotation, b.flip)
		out.append(p.y * size + p.x)
		if p == Vector2i(to.x, to.y):
			break
	return out


## The nearest place around a cell (the middle of the building) where it would stand with its stage: x, z, quarter
## turns + 4 when mirrored; z = -1 when there is none. Places that need no turning are looked at first.
static func nearest(sim: Simulation, def: BuildingDef, centre: Vector2i, reach: int, rotation: int, flip: bool, turns: Array[int] = []) -> Vector3i:
	var taken := FishingGrounds._boats_of_the_port(sim)
	var ways: Array[int] = [rotation + (4 if flip else 0)]
	for way: int in [rotation, rotation + 4, (rotation + 1) % 4, (rotation + 2) % 4, (rotation + 3) % 4,
			(rotation + 1) % 4 + 4, (rotation + 2) % 4 + 4, (rotation + 3) % 4 + 4]:
		if way not in ways:
			ways.append(way)
	if not turns.is_empty():
		ways = turns
	var offsets: Array[Vector2i] = []
	for dz: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			if dx * dx + dz * dz <= reach * reach:
				offsets.append(Vector2i(dx, dz))
	offsets.sort_custom(func(a: Vector2i, c: Vector2i) -> bool:
		return a.length_squared() < c.length_squared() or (a.length_squared() == c.length_squared() and (a.y < c.y or (a.y == c.y and a.x < c.x))))
	var b := Building.new()
	b.def_id = def.id
	for offset: Vector2i in offsets:
		for way: int in ways:
			b.rotation = way % 4
			b.flip = way >= 4
			b.size = BuildingSystem.rotated_size(def, b.rotation)
			@warning_ignore("integer_division")
			b.origin = centre + offset - b.size / 2
			if not _promising(sim, def, b) or not open(sim, def, b, taken):
				continue
			if sim.buildings.check(def.id, b.origin, b.rotation, b.flip) not in [BuildingSystem.Problem.NONE, BuildingSystem.Problem.COST]:
				continue
			if not sim.buildings.planned(def, b.origin, b.rotation, b.flip).stage.is_empty():
				return Vector3i(b.origin.x, b.origin.y, way)
	return Vector3i(0, 0, -1)
