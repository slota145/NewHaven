extends "res://tests/test_base.gd"
## The bars and the building chest: everything can be reached, has a picture and fits the screen.


func run() -> void:
	_groups()
	_pictures()
	_letters()
	_symbols()
	await _menu()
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
	for kind: int in WallSystem.Kind.values():
		check(BuildBar.ROADS.any(func(road: Array) -> bool: return road[0] == kind), "wall kind %d is in the chest" % kind)
	for road: Array in BuildBar.ROADS:
		for g: int in road[6] as Array:
			check(BuildBar.GROUPS[g][0] in (["castle"] if WallSystem.is_wall(road[0]) else ["road", "anchor"]), "%s lies among roads or piers" % road[1])
	for g: int in BuildBar.GROUPS.size():
		check(not BuildBar.buildings_of(g, buildings).is_empty() or BuildBar.ROADS.any(func(road: Array) -> bool: return g in road[6]), "„%s” is not empty" % BuildBar.GROUPS[g][1])


func _pictures() -> void:
	for id: StringName in _defs().goods:
		check(UiTheme.icon("good_" + id) != null, "%s has a picture" % id)
	for id: StringName in _defs().buildings:
		check(UiTheme.icon("build_" + id) != null, "%s has a picture" % id)
	for road: Array in BuildBar.ROADS:
		check(UiTheme.icon(road[2]) != null, "%s has a picture" % road[1])


## Every kind of news has a symbol that exists; what a player wrote stays plain text.
func _symbols() -> void:
	var text := FileAccess.get_file_as_string("res://src/ui/chronicle_text.gd")
	var kinds := RegEx.create_from_string("\\t\\t\"([a-z_]+)\"").search_all(text)
	check(kinds.size() > 20, "kinds of news: %d" % kinds.size())
	for k: RegExMatch in kinds:
		var symbol := ChronicleText.symbol(k.get_string(1))
		check(ResourceLoader.exists(UiTheme.PATH + "symbols/" + symbol + ".png"), "%s: %s" % [k.get_string(1), symbol])
	var r := UiTheme.lines(300)
	r.text = UiTheme.plain("Kuter [b]Foka[/b]")
	check(r.get_parsed_text() == "Kuter [b]Foka[/b]", "a name with brackets is shown as written")
	r.free()


func _menu() -> void:
	SoundSettings.file = "user://test_interface.cfg"
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var menu: Node = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	for wide: int in [1280, 1600]:
		root.size = Vector2i(wide, 720)
		menu._continue.visible = true
		menu._load.visible = true
		await _frames(3)
		var screen := root.get_visible_rect()
		_inside(menu, screen, "menu %d" % wide)
		check((menu._picture as Control).get_global_rect().grow(1.0).encloses(screen), "the picture fills the screen (%d)" % wide)
		check(screen.encloses(menu._paper.get_global_rect()) and not menu._paper.get_global_rect().intersects(menu._column.get_global_rect()), "the version is in its corner")
		check(menu._rounds.get_global_rect().position.y >= menu._column.get_global_rect().end.y, "round buttons below the planks")
	# music off and on again
	SoundSettings.set_volume(SoundSettings.MUSIC, 55)
	var music := menu._rounds.get_child(0) as Button
	music.pressed.emit()
	check(SoundSettings.volume(SoundSettings.MUSIC) == 0, "music off")
	music.pressed.emit()
	check(SoundSettings.volume(SoundSettings.MUSIC) == 55, "music as loud as before")
	menu.open_sound()
	await _frames(2)
	_inside(menu._screen, root.get_visible_rect(), "settings")
	menu._screen.test_pressed.emit()
	check(menu._screen is BenchmarkScreen, "the test is in the settings")
	menu._close_screen()
	var trial: Node = menu.open_trial()
	trial.plan = BattlePlan.new()
	for kind: StringName in [&"brig", &"galleon", &"schooner", &"gunboat", &"brig", &"brig", &"brig"]:
		trial.add(0, kind)
		trial.add(1, kind)
	check(trial.plan.ours.size() == BattlePlan.OURS and trial.plan.theirs.size() == BattlePlan.THEIRS and trial.plan.ours[0] == &"brig", "no more ships than there is room for")
	for wide: int in [1280, 1600]:
		root.size = Vector2i(wide, 720)
		await _frames(3)
		_inside(trial, root.get_visible_rect(), "trial battle %d" % wide)
	for i: int in 9:
		trial.remove(0, trial.plan.ours.size() - 1)
		if not trial.plan.theirs.is_empty():
			trial.remove(1, 0)
	check(trial.plan.ours.size() == 1 and trial.plan.theirs.is_empty(), "nobody else, but one of ours stays")
	menu._close_screen()
	menu.open_new_game()
	await _frames(3)
	check(root.get_visible_rect().encloses(menu._screen._start.get_global_rect()), "the start button is on the screen")
	menu.free()
	DirAccess.remove_absolute(SoundSettings.file)
	SoundSettings.file = "user://settings.cfg"
	# gulls: towards us, to the left, away, to the right; never on the sails
	check(MenuGulls.heading_of(Vector2(0, 1)) == 0 and MenuGulls.heading_of(Vector2(-1, 0)) == 4
		and MenuGulls.heading_of(Vector2(0, -1)) == 8 and MenuGulls.heading_of(Vector2(1, 0)) == 12, "gulls look where they fly")
	var hits := 0
	for i: int in MenuGulls.FLOCK.size():
		for t: int in 600:
			hits += 1 if MenuGulls.MAST.has_point(MenuGulls.place(i, t * 0.5)) else 0
	check(hits == 0, "no gull flies through the ship (%d)" % hits)


