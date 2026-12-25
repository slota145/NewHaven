extends "res://tests/test_base.gd"
## The Book of Privileges: what is sent for it sails in instalments and never gets lost, a privilege opens new limits
## and closes nothing, turning to another page keeps what has sailed, letters go first, saving, older games.

const DAY := GameCalendar.MINUTES_PER_DAY
const QUAY_HIGH := RoadSystem.Kind.QUAY_HIGH


func run() -> void:
	_definitions()
	_nothing_closed()
	_instalments()
	_pages()
	_limits()
	_sandbox()
	_save()


func _sim(world_seed := 1234, free := false) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = world_seed
	setup.region_size = 128
	setup.starting_families = 8
	setup.starting_children = 0
	setup.starting_goods[&"bread"] = 3000
	setup.starting_goods[&"stone"] = 2000
	setup.starting_goods[&"planks"] = 400
	setup.free_building = free
	var letters: Dictionary[StringName, LetterDef] = defs.letters
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, letters, defs.privileges)


func _shore(sim: Simulation) -> Vector2i:
	var shape := RegionShape.new(sim.world_seed, sim.region.size, sim.region.version)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not sim.region.is_water(x, z + 1):
		z += 1
	return Vector2i(x, z)


func _quay(sim: Simulation) -> void:
	var at := _shore(sim)
	sim.setup.free_building = true
	sim.roads.build(at + Vector2i(-7, -1), at + Vector2i(7, 15), QUAY_HIGH)
	sim.setup.free_building = false


func _until(sim: Simulation, what: Callable, days := 8) -> bool:
	for i: int in days * DAY:
		if what.call():
			return true
		sim.step()
	return false


## Everywhere a good can be on its way for the book.
func _all(sim: Simulation, good: StringName) -> int:
	var n: int = sim.stockpile.amount(good) + sim.logistics.carried().get(good, 0) + sim.letters.quay.get(good, 0)
	if sim.letters.loading and sim.letters.loading["good"] == good:
		n += sim.letters.loading["n"]
	for id: StringName in sim.privileges.orders:
		n += sim.privileges.orders[id].sent.get(good, 0)
	return n


func _definitions() -> void:
	var tabs: Dictionary[StringName, int] = {}
	var ready := 0
	for id: StringName in defs.privileges:
		var p: PrivilegeDef = defs.privileges[id]
		tabs[p.tab] = tabs.get(p.tab, 0) + 1
		check(p.place.x in [0, 1, 2] and p.place.y in [0, 1, 2], "%s has its place" % id)
		for other: StringName in defs.privileges:
			check(other == id or defs.privileges[other].tab != p.tab or defs.privileges[other].place != p.place, "%s is not on %s" % [id, other])
		for other: StringName in p.needs:
			check(defs.privileges[other].place.x < p.place.x, "%s comes after %s" % [id, other])
		if p.planned:
			continue
		ready += 1
		check(p.cost.has(&"gold") and p.cost.size() == 4, "%s costs goods and gold" % id)
		var goods := 0
		for good: StringName in p.cost:
			goods += p.cost[good] * defs.balance.trade_values[good] if good != &"gold" else 0
		check(goods > p.cost[&"gold"] * defs.balance.trade_values[&"gold"], "%s: most of the price is in goods" % id)
	check(tabs.size() == 5 and ready == 4, "five parts, four privileges ready (%d)" % ready)


func _nothing_closed() -> void:
	var sim := _sim()
	var plain := Simulation.new(defs.balance, defs.setup(&"normal"), defs.buildings, defs.terrains, defs.names)
	for s: Simulation in [sim, plain]:
		check(is_equal_approx(s.roads.harbour_depth(), 8.0), "the harbour as deep as before")
		check(s.buildings.most_cells(defs.building(&"field")) == 400, "fields as large as before")
	sim.privileges.choose(&"ship_plan")
	check(sim.privileges.chosen == &"", "what needs another privilege waits")
	sim.privileges.choose(&"extensions")
	check(sim.privileges.chosen == &"", "nobody pays for a promise")


func _instalments() -> void:
	var sim := _sim()
	_quay(sim)
	sim.letters.past.append(&"king_first")
	sim.submit(PrivilegeCommand.new(&"big_fields"))
	sim.stockpile.amounts[&"planks"] = 20
	var stone := _all(sim, &"stone")
	check(_until(sim, func() -> bool: return sim.harbour.ship != null and sim.harbour.moored()), "a ship")
	var l := sim.privileges.order()
	check(l != null and l.sent.is_empty(), "nothing counts before a ship takes it")
	check(_until(sim, func() -> bool: return sim.harbour.ship == null, 4), "the ship leaves")
	# the first ship also brings some planks
	check(l.sent.get(&"planks", 0) in range(20, 60) and l.sent.get(&"stone", 0) == 40 and l.sent.get(&"bread", 0) == 40, "the first instalment: %s" % l.sent)
	var gifts: int = _all(sim, &"stone") - stone
	check(gifts == 0 or gifts == 40, "no stone got lost, but for the gift of the first ship (%d)" % gifts)
	check(sim.privileges.progress(&"big_fields") > 0.3 and sim.privileges.progress(&"big_fields") < 0.95 and &"big_fields" not in sim.privileges.granted, "part of the way")
	sim.stockpile.add(&"planks", 100)
	sim.stockpile.add(Letters.GOLD, 15)
	check(_until(sim, func() -> bool: return &"big_fields" in sim.privileges.granted, 9), "the second ship brings the seal")
	check(sim.privileges.chosen == &"" and sim.stockpile.amount(Letters.GOLD) == 0, "the gold is paid (%d left)" % sim.stockpile.amount(Letters.GOLD))
	check(_until(sim, func() -> bool: return sim.letters.quay.is_empty(), 2), "nothing is left on the quay")


