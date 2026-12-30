extends "res://tests/test_base.gd"
## Idle gestures, chats and speech bubbles: the texts, who says what when, and that they stay few.


func run() -> void:
	SoundSettings.file = "user://test_talk.cfg"
	DirAccess.remove_absolute(SoundSettings.file)
	TalkSettings.forget()
	_lines()
	_gestures()
	var sim := _sim()
	_situations(sim)
	_memory(sim)
	_company()
	_settings()
	await _bubbles()
	DirAccess.remove_absolute(SoundSettings.file)
	TalkSettings.forget()


func _sim(families := 8) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.population.add_settlers(families, 1)
	sim.stockpile.add(&"bread", 2000)
	return sim


func _lines() -> void:
	var seen: Dictionary[String, bool] = {}
	var names: Dictionary[String, String] = {"osada": "Nowa Przystań", "statek": "Złota Mewa", "kuter": "Niezatapialny 2",
		"maz_zona": "Małgorzata", "dziecko": "Bartłomiej", "rodzina": "Zduń",
		"gub": "pani gubernator", "Gub": "Pani gubernator", "kto": "pani gubernator", "Kto": "Pani gubernator", "pan": "pani", "pana": "panią", "panu": "pani"}
	var bad: Array[String] = []
	var twice: Array[String] = []
	var all: Array[String] = []
	for tag: StringName in SpeechLines.LINES:
		for line: String in SpeechLines.LINES[tag]:
			all.append(line)
	for tag: StringName in SpeechLines.TALKS:
		for pair: Array in SpeechLines.TALKS[tag]:
			if pair.size() != 2:
				bad.append(str(pair))
			for line: String in pair:
				all.append(line)
	for line: String in all:
		if seen.has(line):
			twice.append(line)
		seen[line] = true
		for female: bool in [false, true]:
			var said := SpeechLines.spoken(line, female, names)
			if said.length() > 95 or said.length() < 3 or said.contains("[") or said.contains("{") or said.contains("|"):
				bad.append(said)
	check(all.size() > 180, "plenty to say: %d lines" % all.size())
	check(bad.is_empty(), "every line fits a bubble and fills in: %s" % [bad])
	check(twice.is_empty(), "no line is there twice: %s" % [twice])
	check(SpeechLines.spoken("Zrobił[em|am]. Pierwsz[y|a]!", true) == "Zrobiłam. Pierwsza!", "a woman speaks as a woman")
	check(SpeechLines.spoken("Zrobił[em|am]. Zjadł[|a]bym.", false) == "Zrobiłem. Zjadłbym.", "a man speaks as a man")
	for id: StringName in PersonMeshes.TRADES:
		if not (SpeechLines.LINES.has(id) and SpeechLines.TRADES.has(id)):
			check(false, "trade %s has words and a name" % id)
	check(SpeechLines.LINES.has(&"bakery"), "every trade has its own words and name")


func _gestures() -> void:
	var c := Citizen.new()
	c.id = 7
	c.stage = Citizen.Stage.ADULT
	var kinds: Dictionary[int, bool] = {}
	var still := 0
	var jumps := 0
	var before := 0.0
	for i: int in 6000:
		var pose := Idling.pose(c, i * 0.1, 0, 12)
		if pose == 0.0:
			still += 1
		else:
			kinds[floori(pose * 0.5) * 2] = true
			if before == 0.0 and pose - floorf(pose * 0.5) * 2.0 > 0.1:
				jumps += 1
		before = pose
	check(Idling.pose(c, 0.3, 0, 12) == 0.0, "nobody starts a gesture the moment they stop")
	check(kinds.size() == 5, "all gestures come up: %s" % [kinds.keys()])
	check(still > 1800 and still < 5000, "with pauses between them: %d of 6000 still" % still)
	check(jumps == 0, "gestures begin at their beginning")
	var child := Citizen.new()
	child.stage = Citizen.Stage.CHILD
	check(Idling.HOP in Idling.choices(child, 1, 12) and Idling.COLD in Idling.choices(child, 3, 12), "children hop")
	check(Idling.COLD in Idling.choices(c, 3, 12) and not Idling.COLD in Idling.choices(c, 1, 12), "they feel cold only in winter")
	var a := Idling.chat_pose(3, 9, 5.0)
	var b := Idling.chat_pose(9, 3, 5.0)
	check((a < Idling.LISTEN) != (b < Idling.LISTEN), "one talks while the other listens")
	check(CitizensView._tool_of(c, &"woodcutter", 84.5) == &"axe_back", "tools stay where they are during a gesture")


