extends "res://tests/test_base.gd"
## The work at the sawmill: the crank, the boards on their way to the stack, and the logs and boards that are really there.


func run() -> void:
	_way()
	_boards()
	_logs()
	_counts()


func _way() -> void:
	var def: BuildingDef = defs.building(&"sawmill")
	var body := Rect2(-4, -5, 8, 10)
	for annex: bool in [false, true]:
		var ok := true
		var smooth := true
		var last := SawWork.place(0.0, annex)
		for i: int in 1001:
			var at := SawWork.place(minf(i / 1000.0, 0.9999), annex)
			ok = ok and (body.has_point(Vector2(at.x, at.y)) or annex and SawmillModels.PLOT.has_point(Vector2(at.x, at.y)))
			smooth = smooth and Vector2(at.x, at.y).distance_to(Vector2(last.x, last.y)) < 0.05
			last = at
		check(ok, "the third sawyer stays on the ground of the building (annex: %s)" % annex)
		check(smooth, "and walks without jumps")
		var first := SawWork.place(0.0, annex)
		check(Vector2(first.x, first.y).distance_to(Vector2(last.x, last.y)) < 0.05, "and is back at the crank for the next log")
	check(def.work_spots.size() > SawWork.STATION, "there is a third station")


func _boards() -> void:
	var b := Building.new()
	b.output = {&"planks": 6}
	for annex: bool in [false, true]:
		var before := SawWork.carried(b, SawWork.PUT, annex)
		check(SawWork.held(SawWork.TAKEN).x == 1.0 and SawWork.held(SawWork.ARRIVED).x == 1.0, "in the hands all the way")
		check(SawWork.held(SawWork.PUT).x == 0.0, "then laid down")
		b.output[&"planks"] = 8
		var lying: Array[Vector3] = []
		for thing: Array in SawWork.stock(b, annex):
			if thing[0] == &"mill_board":
				lying.append((thing[1] as Transform3D).origin)
		check(lying.has(before[0].origin) and lying.has(before[1].origin), "the boards lie where they were put when they are counted")
		b.output[&"planks"] = 6


func _logs() -> void:
	var b := Building.new()
	for wood: int in [0, 1, 7, 24, 60]:
		b.input = {&"wood": wood}
		var logs := 0
		for thing: Array in SawWork.stock(b, true):
			logs += int(thing[0] == &"mill_log")
		check(logs == mini(ceili(wood / float(SawWork.WOOD_EACH)), SawWork.LOGS_MOST), "%d wood: %d logs wait" % [wood, logs])


func _counts() -> void:
	var there := SawWork.things(0.3, true, true, true, 1.0).map(func(t: Array) -> StringName: return t[0])
	check(there.has(&"mill_sawn"), "somebody at the crank: the log goes through the blades")
	var alone := SawWork.things(0.3, true, true, false, 1.0).map(func(t: Array) -> StringName: return t[0])
	check(not alone.has(&"mill_sawn"), "nobody at the crank: it does not saw by itself")
	var a := SawWork.things(0.3, true, true, false, 1.0)
	var c := SawWork.things(0.3, true, true, false, 1.4)
	check((a[0][1] as Transform3D).is_equal_approx(c[0][1] as Transform3D), "and the crank stands still")
	var idle := SawWork.things(0.0, false, false, false, 1.0).map(func(t: Array) -> StringName: return t[0])
	check(not idle.has(&"mill_log"), "no wood: nothing on the trestles")
