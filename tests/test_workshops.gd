extends "res://tests/test_base.gd"
## Workshops and stores: their looks, a simple form for the distance, stages of construction, room for the people
## working in them, and the windmill's sails.


func run() -> void:
	for id: StringName in WorkshopModels.IDS:
		_model(defs.building(id))
	for id: StringName in defs.buildings:
		var def: BuildingDef = defs.building(id)
		check(WorkshopModels.is_workshop(def) or HouseModels.is_house(def) or def.pit or def.slip or def.field or DockModels.has(def) or FishMarketModels.has(def) or KeepModels.has(def) or CastleHouseModels.has(def) or CourtyardModels.has(def) or ArmouryModels.has(def) or HarbourOfficeModels.has(def) or WatchHouseModels.has(def) or BatteryModels.has(def), "%s: has a model" % id)
	await _in_the_world()
	WorkshopModels.clear()
	HouseModels.clear()


func _model(def: BuildingDef) -> void:
	var by_look: Dictionary[int, Building] = {}
	var seen: Array[int] = [0, 0, 0]
	for i: int in range(1, 61):
		var b := Building.new()
		b.id = i
		b.done = true
		by_look[WorkshopModels.look_of(def, b)] = b
		seen[WorkshopModels.look_of(def, b)] += 1
	check(by_look.size() == WorkshopModels.looks(def), "%s: %d looks (%s)" % [def.id, by_look.size(), seen])
	var half := Vector2(def.footprint) * 0.5
	var ok := true
	var most := 0
	for which: int in by_look:
		var near := WorkshopModels.finished(def, by_look[which], true)
		var far := WorkshopModels.finished(def, by_look[which], false)
		most = maxi(most, _triangles(near))
		ok = ok and _triangles(far) * 3 < _triangles(near)
		var box := near.get_aabb()
		# neighbours may stand side by side; the storehouse's beam reaches out at the front
		ok = ok and box.position.x > -half.x - 0.1 and box.end.x < half.x + 0.1
		ok = ok and box.position.z > -half.y - 0.1 and box.end.z < half.y + 0.35
		ok = ok and absf(box.end.y - far.get_aabb().end.y) < 0.6
		if def.chimney and not BreweryModels.has(def) and not BathModels.has(def):  # the kettle stands in the yard, the dome is higher
			ok = ok and absf(box.end.y - WorkshopModels.chimney_top(def).y) < 0.6
		var parts := WorkshopModels.parts(def, by_look[which])
		ok = ok and (parts["walls"] as Array).size() == (0 if def.open_walls else 4)
		for wall: ArrayMesh in parts["walls"]:
			ok = ok and _triangles(wall) > 10
	# two wings and a tower, of which a settlement has one or two
	check(ok and most < (22500 if InnModels.has(def) else 21000 if BathModels.has(def) else 18000 if TavernModels.has(def) else 14000 if BreweryModels.has(def) or SpiceHouseModels.has(def) or DyeHouseModels.has(def) else 11000 if GranaryModels.has(def) or WineryModels.has(def) or OilMillModels.has(def) else 7500), "%s: on its plot, simple from far away (at most %d triangles)" % [def.id, most])
	var b := by_look[0]
	b.done = false
	var heights: Array[float] = []
	for progress: float in [0.0, 0.2, 0.5, 0.7, 0.9]:
		heights.append(snappedf(BuildingModels.build(def, b, progress).get_aabb().end.y, 0.1))
	# the linden tree of the inn was there before the house, and so were the boulders of the hot spring
	check((InnModels.has(def) or BathModels.has(def) or heights[0] < 1.4 and heights[1] < 2.6) and heights[2] > (2.2 if def.id == PowderMillModels.MILL else 4.0) and heights[4] > heights[1], "%s: built in stages %s" % [def.id, heights])
	b.done = true
	# nobody works inside a thing: around the chest of everyone at a station there is only air
	var faces := (WorkshopModels.parts(def, b)["base"] as ArrayMesh).get_faces()
	for i: int in def.work_spots.size():
		var spot := def.work_spots[i]
		var body := AABB(Vector3(spot.x - 0.16, 0.45, spot.y - 0.16), Vector3(0.32, 1.2, 0.32))
		if def.id == &"tailor" and i == 0:
			# sits on the table
			body.position.y = BuildingModels.FLOOR_Y + TailorWork.SEAT + 0.02
		var free := true
		for k: int in range(0, faces.size(), 3):
			free = free and not _touches(body, faces[k], faces[k + 1], faces[k + 2])
		check(free, "%s: there is room at station %d" % [def.id, i])


func _touches(body: AABB, a: Vector3, b: Vector3, c: Vector3) -> bool:
	var box := AABB(a, Vector3.ZERO).expand(b).expand(c)
	if not box.grow(0.001).intersects(body):
		return false
	return body.has_point(a) or body.has_point(b) or body.has_point(c) \
		or body.intersects_segment(a, b) != null or body.intersects_segment(b, c) != null or body.intersects_segment(c, a) != null


func _in_the_world() -> void:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	var holder := Node3D.new()
	root.add_child(holder)
	var view := BuildingsView.new()
	holder.add_child(view)
	view.setup(sim, StandardMaterial3D.new())
	view.lit_material = StandardMaterial3D.new()
	var mill := _place(sim, &"mill")
	var bakery := _place(sim, &"bakery")
	check(view._far.has(mill.id) and view._far.has(bakery.id) and view._sails.has(mill.id), "both forms and the sails are there")
	var before := view._sails[mill.id].transform.basis
	mill.status = ProductionSystem.Status.WORKING
	bakery.status = ProductionSystem.Status.WORKING
	view._process(0.3)
	check(not view._sails[mill.id].transform.basis.is_equal_approx(before), "the sails turn while the miller works")
	view._update_life()
	check(view._smoking.has(bakery.id) and not view._smoking.has(mill.id), "smoke over the oven only")
	view.open(mill.id)
	view._process(0.1)
	check(view.is_open(mill.id) and not view._sails[mill.id].visible, "no sails over the opened mill")
	# the sails go around in front of the gallery, over people's heads
	var at := WorkshopModels.sails_place()
	check(at.y - BuildingModels.SAIL_LENGTH > BuildingModels.FLOOR_Y + 1.9 and at.z - 0.1 > WorkshopModels.GALLERY_OUT, "the sails touch nothing")
	holder.queue_free()
	await wait_frames(2)


func _place(sim: Simulation, id: StringName) -> Building:
	for z: int in range(60, 110, 3):
		for x: int in range(20, 60, 3):
			if sim.buildings.check(id, Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(id, Vector2i(x, z), 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _triangles(mesh: ArrayMesh) -> int:
	@warning_ignore("integer_division")
	return mesh.surface_get_array_index_len(0) / 3
