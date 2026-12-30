extends "res://tests/test_base.gd"
## Ships: where they can moor, the first one coming when the harbour is ready, its way in and out, settlers
## going ashore, bartering, nothing built in its way, saving in every phase, and what the view shows. Also the
## life of the harbour: lanterns, things on the decks, boats, gulls, and people who come to look.

const DAY := GameCalendar.MINUTES_PER_DAY
const PIER_LOW := RoadSystem.Kind.PIER_LOW
const PIER_HIGH := RoadSystem.Kind.PIER_HIGH
const QUAY_HIGH := RoadSystem.Kind.QUAY_HIGH
const NONE := RoadSystem.Kind.NONE


func run() -> void:
	_berths()
	_visit()
	_settlers()
	_barter()
	_save()
	_layout()
	_onlookers()
	await _view()


func _sim(world_seed := 1234, size := 128) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = world_seed
	setup.region_size = size
	setup.starting_families = 3
	setup.starting_children = 0
	setup.starting_goods[&"bread"] = 3000
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


## The last dry cell before the water in the middle of the bay.
func _shore(sim: Simulation) -> Vector2i:
	var shape := RegionShape.of(sim.region)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not sim.region.is_water(x, z + 1):
		z += 1
	return Vector2i(x, z)


func _quay(sim: Simulation) -> void:
	var at := _shore(sim)
	sim.roads.build(at + Vector2i(-7, -1), at + Vector2i(7, 15), QUAY_HIGH)


## Steps until the ship is in the phase (-1 = gone); false when it takes too long.
func _until(sim: Simulation, phase: int, days := 4) -> bool:
	for i: int in days * DAY:
		sim.step()
		var now := sim.harbour.ship.phase as int if sim.harbour.ship else -1
		if now == phase:
			return true
	return false


func _berths() -> void:
	var quays := 0
	var piers := 0
	var slowest := 0
	for size: int in [128, 192, 256]:
		for s: int in [1234, 37, 74, 111]:
			var sim := _sim(s, size)
			var at := _shore(sim)
			check(sim.harbour.berth() == null or s != 37, "no berth without a harbour")
			_quay(sim)
			var t := Time.get_ticks_msec()
			quays += 1 if sim.harbour.berth() else 0
			slowest = maxi(slowest, Time.get_ticks_msec() - t)
			sim.roads.build(at + Vector2i(-7, -1), at + Vector2i(7, 15), NONE)
			sim.roads.build(at, at + Vector2i(0, 60), PIER_HIGH)
			piers += 1 if sim.harbour.berth() else 0
	check(quays == 12, "a ship can moor at a quay in every bay (%d/12)" % quays)
	check(piers == 12, "and at a long high pier (%d/12)" % piers)
	check(slowest < 200, "found in %d ms at most" % slowest)
	var sim := _sim()
	var at := _shore(sim)
	sim.roads.build(at, at + Vector2i(0, 25), PIER_LOW)
	check(sim.harbour.berth() == null, "a low pier is too low for a brig")


func _visit() -> void:
	var sim := _sim()
	_quay(sim)
	check(_until(sim, Ship.Phase.ARRIVING, 3), "the first ship comes soon after the harbour is ready")
	var h := sim.harbour
	var b := h.ship.berth
	var start := h.ship.pose(sim.tick)
	check(start.y > sim.region.size + 100, "from the horizon (%.0f m beyond the edge)" % (start.y - sim.region.size))
	check(sim.roads.plan(b.foot + b.out * 3, b.foot + b.out * 12, PIER_HIGH).problem != RoadSystem.Problem.NONE, "nothing can be built in its way")
	check(not sim.roads.build(b.foot, b.foot + Vector2i(2, 0), NONE), "nor its quay removed")
	var grounded := 0
	var jump := 0.0
	var before := start
	var from := sim.tick
	while h.ship.phase == Ship.Phase.ARRIVING:
		sim.step()
		var p := h.ship.pose(sim.tick)
		jump = maxf(jump, Vector2(p.x, p.y).distance_to(Vector2(before.x, before.y)))
		before = p
		grounded += _touching(sim, p)
	check(grounded == 0, "it never touches the ground or a deck (%d)" % grounded)
	check(jump < 2.0, "it moves smoothly (%.2f m a tick)" % jump)
	check(sim.tick - from < 5 * 60, "and takes %d min" % (sim.tick - from))
	check(Vector2(before.x, before.y).distance_to(b.place) < 0.05 and absf(sin(before.z - deg_to_rad(b.yaw))) < 0.01, "it lies at the wall")
	check(_until(sim, Ship.Phase.LEAVING, 3), "it leaves the next day")
	var left := sim.tick
	grounded = 0
	while h.ship:
		grounded += _touching(sim, h.ship.pose(sim.tick))
		sim.step()
	check(grounded == 0, "without touching anything")
	check(h.reserved.is_empty(), "its water is free again")
	check(_until(sim, Ship.Phase.ARRIVING, 10), "another ship comes")
	check(sim.tick - left >= (sim.balance.ship_gap_days - 1) * DAY, "after %.1f days" % ((sim.tick - left) / float(DAY)))


