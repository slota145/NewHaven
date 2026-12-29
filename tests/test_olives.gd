extends "res://tests/test_orchard.gd"
## Olive groves and the oil mill: only where the earth is good for olives, picked late in autumn, more from old trees;
## oil for the kitchen and soap for washing days; the pickers go around the trunks.


func run() -> void:
	_earth()
	_harvest()
	_mill()
	_families()
	_grove()
	WorkshopModels.clear()


func _sim(families := 8, children := 0) -> Simulation:
	var sim := super._sim(families, children)
	sim.gifts.fertile = &"olives"
	return sim


func _earth() -> void:
	var sim := _sim(2)
	var grove: BuildingDef = sim.building_defs[&"olive_grove"]
	var mill: BuildingDef = sim.building_defs[&"oil_mill"]
	check(sim.gifts.allows(grove) and sim.gifts.allows(mill), "both can stand here")
	sim.gifts.fertile = &"grapes"
	check(not sim.gifts.allows(grove) and not sim.gifts.allows(mill), "and not where grapes grow")


func _harvest() -> void:
	var sim := _sim(6)
	_build(sim, &"storehouse")
	var b := _build(sim, &"olive_grove")
	var def: BuildingDef = sim.building_defs[&"olive_grove"]
	_until(sim, DAY * 2 + 600)
	check(sim.farming.stage(b, def) == Farming.Stage.GROW and b.sown_tick > 0, "planted in spring")
	check(sim.farming.ripe_of(b, def) == DAY * 16, "ripe late in autumn (%d)" % (sim.farming.ripe_of(b, def) / DAY))
	var n := _all(sim, b, def)
	_until(sim, DAY * 16 + 8 * 60)
	check(sim.farming.busy(b, def) and b.workers > 0, "the olives are picked")
	var other := _copy(sim)
	for i: int in DAY:
		sim.step()
		other.step()
	check(_same(sim, other), "a game saved in the middle of it goes on the same")
	_until(sim, DAY * 20)
	check(n > 0 and _have(sim, &"olives") == n, "all olives came in (%d of %d)" % [_have(sim, &"olives"), n])
	check(b.harvests == 1 and sim.farming.ripe_of(b, def) == DAY * 40, "the next ones a year later")
	check(_news(sim, "first_olives") == 1, "the first olives are in the chronicle")
	check(LandGifts.aged(b, def) == LandGifts.OLDER and _all(sim, b, def) >= n, "older trees give more")
	b.harvests = 40
	check(LandGifts.aged(b, def) == LandGifts.OLDEST and _all(sim, b, def) > n, "but not without end")


func _mill() -> void:
	for good: StringName in [&"oil", &"soap"]:
		var sim := _sim(6)
		_build(sim, &"storehouse")
		var b := _build(sim, &"oil_mill")
		if good == &"soap":
			b.recipe = 1
			sim.stockpile.add(&"wood", 20)
		sim.stockpile.add(&"olives", 60)
		var made := 0
		for i: int in DAY * 4:
			sim.step()
			made = maxi(made, sim.stockpile.amount(good) + b.output.get(good, 0))
		check(made > 0, "%s is made (%d)" % [good, made])
		check(sim.balance.trade_values.has(good), "and has a price")
	check(&"olives" in defs.balance.foods, "olives are eaten")


func _families() -> void:
	var sim := _sim(4)
	_build(sim, &"storehouse")
	for i: int in 2:
		_build(sim, &"house_small")
	_until(sim, DAY + 6 * 60)
	sim.stockpile.add(&"oil", 10)
	sim.stockpile.add(&"soap", 10)
	_until(sim, DAY * 4)
	var comforts := sim.comforts
	check(comforts.oils.size() > 0 and comforts.soaps.size() > 0, "families fetch oil and soap (%d, %d)" % [comforts.oils.size(), comforts.soaps.size()])
	check(_news(sim, "first_oil") == 1 and _news(sim, "first_soap") == 1, "and the chronicle tells of it once")
	var cooks := 0
	for h: Household in sim.population.households.values():
		cooks += comforts.kitchen(h)
	check(cooks > 0, "oil helps in the kitchen")
	var other := _copy(sim)
	check(other.comforts.oils == comforts.oils and other.comforts.soaps == comforts.soaps, "both are saved")
	var fresh := 0
	var wrong := 0
	for day: int in range(4, 7):
		_until(sim, DAY * day + 9 * 60)
		for c: Citizen in sim.population.citizens.values():
			if comforts.fresh(c):
				fresh += 1
				wrong += int(not sim.tavern.rested(c))
	check(fresh > 0 and wrong == 0, "clean clothes give a good day (%d, %d not)" % [fresh, wrong])
	_until(sim, DAY * 30)
	check(comforts.oils.values().all(func(until: int) -> bool: return until > sim.tick - 60), "what is used up is gone")


