extends "res://tests/test_base.gd"
## The hot spring and its bathhouse: a spring near the camp in every kind of land, nothing else on it and nobody through it,
## also in old saves; the bathhouse fits over it whichever way it is turned; who comes in the afternoon and in the evening,
## never a crowd and everybody in turn; soap that was carried in before; and what it is good for on the next day.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_rules()
	_places()
	_lands()
	var sim := _sim(&"plain", 4321, 8, 9)
	_nothing_else(sim)
	_old_save(sim)
	var b := _house(sim)
	if b == null:
		return
	_guests(sim, b)
	_gone(sim, b)


func _sim(land: StringName, world_seed: int, families := 1, children := 0) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = world_seed
	setup.land = land
	setup.starting_families = families
	setup.starting_children = children
	setup.free_building = true
	setup.starting_goods[&"bread"] = 4000
	setup.starting_goods[&"wood"] = 900
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _rules() -> void:
	var def: BuildingDef = defs.buildings[&"bathhouse"]
	check(def.bath and def.works() and not def.produces() and def.workers == 2, "it makes nothing, but there is work")
	check(def.land == &"" and def.fertile == &"", "it may stand in every kind of land")
	check(def.gaps.size() == 2, "it is no plain rectangle")
	check(def.pool.size == Vector2i(HotSpring.SIZE, HotSpring.SIZE), "its pool is as large as the spring")
	check(BathLife.EVENING <= 8, "never a crowd")


## Whoever sits in the water really is in it, the others are not; and nobody sits where somebody else does.
func _places() -> void:
	var seen: Array[Vector3] = []
	for place: int in BathLife.PLACES:
		for gone: float in [0.0, 0.9]:
			var at := BathWork.seat(place, gone)
			var from := Vector2(at.x, at.z) - BathModels.POOL
			var wet := BathWork.sits(BathWork.guest_pose(place, gone, 1.0)) and place >= BathLife.POOL and not BathWork.indoors(place)
			var room := BathModels.shore(from.angle()) - from.length()
			check(room > 0.25 if wet else room < 0.3, "place %d is %s the water (%.2f)" % [place, "in" if wet else "beside", room])
			if gone == 0.0 or place == BathLife.TOE:
				check(seen.all(func(o: Vector3) -> bool: return o.distance_to(Vector3(at.x, at.y, at.z)) > 0.6), "place %d has room" % place)
				seen.append(Vector3(at.x, at.y, at.z))
		var way := BathWork.way(place)
		check(way[0] == BathWork.DOOR and way.size() > 2, "there is a way to place %d" % place)


func _lands() -> void:
	for land: StringName in GameSetup.LANDS:
		var sim := _sim(land, 77)
		var spring := sim.spring
		check(spring.exists(), "a hot spring in %s" % land)
		var size := sim.region.size
		var camp := sim.routine.camp()
		@warning_ignore("integer_division")
		var far := spring.middle().distance_to(Vector2(camp % size, camp / size))
		check(far >= HotSpring.NEAR - 6.0 and far < 130.0, "not far from the camp (%d m)" % far)
		check(_sim(land, 77).spring.origin == spring.origin, "always at the same place")
		for cell: int in FieldPlan.rect_cells(spring.rect(), size):
			if sim.region.has_tree(cell) or not sim.paths.is_blocked(cell):
				check(false, "no trees in the water and nobody through it")
				break
		var ways := 0
		for way: int in 8:
			var at := spring.origin_for(defs.buildings[&"bathhouse"], way % 4, way > 3)
			ways += 1 if sim.buildings.check(&"bathhouse", at, way % 4, way > 3) == BuildingSystem.Problem.NONE else 0
			# its pool lies on the spring
			var def: BuildingDef = defs.buildings[&"bathhouse"]
			for corner: Vector2i in [def.pool.position, def.pool.end - Vector2i.ONE] as Array[Vector2i]:
				check(spring.rect().has_point(at + BuildingSystem.turned(def, corner, way % 4, way > 3)), "the pool is the spring, way %d" % way)
		check(ways >= 1, "and room for the bathhouse (%d ways)" % ways)


func _nothing_else(sim: Simulation) -> void:
	var o := sim.spring.origin
	check(sim.buildings.check(&"house_small", o + Vector2i.ONE, 0) in [BuildingSystem.Problem.SPRING, BuildingSystem.Problem.STEEP], "no house in the spring")
	var at := sim.spring.origin_for(defs.buildings[&"bathhouse"], 0, false)
	check(sim.buildings.check(&"bathhouse", at + Vector2i.RIGHT, 0) == BuildingSystem.Problem.NO_SPRING, "the bathhouse only over it")
	check(sim.roads.plan(o + Vector2i(-1, 3), o + Vector2i(HotSpring.SIZE, 3), RoadSystem.Kind.PLANKS).blocked.size() >= HotSpring.SIZE, "and no road through it")
	check(sim.buildings.plan_field(&"field", FieldPlan.rect_cells(sim.spring.rect(), sim.region.size)).cells.is_empty(), "nobody ploughs it")


