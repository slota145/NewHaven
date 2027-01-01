extends "res://tests/test_base.gd"
## Guns and engines of the castle: where they stand, which way they look, how people get up to them, put them together and
## practise, what they hit; the governor shoots as well; nothing flies where people, ships or houses are.

const W := WallSystem.Kind
const K := CastleEngine.Kind


func run() -> void:
	_places()
	_ways()
	_targets()
	_goods()
	_by_hand()
	_governor()
	_gone()
	_saved()


func _flat(free := true) -> Simulation:
	var setup := GameSetup.new()
	setup.region_size = 192
	setup.free_building = free
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.region.heights.fill(sim.region.water_level + 8)
	sim.region.terrain.fill(RegionMap.MEADOW)
	sim.region.crags.fill(0)
	sim.region.remove_trees_in(Rect2i(0, 0, 192, 192))
	for z: int in range(110, 192):
		for x: int in 192:
			sim.region.heights[sim.region.index(x, z)] = sim.region.water_level - 16
			sim.region.terrain[sim.region.index(x, z)] = RegionMap.WATER
	sim.paths.update_rect(Rect2i(0, 0, 192, 192))
	return sim


func _castle(free := true) -> Simulation:
	var sim := _flat(free)
	sim.walls.build(Vector2i(60, 90), Vector2i(120, 90), W.HIGH)
	sim.walls.build(Vector2i(70, 80), Vector2i(78, 88), W.LOW, true)
	sim.walls.towers.build(Vector2i(100, 90), CastleTower.Shape.SQUARE, 1, CastleTower.Top.BATTLEMENTS)
	sim.walls.towers.build(Vector2i(118, 90), CastleTower.Shape.ROUND, 1, CastleTower.Top.CONE)
	return sim


func _places() -> void:
	var sim := _castle()
	var e := sim.engines
	check(e.plan(Vector2(85, 90.5), K.CANNON).problem == "", "a gun fits on a high wall: %s" % e.plan(Vector2(85, 90.5), K.CANNON).problem)
	check(e.plan(Vector2(85, 90.5), K.BALLISTA).problem == "", "so does a ballista")
	check(e.plan(Vector2(85, 90.5), K.MANGONEL).problem.contains("Za ciasno"), "a mangonel needs more room")
	check(e.plan(Vector2(74, 84), K.TREBUCHET).problem == "", "a trebuchet has it on a platform: %s" % e.plan(Vector2(74, 84), K.TREBUCHET).problem)
	check(e.plan(Vector2(101, 91), K.MANGONEL).problem == "", "a mangonel on a tower: %s" % e.plan(Vector2(101, 91), K.MANGONEL).problem)
	check(e.plan(Vector2(101, 91), K.MANGONEL).engine.floor_cm == sim.walls.towers.at(Vector2(100, 90)).top_cm(), "up on its top")
	check(e.plan(Vector2(118, 90), K.BALLISTA).problem.contains("dach"), "not on a roof")
	check(e.plan(Vector2(40, 40), K.BALLISTA).problem != "", "not on the meadow")
	check(e.plan(Vector2(85, 90.5), K.CANNON).engine.way().y > 0.6, "it looks to the sea by itself")
	check(e.build(Vector2(85, 90.5), K.CANNON) and not e.build(Vector2(85, 90.5), K.CANNON, 0) or e.list.size() == 2 and e.list.values()[0].at().distance_to(e.list.values()[1].at()) > 2.0, "never one within another")
	var one: CastleEngine = e.list.values()[0]
	e.turn_to(one.id, 8)
	check(one.turn == 8 and one.way().y < -0.99, "turned by hand")


