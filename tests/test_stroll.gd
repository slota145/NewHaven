extends "res://tests/test_base.gd"
## The governor walks through the settlement: where one can go, what is in the way, what the camera sees, who greets.


func run() -> void:
	_roads()
	_walls()
	_trees()
	_sight()
	_looks()
	_words()
	_angling()
	_deeds()
	_chopping()
	_knots()
	_crates()
	_gull()
	_helm()
	_ship()
	_tail()
	await _game()


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.stockpile.add(&"bread", 900)
	return sim


func _walker(sim: Simulation) -> Stroll:
	var level := func(at: Vector2) -> float: return maxf(sim.roads.height_m(floori(at.x), floori(at.y)), sim.region.water_level_m() - 0.1)
	return Stroll.new(sim, level, level)


func _go(w: Stroll, way: Vector2, run_ := false, seconds := 2.0) -> void:
	for i: int in roundi(seconds * 30.0):
		w.step(way, run_, 1.0 / 30.0)


## A wide level piece of grass near the camp: its middle.
func _meadow(sim: Simulation, half: int) -> Vector2:
	var size := sim.region.size
	var camp := Walk.centre(sim.routine.camp(), size)
	var best := Vector2(-1, -1)
	for z: int in range(half + 2, size - half - 2, 2):
		for x: int in range(half + 2, size - half - 2, 2):
			var fits := Vector2(x, z).distance_to(camp) > half + 6.0
			for cell: int in FieldPlan.rect_cells(Rect2i(x - half, z - half, half * 2 + 1, half * 2 + 1), size) if fits else PackedInt32Array():
				fits = fits and not sim.region.has_tree(cell) and sim.paths.can_stand(cell % size, floori(float(cell) / size)) \
					and absf(sim.region.height_m(cell % size, floori(float(cell) / size)) - sim.region.height_m(x, z)) < 0.6
			if fits and (best.x < 0 or Vector2(x, z).distance_to(camp) < best.distance_to(camp)):
				best = Vector2(x + 0.5, z + 0.5)
	return best


func _roads() -> void:
	var sim := _sim()
	var before := JSON.stringify(sim.to_dict())
	var w := _walker(sim)
	var at := _meadow(sim, 6)
	check(w.start(at) and w.at.distance_to(at) < 1.0, "starts where the player looks")
	_go(w, Vector2(1, 0), false, 2.0)
	check(absf(w.at.x - at.x - Stroll.WALK * 2.0) < 0.6 and absf(w.at.y - at.y) < 0.1, "walks to the right (%s)" % (w.at - at))
	check(not w.running and absf(w.yaw - PI * 0.5) < 0.1, "and looks there")
	w.start(at)
	_go(w, Vector2(0, -1), true, 1.0)
	check(w.running and at.y - w.at.y > Stroll.WALK * 1.2, "runs (%.1f m)" % (at.y - w.at.y))
	_go(w, Vector2.ZERO, false, 0.5)
	check(w.speed == 0.0, "stands")
	_go(w, Vector2(0.3, 0), false, 1.0)
	check(w.speed < Stroll.WALK * 0.5 and w.speed > 0.0, "a little push: slowly")
	# in the middle of the sea: to the shore
	var shape := RegionShape.of(sim.region)
	check(w.start(Vector2(shape.bay_x, shape.coast_z(shape.bay_x) + 14.0)) and w.open(w.at), "from the water to the land")
	var dry := true
	for i: int in 40:
		_go(w, Vector2(sin(i * 1.7) * 0.4, 1), true, 0.5)
		dry = dry and w.open(w.at)
	check(dry, "never into the water")
	check(JSON.stringify(sim.to_dict()) == before, "the simulation knows nothing of it")


func _walls() -> void:
	var sim := _sim()
	var at := _meadow(sim, 7)
	var id := sim.buildings.place(&"house_small", Vector2i(at.floor()) + Vector2i(-2, -2), 0)
	check(id > 0, "a house stands there")
	if id <= 0:
		return
	var b: Building = sim.buildings.buildings[id]
	var rect := Rect2(b.rect())
	var w := _walker(sim)
	for way: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 0.7), Vector2(-0.6, 1)]:
		w.start(rect.get_center() - way * (rect.size.length() * 0.5 + 1.5))
		var from := w.at
		var inside := false
		for i: int in 40:
			w.step(way, true, 0.1)  # at ten pictures a second
			inside = inside or not w.open(w.at)
		check(not inside and w.at.distance_to(from) > 0.3, "not through the house (%s)" % way)
	# along a wall: slides
	w.start(Vector2(rect.position.x - 1.0, rect.get_center().y))
	var before := w.at
	_go(w, Vector2(0.8, 0.6), false, 1.5)
	check(w.at.y - before.y > 1.0, "slides along the wall (%s)" % (w.at - before))
	# a quay is climbed over the ramp, not over its wall
	var port := _sim()
	var shape := RegionShape.of(port.region)
	var o := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not port.region.is_water(o.x, o.y + 1):
		o.y += 1
	port.roads.build(o + Vector2i(-6, -1), o + Vector2i(6, 9), RoadSystem.Kind.QUAY_HIGH)
	var q := _walker(port)
	q.start(Vector2(o.x, o.y - 8))
	_go(q, Vector2(0, 1), true, 5.0)
	check(port.roads.has_deck(port.region.index(floori(q.at.x), floori(q.at.y))) and q.at.y > o.y + 2, "up onto the quay (%s of %s)" % [q.at, o])
	_go(q, Vector2(0, 1), true, 5.0)
	_go(q, Vector2(1, 0), true, 5.0)
	check(port.roads.has_deck(port.region.index(floori(q.at.x), floori(q.at.y))), "and not over its edge into the sea")
	check(absf(q.height - port.roads.height_m(floori(q.at.x), floori(q.at.y))) < 0.1, "stands on it")


func _trees() -> void:
	var sim := _sim()
	var w := _walker(sim)
	var bumped := 0
	for i: int in range(0, sim.region.tree_cells.size(), 23):
		var tree: int = sim.region.tree_cells[i]
		if not sim.region.has_tree(tree):
			continue
		var root3 := FellingView.tree_at(sim.region, tree).origin
		var root2 := Vector2(root3.x, root3.z)
		w.start(root2 + Vector2(1.6, 0.05))
		var near := INF
		for k: int in 40:
			w.step(root2 - w.at, false, 0.05)
			near = minf(near, w.at.distance_to(root2))
		bumped += 1 if near < Stroll.TRUNK - 0.05 else 0
	check(bumped == 0, "round every trunk (%d)" % bumped)