func _letters() -> void:
	for font: FontFile in [UiTheme.TEXT_FILE, UiTheme.TITLE_FILE]:
		for c: String in "ąćęłńóśźżĄĆĘŁŃÓŚŹŻ„”–—·×":
			check(font.has_char(c.unicode_at(0)), "%s has %s" % [font.get_font_name(), c])


## The governor walks: what belongs to the view from above is gone, the buttons for the thumbs are on the screen.
func _stroll(game: Node) -> void:
	SoundSettings.file = "user://test_stroll_ui.cfg"
	DirAccess.remove_absolute(SoundSettings.file)
	var mode: StrollMode = game.stroll
	mode.look = GovernorLook.read()
	game.build_bar.open(1)
	game.start_stroll()
	check(mode.on and mode.panel.visible and not game.build_bar.visible and not mode.controls.visible, "the first time the wardrobe is open")
	for wide: int in [1280, 1600]:
		root.size = Vector2i(wide, 720)
		for lady: bool in [true, false]:
			mode.look.female = lady
			mode.panel._changed()
			await _frames(3)
			_inside(mode.panel, root.get_visible_rect(), "wardrobe, %d" % wide)
			check(mode.panel.get_global_rect().position.y >= TimeBar.HEIGHT and mode.panel.size.x < wide * 0.4, "room for the figure (%s)" % mode.panel.get_global_rect())
	mode.panel.close()
	check(mode.controls.visible and GovernorLook.read().chosen, "then the way is free and the clothes are kept")
	for wide: int in [1280, 1600]:
		root.size = Vector2i(wide, 720)
		await _frames(2)
		var screen := root.get_visible_rect()
		mode.controls.offer("Usiądź", UiTheme.symbol("bench"))
		mode.controls.task("Ryby: 5. Zanieś: Magazyn portowy, 128 m", 1.0)
		await _frames(1)
		_inside(mode.controls.note_box(), screen, "the word on top, %d" % wide)
		check(mode.controls.note_box().get_global_rect().position.y >= TimeBar.HEIGHT, "under the top row")
		mode.controls.sail(true, true)
		mode.controls.manoeuvre(true)
		mode.controls.command(true)
		var five: Array[Array] = []
		for i: int in 5:
			five.append(["Niezatapialny Postrach Śledzi %d" % i, 1.0 - 0.2 * i, i == 0])
		mode.controls.show_fleet(five)
		await _frames(2)
		var bars := mode.controls.fleet_box()
		check(screen.grow(-20.0).encloses(bars) and not bars.intersects(mode.controls.note_box().get_global_rect()), "our ships beside the orders %s" % bars)
		check(mode.controls.knobs().all(func(k: Control) -> bool: return not k.get_global_rect().intersects(bars)), "nothing on top of them")
		check(mode.controls.knobs().all(func(k: Control) -> bool: return k.get_global_rect().get_center().distance_to(mode.controls._home()) > StrollControls.REACH + k.size.x * 0.5), "the joystick is free")
		var beside: Array[Rect2] = []
		for one: Control in mode.controls.knobs():
			var r := one.get_global_rect()
			check(screen.grow(-20.0).encloses(r) and not beside.any(func(o: Rect2) -> bool: return o.grow(4.0).intersects(r)), "at the helm: within the screen and apart (%s)" % r)
			beside.append(r)
		mode.controls.may_board(true)
		await _frames(2)
		beside.clear()
		for one: Control in mode.controls.knobs():
			var r := one.get_global_rect()
			check(screen.grow(-20.0).encloses(r) and not r.intersects(bars) and not beside.any(func(o: Rect2) -> bool: return o.grow(2.0).intersects(r)), "hooks as well (%s)" % r)
			beside.append(r)
		mode.controls.duel(true)
		mode.controls.offer("Puść liny", UiTheme.symbol("hook"))
		await _frames(2)
		beside.clear()
		for one: Control in mode.controls.knobs():
			var r := one.get_global_rect()
			check(screen.grow(-20.0).encloses(r) and minf(r.size.x, r.size.y) >= 60.0 and not beside.any(func(o: Rect2) -> bool: return o.grow(2.0).intersects(r)), "ladles: within the screen and apart (%s)" % r)
			beside.append(r)
		check(beside.size() == 5, "three to parry, one to strike, one to let go (%d)" % beside.size())
		mode.controls.duel(false)
		mode.controls.may_board(false)
		mode.controls.offer("")
		mode.controls.sail(false)
		mode.controls.command(false)
		var rects: Array[Rect2] = []
		for one: Control in mode.controls.knobs():
			for other: Rect2 in rects:
				check(not other.grow(4.0).intersects(one.get_global_rect()), "buttons apart")
			rects.append(one.get_global_rect())
		for one: Control in mode.controls.knobs():
			var r := one.get_global_rect()
			check(screen.grow(-20.0).encloses(r) and minf(r.size.x, r.size.y) >= 60.0, "a button for the thumb (%s)" % r)
			check(r.position.x > screen.size.x * 0.75 and r.position.y > TimeBar.HEIGHT + 20.0, "within reach of the right hand")
	root.size = Vector2i(1280, 720)
	await _frames(2)
	# two fingers: one leads, the other one waves and turns the look
	var c := mode.controls
	c._down(0, c._home())
	c._drag(0, c._home() + Vector2(0, -40))
	check(c.stick.y > 0.4 and not c.run, "the thumb leads (%s)" % c.stick)
	c._drag(0, c._home() + Vector2(0, -120))
	check(c.stick.y > 0.95 and c.run, "to the rim: running")
	var hand := c.knobs()[0].get_global_rect().get_center()
	c._down(1, hand)
	c._up(1, hand, false)
	check(mode.figure.waves() and c.stick.y > 0.95, "waves while walking")
	var yaw: float = game.rig.yaw
	c._down(1, Vector2(700, 300))
	c._drag(1, Vector2(720, 300))
	c._drag(1, Vector2(800, 300))
	check(absf(wrapf(game.rig.yaw - yaw, -PI, PI)) > 0.2 and c.run, "a second finger turns the look")
	c._up(1, Vector2(800, 300), false)
	c._up(0, c._home(), false)
	check(c.stick == Vector2.ZERO, "stands still")
	game._back()
	check(not mode.on and game.build_bar.visible and not c.visible, "Esc: up again")
	DirAccess.remove_absolute(SoundSettings.file)
	SoundSettings.file = "user://settings.cfg"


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
		# the plank with the forms of a tower
		game.road_tool.start(WallSystem.Kind.TOWER)
		await _frames(4)
		_inside(bar, screen, "tower, %d" % wide)
		check(bar._towers.is_visible_in_tree() and bar._placing.size.x * bar._placing.size.y <= screen.get_area() * 0.25, "the forms of a tower leave the view free")
		game.road_tool.start(WallSystem.Kind.GATE)
		await _frames(4)
		_inside(bar, screen, "gate, %d" % wide)
		check(bar._gates.is_visible_in_tree() and not bar._towers.is_visible_in_tree() and bar._placing.size.x * bar._placing.size.y <= screen.get_area() * 0.25, "the forms of a gate leave the view free")
		game.road_tool.cancel()
		await _frames(2)
	root.size = Vector2i(1280, 720)
	await _frames(2)

	await _stroll(game)

	# one thing at a time
	game.stock_panel.toggle()
	await _frames(3)
	_inside(game.stock_panel, root.get_visible_rect(), "goods")
	bar.open(1)
	check(not game.stock_panel.visible, "the chest puts the list of goods away")
	game.population_panel.toggle()
	check(not bar.is_open(), "a panel closes the chest")
	game.population_panel.toggle()

	# the board of letters: the longest ones fit, sealed, opened and accepted, also on a wide phone
	var letters: LettersPanel = game.letters_panel
	var ids: Array = _defs().letters.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return _defs().letters[a].text.length() > _defs().letters[b].text.length())
	letters.toggle()
	for wide: int in [1280, 1600]:
		root.size = Vector2i(wide, 720)
		for part: int in ceili(ids.size() / 3.0):
			sim.letters.list.clear()
			for id: StringName in ids.slice(part * 3, part * 3 + 3):
				sim.letters._write(sim.letter_defs[id])
			for state: int in Letter.State.values():
				for l: Letter in sim.letters.list:
					l.state = state as Letter.State
				await _frames(2)
				_inside(letters, root.get_visible_rect(), "letters %d, %d, %d" % [part, state, wide])
				for place: Control in letters._places:
					check(place.get_child(0).get_combined_minimum_size().y <= LettersPanel.PLACE.y + 0.5, "the letter fits its place (%s %s %d)" % [letters._shown, place.get_child(0).get_combined_minimum_size(), state])
	check(not game.stock_panel.visible and letters.visible, "the board is alone")
	for l: Letter in sim.letters.list.duplicate():
		sim.letters.drop(l.id)
	sim.letters.thanked = &"king_first"
	await _frames(2)
	_inside(letters, root.get_visible_rect(), "an empty board")
	var post := Boat.new()
	post.id = 950
	post.kind = &"caravel"
	post.name = "Poczta Pantoflowa XX"
	post.track = PackedInt32Array([0, 6000, 6000, 0, 100, 6000, 6000, 0])
	sim.fleet.boats[post.id] = post
	for phase: int in [Boat.Phase.REST, Boat.Phase.SAIL, Boat.Phase.MOORED, Boat.Phase.VOYAGE, Boat.Phase.AWAY]:
		post.phase = phase as Boat.Phase
		await _frames(2)
		check(LettersPanel.mail_text(sim) != "", "the mail ship is reported")
		_inside(letters, root.get_visible_rect(), "the mail ship %d" % phase)
		for place: Control in letters._places:
			check(place.get_child(0).get_combined_minimum_size().y <= LettersPanel.PLACE.y + 0.5, "the report fits its place")
	sim.fleet.boats.clear()
	bar.open(1)
	check(not letters.visible, "the chest puts the board away")
	bar.close()
	root.size = Vector2i(1280, 720)
	await _frames(2)

	# the ship workshop: every kind of ship, every tab, dressed, too dear and ordered
	var shop: ShipWorkshopPanel = game.workshop_panel
	shop.open()
	check(not shop.visible, "no ships, no workshop")
	var number := 500
	for kind: StringName in [&"cutter", &"schooner", &"gunboat", &"caravel", &"cog", &"brig", &"galleon", &"corvette", &"frigate", &"yacht", &"fluyt", &"carrack", &"liner"]:
		var ship := Boat.new()
		number += 1
		ship.id = number
		ship.kind = kind
		ship.name = "Najdłuższa Nazwa Portu"
		ship.phase = Boat.Phase.AWAY
		ship.back_tick = 1 << 40
		ship.add_key(sim.tick, Vector2(sim.region.size * 0.5, sim.region.size + 400.0), 0.0)
		sim.fleet.boats[ship.id] = ship
	for wide: int in [1280, 1600]:
		root.size = Vector2i(wide, 720)
		for id: int in range(501, 514):
			shop.open(id)
			for slot: StringName in ShipDress.SLOTS:
				shop.show_slot(slot)
				check(shop._cards.get_child_count() == (ShipDress.OPTIONS[slot] as Array).size() + 1, "all of %s are there" % slot)
				shop.pick(ShipDress.OPTIONS[slot][-1])
				await _frames(2)
				_inside(shop, root.get_visible_rect(), "workshop %d %s, %d" % [id, slot, wide])
			check(not shop._order.disabled, "it can be ordered")
			shop._back.pressed.emit()
			check(shop.trying.is_empty() and shop._order.disabled, "and put back")
	shop.pick(&"sun_board")
	shop._order.pressed.emit()
	sim.step()
	await _frames(2)
	check(sim.fleet.boats[513].wish == ({&"carving": &"sun_board"} as Dictionary[StringName, StringName]) and shop._order.disabled, "ordered")
	shop._other(1)
	check(shop.boat_id == 501, "the next ship")
	shop.hide()
	sim.fleet.boats.clear()
	root.size = Vector2i(1280, 720)
	await _frames(2)

	# the king's board: every wish, at the helm and from the quay, and what he writes afterwards
	var wishes: CommissionsPanel = game.commissions_panel
	for wide: int in [1280, 1600]:
		root.size = Vector2i(wide, 720)
		for id: StringName in sim.commission_defs:
			var c: CommissionDef = sim.commission_defs[id]
			sim.commissions.list[c.level - 1] = id
			wishes.open(true)
			await _frames(2)
			_inside(wishes, root.get_visible_rect(), "wish %s" % id)
			for place: Control in wishes._places:
				check(place.get_child(0).get_combined_minimum_size().y <= CommissionsPanel.PLACE.y + 0.5, "%s fits its parchment (%d)" % [id, place.get_child(0).get_combined_minimum_size().y])
			wishes.hide()
			check(CommissionsPanel.whom(c, 4).length() < 44 and CommissionsPanel.whom(c, 0).length() < 60, "whom: %s" % CommissionsPanel.whom(c, 4))
			for won: bool in [true, false]:
				game.king_panel.show_letter(c, won, won)
				await _frames(3)
				_inside(game.king_panel.paper, root.get_visible_rect(), "the king about %s" % id)
				check(game.king_panel.paper.size.y < 480.0 and absf(game.king_panel.paper.get_global_rect().get_center().x - root.get_visible_rect().size.x * 0.5) < 2.0, "in the middle %s" % game.king_panel.paper.get_global_rect())
			game.king_panel.hide()
	# at the helm, with six ships that could come along
	var bay := RegionShape.of(sim.region).bay_x
	for i: int in 7:
		var boat := Boat.new()
		boat.id = 700 + i
		boat.kind = &"brig"
		boat.name = ["Mewa", "Niezatapialny Postrach Śledzi", "Gruba Wanda", "Kapitan Naleśnik", "Złota Łyżka", "Piąte Koło", "Ostatni"][i]
		boat.guns = sim.gunnery.guns_of(boat)
		boat.powder = 2
		boat.phase = Boat.Phase.MOORED if i else Boat.Phase.HELM
		boat.add_key(sim.tick, Vector2(bay, sim.region.size - 6.0), 0.0)
		sim.fleet.boats[boat.id] = boat
	sim.governor.helm.aboard = 700
	sim.weather.forced = 0.0
	if not sim.gunnery.may_go_out(sim.fleet.boats[700]):
		sim.step()
	for wide: int in [1280, 1600]:
		root.size = Vector2i(wide, 720)
		wishes.open(true)
		await _frames(3)
		check(wishes._fleet.get_child_count() == 7 and wishes._with.size() == CommissionsPanel.MATES, "six to choose from, four sail (%d)" % wishes._fleet.get_child_count())
		_inside(wishes, root.get_visible_rect(), "the board with a fleet")
	var before := wishes._with.size()
	(wishes._fleet.get_child(1) as Button).pressed.emit()
	await _frames(2)
	check(wishes._with.size() == before - 1, "this one stays at home")
	wishes.hide()
	sim.governor.helm.aboard = 0
	for i: int in 7:
		sim.fleet.boats.erase(700 + i)
	wishes.open()
	letters.toggle()
	await _frames(2)
	check(not wishes.visible and letters.visible, "letters take its place")
	letters.toggle()
	root.size = Vector2i(1280, 720)
	await _frames(2)

	# merchants from far away: every one of them, with three offers in every state
	var guests := sim.fleet.guests
	var visit := Boat.new()
	visit.id = 960
	visit.name = "Obcy"
	visit.track = PackedInt32Array([0, 6000, 6000, 0, 100, 6000, 6000, 0])
	for id: StringName in sim.merchant_defs:
		var who: MerchantDef = sim.merchant_defs[id]
		visit.kind = who.ship
		sim.fleet.boats[visit.id] = visit
		guests.merchant = id
		guests.boat_id = visit.id
		guests.offers.clear()
		for i: int in 3:
			var o := SeaGuests.Offer.new()
			o.give = who.wants[i]
			o.n = 40
			o.get_good = who.gives if i < 2 else Letters.GOLD
			o.m = 12
			o.bargain = i == 1
			guests.offers.append(o)
		if not game.guest_panel.visible:
			game.build_tool.boat_tapped.emit(visit.id)
		for state: int in 5:
			visit.phase = Boat.Phase.SAIL if state == 0 else Boat.Phase.MOORED
			guests.offers[0].taken = state >= 2
			guests.offers[0].loaded = 40 if state >= 3 else 12
			guests.leaving = state == 4
			await _frames(3)
			check(game.guest_panel.visible, "the merchant can be talked to")
			_inside(game.guest_panel, root.get_visible_rect(), "%s %d" % [id, state])
			check(game.guest_panel.get_global_rect().end.y <= 625.0, "above the building bar %s" % game.guest_panel.get_global_rect())
	sim.fleet.boats.clear()
	guests.merchant = &""
	guests.boat_id = 0
	guests.offers.clear()
	guests.leaving = false
	await _frames(3)
	check(not game.guest_panel.visible, "no guest, no panel")

	# the Book of Privileges: every page in every state fits
	var book: BookPanel = game.book_panel
	letters.toggle()
	letters.book_pressed.emit()
	check(book.visible and not letters.visible, "the book takes the place of the letters")
	var free := sim.setup.free_building
	sim.setup.free_building = false
	for wide: int in [1280, 1600]:
		root.size = Vector2i(wide, 720)
		for id: StringName in _defs().privileges:
			var page: PrivilegeDef = _defs().privileges[id]
			for state: int in (1 if page.planned else 5):
				sim.privileges.from_dict({})
				# closed or open, being sent, another one being sent, granted
				if state > 0:
					for other: StringName in page.needs:
						sim.privileges.grant(other)
				if state == 2:
					sim.privileges.choose(id)
				elif state == 3:
					sim.privileges.choose(&"big_fields" if id != &"big_fields" else &"deep_harbour")
				elif state == 4:
					sim.privileges.grant(id)
				book.turn(page.tab, id)
				await _frames(2)
				check(book.shown == id, "%s is shown" % id)
				_inside(book, root.get_visible_rect(), "book %s, %d, %d" % [id, state, wide])
				check(book._page.get_combined_minimum_size().y <= BookPanel.RIGHT.size.y + 0.5, "%s fits the page (%d: %s)" % [id, state, book._page.get_combined_minimum_size()])
				for medal: Control in book._tree.get_children():
					var name_of := medal.get_child(medal.get_child_count() - 1) as Label
					check(name_of.get_line_count() <= 2 and medal.position.y + medal.size.y <= BookPanel.LEFT.end.y, "the name fits: %s" % name_of.text)
	sim.privileges.from_dict({})
	sim.setup.free_building = free
	bar.open(1)
	check(not book.visible, "the chest closes the book")
	bar.close()
	root.size = Vector2i(1280, 720)
	await _frames(2)

	# selling overseas: with no ship, with ships in every state, with every good
	var trade: TradePanel = game.trade_panel
	game.port_panel.trade_wanted.emit()
	check(trade.visible and not game.port_panel.visible, "the harbour opens the trade")
	for wide: int in [1280, 1600]:
		root.size = Vector2i(wide, 720)
		sim.fleet.boats.clear()
		sim.fleet.trade.known = sim.fleet.trade.season() + (1 if wide == 1280 else 0)
		await _frames(3)
		_inside(trade, root.get_visible_rect(), "trade without a ship %d" % wide)
		for id: StringName in trade._cards:
			trade.choose(id)
			trade._toggle.pressed.emit()
			sim.apply_commands()
			await _frames(1)
			check(sim.fleet.trade.sale.has(id), "%s goes up for sale" % id)
			_inside(trade, root.get_visible_rect(), "trade in %s" % id)
		for n: int in 4:
			var boat := Boat.new()
			boat.id = 900 + n
			boat.kind = &"cog"
			boat.name = "Pani Kasztelanowa %d" % n
			boat.track = PackedInt32Array([0, 6000, 6000, 0, 100, 6000, 6000, 0])
			sim.fleet.boats[boat.id] = boat
			for phase: int in [Boat.Phase.SAIL, Boat.Phase.MOORED, Boat.Phase.VOYAGE, Boat.Phase.AWAY]:
				for cargo: Dictionary[StringName, int] in [{} as Dictionary[StringName, int], {&"gold": 30} as Dictionary[StringName, int],
						{&"bread": 8, &"fish": 8, &"wool": 8, &"shoes": 8, &"stone": 8, &"planks": 8} as Dictionary[StringName, int]]:
					boat.phase = phase as Boat.Phase
					boat.cargo = cargo
					await _frames(2)
					_inside(trade, root.get_visible_rect(), "trade with %d ships %d %s" % [n + 1, phase, cargo])
		for id: StringName in trade._cards:
			sim.fleet.trade.set_sale(id, false, 0)
		# the board of the harbour with more ships than fit
		var board: BoardPanel = game.board_panel
		for n: int in 9:
			var one := Boat.new()
			one.id = 950 + n
			one.kind = [&"cutter", &"caravel", &"galleon"][n % 3]
			one.name = "Jego Wysokość Wiatr Północny %d" % n
			one.phase = [Boat.Phase.OUT, Boat.Phase.AWAY, Boat.Phase.MOORED][n % 3]
			one.back_tick = sim.tick + 3000
			one.track = PackedInt32Array([0, 6000, 6000, 0, 100, 6000, 6000, 0])
			sim.fleet.boats[one.id] = one
		for who: StringName in [&"", &"garden", &"north"]:
			sim.fleet.guests.expected = who if sim.merchant_defs.has(who) else &""
			board.open()
			check(board.visible and not trade.visible, "the board takes the middle")
			await _frames(3)
			check(root.get_visible_rect().encloses(board.get_global_rect()), "a long list scrolls, the board stays on the screen %s" % board.get_global_rect())
		for n: int in 6:
			sim.fleet.boats.erase(953 + n)
		await _frames(3)
		_inside(board, root.get_visible_rect(), "the board with a few ships")
		board.hide()
		sim.fleet.guests.expected = &""
	sim.fleet.boats.clear()
	bar.open(1)
	check(not trade.visible, "the chest puts the trade away")
	bar.close()
	root.size = Vector2i(1280, 720)
	await _frames(2)

	# the panels of all buildings stay between the top row and the edge, whatever they have to say
	var spot := 0
	for id: StringName in _defs().buildings:
		var def: BuildingDef = _defs().buildings[id]
		if def.field or def.slip or def.pit:
			continue
		spot = 0
		while spot < 128 * 128 and sim.buildings.check(id, Vector2i(spot % 128, floori(spot / 128.0)), 0) != BuildingSystem.Problem.NONE:
			spot += 3
		if spot >= 128 * 128:
			continue
		var made := sim.buildings.place(id, Vector2i(spot % 128, floori(spot / 128.0)), 0)
		for done: bool in [false, true]:
			if done:
				var b: Building = sim.buildings.buildings[made]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": made}})
			game.build_tool.selected.emit(made)
			await _frames(4)
			var panel: Control = game.find_children("*", "BuildingPanel", true, false)[0]
			check(root.get_visible_rect().encloses(panel.get_global_rect()) and panel.position.y >= TimeBar.HEIGHT, "panel of %s fits %s" % [id, panel.get_global_rect()])
	game.build_tool.selected.emit(0)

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
