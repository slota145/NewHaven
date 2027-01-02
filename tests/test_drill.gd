extends "res://tests/test_garrison.gd"
## Drill before the keep, where one person always turns the wrong way, and washing on a rope between two towers.


func run() -> void:
	_steps()
	_ropes()
	_days()


func _minute(sim: Simulation) -> int:
	return sim.calendar.minute_of_day(sim.tick)


func _to(sim: Simulation, minute: int) -> void:
	_until(sim, 1441, func() -> bool: return _minute(sim) == minute)


## The same steps for everybody but one, nobody through anybody else, and nobody off the ground.
func _steps() -> void:
	for part: int in GuardDrill.ROWS:
		var end: Array = DrillShow.look(part, DrillShow.LONG, 3, part == GuardDrill.ODD)
		check((end[0] as Vector2).distance_to(GuardDrill.PLACES[part]) < 0.01, "part %d ends where it began" % part)
		check(absf(wrapf((end[1] as float) - PI, -PI, PI)) < 0.01, "and looks at whoever leads")
	var nearest := INF
	var t := 0.0
	var apart := 0.0
	while t < DrillShow.LONG:
		var at: Array[Vector2] = []
		for part: int in GuardDrill.ROWS:
			var how: Array = DrillShow.look(part, t, 3, part == GuardDrill.ODD)
			at.append(how[0])
			check(absf(at[part].x) < GuardRelief.HALF.x + 0.5 and absf(at[part].y) < GuardRelief.HALF.y + 0.5, "on the ground")
		at.append(GuardDrill.LEADS)
		at.append(DrillShow.gull(t, false)[0])
		for i: int in at.size():
			for k: int in i:
				nearest = minf(nearest, at[i].distance_to(at[k]))
		apart = maxf(apart, absf(wrapf(float(DrillShow.look(0, t, 3, true)[1]) - float(DrillShow.look(1, t, 3, false)[1]), -PI, PI)))
		t += 0.1
	check(nearest > 0.75, "nobody walks through anybody (%.2f m)" % nearest)
	check(apart > 3.0, "one looks the other way")


## Towers, and whether there is a rope between them.
func _ropes() -> void:
	var sim := _flat()
	var at := Vector2i(sim.region.heart) + Vector2i(-10, 14)
	var top := CastleTower.Top.BATTLEMENTS
	var towers := sim.walls.towers
	check(towers.build(at, CastleTower.Shape.ROUND, 1, top) and towers.build(at + Vector2i(20, 0), CastleTower.Shape.SQUARE, 1, top), "two towers")
	sim.garrison.spots()
	check(sim.garrison.laundry.lines.is_empty(), "without a keep nobody washes")
	check(sim.buildings.place(&"castle_keep", at + Vector2i(0, 12), 0) > 0, "a keep")
	_until(sim, 2500, func() -> bool: return sim.buildings.buildings.values().all(func(b: Building) -> bool: return b.done))
	sim.garrison.spots()
	var lines := sim.garrison.laundry.lines
	check(lines.size() == 1, "one rope between them (%d)" % lines.size())
	if lines.is_empty():
		return
	check(lines[0].room >= 8, "with room for a lot (%d)" % lines[0].room)
	check(towers.build(at + Vector2i(10, 0), CastleTower.Shape.ROUND, 3, CastleTower.Top.CONE), "a tower with a roof in between")
	sim.garrison.spots()
	check(sim.garrison.laundry.lines.is_empty(), "no rope through it")


