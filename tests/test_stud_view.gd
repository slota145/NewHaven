extends "res://tests/test_base.gd"
## The horses as one sees them: inside the fence and out of the walls, through the doors of the stable and never through its
## walls, asleep on their feet behind the half doors, round on the long rope, with one foot in the lap of the groom.

var _sim: Simulation
var _buildings: BuildingsView
var _view: StudView


func run() -> void:
	for model: AnimalMeshes.Model in StudView.HORSES:
		var box := AnimalMeshes.mesh(model).get_aabb()
		var foal := model >= AnimalMeshes.Model.FOAL_BROWN
		check(box.position.y >= -0.001 and box.size.y > (1.2 if foal else 1.9) and box.size.y < (1.5 if foal else 2.2), "model %d stands on the ground, %.2f m high" % [model, box.size.y])
	for what: StringName in [&"horse", &"horse_box", &"carrot", &"team_harness"]:
		check(CitizenMeshes.load_of(what).get_surface_count() == 1, "%s has its own shape" % what)
	check(CitizenMeshes.pieces_of(&"horse", 3) == 3 and CitizenMeshes.pieces_of(&"planks", 9) == 2, "horses do not travel in stacks")
	check(PersonMeshes.tool(&"horse_brush").get_surface_count() == 1 and &"stud" in PersonMeshes.TRADES, "the brush fits a hand, the groom has clothes")
	_begin()
	var b := _fence(Vector2i(19, 16))
	if b == null:
		check(false, "no room")
		return
	_day(b)
	_groom(b)
	_sim.buildings.demolish(b.id)
	for plot: Vector2i in [Vector2i(30, 7), Vector2i(12, 13)]:
		var small := _fence(plot)
		check(small != null and _buildings.field(small.id) is StudNode, "%s is a stud as well" % plot)
		if small:
			_pass(small, 19 * 60, 160, func() -> void: pass)
			check(small.herd.sheep.all(func(s: FarmHerd.Sheep) -> bool: return (_buildings.field(small.id) as StudNode).owns(_at(small, s).at) and _view._to_wall(_buildings.field(small.id) as StudNode, _at(small, s).at) > 0.2), "everybody finds a bed there")
			_sim.buildings.demolish(small.id)
	_view.free()
	_buildings.free()
	AnimalMeshes._kept.clear()


func _begin() -> void:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	_sim = Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	_sim.gifts.land = &"plain"
	_buildings = BuildingsView.new()
	_buildings.setup(_sim, StandardMaterial3D.new())
	_view = StudView.new()
	_view.setup(_sim, null)
	_view.buildings = _buildings


