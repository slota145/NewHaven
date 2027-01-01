class_name SeaVoyage
extends RefCounted
## How our own ships sail to the Old Continent and back: out to the horizon, some days out of sight, and home to a pier.
## When they go and what for is up to SeaTrade and SeaMail.

## Hours of sailing out and of coming into sight.
const OUT_FROM := 6 * 60
const OUT_TO := 17 * 60
const BACK_AT := 7 * 60
## Out there the ship can no longer be seen (m beyond the region), and how far the chart reaches.
const HORIZON := 170.0
const OFFING := 52.0

var _sim: Simulation
var _fleet: FleetSystem
## Cells beside the ships where people go on board: ship -> [version of the harbour, cell].
var _feet: Dictionary[int, Array] = {}


func _init(sim: Simulation, fleet: FleetSystem) -> void:
	_sim = sim
	_fleet = fleet


## The cell of the deck beside the ship (-1 = nobody can walk there).
func foot(boat: Boat) -> int:
	if not boat.has_place or boat.out == Vector2i.ZERO:
		return -1
	var version := hash([_sim.roads.version, _sim.buildings.version, boat.place])
	var known: Array = _feet.get(boat.id, [])
	if known.is_empty() or known[0] != version:
		var cells := _fleet.fishing.beside(Vector2(boat.place.x, boat.place.y) / 100.0, boat.out, _fleet.base_of(boat), _fleet.half_width(boat), true, maxi(_fleet.def_of(boat.kind).half_long - 4, 3))
		known = [version, -1 if cells.is_empty() else cells[0]]
		_feet[boat.id] = known
	return known[1]


## At a pier people can walk to. From an anchorage it looks for one every hour.
func at_pier(boat: Boat) -> bool:
	if foot(boat) >= 0:
		return true
	if _sim.tick % 60 == boat.id % 60 and _fleet.has_pier(boat):
		_fleet.sail_to_place(boat)
	return false


## By day, in no storm (unless that ship does not mind), and when no big ship is manoeuvring.
func may_sail(boat: Boat = null) -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var visitor := _sim.harbour.ship
	return minute >= OUT_FROM and minute < OUT_TO and (not _sim.weather.rough() or steady(boat)) and (visitor == null or visitor.phase == Ship.Phase.MOORED)


func steady(boat: Boat) -> bool:
	return boat != null and _fleet.def_of(boat.kind).steady


## Sets sail for the horizon; false = there is no way out now.
func sail(boat: Boat) -> bool:
	# both are asked: everybody has to come back
	var drinking := _sim.tavern.recall(boat.id)
	var cooking := _sim.market.recall(boat.id)
	var tarring := _sim.tarring.recall(boat.id)
	tarring = _sim.mending.recall(boat.id) or tarring
	tarring = _sim.fitting.recall(boat.id) or tarring
	tarring = _sim.stowing.recall(boat.id) or tarring
	tarring = _sim.dressing.recall(boat.id) or tarring
	if _sim.chores.recall(boat.id) or drinking or cooking or tarring:
		return false
	var here := boat.pose(_sim.tick)
	var from := Vector2(here.x, here.y)
	var start := _fleet.clear_of(boat, from, boat.out)
	var size := _sim.region.size
	var avoid := _fleet.others(boat)
	for aside: float in [0.0, 40.0, -40.0, 90.0, -90.0]:
		var x := clampf(start.x + aside, 30.0, size - 30.0)
		var way := _fleet.chart_for(boat).way(start, Vector2(x, size + OFFING), avoid)
		if way.size() < 2:
			continue
		way.append(Vector2(x, size + HORIZON))
		var path := SeaChart.rounded(way)
		_fleet.follow(boat, _fleet.leave(boat, from, path), path)
		boat.phase = Boat.Phase.VOYAGE
		boat.leaving = false
		_sim.events.fleet_changed.emit()
		return true
	return false


## Out of sight for so many days.
func vanish(boat: Boat, days: int) -> void:
	boat.phase = Boat.Phase.AWAY
	@warning_ignore("integer_division")
	var day := _sim.tick / GameCalendar.MINUTES_PER_DAY + days
	boat.back_tick = day * GameCalendar.MINUTES_PER_DAY + BACK_AT + absi(hash(Vector2i(boat.id, day))) % 120
	_sim.events.fleet_changed.emit()


## In sight again and on its way to its pier; false = not yet.
func come_back(boat: Boat) -> bool:
	if _sim.tick < boat.back_tick or not may_sail(boat):
		return false
	_fleet.sail_to_place(boat)
	return boat.phase != Boat.Phase.AWAY


func forget() -> void:
	_feet.clear()
