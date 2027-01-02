extends "res://tests/test_base.gd"
## Bigger trees further apart, wood that stays for building, and trees the governor fells with their own hands: the strokes,
## the logs in the wood, at the hut and in the store, and all of it in a saved game.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_woods()
	_old_park()
	_timber()
	_own_tree()
	_strokes()


func _sim(size := 128) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = size
	setup.free_building = true
	setup.starting_goods[&"bread"] = 5000
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _build(sim: Simulation, id: StringName) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(8, 50):
		for i: int in 24:
			var at := Vector2i(camp + Vector2.from_angle(TAU * i / 24.0) * r)
			if sim.region.in_bounds(at.x, at.y) and sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE \
					and not sim.paths.route(sim.routine.camp(), sim.region.index(at.x, at.y)).is_empty():
				var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _woods() -> void:
	for s: int in [77, 1234]:
		for version: int in [1, 3, RegionShape.LATEST]:
			var map := RegionGenerator.generate(s, 128, version)
			var side_by_side := 0
			var close := 0
			for cell: int in map.tree_cells:
				var root := FellingView.tree_at(map, cell).origin
				for dz: int in range(-2, 3):
					for dx: int in range(-2, 3):
						var x := cell % 128 + dx
						var z := floori(cell / 128.0) + dz
						if (dx or dz) and map.in_bounds(x, z) and map.has_tree(map.index(x, z)):
							side_by_side += int(absi(dx) < 2 and absi(dz) < 2)
							close += int(FellingView.tree_at(map, map.index(x, z)).origin.distance_to(root) < Stroll.TRUNK * 2.0)
			check(side_by_side == 0 and close == 0, "seed %d, version %d: one can walk between any two trees (%d, %d)" % [s, version, side_by_side, close])
			check(map.tree_cells.size() * 2 < map.tree_cells.size() + map.thinned_cells.size() and map.tree_cells.size() > 60, "fewer trees, still a wood (%d of %d)" % [map.tree_cells.size(), map.tree_cells.size() + map.thinned_cells.size()])
	check(TreeMeshes.LEAVES * 0.85 * 0.9 > 1.7, "a person walks under the leaves")
	for kind: int in 2:
		var mesh := TreeMeshes.leafy() if kind == RegionMap.TREE_LEAFY else TreeMeshes.conifer()
		check(absf(mesh.get_aabb().end.y - TreeMeshes.TOPS[kind]) < 0.1, "the top is where birds sit (%.2f)" % mesh.get_aabb().end.y)
		check(FellingView.LENGTH[kind] + FellingView.STUMP < TreeMeshes.TOPS[kind], "the trunk ends in the crown")


## A park of an old game keeps all its trees.
func _old_park() -> void:
	var sim := _sim()
	var map := sim.region
	var cells: Array = []
	for i: int in range(40, 60):
		cells.append(map.thinned_cells[i])
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	d["park"] = {"cells": cells, "benches": [], "who": [], "told": true}
	d.erase("timber")
	var again := _sim()
	again.from_dict(d)
	check(cells.all(func(c: int) -> bool: return again.region.has_tree(c)), "every tree of the old park stands")
	check(range(40, 60).all(func(i: int) -> bool: return again.region.kind_of(map.thinned_cells[i]) == map.thinned_kinds[i]), "of the same kind")
	check(again.timber.kept == TimberReserve.USUAL, "an old game keeps the usual wood")
	again.step()
	var third := _sim()
	third.from_dict(JSON.parse_string(JSON.stringify(again.to_dict())))
	check(cells.all(func(c: int) -> bool: return third.region.has_tree(c)), "also saved once more")


func _timber() -> void:
	var sim := _sim()
	var mill := _build(sim, &"sawmill")
	sim.stockpile.amounts[&"wood"] = 32
	sim.stockpile.amounts[&"planks"] = 0
	for i: int in DAY * 2:
		sim.step()
	var wood := sim.stockpile.amount(&"wood")
	check(wood == TimberReserve.USUAL, "twenty stay for building (%d)" % wood)
	check(sim.stockpile.amount(&"planks") + int(mill.output.get(&"planks", 0)) > 10, "the rest became planks (%d)" % sim.stockpile.amount(&"planks"))
	check(mill.status == ProductionSystem.Status.WOOD_KEPT and not mill.status in ProductionSystem.PROBLEMS, "the sawyers know why they wait (%s)" % ProductionSystem.STATUS_TEXT[mill.status])
	sim.submit(KeepTimberCommand.new(0))
	for i: int in DAY:
		sim.step()
	check(sim.stockpile.amount(&"wood") < 10, "nothing is kept when the player says so (%d)" % sim.stockpile.amount(&"wood"))
	check(ProductionSystem.wanted(mill, defs.building(&"sawmill"), &"wood") == TimberReserve.AT_MILL, "and only a few logs wait in the yard")
	var seen: Array[int] = []
	for i: int in TimberReserve.STEPS.size():
		seen.append(sim.timber.next())
		sim.timber.kept = seen[-1]
	seen.sort()
	check(seen == TimberReserve.STEPS, "the button goes through all of them")
	sim.timber.kept = 40
	var again := _sim()
	again.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(again.timber.kept == 40, "it is saved")


