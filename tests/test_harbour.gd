extends "res://tests/test_base.gd"
## Piers and quays: standing on the sea bed, ramps to the land, stairs between the decks, the limit of depth,
## cost by depth, walking and driving on them, removing, saving, and what the view shows.

const PIER_LOW := RoadSystem.Kind.PIER_LOW
const PIER_HIGH := RoadSystem.Kind.PIER_HIGH
const QUAY_LOW := RoadSystem.Kind.QUAY_LOW
const QUAY_HIGH := RoadSystem.Kind.QUAY_HIGH
const NONE := RoadSystem.Kind.NONE


func run() -> void:
	_piers()
	_quays()
	_flush()
	_choice()
	_limits()
	_walking()
	_remove_and_save()
	await _view()


func _sim(free := false, world_seed := 1234) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = world_seed
	setup.starting_families = 2
	setup.starting_children = 0
	setup.starting_goods[&"planks"] = 900
	setup.starting_goods[&"wood"] = 900
	setup.starting_goods[&"stone"] = 900
	setup.free_building = free
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


## The last dry cell before the water in the middle of the bay.
func _shore(sim: Simulation) -> Vector2i:
	var shape := RegionShape.new(sim.world_seed, sim.region.size, sim.region.version)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not sim.region.is_water(x, z + 1):
		z += 1
	return Vector2i(x, z)


func _piers() -> void:
	var sim := _sim()
	var at := _shore(sim)
	var roads := sim.roads
	var near := roads.plan(at, at + Vector2i(0, 5), PIER_LOW)
	var far := roads.plan(at + Vector2i(0, 12), at + Vector2i(0, 17), PIER_LOW)
	check(near.problem == RoadSystem.Problem.NONE and near.area.size.x == RoadSystem.HARBOUR_WIDTH, "a pier is %d wide" % near.area.size.x)
	check(far.problem == RoadSystem.Problem.NO_SHORE, "a pier must begin at the shore")
	var shallow := RoadSystem.harbour_cost(PIER_LOW, 18, 18.0)
	var deep := RoadSystem.harbour_cost(PIER_LOW, 18, 100.0)
	check(deep[&"wood"] > shallow[&"wood"] and deep[&"planks"] == shallow[&"planks"], "deeper water takes more wood")
	var planks := sim.stockpile.amount(&"planks")
	var p := roads.plan(at, at + Vector2i(0, 14), PIER_LOW)
	check(roads.build(at, at + Vector2i(0, 14), PIER_LOW), "a low pier is built")
	check(sim.stockpile.amount(&"planks") == planks - p.cost[&"planks"], "and paid for (%s)" % p.cost)
	var end := sim.region.index(at.x, at.y + 14)
	check(is_equal_approx(roads.height_m(at.x, at.y + 14), 2.75), "0.75 m above the water")
	check(sim.region.height_m(at.x, at.y + 14) < -1.0 and sim.region.terrain[end] == RegionMap.WATER, "the sea is deep under it")
	check(roads.build(at + Vector2i(0, 13), at + Vector2i(9, 13), PIER_LOW), "it can branch far from the shore")
	check(not roads.build(at, at + Vector2i(0, 14), PIER_LOW), "nothing to do a second time")
	check(roads.build(at, at + Vector2i(0, 14), PIER_HIGH) and is_equal_approx(roads.height_m(at.x, at.y + 14), 4.0), "a high pier can replace it")


func _quays() -> void:
	var sim := _sim()
	var at := _shore(sim)
	var roads := sim.roads
	var stone := sim.stockpile.amount(&"stone")
	check(roads.build(at + Vector2i(-6, -1), at + Vector2i(6, 8), QUAY_HIGH), "a high quay is built")
	check(sim.stockpile.amount(&"stone") < stone, "of stone (%d)" % (stone - sim.stockpile.amount(&"stone")))
	check(is_equal_approx(roads.height_m(at.x, at.y + 6), 4.25), "2.25 m above the water")
	# from the deck to the land in small steps
	var z := at.y + 4
	var worst := 0.0
	while roads.has_deck(sim.region.index(at.x, z)):
		worst = maxf(worst, absf(roads.height_m(at.x, z) - roads.height_m(at.x, z - 1)))
		z -= 1
	check(worst <= 0.51, "a ramp leads down to the land (steps up to %.2f m)" % worst)
	check(roads.build(at + Vector2i(-6, 9), at + Vector2i(6, 13), QUAY_LOW), "a low quay in front of it")
	var steps: Array[float] = []
	for i: int in range(8, 14):
		steps.append(roads.height_m(at.x, at.y + i))
	check(steps == [4.25, 3.75, 3.25, 2.75, 2.75, 2.75], "stairs join them: %s" % [steps])
	check(roads.is_stairs(sim.region.index(at.x, at.y + 9)) and not roads.is_stairs(sim.region.index(at.x, at.y + 12)), "only by the wall")
	# the same built the other way round
	var other := _sim()
	other.roads.build(at + Vector2i(-6, -1), at + Vector2i(6, 13), QUAY_LOW)
	other.roads.build(at + Vector2i(-6, -1), at + Vector2i(6, 8), QUAY_HIGH)
	check(is_equal_approx(other.roads.height_m(at.x, at.y + 9), 3.75), "stairs also when the high one comes later")