func _situations(sim: Simulation) -> void:
	var chatter := Chatter.new(sim)
	var c: Citizen = sim.population.citizens.values()[0]
	while sim.calendar.minute_of_day(sim.tick) != 12 * 60:
		sim.step()
	check(chatter.situations(c).has(&"no_home"), "without a house they talk about it")
	var home := sim.population.households[c.household_id]
	check(not chatter.situations(c).has(&"hungry"), "nobody complains when there is food")
	home.hungry_days = 2
	check(chatter.situations(c).has(&"hungry"), "the hungry say so")
	home.hungry_days = 0
	check(not chatter.situations(c).has(&"built"), "no news yet")
	chatter.hear_news({"k": "built"})
	check(chatter.situations(c).has(&"built"), "a new building is talked about")
	chatter.pass_time(60.0)
	check(not chatter.situations(c).has(&"built"), "but not for ever")
	check(not chatter.situations(c).has(&"ship_here") and not chatter.situations(c).has(&"boat_name"), "nobody speaks of ships that are not there")
	c.act = Citizen.Act.HOME
	c.walk = null
	while sim.calendar.minute_of_day(sim.tick) != 23 * 60:
		sim.step()
	c.act = Citizen.Act.HOME
	c.walk = null
	check(chatter.situations(c).keys() == [&"asleep"], "asleep they only dream")
	check(chatter.line(c, 5) in SpeechLines.LINES[&"asleep"], "even when tapped again and again")


func _memory(sim: Simulation) -> void:
	var chatter := Chatter.new(sim)
	chatter.random.seed = 5
	while sim.calendar.minute_of_day(sim.tick) != 13 * 60:
		sim.step()
	var people := sim.population.citizens.values()
	var last: Dictionary[String, int] = {}
	var close := 0
	var to_player := 0
	var gap := 1000
	var last_fourth := -1000
	var empty := 0
	for i: int in 600:
		var c: Citizen = people[i % people.size()]
		chatter.pass_time(7.0)
		var text := chatter.line(c)
		if text == "":
			empty += 1
			continue
		if last.has(text) and i - last[text] < 20:
			close += 1
		last[text] = i
		if text in SpeechLines.LINES[&"fourth"]:
			to_player += 1
			gap = mini(gap, i - last_fourth)
			last_fourth = i
	check(close == 0, "nothing is said again soon")
	check(empty < 300, "there is something to say: %d of 600 silent" % empty)
	check(to_player <= 15 and gap >= 25, "words to the player are rare: %d, at least %d apart" % [to_player, gap])
	var answers := 0
	for i: int in 12:
		if chatter.line(people[0], i + 1) != "":
			answers += 1
	check(answers == 12, "whoever is tapped always answers")
	check(chatter.title(people[0]).begins_with((people[0] as Citizen).full_name()), "and is introduced")


## Two at a time chat; never a crowd.
func _company() -> void:
	var sim := _sim(14)
	var pairs := 0
	var crowds := 0
	for i: int in 3 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		if i % 10:
			continue
		var cells: Array[Vector2i] = []
		for c: Citizen in sim.population.citizens.values():
			if c.walk == null and (c.act == Citizen.Act.STROLL or c.act == Citizen.Act.BREAK):
				@warning_ignore("integer_division")
				cells.append(Vector2i(c.cell % sim.region.size, c.cell / sim.region.size))
		for k: int in cells.size():
			var near := 0
			for n: int in cells.size():
				var d := cells[k] - cells[n]
				near += 1 if n != k and absi(d.x) + absi(d.y) == 1 else 0
			pairs += 1 if near == 1 else 0
			crowds += 1 if near > 2 else 0
	check(pairs > 40, "people meet to talk: %d times" % pairs)
	@warning_ignore("integer_division")
	check(crowds < pairs / 10 + 1, "but hardly ever more than three: %d" % crowds)


