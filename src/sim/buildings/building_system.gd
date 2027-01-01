class_name BuildingSystem
extends RefCounted
## Placing, finishing and demolishing buildings: checks the ground and free space, takes the cost from the
## settlement stock, clears trees, keeps the grid occupancy and plans the end of construction.

enum Problem { NONE, UNKNOWN, OUTSIDE, WATER, TERRAIN, STEEP, OCCUPIED, COST, ROAD, NO_ROCK, TOO_SMALL, TOO_BIG, NO_FACE, NO_WATER, NO_SHORE, HIGH_SHORE, NO_QUAY, NOT_HERE, NO_SEA, NO_SPRING, SPRING, NO_PRIVILEGE, NEAR_HOMES, NEAR_POWDER, IN_FIELD, WALL, MOAT }
const PROBLEM_TEXT := {
	Problem.UNKNOWN: "Nieznany budynek",
	Problem.OUTSIDE: "Poza regionem",
	Problem.WATER: "Nie można budować na wodzie",
	Problem.TERRAIN: "Tu nie można tego postawić",
	Problem.STEEP: "Teren jest za stromy",
	Problem.OCCUPIED: "Miejsce jest zajęte",
	Problem.COST: "Brakuje towarów",
	Problem.ROAD: "Tędy biegnie droga",
	Problem.MOAT: "Tu jest fosa albo pale",
	Problem.WALL: "Tu stoi mur",
	Problem.NO_ROCK: "Kamieniołom musi stać na skałach (szare miejsca)",
	Problem.NO_FACE: "Kamieniołom musi stać tyłem do dużej skały",
	Problem.NO_WATER: "Rybacy muszą mieć blisko do wody",
	Problem.NO_SHORE: "Stocznia musi stać na płaskim brzegu, przodem do głębokiej wody",
	Problem.HIGH_SHORE: "Brzeg jest tu za wysoki na pomost nad wodą",
	Problem.NO_QUAY: "Musi stać na skraju równego kamiennego nabrzeża, przodem do wody i z przejściem za plecami",
	Problem.IN_FIELD: "Przed działami musi być wolna woda: tu stają statki",
	Problem.NOT_HERE: "Tej krainie brakuje do tego skarbu",
	Problem.NO_SEA: "Sól jest w morzu, więc morze musi być tuż obok",
	Problem.NO_SPRING: "Łaźnia musi objąć gorące źródło",
	Problem.SPRING: "Tu bije gorące źródło: to miejsce na łaźnię",
	Problem.NO_PRIVILEGE: "Najpierw przywilej „Czarny proch” z Księgi Przywilejów",
	Problem.NEAR_HOMES: "Za blisko domów albo ognia: prochownia lubi samotność (%d m odstępu)" % BlackPowder.SAFE,
	Problem.NEAR_POWDER: "Za blisko prochowni: tu nikt nie chce mieszkać ani palić ognia (%d m odstępu)" % BlackPowder.SAFE,
	Problem.TOO_SMALL: "Za małe pole",
	Problem.TOO_BIG: "Za duże pole",
}
const FINISH_EVENT := &"building_finished"
const ANNEX_EVENT := &"annex_finished"

var buildings: Dictionary[int, Building] = {}
## Building id per cell (0 = free, HotSpring.MARK = the hot spring, WallSystem.MARK = a wall).
var occupancy := PackedInt32Array()
## 1 where a field is: one can walk through it, though nobody likes to.
var fields := PackedByteArray()
## Goes up when a building appears, is finished or disappears (for things worked out from their places).
var version := 0
## Cells of decks and landing stages at the water -> the building they belong to. Its people walk there.
var decks: Dictionary[int, int] = {}

var _sim: Simulation
var _next_id := 1


## The id the next building will get.
func next_id() -> int:
	return _next_id


func _init(sim: Simulation) -> void:
	_sim = sim
	occupancy.resize(sim.region.size * sim.region.size)
	fields.resize(occupancy.size())
	sim.on_event(FINISH_EVENT, _on_finished)
	sim.on_event(ANNEX_EVENT, _on_extended)


## Floor level (in steps) for ground from heights.x to heights.y: dig in by up to half the difference
## (at most max_cut), fill the rest with the foundation (at most max_fill). -1 when too steep.
static func level(def: BuildingDef, heights: Vector2i) -> int:
	var diff := heights.y - heights.x
	if diff > def.max_cut + def.max_fill:
		return -1
	@warning_ignore("integer_division")
	var cut := mini(def.max_cut, (diff + 1) / 2)
	cut = maxi(cut, diff - def.max_fill)
	return heights.y - cut


