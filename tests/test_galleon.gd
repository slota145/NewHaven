extends "res://tests/test_big_shipyard.gd"
## The galleon: opened by a privilege, longer than the other ships of the big yard, so it needs its own place on the
## stocks, more water and wider turns.


var _kind: StringName = &"galleon"
## Triangles of its hull.
var _most := 40000
var _tip := 16.2


func run() -> void:
	var sim := _sim()
	sim.privilege_defs = defs.privileges
	var yard := _yard(sim)
	_galleon_order(sim, yard)
	_shape(yard)
	_galleon_life(sim, yard)


func _galleon_order(sim: Simulation, b: Building) -> void:
	sim.stockpile.add_all({&"gold": 200, &"wool": 200} as Dictionary[StringName, int])
	sim.submit(OrderShipCommand.new(b.id, "Złoty Konik", false, &"galleon"))
	sim.step()
	check(b.order == null, "no galleon without the king's plans")
	sim.privileges.granted.append(&"ship_plan")
	sim.submit(OrderShipCommand.new(b.id, "Złoty Konik", false, &"galleon"))
	sim.step()
	check(b.order != null and b.order.kind == &"galleon", "with them it is ordered")
	var def := sim.fleet.def_of(&"galleon")
	for z: int in range(sim.fleet.afloat(b) - def.half_long, sim.fleet.afloat(b) + def.half_long + 1):
		for x: int in [-4, 0, 4]:
			var at := ShoreFace.at(b, x, z)
			if sim.region.in_bounds(int(at.x), int(at.y)) and not sim.region.is_water(int(at.x), int(at.y)):
				check(false, "it floats before the yard, water at %d, %d" % [x, z])
				return
	check(true, "it floats before the yard")
	check(sim.fleet.trade.worth({&"stone": 100} as Dictionary[StringName, int], def.renown) > sim.fleet.trade.worth({&"stone": 100} as Dictionary[StringName, int]), "merchants pay more for its goods")


## _tip: how far its figurehead reaches.
func _shape(b: Building) -> void:
	var high := ShipyardModels.high_of(b)
	var look := ShipLook.of(_kind)
	var def: ShipDef = defs.ships[_kind]
	check(is_equal_approx(look.seaward, def.seaward), "it is drawn where it stands")
	for k: int in 15:
		check_mesh(look.hull(maxf(k * 0.5, 0.2)), "the ship at stage %.1f" % (k * 0.5))
		BigYardModels.staging(k * 0.5, high, look)
	check(look.hull(7.0).get_faces().size() / 3 < _most, "it is not too heavy (%d triangles)" % (look.hull(7.0).get_faces().size() / 3))
	var wide := 0.0
	for z: int in range(-13, 13):
		for y: float in [0.5, 1.2, 2.0, 3.0]:
			wide = maxf(wide, (look as HullLook).side(y, z))
	check(wide < look.boards_at.x and wide <= def.half_width, "the hull fits between the scaffolds (%.2f)" % wide)
	var tight := true
	for i: int in 60:
		var at := BigYardModels.on_slip(high, lerpf(ShoreFace.yard(b).stocks + look.seaward, 46.0, i / 59.0), look.foot)
		for z: float in [-10.0, 0.0, 8.0]:
			var keel := at * Vector3(0, look.keel, z)
			if keel.z < 17.5:
				tight = tight and keel.y > BigYardModels.floor_y(high, 0.5, keel.z) - 0.05
	check(tight, "and slides over the floor, not through it")
	var bow := BigYardModels.stocks(high, look.foot, look.seaward) * Vector3(0, 4.0, _tip)
	check(bow.z > -12.6, "its figurehead stays out of the sail loft (%.1f)" % bow.z)


func _galleon_life(sim: Simulation, b: Building) -> void:
	sim.harbour.next_tick = 1 << 40
	var guest := Boat.new()
	guest.kind = _kind
	guest.add_key(0.0, ShoreFace.at(b, 0.0, 40.0), 0.0)
	_long_quay(sim, b, guest)
	b.order.stage = ShipOrder.STAGES
	b.cycle_active = false
	b.work = 0
	sim.population.add_settlers(12, 0)
	b.wanted_workers = 6
	sim.workforce.mark_changed()
	check(_until(sim, func() -> bool: return not sim.fleet.boats.is_empty(), 2), "the launch")
	if sim.fleet.boats.is_empty():
		return
	var boat: Boat = sim.fleet.boats.values()[0]
	_same(sim, "on the slip")
	_until(sim, func() -> bool: return boat.phase not in [Boat.Phase.SLIDE, Boat.Phase.REST], 2)
	var land := _ashore(sim, boat, Boat.Phase.SAIL)
	check(boat.phase == Boat.Phase.MOORED and land == 0, "it sails to the quay, bow and stern in the water (%d, phase %d)" % [land, boat.phase])
	var def := sim.fleet.def_of(boat.kind)
	var turn := sim.fleet.clear_of(boat, (Vector2(boat.place.x, boat.place.y) / 100.0), boat.out).distance_to((Vector2(boat.place.x, boat.place.y) / 100.0))
	check(turn > def.half_long - def.half_width, "it turns well away from the wall (%.1f m)" % turn)
	var stone := sim.stockpile.amount(&"stone")
	sim.submit(SetSaleCommand.new(&"stone", true, stone - 60))
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.VOYAGE, 5), "it sails to the Old Continent")
	land = _ashore(sim, boat, Boat.Phase.VOYAGE)
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.SAIL, 6), "it comes into sight again")
	land += _ashore(sim, boat, Boat.Phase.SAIL)
	check(boat.phase == Boat.Phase.MOORED and land == 0, "and comes home, never over land (%d)" % land)
	check(boat.earned > 0, "with gold")


## Steps to the end of the phase and counts how often bow, middle or stern are over land or a quay.
func _ashore(sim: Simulation, boat: Boat, phase: Boat.Phase) -> int:
	var land := 0
	var steps := 0
	var long := float(sim.fleet.def_of(boat.kind).half_long)
	while boat.phase == phase and steps < 9000:
		var at := boat.pose(sim.tick)
		for along: float in [3.0 - long, 0.0, long - 1.0]:
			var p := Vector2i((Vector2(at.x, at.y) + Vector2(sin(at.z), cos(at.z)) * along).floor())
			if sim.region.in_bounds(p.x, p.y) and not SeaChart.free_water(sim, p, 1):
				land += 1
		steps += 1
		sim.step()
	return land


func _long_quay(sim: Simulation, b: Building, guest: Boat) -> void:
	for dx: int in [b.size.x + 4, b.size.x + 10, -36, -42, 50, -50, 60, -60, 70, -70, 80, -80]:
		var x := b.origin.x + dx
		if x < 4 or x + 32 > sim.region.size:
			continue
		var z := sim.region.size - 1
		while z > 0 and sim.region.is_water(x + 15, z):
			z -= 1
		for out: int in [8, 12, 16, 20, 24, 28]:
			var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + 30, mini(z + out, sim.region.size - 2)), RoadSystem.Kind.QUAY_HIGH)
			if plan.problem != RoadSystem.Problem.NONE:
				break
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.QUAY_HIGH)
			if sim.fleet.has_pier(guest):
				check(true, "at a long high quay there is room for it")
				return
	check(false, "at a long high quay there is room for it")
