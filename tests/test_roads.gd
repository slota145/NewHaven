extends "res://tests/test_base.gd"
## Roads, bridges and carts: planning and building a line, bridges from bank to bank, removing, walking
## faster, carts that go only on roads, nothing lost on the way, saving, and what the view shows.

const DAY := GameCalendar.MINUTES_PER_DAY
const DIRT := RoadSystem.Kind.DIRT
const PLANKS := RoadSystem.Kind.PLANKS
const NONE := RoadSystem.Kind.NONE


func run() -> void:
	_build_and_remove()
	_bridge()
	_walking()
	_carts()
	_no_road()
	_save_load()
	await _view()


func _sim(families := 3, free := false) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 192  # long free strips are needed
	setup.starting_families = families
	setup.starting_children = 0
	setup.starting_goods[&"bread"] = 5000
	setup.starting_goods[&"planks"] = 500
	setup.starting_goods[&"wood"] = 500
	setup.free_building = free
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _all(sim: Simulation, good: StringName) -> int:
	var n: int = sim.stockpile.amount(good) + sim.logistics.carried().get(good, 0)
	for id: int in sim.buildings.buildings:
		var b: Building = sim.buildings.buildings[id]
		n += b.input.get(good, 0) + b.output.get(good, 0)
	return n


func _place(sim: Simulation, id: StringName, at: Vector2i) -> Building:
	var b: Building = sim.buildings.buildings.get(sim.buildings.place(id, at, 0))
	if b:
		sim.scheduler.cancel(b.finish_event)
		sim.buildings._on_finished({"data": {"id": b.id}})
	return b


## A straight dry strip: its first cell (length along x, 2 wide), with `depth` free metres behind and before it.
func _strip(sim: Simulation, length: int, depth: int) -> Vector2i:
	for z: int in range(depth, sim.region.size - depth - 2, 2):
		for x: int in range(2, sim.region.size - length - 2, 2):
			var ok := true
			for cx: int in range(x, x + length, 2):
				for cz: int in range(z - depth, z + depth + 2, 2):
					ok = ok and sim.paths.can_stand(cx, cz) and sim.region.terrain_at(cx, cz) != RegionMap.MARSH
				if not ok:
					break
			if ok:
				return Vector2i(x, z)
	return Vector2i(-1, -1)


## Two dry cells on opposite banks: (from, to) along x or z.
func _banks(sim: Simulation) -> Array[Vector2i]:
	for z: int in range(10, sim.region.size - 10, 3):
		for x: int in range(10, sim.region.size - 40, 2):
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var a := Vector2i(x, z)
				for n: int in range(8, 26):
					var b := a + d * n
					if b.x > sim.region.size - 4 or b.y > sim.region.size - 4:
						break
					var p := sim.roads.plan(a, b, DIRT)
					if p.problem == RoadSystem.Problem.NONE and p.bridge_length >= 5:
						return [a, b]
	return []


func _build_and_remove() -> void:
	var sim := _sim()
	var at := _strip(sim, 24, 2)
	check(at.x >= 0, "a dry strip exists")
	var changed: Array[PackedInt32Array] = []
	sim.events.roads_changed.connect(func(c: PackedInt32Array) -> void: changed.append(c))
	sim.submit(BuildRoadCommand.new(at, at + Vector2i(19, 0), DIRT))
	sim.step()
	check(sim.roads.kinds.size() == 21 * 2 and changed.size() == 1, "a road of 20 m, 2 m wide (%d cells)" % sim.roads.kinds.size())
	check(sim.stockpile.amount(&"planks") == 500, "a dirt road is free")
	check(sim.buildings.check(&"house_small", at, 0) == BuildingSystem.Problem.ROAD, "no building on a road")
	check(sim.roads.plan(at, at + Vector2i(19, 0), DIRT).problem == RoadSystem.Problem.NOTHING, "nothing to do twice")
	check(sim.roads.plan(at, at + Vector2i(19, 2), DIRT).to.y == at.y, "an almost straight line is straightened")
	check(sim.roads.plan(at, at + Vector2i(12, 9), DIRT).to.y == at.y + 9, "a slanting one is not")
	sim.roads.build(at, at + Vector2i(19, 0), PLANKS)
	check(sim.stockpile.amount(&"planks") == 500 - 21, "planks on it: one for each metre (%d)" % sim.stockpile.amount(&"planks"))
	check(sim.roads.plan(at, at + Vector2i(19, 0), DIRT).problem == RoadSystem.Problem.NOTHING, "a dirt road does not replace a better one")
	sim.roads.build(at, at + Vector2i(19, 0), NONE)
	check(sim.roads.kinds.is_empty() and sim.stockpile.amount(&"planks") == 500 - 21 + 10, "removed: half comes back")
	var house := _place(sim, &"house_small", at + Vector2i(6, -2))
	var p := sim.roads.plan(at, at + Vector2i(19, 0), DIRT)
	check(house == null or (not p.blocked.is_empty() and p.problem == RoadSystem.Problem.NONE), "a building is left out, the road goes on behind it")
	sim.stockpile.amounts.clear()
	check(sim.roads.plan(at, at + Vector2i(19, 0), PLANKS).problem == RoadSystem.Problem.COST, "without planks no road of planks")


