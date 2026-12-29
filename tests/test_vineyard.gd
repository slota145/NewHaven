extends "res://tests/test_orchard.gd"
## Vineyards and the press house: only where the earth is good for grapes, more on a slope, picked in autumn, trodden into
## wine or dried; the pickers go around the rows.


func run() -> void:
	_earth()
	_slope()
	_harvest()
	_press()
	_rows()
	WorkshopModels.clear()


func _sim(families := 8, children := 0) -> Simulation:
	var sim := super._sim(families, children)
	sim.gifts.fertile = &"grapes"
	return sim


func _earth() -> void:
	var ok := true
	for world_seed: int in [1, 77, 1234]:
		for three: int in range(-4, 4):
			var seen: Dictionary[StringName, bool] = {}
			for i: int in 3:
				seen[LandGifts.fertile_at(world_seed, three * 3 + i)] = true
			ok = ok and seen.size() == 3
	check(ok, "of three neighbouring sites one has earth for grapes")
	var sim := _sim(2)
	var def: BuildingDef = sim.building_defs[&"vineyard"]
	check(sim.gifts.allows(def) and sim.gifts.allows(sim.building_defs[&"winery"]), "both can stand here")
	sim.gifts.fertile = &"olives"
	check(not sim.gifts.allows(def) and not sim.gifts.allows(sim.building_defs[&"winery"]), "and not where olives grow")
	check(sim.gifts.allows(sim.building_defs[&"hop_garden"]), "nothing else is bound to it")


## The most sloping of the places around the camp where a vineyard of 16 by 12 can lie.
func _steep(sim: Simulation, steep: bool) -> Building:
	var size := sim.region.size
	for z: int in range(20, size - 40, 4):
		for x: int in range(20, size - 40, 4):
			var plan := sim.buildings.plan_field(&"vineyard", FieldPlan.rect_cells(Rect2i(x, z, 16, 12), size))
			if plan.cells.size() < 180 or (sim.gifts.sunny(sim.building_defs[&"vineyard"], plan.cells) > 0) != steep:
				continue
			var id := sim.buildings.place_field(&"vineyard", plan.cells, &"")
			if id <= 0:
				continue
			var b: Building = sim.buildings.buildings[id]
			sim.scheduler.cancel(b.finish_event)
			sim.buildings._on_finished({"data": {"id": id}})
			return b
	return null


func _slope() -> void:
	var sim := _sim(2)
	var def: BuildingDef = sim.building_defs[&"vineyard"]
	var hill := _steep(sim, true)
	var flat := _steep(sim, false)
	check(hill != null and flat != null, "room on a slope and on even ground")
	if hill == null or flat == null:
		return
	var up := _all(sim, hill, def) / float(hill.cells.size())
	var even := _all(sim, flat, def) / float(flat.cells.size())
	check(absf(up / even - 1.2) < 0.02, "a fifth more on the slope (%.2f)" % (up / even))


func _harvest() -> void:
	var sim := _sim(6)
	_build(sim, &"storehouse")
	var b := _build(sim, &"vineyard")
	var def: BuildingDef = sim.building_defs[&"vineyard"]
	_until(sim, DAY * 2 + 600)
	check(sim.farming.stage(b, def) == Farming.Stage.GROW and b.sown_tick > 0, "planted in spring")
	check(sim.farming.ripe_of(b, def) == DAY * 12, "ripe when autumn begins (%d)" % (sim.farming.ripe_of(b, def) / DAY))
	_until(sim, DAY * 12 + 8 * 60)
	check(sim.farming.busy(b, def) and b.workers > 0, "the grapes are picked")
	var other := _copy(sim)
	for i: int in DAY:
		sim.step()
		other.step()
	check(_same(sim, other), "a game saved in the middle of it goes on the same")
	_until(sim, DAY * 16)
	var n := _all(sim, b, def)
	check(n > 0 and _have(sim, &"grapes") == n, "all grapes came in (%d)" % _have(sim, &"grapes"))
	check(b.harvested and sim.farming.ripe_of(b, def) == DAY * 36, "the next ones a year later")
	check(_news(sim, "first_grapes") == 1, "the first grapes are in the chronicle")


func _press() -> void:
	for good: StringName in [&"wine", &"raisins"]:
		var sim := _sim(6)
		_build(sim, &"storehouse")
		var b := _build(sim, &"winery")
		sim.stockpile.add(&"grapes", 60)
		if good == &"raisins":
			b.recipe = 1
		for i: int in DAY * 4:
			sim.step()
		check(_have(sim, good) > 0, "%s is made (%d)" % [good, _have(sim, good)])
		check(sim.balance.trade_values.has(good), "and has a price")
	check(&"wine" in HarvestFeast.DRINKS and &"wine" in TavernLife.DRINKS, "wine for the feast and the tavern")
	check(&"grapes" in defs.balance.foods and &"raisins" in defs.balance.foods, "grapes and raisins are eaten")


