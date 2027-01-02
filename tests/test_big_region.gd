extends "res://tests/test_base.gd"
## Big regions: the land comes out the same however it is worked out, ways and charts of the sea are as they were found one
## cell after another, far chunks are drawn simply and near ones in full, and the loading screen leads into the game.

const SIZE := 512


func run() -> void:
	_same_land()
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = SIZE
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	_ways(sim)
	_animals(sim)
	await _drawing(sim)
	_sea(sim)
	await _loading()


## A place asked about alone and as a part of its row: the same height. And old lands stay what they were.
func _same_land() -> void:
	for version: int in [1, 2, 3]:
		var shape := RegionShape.make(77, 128, version)
		var alone := RegionShape.make(77, 128, version)
		var other := 0
		for z: int in range(0, 128, 3):
			shape.begin_row(z)
			for x: int in 128:
				if shape.height_in_row(x, z) != alone.height_m(x, z) or shape.sea != alone.sea or shape.on_crag != alone.on_crag:
					other += 1
		check(other == 0, "version %d: a row gives the same land as its places one by one (%d differ)" % [version, other])
	# worked out before the big regions came
	var h := 0
	for v: int in [1, 2, 3]:
		var m := RegionGenerator.generate(4242 + v, 128, v)
		# with the trees that are thinned out since then
		var kinds: Dictionary[int, int] = {}
		for i: int in m.tree_cells.size():
			kinds[m.tree_cells[i]] = m.tree_kinds[i]
		for i: int in m.thinned_cells.size():
			kinds[m.thinned_cells[i]] = m.thinned_kinds[i]
		var cells := PackedInt32Array(kinds.keys())
		cells.sort()
		var sorts := PackedByteArray()
		for c: int in cells:
			sorts.append(kinds[c])
		h = hash([h, m.heights, m.terrain, m.crags, cells, sorts])
	check(h == 477078393, "regions of older games are exactly what they were (%d)" % h)


func _ways(sim: Simulation) -> void:
	var paths := sim.paths
	var camp := sim.routine.camp()
	@warning_ignore("integer_division")
	var at := Vector2i(camp % SIZE, camp / SIZE)
	sim.roads.build(at + Vector2i(4, 4), at + Vector2i(30, 4), RoadSystem.Kind.DIRT)
	paths.levels[sim.region.index(at.x - 5, at.y)] = 2
	var quick := _grid(paths)
	paths._read_all()
	var whole := _grid(paths)
	paths._read(Rect2i(at - Vector2i(60, 60), Vector2i(120, 120)))
	check(whole == _grid(paths), "the ground read at once is the same as cell by cell")
	check(not quick.is_empty(), "and was read")
	var t := Time.get_ticks_usec()
	var goal := paths.nearest_free(at.x - 150, at.y - 60)
	var way := paths.route(camp, goal)
	print("a way of %d cells: %d us" % [way.size(), Time.get_ticks_usec() - t])
	check(way.size() > 150 and way[0] == camp and way[-1] == goal, "far places can be reached (%d)" % way.size())
	var back := paths.route(goal, camp)
	back.reverse()
	check(back == way, "and the way back is the same")
	var road := sim.roads.kinds.keys()
	check(road.size() > 5 and paths.cart_way(road[0], road[12]).size() >= 7, "carts find their roads (%d)" % road.size())


func _grid(paths: PathGrid) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for z: int in SIZE:
		for x: int in SIZE:
			var p := Vector2i(x, z)
			out.append(-1.0 if paths._grid.is_point_solid(p) else paths._grid.get_point_weight_scale(p))
	return out


func _animals(sim: Simulation) -> void:
	var n := sim.wildlife.animals.size()
	check(n > 60 and n < 160, "game in the woods, but not too much work (%d)" % n)


