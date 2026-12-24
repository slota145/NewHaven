extends "res://tests/test_base.gd"
## What porters do in the sheds of a storehouse: each something else, only with what there is; and its cat.


func run() -> void:
	var b := Building.new()
	b.id = 5
	var some: Dictionary[StringName, int] = {&"planks": 34, &"stone": 20, &"leather": 8, &"wood": 60}
	_jobs(b, some)
	_moves()
	_cat(b, some)
	_in_turn()


func _jobs(b: Building, some: Dictionary[StringName, int]) -> void:
	var none: Dictionary[StringName, int] = {}
	var seen: Dictionary[StoreWork.Job, int] = {}
	var twice := false
	var idle := true
	var places := true
	for tick: int in 4000:
		var now: Array[StoreWork.Job] = []
		for turn: int in 4:
			var what := StoreWork.job(b, turn, tick, some)
			idle = idle and StoreWork.job(b, turn, tick, none) == StoreWork.Job.INSIDE
			if what == StoreWork.Job.INSIDE:
				continue
			twice = twice or what in now
			now.append(what)
			seen[what] = seen.get(what, 0) + 1
			var p := StoreWork.place(what, tick, some)
			places = places and absf(p.x) > StoreWings.X0 + 0.3 and absf(p.x) < StoreWings.X1 - 0.8 and p.y > 0.3 and p.y < StoreWings.Z1 - 0.3
			if what == StoreWork.Job.PET:
				places = places and StoreWork.cat(b, tick, 0.0, true, some)[1].origin.distance_to(StoreWork.cat_bed(some)) < 0.01
	check(seen.size() == 4 and not twice, "four kinds of work, never two porters at the same %s" % str(seen))
	check(idle, "nothing is moved where nothing lies")
	check(places, "they stand in the sheds, and nobody strokes a cat that is not there")


func _moves() -> void:
	var ok := true
	for n: int in range(1, 90):
		var stock: Dictionary[StringName, int] = {&"planks": n}
		var m := StoreWork.move(StoreWork.Job.PLANKS, stock)
		var goods := StoreWings.goods(stock)
		if m == null:
			ok = ok and goods.size() < 2
			continue
		var found := 0
		for thing: Array in goods:
			var at := (thing[1] as Transform3D).origin
			found += 1 if at.is_equal_approx(m.from.origin) else 0
			ok = ok and not at.is_equal_approx(m.to.origin)
			# nothing lies on what is taken
			ok = ok and not (absf(at.z - m.from.origin.z) < 0.1 and at.y > m.from.origin.y + 0.1)
		ok = ok and found == 1
	check(ok, "the top planks are taken, and put where there is room")
	var a := StoreWork.round_at(0.0)
	var z := StoreWork.round_at(0.9999)
	check(a.length() < 0.01 and z.length() < 0.01 and StoreWork.round_at(0.4).x == 1.0, "over and back again, so nothing gets lost")


func _cat(b: Building, some: Dictionary[StringName, int]) -> void:
	var ok := true
	var on_planks := 0
	var before := Vector3.ZERO
	for i: int in 8000:
		var cat := StoreWork.cat(b, i * 0.25, i * 0.07, false, some)
		var at := (cat[1] as Transform3D).origin
		ok = ok and at.x > -StoreWings.X1 and at.x < -StoreWings.X0 and at.z < 7.45 and at.y >= 0.26 and CitizenMeshes.load_of(cat[0]) != null
		ok = ok and (i == 0 or at.distance_to(before) < 0.5)
		before = at
		on_planks += 1 if at.is_equal_approx(StoreWork.cat_bed(some)) else 0
	check(ok, "the cat walks from place to place and stays by its shed")
	check(on_planks > 3000, "most of all it likes its planks (%d)" % on_planks)
	var none: Dictionary[StringName, int] = {}
	check(absf(StoreWork.cat_bed(none).y - StoreWings.FLOOR) < 0.05, "without planks it lies on the floor")


func _in_turn() -> void:
	check(SoundBook.IN_TURN.has(&"purr") and (SoundBook.SOUNDS[&"purr"][0] as Array).size() == 2, "a cat has two voices, one after the other")
