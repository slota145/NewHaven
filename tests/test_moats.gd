extends "res://tests/test_base.gd"
## Moats: dug by people layer by layer, filled by the sea, dry on high ground, bridges where roads cross, gaps to walls,
## stakes, filling in again, nothing built in them, ponds, and saving in the middle of it.

const W := WallSystem.Kind
const PROBLEM := RoadSystem.Problem


func run() -> void:
	_fills()
	_dry()
	_high()
	_crossing()
	_beside_walls()
	_gates()
	_by_hand()
	_stakes()
	_back()
	_keeps_off()
	_price()
	_saving()


## A meadow 2 m over the water, with the sea from z = 70.
func _flat(free := true, high := 8) -> Simulation:
	var setup := GameSetup.new()
	setup.region_size = 96
	setup.free_building = free
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, {} as Dictionary[StringName, LetterDef], defs.privileges)
	sim.region.heights.fill(sim.region.water_level + high)
	sim.region.terrain.fill(RegionMap.MEADOW)
	sim.region.crags.fill(0)
	for z: int in range(70, 96):
		for x: int in 96:
			sim.region.heights[sim.region.index(x, z)] = sim.region.water_level - 12
			sim.region.terrain[sim.region.index(x, z)] = RegionMap.WATER
	sim.region.remove_trees_in(Rect2i(0, 0, 96, 96))
	sim.paths.update_rect(Rect2i(0, 0, 96, 96))
	return sim


func _cell(sim: Simulation, x: int, z: int) -> int:
	return sim.region.index(x, z)


func _wet(sim: Simulation, x: int, z: int) -> bool:
	return sim.region.is_water(x, z)


func _fills() -> void:
	var sim := _flat()
	var p := sim.moats.plan(Vector2i(20, 40), Vector2i(20, 69), W.MOAT, 5, false, false)
	check(p.problem == PROBLEM.NONE and p.water == 2, "down to the sea it will fill (%d, %d)" % [p.problem, p.water])
	sim.moats.order(Vector2i(20, 40), Vector2i(20, 69), W.MOAT, 5, false, false)
	check(sim.moats.waiting() > 140 and not _wet(sim, 20, 50), "nothing happens before somebody digs")
	sim.moats.finish_all()
	check(_wet(sim, 20, 50) and _wet(sim, 19, 42) and _wet(sim, 21, 69), "the sea comes in")
	check(not _wet(sim, 18, 50) and sim.region.height(18, 50) == sim.region.water_level + 8 - MoatSystem.BANK, "with a bank one can climb")
	check(sim.region.height(20, 50) == sim.region.water_level - MoatSystem.WET, "a metre deep")
	check(sim.paths.is_water(_cell(sim, 20, 50)), "the ways know it")
	# another part joins it
	check(sim.moats.plan(Vector2i(24, 45), Vector2i(50, 45), W.MOAT, 5, false, false).water == 2, "a second one joins the first")
	sim.moats.order(Vector2i(24, 45), Vector2i(50, 45), W.MOAT, 5, false, false)
	sim.moats.finish_all()
	check(_wet(sim, 48, 45) and _wet(sim, 22, 45), "and the water goes on, also through the old bank")


func _dry() -> void:
	var sim := _flat()
	var p := sim.moats.plan(Vector2i(20, 30), Vector2i(50, 30), W.MOAT, 5, false, false)
	check(p.water == 1, "far from the water it stays dry for now")
	sim.moats.order(Vector2i(20, 30), Vector2i(50, 30), W.MOAT, 5, false, false)
	sim.moats.finish_all()
	check(not _wet(sim, 30, 30) and sim.region.height(30, 30) < sim.region.water_level, "deep, but dry")
	sim.moats.order(Vector2i(30, 33), Vector2i(30, 69), W.MOAT, 5, false, false)
	sim.moats.finish_all()
	check(_wet(sim, 45, 30), "a canal brings the water later")
	var pond := _flat()
	pond.moats.order(Vector2i(20, 20), Vector2i(34, 30), W.MOAT, 5, true, false)
	pond.moats.finish_all()
	check(pond.region.height(27, 25) < pond.region.water_level and pond.moats.dug.size() == 15 * 11, "a whole square can be dug as well (%d, %d)" % [pond.region.height(27, 25) - pond.region.water_level, pond.moats.dug.size()])


