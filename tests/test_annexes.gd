extends "res://tests/test_base.gd"
## The wing, the tower and the oven house: on the building's own cells in every direction, never at buildings of older
## saves; and the cats of the harbour with their purring.


func run() -> void:
	for id: StringName in [&"house_medium", &"house_large", &"bakery", &"storehouse", &"sawmill", &"woodcutter", &"fisher_hut"]:
		_shape(id)
		_model(id)
		_older(id)
		_extend(id)
	_stock()
	_mirror()
	_not_everywhere()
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
		var ok := true
		for i: int in 100 * AnnexModels.plots(def).size():
			@warning_ignore("integer_division")
			var r := AnnexModels.plots(def)[i / 100]
			@warning_ignore("integer_division")
			var p := Vector2(r.position.x + r.size.x * (i % 10 + 0.5) / 10.0, r.position.y + r.size.y * (i / 10 % 10 + 0.5) / 10.0)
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


## Something added to a house of an older save: on both sides, in every direction.
func _extend(id: StringName) -> void:
	var def: BuildingDef = defs.building(id)
	for turn: int in 4:
		for flip: bool in [false, true]:
			var what := "%s, turn %d, flip %s" % [id, turn, flip]
			var sim := _sim()
			sim.setup.free_building = false
			var b := _old_one(sim, def, turn, flip)
			var good: StringName = def.annex_cost.keys()[0]
			sim.stockpile.take_all({good: sim.stockpile.amount(good)} as Dictionary[StringName, int])
			check(sim.buildings.extend_problem(b.id, flip) == BuildingSystem.Problem.COST, what + ": it costs something")
			for g: StringName in def.annex_cost:
				sim.stockpile.add(g, def.annex_cost[g] - sim.stockpile.amount(g))
			var old := sim.buildings.cells_of(b)
			var middle := b.middle()
			var door := b.door()
			ExtendBuildingCommand.new(b.id, flip).apply(sim)
			check(b.adding and b.done and b.flip == (flip and def.flips()) and sim.stockpile.amount(good) == 0, what + ": the work starts, the building is still in use")
			check(b.middle() == middle and b.door() == door and b.rotation == turn, what + ": it did not move, nor did its door")
			var same := true
			for cell: int in old:
				same = same and b.shape.has(cell)
			for cell: int in b.shape:
				same = same and sim.buildings.occupancy[cell] == b.id
			var gone := 0
			for gap: Rect2i in def.gaps:
				gone += gap.get_area()
			check(same and b.shape.size() == def.footprint.x * def.footprint.y - gone, what + ": the old cells and those of the annex")
			var on := true
			for i: int in 100 * AnnexModels.plots(def).size():
				@warning_ignore("integer_division")
				var r := AnnexModels.plots(def)[i / 100]
				@warning_ignore("integer_division")
				var p := Vector3(r.position.x + r.size.x * (i % 10 + 0.5) / 10.0, 0, r.position.y + r.size.y * (i / 10 % 10 + 0.5) / 10.0)
				var at := BuildingModels.place(b) * BuildingModels.at(b, p)
				on = on and sim.buildings.at(Vector2i(floori(at.x), floori(at.z))) == b.id
			check(on, what + ": drawn where it stands")
			check(not AnnexModels.has(def, b), what + ": not there yet")
			# saved in the middle of the work
			while sim.tick < b.started_tick + 60:
				sim.step()
			var copy := sim
			if turn == 0:
				copy = _sim()
				copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
			b = copy.buildings.buildings[b.id]
			while copy.tick <= b.finish_tick:
				copy.step()
			check(not b.adding and AnnexModels.has(def, b) and not copy.buildings.can_extend(b), what + ": finished, and only once")
			copy.buildings.demolish(b.id)
			check(copy.buildings.occupancy.count(b.id) == 0, what + ": nothing is left of it")


## A building as an older save has it: its old size, no shape. Room for the annex is left on the side of flip.
func _old_one(sim: Simulation, def: BuildingDef, turn: int, flip: bool) -> Building:
	for i: int in 3600:
		@warning_ignore("integer_division")
		var at := Vector2i(20 + i % 60, 40 + i / 60)
		if sim.buildings.check(def.id, at, turn, flip) not in [BuildingSystem.Problem.NONE, BuildingSystem.Problem.COST]:
			continue
		var b := Building.new()
		b.id = sim.buildings.next_id()
		b.def_id = def.id
		b.origin = at
		b.rotation = turn
		b.flip = flip
		b.size = BuildingSystem.rotated_size(def, turn)
		BuildingSystem.outline(b, def, sim.region.size)
		var heights := BuildingSystem.heights_of(sim.region, b.shape)
		b.base_height = BuildingSystem.level(def, heights)
		b.ground_low = heights.x
		b.origin = b.body.position
		b.size = b.body.size
		b.body = Rect2i()
		b.shape.clear()
		b.gate = Vector2i(-1, -1)
		b.flip = false
		b.done = true
		sim.buildings._next_id += 1
		sim.buildings.buildings[b.id] = b
		sim.buildings._fill(b, b.id)
		return b
	return null