static func rotated_size(def: BuildingDef, rotation: int) -> Vector2i:
	return Vector2i(def.footprint.y, def.footprint.x) if rotation % 2 == 1 else def.footprint


## Where a cell of the footprint lies when the building is turned (the same way as its model).
static func turned(def: BuildingDef, cell: Vector2i, rotation: int, flip := false) -> Vector2i:
	if flip:
		cell.x = def.footprint.x - 1 - cell.x
	match posmod(rotation, 4):
		1:
			return Vector2i(cell.y, def.footprint.x - 1 - cell.x)
		2:
			return def.footprint - Vector2i.ONE - cell
		3:
			return Vector2i(def.footprint.y - 1 - cell.y, cell.x)
	return cell


## The cells the building really covers there, sorted.
static func cells_at(def: BuildingDef, origin: Vector2i, rotation: int, map_size: int, flip := false) -> PackedInt32Array:
	var out := FieldPlan.rect_cells(Rect2i(origin, rotated_size(def, rotation)), map_size)
	if def.gaps.is_empty():
		return out
	var free: Dictionary[int, bool] = {}
	for gap: Rect2i in def.gaps:
		for z: int in range(gap.position.y, gap.end.y):
			for x: int in range(gap.position.x, gap.end.x):
				var p := origin + turned(def, Vector2i(x, z), rotation, flip)
				free[p.y * map_size + p.x] = true
	var own := PackedInt32Array()
	for cell: int in out:
		if not free.has(cell):
			own.append(cell)
	return own


## The lowest and the highest ground on these cells.
static func heights_of(map: RegionMap, cells: PackedInt32Array) -> Vector2i:
	var out := Vector2i(1 << 20, -(1 << 20))
	for cell: int in cells:
		out = Vector2i(mini(out.x, map.heights[cell]), maxi(out.y, map.heights[cell]))
	return out


## The same, but a building that may have a pier stands on what is dry; under its deck may be water.
func footing(def: BuildingDef, cells: PackedInt32Array) -> Vector2i:
	if not LandingStage.fits(def):
		return heights_of(_sim.region, cells)
	var dry := PackedInt32Array()
	for cell: int in cells:
		if _sim.region.terrain[cell] != RegionMap.WATER:
			dry.append(cell)
	return heights_of(_sim.region, dry)


## Why a building cannot stand there (Problem.NONE = it can).
func check(def_id: StringName, origin: Vector2i, rotation: int, flip := false) -> Problem:
	var def: BuildingDef = _sim.building_defs.get(def_id)
	if def == null:
		return Problem.UNKNOWN
	if not _sim.gifts.allows(def):
		return Problem.NOT_HERE
	if not allowed(def):
		return Problem.NO_PRIVILEGE
	var map := _sim.region
	var rect := Rect2i(origin, rotated_size(def, rotation))
	if rect.position.x < 0 or rect.position.y < 0 or rect.end.x > map.size or rect.end.y > map.size:
		return Problem.OUTSIDE
	if def.bath and not _sim.spring.fits(def, origin, rotation, flip and def.flips()):
		return Problem.NO_SPRING
	if def.slip:
		return _check_shore(def, rect, rotation)
	var deck := quay_under(def, rect)
	if def.at_edge() or deck >= 0:
		return _check_quay(def, rect, rotation, deck)
	var bad_terrain := false
	var rock := 0
	var cells := cells_at(def, origin, rotation, map.size, flip)
	var wet := false
	var house := _shape_of(def, origin, rotation, flip).body if LandingStage.fits(def) else rect
	for cell: int in cells:
		var x := cell % map.size
		@warning_ignore("integer_division")
		var z := cell / map.size
		if map.is_water(x, z):
			if house.has_point(Vector2i(x, z)):
				return Problem.WATER
			if not LandingStage.unused(_sim, cell):
				return Problem.OCCUPIED
			wet = true
			continue
		var tid := map.terrain_id(x, z)
		var tdef: TerrainDef = _sim.terrain_defs.get(tid)
		if tid == &"rock":
			rock += 1
			if def.rock_cells > 0:
				continue
		if (tdef != null and not tdef.buildable) or (not def.allowed_terrain.is_empty() and tid not in def.allowed_terrain):
			bad_terrain = true
	if bad_terrain:
		return Problem.TERRAIN
	if _at_rock(def):
		if not RockFace.fits(map, rect, rotation):
			return Problem.NO_FACE
	elif rock < def.rock_cells:
		return Problem.NO_ROCK
	if _at_rock(def):
		pass  # the rock is cut as deep as needed
	elif def.field:
		for cell: int in cells:
			if _too_steep(cell, def):
				return Problem.STEEP
	else:
		var ground := level(def, footing(def, cells))
		if ground < 0:
			return Problem.STEEP
		if wet and ground - map.water_level > LandingStage.HIGHEST:
			return Problem.HIGH_SHORE
	for cell: int in cells:
		if occupancy[cell] == HotSpring.MARK and not def.bath:
			return Problem.SPRING
		if occupancy[cell] == WallSystem.MARK:
			return Problem.WALL
		if occupancy[cell] > 0:
			return Problem.OCCUPIED
		if _sim.roads.has(cell):
			return Problem.ROAD
		if in_moat(cell):
			return Problem.MOAT
	if def.harvest == &"fish" and not grounds_at(def, origin, rotation, true, flip).enough():
		return Problem.NO_WATER
	if def.harvest == ProductionSystem.SALT and not _sim.region.sea_within(rect, def.work_radius):
		return Problem.NO_SEA
	if _sim.powder.too_near(def, rect):
		return Problem.NEAR_HOMES if def.id == BlackPowder.MILL else Problem.NEAR_POWDER
	if not _sim.setup.free_building and not _sim.stockpile.has_all(cost_of(def, rect.get_area())):
		return Problem.COST
	return Problem.NONE


