extends "res://tests/test_base.gd"
## The granary: a building that is not a rectangle, a store only for food, its keepers, what is seen of the stock, cats.

const GRANARY := &"granary"


func run() -> void:
	_shape()
	_saves()
	_stores()
	_keepers()
	_things()


func _sim() -> Simulation:
	var setup := (defs.setup(&"normal") as GameSetup).duplicate(true) as GameSetup
	setup.world_seed = 1234
	setup.free_building = true
	setup.starting_families = 8
	setup.starting_children = 0
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.stockpile.add(&"bread", 3000)
	return sim


func _build(sim: Simulation, id: StringName, rotation := 0) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(14, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if sim.buildings.check(id, at, rotation) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, rotation)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _shape() -> void:
	var def: BuildingDef = defs.buildings[GRANARY]
	for rotation: int in 4:
		var sim := _sim()
		var size := sim.region.size
		var b := _build(sim, GRANARY, rotation)
		check(b != null, "a granary stands, turned %d times" % rotation)
		if b == null:
			continue
		check(b.shape.size() == 80 and b.cells.is_empty(), "it covers 80 of 100 cells")
		var free := 0
		for cell: int in FieldPlan.rect_cells(b.rect(), size):
			if not b.shape.has(cell):
				free += 1
				@warning_ignore("integer_division")
				check(sim.buildings.at(Vector2i(cell % size, cell / size)) <= 0, "the corner belongs to nobody")
			else:
				@warning_ignore("integer_division")
				check(sim.buildings.at(Vector2i(cell % size, cell / size)) == b.id, "the rest belongs to the granary")
		check(free == 20, "20 cells stay free")
		# the door of the model is where people come to: the cell before it lies in the free corner
		var door := sim.routine.door_cell(b)
		@warning_ignore("integer_division")
		var local := Vector2(door % size + 0.5, door / size + 0.5) - Vector2(b.rect().position) - Vector2(b.rect().size) * 0.5
		var turned := local.rotated(b.rotation * PI * 0.5)
		check(absf(turned.x - GranaryModels.DOOR) < 1.1 and turned.y > 0.9 and turned.y < 3.1, "the way in is before the door (%s)" % turned)
		check(not b.shape.has(door), "and outside")
		# the corner can be used
		@warning_ignore("integer_division")
		check(sim.paths.can_stand(door % size, door / size), "one can stand there")
		check(sim.buildings.check(GRANARY, b.origin, rotation) == BuildingSystem.Problem.OCCUPIED, "not two at one place")
	check(BuildingSystem.cells_at(def, Vector2i(10, 10), 0, 128).size() == 80, "asked before building it is the same")


func _saves() -> void:
	var sim := _sim()
	var b := _build(sim, GRANARY, 1)
	var again := Building.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())) as Dictionary)
	check(again.shape == b.shape and again.gate == b.gate, "a save keeps the shape and the door")
	var plain := _build(sim, &"house_small")
	check(plain.shape.is_empty() and not plain.to_dict().has("shape"), "a plain building needs none")


func _stores() -> void:
	var sim := _sim()
	var b := _build(sim, GRANARY)
	var door := sim.routine.door_cell(b)
	check(sim.logistics.store_near(door, &"grain") == door, "grain goes to the granary")
	for good: StringName in defs.balance.foods:
		check(sim.logistics.store_near(door, good) == door, "so does %s" % good)
	check(sim.logistics.store_near(door, &"planks") == sim.routine.camp(), "planks do not")
	check(sim.logistics.camp_is_store(), "the camp still keeps the rest")
	var store := _build(sim, &"storehouse")
	check(not sim.logistics.camp_is_store() and sim.logistics.store_near(door, &"planks") == sim.routine.door_cell(store), "until there is a storehouse")
	check(sim.logistics.food_maker(defs.buildings[&"garden"]) and sim.logistics.food_maker(defs.buildings[&"mill"]) and not sim.logistics.food_maker(defs.buildings[&"sawmill"]), "who makes food")


