extends "res://tests/test_base.gd"
## The land since region version 4: a window onto the coast of the continent. The same place in a region of any size, one big
## rock in an ordinary land and many in a stony one, a camp by the bay, and room for ships to come in between the islands.

const SEEDS: Array[int] = [1, 7, 1234, 9001]


func run() -> void:
	_sites()
	_window()
	_lands()
	_big()
	_neighbours()
	_saved()
	_rivers()


func _sites() -> void:
	for s: int in SEEDS:
		for five: int in [-5, 0, 5]:
			var seen: Dictionary[int, bool] = {}
			for k: int in 5:
				seen[CoastSites.land_of(s, five + k)] = true
			check(seen.size() == GameSetup.LANDS.size(), "seed %d: every kind of land in five sites from %d" % [s, five])
		for land: StringName in GameSetup.LANDS:
			check(GameSetup.LANDS[CoastSites.land_of(s, CoastSites.site_with(s, land))] == land, "seed %d has a land of %s" % [s, land])
	check(CoastSites.site_with(5, &"nonsense") == CoastSites.site_with(5, &"plain"), "an unknown land is an ordinary one")


func _make(s: int, size: int, land: StringName) -> RegionMap:
	return RegionGenerator.generate(s, size, RegionShape.LATEST, CoastSites.site_with(s, land))


## A bigger region shows more of the same place.
func _window() -> void:
	var small := _make(1234, 128, &"plain")
	var big := _make(1234, 256, &"plain")
	var off := Vector2i(big.heart - small.heart)
	var other := 0
	for z: int in small.size:
		for x: int in small.size:
			other += 1 if small.height(x, z) != big.height(x + off.x, z + off.y) else 0
	check(other == 0, "a small region is the middle of a big one (%d cells differ)" % other)


func _lands() -> void:
	for s: int in SEEDS:
		for land: StringName in GameSetup.LANDS:
			var size := 192 if s % 2 else 128
			var map := _make(s, size, land)
			var shape := RegionShape.of(map) as CoastShape
			var what := "seed %d, %s" % [s, land]
			var inside := 0
			for rock: RegionShape.Rock in shape.rocks:
				inside += 1 if Rect2(0, 0, size, size).has_point(rock.at) else 0
			if land == &"stony":
				check(inside >= 3, "%s: rocks everywhere (%d)" % [what, inside])
			else:
				check(shape.rocks.size() == 1 and inside == 1, "%s: one big rock (%d)" % [what, inside])
			var camp := Vector2i(map.heart)
			var walk := 0
			while not map.is_water(camp.x, camp.y + walk):
				walk += 1
			check(not map.is_water(camp.x, camp.y) and walk >= 16 and walk <= 45, "%s: the camp is near the sea (%d m)" % [what, walk])
			# level ground for the first houses
			var flat := 0
			for z: int in range(camp.y - 18, camp.y + 14):
				for x: int in range(camp.x - 16, camp.x + 16):
					flat += 1 if map.terrain_at(x, z) in [RegionMap.MEADOW, RegionMap.FOREST] else 0
			check(flat > 32 * 32 * 0.8, "%s: room for building around it (%d %%)" % [what, flat * 100 / 1024])
			var near := 0
			for cell: int in map.tree_cells:
				near += 1 if Vector2(cell % size, floori(cell / float(size))).distance_to(map.heart) < 65.0 else 0
			check(near > 120, "%s: and wood for them not far away (%d trees)" % [what, near])


