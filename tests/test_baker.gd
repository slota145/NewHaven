extends "res://tests/test_base.gd"
## The governor at the baker's table: dough that wants to be pushed from all sides, rising, ropes and cuts that lie where the finger
## went, something strewn on it, an oven that is hotter on one side; and what becomes of it in the settlement.

const D := 0.05


func run() -> void:
	_kneading()
	for kind: int in BakedLoaf.OWN + 1:
		_whole(kind)
	_rising()
	_shaping()
	_oven()
	_kept()
	_settlement()


func _push(s: Baking, way: Vector2) -> void:
	s.hold(Vector2.ZERO)
	s.hold(way * 0.06)
	s.hold(way * 0.13)
	s.step(D)
	s.let_go()
	for i: int in 6:
		s.step(D)


## As a careful player would.
func _knead(s: Baking) -> void:
	for n: int in 20:
		if s.smooth >= 1.0:
			return
		if s.sticks > 0.6:
			s.flour()
		_push(s, Vector2.from_angle(n * 2.2))


func _shape(s: Baking, line: PackedVector2Array, off := Vector2.ZERO) -> void:
	for p: Vector2 in line:
		s.hold(p + off)
	s.let_go()


func _to_shape(kind: int) -> Baking:
	var s := Baking.new()
	s.start(kind)
	_knead(s)
	s.to_rise()
	while s.size < 1.9:
		s.step(D)
	s.to_shape()
	return s


func _kneading() -> void:
	var s := Baking.new()
	s.start(0)
	for i: int in 3:
		_push(s, Vector2.RIGHT)
	var same := s.smooth
	s.start(0)
	for i: int in 3:
		_push(s, Vector2.from_angle(i * 2.0))
	check(s.smooth > same * 1.5, "from all sides is better than from one (%.2f, %.2f)" % [s.smooth, same])
	s.to_rise()
	check(s.stage == Baking.Stage.KNEAD, "lumps do not rise")
	for i: int in 5:
		_push(s, Vector2.from_angle(i * 2.0))
	check(s.sticks >= Baking.STICKY, "without flour it sticks")
	var before := s.smooth
	_push(s, Vector2.LEFT)
	check(s.smooth - before < 0.05, "and sticky dough is hard work")
	s.flour()
	check(s.sticks == 0.0 and s.dry == 0.0, "flour helps")
	s.flour()
	check(s.dry > 0.0, "too much makes it dry")
	s.hold(Vector2.ZERO)
	s.hold(Vector2(0.5, 0))
	check(s.pull.length() <= Baking.FAR + 0.001, "the dough stays on the table")


func _whole(kind: int) -> void:
	var s := _to_shape(kind)
	var title := BakedLoaf.TITLES[kind]
	s.to_top()
	check(s.stage == Baking.Stage.SHAPE, "%s: nothing is not a shape" % title)
	if kind == BakedLoaf.OWN:
		_shape(s, PackedVector2Array([Vector2(-0.2, 0), Vector2(0, 0.1), Vector2(0.2, 0), Vector2(0, -0.1), Vector2(-0.2, 0)]))
	else:
		for g: PackedVector2Array in BakedLoaf.goals(kind):
			_shape(s, g, Vector2(0.004, 0.003))
	check(s.loaf.complete() and s.loaf.likeness() > 0.95, "%s: shaped (%.2f)" % [title, s.loaf.likeness()])
	s.to_top()
	s.what = 1
	for i: int in 40:
		s.hold(Vector2(0.03 * sin(i), 0.1 if kind == BakedLoaf.OWN else 0.0))
		s.step(D)
	s.let_go()
	check(s.loaf.strewn.size() > 3, "%s: something lies on it (%d)" % [title, s.loaf.strewn.size()])
	s.to_oven()
	_bake(s)
	s.take_out()
	check(s.stage == Baking.Stage.SHOWN and s.all_marks() >= GovernorForge.MASTERLY, "%s: a masterpiece is possible (%d, %s)" % [title, s.all_marks(), s.marks()])
	var again := BakedLoaf.from_dict(JSON.parse_string(JSON.stringify(s.loaf.to_dict())))
	check(again.strokes.size() == s.loaf.strokes.size() and again.strewn.size() == s.loaf.strewn.size() and absf(again.laid() - s.loaf.laid()) < 0.05 and again.brown.distance_to(s.loaf.brown) < 0.02, "%s: the same after saving" % title)
	check(JSON.stringify(s.loaf.to_dict()).length() < 9000, "%s: does not make the save big" % title)


func _bake(s: Baking) -> void:
	for i: int in 2000:
		if minf(s.loaf.brown.x, s.loaf.brown.y) >= 0.9:
			return
		if not s.swapped and s.loaf.brown.x > 0.65:
			s.turn_round()
		s.step(D)


func _rising() -> void:
	var s := Baking.new()
	s.start(0)
	_knead(s)
	s.to_rise()
	s.to_shape()
	var early := s.marks()[0]
	s.start(0)
	_knead(s)
	s.to_rise()
	for i: int in 800:
		s.step(D)
	check(s.size == Baking.MOST, "forgotten dough does not fill the whole bakery")
	s.to_shape()
	check(s.marks()[0] < 85 and early < 80 and _to_shape(0).marks()[0] > 95, "too early and too late are worse than just right (%d, %d)" % [early, s.marks()[0]])