## A moat or stakes are there, or people are about to dig.
func in_moat(cell: int) -> bool:
	return _sim.moats.has(cell) or _sim.moats.stakes.has(cell) or _sim.moats.posts.has(cell)


## The king has allowed it, or nobody asks him.
func allowed(def: BuildingDef) -> bool:
	return def.privilege == &"" or _sim.setup.free_building or def.privilege in _sim.privileges.granted or _sim.privileges.def(def.privilege) == null


## Height (steps) of the quay a building would stand on, -1 = it stands on the ground.
func quay_under(def: BuildingDef, rect: Rect2i) -> int:
	return HarbourCranes.quay_level(_sim, rect) if def.at_edge() or def.on_quay else -1


func _check_quay(def: BuildingDef, rect: Rect2i, rotation: int, deck: int) -> Problem:
	if deck < 0 or def.at_edge() and not HarbourCranes.faces_water(_sim, rect, rotation):
		return Problem.NO_QUAY
	# a way past it: behind a crane, before the doors of a warehouse
	var width := def.footprint.x
	for u: int in width:
		var p := RockFace.cell_at(rect, rotation, u, -1 if def.at_edge() else def.footprint.y)
		if not _sim.region.in_bounds(p.x, p.y) or occupancy[_sim.region.index(p.x, p.y)] != 0 \
				or _sim.region.is_water(p.x, p.y) and not _sim.roads.has_deck(_sim.region.index(p.x, p.y)):
			return Problem.NO_QUAY if def.at_edge() else Problem.OCCUPIED
	var keep := _sim.harbour.lane()
	var things := _sim.letters.blocked() + _sim.commissions.cells()
	if _sim.harbour.ship and rect.grow(1).has_point(_sim.harbour.ship.berth.foot):
		return Problem.OCCUPIED  # the gangplank of the ship
	for cell: int in FieldPlan.rect_cells(rect, _sim.region.size):
		if occupancy[cell] != 0 or keep.has(cell) or _sim.fleet.occupied.has(cell) or cell in things:
			return Problem.OCCUPIED
	if def.battery:
		# no ship may look into the guns
		for p: Vector2i in Battery.field_of(rect, rotation):
			if _sim.region.in_bounds(p.x, p.y) and (keep.has(_sim.region.index(p.x, p.y)) or _sim.fleet.occupied.has(_sim.region.index(p.x, p.y))):
				return Problem.IN_FIELD
	if not _sim.setup.free_building and not _sim.stockpile.has_all(def.build_cost):
		return Problem.COST
	return Problem.NONE


