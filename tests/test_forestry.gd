extends "res://tests/test_base.gd"
## Woods as the player wants them: marked trees are felled for good and their wood is brought, new ones are planted and grow.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_fell()
	_woodcutters()
	_plant()
	_plans()
	_built_over()
	_drawn()
	_park()
	_park_life()
	await _touched()


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.gifts.land = &"none"
	sim.stockpile.add(&"bread", 900)
	return sim


## A square near the camp with the most trees, or with the fewest.
func _square(sim: Simulation, wide: int, woods: bool) -> PackedInt32Array:
	var size := sim.region.size
	var camp := Walk.centre(sim.routine.camp(), size)
	var best := PackedInt32Array()
	var most := -INF
	for z: int in range(4, size - 24, 3):
		for x: int in range(4, size - 24, 3):
			if Vector2(x, z).distance_to(camp) > 45.0:
				continue
			var cells := FieldPlan.rect_cells(Rect2i(x, z, wide, wide), size)
			var worth := 0.0
			for cell: int in cells:
				if woods:
					worth += float(sim.region.has_tree(cell))
				else:
					worth += float(sim.forestry.fits(cell) == "")
			if worth > most:
				most = worth
				best = cells
	return best


func _trees_in(sim: Simulation, cells: PackedInt32Array) -> int:
	var n := 0
	for cell: int in cells:
		n += int(sim.region.has_tree(cell))
	return n


func _copy(sim: Simulation) -> Simulation:
	var copy := _sim()
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())) as Dictionary)
	return copy


func _fell() -> void:
	var sim := _sim()
	var cells := _square(sim, 9, true)
	var trees := _trees_in(sim, cells)
	var wood := sim.stockpile.amount(&"wood")
	sim.submit(OrderTreesCommand.new(Forestry.Kind.FELL, cells))
	sim.step()
	check(trees >= 8 and sim.forestry.fell.size() == trees, "all trees there are marked (%d)" % trees)
	var crew := 0
	var stood := true
	var saved := false
	for i: int in 3 * DAY:
		sim.step()
		crew = maxi(crew, sim.forestry.jobs.size())
		for id: int in sim.forestry.jobs:
			var j := sim.forestry.jobs[id]
			var c := sim.population.citizens[id]
			stood = stood and (j.since < 0 or j.felled < 0 or not sim.region.has_tree(j.cell))
			if not saved and j.felled >= 0 and c.wood == 0 and c.walk == null:
				saved = true
				var copy := _copy(sim)
				check(copy.forestry.to_dict() == sim.forestry.to_dict(), "a felling goes on after loading")
				for k: int in 60:
					copy.step()
				check(copy.stockpile.amount(&"wood") + _in_arms(copy) > sim.stockpile.amount(&"wood") + _in_arms(sim), "and its wood is brought")
		if sim.forestry.fell.is_empty() and sim.forestry.jobs.is_empty():
			break
	check(saved and stood, "a tree falls only under the axe")
	check(crew > 1 and crew <= sim.forestry.most(), "some do it, not all (%d)" % crew)
	check(_trees_in(sim, cells) == 0, "the place is clear (%d days)" % ((sim.tick - 480) / DAY))
	check(sim.stockpile.amount(&"wood") - wood == trees * 2, "their wood is in the store (%d of %d)" % [sim.stockpile.amount(&"wood") - wood, trees * 2])
	for i: int in 4 * DAY:
		sim.step()
	check(_trees_in(sim, cells) == 0 and sim.production.stumps().is_empty(), "nothing grows back")


func _in_arms(sim: Simulation) -> int:
	var n := 0
	for c: Citizen in sim.population.citizens.values():
		n += c.wood
	return n


## Woodcutters take marked trees first, and there nothing grows back.
func _woodcutters() -> void:
	var sim := _sim()
	var cells := _square(sim, 11, true)
	var middle := cells[cells.size() >> 1]
	var at := Vector2i(middle % sim.region.size, middle / sim.region.size)
	for i: int in 400:
		var p := at + Vector2i(i % 20 - 14, i / 20 - 14)
		if sim.buildings.check(&"woodcutter", p, 0) == BuildingSystem.Problem.NONE:
			sim.buildings.place(&"woodcutter", p, 0)
			break
	var hut: Building = sim.buildings.buildings[sim.buildings.next_id() - 1]
	sim.scheduler.cancel(hut.finish_event)
	sim.buildings._on_finished({"data": {"id": hut.id}})
	var far := PackedInt32Array()
	for cell: int in cells:
		if sim.region.has_tree(cell):
			far = PackedInt32Array([cell])  # the last one, not the nearest
	sim.submit(OrderTreesCommand.new(Forestry.Kind.FELL, far, Forestry.Sort.MIXED, true))
	sim.step()
	for c: Citizen in sim.population.citizens.values():
		if c.workplace_id != hut.id:
			c.wood = 0
			sim.forestry.jobs.erase(c.id)
	var took := false
	for i: int in DAY:
		sim.step()
		took = took or hut.target == far[0] or sim.forestry.claimed(far[0])
	check(took and not sim.region.has_tree(far[0]), "the marked tree goes first")
	for i: int in 4 * DAY:
		sim.step()
	check(not sim.region.has_tree(far[0]) and not far[0] in sim.production.stumps(), "and does not come back")


