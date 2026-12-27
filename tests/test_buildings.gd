extends "res://tests/test_base.gd"
## Buildings (M3): placement rules, costs, construction finishing on its tick, demolishing,
## trees cleared, occupancy, game setups and saving.


func run() -> void:
	_defs()
	_placement()
	_construction()
	_levelling()
	_setups()
	_save_load()


func _sim(setup_id: StringName = &"normal", seed: int = 1234) -> Simulation:
	var setup: GameSetup = defs.setup(setup_id)
	setup.world_seed = seed
	setup.region_size = 128
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


## First origin where the building fits (scanning the region), or (-1, -1).
func _spot(sim: Simulation, def_id: StringName, rotation := 0, want_trees := false) -> Vector2i:
	var size := BuildingSystem.rotated_size(sim.building_defs[def_id], rotation)
	for z: int in range(0, sim.region.size - size.y, 3):
		for x: int in range(0, sim.region.size - size.x, 3):
			var o := Vector2i(x, z)
			if sim.buildings.check(def_id, o, rotation) != BuildingSystem.Problem.NONE:
				continue
			if want_trees and not _has_trees(sim, Rect2i(o, size)):
				continue
			return o
	return Vector2i(-1, -1)


func _has_trees(sim: Simulation, rect: Rect2i) -> bool:
	for z: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if sim.region.has_tree(sim.region.index(x, z)):
				return true
	return false


func _defs() -> void:
	for id: StringName in [&"house_small", &"woodcutter", &"sawmill", &"storehouse"]:
		var def: BuildingDef = defs.building(id)
		check(def != null and def.footprint.x > 0 \
			and (def.build_cost.is_empty() == (id == &"woodcutter")), "building %s defined" % id)
	for id: StringName in [&"normal", &"peaceful", &"sandbox"]:
		check(defs.setup(id) != null, "game setup %s defined" % id)
	var a: GameSetup = defs.setup(&"normal")
	a.starting_goods[&"wood"] = 1
	check(defs.setup(&"normal").starting_goods[&"wood"] != 1, "setup() gives a copy, the definition stays")
	check(BuildingSystem.rotated_size(defs.building(&"sawmill"), 1) == Vector2i(10, 11), "rotation swaps width and depth")


func _placement() -> void:
	var sim := _sim()
	var s := sim.buildings
	check(s.check(&"nope", Vector2i(10, 10), 0) == BuildingSystem.Problem.UNKNOWN, "unknown building refused")
	check(s.check(&"house_small", Vector2i(-2, 10), 0) == BuildingSystem.Problem.OUTSIDE, "outside the region refused")
	check(s.check(&"house_small", Vector2i(125, 10), 0) == BuildingSystem.Problem.OUTSIDE, "sticking out refused")
	var water := Vector2i(-1, -1)
	for i: int in sim.region.size * sim.region.size:
		@warning_ignore("integer_division")
		var c := Vector2i(i % sim.region.size, i / sim.region.size)
		if sim.region.is_water(c.x, c.y) and c.x < sim.region.size - 6 and c.y < sim.region.size - 6:
			water = c
			break
	check(water.x >= 0 and s.check(&"house_small", water, 0) == BuildingSystem.Problem.WATER, "water refused")

	var o := _spot(sim, &"house_small")
	check(o.x >= 0, "a free spot for a house exists")
	var wood := sim.stockpile.amount(&"wood")
	var planks := sim.stockpile.amount(&"planks")
	var placed: Array[int] = []
	sim.events.building_placed.connect(func(id: int) -> void: placed.append(id))
	sim.submit(PlaceBuildingCommand.new(&"house_small", o, 0))
	check(sim.buildings.buildings.is_empty(), "a command waits for the next tick")
	sim.step()
	check(placed.size() == 1 and s.buildings.size() == 1, "placing a house starts a construction site")
	var id := placed[0]
	check(s.at(o) == id and s.at(o + Vector2i(4, 5)) == id and s.at(o + Vector2i(5, 6)) != id, "occupancy covers the footprint")
	check(sim.stockpile.amount(&"wood") == wood - 8 and sim.stockpile.amount(&"planks") == planks - 4, "the cost is taken")
	check(s.check(&"house_small", o + Vector2i(2, 2), 0) == BuildingSystem.Problem.OCCUPIED, "overlap refused")
	var failed: Array[String] = []
	sim.events.command_failed.connect(func(r: String) -> void: failed.append(r))
	sim.submit(PlaceBuildingCommand.new(&"house_small", o + Vector2i(1, 0), 0))
	sim.step()
	check(failed.size() == 1 and failed[0] == "Miejsce jest zajęte", "a refused command reports why")

	# steepness: find a spot whose ground differs too much
	var steep := false
	for z: int in range(0, 120, 2):
		for x: int in range(0, 120, 2):
			if s.check(&"house_small", Vector2i(x, z), 0) == BuildingSystem.Problem.STEEP:
				steep = true
				break
		if steep:
			break
	check(steep, "steep ground refused somewhere")

	# trees are cleared
	var t := _spot(sim, &"storehouse", 0, true)
	if t.x >= 0:
		var removed: Array[PackedInt32Array] = []
		sim.events.trees_removed.connect(func(cells: PackedInt32Array) -> void: removed.append(cells))
		var bid := s.place(&"storehouse", t, 0)
		check(bid > 0 and removed.size() == 1 and not removed[0].is_empty(), "trees under a building are cleared")
		check(not Array(sim.buildings.cells_of(sim.buildings.buildings[bid])).any(func(cell: int) -> bool: return sim.region.has_tree(cell)), "no tree left under it")
	else:
		check(false, "a spot with trees for the storehouse exists")

	# not enough goods
	var poor := _sim()
	poor.stockpile.amounts.clear()
	var p := _spot(poor, &"field")
	check(poor.stockpile.amount(&"wood") == 0, "empty stock")
	check(p.x == -1, "without goods nothing fits")
	poor.stockpile.add(&"wood", 4)
	p = _spot(poor, &"field")
	check(p.x >= 0 and poor.buildings.place(&"field", p, 0) > 0 and poor.stockpile.amount(&"wood") == 0, "exact goods are enough")
	check(poor.buildings.check(&"field", _spot_ignoring_cost(poor), 0) == BuildingSystem.Problem.COST, "missing goods refused")
	check(poor.stockpile.missing(defs.building(&"field").build_cost)[&"wood"] == 4, "missing goods counted")

	# rotation
	var r := _spot(sim, &"sawmill", 1)
	var rid := s.place(&"sawmill", r, 1)
	check(rid > 0 and s.buildings[rid].size == Vector2i(10, 11), "a rotated building takes its rotated footprint")