func _check_shore(def: BuildingDef, rect: Rect2i, rotation: int) -> Problem:
	var site := ShoreFace.survey(_sim, rect, rotation)
	if site.problem != Problem.NONE:
		return site.problem
	for cell: int in FieldPlan.rect_cells(rect, _sim.region.size):
		if occupancy[cell] != 0 or _sim.region.is_crag(cell):
			return Problem.OCCUPIED
		if in_moat(cell):
			return Problem.MOAT
		if _sim.roads.has(cell):
			return Problem.ROAD
	var keep := _sim.harbour.lane()
	var b := Building.new()
	b.origin = rect.position
	b.size = rect.size
	b.rotation = posmod(rotation, 4)
	var water := ShoreFace.lane(b, site.afloat, _sim.region)
	water.append_array(FieldPlan.rect_cells(rect, _sim.region.size))
	for cell: int in water:
		if keep.has(cell) or _sim.fleet.occupied.has(cell) or occupancy[cell] != 0:
			return Problem.OCCUPIED
	if not _sim.setup.free_building and not _sim.stockpile.has_all(def.build_cost):
		return Problem.COST
	return Problem.NONE


## Where the people of a fisher's hut at that place would fish.
func grounds_at(def: BuildingDef, origin: Vector2i, rotation: int, quick := false, flip := false) -> FishingGrounds:
	var b := _shape_of(def, origin, rotation, flip) if quick else planned(def, origin, rotation, flip)
	return FishingGrounds.find(_sim, b, def.work_radius, quick)


## A building as it would stand there, with its floor and, if it fits, its landing stage.
func planned(def: BuildingDef, origin: Vector2i, rotation: int, flip := false) -> Building:
	var b := _shape_of(def, origin, rotation, flip)
	var heights := footing(def, cells_of(b))
	var ground := level(def, heights)
	b.base_height = ground if ground >= 0 else heights.y
	b.ground_low = heights.x
	add_stage(b, def)
	return b


func _shape_of(def: BuildingDef, origin: Vector2i, rotation: int, flip: bool) -> Building:
	var b := Building.new()
	b.def_id = def.id
	b.origin = origin
	b.rotation = posmod(rotation, 4)
	b.size = rotated_size(def, rotation)
	b.flip = flip and def.flips()
	outline(b, def, _sim.region.size)
	return b


## With the floor known: whether it has a pier, and the stage beside it.
func add_stage(b: Building, def: BuildingDef) -> void:
	if not LandingStage.fits(def) or b.shape.is_empty():
		return
	b.stage = LandingStage.of(_sim, def, b)
	b.pier = not b.stage.is_empty()
	for cell: int in b.shape:
		b.pier = b.pier or _sim.region.terrain[cell] == RegionMap.WATER
	if b.pier:
		b.over_water = b.base_height - _sim.region.water_level
	b.shape.append_array(b.stage)
	b.shape.sort()


## A quarry here is cut into a big rock; in older regions it lies on flat rock.
func _at_rock(def: BuildingDef) -> bool:
	return def.rock_cells > 0 and RockFace.applies(_sim.region)


## Starts a construction site; returns its id, or 0 when it cannot be placed (command_failed is emitted).
func place(def_id: StringName, origin: Vector2i, rotation: int, flip := false) -> int:
	var problem := check(def_id, origin, rotation, flip)
	if problem != Problem.NONE:
		_sim.events.command_failed.emit(PROBLEM_TEXT[problem])
		return 0
	var def: BuildingDef = _sim.building_defs[def_id]
	var b := Building.new()
	b.def_id = def_id
	b.origin = origin
	b.rotation = posmod(rotation, 4)
	b.size = rotated_size(def, b.rotation)
	b.flip = flip and def.flips()
	if def.field:
		b.cells = FieldPlan.rect_cells(b.rect(), _sim.region.size)
	else:
		outline(b, def, _sim.region.size)
	return _start(b, def)


## The real shape of a building that is not a plain rectangle, and its door.
static func outline(b: Building, def: BuildingDef, map_size: int) -> void:
	if not def.gaps.is_empty():
		b.shape = cells_at(def, b.origin, b.rotation, map_size, b.flip)
	if def.body.size.x > 0:
		var one := turned(def, def.body.position, b.rotation, b.flip)
		var other := turned(def, def.body.end - Vector2i.ONE, b.rotation, b.flip)
		b.body = Rect2i(b.origin + Vector2i(mini(one.x, other.x), mini(one.y, other.y)), (one - other).abs() + Vector2i.ONE)
	if def.door.x >= 0:
		b.gate = b.origin + turned(def, def.door, b.rotation, b.flip)


# --- adding to older buildings -------------------------------------------------------------------------------

## Whether new buildings of this kind have something that this one lacks.
func can_extend(b: Building) -> bool:
	var def: BuildingDef = _sim.building_defs.get(b.def_id)
	return def != null and def.body.size.x > 0 and b.done and b.shape.is_empty() and b.size == (Vector2i(def.body.size.y, def.body.size.x) if b.rotation % 2 else def.body.size)


