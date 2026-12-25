extends "res://tests/test_base.gd"
## The big shipyard and the brigs: where it can stand, what it builds, the launch, the mooring and a voyage.

const SEEDS: Array[int] = [1234, 7, 99, 5]


func run() -> void:
	_places()
	var sim := _sim()
	var yard := _yard(sim)
	_floor(sim, yard)
	_orders(sim, yard)
	_views(sim, yard)
	_people(sim, yard)
	_quay(sim, yard)
	_life(sim, yard)


func _sim(world_seed := 1234, free := true) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = world_seed
	setup.free_building = free
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, {}, {}, defs.ships)


func _spot(sim: Simulation) -> Vector3i:
	return ShoreFace.nearest(sim, sim.building_defs[&"big_shipyard"], Vector2i(roundi(sim.region.size * 0.5), sim.region.size - 40), 90)


func _places() -> void:
	for s: int in SEEDS:
		var sim := _sim(s)
		var spot := _spot(sim)
		check(spot.z >= 0, "the big shipyard finds a place in region %d" % s)


func _yard(sim: Simulation) -> Building:
	sim.stockpile.add_all({&"bread": 3000, &"wood": 900, &"planks": 900, &"stone": 1500} as Dictionary[StringName, int])
	var spot := _spot(sim)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"big_shipyard", Vector2i(spot.x, spot.y), spot.z)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	return b


## What is drawn is what people walk on.
func _floor(sim: Simulation, b: Building) -> void:
	var off: Array = []
	for row: int in ShoreFace.BIG_DEEP:
		for u: int in 28:
			var p := ShoreFace.cell_at(b.rect(), b.rotation, u, row)
			if sim.region.is_water(p.x, p.y):
				continue
			var y := b.base_height * RegionMap.HEIGHT_STEP + BigYardModels.floor_y(ShipyardModels.high_of(b), u - 13.5, row - 17.5)
			var under := y - sim.region.height_m(p.x, p.y)  # the paving is a step thick
			if under < 0.2:
				off.append([u, row, y, sim.region.height_m(p.x, p.y)])
	check(off.is_empty(), "no ground sticks out of the paving: %s" % str(off.slice(0, 6)))


func _orders(sim: Simulation, b: Building) -> void:
	sim.fleet.order(b.id, "Mały", &"cog")
	check(b.order == null, "small ships are built in the small yard")
	check(not ShoreFace.builds(sim.building_defs[&"shipyard"], sim.ship_defs[&"brig"]), "and brigs only in the big one")
	sim.fleet.order(b.id, "Gruba Wanda", &"brig")
	check(b.order != null and b.order.kind == &"brig", "a brig is ordered")


func _views(sim: Simulation, b: Building) -> void:
	var high := ShipyardModels.high_of(b)
	var look := ShipLook.of(&"brig")
	var tight := true
	var boards := true
	var stocks := BigYardModels.stocks(high, look.foot)
	for k: int in 14:
		check_mesh(look.hull(maxf(k * 0.5, 0.2)), "the brig at stage %.1f" % (k * 0.5))
		BigYardModels.staging(k * 0.5, high, look)
	for z: int in range(-8, 9):
		var p := stocks * Vector3(look.side(1.2, z), 1.2, z)
		boards = boards and absf(p.x) < BigYardModels.BOARDS.x + 0.1
	for i: int in 60:
		var at := BigYardModels.on_slip(high, lerpf(-1.5, 40.0, i / 59.0), look.foot)
		for z: float in [-8.0, 0.0, 6.5]:
			var keel := at * Vector3(0, look.keel, z)
			if keel.z < 17.5:
				tight = tight and keel.y > BigYardModels.floor_y(high, 0.5, keel.z) - 0.05
	check(boards, "the hull fits between the scaffolds")
	check(tight, "and slides over the floor, not through it")
	check(BuildingModels.finished(sim.building_defs[&"big_shipyard"], b, true).get_faces().size() / 3 < 45000, "the yard is not too heavy")
	check_mesh(BigYardModels.site(b, 0.5), "its building site")


func check_mesh(mesh: ArrayMesh, what: String) -> void:
	if mesh.get_surface_count() == 0:
		check(false, what + " is drawn")


