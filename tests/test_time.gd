extends "res://tests/test_base.gd"
## Milestone M1: the calendar, the real-time clock (independent of FPS), the event scheduler,
## and the simulation tick (commands, events, day/season/year signals, determinism, save and load).


class AddEventCommand extends SimCommand:
	var at: int

	func _init(p_at: int) -> void:
		at = p_at

	func apply(sim: Simulation) -> void:
		sim.scheduler.schedule(at, &"ping", {"at": at})


func run() -> void:
	_calendar()
	_clock()
	_scheduler()
	_simulation()


func _calendar() -> void:
	var cal := GameCalendar.new(6)
	check(cal.day(0) == 0 and cal.hour(0) == 0 and cal.season(0) == 0 and cal.year(0) == 0, "tick 0: day 0, 00:00, spring, year 0")
	var t := 2 * 1440 + 7 * 60 + 45
	check(cal.day(t) == 2 and cal.hour(t) == 7 and cal.minute(t) == 45, "day 2, 07:45")
	check(cal.season(6 * 1440) == 1 and cal.day_of_season(6 * 1440) == 0, "day 6 starts summer")
	check(cal.season(6 * 1440 - 1) == 0, "the minute before is still spring")
	check(cal.season(18 * 1440) == 3 and cal.season_name(18 * 1440) == "Zima", "day 18 starts winter")
	check(cal.year(24 * 1440) == 1 and cal.season(24 * 1440) == 0, "day 24 starts year 2 in spring")
	check(cal.format(t) == "Dzień 3 · 07:45 · Wiosna 3/6, rok 1", "date text (%s)" % cal.format(t))
	check(cal.format(t + 6 * GameCalendar.MINUTES_PER_DAY) == "Dzień 9 · 07:45 · Lato 3/6, rok 1", "the day number goes on in the next season")
	check(is_equal_approx(cal.day_progress(720), 0.5), "noon is half of the day")


func _clock() -> void:
	var balance: BalanceConfig = defs.balance
	check(balance != null and is_equal_approx(balance.day_real_seconds, 420.0), "balance: a day lasts 7 minutes")
	# 10 seconds at 60 FPS and at 15 FPS give the same number of ticks
	var fast := SimClock.new(420.0)
	var slow := SimClock.new(420.0)
	var ticks_fast := 0
	var ticks_slow := 0
	for i: int in 600:
		ticks_fast += fast.advance(1.0 / 60.0)
	for i: int in 150:
		ticks_slow += slow.advance(1.0 / 15.0)
	var expected := roundi(10.0 * 1440.0 / 420.0)
	check(absi(ticks_fast - expected) <= 1 and absi(ticks_slow - expected) <= 1,
		"same ticks at 60 and 15 FPS (%d, %d, expected %d)" % [ticks_fast, ticks_slow, expected])
	check(is_equal_approx(420.0 * fast.base_rate, 1440.0), "a full day of ticks in 420 s at 1×")

	var c := SimClock.new(420.0)
	c.set_speed_index(2)
	var at4 := 0
	for i: int in 600:
		at4 += c.advance(1.0 / 60.0)
	check(c.speed() == 4 and absi(at4 - 4 * expected) <= 1, "4× runs four times the ticks (%d)" % at4)
	c.set_paused(true)
	check(c.advance(1.0) == 0, "paused: no ticks")
	c.toggle_pause()
	check(not c.paused, "toggle resumes")
	check(c.advance(60.0) == SimClock.MAX_TICKS_PER_FRAME, "a very long frame is capped")
	check(c.advance(0.0) == 0, "ticks over the cap are dropped, not carried")
	c.set_speed_index(99)
	check(c.speed() == SimClock.SPEEDS[-1], "speed index is clamped")


func _scheduler() -> void:
	var s := EventScheduler.new()
	s.schedule(10, &"b", {"n": 2})
	s.schedule(5, &"a", {"n": 1})
	s.schedule(10, &"c", {"n": 3})
	var cancelled := s.schedule(7, &"x")
	s.schedule(20, &"d")
	s.cancel(cancelled)
	check(s.size() == 4 and s.next_tick() == 5, "4 events, next at tick 5")
	check(s.pop_due(4).is_empty(), "nothing due before tick 5")
	var due := s.pop_due(10)
	var types := due.map(func(e: Dictionary) -> StringName: return e["type"])
	check(types == [&"a", &"b", &"c"], "by tick, same tick in scheduling order, cancelled skipped %s" % str(types))
	check(s.next_tick() == 20, "next at tick 20")
	var many := EventScheduler.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 200:
		many.schedule(rng.randi_range(0, 50), &"e")
	var last := -1
	var ordered := true
	for e: Dictionary in many.pop_due(50):
		ordered = ordered and int(e["tick"]) >= last
		last = int(e["tick"])
	check(ordered and many.size() == 0, "200 random events come out in order")

	var copy := EventScheduler.new()
	copy.from_dict(s.to_dict())
	check(copy.size() == 1 and copy.next_tick() == 20 and copy.schedule(30, &"e") == s.schedule(30, &"e"),
		"save and load keep events and ids")


func _simulation() -> void:
	var balance := BalanceConfig.new()
	var sim := Simulation.new(balance)
	check(sim.tick == 360 and sim.calendar.hour(sim.tick) == 6, "a new game starts at 06:00")
	var days: Array[int] = []
	var seasons: Array[int] = []
	var years: Array[int] = []
	sim.events.day_started.connect(func(d: int) -> void: days.append(d))
	sim.events.season_changed.connect(func(s: int, _y: int) -> void: seasons.append(s))
	sim.events.year_started.connect(func(y: int) -> void: years.append(y))
	var pings: Array[int] = []
	sim.on_event(&"ping", func(e: Dictionary) -> void: pings.append(sim.tick))
	var planned := sim.scheduler.size()  # the settlers' growing up is planned already
	sim.submit(AddEventCommand.new(400))
	check(sim.scheduler.size() == planned, "a command waits for the next tick")
	sim.step()
	check(sim.scheduler.size() == planned + 1, "the command ran at the start of the tick")
	var year_ticks := 24 * 1440
	for i: int in year_ticks:
		sim.step()
	check(pings == [400], "the event fired at its tick %s" % str(pings))
	check(days.size() == 24 and days[0] == 1, "24 days started in a year (%d)" % days.size())
	check(seasons == [1, 2, 3, 0], "seasons changed: summer, autumn, winter, spring %s" % str(seasons))
	check(years == [1], "a new year started")

	# determinism and save/load: a copy continues exactly like the original
	var a := Simulation.new(balance)
	for i: int in 50:
		a.scheduler.schedule(a.tick + i * 37 % 500, &"ping")
	a.on_event(&"ping", func(_e: Dictionary) -> void: pass)
	for i: int in 100:
		a.step()
	var saved := a.to_dict()
	var b := Simulation.new(balance)
	b.from_dict(saved)
	b.on_event(&"ping", func(_e: Dictionary) -> void: pass)
	for i: int in 300:
		a.step()
		b.step()
	check(a.to_dict() == b.to_dict(), "a loaded game continues exactly like the original")
