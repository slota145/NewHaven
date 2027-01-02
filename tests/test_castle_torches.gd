extends "res://tests/test_garrison.gd"
## Torches on the walls, lit one after the other by people with a pole, and the changing of the guard before the keep.


func run() -> void:
	_alone()
	_evening()


func _minute(sim: Simulation) -> int:
	return sim.calendar.minute_of_day(sim.tick)


## Nobody has to be there: walls without people have their torches too.
func _alone() -> void:
	var sim := _flat()
	var at := Vector2i(sim.region.heart) + Vector2i(-10, 14)
	check(sim.garrison.spots().is_empty() and sim.garrison.torches.list.is_empty(), "no castle, no torches")
	sim.walls.build(at, at + Vector2i(44, 0), W.HIGH)
	sim.garrison.spots()
	var torches := sim.garrison.torches
	check(torches.list.size() >= 5 and torches.list.size() <= 8, "one every few metres (%d)" % torches.list.size())
	sim.walls.build(at + Vector2i(0, 20), at + Vector2i(30, 20), W.PALISADE)
	sim.garrison.spots()
	check(torches.list.size() <= 8, "none on a palisade")
	var n := torches.list.size()
	sim.walls.towers.build_gate(at + Vector2i(20, 0), 0, 1, CastleTower.Top.BATTLEMENTS)
	sim.garrison.spots()
	check(torches.list.filter(func(t: CastleTorches.Torch) -> bool: return t.gate != 0).size() == 4, "two before the gate and two behind (%d, %d)" % [n, torches.list.size()])
	_until(sim, 1440, func() -> bool: return _minute(sim) == 12 * 60)
	check(not torches.list.any(torches.burns), "dark by day")
	_until(sim, 1440, func() -> bool: return _minute(sim) == CastleTorches.ALONE)
	check(torches.list.all(torches.burns), "they burn by themselves")
	_until(sim, 1440, func() -> bool: return _minute(sim) == 3 * 60)
	check(torches.list.all(torches.burns), "all night")
	_until(sim, 1440, func() -> bool: return _minute(sim) == CastleTorches.OUT)
	check(not torches.list.any(torches.burns), "until the morning")


func _evening() -> void:
	var sim := _castle(false)
	var g := sim.garrison
	var at_ := Vector2i(sim.region.heart) + Vector2i(-10, 14)
	check(sim.walls.towers.build_gate(at_ + Vector2i(22, 40), 0, 1, CastleTower.Top.BATTLEMENTS), "a gate")
	GarrisonCommand.new(12).apply(sim)
	_until(sim, 1440 * 2, func() -> bool: return g.soldiers.size() == 12)
	check(g.soldiers.size() == 12, "twelve have come")
	for s: Garrison.Soldier in g.soldiers.values():
		s.gambeson = true
		s.arms = true
	g._find_sergeant()
	_until(sim, 1440, func() -> bool: return _minute(sim) == GuardRelief.PICKED + 2)
	var relief := g.relief
	check(relief.is_on(), "they are chosen for the evening")
	check(relief.parts.size() == 8, "three pairs, one who leads, a drum (%d)" % relief.parts.size())
	for id: int in relief.parts:
		var night := Garrison.has_night(g.soldiers.keys().find(id), 12, sim.calendar.day(sim.tick))
		if relief.parts[id] < GuardRelief.LEADER:
			check(night == (relief.parts[id] >= GuardRelief.PAIRS), "who comes has the night before them")
	_until(sim, 1440, func() -> bool: return _minute(sim) == GuardRelief.PARADE.x + 5)
	var there := 0
	var at: Dictionary[int, int] = {}
	for id: int in relief.parts:
		var p: Garrison.Post = g.posts.get(id)
		if p and p.does == D.RELIEF and p.came >= 0:
			there += 1
			at[id] = sim.population.citizens[id].cell
	check(there >= 6, "most of them are there in time (%d)" % there)
	var d: Dictionary = bytes_to_var(var_to_bytes(sim.to_dict()))
	var other := _flat()
	other.from_dict(d)
	_until(other, 120, func() -> bool: return false)
	_until(sim, 120, func() -> bool: return false)
	var a := other.garrison.to_dict()
	var b := g.to_dict()
	for key: String in b:
		if a.get(key) != b[key]:
			print(key, " ", a.get(key), " / ", b[key])
	check(other.garrison.to_dict() == g.to_dict(), "saved in the middle of it, and both go on in the same way")
	# the next evening from the start
	_until(sim, 1440, func() -> bool: return _minute(sim) == GuardRelief.PARADE.x + 5)
	_until(sim, 400, func() -> bool: return _minute(sim) == GuardRelief.PARADE.y - 1)
	var watch := sim.population.citizens.values().filter(func(c: Citizen) -> bool: return c.act == Citizen.Act.WATCH and c.building_id == g.keeps()[0].id).size()
	check(watch <= GuardRelief.CROWD, "neighbours watch (%d)" % watch)
	print("crowd ", watch)
	_until(sim, 400, func() -> bool: return _minute(sim) == 19 * 60)
	var late := _flat()
	late.from_dict(bytes_to_var(var_to_bytes(sim.to_dict())) as Dictionary)
	_until(sim, 400, func() -> bool: return _minute(sim) == 21 * 60)
	_until(late, 400, func() -> bool: return _minute(late) == 21 * 60)
	check(late.garrison.to_dict() == g.to_dict(), "and saved with the pole in the hand")
	var torches := g.torches
	print("lit ", torches.lit.size(), " of ", torches.list.size())
	check(torches.lit.size() * 3 > torches.list.size(), "one way up in a far corner, and still people have lit many of them (%d of %d)" % [torches.lit.size(), torches.list.size()])
	_until(sim, 400, func() -> bool: return _minute(sim) == CastleTorches.SELF)
	check(torches.list.all(torches.burns), "and the others burn as well")
	check(g._told.has(&"first_torch") and g._told.has(&"first_relief"), "the chronicle knows")
	_until(sim, 800, func() -> bool: return _minute(sim) == 4 * 60)
	check(not g.posts.values().any(func(p: Garrison.Post) -> bool: return p.does in [D.TORCH, D.RELIEF]), "nobody is left behind with the pole")
	_shows()


## The view follows the same clock: nobody jumps, and everybody ends where the sides have changed.
func _shows() -> void:
	for part: int in GuardRelief.DRUMMER + 1:
		var was: Array = ReliefShow.look(part, -1.0)
		check((was[0] as Vector2).is_equal_approx(GuardRelief.stands(part)), "part %d begins at its place" % part)
		var t := -1.0
		var far := 0.0
		while t < ReliefShow.LONG:
			t += 0.05
			var now: Array = ReliefShow.look(part, t)
			far = maxf(far, (now[0] as Vector2).distance_to(was[0]))
			was = now
		check(far < 0.12, "part %d walks and does not fly (%.2f)" % [part, far])
		check((was[0] as Vector2).is_equal_approx(GuardRelief.stands(part, true)), "part %d ends on the other side" % part)
	for i: int in GuardRelief.PAIRS:
		var near := INF
		var t := 0.0
		while t < ReliefShow.LONG:
			for k: int in GuardRelief.PAIRS:
				near = minf(near, (ReliefShow.look(i, t)[0] as Vector2).distance_to(ReliefShow.look(GuardRelief.PAIRS + k, t)[0]))
			t += 0.05
		check(near > 0.55, "nobody walks through another (%.2f)" % near)