func _sight() -> void:
	var sim := _sim()
	var at := _meadow(sim, 7)
	var w := _walker(sim)
	var ground := sim.region.height_m(floori(at.x), floori(at.y))
	var eyes := Vector3(at.x, ground + 1.5, at.y)
	check(w.sight(eyes, eyes + Vector3(0, 2, 5)) == 1.0, "a free look over the grass")
	check(w.sight(eyes, eyes + Vector3(0, -3, 5)) < 0.7, "not through the ground")
	sim.buildings.place(&"house_small", Vector2i(at.floor()) + Vector2i(-2, 2), 0)
	var part := w.sight(eyes, eyes + Vector3(0, 1.5, 6))
	check(part < 0.6 and part > 0.1, "the wall of a house is in the way (%.2f)" % part)


func _looks() -> void:
	SoundSettings.file = "user://test_stroll.cfg"
	DirAccess.remove_absolute(SoundSettings.file)
	var g := GovernorLook.read()
	check(not g.chosen and g.coat == 0, "at first as he comes")
	g.female = true
	g.coat = 2
	g.feather = 4
	g.keep()
	var again := GovernorLook.read()
	check(again.chosen and again.female and again.coat == 2 and again.feather == 4, "the clothes are remembered")
	var config := ConfigFile.new()
	config.load(SoundSettings.file)
	config.set_value(GovernorLook.SECTION, "hat", 99)
	config.set_value(GovernorLook.SECTION, "skin", "?")
	config.save(SoundSettings.file)
	again = GovernorLook.read()
	check(again.hat < GovernorLook.HATS.size() and again.skin == 0, "a spoilt file does no harm")
	DirAccess.remove_absolute(SoundSettings.file)
	SoundSettings.file = "user://settings.cfg"
	for female: bool in [false, true]:
		again.female = female
		for i: int in 3:
			again.style = i
			again.beard = i
			var box := again.mesh().get_aabb()
			check(box.position.y > -0.05 and box.end.y > 1.8 and box.end.y < 2.2, "stands on the ground, hat on (%s)" % box)


func _words() -> void:
	var sim := _sim()
	sim.population.land_settlers(4, 7, sim.routine.camp(), sim.tick, 0)
	for i: int in 9 * 60:
		sim.step()
	var chatter := Chatter.new(sim)
	chatter.among = true
	var greeted := 0
	for lady: bool in [false, true]:
		chatter.lady = lady
		for c: Citizen in sim.population.citizens.values():
			for waved: bool in [false, true]:
				var text := chatter.hail(c, waved)
				if text == "":
					continue
				greeted += 1
				check(not text.contains("{") and not text.contains("[") and not text.contains("gubernatorze" if lady else "ani gubernator"), "to the right person: " + text)
			for poke: int in 6:
				check(not chatter.line(c, poke) in SpeechLines.LINES[&"poked"], "no word of a finger from the sky")
	check(greeted > 6, "people greet (%d)" % greeted)
	for tag: StringName in [&"hail_tail", &"hail_fishing", &"hail_fish", &"hail_chopping", &"hail_felled", &"hail_streak", &"hail_wood", &"hail_forge", &"hail_forged", &"hail_pot", &"hail_potted", &"hail_bake", &"hail_baked", &"hail_crate", &"hail_gull", &"hail_helm", &"hail", &"hail_wave", &"hail_child", &"hail_harbour", &"hail_rain", &"hail_winter"]:
		check(SpeechLines.LINES.has(tag) and not SpeechLines.LINES[tag].is_empty(), "words for %s" % tag)


func _angling() -> void:
	var sim := _sim()
	var shape := RegionShape.of(sim.region)
	var x := floori(shape.bay_x)
	var z := floori(shape.coast_z(shape.bay_x)) - 8
	while not sim.region.is_water(x, z + 1):
		z += 1
	var yaw := Angling.spot(sim, Vector2(x + 0.5, z + 0.5), PI)
	check(yaw != INF and cos(yaw) > 0.3, "from the beach one fishes towards the sea (%.2f)" % yaw)
	check(Angling.spot(sim, _meadow(sim, 6), 0.0) == INF, "no fish in the grass")
	check(Angling.spot(sim, Vector2(x + 0.5, z + 0.5), PI, func(_at: Vector2) -> bool: return false) == INF, "nor under a ship")
	var a := Angling.new()
	a.rng.seed = 5
	var said: Array[String] = []
	var boots := [0]
	a.told.connect(func(words: String) -> void: said.append(words))
	a.landed.connect(func(boot: bool) -> void: boots[0] += int(boot))
	var until := func(state: Angling.State) -> void:
		for i: int in 600:
			if a.state == state:
				return
			a.step(0.05)
	a.start()
	until.call(Angling.State.WAIT)
	a.strike()
	check(a.state == Angling.State.MISS and a.fish == 0 and said.size() == 1, "too early")
	until.call(Angling.State.BITE)
	a.strike()
	check(a.state == Angling.State.LIFT and a.fish == 0, "at the right moment; not in the basket yet")
	until.call(Angling.State.CAST)
	check(a.fish + boots[0] == 1, "in the basket now")
	until.call(Angling.State.BITE)
	until.call(Angling.State.MISS)
	check(a.fish + boots[0] == 1 and a.state == Angling.State.MISS, "too late")
	for i: int in 9000:
		if a.state == Angling.State.BITE:
			a.strike()
		a.step(0.05)
	check(a.fish == Angling.BASKET and not a.busy(), "a full basket is enough")
	a.start()
	check(not a.busy(), "no more fits in")
	for words: String in said:
		check(words.length() > 5 and words.length() < 75, words)


func _deeds() -> void:
	var sim := _sim()
	var before := sim.stockpile.amount(&"fish")
	sim.submit(GovernorBringsCommand.new(&"fish", 3))
	sim.step()
	check(sim.stockpile.amount(&"fish") == before + 3 and sim.governor.brought[&"fish"] == 3, "the catch is in the store")
	sim.submit(GovernorBringsCommand.new(&"gold", 99))
	sim.submit(GovernorBringsCommand.new(&"fish", 9999))
	sim.submit(GovernorBringsCommand.new(&"fish", -2))
	sim.step()
	check(sim.stockpile.amount(&"fish") == before + 3 + GovernorDeeds.LOAD, "nobody carries more than a basket, or gold")
	var told := 0
	for entry: Dictionary in sim.chronicle.entries:
		told += 1 if entry["k"] == "first_deed" else 0
	check(told == 1, "written down once")
	var again := _sim()
	again.governor.from_dict(JSON.parse_string(JSON.stringify(sim.governor.to_dict())))
	check(again.governor.to_dict() == sim.governor.to_dict(), "saved")


