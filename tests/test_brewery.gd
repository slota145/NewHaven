extends "res://tests/test_farming.gd"
## The house of cider and beer: two recipes, only what is left over, barrels for the feast, and how it looks.


func run() -> void:
	_two_drinks()
	_only_spare()
	_barrels()
	_no_barrels()
	_work()


func _fill(sim: Simulation, goods: Dictionary) -> void:
	for good: StringName in goods:
		sim.stockpile.add(good, int(goods[good]) - sim.stockpile.amount(good))


func _two_drinks() -> void:
	var sim := _sim(6, 0)
	_build(sim, &"storehouse")
	var b := _build(sim, &"brewery")
	_fill(sim, {&"bread": 900, &"apples": 120, &"grain": 400, &"hops": 60})
	_until(sim, DAY * 3)
	var cider: int = sim.stockpile.amount(&"cider") + b.output.get(&"cider", 0)
	var beer: int = sim.stockpile.amount(&"beer") + b.output.get(&"beer", 0)
	check(cider >= 4 and beer >= 4, "both drinks are made by turns (%d cider, %d beer)" % [cider, beer])
	check(sim.stockpile.amount(&"cider") > 0 and sim.stockpile.amount(&"beer") > 0, "somebody takes the kegs to a store")
	check(not sim.balance.foods.has(&"cider") and not sim.balance.foods.has(&"beer"), "a drink is no meal")
	check(sim.balance.trade_values.get(&"cider", 0) > 2 * int(sim.balance.trade_values[&"apples"]) and sim.balance.trade_values.get(&"beer", 0) > int(sim.balance.trade_values[&"grain"]) + int(sim.balance.trade_values[&"hops"]),
		"and is worth more than what it is made of")


func _only_spare() -> void:
	var sim := _sim(8, 0)
	_build(sim, &"storehouse")
	var b := _build(sim, &"brewery")
	var def: BuildingDef = sim.building_defs[&"brewery"]
	var kept := ceili(sim.food.daily_need() * LogisticsSystem.KEEP_GRAIN_DAYS)
	_fill(sim, {&"bread": 0, &"berries": 0, &"apples": 12, &"grain": kept, &"hops": 60})
	check(sim.logistics.to_spare(def, &"grain") == 0 and sim.logistics.to_spare(def, &"apples") == 0, "nothing to spare while people need it")
	check(sim.logistics.to_spare(sim.building_defs[&"mill"], &"grain") == kept, "a mill may take all of it")
	_fill(sim, {&"grain": kept + 7})
	check(sim.logistics.to_spare(def, &"grain") == 7, "a brewery takes what is above the reserve")
	_fill(sim, {&"grain": kept})
	var least := kept
	for i: int in DAY:
		sim.step()
		least = mini(least, sim.stockpile.amount(&"grain"))
	check(least == kept and b.input.get(&"grain", 0) == 0, "and nobody carries bread grain away to it")


