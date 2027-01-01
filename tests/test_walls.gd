extends "res://tests/test_base.gd"
## Castle walls: level walkways that join, platforms, stairs, arches over roads, the sea, the king's leave, and that
## nobody is ever shut in.

const W := WallSystem.Kind


func run() -> void:
	_levels()
	_slopes()
	_ring()
	_stairs()
	_arches()
	_sea()
	_leave()
	_saving()


## Flat meadow at 5 m without trees, 96 m wide.
func _flat(free := true) -> Simulation:
	var setup := GameSetup.new()
	setup.region_size = 96
	setup.free_building = free
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, {} as Dictionary[StringName, LetterDef], defs.privileges)
	sim.region.heights.fill(20)
	sim.region.terrain.fill(RegionMap.MEADOW)
	sim.region.crags.fill(0)
	sim.region.remove_trees_in(Rect2i(0, 0, 96, 96))
	sim.paths.update_rect(Rect2i(0, 0, 96, 96))
	return sim


func _at(sim: Simulation, x: int, z: int) -> int:
	return sim.region.index(x, z)


func _levels() -> void:
	var sim := _flat()
	var w := sim.walls
	check(w.build(Vector2i(20, 20), Vector2i(40, 21), W.LOW), "a low wall is built")
	check(w.cells.size() == 44, "two metres wide, 21 long and the width of the finger (%d)" % w.cells.size())
	var level: int = w.tops[_at(sim, 30, 20)]
	check(level >= 900 and level < 1000, "at least 4 m over the ground, less than 5 (%d)" % level)
	check(sim.buildings.occupancy[_at(sim, 30, 20)] == WallSystem.MARK and not sim.paths.can_stand(30, 20), "nothing else stands there")
	# one free cell between: closed, one platform
	check(w.build(Vector2i(20, 23), Vector2i(40, 23), W.LOW), "another beside it")
	check(w.has(_at(sim, 30, 22)) and w.tops[_at(sim, 30, 22)] == level, "the gap is closed at the same level")
	check(w.plan(Vector2i(20, 20), Vector2i(40, 20), W.LOW).problem == RoadSystem.Problem.NOTHING, "twice the same is nothing")
	check(w.build(Vector2i(20, 20), Vector2i(40, 20), W.HIGH), "a low wall can become a high one")
	check(w.tops[_at(sim, 30, 20)] == level + 300, "three metres more")
	check(w.plan(Vector2i(20, 20), Vector2i(40, 20), W.LOW).cells.is_empty() or not w.plan(Vector2i(20, 20), Vector2i(40, 20), W.LOW).cells.has(_at(sim, 30, 20)), "but not the other way round")
	check(w.build(Vector2i(15, 15), Vector2i(45, 30), W.REMOVE, true) and w.cells.is_empty() and sim.buildings.occupancy[_at(sim, 30, 20)] == 0, "taken down, the ground is free")
	# half a right angle: the teeth are cut off
	check(w.build(Vector2i(20, 20), Vector2i(36, 36), W.HIGH), "a slanting wall")
	var cut := 0
	for cell: int in w.cells:
		cut += int(w.cut(cell) != Vector2i.ZERO)
	check(cut > 24, "runs straight on both sides (%d)" % cut)


func _slopes() -> void:
	var sim := _flat()
	for z: int in 96:
		for x: int in range(30, 96):
			sim.region.heights[_at(sim, x, z)] = 20 + mini((x - 30), 24)
	var w := sim.walls
	check(w.build(Vector2i(12, 40), Vector2i(80, 40), W.LOW), "up a hill")
	var before: int = w.tops[_at(sim, 12, 40)]
	var gentle := true
	var high := true
	for x: int in range(13, 80):
		var top: int = w.tops[_at(sim, x, 40)]
		gentle = gentle and absi(top - before) <= WallSystem.SLOPE
		high = high and top - sim.region.heights[_at(sim, x, 40)] * 25 >= 400
		before = top
	check(gentle, "the walkway rises by half a metre at most")
	check(high, "and is 4 m above the ground everywhere")
	check(w.build(Vector2i(34, 50), Vector2i(50, 60), W.HIGH, true), "a platform on the slope")
	check(w.tops[_at(sim, 34, 50)] == w.tops[_at(sim, 50, 60)], "is level")