func _chopping() -> void:
	var c := Chopping.new()
	c.rng.seed = 3
	var done := [0]
	var said: Array[String] = []
	c.split.connect(func() -> void: done[0] += 1)
	c.told.connect(func(words: String) -> void: said.append(words))
	var until := func(how: Chopping.Hit) -> bool:
		for i: int in 900:
			if c.state == Chopping.State.AIM and c.would() == how and (how != Chopping.Hit.FAIR or c.part < Chopping.RIGHT):
				return true
			c.step(0.02)
		return false
	c.start()
	c.strike()
	check(c.state == Chopping.State.PLACE, "first the log on the block")
	check(until.call(Chopping.Hit.MISS), "far from it")
	check(c.ring() > 0.3, "the ring is wide")
	c.strike()
	check(until.call(Chopping.Hit.FAIR) and c.cracked == 0 and said.size() == 1, "a miss does nothing to the log")
	c.strike()
	check(until.call(Chopping.Hit.FAIR) and c.cracked == 2 and c.wood == 0, "a fair stroke cracks it")
	c.strike()
	for i: int in 100:
		c.step(0.02)
	check(c.wood == 1 and done[0] == 1 and not c.busy(), "the second one splits it")
	for i: int in 10:
		c.start()
		if not c.busy():
			break
		until.call(Chopping.Hit.CLEAN)
		check(absf(c.ring()) < 0.15, "a clean stroke is where the rings meet")
		c.strike()
		for k: int in 100:
			c.step(0.02)
	check(c.wood == GovernorDeeds.LOAD and done[0] == GovernorDeeds.LOAD and c.streak == GovernorDeeds.LOAD - 1, "one clean stroke each, until the arms are full (%d, %d)" % [c.wood, c.streak])
	for words: String in said:
		check(words.length() > 5 and words.length() < 75, words)


## Where a woodcutters' hut can stand with free ground around, nearest to the camp.
func _hut_place(sim: Simulation) -> Vector2i:
	var size := sim.region.size
	var camp := Walk.centre(sim.routine.camp(), size)
	var best := Vector2i(-1, -1)
	for z: int in range(4, size - 14, 2):
		for x: int in range(4, size - 14, 2):
			if best.x >= 0 and Vector2(x, z).distance_to(camp) >= Vector2(best).distance_to(camp) \
					or sim.buildings.check(&"woodcutter", Vector2i(x, z), 0) != BuildingSystem.Problem.NONE:
				continue
			var fits := true
			for cell: int in FieldPlan.rect_cells(Rect2i(x - 1, z - 1, 11, 9), size):
				fits = fits and not sim.region.has_tree(cell) and sim.paths.can_stand(cell % size, floori(float(cell) / size)) \
					and absf(sim.region.height_m(cell % size, floori(float(cell) / size)) - sim.region.height_m(x, z)) < 0.6
			if fits:
				best = Vector2i(x, z)
	return best


## The knotty logs at the huts: a few each day, and only what was split can be brought.
func _knots() -> void:
	var sim := _sim()
	var id := sim.buildings.place(&"woodcutter", _hut_place(sim), 0)
	check(id > 0 and sim.governor.knots(id) == 0, "nothing before the hut is built")
	var b: Building = sim.buildings.buildings[id]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": id}})
	check(sim.governor.knots(id) == GovernorDeeds.KNOTS, "then there are logs")
	var before := sim.stockpile.amount(&"wood")
	sim.governor.bring(&"wood", 5)
	check(sim.stockpile.amount(&"wood") == before, "no wood that nobody has split")
	for i: int in 7:
		sim.submit(GovernorSplitsCommand.new(id))
	sim.submit(GovernorSplitsCommand.new(9999))
	sim.step()
	check(sim.governor.knots(id) == 0 and sim.governor.split_wood == GovernorDeeds.KNOTS and sim.stockpile.amount(&"wood") == before, "all split, and still worth nothing")
	var copy := _sim()
	copy.governor.from_dict(JSON.parse_string(JSON.stringify(sim.governor.to_dict())))
	check(copy.governor.to_dict() == sim.governor.to_dict() and copy.governor.split_wood == GovernorDeeds.KNOTS, "saved")
	sim.governor.bring(&"wood", 5)
	check(sim.stockpile.amount(&"wood") == before + 5 and sim.governor.split_wood == 0, "in the store it counts")
	var day := sim.calendar.day(sim.tick)
	while sim.calendar.day(sim.tick) == day:
		sim.step()
	check(sim.governor.knots(id) == GovernorDeeds.KNOTS, "new ones in the morning")
	# the block, from both sides of the building
	for turn: int in 4:
		for flip: bool in [false, true]:
			b.rotation = turn
			b.flip = flip
			var block := ChoppingView.block(b)
			for stand: Vector3 in ChoppingView.stands(b):
				var flat := Vector2(stand.x - block.x, stand.z - block.z).length()
				check(absf(flat - 1.09) < 0.02, "an axe away from the block (%.2f)" % flat)


func _harbour(sim: Simulation) -> void:
	sim.setup.free_building = true
	var shape := RegionShape.of(sim.region)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(shape.bay_x)) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	sim.roads.build(at + Vector2i(-7, -1), at + Vector2i(7, 15), RoadSystem.Kind.QUAY_HIGH)


