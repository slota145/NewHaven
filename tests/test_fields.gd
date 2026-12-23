extends "res://tests/test_base.gd"
## Drawn fields: their shape, what they go around, size-dependent cost, staff and harvest, ways through them, saves.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_strokes()
	_going_around()
	_by_size()
	_ways()
	_saves()
	await _view()
	await _drawing()


func _sim(free := false) -> Simulation:
	var setup := (defs.setup(&"sandbox" if free else &"normal") as GameSetup).duplicate(true) as GameSetup
	setup.world_seed = 1234
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


## The corner of a rectangle that can be ploughed whole.
func _land(sim: Simulation, size: Vector2i) -> Vector2i:
	for z: int in range(20, sim.region.size - 40, 2):
		for x: int in range(20, sim.region.size - 40, 2):
			var cells := FieldPlan.rect_cells(Rect2i(x, z, size.x, size.y), sim.region.size)
			if sim.buildings.plan_field(&"field", cells).cells.size() == cells.size():
				return Vector2i(x, z)
	return Vector2i(-1, -1)


func _finish(sim: Simulation, id: int) -> Building:
	var b: Building = sim.buildings.buildings[id]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	return b


func _strokes() -> void:
	var straight: Array[Vector2i] = [Vector2i(5, 5), Vector2i(9, 8), Vector2i(14, 12)]
	check(FieldTool.cells_in(straight, 64).size() == 80, "a straight stroke gives the rectangle between its ends")
	var ring: Array[Vector2i] = []
	for i: int in 24:
		ring.append(Vector2i((Vector2(30, 30) + Vector2.from_angle(i / 24.0 * TAU) * 10.0).round()))
	var round_ := FieldTool.cells_in(ring, 64)
	check(round_.size() > 280 and round_.size() < 360 and round_.has(30 * 64 + 30) and not round_.has(21 * 64 + 21),
		"going around gives what is inside (%d cells)" % round_.size())


func _going_around() -> void:
	var sim := _sim(true)
	var o := _land(sim, Vector2i(20, 16))
	check(o.x >= 0, "there is land for a field")
	var size := sim.region.size
	var house := sim.buildings.place(&"house_small", o + Vector2i(7, 5), 0)
	var foot := sim.buildings.buildings[house].rect()
	sim.roads.build(o, o + Vector2i(19, 0), RoadSystem.Kind.DIRT)
	var before := sim.region.heights.duplicate()
	var wanted := FieldPlan.rect_cells(Rect2i(o, Vector2i(20, 16)), size)
	var p := sim.buildings.plan_field(&"field", wanted)
	check(p.problem == BuildingSystem.Problem.NONE and p.cells.size() + p.skipped.size() == wanted.size(), "every wanted cell is ploughed or left out")
	var ok := true
	for cell: int in p.cells:
		ok = ok and not foot.grow(1).has_point(Vector2i(cell % size, cell / size)) and not sim.roads.has(cell)
	check(ok, "the field goes around the house and the road and leaves a way by the walls")
	var id := sim.buildings.place_field(&"field", wanted)
	var b: Building = sim.buildings.buildings[id]
	check(sim.region.heights == before, "the ground stays as it was")
	check(sim.buildings.at(foot.position) == house and sim.buildings.at(o + Vector2i(1, 2)) == id, "each cell knows whose it is")
	check(sim.roads.has(size * b.gate.y + b.gate.x) and sim.routine.door_cell(b) == size * b.gate.y + b.gate.x, "the gate is by the road")
	check(sim.buildings.plan_field(&"field", wanted).cells.is_empty(), "no field on another one")
	sim.buildings.demolish(id)
	check(sim.buildings.at(o + Vector2i(1, 2)) == 0 and sim.buildings.at(foot.position) == house
		and not sim.buildings.fields.has(1), "only the field is gone when it is removed")
	check(sim.buildings.plan_field(&"field", FieldPlan.rect_cells(Rect2i(o + Vector2i(0, 2), Vector2i(4, 4)), size)).problem
		== BuildingSystem.Problem.TOO_SMALL, "a tiny field is refused")
	check(sim.buildings.plan_field(&"field", FieldPlan.rect_cells(Rect2i(0, 0, size, size), size)).problem
		== BuildingSystem.Problem.TOO_BIG, "a giant one too")
	for cell: int in size * size:
		if sim.region.is_water(cell % size, cell / size) and sim.buildings._field_problem(sim.building_defs[&"field"], cell) != BuildingSystem.Problem.WATER:
			ok = false
	check(ok, "nothing is ploughed under water")


