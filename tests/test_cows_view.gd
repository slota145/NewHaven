extends "res://tests/test_base.gd"
## The cows as one sees them: they stay inside the fence and out of the walls of the barn, chew lying down, sleep in the
## straw, stand still to be milked, do not go where the rope goes but follow the hay. And the dairy: every wheel of cheese
## on a shelf of its own, the cheesemaker beside what is being worked on.

var _sim: Simulation
var _buildings: BuildingsView
var _view: CowsView


func run() -> void:
	for model: AnimalMeshes.Model in CowsView.COWS:
		var box := AnimalMeshes.mesh(model).get_aabb()
		var small := model in [AnimalMeshes.Model.CALF, AnimalMeshes.Model.CALF_BLACK]
		check(box.position.y >= -0.001 and box.size.y > (0.6 if small else 1.1) and box.size.y < (0.95 if small else 1.6), "model %d stands on the ground, %.2f m high" % [model, box.size.y])
	for what: StringName in [&"milk", &"milk_can", &"milk_pail", &"milk_stool", &"milk_stream", &"milk_drop", &"hay_wisp", &"cheese", &"cheese_wheel", &"cheese_raw", &"cheese_mould", &"curd", &"kettle_milk", &"press_board"]:
		check(CitizenMeshes.load_of(what).get_surface_count() == 1, "%s has its own shape" % what)
	check(PersonMeshes.tool(&"stool").get_surface_count() == 1 and &"cow_pasture" in PersonMeshes.TRADES and &"dairy" in PersonMeshes.TRADES, "the stool fits a hand, both trades have their clothes")
	_begin()
	var b := _fence(Vector2i(16, 14))
	_day(b)
	_milking(b)
	_rope(b)
	_sim.buildings.demolish(b.id)
	for plot: Vector2i in [Vector2i(30, 6), Vector2i(11, 12)]:
		var small := _fence(plot)
		check(small != null and _buildings.field(small.id) is CowPastureNode, "%s is a pasture for cows" % plot)
		_night(small)
		_sim.buildings.demolish(small.id)
	_dairy()
	_view.free()
	_buildings.free()
	AnimalMeshes._kept.clear()


func _begin() -> void:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	_sim = Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	_buildings = BuildingsView.new()
	_buildings.setup(_sim, StandardMaterial3D.new())
	_view = CowsView.new()
	_view.setup(_sim, null)
	_view.buildings = _buildings


