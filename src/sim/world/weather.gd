class_name Weather
extends RefCounted
## Showers in spring, summer and autumn. Whether, when and how hard it rains on a day comes from the world's seed and the
## day alone, so nothing of it is saved and the same world always has the same weather. Rain never spoils anything: the
## crops grow faster (Farming), pigs get their mud (PigKeeping), and whoever has nothing to do goes under a roof
## (RoutineSystem). It waits for the harvest festival.
## Once every autumn, and in some springs and summers, a storm comes in from the sea in the afternoon and is gone by night.
## It breaks nothing: ships wait in port until the next morning, and it leaves amber on the beaches (Amber).

## Part of the days with a shower, by season. (In winter there is snow already.)
const CHANCE: Array[float] = [0.5, 0.34, 0.55, 0.0]
## When a shower begins (minutes of the day), and how long it lasts.
const FROM := 5 * 60
const LAST_START := 17 * 60
const SHORTEST := 150
const LONGEST := 330
## Ticks until the rain is as hard as it gets; clouds come and go around it; the ground gets wet and dries.
const SWELLS := 14
const CLOUDS := 55
const SOAKS := 75
const DRIES := 260
## A storm in so many springs, summers and autumns; when it begins and ends at the earliest, and by how much it differs.
const GALES: Array[float] = [0.5, 0.35, 1.0, 0.0]
const GALE_FROM := 13 * 60
const GALE_TO := 21 * 60 + 20
const GALE_DIFFERS := 80
## The wind rises before it and the sea calms down after it; from RISES before it on nobody sails out any more.
const BLOWS_UP := 90
const CALMS := 60
const RISES := 5 * 60
## From here on people call it rain.
const RAIN := 0.2


class Shower:
	## First and last tick.
	var from := 0
	var to := 0
	## 0..1
	var heavy := 0.0
	var gale := false


## Rain now, 0..1 (set in step).
var level := 0.0
## 0..1: always so much rain, whatever the day says (-1 = by the day); for tests, pictures and the performance test.
var forced := -1.0:
	set(value):
		forced = value
		level = rain_at(_sim.tick)
## The same for the wind.
var forced_gale := -1.0
## Somebody has seen the first rain.
var seen := false
var _sim: Simulation
var _day := -1
var _today: Shower
var _yesterday: Shower


func _init(sim: Simulation) -> void:
	_sim = sim


func step() -> void:
	var before := raining()
	level = rain_at(_sim.tick)
	if raining() and not before:
		if not seen:
			seen = true
			_sim.chronicle.add(&"first_rain", [])
		_sim.routine.on_rain()
	if forced < 0.0 and gale_today() and _sim.tick == _today.from - BLOWS_UP:
		_sim.chronicle.add(&"storm", [])


func raining() -> bool:
	return level > RAIN


## The shower of a day (null = it stays dry).
func shower_of(day: int) -> Shower:
	if day < 1:
		return null  # they arrive in the sun
	var storm := _storm_of(day)
	if storm:
		return storm
	var season := _sim.calendar.season(day * GameCalendar.MINUTES_PER_DAY)
	if _dice(day, 1) >= CHANCE[season]:
		return null
	var s := Shower.new()
	s.from = day * GameCalendar.MINUTES_PER_DAY + roundi(lerpf(FROM, LAST_START, _dice(day, 2)))
	s.to = s.from + roundi(lerpf(SHORTEST, LONGEST, _dice(day, 3)))
	s.heavy = lerpf(0.45, 1.0, _dice(day, 4))
	return s


## The storm of a day (null = none): on one day of the season at most.
func _storm_of(day: int) -> Shower:
	@warning_ignore("integer_division")
	var number := day / _sim.calendar.days_per_season
	var season := _sim.calendar.season(day * GameCalendar.MINUTES_PER_DAY)
	if _dice(number, 5) >= GALES[season] or mini(floori(_dice(number, 6) * _sim.calendar.days_per_season), _sim.calendar.days_per_season - 1) != day % _sim.calendar.days_per_season:
		return null
	var s := Shower.new()
	s.gale = true
	s.from = day * GameCalendar.MINUTES_PER_DAY + GALE_FROM + roundi(GALE_DIFFERS * _dice(day, 2))
	s.to = day * GameCalendar.MINUTES_PER_DAY + GALE_TO + roundi(GALE_DIFFERS * _dice(day, 3))
	s.heavy = 1.0
	return s


