extends "res://tests/test_base.gd"
## Big rocks standing out of the land (region version 3) and the quarries cut into them.


func run() -> void:
	_rocks()
	_work()
	_tool()
	_models()
	await _crane()


## Every new region has a rock a short walk from the camp, with room for several quarries.
func _rocks() -> void:
	var def: BuildingDef = defs.building(&"quarry")
	var all := 0
	var near := 0
	var roomy := 0
	var high := 0
	var least := 99
	for size: int in GameSetup.REGION_SIZES:
		for s: int in [1, 2, 3, 1234, 77, 9001] if size == 128 else [5, 1234]:
			var map := RegionGenerator.generate(s, size)
			var shape := RegionShape.new(s, size)
			all += 1
			if shape.rocks.is_empty():
				continue
			var rock: RegionShape.Rock = shape.rocks[0]
			near += 1 if rock.at.distance_to(Vector2(size * 0.5, size * 0.55)) < 60.0 else 0
			high += 1 if map.height_m(int(rock.at.x), int(rock.at.y)) > rock.ground + 5.0 else 0
			var taken: Array[Rect2i] = []
			for turn: int in 4:
				for z: int in range(int(rock.at.y - rock.radius) - 9, int(rock.at.y + rock.radius) + 3):
					for x: int in range(int(rock.at.x - rock.radius) - 9, int(rock.at.x + rock.radius) + 3):
						var rect := Rect2i(Vector2i(x, z), def.footprint)
						var free := true
						for other: Rect2i in taken:
							free = free and not other.intersects(rect)
						if free and RockFace.fits(map, rect, turn):
							taken.append(rect)
			least = mini(least, taken.size())
			roomy += 1 if taken.size() >= 3 else 0
	check(near == all, "a big rock near the camp in every new region (%d/%d)" % [near, all])
	check(high == all, "it stands over 5 m high (%d/%d)" % [high, all])
	check(roomy == all, "with room for three quarries or more (%d/%d, the least %d)" % [roomy, all, least])