func _grove() -> void:
	var sim := _sim(4)
	var b := _build(sim, &"olive_grove")
	var def: BuildingDef = sim.building_defs[&"olive_grove"]
	var shown := BuildingsView.new()
	root.add_child(shown)
	shown.setup(sim, StandardMaterial3D.new())
	shown._process(0.0)
	var node := shown.field(b.id) as OliveNode
	check(node != null and node.crop.size() >= 4, "trees in the grove (%d)" % node.crop.size())
	if node == null:
		return
	b.harvested = true
	b.harvests = 5
	var trunks: Array[Vector2] = []
	for cell: int in node.crop:
		trunks.append(Vector2(cell % sim.region.size + 0.5, floori(cell / float(sim.region.size)) + 0.5))
	var plot := Rect2(b.rect()).grow(1.6)
	var seen: Dictionary[StringName, bool] = {}
	var outside := 0
	var jumps := 0
	var through := 0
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
					outside += int(not plot.has_point(at))
					if before != Vector2.INF and at.distance_to(before) > 0.8:
						jumps += 1
						if jumps < 5:
							print("jump: ", hands, "/", rank, " part ", part, " k ", k, " ", j.does, " ", before, at)
					before = at
					for t: Vector2 in trunks:
						if at.distance_to(t) < 0.3:
							through += 1
							if through < 5:
								print("through: ", hands, "/", rank, " part ", part, " k ", k, " ", j.does, " ", at)
	# with many helpers nobody stands in anybody else
	node.lanes = 0
	node.share_out(8)
	var close := 0
	for k: int in 4000:
		var spots: Array[Vector2] = []
		for rank: int in 8:
			var j := node.job(rank, lerpf(Farming.MOW_FROM, Farming.GATHER_FROM - 0.0001, k / 4000.0), 77)
			if j.does.ends_with("walk"):
				continue
			var at := Vector2(j.at.x, j.at.z)
			for other: Vector2 in spots:
				close += int(at.distance_to(other) < 0.6)
			spots.append(at)
	check(close == 0, "room for everybody under the trees (%d, %d lanes)" % [close, node.lanes])
	# five harvests later, in spring
	b.sown_tick = 0
	sim.tick = DAY * 26
	node.growth = 0.4
	node.refresh()
	check(node._looks.all(func(l: Vector3i) -> bool: return l.x >= 2) and node._looks.any(func(l: Vector3i) -> bool: return l.x == 3), "the first trees are very old %s" % [node._looks])
	for turn: int in 120:
		node.set(&"now", turn * 17.0)
		seen[node.job(turn % 2, 0.4, 1).does] = true
	check(outside == 0, "everybody stays in the grove (%d)" % outside)
	check(jumps == 0, "nobody jumps (%d)" % jumps)
	check(through == 0, "nobody walks through a trunk (%d)" % through)
	for does: StringName in [&"sheet_walk", &"spread", &"comb", &"haul", &"bundle_walk", &"listen"]:
		check(seen.has(does), "somebody does %s %s" % [does, seen.keys()])
	shown.free()
	# the two at the mill are never in each other's way, and nothing is drawn that does not exist
	var mill := _build(sim, &"oil_mill")
	var near := 0
	var empty := 0
	mill.input[&"olives"] = 8
	mill.output[&"soap"] = 24
	for soap: bool in [false, true]:
		mill.cycle_active = true
		mill.second = soap
		for k: int in 200:
			var p := k / 200.0
			var one := OilWork.place(0, p, soap)
			var two := OilWork.place(1, p, soap)
			near += int(Vector2(one.x - two.x, one.y - two.y).length() < 0.8)
			for thing: Array in OilWork.things(mill, p, false, k * 0.37):
				empty += int(CitizenMeshes.load_of(thing[0]).get_surface_count() == 0)
	check(near == 0 and empty == 0, "room for both, things have shapes (%d, %d)" % [near, empty])


func _all(sim: Simulation, b: Building, def: BuildingDef) -> int:
	return sim.gifts.harvest(b, def)[&"olives"]
