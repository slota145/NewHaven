extends "res://tests/test_base.gd"
## The governor at the potter's wheel: a lump that runs true, walls that follow the hand, clay that sinks when one is hasty or
## forgets the water, paint, the kiln; and what becomes of the pot in the settlement.

const D := 0.05


func run() -> void:
	_centre()
	for kind: int in ThrownPot.OWN:
		_whole(kind)
	_hasty()
	_dry()
	_painting()
	_kiln()
	_kept()
	_settlement()


func _true(s: Throwing) -> void:
	for i: int in 200:
		if s.stage == Throwing.Stage.CENTRE:
			s.hold(Vector2(0.1, 0.06))
			s.step(D)
	s.let_go()


## As a patient player would: the rim up, then the walls, again and again.
func _form(s: Throwing, rounds: int) -> void:
	for n: int in rounds:
		if s.wet < 0.5:
			s.water()
		var pot := s.pot
		_drag(s, Vector2(pot.radius(1.0), pot.high), Vector2(ThrownPot.goal(pot.kind, 1.0), ThrownPot.HIGH[pot.kind]))
		for k: int in 6:
			var t := 0.08 + 0.16 * k
			_drag(s, Vector2(pot.radius(t), pot.high * t), Vector2(ThrownPot.goal(pot.kind, t), pot.high * t))


func _drag(s: Throwing, from: Vector2, to: Vector2) -> void:
	var steps := maxi(ceili(from.distance_to(to) / 0.008), 4)
	for i: int in steps + 1:
		s.hold(from.lerp(to, float(i) / steps))
		s.step(D)
	for i: int in 6:
		s.hold(to)
		s.step(D)
	s.let_go()
	s.step(D)


func _centre() -> void:
	var s := Throwing.new()
	s.start(0)
	for i: int in 60:
		s.hold(Vector2(0.1 + 0.03 * (i % 2), 0.06))
		s.step(D)
	check(s.stage == Throwing.Stage.CENTRE and s.askew > 0.9, "a fidgety hand does not bring it to the middle")
	_true(s)
	check(s.stage == Throwing.Stage.THROW and s.askew == 0.0, "a quiet one does, in a few seconds")


func _whole(kind: int) -> void:
	var s := Throwing.new()
	s.start(kind)
	_true(s)
	var before := s.pot.likeness()
	_form(s, 7)
	var title := ThrownPot.TITLES[kind]
	check(s.pot.likeness() > 0.85 and before < 0.7, "%s: the clay follows the hands (%.2f -> %.2f, %.2f m high)" % [title, before, s.pot.likeness(), s.pot.high])
	check(s.slumps == 0, "%s: with patience nothing sinks" % title)
	s.to_paint()
	s.to_kiln()
	_bake(s)
	s.open()
	check(s.stage == Throwing.Stage.SHOWN and s.all_marks() >= GovernorForge.MASTERLY, "%s: a masterpiece is possible (%d, %s)" % [title, s.all_marks(), s.marks()])


func _bake(s: Throwing) -> void:
	for i: int in 2000:
		if s.baked >= Throwing.BAKES:
			return
		if s.fuel < 0.42 and s.heat < 960.0:
			s.feed()
		s.step(D)


func _hasty() -> void:
	var s := Throwing.new()
	s.start(2)
	_true(s)
	_form(s, 3)
	var high := s.pot.high
	for i: int in 120:
		s.hold(Vector2(0.1, 0.05 + 0.1 * (i % 2)))
		s.step(D)
		if s.slumps:
			break
	check(s.slumps == 1 and s.pot.high < high, "hasty hands: it sinks (%.2f -> %.2f m), and can be drawn up again" % [high, s.pot.high])
	_form(s, 7)
	check(s.pot.likeness() > 0.85 and s.marks()[1] < 90, "so it can, only the mark for the hand is lower (%.2f, %d)" % [s.pot.likeness(), s.marks()[1]])


func _dry() -> void:
	var s := Throwing.new()
	s.start(1)
	_true(s)
	s.wet = 0.0
	var high := s.pot.high
	_drag(s, Vector2(s.pot.radius(1.0), high), Vector2(s.pot.radius(1.0), high + 0.1))
	check(s.pot.high < high + 0.02, "dry clay does not want to")
	s.water()
	check(s.wet == 1.0, "water helps")
	_drag(s, Vector2(s.pot.radius(1.0), s.pot.high), Vector2(s.pot.radius(1.0), s.pot.high + 0.1))
	check(s.pot.high > high + 0.07, "now it does (%.3f)" % s.pot.high)


