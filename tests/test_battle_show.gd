extends "res://tests/test_base.gd"
## What makes a battle a show: ships have weight, the bow throws water, time slows down for a falling mast, and the music follows the fight.


func run() -> void:
	_weight()
	_spray()
	_sea_waits()
	await _music()
	await _in_battle()


## Steps of a phone that is fast or slow.
func _weight() -> void:
	var peaks: Dictionary[float, float] = {}
	for half: float in [6.0, 11.0, 16.4]:
		for fps: float in [60.0, 20.0]:
			var s := ShipSway.new(half)
			var most := 0.0
			for i: int in int(fps * 12.0):
				if i % int(fps * 0.3) == 0 and i < fps * 2.4:
					s.bang(1, 8)
				s.step(1.0 / fps, 0.0, 0.0, 0.0)
				most = maxf(most, s.roll)
			check(most > 0.03 and most < ShipSway.MOST, "a broadside throws it over by %.1f° (%.0f m, %.0f fps)" % [rad_to_deg(most), half * 2, fps])
			check(absf(s.roll) < 0.006, "and it comes to rest again (%.3f)" % s.roll)
			if fps == 60.0:
				peaks[half] = most
	check(peaks[6.0] > peaks[16.4] * 1.2, "a small one more than a big one")
	var turning := ShipSway.new(11.0)
	for i: int in 200:
		turning.step(0.033, 6.0, 0.4, 0.0)
	check(turning.roll > 0.08 and turning.roll < 0.15, "in a turn towards +x that side comes up (%.2f)" % turning.roll)
	var holed := ShipSway.new(11.0)
	for i: int in 200:
		holed.step(0.033, 0.0, 0.0, 1.0)
	check(holed.roll < -0.03, "a side full of holes lies deeper")
	var wild := ShipSway.new(6.0)
	for i: int in 300:
		wild.hit(1 if i % 7 < 4 else -1, 1.0, true)
		wild.step(0.2, 6.0, 0.5, 0.0)
		check_quietly(absf(wild.roll) <= ShipSway.MOST and absf(wild.pitch) <= ShipSway.PITCH)
	check(_quiet_ok, "whatever happens, the sea stays outside")


var _quiet_ok := true


func check_quietly(ok: bool) -> void:
	_quiet_ok = _quiet_ok and ok


func _spray() -> void:
	var s := BowSpray.new()
	s.setup()
	var most := 0
	for i: int in 400:
		var t := i / 30.0
		s.plough(1, Transform3D(Basis(), Vector3(0, sin(t * 2.0) * 0.8, t * 6.0)), 9.0, 3.0, 6.0, 0.0, 1.0 / 30.0)
		s.step(1.0 / 30.0, 0.0)
		most = maxi(most, s.drops.size())
	check(most > 20 and most <= BowSpray.MOST, "a fast bow throws water: %d cubes" % most)
	for i: int in 200:
		s.plough(1, Transform3D.IDENTITY, 9.0, 3.0, 0.5, 0.0, 1.0 / 30.0)
		s.step(1.0 / 30.0, 0.0)
	check(s.drops.is_empty(), "a slow one does not")
	s.free()


func _sea_waits() -> void:
	var before := Waves.clock()
	Waves.hold(2.0)
	check(Waves.clock() < before - 1.9, "the sea can wait")
	Waves.hold(-2.0)


func _music() -> void:
	var m := BattleMusic.new()
	root.add_child(m)
	await process_frame
	check(m.silent(), "no battle, no music")
	m.feel(BattleMusic.Mood.NEAR)
	check(m.playing in SoundBook.NEAR_BATTLE, "something creeps up")
	m.feel(BattleMusic.Mood.FIGHT)
	var first := m.playing
	check(first in SoundBook.BATTLE, "then the orchestra")
	m.feel(BattleMusic.Mood.FIGHT)
	check(m.playing == first, "which does not begin again with every broadside")
	var all: Array[String] = []
	for i: int in 4:
		m._begin(0.1)
		all.append(m.playing)
	check(SoundBook.BATTLE.all(func(s: String) -> bool: return s in all), "one after the other, all of them")
	m.feel(BattleMusic.Mood.WON)
	check(m.playing == SoundBook.VICTORY, "a fanfare")
	m.feel(BattleMusic.Mood.NONE)
	for i: int in 40:
		m._process(0.1)
	check(m.silent(), "and quiet at home")
	m.free()


## In the game: the first bang wakes the orchestra, the ship leans, the last raven goes down slowly.
func _in_battle() -> void:
	var p := BattlePlan.new()
	p.ours.assign([&"frigate"])
	p.theirs.assign([&"brig"])
	p.ravens = BattlePlan.Ravens.TARGETS
	var launch := load("res://src/game/game_launch.gd") as GDScript
	launch.set("trial", p)
	var game: Node = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	await wait_frames(6)
	var mode: Node = game.get("stroll")
	mode.set_process(false)
	var sea: BattleMode = mode.ship.sea
	var music: BattleMusic = (game.get("sounds") as SoundView).battle
	var go := func(seconds: float) -> void:
		for i: int in roundi(seconds / 0.04):
			mode.step(0.04)
	go.call(3.0)
	check(sea.there() and music.mood == BattleMusic.Mood.NEAR, "quiet before the first bang")
	if not sea.there():
		game.free()
		return
	var b := sea.battle
	var me := b.flagship()
	var them: BattleShip = b.ships[1]
	var sway := (game.get("fleet_view") as FleetView).ship_node(me.id).sway
	b.fire(me, 1, Cannonade.aim(me.at, me.yaw, 1, Cannonade.beam(me.yaw, 1), 40.0))
	var most := 0.0
	for i: int in 90:
		mode.step(0.04)
		most = maxf(most, absf(sway.roll))
	check(music.mood == BattleMusic.Mood.FIGHT, "with it the orchestra begins")
	check(most > 0.03, "the ship feels its guns (%.1f°)" % rad_to_deg(most))
	them.struck = true
	b.state = SeaBattle.State.WON
	b.events.append([&"struck", them.id])
	mode.step(0.04)
	check(sea.slow > 1.5 and music.mood == BattleMusic.Mood.WON, "the end goes by slowly, with a fanfare")
	var before := b.steps
	go.call(1.0)
	check(b.steps - before < 12, "slowly: %d steps in a second" % (b.steps - before))
	go.call(3.0)
	check(sea.slow == 0.0, "but not for long")
	sea.go_home()
	go.call(3.0)
	check(music.mood == BattleMusic.Mood.NONE, "the music stays at sea")
	launch.set("trial", null)
	game.free()