## The outline this building would have; with_stage: also whether there would be a landing stage (takes longer).
func extended(b: Building, def: BuildingDef, flip: bool, with_stage := true) -> Building:
	var out := Building.new()
	out.id = b.id
	out.def_id = b.def_id
	out.rotation = b.rotation
	out.flip = flip
	out.done = true
	out.size = rotated_size(def, b.rotation)
	outline(out, def, _sim.region.size)
	out.origin = b.origin - out.body.position
	outline(out, def, _sim.region.size)
	out.gate = b.door()  # the door stays where its road leads
	out.base_height = b.base_height
	out.ground_low = b.ground_low
	if Rect2i(0, 0, _sim.region.size, _sim.region.size).encloses(out.rect()):
		out.ground_low = mini(b.ground_low, footing(def, out.shape).x)
		if with_stage:
			add_stage(out, def)
	return out


## Why nothing can be added on that side (Problem.NONE = it can).
func extend_problem(id: int, flip: bool) -> Problem:
	var b: Building = buildings.get(id)
	if b == null or not can_extend(b):
		return Problem.UNKNOWN
	var def: BuildingDef = _sim.building_defs[b.def_id]
	var after := extended(b, def, flip, false)
	var map := _sim.region
	if not Rect2i(0, 0, map.size, map.size).encloses(after.rect()):
		return Problem.OUTSIDE
	for cell: int in after.shape:
		if occupancy[cell] == id:
			continue
		@warning_ignore("integer_division")
		var p := Vector2i(cell % map.size, cell / map.size)
		var wet := map.is_water(p.x, p.y)
		if wet and not LandingStage.fits(def):
			return Problem.WATER
		if wet and not LandingStage.unused(_sim, cell):
			return Problem.OCCUPIED
		if wet and b.base_height - map.water_level > LandingStage.HIGHEST:
			return Problem.HIGH_SHORE
		var tid := map.terrain_id(p.x, p.y)
		var tdef: TerrainDef = _sim.terrain_defs.get(tid)
		if not wet and ((tdef != null and not tdef.buildable) or (not def.allowed_terrain.is_empty() and tid not in def.allowed_terrain)):
			return Problem.TERRAIN
		if occupancy[cell] != 0:
			return Problem.OCCUPIED
		if _sim.roads.has(cell):
			return Problem.ROAD
		if not wet and (map.heights[cell] > b.base_height + def.max_cut or map.heights[cell] < b.base_height - def.max_fill):
			return Problem.STEEP
	if not _sim.setup.free_building and not _sim.stockpile.has_all(def.annex_cost):
		return Problem.COST
	return Problem.NONE


## Starts to add it. The ground is taken at once; the building goes on as before until it is finished.
func extend(id: int, flip: bool) -> void:
	var problem := extend_problem(id, flip)
	if problem != Problem.NONE:
		_sim.events.command_failed.emit(PROBLEM_TEXT[problem])
		return
	var b := buildings[id]
	var def: BuildingDef = _sim.building_defs[b.def_id]
	var after := extended(b, def, flip and def.flips())
	if not _sim.setup.free_building:
		_sim.stockpile.take_all(def.annex_cost)
	b.origin = after.origin
	b.size = after.size
	b.shape = after.shape
	b.body = after.body
	b.gate = after.gate
	b.flip = after.flip
	b.stage = after.stage
	b.pier = after.pier
	b.over_water = after.over_water
	b.ground_low = after.ground_low
	b.adding = true
	b.started_tick = _sim.tick
	b.finish_tick = _sim.tick + maxi(1, roundi(def.annex_time * _sim.setup.build_time_multiplier))
	b.finish_event = _sim.scheduler.schedule(b.finish_tick, ANNEX_EVENT, {"id": id})
	_dig(b)
	_take_ground(b)
	_sim.events.building_changed.emit(id)


func _on_extended(event: Dictionary) -> void:
	var b: Building = buildings.get(int(event["data"]["id"]))
	if b == null or not b.adding:
		return
	b.adding = false
	version += 1
	_sim.routine.on_landing_changed()
	_sim.chronicle.add(&"extended", [(_sim.building_defs[b.def_id] as BuildingDef).display_name])
	_sim.events.building_changed.emit(b.id)