## One free cell between a low and a high deck: it is filled and there are no stairs.
func _flush() -> void:
	var sim := _sim()
	var at := _shore(sim)
	var roads := sim.roads
	var map := sim.region
	roads.build(at + Vector2i(-6, -1), at + Vector2i(6, 8), QUAY_HIGH)
	var p := roads.plan(at + Vector2i(-6, 10), at + Vector2i(6, 15), QUAY_LOW)
	check(p.stairs.is_empty() and p.walls.size() == 13, "the preview shows the wall (%d cells)" % p.walls.size())
	roads.build(p.from, p.to, QUAY_LOW)
	var flat := true
	for i: int in range(9, 16):
		flat = flat and is_equal_approx(roads.height_m(at.x, at.y + i), 2.75)
	check(flat and is_equal_approx(roads.height_m(at.x, at.y + 8), 4.25), "a low quay stands against the high one without stairs")
	roads.build(at + Vector2i(-6, 16), at + Vector2i(6, 18), QUAY_LOW)
	check(is_equal_approx(roads.height_m(at.x, at.y + 9), 2.75), "building on does not bring stairs back")
	var start := map.index(at.x, at.y + 6)
	var low := map.index(at.x, at.y + 12)
	check(sim.paths.cart_way(start, low).is_empty(), "carts do not drive down the wall")
	check(not sim.paths.route(start, low).is_empty(), "people have a ladder")
	var copy := _sim()
	copy.roads.from_dict(JSON.parse_string(JSON.stringify(roads.to_dict())))
	check(copy.roads.flush == roads.flush and copy.roads.along_x == roads.along_x and not roads.flush.is_empty(), "saved and loaded the same")
	# drawn again so that it touches: stairs; and one cell away: none again
	check(roads.build(at + Vector2i(-6, 9), at + Vector2i(6, 13), QUAY_LOW) and is_equal_approx(roads.height_m(at.x, at.y + 9), 3.75), "drawn again up to the wall it gets stairs")
	var stone := sim.stockpile.amount(&"stone")
	check(roads.build(at + Vector2i(-6, 10), at + Vector2i(6, 13), QUAY_LOW) and is_equal_approx(roads.height_m(at.x, at.y + 9), 2.75)
		and sim.stockpile.amount(&"stone") == stone, "drawn one cell away it loses them, for free")
	# stairs at one wall, flush at the other; and the high one built last
	var other := _sim()
	other.roads.build(at + Vector2i(-6, -1), at + Vector2i(6, 13), QUAY_LOW)
	other.roads.build(at + Vector2i(-6, 15), at + Vector2i(6, 18), QUAY_HIGH)
	check(is_equal_approx(other.roads.height_m(at.x, at.y + 13), 2.75) and is_equal_approx(other.roads.height_m(at.x, at.y + 14), 4.25), "also when the high one comes later")
	# a low deck drawn over a high one leaves it
	other.roads.build(at + Vector2i(-6, 14), at + Vector2i(6, 21), QUAY_LOW)
	check(is_equal_approx(other.roads.height_m(at.x, at.y + 16), 4.25) and other.roads.is_stairs(map.index(at.x, at.y + 19)), "a low quay does not eat a high one")