func _has_trees_left(sim: Simulation, rect: Rect2i) -> bool:
	return _has_trees(sim, rect)


func _spot_ignoring_cost(sim: Simulation) -> Vector2i:
	var saved := sim.stockpile.amounts.duplicate()
	sim.stockpile.add(&"wood", 100)
	var o := _spot(sim, &"field")
	sim.stockpile.amounts = saved
	return o


func _construction() -> void:
	var sim := _sim()
	var def: BuildingDef = defs.building(&"house_small")
	var o := _spot(sim, &"house_small")
	var id := sim.buildings.place(&"house_small", o, 0)
	var b: Building = sim.buildings.buildings[id]
	check(b.finish_tick == sim.tick + def.build_time, "construction takes the build time")
	var completed: Array[int] = []
	sim.events.building_completed.connect(func(i: int) -> void: completed.append(i))
	for i: int in def.build_time - 1:
		sim.step()
	check(not b.done and completed.is_empty() and b.progress(sim.tick) > 0.9, "not done one tick early")
	sim.step()
	check(b.done and completed == [id] and b.progress(sim.tick) == 1.0, "done exactly on its tick")

	var wood := sim.stockpile.amount(&"wood")
	sim.submit(DemolishCommand.new(id))
	sim.step()
	check(not sim.buildings.buildings.has(id) and sim.buildings.at(o) == 0, "demolished building frees its cells")
	check(sim.stockpile.amount(&"wood") == wood + 4, "a finished building gives back half")

	var site := sim.buildings.place(&"house_small", o, 0)
	wood = sim.stockpile.amount(&"wood")
	var events := sim.scheduler.size()
	sim.buildings.demolish(site)
	check(sim.stockpile.amount(&"wood") == wood + 8, "a construction site gives back everything")
	check(sim.scheduler.size() <= events, "its finish event is cancelled")
	for i: int in def.build_time + 2:
		sim.step()
	check(not sim.buildings.buildings.has(site), "a cancelled site does not come back")