## What a building costs; a field costs by its area (the definition is for one of its footprint).
static func cost_of(def: BuildingDef, area: int) -> Dictionary[StringName, int]:
	if not def.field:
		return def.build_cost
	var out: Dictionary[StringName, int] = {}
	for good: StringName in def.build_cost:
		out[good] = ceili(float(def.build_cost[good] * area) / def.footprint.x / def.footprint.y)
	return out


## The largest field, garden or pasture (cells). Pastures do not grow with the privilege: their herds have a limit of their own.
func most_cells(def: BuildingDef) -> int:
	return FieldPlan.MAX_CELLS if def.pasture else roundi(_sim.privileges.value(Privileges.FIELD_CELLS, FieldPlan.MAX_CELLS))


## What a field on the wanted cells would be like: it goes around water, rocks, steep places, roads and
## buildings (leaving a way around these), and only its largest piece counts.
func plan_field(def_id: StringName, wanted: PackedInt32Array, crop := Crops.MIXED) -> FieldPlan:
	var p := FieldPlan.new()
	var def: BuildingDef = _sim.building_defs.get(def_id)
	if def == null or not def.field:
		p.problem = Problem.UNKNOWN
		return p
	var free: Dictionary[int, bool] = {}
	var reasons: Dictionary[int, int] = {}
	for cell: int in wanted:
		if cell < 0 or cell >= occupancy.size():
			continue
		var why := _field_problem(def, cell)
		if why == Problem.NONE:
			free[cell] = true
		else:
			p.skipped[cell] = why
			reasons[why] = reasons.get(why, 0) + 1
	p.cells = FieldPlan.largest_piece(free, _sim.region.size)
	for cell: int in p.cells:
		free.erase(cell)
	for cell: int in free:
		p.skipped[cell] = Problem.TOO_SMALL
	var b := Building.new()
	b.cells = p.cells
	b.crop = crop
	p.cost = cost_of(def, p.cells.size())
	if not p.cells.is_empty():
		p.workers = ProductionSystem.staff(b, def)
		p.harvest = _sim.gifts.harvest(b, def)
	if p.cells.size() < def.least_cells:
		p.problem = Problem.TOO_SMALL
		for why: int in reasons:
			if reasons[why] > p.cells.size() and reasons[why] >= reasons.get(p.problem, 0):
				p.problem = why as Problem
	elif p.cells.size() > most_cells(def):
		p.problem = Problem.TOO_BIG
	elif not _sim.setup.free_building and not _sim.stockpile.has_all(p.cost):
		p.problem = Problem.COST
	return p


## Lays out a field on the wanted cells; returns its id, or 0 when it cannot be there.
func place_field(def_id: StringName, wanted: PackedInt32Array, crop := Crops.MIXED) -> int:
	var p := plan_field(def_id, wanted, crop)
	if p.problem != Problem.NONE:
		_sim.events.command_failed.emit(PROBLEM_TEXT[p.problem])
		return 0
	var b := Building.new()
	b.def_id = def_id
	b.cells = p.cells
	if (_sim.building_defs[def_id] as BuildingDef).garden:
		b.crop = crop if crop in Crops.CHOICES else Crops.MIXED
	var rect := FieldPlan.bounds(p.cells, _sim.region.size)
	b.origin = rect.position
	b.size = rect.size
	b.gate = _choose_gate(b)
	return _start(b, _sim.building_defs[def_id])


## Why a cell cannot be ploughed.
func _field_problem(def: BuildingDef, cell: int) -> Problem:
	var map := _sim.region
	var x := cell % map.size
	@warning_ignore("integer_division")
	var z := cell / map.size
	if map.is_water(x, z):
		return Problem.WATER
	var tid := map.terrain_id(x, z)
	var tdef: TerrainDef = _sim.terrain_defs.get(tid)
	if (tdef != null and not tdef.buildable) or (not def.allowed_terrain.is_empty() and tid not in def.allowed_terrain):
		return Problem.TERRAIN
	if in_moat(cell):
		return Problem.MOAT
	if _sim.roads.has(cell):
		return Problem.ROAD
	if occupancy[cell] != 0:
		return Problem.OCCUPIED if occupancy[cell] > 0 else Problem.WALL if occupancy[cell] == WallSystem.MARK else Problem.SPRING
	for dz: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if map.in_bounds(x + dx, z + dz):
				var near := map.index(x + dx, z + dz)
				if near == _sim.routine.campfire or (occupancy[near] != 0 and fields[near] == 0):
					return Problem.OCCUPIED
	return Problem.STEEP if _too_steep(cell, def) else Problem.NONE