func _own_tree() -> void:
	var sim := _sim()
	var hut := _build(sim, &"woodcutter")
	var g := sim.governor
	var near := Array(sim.region.tree_cells).filter(func(c: int) -> bool: return sim.region.has_tree(c) and g.may_fell(c) == "")
	near.sort_custom(func(a: int, b: int) -> bool: return Walk.centre(a, 128).distance_to(hut.middle()) < Walk.centre(b, 128).distance_to(hut.middle()))
	var tree: int = near[0]
	g.fell(tree)
	check(sim.region.has_tree(tree), "nobody fells a tree without standing at it")
	GovernorFellsCommand.new(tree, GovernorFellsCommand.What.CHOOSE).apply(sim)
	check(sim.production.nearest_tree(Walk.centre(tree, 128), 2) != tree, "woodcutters leave it to the governor")
	GovernorFellsCommand.new(tree, GovernorFellsCommand.What.FELL).apply(sim)
	check(not sim.region.has_tree(tree) and g.trunks.get(tree) == GovernorDeeds.LOGS and g.tree == -1, "it lies there")
	check(tree in sim.production.stumps(), "and another will grow")
	var wood := sim.stockpile.amount(&"wood")
	GovernorLogsCommand.new(GovernorLogsCommand.What.TAKE, tree).apply(sim)
	check(g.logs == 3 and g.trunks.is_empty() and sim.stockpile.amount(&"wood") == wood, "in the arms it counts for nothing yet")
	GovernorLogsCommand.new(GovernorLogsCommand.What.LAY, hut.id).apply(sim)
	check(g.logs == 0 and g.laid.get(hut.id) == 3 and g.to_split(hut.id) == 3 + GovernorDeeds.KNOTS, "at the hut")
	g.split(hut.id)
	check(g.split_wood == 2 and g.laid.get(hut.id) == 2 and g.knots(hut.id) == GovernorDeeds.KNOTS, "the own ones first, two pieces each")
	# saved in the middle of everything
	GovernorFellsCommand.new(near[1], GovernorFellsCommand.What.CHOOSE).apply(sim)
	GovernorFellsCommand.new(near[1], GovernorFellsCommand.What.FELL).apply(sim)
	var again := _sim()
	again.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	var h := again.governor
	check(h.trunks == g.trunks and h.laid == g.laid and h.split_wood == 2 and h.felled == 2, "saved and loaded")
	var one: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var two: Dictionary = JSON.parse_string(JSON.stringify(again.to_dict()))
	var other := one.keys().filter(func(key: String) -> bool: return _sorted(one[key]) != _sorted(two[key]))
	check(other.is_empty(), "the same game (%s)" % str(other))
	for i: int in 2:
		g.split(hut.id)
	check(g.split_wood == 6 and g.gives(hut.id) == 1, "then the knotty ones again")
	GovernorBringsCommand.new(&"wood", 6).apply(sim)
	check(sim.stockpile.amount(&"wood") == wood + 6, "a tree of one's own: six pieces")
	GovernorLogsCommand.new(GovernorLogsCommand.What.TAKE, near[1]).apply(sim)
	GovernorLogsCommand.new(GovernorLogsCommand.What.DROP).apply(sim)
	check(g.logs == 0 and g.trunks.get(near[1]) == 3, "put down again where it lay")
	GovernorLogsCommand.new(GovernorLogsCommand.What.TAKE, near[1]).apply(sim)
	GovernorLogsCommand.new(GovernorLogsCommand.What.STORE).apply(sim)
	check(sim.stockpile.amount(&"wood") == wood + 9, "unsplit logs count as well")
	for i: int in GovernorDeeds.MOST_TRUNKS:
		g.choose(near[2 + i])
		g.fell(near[2 + i])
	check(g.may_fell(near[9]) != "", "first the old ones, then a new one")
	# nothing grows through them, and building over them is no trouble
	for i: int in DAY * (sim.balance.tree_regrow_days + 2):
		sim.step()
	check(g.trunks.keys().all(func(c: int) -> bool: return not sim.region.has_tree(c)), "no tree grows where the logs lie")


## The events of one tick may lie in another order in the list; their numbers say who comes first.
static func _sorted(v: Variant) -> String:
	if v is Dictionary and v.has("events"):
		var list: Array = (v["events"] as Array).map(func(e: Variant) -> String: return JSON.stringify(e))
		list.sort()
		return str(v["next_seq"], v["next_id"], list)
	return JSON.stringify(v)


func _strokes() -> void:
	var l := Lumbering.new()
	var log_: Array[String] = []
	l.falls.connect(func() -> void: log_.append("falls"))
	l.lies.connect(func() -> void: log_.append("lies"))
	l.done.connect(func() -> void: log_.append("done"))
	for conifer: int in 2:
		log_.clear()
		l.start(6 if conifer else 9, 5 if conifer else 4, conifer)
		var share := 0.0
		var back := false
		var stage := Lumbering.Stage.STANDS
		var seconds := 0.0
		while l.busy() and seconds < 120.0:
			if l.state == Lumbering.State.AIM and l.would() == Chopping.Hit.CLEAN or l.state == Lumbering.State.LIMB:
				l.strike()
			l.step(0.03)
			seconds += 0.03
			if l.stage == stage and l.share() < share - 0.001:
				back = true
			stage = l.stage
			share = l.share()
			check(l.share() <= 1.0 and l.stroke() >= 0.0 and l.stroke() < 1.0, "in bounds") if l.share() > 1.0 or l.stroke() >= 1.0 else null
		check(",".join(log_) == "falls,lies,done" and not back, "falls, lies, done; never whole again (%s)" % str(log_))
		check(seconds > 8.0 and seconds < 35.0, "a tree takes a good half minute at most (%.0f s)" % seconds)
	l.start(9, 4)
	l.strike()
	for i: int in 20:
		l.step(0.03)
	check(l.how == Chopping.Hit.MISS and l.damage == 0, "a stroke too early does nothing")
