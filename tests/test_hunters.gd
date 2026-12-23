extends "res://tests/test_base.gd"
## Wild animals and hunters: herds live near the camp, breed and flee; hunters spare the young and the last pairs, take a
## deer only by two, and meat and hides count only at the lodge. Also saves in the middle of a hunt and old saves.


func run() -> void:
	_herds()
	_spared()
	_hunt()
	_alone()
	_old_save()
	await _view()


func _sim(world_seed := 1234) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = world_seed
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.stockpile.add(&"bread", 900)
	return sim


func _lodge(sim: Simulation) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(12, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if sim.buildings.check(&"hunter_lodge", at, 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(&"hunter_lodge", at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _count(sim: Simulation, kind: int) -> int:
	return sim.wildlife.animals.values().filter(func(a: Animal) -> bool: return a.kind == kind).size()


func _herds() -> void:
	for world_seed: int in [1234, 7]:
		var sim := _sim(world_seed)
		for kind: int in Animal.Kind.size():
			check(_count(sim, kind) >= 2, "kind %d lives in region %d" % [kind, world_seed])
		for a: Animal in sim.wildlife.animals.values():
			if sim.region.is_water(int(a.at(0).x), int(a.at(0).y)):
				check(false, "no animal stands in water")
	var sim := _sim()
	check(JSON.stringify(sim.wildlife.to_dict()) == JSON.stringify(_sim().wildlife.to_dict()), "the same region has the same animals")
	var a: Animal = sim.wildlife.animals.values()[0]
	var before := a.at(sim.tick)
	sim.wildlife.frighten(a, before + Vector2(2, 0))
	check(a.act == Animal.Act.FLEE and a.at(sim.tick + 20).distance_to(before + Vector2(2, 0)) > 5.0, "a frightened animal runs away")
	var n := sim.wildlife.animals.size()
	for i: int in 1440 * 4:
		sim.step()
	check(sim.wildlife.animals.size() > n, "young are born")
	for kind: int in Animal.Kind.size():
		for h: WildlifeSystem.Herd in sim.wildlife.herds.values():
			if h.members.size() > WildlifeSystem.MOST[h.kind]:
				check(false, "no herd grows beyond its most")


func _spared() -> void:
	var sim := _sim()
	var w := sim.wildlife
	for h: WildlifeSystem.Herd in w.herds.values():
		while true:
			var found: Array[Animal] = []
			for id: int in h.members:
				if w.may_hunt(w.animals[id]):
					found.append(w.animals[id])
			if found.is_empty():
				break
			check(w.grown(found[0]), "only grown animals are hunted")
			w.remove(found[0])
		var male := h.members.any(func(id: int) -> bool: return not w.animals[id].female)
		var female := h.members.any(func(id: int) -> bool: return w.animals[id].female)
		check(male and female, "a pair of herd %d is left" % h.id)


func _hunt() -> void:
	var sim := _sim()
	var b := _lodge(sim)
	var seen: Dictionary[int, bool] = {}
	var early := false
	var kind := -1
	for i: int in 1440 * 3:
		sim.step()
		var h: Hunt = sim.hunting.hunts.get(b.id)
		if h:
			if h.stage == Hunt.Stage.CARRY:
				kind = h.kind
			if not seen.has(h.stage):
				seen[h.stage] = true
				if h.stage in [Hunt.Stage.STALK, Hunt.Stage.SHOT, Hunt.Stage.CARRY]:
					_save_load(sim, "in stage %d" % h.stage)
		if sim.hunting.brought:
			break
		early = early or b.output.get(&"meat", 0) > 0 or sim.stockpile.amount(&"meat") > 0
	check(not early, "no meat before the game is at the lodge")
	check(sim.hunting.brought == 1, "game is brought within three days")
	check(seen.has(Hunt.Stage.AIM) and seen.has(Hunt.Stage.TIE), "they aimed and tied it")
	if kind >= 0:
		check(b.output.get(&"meat", 0) == Hunting.MEAT_OF[kind] and b.output.get(&"hide", 0) == Hunting.HIDE_OF[kind], "meat and hides are at the lodge")
	check(not sim.wildlife.animals.values().any(func(a: Animal) -> bool: return a.act == Animal.Act.DEAD), "nothing is left lying")
	for i: int in 1440 * 3:
		sim.step()
		if sim.hunting.hunts.has(b.id):
			var minute := sim.calendar.minute_of_day(sim.tick)
			if minute > 20 * 60 + 45 or minute < 5 * 60:
				check(false, "nobody hunts at night (%d)" % minute)
				break
	check(&"meat" in sim.balance.foods and &"hide" not in sim.balance.foods, "meat is eaten, hides are not")


## Alone one takes small game only.
func _alone() -> void:
	var sim := _sim()
	var b := _lodge(sim)
	b.wanted_workers = 1
	for i: int in 1440 * 2:
		sim.step()
		var h: Hunt = sim.hunting.hunts.get(b.id)
		if h and h.party.size() == 1 and Hunt.big(h.kind) and h.stage == Hunt.Stage.TRACK and sim.tick == h.since:
			check(false, "one person does not go out for big game")
			return
	check(true, "small game alone")


func _save_load(sim: Simulation, when: String) -> void:
	var text := JSON.stringify(sim.to_dict())
	var one := _sim()
	var two := _sim()
	one.from_dict(JSON.parse_string(text))
	two.from_dict(JSON.parse_string(text))
	check(JSON.stringify(JSON.parse_string(JSON.stringify(one.to_dict()))) == JSON.stringify(JSON.parse_string(text)), "the same after loading %s" % when)
	for i: int in 300:
		one.step()
		two.step()
	check(JSON.stringify(one.to_dict()) == JSON.stringify(two.to_dict()), "and goes on alike %s" % when)


func _old_save() -> void:
	var data: Dictionary = JSON.parse_string(JSON.stringify(_sim().to_dict()))
	data.erase("wildlife")
	data.erase("hunting")
	var sim := _sim()
	sim.from_dict(data)
	check(sim.wildlife.animals.size() > 10, "animals come to an old save too")
	sim.step()


func _view() -> void:
	var sim := _sim()
	var b := _lodge(sim)
	for model: int in AnimalMeshes.Model.size():
		@warning_ignore("integer_division")
		var n := AnimalMeshes.mesh(model as AnimalMeshes.Model).surface_get_array_index_len(0) / 3
		check(n > 50 and n < 1700, "animal %d has %d triangles" % [model, n])
	var view := WildlifeView.new()
	view.setup(sim, null)
	root.add_child(view)
	var people := CitizensView.new()
	people.setup(sim, null, null)
	people.wildlife = view
	root.add_child(people)
	var stages: Dictionary[int, bool] = {}
	for i: int in 1440 * 2:
		sim.step()
		var h: Hunt = sim.hunting.hunts.get(b.id)
		if h == null or stages.has(h.stage):
			continue
		stages[h.stage] = true
		await wait_frames(2)
		for id: int in h.party:
			var place := people.position_of(sim.population.citizens[id], sim.tick)
			check(place.is_finite(), "a hunter is somewhere in stage %d" % h.stage)
	check(stages.size() >= 6, "the hunt was seen")
	view.queue_free()
	people.queue_free()
	await wait_frames(2)
