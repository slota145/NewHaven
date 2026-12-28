extends "res://tests/test_base.gd"
## Milestone M2: the region generator (deterministic, all terrain kinds, river and sea), the region in
## the simulation, the meshes of the view (ground, water, trees) and the camera rig's limits.


## Checksum of the land of region 1234 as it was before version 2.
const OLD_LAND := 124972092
## The same for version 2 (before the big rocks).
const BAY_LAND := 90741440


func run() -> void:
	_generator()
	_sea()
	_quarry()
	_simulation()
	_view()
	_camera()


func _generator() -> void:
	var t0 := Time.get_ticks_msec()
	var a := RegionGenerator.generate(1234, 128)
	print("generating 128 x 128: %d ms" % (Time.get_ticks_msec() - t0))
	var b := RegionGenerator.generate(1234, 128)
	var c := RegionGenerator.generate(4321, 128)
	check(a.heights == b.heights and a.terrain == b.terrain and a.tree_cells == b.tree_cells, "same seed, same region")
	check(a.heights != c.heights, "another seed, another region")
	check(a.size == 128 and a.heights.size() == 128 * 128 and a.terrain.size() == 128 * 128, "128 x 128 cells")

	for id: StringName in RegionMap.TERRAIN_IDS:
		check(defs.terrain(id) != null, "terrain %s is defined in data/terrain" % id)

	var totals := PackedInt32Array()
	totals.resize(RegionMap.TERRAIN_IDS.size())
	var rivers := 0
	var seas := 0
	var trees_ok := true
	for s: int in [1, 2, 3, 4, 5]:
		var map := RegionGenerator.generate(s, 128)
		var counts := map.terrain_counts()
		for k: int in counts.size():
			totals[k] += counts[k]
		var top_water := false
		for x: int in map.size:
			top_water = top_water or map.is_water(x, 0)
		rivers += 1 if top_water == CoastSites.has_river(s, map.site) else 0
		var bottom := 0
		for x: int in map.size:
			bottom += 1 if map.is_water(x, map.size - 1) else 0
		seas += 1 if bottom > map.size * 0.9 else 0
		for cell: int in map.tree_cells:
			var kind: int = map.terrain[cell]
			trees_ok = trees_ok and kind in [RegionMap.MEADOW, RegionMap.FOREST, RegionMap.MARSH]
	for k: int in totals.size():
		check(totals[k] > 0, "terrain %s appears in 5 regions (%d cells)" % [RegionMap.TERRAIN_IDS[k], totals[k]])
	check(rivers == 5, "a river from the north edge where there should be one (%d/5)" % rivers)
	check(seas == 5, "every region has the sea along the south edge (%d/5)" % seas)
	check(trees_ok, "trees grow only on meadows, in forests and marshes")
	check(a.tree_cells.size() > 300, "a forested region has many trees (%d)" % a.tree_cells.size())


## A deep sea with a natural bay; regions of older games keep their land.
func _sea() -> void:
	var bays := 0
	var crags := 0
	for s: int in [1, 2, 3, 1234, 77]:
		for size: int in GameSetup.REGION_SIZES:
			var map := RegionGenerator.generate(s, size)
			var shape := RegionShape.make(s, size)
			var x := int(shape.bay_x)
			var shore := 0
			for z: int in range(size - 1, 0, -1):
				if not map.is_water(x, z):
					shore = z
					break
			bays += 1 if map.height_m(x, mini(shore + 10, size - 1)) <= map.water_level_m() - 4.0 else 0
			var stone := 0
			for t: int in map.terrain:
				stone += 1 if t == RegionMap.ROCK else 0
			crags += 1 if stone > 64 else 0
			if s == 1234:
				check(map.height_range(Rect2i(0, 0, size, size)).x * RegionMap.HEIGHT_STEP <= map.water_level_m() - 8.0,
					"%d m region: the sea is 8 m deep or more" % size)
	var all := 5 * GameSetup.REGION_SIZES.size()
	check(bays == all, "4 m of water within 10 m from the shore of every bay (%d/%d)" % [bays, all])
	check(crags == all, "rock to quarry in every region (%d/%d)" % [crags, all])
	check(_land(1) == OLD_LAND, "the land from before the harbours has not changed (%d)" % _land(1))
	check(_land(2) == BAY_LAND, "nor has the land from before the big rocks (%d)" % _land(2))


func _land(version: int) -> int:
	var old := RegionGenerator.generate(1234, 128, version)
	var hash_of := 0
	for i: int in old.heights.size():
		if old.terrain[i] != RegionMap.WATER:
			hash_of = (hash_of * 31 + old.heights[i] * 7 + old.terrain[i]) & 0x3fffffff
	return hash_of


## A quarry on flat rock, as in games from before the big rocks.
func _quarry() -> void:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	setup.starting_families = 6
	setup.starting_goods[&"bread"] = 5000
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	var before := sim.to_dict()
	before["region_version"] = 2
	sim.from_dict(before)
	var at := Vector2i(-1, -1)
	var refused := false
	for z: int in range(0, 118):
		for x: int in range(0, 118):
			var problem := sim.buildings.check(&"quarry", Vector2i(x, z), 0)
			refused = refused or problem == BuildingSystem.Problem.NO_ROCK
			if at.x < 0 and problem == BuildingSystem.Problem.NONE:
				at = Vector2i(x, z)
	check(at.x >= 0 and refused, "a quarry stands on rock and only there")
	check(sim.buildings.check(&"house_small", at, 0) == BuildingSystem.Problem.TERRAIN, "a house does not")
	var id := sim.buildings.place(&"quarry", at, 0)
	for i: int in 3 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
	var b: Building = sim.buildings.buildings[id]
	check(b.workers == 3 and sim.stockpile.amount(&"stone") >= 20, "stone comes to the store (%d in 3 days)" % sim.stockpile.amount(&"stone"))
	var old := sim.to_dict()
	check(int(old["region_version"]) == 2 and not sim.buildings.buildings[id].face, "the save knows the version of its region")
	var early := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	early.from_dict({"seed": 1234, "region_size": 128})
	check(early.region.version == 1 and early.region.terrain == RegionGenerator.generate(1234, 128, 1).terrain,
		"a save from before the harbours gets its old region")