## The player's own choice counts more than the free cell.
func _choice() -> void:
	const YES := RoadSystem.Stairs.YES
	const NO := RoadSystem.Stairs.NO
	var at := _shore(_sim())
	for high_first: bool in [true, false]:
		for gap: int in 2:
			for choice: int in [YES, NO]:
				var sim := _sim()
				if high_first:
					sim.roads.build(at + Vector2i(-6, -1), at + Vector2i(6, 8), QUAY_HIGH)
					sim.roads.build(at + Vector2i(-6, 9 + gap), at + Vector2i(6, 15), QUAY_LOW, choice)
				else:
					sim.roads.build(at + Vector2i(-6, -1), at + Vector2i(6, 8), QUAY_LOW)
					sim.roads.build(at + Vector2i(-6, 9 + gap), at + Vector2i(6, 15), QUAY_HIGH, choice)
				var wall := sim.roads.height_m(at.x, at.y + 9) if high_first else sim.roads.height_m(at.x, at.y + 8)
				check(is_equal_approx(wall, 3.75 if choice == YES else 2.75), "%s %s, %d free cells: %.2f m" % [
					"low by high" if high_first else "high by low", "with stairs" if choice == YES else "without", gap, wall])


func _limits() -> void:
	var sim := _sim(true)
	var at := _shore(sim)
	var end := Vector2i(at.x, sim.region.size - 1)
	var deepest := 0.0
	for z: int in range(at.y, end.y + 1):
		deepest = maxf(deepest, sim.region.water_level_m() - sim.region.height_m(at.x, z))
	check(deepest > sim.balance.harbour_depth, "the bay is %.1f m deep further out" % deepest)
	check(sim.roads.plan(at, end, QUAY_HIGH).problem == RoadSystem.Problem.TOO_DEEP, "a quay cannot stand where it is too deep")
	var p := sim.roads.plan(at, end, PIER_HIGH)
	check(p.problem == RoadSystem.Problem.NONE and p.shortened and p.depth <= sim.balance.harbour_depth and p.length >= 18,
		"a pier ends where it gets too deep (%d m long, %.1f m of water)" % [p.length, p.depth])
	check(sim.roads.plan(end - Vector2i(0, 5), end, PIER_HIGH).problem != RoadSystem.Problem.NONE, "none starts there")
	sim.balance = sim.balance.duplicate()
	sim.balance.harbour_depth = 20.0
	p = sim.roads.plan(at, end, PIER_HIGH)
	check(p.problem == RoadSystem.Problem.NONE and not p.shortened, "until one learns to build deeper")
	check(sim.roads.plan(at - Vector2i(0, 20), at - Vector2i(0, 12), PIER_LOW).problem != RoadSystem.Problem.NONE, "not on dry land")
	var reached := 0
	for s: int in range(1, 6):
		var other := _sim(true, s * 37)
		var shore := _shore(other)
		if other.roads.plan(shore, shore + Vector2i(0, 12), PIER_HIGH).problem == RoadSystem.Problem.NONE:
			reached += 1
	check(reached == 5, "piers fit in the bay of every region (%d/5)" % reached)


func _walking() -> void:
	var sim := _sim(true)
	var at := _shore(sim)
	var map := sim.region
	sim.roads.build(at + Vector2i(-6, -1), at + Vector2i(6, 8), QUAY_HIGH)
	sim.roads.build(at + Vector2i(-6, 9), at + Vector2i(6, 13), QUAY_LOW)
	var land := sim.paths.nearest_free(at.x, at.y - 16)
	var low := map.index(at.x, at.y + 12)
	check(sim.paths.can_stand(at.x, at.y + 6) and not sim.paths.is_water(low), "one can stand on a quay")
	var way := sim.paths.route(land, low)
	var dry := not way.is_empty()
	for cell: int in way:
		dry = dry and not sim.paths.is_water(cell)
	check(dry, "people walk from the land down to the low quay (%d m)" % way.size())
	# carts: a road up to the ramp, over the high quay, never down the stairs
	var foot := Vector2i(at.x, at.y)
	while sim.roads.has_deck(map.index(foot.x, foot.y - 1)):
		foot.y -= 1
	check(sim.roads.build(Vector2i(at.x, foot.y - 1), Vector2i(at.x, foot.y - 12), RoadSystem.Kind.DIRT), "a road up to the ramp")
	var start := map.index(at.x, foot.y - 12)
	check(not sim.paths.cart_way(start, map.index(at.x, at.y + 6)).is_empty(), "carts drive onto the quay")
	check(sim.paths.cart_way(start, low).is_empty(), "but not down the stairs")


