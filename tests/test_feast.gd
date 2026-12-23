extends "res://tests/test_farming.gd"
## The harvest festival (HarvestFeast): when, who, and how it looks.


func run() -> void:
	_feast()
	_crowd()
	_slots()
	await _view()


## A harvest that ends on the first day of summer, and the evening after it.
func _harvested(families: int, children := 0) -> Simulation:
	var sim := _sim(families, children)
	_build(sim, &"storehouse")
	var b := _build(sim, &"field")
	Farming.put(b, sim.building_defs[&"field"], Farming.SOWN, sim.tick)
	_until(sim, DAY * sim.calendar.days_per_season + 17 * 60 - 1)
	return sim


func _feast() -> void:
	var sim := _harvested(8, 4)
	check(sim.farming.harvest_year == 0 and sim.feast.place < 0, "the harvest is in by the afternoon")
	for i: int in 70:
		sim.step()
	var feast := sim.feast
	var today := sim.tick / DAY * DAY
	check(feast.place >= 0 and feast.soon() and feast.guests.size() >= 16, "a feast is announced for %d people" % feast.guests.size())
	var worked := true
	var most := 0
	var saved: Simulation = null
	while sim.tick < today + HarvestFeast.ENDS - 30:
		sim.step()
		if saved:
			saved.step()
		var minute := sim.tick - today
		for id: int in feast.guests:
			var c := sim.population.citizens[id]
			if minute < sim.balance.work_end_minute and c.workplace_id and c.act == Citizen.Act.FEAST:
				worked = false
		most = maxi(most, feast.guests.keys().filter(func(id: int) -> bool: return feast.is_here(sim.population.citizens[id])).size())
		if minute == HarvestFeast.BEGINS + 60:
			saved = _copy(sim)
	check(worked, "nobody leaves work for it")
	check(feast.begun and feast.burning() and most * 5 >= feast.guests.size() * 4, "the fire burns and they came (%d of %d)" % [most, feast.guests.size()])
	check(_same(sim, saved), "a game saved in the middle of the feast goes on the same")
	_until(sim, today + DAY + 6 * 60)
	check(feast.place < 0 and feast.guests.is_empty(), "in the morning everything is cleared away")
	_until(sim, today + DAY + 9 * 60)
	var left := sim.population.citizens.values().filter(func(c: Citizen) -> bool: return c.act == Citizen.Act.FEAST).size()
	check(left == 0, "and people do their work")
	_until(sim, today + DAY * 3)
	check(feast.place < 0 and sim.feast.last_year == 0, "one feast a year")
	# something is built on the place
	var again := _harvested(8)
	while again.feast.place < 0:
		again.step()
	var size := again.region.size
	var at := again.feast._cell_pos(again.feast.place)
	var house := -1
	for dz: int in range(-4, 3):
		for dx: int in range(-4, 3):
			var there := at + Vector2i(dx, dz)
			if house <= 0 and again.buildings.check(&"house_small", there, 0) == BuildingSystem.Problem.NONE and Rect2i(there, Vector2i(3, 3)).has_point(at):
				house = again.buildings.place(&"house_small", there, 0)
	check(house > 0 and again.feast.place < 0 and again.feast.guests.is_empty() and again.feast.last_year < 0, "when the place is taken, they meet another day")
	_until(again, today + DAY + 18 * 60 + 10)
	check(again.feast.place >= 0 and again.feast.place < size * size and again.feast.fits(again.feast._cell_pos(again.feast.place), true), "the next evening, somewhere else")


func _crowd() -> void:
	var sim := _harvested(30, 30)
	for i: int in 70:
		sim.step()
	var g := sim.feast.guests
	check(sim.population.count() >= 90 and g.size() <= HarvestFeast.GUESTS and g.size() >= 24, "%d of %d people are invited" % [g.size(), sim.population.count()])
	var slots := {}
	var music := 0
	for id: int in g:
		slots[g[id]] = true
		music += 1 if HarvestFeast.role(g[id]) == HarvestFeast.Role.MUSIC else 0
	check(slots.size() == g.size() and music == 3, "everybody has a place of their own, three play")


func _slots() -> void:
	var apart := true
	for a: int in HarvestFeast.GUESTS:
		for b: int in a:
			apart = apart and HarvestFeast.spot(a).distance_to(HarvestFeast.spot(b)) > 0.7
	check(apart, "nobody sits in somebody's lap")
	var ends := FeastView.music(FeastView.SONG).y
	check(absf(absf(ends) - TAU) < 0.01 and FeastView.music(0.0).y == 0.0 and FeastView.music(FeastView.SONG + 1.0).x == 0.0,
		"the ring goes round once in a song and rests after it")


func _view() -> void:
	var sim := _harvested(12, 6)
	_until(sim, DAY * sim.calendar.days_per_season + 21 * 60 + 30)
	var view := FeastView.new()
	root.add_child(view)
	view.setup(sim, null, StandardMaterial3D.new())
	await wait_frames(2)
	check(view.get_child_count() >= 10 and view._light.visible, "tables, garlands and a fire are to be seen")
	var ok := true
	var poses := {}
	for id: int in sim.feast.guests:
		var c := sim.population.citizens[id]
		var last := Vector4.ZERO
		for i: int in 200:
			var how := view.look(c, sim.tick + i * 0.6)
			var at: Vector4 = how[0]
			poses[floori(how[1] / 2.0) * 2] = true
			ok = ok and is_finite(at.x + at.y + at.z + at.w) and (i == 0 or Vector2(at.x - last.x, at.z - last.z).length() < 0.35)
			last = at
	check(ok, "guests move without jumps")
	check(poses.has(68) and poses.has(76) and poses.has(74), "they dance, eat and play (%s)" % str(poses.keys()))
	view.queue_free()
	await wait_frames(1)