func _plant() -> void:
	var sim := _sim()
	var cells := _square(sim, 9, false)
	var before := _trees_in(sim, cells)
	sim.submit(OrderTreesCommand.new(Forestry.Kind.PLANT, cells, Forestry.Sort.CONIFER))
	sim.step()
	var places := sim.forestry.plant.duplicate()
	check(places.size() >= 10 and places.size() < cells.size() / 2, "a wood with room between the trees (%d on %d m²)" % [places.size(), cells.size()])
	for i: int in 3 * DAY:
		sim.step()
		if sim.forestry.plant.is_empty():
			break
	check(sim.forestry.plant.is_empty() and sim.forestry.saplings.size() == places.size(), "all are planted (%d)" % sim.forestry.saplings.size())
	check(_trees_in(sim, cells) == before, "but they are no trees yet")
	var copy := _copy(sim)
	check(copy.forestry.to_dict() == sim.forestry.to_dict() and copy.region.added_trees == sim.region.added_trees, "saplings are saved")
	for one: Simulation in [sim, copy] as Array[Simulation]:
		var grown := [0]
		one.events.trees_grown.connect(func(some: PackedInt32Array) -> void: grown[0] += some.size())
		for i: int in Forestry.GROWS * DAY + 20:
			one.step()
		var firs := 0
		for cell: int in places:
			firs += int(one.region.has_tree(cell) and one.region.kind_of(cell) == RegionMap.TREE_CONIFER)
		check(firs == places.size() and grown[0] == firs, "after some days a wood of conifers (%d)" % firs)
	var again := _copy(sim)
	check(_trees_in(again, cells) == _trees_in(sim, cells), "and it is saved")
	var n := sim.region.tree_cells.size()
	sim.region.forget_planted()
	check(sim.region.tree_cells.size() == n - _added(sim, places) and sim.region.tree_cells == _sim().region.tree_cells and sim.region.tree_kinds == _sim().region.tree_kinds, "the wild woods are what they were")
	# a planted tree can be felled like any other
	var last := places.keys()[0] as int
	again.submit(OrderTreesCommand.new(Forestry.Kind.FELL, PackedInt32Array([last]), Forestry.Sort.MIXED, true))
	for i: int in DAY * 2:
		again.step()
	check(not again.region.has_tree(last), "a planted tree can be felled again")


func _added(_of: Simulation, places: Dictionary[int, int]) -> int:
	var wild := _sim().region
	var n := 0
	for cell: int in places:
		n += int(not cell in wild.tree_cells)
	return n


func _plans() -> void:
	var sim := _sim()
	var woods := sim.forestry
	var cells := _square(sim, 9, true)
	woods.order(Forestry.Kind.FELL, cells)
	var n := woods.fell.size()
	var p := woods.plan(Forestry.Kind.FELL, cells)
	check(p.undo and p.dropped.size() == n, "the same again calls it off")
	woods.order(Forestry.Kind.FELL, cells)
	check(woods.fell.is_empty() and woods.cleared.is_empty(), "and the trees may stay")
	woods.order(Forestry.Kind.FELL, cells)
	woods.order(Forestry.Kind.PLANT, cells)
	check(woods.fell.is_empty(), "planting there also lets them stay")
	var meadow := _square(sim, 9, false)
	woods.order(Forestry.Kind.PLANT, meadow)
	n = woods.plant.size()
	check(woods.plan(Forestry.Kind.PLANT, meadow).undo, "planting can be called off as well (%d)" % n)
	woods.order(Forestry.Kind.PLANT, meadow)
	check(woods.plant.keys().all(func(cell: int) -> bool: return not cell in meadow), "nothing left of it")
	var one := PackedInt32Array([meadow[40]])
	check(woods.plan(Forestry.Kind.PLANT, one, Forestry.Sort.LEAFY, true).trees.size() == int(woods.fits(meadow[40]) == ""), "a single tree")
	for cell: int in sim.region.terrain.size():
		if sim.region.terrain[cell] == RegionMap.WATER:
			check(woods.plan(Forestry.Kind.PLANT, PackedInt32Array([cell]), Forestry.Sort.LEAFY, true).trees.is_empty(), "not in the water")
			break