func _pages() -> void:
	var sim := _sim()
	_quay(sim)
	sim.letters.past.append(&"king_first")
	var stone := _all(sim, &"stone")
	sim.privileges.choose(&"deep_harbour")
	_until(sim, func() -> bool: return sim.harbour.ship != null and sim.harbour.moored())
	_until(sim, func() -> bool: return sim.privileges.order().sent.get(&"stone", 0) >= 30 and not sim.letters.loading.is_empty(), 2)
	var sent: int = sim.privileges.orders[&"deep_harbour"].sent[&"stone"]
	sim.privileges.choose(&"big_fields")
	for i: int in 20:
		sim.step()
	check(sim.privileges.orders[&"deep_harbour"].sent[&"stone"] == sent, "another page: what has sailed stays counted (%d)" % sent)
	check(_until(sim, func() -> bool: return sim.privileges.orders[&"big_fields"].missing(&"stone") == 0, 2), "and the new one is loaded")
	check(sim.privileges.orders[&"big_fields"].sent[&"stone"] == 40, "not more than it asks for")
	sim.privileges.stop()
	_until(sim, func() -> bool: return sim.letters.quay.is_empty() and sim.logistics.hauls.is_empty() and sim.harbour.ship == null, 4)
	check(sim.letters.quay.is_empty(), "stopped: the quay is cleared")
	var gifts := _all(sim, &"stone") - stone
	check(gifts == 0 or gifts == 40, "and no stone got lost (%d)" % gifts)
	# an accepted letter goes first
	sim.privileges.choose(&"deep_harbour")
	sim.letters.list.clear()
	sim.letters._write(defs.letters[&"king_families"])
	sim.letters.accept(sim.letters.list[0].id)
	check(sim.letters.orders().size() == 2 and sim.letters.orders()[0] == sim.letters.list[0], "letters before the book")
	sim.letters.put(&"stone", 10)
	check(sim.letters.waiting(sim.letters.list[0], &"stone") == 10 and sim.letters.waiting(sim.privileges.order(), &"stone") == 0, "also on the quay")


func _limits() -> void:
	var sim := _sim(1234, true)
	var at := _shore(sim)
	var far := sim.roads.plan(at + Vector2i(-2, 0), at + Vector2i(2, 60), QUAY_HIGH)
	sim.privileges.grant(&"deep_harbour")
	var further := sim.roads.plan(at + Vector2i(-2, 0), at + Vector2i(2, 60), QUAY_HIGH)
	check(far.problem == RoadSystem.Problem.TOO_DEEP and far.depth <= 8.0, "without the privilege it is too deep there")
	check(further.depth > 8.0 and further.problem == RoadSystem.Problem.NONE, "quays reach deeper: %.1f m" % further.depth)
	check(sim.roads.build(at + Vector2i(-2, 0), at + Vector2i(2, 60), QUAY_HIGH) and sim.harbour.berth() != null, "and ships can moor there")
	check(sim.buildings.most_cells(defs.building(&"field")) == 400, "one privilege does not open another")
	sim.privileges.grant(&"big_fields")
	check(sim.buildings.most_cells(defs.building(&"field")) == 800 and sim.buildings.most_cells(defs.building(&"garden")) == 800, "fields and gardens twice as large")
	check(sim.buildings.most_cells(defs.building(&"sheep_pasture")) == 400, "pastures as before")
	var best: FieldPlan = null
	for z: int in range(0, 100, 4):
		for x: int in range(0, 88, 4):
			var p := sim.buildings.plan_field(&"field", FieldPlan.rect_cells(Rect2i(x, z, 40, 20), 128))
			if best == null or p.cells.size() > best.cells.size():
				best = p
	check(best.cells.size() > 400 and best.problem == BuildingSystem.Problem.NONE, "a field of %d m²" % best.cells.size())
	check(sim.buildings.place_field(&"field", best.cells) > 0, "can be laid out")


func _sandbox() -> void:
	var sim := _sim(1234, true)
	sim.submit(PrivilegeCommand.new(&"deep_harbour"))
	sim.step()
	check(&"deep_harbour" in sim.privileges.granted, "for free where everything is free")


func _save() -> void:
	var a := _sim()
	_quay(a)
	a.privileges.grant(&"deep_harbour")
	a.privileges.choose(&"big_fields")
	_until(a, func() -> bool: return a.harbour.ship != null and a.harbour.moored())
	for part: int in 3:
		for i: int in 70:
			a.step()
		var state := JSON.stringify(a.to_dict())
		var b := _sim(77)
		b.from_dict(JSON.parse_string(state))
		var c := _sim(77)
		c.from_dict(JSON.parse_string(state))
		check(b.privileges.chosen == &"big_fields", "the same page")
		check(is_equal_approx(b.roads.harbour_depth(), 12.0) and b.privileges.granted == a.privileges.granted, "with its seals")
		check(b.privileges.order() != null and b.privileges.order().sent == a.privileges.order().sent, "and what has sailed: %s" % a.privileges.order().sent)
		for i: int in 400:
			b.step()
			c.step()
		check(JSON.stringify(b.to_dict()) == JSON.stringify(c.to_dict()), "goes on the same after loading")
	var old: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	old.erase("privileges")
	var d := _sim(77)
	d.from_dict(old)
	check(d.privileges.granted.is_empty() and d.privileges.available(&"deep_harbour"), "an older game starts with an empty book")
