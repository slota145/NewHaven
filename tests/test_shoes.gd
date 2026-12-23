extends "res://tests/test_base.gd"
## From hides to shoes: the tannery, the shoemaker, and people who come for a new pair themselves, a few at a time.


func run() -> void:
	_chain()
	_from_the_store()
	_worn_out()
	_saves()
	_work()


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.stockpile.add(&"bread", 900)
	return sim


func _build(sim: Simulation, id: StringName) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(9, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


## Every pair there is: made, carried, in the stock.
func _pairs(sim: Simulation, shop: Building) -> int:
	return shop.output.get(&"shoes", 0) + sim.stockpile.amount(&"shoes") + (sim.logistics.carried().get(&"shoes", 0) as int)


func _kinds(sim: Simulation) -> Array:
	return sim.chronicle.entries.map(func(e: Dictionary) -> String: return e["k"])


func _chain() -> void:
	var sim := _sim()
	_build(sim, &"storehouse")
	_build(sim, &"tannery")
	var shop := _build(sim, &"shoemaker")
	sim.stockpile.add(&"hide", 12)
	check(sim.shoes.count().x == 0, "everybody comes in old shoes")
	var most := 0
	var came := 0
	var at_shop := false
	for i: int in 1440 * 5:
		sim.step()
		var way := 0
		for c: Citizen in sim.population.citizens.values():
			if c.act == Citizen.Act.SHOES:
				way += 1 if c.walk else 0
				if c.walk == null:
					came += 1
					at_shop = at_shop or c.cell == sim.routine.door_cell(shop)
					if not sim.shoes.wears(c):
						check(false, "who stands there has the new pair on")
						return
		most = maxi(most, way)
	var n := sim.shoes.count()
	print("shod after five days: %s, spare pairs %d" % [n, _pairs(sim, shop)])
	check(n.x >= n.y - 1 and n.y >= 6, "all grown-ups have shoes (but for one who has just grown up)")
	check(came > 0 and at_shop, "they come for them to the shoemaker's")
	check(most <= ShoeSystem.AT_ONCE, "no crowd: %d at once" % most)
	check(sim.stockpile.amount(&"shoes") > 0, "what is left over goes to the store")
	check("all_shod" in _kinds(sim) and ("first_shoes_f" in _kinds(sim) or "first_shoes_m" in _kinds(sim)), "the chronicle tells it")
	for c: Citizen in sim.population.citizens.values():
		if c.stage == Citizen.Stage.CHILD and c.shoes_until:
			check(false, "children keep what they have")
	# a walk in good shoes is shorter
	var c: Citizen = sim.population.citizens.values()[0]
	var door := sim.routine.door_cell(shop)
	var way := sim.paths.route(sim.routine.camp(), door)
	check(sim.paths.walk(way, 0, sim.shoes.pace(c)).arrive_tick < sim.paths.walk(way, 0).arrive_tick or way.size() < 6, "faster in shoes")
	check(is_equal_approx(sim.shoes.pace(c), sim.balance.shoe_pace), "by as much as the balance says")


func _from_the_store() -> void:
	var sim := _sim()
	sim.stockpile.add(&"shoes", 3)
	for i: int in 1440 * 2:
		sim.step()
	check(sim.shoes.count().x == 3 and sim.stockpile.amount(&"shoes") == 0, "three pairs from the store for three people")
	check("all_shod" not in _kinds(sim), "not everybody yet")
	for i: int in 1440:
		sim.step()
	check(sim.population.count() >= 8, "without shoes everything goes on")


func _worn_out() -> void:
	var sim := _sim()
	sim.stockpile.add(&"shoes", 1)
	for i: int in 1440:
		sim.step()
	var who: Citizen = null
	for c: Citizen in sim.population.citizens.values():
		if sim.shoes.wears(c):
			who = c
	check(who != null and who.shoes_until - sim.tick > 1440 * (sim.balance.shoe_days - 5), "a pair lasts long")
	who.shoes_until = sim.tick
	check(sim.shoes.wants(who) and sim.shoes.pace(who) == 1.0, "a worn pair is no use")
	sim.stockpile.add(&"shoes", 20)
	for i: int in 1440 * 2:
		sim.step()
	check(sim.shoes.wears(who), "they come for another one")


func _saves() -> void:
	var sim := _sim()
	sim.stockpile.add(&"shoes", 20)
	var walking := false
	for i: int in 1440:
		sim.step()
		for c: Citizen in sim.population.citizens.values():
			walking = walking or (c.act == Citizen.Act.SHOES and c.walk != null)
		if walking:
			break
	check(walking, "somebody is on the way for shoes")
	var text := JSON.stringify(sim.to_dict())
	var one := _sim()
	var two := _sim()
	one.from_dict(JSON.parse_string(text))
	two.from_dict(JSON.parse_string(text))
	check(JSON.stringify(JSON.parse_string(JSON.stringify(one.to_dict()))) == JSON.stringify(JSON.parse_string(text)), "the same after loading")
	for i: int in 600:
		one.step()
		two.step()
	check(JSON.stringify(one.to_dict()) == JSON.stringify(two.to_dict()) and one.shoes.count().x > 0, "and goes on alike")
	var old: Dictionary = JSON.parse_string(text)
	old.erase("shoes")
	for c: Dictionary in old["population"]["citizens"]:
		c.erase("shoes")
	var three := _sim()
	three.from_dict(old)
	three.step()
	check(three.shoes.count().x == 0, "an old save loads")


func _shown(b: Building, p: float, what: StringName) -> int:
	return LeatherWork.things(b, p, false, 0.0).filter(func(t: Array) -> bool: return t[0] == what).size()


## What is seen in the yard is what there is, and nobody works inside a wall or a vat.
func _work() -> void:
	var b := Building.new()
	b.def_id = &"tannery"
	b.input = {&"hide": 3}
	b.output = {&"leather": 4}
	check(_shown(b, 0.1, &"hanging_hide") == 3 and _shown(b, 0.1, &"leather_sheet") == 4 and _shown(b, 0.1, &"beam_hide") == 0, "hides and leather as many as there are")
	b.cycle_active = true
	check(_shown(b, 0.1, &"beam_hide") == 1 and _shown(b, 0.6, &"soaking_hide") == 1 and _shown(b, 0.9, &"stretched_hide") == 1, "one hide: on the beam, in the vat, on the frame")
	check(LeatherWork.things(b, 0.1, true, 0.0).size() == 7, "on the way it is in the tanner's arms")
	b.def_id = &"shoemaker"
	b.input = {}
	b.output = {&"shoes": 5}
	check(_shown(b, 0.1, &"boots") == 5, "five pairs on the counter")
	for id: StringName in [&"tannery", &"shoemaker"]:
		var def: BuildingDef = defs.buildings[id]
		var walls := BuildingModels.covered(def)
		for turn: int in 2:
			for i: int in 20:
				var at := LeatherWork.place(id, turn, i / 20.0)
				var p := Vector2(at.x, at.y)
				check(Rect2(-Vector2(def.footprint) * 0.5, def.footprint).has_point(p), "on the plot")
				check(walls.grow(-0.2).has_point(p) or not walls.grow(0.2).has_point(p), "%s %d: not in a wall" % [id, turn])
				for v: Vector3 in LeatherModels.VATS if id == &"tannery" else []:
					check(p.distance_to(Vector2(v.x, v.z)) > LeatherModels.VAT + 0.15, "not in the vat")
				var pose := LeatherWork.pose(id, turn, i / 20.0, i * 0.77)
				for thing: Array in LeatherWork.in_hands(i / 20.0, pose) if LeatherWork.sits(pose) else []:
					check((thing[1] as Transform3D).origin.length() < 2.3, "within reach")
