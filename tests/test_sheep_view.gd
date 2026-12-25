extends "res://tests/test_base.gd"
## The sheep as one sees them: they stay inside the fence and walk around what stands there, sleep under the roof, lie down to
## be shorn, follow the shepherd home; what the pasture puts on its land, whatever its shape; their models.

var _sim: Simulation
var _buildings: BuildingsView
var _view: SheepView


func run() -> void:
	for model: AnimalMeshes.Model in SheepView.MODELS:
		var box := AnimalMeshes.mesh(model).get_aabb()
		var lamb := model == AnimalMeshes.Model.LAMB
		check(box.position.y >= -0.001 and box.size.y > (0.45 if lamb else 0.8) and box.size.y < (0.75 if lamb else 1.2), "model %d stands on the ground, %.2f m high" % [model, box.size.y])
	for what: StringName in [&"wool", &"wool_heap", &"wool_tuft", &"hay_load", &"rack_hay", &"dung", &"heap_dung"]:
		var one := CitizenMeshes.load_of(what)
		check(one.get_surface_count() == 1 and one.get_aabb().size.length() < 2.6, "%s has its own shape" % what)
	_begin()
	_plots()
	var b := _fence(Vector2i(14, 11))
	_day(b)
	_shorn(b)
	_led(b)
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
	_view = SheepView.new()
	_view.setup(_sim, null)
	_view.buildings = _buildings


