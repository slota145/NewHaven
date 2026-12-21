class_name GameCalendar
extends RefCounted
## Turns a tick number (1 tick = 1 game minute) into the time of day, the day, the season and the year.
## Everything is derived from the tick: the calendar has no state of its own besides its settings.
## Day, season and year count from 0 here; format() shows them from 1 for the player.

const MINUTES_PER_DAY := 1440
const SEASONS := 4
const SEASON_NAMES: Array[String] = ["Wiosna", "Lato", "Jesień", "Zima"]

var days_per_season: int


func _init(p_days_per_season: int = 6) -> void:
	days_per_season = maxi(1, p_days_per_season)


func days_per_year() -> int:
	return days_per_season * SEASONS


@warning_ignore("integer_division")
func day(tick: int) -> int:
	return tick / MINUTES_PER_DAY


func minute_of_day(tick: int) -> int:
	return posmod(tick, MINUTES_PER_DAY)


@warning_ignore("integer_division")
func hour(tick: int) -> int:
	return minute_of_day(tick) / 60


func minute(tick: int) -> int:
	return minute_of_day(tick) % 60


func day_of_season(tick: int) -> int:
	return day(tick) % days_per_season


@warning_ignore("integer_division")
func season(tick: int) -> int:
	return (day(tick) / days_per_season) % SEASONS


@warning_ignore("integer_division")
func year(tick: int) -> int:
	return day(tick) / days_per_year()


## 0..1 through the day (0 = midnight, 0.5 = noon), for the view.
func day_progress(tick: int) -> float:
	return float(minute_of_day(tick)) / MINUTES_PER_DAY


## 0..1 through the current season, for the view (gradual colour change between seasons).
func season_progress(tick: int) -> float:
	return (day_of_season(tick) + day_progress(tick)) / days_per_season


func season_name(tick: int) -> String:
	return SEASON_NAMES[season(tick)]


## "Dzień 9 · 07:45 · Lato 3/6, rok 1": the day of the whole game first (it only ever grows), then the day
## of the season out of its length.
func format(tick: int) -> String:
	return "Dzień %d · %02d:%02d · %s %d/%d, rok %d" % [day(tick) + 1, hour(tick), minute(tick), season_name(tick),
		day_of_season(tick) + 1, days_per_season, year(tick) + 1]
