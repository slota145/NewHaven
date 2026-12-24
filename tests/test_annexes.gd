extends "res://tests/test_base.gd"
## The wing, the tower and the oven house: on the building's own cells in every direction, never at buildings of older
## saves; and the cats of the harbour with their purring.


func run() -> void:
	for id: StringName in [&"house_medium", &"house_large", &"bakery"]:
		_shape(id)
		_model(id)
		_older(id)
	_cats()
	HouseModels.clear()
	WorkshopModels._kept.clear()


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _shape(id: StringName) -> void:
	var def: BuildingDef = defs.building(id)
	var sim := _sim()
	for turn: int in 4:
		var spot := Vector2i(-1, -1)
		for i: int in 3600:
			@warning_ignore("integer_division")
			var at := Vector2i(20 + i % 60, 40 + i / 60)
			if sim.buildings.check(id, at, turn) == BuildingSystem.Problem.NONE:
				spot = at
				break
		var number := sim.buildings.place(id, spot, turn)
		var b: Building = sim.buildings.buildings.get(number)
		check(b != null, "%s, turn %d: there is room for it" % [id, turn])
		if b == null:
			continue
		var gone := 0
		for gap: Rect2i in def.gaps:
			gone += gap.get_area()
		check(b.shape.size() == def.footprint.x * def.footprint.y - gone, "%s, turn %d: as many cells as it covers" % [id, turn])
		var all := true
		for z: int in b.body.size.y:
			for x: int in b.body.size.x:
				all = all and sim.buildings.at(b.body.position + Vector2i(x, z)) == number
		check(all and b.rect().encloses(b.body), "%s, turn %d: the building itself is all there" % [id, turn])
		# 0 of the model is the middle of the body, and the annex stands on cells of its own
		var place := Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3(b.middle().x, 0, b.middle().y))
		var r := AnnexModels.plot(def)
		var ok := true
		for i: int in 100:
			@warning_ignore("integer_division")
			var p := Vector2(r.position.x + r.size.x * (i % 10 + 0.5) / 10.0, r.position.y + r.size.y * (i / 10 + 0.5) / 10.0)
			var at := place * Vector3(p.x, 0, p.y)
			ok = ok and sim.buildings.at(Vector2i(floori(at.x), floori(at.z))) == number
		check(ok, "%s, turn %d: the annex is drawn on the building's cells" % [id, turn])
		var front := place * Vector3(0, 0, def.plot().y * 0.5 + 0.5)
		check((Vector2(b.door()) + Vector2(0.5, 0.5)).distance_to(Vector2(front.x, front.z)) < 1.01, "%s, turn %d: the door is before the front" % [id, turn])
		var again := Building.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
		check(again.body == b.body and again.shape == b.shape and again.door() == b.door(), "%s, turn %d: saved as it is" % [id, turn])


func _model(id: StringName) -> void:
	var def: BuildingDef = defs.building(id)
	var b := Building.new()
	b.id = 3
	b.done = true
	b.size = def.footprint
	BuildingSystem.outline(b, def, 128)
	var near := BuildingModels.finished(def, b, true)
	var far := BuildingModels.finished(def, b, false)
	var low := -(Vector2(def.body.position) + Vector2(def.body.size) * 0.5)
	var plot := Rect2(low, def.footprint)
	var box := near.get_aabb()
	check(box.position.x > plot.position.x - 0.1 and box.end.x < plot.end.x + 0.1 and box.position.z > plot.position.y - 0.1 and box.end.z < plot.end.y + 0.35,
		"%s: within its plot %s, model %s" % [id, plot, box])
	check(_triangles(far) * 3 < _triangles(near) and _triangles(near) < 11500, "%s: simple from far away (%d, %d)" % [id, _triangles(near), _triangles(far)])
	# nothing hangs over the free nook lower than a person (the ground of the plot not counted)
	var over := 0
	for p: Vector3 in near.get_faces():
		for gap: Rect2i in def.gaps:
			if p.y > 0.4 and p.y < 1.9 and Rect2(low + Vector2(gap.position), gap.size).grow(-0.12).has_point(Vector2(p.x, p.z)):
				over += 1
	check(over == 0, "%s: the nook is free (%d corners in it)" % [id, over])


## Buildings of older saves have the old size and no shape: they look and stand as before.
func _older(id: StringName) -> void:
	var def: BuildingDef = defs.building(id)
	var old := Building.new()
	old.id = 3
	old.done = true
	old.size = def.body.size
	old.origin = Vector2i(10, 10)
	old = Building.from_dict(JSON.parse_string(JSON.stringify(old.to_dict())))
	check(not AnnexModels.has(def, old) and old.middle() == Vector2(10, 10) + Vector2(def.body.size) * 0.5, "%s of an older save stands where it stood" % id)
	var box := BuildingModels.finished(def, old, true).get_aabb()
	check(box.position.x > -def.body.size.x * 0.5 - 0.1 and box.end.x < def.body.size.x * 0.5 + 0.1, "%s of an older save got no annex" % id)


func _cats() -> void:
	var sim := _sim()
	check(PortCats.new(sim).now(0.0, 0.0).is_empty(), "no harbour, no cats of the harbour")
	var shape := RegionShape.new(sim.world_seed, sim.region.size, sim.region.version)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	sim.roads.build(at + Vector2i(-10, -1), at + Vector2i(9, 13), RoadSystem.Kind.QUAY_HIGH)
	sim.roads.build(at + Vector2i(-15, 3), at + Vector2i(-11, 11), RoadSystem.Kind.QUAY_LOW)
	sim.step()
	var cats := PortCats.new(sim)
	var most := 0
	var ok := true
	var seen: Dictionary[int, bool] = {}
	for i: int in 2000:
		var now := cats.now(i * 2.3, i * 0.3)
		most = maxi(most, now.size())
		for cat: Array in now:
			var p := (cat[2] as Transform3D).origin
			var cell := Vector2i(floori(p.x), floori(p.z))
			ok = ok and int(cat[0]) < 0 and sim.roads.has_deck(sim.region.index(cell.x, cell.y)) and not sim.harbour.layout.blocked.has(sim.region.index(cell.x, cell.y))
			ok = ok and absf(p.y - sim.roads.height_m(cell.x, cell.y)) < 0.01 and CitizenMeshes.load_of(cat[1]) != null
			seen[sim.region.index(cell.x, cell.y)] = true
	check(most >= 1 and most <= PortCats.MOST, "a few cats live in the harbour (%d)" % most)
	check(ok and seen.size() >= 5, "they walk on the decks, never on water or through things (%d cells)" % seen.size())
	# a gull comes near: one of the sitting cats turns towards it
	var turned_ := false
	for i: int in 60:
		var cat := cats.now(i * 40.0, i * 100.0)[0]
		if not String(cat[1]).begins_with("cat_sit"):
			continue
		var p := (cat[2] as Transform3D).origin
		var gull: Array[Vector3] = [p + Vector3(3, 2, -2)]
		for k: int in 60:
			cat = cats.now(i * 40.0, i * 100.0 + k * 0.05, gull)[0]
		turned_ = absf(angle_difference((cat[2] as Transform3D).basis.get_euler().y, atan2(3.0, -2.0))) < 0.05
		break
	check(turned_, "a cat looks at a gull")
	for i: int in 200:
		check(SpeechLines.cat(-1000000 - i % 3, i * 77).length() < 45 and SpeechLines.cat_name(-i) != "", "a cat has a name and something to say")


func _triangles(mesh: ArrayMesh) -> int:
	@warning_ignore("integer_division")
	return mesh.surface_get_array_index_len(0) / 3
