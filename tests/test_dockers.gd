extends "res://tests/test_base.gd"
## The harbour warehouse with its dockers and the crane: where they stand, whom they help, how much faster it goes.

var _kept: Array[Vector2i] = []


func run() -> void:
	var sim := _sim()
	var r := _quay(sim)
	_places(sim, r)
	var crane := _crane(sim, r)
	_on_stones(sim, r, crane)
	_king(sim, crane)
	_hands(sim, crane)
	_view(sim, crane)
	_saves(sim)
	_gone(sim, crane)
	_whole_day()


func _new() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, defs.letters, defs.privileges, defs.ships)


func _sim() -> Simulation:
	var sim := _new()
	sim.stockpile.add_all({&"bread": 3000, &"wood": 600, &"planks": 600, &"stone": 600, &"wool": 200, &"cheese": 200} as Dictionary[StringName, int])
	sim.population.add_settlers(10, 0)
	return sim


## A long high quay in the middle of the bay, where the king's ship can lie.
func _quay(sim: Simulation) -> Rect2i:
	var shape := RegionShape.new(sim.world_seed, sim.region.size, sim.region.version)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not sim.region.is_water(x, z + 1):
		z += 1
	for wide: int in [18, 14, 11]:
		for out: int in [19, 16, 13]:
			var r := Rect2i(x - wide, z - 1, wide * 2 + 1, out + 2)
			if sim.roads.plan(r.position, r.end - Vector2i.ONE, RoadSystem.Kind.QUAY_HIGH).problem == RoadSystem.Problem.NONE:
				sim.roads.build(r.position, r.end - Vector2i.ONE, RoadSystem.Kind.QUAY_HIGH)
				if sim.harbour.berth():
					return r
	check(false, "a high quay is built")
	return Rect2i()


func _ready(sim: Simulation, id: int) -> Building:
	var b: Building = sim.buildings.buildings.get(id)
	if b == null:
		return null
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	return b


func _places(sim: Simulation, r: Rect2i) -> void:
	var land := Vector2i(r.position.x + 10, r.position.y - 40)
	check(sim.buildings.check(&"harbour_crane", land, 0) == BuildingSystem.Problem.NO_QUAY, "no crane on the grass")
	check(sim.buildings.check(&"harbour_crane", r.position + Vector2i(14, 6), 0) == BuildingSystem.Problem.NO_QUAY, "nor in the middle of the quay")
	var def: BuildingDef = sim.building_defs[&"harbour_store"]
	var on_land := false
	for z: int in range(0, 60, 5):
		for x: int in range(-60, 60, 12):
			on_land = on_land or sim.buildings.check(def.id, land + Vector2i(x, -z), 0) == BuildingSystem.Problem.NONE
	check(on_land, "the warehouse stands on land as well")


func _crane(sim: Simulation, r: Rect2i) -> Building:
	var b := sim.harbour.berth()
	var def: BuildingDef = sim.building_defs[&"harbour_crane"]
	var spot := HarbourCranes.nearest(sim, def, Vector2i(r.end.x - 9, r.end.y - 3), 14)
	check(spot.z >= 0, "the crane finds the edge of the quay")
	if spot.z < 0:
		return null
	var id := sim.buildings.place(&"harbour_crane", Vector2i(spot.x, spot.y), spot.z)
	var crane: Building = sim.buildings.buildings[id]
	check(crane.quay and crane.base_height > sim.region.water_level, "it stands on the stones")
	check(b != null and sim.harbour.berth() != null, "the king's ship still has its place")
	check(sim.cranes._cranes().is_empty(), "a building site lifts nothing")
	_ready(sim, id)
	check(sim.cranes._cranes() == [id], "a finished crane does")
	var door := sim.routine.door_cell(crane)
	check(sim.roads.has_deck(door) and sim.buildings.occupancy[door] == 0, "and one gets to it over the quay")
	var plan := sim.roads.plan(crane.origin, crane.origin + Vector2i(4, 4), RoadSystem.Kind.NONE)
	var under := 0
	for cell: int in FieldPlan.rect_cells(crane.rect(), sim.region.size):
		under += int(plan.cells.has(cell))
	check(under == 0, "nobody takes the quay from under it")
	return crane