func _new_sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	setup.starting_families = 8
	setup.starting_goods[&"bread"] = 5000
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _work() -> void:
	var def: BuildingDef = defs.building(&"quarry")
	var sim := _new_sim()
	var map := sim.region
	var rock := Vector2i(RegionShape.new(1234, map.size).crag)
	var camp := sim.routine.camp()
	var sides := 0
	var bays := 0
	var walks: Array[int] = []
	for s: int in [1, 2, 3, 77, 1234, 9001]:
		var setup: GameSetup = defs.setup(&"normal")
		setup.world_seed = s
		var other := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
		var shape := RegionShape.new(s, other.region.size)
		var fire := other.routine.camp()
		@warning_ignore("integer_division")
		var at := Vector2(fire % other.region.size, fire / other.region.size)
		sides += 1 if (at.x > shape.river_x(at.y)) == (shape.crag.x > shape.river_x(shape.crag.y)) else 0
		bays += 1 if (at.x > shape.river_x(at.y)) == (shape.bay_x > shape.river_x(other.region.size * 0.8)) else 0
		walks.append(roundi(at.distance_to(shape.crag)))
	check(sides == 6 and walks.max() < 70, "the settlers camp on the rock's side of the river (%d/6, %s m from it)" % [sides, walks])
	check(bays >= 5, "and of the bay (%d/6)" % bays)
	check(not map.is_crag(camp) and not sim.paths.can_stand(rock.x, rock.y), "nobody camps on a rock or climbs it")
	check(sim.buildings.check(&"house_small", rock, 0) == BuildingSystem.Problem.TERRAIN, "no house on a rock")
	var away := 0
	for z: int in range(2, map.size - 10, 6):
		for x: int in range(2, map.size - 10, 6):
			if Vector2(x + 4, z + 4).distance_to(rock) > 30.0 and not RockFace._rock_near(map, Vector2i(x + 4, z + 4), 6):
				away += 1 if sim.buildings.check(&"quarry", Vector2i(x, z), 0) == BuildingSystem.Problem.NONE else 0
	check(sim.buildings.check(&"quarry", rock - Vector2i(4, 4), 0) == BuildingSystem.Problem.NO_FACE and away == 0,
		"a quarry stands neither on top of it nor away from it")
	var road := sim.roads.plan(rock - Vector2i(24, 0), rock + Vector2i(24, 0), RoadSystem.Kind.DIRT)
	var over := false
	for cell: int in road.cells:
		over = over or map.is_crag(cell)
	check(not road.blocked.is_empty() and not over, "a road stops at the rock")

	var ids: Array[int] = []
	for i: int in 3:
		var spot := RockFace.nearest(sim, def, rock, 34)
		if spot.z >= 0:
			ids.append(sim.buildings.place(&"quarry", Vector2i(spot.x, spot.y), spot.z))
	check(ids.size() == 3 and not 0 in ids, "three quarries at one rock")
	var flat := true
	var behind := true
	for id: int in ids:
		var b: Building = sim.buildings.buildings[id]
		for u: int in 8:
			for row: int in 8:
				var p := RockFace.cell_at(b.rect(), b.rotation, u, row)
				if row >= 2:
					flat = flat and map.height(p.x, p.y) == b.base_height + 1
				elif row == 0 and u == 4:
					behind = behind and map.height(p.x, p.y) > b.base_height + 5
		check(b.face and not sim.routine.door_cell(b) < 0, "it is cut into the rock")
	check(flat and behind, "a flat floor in front, ledges at the back")
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
	var hands := 0
	for id: int in ids:
		hands += sim.buildings.buildings[id].workers
	check(hands == 9 and sim.stockpile.amount(&"stone") >= 30, "stone comes from all of them (%d hands, %d stone)" % [hands, sim.stockpile.amount(&"stone")])

	var saved: Dictionary = bytes_to_var(var_to_bytes(sim.to_dict()))
	var loaded := _new_sim()
	loaded.from_dict(saved)
	check(int(saved["region_version"]) == RegionShape.LATEST and loaded.region.heights == map.heights
		and loaded.buildings.buildings[ids[0]].face, "a saved game keeps the cut rock")
	for i: int in 600:
		sim.step()
		loaded.step()
	check(var_to_bytes(sim.to_dict()) == var_to_bytes(loaded.to_dict()), "and goes on the same")

	var first: Building = sim.buildings.buildings[ids[0]]
	sim.buildings.demolish(first.id)
	check(sim.buildings.check(&"quarry", first.origin, first.rotation) == BuildingSystem.Problem.NONE, "a demolished quarry can be built again")
	var again: Building = sim.buildings.buildings[sim.buildings.place(&"quarry", first.origin, first.rotation)]
	check(again.base_height == first.base_height, "on the same floor")


## The building tool finds the place and turns the quarry by itself.
func _tool() -> void:
	var sim := _new_sim()
	var def: BuildingDef = defs.building(&"quarry")
	var shape := RegionShape.new(1234, sim.region.size)
	var rock: RegionShape.Rock = shape.rocks[0]
	var turns: Dictionary[int, bool] = {}
	var found := 0
	var slowest := 0
	for i: int in 8:
		var at := rock.at + Vector2.from_angle(TAU * i / 8.0) * (rock.radius + 5.0)
		var t := Time.get_ticks_usec()
		var spot := RockFace.nearest(sim, def, Vector2i(at), BuildTool.ROCK_REACH)
		slowest = maxi(slowest, Time.get_ticks_usec() - t)
		if spot.z >= 0:
			found += 1
			turns[spot.z] = true
	check(found >= 7 and turns.size() >= 3, "a place is found from every side (%d/8, %d directions)" % [found, turns.size()])
	print("finding a place: %.1f ms at most" % (slowest / 1000.0))
	check(RockFace.nearest(sim, def, Vector2i(rock.at + Vector2(0, rock.radius + 40.0)), BuildTool.ROCK_REACH).z < 0
		or shape.rocks.size() > 1, "none far from rocks")
	var sides := 0
	for turn: int in 4:
		var spot := RockFace.nearest(sim, def, Vector2i(rock.at), 34, turn)
		sides += 1 if spot.z == turn else 0
	check(sides >= 3, "it can be turned to another side of the rock (%d)" % sides)