## What lies in the sheds of the storehouse: nothing out of nothing, more for more, and all of it under the roofs.
func _stock() -> void:
	var stock: Dictionary[StringName, int] = {}
	check(StoreWings.goods(stock).is_empty(), "empty sheds without goods")
	for file: String in DirAccess.get_files_at("res://data/goods"):
		var good := StringName(file.get_basename())
		var few: Dictionary[StringName, int] = {good: 1}
		var many: Dictionary[StringName, int] = {good: 5000}
		check(StoreWings.goods(few).size() == 1 and StoreWings.goods(many).size() >= 1, "%s has its place" % good)
		stock[good] = 5000
	var boxes: Array[AABB] = []
	var ok := true
	var apart := true
	for thing: Array in StoreWings.goods(stock):
		var box := (thing[1] as Transform3D) * CitizenMeshes.load_of(thing[0]).get_aabb()
		var x0 := minf(absf(box.position.x), absf(box.end.x))
		var x1 := maxf(absf(box.position.x), absf(box.end.x))
		if thing[0] == &"cannon_gun":
			check(x1 < StoreWings.X0 + 0.1 and x0 > 0.9 and box.position.z > 4.2 and box.end.z < StoreWings.Z1 and boxes.all(func(b: AABB) -> bool: return not b.intersects(box)), "a gun stands in the yard, beside the way (%s)" % box)
			boxes.append(box)
			continue
		if thing[0] == &"horse":
			# not in a shed, but in the yard between them
			check(x1 < StoreWings.X0 + 0.1 and box.position.z > 4.2 and box.end.z < StoreWings.Z1, "a horse stands in the yard (%s)" % box)
			boxes.append(box)
			continue
		if x0 < StoreWings.X0 or x1 > StoreWings.X1 - 0.08 or box.position.z < StoreWings.Z0 + 0.08 or box.end.z > StoreWings.Z1 or box.position.y < BuildingModels.FLOOR_Y or box.end.y > StoreWings.TOP + 0.05:
			ok = false
			print(thing[0], box)
		for other: AABB in boxes:
			var both := other.intersection(box)
			if both.size.x > 0.12 and both.size.y > 0.12 and both.size.z > 0.12:
				apart = false
				print("in each other: ", thing[0], box, other)
		boxes.append(box)
	check(ok, "all goods lie in the sheds")
	check(apart, "and not in each other")


## The mirror image of a building: its meshes, cells, door and the places inside.
func _mirror() -> void:
	check(not defs.building(&"house_small").flips() and defs.building(&"granary").flips() and defs.building(&"bakery").flips(), "only buildings with two sides are mirrored")
	for id: StringName in [&"house_medium", &"house_large", &"bakery", &"granary"]:
		var def: BuildingDef = defs.building(id)
		for turn: int in 4:
			var a := Building.new()
			a.id = 3
			a.done = true
			a.rotation = turn
			a.origin = Vector2i(40, 40)
			a.size = BuildingSystem.rotated_size(def, turn)
			var b := Building.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
			b.flip = true
			BuildingSystem.outline(a, def, 128)
			BuildingSystem.outline(b, def, 128)
			check(a.shape.size() == b.shape.size() and a.shape != b.shape, "%s %d: as large, another shape" % [id, turn])
			check(Building.from_dict(JSON.parse_string(JSON.stringify(b.to_dict()))).flip, "%s: saved as a mirror image" % id)
			var ok := true
			for cell: int in a.shape:
				@warning_ignore("integer_division")
				var p := Vector2i(cell % 128, cell / 128) - Vector2i(40, 40)
				var q := Vector2i(p.x, b.size.y - 1 - p.y) if turn % 2 else Vector2i(b.size.x - 1 - p.x, p.y)
				ok = ok and b.shape.has((q.y + 40) * 128 + q.x + 40)
			check(ok, "%s %d: left and right swapped" % [id, turn])
			var from := BuildingModels.finished(def, a, true).get_aabb()
			var to := BuildingModels.finished(def, b, true).get_aabb()
			check(absf(from.position.x + to.end.x) < 0.001 and absf(from.size.y - to.size.y) < 0.001 and from.position.z == to.position.z, "%s: so is the model" % id)
			var thing := BuildingModels.within(b, Transform3D(Basis(Vector3.UP, 0.7), Vector3(1.0, 0.5, 2.0)))
			check(thing.basis.determinant() > 0.9 and thing.origin.is_equal_approx(BuildingModels.place(b) * Vector3(-1.0, 0.5, 2.0)), "things inside are not turned inside out")
	# the outside of a mirrored mesh is still its outside
	var plain := BoxMesh.new()
	var box := ArrayMesh.new()
	box.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, plain.get_mesh_arrays())
	var turned_box := BuildingModels.mirrored(box, false).surface_get_arrays(0)
	var points: PackedVector3Array = turned_box[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = turned_box[Mesh.ARRAY_NORMAL]
	var order: PackedInt32Array = turned_box[Mesh.ARRAY_INDEX]
	var outside := true
	for i: int in range(0, order.size(), 3):
		var face := (points[order[i + 2]] - points[order[i]]).cross(points[order[i + 1]] - points[order[i]])
		outside = outside and face.dot(normals[order[i]]) > 0.0
	check(outside, "mirrored faces look outwards")


## Nothing is added over roads, neighbours or to what has it already.
func _not_everywhere() -> void:
	var sim := _sim()
	var def: BuildingDef = defs.building(&"house_medium")
	var b := _old_one(sim, def, 0, false)
	var side := b.origin + Vector2i(-2, 1)
	sim.buildings.occupancy[sim.region.index(side.x, side.y)] = 999
	check(sim.buildings.extend_problem(b.id, false) == BuildingSystem.Problem.OCCUPIED, "not through the neighbour")
	var before := b.to_dict()
	ExtendBuildingCommand.new(b.id, false).apply(sim)
	check(b.to_dict() == before, "and then nothing changes")
	check(sim.buildings.extend_problem(12345, false) == BuildingSystem.Problem.UNKNOWN, "nor to a house that is not there")


func _cats() -> void:
	var sim := _sim()
	check(PortCats.new(sim).now(0.0, 0.0).is_empty(), "no harbour, no cats of the harbour")
	var shape := RegionShape.of(sim.region)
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
