extends "res://tests/test_base.gd"
## What a land is known for (LandGifts): more of some goods, never less, exactly so much more in the long run.


func run() -> void:
	_table()
	_adding()
	_fields()
	_wood()
	_wild()


func _sim(land: StringName, size := 128) -> Simulation:
	var setup := defs.setup(&"normal").duplicate(true) as GameSetup
	setup.world_seed = 1234
	setup.region_size = size
	setup.land = land
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _table() -> void:
	var best: Dictionary[StringName, StringName] = {}
	for land: StringName in GameSetup.LANDS:
		check(LandGifts.GIVES.has(land) and LandGifts.KNOWN_FOR.has(land), "%s is known for something" % land)
		check(GiftRow.LANDS.has(land), "%s has a name" % land)
		for id: StringName in LandGifts.GIVES[land]:
			check(defs.buildings.has(id) and LandGifts.percent_in(land, id) > 0, "%s: a real trade, never less than usual (%s)" % [land, id])
			if LandGifts.percent_in(land, id) > LandGifts.percent_in(best.get(id, &"none"), id):
				best[id] = land
		for one: Array in LandGifts.KNOWN_FOR[land]:
			check(LandGifts.percent_in(land, one[1]) > 0 and (defs.buildings[one[1]] as BuildingDef).recipe_outputs.has(one[0]), "%s: the picture of %s tells the truth" % [land, one[0]])
	for land: StringName in GameSetup.LANDS:
		check(best.values().has(land), "%s is the best of all at something" % land)


func _adding() -> void:
	var sim := _sim(&"woods")
	check(sim.gifts.land == &"woods", "the land of the region")
	var b := Building.new()
	b.def_id = &"woodcutter"
	var all := 0
	for i: int in 20:
		all += sim.gifts.add(b, 1)
	check(all == 30, "20 logs and a half more are 30 (%d)" % all)
	sim.gifts.add(b, 1)
	check(Building.from_dict(b.to_dict().merged({"x": 0, "z": 0})).spare == 50, "half a log is not lost in a save")
	b.def_id = &"quarry"
	b.spare = 0
	check(sim.gifts.add(b, 2) == 2, "stone as everywhere")
	check(LandGifts.new(RegionGenerator.generate(7, 128, 3)).land == &"plain", "regions from before the coast are ordinary")


func _fields() -> void:
	for land: StringName in [&"plain", &"stony"] as Array[StringName]:
		var sim := _sim(land)
		var b := Building.new()
		b.def_id = &"field"
		for i: int in 240:
			b.cells.append(i)
		var def: BuildingDef = defs.buildings[&"field"]
		var usual: int = ProductionSystem.outputs(b, def)[&"grain"]
		var here: int = sim.gifts.harvest(b, def)[&"grain"]
		check(here == (roundi(usual * 1.25) if land == &"plain" else usual), "%s: %d of grain, usually %d" % [land, here, usual])


## The same hut in deep woods brings half as much again.
func _wood() -> void:
	var got: Array[float] = []
	for land: StringName in [&"woods", &"lakes"] as Array[StringName]:
		var sim := _sim(land)
		sim.setup.free_building = true
		var made := [0, 0]
		sim.events.trees_removed.connect(func(cells: PackedInt32Array) -> void: made[0] += cells.size())
		var hut := 0
		var h := Vector2i(sim.region.heart)
		for r: int in range(6, 40):
			for a: int in 24:
				var at := h + Vector2i(Vector2.from_angle(a * TAU / 24) * r)
				if hut == 0 and sim.buildings.check(&"woodcutter", at, 0) == BuildingSystem.Problem.NONE and sim.production.trees_in_radius(Vector2(at), 18) > 30:
					hut = sim.buildings.place(&"woodcutter", at, 0)
		var b: Building = sim.buildings.buildings.get(hut)
		check(b != null, "%s: a place for the hut" % land)
		if b == null:
			return
		for i: int in 1440 * 3:
			sim.step()
			made[1] += b.output.get(&"wood", 0)
			b.output.erase(&"wood")
		got.append(float(made[1]) / maxi(made[0], 1))
		check(made[0] >= 6, "%s: trees were cut (%d)" % [land, made[0]])
	check(got.size() == 2 and got[0] > got[1] * 1.3 and got[1] <= 1.0, "a tree gives %.2f in the woods, %.2f elsewhere" % got)


func _wild() -> void:
	var woods := _sim(&"woods", 256)
	var plain := _sim(&"plain", 256)
	check(woods.wildlife.herds.size() > plain.wildlife.herds.size(), "more game in the woods (%d, %d)" % [woods.wildlife.herds.size(), plain.wildlife.herds.size()])
	check(woods.forage.plants.size() > plain.forage.plants.size() * 1.2, "and more berries and mushrooms (%d, %d)" % [woods.forage.plants.size(), plain.forage.plants.size()])
