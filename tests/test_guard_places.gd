extends "res://tests/test_soldier_crafts.gd"
## The player says where somebody stands guard: on stone, on the ground, for which hours. Whoever is on duty goes there in
## turns, the others keep their soup; a place is patient when there is nothing to stand on.

const WHAT := GuardPlaceCommand.What


func run() -> void:
	_where()
	_turns()
	_hours()
	_gone_again()
	_in_between()
	_bear_()


func _ask(sim: Simulation, at: Vector2, turn := -1, hours := 0) -> GuardPlaces.Place:
	var n := sim.garrison.places.list.size()
	GuardPlaceCommand.new(WHAT.ADD, -1, turn, at, hours).apply(sim)
	return sim.garrison.places.list.values()[-1] if sim.garrison.places.list.size() > n else null


func _where() -> void:
	var sim := _castle()
	var p := sim.garrison.places
	check(p.plan(Vector2(85.5, 90.5)).problem.contains("donżon"), "first a keep")
	sim.buildings.place(&"castle_keep", Vector2i(82, 66), 0)
	_until(sim, 2400, func() -> bool: return not sim.garrison.keeps().is_empty())
	var high := p.plan(Vector2(85.3, 90.8))
	check(high.problem == "" and high.cell < 0 and high.height > sim.castle_ways.ground(sim.region.index(85, 85)) + 3.0, "up on the wall (%s, %.1f)" % [high.problem, high.height])
	check(high.at == Vector2(85.5, 90.5), "in the middle of the metre")
	check(p.plan(Vector2(100, 91)).problem == "", "on a tower: %s" % p.plan(Vector2(100, 91)).problem)
	check(p.plan(Vector2(118, 90)).problem != "", "not on a roof")
	var low := p.plan(Vector2(95, 78))
	check(low.problem == "" and low.cell >= 0, "on the grass: %s" % low.problem)
	check(p.plan(Vector2(95, 130)).problem != "", "not in the sea")
	check(p.plan(Vector2(5, 5)).problem != "" or p.plan(Vector2(5, 5)).at.distance_to(sim.garrison.keeps()[0].middle()) < GuardPlaces.FAR, "not at the end of the world")
	for t: int in GuardPlaces.TURNS:
		var one := GuardPlaces.Place.new()
		one.turn = t
		check(GuardPlaces.turn_of(one.way()) == t, "turn %d" % t)
	var seaward := GuardPlaces.Place.new()
	seaward.turn = high.turn
	check(absf(seaward.way().y) > 0.9, "it looks out from the wall")
	var a := _ask(sim, Vector2(85, 90))
	check(a != null and _ask(sim, Vector2(85.6, 90.4)) == null, "never two at one place")
	sim.engines.build(Vector2(92, 90.5), K.BALLISTA)
	check(_ask(sim, Vector2(92, 90.5)) == null, "nor in an engine")
	GuardPlaceCommand.new(WHAT.TURN, a.id, 9).apply(sim)
	check(a.turn == 1, "it turns round and round")
	GuardPlaceCommand.new(WHAT.REMOVE, a.id).apply(sim)
	check(p.list.is_empty(), "taken away")


func _turns() -> void:
	var sim := _settled(6)
	var g := sim.garrison
	sim.population.add_settlers(6, 0)
	GarrisonCommand.new(12).apply(sim)
	_until(sim, 1440 * 2, func() -> bool: return g.soldiers.size() == 12)
	for s: Garrison.Soldier in g.soldiers.values():
		s.gambeson = true
		s.arms = true
	_until(sim, 1440, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 8 * 60 + 30)
	var wall := _ask(sim, Vector2(85.5, 90.5))
	var ground := _ask(sim, Vector2(94.5, 78.5), 2)
	check(wall != null and ground != null, "two places")
	var from := sim.tick
	check(_until(sim, 200, func() -> bool: return g.guard_at(wall.id) != null or g.guard_at(ground.id) != null), "somebody hurries there (%d ticks)" % (sim.tick - from))
	check(_until(sim, 300, func() -> bool: return g.guard_at(ground.id) != null), "and to the other one")
	var c := g.guard_at(ground.id)
	check(c.cell == sim.region.index(94, 78) and c.act == Citizen.Act.SOLDIER, "there they stand")
	var manned := [0, 0]
	var who: Dictionary = {}
	var other := 0
	var most := 0
	for i: int in 1440 * 2:
		sim.step()
		if i == 700:
			var d: Dictionary = bytes_to_var(var_to_bytes(sim.to_dict()))
			var twin := _flat()
			twin.from_dict(d)
			for k: int in 120:
				twin.step()
				sim.step()
			check(twin.garrison.to_dict() == g.to_dict(), "saved and gone on with in the same way")
		for n: int in 2:
			var s := g.guard_at([wall, ground][n].id)
			if s:
				manned[n] += 1
				who[s.id] = true
		var at_places := 0
		for p: Garrison.Post in g.posts.values():
			other += 1 if p.does in [D.DUMMY, D.BOW, D.SPAR, D.FLETCH, D.MAP, D.TERRACE] else 0
			at_places += 1 if p.does == D.POST else 0
		most = maxi(most, at_places)
	print("manned ", manned, " by ", who.size(), " other ", other, " most ", most)
	check(manned[0] > 1400 and manned[1] > 1400, "most of the time somebody is there (%s)" % [manned])
	check(who.size() >= 5, "they take turns (%d)" % who.size())
	check(other > 500, "and the rest of life goes on (%d)" % other)
	check(most <= 8, "never everybody at once (%d)" % most)


