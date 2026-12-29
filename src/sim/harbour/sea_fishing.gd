class_name SeaFishing
extends RefCounted
## Sea fishers: the crew of a net house sails out with one of the settlement's cutters. The boat lays its net in a circle,
## the crew winds it in and empties it into the hold, a few times, and comes back to its pier. The fish count only when
## the crew has carried them to the net house in baskets (RoutineSystem). A trip is planned as a whole when it begins
## (Boat.track and Boat.casts); the way back is planned when the last net is on board.

const HARVEST := &"sea_fish"
const CREW_LEAST := 2
## Fish the hold takes, fish per person and net, and nets on one trip.
const HOLD := 48
const EACH := 4
const MOST_CASTS := 3
## The circle of the net (m) and how fast the boat goes round it.
const RING := 8.0
const RING_SPEED := 0.85
## Winding the net in: as if so many ticks for a crew of four; then the fish go into the hold.
const HAUL_TICKS := 46
const POUR_TICKS := 14
## The boat is to be back so long before the end of work, and goes out only with so much time left before that.
const HOME_BEFORE := 110
const LEAST_TRIP := 330
## How long those on board wait for the others.
const WAIT_TICKS := 40
## Fish in one basket; ticks to fill it: to begin with, and for each fish.
const BASKET := 10
const FILL_START := 4
const FILL_TICKS := 2
## How far away nets are laid (m), and how far from other boats and from the way of ships from the sea.
const NEAREST := 26.0
const FARTHEST := 75.0
const APART := 40.0
const OFF_LANE := 22.0
const FAR := 1 << 40

## Trips that brought fish, of all boats.
var trips := 0

var _sim: Simulation
var _fleet: FleetSystem


func _init(sim: Simulation, fleet: FleetSystem) -> void:
	_sim = sim
	_fleet = fleet


static func fishes(def: BuildingDef) -> bool:
	return def != null and def.harvest == HARVEST


## The boat of a net house (null = it has none).
func boat_of(building_id: int) -> Boat:
	for boat: Boat in _fleet.boats.values():
		if boat.home == building_id:
			return boat
	return null


## The boat somebody is on board of.
func ship_of(c: Citizen) -> Boat:
	if c.act == Citizen.Act.CREW:
		for boat: Boat in _fleet.boats.values():
			if c.id in boat.crew:
				return boat
	return null


## What keeps the crew ashore, for the player.
func status(b: Building) -> ProductionSystem.Status:
	var boat := boat_of(b.id)
	if boat == null:
		return ProductionSystem.Status.NO_CUTTER
	if boat.phase == Boat.Phase.MOORED and gangway(boat, b).is_empty():
		return ProductionSystem.Status.NO_PIER
	if b.workers < CREW_LEAST:
		return ProductionSystem.Status.SMALL_CREW
	return ProductionSystem.Status.WORKING


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	var tick := _sim.tick
	if tick % 30 == 0:
		_give_boats()
	for boat: Boat in _fleet.boats.values():
		if boat.phase == Boat.Phase.OUT:
			_fish(boat)
		elif boat.phase == Boat.Phase.MOORED and boat.home:
			if not boat.crew.is_empty():
				_cast_off(boat)
			elif tick % 60 == boat.id % 60:
				_look_for_pier(boat)


## Every net house gets the nearest boat nobody has.
func _give_boats() -> void:
	for boat: Boat in _fleet.boats.values():
		if boat.home and not _sim.buildings.buildings.has(boat.home):
			boat.home = 0
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if not b.done or not fishes(_sim.building_defs[b.def_id]) or boat_of(id):
			continue
		var best: Boat = null
		var best_d := INF
		for boat: Boat in _fleet.boats.values():
			var at := boat.pose(_sim.tick)
			var d := Vector2(at.x, at.y).distance_to(ProductionSystem.centre(b))
			if boat.home == 0 and _fleet.def_of(boat.kind).fishes and boat.phase == Boat.Phase.MOORED and d < best_d:
				best = boat
				best_d = d
		if best:
			best.home = id
			_look_for_pier(best)
			_sim.events.fleet_changed.emit()