## Crates from a ship: one at a time, and only a store counts.
func _crates() -> void:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.letter_defs = defs.letters
	_harbour(sim)
	check(sim.harbour.berth() != null and sim.letters.porter_cell() >= 0 and sim.governor.landings().is_empty(), "a quay with nothing on it")
	var had := sim.stockpile.amount(&"planks")
	check(sim.harbour.leave_on_quay(&"planks", 11) and sim.stockpile.amount(&"planks") == had, "goods of a ship lie on the quay, and do not count yet")
	check(not sim.harbour.leave_on_quay(&"bread", 5), "food does not lie about")
	check(sim.governor.landings() == ([Letters.QUAY] as Array[int]) and sim.governor.waits(Letters.QUAY) == &"planks", "they wait to be carried")
	sim.governor.lift(Letters.QUAY)
	sim.governor.lift(Letters.QUAY)
	var load_ := sim.balance.carry_capacity
	check(sim.governor.crate_count == load_ and sim.letters.quay[&"planks"] == 11 - load_ and sim.stockpile.amount(&"planks") == had, "one crate in the arms, in no stock")
	var copy := _sim()
	copy.governor.from_dict(JSON.parse_string(JSON.stringify(sim.governor.to_dict())))
	check(copy.governor.to_dict() == sim.governor.to_dict() and copy.governor.crate_good == &"planks", "saved with the crate")
	sim.governor.put_down(false)
	check(sim.letters.quay[&"planks"] == 11 and sim.governor.crate_count == 0 and sim.governor.crates == 0, "put down on the way: back to the quay")
	sim.governor.lift(Letters.QUAY)
	sim.governor.put_down(true)
	sim.governor.put_down(true)
	check(sim.stockpile.amount(&"planks") == had + load_ and sim.governor.crates == 1, "in the store it counts, once")
	sim.letters.put(Letters.GOLD, 2)
	check(sim.governor.waits(Letters.QUAY) == Letters.GOLD, "gold goes first")
	sim.harbour._clear_quay()
	check(sim.letters.quay.is_empty() and sim.stockpile.amount(Letters.GOLD) == 2 and sim.stockpile.amount(&"planks") == had + 11, "before they sail the sailors carry the rest")
	sim.governor.lift(Letters.QUAY)
	sim.governor.lift(-999)
	check(sim.governor.crate_count == 0, "nothing from nowhere")
	# goods that go aboard are left alone
	var l := Letter.new()
	l.id = 7
	l.def_id = &"king_throne"
	l.wants.assign({&"stone": 20})
	l.state = Letter.State.ACCEPTED
	sim.letters.list.append(l)
	sim.letters.put(&"stone", 12)
	check(sim.governor.landings().is_empty(), "what goes to the king is not carried back")


func _gull() -> void:
	var g := StowawayGull.new()
	g.rng.seed = 5
	var said: Array[String] = []
	g.told.connect(func(words: String) -> void: said.append(words))
	var run_ := func(seconds: float, carries: bool, speed: float, awake := true) -> void:
		for i: int in roundi(seconds * 20.0):
			g.step(0.05, carries, speed, awake)
	run_.call(10.0, false, 2.0)
	check(not g.seen(), "no crate, no gull")
	run_.call(10.0, true, 2.0, false)
	check(not g.seen(), "it sleeps at night")
	run_.call(7.0, true, 2.0)
	check(g.rides() and said.size() == 1, "the first crate has a passenger")
	var seat := Transform3D(Basis(Vector3.UP, 0.7), Vector3(3, 1, 4))
	var hat := Vector3(3, 2, 4)
	check(g.up == 0.0 and g.pose(seat, hat, false).origin.is_equal_approx(seat.origin), "it sits on the crate")
	run_.call(7.0, true, 2.0)
	check(g.rides() and said.size() == 2 and g.pose(seat, hat, false).origin.is_equal_approx(hat), "and then on the hat")
	g.step(0.05, false, 0.0, true)
	check(not g.rides() and g.seen() and said.size() == 3 and g.pose(seat, hat, false).origin.distance_to(hat) < 0.5, "put down: it gets off")
	run_.call(4.0, false, 0.0)
	check(not g.seen(), "and is gone")
	for words: String in StowawayGull.ON + StowawayGull.UP + StowawayGull.OFF:
		check(words.length() < 75, words)


func _own_ship(sim: Simulation, kind: StringName, id: int) -> Boat:
	var b := Boat.new()
	b.id = id
	b.kind = kind
	b.name = "Próba"
	b.phase = Boat.Phase.REST
	var shape := RegionShape.of(sim.region)
	b.add_key(sim.tick - 100, Vector2(shape.bay_x, sim.region.size - 8.0), 0.0)
	# a second quay beside the way of the king's ship
	var x := roundi(shape.bay_x) + 17
	var z := roundi(shape.coast_z(x)) - 4
	sim.roads.build(Vector2i(x, z), Vector2i(x + 4, mini(z + 24, sim.region.size - 6)), RoadSystem.Kind.QUAY_HIGH)
	sim.fleet.boats[id] = b
	for i: int in 900:
		sim.step()
		if b.phase == Boat.Phase.MOORED:
			break
	return b


## With two others: orders, a change of ships when the own one has had enough, and everybody comes home with their holes.
func _whole_fleet(game: Node, sim: Simulation, mode: StrollMode, own: Boat) -> void:
	var sea := mode.ship.sea
	own.phase = Boat.Phase.HELM
	own.powder = 3
	sim.governor.helm.aboard = own.id
	mode.ship._asked_for = own.id
	for i: int in 200:
		sim.step()
		mode.step(0.05)
		if mode.ship.state == HelmMode.State.STEERING:
			break
	for i: int in 2:
		var mate := Boat.new()
		mate.id = 800 + i
		mate.kind = &"galleon" if i else &"brig"
		mate.name = "Druh %d" % i
		mate.guns = sim.gunnery.guns_of(mate)
		mate.powder = 2
		mate.phase = Boat.Phase.MOORED
		mate.add_key(sim.tick, Vector2(RegionShape.of(sim.region).bay_x - 30.0 - i * 20.0, sim.region.size - 6.0), 0.0)
		sim.fleet.boats[mate.id] = mate
	game.commissions_panel.open(true)
	check(game.commissions_panel._with.size() == 2 and not mode.controls.visible, "both would come along")
	game.commissions_panel.chosen.emit(sim.commissions.list[1], game.commissions_panel._with.duplicate())
	game.commissions_panel.hide()
	for i: int in 70:
		mode.step(0.05)
	var battle := sea.battle
	check(mode.controls.visible and not (game._overlook[1] as Control).visible, "nothing of the settlement in the way")
	check(sea.there() and battle.line().size() == 3 and mode.controls.commands() and mode.controls._fleet.size() == 3, "three ships, three orders")
	mode.controls.order_given.emit(1)
	check(battle.orders == SeaBattle.Orders.ATTACK and mode.controls.ordered == 1, "attack!")
	battle.ships[1].strength -= 40
	battle._weaken(battle.flagship(), 9999)
	mode.step(0.05)
	check(sea.state == BattleMode.State.SWAP and not mode.controls.commands(), "the boat is coming")
	for i: int in 110:
		mode.step(0.05)
	check(sea.state == BattleMode.State.FIGHT and battle.flag == 3 and sea.curtain == 0.0 and mode.ship.helm.at.distance_to(battle.flagship().at) < 1.0, "at the helm of the galleon")
	mode._process(0.0)
	check(game.fleet_view.aboard == 3, "seen from there (%d)" % game.fleet_view.aboard)
	battle.ships[1].holes[0].append(Vector3(0, 1.8, 0.6))
	for s: BattleShip in battle.ships:
		if s.team == BattleShip.Team.RAVENS:
			battle._weaken(s, 9999)
	mode.step(0.05)
	check(sea.state == BattleMode.State.OVER, "won with what was left")
	mode.act()
	for i: int in 70:
		mode.step(0.05)
	sim.apply_commands()
	check(not sea.on() and mode.ship._boat == own and own.mast_down and sim.fleet.boats[800].holes[0].size() == 1 and sim.fleet.boats[801].powder == 1, "all of them are home")
	check(sea.gold > sim.commissions.def(&"gingerbread").gold, "the king knows how many there were")
	game.king_panel.hide()
	mode.ship.leave()
	sim.apply_commands()
	for i: int in 2:
		sim.fleet.boats.erase(800 + i)


