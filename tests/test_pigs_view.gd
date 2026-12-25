extends "res://tests/test_base.gd"
## The pigs as one sees them: they stay inside the fence and out of the walls of the sty, run to the trough, roll in the mud
## (not in winter) and come out brown, sleep in the straw; piglets run between the keeper's legs; models, mud and pail.

var _sim: Simulation
var _buildings: BuildingsView
var _view: PigsView


func run() -> void:
	for model: AnimalMeshes.Model in PigsView.PIGS:
		var box := AnimalMeshes.mesh(model).get_aabb()
		var small := model in [AnimalMeshes.Model.PINK_PIGLET, AnimalMeshes.Model.PINK_PIGLET_MUDDY]
		check(box.position.y >= -0.001 and box.size.y > (0.35 if small else 0.65) and box.size.y < (0.5 if small else 0.95), "model %d stands on the ground, %.2f m high" % [model, box.size.y])
	for what: StringName in [&"swill", &"peelings", &"scrap_0", &"scrap_1", &"scrap_2", &"mud_drop"]:
		check(CitizenMeshes.load_of(what).get_surface_count() == 1, "%s has its own shape" % what)
	for tool: StringName in [&"pail", &"pail_full", &"pail_pour"]:
		check(tool in PersonMeshes.TOOLS and PersonMeshes.tool(tool).get_surface_count() == 1, "%s fits a hand" % tool)
	_begin()
	_plots()
	var b := _fence(Vector2i(14, 11))
	_day(b)
	_legs(b)
	_winter(b)
	_keeper(b)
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
	_view = PigsView.new()
	_view.setup(_sim, null)
	_view.buildings = _buildings


