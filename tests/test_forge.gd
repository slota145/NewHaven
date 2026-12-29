extends "res://tests/test_sea_trade.gd"
## The forge: tools that speed up workshops once they are there, fittings that make room in a ship, and horses that are led
## there to be shod. Nothing is any worse without it.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_uses()
	_places()
	_horse_moves()
	_chain()
	_shoes()
	_ship()


func _uses() -> void:
	var def: BuildingDef = defs.buildings[&"forge"]
	check(def.land == &"" and def.recipe_outputs.has(&"tools") and def.second_outputs.has(&"fittings"), "tools and fittings, in every land")
	var values: Dictionary[StringName, int] = defs.balance.trade_values
	for good: StringName in [&"tools", &"fittings"]:
		check(defs.merchants.values().any(func(m: MerchantDef) -> bool: return m.wants.has(good)), "a merchant buys %s" % good)
		check(defs.letters.values().any(func(l: LetterDef) -> bool: return l.wants.has(good)), "somebody writes for %s" % good)
		check(2 * values[good] > 2 * values[&"iron"] + values[&"wood"], "%s are worth more than iron" % good)
	for id: StringName in ToolKits.USERS:
		check(defs.buildings.has(id), "%s can have tools" % id)


## Nobody stands in the hearth, in a wall or on the anvil; the poses exist.
func _places() -> void:
	var def: BuildingDef = defs.buildings[&"forge"]
	var lot := Rect2(-Vector2(def.footprint) * 0.5, Vector2(def.footprint))
	var solid: Array[Rect2] = [ForgeModels.HOUSE, ForgeModels.HEARTH.grow(0.15), ForgeModels.TABLE, Rect2(ForgeModels.ANVIL.x - 0.3, ForgeModels.ANVIL.z - 0.3, 0.6, 0.6), Rect2(ForgeModels.BARREL.x - 0.3, ForgeModels.BARREL.z - 0.3, 0.6, 0.6)]
	var wrong := ""
	var spots: Array[Vector3] = [ForgeWork.AT_HOOF, ForgeWork.AT_HEAD]
	for turn: int in 2:
		for i: int in 400:
			var p := i / 400.0
			var pose := ForgeWork.pose(turn, p, i * 0.37)
			if pose >= ForgeWork.LAST:
				wrong = "pose %.1f" % pose
			spots.append(ForgeWork.place(turn, p))
	for at: Vector3 in spots:
		var here := Vector2(at.x, at.y)
		if not lot.has_point(here) or solid.any(func(r: Rect2) -> bool: return r.has_point(here)):
			wrong = "at %s" % at
	check(wrong == "", "places %s" % wrong)
	for corner: Vector2 in [Vector2(-0.85, -0.3), Vector2(1.4, 0.3)]:
		check(lot.has_point(ForgeModels.HORSE + corner), "the horse stands in the yard")


func _horse_moves() -> void:
	var most := 0.0
	var last := ForgeWork.head(0.0, true, 0.0)
	for i: int in range(1, 2000):
		var now := ForgeWork.head(i / 2000.0, true, i / 100.0)
		most = maxf(most, now.distance_to(last))
		last = now
	check(most < 0.05, "the head never jumps (%.3f)" % most)
	check(ForgeWork.lifted(0.0) == 0.0 and ForgeWork.lifted(0.5) == 1.0 and ForgeWork.lifted(1.0) == 0.0, "a hoof is lifted and put down")
	check(ForgeWork.hat_state(1.0, false) == 0 and ForgeWork.hat_state(0.7, true) == 1 and ForgeWork.hat_state(1.0, true) == 2, "a hat hangs, is chewed and is gone")


func _build(sim: Simulation, id: StringName) -> Building:
	var size := sim.region.size
	@warning_ignore("integer_division")
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	for r: int in range(8, 70, 3):
		for x: int in range(-r, r + 1, 3):
			for side: int in [-1, 1]:
				var at := camp + Vector2i(x, side * r)
				if sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE:
					var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, 0)]
					sim.scheduler.cancel(b.finish_event)
					sim.buildings._on_finished({"data": {"id": b.id}})
					return b
	check(false, "no place for %s" % id)
	return null


func _chain() -> void:
	var sim := _sim()
	var forge := _build(sim, &"forge")
	var saw := _build(sim, &"sawmill")
	if forge == null or saw == null:
		return
	sim.stockpile.add(&"wood", 150)
	sim.stockpile.add(&"iron", 40)
	sim.stockpile.add(&"bread", 300)
	check(not sim.tool_kits.sharp(saw.id) and sim.tool_kits.extra(saw, 2) == 0, "without new tools the work goes as always")
	for i: int in 5 * DAY:
		sim.step()
		if sim.tool_kits.sharp(saw.id):
			break
	check(sim.tool_kits.sharp(saw.id), "a set of tools was carried to the sawmill")
	check(saw.input.get(&"tools", 0) == 0, "and is in use")
	var extra := 0
	for i: int in 100:
		sim.tick += 1
		extra += sim.tool_kits.extra(saw, 2)
	sim.tick -= 100
	check(extra == 40, "a fifth more is done (%d of 200)" % extra)
	check(_again(sim).tool_kits.sharp(saw.id), "that is saved")
	for i: int in 3 * DAY:
		sim.step()
	print("eight days: tools %d, fittings %d" % [sim.stockpile.amount(&"tools"), sim.stockpile.amount(&"fittings")])
	check(sim.stockpile.amount(&"fittings") > 0, "fittings are made by turns")
	sim.tool_kits.until[saw.id] = sim.tick
	check(not sim.tool_kits.sharp(saw.id), "they wear out")
	check(_until(sim, func() -> bool: return sim.tool_kits.sharp(saw.id), 3), "and a new set comes")