## In a huge region: islands, lakes and mountains, and big ships find their way into the bay.
func _big() -> void:
	for land: StringName in [&"islands", &"lakes"] as Array[StringName]:
		var setup: GameSetup = defs.setup(&"normal")
		setup.world_seed = 7
		setup.region_size = 512
		setup.land = land
		var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
		var map := sim.region
		var shape := RegionShape.of(map) as CoastShape
		check(GameSetup.LANDS[shape.land] == land, "the land asked for: %s" % land)
		var isles := 0
		for spot: CoastShape.Spot in shape.islands:
			var p := Vector2i(spot.at + Vector2(256, roundf(512 * CoastShape.COAST_AT)))
			isles += 1 if map.in_bounds(p.x, p.y) and not map.is_water(p.x, p.y) else 0
		var lakes := 0
		for spot: CoastShape.Spot in shape.lakes:
			var p := Vector2i(spot.at + Vector2(256, roundf(512 * CoastShape.COAST_AT)))
			lakes += 1 if map.in_bounds(p.x, p.y) and map.is_water(p.x, p.y) else 0
		if land == &"islands":
			check(isles >= 6, "islands off the coast (%d)" % isles)
		else:
			check(lakes >= 6, "lakes among the woods (%d)" % lakes)
		var top := 0
		for h: int in map.heights:
			top = maxi(top, h)
		check(top * RegionMap.HEIGHT_STEP > 20.0, "mountains far from the sea (%.0f m)" % (top * RegionMap.HEIGHT_STEP))
		var bay := Vector2(shape.bay_x, shape.coast_z(shape.bay_x) + 16.0)
		check(SeaChart.new(sim, true).point_near(bay).x >= 0, "big ships can sail into the bay")


## Halfway between two sites both see the same coast.
func _neighbours() -> void:
	for site: int in [0, 3, 8]:
		var west := RegionShape.make(77, 256, RegionShape.LATEST, site) as CoastShape
		var east := RegionShape.make(77, 256, RegionShape.LATEST, site + 1) as CoastShape
		var half := CoastSites.SITE_STEP * 0.5
		for u: float in [-40.0, 0.0, 40.0]:
			var a := west._line(half + u) + CoastSites.level(77, site)
			var b := east._line(u - half) + CoastSites.level(77, site + 1)
			check(absf(a - b) < 0.01, "between the sites %d and %d the coast is one (%.1f, %.1f)" % [site, site + 1, a, b])


func _saved() -> void:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 42
	setup.land = &"stony"
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	setup.land = &"plain"
	var again := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	check(again.region.heights != sim.region.heights, "two lands of one seed are not alike")
	again.from_dict(saved)
	check(again.region.heights == sim.region.heights and again.region.site == sim.region.site and again.setup.land == &"stony", "a save remembers its land")


## Two of every five places have no river; the rest of the land is the same as with one.
func _rivers() -> void:
	for s: int in SEEDS:
		for five: int in [0, 5]:
			var wet := 0
			for k: int in 5:
				wet += 1 if CoastSites.has_river(s, five + k) else 0
			check(wet == 3, "seed %d: a river at three of the five sites from %d (%d)" % [s, five, wet])
		for site: int in 5:
			var map := RegionGenerator.generate(s, 128, RegionShape.LATEST, site)
			var before := RegionGenerator.generate(s, 128, 4, site)
			if CoastSites.has_river(s, site):
				check(map.heights == before.heights and map.tree_cells == before.tree_cells, "seed %d, site %d: with a river nothing has changed" % [s, site])
				continue
			var shape := RegionShape.of(map) as CoastShape
			var fresh := 0
			var was := 0
			for z: int in range(0, roundi(map.heart.y)):
				for x: int in map.size:
					fresh += 1 if map.is_water(x, z) else 0
					was += 1 if before.is_water(x, z) else 0
			check(not shape.river and fresh < was * 0.6, "seed %d, site %d: no river (%d cells of fresh water, %d before)" % [s, site, fresh, was])
			check(map.heart == before.heart and shape.rocks.size() == (RegionShape.of(before) as CoastShape).rocks.size() or shape.land == CoastShape.Land.STONY, "seed %d, site %d: the camp and the rock are there" % [s, site])
	# people live there like anywhere else, and a save from before keeps its river
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 77
	for land: StringName in GameSetup.LANDS:
		if not CoastSites.has_river(77, CoastSites.site_with(77, land)):
			setup.land = land
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	for i: int in 1440 * 2:
		sim.step()
	check(sim.population.citizens.size() >= 6 and not sim.region.is_water(int(sim.region.heart.x), int(sim.region.heart.y)), "two days without a river")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	saved["region_version"] = 4
	var old := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	old.from_dict(saved)
	check((RegionShape.of(old.region) as CoastShape).river and old.region.heights != sim.region.heights, "an older settlement keeps its river")
