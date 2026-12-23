extends "res://tests/test_base.gd"
## The shipyard: where it can stand, the order with a name, timber for every stage, the launch with a limited crowd,
## the way to a mooring, and saves in the middle of it all.

const SEEDS: Array[int] = [1234, 7, 99]


func run() -> void:
	_places()
	_order_and_launch()
	_calling_off()
	_mooring_at_a_pier()
	_quay()
	_floor()
	_views()
	_people()


func _sim(world_seed := 1234, free := true) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = world_seed
	setup.free_building = free
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _spot(sim: Simulation) -> Vector3i:
	return _spot_near(sim, Vector2i(roundi(sim.region.size * 0.5), sim.region.size - 40), 70)


func _spot_near(sim: Simulation, at: Vector2i, reach: int) -> Vector3i:
	return ShoreFace.nearest(sim, sim.building_defs[&"shipyard"], at, reach)


func _yard(sim: Simulation) -> Building:
	var s := _spot(sim)
	var b: Building = sim.buildings.buildings.get(sim.buildings.place(&"shipyard", Vector2i(s.x, s.y), s.z))
	if b:
		_finish(sim, b)
	return b


func _finish(sim: Simulation, b: Building) -> void:
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})


func _hour(sim: Simulation, hour: int) -> void:
	sim.step()
	while sim.calendar.minute_of_day(sim.tick) != hour * 60:
		sim.step()


func _places() -> void:
	var found := 0
	var slowest := 0
	for s: int in SEEDS:
		var sim := _sim(s)
		var from := Time.get_ticks_msec()
		var spot := _spot(sim)
		slowest = maxi(slowest, Time.get_ticks_msec() - from)
		if spot.z >= 0:
			found += 1
	check(found == SEEDS.size(), "a shipyard finds a place at the sea in every region (%d of %d, %d ms)" % [found, SEEDS.size(), slowest])
	var sim := _sim()
	check(sim.buildings.check(&"shipyard", Vector2i(60, 60), 0) == BuildingSystem.Problem.NO_SHORE, "not in the middle of the land")
	var b := _yard(sim)
	check(b != null and not b.paved, "it stands on the beach")
	if b == null:
		return
	var map := sim.region
	var front := map.height_range(b.rect())
	check(front.y <= b.base_height + 1 and front.x >= map.water_level - 20, "its ground is level and falls to the water")
	check(sim.paths.can_stand(b.door().x, b.door().y), "one can walk in at the back")
	var z := sim.fleet.afloat(b)
	var deep := true
	for k: int in range(-6, 7):
		deep = deep and ShoreFace.depth_m(sim, Vector2i(ShoreFace.at(b, 0.0, z + k).floor())) >= 1.4
	check(deep, "a ship floats where it comes to rest (%d m out)" % z)
	var cell := ShoreFace.lane(b, z, map)[40]
	var p := Vector2i(cell % map.size, floori(cell / float(map.size)))
	check(sim.roads.plan(p, p + Vector2i(2, 2), RoadSystem.Kind.PIER_LOW).problem != RoadSystem.Problem.NONE, "no pier before the slipway")
	check(sim.buildings.check(&"shipyard", b.origin + Vector2i(3, 0), b.rotation) != BuildingSystem.Problem.NONE, "no second one through it")