func _hours() -> void:
	var sim := _settled(6, false)
	var g := sim.garrison
	var night := _ask(sim, Vector2(94.5, 78.5), 0, GuardPlaces.Hours.NIGHT)
	var day := _ask(sim, Vector2(90.5, 78.5), 0, GuardPlaces.Hours.DAY)
	var seen := [0, 0, 0, 0]
	for i: int in 1440 * 3:
		sim.step()
		var dark := 1 if sim.watch.is_night() else 0
		seen[dark] += 1 if g.guard_at(night.id) else 0
		seen[2 + dark] += 1 if g.guard_at(day.id) else 0
	print("night place ", seen.slice(0, 2), " day place ", seen.slice(2))
	check(seen[1] > seen[0] and seen[2] > seen[3] and seen[1] > 300 and seen[2] > 600, "each at its hours %s" % [seen])
	GuardPlaceCommand.new(WHAT.HOURS, night.id, 0).apply(sim)
	check(night.hours == GuardPlaces.Hours.ALWAYS, "changed")


func _gone_again() -> void:
	var sim := _settled(6, false)
	var g := sim.garrison
	_until(sim, 1440, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 9 * 60)
	var wall := _ask(sim, Vector2(85.5, 90.5))
	check(_until(sim, 700, func() -> bool: return g.guard_at(wall.id) != null), "somebody is up there")
	var c := g.guard_at(wall.id)
	GuardPlaceCommand.new(WHAT.REMOVE, wall.id).apply(sim)
	check(g.posts.has(c.id) and g.places.list.has(wall.id) and not g.places.wanted(wall), "who stands there comes down first")
	check(_until(sim, 200, func() -> bool: return g.places.list.is_empty()) and not (g.posts.has(c.id) and g.posts[c.id].does == D.POST), "then it is gone")
	var again := _ask(sim, Vector2(85.5, 90.5))
	sim.walls.build(Vector2i(80, 90), Vector2i(92, 90), W.REMOVE)
	var s: Garrison.Spot = g.spots().get(Garrison.PLACES - again.id)
	check(g.places.list.has(again.id) and (s == null or is_equal_approx(s.height, sim.castle_ways.ground(sim.region.index(85, 90)))), "a wall goes, the place is patient")
	_until(sim, 400, func() -> bool: return false)
	var low := sim.castle_ways.ground(sim.region.index(85, 90))
	sim.walls.build(Vector2i(80, 90), Vector2i(92, 90), W.HIGH)
	s = g.spots().get(Garrison.PLACES - again.id)
	check(s != null and s.height > low + 3.0, "and up again with the next wall")
	GarrisonCommand.new(0).apply(sim)
	_until(sim, 1440, func() -> bool: return g.soldiers.is_empty())
	_until(sim, 300, func() -> bool: return false)
	check(g.places.list.has(again.id) and g.guard_at(again.id) == null, "without soldiers it only stands there")
	var d: Dictionary = bytes_to_var(var_to_bytes(sim.to_dict()))
	(d["garrison"] as Dictionary).erase("places")
	var old := _flat()
	old.from_dict(d)
	check(old.garrison.places.list.is_empty() and _ask(old, Vector2(94.5, 78.5)) != null, "settlements of before have none yet")


## Somebody is on their round when the player adds a place: the round goes on.
func _in_between() -> void:
	var sim := _settled(6, false)
	var g := sim.garrison
	var who := [0]
	check(_until(sim, 1440, func() -> bool:
		for id: int in g.posts:
			if g.posts[id].does == D.PATROL and g.posts[id].came >= 0:
				who[0] = id
		return who[0] > 0), "somebody is on a round")
	var p := g.posts[who[0]]
	var before := g.travel(g.spots()[p.key])
	check(_ask(sim, Vector2(94.5, 78.5)) != null and g.spots()[p.key].way != null and g.travel(g.spots()[p.key]) == before, "and nobody loses their way")


func _bear_() -> void:
	var sim := _settled(6, false)
	var p := _ask(sim, Vector2(94.5, 78.5))
	check(not sim.garrison.places.guarded(Vector2(96, 78), GuardPlaces.BEAR), "nobody there, nobody to be afraid of")
	_until(sim, 1440, func() -> bool: return sim.garrison.guard_at(p.id) != null)
	check(sim.garrison.places.guarded(Vector2(96, 78), GuardPlaces.BEAR) and not sim.garrison.places.guarded(Vector2(130, 78), GuardPlaces.BEAR), "a spear keeps a bear away, near by only")