func _days() -> void:
	var sim := _castle(false)
	sim.weather.forced = 0.0
	var at := Vector2i(sim.region.heart) + Vector2i(-10, 14)
	check(sim.walls.towers.build(at + Vector2i(44, 18), CastleTower.Shape.ROUND, 1, CastleTower.Top.BATTLEMENTS), "another tower in the wall")
	var g := sim.garrison
	GarrisonCommand.new(9).apply(sim)
	_until(sim, 1440 * 2, func() -> bool: return g.soldiers.size() == 9)
	for s: Garrison.Soldier in g.soldiers.values():
		s.gambeson = true
		s.arms = true
	g._find_sergeant()
	g.spots()
	check(g.laundry.lines.size() == 1, "a rope over the wall (%d)" % g.laundry.lines.size())
	_to(sim, 1)
	var odd := 0
	var hung := 0
	var taken := 0
	var drilled := 0
	for day: int in 3:
		_to(sim, 9 * 60)
		if day == 0:
			_same(sim, 60, "saved in the morning")
		_to(sim, 12 * 60 + 30)
		var l := g.laundry.lines[0]
		hung += 1 if l.share == 1.0 else 0
		check(l.share == 0.0 or l.share == 1.0, "not left half done (%.2f)" % l.share)
		check(g.drill.is_on() and g.drill.parts.size() >= 5, "chosen for the drill (%d)" % g.drill.parts.size())
		check(odd == 0 or odd == g.drill.odd, "always the same one")
		odd = g.drill.odd
		check(g.drill.parts.get(odd, GuardDrill.ODD) == GuardDrill.ODD, "in the place with room beside it")
		var before: Dictionary[int, int] = {}
		for id: int in g.soldiers:
			before[id] = g.soldiers[id].practice
		_to(sim, GuardDrill.DRILL.x + 4)
		var there := 0
		for id: int in g.drill.parts:
			var p: Garrison.Post = g.posts.get(id)
			there += 1 if p and p.does == D.DRILL and p.came >= 0 else 0
		if there < g.drill.parts.size() - 1:
			for id: int in g.drill.parts:
				var p: Garrison.Post = g.posts.get(id)
				print(g.drill.parts[id], " ", D.keys()[p.does] if p else "-", " ", p.came - sim.tick if p else 0, " ", p.ends - sim.tick if p else 0, " act ", sim.population.citizens[id].act, " duty ", g.duty(sim.population.citizens[id], _minute(sim)))
		check(there >= g.drill.parts.size() - 1, "they are there in time (%d of %d)" % [there, g.drill.parts.size()])
		if day == 1:
			_same(sim, 60, "saved in the middle of the drill")
		_to(sim, GuardDrill.DRILL.y + 12)
		for id: int in g.drill.parts:
			drilled += 1 if g.soldiers[id].practice > before[id] else 0
		_to(sim, GuardRelief.PARADE.x + 5)
		var relieved := g.posts.values().filter(func(p: Garrison.Post) -> bool: return p.does == D.RELIEF and p.came >= 0).size()
		check(relieved >= g.relief.parts.size() - 2, "and in time for the changing of the guard (%d of %d)" % [relieved, g.relief.parts.size()])
		_to(sim, 20 * 60)
		taken += 1 if l.share == 0.0 else 0
	check(hung == 3, "washing was hung out every morning (%d)" % hung)
	check(taken == 3, "and is in again in the evening (%d)" % taken)
	check(drilled >= 12, "drill makes them better (%d)" % drilled)
	# a shower
	_to(sim, 12 * 60 + 40)
	var l := g.laundry.lines[0]
	check(l.share == 1.0, "it hangs")
	sim.weather.forced = 1.0
	var tick := sim.tick
	_until(sim, 400, func() -> bool: return l.share == 0.0)
	check(l.share == 0.0 and sim.tick - tick < 330, "somebody runs when it rains (%d ticks)" % (sim.tick - tick))
	_to(sim, GuardDrill.DRILL.x + 10)
	check(not g.posts.values().any(func(p: Garrison.Post) -> bool: return p.does == D.DRILL), "no drill in the rain")
	sim.weather.forced = 0.0
	var last: CastleTower = sim.walls.towers.list.values()[1]
	sim.walls.build(Vector2i(last.middle()), Vector2i(last.middle()), W.REMOVE)
	sim.step()
	g.spots()
	check(g.laundry.lines.is_empty(), "without the tower no rope")


func _same(sim: Simulation, ticks: int, text: String) -> void:
	var other := _flat()
	other.weather.forced = sim.weather.forced
	other.from_dict(bytes_to_var(var_to_bytes(sim.to_dict())) as Dictionary)
	_until(other, ticks, func() -> bool: return false)
	_until(sim, ticks, func() -> bool: return false)
	var a := other.garrison.to_dict()
	var b := sim.garrison.to_dict()
	for key: String in b:
		if a.get(key) != b[key]:
			print(key, " ", a.get(key), " / ", b[key])
	check(a == b, text)