func _rows() -> void:
	for steep: bool in [false, true]:
		var sim := _sim(4)
		var b := _steep(sim, steep)
		if b == null:
			check(false, "room for a vineyard")
			continue
		var def: BuildingDef = sim.building_defs[&"vineyard"]
		var shown := BuildingsView.new()
		root.add_child(shown)
		shown.setup(sim, StandardMaterial3D.new())
		shown._process(0.0)
		var node := shown.field(b.id) as VineNode
		check(node != null and node.crop.size() >= 40, "enough vines on %d m² (%d)" % [b.cells.size(), node.crop.size()])
		check(node.hut_at.x >= 0 or steep, "a round hut in a corner")
		_people(node, b, sim)
		_through_the_year(node, b, def, sim)
		shown.free()


func _people(node: VineNode, b: Building, sim: Simulation) -> void:
	var vines: Dictionary[Vector2i, bool] = {}
	for cell: int in node.crop:
		vines[Vector2i(cell % sim.region.size, floori(cell / float(sim.region.size)))] = true
	var seen: Dictionary[StringName, bool] = {}
	var inside := true
	var jumps := 0
	var through := 0
	var plot := Rect2(b.rect()).grow(1.1)
	b.harvested = true
	for hands: int in [1, 2, 5]:
		node.lanes = 0
		node.share_out(hands)
		for rank: int in hands:
			for part: int in 3:
				var from: float = [0.0, Farming.MOW_FROM, Farming.GATHER_FROM][part]
				var to: float = [Farming.SOWN, Farming.GATHER_FROM, 1.0][part]
				var before := Vector2.INF
				for k: int in 16000:
					var j := node.job(rank, lerpf(from, to, k / 16000.0), 77)
					seen[j.does] = true
					var at := Vector2(j.at.x, j.at.z)
					inside = inside and plot.has_point(at)
					if before != Vector2.INF and at.distance_to(before) > 0.8:
						jumps += 1
						if jumps < 4:
							print("jump: ", hands, "/", rank, " part ", part, " k ", k, " ", j.does, " ", before, at)
					before = at
					# in the middle of a vine
					var cell := Vector2i(at.floor())
					var off := (at - Vector2(cell) - Vector2(0.5, 0.5)).abs()
					if vines.has(cell) and off.dot(node._across.abs()) < 0.2 and off.dot(node._way.abs()) < 0.5:
						through += 1
						if through < 4:
							print("through: ", hands, "/", rank, " part ", part, " k ", k, " ", j.does, " ", at)
	for turn: int in 60:
		node.set(&"now", turn * 33.0)
		seen[node.job(turn % 2, 0.4, 1).does] = true
	check(inside, "everybody stays in the vineyard")
	check(jumps == 0, "nobody jumps (%d)" % jumps)
	check(through == 0, "nobody walks through a vine (%d)" % through)
	for does: StringName in [&"plant", &"gather", &"hod_walk", &"tip", &"nibble", &"snip", &"lift", &"carry"]:
		check(seen.has(does), "somebody does %s" % does)


func _through_the_year(node: VineNode, b: Building, def: BuildingDef, sim: Simulation) -> void:
	b.harvested = true
	var looks: Array[int] = []
	for day: int in [24, 26, 28, 31, 34, 35, 40, 46]:
		b.sown_tick = DAY * (24 if day < 39 else 39)
		b.harvested = true
		sim.tick = DAY * day + 600
		node.growth = 0.4
		var many: Dictionary[int, int] = {}
		for i: int in node.crop.size():
			var look := node.look_of(i).x
			many[look] = many.get(look, 0) + 1
		looks.append(many.keys().reduce(func(a: int, c: int) -> int: return a if many[a] >= many[c] else c))
	const L := VineModels.Look
	check(looks[0] == L.BARE and looks[1] == L.SHOOTS and looks[2] == L.LEAVES and looks[3] == L.GREEN and looks[5] >= L.GREEN and looks[6] >= L.PICKED and looks[7] == L.BARE, "wood, shoots, leaves, grapes, gold %s" % [looks])
	# crates stand between the rows until they are fetched
	var n: Array[int] = []
	for g: float in [Farming.MOW_FROM, lerpf(Farming.MOW_FROM, Farming.GATHER_FROM, 0.5), Farming.GATHER_FROM, 0.93, 1.0]:
		node.grow(g, 0)
		n.append(node._crates.visible_instance_count)
	check(n[0] == 0 and n[1] > 0 and n[2] >= n[1] and n[3] < n[2] and n[4] == 0, "crates fill up and go away %s" % [n])
	check(def.vines, "it is a vineyard")


func _all(sim: Simulation, b: Building, def: BuildingDef) -> int:
	return sim.gifts.harvest(b, def)[&"grapes"]
