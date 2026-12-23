extends "res://tests/test_base.gd"
## Work one can watch: a tree falls, is cut up and carried to the hut; the baker's round; birds in the wood.


func run() -> void:
	_tree()
	_night_and_saves()
	_built_over()
	_baker()
	_harvest()
	_quarry()
	_birds()


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.stockpile.add(&"bread", 500)
	return sim


## A finished building in the middle of the map (a woodcutter's where most trees are).
func _build(sim: Simulation, id: StringName) -> Building:
	var def: BuildingDef = sim.building_defs[id]
	var best := Vector2i(-1, -1)
	var most := -1
	for z: int in range(50, 100, 3):
		for x: int in range(40, 90, 3):
			if sim.buildings.check(id, Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				var trees := sim.production.trees_in_radius(Vector2(x, z), def.work_radius) if def.harvest == &"tree" else 0
				if trees > most:
					most = trees
					best = Vector2i(x, z)
	sim.buildings.place(id, best, 0)
	var b: Building = sim.buildings.buildings[sim.buildings.next_id() - 1]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	return b


func _tree() -> void:
	var sim := _sim()
	var hut := _build(sim, &"woodcutter")
	var stood := true
	var beside := true
	var brought := 0
	var carried := 0
	var trees := 0
	var before := {}
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		var lay := hut.felled_tick
		var wood: int = hut.output.get(&"wood", 0)
		for c: Citizen in sim.workforce.workers_of(hut.id):
			before[c.id] = c.wood
		sim.step()
		if hut.target >= 0:
			stood = stood and sim.region.has_tree(hut.target) == (hut.felled_tick < 0)
		if hut.felled_tick >= 0 and lay < 0:
			trees += 1
			beside = beside and sim.production._at_tree(hut) != null
		var arrived := 0
		for c: Citizen in sim.workforce.workers_of(hut.id):
			carried += 1 if c.wood > before.get(c.id, 0) else 0
			if c.wood < before.get(c.id, 0):
				arrived += 1
				beside = beside and c.cell == sim.routine.door_cell(hut)
		if hut.output.get(&"wood", 0) > wood:
			brought += 1
			beside = beside and arrived > 0
	check(trees >= 10 and stood, "trees fall in the middle of the work and leave their place then (%d)" % trees)
	check(beside, "only with a woodcutter at the tree, and wood appears only when somebody brings it to the hut")
	check(brought > 8 and carried >= brought and trees - carried <= 1, "every tree is carried home (%d of %d)" % [carried, trees])


func _night_and_saves() -> void:
	var a := _sim()
	var hut := _build(a, &"woodcutter")
	var kinds := [false, false]
	for i: int in 3000:
		a.step()
		var carrying := false
		for c: Citizen in a.workforce.workers_of(hut.id):
			carrying = carrying or c.wood > 0
		var which := 1 if carrying else 0
		if (carrying or hut.felled_tick >= 0) and not kinds[which]:
			kinds[which] = true
			var data: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
			var b := _sim()
			b.from_dict(data)
			for k: int in 700:
				a.step()
				b.step()
			check(JSON.parse_string(JSON.stringify(a.to_dict())) == JSON.parse_string(JSON.stringify(b.to_dict())), "a save with %s goes on the same" % ["a lying tree", "logs in the arms"][which])
		if kinds[0] and kinds[1]:
			break
	check(kinds[0] and kinds[1], "saved with a lying tree and with logs in the arms")
	# a hut from an older save, far in its work with the tree still standing
	var old := _sim()
	var h := _build(old, &"woodcutter")
	while h.target < 0 or old.calendar.minute_of_day(old.tick) != 600:
		old.step()
	h.felled_tick = -1
	old.region.removed_trees.erase(h.target)
	h.work = ProductionSystem.cycle_work(h, old.building_defs[h.def_id]) - 1
	var brought := false
	for i: int in 300:
		for c: Citizen in old.workforce.workers_of(h.id):
			brought = brought or c.wood > 0
		old.step()
	check(brought and h.felled_tick != 0, "older saves go on")


func _built_over() -> void:
	var sim := _sim()
	var hut := _build(sim, &"woodcutter")
	while hut.felled_tick < 0:
		sim.step()
	var was := hut.target
	hut.wanted_workers = 2
	sim.buildings.occupancy[was] = hut.id
	sim.step()
	check(hut.target != was and hut.felled_tick < 0, "a lying tree that is built over is given up")


func _baker() -> void:
	var sim := _sim()
	var b := _build(sim, &"bakery")
	var def: BuildingDef = sim.building_defs[&"bakery"]
	b.cycle_active = true
	b.status = ProductionSystem.Status.WORKING
	b.workers = 2
	var all := ProductionSystem.cycle_work(b, def)
	var seen := {}
	var loaves := true
	for w: int in all:
		b.work = w
		var p := ProductionSystem.smooth_progress(b, def, 0.0)
		seen[floori(Bakery.pose(b, def, 0.0, 0.0) / 2.0)] = true
		var names := {}
		for thing: Array in Bakery.things(b, def, 0.0, true, 0.0):
			names[thing[0]] = names.get(thing[0], 0) + 1
		if p >= Bakery.DOWN:
			loaves = loaves and names.get(&"loaf", 0) == 6
		if p > 0.62 and p < 0.76:
			loaves = loaves and not names.has(&"loaf") and not names.has(&"loaf_raw") and not names.has(&"dough")
		loaves = loaves and names.get(&"shovel", 0) == 1
	check(seen.has(13) and seen.has(14) and seen.size() == 3, "the baker kneads, shapes and works with the shovel")
	check(loaves, "six loaves: raw into the oven, nothing on the table while they bake, golden out")


## Grain comes sheaf by sheaf, each when a farmer has brought it.
func _harvest() -> void:
	var sim := _sim()
	var b := _build(sim, &"field")
	var def: BuildingDef = sim.building_defs[&"field"]
	var all := 0
	var most := 0
	var early := 0
	var before := 0
	var days := 0
	for i: int in 4 * GameCalendar.MINUTES_PER_DAY:
		var p := ProductionSystem.progress(b, def)
		sim.step()
		var now: int = b.output.get(&"grain", 0)
		if now > before:
			all += now - before
			most = maxi(most, now - before)
			early += 1 if p < ProductionSystem.GATHER_FROM else 0
		if p > 0.9 and ProductionSystem.progress(b, def) < 0.1:
			days += 1
			check(all == 24 * days, "a harvest gives as much as before (%d)" % all)
		b.output.clear()
		before = 0
	check(days >= 3 and most <= ProductionSystem.SHEAF and early == 0, "grain comes sheaf by sheaf (%d at most)" % most)
	# an older save in the middle of the last work gets all its grain as well
	b.gathered = 0
	b.cycle_active = true
	b.output.clear()
	b.work = roundi(ProductionSystem.cycle_work(b, def) * 0.97)
	while b.cycle_active and b.work > 100:
		sim.step()
	check(b.output.get(&"grain", 0) + sim.logistics.carried().get(&"grain", 0) >= 24, "older saves lose no grain (%d)" % b.output.get(&"grain", 0))
	# what is seen: every sheaf is at the gate when it counts
	var node := FieldNode.new()
	root.add_child(node)
	node.setup(sim, b)
	node.show_work(1.0)
	node.share_out(2)
	var n := ProductionSystem.sheaves(b, def)
	var there := true
	var picked := true
	for k: int in n:
		var p := lerpf(ProductionSystem.GATHER_FROM, 1.0, (k + 0.999) / n)
		var j := node.job(k % 2, p, 0)
		there = there and j.does == &"lower" and Vector2(j.at.x, j.at.z).distance_to(node._heap()) < 1.0
		var q := node.job(k % 2, lerpf(ProductionSystem.GATHER_FROM, 1.0, node._taken(k)), 0)
		picked = picked and (q.does == &"bend" or q.does == &"lift") and Vector2(q.at.x, q.at.z).distance_to(Vector2(node._pos(node.crop[node._sheaf_cell(k)])) + Vector2(0.5, 0.5)) < 0.7
	check(there and picked, "each of the %d sheaves is picked up where it stands and is at the gate when it counts" % n)
	var whole := true
	for rank: int in 2:
		for i: int in 300:
			var j := node.job(rank, i / 300.0, i * 7919)
			whole = whole and Vector3(j.at.x, j.at.y, j.at.z).is_finite() and b.cells.has(sim.region.index(floori(j.at.x), floori(j.at.z)))
	check(whole, "farmers stay in their field all year")
	node.free()


## The stonecutters and the crane keep the same time.
func _quarry() -> void:
	var seen := {}
	var fits := true
	for i: int in 1000:
		var p := i / 1000.0
		for spot: int in 3:
			var j := StoneWork.job(spot, p)
			seen[j[1]] = true
			if j[1] == &"pick" and spot < 2:
				fits = fits and (StoneWork.pried(p) == 0.0 or StoneWork.pried(p) == 1.0)
	check(fits and StoneWork.pried(StoneWork.LOOSE) > 0.99 and StoneWork.LOOSE < 0.5, "blocks are cut around, then levered out, then the crane takes them")
	check(seen.size() == 9, "stonecutters do everything (%s)" % str(seen.keys()))


## Crows come down on a sown field by themselves, keep away from the scarecrow and flee from people.
func _crows(sim: Simulation, view: BirdsView) -> void:
	var f := _build(sim, &"field")
	var def: BuildingDef = sim.building_defs[f.def_id]
	f.cycle_active = true
	f.work = roundi(ProductionSystem.cycle_work(f, def) * 0.1)
	var shown := BuildingsView.new()
	root.add_child(shown)
	shown.setup(sim, StandardMaterial3D.new())
	shown._process(0.0)
	view.buildings = shown
	var node := shown.field(f.id)
	var middle := ProductionSystem.centre(f)
	var guard := Vector2(node._pos(node.scarecrow_cell())) + Vector2(0.5, 0.5)
	view.birds.clear()
	view._see_people()
	var came := 0
	var kept := true
	var sent: Array[BirdsView.Bird] = []
	for i: int in 6:
		var b := BirdsView.Bird.new()
		b.kind = BirdMeshes.Kind.CROW
		b.at = Vector3(middle.x - 9.0, sim.region.surface_m(floori(middle.x), floori(middle.y)) + 7.0, middle.y + i)
		if view._to_field(b, 30.0):
			view.birds.append(b)
			sent.append(b)
	var landed := {}
	for i: int in 200:
		view.step(0.1, middle, 30.0)
		for b: BirdsView.Bird in sent:
			if b.state == BirdsView.State.PECK and not landed.has(b):
				landed[b] = true
				came += 1
				kept = kept and Vector2(b.at.x, b.at.z).distance_to(guard) >= BirdsView.SCARECROW - 0.3
	check(sent.size() >= 4 and came >= sent.size() - 1, "crows come down on a sown field (%d of %d)" % [came, sent.size()])
	check(kept, "but not near the scarecrow")
	var crow := BirdsView.Bird.new()
	crow.kind = BirdMeshes.Kind.CROW
	crow.at = Vector3(middle.x - 9.0, sim.region.surface_m(floori(middle.x), floori(middle.y)) + 7.0, middle.y)
	view._people.clear()
	if view._to_field(crow, 30.0):
		crow.at = crow.goal
		crow.state = BirdsView.State.PECK
		crow.wait = 50.0
		view.birds.append(crow)
		view._add_person(Vector2(crow.at.x, crow.at.z))
		view._live(crow, 0.1, 0.0)
	check(crow.state == BirdsView.State.FLY or crow.state == BirdsView.State.AWAY, "and fly off when a farmer comes")
	f.work = roundi(ProductionSystem.cycle_work(f, def) * 0.5)
	view._people.clear()
	check(not view._to_field(crow, 30.0), "they leave the standing grain alone")
	view.buildings = null
	shown.free()


func _birds() -> void:
	var sim := _sim()
	var hut := _build(sim, &"woodcutter")
	var view := BirdsView.new()
	root.add_child(view)
	view.set_process(false)
	view.setup(sim)
	while sim.calendar.minute_of_day(sim.tick) != 600:
		sim.step()
	var around := ProductionSystem.centre(hut)
	for i: int in 200:
		view.step(0.1, around, 30.0)
	check(view.birds.size() >= BirdsView.MAX_BIRDS * 0.5, "birds live around (%d)" % view.birds.size())
	var counts := [0, 0, 0]
	for i: int in sim.region.tree_cells.size():
		var n := view.birds_in(sim.region.tree_cells[i])
		counts[0 if n == 0 else 1 if n < 3 else 2] += 1
	check(counts[0] > counts[2] and counts[2] > 0 and counts[1] > 0, "some trees hide a bird or a flock (none %d, few %d, flock %d)" % counts)
	var tree := sim.production.nearest_tree(around, 20)
	var had := view.birds.size()
	view.burst(tree, 9)
	check(view.birds.size() == had + 9, "a flock flies out of a tree")
	for i: int in 250:
		view.step(0.1, around, 30.0)
	check(view.birds.size() <= BirdsView.MAX_BIRDS + 2, "and is gone after a while (%d)" % view.birds.size())
	var sane := true
	var flying := 0
	var through := 0
	for i: int in 600:
		view.step(0.1, around, 30.0)
		for b: BirdsView.Bird in view.birds:
			sane = sane and b.at.is_finite() and b.at.y > sim.region.surface_m(floori(b.at.x), floori(b.at.z))
			if b.state == BirdsView.State.FLY and b.at.distance_to(b.goal) > 3.0:
				flying += 1
				through += 1 if b.at.y < view._solid(Vector2(b.at.x, b.at.z)) - 0.8 else 0
	check(sane, "birds stay in the world")
	_crows(sim, view)
	check(flying > 500 and through < flying * 0.03, "and fly over the trees, not through them (%d of %d)" % [through, flying])
	view.free()