func _fence(size: Vector2i) -> Building:
	var camp := Walk.centre(_sim.routine.camp(), _sim.region.size)
	for r: int in range(14, 95, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			var cells := FieldPlan.rect_cells(Rect2i(at, size), _sim.region.size)
			if _sim.buildings.plan_field(&"cow_pasture", cells).cells.size() == cells.size():
				var n := _sim.buildings.place_field(&"cow_pasture", cells)
				if n:
					var b: Building = _sim.buildings.buildings[n]
					_sim.scheduler.cancel(b.finish_event)
					_sim.buildings._on_finished({"data": {"id": n}})
					_sim.cow_keeping.settle(b)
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
	var node := _buildings.field(b.id) as CowPastureNode
	check(node.has_shed and h.sheep.size() == h.limit + Shepherding.SPARE, "a barn, and the whole herd (%d)" % h.sheep.size())
	var out: Array[int] = [0, 0, 0, 0, 0]
	var last: Dictionary[int, Vector2] = {}
	var walked: Dictionary[int, float] = {}
	var lay: Dictionary[int, bool] = {}
	var look := func() -> void:
		for s: FarmHerd.Sheep in h.sheep:
			var one := _at(b, s)
			out[0] += 0 if node.owns(one.at) else 1
			out[1] += 1 if _view._to_wall(node, one.at) < 0.12 else 0
			if last.has(s.id):
				var way := last[s.id].distance_to(one.at)
				walked[s.id] = walked.get(s.id, 0.0) + way
				out[2] += 1 if way > 0.45 else 0
			last[s.id] = one.at
			if one.lie > 0.9:
				lay[s.id] = true
			if one.way.is_empty() and not one.in_bed:
				out[4] += 1
				out[3] += 0 if _view._head_free(node, one.at, one.yaw) else 1
	_pass(b, 9 * 60, 480, look)
	check(out[0] == 0 and out[2] == 0, "no cow leaves through the fence or jumps (%s)" % [out])
	check(out[1] == 0, "none stands in a wall (%d)" % out[1])
	check(out[3] < out[4] * 0.05, "their heads are not in the fence (%d of %d)" % [out[3], out[4]])
	check(walked.values().filter(func(w: float) -> bool: return w > 4.0).size() >= h.sheep.size() - 2, "they walk about, but some are lazy")
	check(lay.size() >= 5, "and lie down to chew (%d)" % lay.size())
	_pass(b, 19 * 60 + 10, 170, look)
	var lying := h.sheep.filter(func(s: FarmHerd.Sheep) -> bool: return _at(b, s).lie > 0.9).size()
	var under := h.sheep.filter(func(s: FarmHerd.Sheep) -> bool: return _view._roofed(node, _at(b, s).at)).size()
	check(lying == h.sheep.size() and under >= 6, "at night they lie, most in the straw (%d, %d of %d)" % [lying, under, h.sheep.size()])
	check(_nearest(b) > 0.5, "not on top of each other (%.2f)" % _nearest(b))
	check(out[0] == 0 and out[1] == 0 and out[2] == 0, "and got there on foot (%s)" % [out])


func _nearest(b: Building) -> float:
	var least := INF
	for s: FarmHerd.Sheep in b.herd.sheep:
		for o: FarmHerd.Sheep in b.herd.sheep:
			if o != s:
				least = minf(least, _at(b, s).at.distance_to(_at(b, o).at))
	return least


func _night(b: Building) -> void:
	var node := _buildings.field(b.id) as CowPastureNode
	_pass(b, 19 * 60, 160, func() -> void: pass)
	var good := b.herd.sheep.filter(func(s: FarmHerd.Sheep) -> bool: return node.owns(_at(b, s).at) and _view._to_wall(node, _at(b, s).at) > 0.2 and _at(b, s).lie > 0.9).size()
	check(good == b.herd.sheep.size(), "everybody finds a bed there (%d of %d)" % [good, b.herd.sheep.size()])


func _chore(b: Building, chore: FarmHerd.Chore, ticks: int, from: int) -> FarmHerd.Sheep:
	var h := b.herd
	var s: FarmHerd.Sheep = h.sheep.filter(func(o: FarmHerd.Sheep) -> bool: return not o.ram and h.grown(o, _sim.tick))[2]
	h.chore = chore
	h.target = s.id
	h.chore_from = from
	h.chore_until = from + ticks
	return s


func _milking(b: Building) -> void:
	var node := _buildings.field(b.id) as CowPastureNode
	var h := b.herd
	_pass(b, 9 * 60, 60, func() -> void: pass)
	var bad: Array[int] = [0, 0, 0]
	var seen: Array[int] = [0]
	for k: int in 6:
		var from := 10 * 60 + k * 60
		var s := _chore(b, FarmHerd.Chore.MILK, CowKeeping.COW_TICKS[FarmHerd.Chore.MILK], from)
		for i: int in CowKeeping.COW_TICKS[FarmHerd.Chore.MILK] * 3:
			var time := from + i / 3.0
			_view.step(0.1, time, 1.0, b.middle(), 20.0)
			var job := node.shepherd(h, time)
			if job.does != &"milk" or node.cow.x == INF:
				continue
			seen[0] += 1
			var at := Vector2(job.at.x, job.at.z)
			var one := _at(b, s)
			bad[0] += 0 if one.at.distance_to(at) < 1.1 and one.at.distance_to(at) > 0.6 else 1
			bad[1] += 0 if node.owns(at) and _view._to_wall(node, at) > 0.2 else 1
			bad[2] += 0 if one.does == SheepView.Does.STAND and one.lie < 0.05 or i < 12 else 1
		h.chore = FarmHerd.Chore.NONE
		_pass(b, from + 20, 38, func() -> void: pass)
	check(seen[0] > 120 and bad == ([0, 0, 0] as Array[int]), "the keeper sits beside her, and she stands still (%d, %s)" % [seen[0], bad])
	check(node.cow.x == INF, "afterwards she goes where she likes")


func _rope(b: Building) -> void:
	var node := _buildings.field(b.id) as CowPastureNode
	var h := b.herd
	var from := 14 * 60
	var ticks: int = CowKeeping.COW_TICKS[FarmHerd.Chore.TUG]
	var s := _chore(b, FarmHerd.Chore.TUG, ticks, from)
	var does: Dictionary[StringName, int] = {}
	var start := Vector2.INF
	var pulled := 0.0
	var outside := 0
	for i: int in ticks * 3:
		var time := from + i / 3.0
		_view.step(0.1, time, 1.0, b.middle(), 20.0)
		var job := node.shepherd(h, time)
		does[job.does] = does.get(job.does, 0) + 1
		outside += 0 if node.owns(Vector2(job.at.x, job.at.z)) and node.owns(_at(b, s).at) else 1
		if job.does == &"tug":
			start = _at(b, s).at if start == Vector2.INF else start
			pulled = maxf(pulled, start.distance_to(_at(b, s).at))
	h.chore = FarmHerd.Chore.NONE
	check(does.get(&"tug", 0) > 20 and does.get(&"think", 0) > 5 and does.get(&"lure", 0) > 10, "pulls, thinks, fetches hay %s" % does)
	check(pulled < 0.05 and start.distance_to(_at(b, s).at) > 1.0, "she does not move for the rope, but for the hay (%.2f, %.2f m)" % [pulled, start.distance_to(_at(b, s).at)])
	check(outside == 0, "all inside the fence")


func _dairy() -> void:
	var def: BuildingDef = defs.building(&"dairy")
	var b := Building.new()
	b.id = 7
	b.def_id = &"dairy"
	b.size = def.footprint
	b.done = true
	b.output[&"cheese"] = 57
	b.input[&"milk"] = 24
	b.cycle_active = true
	var places: Array[Vector3] = []
	for i: int in 57:
		var p := DairyWork.wheel(i)
		check_quiet(places.all(func(o: Vector3) -> bool: return o.distance_to(p) > 0.12), "wheel %d has a place of its own" % i)
		places.append(p)
	var free := Rect2(-4.5, 2.5, 5.0, 2.0)
	for i: int in 100:
		var p := i / 100.0
		var at := DairyWork.place(p)
		check_quiet(not free.has_point(Vector2(at.x, at.y)) and not DairyModels.MAIN.has_point(Vector2(at.x, at.y)), "the cheesemaker works in the yard and the shed (%.2f)" % p)
		for thing: Array in DairyWork.things(b, p, false, i * 0.37):
			var o := (thing[1] as Transform3D).origin
			check_quiet(absf(o.x) < 4.5 and absf(o.z) < 4.5 and not free.has_point(Vector2(o.x, o.z)) and o.y > -0.2, "%s lies on the plot" % thing[0])
	check(true, "the dairy keeps things where they belong")


func check_quiet(ok: bool, what: String) -> void:
	if not ok:
		check(false, what)
