extends "res://tests/test_base.gd"
## Gates of the castle: a way through for people, carts and ships, the walkway over it, the room, the drawbridge, posterns,
## changing and taking down with the roads and walls as they were, the price, the king's leave and saving.

const W := WallSystem.Kind
const F := CastleTower.Form
const T := CastleTower.Top
const PROBLEM := RoadSystem.Problem


func run() -> void:
	_through()
	_over_a_road()
	_walking()
	_drawbridge()
	_postern()
	_water()
	_changes()
	_price()
	_saving()
	_look()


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


func _cell(sim: Simulation, x: int, z: int) -> int:
	return sim.region.index(x, z)


## A closed castle from 25 to 65.
func _ring(sim: Simulation, kind: int) -> void:
	var ring: Array[Vector2i] = [Vector2i(25, 25), Vector2i(65, 25), Vector2i(65, 65), Vector2i(25, 65)]
	for i: int in 4:
		sim.walls.build(ring[i], ring[(i + 1) % 4], kind)


## The way stays on the ground all along.
func _dry_way(sim: Simulation, from: Vector2i, to: Vector2i) -> bool:
	var way := sim.paths.route(_cell(sim, from.x, from.y), _cell(sim, to.x, to.y))
	for cell: int in way:
		if sim.walls.has(cell) and not sim.walls.is_arch(cell):
			return false
	return not way.is_empty()


func _through() -> void:
	for kind: int in [W.LOW, W.HIGH]:
		for form: int in [F.GATE, F.TWIN]:
			var sim := _flat()
			_ring(sim, kind)
			check(not _dry_way(sim, Vector2i(45, 45), Vector2i(45, 85)), "without a gate one has to climb")
			check(sim.walls.towers.build_gate(Vector2i(46, 67), form, 2, T.CONE), "gate %d goes into a wall %d" % [form, kind])
			var t: CastleTower = sim.walls.towers.list.values()[0]
			check(t.turn == 2 and absf(t.middle().y - 65.5) < 0.6, "across the wall, looking out (%s, %d)" % [t.middle(), t.turn])
			check(_dry_way(sim, Vector2i(45, 45), Vector2i(45, 85)), "now everybody walks through")
			check(sim.walls.inside(_cell(sim, 45, 45)) and not sim.walls.shut_in(), "and the castle is closed all the same")
			check(t.floor_cm == sim.walls.bases[_cell(sim, 32, 65)], "its room is level with the walkway")
			check(sim.walls.towers.members(t).size() == (3 if form == F.TWIN else 1), "with all its parts")
			for one: CastleTower in sim.walls.towers.members(t):
				check(one.doors.size() == 2, "two doorways in part %d (%d)" % [one.shape, one.doors.size()])
			sim.roads.build(Vector2i(floori(t.middle().x - 0.5), 50), Vector2i(floori(t.middle().x - 0.5), 80), RoadSystem.Kind.DIRT)
			check(not sim.paths.cart_way(_cell(sim, floori(t.middle().x), 51), _cell(sim, floori(t.middle().x), 79)).is_empty(), "carts drive through")
	var slant := _flat()
	slant.walls.build(Vector2i(20, 20), Vector2i(70, 70), W.HIGH)
	check(slant.walls.towers.build_gate(Vector2i(45, 46), F.TWIN, 1, T.BATTLEMENTS), "a gate in a slanting wall")
	check(slant.walls.towers.list[1].turn % 2 == 1 and _dry_way(slant, Vector2i(55, 35), Vector2i(35, 55)), "one gets through that as well")
	var alone := _flat()
	check(alone.walls.towers.build_gate(Vector2i(45, 45), F.GATE, 1, T.BATTLEMENTS), "a gate stands alone on the meadow")


