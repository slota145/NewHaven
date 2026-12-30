extends "res://tests/test_base.gd"
## Letters from the Old Continent: they come by ship, people carry the goods to the quay, sailors load them, the
## reward comes ashore, nothing gets lost on the way or by saying no, nobody goes hungry for a king, saving.

const DAY := GameCalendar.MINUTES_PER_DAY
const QUAY_HIGH := RoadSystem.Kind.QUAY_HIGH
const PIER_HIGH := RoadSystem.Kind.PIER_HIGH


func run() -> void:
	_definitions()
	_first_letter()
	_parts()
	_drop()
	_hunger()
	_families()
	_pier()
	_save()


func _sim(world_seed := 1234, with_letters := true) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = world_seed
	setup.region_size = 128
	setup.starting_families = 6
	setup.starting_children = 0
	setup.starting_goods[&"bread"] = 3000
	setup.starting_goods[&"wood"] = 200
	setup.free_building = true
	var letters: Dictionary[StringName, LetterDef] = {}
	if with_letters:
		letters = defs.letters
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, letters)


func _shore(sim: Simulation) -> Vector2i:
	var shape := RegionShape.of(sim.region)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not sim.region.is_water(x, z + 1):
		z += 1
	return Vector2i(x, z)


func _quay(sim: Simulation) -> void:
	var at := _shore(sim)
	sim.roads.build(at + Vector2i(-7, -1), at + Vector2i(7, 15), QUAY_HIGH)


func _steps(sim: Simulation, n: int) -> void:
	for i: int in n:
		sim.step()


func _until(sim: Simulation, what: Callable, days := 8) -> bool:
	for i: int in days * DAY:
		if what.call():
			return true
		sim.step()
	return false


func _with_letter(sim: Simulation) -> Letter:
	_quay(sim)
	_until(sim, func() -> bool: return not sim.letters.list.is_empty())
	return sim.letters.list[0] if not sim.letters.list.is_empty() else null


## A letter with exactly these wishes.
func _ask(sim: Simulation, wants: Dictionary, reward: Dictionary, families := 0) -> Letter:
	var l := Letter.new()
	l.id = 100 + sim.letters.list.size()
	l.def_id = &"king_throne"
	l.wants.assign(wants)
	l.reward.assign(reward)
	l.families = families
	l.state = Letter.State.ACCEPTED
	sim.letters.list.append(l)
	return l


## Wood wherever it is: in the stock, in hands, on the quay, being loaded, on ships.
func _all(sim: Simulation, good: StringName) -> int:
	var n: int = sim.stockpile.amount(good) + sim.logistics.carried().get(good, 0) + sim.letters.quay.get(good, 0)
	if sim.letters.loading and sim.letters.loading["good"] == good:
		n += sim.letters.loading["n"]
	for l: Letter in sim.letters.list:
		n += l.sent.get(good, 0)
	return n


func _definitions() -> void:
	var first := 0
	var writers: Dictionary[StringName, bool] = {}
	for id: StringName in defs.letters:
		var l: LetterDef = defs.letters[id]
		first += 1 if l.first else 0
		writers[l.writer] = true
		check(l.text.length() > 40 and l.text.length() < 190 and l.thanks.length() > 20, "%s has something to say (%d)" % [id, l.text.length()])
	check(first == 1 and writers.size() == 8 and defs.letters.size() >= 20, "letters: %d from %d people" % [defs.letters.size(), writers.size()])
	var plain := _sim(1234, false)
	_quay(plain)
	check(not _until(plain, func() -> bool: return not plain.letters.list.is_empty(), 3), "without definitions nobody writes")