func _fence(size: Vector2i) -> Building:
	var camp := Walk.centre(_sim.routine.camp(), _sim.region.size)
	for r: int in range(14, 75, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			var cells := FieldPlan.rect_cells(Rect2i(at, size), _sim.region.size)
			if _sim.buildings.plan_field(&"pig_pen", cells).cells.size() == cells.size():
				var n := _sim.buildings.place_field(&"pig_pen", cells)
				if n:
					var b: Building = _sim.buildings.buildings[n]
					_sim.scheduler.cancel(b.finish_event)
					_sim.buildings._on_finished({"data": {"id": n}})
					return b
	return null


func _plots() -> void:
	for plot: Vector2i in [Vector2i(16, 14), Vector2i(20, 3), Vector2i(8, 8)]:
		var b := _fence(plot)
		var node := _buildings.field(b.id) as PigPenNode
		check(node != null and (node.has_shed == (plot.y >= 5) or plot.x == 8), "%s is a pen with a sty when it fits" % plot)  # the small one lies on a slope
		var things: Array[Vector2] = [Vector2(node.trough.origin.x, node.trough.origin.z), Vector2(node.rack.origin.x, node.rack.origin.z)]
		check(node.free_at(node.wallow) and things.all(func(p: Vector2) -> bool: return node.owns(p) and p.distance_to(node.wallow) > 0.9), "%s has its mud apart from the troughs" % plot)
		for season: int in 4:
			var mud := node._make_mud(PigPenNode.SIZES[season], season == 3)
			check(mud != null and mud.surface_get_array_len(0) < 9000, "%s: mud in season %d" % [plot, season])
		_sim.buildings.demolish(b.id)
		_sim.step()
	var pen := PigPenNode.new()
	check(pen.mud_size(2, false) > pen.mud_size(0, false) and pen.mud_size(0, false) > pen.mud_size(1, false), "the mud is largest in autumn and smallest in summer")
	check(pen.mud_size(1, true) > pen.mud_size(1, false), "water helps in summer")
	pen._leaf.free()
	pen._stack.free()
	pen._rack_hay.free()
	pen._mud.free()
	pen.free()


func _pass(b: Building, from: int, minutes: int, each: Callable) -> void:
	for i: int in minutes * 3:
		_view.step(0.1, from + i / 3.0, 1.0, b.middle(), 20.0)
		each.call()


func _at(b: Building, s: FarmHerd.Sheep) -> SheepView.Beast:
	return _view._all[Vector2i(b.id, s.id)]


func _day(b: Building) -> void:
	var h := _sim.pig_keeping.herd(b)
	_sim.pig_keeping._buy(h)
	for i: int in 5:
		h.add(false, -99999)
	for i: int in 8:
		h.add(false, _sim.tick).mother = h.sheep[1 + i % 3].id
	h.coming = FarmHerd.Coming.HOME
	var node := _buildings.field(b.id) as PigPenNode
	var out: Array[int] = [0, 0, 0, 0]
	var last: Dictionary[int, Vector2] = {}
	var walked: Dictionary[int, float] = {}
	var rolled: Dictionary[int, bool] = {}
	var dirty: Dictionary[int, bool] = {}
	var look := func() -> void:
		for s: FarmHerd.Sheep in h.sheep:
			var one := _at(b, s)
			if not node.owns(one.at):
				out[0] += 1
			if _view._to_wall(node, one.at) < 0.1:
				out[1] += 1
			if last.has(s.id):
				var way := last[s.id].distance_to(one.at)
				walked[s.id] = walked.get(s.id, 0.0) + way
				if way > 0.45:
					out[2] += 1
			last[s.id] = one.at
			if one.roll > 0.9:
				rolled[s.id] = true
				if not node.in_mud(one.at, 1.1):
					out[3] += 1
			if one.mud > 0.5:
				dirty[s.id] = true
	_pass(b, 9 * 60, 420, look)
	check(out[0] == 0 and out[2] == 0, "no pig leaves through the fence or jumps (%s)" % [out])
	check(out[1] == 0, "none stands in a wall (%d)" % out[1])
	check(walked.values().all(func(w: float) -> bool: return w > 4.0), "all of them walk about")
	check(rolled.size() >= 6 and out[3] == 0, "many roll on their backs, in the mud only (%d, %d)" % [rolled.size(), out[3]])
	check(dirty.size() >= 6, "and come out brown (%d)" % dirty.size())
	_pass(b, 19 * 60 + 10, 150, look)
	var under := h.sheep.filter(func(s: FarmHerd.Sheep) -> bool: return _view._roofed(node, _at(b, s).at) and _at(b, s).lie > 0.9 and _at(b, s).roll == 0.0).size()
	check(under >= h.sheep.size() - 1, "at night they lie in the straw (%d of %d)" % [under, h.sheep.size()])
	check(out[0] == 0 and out[1] == 0 and out[2] == 0, "and got there on foot (%s)" % [out])
	# the pail comes
	h.chore = FarmHerd.Chore.FEED
	h.pail = 5
	h.chore_from = _sim.tick - 10
	h.chore_until = _sim.tick + 20
	_pass(b, 34 * 60, 40, look)
	var near := h.sheep.filter(func(s: FarmHerd.Sheep) -> bool: return _at(b, s).at.distance_to(Vector2(node.rack.origin.x, node.rack.origin.z)) < 2.2).size()
	check(near >= h.sheep.size() * 0.7, "all come running when the pail is emptied (%d)" % near)
	h.chore = FarmHerd.Chore.NONE
	h.pail = 0


func _legs(b: Building) -> void:
	var node := _buildings.field(b.id) as PigPenNode
	var h := b.herd
	var keeper := Vector2.INF
	for cell: int in node.open_cells:
		var c := Walk.centre(cell, _sim.region.size)
		if keeper == Vector2.INF and _view._room(node, c) and [Vector2(2, 0), Vector2(-2, 0)].all(func(d: Vector2) -> bool: return _view._room(node, c + d) and _view._clear(node, c, c + d)):
			keeper = c
	var one := _at(b, h.sheep[-1])
	one.at = keeper + Vector2(2, 0)
	one.way.clear()
	_view._people = [Vector3(keeper.x, 0, keeper.y)]
	check(_view._between_legs(node, one) and one.way.size() == 2 and one.way[0].distance_to(keeper) < 0.01, "a piglet runs between the keeper's legs")
	_view._people = []


func _winter(b: Building) -> void:
	_sim.tick = 20 * GameCalendar.MINUTES_PER_DAY + 10 * 60
	b.herd.fed_slot = -1
	_pass(b, _sim.tick, 20, func() -> void: pass)
	var rolled: Array[int] = [0]
	_pass(b, _sim.tick, 200, func() -> void:
		for s: FarmHerd.Sheep in b.herd.sheep:
			rolled[0] += 1 if _at(b, s).roll > 0.5 else 0)
	check(rolled[0] == 0, "nobody rolls on ice")


func _keeper(b: Building) -> void:
	var node := _buildings.field(b.id) as PigPenNode
	var h := b.herd
	h.chore_from = 34 * 60
	h.chore_until = h.chore_from + 30
	for chore: FarmHerd.Chore in PigKeeping.PIG_TICKS:
		h.chore = chore
		for u: float in [0.05, 0.5, 0.95]:
			var at := node.shepherd(h, lerpf(h.chore_from, h.chore_until, u)).at
			check(node.free_at(Vector2(at.x, at.z)) and _view._to_wall(node, Vector2(at.x, at.z)) > 0.15, "chore %d at %.2f is done inside the fence" % [chore, u])
	h.chore = FarmHerd.Chore.NONE