func _too_steep(cell: int, def: BuildingDef) -> bool:
	var most := FieldPlan.TERRACE if def.vines else FieldPlan.MAX_STEP
	var map := _sim.region
	var x := cell % map.size
	@warning_ignore("integer_division")
	var z := cell / map.size
	for d: Vector2i in PathGrid.NEIGHBOURS:
		if map.in_bounds(x + d.x, z + d.y) and absi(map.height(x + d.x, z + d.y) - map.heights[cell]) > most:
			return true
	return false


## The way into a drawn field: by a road if there is one, on the side of the store, on even ground.
@warning_ignore("integer_division")
func _choose_gate(b: Building) -> Vector2i:
	var map := _sim.region
	var own: Dictionary[int, bool] = {}
	for cell: int in b.cells:
		own[cell] = true
	var goal := _sim.logistics.nearest_store_or_camp(map.index(b.origin.x + b.size.x / 2, b.origin.y + b.size.y / 2), true)
	var to := Vector2(goal % map.size, goal / map.size) if goal >= 0 else Vector2.ONE * map.size * 0.5
	var best := Vector2i(-1, -1)
	var best_score := INF
	for cell: int in b.cells:
		var p := Vector2i(cell % map.size, cell / map.size)
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var q := p + d
			if not _sim.paths.can_stand(q.x, q.y) or own.has(map.index(q.x, q.y)):
				continue
			var out := map.index(q.x, q.y)
			var score := Vector2(q).distance_to(to) + absi(map.heights[out] - map.heights[cell]) * 4.0 \
				- (40.0 if _sim.roads.has(out) else 0.0) + (6.0 if map.has_tree(out) else 0.0)
			if score < best_score:
				best_score = score
				best = q
	return best


## Everything about the building is decided: takes the cost and starts the construction.
func _start(b: Building, def: BuildingDef) -> int:
	var share := ProductionSystem.share(b, def)
	if not _sim.setup.free_building:
		_sim.stockpile.take_all(cost_of(def, b.cells.size()))
	b.id = _next_id
	_next_id += 1
	var heights := footing(def, cells_of(b))
	b.ground_low = heights.x
	if def.field:
		b.base_height = heights.y
	elif _at_rock(def):
		# the ground itself is its floor: models put theirs one step above the base
		b.face = true
		b.base_height = RockFace.floor_of(_sim.region, b.rect(), b.rotation) - 1
		b.ground_low = b.base_height
		RockFace.carve(_sim.region, b.rect(), b.rotation)
		_sim.events.terrain_changed.emit(b.rect())
	elif def.slip:
		# as in a quarry the ground, or the paving, is its floor
		var site := ShoreFace.survey(_sim, b.rect(), b.rotation)
		b.paved = site.paved
		b.wet = site.wet
		b.over_water = site.ground - _sim.region.water_level
		b.base_height = site.ground - 1
		@warning_ignore("integer_division")
		b.gate = ShoreFace.cell_at(b.rect(), b.rotation, def.footprint.x / 2, -1)
		ShoreFace.carve(_sim.region, b.rect(), b.rotation, site)
		_sim.events.terrain_changed.emit(b.rect())
	elif quay_under(def, b.rect()) >= 0:
		b.quay = true
		b.base_height = quay_under(def, b.rect())
		b.ground_low = b.base_height
		if def.at_edge():
			@warning_ignore("integer_division")
			b.gate = RockFace.cell_at(b.rect(), b.rotation, def.footprint.x / 2, -1)
	else:
		b.base_height = level(def, heights)
		add_stage(b, def)
		_dig(b)
	b.started_tick = _sim.tick
	b.finish_tick = _sim.tick + maxi(1, roundi(def.build_time * clampf(share, 0.5, 3.0) * _sim.setup.build_time_multiplier))
	b.finish_event = _sim.scheduler.schedule(b.finish_tick, FINISH_EVENT, {"id": b.id})
	buildings[b.id] = b
	_take_ground(b)
	if def.slip:
		_sim.fleet.refresh()
	_sim.events.building_placed.emit(b.id)
	return b.id


## Its cells are its own now: no trees, no paths and nobody on them.
func _take_ground(b: Building) -> void:
	_fill(b, b.id)
	version += 1
	var trees := _sim.region.remove_trees_on(cells_of(b))
	if not trees.is_empty():
		_sim.events.trees_removed.emit(trees)
	_sim.paths.clear_wear(cells_of(b))
	_sim.paths.update_rect(b.rect())
	_sim.routine.on_building_placed(b)
	_sim.gardens.on_ground_taken()
	_sim.feast.on_ground_taken()
	_sim.wildlife.on_building_placed(b.rect())
	if b.pier:
		_sim.fleet.refresh()
	if b.quay:
		_sim.harbour.on_quay_changed()


