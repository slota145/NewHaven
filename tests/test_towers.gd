extends "res://tests/test_base.gd"
## Towers of the castle: every shape stands in a wall and alone, the walkway goes through them level, the ground door,
## changing and taking down without a hole in the wall, the price, the king's leave, saving, and the meshes.

const W := WallSystem.Kind
const S := CastleTower.Shape
## What the player chooses as a tower; the parts of gates are in test_gates.
const SHAPES: Array[int] = [S.ROUND, S.SQUARE, S.OCTAGON, S.HALF, S.BASTION]
const T := CastleTower.Top


func run() -> void:
	_shapes()
	_in_a_wall()
	_corner()
	_changes()
	_no_room()
	_price()
	_saving()
	_gulls_and_meshes()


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


func _shapes() -> void:
	for shape: int in SHAPES:
		for turn: int in 8:
			var t := CastleTower.new()
			t.at = Vector2i(81, 81)
			t.shape = shape as CastleTower.Shape
			t.turn = turn
			t.lay_out()
			var fine := t.depth(t.middle()) > 1.0
			for piece: CastleTower.Piece in t.pieces:
				fine = fine and piece.a.distance_to(piece.b) < 1.6 and absf(t.depth(piece.mid())) < 0.01 and t.depth(piece.mid() + piece.out) < -0.9
			check(fine, "shape %d turned by %d is a closed convex outline" % [shape, turn])


func _in_a_wall() -> void:
	for shape: int in SHAPES:
		var sim := _flat()
		var w := sim.walls
		w.build(Vector2i(20, 40), Vector2i(70, 40), W.HIGH)
		var level: int = w.tops[sim.region.index(30, 40)]
		check(w.towers.build(Vector2i(45, 42), shape, 2, T.BATTLEMENTS), "shape %d goes into a wall" % shape)
		var t: CastleTower = w.towers.list.values()[0]
		check(t.at.y == 81 and t.deep == 3, "into its middle line (%s)" % t.at)
		check(t.floor_cm == level, "its room is level with the walkway")
		check(t.solid() == (t.top_cm() == level) and (t.solid() or t.top_cm() == level + 700), "and its top above (%d)" % t.top_cm())
		if not t.solid():
			check(t.doors.size() == 2, "two doorways (%d)" % t.doors.size())
			check(t.gate >= 0, "and a door at the ground")
		# the governor walks along the wall through it
		var level_at := func(p: Vector2) -> float: return sim.roads.height_m(floori(p.x), floori(p.y))
		var walker := Stroll.new(sim, level_at, level_at)
		walker.start(Vector2(30.5, 40.5))
		for i: int in 400:
			walker.step(Vector2.RIGHT, false, 0.05)
		check(walker.at.x > 65.0 and absf(walker.height * 100.0 - level) < 60.0, "one walks through shape %d (%s)" % [shape, walker.at])
		if not t.solid():
			walker.at = t.middle() + Vector2(-1.2, 0)
			for i: int in 200:
				walker.step(Vector2(0.15, 1.0) * (1.0 if t.front().y > 0.0 else -1.0), false, 0.05)
			check(t.depth(walker.at) > 0.5, "but not through its wall")
			walker.perch = t
			walker.at = t.middle()
			for i: int in 200:
				walker.step(Vector2(1.0, 0.2), true, 0.05)
			check(t.depth(walker.at) > 0.3 and absf(walker.height * 100.0 - t.top_cm()) < 5.0, "on top one stops at the battlements")
		var way := sim.paths.route(sim.region.index(45, 20), sim.region.index(45, 70))
		check(not way.is_empty(), "people still get to the other side")