## From an anchorage nobody can go on board: moves to a pier as soon as there is one its crew can walk to.
func _look_for_pier(boat: Boat) -> void:
	var b: Building = _sim.buildings.buildings.get(boat.home)
	if b == null or not gangway(boat, b).is_empty():
		return
	if _fleet.has_pier(boat):
		_fleet.sail_to_place(boat)


## Cells of the deck beside the boat its crew can walk to, from the middle outwards.
func gangway(boat: Boat, b: Building) -> PackedInt32Array:
	var out := PackedInt32Array()
	if boat.has_place and boat.out != Vector2i.ZERO:
		out = beside(Vector2(boat.place.x, boat.place.y) / 100.0, boat.out, _sim.routine.door_cell(b))
	return out


## The same for any place at a deck, for people who come from the cell `door` to a ship so wide.
## wade: porters may go through a ford, as everywhere; fishers in their boots of course do not.
func beside(at: Vector2, out: Vector2i, door: int, half := FleetSystem.HALF_WIDTH, wade := false, reach := 2) -> PackedInt32Array:
	var cells := PackedInt32Array()
	var foot := Vector2i((at - Vector2(out) * (0.5 + half)).floor())
	var along := Vector2i(absi(out.y), absi(out.x))
	for i: int in reach * 2 + 1:
		# 0, -1, 1, -2, 2, …
		@warning_ignore("integer_division")
		var k := (i + 1) / 2 * (-1 if i % 2 else 1)
		var p := foot + along * k
		if not _sim.region.in_bounds(p.x, p.y):
			continue
		var cell := _sim.region.index(p.x, p.y)
		if not _sim.roads.has_deck(cell) or not _sim.paths.can_stand(p.x, p.y):
			continue
		if cells.is_empty() and not (dry_way(door, cell) or wade and not _sim.paths.route(door, cell).is_empty()):
			break  # the others are no better
		cells.append(cell)
	return cells


func dry_way(from: int, to: int) -> bool:
	if from == to:
		return true
	var way := _sim.paths.route(from, to)
	for cell: int in way:
		if _sim.paths.is_water(cell):
			return false
	return not way.is_empty()


# --- the crew -----------------------------------------------------------------------------------------------

## There is time for a trip today and nothing against it.
func wants_out(boat: Boat, b: Building) -> bool:
	if b.paused or b.workers < CREW_LEAST or boat.hold > 0 or _sim.tick < boat.idle_until:
		return false
	return not ProductionSystem.fish_full(b, _sim.building_defs[b.def_id]) and _time_left() >= LEAST_TRIP


func _time_left() -> int:
	return mini(_sim.balance.work_end_minute - HOME_BEFORE, _sim.weather.back_by() - 20) - _sim.calendar.minute_of_day(_sim.tick)


func board(boat: Boat, c: Citizen) -> void:
	if boat.crew.is_empty():
		boat.wait_tick = _sim.tick
	if c.id not in boat.crew:
		boat.crew.append(c.id)
	c.act = Citizen.Act.CREW
	c.building_id = boat.home
	c.until_tick = FAR


## Everybody goes ashore: over the pier, or rowed to the bank.
func go_ashore(boat: Boat) -> void:
	var b: Building = _sim.buildings.buildings.get(boat.home)
	var cells := gangway(boat, b) if b else PackedInt32Array()
	for i: int in boat.crew.size():
		var c: Citizen = _sim.population.citizens.get(boat.crew[i])
		if c == null:
			continue
		c.cell = cells[i % cells.size()] if not cells.is_empty() else _sim.routine.door_cell(b) if b else _sim.routine.home_cell(c)
		c.act = Citizen.Act.STROLL
		c.building_id = 0
		c.walk = null
		c.until_tick = 0
	boat.crew.clear()