func _old_save(sim: Simulation) -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	var copy := _sim(&"plain", 4321)
	copy.from_dict(d)
	check(copy.spring.origin == sim.spring.origin and copy.paths.is_blocked(copy.region.index(sim.spring.origin.x, sim.spring.origin.y)), "the spring is saved")
	# somebody has a house where the spring would be
	var o := sim.spring.origin
	d.erase("spring")
	d.erase("bath")
	var other := _sim(&"plain", 4321)
	other.from_dict(d)
	check(other.spring.exists(), "an old settlement gets one too")
	var id := 0
	other.buildings.occupancy.fill(0)
	other.spring.origin = Vector2i(-1, -1)
	for z: int in range(0, 6):
		id = id if id else other.buildings.place(&"house_small", o + Vector2i(0, z), 0)
	check(id > 0, "a house where the spring would be")
	d = JSON.parse_string(JSON.stringify(other.to_dict()))
	d.erase("spring")
	other = _sim(&"plain", 4321)
	other.from_dict(d)
	check(other.spring.exists() and not other.spring.rect().intersects((other.buildings.buildings[id] as Building).rect()), "but never under a house")


func _house(sim: Simulation) -> Building:
	for way: int in 8:
		var at := sim.spring.origin_for(defs.buildings[&"bathhouse"], way % 4, way > 3)
		if sim.buildings.check(&"bathhouse", at, way % 4, way > 3) != BuildingSystem.Problem.NONE:
			continue
		var b: Building = sim.buildings.buildings[sim.buildings.place(&"bathhouse", at, way % 4, way > 3)]
		check(sim.spring.house() == b and sim.bath.house() == null, "not open while it is being built")
		sim.scheduler.cancel(b.finish_event)
		sim.buildings._on_finished({"data": {"id": b.id}})
		check(sim.bath.house() == b, "it stands over the spring")
		return b
	check(false, "there is room for the bathhouse")
	return null


func _guests(sim: Simulation, b: Building) -> void:
	var n := 0
	for c: Citizen in sim.population.citizens.values():
		if c.stage == Citizen.Stage.CHILD:
			c.birth_tick = sim.tick - 3 * DAY
		elif c.workplace_id == 0 and n < 4:
			c.stage = Citizen.Stage.ELDER
			n += 1
	var life := sim.bath
	var most := 0
	var seen: Dictionary[int, bool] = {}
	var old_ones := 0
	var twice := false
	var child := false
	var rested_day := 0
	sim.weather.from_dict({})
	for day: int in 4:
		if day == 2:
			sim.stockpile.add(&"soap", 6)
		var today: Dictionary[int, bool] = {}
		for i: int in DAY:
			sim.step()
			var minute := sim.calendar.minute_of_day(sim.tick)
			if minute % 20 == 0:
				most = maxi(most, life.company())
				var places: Dictionary[int, bool] = {}
				for id: int in life.guests:
					var c: Citizen = sim.population.citizens[id]
					if not life.is_here(c):
						continue
					twice = twice or places.has(life.guests[id][1]) or sim.tavern.evening.has(id)
					places[life.guests[id][1]] = true
					seen[id] = true
					today[id] = true
					child = child or c.stage == Citizen.Stage.CHILD
					old_ones += 1 if minute < 18 * 60 and c.stage == Citizen.Stage.ELDER else 0
				if minute == 20 * 60 + 40 and life.company() > 0:
					var copy := _sim(&"plain", 4321)
					copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
					check(JSON.stringify(copy.bath.to_dict()) == JSON.stringify(life.to_dict()), "the evening is saved")
		if day == 0:
			for id: int in today:
				rested_day += 1 if sim.tavern.rested(sim.population.citizens[id]) else 0
			check(rested_day == today.size() and rested_day > 0, "rested after the bath (%d of %d)" % [rested_day, today.size()])
			check(life.lather == 0 and life.washed.is_empty(), "without soap nobody gets any")
	check(most >= 3 and most <= BathLife.EVENING, "a few at a time (%d)" % most)
	check(seen.size() > most, "others every evening (%d in all)" % seen.size())
	check(not twice, "a place for everybody, and nobody in two houses")
	check(old_ones > 0, "the old ones come in the afternoon")
	check(child, "and a child comes along")
	check(life.served > 0 and sim.chronicle.to_dict().any(func(e: Variant) -> bool: return "first_bath" in str(e)), "written down")
	check(sim.stockpile.amount(&"soap") + int(b.input.get(&"soap", 0)) < 6 or life.lather > 0, "soap was used")
	check(sim.population.citizens.values().any(func(c: Citizen) -> bool: return c.rested_until > sim.tick + DAY), "and lasts longer")


func _gone(sim: Simulation, b: Building) -> void:
	sim.buildings.demolish(b.id)
	var o := sim.spring.origin
	check(sim.spring.house() == null and sim.paths.is_blocked(sim.region.index(o.x, o.y)), "without the bathhouse the spring is there again")
	for i: int in 30:
		sim.step()
	check(sim.bath.guests.is_empty(), "and nobody sits in it")