func _corner() -> void:
	var sim := _flat()
	var w := sim.walls
	var ring: Array[Vector2i] = [Vector2i(25, 25), Vector2i(65, 25), Vector2i(65, 65), Vector2i(25, 65)]
	for i: int in 4:
		w.build(ring[i], ring[(i + 1) % 4], W.HIGH)
	check(w.towers.build(Vector2i(26, 27), S.BASTION, 1, T.BATTLEMENTS), "a bastion near a corner")
	var t: CastleTower = w.towers.list.values()[0]
	check(t.middle().distance_to(Vector2(25.5, 25.5)) < 1.6 and t.turn == 5, "jumps into it and looks out (%s, %d)" % [t.middle(), t.turn])
	check(w.towers.build(Vector2i(45, 65), S.HALF, 1, T.CONE) and w.towers.list[2].turn == 2, "a half tower looks out of the castle")
	check(w.inside(sim.region.index(45, 45)), "the castle is still closed")
	# a slanting wall, and a low one
	w.build(Vector2i(70, 30), Vector2i(90, 50), W.HIGH)
	check(w.towers.build(Vector2i(80, 40), S.SQUARE, 2, T.CONE) and w.towers.list[3].turn % 2 == 1, "a square tower stands along a slanting wall")
	w.build(Vector2i(70, 80), Vector2i(92, 80), W.LOW)
	check(w.towers.build(Vector2i(80, 80), S.ROUND, 1, T.BATTLEMENTS) and w.towers.list[4].deep == 2, "a low wall has its middle between the cells")
	# low meets high in a tower
	w.build(Vector2i(45, 67), Vector2i(45, 90), W.LOW)
	check(w.towers.list[2].floor_cm == w.bases[sim.region.index(35, 65)], "the room keeps to the higher walkway")


func _changes() -> void:
	var sim := _flat()
	var w := sim.walls
	w.build(Vector2i(20, 40), Vector2i(70, 40), W.HIGH)
	var before := w.cells.duplicate()
	var tops := w.tops.duplicate()
	w.towers.build(Vector2i(45, 40), S.ROUND, 1, T.BATTLEMENTS)
	check(w.towers.plan(Vector2i(46, 41), S.ROUND, 1, T.BATTLEMENTS, w.towers.list[1].turn).problem == RoadSystem.Problem.NOTHING, "the same again is nothing")
	check(w.towers.build(Vector2i(46, 41), S.OCTAGON, 3, T.GALLERY) and w.towers.list.size() == 1, "another form takes its place")
	check(w.towers.list[1].shape == S.OCTAGON and w.towers.list[1].storeys == 3, "the new one stands")
	check(w.build(Vector2i(45, 40), Vector2i(45, 40), W.REMOVE), "a tap takes it down")
	check(w.towers.list.is_empty() and w.towers.of.is_empty() and w.cells == before and w.tops == tops, "and the wall is whole again")
	w.towers.build(Vector2i(45, 40), S.ROUND, 1, T.BATTLEMENTS)
	check(w.build(Vector2i(15, 40), Vector2i(75, 40), W.REMOVE) and w.cells.is_empty() and w.towers.list.is_empty(), "a stroke along the wall takes both (%d left)" % w.cells.size())
	check(sim.buildings.occupancy[sim.region.index(45, 40)] == 0, "the ground is free")


func _no_room() -> void:
	var sim := _flat()
	sim.roads.build(Vector2i(40, 20), Vector2i(40, 60), RoadSystem.Kind.DIRT)
	check(sim.walls.towers.plan(Vector2i(41, 40), S.ROUND, 1, T.CONE).problem == RoadSystem.Problem.NO_ROOM, "not on a road")
	sim.walls.towers.build(Vector2i(60, 40), S.ROUND, 1, T.CONE)
	check(sim.walls.towers.list[1].floor_cm >= 900 and sim.walls.towers.list[1].gate >= 0, "alone on the meadow it has a door")
	check(sim.walls.towers.plan(Vector2i(65, 40), S.ROUND, 1, T.CONE).problem == RoadSystem.Problem.NO_ROOM, "nor in another tower")
	check(sim.walls.towers.plan(Vector2i(0, 0), S.ROUND, 1, T.CONE).problem != RoadSystem.Problem.NONE, "nor half outside the land")
	check(sim.roads.plan(Vector2i(50, 40), Vector2i(70, 40), RoadSystem.Kind.DIRT).cells.keys().all(func(cell: int) -> bool: return not sim.walls.has(cell)), "no road through a tower")
	for z: int in range(60, 96):
		for x: int in 96:
			sim.region.heights[sim.region.index(x, z)] = -4
			sim.region.terrain[sim.region.index(x, z)] = RegionMap.WATER
	check(sim.walls.towers.build(Vector2i(30, 80), S.OCTAGON, 2, T.CONE) and sim.walls.towers.list[2].gate < 0, "a tower in the sea, without a door to step into the waves")