func _over_a_road() -> void:
	var sim := _flat()
	sim.roads.build(Vector2i(50, 40), Vector2i(50, 90), RoadSystem.Kind.DIRT)
	_ring(sim, W.HIGH)
	check(sim.walls.towers.build_gate(Vector2i(48, 65), F.GATE, 2, T.BATTLEMENTS), "a gate near a road through the wall")
	check(absf(sim.walls.towers.list[1].middle().x - 51.0) < 0.3, "jumps over the road (%s)" % sim.walls.towers.list[1].middle())
	check(sim.roads.plan(Vector2i(50, 60), Vector2i(50, 70), RoadSystem.Kind.NONE).cells.keys().all(func(cell: int) -> bool: return not sim.walls.has(cell)), "its way through is nobody's road")
	check(not sim.paths.cart_way(_cell(sim, 50, 41), _cell(sim, 50, 89)).is_empty(), "the carts drive on")
	var lone := _flat()
	lone.roads.build(Vector2i(20, 40), Vector2i(70, 40), RoadSystem.Kind.PLANKS)
	check(lone.walls.towers.build_gate(Vector2i(45, 41), F.TWIN, 1, T.CONE) and lone.walls.towers.list[1].turn % 4 == 0, "without a wall it stands across the road")


func _stroll(sim: Simulation) -> Stroll:
	var level_at := func(p: Vector2) -> float: return sim.roads.height_m(floori(p.x), floori(p.y))
	return Stroll.new(sim, level_at, level_at)


func _walking() -> void:
	for form: int in [F.GATE, F.TWIN]:
		var sim := _flat()
		sim.walls.build(Vector2i(15, 40), Vector2i(80, 40), W.LOW)
		sim.walls.towers.build_gate(Vector2i(45, 40), form, 2, T.BATTLEMENTS, false, 2)
		var t: CastleTower = sim.walls.towers.list[1]
		var walker := _stroll(sim)
		check(walker.start(Vector2(20.5, 40.5)) and walker.height > 8.0, "on the wall")
		walker.at.y = t.middle().y
		for i: int in 600:
			walker.step(Vector2.RIGHT, false, 0.05)
		check(walker.at.x > 75.0 and walker.height > 8.0, "the governor walks over gate %d on the walls (%s)" % [form, walker.at])
		check(walker.start(t.middle() + Vector2(0.9, 9.0)) and walker.height < 6.0, "on the ground before it")
		for i: int in 200:
			walker.step(Vector2.UP, false, 0.05)
		check(walker.at.y < t.middle().y - 6.0 and walker.height < 5.5, "and through it below (%s)" % walker.at)
		walker.start(t.middle() + Vector2(0.0, 3.6))
		for i: int in 30:
			walker.step(Vector2(0.9, -1.0), false, 0.05)
		check(absf(t.local(walker.at).x) < CastleTower.WAY, "but not through its walls (%s)" % t.local(walker.at))
	# the walkway over a plain arch
	var old := _flat()
	old.walls.build(Vector2i(15, 40), Vector2i(80, 40), W.HIGH)
	old.roads.build(Vector2i(45, 20), Vector2i(45, 60), RoadSystem.Kind.DIRT)
	var over := _stroll(old)
	over.start(Vector2(20.5, 40.5))
	for i: int in 500:
		over.step(Vector2.RIGHT, false, 0.05)
	check(over.at.x > 70.0 and over.height > 10.0, "over an arch of a road as well (%s)" % over.at)


func _drawbridge() -> void:
	var sim := _flat()
	_ring(sim, W.HIGH)
	for z: int in range(69, 74):
		for x: int in 96:
			sim.region.heights[_cell(sim, x, z)] = -4
			sim.region.terrain[_cell(sim, x, z)] = RegionMap.WATER
	sim.paths.update_rect(Rect2i(0, 0, 96, 96))
	check(sim.walls.towers.build_gate(Vector2i(45, 65), F.GATE, 1, T.BATTLEMENTS, true), "a gate with a drawbridge over water")
	var wet := false
	for cell: int in sim.paths.route(_cell(sim, 45, 50), _cell(sim, 45, 85)):
		wet = wet or sim.paths.is_water(cell)
	check(not wet and _dry_way(sim, Vector2i(45, 50), Vector2i(45, 85)), "people cross with dry feet")
	check(sim.walls.towers.spans.size() >= 8, "the bridge belongs to the gate (%d)" % sim.walls.towers.spans.size())
	var n: int = sim.roads.kinds.size()
	check(sim.walls.build(Vector2i(45, 65), Vector2i(45, 65), W.REMOVE) and sim.roads.kinds.is_empty() and n > 10, "and goes with it")
	for z: int in range(70, 90):
		for x: int in 96:
			sim.region.heights[_cell(sim, x, z)] = 26
			sim.region.terrain[_cell(sim, x, z)] = RegionMap.MEADOW
	check(sim.walls.towers.plan_gate(Vector2i(45, 65), F.GATE, 1, T.BATTLEMENTS, true).problem == PROBLEM.STEEP_BRIDGE, "not against a hill")


