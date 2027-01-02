extends "res://tests/test_tavern.gd"
## The settlers' inn: who comes in the afternoon and in the evening, that there is never a crowd, that nobody pays or is in two
## houses, juice for children who go home early; what goes on in winter; and where everybody sits, throws and dances.


func run() -> void:
	_inn_rules()
	var sim := _sim()
	_pier(sim)
	var tavern := _tavern(sim)
	if tavern == null:
		return
	var b := _inn(sim, tavern)
	if b == null:
		return
	_people(sim)
	_evenings(sim, b, tavern)
	_afternoon(sim, b)
	_old_save(sim)
	_inn_empty(b, sim)
	_inn_places()
	_skittles()


func _inn(sim: Simulation, tavern: Building) -> Building:
	sim.stockpile.add_all({&"apples": 200, &"cheese": 80, &"bread": 900} as Dictionary[StringName, int])
	var home := sim.routine.home_cell(sim.population.citizens.values()[0])
	@warning_ignore("integer_division")
	var from := Vector2i(home % sim.region.size, home / sim.region.size)
	var def: BuildingDef = defs.buildings[&"inn"]
	var best := Vector2i(-1, -1)
	for dx: int in range(-60, 60, 2):
		for dz: int in range(-60, 60, 2):
			var at := from + Vector2i(dx, dz)
			if sim.buildings.check(&"inn", at, 0) == BuildingSystem.Problem.NONE and (best.x < 0 or (at - from).length_squared() < (best - from).length_squared()):
				if sim.routine.dry_way(home, (at.y + def.door.y) * sim.region.size + at.x + def.door.x):
					best = at
	check(best.x >= 0, "there is room for an inn")
	if best.x < 0:
		return null
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"inn", best, 0)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	check(sim.tavern.is_inn(b) and not sim.tavern.is_inn(tavern), "one is an inn, the other is not")
	return b


func _inn_rules() -> void:
	var def: BuildingDef = defs.buildings[&"inn"]
	check(def.inn and def.tavern and def.luxury and def.workers == 2, "a tavern for the settlers, two innkeepers, only from what is left over")
	check(def.gaps.size() == 2, "it is no plain rectangle")
	check(not def.on_quay, "it belongs into the settlement")
	check(TavernLife.EVENING_INN <= 9 and TavernLife.SAILORS_INN <= 2, "never a crowd")


## Some are old, and there are children big enough to come along.
func _people(sim: Simulation) -> void:
	sim.population.add_settlers(8, 9)
	var n := 0
	for c: Citizen in sim.population.citizens.values():
		if c.stage == Citizen.Stage.CHILD:
			c.birth_tick = sim.tick - 3 * GameCalendar.MINUTES_PER_DAY
		elif c.workplace_id == 0 and n < 5:
			c.stage = Citizen.Stage.ELDER
			n += 1
	check(n >= 3, "there are old people")