func _fence(size: Vector2i) -> Building:
	var camp := Walk.centre(_sim.routine.camp(), _sim.region.size)
	for r: int in range(14, 95, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			var cells := FieldPlan.rect_cells(Rect2i(at, size), _sim.region.size)
			if _sim.buildings.plan_field(&"stud", cells).cells.size() == cells.size():
				var n := _sim.buildings.place_field(&"stud", cells)
				if n:
					var b: Building = _sim.buildings.buildings[n]
					_sim.scheduler.cancel(b.finish_event)
					_sim.buildings._on_finished({"data": {"id": n}})
					_sim.horse_keeping.settle(b)
					return b
	return null


func _pass(b: Building, from: float, minutes: int, each: Callable) -> void:
	for i: int in minutes * 3:
		_view.step(0.1, from + i / 3.0, 1.0, b.middle(), 20.0)
		each.call()


func _at(b: Building, s: FarmHerd.Sheep) -> SheepView.Beast:
	return _view._all[Vector2i(b.id, s.id)]


func _day(b: Building) -> void:
	var h := b.herd
	var node := _buildings.field(b.id) as StudNode
	while h.sheep.size() < 7:
		h.add(h.sheep.size() == 6, _sim.tick - (HorseKeeping.HORSE_GROWS * 2 if h.sheep.size() < 6 else 500), 0, h.sheep[1].id)
	check(node.has_shed, "there is a stable")
	var out: Array[int] = [0, 0, 0, 0, 0]
	var last: Dictionary[int, Vector2] = {}
	var done: Dictionary[StringName, bool] = {}
	var look := func() -> void:
		for s: FarmHerd.Sheep in h.sheep:
			var one := _at(b, s)
			out[0] += 0 if node.owns(one.at) else 1
			out[1] += 1 if _view._to_wall(node, one.at) < 0.12 else 0
			if last.has(s.id):
				var way := last[s.id].distance_to(one.at)
				out[2] += 1 if way > 0.75 else 0
				done[&"gallop"] = done.has(&"gallop") or way > 0.4
			last[s.id] = one.at
			done[&"roll"] = done.has(&"roll") and done[&"roll"] or one.roll > 0.95
			done[&"drink"] = done.has(&"drink") and done[&"drink"] or one.does == SheepView.Does.DRINK and one.way.is_empty() and one.head > 0.55
			if one.way.is_empty() and not one.in_bed:
				out[4] += 1
				out[3] += 0 if _view._head_free(node, one.at, one.yaw) else 1
	_pass(b, 9 * 60, 480, look)
	check(out[0] == 0 and out[2] == 0, "no horse leaves through the fence or jumps (%s)" % [out])
	check(out[1] == 0, "none stands in a wall (%d)" % out[1])
	check(out[3] < out[4] * 0.06, "their heads are not in the fence (%d of %d)" % [out[3], out[4]])
	check(done[&"roll"] and done[&"drink"] and done[&"gallop"], "they roll, drink and run (%s)" % done)
	_pass(b, 19 * 60 + 10, 170, look)
	var up := h.sheep.filter(func(s: FarmHerd.Sheep) -> bool: return _at(b, s).lie < 0.1).size()
	var under := h.sheep.filter(func(s: FarmHerd.Sheep) -> bool: return _view._roofed(node, _at(b, s).at)).size()
	check(up == h.sheep.size() and under >= 5, "at night they stand asleep, most in the stable (%d, %d of %d)" % [up, under, h.sheep.size()])
	check(_nearest(b) > 0.5, "not in each other (%.2f)" % _nearest(b))
	check(out[0] == 0 and out[1] == 0 and out[2] == 0, "and got there on foot (%s)" % [out])
	_pass(b, 6 * 60, 120, look)
	check(out[0] == 0 and out[1] == 0 and out[2] == 0, "in the morning they come out through the doors (%s)" % [out])


func _nearest(b: Building) -> float:
	var least := INF
	for s: FarmHerd.Sheep in b.herd.sheep:
		for o: FarmHerd.Sheep in b.herd.sheep:
			if o != s:
				least = minf(least, _at(b, s).at.distance_to(_at(b, o).at))
	return least


func _groom(b: Building) -> void:
	var h := b.herd
	var node := _buildings.field(b.id) as StudNode
	for chore: FarmHerd.Chore in [FarmHerd.Chore.BRUSH, FarmHerd.Chore.HOOF, FarmHerd.Chore.LUNGE, FarmHerd.Chore.TUG]:
		var s := h.sheep[1]
		h.chore = chore
		h.target = s.id
		h.chore_from = 600
		h.chore_until = 660
		var seen: Array[float] = [0.0, INF, 0.0, 0.0]
		var last: Array[float] = [INF, 600.0]
		_pass(b, 600, 60, func() -> void:
			var one := _at(b, s)
			var now := last[1]
			last[1] += 1.0 / 3.0
			if node.cow.x == INF:
				return
			var job := node.shepherd(h, now)
			var far := Vector2(job.at.x, job.at.z).distance_to(one.at)
			seen[0] += 1.0
			seen[1] = minf(seen[1], far)
			seen[2] = maxf(seen[2], node.lift)
			var a := (one.at - Vector2(node.cow.x, node.cow.y)).angle()
			if last[0] != INF and chore == FarmHerd.Chore.LUNGE and absf(far - StudNode.LUNGE) < 0.1:
				seen[3] += absf(angle_difference(last[0], a))
			last[0] = a)
		check(seen[0] > 90.0 and seen[1] > 0.5, "the groom gets to work and stands beside the horse, not in it (%d: %s)" % [chore, seen])
		if chore == FarmHerd.Chore.HOOF:
			check(seen[2] > 0.95, "the foot is held up")
		if chore == FarmHerd.Chore.LUNGE:
			check(seen[3] > TAU, "once around and more (%.1f)" % (seen[3] / TAU))
		h.chore = FarmHerd.Chore.NONE
		_pass(b, 660, 5, func() -> void: pass)