## There is a storm today, still to come, on or over.
func gale_today() -> bool:
	_look(_sim.tick)
	return _today != null and _today.gale and _sim.feast.place < 0


## How hard the storm blows, 0..1. Ticks may have a fraction, for the view.
func gale_at(time: float) -> float:
	if forced_gale >= 0.0:
		return forced_gale
	if forced >= 0.0:
		return 0.0
	_look(time)
	if _today == null or not _today.gale or _sim.feast.place >= 0:
		return 0.0
	return smoothstep(-BLOWS_UP, SWELLS, time - _today.from) * (1.0 - smoothstep(0.0, CALMS, time - _today.to))


func stormy() -> bool:
	return gale_at(_sim.tick) > 0.5


## No ship leaves port or comes in from the horizon: a storm is near, on, or was here until the night.
func rough() -> bool:
	if forced_gale >= 0.0 or forced >= 0.0:
		return forced_gale > 0.0
	if gale_today():
		return _sim.tick >= _today.from - RISES
	return _yesterday != null and _yesterday.gale and _sim.calendar.minute_of_day(_sim.tick) < SeaVoyage.OUT_FROM


## The minute of the day by which everybody at sea wants to be back (a day's length = no storm today).
func back_by() -> int:
	if forced_gale > 0.0:
		return 0
	if forced >= 0.0 or not gale_today():
		return GameCalendar.MINUTES_PER_DAY
	return _today.from - _day * GameCalendar.MINUTES_PER_DAY


## How hard it rains, 0..1. Ticks may have a fraction, for the view.
func rain_at(time: float) -> float:
	if forced >= 0.0:
		return forced
	_look(time)
	if _today == null or _sim.feast.place >= 0:
		return 0.0
	return _today.heavy * smoothstep(0.0, SWELLS, time - _today.from) * smoothstep(0.0, SWELLS, _today.to - time)


## 0..1: how much of the sky is grey. It is seen before the first drop.
func clouds_at(time: float) -> float:
	if forced >= 0.0:
		return minf(forced * 2.0, 1.0)
	_look(time)
	if _today == null or _sim.feast.place >= 0:
		return 0.0
	return lerpf(0.6, 1.0, _today.heavy) * smoothstep(-CLOUDS, 0.0, time - _today.from) * smoothstep(-CLOUDS, 0.0, _today.to - time)


## 0..1: how wet the ground is; puddles stay for some hours.
func wet_at(time: float) -> float:
	if forced >= 0.0:
		return minf(forced * 2.0, 1.0)
	_look(time)
	var wet := 0.0
	for s: Shower in [_today, _yesterday]:
		if s and time > s.from:
			var soaked := minf((s.to - s.from) * s.heavy / SOAKS, 1.0)
			wet = maxf(wet, minf((time - s.from) * s.heavy / SOAKS, soaked) * (1.0 - clampf((time - s.to) / DRIES, 0.0, 1.0)))
	return wet


## The minute of the day at which it begins to rain today (-1 = it does not).
func starts_today() -> int:
	if forced >= 0.0:
		return -1
	_look(_sim.tick)
	return _today.from - _day * GameCalendar.MINUTES_PER_DAY if _today and _sim.feast.place < 0 else -1


## Ticks until the rain ends (0 = it does not rain).
func left() -> int:
	if not raining():
		return 0
	return 30 if forced >= 0.0 or _today == null else maxi(_today.to - _sim.tick, 1)


func _look(time: float) -> void:
	var day := floori(time / GameCalendar.MINUTES_PER_DAY)
	if day != _day:
		_day = day
		_today = shower_of(day)
		_yesterday = shower_of(day - 1)


func _dice(day: int, what: int) -> float:
	return RegionGenerator.hash01(_sim.world_seed + 7001 * what, day, what)


func to_dict() -> Dictionary:
	return {"seen": seen}


func from_dict(d: Dictionary) -> void:
	seen = bool(d.get("seen", false))
	_day = -1
	level = rain_at(_sim.tick)
