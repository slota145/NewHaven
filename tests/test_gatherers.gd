extends "res://tests/test_hunters.gd"
## Gatherers: plants stand in the region and ripen by the seasons, stay empty after they were picked, and what is in the
## basket counts only at the hut. Winter gives nothing.


func run() -> void:
	_plants()
	_seasons()
	_day()
	_winter()
	await _drawn()


func _hut(sim: Simulation) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(12, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if sim.buildings.check(&"gatherer_hut", at, 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(&"gatherer_hut", at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _first(sim: Simulation, kind: ForagePlant.Kind) -> ForagePlant:
	for p: ForagePlant in sim.forage.plants.values():
		if p.kind == kind and sim.forage.grows(p):
			return p
	return null


func _plants() -> void:
	var sim := _sim()
	check(sim.forage.plants.size() > 60 and sim.forage.plants.keys() == _sim().forage.plants.keys(), "the same region has the same plants")
	for cell: int in sim.forage.plants:
		if sim.region.terrain[cell] == RegionMap.WATER or sim.region.has_tree(cell):
			check(false, "no plant grows in water or in a tree")
	var b := _hut(sim)
	for p: ForagePlant in sim.forage.plants.values():
		@warning_ignore("integer_division")
		if b.rect().has_point(Vector2i(p.cell % sim.region.size, p.cell / sim.region.size)) and sim.forage.grows(p):
			check(false, "nothing grows inside a building")


func _seasons() -> void:
	var sim := _sim()
	var day := GameCalendar.MINUTES_PER_DAY
	var season := sim.calendar.days_per_season * day
	var ripe := ForagePlant.State.RIPE
	var at := func(kind: ForagePlant.Kind, seasons: float) -> ForagePlant.State:
		return sim.forage.state(_first(sim, kind), roundi(season * seasons))
	check(at.call(ForagePlant.Kind.HERBS, 0.1) == ripe and at.call(ForagePlant.Kind.BLUEBERRY, 0.1) == ForagePlant.State.YOUNG, "herbs in spring")
	check(at.call(ForagePlant.Kind.BLUEBERRY, 0.8) == ForagePlant.State.FLOWER and at.call(ForagePlant.Kind.BLUEBERRY, 1.5) == ripe, "berries in summer")
	check(at.call(ForagePlant.Kind.MUSHROOM, 2.4) == ripe and at.call(ForagePlant.Kind.HAZEL, 2.4) == ripe and at.call(ForagePlant.Kind.APPLE, 2.4) == ripe, "mushrooms, nuts and apples in autumn")
	for kind: int in ForagePlant.Kind.size():
		check(at.call(kind, 3.5) == ForagePlant.State.WINTER, "bare in winter: %d" % kind)
	# picked: empty for some days, then ripe again
	var p := _first(sim, ForagePlant.Kind.BLUEBERRY)
	sim.forage.gathered[p.cell] = roundi(season * 1.2)
	check(sim.forage.state(p, roundi(season * 1.2) + day) == ForagePlant.State.GATHERED, "empty after picking")
	check(sim.forage.state(p, roundi(season * 1.2) + day * 4) == ripe, "and ripe again after some days")


func _day() -> void:
	var sim := _sim()
	var b := _hut(sim)
	var early := false
	var saved := false
	var in_hands := 0
	for i: int in 1440:
		sim.step()
		var here := b.output.get(&"herbs", 0) + sim.stockpile.amount(&"herbs") as int
		for c: Citizen in sim.workforce.workers_of(b.id):
			in_hands = maxi(in_hands, c.basket)
			if c.basket and c.plant >= 0 and not saved:
				saved = true
				_save_load(sim, "with a basket half full")
			check(c.basket <= ForageSystem.BASKET, "no more than fits in the basket") if c.basket > ForageSystem.BASKET else null
		if here and in_hands == 0:
			early = true
	check(saved, "somebody was out with a basket")
	check(not early, "herbs count only when somebody brought them")
	var picked := 0
	for cell: int in sim.forage.gathered:
		picked += ForageSystem.YIELD[sim.forage.plants[cell].kind]
	check(picked > 6 and b.output.get(&"herbs", 0) + sim.stockpile.amount(&"herbs") + _eaten(sim, picked, b) == picked, "what was picked is what was brought (%d)" % picked)
	check(sim.workforce.workers_of(b.id).all(func(c: Citizen) -> bool: return c.basket == 0), "nobody takes a basket home")


## Herbs eaten in the evening or on somebody's back between the hut and the store.
func _eaten(sim: Simulation, picked: int, b: Building) -> int:
	var left := picked - (b.output.get(&"herbs", 0) as int) - sim.stockpile.amount(&"herbs")
	return left if left >= 0 and left <= ceili(sim.food.daily_need()) + 12 else 0


func _winter() -> void:
	var sim := _sim()
	sim.stockpile.add(&"bread", 9000)
	var b := _hut(sim)
	sim.tick = GameCalendar.MINUTES_PER_DAY * sim.calendar.days_per_season * 3 + 300
	for i: int in 600:
		sim.step()
	check(b.status == ProductionSystem.Status.OFF_SEASON and sim.forage.gathered.is_empty(), "in winter there is nothing to gather")
	check(ProductionSystem.Status.OFF_SEASON not in ProductionSystem.PROBLEMS, "which is no fault of the player")


func _drawn() -> void:
	for kind: int in ForagePlant.Kind.size():
		for state: int in ForagePlant.State.size():
			@warning_ignore("integer_division")
			var n := ForageMeshes.plant(kind as ForagePlant.Kind, state as ForagePlant.State).surface_get_array_index_len(0) / 3
			if n < 10 or n > 1100:
				check(false, "plant %d in state %d has %d triangles" % [kind, state, n])
			@warning_ignore("integer_division")
			var few := ForageMeshes.far(kind as ForagePlant.Kind, state as ForagePlant.State).surface_get_array_index_len(0) / 3
			check(few >= 10 and few <= 80, "from afar only a few blocks (%d)" % few)
	for good: StringName in ForageSystem.GOODS:
		check(CitizenMeshes.load_of(good) != null and CitizenMeshes.load_of(StringName("heap_" + good)) != null, "a basket of %s" % good)
	var sim := _sim()
	var view := ForageView.new()
	view.setup(sim, null)
	root.add_child(view)
	var close := 0
	var afar := 0
	for node: MultiMeshInstance3D in view.get_children():
		if node.visibility_range_begin > 0.0:
			afar += node.multimesh.instance_count
		else:
			close += node.multimesh.instance_count
	var all := sim.forage.plants.values().filter(sim.forage.grows).size()
	check(close == all and afar == all, "every plant is drawn once, close by and from afar")
	view.queue_free()
	await wait_frames(2)
