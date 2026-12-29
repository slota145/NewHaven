extends "res://tests/test_farming.gd"
## The apiary, the treasure of the woods: only there, honey from spring to autumn, mead and gingerbread from it, and how the
## beekeeper works.


func run() -> void:
	_only_in_the_woods()
	_seasons()
	_three_ways()
	_saves()
	_work()


func _fill(sim: Simulation, goods: Dictionary) -> void:
	for good: StringName in goods:
		sim.stockpile.add(good, int(goods[good]) - sim.stockpile.amount(good))


func _only_in_the_woods() -> void:
	var def: BuildingDef = defs.buildings[&"apiary"]
	for land: StringName in LandGifts.TREASURE:
		var one := LandGifts.TREASURE[land]
		var from: BuildingDef = defs.buildings[one[1]]
		check(from.land == land and from.recipe_outputs.has(one[0]), "%s: its treasure is found there alone" % land)
		check(LandGifts.signs(land)[-1] == one[0], "%s: the treasure is on the map" % land)
		var uses := 0
		for id: StringName in defs.buildings:
			for way: Array in defs.buildings[id].recipes():
				uses += 1 if (way[0] as Dictionary).has(one[0]) else 0
		if one[0] == HorseKeeping.HORSE:
			# nothing is made of a horse: it pulls a cart or goes over the sea
			uses += int(HorseTeams.MORE > 1.0) + int(defs.balance.trade_values.has(one[0]))
		check(uses >= 2, "%s: at least two things are made of %s" % [land, one[0]])
	var sim := _sim(4, 0)
	for land: StringName in GameSetup.LANDS:
		sim.gifts.land = land
		var problem := sim.buildings.check(&"apiary", Vector2i(2, 2), 0)
		check((problem == BuildingSystem.Problem.NOT_HERE) == (land != def.land), "%s: an apiary only in the woods" % land)
	for id: StringName in [&"brewery", &"bakery", &"field", &"quarry"]:
		check(sim.gifts.allows(defs.buildings[id]), "%s may stand anywhere, as before" % id)


func _seasons() -> void:
	var sim := _sim(4, 0)
	sim.gifts.land = &"woods"
	_build(sim, &"storehouse")
	var b := _build(sim, &"apiary")
	check(b != null and b.done, "it stands")
	_fill(sim, {&"bread": 900})
	_until(sim, DAY * 3)
	var honey: int = sim.stockpile.amount(&"honey") + b.output.get(&"honey", 0)
	check(honey >= 10 and honey <= 60, "honey comes in (%d in some days)" % honey)
	check(sim.stockpile.amount(&"honey") > 0, "and somebody carries it to a store")
	check(not sim.logistics.is_food(&"honey"), "honey alone is no supper")
	var season := DAY * sim.calendar.days_per_season
	sim.tick = sim.tick - sim.tick % (season * 4) + season * 3 + 9 * 60
	sim.production.step()
	check(b.status == ProductionSystem.Status.WINTERING, "in winter the bees sleep")
	check(not ApiaryWork.bees_fly(b), "and none is outside")
	check(ProductionSystem.Status.WINTERING not in ProductionSystem.PROBLEMS, "that is no trouble")


func _three_ways() -> void:
	var sim := _sim(6, 0)
	_build(sim, &"storehouse")
	var brewery := _build(sim, &"brewery")
	_fill(sim, {&"bread": 900, &"apples": 120, &"grain": 400, &"hops": 60, &"honey": 60})
	_until(sim, DAY * 3)
	for good: StringName in [&"cider", &"beer", &"mead"]:
		var n: int = sim.stockpile.amount(good) + brewery.output.get(good, 0)
		check(n >= 2, "three drinks by turns: %s (%d)" % [good, n])
	var plain := _sim(6, 0)
	_build(plain, &"storehouse")
	var bakery := _build(plain, &"bakery")
	_fill(plain, {&"flour": 200, &"honey": 40})
	_until(plain, DAY * 2)
	var hearts: int = plain.stockpile.amount(&"gingerbread") + bakery.output.get(&"gingerbread", 0)
	check(hearts >= 9 and plain.logistics.is_food(&"gingerbread"), "gingerbread without any eggs (%d)" % hearts)
	check(plain.stockpile.amount(&"bread") + bakery.output.get(&"bread", 0) > 0, "and bread as well")
	var old := Building.new()
	old.recipe = 0
	var def: BuildingDef = defs.buildings[&"brewery"]
	for good: StringName in [&"cider", &"beer", &"mead"]:
		check(ProductionSystem.made(old, def).has(good), "%s may be fetched" % good)


func _saves() -> void:
	var b := Building.new()
	b.recipe = 2
	var again := Building.from_dict(b.to_dict().merged({"x": 0, "z": 0}))
	check(again.recipe == 2 and again.second, "the third recipe is kept in a save")
	var older := b.to_dict().merged({"x": 0, "z": 0})
	older.erase("recipe")
	older["second"] = true
	check(Building.from_dict(older).recipe == 1, "a save from before knows the second one")


## The beekeeper walks past the hives, the table and the posts, and faces what they work at.
func _work() -> void:
	var things: Array[Rect2] = [ApiaryModels.HUT, ApiaryModels.TABLE, ApiaryModels.SHELF]
	things.append_array(ApiaryModels.BENCHES)
	for z: float in [ApiaryModels.SHED.position.y + 0.1, ApiaryModels.SHED.end.y - 0.1]:
		things.append(Rect2(ApiaryModels.SHED.end.x - 0.18, z - 0.08, 0.16, 0.16))
	var clear := true
	var last := ApiaryWork.place(0.999)
	for i: int in 200:
		var at := ApiaryWork.place(i / 200.0)
		for k: int in 11:
			var p := Vector2(last.x, last.y).lerp(Vector2(at.x, at.y), k / 10.0)
			for r: Rect2 in things:
				clear = clear and not r.grow(0.12).has_point(p)
		last = at
	check(clear, "nothing stands in the way")
	for job: Array in [[0.05, ApiaryModels.HIVES[0]], [0.45, ApiaryModels.HIVES[1]], [0.6, ApiaryWork.BOWL], [0.95, ApiaryWork.on_shelf(2)]]:
		var at := ApiaryWork.place(job[0])
		var goal := Vector2((job[1] as Vector3).x, (job[1] as Vector3).z) - Vector2(at.x, at.y)
		var ahead := Vector2(sin(deg_to_rad(at.z)), cos(deg_to_rad(at.z)))
		check(goal.length() < 1.05 and goal.normalized().dot(ahead) > 0.9, "within reach at %.2f (%.2f m)" % [job[0], goal.length()])
	var def: BuildingDef = defs.buildings[&"apiary"]
	var gap := Rect2(Vector2(def.gaps[0].position) - Vector2(def.footprint) * 0.5, def.gaps[0].size)
	var free := true
	for at: Vector3 in ApiaryModels.HIVES + ApiaryModels.LOGS:
		free = free and not gap.grow(0.3).has_point(Vector2(at.x, at.z)) and absf(at.x) < 4.7 and absf(at.z) < 4.2
	check(free, "every hive is on the plot and none in the free corner")
	var b := Building.new()
	b.def_id = &"apiary"
	b.cycle_active = true
	b.status = ProductionSystem.Status.WORKING
	b.output[&"honey"] = 40
	var known := true
	for i: int in 50:
		for thing: Array in ApiaryWork.things(b, i / 50.0, i % 5 == 0, i * 0.4):
			known = known and CitizenMeshes.load_of(thing[0]).get_surface_count() > 0
	check(known, "every pot, comb and bee can be drawn")