func _ways() -> void:
	var sim := _castle()
	var one := sim.engines.plan(Vector2(80, 90.5), K.BALLISTA).engine
	var up := sim.castle_ways.find(one.at(), one.height())
	check(up != null and up.points.size() > 2 and up.points[0].y < up.points[-1].y - 5.0, "there is a way up")
	check(up.ladder() >= 0 or 2 in up.parts, "by a ladder or through a tower")
	check(absf(up.points[-1].x - 80.0) < 1.6 and up.foot >= 0 and sim.paths.can_stand(up.foot % 192, floori(up.foot / 192.0)), "from the ground to the engine")
	sim.walls.build(Vector2i(82, 88), Vector2i(90, 88), W.STAIRS)
	one = sim.engines.plan(Vector2(100, 90), K.MANGONEL).engine
	var tower := sim.castle_ways.find(one.at(), one.height())
	check(tower != null and 2 in tower.parts, "up a tower one goes inside")
	for i: int in range(1, up.points.size()):
		if up.parts[i] == 0 and absf(up.points[i].y - up.points[i - 1].y) > 1.2:
			check(false, "no leaps on foot")


func _targets() -> void:
	var sim := _castle()
	for kind: int in [K.CANNON, K.BALLISTA]:
		var p := sim.engines.plan(Vector2(85, 90.5), kind)
		var far := p.engine.targets.all(func(t: Array) -> bool:
			var d := Vector2(t[0], t[1]).distance_to(p.engine.at())
			return d >= CastleEngine.NEAR[kind] and d <= CastleEngine.FAR[kind] and absf(wrapf(atan2(t[0] - p.engine.at().x, t[1] - p.engine.at().y) - p.engine.yaw(), -PI, PI)) <= CastleEngine.ASIDE[kind])
		check(p.engine.targets.size() == 3 and far, "three targets before %s, within reach" % p.engine.title())
		check(p.engine.targets[0][2] == CastleEngine.Target.RAFT, "on the water there is a raft")
	var land := sim.engines.plan(Vector2(85, 90.5), K.BALLISTA, 8)
	check(land.engine.targets.size() > 0 and land.engine.targets.all(func(t: Array) -> bool: return t[2] == CastleEngine.Target.DUMMY and t[1] < 90.0), "towards the land straw ravens on the meadow (%d)" % land.engine.targets.size())
	var dummy := land.engine.target(0)
	var id := sim.buildings.place(&"house_small", Vector2i(dummy) - Vector2i(3, 3), 0)
	check(id > 0, "a house is built there")
	land = sim.engines.plan(Vector2(85, 90.5), K.BALLISTA, 8)
	check(land.engine.targets.all(func(t: Array) -> bool: return Vector2(t[0], t[1]).distance_to(dummy) > 4.0), "no targets by a house")
	check(sim.engines.in_the_way(land.engine, dummy) != "", "and nobody shoots at it")


func _goods() -> void:
	var sim := _castle(false)
	check(not sim.engines.build(Vector2(85, 90.5), K.BALLISTA) and sim.engines.list.is_empty(), "without the privilege there are none")
	sim.setup.free_building = true
	for one: Array in [[85, K.CANNON], [92, K.BALLISTA]]:
		sim.engines.build(Vector2(one[0], 90.5), one[1])
	sim.setup.free_building = false
	check(sim.engines.short() == 0, "both are paid for")
	var gun := sim.engines.plan(Vector2(66, 90.5), K.CANNON).engine
	gun.id = 77
	sim.engines.list[77] = gun
	check(sim.engines.short() == 1 and sim.battery.wants_to_buy(), "a gun that is missing is asked for")
	sim.stockpile.add(&"cannon", 1)
	sim.stockpile.add(&"wood", 200)
	var wood := sim.stockpile.amount(&"wood")
	sim.engines._pay(gun)
	check(gun.phase == CastleEngine.Phase.BUILDS and sim.stockpile.amount(&"cannon") == 0 and sim.stockpile.amount(&"wood") == wood - 2, "when it has come it is put there")
	sim.engines.remove(77)
	check(sim.stockpile.amount(&"cannon") == 1, "and it comes back whole")


func _until(sim: Simulation, most: int, done: Callable) -> bool:
	for i: int in most:
		sim.step()
		if done.call():
			return true
	return false