## Out to the Raven Brotherhood and back.
func _open_sea(game: Node, sim: Simulation, mode: StrollMode, own: Boat) -> void:
	var sea := mode.ship.sea
	own.kind = &"brig"
	own.guns = sim.gunnery.guns_of(own)
	own.powder = 2
	own.track.clear()
	own.add_key(sim.tick, Vector2(RegionShape.of(sim.region).bay_x, sim.region.size - 6.0), 0.0)
	own.phase = Boat.Phase.HELM
	sim.governor.helm.aboard = own.id
	mode.ship._asked_for = own.id
	for i: int in 200:
		sim.step()
		mode.step(0.05)
		if mode.ship.state == HelmMode.State.STEERING:
			break
	check(mode.ship.state == HelmMode.State.STEERING and not sea.on(), "at the helm of a warship")
	var before := sim.tick
	var home := mode.ship.helm.at
	var knobs := mode.controls.knobs().size()
	mode.controls.ventured.emit()
	check(game.commissions_panel.visible and not sea.on(), "the king's board first")
	game._back()
	check(not game.commissions_panel.visible and mode.on, "one step back is only that")
	var wish := sim.commissions.list[0]
	game.commissions_panel.open(true)
	game.commissions_panel.chosen.emit(wish, [] as Array[int])
	game.commissions_panel.hide()
	check(sea.on() and mode.controls.knobs().size() < knobs, "the curtain falls")
	for i: int in 70:
		mode.step(0.05)
		game._show_curtain()
	check(sea.there() and sea.curtain == 0.0 and not game.region_view.visible and not game.runner.is_processing() and not game._bar.visible, "the open sea")
	check(game.fleet_view._nodes.size() == 2 and mode.controls.offered() == "Odwrót", "two ships (%s)" % mode.controls.offered())
	var them := sea.battle.ships[1]
	check(game.fleet_view.ship_node(them.id).look is RavenLook and Waves.height(0, 0) != Waves.height(20, 9), "one with green sails")
	# a hole, the end, a mast
	check(sea.view._wounds[them.id].open(1, Vector3(0.0, 1.8, 0.6)).size() > 8 and sea.view._wounds[them.id].open(1, Vector3(0.0, 1.8, 0.6)).is_empty(), "cubes come out once")
	sea.battle.events.append([&"hit", them.id, 1, Vector3(3.0, 1.8, 0.6), true, 900])
	mode.step(0.05)
	check(sea.view._splinters.pieces.size() > 15, "they fly (%d)" % sea.view._splinters.pieces.size())
	game.open_menu()
	var steps := sea.battle.steps
	for i: int in 5:
		mode.step(0.05)
	check(sea.battle.steps == steps, "the menu stops the battle")
	game.close_menu()
	game._back()
	check(game.menu != null and sea.on(), "no way out by accident")
	game.close_menu()
	sea.battle._weaken(them, 9999)
	for i: int in 160:
		mode.step(0.05)
		game.fleet_view._process(0.05)
	check(sea.state == BattleMode.State.OVER and sea.view._boats.size() == 1 and mode.controls.offered() == "Do domu", "they row away (%s)" % mode.controls.offered())
	check(sea.view._masts.size() == 1 and (sea.view._masts[0].free or not sea.view._masts[0].node.visible), "the mast swims")
	mode.act()
	for i: int in 60:
		mode.step(0.05)
		game._show_curtain()
	sim.apply_commands()
	check(game.king_panel.visible and sim.commissions.wins[0] == 1 and sim.commissions.list[0] != wish and sim.governor.helm.hold.get(&"gold", 0) > 0, "the king writes, his gold is on board")
	game._back()
	check(not game.king_panel.visible, "read")
	own.mast_down = true
	own.holes[0] = [Vector3(0, 1.8, 0.6)] as Array[Vector3]
	game.fleet_view._process(0.05)
	mode.step(0.05)
	check(game.fleet_view.ship_node(own.id).top != null, "one sees what has happened to it")
	own.mast_down = false
	own.holes[0] = [] as Array[Vector3]
	mode.step(0.05)
	check(game.fleet_view.ship_node(own.id).top == null and game.fleet_view.ship_node(own.id).wounds == null, "and that it is whole again")
	check(not sea.on() and sea.curtain == 0.0 and game.region_view.visible and game.runner.is_processing() and game._bar.visible, "home")
	check(sim.tick == before and mode.ship.helm.at.distance_to(home) < 3.0 and game.fleet_view.battle == null and sim.fleet.boats.has(own.id), "where and when it was")
	check(sim.gunnery.won == 1 and own.powder == 1, "won, a barrel of powder spent (%d)" % own.powder)
	# and the walk ends in the middle of another one
	sea.set_out(sim.commissions.list[2])
	for i: int in 40:
		mode.step(0.05)
	check(sea.there() and sea.battle.ships.size() == 3, "out again, against two")
	mode.ship.leave()
	check(not sea.there() and game.region_view.visible and game.runner.is_processing(), "straight home")
	sim.apply_commands()
	_whole_fleet(game, sim, mode, own)
	own.track.clear()
	sim.fleet.boats.erase(own.id)
	mode.step(0.05)


