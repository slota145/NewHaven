extends "res://tests/test_fish_market.gd"
## The harbour master's office: every ship is on the board with the right time, the next merchant is known some days before
## and really comes, big ships are welcomed at the gangway, and nothing is lost for whoever has no office.


func run() -> void:
	_office_rules()
	var sim := _sim()
	_pier(sim)
	_without(sim)
	var b := _office(sim)
	if b == null:
		return
	_board(sim)
	_foreknowledge(sim)
	_welcome(sim)
	_older_game(sim)
	_away_from_work(sim, b)
	_office_looks(sim, b)


func _office(sim: Simulation) -> Building:
	sim.setup.free_building = true
	var home := sim.routine.home_cell(sim.population.citizens.values()[0])
	var size := sim.region.size
	var foot := Vector2i(roundi(size * 0.5), size - 40)
	for cell: int in sim.roads.kinds:
		if sim.roads.kinds[cell] == RoadSystem.Kind.PIER_LOW:
			@warning_ignore("integer_division")
			foot = Vector2i(cell % size, cell / size)
			break
	return _near(sim, &"harbour_office", foot, home)


func _office_rules() -> void:
	var def: BuildingDef = defs.buildings[&"harbour_office"]
	check(def.office and def.on_quay and def.workers == 1, "it may stand on a quay, one harbour master")
	check(def.gaps.size() >= 2, "it is no plain rectangle")
	check(def.recipe_inputs.is_empty(), "it costs nothing to keep")


## The merchants come as before.
func _without(sim: Simulation) -> void:
	var guests := sim.fleet.guests
	check(_until(sim, func() -> bool: return guests.merchant != &"", 8), "without an office a merchant comes as ever")
	check(guests.expected == &"" and sim.office.waiting.is_empty(), "nobody knew it and nobody waits")
	check(sim.office.lines().any(func(l: HarbourOffice.Line) -> bool: return l.what == HarbourOffice.What.GUEST and l.boat_id == guests.boat_id), "they are on the board all the same")
	guests.answer(SeaGuests.What.FAREWELL)
	check(_until(sim, func() -> bool: return guests.boat() == null, 5), "and leaves again")


func _board(sim: Simulation) -> void:
	var fine := true
	var all := true
	var seen := {}
	for i: int in 3 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		if i % 17:
			continue
		var lines := sim.office.lines()
		var ids := {}
		for l: HarbourOffice.Line in lines:
			seen[l.where] = true
			fine = fine and (l.tick == -1 or l.tick >= sim.tick - 1 or l.where == HarbourOffice.Where.HERE)
			if l.boat_id:
				ids[l.boat_id] = true
		all = all and ids.size() == sim.fleet.boats.size()
		for k: int in lines.size() - 1:
			fine = fine and lines[k].where <= lines[k + 1].where
	check(all, "every ship has its line")
	check(fine, "in order, and no time that is over")
	check(seen.has(HarbourOffice.Where.COMING), "one sees who comes")


func _foreknowledge(sim: Simulation) -> void:
	var guests := sim.fleet.guests
	# after a visit the next one is some days away
	_until(sim, func() -> bool: return guests.visits >= 2, 9)
	check(_until(sim, func() -> bool: return guests.expected != &"", 9), "the next merchant is known")
	var who := guests.expected
	var ahead := guests.next_tick - sim.tick
	check(ahead <= HarbourOffice.KNOWN and ahead > GameCalendar.MINUTES_PER_DAY, "days before (%d h)" % (ahead / 60.0))
	var copy := _new()
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(copy.fleet.guests.expected == who and JSON.stringify(copy.office.to_dict()) == JSON.stringify(sim.office.to_dict()), "that is saved")
	check(_until(sim, func() -> bool: return guests.merchant != &"", 9), "somebody comes")
	check(guests.merchant == who, "and it is the one on the board")
	check(guests.expected == &"", "the next one is open again")
	check(sim.chronicle.entries.any(func(e: Dictionary) -> bool: return String(e["k"]) == "guest_expected"), "the news is in the chronicle")


func _welcome(sim: Simulation) -> void:
	var office := sim.office
	var before := office.welcomed
	var there := false
	var far := false
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		for c: Citizen in sim.population.citizens.values():
			if office.welcomes(c) >= 0:
				there = true
				far = far or c.cell == sim.routine.door_cell(office.houses()[0])
		if office.welcomed > before:
			break
	check(there and not far and office.welcomed == before + 1, "the harbour master walks out to the ship (%d)" % office.welcomed)
	check(_until(sim, func() -> bool: return office.writes_until > sim.tick, 1), "and writes it onto the board")
	check(_until(sim, func() -> bool: return office.waiting.is_empty(), 2), "nobody waits for ever")