func _simulation() -> void:
	var balance := BalanceConfig.new()
	var setup := GameSetup.new()
	setup.region_size = 64
	setup.world_seed = 77
	var sim := Simulation.new(balance, setup)
	check(sim.region != null and sim.region.size == 64 and sim.region.world_seed == 77, "the simulation owns its region")
	var setup2 := GameSetup.new()
	setup2.region_size = 64
	setup2.world_seed = 5
	var other := Simulation.new(balance, setup2)
	other.from_dict(sim.to_dict())
	check(other.world_seed == 77 and other.region.heights == sim.region.heights, "loading a game rebuilds its region from the seed")


func _view() -> void:
	var map := RegionGenerator.generate(1234, 64)
	var view := RegionView.new()
	root.add_child(view)
	view.build(map, defs.terrains, false)
	var ground := 0
	var water := 0
	var tree_instances := 0
	for child: Node in view.get_children() + view.get_node("Trees").find_children("*", "MultiMeshInstance3D", true, false):
		if child is MultiMeshInstance3D:
			if child.get_meta("shade"):  # only throws a shadow
				continue
			tree_instances += (child as MultiMeshInstance3D).multimesh.instance_count
		elif child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.material_override == view.water_material:
				water += 1
			else:
				ground += 1
	check(view.chunks == 4 and ground == 4, "64 m region: 4 chunks of ground (%d)" % ground)
	check(water > 0, "water meshes built (%d)" % water)
	check(tree_instances == map.tree_cells.size(), "every tree is drawn (%d of %d)" % [tree_instances, map.tree_cells.size()])
	var cut := map.remove_trees_in(Rect2i(0, 0, 32, 64))
	view.rebuild_trees(cut)
	var left := 0
	for child: Node in view.get_node("Trees").find_children("*", "MultiMeshInstance3D", true, false):
		left += (child as MultiMeshInstance3D).multimesh.instance_count if not child.get_meta("shade") else 0
	check(not cut.is_empty() and left == map.tree_cells.size() - cut.size(), "cleared trees are not drawn (%d left)" % left)
	var tris := view.triangles
	var meshes := view.get_child_count()
	map.set_height(40, 40, map.height(40, 40) + 8)
	view.rebuild_area(Rect2i(40, 40, 1, 1))
	check(view.get_child_count() == meshes and view.triangles > tris, "changed ground rebuilds its chunks (%d -> %d triangles)" % [tris, view.triangles])
	check(view.triangles > 0, "triangles counted (%d)" % view.triangles)
	var before := view.get_child_count()
	var t0 := Time.get_ticks_msec()
	view.build(map, defs.terrains)
	print("the region with its surroundings: %d ms" % (Time.get_ticks_msec() - t0))
	var widest := AABB()
	for child: Node in view.get_children():
		if child is MeshInstance3D and not child.is_queued_for_deletion():
			widest = widest.merge((child as MeshInstance3D).mesh.get_aabb())
	check(before > 0 and widest.size.x >= map.size + 2 * 256, "land and sea go on around the region (%d m)" % widest.size.x)
	view.free()

	var b := MeshBuilder.new()
	b.quad(Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1), Vector3.UP, Color.WHITE)
	var p0 := b.vertices[b.indices[0]]
	var p1 := b.vertices[b.indices[1]]
	var p2 := b.vertices[b.indices[2]]
	check((p1 - p0).cross(p2 - p0).dot(Vector3.UP) < 0.0, "quads are wound as Godot's front faces (clockwise)")


func _camera() -> void:
	var rig := CameraRig.new()
	root.add_child(rig)
	rig.bounds = Rect2(0, 0, 100, 100)
	rig.ground_height = func(_x: float, _z: float) -> float: return 3.0
	rig.target = Vector3(50, 0, 50)
	rig.snap()
	check(is_equal_approx(rig.target.y, 3.0), "the camera target sits on the ground")
	rig.zoom(0.0001)
	check(is_equal_approx(rig.distance, CameraRig.MIN_DISTANCE), "zoom in stops at the minimum")
	rig.zoom(10000.0)
	check(is_equal_approx(rig.distance, CameraRig.MAX_DISTANCE), "zoom out stops at the maximum")
	rig.pan(Vector2(-100000, 100000), 720.0)
	check(rig.bounds.grow(0.01).has_point(Vector2(rig.target.x, rig.target.z)), "panning stays inside the region")
	rig.rotate_by(TAU * 3.25)
	check(absf(rig.yaw) <= PI + 0.001, "rotation wraps around")
	rig.face_north()
	check(is_equal_approx(rig.yaw, 0.0), "face north")
	check(rig.pitch_for(CameraRig.MIN_DISTANCE) < rig.pitch_for(CameraRig.MAX_DISTANCE), "closer means a lower angle")
	rig.free()