func _first_letter() -> void:
	var sim := _sim()
	var l := _with_letter(sim)
	check(l != null and l.def_id == &"king_first" and l.state == Letter.State.SEALED, "the first ship brings a letter of the king")
	check(sim.letters.list.size() == Letters.NEW_ONES, "and one more (%d)" % sim.letters.list.size())
	check(sim.harbour.ship.offers.any(func(o: Dictionary) -> bool: return o["give"] == Letters.GOLD), "the merchant takes gold")
	_steps(sim, 60)
	check(sim.letters.quay.get(&"wood", 0) == 0, "nobody carries anything before the player says yes")
	sim.submit(LetterCommand.new(l.id, LetterCommand.What.OPEN))
	sim.step()
	check(l.state == Letter.State.OPEN, "the seal is broken")
	sim.submit(LetterCommand.new(l.id, LetterCommand.What.ACCEPT))
	var wood := _all(sim, &"wood")
	var lost := 0
	var seen := 0
	var gold_early := false
	var wanted: int = l.wants[&"wood"]
	for i: int in 9 * DAY:
		sim.step()
		if l in sim.letters.list:
			lost = maxi(lost, absi(_all(sim, &"wood") - wood))
			seen = maxi(seen, sim.letters.quay.get(&"wood", 0))
			gold_early = gold_early or sim.stockpile.amount(Letters.GOLD) > 0
		elif sim.harbour.ship == null or sim.harbour.ship.unloading.is_empty():
			break
	check(l.complete() and l not in sim.letters.list, "the wood has sailed away")
	check(seen >= mini(wanted, 5), "it lay on the quay first (%d)" % seen)
	check(lost == 0, "and none got lost (%d)" % lost)
	check(not gold_early and _until(sim, func() -> bool: return sim.letters.quay.get(Letters.GOLD, 0) == 0 and sim.logistics.carried().get(Letters.GOLD, 0) == 0 and sim.stockpile.amount(Letters.GOLD) > 0, 2) and sim.stockpile.amount(Letters.GOLD) == l.reward[Letters.GOLD], "gold is carried ashore: %d" % sim.stockpile.amount(Letters.GOLD))
	check(sim.letters.thanked == &"king_first", "the king says thank you")


func _parts() -> void:
	var sim := _sim()
	_with_letter(sim)
	sim.letters.list.clear()
	var l := _ask(sim, {&"wood": 40, &"stone": 80}, {&"gold": 5})
	sim.stockpile.amounts[&"stone"] = 10
	check(_until(sim, func() -> bool: return sim.harbour.ship == null, 4), "the ship leaves without waiting for everything")
	check(l.sent.get(&"wood", 0) == 40 and l.sent.get(&"stone", 0) > 0 and not l.complete(), "it took what there was: %s" % l.sent)
	sim.stockpile.add(&"stone", 90)
	check(_until(sim, func() -> bool: return sim.letters.quay.get(&"stone", 0) == l.missing(&"stone"), 2), "the rest waits on the quay")
	var next := sim.harbour.next_tick
	_steps(sim, 61)
	check(sim.harbour.next_tick == next, "ships do not come one after another")
	_steps(sim, Letters.REST_DAYS * DAY)
	check(sim.harbour.ship or sim.harbour.next_tick <= sim.tick + 8 * 60 and sim.harbour.next_tick < next, "the next ship hurries when all is ready")
	check(_until(sim, func() -> bool: return l not in sim.letters.list, 3) and l.complete(), "and takes it")


func _drop() -> void:
	var sim := _sim()
	_with_letter(sim)
	sim.letters.list.clear()
	_until(sim, func() -> bool: return sim.harbour.ship == null, 4)
	var l := _ask(sim, {&"wood": 60}, {&"gold": 5})
	var wood := _all(sim, &"wood")
	_until(sim, func() -> bool: return sim.letters.quay.get(&"wood", 0) >= 24 and not sim.logistics.carried().is_empty(), 2)
	check(sim.letters.quay.get(&"wood", 0) >= 24, "wood on the quay")
	sim.submit(LetterCommand.new(l.id, LetterCommand.What.DROP))
	_until(sim, func() -> bool: return sim.letters.quay.is_empty() and sim.logistics.hauls.is_empty(), 2)
	check(sim.letters.quay.is_empty() and sim.stockpile.amount(&"wood") == wood, "a refused load is carried back (%d of %d)" % [sim.stockpile.amount(&"wood"), wood])
	# the quay disappears
	_ask(sim, {&"wood": 60}, {&"gold": 5})
	_until(sim, func() -> bool: return sim.letters.quay.get(&"wood", 0) >= 16, 2)
	var at := _shore(sim)
	sim.roads.build(at + Vector2i(-7, -1), at + Vector2i(7, 15), RoadSystem.Kind.NONE)
	_steps(sim, DAY)
	check(sim.harbour.berth() == null and sim.letters.quay.is_empty() and sim.stockpile.amount(&"wood") == wood, "without a quay nothing is lost either (%d)" % sim.stockpile.amount(&"wood"))


