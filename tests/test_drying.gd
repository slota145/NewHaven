extends "res://tests/test_base.gd"
## Fishers at a hut with a deck: they gut what they have brought and hang it up, and on the racks hangs what is
## really there. Gulls like the posts.


func run() -> void:
	_ways()
	_racks()
	_work()
	_brought()
	await _seen()
	await _gulls()


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 192
	setup.starting_families = 4
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _hut(sim: Simulation) -> Building:
	sim.step()
	var def: BuildingDef = defs.building(FisherModels.HUT)
	var camp := Vector2i(sim.routine.campfire % sim.region.size, floori(float(sim.routine.campfire) / sim.region.size))
	for reach: int in range(6, 90, 4):
		for z: int in range(-reach, reach + 1, 4):
			for x: int in range(-reach, reach + 1, 4):
				var at := camp + Vector2i(x, z)
				if maxi(absi(x), absi(z)) < reach - 3 or sim.buildings.check(def.id, at, 0) != BuildingSystem.Problem.NONE or sim.buildings.grounds_at(def, at, 0).boats < 2:
					continue
				var b: Building = sim.buildings.buildings[sim.buildings.place(def.id, at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _ways() -> void:
	var def: BuildingDef = defs.building(FisherModels.HUT)
	var body := Rect2(Vector2(def.plot()) * -0.5, def.plot())
	var walls := BuildingModels.covered(def)
	for station: int in 4:
		for first: int in [0, 3, 10, 23]:
			for n: int in [1, 3]:
				var ok := true
				var smooth := true
				var last := FishWork.place(station, 30.0, first, n)
				for i: int in 3000:
					var at := FishWork.place(station, 30.0 - i * 0.01, first, n)
					var p := Vector2(at.x, at.y)
					ok = ok and (body.has_point(p) or FisherModels.PLOT.has_point(p)) and not walls.has_point(p)
					for x: float in FishWork.POLES:
						# not through the racks
						ok = ok and (absf(p.x - x) > 0.4 or p.y > 3.2)
					smooth = smooth and p.distance_to(Vector2(last.x, last.y)) < 0.06
					last = at
				check(ok and smooth, "table %d, place %d, %d fish: a clear way without jumps" % [station, first, n])
	for spot: Vector3 in FishWork.NET:
		check(body.has_point(Vector2(spot.x, spot.y)) and not walls.has_point(Vector2(spot.x, spot.y)), "a place at the net")


func _racks() -> void:
	var def: BuildingDef = defs.building(FisherModels.HUT)
	var taken: Dictionary[Vector3, bool] = {}
	var ok := true
	for i: int in FishWork.MOST:
		var at := FishWork.slot(i).origin
		taken[at] = true
		ok = ok and FisherModels.PLOT.has_point(Vector2(at.x, at.z)) and at.y - 0.58 > BuildingModels.FLOOR_Y
	check(ok and taken.size() == FishWork.MOST, "each fish has a place of its own over the boards")
	check(FishWork.MOST >= ProductionSystem.buffer_limit(def, def.recipe_outputs, &"fish"), "also when nobody fetches them")
	check(FishWork.hanging(5, 2) == 3 and FishWork.hanging(0, 2) == 0 and FishWork.hanging(99, 0) == FishWork.MOST, "without those not hung up yet")


## No fish is lost or doubled on its way from the table to the rack.
func _work() -> void:
	for n: int in [1, 2, 4]:
		var ok := true
		for i: int in 2600:
			var left := 26.0 - i * 0.01
			var count := FishWork.fish(0, left, 3, n).size()
			var basket := FishWork.basket(0, left, 3, n)
			if FishWork.carries(left):
				ok = ok and count == 0 and basket.is_empty()
			else:
				ok = ok and count + (basket[1] as int) == n
		check(ok, "%d fish stay %d all the time" % [n, n])
		var end := FishWork.fish(0, 0.0, 3, n)
		for i: int in n:
			ok = ok and (end[i][1] as Transform3D).is_equal_approx(FishWork.slot(3 + i))
		check(ok and FishWork.gutted(FishWork.GO + 0.01, n) == n, "gutted before they go, and hung at their places")


func _brought() -> void:
	var sim := _sim()
	var hut := _hut(sim)
	var ok := true
	var times := 0
	var before := 0
	var saved := false
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		var there: int = hut.output.get(&"fish", 0)
		var fresh := 0
		for c: Citizen in sim.workforce.workers_of(hut.id):
			if c.splits == 0:
				continue
			ok = ok and c.act == Citizen.Act.WORK and c.walk == null and c.building_id == hut.id and c.fish == 0
			if c.until_tick - sim.tick >= RoutineSystem.HUT_TICKS:
				fresh += c.splits
			if not saved:
				saved = Citizen.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))).splits == c.splits
		if there > before:
			times += 1
			ok = ok and fresh >= there - before
		before = there
	check(ok and times > 0 and saved, "all they bring they hang up, at the hut and nowhere else (%d times)" % times)


func _seen() -> void:
	var sim := _sim()
	var hut := _hut(sim)
	var view := CitizensView.new()
	root.add_child(view)
	view.setup(sim, null, null)
	var right := true
	var hangs := 0
	var busy := 0
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		var at_work := view._splitting(hut.id, FisherModels.HUT)
		if at_work.is_empty() and i % 40:
			continue
		view._process(0.05)
		var drawn: int = view._load_counts.get(&"dry_fish", 0) + view._load_counts.get(&"dry_red", 0)
		var fish: int = hut.output.get(&"fish", 0)
		var waiting := 0
		for c: Citizen in at_work:
			waiting += c.splits
			busy += 1
			hangs += int(view._left(c) < FishWork.THERE)
		right = right and drawn <= maxi(fish, waiting) and (waiting or drawn == mini(fish, FishWork.MOST))
	check(right, "never more fish on the racks than there are")
	check(busy > 20 and hangs > 5, "their work is seen (%d ticks, %d of them hanging up)" % [busy, hangs])
	hut.shape = PackedInt32Array()
	hut.body = Rect2i()
	hut.output[&"fish"] = 5
	view._process(0.05)
	check(view._load_counts.get(&"dry_fish", 0) == 0, "an old hut stays as it was")
	# taken down while somebody stands there with a rod
	var out := false
	for i: int in GameCalendar.MINUTES_PER_DAY:
		sim.step()
		out = sim.workforce.workers_of(hut.id).any(func(c: Citizen) -> bool: return c.act == Citizen.Act.FISH and c.fish_since >= 0)
		if out:
			break
	sim.buildings.demolish(hut.id)
	view._process(0.05)
	check(out and view._load_counts.get(&"dry_fish", 0) == 0, "with the hut goes its fish, and nobody minds the rod")
	view.queue_free()
	await wait_frames(1)


func _gulls() -> void:
	var sim := _sim()
	var life := PortLifeView.new()
	root.add_child(life)
	life.setup(sim, null)
	await wait_frames(2)
	check(life.gulls.is_empty(), "no hut, no gulls")
	var hut := _hut(sim)
	await wait_frames(2)
	check(life.gulls.size() == PortLifeView.GULLS_AT_HUT and life._perches.size() == FisherModels.perches(hut).size(), "gulls live at the first fishers' hut")
	var middle := ProductionSystem.centre(hut)
	check(life.how_near(Vector3(middle.x, 0, middle.y)) == 0.0, "a hut alone does not sound like a port")
	sim.buildings.demolish(hut.id)
	await wait_frames(2)
	check(life.gulls.is_empty() and life._perches.is_empty(), "and leave when it is gone")
	life.queue_free()
	await wait_frames(1)