func _shaping() -> void:
	var s := _to_shape(BakedLoaf.PRETZEL)
	_shape(s, PackedVector2Array([Vector2(0.2, 0.18), Vector2(0.26, 0.18)]))
	check(s.loaf.strokes.is_empty(), "a scrap does not stay")
	_shape(s, BakedLoaf.goals(BakedLoaf.PRETZEL)[0])
	var top := 0.0
	for h: float in s.loaf.heights[0]:
		top = maxf(top, h)
	check(top > BakedLoaf.THICK * 1.9, "where it crosses itself it lies on top (%.3f)" % top)
	s.undo()
	check(s.loaf.strokes.is_empty(), "taken back")
	s = _to_shape(BakedLoaf.BRAID)
	var goal := BakedLoaf.goals(BakedLoaf.BRAID)[1].duplicate()
	goal.reverse()
	_shape(s, goal)
	check(s.loaf.meant == [1], "from the other end, and the second one first, is right too")
	s = _to_shape(BakedLoaf.OWN)
	for i: int in 30:
		_shape(s, PackedVector2Array([Vector2(-0.2, 0.01 * i - 0.15), Vector2(0.2, 0.01 * i - 0.15)]))
	check(s.loaf.laid() <= BakedLoaf.DOUGH + 0.02 and s.loaf.strokes.size() <= BakedLoaf.MOST, "there is only so much dough (%.2f m)" % s.loaf.laid())
	s.hold(Vector2(9, 9))
	s.let_go()
	for line: PackedVector2Array in s.loaf.strokes:
		for p: Vector2 in line:
			if absf(p.x) > BakedLoaf.EDGE.x + 0.001 or absf(p.y) > BakedLoaf.EDGE.y + 0.001:
				check(false, "off the board")
	check(not s.loaf.strew(Vector2(0.26, 0.18), 0), "nothing is strewn on the bare table")


func _oven() -> void:
	var s := _to_shape(BakedLoaf.LOAF)
	for g: PackedVector2Array in BakedLoaf.goals(0):
		_shape(s, g)
	s.to_top()
	s.to_oven()
	s.take_out()
	check(s.stage == Baking.Stage.OVEN, "raw dough stays in")
	for i: int in 200:
		s.step(D)
	check(s.loaf.brown.x > s.loaf.brown.y * 1.8, "browner at the fire (%.2f, %.2f)" % [s.loaf.brown.x, s.loaf.brown.y])
	for i: int in 800:
		s.step(D)
	s.take_out()
	check(s.stage == Baking.Stage.SHOWN and s.marks()[2] == 0, "coal is no crust, but it is out")


func _kept() -> void:
	check(BakedLoaf.from_dict({}).strokes.is_empty() and BakedLoaf.from_dict({"kind": 99, "lines": [[1]], "bits": [1], "brown": []}).kind == BakedLoaf.OWN, "what is broken does not break anything")
	check(LoafView._make().get_surface_count() == 1, "it can be drawn")
	for side: int in [0, 1, -1]:
		var p := PersonPose.over(side, 0.5, 0.1)
		var base := 390.0 if side == 0 else 392.0 if side > 0 else 394.0
		var t := (p - base) * 64.0
		var at := fmod(t, 1.0) * (0.25 if side == 0 else 0.5) - (0.0 if side == 0 else 0.25)
		check(t >= 0.0 and t < 64.0 and absf(0.3 + 0.4 * floorf(t) / 63.0 - 0.5) < 0.008 and absf(at - 0.1) < 0.003, "the hand finds its place (%d)" % side)


func _settlement() -> void:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	var at := Vector2i(-1, -1)
	for y: int in range(4, 100, 3):
		for x: int in range(4, 100, 3):
			if at.x < 0 and sim.buildings.check(GovernorLoaves.WORKS, Vector2i(x, y), 0) == BuildingSystem.Problem.NONE:
				at = Vector2i(x, y)
	var id := sim.buildings.place(GovernorLoaves.WORKS, at, 0)
	var b: Building = sim.buildings.buildings[id]
	var has := sim.governor.baker
	var look := BakedLoaf.new(1, true).to_dict()
	sim.stockpile.amounts[&"flour"] = 2
	GovernorLoavesCommand.new(id, 1, 90, look).apply(sim)
	check(has.made == 0, "not in a building site")
	b.done = true
	var bread := sim.stockpile.amount(&"bread")
	GovernorLoavesCommand.new(id, 1, 90, look).apply(sim)
	check(has.count == 2 and sim.stockpile.amount(&"flour") == 1 and sim.stockpile.amount(&"bread") == bread, "a masterpiece counts for two, and is nowhere yet but in their arms")
	sim.governor.from_dict(JSON.parse_string(JSON.stringify(sim.governor.to_dict())))
	check(has.count == 2 and has.best[1] == 90 and has.looks[1].size() == look.size() and sim.governor.potter.made == 0, "saved: arms and stall")
	GovernorLoavesCommand.new().apply(sim)
	check(sim.stockpile.amount(&"bread") == bread + 2 and has.count == 0, "now it is in the store")
	sim.stockpile.amounts[&"flour"] = 0
	b.input[&"flour"] = 0
	has.finish(id, 2, 70, look)
	check(has.count == 0 and has.best[2] == 70, "without flour it is practice, but it has its place on the stall")