func _postern() -> void:
	var sim := _flat()
	_ring(sim, W.HIGH)
	check(sim.walls.towers.build_gate(Vector2i(45, 67), F.POSTERN, 1, 0), "a postern")
	var one: CastleTowers.Postern = sim.walls.towers.posterns[0]
	check(one.cells.size() == 3 and one.out == Vector2i(0, 1), "right through the wall, its front outside")
	check(_dry_way(sim, Vector2i(45, 50), Vector2i(45, 85)), "people use it")
	check(not sim.walls.shut_in(), "nobody is shut in")
	sim.roads.build(Vector2i(45, 50), Vector2i(45, 62), RoadSystem.Kind.DIRT)
	sim.roads.build(Vector2i(45, 68), Vector2i(45, 80), RoadSystem.Kind.DIRT)
	check(sim.paths.cart_way(_cell(sim, 45, 51), _cell(sim, 45, 79)).is_empty(), "but no cart gets through")
	check(sim.walls.towers.plan_gate(Vector2i(45, 45), F.POSTERN, 1, 0).problem == PROBLEM.NO_STRAIGHT, "none without a wall")
	check(sim.walls.build(one.out + Vector2i(45, 65), one.out + Vector2i(45, 65), W.REMOVE) and sim.walls.towers.posterns.is_empty() and sim.walls.has_walkway(_cell(sim, 45, 65)), "a tap closes it again")
	sim.walls.towers.build_gate(Vector2i(55, 67), F.POSTERN, 1, 0)
	sim.walls.build(Vector2i(50, 65), Vector2i(60, 65), W.REMOVE)
	check(sim.walls.towers.posterns.is_empty() and sim.walls.towers.owned.is_empty() and sim.walls.towers.narrow.is_empty(), "without its wall it is gone")


func _water() -> void:
	var setup := GameSetup.new()
	setup.free_building = true
	setup.region_size = 320
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, {} as Dictionary[StringName, LetterDef], defs.privileges)
	var map := sim.region
	var wide := 100
	# a straight coast with an even bed
	for z: int in range(map.size - 120, map.size):
		for x: int in range(200, 200 + wide):
			map.heights[map.index(x, z)] = floori(map.water_level) - 16
			map.terrain[map.index(x, z)] = RegionMap.WATER
		for x: int in [196, 197, 198, 199, 300, 301, 302, 303]:
			map.heights[map.index(x, z)] = floori(map.water_level) + 4
			map.terrain[map.index(x, z)] = RegionMap.MEADOW
	map.remove_trees_in(Rect2i(200, map.size - 120, wide, 120))
	sim.balance.harbour_depth = 8.0
	var z := map.size - 60
	check(sim.walls.build(Vector2i(198, z), Vector2i(301, z), W.LOW), "a wall across the bay")
	sim.walls.build(Vector2i(250, z), Vector2i(301, z), W.LOW)
	var inner := Vector2(250, map.size - 100)
	var open_sea := Vector2(250, map.size + 20)
	check(SeaChart.new(sim).way(inner, open_sea).is_empty(), "shuts the harbour")
	check(sim.walls.towers.build_gate(Vector2i(250, z), F.WATER, 2, T.CONE), "a water gate in it: %s" % RoadSystem.PROBLEM_TEXT.get(sim.walls.towers.plan_gate(Vector2i(250, z), F.WATER, 2, T.CONE).problem, ""))
	for big: bool in [false, true]:
		check(not SeaChart.new(sim, big).way(inner, open_sea).is_empty(), "ships sail through (big: %s)" % big)
	check(not sim.walls.has(map.index(250, z)) and sim.walls.towers.opening.size() > 20, "the water between the towers is free")
	check(sim.walls.plan(Vector2i(250, z - 5), Vector2i(250, z + 5), W.LOW).blocked.size() > 0, "and nobody walls it up")
	check(sim.walls.build(Vector2i(250, z), Vector2i(250, z), W.REMOVE) and sim.walls.has(map.index(250, z)) and sim.walls.towers.list.is_empty(), "a tap on the chain: the wall is back")
	var dry := _flat()
	check(dry.walls.towers.plan_gate(Vector2i(45, 45), F.WATER, 1, 0).problem == PROBLEM.NO_STRAIT, "none on the meadow")