func _bridge() -> void:
	var sim := _sim()
	var banks := _banks(sim)
	check(banks.size() == 2, "a river to cross")
	if banks.is_empty():
		return
	var p := sim.roads.plan(banks[0], banks[1], DIRT)
	var cell_a := sim.region.index(banks[0].x, banks[0].y)
	var cell_b := sim.region.index(banks[1].x, banks[1].y)
	var before := sim.paths.walk(sim.paths.route(cell_a, cell_b), 0).arrive_tick
	check(p.cost.get(&"planks", 0) == p.decks.size() and p.cost.get(&"wood", 0) > 0, "a bridge costs planks and wood %s" % str(p.cost))
	var wet: Array[Vector2i] = []
	for cell: int in p.decks:
		if sim.region.terrain[cell] == RegionMap.WATER:
			@warning_ignore("integer_division")
			wet.append(Vector2i(cell % sim.region.size, cell / sim.region.size))
	var middle: Vector2i = wet[wet.size() >> 1]
	if banks[0].x == banks[1].x:
		middle.x = banks[0].x
	else:
		middle.y = banks[0].y
	check(sim.roads.plan(banks[0], middle, DIRT).problem == RoadSystem.Problem.NO_BANK, "it cannot end in the water")
	check(sim.roads.build(banks[0], banks[1], DIRT), "built")
	var smooth := true
	var above := true
	var last := sim.roads.height_m(banks[0].x, banks[0].y)
	var d := (banks[1] - banks[0]).sign()
	var at := banks[0]
	while at != banks[1]:
		at += d
		var h := sim.roads.height_m(at.x, at.y)
		smooth = smooth and absf(h - last) <= 0.8
		above = above and h > sim.region.water_level_m() - 0.05
		last = h
	check(smooth and above, "the deck is above the water, without high steps")
	var way := sim.paths.route(cell_a, cell_b)
	var dry := true
	for cell: int in way:
		dry = dry and not sim.paths.is_water(cell)
	var after := sim.paths.walk(way, 0).arrive_tick
	check(dry and after <= before, "people walk over it (%d min instead of %d)" % [after, before])
	var n := sim.roads.decks.size()
	sim.roads.build(middle, middle, NONE)
	check(n > 0 and sim.roads.decks.is_empty() and not sim.roads.kinds.is_empty(), "removing a piece takes the whole bridge, the road stays")


func _walking() -> void:
	var sim := _sim()
	var at := _strip(sim, 40, 4)
	var a := sim.region.index(at.x, at.y)
	var b := sim.region.index(at.x + 38, at.y)
	var times: Array[int] = [sim.paths.walk(sim.paths.route(a, b), 0).arrive_tick]
	for kind: int in [DIRT, PLANKS]:
		sim.roads.build(at, at + Vector2i(38, 0), kind)
		times.append(sim.paths.walk(sim.paths.route(a, b), 0).arrive_tick)
	check(times[0] > times[1] and times[1] > times[2], "faster on a road, fastest on planks %s" % str(times))
	check(sim.paths.walk(sim.paths.cart_way(a, b), 0, 1.5).arrive_tick < times[2], "a cart is faster still")


## A store, a cart shed and a sawmill along a road (or with no road at all).
func _yard(sim: Simulation, road: bool) -> Array[Building]:
	var at := _strip(sim, 50, 12)
	check(at.x >= 0, "room for a street")
	if at.x < 0:
		return []
	# doors face +z, towards the road; that of the store is at the back of its yard, 3 m from it
	var out: Array[Building] = [_place(sim, &"storehouse", at + Vector2i(1, -12)), _place(sim, &"cart_shed", at + Vector2i(15, -12)),
		_place(sim, &"sawmill", at + Vector2i(38, -12))]
	check(not out.has(null), "the buildings stand by it")
	if road:
		sim.roads.build(at, at + Vector2i(48, 0), DIRT)
	return out