func _order_and_launch() -> void:
	var sim := _sim()
	sim.population.add_settlers(14, 24)
	sim.stockpile.add_all({&"bread": 3000, &"wood": 100, &"planks": 100} as Dictionary[StringName, int])
	var b := _yard(sim)
	var def: BuildingDef = sim.building_defs[&"shipyard"]
	_hour(sim, 10)
	check(b.status == ProductionSystem.Status.NO_ORDER and b.input.get(&"planks", 0) == 0, "nothing is brought before there is an order")
	check(b.status not in ProductionSystem.PROBLEMS, "waiting for an order is no trouble")
	sim.submit(OrderShipCommand.new(b.id, "  Zośka  "))
	sim.step()
	check(b.order != null and b.order.name == "Zośka", "the cutter has the name the player gave it")
	sim.submit(OrderShipCommand.new(b.id, "Druga"))
	sim.step()
	check(b.order.name == "Zośka", "one ship on the slipway at a time")
	var wood := sim.stockpile.amount(&"wood")
	var start := sim.tick
	var most := 0
	var saved := false
	var workers_there := true
	var gathered := 0
	while b.order and sim.tick < start + 12 * 1440:
		sim.step()
		most = maxi(most, b.input.get(&"planks", 0))
		if b.order and b.order.stage == 3 and b.work > 300 and not saved:
			saved = true
			_same_after_load(sim, "during the building")
		if b.order and b.order.launch_tick >= 0:
			var n := _watchers(sim, b)
			if n > gathered:
				gathered = n
			for c: Citizen in sim.population.citizens.values():
				if c.act == Citizen.Act.WATCH and c.building_id == b.id and c.workplace_id:
					workers_there = false
	check(saved and b.order == null, "the cutter was built in %.1f days" % ((sim.tick - start) / 1440.0))
	check(most <= def.recipe_inputs[&"planks"] * 2, "only the timber it needs is brought (at most %d planks)" % most)
	check(b.input.get(&"planks", 0) == 0 and b.input.get(&"wood", 0) == 0, "and none is left over")
	check(wood > 0, "wood came from the store")
	var minute := sim.calendar.minute_of_day(sim.tick)
	check(minute >= 9 * 60 and minute <= 17 * 60 + 90, "launched in daylight (%d:%02d)" % [floori(minute / 60.0), minute % 60])
	check(gathered >= 4 and gathered <= FleetSystem.CROWD, "some people came to look, but not the whole town: %d of %d" % [gathered, sim.population.citizens.size()])
	var there := 0
	for c: Citizen in sim.population.citizens.values():
		there += 1 if c.act == Citizen.Act.WATCH and c.building_id == b.id and c.walk == null else 0
	check(there >= 4, "and they are there when it begins (%d)" % there)
	check(workers_there, "nobody left their work for it")
	check(sim.fleet.boats.size() == 1, "there is a ship")
	var boat: Boat = sim.fleet.boats.values()[0]
	check(boat.name == "Zośka" and boat.phase == Boat.Phase.SLIDE, "it slides into the water")
	var from := boat.pose(sim.tick)
	for i: int in 12:
		sim.step()
	_same_after_load(sim, "on the slipway")
	var later := boat.pose(sim.tick)
	check(Vector2(from.x, from.y).distance_to(Vector2(later.x, later.y)) > 2.0, "faster and faster")
	var dry := 0
	var crowd := 0
	for i: int in 900:
		sim.step()
		crowd = maxi(crowd, _watchers(sim, b))
		if boat.phase == Boat.Phase.SAIL:
			var at := boat.pose(sim.tick)
			if not SeaChart.free_water(sim, Vector2i(Vector2(at.x, at.y).floor())):
				dry += 1
			if i % 40 == 0 and not saved:
				_same_after_load(sim, "under way")
		if boat.phase == Boat.Phase.MOORED:
			break
	check(crowd <= FleetSystem.CROWD, "the crowd stays small (%d)" % crowd)
	check(boat.phase == Boat.Phase.MOORED and dry == 0, "it sails to its place over deep water")
	_same_after_load(sim, "at anchor")
	sim.submit(OrderShipCommand.new(b.id, ""))
	sim.step()
	check(b.order.name != "" and b.order.name != "Zośka", "a new one gets a free name by itself: %s" % b.order.name)


func _watchers(sim: Simulation, b: Building) -> int:
	var n := 0
	for c: Citizen in sim.population.citizens.values():
		if c.act == Citizen.Act.WATCH and c.building_id == b.id:
			n += 1
	return n


func _same_after_load(sim: Simulation, when: String) -> void:
	var text := JSON.stringify(sim.to_dict())
	var other := _sim(sim.world_seed)
	other.from_dict(JSON.parse_string(text))
	var again := JSON.stringify(other.to_dict())
	var before: Dictionary = JSON.parse_string(text)
	var after: Dictionary = JSON.parse_string(again)
	for d: Dictionary in [before, after]:
		(d["scheduler"]["events"] as Array).sort()  # a heap: any order will do
	var same := JSON.stringify(before) == JSON.stringify(after)
	check(same, "saved and loaded alike %s" % when)
	var copy := _sim(sim.world_seed)
	copy.from_dict(JSON.parse_string(text))
	for i: int in 40:
		other.step()
		copy.step()
	check(JSON.stringify(other.fleet.to_dict()) == JSON.stringify(copy.fleet.to_dict()) and other.fleet.occupied == copy.fleet.occupied, "and it goes on alike %s" % when)