func _changes() -> void:
	var sim := _flat()
	sim.roads.build(Vector2i(50, 40), Vector2i(50, 90), RoadSystem.Kind.DIRT)
	_ring(sim, W.HIGH)
	var cells := sim.walls.cells.duplicate()
	var tops := sim.walls.tops.duplicate()
	var roads := sim.roads.kinds.duplicate()
	sim.walls.towers.build_gate(Vector2i(50, 65), F.GATE, 1, T.BATTLEMENTS)
	check(sim.walls.towers.plan_gate(Vector2i(50, 66), F.GATE, 1, T.BATTLEMENTS).problem == PROBLEM.NOTHING, "the same again is nothing")
	check(sim.walls.towers.build_gate(Vector2i(50, 66), F.TWIN, 2, T.CONE, true) and sim.walls.towers.list.size() == 3, "another form takes its place")
	check(sim.walls.towers.plan(Vector2i(46, 65), 0, 1, 0).problem == PROBLEM.NO_ROOM, "no tower on top of it")
	check(sim.walls.build(Vector2i(45, 65), Vector2i(45, 65), W.REMOVE), "a tap on one tower takes all of it")
	check(sim.walls.towers.list.is_empty() and sim.walls.cells == cells and sim.walls.tops == tops and sim.roads.kinds == roads, "the wall and the road are as before")
	check(sim.walls.towers.owned.is_empty() and sim.walls.towers.spans.is_empty(), "and nothing is left over")
	sim.walls.towers.build_gate(Vector2i(50, 65), F.TWIN, 1, T.BATTLEMENTS)
	sim.walls.build(Vector2i(25, 65), Vector2i(65, 65), W.REMOVE)
	check(sim.walls.towers.list.is_empty() and not sim.walls.has(_cell(sim, 50, 65)), "a stroke takes it with the wall")


func _price() -> void:
	var sim := _flat(false)
	check(sim.walls.towers.plan_gate(Vector2i(45, 45), F.GATE, 1, 0).problem == PROBLEM.PRIVILEGE, "the king is asked first")
	sim.privileges.grant(&"castle")
	check(sim.walls.towers.plan_gate(Vector2i(45, 45), F.GATE, 1, 0).problem == PROBLEM.COST, "it is not free")
	sim.stockpile.add_all({&"stone": 900, &"wood": 900, &"planks": 900} as Dictionary[StringName, int])
	var p := sim.walls.towers.plan_gate(Vector2i(45, 45), F.GATE, 1, 0)
	var stone: int = sim.stockpile.amount(&"stone")
	check(sim.walls.towers.build_gate(Vector2i(45, 45), F.GATE, 1, 0) and sim.stockpile.amount(&"stone") == stone - p.cost[&"stone"] and p.cost[&"stone"] < 60, "a fair price is paid %s" % p.cost)
	var more := sim.walls.towers.plan_gate(Vector2i(45, 45), F.GATE, 1, 0, true)
	check(more.cost == ({&"planks": 14} as Dictionary[StringName, int]), "a drawbridge later costs only itself %s" % more.cost)


