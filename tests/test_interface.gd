extends "res://tests/test_base.gd"
## The bars and the building chest: everything can be reached, has a picture and fits the screen.


func run() -> void:
	_groups()
	_pictures()
	_letters()
	await _on_screen()


func _defs() -> Node:
	return root.get_node("DefDatabase")


func _groups() -> void:
	var buildings: Dictionary[StringName, BuildingDef] = _defs().buildings
	var times: Dictionary[StringName, int] = {}
	for g: int in BuildBar.GROUPS.size():
		for id: StringName in BuildBar.buildings_of(g, buildings):
			times[id] = times.get(id, 0) + 1
	for id: StringName in buildings:
		check(times.get(id, 0) == 1, "%s is in exactly one group of the chest" % id)
	for kind: int in RoadSystem.Kind.values():
		if kind == RoadSystem.Kind.BRIDGE:
			continue  # comes by itself where a road crosses water
		var found := false
		for road: Array in BuildBar.ROADS:
			found = found or (road[0] == kind and not (road[6] as Array).is_empty())
		check(found, "road kind %d is in the chest" % kind)


func _pictures() -> void:
	for id: StringName in _defs().goods:
		check(UiTheme.icon("good_" + id) != null, "%s has a picture" % id)
	for id: StringName in _defs().buildings:
		check(UiTheme.icon("build_" + id) != null, "%s has a picture" % id)
	for road: Array in BuildBar.ROADS:
		check(UiTheme.icon(road[2]) != null, "%s has a picture" % road[1])


func _letters() -> void:
	for font: FontFile in [UiTheme.TEXT_FILE, UiTheme.TITLE_FILE]:
		for c: String in "ąćęłńóśźżĄĆĘŁŃÓŚŹŻ„”–—·×":
			check(font.has_char(c.unicode_at(0)), "%s has %s" % [font.get_font_name(), c])


func _on_screen() -> void:
	var setup: GameSetup = _defs().setup(&"normal")
	setup.world_seed = 1234
	(load("res://src/game/game_launch.gd") as GDScript).set("setup", setup)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 720)
	var game: Node = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.runner.clock.set_paused(true)
	game.saver.enabled = false
	var sim: Simulation = game.runner.simulation
	for good: StringName in _defs().goods:
		sim.stockpile.add(good, 1234)
	var bar: BuildBar = game.build_bar
	for wide: int in [1280, 1600]:
		root.size = Vector2i(wide, 720)
		await _frames(4)
		var screen := root.get_visible_rect()
		check(is_equal_approx(screen.size.x, wide), "screen %d (is %s)" % [wide, screen.size])
		_inside(game, screen, "closed, %d" % wide)
		for g: int in BuildBar.GROUPS.size():
			bar.open(g)
			await _frames(3)
			_inside(bar, screen, "group %d, %d" % [g, wide])
			check(bar.height() * bar._column.size.x <= screen.get_area() * 0.25, "group %d leaves the view free" % g)
			var all := bar._scroll.size.x >= bar._menu.size.x - 1.0
			check(all, "all cards of group %d are seen at once (%d)" % [g, wide])
		bar.close()
	root.size = Vector2i(1280, 720)
	await _frames(2)

	# one thing at a time
	game.stock_panel.toggle()
	await _frames(3)
	_inside(game.stock_panel, root.get_visible_rect(), "goods")
	bar.open(1)
	check(not game.stock_panel.visible, "the chest puts the list of goods away")
	game.population_panel.toggle()
	check(not bar.is_open(), "a panel closes the chest")
	game.population_panel.toggle()

	# a card starts placing, cancelling brings the chest back as it was
	bar.open(1)
	bar._cards[0].pressed.emit()
	check(game.build_tool.active() and not bar._column.visible, "a card starts placing")
	await _frames(3)
	_inside(bar, root.get_visible_rect(), "placing")
	game.build_tool.cancel()
	check(bar.is_open() and bar.group == 1, "the chest is back")
	bar.open(1)
	check(not bar.is_open(), "the same button closes the chest")

	# what cannot be paid is red
	bar.open(1)
	var all_wood: Dictionary[StringName, int] = {&"wood": sim.stockpile.amount(&"wood")}
	sim.stockpile.take_all(all_wood)
	check(bar._cards[0]._numbers[&"wood"].get_theme_color("font_color") == GoodsBar.RED, "missing wood is red")
	sim.stockpile.add(&"wood", 100)
	check(bar._cards[0]._numbers[&"wood"].get_theme_color("font_color") == UiTheme.INK, "enough wood is not")
	game.queue_free()
	await process_frame


## Every visible button lies on the screen, is big enough for a finger and does not cover another one of its row.
func _inside(node: Node, screen: Rect2, what: String) -> void:
	for b: Node in node.find_children("*", "Button", true, false):
		var button := b as Button
		if not button.is_visible_in_tree():
			continue
		var r := button.get_global_rect()
		var name_ := button.tooltip_text if button.tooltip_text else button.text
		check(screen.grow(1.0).encloses(r) or button is BuildCard, "%s: „%s” is on the screen (%s)" % [what, name_, r])
		check(minf(r.size.x, r.size.y) >= 44.0, "%s: „%s” is big enough (%s)" % [what, name_, r.size])
		for other: Node in button.get_parent().get_children():
			if other is Button and other != button and (other as Button).visible:
				check(not r.grow(-1.0).intersects((other as Button).get_global_rect()), "%s: „%s” is not covered" % [what, name_])


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