func _price() -> void:
	var sim := _flat(false)
	sim.stockpile.add_all({&"stone": 900, &"wood": 900, &"planks": 900} as Dictionary[StringName, int])
	check(sim.walls.towers.plan(Vector2i(40, 40), S.ROUND, 1, T.CONE).problem == RoadSystem.Problem.PRIVILEGE, "the king is asked first")
	sim.privileges.grant(&"castle")
	var p := sim.walls.towers.plan(Vector2i(40, 40), S.ROUND, 1, T.CONE)
	check(p.cost[&"stone"] > 10 and p.cost[&"stone"] < 60 and p.cost[&"planks"] == 16, "a fair price %s" % p.cost)
	var stone: int = sim.stockpile.amount(&"stone")
	sim.walls.towers.build(Vector2i(40, 40), S.ROUND, 1, T.CONE)
	check(sim.stockpile.amount(&"stone") == stone - p.cost[&"stone"], "is paid")
	var more := sim.walls.towers.plan(Vector2i(40, 40), S.ROUND, 2, T.CONE)
	check(more.cost[&"stone"] < p.cost[&"stone"] and not more.cost.has(&"planks"), "one storey more costs only the difference %s" % more.cost)


func _saving() -> void:
	var sim := _flat()
	var w := sim.walls
	w.build(Vector2i(20, 40), Vector2i(70, 40), W.HIGH)
	w.towers.build(Vector2i(45, 40), S.HALF, 2, T.GALLERY)
	w.towers.build(Vector2i(30, 60), S.SQUARE, 1, T.CONE)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var other := _flat()
	other.from_dict(saved)
	check(other.walls.towers.to_array() == w.towers.to_array() and other.walls.cells == w.cells and other.walls.tops == w.tops, "towers are saved")
	check(other.walls.towers.list[1].doors == w.towers.list[1].doors and other.walls.towers.list[1].gate == w.towers.list[1].gate, "with their doors")
	other.walls.build(Vector2i(45, 40), Vector2i(45, 40), W.REMOVE)
	check(other.walls.has(other.region.index(45, 40)), "and with the wall they stood in")


func _gulls_and_meshes() -> void:
	var sim := _flat()
	sim.walls.build(Vector2i(20, 40), Vector2i(70, 40), W.HIGH)
	var view := WallsView.new()
	view._sim = sim
	var models := TowerModels.new(view, sim.region)
	for shape: int in SHAPES:
		for top: int in T.values():
			sim.walls.towers.build(Vector2i(45, 40), shape, 2, top)
			var t: CastleTower = sim.walls.towers.list[1]
			var near := models.build(t, true)
			var far := models.build(t, false)
			var n := near[0].triangle_count() + near[1].triangle_count() + near[2].triangle_count()
			var f := far[0].triangle_count() + far[1].triangle_count() + far[2].triangle_count()
			check(n > 500 and n < 9000 and f * 3 < n, "shape %d, top %d: %d triangles, from afar %d" % [shape, top, n, f])
			check(not TowerModels.perches(t).is_empty(), "a gull finds a place")
	view.free()
