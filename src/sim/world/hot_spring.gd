class_name HotSpring
extends RefCounted
## The hot spring of a region: one pool on flat ground not far from the camp, in every kind of land. Nothing else may
## stand there and nobody walks through it, but the bathhouse is built over it, so that its pool is this one.
## Its place comes from the seed; a settlement from before the springs gets one on ground that is still free.

## Cells across, a square.
const SIZE := 7
## In the grid of occupied cells, where the ids of buildings are.
const MARK := -1
## Distance from the camp: the nearest, and the farthest at each try.
const NEAR := 36.0
const FAR: Array[float] = [75.0, 120.0, 200.0]
const TRIES := 260
## Ground that is not quite level (steps); its rim of stones hides it.
const UNEVEN := 2
## No water so near (cells): the shore is for the harbour.
const DRY := 9

## The first cell of the square ((-1, -1) = this land has none).
var origin := Vector2i(-1, -1)
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func exists() -> bool:
	return origin.x >= 0


func rect() -> Rect2i:
	return Rect2i(origin, Vector2i(SIZE, SIZE))


func middle() -> Vector2:
	return Vector2(origin) + Vector2(SIZE, SIZE) * 0.5


## Height of the ground around it (steps).
func ground() -> int:
	return BuildingSystem.heights_of(_sim.region, _cells()).y


## The building over it (null = it is still wild).
func house() -> Building:
	return _sim.buildings.buildings.get(_sim.buildings.at(origin + Vector2i(SIZE, SIZE) / 2)) if exists() else null


func _cells() -> PackedInt32Array:
	return FieldPlan.rect_cells(rect(), _sim.region.size)


## The spring keeps its place, unless a building stands on it.
func mark() -> void:
	if not exists():
		return
	for cell: int in _cells():
		if _sim.buildings.occupancy[cell] == 0:
			_sim.buildings.occupancy[cell] = MARK


## Where a bathhouse has to begin so that its pool lies on the spring.
func origin_for(def: BuildingDef, rotation: int, flip: bool) -> Vector2i:
	var one := BuildingSystem.turned(def, def.pool.position, rotation, flip)
	var other := BuildingSystem.turned(def, def.pool.end - Vector2i.ONE, rotation, flip)
	return origin - Vector2i(mini(one.x, other.x), mini(one.y, other.y))


func fits(def: BuildingDef, at: Vector2i, rotation: int, flip: bool) -> bool:
	return exists() and at == origin_for(def, rotation, flip)


## Looks for a place, as good as it gets: near the camp and with room for the bathhouse.
func settle() -> void:
	if exists() and _sim.region.in_bounds(origin.x + SIZE, origin.y + SIZE):
		for cell: int in _cells():
			if _sim.buildings.occupancy[cell] == MARK:
				_sim.buildings.occupancy[cell] = 0
		_sim.paths.update_rect(rect())
	origin = Vector2i(-1, -1)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(Vector3i(_sim.world_seed, _sim.region.site, 4177))
	var size := _sim.region.size
	var camp := _sim.routine.camp()
	@warning_ignore("integer_division")
	var from := Vector2(camp % size, camp / size)
	var nearest := NEAR
	for far: float in FAR:
		for i: int in TRIES:
			var at := Vector2i(from + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(nearest, far)) - Vector2i(SIZE, SIZE) / 2
			if _good(at) and _room(at, camp):
				origin = at
				_sim.region.remove_trees_on(_cells())
				mark()
				_sim.paths.clear_wear(_cells())
				_sim.paths.update_rect(rect())
				return
		nearest = far


func _good(at: Vector2i) -> bool:
	var map := _sim.region
	var around := Rect2i(at, Vector2i(SIZE, SIZE)).grow(DRY)
	if around.position.x < 0 or around.position.y < 0 or around.end.x > map.size or around.end.y > map.size:
		return false
	# a few looks around first, most places fail here
	for k: int in 8:
		var p := around.get_center() + Vector2i(Vector2.from_angle(k * TAU / 8.0) * (SIZE * 0.5 + DRY - 1))
		if map.is_water(p.x, p.y) or map.is_crag(map.index(p.x, p.y)):
			return false
	var low := map.heights[map.index(at.x, at.y)]
	var high := low
	for z: int in range(at.y, at.y + SIZE):
		for x: int in range(at.x, at.x + SIZE):
			var cell := map.index(x, z)
			var kind: TerrainDef = _sim.terrain_defs.get(map.terrain_id(x, z))
			low = mini(low, map.heights[cell])
			high = maxi(high, map.heights[cell])
			if high - low > UNEVEN or map.is_water(x, z) or map.is_crag(cell) or kind != null and not kind.buildable \
					or _sim.buildings.occupancy[cell] != 0 or _sim.roads.has(cell) or not _sim.paths.can_stand(x, z):
				return false
	return true


## The bathhouse could stand there, and people get to it with dry feet.
func _room(at: Vector2i, camp: int) -> bool:
	origin = at
	var good := false
	for def: BuildingDef in _sim.building_defs.values():
		if not def.bath:
			continue
		for way: int in 8:
			var problem := _sim.buildings.check(def.id, origin_for(def, way % 4, way > 3), way % 4, way > 3)
			good = good or problem == BuildingSystem.Problem.NONE or problem == BuildingSystem.Problem.COST
	origin = Vector2i(-1, -1)
	return good and _sim.routine.dry_way(camp, _sim.region.index(at.x, at.y))


func to_dict() -> Dictionary:
	return {"x": origin.x, "z": origin.y}


## A save without one is older than the springs.
func from_dict(d: Dictionary) -> void:
	var whole := Rect2i(0, 0, _sim.region.size, _sim.region.size)
	if exists() and whole.encloses(rect()):
		_sim.paths.update_rect(rect())  # where the new game had it
	if d.is_empty():
		settle()
		return
	origin = Vector2i(int(d["x"]), int(d["z"]))
	mark()
	if exists():
		_sim.paths.update_rect(rect())