func _fence(size: Vector2i, cut := false) -> Building:
	var camp := Walk.centre(_sim.routine.camp(), _sim.region.size)
	for r: int in range(14, 75, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			var cells := PackedInt32Array()
			for cell: int in FieldPlan.rect_cells(Rect2i(at, size), _sim.region.size):
				@warning_ignore("integer_division")
				var c := Vector2i(cell % _sim.region.size, cell / _sim.region.size) - at
				if not cut or c.x < size.x / 2 or c.y < size.y / 2:
					cells.append(cell)
			if _sim.buildings.plan_field(&"sheep_pasture", cells).cells.size() == cells.size():
				var n := _sim.buildings.place_field(&"sheep_pasture", cells)
				if n:
					var b: Building = _sim.buildings.buildings[n]
					_sim.scheduler.cancel(b.finish_event)
					_sim.buildings._on_finished({"data": {"id": n}})
					return b
	return null


func _plots() -> void:
	for plot: Array in [[Vector2i(16, 14), false], [Vector2i(20, 3), false], [Vector2i(4, 15), false], [Vector2i(14, 12), true]]:
		var b := _fence(plot[0], plot[1])
		var name := "%d × %d%s" % [plot[0].x, plot[0].y, " in an L" if plot[1] else ""]
		if b == null:
			check(false, "there is room for " + name)
			continue
		var node: PastureNode = _buildings.field(b.id)
		check(node != null and node.mesh != null and node.owns(node.inside) and not node.owns(node.outside), "%s has a fence with a gate" % name)
		check(node.has_shed == (mini(plot[0].x, plot[0].y) >= 5), "%s has a shed when it fits" % name)
		var good := node.free_at(node.shearing) and node.free_at(node.inside)
		for at: Vector3 in [node.trough.origin, node.rack.origin, node.stack]:
			good = good and node.owns(Vector2(at.x, at.z)) and Vector2(at.x, at.z).distance_to(node.inside) > 1.2
		check(good and node.trough.origin.distance_to(node.rack.origin) > 0.9 and node.trough.origin.distance_to(node.stack) > 0.9, "%s has its things inside, none in the gate" % name)
		_sim.buildings.demolish(b.id)
		_sim.step()


func _pass(b: Building, from: int, minutes: int, each: Callable) -> void:
	for i: int in minutes * 3:
		_view.step(0.1, from + i / 3.0, 1.0, b.middle(), 20.0)
		each.call()


func _at(b: Building, s: FarmHerd.Sheep) -> SheepView.Beast:
	return _view._all[Vector2i(b.id, s.id)]


func _day(b: Building) -> void:
	var h := _sim.shepherding.herd(b)
	_sim.shepherding._buy(h)
	for i: int in 4:
		h.add(false, -99999, 0)
	for i: int in 3:
		h.add(false, _sim.tick, 0).mother = h.sheep[i + 1].id
	h.coming = FarmHerd.Coming.HOME
	var node: PastureNode = _buildings.field(b.id)
	var out: Array[int] = [0, 0, 0]
	var last: Dictionary[int, Vector2] = {}
	var walked: Dictionary[int, float] = {}
	var look := func() -> void:
		for s: FarmHerd.Sheep in h.sheep:
			var one := _at(b, s)
			if not node.owns(one.at):
				out[0] += 1
			if not node.free_at(one.at):
				out[1] += 1
			if last.has(s.id):
				var way := last[s.id].distance_to(one.at)
				walked[s.id] = walked.get(s.id, 0.0) + way
				if way > 0.45:
					out[2] += 1
			last[s.id] = one.at
	_pass(b, 9 * 60, 500, look)
	check(out[0] == 0, "no sheep leaves through the fence")
	check(out[1] < 6, "they walk around what stands there (%d)" % out[1])
	check(out[2] == 0, "none jumps from place to place")
	check(walked.values().all(func(w: float) -> bool: return w > 4.0), "all of them drift about")
	_pass(b, 19 * 60 + 10, 170, look)
	var under := 0
	for s: FarmHerd.Sheep in h.sheep:
		var one := _at(b, s)
		if one.lie > 0.9 and _view._roofed(node, one.at):
			under += 1
	check(under >= 10, "at night they lie under the roof (%d of %d)" % [under, h.sheep.size()])
	check(out[0] == 0 and out[2] == 0, "and got there on foot")
	_pass(b, 30 * 60 + 60, 60, look)
	check(h.sheep.any(func(s: FarmHerd.Sheep) -> bool: return not _view._roofed(node, _at(b, s).at)), "in the morning they come out")


func _shorn(b: Building) -> void:
	var h := b.herd
	var node: PastureNode = _buildings.field(b.id)
	h.chore = FarmHerd.Chore.SHEAR
	h.target = h.sheep[1].id
	h.chore_from = 34 * 60
	h.chore_until = h.chore_from + Shepherding.TICKS[FarmHerd.Chore.SHEAR]
	var one := _at(b, h.sheep[1])
	var lay: Array[float] = [0.0]
	_pass(b, h.chore_from, Shepherding.TICKS[FarmHerd.Chore.SHEAR], func() -> void:
		lay[0] = maxf(lay[0], one.lie))
	check(one.at.distance_to(node.shearing) < 0.8 and lay[0] > 0.9, "the sheep comes to the shepherd and lies down (%.1f m)" % one.at.distance_to(node.shearing))
	var j := node.shepherd(h, h.chore_from + 20.0)
	check(j.does == &"shear" and Vector2(j.at.x, j.at.z).distance_to(one.at) < 1.3, "the shepherd kneels beside it")
	h.chore = FarmHerd.Chore.NONE
	h.shorn = h.target
	h.shorn_tick = _sim.tick
	h.target = 0
	_pass(b, h.chore_until, 1, func() -> void: pass)
	check(one.shake > 0.0, "it shakes itself")
	for chore: int in FarmHerd.Chore.size():
		h.chore = chore as FarmHerd.Chore
		for u: float in [0.05, 0.5, 0.95]:
			var at := node.shepherd(h, lerpf(h.chore_from, h.chore_until, u)).at
			check(node.free_at(Vector2(at.x, at.z)), "chore %d at %.2f is done inside the fence" % [chore, u])
	h.chore = FarmHerd.Chore.NONE


func _led(b: Building) -> void:
	var node: PastureNode = _buildings.field(b.id)
	var h := b.herd
	h.sheep.resize(4)
	_view._all.clear()
	h.coming = FarmHerd.Coming.WAITING
	var away := node.outside + (node.outside - node.inside) * 6.0
	h.cell = _sim.region.index(floori(away.x), floori(away.y))
	_pass(b, 36 * 60, 10, func() -> void: pass)
	check(_view.shown == 4 and _at(b, h.sheep[0]).at.distance_to(away) < 2.0, "the first ones wait where they came")
	h.coming = FarmHerd.Coming.HOME
	h.cell = -1
	_pass(b, 36 * 60 + 10, 90, func() -> void: pass)
	check(h.sheep.all(func(s: FarmHerd.Sheep) -> bool: return node.owns(_at(b, s).at)), "they go in through the gate")