func _calling_off() -> void:
	var sim := _sim(1234, false)
	sim.stockpile.add_all({&"wood": 100, &"planks": 100} as Dictionary[StringName, int])
	var b := _yard(sim)
	sim.fleet.order(b.id, "Pech")
	b.order.stage = 4
	var before := sim.stockpile.amount(&"planks")
	sim.submit(OrderShipCommand.new(b.id, "", true))
	sim.step()
	check(b.order == null and sim.stockpile.amount(&"planks") == before + 12, "half of the planks come back when it is called off")


## A cutter prefers a pier.
func _mooring_at_a_pier() -> void:
	var sim := _sim()
	sim.stockpile.add_all({&"wood": 900, &"planks": 900} as Dictionary[StringName, int])
	var b := _yard(sim)
	var pier := false
	var far := 16 if sim.region.is_water(b.origin.x, b.rect().end.y + 3) else 0
	for dx: int in [-24, -30, 28, 34, 40]:
		var x := b.origin.x + dx
		var z := sim.region.size - 1
		while z > 0 and (not sim.region.in_bounds(x, z) or sim.region.is_water(x, z)):
			z -= 1
		var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + 2, mini(z + 22, sim.region.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
			pier = true
			break
	check(pier, "a pier is built (%d)" % far)
	sim.fleet.order(b.id, "Rybka")
	b.order.stage = ShipOrder.STAGES
	for i: int in 3000:
		sim.step()
		if not sim.fleet.boats.is_empty() and sim.fleet.boats[1].phase == Boat.Phase.MOORED:
			break
	var boat: Boat = sim.fleet.boats.get(1)
	check(boat != null and boat.phase == Boat.Phase.MOORED and boat.out != Vector2i.ZERO, "the cutter lies at the pier")
	if boat == null or boat.out == Vector2i.ZERO:
		return
	var at := boat.pose(sim.tick)
	var wall := Vector2i((Vector2(at.x, at.y) - Vector2(boat.out) * 2.6).floor())
	check(sim.roads.has_deck(sim.region.index(wall.x, wall.y)), "close to its deck")
	sim.fleet.order(b.id, "Drugi")
	b.order.stage = ShipOrder.STAGES
	for i: int in 3000:
		sim.step()
		if sim.fleet.boats.has(2) and sim.fleet.boats[2].phase == Boat.Phase.MOORED:
			break
	var second: Boat = sim.fleet.boats.get(2)
	check(second != null and second.phase == Boat.Phase.MOORED, "a second one finds its own place")
	if second:
		var there := second.pose(sim.tick)
		check(Vector2(there.x, there.y).distance_to(Vector2(at.x, at.y)) > 4.0, "not in the first one")


## Beside a stone quay the yard is paved on its level.
func _quay() -> void:
	var sim := _sim()
	sim.stockpile.add_all({&"stone": 9000} as Dictionary[StringName, int])
	var s := _spot(sim)
	var def: BuildingDef = sim.building_defs[&"shipyard"]
	var rect := Rect2i(Vector2i(s.x, s.y), BuildingSystem.rotated_size(def, s.z))
	var a := ShoreFace.cell_at(rect, s.z, 18, 8)
	var c := ShoreFace.cell_at(rect, s.z, 24, 15)
	var from := Vector2i(mini(a.x, c.x), mini(a.y, c.y))
	var to := Vector2i(maxi(a.x, c.x), maxi(a.y, c.y))
	var plan := sim.roads.plan(from, to, RoadSystem.Kind.QUAY_LOW)
	check(plan.problem == RoadSystem.Problem.NONE, "a quay beside it: %s" % RoadSystem.PROBLEM_TEXT.get(plan.problem, "ok"))
	if plan.problem != RoadSystem.Problem.NONE:
		return
	sim.roads.build(from, to, RoadSystem.Kind.QUAY_LOW)
	var near := _spot_near(sim, Vector2i(from) + Vector2i(-8, 0), 20)
	var paved := false
	for dz: int in range(-14, 15):
		for dx: int in range(-26, 27):
			var o := Vector2i(s.x + dx, s.y + dz)
			if paved or sim.buildings.check(&"shipyard", o, s.z) != BuildingSystem.Problem.NONE:
				continue
			if ShoreFace.survey(sim, Rect2i(o, rect.size), s.z).paved:
				paved = true
				var b: Building = sim.buildings.buildings[sim.buildings.place(&"shipyard", o, s.z)]
				check(b.paved and b.base_height + 1 == sim.region.water_level + 3, "it is level with the quay")
				_finish(sim, b)
				check(sim.fleet.order(b.id, "Kamyk"), "and builds ships")
				_same_after_load(sim, "at a quay")
	check(paved and near.z >= 0, "a yard fits right beside the quay")


## The yard is drawn exactly on the ground that was made for it.
func _floor() -> void:
	var sim := _sim()
	var b := _yard(sim)
	var off: Array = []
	for row: int in ShoreFace.DEEP:
		for u: int in 16:
			var p := ShoreFace.cell_at(b.rect(), b.rotation, u, row)
			if sim.region.is_water(p.x, p.y):
				continue
			var y := b.base_height * RegionMap.HEIGHT_STEP + ShipyardModels.floor_y(ShipyardModels.high_of(b), b.paved, u - 7.5, row - 6.5)
			if absf(y - sim.region.height_m(p.x, p.y)) > 0.01:
				off.append([u, row, y, sim.region.height_m(p.x, p.y)])
	check(off.is_empty(), "the floor of the yard lies on the ground: %s" % str(off.slice(0, 6)))


## Every stage of the ship is drawn, the finished one is not too heavy, and it stands on the slipway.
func _views() -> void:
	var last := 0
	var slowest := 0
	for k: int in range(1, 15):
		var from := Time.get_ticks_msec()
		var mesh := CutterMesh.hull(k * 0.5)
		slowest = maxi(slowest, Time.get_ticks_msec() - from)
		check(mesh.get_surface_count() == 1, "stage %.1f has a model" % (k * 0.5))
		@warning_ignore("integer_division")
		last = mesh.get_faces().size() / 3
	@warning_ignore("integer_division")
	var brig := ShipMesh.hull().get_faces().size() / 3
	check(last < brig * 0.6, "the hull has %d triangles, the brig's %d (%d ms to build at most)" % [last, brig, slowest])
	for paved: bool in [false, true]:
		var b := Building.new()
		b.paved = paved
		b.base_height = 11
		b.ground_low = 6
		var near := ShipyardModels.finished(b, true).get_faces().size() / 3.0
		var far := ShipyardModels.finished(b, false).get_faces().size() / 3.0
		check(far < near * 0.5, "a simple form for the distance (%d of %d triangles)" % [roundi(far), roundi(near)])
	for high: float in [0.5, 1.0, 1.25]:
		var lowest := INF
		var ship := ShipyardModels.stocks(high)
		for z: float in [-4.5, 0.0, 3.5]:
			var p := ship * Vector3(0, CutterMesh.FOOT, z)
			lowest = minf(lowest, p.y - ShipyardModels.rail_y(high, p.z))
		check(lowest > 0.0 and lowest < 0.45, "the keel stands on its blocks (%.2f m over the rails)" % lowest)
	# down the slipway without jumps, and level in the water at its end
	var jump := 0.0
	var before := ShipyardModels.on_slip(1.25, ShoreFace.STOCKS).origin.y
	for i: int in 200:
		var y := ShipyardModels.on_slip(1.25, ShoreFace.STOCKS + i * 0.08).origin.y
		jump = maxf(jump, absf(y - before))
		before = y
	check(jump < 0.06, "it slides evenly (%.3f m)" % jump)
	check(absf(ShipyardModels.on_slip(1.25, ShoreFace.FLOAT_FROM + 1.0).basis.y.y - 1.0) < 0.01, "and floats level")


## Shipwrights never stand in each other or in the crane, and move at the pace of people.
func _people() -> void:
	var close := INF
	var fast := 0.0
	for stage: int in ShipOrder.STAGES:
		var last: Array[Vector2] = []
		for i: int in 961:
			# one tick each, with four of them at work
			var built := stage + minf(i / 960.0, 0.9999)
			var at: Array[Vector2] = []
			for spot: int in 4:
				at.append(ShipWork.job(spot, built).at)
			for a: int in 4:
				for c: int in a:
					close = minf(close, at[a].distance_to(at[c]))
				if not last.is_empty() and spot_moves(stage, built):
					fast = maxf(fast, at[a].distance_to(last[a]))
			last = at
	check(close > 0.6, "they keep apart (%.2f m)" % close)
	check(fast < 0.6, "nobody runs with a plank (%.2f m)" % fast)


## Within a round (between rounds the view lets them walk over).
func spot_moves(_stage: int, built: float) -> bool:
	return fposmod(built * ShipWork.ROUNDS, 1.0) > 0.01 and fposmod(built * ShipWork.ROUNDS * 1.5, 1.0) > 0.01
