extends "res://tests/test_base.gd"
## Choosing where to settle: the map of the coast shows the same land the regions are made of, every pin is a real place,
## the choice reaches the new game, and the gull gets its biscuit.

const SEEDS: Array[int] = [77, 1234, 5]
## [site, sums of the heights, the ground and the trees] of seed 77, 128 m, as in build 117.
const OLD: Array[Array] = [
	[0, 3497148970, 4112739211, 3994051326],
	[1, 851937059, 2208690414, 3085662293],
	[3, 2426204072, 1590829877, 1595478783],
]


func run() -> void:
	_chart()
	await _screen()


func _chart() -> void:
	for world_seed: int in SEEDS:
		var chart := CoastChart.coast(world_seed)
		for site: int in CoastChart.SITES:
			var place := CoastChart.place_of(world_seed, site)
			var what := "seed %d, site %d" % [world_seed, site]
			check(CoastChart.COAST.grow(-300.0).has_point(place), "%s lies on the map %s" % [what, place])
			check(chart.at(place).r > 0.0, "%s: the pin stands on land" % what)
			check(chart.at(place + Vector2(0, 260)).r < 0.0, "%s: with the sea in front of it" % what)
	var chart := CoastChart.coast(77)
	check(chart.stamps.size() == CoastChart.coast(77).stamps.size() and chart.field.get_data() == CoastChart.coast(77).field.get_data(), "the same seed, the same map")
	check(chart.stamps.any(func(s: Array) -> bool: return s[0] == &"mountain") and chart.stamps.any(func(s: Array) -> bool: return s[0] == &"leafy"), "mountains and woods are drawn")
	# the card is the true region
	for land: StringName in [&"plain", &"stony"]:
		var site := CoastSites.site_with(77, land)
		var map := RegionGenerator.generate(77, 256, RegionShape.LATEST, site)
		var card := CoastChart.region(77, site, 256)
		var same := 0
		for y: int in 128:
			for x: int in 128:
				var c := card.field.get_pixel(x, y)
				same += int((c.r < 0.0 or c.g < 0.0) == map.is_water(x * 2 + 1, y * 2 + 1))
		check(same > 128 * 128 * 0.97, "%s: water where the region has water (%d of %d)" % [land, same, 128 * 128])
		var facts := CoastChart.facts(card, 77, site, 256)
		check((facts[&"river"] == 1.0) == CoastSites.has_river(77, site), "%s: with or without a river" % land)
		check((facts[&"rocks"] == 1.0) if land == &"plain" else (facts[&"rocks"] >= 3.0), "%s: %d rocks" % [land, facts[&"rocks"]])
	# a region of build 117 has not changed: a few places of it, as they were (but many a tree has gone since, for bigger ones)
	for old: Array in OLD:
		var map := RegionGenerator.generate(77, 128, 4, old[0])
		check(hash(map.heights) == old[1] and hash(map.terrain) == old[2] and hash(_all_trees(map)) == old[3], "site %d looks as in build 117" % old[0])


func _all_trees(map: RegionMap) -> PackedInt32Array:
	var out := map.tree_cells.duplicate()
	out.append_array(map.thinned_cells)
	out.sort()
	return out


func _screen() -> void:
	var screen: Control = (load("res://src/ui/new_game_screen.gd") as GDScript).new()
	root.add_child(screen)
	await wait_frames(2)
	screen.set_seed(77)
	screen.open_map()
	var map: Control = screen._sites
	check(map != null and map.land() == &"plain", "opens at the land chosen so far")
	await _drawn(map)
	check(map.is_current() and map._pins.all(func(b: Button) -> bool: return b.visible), "five pins to choose from")
	var names: Array[String] = []
	for i: int in CoastChart.SITES:
		names.append(map.name_of(i))
		var at: Vector2 = map._pins[i].position + map._pins[i].size * 0.5
		check(Rect2(Vector2.ZERO, map.size).has_point(at), "pin %d is on the screen %s" % [i, at])
	check(names.all(func(n: String) -> bool: return names.count(n) == 1), "each with its own name: %s" % [names])
	check(map._texts.all(func(l: Label) -> bool: return l.text != ""), "the card tells about the place")
	map.pick(CoastSites.site_with(77, &"stony"))
	await _drawn(map)
	check(map._texts[1].text.contains("skał"), "a stony land: %s" % map._texts[1].text)
	map.chosen.emit(map.world_seed, map.land())
	await wait_frames(2)
	check(screen._sites == null and screen.setup.land == &"stony" and screen.setup.world_seed == 77, "the choice reaches the new game")
	check(screen._land.value == GameSetup.LANDS.find(&"stony"), "and its list")
	screen.open_map()
	map = screen._sites
	map.another_coast(4321)
	map.chosen.emit(map.world_seed, map.land())
	await wait_frames(2)
	check(screen.setup.world_seed == 4321 and screen.setup.land == &"stony" and screen._seed_edit.text == "4321", "another coast, the same kind of land")
	check(not screen.close_map(), "nothing left to close")
	screen.queue_free()
	await wait_frames(2)
	_gull()


func _drawn(map: Control) -> void:
	for i: int in 1500:
		if map.is_current():
			return
		await wait_frames(1)


func _gull() -> void:
	var gull: Control = (load("res://src/ui/cabin_gull.gd") as GDScript).new()
	gull.come_closer()
	_pass(gull, 1.0)
	check(gull.perch == 1 and not gull.stolen, "the gull comes nearer")
	gull.shoo()
	_pass(gull, 1.0)
	check(gull.perch == 0, "a tap sends it back")
	_pass(gull, 90.0)
	check(gull.stolen and gull.perch == 0, "but in the end the biscuit is gone")
	gull.free()


func _pass(gull: Control, seconds: float) -> void:
	for i: int in roundi(seconds * 20.0):
		gull._process(0.05)