func _high() -> void:
	var sim := _flat(true, 30)
	check(sim.moats.plan(Vector2i(20, 40), Vector2i(20, 66), W.MOAT, 8, false, false).water == 0, "high ground stays dry")
	sim.moats.order(Vector2i(20, 40), Vector2i(20, 66), W.MOAT, 8, false, false)
	sim.moats.finish_all()
	check(sim.region.height(20, 50) == sim.region.water_level + 30 - MoatSystem.DEEP and not _wet(sim, 20, 50), "three metres deep")
	var steepest := 0
	for x: int in range(10, 32):
		steepest = maxi(steepest, absi(sim.region.height(x, 50) - sim.region.height(x + 1, 50)))
	check(steepest * RegionMap.HEIGHT_STEP <= Stroll.STEP, "the governor gets out again")
	check(not sim.paths.route(_cell(sim, 8, 50), _cell(sim, 40, 50)).is_empty(), "and everybody else")


func _crossing() -> void:
	var sim := _flat()
	sim.roads.build(Vector2i(40, 20), Vector2i(40, 60), RoadSystem.Kind.DIRT)
	var p := sim.moats.plan(Vector2i(25, 40), Vector2i(55, 40), W.MOAT, 5, false, false)
	check(p.crossing.size() == 10 and p.cost.get(&"planks", 0) == 10, "the road gets a bridge (%d)" % p.crossing.size())
	sim.moats.order(Vector2i(25, 40), Vector2i(55, 40), W.MOAT, 5, false, false)
	check(sim.roads.is_bridge(_cell(sim, 40, 40)), "at once")
	sim.moats.order(Vector2i(25, 43), Vector2i(25, 69), W.MOAT, 5, false, false)
	sim.moats.finish_all()
	check(_wet(sim, 50, 40) and _wet(sim, 40, 40), "water flows under it")
	check(not sim.paths.is_water(_cell(sim, 40, 40)) and absf(sim.roads.height_m(40, 40) - sim.region.height_m(40, 30)) < 0.3, "one walks over it level with the road")
	sim.roads.build(Vector2i(50, 30), Vector2i(50, 50), RoadSystem.Kind.DIRT)
	check(sim.roads.is_bridge(_cell(sim, 50, 40)), "a later road gets its bridge too")
	var dry := _flat(true, 30)
	dry.moats.order(Vector2i(25, 40), Vector2i(55, 40), W.MOAT, 5, false, false)
	dry.moats.finish_all()
	dry.roads.build(Vector2i(40, 30), Vector2i(40, 50), RoadSystem.Kind.DIRT)
	check(dry.roads.is_bridge(_cell(dry, 40, 40)), "also over a dry moat")


func _beside_walls() -> void:
	var sim := _flat()
	sim.walls.build(Vector2i(20, 50), Vector2i(50, 50), W.HIGH)
	sim.moats.order(Vector2i(20, 55), Vector2i(50, 55), W.MOAT, 5, false, false)
	check(sim.moats.dig.has(_cell(sim, 35, 52)), "the gap to the wall is dug as well")
	sim.moats.finish_all()
	check(sim.region.height(35, 52) < sim.region.water_level, "straight down at the wall")
	check(sim.walls.has(_cell(sim, 35, 51)) and not sim.moats.has(_cell(sim, 35, 51)), "and never under it")
	sim.walls.build(Vector2i(20, 56), Vector2i(50, 56), W.LOW)
	check(sim.walls.has(_cell(sim, 35, 56)), "a wall can stand in a moat")