func _drawing(sim: Simulation) -> void:
	var view := RegionView.new()
	root.add_child(view)
	view.build(sim.region, defs.terrains, false)
	var rig := CameraRig.new()
	rig.target = Vector3(100, 0, 100)
	root.add_child(rig)
	rig.set_process(false)
	view.rig = rig
	view.settle()
	var full := sim.region.size * sim.region.size * 2
	check(view.triangles < full * 3, "far less than everything (%d k triangles)" % (view.triangles / 1000.0))
	var here := view._chunks[Vector2i(96, 96)]
	var there := view._chunks[Vector2i(480, 480)]
	check(here.shown == RegionChunk.NEAR and there.shown == RegionChunk.FAR, "near in full, far away simply")
	check(_missing(view) == 0, "nowhere a hole")
	# whatever stands there is always drawn in full
	view.keep_near_rect(Rect2i(485, 485, 6, 6))
	view.settle()
	check(there.shown == RegionChunk.NEAR and there.trees != null, "a settlement is drawn in full from far away")
	# the camera flies to the other end: the chunks follow by themselves
	rig.target = Vector3(400, 0, 100)
	var frames := 0
	while frames < 600:
		await process_frame
		frames += 1
		if view._job == null and view._scan < 0 and view._waiting.is_empty() and view._looked_at.x == 400.0:
			break
	check(view._chunks[Vector2i(384, 96)].shown == RegionChunk.NEAR and here.shown != RegionChunk.NEAR, "the land around the camera follows it (%d frames)" % frames)
	check(_missing(view) == 0, "and still no holes")
	# trees felled in all three kinds of chunks
	var far := Vector2i(0, 256)
	for chunk: RegionChunk in view.chunk_list():
		if chunk.shown == RegionChunk.FAR and chunk.planted[0].size() > 20:
			far = chunk.key
	for key: Vector2i in [Vector2i(384, 96), Vector2i(192, 96), far]:
		var chunk := view._chunks[key]
		var gone := sim.region.remove_trees_in(Rect2i(key, Vector2i(32, 32)))
		view.rebuild_trees(gone)
		var left := 0
		if chunk.trees:
			for node: MultiMeshInstance3D in chunk.trees.get_children():
				left += node.multimesh.instance_count
		check(not gone.is_empty() and left == 0 and not chunk.nodes[chunk.shown].is_empty(), "felled trees are gone (%s)" % ["near", "middle", "far"][chunk.shown])
	# digging while the chunk is being worked out
	rig.target = Vector3(60, 0, 420)
	view._process(0.0)
	var dug := Vector2i(70, 420) if not sim.region.is_water(70, 420) else Vector2i(40, 300)
	sim.region.set_height(dug.x, dug.y, sim.region.height(dug.x, dug.y) + 6)
	view.rebuild_area(Rect2i(dug, Vector2i.ONE))
	view.settle()
	var chunk := view._chunks[Vector2i(dug / 32 * 32)]
	var top := 0.0
	for v: Vector3 in ((chunk.nodes[RegionChunk.NEAR][0] as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.x >= dug.x and v.x <= dug.x + 1 and v.z >= dug.y and v.z <= dug.y + 1:
			top = maxf(top, v.y)
	check(is_equal_approx(top, sim.region.height_m(dug.x, dug.y)), "changed ground shows at once (%.2f m)" % top)
	view.free()
	rig.free()


## Chunks with nothing to be seen, or with two grounds at once.
func _missing(view: RegionView) -> int:
	var n := 0
	for chunk: RegionChunk in view.chunk_list():
		var seen := 0
		for nodes: Array in chunk.nodes:
			if not nodes.is_empty() and (nodes[0] as Node3D).visible:
				seen += 1
		if seen != 1:
			n += 1
	return n


## A quay changes the sea around it only; the whole worked out anew is the same.
func _sea(sim: Simulation) -> void:
	var shape := RegionShape.make(sim.world_seed, SIZE)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)))
	var view := RegionView.new()
	view.begin(sim.region, defs.terrains)
	view.show_sea(sim.roads.kinds)
	var before := view._sea.duplicate()
	var chart := sim.fleet.chart()
	var cells := PackedInt32Array()
	sim.events.roads_changed.connect(func(c: PackedInt32Array) -> void: cells.append_array(c))
	sim.roads.build(at + Vector2i(-3, -2), at + Vector2i(3, 12), RoadSystem.Kind.QUAY_HIGH)
	check(not cells.is_empty(), "a quay stands")
	view.show_sea(sim.roads.kinds, cells)
	var part := view._sea.duplicate()
	view.show_sea(sim.roads.kinds)
	check(part == view._sea and part != before, "foam around a new quay, as if the whole sea was worked out again")
	check(sim.fleet.chart() != chart, "ships know about the quay")
	chart = sim.fleet.chart()
	sim.roads.build(at + Vector2i(-20, -30), at + Vector2i(-10, -30), RoadSystem.Kind.DIRT)
	check(sim.fleet.chart() == chart, "and a road on land is nothing to them")
	view.free()


func _loading() -> void:
	var launch: GDScript = load("res://src/game/game_launch.gd")
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 5
	setup.region_size = SIZE
	launch.set("setup", setup)
	launch.set("at_once", false)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await wait_frames(3)
	launch.call("enter", self)
	await wait_frames(1)
	check(current_scene.find_children("*", "LoadingScreen", true, false).size() == 1, "the loading screen comes at once")
	var start := Time.get_ticks_msec()
	var last := -1.0
	var back := false
	while (current_scene == null or not current_scene.get("loaded")) and Time.get_ticks_msec() - start < 40000:
		await process_frame
		if current_scene and current_scene.get("runner"):
			back = back or LoadProgress.done < last
			last = LoadProgress.done
	print("loaded in %d ms" % (Time.get_ticks_msec() - start))
	launch.set("at_once", true)
	var game: Node = current_scene
	check(game != null and game.loaded and not back and LoadProgress.done == 1.0, "the bar only goes forward, to the end")
	await wait_frames(3)
	check(game.find_children("*", "LoadingScreen", true, false).is_empty(), "then the game is there")
	check(game.rig.farthest > CameraRig.MAX_DISTANCE and game.region_view.rig == game.rig, "one can rise higher over a big land")
	game.rig.zoom(100.0)
	check(is_equal_approx(game.rig.distance, game.rig.highest), "and then onto the map, as far as %d m" % game.rig.highest)
	var tick: int = game.runner.simulation.tick
	game.runner.clock.set_speed_index(3)
	await wait_frames(120)
	check(game.runner.simulation.tick > tick, "time goes on")
	# left in the middle of loading: nothing breaks
	launch.set("at_once", false)
	launch.set("setup", setup)
	change_scene_to_file("res://scenes/game.tscn")
	await wait_frames(8)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await wait_frames(4)
	launch.set("at_once", true)
	check(current_scene.name != "Game", "leaving while it loads works")
