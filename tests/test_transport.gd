extends "res://tests/test_base.gd"
## Carrying goods (M10): who carries, no goods lost or made on the way, distance matters, nothing stuck for
## good, demolishing and saving in the middle of a trip, old saves, and loads that can be seen.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_free_hands()
	_porters()
	_own_workers()
	_everyone_works()
	_distance()
	_demolish()
	_save_load()
	_whole_settlement()
	_one_mill()
	_from_nothing()
	_sums()
	await _view()


func _sim(families: int, p_seed: int = 1234) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = p_seed
	setup.starting_families = families
	setup.starting_children = 0
	setup.starting_goods[&"bread"] = 5000
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


## A finished building about `away` metres from the camp.
func _build(sim: Simulation, def_id: StringName, away: float) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	var best := Vector2i(-1, -1)
	var best_d := INF
	for z: int in range(2, 116):
		for x: int in range(2, 116):
			var d := absf((Vector2(x, z) + Vector2(defs.building(def_id).footprint) * 0.5).distance_to(camp) - away)
			if d < best_d and sim.buildings.check(def_id, Vector2i(x, z), 0) == BuildingSystem.Problem.NONE \
					and not sim.paths.route(sim.routine.camp(), sim.region.index(x, z)).is_empty() and _dry(sim, x, z):
				best = Vector2i(x, z)
				best_d = d
	var b: Building = sim.buildings.buildings[sim.buildings.place(def_id, best, 0)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	return b


func _dry(sim: Simulation, x: int, z: int) -> bool:
	for cell: int in sim.paths.route(sim.routine.camp(), sim.region.index(x, z)):
		if sim.paths.is_water(cell):
			return false
	return true


func _steps(sim: Simulation, n: int) -> void:
	for i: int in n:
		sim.step()


## All of one kind of goods: in the stock, in buildings, in people's hands and (wood) in trees that lie cut.
func _all(sim: Simulation, good: StringName) -> int:
	var n: int = sim.stockpile.amount(good) + sim.logistics.carried().get(good, 0)
	for id: int in sim.buildings.buildings:
		var b: Building = sim.buildings.buildings[id]
		n += b.input.get(good, 0) + b.output.get(good, 0)
		n += sim.building_defs[b.def_id].recipe_outputs[good] if good == &"wood" and b.felled_tick >= 0 else 0
	if good == &"wood":
		for c: Citizen in sim.population.citizens.values():
			n += c.wood
	return n


func _free_hands() -> void:
	var sim := _sim(3)
	var b := _build(sim, &"woodcutter", 34.0)
	var start := sim.stockpile.amount(&"wood")
	var cut: Array[int] = [0]
	sim.events.trees_removed.connect(func(cells: PackedInt32Array) -> void: cut[0] += cells.size())
	var kept := true
	var seen := false
	for i: int in 3 * DAY:
		sim.step()
		kept = kept and _all(sim, &"wood") == start + cut[0] * defs.buildings[&"woodcutter"].recipe_outputs[&"wood"]
		for id: int in sim.logistics.hauls:
			seen = seen or (sim.logistics.hauls[id].loaded and sim.population.citizens[id].workplace_id == 0)
	check(kept and cut[0] > 5, "no wood is lost or made on the way (%d trees)" % cut[0])
	check(seen and sim.stockpile.amount(&"wood") > start, "people without a job carry it to the camp (%d)" % (sim.stockpile.amount(&"wood") - start))
	check(b.output.get(&"wood", 0) <= ProductionSystem.MIN_BUFFER, "the building holds no more than it can")


func _porters() -> void:
	var sim := _sim(4)
	var store := _build(sim, &"storehouse", 12.0)
	var mill := _build(sim, &"sawmill", 26.0)
	check(not sim.logistics.camp_is_store(), "a storehouse takes over from the camp")
	sim.step()
	check(store.workers == 4 and mill.workers == 3, "porters are employed like other workers")
	var porters := false
	var limits := true
	for i: int in 2 * DAY:
		sim.step()
		limits = limits and mill.input.get(&"wood", 0) <= ProductionSystem.MIN_BUFFER and sim.stockpile.amount(&"wood") >= 0
		for id: int in sim.logistics.hauls:
			var h := sim.logistics.hauls[id]
			limits = limits and h.count <= sim.balance.carry_capacity
			porters = porters or (h.loaded and sim.population.citizens[id].workplace_id == store.id)
	check(porters, "porters carry")
	check(limits, "nobody brings too much or carries more than they can")
	check(sim.stockpile.amount(&"planks") > 50, "the sawmill works from the stock and its planks come back (%d)" % sim.stockpile.amount(&"planks"))


func _own_workers() -> void:
	var sim := _sim(1)  # two people, both woodcutters, nobody else
	_build(sim, &"woodcutter", 34.0)
	var start := sim.stockpile.amount(&"wood")
	_steps(sim, 5 * DAY)
	check(sim.workforce.unemployed() == 0 and sim.stockpile.amount(&"wood") > start,
		"with nobody to carry the workers go themselves (%d)" % (sim.stockpile.amount(&"wood") - start))


## No porters and nobody without a job: goods do not wait until a building is full, and nobody forgets a closed one.
func _everyone_works() -> void:
	var sim := _sim(4)  # eight people
	var huts: Array[Building] = []
	for i: int in 4:
		huts.append(_build(sim, &"woodcutter" if i < 2 else &"sawmill", 22.0 + 5.0 * i))
	sim.stockpile.add(&"wood", 300)
	var closed := huts[3]
	_steps(sim, DAY)
	check(sim.workforce.unemployed() == 0 and sim.logistics.short_of_hands(), "everybody has a job and nobody carries")
	closed.paused = true
	closed.output[&"planks"] = 11
	sim.workforce.mark_changed()
	var most := 0
	var nights: Array[int] = []
	for i: int in 3 * DAY:
		sim.step()
		for b: Building in huts.slice(0, 3):
			for good: StringName in b.output:
				most = maxi(most, b.output[good])
		if sim.calendar.minute_of_day(sim.tick) == 22 * 60:
			var left := 0
			for b: Building in huts:
				for good: StringName in b.output:
					left += b.output[good]
			nights.append(left)
	check(nights.max() <= 6 and closed.output[&"planks"] == 0, "in the evening everything is in the store, also from the closed one (%s left)" % str(nights))
	check(most <= sim.balance.carry_capacity + 4, "and by day no more than a load waits (%d)" % most)
	var crew := _build(sim, &"storehouse", 14.0)
	crew.wanted_workers = 4
	crew.priority = 2
	sim.workforce.mark_changed()
	_steps(sim, 10)
	check(crew.workers == 0 or not sim.logistics.short_of_hands(), "porters relieve them (%d)" % crew.workers)


func _distance() -> void:
	var made: Array[int] = []
	for away: float in [12.0, 50.0]:
		var sim := _sim(3)  # six people, all in two sawmills: the longer they walk, the less they saw
		sim.stockpile.add(&"wood", 500)
		_build(sim, &"sawmill", away)
		_build(sim, &"sawmill", away)
		var start := _all(sim, &"planks")
		_steps(sim, 4 * DAY)
		made.append(_all(sim, &"planks") - start)
	check(made[0] > made[1] * 1.08 and made[1] > 0, "near the store more planks are made than far away (%d / %d)" % made)


func _demolish() -> void:
	var sim := _sim(4)
	var mill := _build(sim, &"sawmill", 25.0)
	var to_mill := 0
	while to_mill == 0 and sim.tick < DAY:
		sim.step()
		for id: int in sim.logistics.hauls:
			if sim.logistics.hauls[id].loaded and sim.logistics.hauls[id].deliver:
				to_mill = id
	var wood := _all(sim, &"wood")
	sim.buildings.demolish(mill.id)
	check(to_mill != 0 and _all(sim, &"wood") == wood, "demolished with wood on the way: nothing lost")
	_steps(sim, 200)
	check(sim.logistics.hauls.is_empty() and sim.stockpile.amount(&"wood") == wood, "and it comes back to the store")
	var store := _build(sim, &"storehouse", 25.0)
	_build(sim, &"woodcutter", 15.0)
	_steps(sim, DAY)
	sim.buildings.demolish(store.id)
	_steps(sim, 2 * DAY)
	check(sim.logistics.camp_is_store() and sim.stockpile.amount(&"wood") > wood, "without its storehouse the settlement uses the camp again")


func _save_load() -> void:
	var a := _sim(4)
	_build(a, &"woodcutter", 20.0)
	_build(a, &"sawmill", 25.0)
	_build(a, &"storehouse", 15.0)
	while a.logistics.carried().is_empty():
		a.step()
	var state: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	var b := _sim(1, 5)
	b.from_dict(state)
	check(b.logistics.carried() == a.logistics.carried(), "loads in hands are saved")
	_steps(a, 3 * DAY)
	_steps(b, 3 * DAY)
	check(JSON.parse_string(JSON.stringify(a.to_dict())) == JSON.parse_string(JSON.stringify(b.to_dict())), "a loaded game goes on the same")

	# a save from before M10
	state.erase("logistics")
	for e: Dictionary in state["buildings"]["buildings"]:
		if e["def"] == "storehouse":
			e["wanted"] = 0
	var old := _sim(1, 5)
	old.from_dict(state)
	old.step()
	check(old.workforce.workers_of(old.logistics.stores()[0].id).size() > 0, "in an old save storehouses get porters")
	_steps(old, DAY)
	check(old.stockpile.amount(&"planks") > 0, "and it goes on")


## Everything together, as a player would build it: the food chain must feed everyone.
func _whole_settlement() -> void:
	var sim := _sim(9)
	sim.stockpile.amounts[&"bread"] = 160
	for want: Array in [[&"storehouse", 10.0], [&"field", 22.0], [&"mill", 20.0], [&"bakery", 16.0], [&"woodcutter", 25.0], [&"sawmill", 24.0]]:
		_build(sim, want[0], want[1])
	# ripe on the first day of summer
	for b: Building in sim.farming.fields():
		Farming.put(b, sim.building_defs[b.def_id], Farming.SOWN, sim.tick)
	_steps(sim, 6 * DAY)
	var t := Time.get_ticks_usec()
	_steps(sim, 6 * DAY)
	print("%.3f ms per tick" % ((Time.get_ticks_usec() - t) / 1000.0 / (6 * DAY)))
	print("stock after 12 days: ", sim.stockpile.amounts)
	var food := sim.stockpile.amount(&"bread") + sim.food.grain_reserve()
	check(sim.food.hungry_families() == 0 and sim.stockpile.amount(&"bread") > 60 and food > sim.food.daily_need() * 18,
		"18 people live on one field until the next harvest (%d loaves, %d with the grain)" % [sim.stockpile.amount(&"bread"), food])
	check(sim.stockpile.amount(&"planks") > 100, "and have planks to build with (%d)" % sim.stockpile.amount(&"planks"))


## One mill and one bakery are enough for the harvest of six fields.
func _one_mill() -> void:
	var sim := _sim(16)  # 32 grown-ups
	sim.stockpile.amounts.clear()
	_build(sim, &"storehouse", 12.0)
	_build(sim, &"mill", 14.0)
	_build(sim, &"bakery", 16.0)
	for i: int in 6:
		_build(sim, &"field", 24.0)
	sim.stockpile.add(&"grain", 576 * 6)
	_steps(sim, 3 * DAY)
	var bread := sim.stockpile.amount(&"bread")
	_steps(sim, 3 * DAY)
	var per_day := (sim.stockpile.amount(&"bread") - bread) / 3.0 + sim.food.daily_need()
	print("six fields, one mill, one bakery: %.0f loaves a day" % per_day)
	check(per_day > 120.0, "one mill and one bakery keep up with six fields")


## With no goods at all a settlement can still get to planks: nobody is ever stuck.
func _from_nothing() -> void:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.starting_goods.clear()
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	var sawmill := false
	_build(sim, &"woodcutter", 34.0)
	for i: int in 8 * DAY:
		sim.step()
		if not sawmill and sim.stockpile.has_all(defs.building(&"sawmill").build_cost):
			sawmill = true
			_build(sim, &"sawmill", 22.0)
	check(sawmill and sim.stockpile.amount(&"planks") > 0, "from nothing to planks (%d)" % sim.stockpile.amount(&"planks"))


## The sums of promised goods kept on the way are the same as counted from all the trips.
func _sums() -> void:
	var sim := _sim(8)
	for want: Array in [[&"storehouse", 10.0], [&"field", 22.0], [&"mill", 20.0], [&"bakery", 16.0], [&"woodcutter", 25.0], [&"sawmill", 24.0]]:
		_build(sim, want[0], want[1])
	var same := true
	var seen := 0
	for i: int in 2 * DAY:
		sim.step()
		if i == DAY:
			var ids := sim.buildings.buildings.keys()
			sim.buildings.demolish(ids[-1])
		if i % 7:
			continue
		var fresh := LogisticsSystem.new(sim)
		fresh.from_dict(sim.logistics.to_dict())
		seen = maxi(seen, sim.logistics.hauls.size())
		for id: int in sim.buildings.buildings:
			for good: StringName in [&"grain", &"flour", &"bread", &"wood", &"planks"]:
				for deliver: bool in [false, true]:
					same = same and sim.logistics._promised(id, good, deliver) == fresh._promised(id, good, deliver)
				same = same and sim.logistics._booked.get(good, 0) == fresh._booked.get(good, 0)
	check(same and seen > 1, "promised goods are always counted right (%d trips at once)" % seen)


func _view() -> void:
	var sim := _sim(4)
	_build(sim, &"sawmill", 25.0)
	var view: Node3D = (load("res://src/view/citizens/citizens_view.gd") as GDScript).new()
	root.add_child(view)
	view.setup(sim, SimClock.new(), StandardMaterial3D.new())
	while sim.logistics.carried().is_empty():
		sim.step()
	await wait_frames(2)
	var good: StringName = sim.logistics.carried().keys()[0]
	check(view._loads.has(good) and view._loads[good].visible_instance_count > 0, "the load is seen in the arms (%s)" % good)
	view.queue_free()
	await wait_frames(1)