func _levelling() -> void:
	var def := BuildingDef.new()
	def.max_cut = 2
	def.max_fill = 6
	check(BuildingSystem.level(def, Vector2i(10, 10)) == 10, "flat ground: floor at its level")
	check(BuildingSystem.level(def, Vector2i(10, 11)) == 10, "1 step: dug in by one")
	check(BuildingSystem.level(def, Vector2i(10, 13)) == 11, "3 steps: dug in by 2, foundation 1")
	check(BuildingSystem.level(def, Vector2i(10, 18)) == 16, "8 steps: dug in by 2, foundation 6")
	check(BuildingSystem.level(def, Vector2i(10, 19)) == -1, "9 steps: too steep")

	# find a sloped spot (difference of at least 2 steps) where a house can stand
	var sim := _sim()
	var house: BuildingDef = defs.building(&"house_small")
	var spot := Vector2i(-1, -1)
	for z: int in range(0, 120, 2):
		for x: int in range(0, 120, 2):
			var r := Rect2i(x, z, 5, 6)
			var h := sim.region.height_range(r)
			if h.y - h.x >= 3 and sim.buildings.check(&"house_small", r.position, 0) == BuildingSystem.Problem.NONE:
				spot = r.position
				break
		if spot.x >= 0:
			break
	check(spot.x >= 0, "a sloped spot for a house exists")
	if spot.x < 0:
		return
	var before := sim.region.height_range(Rect2i(spot, Vector2i(5, 6)))
	var changed: Array[Rect2i] = []
	sim.events.terrain_changed.connect(func(r: Rect2i) -> void: changed.append(r))
	var id := sim.buildings.place(&"house_small", spot, 0)
	var b: Building = sim.buildings.buildings[id]
	check(b.base_height == BuildingSystem.level(house, before) and b.base_height < before.y, "the house digs into the slope")
	check(b.ground_low == before.x, "its foundation reaches the lowest ground")
	var after := sim.region.height_range(b.rect())
	check(after.y == b.base_height and after.x == before.x, "the ground under it is lowered to its floor, no higher")
	check(changed == [b.rect()], "the view is told which ground changed")
	check(not sim.region.height_edits.is_empty(), "the change is remembered for the save")

	var json := JSON.parse_string(JSON.stringify(sim.to_dict())) as Dictionary
	var other := _sim()
	other.from_dict(json)
	check(other.region.heights == sim.region.heights, "loading restores the dug ground")
	var fresh := _sim()
	other.from_dict(fresh.to_dict())
	check(other.region.heights == fresh.region.heights and other.region.height_edits.is_empty(),
		"loading another game undoes the digging")


func _setups() -> void:
	var normal := _sim(&"normal")
	var peaceful := _sim(&"peaceful")
	var sandbox := _sim(&"sandbox")
	check(normal.stockpile.amount(&"wood") == 60 and peaceful.stockpile.amount(&"wood") == 150, "setups give their starting goods")
	var o := _spot(peaceful, &"house_small")
	var id := peaceful.buildings.place(&"house_small", o, 0)
	var b: Building = peaceful.buildings.buildings[id]
	check(b.finish_tick - b.started_tick == roundi(defs.building(&"house_small").build_time * 0.5), "build time multiplier")
	sandbox.stockpile.amounts.clear()
	var so := _spot(sandbox, &"sawmill")
	check(so.x >= 0 and sandbox.buildings.place(&"sawmill", so, 0) > 0, "free building needs no goods")
	check(sandbox.stockpile.amount(&"wood") == 0, "and takes none")


func _save_load() -> void:
	var sim := _sim()
	var a := sim.buildings.place(&"house_small", _spot(sim, &"house_small"), 0)
	var t := _spot(sim, &"storehouse", 1, true)
	var c := sim.buildings.place(&"storehouse", t, 1)
	for i: int in defs.building(&"house_small").build_time + 1:
		sim.step()
	var data := sim.to_dict()
	var json := JSON.parse_string(JSON.stringify(data)) as Dictionary
	var other := _sim(&"normal", 99)
	other.from_dict(json)
	check(other.tick == sim.tick and other.region.heights == sim.region.heights, "loaded tick and region")
	check(other.buildings.buildings.size() == 2, "loaded buildings")
	var la: Building = other.buildings.buildings.get(a)
	var lc: Building = other.buildings.buildings.get(c)
	check(la != null and la.done and lc != null and not lc.done and lc.rotation == 1, "loaded their state")
	check(other.buildings.at(la.origin) == a, "loaded occupancy")
	check(other.region.removed_trees.size() == sim.region.removed_trees.size() and other.region.removed_trees.size() > 0,
		"loaded removed trees")
	check(other.stockpile.amounts == sim.stockpile.amounts, "loaded stock")
	var completed: Array[int] = []
	other.events.building_completed.connect(func(i: int) -> void: completed.append(i))
	for i: int in defs.building(&"storehouse").build_time + 1:
		other.step()
	check(completed == [c], "a loaded construction site still finishes")
	var next := other.buildings.place(&"woodcutter", _spot(other, &"woodcutter"), 0)
	check(next > c, "new ids continue after loading")