func _touching(sim: Simulation, p: Vector3) -> int:
	var n := 0
	var ahead := Vector2(sin(p.z), cos(p.z))
	for k: int in range(-9, 10, 3):
		for side: float in [-2.8, 0.0, 2.8]:
			var at := Vector2(p.x, p.y) + ahead * k + Vector2(ahead.y, -ahead.x) * side
			n += 0 if sim.harbour._free(Vector2i(at.floor())) else 1
	return n


func _settlers() -> void:
	var sim := _sim()
	_quay(sim)
	var people := sim.population.count()
	_until(sim, Ship.Phase.MOORED)
	for i: int in HarbourSystem.PLANK_TICKS + 2:
		sim.step()
	var foot := sim.region.index(sim.harbour.ship.berth.foot.x, sim.harbour.ship.berth.foot.y)
	var new: Array[Citizen] = []
	for c: Citizen in sim.population.citizens.values():
		if c.bundle:
			new.append(c)
	check(new.size() >= 4 and sim.population.count() == people + new.size(), "settlers come ashore (%d)" % new.size())
	check(new[0].cell == foot and new[-1].act == Citizen.Act.ABOARD, "one by one, over the gangplank")
	var wet := false
	for i: int in 400:
		sim.step()
		for c: Citizen in new:
			if c.walk:
				for cell: int in c.walk.cells:
					wet = wet or sim.paths.is_water(cell)
	var home := 0
	for c: Citizen in new:
		home += 0 if c.bundle else 1
	check(home == new.size() and not wet, "and bring their bundles to the camp on dry feet (%d)" % home)
	check(sim.stockpile.amount(&"stone") == HarbourSystem.GIFT[&"stone"], "the first ship brings a gift of stone")
	var other := _sim()
	_quay(other)
	other.submit(WelcomeCommand.new(false))
	_until(other, Ship.Phase.LEAVING, 5)
	check(other.population.count() == people, "nobody lands when settlers are not taken in")


func _barter() -> void:
	var sim := _sim()
	_quay(sim)
	_until(sim, Ship.Phase.MOORED)
	var h := sim.harbour
	check(h.ship.offers.size() == 4, "the merchant has offers")
	var fair := true
	for o: Dictionary in h.ship.offers:
		var values := sim.balance.trade_values
		fair = fair and o["give"] != o["get"] and o["n"] * values[o["give"]] >= o["m"] * values[o["get"]] and o["m"] > 0
	check(fair, "never two times the same good or at a loss: %s" % [h.ship.offers])
	for i: int in 200:
		sim.step()  # the gift is ashore
	var offer: Dictionary = h.ship.offers[0]
	sim.stockpile.amounts[offer["give"]] = 0
	check(not h.trade(0), "no goods, no deal")
	sim.stockpile.add(offer["give"], offer["n"])
	var had := sim.stockpile.amount(offer["get"])
	var left: int = offer["left"]
	sim.submit(TradeCommand.new(0))
	sim.step()
	check(sim.stockpile.amount(offer["give"]) == 0 and h.ship.offers[0]["left"] == left - 1, "the price is paid")
	check(sim.stockpile.amount(offer["get"]) == had, "the goods are carried ashore first")
	for i: int in HarbourSystem.PLANK_TICKS + HarbourSystem.LOT_TICKS + 2:
		sim.step()
	check(sim.stockpile.amount(offer["get"]) == had + offer["m"], "then they are in the stock")


func _save() -> void:
	var a := _sim()
	_quay(a)
	for phase: int in [Ship.Phase.ARRIVING, Ship.Phase.MOORED, Ship.Phase.LEAVING]:
		_until(a, phase)
		for i: int in 20:
			a.step()
		var b := _sim(77)
		b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
		check(b.harbour.reserved == a.harbour.reserved, "phase %d: loaded with its place" % phase)
		var c := _sim(77)
		c.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
		for i: int in 500:
			b.step()
			c.step()
		var same := JSON.stringify(b.to_dict()) == JSON.stringify(c.to_dict())
		for i: int in 500:
			a.step()
		check(same and JSON.parse_string(JSON.stringify(a.to_dict())) == JSON.parse_string(JSON.stringify(b.to_dict())), "and goes on the same")
	var state: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	state.erase("harbour")
	var old := _sim()
	old.from_dict(state)
	check(old.harbour.visits == 0 and _until(old, Ship.Phase.ARRIVING), "a game saved before the ships gets its first one")



