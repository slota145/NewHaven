extends "res://tests/test_battery.gd"
## The gunners as one sees them: always on the floor of the battery, never inside of each other or of a gun, every pose known,
## the drill comes out in time, a new gun rolls up the ramp, and the shots are told to whoever makes the noise.


func run() -> void:
	var sim := _new()
	sim.stockpile.add_all({&"wood": 900, &"planks": 900, &"bread": 5000, &"stone": 600} as Dictionary[StringName, int])
	sim.weather.forced = 0.0
	var quay := _quay(sim)
	if quay.size.x == 0:
		return
	var b := _battery(sim, quay)
	if b == null:
		return
	b.wanted_workers = 3
	sim.workforce.mark_changed()
	b.input[&"cannon"] = 2
	b.input[&"powder"] = 4
	for i: int in 3000:
		sim.step()
		if sim.battery.present(b).size() == 3 and sim.calendar.minute_of_day(sim.tick) < 12 * 60:
			break
	check(sim.battery.present(b).size() == 3, "a full crew")
	var view := BatteryView.new()
	view.setup(sim, null, null)
	view.update(0.0)
	b.input[&"cannon"] = 3
	_days(sim, b, view)
	_drill(sim, b, view)
	view.free()


func _spots(b: Building, sim: Simulation, view: BatteryView) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for c: Citizen in sim.battery.present(b):
		out.append(view.look(b, c)[0])
	return out


func _days(sim: Simulation, b: Building, view: BatteryView) -> void:
	var seen: Dictionary[int, bool] = {}
	var nearest := INF
	var close := 0
	var off := 0
	var wrong := 0
	var rolled := false
	for i: int in 6000:
		view.update(0.1)
		var f: BatteryView.Fort = view._forts[b.id]
		rolled = rolled or f.rolls > 1.0
		var at := _spots(b, sim, view)
		for c: Citizen in sim.battery.present(b):
			var g: BatteryView.Gunner = f.crew[c.id]
			seen[g.does] = true
			if absf(g.at.x) > 6.5 or g.at.z > 4.0 or g.at.z < -4.8 or absf(g.at.y - BatteryModels.floor_at(Vector2(g.at.x, g.at.z))) > 0.4:
				off += 1
			if g.pose < 0.0 or g.pose >= BatteryView.LAST:
				wrong += 1
		for x: int in at.size():
			for y: int in x:
				var d := Vector2(at[x].x - at[y].x, at[x].z - at[y].z).length()
				var both := f.crew.values()
				if (both[x] as BatteryView.Gunner).way.is_empty() and (both[y] as BatteryView.Gunner).way.is_empty():
					nearest = minf(nearest, d)
				if d < 0.35:
					close += 1
	check(rolled and view._forts[b.id].guns == 3, "the new gun was pushed up the ramp")
	for does: BatteryView.Does in [BatteryView.Does.CLEAN, BatteryView.Does.PEEK, BatteryView.Does.RESCUE, BatteryView.Does.RUB, BatteryView.Does.HEAP, BatteryView.Does.LOOK, BatteryView.Does.SIT]:
		check(seen.has(does), "in ten minutes somebody does %s" % BatteryView.Does.keys()[does])
	check(off == 0, "always on the floor of the battery (%d)" % off)
	check(wrong == 0, "every pose is known")
	check(nearest > 0.6, "nobody works inside of somebody else: %.2f m" % nearest)
	check(close < 120, "and they hardly walk through each other (%d of 18000)" % close)


func _drill(sim: Simulation, b: Building, view: BatteryView) -> void:
	check(sim.battery.fire(b), "fire!")
	var s := sim.battery.salutes[b.id]
	var smoke := 0
	var nearest := INF
	var jump := 0.0
	var last: Array[Vector4] = []
	var in_gun := 0
	while sim.battery.since(b) >= 0:
		view.update(0.29)
		var t := sim.battery.since(b)
		var at := _spots(b, sim, view)
		if t >= Battery.THERE:
			for x: int in at.size():
				for y: int in x:
					nearest = minf(nearest, Vector2(at[x].x - at[y].x, at[x].z - at[y].z).length())
				if t > Battery.THERE + 1:
					jump = maxf(jump, Vector2(at[x].x - last[x].x, at[x].z - last[x].z).length())
			var f: BatteryView.Fort = view._forts[b.id]
			for i: int in 3:
				var middle := BatteryView.at_gun(i, 0.0, BatteryView.AHEAD + f.back[i])
				for p: Vector4 in at:
					# across the barrel, unless before or behind it
					var off := (Vector3(p.x, 0, p.z) - Vector3(middle.x, 0, middle.z)).rotated(Vector3.UP, -BatteryModels.AIM[i])
					in_gun += 1 if absf(off.x) < 0.45 and absf(off.z) < 0.9 else 0
		last = at
		for thing: Array in view.things(b):
			smoke = maxi(smoke, int(thing[0] == &"smoke_white"))
		sim.step()
	check(smoke == 1, "it smokes")
	check(nearest > 0.6, "each at their own gun: %.2f m apart" % nearest)
	check(jump < 1.3, "nobody jumps from place to place: %.2f m in a tick" % jump)
	check(in_gun == 0, "nobody stands in a gun (%d)" % in_gun)
	check(s.guns == 3, "three guns")