func _keepers() -> void:
	var sim := _sim()
	var b := _build(sim, GRANARY)
	var mill := _build(sim, &"sawmill")
	var bakery := _build(sim, &"bakery")
	mill.paused = true
	bakery.paused = true
	mill.output = {&"planks": 60}
	bakery.output = {&"bread": 60}
	b.wanted_workers = 3
	var worked := 0
	var carried := 0
	var wrong := 0
	var out := 0
	for i: int in GameCalendar.MINUTES_PER_DAY * 2:
		sim.step()
		if i % 100 == 0:
			bakery.output[&"bread"] = maxi(bakery.output.get(&"bread", 0), 20)
		for c: Citizen in sim.workforce.workers_of(b.id):
			var h: Haul = sim.logistics.hauls.get(c.id)
			if h:
				carried += 1
				wrong += 0 if sim.logistics.is_food(h.good) else 1
			elif c.act == Citizen.Act.WORK:
				worked += 1
			var minute := sim.calendar.minute_of_day(sim.tick)
			out += 1 if c.act == Citizen.Act.WORK and (minute < 300 or minute > 1320) else 0
	check(carried > 50, "keepers carry (%d)" % carried)
	check(wrong == 0, "only food")
	check(worked > 50, "and look after the grain in between (%d)" % worked)
	check(out == 0, "not at night")


func _things() -> void:
	var b := Building.new()
	b.id = 5
	check(GranaryWork.in_yard(0).is_empty() and GranaryWork.in_yard(1).size() == 1 and GranaryWork.in_yard(40).size() == 2, "the boxes show the grain")
	check(GranaryWork.inside({}).is_empty(), "an empty granary is empty")
	var before := 0
	for n: int in [20, 60, 200, 330, 800]:
		var volume := 0.0
		for thing: Array in GranaryWork.inside({&"grain": n}) + GranaryWork.in_yard(n):
			volume += (thing[1] as Transform3D).basis.get_scale().y
		check(volume > before / 1000.0, "more grain, more to see (%d)" % n)
		before = roundi(volume * 1000.0)
	var all: Dictionary[StringName, int] = {}
	for good: StringName in defs.goods:
		all[good] = 5000
	for thing: Array in GranaryWork.inside(all) + GranaryWork.in_yard(5000):
		var mesh := CitizenMeshes.load_of(thing[0])
		var box := (thing[1] as Transform3D) * mesh.get_aabb()
		check(box.position.x > -4.75 and box.end.x < 4.75 and box.position.z > -4.75 and box.end.z < 4.95 and box.position.y > 0.1, "%s stays in the building" % thing[0])
	# nobody pets the air, and without grain nobody shovels
	for tick: int in range(0, 2000, 50):
		check(GranaryWork.job(b, 0, tick, 0) in [GranaryWork.Job.PET, GranaryWork.Job.COUNT], "no grain, no shovelling")
	for what: GranaryWork.Job in GranaryWork.Job.values():
		for i: int in 40:
			var pose := GranaryWork.pose(what, i * 0.37)
			check(pose >= 80.0 and pose < GranaryWork.SHOULDER, "a pose of its own")
			for thing: Array in GranaryWork.with_keeper(what, i * 0.37, 50):
				check(CitizenMeshes.load_of(thing[0]).get_faces().size() > 0 and (thing[1] as Transform3D).origin.y > 0.1, "%s has a shape" % thing[0])
	var asleep := 0
	for i: int in 3000:
		var seen := GranaryWork.cats(b, i * 1.7, i * 0.3, false, false, false)
		check(seen.size() == 2, "always two cats")
		for cat: Array in seen:
			asleep += 1 if String(cat[0]).begins_with("cat_sleep") else 0
			var at := (cat[1] as Transform3D).origin
			check(at.y > 0.2 and at.y < 5.2 and absf(at.x) < 5.0 and absf(at.z) < 5.0, "cats stay at home")
	check(asleep > 1500, "and sleep a lot (%d)" % asleep)