func _layout() -> void:
	var sim := _sim()
	check(sim.harbour.layout.lanterns.is_empty() and sim.harbour.layout.views.is_empty(), "nothing stands around without a harbour")
	var at := _shore(sim)
	_quay(sim)
	sim.roads.build(at + Vector2i(13, -3), at + Vector2i(13, 10), PIER_LOW)
	var l := sim.harbour.layout
	check(l.lanterns.size() >= 4 and l.props.size() >= 2 and l.small.size() >= 2, "lanterns, large and small things: %d, %d, %d" % [l.lanterns.size(), l.props.size(), l.small.size()])
	var b := sim.harbour.berth()
	var foot := sim.region.index(b.foot.x, b.foot.y)
	var in_way := 0
	for cell: int in sim.harbour._cells_for(b):
		in_way += 1 if l.blocked.has(cell) else 0
	check(in_way == 0 and not l.blocked.has(foot), "the berth stays free")
	var door := sim.routine.camp()
	var through := 0
	var walkable := 0
	for cell: int in l.views:
		var way := sim.paths.route(door, cell)
		walkable += 0 if way.is_empty() else 1
		for step_cell: int in way:
			through += 1 if l.blocked.has(step_cell) else 0
	check(walkable == l.views.size() and through == 0, "people go around the things (%d ways)" % walkable)
	var copy := _sim(77)
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	var k := copy.harbour.layout
	check(k.lanterns == l.lanterns and k.props == l.props and k.small == l.small and k.boats == l.boats and k.views == l.views, "the same after loading")
	sim.roads.build(at + Vector2i(-7, -1), at + Vector2i(7, 15), NONE)
	var left := 0
	for cell: int in sim.harbour.layout.blocked:
		left += 0 if sim.roads.has_deck(cell) else 1
	check(left == 0, "nothing is left where a quay was removed")


func _onlookers() -> void:
	var sim := _sim()
	_quay(sim)
	sim.population.land_settlers(6, 10, sim.routine.camp(), sim.tick, 0)
	_until(sim, Ship.Phase.MOORED)
	var most := 0
	var wet := false
	for i: int in 60:
		sim.step()
		var now := 0
		for c: Citizen in sim.population.citizens.values():
			if c.act == Citizen.Act.WATCH:
				now += 1
				wet = wet or (c.walk == null and sim.paths.is_water(c.cell))
		most = maxi(most, now)
	check(most >= 5 and not wet, "a crowd comes to see the ship (%d of %d)" % [most, sim.population.count()])
	while sim.calendar.minute_of_day(sim.tick) != 22 * 60:
		sim.step()
	var out := 0
	for c: Citizen in sim.population.citizens.values():
		out += 1 if c.act == Citizen.Act.WATCH else 0
	check(out == 0, "and is home at night")


