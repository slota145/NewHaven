extends "res://tests/test_base.gd"
## What families have by their houses: it grows with time, stands on their ground, the washing line only takes free
## ground and gives way, the washing is hung out and taken in; the bench is sat on. And the grindstone of the sawmill.


func run() -> void:
	_grows()
	_places()
	_washing()
	_line()
	_rest()
	_saved()
	_stone()
	await _seen()


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.population.add_settlers(2, 2)
	sim.stockpile.add(&"bread", 300)
	return sim


func _build(sim: Simulation, def_id: StringName, rotation := 0, flip := false) -> Building:
	for z: int in range(50, 120, 3):
		for x: int in range(20, 100, 3):
			if sim.buildings.check(def_id, Vector2i(x, z), rotation, flip) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(def_id, Vector2i(x, z), rotation, flip)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _home(sim: Simulation, id: StringName = &"house_small", rotation := 0, flip := false) -> Building:
	var b := _build(sim, id, rotation, flip)
	_move_in(sim, b)
	return b


func _move_in(sim: Simulation, b: Building) -> void:
	for i: int in GameCalendar.MINUTES_PER_DAY:
		sim.step()
		if HomeLife.family(sim, b):
			return


func _names(sim: Simulation, b: Building) -> Array[StringName]:
	var out: Array[StringName] = []
	for thing: Array in HomeYard.things(sim, b, sim.building_defs[b.def_id], HomeLife.family(sim, b)):
		out.append(thing[0])
	return out


func _grows() -> void:
	var sim := _sim()
	var b := _build(sim, &"house_small")
	_move_in(sim, b)
	var h := HomeLife.family(sim, b)
	check(h != null and h.settled_tick > 0, "a family moves in")
	var first := _names(sim, b)
	check(first.has(&"pot_spring") and not first.has(&"rain_barrel"), "first a pot with flowers")
	check(not HomeLife.has_bench(sim, h), "no bench on the first day")
	h.settled_tick -= 4 * GameCalendar.MINUTES_PER_DAY
	check(_names(sim, b).size() > first.size() and _names(sim, b).has(&"rain_barrel"), "later more")
	check(HomeLife.has_bench(sim, h), "and a bench")


func _places() -> void:
	for id: StringName in [&"house_small", &"house_medium", &"house_large"]:
		var def: BuildingDef = defs.building(id)
		var plot := Rect2(-Vector2(def.plot()) * 0.5, Vector2(def.plot()))
		var walls := BuildingModels.covered(def)
		for look: int in HouseModels.LOOKS:
			var sim := _sim()
			var b := _home(sim, id)
			var h := HomeLife.family(sim, b)
			h.settled_tick = -9 * GameCalendar.MINUTES_PER_DAY
			var other := Building.new()
			other.def_id = id
			while HouseModels.look_of(other) != look:
				other.id += 1
			var ok := true
			var door := HomeYard.door(def)
			for thing: Array in HomeYard.things(sim, other, def, h):
				var at: Vector3 = (thing[1] as Transform3D).origin
				var p := Vector2(at.x, at.z)
				ok = ok and plot.has_point(p) and not walls.has_point(p)
				# nothing stands before the door
				ok = ok and (at.z < walls.end.y or absf(at.x - door.x) > 0.6)
			check(ok, "%s, look %d: all by the wall, the door is free" % [id, look])
			var seat := HomeYard.seat(def, other, 0).origin
			check(not walls.has_point(Vector2(seat.x, seat.z)), "one sits outside")


func _washing() -> void:
	var most := 0
	for id: int in [3, 8, 21]:
		var busy := 0
		var last := HomeYard.washing(id, 0.0, 5, 6.0)
		var jumps := false
		for i: int in 1440 * 4:
			var w := HomeYard.washing(id, i / 4.0, 5, 6.0)
			jumps = jumps or absi(w.hung - last.hung) > 1 or (w.on_way >= 0.0 and last.on_way >= 0.0 and absf(w.on_way - last.on_way) > 0.4)
			busy += int(w.busy)
			last = w
		check(not jumps, "piece by piece, step by step")
		check(busy > 0 and last.hung == 0, "taken in before the night")
		check(HomeYard.washing(id, 720.0, 5, 6.0).hung == 5, "at noon all of it hangs")
		most = maxi(most, busy)
	var days := 0
	for day: int in 24:
		days += int(HomeYard.wash_day(7, day, false))
	check(days == 12, "every other day")
	var sim := _sim()
	var b := _home(sim)
	var h := HomeLife.family(sim, b)
	var wide := 0.0
	var all := HomeYard.clothes(sim, h)
	for piece: Array in all:
		wide += piece[3] as float
	check(wide < HomeYard.LINE and all.size() >= 3, "%d pieces find room" % all.size())
	check(all.filter(func(p: Array) -> bool: return p[0] == &"sock").size() == 1, "one sock. The other is lost")