func _evenings(sim: Simulation, b: Building, tavern: Building) -> void:
	var life := sim.tavern
	check(_until(sim, func() -> bool: return b.workers > 0 and b.input.get(&"beer", 0) > 0 and b.input.get(TavernLife.JUICE, 0) > 0, 4), "drinks and apples are carried in")
	check(b.input.get(&"fish", 0) == 0, "no fish at the inn")
	var seen := {}
	var evenings := 0
	var both := false
	var kinds := {}
	for i: int in 9:
		if not _until(sim, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 21 * 60 + 15 and not life.indoors(), 5):
			break
		var here := {}
		var ours := life.evening.keys().filter(func(id: int) -> bool: return life.evening[id][0] == b.id)
		both = both or ours.size() > 0 and ours.size() < life.evening.size()
		var kids := 0
		var fine := true
		for id: int in ours:
			var c: Citizen = sim.population.citizens[id]
			var place: int = life.evening[id][1]
			fine = fine and not here.has(place) and place < TavernLife.INN_PLACES
			here[place] = true
			seen[id] = true
			if c.stage == Citizen.Stage.CHILD:
				kids += 1
				fine = fine and place >= TavernLife.CHILDREN and life.treated.get(id, TavernLife.JUICE) == TavernLife.JUICE
				fine = fine and ours.any(func(p: int) -> bool: return sim.population.citizens[p].household_id == c.household_id and p != id)
			else:
				fine = fine and place < TavernLife.CHILDREN
		check(fine, "everybody has a place, children juice and a parent (%s)" % [here.keys()])
		check(ours.size() <= TavernLife.EVENING_INN and ours.size() * 3 <= sim.population.citizens.size(), "most people are at home (%d of %d)" % [ours.size(), sim.population.citizens.size()])
		evenings += 1 if ours.size() > 0 else 0
		if here.has(TavernLife.SKITTLES):
			kinds["skittles"] = true
		if here.has(TavernLife.DANCE):
			kinds["dance"] = true
		if here.has(TavernLife.ARMCHAIR):
			kinds["armchair"] = true
		if kids > 0:
			kinds["children"] = true
			for k: int in 30:
				sim.step()
			check(not life.evening.keys().any(func(id: int) -> bool: return sim.population.citizens[id].stage == Citizen.Stage.CHILD and life.calls(sim.population.citizens[id])), "children go home in time")
		if i == 0:
			var copy := _new()
			copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
			check(JSON.stringify(copy.tavern.to_dict()) == JSON.stringify(life.to_dict()), "the evening is saved")
			_same(sim, "in an evening at the inn", 90)
		if evenings >= 4 and both and kinds.size() == 4:
			break
	check(evenings >= 2, "there are evenings at the inn (%d)" % evenings)
	check(both, "others are at the harbour the same evening")
	check(seen.size() > TavernLife.EVENING_INN, "not always the same people (%d)" % seen.size())
	check(kinds.size() == 4, "skittles, dances, somebody asleep and children: %s" % [kinds.keys()])
	check(life.till.get(b.id, 0) == 0 or life.sailors.size() > 0 or life.earned > 0, "settlers pay nothing")
	check(_until(sim, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 23 * 60 + 40, 1), "night falls")
	check(not sim.population.citizens.values().any(func(c: Citizen) -> bool: return c.act == Citizen.Act.TAVERN), "everybody has gone home")
	check(tavern.workers >= 0, "")


func _afternoon(sim: Simulation, b: Building) -> void:
	var life := sim.tavern
	var plays := func() -> bool:
		return sim.calendar.minute_of_day(sim.tick) in range(15 * 60, 16 * 60) and life.at_place(b.id, TavernLife.DRAUGHTS) != null and life.at_place(b.id, TavernLife.DRAUGHTS + 1) != null
	for i: int in 6:
		_until(sim, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 13 * 60 + 58, 2)
		# who has a trade is at work
		var free := 0
		for c: Citizen in sim.population.citizens.values():
			if c.stage == Citizen.Stage.ELDER and free < 2:
				c.workplace_id = 0
				free += 1
		for k: int in 112:
			sim.step()
			if plays.call():
				break
		if plays.call():
			break
	check(plays.call(), "two old people play draughts in the afternoon")
	check(life.evening.size() <= 2, "and only they are there")
	check(_until(sim, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 18 * 60 + 40, 1), "then it is supper time")
	check(not sim.population.citizens.values().any(func(c: Citizen) -> bool: return c.act == Citizen.Act.TAVERN), "and they go home")


## Saves from before the inn know only the house and the place.
func _old_save(sim: Simulation) -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.tavern.to_dict()))
	d["evening"] = {"7": [3, 2]}
	var life := TavernLife.new(sim)
	life.from_dict(d)
	check(life.evening[7] == [3, 2, TavernLife.EVENING_FROM, TavernLife.CLOSE], "an old save can be read")


func _inn_empty(b: Building, sim: Simulation) -> void:
	b.input.assign({&"apples": 1})
	check(sim.tavern._pour(b, 0, true) == TavernLife.JUICE and b.input[&"apples"] == 0, "the last apple is for a child")
	check(sim.tavern._pour(b, 0, true) == &"", "then there is no juice")
	b.input.assign({&"beer": 3})
	check(sim.tavern._pour(b, 0, true) == &"", "and no beer for children")