func _hunger() -> void:
	var sim := _sim()
	_with_letter(sim)
	sim.letters.list.clear()
	var need := ceili(sim.food.daily_need())
	sim.stockpile.amounts[&"bread"] = need * 5
	_ask(sim, {&"bread": 500}, {&"gold": 5})
	var least := INF
	for i: int in 16 * 60:
		sim.step()
		if sim.calendar.minute_of_day(sim.tick) < sim.balance.meal_minute:
			least = minf(least, sim.food.days_left())
	check(least >= 1.9 and sim.letters.quay.get(&"bread", 0) > 0 or sim.letters.list[0].sent.size() > 0, "bread for the king, but not the last one (%.1f days left)" % least)
	check(least >= 1.9, "enough stays at home")


func _families() -> void:
	var sim := _sim()
	_with_letter(sim)
	_steps(sim, 200)
	sim.letters.list.clear()
	_ask(sim, {&"wood": 10}, {&"gold": 3}, 2)
	check(_until(sim, func() -> bool: return sim.letters.guests == 2, 2), "two families are promised")
	sim.letters.list.clear()
	check(_until(sim, func() -> bool: return sim.harbour.ship and sim.harbour.ship.phase == Ship.Phase.ARRIVING, 9), "the next ship")
	check(sim.harbour.ship.invited == 2 and sim.harbour.ship.families >= 3, "brings them and others (%d)" % sim.harbour.ship.families)
	_until(sim, func() -> bool: return sim.harbour.ship.families == 0, 2)
	check(sim.letters.guests == 0, "they have landed")
	# with the harbour closed to settlers they wait for another ship
	sim.letters.guests = 1
	sim.harbour.welcome = false
	_until(sim, func() -> bool: return sim.harbour.ship == null, 3)
	_until(sim, func() -> bool: return sim.harbour.ship != null, 9)
	_until(sim, func() -> bool: return sim.harbour.ship == null, 4)
	check(sim.letters.guests == 1, "nobody who was promised is forgotten")


func _pier() -> void:
	for wide: int in [1, 2, 3]:
		var sim := _sim(37)
		var at := _shore(sim)
		sim.roads.build(at, at + Vector2i(wide - 1, 60), PIER_HIGH)
		check(sim.harbour.berth() != null, "a berth at a pier %d m wide" % wide)
		check(sim.letters.porter_cell() >= 0 and not sim.paths.route(sim.routine.camp(), sim.letters.porter_cell()).is_empty(), "porters can walk to its end")
		_ask(sim, {&"wood": 16}, {&"gold": 3})
		check(_until(sim, func() -> bool: return sim.letters.guests == 0 and sim.stockpile.amount(Letters.GOLD) == 3, 9), "and a ship is loaded there")
	var big := _sim()
	_quay(big)
	check(big.letters.desk_cell() >= 0 and big.letters.blocked().size() == 6, "on a quay there is room for a desk")
	check(not big.harbour.layout.blocked.has(big.letters.porter_cell()), "and a way to the pile")


func _save() -> void:
	var a := _sim()
	var l := _with_letter(a)
	a.letters.accept(l.id)
	for part: int in 6:
		_steps(a, 45)
		var state := JSON.stringify(a.to_dict())
		var b := _sim(77)
		b.from_dict(JSON.parse_string(state))
		var c := _sim(77)
		c.from_dict(JSON.parse_string(state))
		_steps(b, 400)
		_steps(c, 400)
		check(JSON.stringify(b.to_dict()) == JSON.stringify(c.to_dict()), "goes on the same after loading")
		check(b.letters.list.size() + b.letters.past.size() >= 2, "with its letters")
	var old: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	old.erase("letters")
	var d := _sim(77)
	d.from_dict(old)
	check(_until(d, func() -> bool: return not d.letters.list.is_empty(), 9), "an older game gets letters too")
