extends "res://tests/test_orchard.gd"
## The spice garden and the drying house: only where the earth is good for spices, picked twice a year; spices for
## gingerbread and for hot drinks when it is cold, little bags against the moths.


func run() -> void:
	_earth()
	_harvest()
	_house()
	_bakery()
	_moths()
	_mulled()
	_walks()
	_at_the_house()


func _sim(families := 8, children := 0) -> Simulation:
	var sim := super._sim(families, children)
	sim.gifts.fertile = &"spices"
	return sim


func _earth() -> void:
	var sim := _sim(2)
	var garden: BuildingDef = sim.building_defs[&"spice_garden"]
	var house: BuildingDef = sim.building_defs[&"spice_house"]
	check(sim.gifts.allows(garden) and sim.gifts.allows(house), "both can stand here")
	sim.gifts.fertile = &"olives"
	check(not sim.gifts.allows(garden) and not sim.gifts.allows(house), "and not where olives grow")
	check(LandGifts.FERTILE.all(func(good: StringName) -> bool: return good in LandGifts.GROWN), "everything the earth is good for can be grown now")
	check(house.gaps.size() == 2, "the drying house is no plain rectangle")


func _harvest() -> void:
	var sim := _sim(6)
	_build(sim, &"storehouse")
	var b := _build(sim, &"spice_garden")
	var def: BuildingDef = sim.building_defs[&"spice_garden"]
	_until(sim, 900)
	check(sim.farming.stage(b, def) == Farming.Stage.GROW and b.sown_tick > 0, "planted on the first day")
	check(sim.farming.ripe_of(b, def) == DAY * 4, "ripe at the end of spring (%d)" % (sim.farming.ripe_of(b, def) / DAY))
	var n: int = sim.gifts.harvest(b, def)[&"fresh_spices"]
	_until(sim, DAY * 4 + 8 * 60)
	check(sim.farming.busy(b, def) and b.workers > 0, "they are picked")
	var other := _copy(sim)
	for i: int in DAY:
		sim.step()
		other.step()
	check(_same(sim, other), "a game saved in the middle of it goes on the same")
	_until(sim, DAY * 8)
	check(_have(sim, &"fresh_spices") == n and n >= 40, "all came in (%d of %d)" % [_have(sim, &"fresh_spices"), n])
	check(sim.farming.ripe_of(b, def) == DAY * 10, "again at the end of summer (%d)" % (sim.farming.ripe_of(b, def) / DAY))
	_until(sim, DAY * 15)
	check(b.harvests == 2 and _have(sim, &"fresh_spices") == 2 * n, "and picked again (%d)" % _have(sim, &"fresh_spices"))
	check(sim.farming.ripe_of(b, def) == DAY * 28, "then not before the next spring (%d)" % (sim.farming.ripe_of(b, def) / DAY))
	check(_news(sim, "first_fresh_spices") == 1, "the chronicle tells of it once")


func _house() -> void:
	for good: StringName in [&"spices", &"sachets"]:
		var sim := _sim(6)
		_build(sim, &"storehouse")
		var b := _build(sim, &"spice_house")
		b.recipe = 1 if good == &"sachets" else 0
		sim.stockpile.add(&"fresh_spices", 60)
		sim.stockpile.add(&"wool", 100)
		var made := 0
		for i: int in DAY * 4:
			sim.step()
			made = maxi(made, sim.stockpile.amount(good) + b.output.get(good, 0))
		check(made > 0, "%s are made (%d)" % [good, made])
	var poor := _sim(6)
	_build(poor, &"storehouse")
	var there := _build(poor, &"spice_house")
	poor.stockpile.add(&"fresh_spices", 60)
	poor.stockpile.add(&"wool", 10)
	_until(poor, DAY * 3)
	check(poor.stockpile.amount(&"wool") == 10 and there.input.get(&"wool", 0) == 0, "coats for people come before bags for moths")
	for good: StringName in [&"fresh_spices", &"spices", &"sachets"]:
		check(defs.balance.trade_values.has(good), "%s have a price" % good)


func _bakery() -> void:
	var sim := _sim(6)
	_build(sim, &"storehouse")
	var b := _build(sim, &"bakery")
	sim.stockpile.add(&"flour", 200)
	sim.stockpile.add(&"spices", 20)
	var made := 0
	for i: int in DAY * 3:
		sim.step()
		made = maxi(made, sim.stockpile.amount(&"gingerbread") + b.output.get(&"gingerbread", 0))
	check(made > 0, "gingerbread without a drop of honey (%d)" % made)
	var def: BuildingDef = sim.building_defs[&"bakery"]
	check(def.recipes().size() == 4 and ProductionSystem.needs(b, def).has(&"spices"), "it is the fourth recipe")


func _moths() -> void:
	var sim := _sim(4)
	_build(sim, &"storehouse")
	for i: int in 2:
		_build(sim, &"house_small")
	_until(sim, DAY + 6 * 60)
	sim.stockpile.add(&"sachets", 10)
	_until(sim, DAY * 3)
	check(sim.comforts.sachets.size() > 0, "families fetch little bags (%d)" % sim.comforts.sachets.size())
	check(_news(sim, "first_sachets") == 1, "and the chronicle tells of it once")
	var with: Citizen = null
	var without: Citizen = null
	for c: Citizen in sim.population.citizens.values():
		if c.stage == Citizen.Stage.CHILD:
			continue
		c.coat_until = sim.tick + 50 * DAY
		var home := sim.population.home_of(c)
		if home and sim.comforts.sachets.has(home.id):
			with = c
		else:
			without = c
	var before := sim.tick + 50 * DAY
	var other := _copy(sim)
	check(other.comforts.sachets == sim.comforts.sachets, "they are saved")
	_until(sim, DAY * 6)
	check(with != null and with.coat_until == before + 3 * HomeComforts.SPARED, "their coats last longer")
	check(without == null or without.coat_until == before, "the coats of others do not")
	_until(sim, DAY * 40)
	check(sim.comforts.sachets.values().all(func(until: int) -> bool: return until > sim.tick - 60), "after a while they smell of nothing")


