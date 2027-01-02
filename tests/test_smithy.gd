extends "res://tests/test_base.gd"
## The governor at the anvil: how iron gets hot and cold, what blows do to it, water, the grindstone, marks; and what becomes
## of the piece in the settlement.


func run() -> void:
	_fire()
	_cold()
	for kind: int in ForgedPiece.TITLES.size():
		_whole(kind)
	_clumsy()
	_settlement()
	_looks()


func _pump(s: Smithing, seconds: float, rhythm: float) -> void:
	var wait := 0.0
	for i: int in roundi(seconds / 0.05):
		wait -= 0.05
		if wait <= 0.0:
			s.pump()
			wait = rhythm
		s.step(0.05)


func _fire() -> void:
	var s := Smithing.new()
	s.start(0)
	_pump(s, 5.0, 1.0)
	var calm := s.heat
	check(calm > 900.0, "a few calm pulls make iron orange (%d)" % calm)
	s.start(0)
	_pump(s, 5.0, 0.15)
	check(s.heat < calm + 40.0, "hasty ones bring no more: the bellows have to fill (%d)" % s.heat)
	s.start(0)
	for i: int in 200:
		s.step(0.05)
	check(s.heat < Smithing.SOFT - 100.0, "without bellows it never gets hot enough (%d)" % s.heat)
	s.start(0)
	_pump(s, 25.0, 0.95)
	check(s.heat > Smithing.BURNS and s.burnt > 1.0 and s.heat <= Smithing.HOTTEST, "forgotten in the fire it burns (%d, %.1f s)" % [s.heat, s.burnt])


func _cold() -> void:
	var s := Smithing.new()
	s.start(1)
	s.to_anvil()
	_blow(s, 0.5, 0.6)
	check(s.rang == 1 and float(s.piece.work[0][6]) == 0.0, "cold iron only rings")
	s.heat = 1120.0
	_blow(s, 0.5, 0.0)
	var light: float = s.piece.work[0][6]
	_blow(s, 0.2, 0.6)
	var strong: float = s.piece.work[0][2]
	check(light > 0.1 and strong > light * 1.5, "a tap does something, a lifted hammer much more (%.2f, %.2f)" % [light, strong])
	check(float(s.piece.work[0][7]) > 0.0 and float(s.piece.work[0][10]) == 0.0, "what lies beside it gives way too, the rest does not")
	var hot := s.heat
	for i: int in 200:
		s.step(0.05)
	check(s.heat < hot - 300.0 and s.heat > 400.0, "on the anvil it cools in some ten seconds (%d)" % s.heat)


## Holds the hammer so many seconds and lets it fall.
func _blow(s: Smithing, at: float, seconds: float) -> void:
	s.hold(at)
	for i: int in ceili(seconds / 0.02):
		s.step(0.02)
	s.let_fall()
	for i: int in 14:
		s.step(0.02)


## As a careful player does it.
func _whole(kind: int) -> void:
	var s := Smithing.new()
	s.start(kind)
	var time := 0.0
	var heats := 0
	while not s.shaped() and time < 400.0:
		heats += 1
		while s.heat < Smithing.SOFT + 120.0 and time < 400.0:
			s.pump()
			for i: int in 20:
				s.step(0.05)
			time += 1.0
		s.to_anvil()
		while s.softness() > 0.35 and not s.shaped():
			_blow(s, s.piece.neediest(), 0.3)
			time += 0.58
		if not s.shaped():
			s.to_fire()
	check(s.shaped(), "%s: gets its shape in %d heats and %d blows, %d s" % [ForgedPiece.TITLES[kind], heats, s.blows, roundi(time)])
	check(heats <= 9 and time < 150.0, "and nobody gets bored")
	s.to_fire()
	while s.heat > 850.0:
		s.step(0.05)
	while s.heat < 780.0:
		s.pump()
		for i: int in 20:
			s.step(0.05)
	s.to_water()
	check(s.stage == Smithing.Stage.WATER and s.hardness > 0.9, "a cherry red goes into the water")
	for i: int in 60:
		s.step(0.05)
	check(s.stage == Smithing.Stage.WHEEL and s.heat < 60.0, "then it is cold, hard and goes to the stone (%d)" % s.heat)
	for i: int in 400:
		s.touch(fposmod(i / 60.0, 1.0))
		s.step(0.05)
		if s.stage == Smithing.Stage.SHOWN:
			break
	check(s.stage == Smithing.Stage.SHOWN and s.piece.shine() > 0.9, "and shines")
	check(GovernorForge.grade(s.all_marks()) == 2, "with such care it is a masterpiece (%d: %s)" % [s.all_marks(), str(s.marks())])