func _inn_places() -> void:
	var def: BuildingDef = defs.buildings[&"inn"]
	for inside: bool in [false, true]:
		var at: Array[Vector2] = []
		for place: int in TavernLife.INN_PLACES:
			var s := InnWork.seat(place, inside)
			var p := Vector2(s.x, s.z)
			var out := not inside and place in [TavernLife.SKITTLES, TavernLife.SKITTLES + 1]
			if inside:
				check(InnModels.HALL.grow(-0.2).has_point(p), "place %d is in the room" % place)
			elif out:
				check(InnModels.ALLEY.has_point(p), "place %d is at the alley" % place)
			else:
				check(InnModels.PLOTS.any(func(r: Rect2) -> bool: return r.has_point(p)) and not InnModels.HALL.has_point(p) and not InnModels.WING.has_point(p), "place %d is in the yard" % place)
			for q: Vector2 in at:
				check(p.distance_to(q) > 0.55 or out, "place %d is free of others (%s, %.2f)" % [place, inside, p.distance_to(q)])
			at.append(p)
			var way := InnWork.way(place, inside)
			check(way[0] == InnWork.DOOR_CELL and way[-1].distance_to(p) < 0.01, "one can walk to place %d" % place)
			var blocked := false
			for i: int in 60:
				var on := TavernWork.along(way, i / 60.0)
				var q := Vector2(on.x, on.y)
				blocked = blocked or InnModels.WING.has_point(q) or q.distance_to(Vector2(InnModels.OVEN.x, InnModels.OVEN.z)) < InnModels.OVEN_R or q.distance_to(Vector2(InnModels.WELL.x, InnModels.WELL.z)) < 0.55
				blocked = blocked or not inside and InnModels.HALL.has_point(q)
			check(not blocked, "nothing stands in the way to place %d (%s)" % [place, inside])
	check(absf(InnWork.DOOR_CELL.x - (def.door.x + 0.5 - def.footprint.x * 0.5)) < 0.01, "the path leads to the door")
	for i: int in range(200):
		check_quiet(InnWork.pieces(i * 3.0).all(func(p: Array) -> bool: return absf((p[1] as Vector3).x) < 0.26 and absf((p[1] as Vector3).z) < 0.26), "the pieces stay on the board")
		check_quiet(InnWork.tower(i * 0.37).size() <= TavernLife.INN_PLACES, "the tower is a small one")


func check_quiet(ok: bool, what: String) -> void:
	if not ok:
		check(false, what)


func _skittles() -> void:
	var full := 0
	var apart := true
	for throw: int in 60:
		var t := throw * InnWork.CYCLE
		full += 1 if InnWork.falls(throw) == 9 else 0
		check_quiet(InnWork.pins(t + InnWork.RELEASE, true).all(func(p: Transform3D) -> bool: return p.basis.y.y > 0.99), "all stand before the throw")
		var down := InnWork.pins(t + InnWork.BACK, true).filter(func(p: Transform3D) -> bool: return p.basis.y.y < 0.1).size()
		check_quiet(down == InnWork.falls(throw), "as many fall as were hit")
		for k: int in 28:
			var a: Vector4 = InnWork.bowler(TavernLife.SKITTLES, true, t + k * 0.5)[0]
			var c: Vector4 = InnWork.bowler(TavernLife.SKITTLES + 1, true, t + k * 0.5)[0]
			apart = apart and (Vector2(a.x, a.z).distance_to(Vector2(c.x, c.z)) > 0.5 or fposmod(k * 0.5, InnWork.CYCLE) < InnWork.READY or k * 0.5 > InnWork.BACK)
	check(full >= 1 and full < 20, "all nine is something to jump for (%d of 60)" % full)
	check(apart, "one throws, the other one waits aside")
	check(not InnWork.pins(InnWork.BACK, false).any(func(p: Transform3D) -> bool: return p.basis.y.y < 0.9), "nobody plays: all stand")
	check(InnWork.lifts(InnWork.SIP + 0.2) and InnWork.sits(InnWork.ASLEEP + 0.5) and InnWork.sits(InnWork.PONDER) and not InnWork.sits(InnWork.BUILD), "who sits and who holds a mug")