## Removes a building: a construction site gives back its whole cost, a finished building half of it.
func demolish(id: int) -> void:
	var b: Building = buildings.get(id)
	if b == null:
		_sim.events.command_failed.emit("Nie ma takiego budynku")
		return
	var def: BuildingDef = _sim.building_defs.get(b.def_id)
	if def and not _sim.setup.free_building:
		var refund: Dictionary[StringName, int] = {}
		var paid := cost_of(def, b.cells.size())
		for good: StringName in paid:
			@warning_ignore("integer_division")
			refund[good] = paid[good] if not b.done else paid[good] / 2
		_sim.stockpile.add_all(refund)
		if b.adding:
			_sim.stockpile.add_all(def.annex_cost)
	if not b.done or b.adding:
		_sim.scheduler.cancel(b.finish_event)
	_sim.production.release(b)
	_sim.fleet.on_building_removed(b)
	_sim.workforce.on_building_removed(b)
	_sim.population.on_building_removed(b)
	# goods waiting in the building go back to the stock
	_sim.stockpile.add_all(b.input)
	b.output.erase(Garrison.THICK)  # nobody carries soup away; it is eaten up on the spot
	_sim.stockpile.add_all(b.output)
	_fill(b, 0)
	_sim.spring.mark()
	buildings.erase(id)
	version += 1
	_sim.paths.update_rect(b.rect())
	_sim.routine.on_building_removed(b)
	if def and (def.slip or b.pier):
		_sim.fleet.refresh()
	if b.quay:
		_sim.harbour.on_quay_changed()
	_sim.events.building_removed.emit(id)


## All cells the building covers.
func cells_of(b: Building) -> PackedInt32Array:
	if not b.shape.is_empty():
		return b.shape
	return b.cells if not b.cells.is_empty() else FieldPlan.rect_cells(b.rect(), _sim.region.size)


## Id of the building on a cell, 0 when none.
func at(cell: Vector2i) -> int:
	if not _sim.region.in_bounds(cell.x, cell.y):
		return 0
	return occupancy[_sim.region.index(cell.x, cell.y)]


func _on_finished(event: Dictionary) -> void:
	var b: Building = buildings.get(int(event["data"]["id"]))
	if b == null or b.done:
		return
	b.done = true
	version += 1
	var def: BuildingDef = _sim.building_defs.get(b.def_id)
	if def:
		b.wanted_workers = ProductionSystem.staff(b, def)
		_sim.workforce.mark_changed()
		_sim.population.on_building_completed(b, def)
		_sim.chronicle.add(&"built", [def.display_name])
	_sim.events.building_completed.emit(b.id)


## Lowers the ground under the building that is above its floor.
func _dig(b: Building) -> void:
	var map := _sim.region
	var changed := false
	for cell: int in cells_of(b):
		if map.heights[cell] > b.base_height:
			@warning_ignore("integer_division")
			map.set_height(cell % map.size, cell / map.size, b.base_height)
			changed = true
	if changed:
		_sim.events.terrain_changed.emit(b.rect())


func _fill(b: Building, value: int) -> void:
	var def: BuildingDef = _sim.building_defs.get(b.def_id)
	var land := 2 if def and def.pasture else 1
	for cell: int in cells_of(b):
		occupancy[cell] = value
		fields[cell] = land if value and not b.cells.is_empty() else 0
		if value and b.pier and not b.body.has_point(Vector2i(cell % _sim.region.size, floori(float(cell) / _sim.region.size))):
			decks[cell] = value
		else:
			decks.erase(cell)


func to_dict() -> Dictionary:
	var list: Array = []
	for id: int in buildings:
		list.append(buildings[id].to_dict())
	return {"next_id": _next_id, "buildings": list}


func from_dict(d: Dictionary) -> void:
	buildings.clear()
	occupancy.fill(0)
	fields.fill(0)
	decks.clear()
	version += 1
	_next_id = int(d.get("next_id", 1))
	for entry: Dictionary in d.get("buildings", []):
		var b := Building.from_dict(entry)
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if def and def.field and b.cells.is_empty():  # saved before fields had their own shapes
			b.cells = FieldPlan.rect_cells(b.rect(), _sim.region.size)
		buildings[b.id] = b
		_fill(b, b.id)
