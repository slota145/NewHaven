extends "res://tests/test_farming.gd"
## Black powder: the king allows it, the mill stands far from homes and fires, its saltpetre grows from dung the herders
## bring, a quarry with a barrel blasts once a day and nobody is hurt, and the feast has fireworks.


func run() -> void:
	_allowed()
	_apart()
	_mill()
	_blast()
	_fireworks()
	_places()


## Where they stand at the mill and in a blast: on the plot, not in a wall, apart from each other, in poses that exist.
func _places() -> void:
	var def: BuildingDef = defs.buildings[&"powder_mill"]
	var half := Vector2(def.footprint) * 0.5
	var ok := true
	var apart := true
	for saltpetre: bool in [false, true]:
		for i: int in 200:
			var p := i / 200.0
			var spots: Array[Vector3] = [PowderWork.place(0, p, saltpetre), PowderWork.place(1, p, saltpetre)]
			for turn: int in 2:
				var at := Vector2(spots[turn].x, spots[turn].y)
				ok = ok and absf(at.x) < half.x - 0.3 and absf(at.y) < half.y - 0.3
				var far := at.distance_to(Vector2(PowderMillModels.ROUND.x, PowderMillModels.ROUND.z))
				ok = ok and (far < PowderMillModels.R - PowderMillModels.THICK - 0.3 or far > PowderMillModels.R + 0.2)
				ok = ok and not PowderMillModels.CELLAR.has_point(at)
				for bed: Rect2 in PowderMillModels.BEDS:
					ok = ok and not bed.has_point(at)
				var pose := PowderWork.pose(turn, p, i * 0.37, saltpetre)
				ok = ok and pose > 0.0 and pose < PowderWork.LAST
			apart = apart and Vector2(spots[0].x, spots[0].y).distance_to(Vector2(spots[1].x, spots[1].y)) > 0.75
	check(ok, "at the mill everybody stands where there is room")
	check(apart, "and nobody in anybody")
	var hidden := true
	for turn: int in 3:
		for t: int in range(BlackPowder.HIDDEN, BlackPowder.OVER):
			var at := BlastWork.place(turn, t)
			hidden = hidden and at.y > BlastWork.SHIELD.z + 0.3 and at.y - BlastWork.KEG.z > 4.5
			for other: int in turn:
				var there := BlastWork.place(other, t)
				hidden = hidden and Vector2(at.x, at.y).distance_to(Vector2(there.x, there.y)) > 0.75
			hidden = hidden and BlastWork.pose(turn, t, t * 0.29) < PowderWork.LAST
	check(hidden, "in a blast all of them are behind the shield, far from the keg")
	check(not PowderWork.puff(5.0).is_empty() and PowderWork.puff(PowderWork.PUFF + 1.0).is_empty(), "the puff blows away")


func _allowed() -> void:
	var setup := (defs.setup(&"normal") as GameSetup).duplicate(true) as GameSetup
	setup.world_seed = 1234
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, {}, defs.privileges)
	var def: BuildingDef = defs.buildings[&"powder_mill"]
	check(def.privilege == &"black_powder" and defs.privileges.has(def.privilege), "a page of the book allows it")
	check(sim.buildings.check(&"powder_mill", Vector2i(40, 40), 0) == BuildingSystem.Problem.NO_PRIVILEGE, "without it there is no mill")
	sim.privileges.grant(&"black_powder")
	check(sim.buildings.check(&"powder_mill", Vector2i(40, 40), 0) != BuildingSystem.Problem.NO_PRIVILEGE and sim.buildings.allowed(def), "with it there is one")
	check(def.recipe_inputs.has(&"coal") and (defs.buildings[&"tar_yard"] as BuildingDef).recipe_outputs.has(&"coal"), "charcoal comes from the tar yard")
	var values: Dictionary[StringName, int] = defs.balance.trade_values
	check(BlackPowder.STONE * values[&"stone"] > values[&"powder"], "a blast is worth its barrel")


func _apart() -> void:
	var sim := _sim()
	var mill := _build(sim, &"powder_mill")
	var near := mill.rect().grow(BlackPowder.SAFE)
	var homes := 0
	var others := 0
	var far := 0
	for z: int in range(near.position.y - 12, near.end.y + 12, 3):
		for x: int in range(near.position.x - 12, near.end.x + 12, 3):
			var at := Vector2i(x, z)
			var size: Vector2i = sim.building_defs[&"house_small"].footprint
			var inside := near.intersects(Rect2i(at, size))
			var fits := sim.buildings.check(&"house_small", at, 0) == BuildingSystem.Problem.NONE
			homes += 1 if fits and inside else 0
			far += 1 if fits and not inside else 0
			others += 1 if inside and sim.buildings.check(&"storehouse", at, 0) == BuildingSystem.Problem.NONE else 0
	check(homes == 0 and far > 0, "homes keep away from it (%d near, %d further off)" % [homes, far])
	check(others > 0, "a storehouse may stand near")
	var other := _sim()
	var home := _build(other, &"house_small")
	var r := home.rect()
	var too_near := 0
	for d: Vector2i in [Vector2i(BlackPowder.SAFE - 2, 0), Vector2i(0, BlackPowder.SAFE - 2)]:
		if other.buildings.check(&"powder_mill", r.end + d, 0) == BuildingSystem.Problem.NONE:
			too_near += 1
	check(too_near == 0, "nor does it come near a home")
	check(not BlackPowder.afraid(defs.buildings[&"tar_yard"]) or defs.buildings[&"tar_yard"].chimney, "what has a fire has a chimney")