func _older_game(sim: Simulation) -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	d.erase("office")
	(d["fleet"]["guests"] as Dictionary).erase("expected")
	var copy := _new()
	copy.from_dict(d)
	for i: int in 400:
		copy.step()
	check(copy.office.lines().size() >= copy.fleet.boats.size(), "an older game goes on")


func _away_from_work(sim: Simulation, b: Building) -> void:
	b.paused = true
	var guests := sim.fleet.guests
	guests.expected = &""
	check(not sim.office.attended(), "nobody is there")
	_until(sim, func() -> bool: return guests.merchant != &"" and guests.expected == &"", 14)
	check(guests.merchant != &"", "merchants come all the same")
	b.paused = false


func _office_looks(sim: Simulation, b: Building) -> void:
	var near := HarbourOfficeModels.finished(b, true)
	var far := HarbourOfficeModels.finished(b, false)
	@warning_ignore("integer_division")
	var most := near.surface_get_array_index_len(0) / 3
	@warning_ignore("integer_division")
	var few := far.surface_get_array_index_len(0) / 3
	check(most < 9000 and few * 3 < most, "simple from far away (%d, %d triangles)" % [most, few])
	var box := near.get_aabb()
	check(box.position.x > -5.55 and box.end.x < 5.55 and box.position.z > -5.05 and box.end.z < 5.05, "on its plot %s" % box)
	# every way there is: on the gallery outside of the lookout, and never through a wall
	var clear := true
	var arrives := true
	for from: OfficeView.Does in [OfficeView.Does.WATCH, OfficeView.Does.WRITE, OfficeView.Does.HOIST]:
		for to: OfficeView.Does in [OfficeView.Does.WATCH, OfficeView.Does.WRITE, OfficeView.Does.HOIST]:
			for angle: float in [-2.5, 0.0, 1.6, 3.0]:
				var at := OfficeView._place_of(from, angle)
				var goal := OfficeView._place_of(to, angle + 1.0)
				var way := OfficeView.path(at, from, angle, to, angle + 1.0)
				arrives = arrives and (from == to and to != OfficeView.Does.WATCH or not way.is_empty() and way[-1].distance_to(goal) < 0.05)
				for next: Vector3 in way:
					for i: int in 20:
						clear = clear and _free(at.lerp(next, i / 20.0))
					at = next
	check(arrives, "every way leads to its place")
	check(clear, "and not through walls")
	# the harbour master at work
	while not sim.tavern.attended(b):
		sim.step()
	var view := OfficeView.new()
	view.setup(sim, null, StandardMaterial3D.new())
	root.add_child(view)
	view.set_process(false)
	view.update(0.05)
	var o: OfficeView.Office = view._offices[b.id]
	o.said = ""
	o.flies = &"guest_north" if view._guest_flag() == &"" else &""
	o.last_board = -100.0
	var does := {}
	for i: int in 4000:
		view.update(0.05)
		does[floori(float(view.look(b)[1]) / 2.0) * 2] = true
	check(o.said == view._news() and o.flies == view._guest_flag(), "the board and the flag are up to date")
	check(does.has(int(OfficeView.SPYGLASS)) and does.has(int(OfficeView.WRITE)) and does.has(int(OfficeView.HOIST)), "watches, writes and hoists %s" % [does.keys()])
	b.paused = true
	view.update(0.05)
	check(not o.there and not o.glass.visible, "nobody is there on a day off")
	b.paused = false
	view.free()
	HarbourOfficeModels._kept.clear()


## Not in a wall of the tower (its door at the front is open), of the lookout, or in the wing.
func _free(p: Vector3) -> bool:
	var x := p.x - HarbourOfficeModels.TOWER.x
	var z := p.z - HarbourOfficeModels.TOWER.z
	var r := Vector2(x, z).length()
	if p.y > HarbourOfficeModels.GALLERY - 0.1:
		var door := absf(angle_difference(atan2(z, x), HarbourOfficeModels.GALLERY_DOOR * PI / 4.0)) < 0.35
		return r < HarbourOfficeModels.REACH - 0.2 and (r < 1.0 or r > HarbourOfficeModels.LOOKOUT + 0.2 or door)
	if p.y > HarbourOfficeModels.FLOOR + 0.1:
		return r < 1.3  # on the stairs
	var wing := HarbourOfficeModels.WING.grow(0.15).has_point(Vector2(p.x, p.z)) and p.x > HarbourOfficeModels.TOWER.x + 1.7
	return not wing and (r < 1.3 or r > 2.0 or absf(x) < HarbourOfficeModels.DOOR_HALF and z > 0.0)
