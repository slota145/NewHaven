extends "res://tests/test_base.gd"
## Dwelling houses: three sizes with three looks, a simple form for the distance, stages of construction, lamps and smoke.


func run() -> void:
	_models()
	await _village()
	HouseModels.clear()


func _models() -> void:
	for id: String in ["house_small", "house_medium", "house_large", "town_house"]:
		var def: BuildingDef = load("res://data/buildings/%s.tres" % id)
		var looks: Dictionary[int, Building] = {}
		var town := id == "town_house"
		var seen: Array[int] = [0, 0, 0]
		if town:
			seen = [0, 0, 0, 0, 0]
		for i: int in range(1, 91):
			var b := _house(i)
			var which := TownModels.look_of(b) if town else HouseModels.look_of(b)
			looks[which] = b
			seen[which] += 1
		check(looks.size() == seen.size() and seen.min() >= 45 / seen.size(), "%s: different looks, all common (%s)" % [id, seen])
		var ok := true
		var most := 0
		for look: int in looks:
			var near := HouseModels.finished(def, looks[look], true)
			var far := HouseModels.finished(def, looks[look], false)
			var n := _triangles(near)
			most = maxi(most, n)
			ok = ok and _triangles(far) * 3 < n
			var box := near.get_aabb()
			# neighbours may stand side by side: only a small roof over the door or a balcony reaches out, at the front
			ok = ok and box.position.x > -def.footprint.x * 0.5 - 0.1 and box.end.x < def.footprint.x * 0.5 + 0.1
			ok = ok and box.position.z > -def.footprint.y * 0.5 - 0.1 and box.end.z < def.footprint.y * 0.5 + 0.25
			ok = ok and absf(box.end.y - far.get_aabb().end.y) < 0.6 and box.end.y >= HouseModels.chimney_top(def).y - 0.2
			ok = ok and HouseModels.parts(def, looks[look])["walls"].size() == 4
		check(ok and most < 9000, "%s: on its plot, simple from far away (at most %d triangles)" % [id, most])
		check(HouseModels.finished(def, looks[0], true) == HouseModels.finished(def, looks[0], true), "%s: the same houses share a mesh" % id)
		var b := looks[0]
		b.done = false
		var heights: Array[float] = []
		for progress: float in [0.0, 0.2, 0.5, 0.7, 0.9]:
			heights.append(BuildingModels.build(def, b, progress).get_aabb().end.y)
		check(heights[0] < 1.2 and heights[1] < 1.0 and heights[2] > 4.0 and heights[4] > heights[0], "%s: built in stages %s" % [id, heights])
		for i: int in BuildingModels.bed_count(def):
			var bed := BuildingModels.bed(def, i)
			check(absf(bed.x) < def.footprint.x * 0.5 and HouseModels.bed_level(def) >= 0.0, "%s: bed %d is in the house" % [id, i])


func _village() -> void:
	var lit := 0
	var late := 0
	var day := 0
	for id: int in range(1, 101):
		lit += 1 if BuildingsView.home_lit(id, 19 * 60) else 0
		late += 1 if BuildingsView.home_lit(id, 2 * 60) else 0
		day += 1 if BuildingsView.home_lit(id, 12 * 60) else 0
	check(lit == 100 and late > 5 and late < 45 and day == 0, "lamps: evening %d, night %d, noon %d of 100" % [lit, late, day])
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	var houses: Array[Building] = []
	for id: StringName in [&"house_large", &"house_small"]:
		var spot := Vector2i(-1, -1)
		for i: int in 900:
			@warning_ignore("integer_division")
			var at := Vector2i(20 + i % 30, 60 + i / 30)
			if spot.x < 0 and sim.buildings.check(id, at, 1) == BuildingSystem.Problem.NONE:
				spot = at
		check(sim.buildings.next_id() == sim.buildings.place(id, spot, 1), "%s: the preview knows the id" % id)
		var b: Building = sim.buildings.buildings[sim.buildings.next_id() - 1]
		sim.scheduler.cancel(b.finish_event)
		sim.buildings._on_finished({"data": {"id": b.id}})
		houses.append(b)
	var holder := Node3D.new()
	root.add_child(holder)
	var dark := StandardMaterial3D.new()
	var view := BuildingsView.new()
	holder.add_child(view)
	view.lit_material = StandardMaterial3D.new()
	view.setup(sim, dark)
	var people := CitizensView.new()
	holder.add_child(people)
	people.setup(sim, null, null)
	people.buildings = view
	_until(sim, 12 * 60)
	view._update_life()
	check(view._nodes[houses[0].id].material_override == dark and view._far.size() == 2, "dark windows at noon, both forms ready")
	_until(sim, 19 * 60 + 30)
	view._update_life()
	check(view._nodes[houses[0].id].material_override == view.lit_material
		and view._far[houses[0].id].material_override == view.lit_material, "lit windows in the evening, from far too")
	check(view._smoking.has(houses[0].id) and view._smoke.instance_count == view._smoking.size() * BuildingsView.PUFFS, "smoke over the chimney")
	_until(sim, 3 * 60)
	view.open(houses[0].id)
	await wait_frames(2)
	var family: Household = sim.population.households[sim.population.dwellings_of(houses[0].id)[0].household_id]
	var up := true
	for id: int in family.members():
		var p := people._place_inside(sim.population.citizens[id], CitizensView.Indoors.BED)
		up = up and p.y > houses[0].base_height * RegionMap.HEIGHT_STEP + 2.5
	check(up and people.shown == family.size(), "in a large house the family sleeps upstairs (%d)" % family.size())
	sim.buildings.demolish(houses[0].id)
	await wait_frames(2)
	view._update_life()
	check(view._far.size() == 1 and not view._smoking.has(houses[0].id), "nothing is left of a demolished house")
	holder.queue_free()
	await wait_frames(2)


func _until(sim: Simulation, minute: int) -> void:
	sim.step()
	while sim.calendar.minute_of_day(sim.tick) != minute:
		sim.step()


func _house(id: int) -> Building:
	var b := Building.new()
	b.id = id
	b.origin.x = id
	b.done = true
	return b


func _triangles(mesh: ArrayMesh) -> int:
	@warning_ignore("integer_division")
	return mesh.surface_get_array_index_len(0) / 3