func _by_size() -> void:
	var sim := _sim()
	sim.population.add_settlers(12, 0)
	sim.logistics.instant = true
	sim.stockpile.add(&"wood", 100)
	var o := _land(sim, Vector2i(20, 12))
	var size := sim.region.size
	var wood := sim.stockpile.amount(&"wood")
	sim.submit(PlaceFieldCommand.new(&"field", FieldPlan.rect_cells(Rect2i(o, Vector2i(20, 12)), size)))
	sim.step()
	var id := sim.buildings.at(o)
	check(id > 0 and sim.stockpile.amount(&"wood") == wood - 12, "240 m² cost three times as much as 80 m²")
	var b := _finish(sim, id)
	var def: BuildingDef = sim.building_defs[&"field"]
	check(b.wanted_workers == 6 and ProductionSystem.outputs(b, def) == {&"grain": 72}, "and take 6 farmers for 72 grain")
	sim.submit(SetWorkersCommand.new(id, 99, 1))
	sim.step()
	check(b.wanted_workers == 6, "no more places than the field has")
	for i: int in 3 * DAY:
		sim.step()
	check(sim.stockpile.amount(&"grain") + b.output.get(&"grain", 0) >= 72 * 2, "the harvest comes about once a day (%d grain)" % sim.stockpile.amount(&"grain"))
	var little := Building.new()
	little.cells = FieldPlan.rect_cells(Rect2i(0, 0, 5, 4), size)
	check(ProductionSystem.staff(little, def) == 1 and ProductionSystem.outputs(little, def) == {&"grain": 6}, "the smallest field: one farmer, 6 grain")
	check(float(ProductionSystem.cycle_work(little, def)) / 6.0 == float(ProductionSystem.cycle_work(b, def)) / 72.0, "the same work for each grain")


func _ways() -> void:
	var sim := _sim(true)
	# with free ground around it
	var o := _land(sim, Vector2i(32, 22)) + Vector2i(4, 4)
	var size := sim.region.size
	# a ring of field around a free yard
	var wanted := PackedInt32Array()
	for cell: int in FieldPlan.rect_cells(Rect2i(o, Vector2i(24, 14)), size):
		if not Rect2i(o + Vector2i(9, 5), Vector2i(5, 4)).has_point(Vector2i(cell % size, cell / size)):
			wanted.append(cell)
	var id := sim.buildings.place_field(&"field", wanted)
	var yard := sim.region.index(o.x + 11, o.y + 7)
	check(id > 0 and not sim.paths.route(yard, sim.region.index(o.x + 11, o.y - 2)).is_empty(), "nobody is walled in by a field")
	var along := sim.paths.route(sim.region.index(o.x - 2, o.y + 1), sim.region.index(o.x + 25, o.y + 1))
	var through := 0
	for cell: int in along:
		through += sim.buildings.fields[cell]
	check(not along.is_empty() and through == 0, "but people go around it when they can")
	sim.paths.tread(PackedInt32Array([sim.region.index(o.x + 1, o.y + 1)]))
	check(not sim.paths.wear.has(sim.region.index(o.x + 1, o.y + 1)) and not sim.paths.can_stand(o.x + 1, o.y + 1), "no paths and no idlers in the grain")


func _saves() -> void:
	var a := _sim()
	a.population.add_settlers(6, 2)
	a.stockpile.add(&"wood", 40)
	var o := _land(a, Vector2i(14, 9))
	var id := a.buildings.place_field(&"field", FieldPlan.rect_cells(Rect2i(o, Vector2i(14, 9)), a.region.size).slice(4))
	_finish(a, id)
	for i: int in DAY + 300:
		a.step()
	var text := JSON.stringify(a.to_dict())
	var b := _sim()
	b.from_dict(JSON.parse_string(text) as Dictionary)
	check(b.buildings.buildings[id].cells == a.buildings.buildings[id].cells and b.buildings.buildings[id].gate == a.buildings.buildings[id].gate
		and b.buildings.fields == a.buildings.fields, "a loaded field has its shape and its gate")
	for i: int in DAY:
		a.step()
		b.step()
	check(JSON.parse_string(JSON.stringify(a.to_dict())) == JSON.parse_string(JSON.stringify(b.to_dict())), "and goes on the same")
	# a save from before drawn fields
	var old := JSON.parse_string(text) as Dictionary
	for e: Dictionary in (old["buildings"] as Dictionary)["buildings"]:
		e.erase("cells")
		e.erase("gate")
	var c := _sim()
	c.from_dict(old)
	var field := c.buildings.buildings[id]
	check(field.cells.size() == 14 * 9 and field.gate.x < 0 and c.buildings.at(o) == id, "a field from an old save is its rectangle")
	for i: int in DAY:
		c.step()
	check(field.done and c.buildings.buildings.has(id), "and it goes on working")