func _settings() -> void:
	check(TalkSettings.mode() == TalkSettings.Mode.OFTEN, "they talk often at first")
	SoundSettings.set_volume(SoundSettings.MUSIC, 35)
	SoundSettings.save()
	TalkSettings.set_mode(TalkSettings.Mode.TAP_ONLY)
	SoundSettings.save()
	TalkSettings.forget()
	check(TalkSettings.mode() == TalkSettings.Mode.TAP_ONLY, "the choice is kept")
	var config := ConfigFile.new()
	config.load(SoundSettings.file)
	check(int(config.get_value("sound", "Music", 0)) == 35, "and the volumes beside it")
	TalkSettings.set_mode(TalkSettings.Mode.OFTEN)


func _bubbles() -> void:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234  # the same place every time
	(load("res://src/game/game_launch.gd") as GDScript).set("setup", setup)
	var game: Node = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await wait_frames(3)
	var sim: Simulation = game.runner.simulation
	while sim.calendar.minute_of_day(sim.tick) != 10 * 60:
		sim.step()
	game.runner.clock.set_paused(true)
	var speech: SpeechBubbles = game.speech
	var view: CitizensView = game.citizens_view
	for k: int in 200:
		var outside := 0
		for c: Citizen in sim.population.citizens.values():
			outside += 1 if c.outside() and c.walk == null else 0
		if outside:
			break
		sim.step()
	await wait_frames(2)
	check(not view.heads.is_empty(), "the view knows where the people are")
	var id: int = view.heads.keys()[0]
	var head := view.heads[id]
	game.rig.target = Vector3(head.x, 0.0, head.z)
	game.rig.distance = 14.0
	game.rig.move(0.0, 0.0)
	await wait_frames(3)
	var camera: Camera3D = game.rig.camera
	var found := view.person_at(camera.unproject_position(view.heads[id] - Vector3(0, 0.5, 0)), camera)
	check(found != 0, "a tap finds somebody")
	check(view.person_at(Vector2(-500, -500), camera) == 0, "a tap elsewhere nobody")
	game.build_tool.person_tapped.emit(id)
	await wait_frames(2)
	check(speech.bubbles.size() == 1 and speech.bubbles[0].who == id, "the tapped one speaks, also in a pause")
	speech.poke(id)
	check(speech.bubbles.size() == 1, "one bubble for each person")
	for back: float in [0.0, 5.0, 7.0]:
		# also high up in the picture
		game.rig.target = Vector3(head.x, 0.0, head.z + back)
		game.rig.move(0.0, 0.0)
		await wait_frames(3)
		speech._update(speech.bubbles[0], 0.0)
		var b := speech.bubbles[0]
		var face := camera.unproject_position(view.heads[id] - Vector3(0, 0.25, 0))
		check(not b.node.visible or not Rect2(b.node.position, b.body.size).has_point(face), "the bubble does not cover the one who speaks (%d m)" % back)
	speech._process(20.0)
	check(speech.bubbles.is_empty(), "it goes away")
	for i: int in 60:
		speech._process(1.0)
	check(speech.bubbles.is_empty(), "nobody starts to talk in a pause")
	# the camera back on the people: only those in the picture talk
	game.rig.target = Vector3(head.x, 0.0, head.z)
	game.rig.distance = 24.0
	game.rig.move(0.0, 0.0)
	game.rig.snap()
	await wait_frames(2)
	game.runner.clock.set_paused(false)
	var most := 0
	var said := speech.chatter.said
	for i: int in 200:
		speech._process(0.5)
		most = maxi(most, speech.bubbles.size())
	check(speech.chatter.said > said and most <= SpeechBubbles.MAX_OWN + 1, "they talk by themselves, %d lines, at most %d at once" % [speech.chatter.said - said, most])
	TalkSettings.set_mode(TalkSettings.Mode.TAP_ONLY)
	speech._process(30.0)
	speech._process(30.0)
	said = speech.chatter.said
	for i: int in 100:
		speech._process(1.0)
	check(speech.chatter.said == said, "silent when the player wants it")
	TalkSettings.set_mode(TalkSettings.Mode.OFTEN)
	# one asks, the other answers
	if view.heads.size() > 1:
		var other: int = view.heads.keys()[1]
		var b := speech.say(id, "Pytanie?")
		b.next_who = other
		b.next_text = "Odpowiedź!"
		speech.silent = false
		speech._process(10.0)
		check(speech.bubbles.any(func(x: SpeechBubbles.Bubble) -> bool: return x.who == other), "the other one answers")
	game.queue_free()
	await wait_frames(2)