func _by_hand() -> void:
	var sim := _castle()
	sim.engines.build(Vector2(85, 90.5), K.BALLISTA)
	var e: CastleEngine = sim.engines.list.values()[0]
	check(_until(sim, 3000, func() -> bool: return e.phase == CastleEngine.Phase.READY), "people put it together")
	check(_until(sim, 400, func() -> bool: return sim.engines.jobs.is_empty()), "and come down again")
	check(_until(sim, 2400, func() -> bool: return e.work != null and e.work.start >= 0), "the next day they practise")
	var w := e.work
	check(w.crew.size() == 2 and sim.engines.present(e) == 2, "two of them, up there")
	var c: Citizen = sim.population.citizens[w.crew[0]]
	check(c.act == Citizen.Act.ENGINE and c.walk == null and c.cell == sim.engines.way_of(e).foot, "they are at it")
	check(_until(sim, 300, func() -> bool: return e.work == null) and e.count >= CastleEngine.SHOTS and e.drills >= 1, "%d shots" % e.count)
	check(sim.engines.crew_hits >= 1, "some of them hit (%d)" % sim.engines.crew_hits)
	check(_until(sim, 400, func() -> bool: return sim.engines.jobs.is_empty()), "then everybody goes home")
	check(_until(sim, 100, func() -> bool: return range(e.targets.size()).all(func(i: int) -> bool: return e.stands(i))), "and the targets are put up again")
	check(EngineSystem.skill(e) > 0.45, "the crew gets better")


func _governor() -> void:
	var sim := _castle()
	sim.engines.build(Vector2(85, 90.5), K.CANNON)
	sim.engines.build(Vector2(74, 84), K.TREBUCHET)
	var e: CastleEngine = sim.engines.list.values()[0]
	check(not sim.engines.governor_shoots(e.id, 0.0, 50.0), "not before it is ready")
	for one: CastleEngine in sim.engines.list.values():
		one.phase = CastleEngine.Phase.READY
	sim.setup.free_building = false
	check(not sim.engines.governor_shoots(e.id, 0.0, 50.0), "a gun needs powder")
	sim.stockpile.add(&"powder", 1)
	var to := e.target(1)
	var aim := to - e.at()
	check(sim.engines.governor_shoots(e.id, atan2(aim.x, aim.y), aim.length()), "then it goes off")
	check(sim.stockpile.amount(&"powder") == 0 and e.charges == EngineSystem.CHARGES - 1, "one keg is enough for some shots")
	for i: int in 30:
		sim.engines.step()
		sim.tick += 1
	check(sim.engines.hits == 1 and not e.stands(1), "a hit")
	check(e.within(e.yaw() + 2.0, 900.0).is_equal_approx(Vector2(e.yaw() + CastleEngine.ASIDE[K.CANNON], CastleEngine.FAR[K.CANNON])), "it goes only so far")
	var far: CastleEngine = sim.engines.list.values()[1]
	var cheese := 0
	for i: int in 9:
		sim.engines.governor_shoots(far.id, 0.0, 70.0)
		cheese += 1 if far.shots[-1].cheese else 0
	check(cheese == 1, "now and then somebody has put a cheese into the sling")


func _gone() -> void:
	var sim := _castle()
	sim.engines.build(Vector2(85, 90.5), K.BALLISTA)
	sim.walls.build(Vector2i(84, 90), Vector2i(87, 90), W.REMOVE)
	sim.step()
	check(sim.engines.list.is_empty(), "without its wall it is carried off")
	sim.engines.build(Vector2(100, 90), K.MANGONEL)
	var low: int = sim.engines.list.values()[0].floor_cm
	sim.walls.towers.build(Vector2i(100, 90), CastleTower.Shape.SQUARE, 2, CastleTower.Top.BATTLEMENTS)
	sim.step()
	check(sim.engines.list.size() == 1 and sim.engines.list.values()[0].floor_cm == low + CastleTower.STOREY, "a higher tower lifts it")


func _saved() -> void:
	var sim := _castle()
	sim.engines.build(Vector2(85, 90.5), K.BALLISTA)
	sim.engines.build(Vector2(74, 84), K.TREBUCHET)
	for i: int in 700:
		sim.step()
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.engines.to_dict()))
	var other := EngineSystem.new(sim)
	other.from_dict(d)
	check(JSON.stringify(other.to_dict()) == JSON.stringify(sim.engines.to_dict()), "kept as it is")