## Dung on the beds, saltpetre in the mill, powder in the stores; nothing but powder ever leaves it.
func _mill() -> void:
	var sim := _sim(10)
	_build(sim, &"storehouse")
	var mill := _build(sim, &"powder_mill")
	var pen := _build(sim, &"cow_pasture")
	sim.stockpile.add(&"coal", 30)
	_until(sim, 12 * 60)
	check(mill.status == ProductionSystem.Status.NO_INPUT and mill.input.get(&"saltpetre", 0) == 0, "without dung it waits")
	var h := sim.cow_keeping.herd(pen)
	h.coming = FarmHerd.Coming.HOME
	for i: int in 6:
		h.add(i == 0, sim.tick - 20 * DAY)
	h.dung = Shepherding.DUNG_LOAD
	pen.wanted_workers = 1
	var carried := 0
	var end := sim.tick + 4 * DAY
	while sim.tick < end:
		sim.step()
		for c: Citizen in sim.workforce.workers_of(pen.id):
			carried += 1 if c.basket_good == Shepherding.DUNG else 0
	var made: int = sim.stockpile.amount(&"powder") + mill.output.get(&"powder", 0)
	print("four days: %d barrels of powder, dung on the way for %d ticks" % [made, carried])
	check(carried > 0 and made >= 2, "powder from the dung of the cows (%d)" % made)
	check(sim.stockpile.amount(&"saltpetre") == 0 and mill.output.get(&"saltpetre", 0) == 0 and sim.stockpile.amount(&"dung") == 0, "only powder leaves the mill")
	# in time something goes "puff"
	mill.input[&"dung"] = 4
	sim.powder.puffs.clear()
	sim.powder.sooty.clear()
	mill.harvests = BlackPowder.PUFF_EVERY + 1
	mill.input[&"saltpetre"] = 3
	mill.input[&"coal"] = 1
	end = sim.tick + 2 * DAY
	while sim.tick < end and not sim.powder.puffs.has(mill.id):
		sim.step()
	check(sim.powder.puffs.has(mill.id) and sim.powder.sooty.size() == 1, "a puff, and one of them is black")
	var saved := _copy(sim)
	for i: int in 200:
		sim.step()
		saved.step()
	check(_same(sim, saved), "a saved game goes on the same")
	_until(sim, sim.tick + DAY)
	var washed := true
	for id: int in sim.powder.sooty:
		washed = washed and sim.powder.sooty[id] - sim.tick <= BlackPowder.SOOTY
	check(washed, "at home there is soap")


func _quarry(sim: Simulation) -> Building:
	var map := sim.region
	var def: BuildingDef = sim.building_defs[&"quarry"]
	var camp := Walk.centre(sim.routine.camp(), map.size)
	var rock := Vector2i(-1, -1)
	for z: int in map.size:
		for x: int in map.size:
			if map.is_crag(map.index(x, z)) and (rock.x < 0 or camp.distance_to(Vector2(x, z)) < camp.distance_to(rock)):
				rock = Vector2i(x, z)
	var spot := RockFace.nearest(sim, def, rock, 34)
	if spot.z < 0:
		return null
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"quarry", Vector2i(spot.x, spot.y), spot.z)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	return b


func _blast() -> void:
	var sim := _sim()
	var b := _quarry(sim)
	check(b != null, "there is a quarry")
	if b == null:
		return
	_until(sim, DAY)
	var plain: int = sim.stockpile.amount(&"stone") + b.output.get(&"stone", 0)
	check(plain > 0 and sim.powder.count == 0, "without powder it works as ever (%d)" % plain)
	b.input[&"powder"] = 2
	b.output.clear()
	var hidden := true
	var blasts := 0
	var before := 0
	while sim.tick < 2 * DAY:
		sim.step()
		var t := sim.powder.since(b)
		if t == BlackPowder.BANG - 1:
			before = b.output.get(&"stone", 0)
		elif t == BlackPowder.BANG:
			blasts += 1
			check(b.output.get(&"stone", 0) == before + BlackPowder.STONE, "a lot of stone at once")
			check(sim.powder.sooty.has(sim.powder.lighters[b.id]), "whoever lit it is black")
		if t >= 0:
			hidden = hidden and b.output.get(&"stone", 0) <= ProductionSystem.MIN_BUFFER
	check(blasts == 1 and sim.powder.count == 1 and hidden, "one blast a day (%d)" % blasts)
	_until(sim, 3 * DAY)
	check(sim.powder.count == 2 and b.input.get(&"powder", 0) == 0, "and one the next day")
	# a barrel stays in the stores for the feast
	sim.stockpile.add(&"powder", 3 - sim.stockpile.amount(&"powder"))
	_until(sim, 5 * DAY)
	check(sim.powder.count >= 3 and sim.stockpile.amount(&"powder") >= BlackPowder.KEPT, "barrels are brought there, but not the last one (%d blasts, %d left)" % [sim.powder.count, sim.stockpile.amount(&"powder")])


func _fireworks() -> void:
	var sim := _sim(8, 2)
	_build(sim, &"storehouse")
	var b := _build(sim, &"field")
	Farming.put(b, sim.building_defs[&"field"], Farming.SOWN, sim.tick)
	sim.stockpile.add(&"powder", 2)
	_until(sim, DAY * sim.calendar.days_per_season + 17 * 60 - 1)
	for i: int in 70:
		sim.step()
	var feast := sim.feast
	var today := sim.tick / DAY * DAY
	check(feast.rollers.values().has(&"powder"), "somebody goes for a barrel of powder")
	var shown := 0
	while sim.tick < today + HarvestFeast.ENDS:
		sim.step()
		shown += 1 if feast.show_since() >= 0 else 0
	check(shown == HarvestFeast.SHOW_TO - HarvestFeast.SHOW_FROM and sim.stockpile.amount(&"powder") == 1, "fireworks for %d minutes from one barrel" % shown)
	check(feast.drinks().is_empty(), "nobody drinks it")