func _remove_and_save() -> void:
	var sim := _sim()
	var at := _shore(sim)
	var roads := sim.roads
	roads.build(at + Vector2i(-6, -1), at + Vector2i(6, 8), QUAY_HIGH)
	roads.build(at + Vector2i(-6, 9), at + Vector2i(6, 13), QUAY_LOW)
	roads.build(at + Vector2i(0, 13), at + Vector2i(0, 18), PIER_LOW)
	var copy := _sim()
	copy.roads.from_dict(JSON.parse_string(JSON.stringify(roads.to_dict())))
	check(copy.roads.kinds == roads.kinds and copy.roads.decks == roads.decks and copy.roads.along_x == roads.along_x, "saved and loaded the same")
	var before := roads.kinds.size()
	var stone := sim.stockpile.amount(&"stone")
	check(roads.build(at + Vector2i(-6, 10), at + Vector2i(-2, 13), NONE), "a part of a quay can be removed")
	check(roads.kinds.size() < before and roads.has(sim.region.index(at.x + 4, at.y + 11)), "the rest stays")
	check(sim.stockpile.amount(&"stone") > stone, "half of the stone comes back")
	check(sim.paths.is_water(sim.region.index(at.x - 5, at.y + 11)), "and there is water again")


func _view() -> void:
	SaveFiles.folder = "user://test_harbour_saves"
	remove_tree(SaveFiles.folder)
	var setup: GameSetup = defs.setup(&"sandbox")
	setup.world_seed = 1234
	setup.free_building = true
	(load("res://src/game/game_launch.gd") as GDScript).set("setup", setup)
	change_scene_to_file("res://scenes/game.tscn")
	await wait_frames(5)
	var game: Node = current_scene
	game.runner.clock.set_paused(true)
	var sim: Simulation = game.runner.simulation
	var at := _shore(sim)
	sim.roads.build(at + Vector2i(-6, -1), at + Vector2i(6, 8), QUAY_HIGH)
	sim.roads.build(at + Vector2i(-6, 9), at + Vector2i(6, 13), QUAY_LOW)
	sim.roads.build(at + Vector2i(12, 0), at + Vector2i(12, 12), PIER_LOW)
	var harbour: HarbourView = game.roads_view.harbour
	var lowest := INF
	for node: MeshInstance3D in harbour._nodes.values():
		lowest = minf(lowest, node.mesh.get_aabb().position.y)
	var bed := sim.region.height_m(at.x, at.y + 13)
	check(lowest <= bed + 0.3, "walls and posts reach the sea bed (%.1f m, bed %.1f m)" % [lowest, bed])
	check(is_equal_approx(game.roads_view.surface(Vector2(at) + Vector2(0.5, 5.5)), 4.25), "people stand on the deck")
	game.road_tool.start(QUAY_LOW)
	game.road_tool.draw_line(at + Vector2i(-20, 0), at + Vector2i(-12, 5))
	check(game.road_tool.plan.problem == RoadSystem.Problem.NONE, "a quay can be drawn")
	game.road_tool.confirm()
	await wait_frames(2)
	check(sim.roads.has(sim.region.index(at.x - 15, at.y + 4)), "and built")
	game.road_tool.draw_line(at + Vector2i(-6, 14), at + Vector2i(6, 18))
	game.road_tool.start(PIER_LOW)
	game.road_tool.next_stairs()
	game.road_tool.next_stairs()
	game.road_tool.draw_line(at + Vector2i(7, 4), at + Vector2i(11, 4))
	check(game.road_tool.plan.stairs.is_empty() and not game.road_tool.plan.walls.is_empty(), "the button changes the drawn line")
	game.road_tool.confirm()
	await wait_frames(2)
	check(is_equal_approx(sim.roads.height_m(at.x + 7, at.y + 4), 2.75), "and what is built")
	# from the camera one points at the deck, not at the water behind it
	game.road_tool.cancel()
	game.rig.target = Vector3(at.x, 2.0, at.y + 4)
	game.rig.distance = 40.0
	game.rig.snap()
	await wait_frames(3)
	var seen: Vector2 = game.rig.camera.unproject_position(Vector3(at.x + 0.5, 4.25, at.y + 5.5))
	check(game.road_tool._cell_at(seen) == at + Vector2i(0, 5), "a finger finds the deck it touches")
	var t := Time.get_ticks_msec()
	game.region_view.show_sea(sim.roads.kinds)
	print("sea map: %d ms" % (Time.get_ticks_msec() - t))
	remove_tree(SaveFiles.folder)