func _ring() -> void:
	var sim := _flat()
	var w := sim.walls
	var ring: Array[Vector2i] = [Vector2i(20, 20), Vector2i(50, 20), Vector2i(50, 50), Vector2i(20, 50)]
	for i: int in 3:
		w.build(ring[i], ring[i + 1], W.LOW)
	check(not w.inside(_at(sim, 35, 35)) and w.ring_mark() == 0, "an open ring has no inside")
	w.build(ring[3], ring[0], W.LOW)
	check(w.inside(_at(sim, 35, 35)) and not w.inside(_at(sim, 10, 35)), "a closed one has")
	check(not w.shut_in(), "nobody lives there yet")
	# even so nobody is shut in
	var way := sim.paths.route(_at(sim, 35, 35), _at(sim, 70, 35))
	check(not way.is_empty(), "there is a way out over a ladder")
	check(sim.roads.build(Vector2i(35, 40), Vector2i(35, 70), RoadSystem.Kind.DIRT), "a road out of it")
	check(w.is_arch(_at(sim, 35, 50)) and w.is_arch(_at(sim, 36, 50)), "goes through under an arch")
	way = sim.paths.route(_at(sim, 35, 35), _at(sim, 70, 35))
	var through := true
	for cell: int in way:
		through = through and (not w.has(cell) or w.is_arch(cell))
	check(not way.is_empty() and through, "and now everybody takes the arch")
	check(not sim.paths.cart_way(_at(sim, 35, 42), _at(sim, 35, 68)).is_empty(), "carts too")
	check(absf(sim.roads.height_m(35, 50) - 5.0) < 0.01, "on the ground")
	check(sim.roads.build(Vector2i(35, 40), Vector2i(35, 70), RoadSystem.Kind.NONE) and not w.is_arch(_at(sim, 35, 50)) and sim.buildings.occupancy[_at(sim, 35, 50)] == WallSystem.MARK, "without the road the wall is whole again")


func _stairs() -> void:
	var sim := _flat()
	var w := sim.walls
	check(w.plan(Vector2i(30, 30), Vector2i(30, 30), W.STAIRS).problem == RoadSystem.Problem.NO_WALL, "no stairs without a wall")
	w.build(Vector2i(20, 20), Vector2i(50, 20), W.LOW)
	check(w.build(Vector2i(40, 22), Vector2i(34, 22), W.STAIRS), "stairs along the wall")
	# somebody walks up
	var walker := Stroll.new(sim, func(p: Vector2) -> float: return sim.roads.height_m(floori(p.x), floori(p.y)), func(p: Vector2) -> float: return sim.roads.height_m(floori(p.x), floori(p.y)))
	var low := -1
	var high := -1
	for cell: int in w.cells:
		if w.cells[cell] == W.STAIRS:
			low = cell if low < 0 or w.tops[cell] < w.tops[low] else low
			high = cell if high < 0 or w.tops[cell] > w.tops[high] else high
	check(w.tops[high] == w.tops[_at(sim, high % 96, 21)], "the last step is level with the walkway")
	check(low % 96 < high % 96, "they go down where the finger went")
	walker.start(Vector2(low % 96 - 1.5, 22.5))
	for i: int in 200:
		walker.step(Vector2.RIGHT if walker.at.x < high % 96 + 0.5 else Vector2.UP, false, 0.05)
	check(w.has(_at(sim, floori(walker.at.x), floori(walker.at.y))) and walker.at.y < 22.0 and absf(walker.height * 100.0 - w.tops[high]) < 5.0, "one gets up to the walkway (%s, %.1f m)" % [walker.at, walker.height])
	for i: int in 60:
		walker.step(Vector2.UP, true, 0.05)
	check(walker.at.y > 20.0, "and does not fall over the battlements")
	# a low wall that runs into a high one
	w.build(Vector2i(51, 10), Vector2i(51, 40), W.HIGH)
	var steps: Array[int] = []
	for x: int in range(44, 51):
		steps.append(w.tops[_at(sim, x, 20)])
	var climb := true
	for i: int in range(1, steps.size()):
		climb = climb and steps[i] - steps[i - 1] <= 80
	check(climb and w.tops[_at(sim, 50, 20)] - steps[4] <= 80 * 2, "goes up to it by stairs (%s)" % [steps])
	w.build(Vector2i(20, 18), Vector2i(49, 21), W.REMOVE, true)
	check(not w.cells.values().has(W.STAIRS), "stairs to nowhere go with their wall")


