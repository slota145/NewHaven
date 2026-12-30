extends "res://tests/test_fish_market.gd"
## The watch house: shifts with somebody on duty by day and at night, the sentry box and its relief, rounds that really walk
## to the homes, calm nights and what they are good for, children at noon, saves, and a settlement without guards.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_watch_rules()
	_model()
	var sim := _village()
	var b := _near(sim, &"watch_house", Vector2i(sim.region.heart), sim.routine.home_cell(sim.population.citizens.values()[0]))
	if b == null:
		return
	_shifts(sim, b)
	_days(sim, b)
	_save(sim, b)
	_seen(sim, b)
	_alone(sim, b)
	_gone(sim, b)


func _village() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 4321
	setup.land = &"plain"
	setup.starting_families = 10
	setup.starting_children = 12
	setup.free_building = true
	setup.starting_goods[&"bread"] = 4000
	setup.starting_goods[&"wood"] = 900
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	for i: int in 6:
		_near(sim, &"house_medium", Vector2i(sim.region.heart) + Vector2i(i % 3 * 16 - 16, i % 2 * 16 + 12), sim.routine.home_cell(sim.population.citizens.values()[0]))
	return sim


func _watch_rules() -> void:
	var def: BuildingDef = defs.buildings[&"watch_house"]
	check(def.watch and def.works() and not def.produces() and def.workers == 4, "it makes nothing, but there is work for four")
	check(def.recipe_inputs.is_empty(), "it costs nothing to keep")
	check(def.gaps.size() == 2, "it is no plain rectangle")
	for n: int in [2, 3, 4]:
		var fair := true
		for day: int in 12:
			var on := range(n).filter(func(rank: int) -> bool: return NightWatch.has_night(rank, n, day))
			fair = fair and on.size() == 1
		check(fair, "with %d guards one has the night, everybody in turn" % n)


func _model() -> void:
	var def: BuildingDef = defs.buildings[&"watch_house"]
	var b := Building.new()
	b.id = 3
	b.def_id = def.id
	b.size = def.footprint
	b.done = true
	var near := WatchHouseModels.finished(b, true)
	var far := WatchHouseModels.finished(b, false)
	var box := near.get_aabb()
	var half := Vector2(def.footprint) * 0.5
	check(box.position.x > -half.x - 0.1 and box.end.x < half.x + 0.1 and box.position.z > -half.y - 0.1 and box.end.z < half.y + 0.1, "it stays on its plot %s" % box)
	check(near.get_faces().size() / 3.0 < 16000 and far.get_faces().size() * 3 < near.get_faces().size(), "simple from far away (%d, %d triangles)" % [near.get_faces().size() / 3.0, far.get_faces().size() / 3.0])
	# nothing in the corners that are free
	var free := true
	var faces := near.get_faces()
	for p: Vector3 in faces:
		for gap: Rect2i in def.gaps:
			# the eaves of the tower may be over it
			free = free and not (p.y < 6.0 and Rect2(Vector2(gap.position) - half, gap.size).grow(-0.12).has_point(Vector2(p.x, p.z)))
	check(free, "the free corners stay free")
	var heights: Array[float] = []
	for progress: float in [0.0, 0.3, 0.6, 0.95]:
		heights.append(WatchHouseModels.site(b, progress).get_aabb().end.y)
	check(heights[0] < 2.0 and heights[1] > heights[0] and heights[2] > heights[1] and heights[3] > heights[2], "built in stages %s" % [heights])


func _shifts(sim: Simulation, b: Building) -> void:
	_until(sim, func() -> bool: return sim.watch.present(b).size() >= 2, 2)
	check(b.workers == 4, "four guards")
	check(sim.watch.houses() == ([b] as Array[Building]), "the watch house is known")


func _days(sim: Simulation, b: Building) -> void:
	var watch := sim.watch
	while sim.calendar.minute_of_day(sim.tick) != 6 * 60 + 30:
		sim.step()
	var manned := 0
	var empty := 0
	var sentries := {}
	var walked := {}
	var stopped := {}
	var night_out := 0
	var kids := 0
	var fine := true
	var long := 0
	for i: int in 4 * DAY:
		sim.step()
		var minute := sim.calendar.minute_of_day(sim.tick)
		var there := watch.present(b)
		if minute > 7 * 60 or minute < 60:
			if not sim.workforce.workers_of(b.id).any(func(c: Citizen) -> bool: return c.act in [Citizen.Act.WORK, Citizen.Act.PATROL]):
				empty += 1
			else:
				manned += 1
		if watch.posts.has(b.id):
			sentries[watch.posts[b.id]] = true
			if i % 5 == 0 and sim.tick % 5 == 0:
				fine = fine and there.has(sim.population.citizens[watch.posts[b.id]])
		var crowd := 0
		for c: Citizen in sim.population.citizens.values():
			if c.act == Citizen.Act.PATROL:
				walked[c.id] = true
				if watch.is_night():
					night_out += 1
				if c.walk == null:
					stopped[c.building_id] = true
					fine = fine and c.cell == sim.routine.door_cell(sim.buildings.buildings[c.building_id])
			if c.act == Citizen.Act.WATCH and c.building_id == b.id:
				crowd += 1
		kids = maxi(kids, crowd)
		for c: Citizen in sim.workforce.workers_of(b.id):
			var d := watch.duty(c, b, minute)
			long = maxi(long, d.y - d.x)
	check(empty < 60, "somebody is on duty from morning to midnight (%d minutes nobody, %d somebody)" % [empty, manned])
	check(sentries.size() == 4 and fine, "everybody stands at the box, and whoever does is really there (%d)" % sentries.size())
	check(walked.size() == 4 and stopped.size() >= 6, "all of them walk rounds, to %d buildings" % stopped.size())
	check(night_out > 60, "also at night (%d minutes)" % night_out)
	check(long <= 14 * 60, "no shift is longer than a day's work")
	check(kids >= 1 and kids <= NightWatch.CHILDREN, "some children watch the guard change (%d)" % kids)
	check(watch.nights >= 3 and watch.calm_homes >= 4, "%d homes slept calmly" % watch.calm_homes)
	var told := sim.chronicle.entries.map(func(e: Dictionary) -> String: return e["k"])
	check(told.count("first_watch") == 1 and told.count("first_night_watch") == 1, "the chronicle tells of it once")
	# who slept calmly
	while sim.calendar.minute_of_day(sim.tick) != NightWatch.MORNING + 1:
		sim.step()
	var rested := true
	for id: int in watch.calm:
		if sim.tick - watch.calm[id] < 600:
			for c: Citizen in watch._people_of(sim.buildings.buildings[id]):
				rested = rested and (c.stage == Citizen.Stage.CHILD or sim.tavern.rested(c) and watch.slept_well(c))
	check(rested, "whoever lives there is rested in the morning")