## Woodcutters leave the park alone; felling it needs the player's word.
func _park() -> void:
	var sim := _sim()
	var size := sim.region.size
	var cells := _square(sim, 11, true)
	var at := Vector2i(cells[60] % size, cells[60] / size)
	for i: int in 400:
		var p := at + Vector2i(i % 20 - 14, i / 20 - 14)
		if sim.buildings.check(&"woodcutter", p, 0) == BuildingSystem.Problem.NONE:
			sim.buildings.place(&"woodcutter", p, 0)
			break
	var hut: Building = sim.buildings.buildings[sim.buildings.next_id() - 1]
	sim.scheduler.cancel(hut.finish_event)
	sim.buildings._on_finished({"data": {"id": hut.id}})
	for i: int in 60:
		sim.step()
	var chosen := hut.target
	var range_ := FieldPlan.rect_cells(Rect2i(at - Vector2i(30, 30), Vector2i(60, 60)).intersection(Rect2i(0, 0, size, size)), size)
	var trees := _trees_in(sim, range_)
	sim.submit(OrderTreesCommand.new(Forestry.Kind.PARK, range_))
	sim.step()
	check(chosen >= 0 and sim.park.cells.size() == trees, "a whole wood becomes a park (%d)" % trees)
	for i: int in DAY:
		sim.step()
	check(_trees_in(sim, range_) == trees and hut.target < 0, "the woodcutters leave it alone, also the tree they had chosen")
	check(sim.production.trees_in_radius(ProductionSystem.centre(hut), 20) == 0 and sim.production.trees_in_radius(ProductionSystem.centre(hut), 20, true) > 0, "and it does not count for them")
	check(_copy(sim).park.to_dict() == sim.park.to_dict(), "the park is saved")
	check(sim.forestry.plan(Forestry.Kind.PARK, range_).undo, "the same again gives it up")
	sim.forestry.order(Forestry.Kind.FELL, cells)
	check(sim.park.cells.size() == trees - sim.forestry.fell.size() and not sim.forestry.fell.is_empty(), "the player may still fell some of it")
	sim.forestry.order(Forestry.Kind.PARK, cells)
	check(sim.park.cells.size() == trees and sim.forestry.fell.is_empty(), "or save them again")
	sim.forestry.order(Forestry.Kind.PARK, range_)
	check(sim.park.cells.is_empty() and sim.park.benches.is_empty() and _trees_in(sim, range_) == trees, "given up, the trees still stand")


## People sit on the benches, never too many, and feel better for it.
func _park_life() -> void:
	var sim := _sim()
	var cells := _square(sim, 13, false)
	sim.forestry.order(Forestry.Kind.PLANT, cells)
	var places := sim.forestry.plant.keys()
	sim.forestry.order(Forestry.Kind.PARK, cells)
	check(sim.park.cells.size() >= places.size() and sim.park.benches.size() <= _trees_in(sim, cells) / ParkLife.TREES, "a park can be planned with its trees")
	for cell: int in places:
		sim.forestry._put_in(cell)
		sim.forestry._grown(cell)
	for i: int in 61:
		sim.step()
	var benches := sim.park.benches
	check(benches.size() >= 3 and benches.size() <= ParkLife.MOST_BENCHES, "benches stand there (%d for %d trees)" % [benches.size(), places.size()])
	check(benches.keys().all(func(seat: int) -> bool: return not sim.region.has_tree(seat) and sim.region.has_tree(benches[seat])), "each beside a tree")
	var most := 0
	var sat := 0
	var double := false
	var rested := false
	for i: int in 3 * DAY:
		sim.step()
		most = maxi(most, sim.park.visitors.size())
		var seats := {}
		for id: int in sim.park.visitors:
			var c := sim.population.citizens[id]
			var side := sim.park.seat_of(c)
			if side >= 0:
				sat += 1
				double = double or seats.has([c.cell, side])
				seats[[c.cell, side]] = true
				rested = rested or sim.tavern.rested(c)
	check(sat > 0 and not double, "people sit on them, each on a place of their own (%d ticks)" % sat)
	check(most <= ParkLife.CROWD and rested, "never too many (%d), and it does them good" % most)
	check(_copy(sim).park.to_dict() == sim.park.to_dict(), "visitors are saved")


## A house on the saplings: they are gone, and so are the marks.
func _built_over() -> void:
	var sim := _sim()
	var cells := _square(sim, 13, false)
	sim.forestry.order(Forestry.Kind.PLANT, cells)
	var some := sim.forestry.plant.keys().slice(0, 4)
	for cell: int in some:
		sim.forestry._put_in(cell)
	var o := Vector2i(cells[0] % sim.region.size, cells[0] / sim.region.size)
	var built := false
	for dz: int in 4:
		for dx: int in 4:
			if not built and sim.buildings.check(&"house_small", o + Vector2i(dx, dz), 0) == BuildingSystem.Problem.NONE:
				sim.buildings.place(&"house_small", o + Vector2i(dx, dz), 0)
				built = true
	for i: int in 10:
		sim.step()
	var under := 0
	for list: Dictionary in [sim.forestry.plant, sim.forestry.saplings]:
		for cell: int in list:
			under += int(sim.buildings.occupancy[cell] != 0)
	check(built and under == 0, "no saplings under a house")