func _saving() -> void:
	var sim := _flat()
	_ring(sim, W.HIGH)
	sim.walls.towers.build_gate(Vector2i(45, 65), F.TWIN, 2, T.CONE, true)
	sim.walls.towers.build_gate(Vector2i(45, 25), F.POSTERN, 1, 0)
	sim.submit(ShutGateCommand.new(1, true))
	sim.step()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var other := _flat()
	other.from_dict(saved)
	var a := sim.walls.towers
	var b := other.walls.towers
	check(a.to_array() == b.to_array() and a.posterns_to_array() == b.posterns_to_array() and b.posterns.size() == 1, "gates are saved")
	check(b.list[1].shut and b.list[1].bridge, "shut, with the bridge")
	check(a.owned == b.owned and a.spans == b.spans and a.narrow == b.narrow and a.of == b.of, "and everything that belongs to them")
	check(_dry_way(other, Vector2i(45, 45), Vector2i(45, 90)) and _dry_way(other, Vector2i(45, 45), Vector2i(45, 10)), "one still gets through")
	other.walls.build(Vector2i(45, 65), Vector2i(45, 65), W.REMOVE)
	check(other.walls.has_walkway(_cell(other, 45, 65)) and other.roads.kinds.size() == 3, "and can take them down")
	for one: Array in saved["towers"]:
		one.resize(10)
	saved.erase("posterns")
	_flat().from_dict(saved)
	check(true, "a settlement from before the gates loads")


## What one sees: every gate has its things, they move, and at night they are shut until somebody comes.
func _look() -> void:
	var sim := _flat()
	_ring(sim, W.LOW)
	sim.walls.towers.build_gate(Vector2i(45, 65), F.TWIN, 1, T.CONE, true)
	sim.walls.towers.build_gate(Vector2i(65, 45), F.GATE, 2, T.CONE)
	sim.walls.towers.build_gate(Vector2i(35, 25), F.POSTERN, 1, 0)
	var walls := WallsView.new()
	walls._sim = sim
	var models := TowerModels.new(walls, sim.region)
	for t: CastleTower in sim.walls.towers.list.values():
		var n := 0
		var f := 0
		for m: MeshBuilder in models.build(t, false):
			f += m.triangle_count()
		for m: MeshBuilder in models.build(t, true):
			n += m.triangle_count()
			var whole := true
			for v: Vector3 in m.vertices:
				whole = whole and v.is_finite()
			check(whole, "gate part %d has a whole model" % t.shape)
		check(n < 14000 and f < 1000, "and it is not too heavy (%d, from afar %d)" % [n, f])
	walls.free()
	var view := GatesView.new()
	view._sim = sim
	view.rebuild()
	check(view._gates.size() == 3, "two gates and a postern move (%d)" % view._gates.size())
	for g: GatesView.Gate in view._gates.values():
		if g.tower == null:
			continue
		g.open = 0.0
		view._show(g)
		check(is_zero_approx(g.grate.position.y) and is_zero_approx(g.leaves[0].rotation.y), "shut: the portcullis is down, the leaves meet")
		var deck := g.deck.rotation.x if g.deck else -1.0
		g.open = 1.0
		view._show(g)
		check(g.grate.position.y > 2.8 and absf(g.leaves[0].rotation.y) > 1.3, "open: the way is free")
		check(g.deck == null or deck < -1.0 and is_zero_approx(g.deck.rotation.x), "the bridge comes down")
		check(g.chains.all(func(c: MultiMeshInstance3D) -> bool: return c.multimesh.visible_instance_count > 0), "everything hangs on chains")
	var t: CastleTower = sim.walls.towers.list.values()[0]
	sim.tick = 12 * 60
	check(view._by_clock(view._gates[t.id]) == 1.0, "open by day")
	sim.tick = 23 * 60 + 30
	check(view._by_clock(view._gates[t.id]) == 0.0, "shut at night")
	sim.tick = 12 * 60
	sim.submit(ShutGateCommand.new(t.id, true))
	sim.step()
	check(view._by_clock(view._gates[t.id]) == 0.0, "or when the governor wants it")
	sim.walls.towers.build_gate(Vector2i(45, 65), F.GATE, 1, T.BATTLEMENTS)
	view.rebuild()
	check(view._gates.size() == 3 and view._gates.values().all(func(g: GatesView.Gate) -> bool: return g.tower == null or g.tower.id in sim.walls.towers.list), "a changed gate gets new things")
	view.free()