func _helm() -> void:
	var h := Helm.new()
	var knocks: Array[bool] = []
	h.bumped.connect(func(ship: bool) -> void: knocks.append(ship))
	h.water = func(p: Vector2) -> bool: return p.y > 0.0 and p.y < 400.0
	h.start(Vector3(0, 10, 0))
	var go := func(stick: Vector2, seconds: float) -> void:
		for i: int in roundi(seconds * 30.0):
			h.step(stick.x, stick.y, 1.0 / 30.0)
	go.call(Vector2(1, 0), 3.0)
	check(h.at == Vector2(0, 10) and h.speed == 0.0, "without sails it stays where it is")
	h.start(Vector3(0, 10, 0))
	go.call(Vector2(0, 1), 9.0)
	check(h.sail == 1.0 and is_equal_approx(h.speed, Helm.TOP) and h.at.y > 30.0, "all sails set (%.1f m/s)" % h.speed)
	go.call(Vector2(1, 1), 3.0)
	check(h.at.x < -2.0 and h.yaw < -0.5 and h.sail == 1.0, "to the right, the sails stay as they are")
	h.start(Vector3(0, 30, PI))
	go.call(Vector2(0, 1), 12.0)
	check(knocks == ([false] as Array[bool]) and h.at.y >= 6.0 and absf(h.speed) < 0.7, "sand stops it, said once (%.1f)" % h.at.y)
	go.call(Vector2(0, -1), 8.0)
	check(h.speed < 0.0 and h.at.y > 8.0, "and astern it comes off")
	h.start(Vector3(0, 100, 0))
	h.ships = [[Vector2(0, 140), PI * 0.5, 6.0, 2.1, false]]
	go.call(Vector2(0, 1), 14.0)
	check(knocks.back() == true and h.at.y < 140.0 - 6.0 - 2.0, "never through another ship (%.1f)" % h.at.y)
	h.start(Vector3(0, 100, 0))
	h.ships = [[Vector2(3, 100), 0.0, 6.0, 2.1, true]]
	go.call(Vector2.ZERO, 6.0)
	check(h.at.x < -4.0, "one that comes along pushes it aside")


## One of our ships in the governor's hand, as the simulation sees it.
func _ship() -> void:
	for kind: StringName in [&"cutter", &"cog", &"brig"]:
		var sim := _sim()
		_harbour(sim)
		var b := _own_ship(sim, kind, 1)
		var helm := sim.governor.helm
		check(b.phase == Boat.Phase.MOORED and helm.suits(b), "%s lies at the pier" % kind)
		var drift := helm.drifting()
		check(drift.size() == GovernorHelm.CRATES, "crates drift in the bay (%d)" % drift.size())
		sim.submit(GovernorSteersCommand.new(Vector2(3, 3), 0.0))
		sim.submit(GovernorBoardsCommand.new(1))
		sim.step()
		check(b.phase == Boat.Phase.HELM and helm.aboard == 1 and not helm.afloat() and not helm.suits(b), "it casts off")
		for i: int in 60:
			sim.step()
		check(helm.afloat(), "off the wall")
		var before := b.pose(sim.tick)
		sim.submit(GovernorSteersCommand.new(Vector2(before.x, before.y) + Vector2(500, 0), 0.0))
		sim.step()
		check(b.pose(sim.tick) == before, "no leaps")
		# to the first crate, in steps
		var goal: Vector2 = drift[0][0]
		var good: StringName = drift[0][1]
		var had := sim.stockpile.amount(good)
		var path := sim.fleet.chart_for(b).way(Vector2(before.x, before.y), goal, [])
		check(path.size() >= 2, "a ship can get there")
		for i: int in path.size() - 1:
			var parts := ceili(path[i].distance_to(path[i + 1]) / 3.0)
			for k: int in parts:
				sim.submit(GovernorSteersCommand.new(path[i].lerp(path[i + 1], (k + 1.0) / parts), 0.0))
				sim.step()
		check(helm.fished == 1 and helm.hold.get(good, 0) == int(drift[0][2]) and b.cargo.is_empty() and helm.drifting().size() == GovernorHelm.CRATES - 1, "it is in the hold")
		var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.governor.to_dict()))
		var copy := _sim()
		copy.governor.from_dict(saved)
		check(copy.governor.to_dict() == sim.governor.to_dict() and copy.governor.helm.aboard == 1, "saved at sea")
		sim.submit(GovernorDocksCommand.new())
		for i: int in 900:
			sim.step()
			if b.phase == Boat.Phase.MOORED:
				break
		check(b.phase == Boat.Phase.MOORED and helm.aboard == 0 and helm.gangway(b) >= 0, "and home at a pier by itself")
		sim.step()
		check(helm.hold.is_empty() and (sim.letters.quay.get(good, 0) == int(drift[0][2]) or sim.stockpile.amount(good) == had + int(drift[0][2])), "the crate is ashore, once")
	# left alone in a corner near the shore
	var sim := _sim()
	_harbour(sim)
	var b := _own_ship(sim, &"brig", 1)
	sim.governor.helm.board(1)
	for i: int in 60:
		sim.step()
	sim.governor.helm.aboard = 0
	for i: int in 900:
		sim.step()
		if b.phase == Boat.Phase.MOORED:
			break
	check(b.phase == Boat.Phase.MOORED, "nobody at the helm: it does not stay out there")