func _carts() -> void:
	var sim := _sim(6, true)
	var b := _yard(sim, true)
	if b.has(null) or b.is_empty():
		return
	check(sim.logistics.on_cart_road(b[2]), "a road leads from the sawmill to the store and the shed")
	var wood := _all(sim, &"wood")
	var planks := _all(sim, &"planks")
	var most := 0
	var on_road := true
	var back := true
	var fair := true
	for i: int in 3 * DAY:
		sim.step()
		for id: int in sim.logistics.hauls:
			var h := sim.logistics.hauls[id]
			if h.cart and h.loaded:
				most = maxi(most, h.count)
			fair = fair and h.count <= (sim.balance.cart_capacity if h.cart else sim.balance.carry_capacity)
		for id: int in sim.logistics.carts:
			var c: Citizen = sim.population.citizens[id]
			if c.walk:
				var off := 0
				for cell: int in c.walk.cells:
					off += 0 if sim.roads.has(cell) else 1
				on_road = on_road and off <= 4 * PathGrid.CART_REACH
		if sim.calendar.minute_of_day(sim.tick) == 23 * 60:
			back = back and sim.logistics.carts.is_empty()
	var sawn := wood - _all(sim, &"wood")
	var made := _all(sim, &"planks") - planks
	check(most > sim.balance.carry_capacity and fair, "carts take more than people (%d)" % most)
	check(on_road, "and keep to the road")
	check(back, "at night they are back in the shed")
	check(made > 40 and (made == sawn * 2 or made == (sawn - 1) * 2), "nothing is lost on the way (%d logs, %d planks)" % [sawn, made])
	# the shed is gone while a cart is out
	while sim.logistics.carts.is_empty():
		sim.step()
	var total := _all(sim, &"wood") * 2 + _all(sim, &"planks")
	sim.buildings.demolish(b[1].id)
	for i: int in 60:
		sim.step()
	var left := _all(sim, &"wood") * 2 + _all(sim, &"planks")
	check(sim.logistics.carts.is_empty() and absi(total - left) <= 2, "without its shed the driver goes on foot, goods are kept")


func _no_road() -> void:
	var sim := _sim(6, true)
	var b := _yard(sim, false)
	if b.has(null) or b.is_empty():
		return
	check(not sim.logistics.on_cart_road(b[2]), "no road, no carts")
	var start := sim.stockpile.amount(&"planks")
	var driven := false
	for i: int in 2 * DAY:
		sim.step()
		driven = driven or not sim.logistics.carts.is_empty()
	check(not driven and sim.stockpile.amount(&"planks") > start, "porters do the work then")


func _save_load() -> void:
	var a := _sim(6, true)
	_yard(a, true)
	var banks := _banks(a)
	a.roads.build(banks[0], banks[1], DIRT)
	while true:
		a.step()
		var out := false
		for id: int in a.logistics.hauls:
			out = out or (a.logistics.hauls[id].cart and a.logistics.hauls[id].loaded)
		if out or a.tick > 3 * DAY:
			break
	var state: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	var b := _sim(1)
	b.from_dict(state)
	check(b.roads.kinds == a.roads.kinds and b.roads.decks == a.roads.decks and not b.logistics.carts.is_empty(), "roads, bridges and carts are saved")
	for i: int in 2 * DAY:
		a.step()
		b.step()
	check(JSON.parse_string(JSON.stringify(a.to_dict())) == JSON.parse_string(JSON.stringify(b.to_dict())), "a loaded game goes on the same")
	state.erase("roads")
	state["logistics"].erase("carts")
	var old := _sim(1)
	old.from_dict(state)
	old.step()
	check(old.roads.kinds.is_empty(), "an old save has no roads")