func _mulled() -> void:
	var sim := _sim(8)
	var b := _build(sim, &"inn")
	var life := sim.tavern
	b.input = {&"wine": 6, &"spices": 2} as Dictionary[StringName, int]
	sim.weather.from_dict({})
	check(not life.chilly() and life._pour(b, 0) == &"wine" and b.input[&"spices"] == 2, "in spring wine is wine")
	sim.tick = DAY * 19 + 20 * 60
	check(life.chilly() and life._pour(b, 0) == TavernLife.MULLED and b.input[&"spices"] == 1, "in winter it is hot")
	for i: int in TavernLife.PINCH - 1:
		check(life._pour(b, 0) == TavernLife.MULLED and b.input[&"spices"] == 1, "one pinch is enough for some mugs")
	check(life._pour(b, 0) == TavernLife.MULLED and b.input[&"spices"] == 0 and b.input[&"wine"] == 0, "then the next one")
	b.input[&"cheese"] = 1
	check(life._pour(b, 0) == &"cheese", "cheese is not warmed")
	check(_news(sim, "first_mulled") == 1, "it is told once")
	b.input[&"spices"] = 0
	b.input[&"beer"] = 9
	life.pots.clear()
	check(life._pour(b, 0) == &"beer", "without spices everything is as it was")
	# those who had one do not feel the cold on the next morning
	b.input[&"spices"] = 3
	b.workers = 2
	var warm := 0
	sim.tick = DAY * 43
	for i: int in 900 + 8 * 60:
		sim.step()
	for id: int in life.treated:
		if life.treated[id] == TavernLife.MULLED:
			var c: Citizen = sim.population.citizens[id]
			warm += int(c.warm_until > sim.tick + 9 * 60)
	check(warm > 0 and warm == life.treated.values().count(TavernLife.MULLED), "a hot mug warms until noon (%d of %d)" % [warm, life.treated.size()])


func _walks() -> void:
	var sim := _sim(4)
	var b := _build(sim, &"spice_garden")
	var shown := BuildingsView.new()
	root.add_child(shown)
	shown.setup(sim, StandardMaterial3D.new())
	shown._process(0.0)
	var node := shown.field(b.id) as SpiceNode
	check(node != null and node.crop.size() >= 20 and node.keep_off > 0.0, "beds around a pond")
	if node == null:
		return
	b.harvested = true
	b.harvests = 1
	var plot := Rect2(b.rect()).grow(1.6)
	var seen: Dictionary[StringName, bool] = {}
	var outside := 0
	var jumps := 0
	var wet := 0
	for hands: int in [1, 2, 5]:
		node.lanes = 0
		node.share_out(hands)
		for rank: int in hands + 1:
			for part: int in 3:
				var from: float = [0.0, Farming.MOW_FROM, Farming.GATHER_FROM][part]
				var to: float = [Farming.SOWN, Farming.GATHER_FROM, 1.0][part]
				var before := Vector2.INF
				var did := &""
				for k: int in 16000:
					var j := node.job(rank, lerpf(from, to, k / 16000.0), 77)
					seen[j.does] = true
					var at := Vector2(j.at.x, j.at.z)
					outside += int(not plot.has_point(at))
					wet += int(at.distance_to(node.pond) < node.keep_off - 0.02)
					if before != Vector2.INF and at.distance_to(before) > (0.8 if rank < hands else 1.7):
						jumps += 1
						if jumps < 5:
							print("jump: ", hands, "/", rank, " part ", part, " k ", k, " ", did, " ", j.does, " ", before, at)
					before = at
					did = j.does
	node.growth = 0.5
	for pick: int in 40:
		seen[node.job(pick % 2, 0.45, pick * 512 + pick).does] = true
	check(outside == 0 and jumps == 0, "everybody stays in the garden and nobody jumps (%d, %d)" % [outside, jumps])
	check(wet == 0, "nobody walks through the water (%d)" % wet)
	for does: StringName in [&"walk", &"plant", &"water", &"pick_low", &"pick_high", &"pull", &"fall", &"carry", &"sneeze"]:
		check(seen.has(does), "somebody does %s %s" % [does, seen.keys()])
	shown.free()


## The two at the house are never in each other's way, and nothing is drawn that does not exist.
func _at_the_house() -> void:
	var sim := _sim(4)
	var house := _build(sim, &"spice_house")
	house.input[&"fresh_spices"] = 8
	house.output[&"spices"] = 12
	house.output[&"sachets"] = 12
	var near := 0
	var empty: Dictionary[StringName, bool] = {}
	for bags: bool in [false, true]:
		house.cycle_active = true
		house.recipe = int(bags)
		for k: int in 200:
			var p := k / 200.0
			var one := SpiceWork.place(0, p, bags)
			var two := SpiceWork.place(1, p, bags)
			near += int(Vector2(one.x - two.x, one.y - two.y).length() < 0.8)
			for thing: Array in SpiceWork.things(house, p, false, k * 0.37):
				if CitizenMeshes.load_of(thing[0]).get_surface_count() == 0:
					empty[thing[0]] = true
	for kind: StringName in SpiceModels.KINDS:
		if CitizenMeshes.load_of(StringName("one_" + kind)).get_surface_count() == 0:
			empty[kind] = true
	check(near == 0 and empty.is_empty(), "room for both, things have shapes (%d, %s)" % [near, empty.keys()])