func _on_stones(sim: Simulation, r: Rect2i, crane: Building) -> void:
	var def: BuildingDef = sim.building_defs[&"harbour_store"]
	var placed := 0
	for z: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if placed == 0 and HarbourCranes.quay_level(sim, Rect2i(x, z, 18, 10)) >= 0 and sim.buildings.check(def.id, Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				placed = sim.buildings.place(def.id, Vector2i(x, z), 0)
	var b := _ready(sim, placed)
	check(b != null and b.quay and b.base_height == crane.base_height, "the warehouse stands on the quay too")
	if b:
		check(sim.routine.door_cell(b) >= 0, "with a way to its door")
		check(b in sim.logistics.stores(), "and is a store")


func _staff(sim: Simulation, b: Building) -> void:
	b.wanted_workers = 2
	sim.workforce.mark_changed()
	for i: int in 200:
		sim.step()
		if b.workers == 2 and sim.logistics.working_hours():
			return


## The king's ship at the crane's foot.
func _king(sim: Simulation, crane: Building) -> void:
	_staff(sim, crane)
	check(crane.workers == 2, "two people walk in its wheels")
	var berth := sim.harbour.berth()
	check(sim.cranes.at(berth.place, deg_to_rad(berth.yaw), HarbourSystem.HALF_LENGTH, false) == null, "the king's ship lies where it used to")
	var spot := HarbourCranes.nearest(sim, sim.building_defs[&"harbour_crane"], berth.foot - berth.out * 2, 9)
	check(spot.z >= 0, "there is room for a crane beside it")
	if spot.z < 0:
		return
	var second := _ready(sim, sim.buildings.place(&"harbour_crane", Vector2i(spot.x, spot.y), spot.z))
	berth = sim.harbour.berth()
	check(berth != null and sim.cranes.at(berth.place, deg_to_rad(berth.yaw), HarbourSystem.HALF_LENGTH, false) == second, "which serves it")
	check(sim.buildings.occupancy[sim.region.index(berth.foot.x, berth.foot.y)] == 0, "and the gangplank does not end in the crane")
	sim.buildings.demolish(second.id)


func _hands(sim: Simulation, crane: Building) -> void:
	check(sim.cranes.lot_ticks(15) == 15 and sim.cranes.lift(Letters.QUAY) == 1, "without a ship it helps nobody")
	var boat := _boat(sim, crane)
	var place := SeaTrade.place_id(boat.id)
	check(sim.cranes.lift(place) == 2, "a ship at its foot takes twice as much at once")
	sim.fleet.trade.sale[&"wool"] = 0
	var cap: int = sim.balance.carry_capacity
	var door := sim.routine.door_cell(crane)
	var one := sim.logistics._for_the_ships(door)
	check(one != null and one.count == cap * 2, "a porter brings a double load (%s)" % (one.count if one else 0))
	var docker := sim.logistics._for_the_ships(door, LogisticsSystem.DOCKER_LOADS)
	check(docker != null and docker.count == cap * 3, "a docker three (%s)" % (docker.count if docker else 0))
	sim.privileges.grant(&"crane")
	check(sim.cranes.lift(place) == 3, "with the king's permission three times as much")
	sim.privileges.granted.clear()
	sim.privileges._effects.clear()
	crane.paused = true
	check(sim.cranes.lift(place) == 1, "a crane nobody works at helps nobody")
	crane.paused = false
	sim.cranes.note(place, &"wool")
	check(sim.cranes.job(crane).get("good", &"") == &"wool", "it lifts what is brought")


## A cog that lies under the hook.
func _boat(sim: Simulation, crane: Building) -> Boat:
	var boat := Boat.new()
	boat.id = 77
	boat.kind = &"cog"
	boat.name = "Próbna"
	var out := Vector2(0, 1).rotated(-crane.rotation * PI * 0.5)
	var at := crane.middle() + out * (2.5 + sim.ship_defs[&"cog"].half_width + 0.3)
	boat.add_key(0.0, at, rad_to_deg(atan2(-out.y, out.x)))
	boat.place = Vector3i(roundi(at.x * 100), roundi(at.y * 100), 0)
	boat.has_place = true
	boat.phase = Boat.Phase.MOORED
	boat.out = Vector2i(out.round())
	sim.fleet.boats[boat.id] = boat
	return boat


func _view(sim: Simulation, crane: Building) -> void:
	for id: StringName in [DockModels.STORE, DockModels.CRANE]:
		var def: BuildingDef = sim.building_defs[id]
		var b: Building = null
		for other: Building in sim.buildings.buildings.values():
			if other.def_id == id:
				b = other
		if b == null:
			continue
		var most := BuildingModels.finished(def, b, true).get_faces().size() / 3
		check(most > 500 and most < 24000, "%s is not too heavy (%d)" % [id, most])
		check(BuildingModels.finished(def, b, false).get_faces().size() / 3 < 5000, "and light from afar")
		for share: float in [0.0, 0.3, 0.7, 1.0]:
			check(BuildingModels.build(def, b, share).get_surface_count() > 0, "%s grows (%.1f)" % [id, share])
	for id: StringName in [DockModels.STORE, DockModels.CRANE]:
		for i: int in (sim.building_defs[id] as BuildingDef).work_spots.size():
			check((sim.building_defs[id] as BuildingDef).spot_in_open(i), "people of %s are seen at work" % id)
	var view := HarbourCraneView.new()
	view.setup(sim, crane, StandardMaterial3D.new())
	var jump := 0.0
	var before := Vector3.INF
	view.advance(0.0)
	check(view.busy(), "the crane has something to do")
	var turned := false
	var downs := 0
	for i: int in 300:
		view.advance(0.1)
		turned = turned or view.turning()
		downs += int(view.put_down())
		if before != Vector3.INF:
			jump = maxf(jump, before.distance_to(view._hook.position))
		before = view._hook.position
		if view._hook.position.y < DockModels.FLOOR:
			check(crane.base_height * RegionMap.HEIGHT_STEP + view._hook.position.y > sim.region.water_level_m(), "the hook stays out of the water")
	check(jump < 1.2, "the hook does not jump (%.2f)" % jump)
	check(absf(HarbourCraneView.rope(0.0)) < 0.01 and absf(HarbourCraneView.rope(0.9999)) < 0.01, "a round ends where it began")
	check(turned and downs >= 1 and downs <= ceili(300 * 0.1 / HarbourCraneView.ROUND) + 1, "it creaks, and every load is put down once (%d)" % downs)
	view.free()


func _saves(sim: Simulation) -> void:
	sim.fleet.boats.erase(77)
	for id: int in sim.logistics.hauls.keys():
		if sim.logistics.hauls[id].building_id == SeaTrade.place_id(77):
			sim.logistics.hauls.erase(id)
	var other := _new()
	other.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	for b: Building in sim.buildings.buildings.values():
		var c: Building = other.buildings.buildings[b.id]
		check(c.quay == b.quay and c.base_height == b.base_height and c.gate == b.gate, "%s comes back from a save as it was" % b.def_id)
	check(other.harbour.berth() != null, "and the harbour works after it")


func _gone(sim: Simulation, crane: Building) -> void:
	sim.buildings.demolish(crane.id)
	check(not sim.buildings.buildings.has(crane.id) and sim.cranes._cranes().is_empty(), "a crane can be taken down")
	var free := true
	for cell: int in FieldPlan.rect_cells(crane.rect(), sim.region.size):
		free = free and sim.buildings.occupancy[cell] == 0 and sim.roads.has_deck(cell)
	check(free, "and the quay is left")


## Real work: the king's ship comes, dockers and crane at work; faster than without them and nothing gets lost.
func _whole_day() -> void:
	var sim := _sim()
	var r := _quay(sim)
	var spot := HarbourCranes.nearest(sim, sim.building_defs[&"harbour_crane"], Vector2i(r.end.x - 9, r.end.y - 3), 14)
	var crane := _ready(sim, sim.buildings.place(&"harbour_crane", Vector2i(spot.x, spot.y), spot.z))
	var store := 0
	for z: int in range(r.position.y - 30, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if store == 0 and sim.buildings.check(&"harbour_store", Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				store = sim.buildings.place(&"harbour_store", Vector2i(x, z), 0)
	var b := _ready(sim, store)
	check(b != null, "a warehouse near the quay")
	var docker_ships := 0
	var under_way := 0
	for i: int in 3 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		if i == GameCalendar.MINUTES_PER_DAY:
			_boat(sim, crane)
			sim.fleet.trade.sale[&"wool"] = 0
		for id: int in sim.logistics.hauls:
			var h: Haul = sim.logistics.hauls[id]
			if h.building_id < 0 and h.loaded:
				under_way = maxi(under_way, h.count)
				if sim.population.citizens[id].workplace_id == store:
					docker_ships += 1
	check(docker_ships > 0, "dockers carry goods to the ship")
	check(under_way >= sim.balance.carry_capacity * 2, "more than anybody carries by hand (%d)" % under_way)