## Somebody takes a basketful out of the hold.
func fill_basket(boat: Boat, c: Citizen) -> void:
	c.fish = mini(BASKET, boat.hold)
	boat.hold -= c.fish
	c.act = Citizen.Act.LOAD
	c.building_id = boat.home
	c.until_tick = _sim.tick + FILL_START + FILL_TICKS * c.fish


# --- a trip -------------------------------------------------------------------------------------------------

## The crew is on board: leaves as soon as all are there, or enough of them have waited for long enough.
func _cast_off(boat: Boat) -> void:
	var b: Building = _sim.buildings.buildings.get(boat.home)
	if b == null or not wants_out(boat, b):
		go_ashore(boat)
		return
	var waited := _sim.tick - boat.wait_tick
	if boat.crew.size() < b.workers and (waited < WAIT_TICKS or boat.crew.size() < CREW_LEAST):
		if waited > WAIT_TICKS * 3:
			_stay(boat)
		return
	var visitor := _sim.harbour.ship
	if visitor and visitor.phase != Ship.Phase.MOORED:
		if waited > WAIT_TICKS * 3:
			_stay(boat)
		return
	if not _plan_trip(boat):
		_stay(boat)


func _stay(boat: Boat) -> void:
	boat.idle_until = _sim.tick + 120
	go_ashore(boat)


func haul_ticks(boat: Boat) -> int:
	return roundi(HAUL_TICKS * 4.0 / clampi(boat.crew.size(), CREW_LEAST, 5))


## The nets come up one after another; when all are in, home again.
func _fish(boat: Boat) -> void:
	while boat.hauled < boat.casts_planned() and _sim.tick >= boat.casts[boat.hauled * 4 + 3]:
		boat.hold = mini(boat.hold + net_of(boat, boat.hauled), HOLD)
		boat.hauled += 1
		if boat.hauled == 1:
			trips += 1
			if trips == 1:
				_sim.chronicle.add(&"first_net", [boat.name])
	if boat.hauled >= boat.casts_planned() and _sim.tick >= boat.end_tick() and _sim.tick % 10 == boat.id % 10:
		_fleet.sail_to_place(boat)
		if boat.phase == Boat.Phase.OUT and _sim.tick > boat.end_tick() + 600 and not boat.crew.is_empty():
			go_ashore(boat)  # no way back for so long: they row home


## Fish in a net; the same number every time one asks.
func net_of(boat: Boat, i: int) -> int:
	return maxi(boat.crew.size() * EACH + absi(hash(Vector3i(boat.id, boat.casts[i * 4], 5))) % 4 - 1, 1)


func _plan_trip(boat: Boat) -> bool:
	var here := boat.pose(_sim.tick)
	var from := Vector2(here.x, here.y)
	var start := from + Vector2(boat.out) * 4.0
	var others := _fleet.others(boat)
	var haul := haul_ticks(boat)
	var cycle := TAU * RING / RING_SPEED + 14.0 + haul + POUR_TICKS + 4.0
	for spot: Vector2 in _spots(boat, start, others):
		var way := _fleet.chart().way(start, spot, others)
		if way.size() < 2:
			continue
		var path := SeaChart.rounded(way)
		var last := path[path.size() - 1]
		var heading := last - path[path.size() - 2]
		if heading.length() < 0.01:
			continue
		var side := _free_side(boat, last, heading.normalized())
		if side == 0:
			continue
		var length := 0.0
		for i: int in path.size() - 1:
			length += path[i].distance_to(path[i + 1])
		# out and back, with the manoeuvres at the pier
		var n := mini(floori((_time_left() - 2.0 * length / FleetSystem.SPEED - 170.0) / cycle), MOST_CASTS)
		if n < 1:
			continue
		_lay_out(boat, from, path, side, n, haul)
		return true
	return false