func _models() -> void:
	var def: BuildingDef = defs.building(&"quarry")
	for face: bool in [true, false]:
		var b := Building.new()
		b.id = 1
		b.def_id = def.id
		b.size = def.footprint
		b.face = face
		b.base_height = 10
		b.ground_low = 10 if face else 6
		var sizes: Array[int] = []
		for progress: float in [0.0, 0.5, 0.9]:
			sizes.append(QuarryModels.site(def, b, progress).get_faces().size())
		check(sizes.min() > 0, "a site is seen at every stage")
		b.done = true
		var near := QuarryModels.finished(def, b, true)
		var far := QuarryModels.finished(def, b, false)
		check(far.get_faces().size() * 2 < near.get_faces().size(), "simple in the distance (%d and %d triangles)" % [far.get_faces().size() / 3.0, near.get_faces().size() / 3.0])
		var box := near.get_aabb()
		check(box.position.x > -4.2 and box.end.x < 4.2 and box.position.z > -4.2 and box.end.z < 4.2, "it stays on its plot")
		var alive := false
		for c: Color in near.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
			alive = alive or c.a > 0.01
		check(not alive, "stone and wood get snow but no autumn colours")


## The crane follows the work: it takes blocks from the ledge and puts them on the stack of waiting stone.
func _crane() -> void:
	var sim := _new_sim()
	var def: BuildingDef = defs.building(&"quarry")
	var view := BuildingsView.new()
	root.add_child(view)
	view.setup(sim, null)
	var spot := RockFace.nearest(sim, def, Vector2i(RegionShape.new(1234, sim.region.size).crag), 34)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"quarry", Vector2i(spot.x, spot.y), spot.z)]
	check(view._cranes.is_empty(), "no moving crane on a building site")
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	var crane: QuarryCrane = view._cranes.get(b.id)
	check(crane != null, "a finished quarry has one")
	var full := ProductionSystem.cycle_work(b, def)
	b.cycle_active = true
	b.status = ProductionSystem.Status.WORKING
	b.output[&"stone"] = 3
	var lowest := INF
	var highest := 0.0
	var far := 0.0
	var before := Vector3.ZERO
	var jump := 0.0
	for i: int in 600:
		b.work = full * i / 600
		crane.advance(0.05)
		var at := crane._load.position
		if i > 330:
			jump = maxf(jump, at.distance_to(before))
			if crane._shown > 0.64 and crane._shown < 0.84:
				lowest = minf(lowest, at.y)
		before = at
		highest = maxf(highest, at.y + QuarryCrane.SLING)
		far = maxf(far, QuarryCrane.polar(crane._trolley.position).y)
		if i == 280:
			check(absf(at.y - crane._ledge) < 0.05 and absf(at.z - QuarryCrane.PICK.y) < 0.05, "blocks lie on the ledge, cut free")
	check(lowest > 2.4 and highest < QuarryCrane.ARM_Y - 0.05, "the load swings over people's heads and under the arm (%.1f to %.1f m)" % [lowest, highest])
	check(far < QuarryCrane.REACH and jump < 0.2, "the hook stays on the arm and moves smoothly (%.2f m a step)" % jump)
	var landed := crane._load.position
	var place := (QuarryCrane.place_of(3) + QuarryCrane.place_of(4)) * 0.5
	check(absf(landed.x - place.x) < 0.2 and absf(landed.z - place.z) < 0.2 and landed.y - QuarryCrane.place_of(4).y < 0.15, "it lands on the stack")
	var seen := func() -> int: return crane._stack.filter(func(n: MeshInstance3D) -> bool: return n.visible).size()
	check(seen.call() == 3, "three blocks wait")
	b.output[&"stone"] = 5
	b.work = 0
	for i: int in 60:
		crane.advance(0.05)
	check(seen.call() == 5 and crane._shown < 0.1, "then there are five and the crane goes back for more")
	b.status = ProductionSystem.Status.OFF_HOURS
	var angle := crane._arm.rotation.y
	for i: int in 20:
		crane.advance(0.05)
	check(is_equal_approx(angle, crane._arm.rotation.y), "at night it stands still")
	b.output.clear()
	crane.advance(0.05)
	check(seen.call() == 0, "no stone waits, no stack")
	sim.buildings.demolish(b.id)
	await process_frame
	check(view._cranes.is_empty() and not is_instance_valid(crane), "it goes with the quarry")
	view.free()
