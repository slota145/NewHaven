extends "res://tests/test_big_shipyard.gd"
## The king's board: three things to do at sea, what comes of a victory and of a defeat, gold that really goes ashore, the
## board on the quay, and a ship with holes that its sailors mend plank by plank, with planks in the stores or without.


func run() -> void:
	_defs_fit()
	_battles()
	var sim := _sim()
	sim.commission_defs = defs.commissions
	sim.commissions = Commissions.new(sim)
	var yard := _yard(sim)
	sim.weather.forced = 0.0
	sim.harbour.next_tick = 1 << 40
	sim.fleet.order(yard.id, "Gruba Wanda", &"brig")
	_quay(sim, yard)
	sim.population.add_settlers(6, 0)
	yard.order.stage = yard.order.stages()
	yard.cycle_active = false
	yard.work = 0
	check(_until(sim, func() -> bool: return not sim.fleet.boats.is_empty() and sim.fleet.boats.values()[0].phase == Boat.Phase.MOORED, 3), "a brig at the quay")
	if sim.fleet.boats.is_empty():
		return
	var boat: Boat = sim.fleet.boats.values()[0]
	_board(sim, boat)
	_won(sim, boat)
	_mended(sim, boat)
	_makes_do(sim, boat)
	_called_away(sim, boat)
	_lost(sim, boat)


func _defs_fit() -> void:
	var levels: Array[int] = [0, 0, 0]
	for id: StringName in defs.commissions:
		var c: CommissionDef = defs.commissions[id]
		levels[c.level - 1] += 1
		check(c.thanks != "" and c.comfort != "" and c.title.length() < 26 and c.text.length() < 150, "%s: the king has something to say (%d)" % [id, c.text.length()])
		check(c.ships.size() == (2 if c.level == 3 else 1), "%s: ships" % id)
	check(levels.min() >= 2, "enough of every kind %s" % [levels])


## Two captains against each other: harder ones are harder.
func _battles() -> void:
	var left: Array[float] = []
	for id: StringName in [&"shirts", &"gingerbread", &"two_ravens"]:
		var wins := 0
		var health := 0.0
		for n: int in 6:
			var b := SeaBattle.meeting(n * 17 + 3, _warship(), Vector3(100, 100, 0.4), defs.commissions[id])
			var me := b.flagship()
			me.captain = Captain.new()
			me.captain.errs = 3.0
			me.captain.loads = SeaBattle.LOADS + 4
			while b.state == SeaBattle.State.FIGHT and b.steps < 20 * 900:
				b.step()
				b.events.clear()
			wins += 1 if b.state == SeaBattle.State.WON else 0
			health += me.health() / 6.0
			check(b.state != SeaBattle.State.FIGHT, "%s comes to an end (%d s)" % [id, roundi(b.steps * SeaBattle.STEP_SECONDS)])
		left.append(health)
		print("%s: %d of 6 won, %.2f of its strength left" % [id, wins, health])
	check(left[0] > left[1] and left[1] > left[2], "an easy one is easier %s" % [left])
	var worn := _warship()
	worn.mast_down = true
	worn.holes[1] = [Vector3(0, 2, 0.6), Vector3(2, 2, 0.6)] as Array[Vector3]
	var s := BattleShip.new(1, worn)
	check(s.health() < 0.9 and s.health() > 0.8 and s.holes[1].size() == 2 and s.mast_down, "holes stay open until they are mended (%.2f)" % s.health())


func _warship() -> Boat:
	var b := Boat.new()
	b.kind = &"brig"
	b.name = "Gruba Wanda"
	b.guns = WarHull.of(&"brig").guns * 2
	return b


func _hours(sim: Simulation, n: float) -> void:
	for i: int in roundi(n * 60):
		sim.step()


func _board(sim: Simulation, boat: Boat) -> void:
	var c := sim.commissions
	check(c.list.size() == 3 and range(3).all(func(i: int) -> bool: return c.def(c.list[i]).level == i + 1), "three wishes, an easy one first %s" % [c.list])
	_hours(sim, 1)
	check(not c.open() and c.board_cell() < 0, "no board without a warship")
	boat.guns = sim.gunnery.guns_of(boat)
	boat.powder = 3
	_hours(sim, 1)
	check(c.open() and c.board_cell() >= 0, "a board on the quay as soon as there is one")
	if c.board_cell() >= 0:
		check(c.cells().size() == 3 and c.cells().all(func(cell: int) -> bool: return sim.harbour.layout.blocked.has(cell) and sim.roads.has_deck(cell)), "people walk around it")
		check(c.cells().all(func(cell: int) -> bool: return cell not in sim.letters.blocked()), "not on top of the desk")


## At the helm out in the bay, home from a battle.
func _back(sim: Simulation, boat: Boat, ended: SeaBattle.State, id: StringName, holes: int) -> void:
	var was := boat.pose(sim.tick)
	boat.track.clear()
	boat.add_key(sim.tick, Vector2(was.x, was.y), rad_to_deg(was.z))
	boat.phase = Boat.Phase.HELM
	sim.governor.helm.aboard = boat.id
	var list: Array[Vector3] = []
	for i: int in holes:
		list.append(Vector3(i * 1.2 - 4.0, 1.5 + (i % 2) * 0.6, 0.6))
	sim.submit(GovernorBattlesCommand.new(ended, id, [list, [Vector3(1, 1.4, 0.55)] as Array[Vector3], 2, holes > 4]))
	sim.apply_commands()