func _arches() -> void:
	var sim := _flat()
	sim.roads.build(Vector2i(30, 10), Vector2i(30, 60), RoadSystem.Kind.DIRT)
	var w := sim.walls
	check(w.build(Vector2i(10, 30), Vector2i(60, 30), W.HIGH) and w.is_arch(_at(sim, 30, 30)), "a wall across a road gets an arch")
	check(w.plan(Vector2i(30, 12), Vector2i(30, 50), W.LOW).cells.keys().all(func(cell: int) -> bool: return not sim.roads.has(cell)), "a wall does not swallow a road along it")
	var def: BuildingDef = sim.building_defs[&"house_small"]
	check(sim.buildings.check(def.id, Vector2i(40, 29), 0) == BuildingSystem.Problem.WALL, "no house on a wall")
	check(sim.roads.plan(Vector2i(12, 30), Vector2i(50, 30), RoadSystem.Kind.DIRT).cells.keys().all(func(cell: int) -> bool: return not w.has(cell) or sim.roads.has(cell)), "nor a road along inside one")


func _sea() -> void:
	var sim := _flat()
	for z: int in range(50, 96):
		for x: int in 96:
			sim.region.heights[_at(sim, x, z)] = maxi(6 - (z - 50), -40)
			sim.region.terrain[_at(sim, x, z)] = RegionMap.WATER
	var w := sim.walls
	check(w.build(Vector2i(40, 40), Vector2i(40, 62), W.LOW), "out into the sea")
	var cell := _at(sim, 40, 60)
	check(w.has(cell) and not sim.paths.is_water(cell) and absi(w.tops[cell] - roundi(sim.region.water_level_m() * 100) - 400) < 100, "4 m above the water (%d)" % w.tops.get(cell, 0))
	check(SeaChart.taken_water(sim).has(cell) and not SeaChart.free_water(sim, Vector2i(40, 60), 0.0), "no ship goes there")
	var fort: Array[Vector2i] = [Vector2i(56, 60), Vector2i(68, 60), Vector2i(68, 68), Vector2i(56, 68)]
	for i: int in 4:
		w.build(fort[i], fort[(i + 1) % 4], W.LOW)
	w.build(fort[0] + Vector2i(1, 1), fort[2] - Vector2i(1, 1), W.LOW, true)
	var levels: Dictionary[int, bool] = {}
	for z: int in range(60, 69):
		for x: int in range(56, 69):
			levels[w.tops.get(_at(sim, x, z), -1)] = true
	check(levels.size() == 1 and not levels.has(-1), "a fort in the sea is level (%s)" % [levels.keys()])
	var far := w.plan(Vector2i(40, 60), Vector2i(40, 94), W.LOW)
	check(far.shortened and not far.cells.has(_at(sim, 40, 93)), "not where it is too deep")


func _leave() -> void:
	var sim := _flat(false)
	sim.stockpile.add_all({&"stone": 500, &"wood": 500} as Dictionary[StringName, int])
	var w := sim.walls
	check(w.plan(Vector2i(20, 20), Vector2i(40, 20), W.LOW).problem == RoadSystem.Problem.PRIVILEGE, "the king is asked first")
	var wood: int = sim.stockpile.amount(&"wood")
	check(w.build(Vector2i(20, 40), Vector2i(40, 40), W.PALISADE) and sim.stockpile.amount(&"wood") == wood - 21, "a palisade needs no leave, a log a metre")
	sim.privileges.grant(&"castle")
	var stone: int = sim.stockpile.amount(&"stone")
	var cost: int = w.plan(Vector2i(20, 20), Vector2i(40, 20), W.LOW).cost[&"stone"]
	check(w.build(Vector2i(20, 20), Vector2i(40, 20), W.LOW) and sim.stockpile.amount(&"stone") == stone - cost and cost > 10 and cost < 40, "then stone is paid (%d)" % cost)
	check(w.build(Vector2i(20, 40), Vector2i(40, 40), W.LOW), "a palisade becomes a wall")
	stone = sim.stockpile.amount(&"stone")
	check(w.build(Vector2i(18, 18), Vector2i(44, 24), W.REMOVE, true) and sim.stockpile.amount(&"stone") - stone == floori(cost / 2.0), "half comes back")


func _saving() -> void:
	var sim := _flat()
	var w := sim.walls
	w.build(Vector2i(20, 20), Vector2i(40, 20), W.LOW)
	w.build(Vector2i(30, 22), Vector2i(24, 22), W.STAIRS)
	sim.roads.build(Vector2i(36, 10), Vector2i(36, 30), RoadSystem.Kind.DIRT)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var other := _flat()
	other.from_dict(saved)
	check(other.walls.cells == w.cells and other.walls.tops == w.tops and other.walls.bases == w.bases, "walls are saved")
	check(other.buildings.occupancy[_at(sim, 30, 20)] == WallSystem.MARK and other.walls.is_arch(_at(sim, 36, 20)) and other.buildings.occupancy[_at(sim, 36, 20)] == 0, "and stand in the way again")
