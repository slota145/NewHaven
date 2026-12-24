extends "res://tests/test_base.gd"
## The hens as one sees them: they stay on open ground near the coop, run to the grain, away from people, sit on nests, climb
## the ramp in the evening and come out in the morning; what lies about the coop; their models.

var _sim: Simulation
var _coop: Building
var _view: HensView


func run() -> void:
	for model: AnimalMeshes.Model in HensView.MODELS:
		var box := AnimalMeshes.mesh(model).get_aabb()
		var small := model == AnimalMeshes.Model.CHICK
		check(box.position.y >= -0.001 and box.size.y < (0.3 if small else 0.75) and box.size.y > (0.15 if small else 0.5), "model %d stands on the ground, %.2f m high" % [model, box.size.y])
	for what: StringName in [&"egg", &"eggs", &"hen_crate", &"coop_door", &"pancakes", &"cake", &"cake_raw"]:
		check(CitizenMeshes.load_of(what).get_aabb().size.length() < 1.5 and CitizenMeshes.load_of(what).get_surface_count() == 1, "%s has its own shape" % what)
	_begin()
	for flip: bool in [false, true]:
		_coop.flip = flip
		_view._birds.clear()
		_day("mirrored" if flip else "plain")
	_scare()
	_things()
	_view.free()
	AnimalMeshes._kept.clear()


func _begin() -> void:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	_sim = Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	var camp := Walk.centre(_sim.routine.camp(), _sim.region.size)
	for r: int in range(14, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if _coop == null and _sim.buildings.check(&"coop", at, 0) == BuildingSystem.Problem.NONE:
				_coop = _sim.buildings.buildings[_sim.buildings.place(&"coop", at, 0)]
				_sim.scheduler.cancel(_coop.finish_event)
				_sim.buildings._on_finished({"data": {"id": _coop.id}})
	_sim.poultry._open_crate(_sim.poultry.flock(_coop))
	for i: int in 5:
		_coop.flock.add(i % 3, i == 4, -99999 if i < 3 else 0)
	_view = HensView.new()
	_view.setup(_sim, null)


## Only the time of the view passes, a tenth of a second at a time.
func _pass(from: int, minutes: int, each: Callable) -> void:
	for i: int in minutes * 3:
		_view.step(0.1, from + i / 3.0, 1.0, _coop.middle(), 20.0)
		each.call(from + i / 3.0)


func _day(name: String) -> void:
	var f := _coop.flock
	var bad: Array[String] = []
	var far: Array[float] = [0.0]
	var ramp: Dictionary[Vector2i, bool] = {}
	var nested: Array[int] = [0]
	var jump: Array[float] = [0.0]
	var last: Dictionary[Vector2i, Vector2] = {}
	var look := func(_time: float) -> void:
		for key: Vector2i in _view._birds:
			var bird := _view._birds[key]
			if bird.inside:
				last.erase(key)
				continue
			var at := HensView._local(_coop, bird.at)
			if last.has(key):
				jump[0] = maxf(jump[0], last[key].distance_to(bird.at))
			last[key] = bird.at
			far[0] = maxf(far[0], bird.at.distance_to(_coop.middle()))
			if absf(at.x - CoopModels.DOOR_X) < 0.31 and at.y < 0.6 and bird.y > HensView._level(_coop, 0.55):
				ramp[key] = true
			if bird.does == HensView.Does.LAY and bird.way.is_empty():
				nested[0] += 1
			# chicks cut a corner by a hand's breadth
			var fine := HensView._in_plot(_coop, bird.at)
			for d: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
				fine = fine or _view._open(_coop, bird.at + d)
			if not fine:
				bad.append("%s" % at)
	# 06:00 of the second day until noon
	_pass(1440 + 360, 330, look)
	var out := _view.places(_coop.id).size()
	check(out == f.hens.size() and ramp.size() == f.hens.size(), "%s: all come down the ramp in the morning (%d out, %d on the ramp of %d)" % [name, out, ramp.size(), f.hens.size()])
	check(bad.size() < 5, "%s: they walk on open ground only (%d: %s)" % [name, bad.size(), bad.slice(0, 3)])
	check(far[0] > 4.0 and far[0] < HensView.ROAM + 2.5, "%s: not far from the coop (%.1f m)" % [name, far[0]])
	check(jump[0] < 0.6, "%s: nobody jumps (%.2f m)" % [name, jump[0]])
	f.fed_until = 0
	f.chore = Flock.Chore.FEED
	f.chore_from = _sim.tick - 5
	_pass(1440 + 700, 45, look)
	var near := 0
	for key: Vector2i in _view._birds:
		near += 1 if HensView._in_yard(_coop, _view._birds[key].at) else 0
	var close := 0
	for x: HensView.Bird in _view._birds.values():
		for y: HensView.Bird in _view._birds.values():
			close += 1 if x != y and x.at.distance_to(y.at) < 0.2 else 0
	check(close <= 4, "%s: they do not stand in each other (%d)" % [name, close])
	check(near >= f.hens.size() - 2, "%s: they come running for the grain (%d of %d)" % [name, near, f.hens.size()])
	f.chore = Flock.Chore.NONE
	_pass(1440 + 760, 300, look)
	check(nested[0] > 0, "%s: a hen sits on a nest now and then" % name)
	ramp.clear()
	_pass(1440 + 18 * 60 + 25, 75, look)
	check(_view.places(_coop.id).is_empty(), "%s: all are in before the door is shut (%d are not)" % [name, _view.places(_coop.id).size()])
	check(ramp.size() >= f.hens.size() - 1, "%s: up the ramp, not through the wall (%d of %d)" % [name, ramp.size(), f.hens.size()])
	f.brood = 3
	_view.step(0.1, 1440 + 600, 1.0, _coop.middle(), 20.0)
	var nest := BuildingModels.within(_coop, Transform3D(Basis.IDENTITY, CoopModels.NESTS[0])).origin
	check(_view.places(_coop.id).any(func(p: Vector3) -> bool: return p.distance_to(nest) < 0.1), "%s: the broody hen is on her nest" % name)
	f.brood = 0


func _scare() -> void:
	var bird: HensView.Bird = _view._birds.values()[1]
	bird.inside = false
	bird.at = HensView._spot(_coop, Vector2(-1.4, 2.3))
	bird.way.clear()
	var who := bird.at + Vector2(0.5, 0.1)
	_view._people = [Vector3(who.x, bird.y, who.y)]
	check(_view._scared(_coop, bird) and bird.hop > 0.0 and bird.speed > HensView.WALK and bird.way[0].distance_to(who) > 1.2, "it flutters away from somebody who comes near")


func _things() -> void:
	var f := _coop.flock
	f.eggs = 7
	var count := func(what: StringName, time: float) -> int:
		return CoopWork.things(f, _sim.calendar, time, false).filter(func(t: Array) -> bool: return t[0] == what).size()
	check(count.call(&"egg", 3000.0) == 7, "as many eggs in the nests as there are")
	f.chore = Flock.Chore.COLLECT
	f.chore_from = 3000
	f.chore_until = 3020
	check(count.call(&"egg", 3015.0) < 4, "the keeper takes them out one after another")
	f.chore = Flock.Chore.NONE
	f.closed_day = 1
	check(CoopWork.shut(f, _sim.calendar, 1440 + 1300) and CoopWork.shut(f, _sim.calendar, 2880 + 100) and not CoopWork.shut(f, _sim.calendar, 2880 + 600), "the small door is shut at night")