func _dock(sim: Simulation, boat: Boat) -> void:
	sim.submit(GovernorDocksCommand.new())
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.MOORED, 1), "back at its pier")


func _won(sim: Simulation, boat: Boat) -> void:
	var c := sim.commissions
	var id := c.list[1]
	var powder := boat.powder
	_back(sim, boat, SeaBattle.State.FIGHT, id, 0)
	check(c.list[1] == id and boat.powder == powder - 1 and c.wins == [0, 0, 0], "whoever turns round finds it there again")
	var gold := sim.stockpile.amount(&"gold") + int(sim.letters.quay.get(&"gold", 0))
	_back(sim, boat, SeaBattle.State.WON, id, 6)
	check(c.wins == [0, 1, 0] and c.list[1] != id and c.def(c.list[1]).level == 2, "done: another one of its kind")
	check(sim.governor.helm.hold.get(&"gold", 0) == c.def(id).gold and sim.stockpile.amount(&"gold") + int(sim.letters.quay.get(&"gold", 0)) == gold, "the gold is in the hold")
	var copy := Simulation.new(defs.balance, sim.setup, defs.buildings, defs.terrains, defs.names, {}, {}, defs.ships, {}, defs.commissions)
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(copy.governor.helm.hold.get(&"gold", 0) == c.def(id).gold and copy.commissions.wins == c.wins and copy.commissions.list == c.list, "saved")
	var twin: Boat = copy.fleet.boats[boat.id]
	check(twin.holes == boat.holes and twin.torn == 2 and twin.mast_down, "with its holes")
	_dock(sim, boat)
	_hours(sim, 0.5)
	check(sim.governor.helm.hold.is_empty() and sim.stockpile.amount(&"gold") + int(sim.letters.quay.get(&"gold", 0)) == gold + c.def(id).gold, "ashore")


func _mended(sim: Simulation, boat: Boat) -> void:
	var job := sim.mending
	sim.stockpile.add(&"planks", 40)
	var planks := sim.stockpile.amount(&"planks")
	check(HullMending.holes(boat) == 7 and boat.mast_down, "seven holes and a mast")
	check(_until(sim, func() -> bool: return job.ship == boat.id and job.hands.any(func(h: HullTarring.Hand) -> bool: return h.phase == HullTarring.Phase.BRING), 2), "sailors fetch planks")
	check(not job.makes_do and job.needs(boat) == 3, "three of them (%d)" % job.needs(boat))
	check(_until(sim, func() -> bool: return job.since > 0, 1), "and begin")
	var most := 0
	var before := HullMending.holes(boat)
	while job.since:
		sim.step()
		most = maxi(most, before - HullMending.holes(boat))
		before = HullMending.holes(boat)
	check(most == 1 and not HullMending.hurt(boat), "one hole after another (%d)" % most)
	check(sim.stockpile.amount(&"planks") == planks - 3 and boat.boards == 0, "%d planks" % (planks - sim.stockpile.amount(&"planks")))
	check((boat.patches[0] as Array).size() == 6 and boat.patched_until > sim.tick, "new planks can be seen")


func _makes_do(sim: Simulation, boat: Boat) -> void:
	sim.stockpile.take_all({&"planks": sim.stockpile.amount(&"planks")} as Dictionary[StringName, int])
	boat.holes[0] = [Vector3(0, 1.5, 0.6), Vector3(3, 1.5, 0.6)] as Array[Vector3]
	check(_until(sim, func() -> bool: return not HullMending.hurt(boat), 2), "mended without planks in the stores, too")


## Nobody waits for the hammers.
func _called_away(sim: Simulation, boat: Boat) -> void:
	for i: int in 9:
		(boat.holes[1] as Array).append(Vector3(i - 4.0, 1.5, 0.6))
	check(_until(sim, func() -> bool: return sim.mending.since > 0 and HullMending.holes(boat) == 5, 2), "half of them")
	check(not sim.mending.recall(boat.id) and sim.mending.ship == 0, "the ship may leave at once")
	check(HullMending.holes(boat) == 5, "what was done stays done")
	check(_until(sim, func() -> bool: return not HullMending.hurt(boat), 2), "the rest another time")


func _lost(sim: Simulation, boat: Boat) -> void:
	var c := sim.commissions
	var id := c.list[2]
	var gold := sim.stockpile.amount(&"gold")
	_back(sim, boat, SeaBattle.State.LOST, id, 3)
	check(sim.governor.helm.hold.is_empty() and c.wins == [0, 1, 0] and c.list[2] != id and sim.fleet.boats.has(boat.id), "lost: no gold, but nothing else is gone either")
	_dock(sim, boat)
	check(sim.stockpile.amount(&"gold") >= gold, "and nobody pays")