func _barrels() -> void:
	var sim := _harvest_day()
	_fill(sim, {&"cider": 30, &"beer": 5})
	while sim.feast.place < 0 and sim.tick < DAY * 12:
		sim.step()
	var feast := sim.feast
	check(feast.rollers.size() == 2, "two grown-ups go for barrels")
	for id: int in feast.rollers:
		check(sim.population.citizens[id].stage == Citizen.Stage.ADULT and HarvestFeast.role(feast.guests[id]) != HarvestFeast.Role.MUSIC, "no child and nobody who plays")
	var rolled := false
	var held := true
	var saved: Simulation = null
	while not feast.begun or sim.calendar.minute_of_day(sim.tick) < 21 * 60 + 50:
		sim.step()
		if saved:
			saved.step()
		var on_way := 0
		for c: Citizen in sim.population.citizens.values():
			if c.errand in HarvestFeast.DRINKS:
				on_way += c.errand_n
				rolled = rolled or c.walk != null
		var there := 0
		for good: StringName in feast.barrels:
			there += feast.barrels[good]
		held = held and sim.stockpile.amount(&"cider") + sim.stockpile.amount(&"beer") + on_way + there == 35
		if saved == null and on_way:
			saved = _copy(sim)
	check(rolled and held, "somebody rolls each barrel all the way, nothing appears or gets lost")
	check(feast.barrels.get(&"cider", 0) == HarvestFeast.BARREL and feast.barrels.get(&"beer", 0) == 5, "both barrels stand there (%s)" % feast.barrels)
	check(saved != null and _same(sim, saved), "a game saved while a barrel rolls goes on the same")
	_until(sim, (sim.tick / DAY + 1) * DAY + 9 * 60)
	check(feast.barrels.is_empty() and sim.stockpile.amount(&"cider") == 22 and sim.stockpile.amount(&"beer") == 0, "in the morning the barrels are empty")
	# somebody who is to roll a barrel has glass for a window in the hands
	var busy := _harvest_day()
	_fill(busy, {&"cider": 30})
	while busy.feast.place < 0:
		busy.step()
	var one := busy.population.citizens[busy.feast.rollers.keys()[0]]
	one.errand = &"glass"
	one.errand_n = 2
	check(not busy.feast.brings(one) and one.errand == &"glass" and busy.feast.barrels.is_empty(), "glass does not become cider")
	# the feast is called off while somebody has a barrel
	var off := _harvest_day()
	_fill(off, {&"cider": 30})
	var with: Citizen = null
	while with == null and off.tick < DAY * 12:
		off.step()
		for c: Citizen in off.population.citizens.values():
			if c.errand == &"cider":
				with = c
	off.feast._clear()
	for i: int in 200:
		off.step()
	check(with != null and with.errand == &"" and off.stockpile.amount(&"cider") == 30, "a barrel nobody needs goes back")


func _no_barrels() -> void:
	var sim := _harvest_day()
	while sim.feast.place < 0 and sim.tick < DAY * 12:
		sim.step()
	check(sim.feast.rollers.is_empty() and sim.feast.guests.size() >= 10, "without drinks they come all the same")


func _harvest_day() -> Simulation:
	var sim := _sim(8, 4)
	_build(sim, &"storehouse")
	var b := _build(sim, &"field")
	Farming.put(b, sim.building_defs[&"field"], Farming.SOWN, sim.tick)
	_until(sim, DAY * sim.calendar.days_per_season + 17 * 60 - 1)
	return sim


## Those who work there keep to the yard, move without jumps while they roll or walk, and the bars are where the hands are.
func _work() -> void:
	var ok := true
	var walls := Rect2(-6.2, -5.2, 8.0, 4.2)
	for beer: bool in [false, true]:
		var last := [Vector3.ZERO, Vector3.ZERO]
		for i: int in 1000:
			var p := i / 1000.0
			for turn: int in 2:
				var at := BreweryWork.place(turn, p, beer)
				ok = ok and absf(at.x) < 6.4 and absf(at.y) < 5.4 and not walls.has_point(Vector2(at.x, at.y)) and Vector2(at.x - BreweryModels.MILL.x, at.y - BreweryModels.MILL.z).length() > 1.05
				var pose := BreweryWork.pose(turn, p, i * 0.1, beer)
				var from: Vector3 = last[turn]
				if i and (floori(pose) == BreweryWork.ROLL or floori(pose) == BreweryWork.WALK) and p < BreweryWork.MILLED or i and p > BreweryWork.PRESSED + 0.01 and turn == 0:
					ok = ok and Vector2(at.x - from.x, at.y - from.y).length() < 0.12
				last[turn] = at
	check(ok, "everybody stays in the yard, outside the walls and the mill")
	var hands := true
	for i: int in 20:
		var at := BreweryWork.on_round(i * 0.02)
		var ahead := Vector2(at.x, at.y) + Vector2(sin(deg_to_rad(at.z)), cos(deg_to_rad(at.z))) * 0.5
		var a := BreweryWork.angle(i * 0.02) + BreweryWork.BAR_AHEAD
		var bar := Vector2(BreweryModels.MILL.x, BreweryModels.MILL.z) + Vector2(cos(a), sin(a)) * 1.55
		hands = hands and ahead.distance_to(bar) < 0.2
	check(hands, "the hands hold the bar of the mill")
	var apart := true
	for k: int in BreweryWork.ON_RACK:
		for beer: bool in [false, true]:
			var at := BreweryWork.on_rack(k, beer)
			apart = apart and at.z < 4.95 and (k == 0 or at.distance_to(BreweryWork.on_rack(k - 1, beer)) > BreweryWork.CASK_R * 2.0)
	check(apart, "every barrel has its place on the racks")