## What one sees: nobody inside of somebody else or of a wall, the box changes hands with a salute.
func _seen(sim: Simulation, b: Building) -> void:
	var view := WatchView.new()
	root.add_child(view)
	view.setup(sim, null, StandardMaterial3D.new())
	view.set_process(false)
	for does: int in WatchView.PLACES:
		for was: int in WatchView.PLACES:
			var way := WatchView.path(WatchView.PLACES[was][0], was as WatchView.Does, does as WatchView.Does)
			if way[-1] != WatchView.PLACES[does][0]:
				check(false, "the way from %d ends at %d" % [was, does])
	while sim.calendar.minute_of_day(sim.tick) != 6 * 60:
		sim.step()
	var fronts := {}
	var close := 99.0
	var salutes := 0
	var done := {}
	var fine := true
	var wall := ""
	sim.weather.forced = 0.0
	for i: int in DAY * 3:
		if i == DAY * 2:
			sim.weather.forced = 0.8
		sim.step()
		for k: int in 3:
			view.update(0.1)
			var h: WatchView.House = view._houses[b.id]
			var all := sim.watch.present(b)
			if h.front:
				fronts[h.front] = true
			for c: Citizen in all:
				var how := view.look(b, c)
				var at: Vector4 = how[0]
				var pose: float = how[1]
				fine = fine and pose >= 0.0 and pose < WatchView.LAST
				if pose >= WatchView.SALUTE and pose < WatchView.DOZE:
					salutes += 1
				var g := h.guards[c.id]
				done[g.does] = true
				# through a wall only where there is a door
				var flat := Vector2(at.x, at.z)
				if at.y < 1.0 and WatchHouseModels.TOWER.has_point(flat) and not g.does in [WatchView.Does.TOWER, WatchView.Does.TOWER_B, WatchView.Does.BELL] and g.way.is_empty():
					wall = "%s at %s" % [g.does, at]
				if g.way.is_empty():
					for other: Citizen in all:
						if other != c and h.guards[other.id].way.is_empty():
							var there: Vector4 = view.look(b, other)[0]
							close = minf(close, Vector3(at.x, at.y, at.z).distance_to(Vector3(there.x, there.y, there.z)))
	check(fine and wall == "", "every guard has a pose and a place " + wall)
	check(close > 0.75, "nobody stands inside of somebody else (%.2f)" % close)
	check(fronts.size() == 4 and salutes > 10, "the box changes hands with a salute (%d)" % salutes)
	check(done.size() >= 11 and done.has(WatchView.Does.ORDERS), "%d kinds of things to do %s" % [done.size(), done.keys()])
	sim.weather.forced = -1.0
	view.queue_free()


func _save(sim: Simulation, b: Building) -> void:
	_until(sim, func() -> bool: return not sim.watch.rounds.is_empty(), 1)
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var copy := _new()
	copy.from_dict(d)
	check(JSON.stringify(copy.watch.to_dict()) == JSON.stringify(sim.watch.to_dict()), "posts and rounds are saved")
	for i: int in 700:
		sim.step()
		copy.step()
	check(JSON.stringify(copy.watch.to_dict()) == JSON.stringify(sim.watch.to_dict()) and copy.watch.houses()[0].id == b.id, "and go on in the same way")
	d.erase("watch")
	var older := _new()
	older.from_dict(d)
	for i: int in 400:
		older.step()
	check(older.watch.houses().size() == 1, "a game without them goes on")


func _alone(sim: Simulation, b: Building) -> void:
	b.wanted_workers = 1
	sim.workforce.mark_changed()
	_until(sim, func() -> bool: return b.workers == 1, 1)
	var before := sim.watch.nights
	for i: int in 2 * DAY:
		sim.step()
	check(b.workers == 1 and sim.watch.nights > before and sim.watch.calm_homes > 0, "a single guard walks at night as well (%d homes)" % sim.watch.calm_homes)
	check(not sim.watch.is_sergeant(sim.workforce.workers_of(b.id)[0]), "but there is nobody to give orders to")


func _gone(sim: Simulation, b: Building) -> void:
	_until(sim, func() -> bool: return not sim.watch.rounds.is_empty(), 1)
	sim.buildings.demolish(b.id)
	for i: int in DAY:
		sim.step()
	check(not sim.population.citizens.values().any(func(c: Citizen) -> bool: return c.act == Citizen.Act.PATROL), "without the house nobody is on a round")
