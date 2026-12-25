class_name Weather
extends RefCounted
## Showers in spring, summer and autumn. Whether, when and how hard it rains on a day comes from the world's seed and the
## day alone, so nothing of it is saved and the same world always has the same weather. Rain never spoils anything: the
## crops grow faster (Farming), pigs get their mud (PigKeeping), and whoever has nothing to do goes under a roof
## (RoutineSystem). It waits for the harvest festival.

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
## From here on people call it rain.
const RAIN := 0.2


class Shower:
	## First and last tick.
	var from := 0
	var to := 0
	## 0..1
	var heavy := 0.0


## Rain now, 0..1 (set in step).
var level := 0.0
## 0..1: always so much rain, whatever the day says (-1 = by the day); for tests, pictures and the performance test.
var forced := -1.0:
	set(value):
		forced = value
		level = rain_at(_sim.tick)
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


func raining() -> bool:
	return level > RAIN


## The shower of a day (null = it stays dry).
func shower_of(day: int) -> Shower:
	if day < 1:
		return null  # they arrive in the sun
	var season := _sim.calendar.season(day * GameCalendar.MINUTES_PER_DAY)
	if _dice(day, 1) >= CHANCE[season]:
		return null
	var s := Shower.new()
	s.from = day * GameCalendar.MINUTES_PER_DAY + roundi(lerpf(FROM, LAST_START, _dice(day, 2)))
	s.to = s.from + roundi(lerpf(SHORTEST, LONGEST, _dice(day, 3)))
	s.heavy = lerpf(0.45, 1.0, _dice(day, 4))
	return s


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