func _shoes() -> void:
	var sim := _sim()
	var forge := _build(sim, &"forge")
	var shed := _build(sim, &"cart_shed")
	if forge == null or shed == null:
		return
	sim.stockpile.add(&"bread", 300)
	sim.stockpile.add(&"wood", 40)
	var shoes := sim.horse_shoes
	for i: int in DAY:
		sim.step()
	check(shoes.visits.is_empty() and shoes.riders.size() == sim.workforce.workers_of(shed.id).size(), "no iron, no visit; every driver has a horse")
	var driver := sim.workforce.workers_of(shed.id)[0]
	check(shoes.pace(driver) == 1.0, "and the cart is as fast as ever")
	sim.stockpile.add(&"iron", 40)
	check(_until(sim, func() -> bool: return not shoes.visits.is_empty(), 3), "a horse is led to the forge")
	if shoes.visits.is_empty():
		return
	var again := _again(sim)
	check(_until(again, func() -> bool: return not again.horse_shoes.until.is_empty(), 1), "a save on the way goes on")
	check(_until(sim, func() -> bool: return shoes.visits.values().any(func(v: HorseShoes.Visit) -> bool: return v.since >= 0), 1), "a smith comes to it")
	var visit := shoes.at_forge(forge.id)
	if visit == null:
		return
	check(shoes.busy(forge.id) == 1 and shoes.job_of(visit.smith) == visit, "and is busy with it")
	again = _again(sim)
	check(again.horse_shoes.busy(forge.id) == 1, "that is saved")
	var k := HorseShoes.key(visit.shed, visit.horse)
	var stays := true
	for i: int in HorseShoes.WORK + 30:
		if visit.shod:
			break
		var smith: Citizen = sim.population.citizens[visit.smith]
		stays = stays and smith.act == Citizen.Act.WORK and smith.walk == null
		sim.step()
	check(stays, "the smith does not leave a hoof in the air")
	check(visit.shod and shoes.until.get(k, 0) > sim.tick + HorseShoes.LASTS - 60, "new shoes for half a year")
	check(_until(sim, func() -> bool: return shoes.visits.values().find(visit) < 0, 1), "and home again")
	var with := 0
	var most := 0
	for i: int in 3 * DAY:
		sim.step()
		most = maxi(most, shoes.visits.size())
	for c: Citizen in sim.workforce.workers_of(shed.id):
		with += 1 if shoes.pace(c) == HorseShoes.FASTER else 0
	check(with == sim.workforce.workers_of(shed.id).size() and most <= 1, "all of them have shoes, one after the other (%d)" % with)
	check(shoes.visits.is_empty(), "and nobody goes for more")
	var other := HorseShoes.name_of(shed.id, 0)
	check(other != "" and other != HorseShoes.name_of(shed.id, 1), "every horse has a name (%s, %s)" % [other, HorseShoes.name_of(shed.id, 1)])


func _ship() -> void:
	var sim := _sim()
	var yard := _yard(sim)
	_pier(sim, yard)
	yard.order = null
	sim.submit(OrderShipCommand.new(yard.id, "Grosik", false, &"cog"))
	sim.step()
	var boat := _launch(sim, yard)
	var job := sim.fitting
	var hold: int = defs.ships[&"cog"].hold
	check(job.hold(boat) == hold and defs.ships[&"cutter"].fittings == 0, "a ship without fittings holds what it always did")
	sim.stockpile.add(&"fittings", job.needs(boat) + 2)
	check(_until(sim, func() -> bool: return job.ship == boat.id, 4), "two sailors go for fittings")
	var both := false
	for i: int in 2 * DAY:
		sim.step()
		both = both or job.ship and sim.tarring.ship
		if boat.fitted:
			break
	check(boat.fitted and not both, "they are nailed on")
	check(job.hold(boat) == roundi(hold * HullFitting.ROOMIER) and sim.fleet.trade.hold_of(boat) == job.hold(boat), "and more fits in (%d)" % job.hold(boat))
	check(sim.stockpile.amount(&"fittings") == 2, "just as many as it takes")
	for i: int in 2 * DAY:
		sim.step()
	check(sim.stockpile.amount(&"fittings") == 2 and _again(sim).fleet.boats[boat.id].fitted, "once for good, also after a save")