func _view() -> void:
	var sim := _sim(true)
	var o := _land(sim, Vector2i(8, 16))
	var id := sim.buildings.place_field(&"field", FieldPlan.rect_cells(Rect2i(o, Vector2i(8, 16)), sim.region.size))
	var view := BuildingsView.new()
	root.add_child(view)
	view.setup(sim, StandardMaterial3D.new())
	await wait_frames(2)
	var node := view._nodes[id] as FieldNode
	check(node != null and node._crops.is_empty(), "nothing grows while the field is being laid out")
	var b := _finish(sim, id)
	b.cycle_active = true
	b.work = roundi(ProductionSystem.cycle_work(b, sim.building_defs[&"field"]) * 0.925)
	await wait_frames(2)
	check(node._crops.size() >= 3 and absf(node.growth - 0.925) < 0.01, "the crop shows how far the work is (%.2f)" % node.growth)
	var ok := true
	node.share_out(3)
	for i: int in 200:
		var p := 0.625 + 0.17 * i / 200.0
		for rank: int in 3:
			var at := node.job(rank, p, 0).at
			var cell := Vector2i(floori(at.x), floori(at.z))
			ok = ok and sim.buildings.at(cell) == id and absf(at.y - sim.region.height_m(cell.x, cell.y)) < 0.35
			# what is under the feet is cut (or the first cell of the strip)
			var k := node.crop.find(sim.region.index(cell.x, cell.y))
			ok = ok and k >= 0 and (node._turn_of(k) == 0.0 or node._turn_of(k) <= (p - ProductionSystem.MOW_FROM) / (ProductionSystem.GATHER_FROM - ProductionSystem.MOW_FROM) + 0.02)
	check(ok, "the mowers stand in the field, at the edge of the standing grain")
	check(node.mesh.get_aabb().size.y > 0.5, "with soil and a fence around")
	sim.buildings.demolish(id)
	await wait_frames(2)
	check(not is_instance_valid(node) and not view.shows(id), "removed with the field")
	view.queue_free()


func _touch(tool: FieldTool, at: Vector2, down: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	e.index = finger
	tool._unhandled_input(e)


func _slide(tool: FieldTool, from: Vector2, to: Vector2) -> void:
	for i: int in 13:
		var e := InputEventScreenDrag.new()
		e.position = from.lerp(to, i / 12.0)
		tool._unhandled_input(e)


## The whole thing with fingers: draw, look around with two fingers, enlarge, tap to sow.
func _drawing() -> void:
	var sim := _sim(true)
	var o := _land(sim, Vector2i(24, 12))
	var runner := SimRunner.new()
	runner.simulation = sim
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.look_at_from_position(Vector3(o.x + 12, 60, o.y + 26), Vector3(o.x + 12, 0, o.y + 6))
	camera.make_current()
	var tool := FieldTool.new()
	tool.runner = runner
	tool.camera = camera
	root.add_child(tool)
	await wait_frames(2)
	var at := func(x: int, z: int) -> Vector2:
		return camera.unproject_position(Vector3(o.x + x + 0.5, sim.region.height_m(o.x + x, o.y + z), o.y + z + 0.5))
	check(not tool.claims_touch(Vector2.ZERO), "the tool is put away at first")
	tool.start(&"field")
	_touch(tool, at.call(1, 1), true)
	_slide(tool, at.call(1, 1), at.call(10, 9))
	_touch(tool, at.call(10, 9), false)
	check(tool.plan != null and tool.plan.cells.size() == 90, "one finger draws a rectangle (%d cells)" % (tool.plan.cells.size() if tool.plan else 0))
	_touch(tool, at.call(20, 9), true)
	_touch(tool, at.call(22, 9), true, 1)
	_touch(tool, at.call(20, 9), false)
	_touch(tool, at.call(22, 9), false, 1)
	check(tool.plan.cells.size() == 90, "two fingers leave it as it was")
	_touch(tool, at.call(5, 1), true)
	_slide(tool, at.call(5, 1), at.call(15, 4))
	_touch(tool, at.call(15, 4), false)
	check(tool.plan.cells.size() == 90 + 20, "a stroke from inside adds to it (%d cells)" % tool.plan.cells.size())
	_touch(tool, at.call(4, 4), true)
	_touch(tool, at.call(4, 4), false)
	sim.step()
	var id := sim.buildings.at(o + Vector2i(14, 3))
	check(id > 0 and sim.buildings.buildings[id].cells.size() == 110 and tool.active() and tool.plan == null, "a tap on it lays it out, and another can be drawn")
	tool.free()
	camera.free()
	runner.free()
