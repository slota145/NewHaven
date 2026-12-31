extends "res://tests/test_base.gd"
## The figures of settlers: every piece of clothing exists, trades dress their workers, people differ, and the simple
## form is really simple.


func run() -> void:
	_chains()
	_pieces()
	_clothes()
	await _view()


func _pieces() -> void:
	var worst := 0
	var worst_far := 0
	var good := true
	check(PersonMeshes.OUTFITS.size() * 2 <= CitizensView.KIND and PersonMeshes.OVER + PersonMeshes.OUTFITS.size() <= CitizensView.KIND, "every outfit has a number of its own")
	for outfit: StringName in PersonMeshes.OUTFITS:
		for female: bool in [false, true]:
			var near := PersonMeshes.body(outfit, female)
			var far := PersonMeshes.whole(outfit, female)
			var size := near.get_aabb().size
			good = good and size.y > 1.6 and size.y < 2.0 and near.get_aabb().position.y > -0.01
			worst = maxi(worst, _triangles(near))
			worst_far = maxi(worst_far, _triangles(far))
	check(good, "all figures stand on the ground and are as tall as people")
	check(worst < 1300 and worst_far < 320, "few triangles: near %d, far %d" % [worst, worst_far])
	var all := true
	for style: StringName in CitizensView.hair_styles():
		all = all and _triangles(PersonMeshes.hair(style)) > 0
	for tool: StringName in PersonMeshes.TOOLS:
		all = all and _triangles(PersonMeshes.tool(tool)) > 0
	check(all, "every hairstyle and tool has a shape")
	check(PersonMeshes.body(&"bakery", true) == PersonMeshes.body(&"bakery", true), "built once")


func _triangles(mesh: ArrayMesh) -> int:
	@warning_ignore("integer_division")
	return mesh.surface_get_array_index_len(0) / 3


func _clothes() -> void:
	var trades: Array[StringName] = []
	for id: StringName in defs.buildings:
		if (defs.buildings[id] as BuildingDef).workers > 0:
			trades.append(id)
	var missing: Array[StringName] = []
	for id: StringName in trades:
		if id not in PersonMeshes.TRADES:
			missing.append(id)
	check(trades.size() >= 9 and missing.is_empty(), "every trade has its own clothes %s" % [missing])


func _view() -> void:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.population.add_settlers(20, 10)
	while sim.calendar.hour(sim.tick) != 10:
		sim.step()
	var view := CitizensView.new()
	root.add_child(view)
	view.setup(sim, null, null)
	var looks := {}
	var c: Citizen = null
	for one: Citizen in sim.population.citizens.values():
		looks[[view.outfit_of(one, CitizensView.Indoors.NO), CitizensView.hair_of(one, PersonMeshes.PLAIN), CitizensView.look_of(one, 0.0)]] = true
		if one.stage == Citizen.Stage.ADULT:
			c = one
	check(looks.size() > sim.population.citizens.size() * 0.9, "hardly two people look the same (%d of %d)" % [looks.size(), sim.population.citizens.size()])
	var b := Building.new()
	b.id = 900
	b.def_id = &"bakery"
	sim.buildings.buildings[900] = b
	var before := view._look(c, CitizensView.Indoors.NO).outfit
	c.workplace_id = 900
	check(before != &"bakery" and view._look(c, CitizensView.Indoors.NO).outfit == &"bakery", "a new baker changes clothes at once")
	check(view._look(c, CitizensView.Indoors.BED).outfit != &"bakery", "nobody sleeps in a baker's cap")
	c.workplace_id = 0
	c.stage = Citizen.Stage.ELDER
	check(view._look(c, CitizensView.Indoors.NO).outfit == PersonMeshes.ELDER and view._look(c, CitizensView.Indoors.NO).colours.b >= 128, "the old have their clothes, grey hair and a stoop")
	view._last_time = 0.0
	await wait_frames(2)
	check(view.shown > 0, "drawn")
	view.queue_free()


## Some graphics drivers forget the end of a very long chain of "else if": then people stand who should kneel.
func _chains() -> void:
	var now: Dictionary[int, int] = {}
	var longest := 0
	for line: String in FileAccess.get_file_as_string("res://assets/shaders/citizen.gdshader").split("\n"):
		var deep := line.length() - line.lstrip("\t").length()
		if line.strip_edges().begins_with("} else if"):
			now[deep] = now.get(deep, 0) + 1
			longest = maxi(longest, now[deep])
		elif line.strip_edges().begins_with("if ("):
			now[deep] = 0
	check(longest > 10 and longest < 50, "no chain of poses is too long (%d)" % longest)