func _gates() -> void:
	var sim := _flat()
	sim.walls.build(Vector2i(20, 50), Vector2i(60, 50), W.HIGH)
	sim.walls.towers.build_gate(Vector2i(40, 50), CastleTower.Form.GATE, 1, 0, true, 2)
	var t: CastleTower = sim.walls.towers.list.values()[0]
	check(sim.moats.order(Vector2i(20, 54), Vector2i(60, 54), W.MOAT, 5, false, false), "a moat before a drawbridge")
	sim.moats.order(Vector2i(25, 57), Vector2i(25, 69), W.MOAT, 5, false, false)
	sim.moats.finish_all()
	var out := Vector2i(t.place(Vector2(0, t.deep_m() + 2)))
	check(_wet(sim, out.x, out.y) and not sim.paths.is_water(_cell(sim, out.x, out.y)), "the drawbridge lies over the water")
	var foot := Vector2i(t.place(Vector2(0, t.deep_m() + 0.5)))
	check(not sim.moats.has(_cell(sim, foot.x, foot.y)) and _wet(sim, foot.x + 2, foot.y + 1), "a ledge of earth stays under the gate, and right beside it is deep water")
	var way := sim.paths.route(_cell(sim, 40, 40), _cell(sim, 40, 62))
	check(not way.is_empty() and not Array(way).any(func(cell: int) -> bool: return sim.paths.is_water(cell)), "people cross with dry feet")
	var plain := _flat()
	plain.walls.build(Vector2i(20, 50), Vector2i(60, 50), W.HIGH)
	plain.walls.towers.build_gate(Vector2i(40, 50), CastleTower.Form.GATE, 1, 0, false, 2)
	plain.moats.order(Vector2i(20, 55), Vector2i(60, 55), W.MOAT, 5, false, false)
	plain.moats.order(Vector2i(25, 58), Vector2i(25, 69), W.MOAT, 5, false, false)
	plain.moats.finish_all()
	way = plain.paths.route(_cell(plain, 40, 40), _cell(plain, 40, 64))
	check(not way.is_empty() and not Array(way).any(func(cell: int) -> bool: return plain.paths.is_water(cell)), "a gate without one gets planks over it")


func _by_hand() -> void:
	var sim := _flat()
	sim.moats.order(Vector2i(50, 56), Vector2i(50, 69), W.MOAT, 5, false, false)
	var diggers := 0
	var half := false
	for i: int in 1440 * 4:
		sim.step()
		diggers = maxi(diggers, sim.moats.jobs.size())
		half = half or sim.moats.dug.size() > 0 and sim.moats.dig.size() > 0 and not _wet(sim, 50, 57)
		if sim.moats.waiting() == 0 and sim.moats._front.is_empty():
			break
	check(diggers >= 2 and diggers <= MoatSystem.CREW, "people come with spades (%d)" % diggers)
	check(half, "it takes its time")
	check(sim.moats.waiting() == 0 and _wet(sim, 50, 57) and sim.moats.jobs.is_empty(), "until it is done (tick %d)" % sim.tick)
	check(sim.population.citizens.values().all(func(c: Citizen) -> bool: return c.cell >= 0), "and everybody is well")


func _stakes() -> void:
	var sim := _flat()
	check(sim.moats.order(Vector2i(30, 40), Vector2i(50, 40), W.STAKES, 1, false, false), "a row of stakes")
	sim.moats.finish_all()
	check(sim.moats.stakes.size() == 21, "one for every metre")
	var way := sim.paths.route(_cell(sim, 40, 35), _cell(sim, 40, 45))
	check(not way.is_empty(), "nobody is shut out")
	sim.moats.order(Vector2i(40, 40), Vector2i(40, 40), W.STAKES, 1, false, true)
	sim.moats.finish_all()
	check(sim.moats.stakes.size() < 21 and not sim.moats.stakes.has(_cell(sim, 40, 40)), "pulled out again")
	check(sim.moats.plan(Vector2i(30, 80), Vector2i(40, 80), W.STAKES, 1, false, false).problem != PROBLEM.NONE, "none in the open sea")
	sim.moats.order(Vector2i(30, 50), Vector2i(50, 50), W.MOAT, 5, false, false)
	sim.moats.order(Vector2i(30, 50), Vector2i(50, 50), W.STAKES, 1, false, false)
	sim.moats.finish_all()
	check(sim.moats.stakes.has(_cell(sim, 40, 50)), "but in a moat")