## Drawing with a finger in the real game scene, the bridge and the carts that show up.
func _view() -> void:
	SaveFiles.folder = "user://test_roads_saves"
	remove_tree(SaveFiles.folder)
	var setup: GameSetup = defs.setup(&"sandbox")
	setup.world_seed = 1234
	(load("res://src/game/game_launch.gd") as GDScript).set("setup", setup)
	change_scene_to_file("res://scenes/game.tscn")
	await wait_frames(5)
	var game: Node = current_scene
	var sim: Simulation = game.runner.simulation
	game.runner.clock.set_paused(true)
	var tool: Node = game.road_tool
	var at := _strip(sim, 24, 2)
	game.rig.target = Vector3(at.x + 10, 0, at.y)
	game.rig.yaw = 0.0
	game.rig.distance = 45.0
	game.rig.snap()
	await wait_frames(3)
	game.build_tool.start(&"house_small")
	tool.start(DIRT)
	var a: Vector2 = game.rig.camera.unproject_position(Vector3(at.x + 0.5, sim.region.height_m(at.x, at.y), at.y + 0.5))
	var b: Vector2 = game.rig.camera.unproject_position(Vector3(at.x + 18.5, sim.region.height_m(at.x + 18, at.y), at.y + 0.5))
	var target: Vector3 = game.rig.target
	_finger(tool, game, a, true)
	_slide(tool, game, a, a.lerp(b, 0.5))
	_slide(tool, game, a.lerp(b, 0.5), b)
	_finger(tool, game, b, false)
	check(tool.plan != null and absi(tool.plan.length - 19) <= 1 and tool.plan.problem == RoadSystem.Problem.NONE, "a finger draws a line")
	check(game.rig.target == target, "the camera stays")
	check(sim.roads.kinds.is_empty(), "nothing is built before it is confirmed")
	_finger(tool, game, a.lerp(b, 0.5), true)
	_finger(tool, game, a.lerp(b, 0.5), false)
	await wait_frames(2)
	check(sim.roads.kinds.size() >= 36 and tool.plan == null and tool.active(), "a tap on the line builds it (%d cells)" % sim.roads.kinds.size())
	tool.cancel()
	var banks := _banks(sim)
	sim.roads.build(banks[0], banks[1], DIRT)
	check(game.roads_view._nodes.size() > 0, "the bridge is drawn")
	_ramps(game, sim)
	var parked := _place(sim, &"cart_shed", _free_spot(sim))
	parked.workers = 2
	await wait_frames(2)
	check(game.citizens_view.carts_shown == 2, "carts wait in front of their shed (%d)" % game.citizens_view.carts_shown)
	remove_tree(SaveFiles.folder)


## Over a step of the ground a road is a slope without gaps, never under the ground.
func _ramps(game: Node, sim: Simulation) -> void:
	var view: RoadsView = game.roads_view
	for kind: int in [DIRT, PLANKS]:
		var done := false
		for z: int in range(6, sim.region.size - 6, 3):
			for x: int in range(6, sim.region.size - 30, 5):
				var rect := Rect2i(x, z, 16, 2)
				var h := sim.region.height_range(rect)
				var p := sim.roads.plan(rect.position, Vector2i(x + 14, z), kind)
				if h.y - h.x < 2 or h.y - h.x > 6 or p.bridge_length or not p.blocked.is_empty() or p.cells.size() != 32:
					continue
				sim.roads.build(rect.position, Vector2i(x + 14, z), kind)
				var above := true
				var highest := 0.0
				var last := view.surface(Vector2(x + 0.05, z + 1.0))
				for i: int in range(2, 159):
					var at := Vector2(x + i * 0.1, z + 1.0)
					var y := view.surface(at)
					highest = maxf(highest, absf(y - last))
					above = above and y >= sim.region.height_m(floori(at.x), floori(at.y)) - 0.001
					last = y
				check(above and highest <= (h.y - h.x) * RegionMap.HEIGHT_STEP * 0.1 + 0.011, "%s: a smooth ramp over %d steps (%.2f m at most)" % [
					"dirt" if kind == DIRT else "planks", h.y - h.x, highest])
				done = true
				break
			if done:
				break
		check(done, "a slope to build on")


func _free_spot(sim: Simulation) -> Vector2i:
	for z: int in range(40, 110, 2):
		for x: int in range(10, 110, 2):
			if sim.buildings.check(&"cart_shed", Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				return Vector2i(x, z)
	return Vector2i.ZERO


func _finger(tool: Node, game: Node, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	(game.get("_input") as CameraInput)._unhandled_input(e)
	(tool as RoadTool)._unhandled_input(e)


func _slide(tool: Node, game: Node, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = to
	e.relative = to - from
	(game.get("_input") as CameraInput)._unhandled_input(e)
	(tool as RoadTool)._unhandled_input(e)
