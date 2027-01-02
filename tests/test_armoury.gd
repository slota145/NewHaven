extends "res://tests/test_garrison.gd"
## The shed of the armourers: no plain rectangle, a way to every place, people who look after their things there and learn
## faster until the next evening, racks that show what is really there, and more kept ready. Without it nothing is worse.

const CARES := Garrison.CARES


func run() -> void:
	_shed()
	_ways_there()
	_care()
	_racks()
	_spare()
	_days_there()


func _with_shed(people := 6) -> Simulation:
	var sim := _castle(false)
	var at := Vector2i(sim.region.heart) + Vector2i(-10, 14)
	check(sim.buildings.place(Garrison.ARMOURY, at + Vector2i(10, 24), 0) > 0, "the shed has its place")
	check(sim.buildings.place(Garrison.YARD, at + Vector2i(30, 26), 0) > 0, "and a yard to practise in")
	check(_until(sim, 3000, func() -> bool: return sim.buildings.buildings.values().all(func(b: Building) -> bool: return b.done)), "built")
	GarrisonCommand.new(people).apply(sim)
	check(_until(sim, 1440 * 2, func() -> bool: return sim.garrison.soldiers.size() == people), "%d of them" % people)
	return sim


func _shed() -> void:
	var def: BuildingDef = defs.buildings[Garrison.ARMOURY]
	check(def.gaps.size() > 0 and def.open_walls and not def.works(), "an open shed, no plain rectangle, nobody is employed there")
	check(def.privilege == WallSystem.PRIVILEGE, "it belongs to the castle")
	var near := ArmouryModels.finished(Building.new(), true).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var far := ArmouryModels.finished(Building.new(), false).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	print("    vertices near %d, far %d" % [near.size(), far.size()])
	check(far.size() * 3 < near.size(), "simple from afar")
	var gap := Rect2(Vector2(def.gaps[0].position) - Vector2(def.footprint) * 0.5, def.gaps[0].size).grow(-0.05)
	check(not Array(near).any(func(v: Vector3) -> bool: return gap.has_point(Vector2(v.x, v.z))), "nothing stands in the corner that is free")
	for i: int in ArmouryModels.MOST:
		for t: Transform3D in [ArmouryModels.spear(i), ArmouryModels.helmet(i)]:
			check(absf(t.origin.x) < 5.8 and absf(t.origin.z) < 4.3 and t.origin.y > 0.1, "rack %d" % i)


func _ways_there() -> void:
	var ends: Dictionary[Vector3i, bool] = {}
	var many := 0
	for offer: Array in Garrison.OFFERS[Garrison.ARMOURY]:
		for i: int in int(offer[1]):
			many += 1
			var points: Array[Vector3] = GarrisonView.path(offer[0], i)[0]
			ends[Vector3i((points[-1] * 10.0).round())] = true
			var long := 0.0
			for k: int in range(1, points.size()):
				long += points[k].distance_to(points[k - 1])
				# no way leads through a post
				for p: Vector2 in ArmouryModels.POSTS:
					var near := Geometry2D.get_closest_point_to_segment(p, Vector2(points[k].x, points[k].z), Vector2(points[k - 1].x, points[k - 1].z))
					check(near.distance_to(p) > 0.3, "%s %d goes around the post %s (%.2f)" % [D.keys()[offer[0]], i, p, near.distance_to(p)])
			var speed := long / (Garrison.WAY_IN[offer[0]] * GarrisonView.SECOND)
			check(speed > 0.5 and speed < 2.2, "%s: %.1f m at %.1f m/s" % [D.keys()[offer[0]], long, speed])
			for t: float in [0.0, 3.0, 8.0, 12.5, 30.0]:
				var how := ArmouryWork.look(offer[0], i, t)
				check(float(how[0]) > 1.0 and (float(how[1]) >= 0.0) == GarrisonView.sits_on(how[0]) or offer[0] == D.GRIND, "%s has something to do at %.1f" % [D.keys()[offer[0]], t])
	check(ends.size() == many, "a place for each")


func _care() -> void:
	var sim := _with_shed(3)
	var g := sim.garrison
	var id: int = g.soldiers.keys()[0]
	var c: Citizen = sim.population.citizens[id]
	var s := g.soldiers[id]
	g.fed.clear()
	var gained: Array[int] = []
	s.cared = -2
	for k: int in 2:
		var p := Garrison.Post.new()
		p.does = D.DUMMY
		p.lasts = 40
		var before := s.practice
		g._done(c, p)
		gained.append(s.practice - before)
		var w := Garrison.Post.new()
		w.does = D.MIRROR
		w.lasts = 30
		w.came = sim.tick - 40
		g._done(c, w)
	check(gained[0] == 40 and gained[1] == 50, "a quarter faster with a shining helmet (%s)" % [gained])
	check(g.cares(s), "it lasts")
	var kept: Dictionary[int, Garrison.Soldier] = {}
	Garrison._read(kept, Garrison._people(g.soldiers))
	check(kept[id].cared == s.cared, "saved")
	var old: Array = Garrison._people(g.soldiers)[0].slice(0, 13)
	Garrison._read(kept, [old])
	check(kept[id].cared == -2, "an old game does not know it yet")
	_until(sim, 1440 * 2, func() -> bool: return false)
	s.cared = sim.calendar.day(sim.tick) - 2
	check(not g.cares(s), "the day after tomorrow it is dull again")


func _racks() -> void:
	var sim := _with_shed(4)
	var g := sim.garrison
	for s: Garrison.Soldier in g.soldiers.values():
		s.arms = false
	var store := sim.stockpile.amount(GearSystem.ARMS)
	check(g.in_racks() == store, "nobody has a spear, so there is none but the spare ones")
	for s: Garrison.Soldier in g.soldiers.values():
		s.arms = true
	var on := g.soldiers.keys().filter(func(id: int) -> bool: return g.on_duty(sim.population.citizens[id], sim.calendar.minute_of_day(sim.tick))).size()
	check(g.in_racks() == store + 4 - on, "whoever is on duty has theirs along (%d of 4 are)" % on)
	check(ArmouryWork.things({D.GRIND: -1.0, D.DENTS: -1.0, D.SHAFT: -1.0} as Dictionary[int, float], 0.0, 99).filter(func(one: Array) -> bool: return one[0] == &"rack_spear").size() == ArmouryModels.MOST, "and the racks are never too full")


func _spare() -> void:
	var sim := _castle(false)
	check(not sim.garrison.has_armoury(), "no shed")
	check(_with_shed(1).garrison.has_armoury() and GearSystem.SPARE_SHED > GearSystem.SPARE, "with a shed more is kept ready")


func _days_there() -> void:
	var sim := _with_shed()
	var seen: Dictionary[int, int] = {}
	var cared := 0
	for i: int in 1440 * 5:
		sim.step()
		for p: Garrison.Post in sim.garrison.posts.values():
			if p.came == sim.tick and p.does in CARES:
				seen[p.does] = seen.get(p.does, 0) + 1
		if i % 1440 == 1200:
			cared = maxi(cared, sim.garrison.soldiers.values().filter(sim.garrison.cares).size())
	print("    in five days: ", seen, ", at most %d of 6 have cared" % cared)
	check(CARES.all(func(does: int) -> bool: return seen.has(does)), "everything there is done by somebody (%s)" % [seen])
	check(cared >= 3, "most have looked after their things (%d)" % cared)