func _painting() -> void:
	var s := Throwing.new()
	s.start(0)
	_true(s)
	s.to_paint()
	s.colour = 2
	for x: int in ThrownPot.AROUND + 1:
		s.hold(Vector2(0.1, 0.1), Vector2i(posmod(-x * 1, ThrownPot.AROUND), 10))
	s.let_go()
	check(s.pot.painted() == ThrownPot.AROUND, "a brush held still draws a ring around (%d)" % s.pot.painted())
	s.hold(Vector2(0.1, 0.1), Vector2i(46, 3))
	s.hold(Vector2(0.1, 0.1), Vector2i(2, 3))
	s.let_go()
	check(s.pot.painted() == ThrownPot.AROUND + 5, "over the seam it goes the short way")
	s.tool = Throwing.Tool.SHIP
	s.colour = 1
	s.hold(Vector2(0.1, 0.1), Vector2i(20, 16))
	var n := s.pot.painted()
	s.hold(Vector2(0.1, 0.1), Vector2i(30, 16))
	check(n > ThrownPot.AROUND + 25 and s.pot.painted() == n, "one touch, one ship")
	s.pot.wash()
	check(s.pot.painted() == 0, "a wet sponge takes it all off")


func _kiln() -> void:
	var s := Throwing.new()
	s.start(0)
	_true(s)
	s.to_paint()
	s.to_kiln()
	for i: int in 400:
		s.step(D)
	check(s.baked == 0.0 or s.heat < Throwing.RIGHT.x, "without wood the fire goes down (%d)" % s.heat)
	s.open()
	check(s.stage == Throwing.Stage.KILN, "a raw pot stays in")
	for i: int in 200:
		s.feed()
		s.step(D)
	check(s.heat > Throwing.RIGHT.y + 60.0 and s.scorched > 1.0, "too much of it is too hot (%d)" % s.heat)
	_bake(s)
	s.open()
	check(s.stage == Throwing.Stage.SHOWN and s.marks()[2] < 95, "it is a pot all the same, with a lower mark (%d)" % s.marks()[2])


func _kept() -> void:
	var pot := ThrownPot.new(ThrownPot.VASE, true)
	pot.stamp(20, 12, ThrownPot.SHIP, 2)
	var again := ThrownPot.from_dict(JSON.parse_string(JSON.stringify(pot.to_dict())))
	check(again.kind == pot.kind and absf(again.high - pot.high) < 0.001 and absf(again.radius(0.4) - pot.radius(0.4)) < 0.001 and again.paint == pot.paint, "shape and painting are the same after saving")
	check(ThrownPot.from_dict({}).radii.size() == ThrownPot.RINGS, "nothing saved is a lump")
	var pose := PersonPose.around(PersonPose.AROUND_SITS, 0.5, 0.15) - PersonPose.AROUND_SITS
	check(absf(floorf(pose * 64.0) / 63.0 - 0.5) < 0.02 and absf(fmod(pose * 64.0, 1.0) * 0.25 - 0.15) < 0.002 and PersonPose.around(PersonPose.AROUND_SITS, 1.0, 9.0) < PersonPose.AROUND_SITS + 1.0, "height and width of the hands fit into one number")
	check(PotView._make().get_surface_count() == 1, "it can be drawn")


func _settlement() -> void:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.gifts.land = &"lakes"
	var at := Vector2i(-1, -1)
	for y: int in range(4, 100, 3):
		for x: int in range(4, 100, 3):
			if at.x < 0 and sim.buildings.check(GovernorPots.WORKS, Vector2i(x, y), 0) == BuildingSystem.Problem.NONE:
				at = Vector2i(x, y)
	var id := sim.buildings.place(GovernorPots.WORKS, at, 0)
	var b: Building = sim.buildings.buildings[id]
	var has := sim.governor.potter
	var look := ThrownPot.new(1, true).to_dict()
	sim.stockpile.amounts[&"clay"] = 2
	has.finish(id, 1, 90, look)
	check(has.made == 0, "not in a building site")
	b.done = true
	var pots := sim.stockpile.amount(&"pots")
	has.finish(id, 1, 90, look)
	check(has.count == 2 and sim.stockpile.amount(&"clay") == 1 and sim.stockpile.amount(&"pots") == pots, "a masterpiece counts for two, and is nowhere yet but in their arms")
	has.finish(id, 0, 90, look)
	check(has.kind == 1 and has.made == 1, "one pot at a time")
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.governor.to_dict()))
	sim.governor.from_dict(d)
	check(has.count == 2 and has.best[1] == 90 and has.looks[1].size() == look.size(), "saved: arms and bench")
	GovernorPotsCommand.new().apply(sim)
	check(sim.stockpile.amount(&"pots") == pots + 2 and has.count == 0, "now it is in the store")
	has.finish(id, 1, 40, ThrownPot.new(0, true).to_dict())
	check(has.best[1] == 90 and int(has.looks[1]["kind"]) == 1 and has.count == 1, "a worse one does not take the place of the best")
	has.store()
	sim.stockpile.amounts[&"clay"] = 0
	b.input[&"clay"] = 0
	b.output[&"clay"] = 0
	has.finish(id, 2, 70, look)
	check(has.count == 0 and has.best[2] == 70, "without clay it is practice, but it has its place on the bench")
	has.finish(id, 9, 70, look)
	check(has.made == 3, "what does not exist cannot be made")