func _tail() -> void:
	var t := ChildTail.new()
	t.free = func(_at: Vector2) -> bool: return true
	var who: Array[Vector2] = [Vector2.ZERO]
	var homes: Dictionary[int, Vector2] = {1: Vector2(2, 1), 2: Vector2(-2, 2), 3: Vector2(1, 4), 4: Vector2(0, 2), 5: Vector2(1, 1)}
	var play: Dictionary[int, bool] = {1: true, 2: true, 3: true, 4: true, 5: true}
	var plays := func(id: int) -> bool: return play[id]
	var place := func(id: int) -> Vector2: return homes[id]
	var on := func(way: Vector2, seconds: float) -> float:
		var most := 0.0
		for i: int in roundi(seconds * 20.0):
			who[0] += way * 0.05
			var before: Dictionary[int, Vector2] = {}
			for id: int in t.followers:
				before[id] = t.followers[id].at
			t.step(who[0], plays, place, 0.05)
			for id: int in before:
				if t.has(id):
					most = maxf(most, t.followers[id].at.distance_to(before[id]) / 0.05)
		return most
	on.call(Vector2(0, 2.5), 1.0)
	for id: int in homes:
		if t.fits(id, homes[id], who[0]):
			t.join(id, homes[id])
	check(t.followers.size() == ChildTail.MOST, "only a few come along (%d)" % t.followers.size())
	for f: ChildTail.Follower in t.followers.values():
		f.stay = 100.0
	var fast: float = on.call(Vector2(0, 2.5), 8.0)
	check(fast <= ChildTail.HURRY + 0.1, "nobody jumps (%.1f m/s)" % fast)
	var seen: Array[Vector2] = []
	for f: ChildTail.Follower in t.followers.values():
		check(f.at.distance_to(who[0]) < 8.0 and f.at.distance_to(who[0]) > 0.6, "behind the governor (%.1f)" % f.at.distance_to(who[0]))
		for other: Vector2 in seen:
			check(other.distance_to(f.at) > 0.5, "one after the other")
		seen.append(f.at)
	on.call(Vector2.ZERO, 3.0)
	check(t.pose(1) == 0.0, "they wait when the governor stands")
	play[1] = false
	on.call(Vector2.ZERO, 8.0)
	check(not t.has(1) and t.followers.size() == ChildTail.MOST - 1, "called home, one runs back")
	check(not t.fits(1, who[0], who[0]), "and has had enough for a while")
	on.call(Vector2(0, 5.0), 12.0)
	on.call(Vector2.ZERO, 20.0)
	check(t.followers.is_empty(), "too far: all of them go home")


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _game() -> void:
	SoundSettings.file = "user://test_stroll.cfg"
	var look := GovernorLook.new()
	look.keep()
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	(load("res://src/game/game_launch.gd") as GDScript).set("setup", setup)
	var game: Node = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.saver.enabled = false
	var sim: Simulation = game.runner.simulation
	var rig: CameraRig = game.rig
	var mode: StrollMode = game.stroll
	game.runner.clock.set_speed_index(2)
	rig.distance = 50.0
	rig.snap()
	await _frames(2)
	var high := rig.camera.global_position.y
	game.start_stroll()
	check(mode.on and mode.figure.visible and not mode.panel.visible and game.runner.clock.speed_index == 0, "down among the people, at the pace of the people")
	check(is_equal_approx(game.saver.view()["distance"], 50.0), "a save keeps the view from above")
	for i: int in 60:
		mode.step(0.05)
		rig._process(0.05)
	check(rig.walk_part() == 1.0 and rig.camera.global_position.distance_to(mode.figure.position) < 9.0 and rig.camera.global_position.y < high - 15.0, "the camera is behind the figure")
	var from := mode.walker.at
	var ahead := -rig.camera.global_basis.z
	mode.controls.stick = Vector2(0, 1)
	for i: int in 30:
		mode.step(0.05)
		rig._process(0.05)
	mode.controls.stick = Vector2.ZERO
	var gone := mode.walker.at - from
	check(gone.length() > 0.5 and gone.normalized().dot(Vector2(ahead.x, ahead.z).normalized()) > 0.3, "up on the stick is away from the camera (%s)" % gone)
	check(rig.target.distance_to(mode.figure.position) < 0.01, "everything near the figure is drawn in detail")
	# somebody stands near by
	var said := 0
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		var hour := sim.calendar.hour(sim.tick)
		if i % 5 or hour < 8 or hour > 19:
			continue
		for c: Citizen in sim.population.citizens.values():
			if said == 0 and c.outside() and c.walk == null and c.cell >= 0 and c.until_tick > sim.tick + 5:
				mode.walker.start(Walk.centre(c.cell, sim.region.size) + Vector2(1.5, 0))
				mode.step(0.05)
				await _frames(3)
				mode.wave()
				for k: int in 30:
					mode.step(0.05)
				said = game.speech.bubbles.size()
		if said:
			break
	check(said > 0, "somebody answers the wave (%d)" % said)
	# to the water, fishing, and the basket to the camp
	var shape := RegionShape.of(sim.region)
	var z := roundi(shape.coast_z(shape.bay_x)) - 8
	while not sim.region.is_water(floori(shape.bay_x), z + 1):
		z += 1
	mode.walker.start(Vector2(shape.bay_x, z))
	mode.walker.yaw = 0.0
	mode._offer_wait = 0.0
	mode.step(0.05)
	check(mode.controls.offered() == "Łów" and mode.controls._act.node.visible, "at the water one can fish (%s)" % mode.controls.offered())
	mode.act()
	var stock := sim.stockpile.amount(&"fish")
	for i: int in 4000:
		if mode.angling.fish >= 2:
			break
		if mode.angling.state == Angling.State.BITE:
			mode.act()
		mode.step(0.05)
	mode.step(3.0)
	check(mode.angling.fish >= 2 and sim.stockpile.amount(&"fish") == stock and mode.tackle.gull > 0.0, "fish in the basket count for nothing yet, a gull comes")
	mode.controls.stick = Vector2(0, -1)
	mode.step(0.05)
	mode.controls.stick = Vector2.ZERO
	check(not mode.angling.busy() and mode.angling.fish >= 2 and mode.figure.pose() >= 15.0 and mode.figure.pose() < 17.0, "going away: the basket in the arms (%.1f)" % mode.figure.pose())
	var caught := mode.angling.fish
	mode.walker.start(Walk.centre(sim.routine.camp(), sim.region.size) + Vector2(1.5, 1.5))
	mode._offer_wait = 0.0
	mode.step(0.05)
	check(mode.controls.offered() == "Oddaj", "at the store it can be given (%s, %.1f m)" % [mode.controls.offered(), mode.walker.at.distance_to(Walk.centre(sim.routine.camp(), sim.region.size))])
	mode.act()
	sim.step()
	check(sim.stockpile.amount(&"fish") == stock + caught and mode.angling.fish == 0, "now it counts")
	# a woodcutters' hut: the axe, two logs, and the wood to the camp
	sim.setup.free_building = true
	var hut := sim.buildings.place(&"woodcutter", _hut_place(sim), 0)
	var b: Building = sim.buildings.buildings[hut]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": hut}})
	await _frames(3)
	var stand := ChoppingView.stands(b)[0]
	mode.walker.start(Vector2(stand.x, stand.z))
	mode._offer_wait = 0.0
	mode.step(0.05)
	check(mode.controls.offered() == "Rąb", "at the block there is an axe (%s)" % mode.controls.offered())
	mode.act()
	check(mode._hut == b and mode.chopping.busy(), "takes it")
	for i: int in 2000:
		if mode.chopping.wood >= 2 or mode._hut == null:
			break
		if not mode.chopping.busy() or mode.chopping.state == Chopping.State.AIM and mode.chopping.would() == Chopping.Hit.CLEAN:
			mode.act()
		mode.step(0.03)
		if i % 20 == 0:
			sim.step()
	sim.step()
	check(mode.chopping.wood == 2 and sim.governor.knots(hut) == GovernorDeeds.KNOTS - 2, "two split (%d)" % mode.chopping.wood)
	check(mode.figure.pose() >= 282.0 and mode.controls._act.node.visible, "with the axe")
	mode.controls.stick = Vector2(0, -1)
	mode.step(0.05)
	mode.controls.stick = Vector2.ZERO
	check(mode._hut == null and mode.figure.pose() < 17.0 and mode.figure.pose() >= 15.0, "goes, the wood in the arms")
	mode.walker.start(Walk.centre(sim.routine.camp(), sim.region.size) + Vector2(1.5, 1.5))
	mode._offer_wait = 0.0
	mode.step(0.05)
	var wood := sim.stockpile.amount(&"wood")
	check(mode.controls.offered() == "Oddaj", "gives it (%s)" % mode.controls.offered())
	mode.act()
	sim.step()
	check(sim.stockpile.amount(&"wood") >= wood + 2 and mode.chopping.wood == 0, "the wood counts")
	# a crate from a ship
	_harbour(sim)
	sim.letters.put(&"planks", 10)
	var at_pile := Walk.centre(sim.letters.porter_cell(), sim.region.size)
	mode.walker.start(at_pile)
	mode._told_cargo = false
	mode._offer_wait = 0.0
	mode.step(0.05)
	check(mode.controls.offered() == "Weź", "at the quay there is a crate (%s)" % mode.controls.offered())
	mode.act()
	sim.step()
	mode._offer_wait = 0.0
	mode.step(0.05)
	check(sim.governor.crate_count == 8 and mode.crate._crate.visible and mode.figure.pose() >= 15.0 and mode.figure.pose() < 17.0, "in the arms")
	mode.controls.stick = Vector2(0, 1)
	for i: int in 160:
		mode.step(0.05)
	mode.controls.stick = Vector2.ZERO
	check(mode.crate.gull.rides() or PortLifeView.night_of(sim) >= 0.5 or sim.weather.rough(), "with a gull on it")
	mode.walker.start(Walk.centre(sim.routine.camp(), sim.region.size) + Vector2(1.5, 1.5))
	mode._offer_wait = 0.0
	mode.step(0.05)
	var planks := sim.stockpile.amount(&"planks")
	check(mode.controls.offered() == "Oddaj", "to be given (%s)" % mode.controls.offered())
	mode.act()
	mode.act()
	sim.apply_commands()
	check(sim.stockpile.amount(&"planks") == planks + 8 and sim.governor.crates == 1, "it counts")
	sim.letters.quay.clear()
	# a ship of ours
	var own := _own_ship(sim, &"cog", 41)
	mode.walker.start(Walk.centre(sim.governor.helm.gangway(own), sim.region.size))
	mode._offer_wait = 0.0
	mode.step(0.05)
	if not sim.weather.rough() and mode.controls.offered() == "Na pokład":
		mode.act()
		sim.apply_commands()
		mode.step(0.05)
		check(mode.ship.on() and mode.controls.offered() == "" and game.fleet_view.aboard == 41, "aboard")
		for i: int in 60:
			sim.step()
			mode.step(0.05)
		check(mode.ship.state == HelmMode.State.STEERING and mode.controls.offered() == "Do portu", "at the helm")
		var was := own.pose(sim.tick)
		mode.controls.stick = Vector2(0.1, 0)
		mode.controls.sails = 1.0
		for i: int in 160:
			mode.step(0.05)
			if i % 6 == 0:
				sim.step()
		mode.controls.stick = Vector2.ZERO
		var is_ := own.pose(sim.tick)
		check(Vector2(was.x - is_.x, was.y - is_.y).length() > 1.0, "it sails (%.1f m)" % Vector2(was.x - is_.x, was.y - is_.y).length())
		check(mode.figure.position.distance_to(Vector3(is_.x, mode.figure.position.y, is_.y)) < 9.0 and mode.figure.pose() >= HelmMode.POSE and mode.figure.pose() < HelmMode.POSE + 1.0, "the governor stands on it")
		mode.open_wardrobe()
		check(not mode.panel.visible, "no wardrobe on board")
		mode.act()
		for i: int in 900:
			sim.step()
			mode.step(0.05)
			if not mode.ship.on():
				break
		check(not mode.ship.on() and mode.on and own.phase == Boat.Phase.MOORED and mode.walker.open(mode.walker.at) and absf(mode.figure.rotation.x) < 0.001, "and ashore again")
	else:
		check(false, "a ship to board (%s)" % mode.controls.offered())
	_open_sea(game, sim, mode, own)
	sim.letters.put(&"planks", 10)
	mode.walker.start(at_pile)
	sim.governor.lift(Letters.QUAY)
	check(sim.governor.crate_count > 0, "another one")
	# the menu over it, and up again
	game.open_menu()
	check(not mode.controls.visible, "the menu takes the thumbs")
	game.close_menu()
	check(mode.controls.visible and mode.on, "and gives them back")
	game._back()
	check(not mode.on and not rig.walking and game.runner.clock.speed_index == 2 and not mode.figure.visible, "up again, as fast as before")
	for i: int in 60:
		rig._process(0.05)
	check(is_equal_approx(rig.camera.fov, CameraRig.FOV) and rig.walk_part() == 0.0 and rig.camera.global_position.y > mode.figure.position.y + 12.0, "the old view")
	check(is_equal_approx(rig.camera.h_offset, 0.0), "straight again")
	game.free()
	DirAccess.remove_absolute(SoundSettings.file)
	SoundSettings.file = "user://settings.cfg"