## What one sees: every planted tree is drawn once it is grown.
func _drawn() -> void:
	var sim := _sim()
	var view := RegionView.new()
	root.add_child(view)
	view.build(sim.region, defs.terrains, false)
	sim.events.trees_grown.connect(view.rebuild_trees)
	sim.events.trees_removed.connect(view.rebuild_trees)
	var marks := ForestryView.new()
	root.add_child(marks)
	marks.setup(sim, null, view.ground_material, view.tree_material)
	var before := _shown(view)
	var cells := _square(sim, 9, false)
	sim.forestry.order(Forestry.Kind.PLANT, cells)
	marks._process(0.0)
	check(marks._marks.mesh != null, "stakes where trees shall stand")
	var places := sim.forestry.plant.keys()
	for cell: int in places:
		sim.forestry._put_in(cell)
	marks._process(0.0)
	check(marks._young[0].instance_count + marks._young[1].instance_count == places.size() and marks._marks.mesh == null, "then saplings")
	for cell: int in places:
		sim.forestry._grown(cell)
	marks._process(0.0)
	check(_shown(view) == before + places.size() and marks._young[0].instance_count + marks._young[1].instance_count == 0, "then trees (%d)" % places.size())
	view.free()
	marks.free()


func _touch(tool: ForestTool, at: Vector2, to := Vector2.INF) -> void:
	for down: bool in [true, false]:
		if not down and to != Vector2.INF:
			for i: int in 13:
				var move := InputEventScreenDrag.new()
				move.position = at.lerp(to, i / 12.0)
				tool._unhandled_input(move)
		var e := InputEventScreenTouch.new()
		e.position = at if down or to == Vector2.INF else to
		e.pressed = down
		tool._unhandled_input(e)


## With a finger: a stroke marks a wood, a tap one tree, a second tap confirms.
func _touched() -> void:
	var sim := _sim()
	var size := sim.region.size
	var cells := _square(sim, 9, true)
	var o := Vector2i(cells[0] % size, cells[0] / size)
	var runner := SimRunner.new()
	runner.simulation = sim
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.look_at_from_position(Vector3(o.x + 4, 60, o.y + 20), Vector3(o.x + 4, 0, o.y + 4))
	camera.make_current()
	var tool := ForestTool.new()
	tool.runner = runner
	tool.camera = camera
	root.add_child(tool)
	await wait_frames(2)
	var at := func(cell: int) -> Vector2:
		var x := cell % size
		var z := cell / size
		return camera.unproject_position(Vector3(x + 0.5, sim.region.height_m(x, z), z + 0.5))
	tool.start(ForestTool.FELL)
	var tree := -1
	for cell: int in cells:
		if sim.region.has_tree(cell):
			tree = cell
			break
	_touch(tool, at.call(tree))
	check(tool.order != null and tool.order.trees.keys() == [tree], "a tap picks one tree")
	_touch(tool, at.call(tree))
	sim.step()
	check(sim.forestry.fell.keys() == [tree] and tool.active() and tool.order == null, "a second tap marks it, and the tool stays in hand")
	_touch(tool, at.call(cells[0]), at.call(cells[-1]))
	check(tool.order != null and tool.order.trees.size() == _trees_in(sim, cells) - 1 and not tool.order.undo, "a stroke takes the rest (%d)" % (tool.order.trees.size() if tool.order else -1))
	tool.confirm()
	sim.step()
	_touch(tool, at.call(cells[0]), at.call(cells[-1]))
	check(tool.order != null and tool.order.undo, "the same stroke again would call it off")
	tool.start(ForestTool.PLANT)
	check(tool.order == null and not tool.fells(), "the other tool begins anew")
	tool.next_sort()
	check(tool.sort == Forestry.Sort.LEAFY, "sorts of trees go round")
	tool.start(ForestTool.PARK)
	_touch(tool, at.call(tree))
	check(tool.order != null and tool.order.trees.keys() == [tree], "a tap picks one tree for the park")
	_touch(tool, at.call(tree))
	sim.step()
	check(sim.park.has(tree) and not sim.forestry.fell.has(tree), "and it is safe from the axe")
	tool.free()
	camera.free()
	runner.free()


func _shown(view: RegionView) -> int:
	var n := 0
	for node: Node in view.find_children("*", "MultiMeshInstance3D", true, false):
		if node.has_meta("shade") and not node.get_meta("shade"):
			n += (node as MultiMeshInstance3D).multimesh.instance_count
	return n