## Nobody jumps from place to place, nobody works in the air.
func _people(_sim: Simulation, _b: Building) -> void:
	var jumps := 0
	for spot: int in 6:
		var before := BigYardWork.job(spot, 1.0)
		for i: int in range(1, 6000):
			var built := 1.0 + i / 1000.0
			var j := BigYardWork.job(spot, built)
			if floori(built) == floori(built - 0.001) and j.at.distance_to(before.at) > 1.6:
				jumps += 1
			before = j
	check(jumps == 0, "everybody walks from place to place (%d jumps)" % jumps)
	check(absf(BigYardWork.rope(0.0) - BigYardWork.rope(0.9999)) < 0.01 and absf(BigYardWork.arm(0.0) - BigYardWork.arm(0.9999)) < 0.01, "the crane ends where it begins")


## Where the brig can lie: a high quay in deep water.
func _quay(sim: Simulation, b: Building) -> void:
	var guest := Boat.new()
	guest.kind = &"brig"
	guest.add_key(0.0, ShoreFace.at(b, 0.0, 30.0), 0.0)
	check(not sim.fleet.has_pier(guest), "no place for a brig without a quay")
	for dx: int in [b.size.x + 4, b.size.x + 10, -36, -42, 50, -50]:
		var x := b.origin.x + dx
		if x < 4 or x + 32 > sim.region.size:
			continue
		var z := sim.region.size - 1
		while z > 0 and sim.region.is_water(x + 15, z):
			z -= 1
		for out: int in [8, 12, 16, 20, 24, 28]:
			var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + 30, mini(z + out, sim.region.size - 2)), RoadSystem.Kind.QUAY_HIGH)
			if plan.problem != RoadSystem.Problem.NONE:
				break
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.QUAY_HIGH)
			if sim.fleet.has_pier(guest):
				check(true, "at a high quay there is")
				return
	check(false, "at a high quay there is")


func _until(sim: Simulation, done: Callable, days: float) -> bool:
	for i: int in roundi(days * GameCalendar.MINUTES_PER_DAY):
		if done.call():
			return true
		sim.step()
	return done.call()


func _same(sim: Simulation, what: String) -> void:
	var copy := _sim()
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	for i: int in 120:
		sim.step()
		copy.step()
	check(JSON.stringify(copy.fleet.to_dict()) == JSON.stringify(sim.fleet.to_dict()), "saved and loaded " + what)


## People build a stage, then the launch, the mooring, loading and a voyage.
func _life(sim: Simulation, b: Building) -> void:
	sim.harbour.next_tick = 1 << 40
	sim.population.add_settlers(12, 0)
	b.wanted_workers = 6
	sim.workforce.mark_changed()
	check(_until(sim, func() -> bool: return b.order.stage > 0, 4), "people build the first stage")
	_same(sim, "on the stocks")
	b.order.stage = ShipOrder.STAGES
	b.cycle_active = false
	b.work = 0
	check(_until(sim, func() -> bool: return not sim.fleet.boats.is_empty(), 2), "the launch")
	var boat: Boat = sim.fleet.boats.values()[0]
	_same(sim, "on the slip")
	var land := 0
	while boat.phase in [Boat.Phase.SLIDE, Boat.Phase.REST, Boat.Phase.SAIL] and sim.tick < boat.end_tick() + 5000:
		if boat.phase == Boat.Phase.SAIL:
			var at := boat.pose(sim.tick)
			land += 0 if SeaChart.free_water(sim, Vector2i(Vector2(at.x, at.y).floor()), SeaChart.BIG_DEPTH) else 1
		sim.step()
	check(boat.phase == Boat.Phase.MOORED and land == 0, "it sails to the quay through deep water (%d)" % land)
	var stone := sim.stockpile.amount(&"stone")
	sim.submit(SetSaleCommand.new(&"stone", true, stone - 60))
	check(_until(sim, func() -> bool: return sim.fleet.trade.loaded(boat) > 0, 2), "porters reach it")
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.VOYAGE, 3), "it sails to the Old Continent")
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.MOORED, 6), "and comes home")
	check(boat.earned > 0 and _until(sim, func() -> bool: return sim.stockpile.amount(Letters.GOLD) > 0, 2), "with gold")