## Middles of the places where the net could be laid, the best first: another one every day.
func _spots(boat: Boat, from: Vector2, others: Array[Vector2]) -> Array[Vector2]:
	var found: Array[Array] = []
	var chart := _fleet.chart()
	var day := _sim.calendar.day(_sim.tick)
	var reach := floori(FARTHEST / SeaChart.STEP)
	var middle := Vector2i((from / SeaChart.STEP).round())
	for dz: int in range(-reach, reach + 1, 3):
		for dx: int in range(-reach, reach + 1, 3):
			var p := middle + Vector2i(dx, dz)
			var at := Vector2(p) * SeaChart.STEP
			var far := at.distance_to(from)
			# not beyond the map's edge by much: one wants to watch them
			if far < NEAREST or far > FARTHEST or at.y > _sim.region.size + 6.0 or at.x < RING or at.x > _sim.region.size - RING or not chart.is_free(p):
				continue
			if not _clear_of_ships(at, RING * 2.0) or others.any(func(o: Vector2) -> bool: return o.distance_to(at) < APART):
				continue
			found.append([far * 0.7 + absi(hash(Vector4i(p.x, p.y, day, boat.id))) % 40, at])
	found.sort()
	var out: Array[Vector2] = []
	for f: Array in found.slice(0, 40):
		out.append(f[1])
	return out


func _clear_of_ships(at: Vector2, more: float) -> bool:
	var b := _sim.harbour.berth() if _sim.roads.has_harbour() else null
	if b == null:
		return true
	var line := Berth.direction(b.bearing)
	var k := maxf((at - b.turn).dot(line), 0.0)
	return (b.turn + line * k).distance_to(at) > OFF_LANE + more * 0.5


## On which side of the boat there is room for the circle of the net (1 or -1; 0 = on none).
func _free_side(boat: Boat, at: Vector2, heading: Vector2) -> int:
	var first := 1 if hash(Vector2i(boat.id, _sim.tick)) % 2 else -1
	for side: int in [first, -first]:
		var good := true
		for i: int in range(1, 16):
			var p := ring_point(at, heading, side, i / 16.0 * TAU)
			good = good and _fleet.chart().is_free(Vector2i((p / SeaChart.STEP).round())) and _clear_of_ships(p, 0.0)
		if good:
			return side
	return 0


## A place on the circle, `angle` further on from where it begins. side 1: the middle is where the boat's +x is.
static func ring_point(at: Vector2, heading: Vector2, side: int, angle: float) -> Vector2:
	var across := Vector2(heading.y, -heading.x) * side
	return at + across * RING * (1.0 - cos(angle)) + heading * RING * sin(angle)


func _lay_out(boat: Boat, from: Vector2, path: PackedVector2Array, side: int, n: int, haul: int) -> void:
	var time := _fleet.leave(boat, from, path)
	time = _fleet.follow(boat, time, path)
	var at := path[path.size() - 1]
	var heading := (at - path[path.size() - 2]).normalized()
	var angle := rad_to_deg(atan2(heading.x, heading.y))
	boat.phase = Boat.Phase.OUT
	boat.side = side
	boat.hauled = 0
	boat.casts.clear()
	time += 2.0
	boat.add_key(time, at, angle)
	for i: int in n:
		var began := roundi(time)
		var steps := 48
		for k: int in range(1, steps + 1):
			var a := TAU * k / steps
			# slower at both ends
			var part := k / float(steps)
			time += TAU * RING / steps / (RING_SPEED * clampf(0.45 + minf(part, 1.0 - part) * 5.0, 0.45, 1.0))
			boat.add_key(time, ring_point(at, heading, side, a), angle + rad_to_deg(a) * side)
		angle += 360.0 * side
		var closed := ceili(time) + 1
		boat.casts.append_array([began, closed, closed + haul, closed + haul + POUR_TICKS])
		time = closed + haul + POUR_TICKS + 3.0
		boat.add_key(time, at, angle)
	boat.furl_tick = roundi(time) + 100000  # the sails go up and down with the nets (Boat.sails)
	_sim.events.fleet_changed.emit()


func to_dict() -> Dictionary:
	return {"trips": trips}


func from_dict(d: Dictionary) -> void:
	trips = int(d.get("trips", 0))