func _line() -> void:
	for rotation: int in 4:
		for flip: bool in [false, true]:
			var sim := _sim()
			var b := _home(sim, &"house_medium", rotation, flip)
			var def: BuildingDef = sim.building_defs[b.def_id]
			_level(sim, b)
			var none: Dictionary[int, bool] = {}
			var l := HomeYard.find_line(sim, b, def, none)
			check(l != null, "room for a line (turned %d, %s)" % [rotation, flip])
			if l == null:
				continue
			var r := Rect2(b.rect())
			var ok := l.cells.size() == 6 and not r.has_point(Vector2(l.from.x, l.from.z)) and not r.has_point(Vector2(l.to.x, l.to.z))
			var gap := 0.0
			var steps := ceili(l.length * 5.0)
			for i: int in steps + 1:
				var p := l.along(l.length * i / steps)
				ok = ok and not r.has_point(p)
			var out := BuildingModels.place(b) * BuildingModels.at(b, HomeYard.door(def))
			gap = Vector2(out.x, out.z).distance_to(l.way[0])
			check(ok, "outside the house, and the way there goes around it")
			check(gap < 0.8, "the way begins at the door (%.2f)" % gap)
			check(HomeYard.still_free(sim, b, l, none), "it stays")
			sim.buildings.occupancy[l.cells[2]] = 999
			check(not HomeYard.still_free(sim, b, l, none), "until something is built there")
			var again := HomeYard.find_line(sim, b, def, none)
			check(again == null or not again.cells.has(l.cells[2]), "then it moves")


## Even, empty ground around the house.
func _level(sim: Simulation, b: Building) -> void:
	var r := b.rect().grow(6)
	sim.region.remove_trees_in(r)
	var height := sim.region.heights[sim.region.index(b.origin.x, b.origin.y)]
	for z: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			sim.region.set_height(x, z, height)


func _rest() -> void:
	var sim := _sim()
	var b := _home(sim)
	var h := HomeLife.family(sim, b)
	h.settled_tick = -3 * GameCalendar.MINUTES_PER_DAY
	var sat := 0
	var most := 0
	for i: int in 3 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		var there := HomeLife.resting(sim, h)
		most = maxi(most, there.size())
		sat += int(not there.is_empty())
	check(sat > 0, "people without work sit on their bench (%d ticks)" % sat)
	check(most <= HomeLife.SEATS, "never more than there is room for")


func _saved() -> void:
	var h := Household.new()
	h.formed_tick = 5
	h.settled_tick = 77
	check(Household.from_dict(h.to_dict()).settled_tick == 77, "saved")
	var old := h.to_dict()
	old.erase("in")
	check(Household.from_dict(old).settled_tick == 5, "old saves: as if they had moved in at once")


func _stone() -> void:
	check(SawmillModels.PLOT.has_point(SawWork.AT_STONE), "the grindstone stands under the lean-to")
	check(SawWork.stone(false, 1.0).size() == 1, "nobody there: no sparks")
	check(SawWork.stone(true, 1.0).size() == 2 + SawWork.SPARKS, "sparks fly")
	check(SawWork.stone(true, SawWork.GROUND + 1.0).size() == 1, "and not while the blade is looked at")
	var ok := true
	for i: int in 90:
		for thing: Array in SawWork.stone(true, i * 0.1):
			ok = ok and (thing[1] as Transform3D).is_finite() and (thing[1] as Transform3D).origin.y > 0.0
	check(ok, "all of it in its place")


func _seen() -> void:
	var sim := _sim()
	var b := _home(sim)
	var h := HomeLife.family(sim, b)
	h.settled_tick = -3 * GameCalendar.MINUTES_PER_DAY
	var holder := Node3D.new()
	root.add_child(holder)
	var buildings := BuildingsView.new()
	holder.add_child(buildings)
	buildings.setup(sim, StandardMaterial3D.new())
	var view := CitizensView.new()
	holder.add_child(view)
	view.setup(sim, null, null)
	view.buildings = buildings
	buildings.homes.update()
	check(buildings.homes.lines.has(b.id), "a line by the house")
	while not HomeYard.wash_day(b.id, sim.calendar.day(sim.tick), false) or sim.calendar.minute_of_day(sim.tick) != HomeYard.HANG_FROM:
		sim.step()
	var washed := false
	var sat := false
	while sim.calendar.minute_of_day(sim.tick) < 21 * 60 + 35:
		sim.step()
		var minute := sim.calendar.minute_of_day(sim.tick)
		if minute > 6 * 60 + 30 and minute < 20 * 60:
			continue
		for id: int in h.members():
			var c: Citizen = sim.population.citizens[id]
			if c.outside():
				continue
			var how := view._indoors(c)
			washed = washed or how == CitizensView.Indoors.YARD
			sat = sat or how == CitizensView.Indoors.BENCH
		if minute % 15 == 0:
			await wait_frames(1)
	check(washed, "somebody hangs the washing out")
	check(sat, "and in the evening somebody sits before the house")
	holder.queue_free()
	await wait_frames(1)