## Hammers anywhere, burns it, quenches it too hot: still a thing one can use.
func _clumsy() -> void:
	var s := Smithing.new()
	s.start(1)
	s.rng.seed = 5
	var n := 0
	while not s.shaped() and n < 900:
		n += 1
		s.to_anvil()
		s.heat = 1200.0
		_blow(s, s.rng.randf(), 0.6)
	check(s.shaped(), "even blind blows make it at last (%d)" % n)
	s.burnt = 6.0
	s.heat = 1250.0
	s.to_water()
	for i: int in 60:
		s.step(0.05)
	s.finish()
	check(s.stage == Smithing.Stage.SHOWN and s.all_marks() > 0 and GovernorForge.grade(s.all_marks()) < 2, "but not with full marks (%d: %s)" % [s.all_marks(), str(s.marks())])
	var size := s.piece.length()
	check(size > 0.2 and size < 1.5, "and it is no longer than it may be (%.2f m)" % size)


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _settlement() -> void:
	var sim := _sim()
	var camp := Vector2i(Walk.centre(sim.routine.camp(), sim.region.size))
	var b: Building = null
	for r: int in range(8, 50):
		for i: int in 24:
			var at := Vector2i(Vector2(camp) + Vector2.from_angle(TAU * i / 24.0) * r)
			if b == null and sim.buildings.check(GovernorForge.FORGE, at, 0) == BuildingSystem.Problem.NONE:
				b = sim.buildings.buildings[sim.buildings.place(GovernorForge.FORGE, at, 0)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	var made := sim.governor.smith
	var tools := sim.stockpile.amount(&"tools")
	check(made.iron(b.id) == sim.stockpile.amount(&"iron") + b.input.get(&"iron", 0), "iron in the stores and in the forge")
	sim.stockpile.amounts[&"iron"] = 0
	b.input.clear()
	sim.submit(GovernorForgesCommand.new(b.id, 2, 70))
	sim.step()
	check(made.made == 1 and made.count == 0 and made.best == {2: 70}, "without iron it is practice, and still remembered")
	sim.stockpile.amounts[&"iron"] = 2
	sim.submit(GovernorForgesCommand.new(b.id, 2, 91))
	sim.step()
	check(made.count == 2 and sim.stockpile.amount(&"iron") + b.input.get(&"iron", 0) <= 1 and made.best == {2: 91}, "a masterpiece of one bar counts twice (%d)" % made.count)
	check(sim.stockpile.amount(&"tools") == tools, "but only once it is in a store")
	sim.submit(GovernorForgesCommand.new(b.id, 3, 20))
	sim.step()
	check(made.kind == 2 and made.made == 2, "nobody makes another with full hands")
	var again := _sim()
	again.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())) as Dictionary)
	check(again.governor.smith.to_dict() == made.to_dict() and again.governor.smith.count == 2, "a saved game knows all of it")
	var had := sim.stockpile.amount(&"tools")
	sim.submit(GovernorForgesCommand.new())
	sim.step()
	check(sim.stockpile.amount(&"tools") == had + 2 and made.count == 0, "then they are brought to the store")
	sim.submit(GovernorForgesCommand.new())
	sim.submit(GovernorForgesCommand.new(b.id, 9, 50))
	sim.submit(GovernorForgesCommand.new(b.id + 99, 0, 50))
	sim.step()
	check(sim.stockpile.amount(&"tools") == had + 2 and made.made == 2, "nothing comes of nothing")
	var things := ForgeWork.things(b, 0.3, 2.0).size()
	ForgeWork.lent = b.id
	check(not ForgeWork.things(b, 0.3, 2.0).any(func(t: Array) -> bool: return ForgeWork.is_of_the_first(t[0])) and things > 0, "the smith makes room at the anvil")
	ForgeWork.lent = 0


func _looks() -> void:
	for kind: int in ForgedPiece.TITLES.size():
		var bar := ForgedPiece.new(kind)
		var ready := ForgedPiece.new(kind, true)
		var a := bar.mesh().get_aabb()
		var b := ready.mesh().get_aabb()
		check(a.size.is_finite() and absf(a.get_center().x) < 0.05 and a.position.y > -0.01, "%s: the bar lies in the middle of the anvil" % ForgedPiece.TITLES[kind])
		check(b.size.distance_to(a.size) > 0.1 and maxf(b.size.x, b.size.z) < 1.2, "and becomes something else (%s -> %s)" % [a.size, b.size])
		check(ready.evenness() == 1.0 and ready.shine() == 1.0, "just as it should be")
		var m := CitizenMeshes.load_of(ForgeWork.FORGED[kind])
		check(m.get_surface_count() == 1 and m.get_faces().size() / 3.0 < 700, "small enough for the wall (%d)" % (m.get_faces().size() / 3.0))
	for up: float in [0.0, 0.3, 1.0]:
		check(absf(smoothstep(0.0, 1.0, SmithWork._lift_time(up)) - up) < 0.01, "the hammer is as high as it looks")
	for heat: int in [20, 700, 900, 1100, 1300]:
		check(SmithView.colour(heat).get_luminance() <= SmithView.colour(heat + 100).get_luminance() + 0.001, "hotter is brighter")
	check(ForgeWork.wall({} as Dictionary[int, int]).is_empty() and ForgeWork.wall({0: 50, 3: 90} as Dictionary[int, int]).size() == 5, "the best hang on the wall")
	for what: StringName in CitizenMeshes.SIDED:
		var one := CitizenMeshes.load_of(what).get_aabb()
		var other := CitizenMeshes.load_of(StringName("flipped_" + String(what))).get_aabb()
		check(absf(one.position.x + other.end.x) < 0.001 and absf(one.position.y - other.position.y) < 0.001, "%s is mirrored in a mirrored building" % what)