func _view() -> void:
	SaveFiles.folder = "user://test_ship_saves"
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.free_building = true
	(load("res://src/game/game_launch.gd") as GDScript).set("setup", setup)
	change_scene_to_file("res://scenes/game.tscn")
	await wait_frames(5)
	var game: Node = current_scene
	game.runner.clock.set_paused(true)
	var sim: Simulation = game.runner.simulation
	var view: ShipView = game.ship_view
	check(not view.visible, "nothing to see before there is a harbour")
	_quay(sim)
	await wait_frames(3)
	var life: PortLifeView = game.port_life
	check(life.gulls.size() >= 3 and life._lamps.size() == sim.harbour.layout.lanterns.size(), "gulls come, lanterns stand")
	# the lowest the floor of a rocking boat gets, against the water around it
	var lowest := INF
	for i: int in 400:
		var way := PortLifeView.boat_rocking(i * 0.1, 0.0)
		for corner: Vector3 in [Vector3(-0.6, 0, -1.8), Vector3(0.6, 0, -1.8), Vector3(-0.3, 0, 1.6), Vector3(0.3, 0, 1.6)]:
			lowest = minf(lowest, (way * (corner + Vector3(0, PortMeshes.BOAT_FLOOR, 0))).y)
	check(lowest + PortLifeView.BOAT_ABOVE > 0.02, "boats do not leak (%.2f m)" % lowest)
	var before := life.gulls[0].at
	await wait_frames(5)
	check(life.gulls[0].at != before and life.gulls[0].at.y > 2.0, "gulls fly")
	_gulls(sim, life, "no ship")
	_until(sim, Ship.Phase.ARRIVING)
	await wait_frames(3)
	check(view.visible and view._sails[0][0].scale.y > 0.99, "at sea: full sails")
	game.wakes.steered = true
	await wait_frames(20)
	check(view._half.x > 1.5 and view._half.y > 8.0, "it knows its size at the water (%s)" % view._half)
	check(view._gaff.position.y > 8.5, "the gaff is up")
	_until(sim, Ship.Phase.MOORED)
	for i: int in HarbourSystem.PLANK_TICKS + 3:
		sim.step()
	await wait_frames(3)
	check(view._sails[0][0].scale.y < 0.2 and view._ties.visible, "moored: sails furled, gangplank out")
	var spanker := view._sails[ShipMesh.SPANKER][0] as MeshInstance3D
	var folded := spanker.transform * spanker.mesh.get_aabb()
	check(view._gaff.position.y < 6.3 and folded.size.y < 1.5 and folded.size.z > 5.0, "the sail behind the mast lies along its boom")
	var b := sim.harbour.ship.berth
	var level := sim.roads.height_m(b.foot.x, b.foot.y)
	var last: Citizen = null
	for c: Citizen in sim.population.citizens.values():
		if c.act == Citizen.Act.ABOARD:
			last = c
	var deck := view.passenger(last, sim.tick)
	var foot := view.passenger(last, last.until_tick)
	check(Vector2(deck.x, deck.z).distance_to(b.place) < 4.0, "settlers wait on the deck")
	check(foot.distance_to(Vector4(b.foot.x + 0.5, level, b.foot.y + 0.5, foot.w)) < 0.3, "and walk down to the quay")
	# rocking can be seen, but the ship stays at the wall and above the water
	var moored := 0.0
	var at_sea := 0.0
	for i: int in 600:
		moored = maxf(moored, absf(rad_to_deg(ShipView.rocking(i * 0.1, 0.0, 0.0).basis.get_euler().z)))
		at_sea = maxf(at_sea, absf(rad_to_deg(ShipView.rocking(i * 0.1, 1.0, 1.0).basis.get_euler().z)))
	check(moored > 1.2 and moored < 2.5 and at_sea > 4.0 and at_sea < 8.0, "it rocks: %.1f° at the wall, %.1f° at sea" % [moored, at_sea])
	var gap := (view._ship.transform * view._plank_gate).distance_to(view._plank.transform * view._plank_rest)
	check(gap < 0.15, "the gangplank follows the deck (%.2f m)" % gap)
	game.port_panel.show()
	await wait_frames(3)
	check(game.port_panel._rows.size() == 5 and game.port_panel._offers.visible, "the panel lists the offers")
	check(view._loads.size() > 0, "sailors carry goods ashore")
	_gulls(sim, life, "moored")
	_until(sim, Ship.Phase.LEAVING)
	_gulls(sim, life, "leaving")
	_until(sim, -1)
	await wait_frames(3)
	check(not view.visible and not game.port_panel._offers.visible, "gone")
	remove_tree(SaveFiles.folder)


## Three minutes of flying: no gull inside a quay, a tree, a roof or the ship. While the ship moves, so does the time.
func _gulls(sim: Simulation, life: PortLifeView, when: String) -> void:
	var inside := 0
	var in_ship := 0
	var sat := 0
	var fastest := 0.0
	var moving := sim.harbour.ship != null and sim.harbour.ship.phase != Ship.Phase.MOORED
	var now := 0.0
	for i: int in 180 * 30:
		if i % (30 * 30) == 0:
			# six beginnings, always the same ones: among them one that once led a gull through the ship
			now = 1301.6 + i * 7.31
			for k: int in life.gulls.size():
				life.gulls[k].change = now + i / 30.0 + k * 1.7
		if moving and i % 9 == 0 and sim.harbour.ship and sim.tick < sim.harbour.ship.end_tick() - 1:
			sim.step()
		var before: Array[Vector3] = []
		for g: PortLifeView.Gull in life.gulls:
			before.append(g.at)
		life._fly(1.0 / 30.0, now + i / 30.0, 0.0)
		for k: int in life.gulls.size():
			var g := life.gulls[k]
			fastest = maxf(fastest, g.at.distance_to(before[k]) * 30.0)
			sat += 1 if g.state == PortLifeView.Gull.State.SIT else 0
			if g.state != PortLifeView.Gull.State.SIT:
				inside += 1 if g.at.y < life._solid(g.at) else 0
				in_ship += 1 if g.at.y < 18.0 and life._hulls.any(func(h: PortLifeView.Hull) -> bool: return h.top > 20.0 and h.by(g.at) < 0.8) else 0
	check(inside == 0 and in_ship == 0, "%s: gulls fly through nothing (%d solid, %d ship)" % [when, inside, in_ship])
	check(sat > 0 and fastest < 16.0, "%s: they rest %.0f%% of the time, at most %.1f m/s" % [when, sat * 100.0 / (180 * 30 * life.gulls.size()), fastest])
