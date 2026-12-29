extends "res://tests/test_sea_trade.gd"
## The treasure of a stony land: ore from a mine that never runs dry, iron from it at the iron works, and what iron is good for.
## And the people there: nobody walks through the furnace or the rock, and what they push stays on the ground.


func run() -> void:
	_land()
	_chain()
	_coal()
	_uses()
	_places()
	_smooth()


func _land() -> void:
	var sim := _sim()
	for id: StringName in [&"ore_mine", &"iron_works"]:
		var def: BuildingDef = defs.buildings[id]
		sim.gifts.land = &"stony"
		check(sim.gifts.allows(def), "%s stands in a stony land" % id)
		sim.gifts.land = &"plain"
		check(not sim.gifts.allows(def), "%s nowhere else" % id)
	check(LandGifts.treasure_of(&"stony") == &"ore", "ore is the treasure of a stony land")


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
	sim.gifts.land = &"stony"
	var mine := _build(sim, &"ore_mine")
	var works := _build(sim, &"iron_works")
	if mine == null or works == null:
		return
	sim.stockpile.add(&"wood", 60)
	sim.stockpile.add(&"bread", 200)
	for i: int in 4 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
	var ore: int = sim.stockpile.amount(&"ore") + mine.output.get(&"ore", 0) + works.input.get(&"ore", 0)
	var iron: int = sim.stockpile.amount(&"iron") + works.output.get(&"iron", 0)
	print("four days: %d ore left, %d iron" % [ore, iron])
	check(iron >= 6, "iron from ore and wood in four days (%d)" % iron)


## On charcoal there is more iron, and without any it goes on with wood.
func _coal() -> void:
	var def: BuildingDef = defs.buildings[&"iron_works"]
	check(def.recipe_inputs.has(&"wood") and def.second_inputs.has(&"coal") and not def.second_inputs.has(&"wood"), "wood or charcoal")
	check(def.second_outputs[&"iron"] > def.recipe_outputs[&"iron"], "charcoal gives more")
	check((defs.buildings[&"tar_yard"] as BuildingDef).recipe_outputs.get(&"coal", 0) > 0, "and comes from the tar yard")


func _uses() -> void:
	var buyers := {}
	for id: StringName in defs.merchants:
		for good: StringName in (defs.merchants[id] as MerchantDef).wants:
			buyers[good] = buyers.get(good, 0) + 1
	for good: StringName in [&"ore", &"iron", &"coal"]:
		check(buyers.get(good, 0) > 0, "a merchant buys %s" % good)
		check(defs.letters.values().any(func(l: LetterDef) -> bool: return l.wants.has(good)), "somebody writes for %s" % good)
	var values: Dictionary[StringName, int] = defs.balance.trade_values
	var spent: int = 4 * values[&"ore"] + 2 * values[&"wood"]
	check(3 * values[&"iron"] > spent, "iron is worth more than what it is made of (%d)" % spent)


## Everybody stays on the plot and out of what is solid; the poses exist.
func _places() -> void:
	for id: StringName in [&"ore_mine", &"iron_works"]:
		var def: BuildingDef = defs.buildings[id]
		var lot := Rect2(-Vector2(def.footprint) * 0.5, Vector2(def.footprint))
		var wrong := ""
		for turn: int in 2:
			for i: int in 400:
				var p := i / 400.0
				var at := LeatherWork.place(id, turn, p)
				var here := Vector2(at.x, at.y)
				var pose := LeatherWork.pose(id, turn, p, i * 0.37)
				if not lot.has_point(here) or pose >= IronWork.LAST:
					wrong = "%d at %.2f: %s, pose %.1f" % [turn, p, at, pose]
				if id == &"iron_works" and here.distance_to(IronModels.FURNACE) < 1.75:
					wrong = "in the furnace at %.2f" % p
				if id == &"ore_mine" and at.y < MineModels.FRONT and absf(at.x - MineModels.MOUTH) > MineModels.HALF:
					wrong = "in the rock at %.2f" % p
		check(wrong == "", "%s: places %s" % [id, wrong])


## The cart, the barrow and the floor under it move without jumps.
func _smooth() -> void:
	var cart := 0.0
	var climb := 0.0
	var last := MineWork.on_rails(0.0)
	var up := IronModels.floor_at(Vector2(IronWork.LANE, IronWork.FOOT))
	for i: int in range(1, 4000):
		var p := i / 4000.0
		var z := MineWork.on_rails(p)
		cart = maxf(cart, absf(z - last))
		last = z
		if p < IronWork.DOWN:
			var at := IronWork.with_barrow(p)
			var h := IronModels.floor_at(Vector2(at.x, at.y))
			climb = maxf(climb, absf(h - up))
			up = h
	check(cart < 0.02 and climb < 0.03, "no jumps (%.3f, %.3f)" % [cart, climb])
	check(is_equal_approx(IronModels.floor_at(Vector2(2.9, -3.75)), IronModels.UP), "the landing is up at the door")
	check(IronModels.floor_at(Vector2(0, 4)) == BuildingModels.FLOOR_Y, "and the yard is down")