func _back() -> void:
	var sim := _flat()
	var before := sim.region.heights.duplicate()
	var ground := sim.region.terrain.duplicate()
	sim.moats.order(Vector2i(20, 50), Vector2i(20, 69), W.MOAT, 5, false, false)
	sim.moats.finish_all()
	sim.moats.order(Vector2i(20, 48), Vector2i(20, 69), W.MOAT, 8, false, true)
	check(sim.moats.fill.size() == sim.moats.dug.size(), "all of it shall go")
	for i: int in 1440 * 5:
		sim.step()
		if sim.moats.waiting() == 0:
			break
	check(sim.moats.dug.is_empty() and sim.region.heights == before and sim.region.terrain == ground, "filled in, it is a meadow as before")
	sim.moats.order(Vector2i(20, 30), Vector2i(40, 30), W.MOAT, 5, false, false)
	sim.moats.order(Vector2i(20, 30), Vector2i(40, 30), W.MOAT, 5, false, true)
	check(sim.moats.is_empty(), "before anybody has dug it is just called off")


func _keeps_off() -> void:
	var sim := _flat()
	sim.buildings.place(&"house_small", Vector2i(30, 30), 0)
	var house: Building = sim.buildings.buildings.values()[0]
	sim.moats.order(Vector2i(20, 32), Vector2i(50, 32), W.MOAT, 5, false, false)
	var near := false
	for cell: int in sim.moats.dig:
		near = near or house.rect().grow(1).has_point(Vector2i(cell % 96, floori(cell / 96.0)))
	check(sim.moats.dig.size() > 30 and not near, "not under a house")
	check(sim.buildings.check(&"house_small", Vector2i(44, 30), 0) == BuildingSystem.Problem.MOAT, "and no house in it")
	var fire := sim.routine.camp()
	@warning_ignore("integer_division")
	sim.moats.order(Vector2i(fire % 96 - 8, fire / 96), Vector2i(fire % 96 + 8, fire / 96), W.MOAT, 5, false, false)
	check(not sim.moats.has(fire), "nor under the campfire")


func _price() -> void:
	var sim := _flat(false)
	check(sim.moats.plan(Vector2i(20, 40), Vector2i(50, 40), W.MOAT, 5, false, false).cost.is_empty(), "digging costs only sweat")
	var wood := sim.stockpile.amount(&"wood")
	sim.stockpile.add(&"wood", 20)
	wood = sim.stockpile.amount(&"wood")
	check(sim.moats.order(Vector2i(30, 30), Vector2i(39, 30), W.STAKES, 1, false, false) and sim.stockpile.amount(&"wood") == wood - 5, "stakes cost wood (%d of %d)" % [sim.stockpile.amount(&"wood"), wood])


func _saving() -> void:
	var a := _flat()
	var plain := Simulation.new(defs.balance, a.setup, defs.buildings, defs.terrains, defs.names, {} as Dictionary[StringName, LetterDef], defs.privileges)
	var at := Vector2i(-1, -1)
	# on real ground
	for z: int in range(20, 80, 3):
		for x: int in range(20, 60, 3):
			if at.x < 0 and plain.moats.plan(Vector2i(x, z), Vector2i(x + 12, z), W.MOAT, 5, false, false).blocked.is_empty() and plain.moats.plan(Vector2i(x, z), Vector2i(x + 12, z), W.MOAT, 5, false, false).problem == PROBLEM.NONE:
				at = Vector2i(x, z)
	check(at.x > 0, "room for a moat")
	plain.moats.order(at, at + Vector2i(12, 0), W.MOAT, 5, false, false)
	plain.moats.order(at + Vector2i(0, 5), at + Vector2i(8, 5), W.STAKES, 1, false, false)
	for i: int in 560:
		plain.step()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(plain.to_dict()))
	var b := Simulation.new(defs.balance, a.setup, defs.buildings, defs.terrains, defs.names, {} as Dictionary[StringName, LetterDef], defs.privileges)
	b.from_dict(saved)
	check(plain.moats.dug.size() > 0, "somebody has begun (%d)" % plain.moats.dug.size())
	check(b.region.heights == plain.region.heights and b.region.terrain == plain.region.terrain, "the ground is saved")
	check(JSON.stringify(b.moats.to_dict()) == JSON.stringify(plain.moats.to_dict()), "and what is left to do")
	for i: int in 900:
		plain.step()
		b.step()
	check(b.region.heights == plain.region.heights and b.moats.dug.size() == plain.moats.dug.size(), "they dig on as if nothing had happened")
