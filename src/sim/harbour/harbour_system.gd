class_name HarbourSystem
extends RefCounted
## Ships that visit the settlement. A brig needs a high pier or quay with deep water beside it and a clear way
## from the open sea. Once there is such a berth, the first ship comes the next day and others every few days: it
## moors, settlers go ashore, the merchant barters goods for goods and sells something fine for gold, and it sails away.
## While a ship is here nothing can be built in its way (reserved).

## The brig: half of its length and width, its draught with some water to spare (m).
const HALF_LENGTH := 11
const HALF_WIDTH := 3.0
const DEPTH := 3.0
## Metres between the hull and the wall.
const GAP := 0.4
## Cells of the wall it must lie at.
const CONTACT := 7
const TURN_RADIUS := 11.0
## Half of the width of the way in.
const LANE := 5.0
const SPEED := 1.5
## How far beyond the region ships appear (m).
const HORIZON := 170.0
const SIGHTING_MINUTE := 6 * 60
const LEAVE_MINUTE := 16 * 60
## From mooring to the first settler on the gangplank; between people; between lots of goods.
const PLANK_TICKS := 14
const PERSON_TICKS := 5
const LOT_TICKS := 15
const NAMES: Array[String] = ["Nadzieja", "Złote Słońce", "Jaskółka", "Królowa Mgieł", "Dobra Wróżba", "Morska Panna",
	"Święta Bryza", "Wierna", "Gwiazda Poranna", "Srebrna Mewa"]
## What comes with the first ship: a gift of the Old Kingdom.
const GIFT: Dictionary[StringName, int] = {&"stone": 40, &"planks": 20}
const BREAD_PER_SETTLER := 6
## What the merchant sells for gold.
const FOR_GOLD: Array[StringName] = [&"cheese", &"leather", &"shoes", &"coat", &"wool", &"nuts"]
## With so much wool in store the merchant asks for it.
const WOOL_NOTICED := 8

var ship: Ship
## Do we take settlers in?
var welcome := true
## Ships that have been here or are on the way; the tick from which the next may come (-1 = not known yet).
var visits := 0
var next_tick := -1
## Cells the ship needs, and the cells of the deck it lies at.
var reserved: Dictionary[int, bool] = {}

## What stands on the piers and quays.
var layout: PortLayout

var _sim: Simulation
var _berth: Berth
var _known := false
var _lane: Dictionary[int, bool] = {}
var _lane_version := -1


func _init(sim: Simulation) -> void:
	_sim = sim
	layout = PortLayout.new(sim, {})


## The place for a ship, or null.
func berth() -> Berth:
	if ship:
		return ship.berth
	if not _known:
		_known = true
		_berth = _find_berth()
	return _berth


func on_roads_changed() -> void:
	_known = false
	_arrange()


## Something was built on a quay, or is ready there, or gone.
func on_quay_changed() -> void:
	if ship == null:
		_known = false
		_lane_version = -1
	_arrange()


## Our own ships lie somewhere else now.
func on_fleet_changed() -> void:
	_arrange()


## Cells ships from the sea need: of the berth there is, whether one is here or not.
func lane() -> Dictionary[int, bool]:
	if not reserved.is_empty() or not _sim.roads.has_harbour():
		return reserved
	if _lane_version != _sim.roads.version:
		_lane_version = _sim.roads.version
		_lane = _cells_for(berth())
	return _lane


## Things are put on the decks again; ways lead around them.
func _arrange() -> void:
	var before := layout.blocked
	var keep: Dictionary[int, bool] = {}
	if _sim.roads.has_harbour():
		keep = _cells_for(berth())
	keep.merge(_sim.fleet.occupied)
	keep.merge(_sim.cranes.landings())
	var board := _sim.commissions.cells()
	for cell: int in board:
		keep[cell] = true
	layout = PortLayout.new(_sim, keep)
	for cell: int in _sim.letters.blocked() + board:
		layout.blocked[cell] = true
	var changed := PackedInt32Array()
	for cell: int in before:
		if not layout.blocked.has(cell):
			changed.append(cell)
	for cell: int in layout.blocked:
		if not before.has(cell):
			changed.append(cell)
	if not changed.is_empty():
		_sim.paths.clutter_changed(changed)


## There is a ship to look at (1), or even one just coming in or sailing away (2).
func sight() -> int:
	if ship == null:
		return 0
	if ship.phase == Ship.Phase.MOORED:
		return 2 if _sim.tick < ship.moor_tick + 3 * 60 else 1
	return 2 if ship.pose(_sim.tick).y < _sim.region.size + 60 else 0


func moored() -> bool:
	return ship != null and ship.phase == Ship.Phase.MOORED


## Something is waited for: the next ship comes within a day.
func hurry() -> void:
	if ship == null and next_tick >= 0:
		next_tick = mini(next_tick, _sim.tick + 8 * 60)


func step() -> void:
	if ship:
		_sail()
	elif _sim.tick % 60 == 0 and berth():
		if next_tick < 0:
			# the news of the harbour spreads: the next morning, but not at once
			@warning_ignore("integer_division")
			var day := (_sim.tick + 8 * 60) / GameCalendar.MINUTES_PER_DAY
			next_tick = day * GameCalendar.MINUTES_PER_DAY + SIGHTING_MINUTE
			if next_tick < _sim.tick + 8 * 60:
				next_tick += GameCalendar.MINUTES_PER_DAY
			_sim.chronicle.add(&"port_ready")
			_sim.events.harbour_changed.emit()
		var minute := _sim.calendar.minute_of_day(_sim.tick)
		if _sim.tick >= next_tick and minute >= SIGHTING_MINUTE and minute < SIGHTING_MINUTE + 4 * 60 and not _sim.weather.rough():
			_arrive()


func _sail() -> void:
	var tick := _sim.tick
	match ship.phase:
		Ship.Phase.ARRIVING:
			if tick >= ship.end_tick():
				_moor()
		Ship.Phase.MOORED:
			if ship.families and welcome and tick >= ship.moor_tick + PLANK_TICKS:
				_land_settlers()
			if _sim.garrison.veteran.coming and tick >= ship.moor_tick + PLANK_TICKS:
				_sim.garrison.veteran.lands(_sim.region.index(ship.berth.foot.x, ship.berth.foot.y), ship.moor_tick)
			while not ship.unloading.is_empty() and tick >= ship.unloading[0]["at"]:
				var lot: Dictionary = ship.unloading.pop_front()
				if not leave_on_quay(lot["good"], lot["n"]):
					_sim.stockpile.add(lot["good"], lot["n"])
			if tick >= ship.leave_tick and ship.unloading.is_empty() and not _sim.letters.busy() and _may_leave():
				var drinking := _sim.tavern.recall(0)
				var cooking := _sim.market.recall(0)
				if not _sim.chores.recall(0) and not drinking and not cooking:
					_leave()
		Ship.Phase.LEAVING:
			if tick >= ship.end_tick():
				ship = null
				reserved.clear()
				_known = false
				_arrange()
				_sim.events.harbour_changed.emit()


## It waits for the end of a storm, and then for daylight.
func _may_leave() -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return not _sim.weather.rough() and minute >= SIGHTING_MINUTE and minute < 20 * 60


# --- a visit ----------------------------------------------------------------------------------------------

func _arrive() -> void:
	ship = Ship.new()
	ship.name = NAMES[absi(hash(_sim.world_seed) + visits) % NAMES.size()]
	ship.berth = _berth
	visits += 1
	var rng := _sim.rng
	ship.families = 2 if visits == 1 else rng.randi_range(1, 3)
	ship.children = rng.randi_range(0, ship.families * 2)
	ship.invited = _sim.letters.guests
	ship.families += ship.invited
	_make_offers()
	_plan_arrival(1.0 if rng.randf() < 0.5 else -1.0)
	_reserve()
	_sim.chronicle.add(&"ship_sighted", [ship.name])
	_sim.events.harbour_changed.emit()


func _moor() -> void:
	ship.phase = Ship.Phase.MOORED
	ship.moor_tick = _sim.tick
	@warning_ignore("integer_division")
	var day := _sim.tick / GameCalendar.MINUTES_PER_DAY
	ship.leave_tick = (day + 1) * GameCalendar.MINUTES_PER_DAY + LEAVE_MINUTE
	if visits == 1:
		for good: StringName in GIFT:
			_unload(good, GIFT[good])
	_sim.chronicle.add(&"ship_moored", [ship.name])
	_sim.events.harbour_changed.emit()


func _land_settlers() -> void:
	var foot := _sim.region.index(ship.berth.foot.x, ship.berth.foot.y)
	var people := _sim.population.land_settlers(ship.families, ship.children, foot, _sim.tick + PERSON_TICKS, PERSON_TICKS)
	_unload(&"bread", people * BREAD_PER_SETTLER)
	_sim.chronicle.add(&"settlers_landed", [str(ship.families), str(people)])
	ship.families = 0
	_sim.letters.guests -= ship.invited
	ship.invited = 0
	ship.children = 0
	_sim.events.harbour_changed.emit()


## Goods go ashore lot by lot.
func _unload(good: StringName, n: int) -> void:
	var from: int = _sim.tick + PLANK_TICKS if ship.unloading.is_empty() else ship.unloading[-1]["at"]
	ship.unloading.append({"good": good, "n": n, "at": maxi(from, _sim.tick) + _sim.cranes.lot_ticks(LOT_TICKS)})


## Puts goods from a ship down beside the desk, for porters or the governor to carry to the stores. Food is not left there:
## whoever is hungry fetches it at once. False when it cannot lie there.
func leave_on_quay(good: StringName, n: int) -> bool:
	if _sim.logistics.instant or _sim.letter_defs.is_empty() or _sim.logistics.is_food(good) or _sim.letters.porter_cell() < 0:
		return false
	_sim.letters.put(good, n)
	return true


## Before they sail, the sailors carry what is still there to the stores: nothing may lie for want of porters.
func _clear_quay() -> void:
	for good: StringName in _sim.letters.quay.keys():
		var n := -_sim.letters.short(good)
		if n > 0:
			_sim.letters.take(good, n)
			_sim.stockpile.add(good, n)


func _leave() -> void:
	_clear_quay()
	ship.phase = Ship.Phase.LEAVING
	_plan_departure()
	next_tick = _sim.tick + (_sim.balance.ship_gap_days - 1) * GameCalendar.MINUTES_PER_DAY
	_sim.chronicle.add(&"ship_left", [ship.name])
	_sim.events.harbour_changed.emit()


# --- barter -----------------------------------------------------------------------------------------------

func _make_offers() -> void:
	var rng := _sim.rng
	var values := _sim.balance.trade_values
	var wants: Array[StringName] = [&"wood", &"planks", &"grain", &"stone"]
	if _sim.stockpile.amount(Shepherding.WOOL) >= WOOL_NOTICED:
		wants.append(Shepherding.WOOL)
	var brings: Array[StringName] = [&"stone", &"bread", &"flour", &"planks"]
	var used: Dictionary[StringName, bool] = {}
	for i: int in brings.size():
		var get_good := brings[i]
		var give := wants[rng.randi_range(0, wants.size() - 1)]
		# never something for itself, nor the same two goods the other way round
		while give == get_good or used.has(StringName("%s>%s" % [get_good, give])):
			give = wants[(wants.find(give) + 1) % wants.size()]
		used[StringName("%s>%s" % [give, get_good])] = true
		var worth := rng.randi_range(3, 5) * 12
		var n := ceili(worth / float(values.get(give, 1)))
		var m := maxi(1, floori(worth * _sim.balance.trade_rate / values.get(get_good, 1)))
		ship.offers.append({"give": give, "n": n, "get": get_good, "m": m, "left": rng.randi_range(2, 4)})

	if not _sim.letter_defs.is_empty():
		# something fine for gold, best of all what nobody here makes yet
		var fine := FOR_GOLD.filter(func(good: StringName) -> bool: return _sim.stockpile.amount(good) == 0)
		var good: StringName = (FOR_GOLD if fine.is_empty() else fine)[rng.randi_range(0, (FOR_GOLD if fine.is_empty() else fine).size() - 1)]
		var price := rng.randi_range(4, 7)
		if _sim.battery.wants_to_buy():
			good = Battery.GUN
			price = ceili(values[good] / float(values[Letters.GOLD]))
		elif _sim.gear.wants_to_buy():
			good = GearSystem.ARMS
			price = ceili(values[good] * 2.0 / float(values[Letters.GOLD]))
		ship.offers.append({"give": Letters.GOLD, "n": price, "get": good, "m": maxi(1, floori(price * values[Letters.GOLD] / float(values[good]))), "left": 3 if good == Battery.GUN else 2})


## The player takes an offer once. False when it is not possible (the player is told why).
func trade(index: int) -> bool:
	if not moored() or index < 0 or index >= ship.offers.size() or ship.offers[index]["left"] <= 0:
		_sim.events.command_failed.emit("Kupiec nie ma już tej oferty")
		return false
	var offer := ship.offers[index]
	var price: Dictionary[StringName, int] = {offer["give"]: offer["n"]}
	if not _sim.stockpile.take_all(price):
		_sim.events.command_failed.emit("Brakuje towarów na wymianę")
		return false
	offer["left"] -= 1
	_unload(offer["get"], offer["m"])
	_sim.events.harbour_changed.emit()
	return true


# --- movement ----------------------------------------------------------------------------------------------

## Metres from the turning point to where ships come into sight.
func _way_length(b: Berth) -> float:
	return (_sim.region.size + HORIZON - b.turn.y) / Berth.direction(b.bearing).y


## A place on the way, s metres from the turning point: straight inside the region, a gentle bow beyond it.
func _on_way(b: Berth, s: float, bow: float) -> Vector2:
	var o := Berth.direction(b.bearing)
	var beyond := maxf(s - (_sim.region.size - b.turn.y) / o.y, 0.0)
	return b.turn + o * s + Vector2(o.y, -o.x) * bow * 0.0018 * beyond * beyond


func _plan_arrival(bow: float) -> void:
	var b := ship.berth
	var s := _way_length(b)
	var time := float(_sim.tick)
	var angle := 0.0
	while true:
		var here := _on_way(b, s, bow)
		var next := _on_way(b, s - 1.0, bow)
		angle = rad_to_deg(atan2(next.x - here.x, next.y - here.y))
		if s < 0.5:
			angle = b.bearing + 180.0
		angle = fposmod(angle, 360.0)
		ship.add_key(time, here, angle)
		if s <= 0.0:
			break
		if s > 42.0:
			ship.sails_tick = roundi(time)
		var pace := clampf(0.4 + s * 0.022, 0.4, SPEED)
		var step := minf(3.0, s)
		time += step / pace
		s -= step
	time = _turn(time, b.turn, angle, b.yaw)
	_pull(time, b.turn, b.place, ship.track[-1] / 100.0)


func _plan_departure() -> void:
	var b := ship.berth
	var angle := ship.track[-1] / 100.0
	ship.track.clear()
	var time := _pull(_sim.tick + 6.0, b.place, b.turn, angle)
	time = _turn(time, b.turn, angle, b.bearing)
	angle = ship.track[-1] / 100.0
	ship.sails_tick = roundi(time) - 8
	var length := _way_length(b)
	var s := 0.0
	while s < length:
		var pace := clampf(0.4 + s * 0.022, 0.4, SPEED)
		time += 3.0 / pace
		s += 3.0
		var here := _on_way(b, s, 1.0)
		var before := _on_way(b, s - 1.0, 1.0)
		var to := rad_to_deg(atan2(here.x - before.x, here.y - before.y))
		angle += wrapf(to - angle, -180.0, 180.0)
		ship.add_key(time, here, angle)


## Turns in place, slowly at both ends. Returns the time when it is done.
func _turn(time: float, at: Vector2, from: float, to: float) -> float:
	var by := wrapf(to - from, -180.0, 180.0)
	var ticks := absf(by) / 2.6
	for i: int in range(0, 9):
		ship.add_key(time + ticks * i / 8.0 + i * 0.05, at, from + by * smoothstep(0.0, 1.0, i / 8.0))
	return time + ticks + 0.4


## Pulled by ropes from one place to another.
func _pull(time: float, from: Vector2, to: Vector2, angle: float) -> float:
	var ticks := 6.0 + from.distance_to(to) / 0.35
	for i: int in range(1, 9):
		ship.add_key(time + ticks * i / 8.0, from.lerp(to, smoothstep(0.0, 1.0, i / 8.0)), angle)
	return time + ticks


# --- berths ------------------------------------------------------------------------------------------------

## Looks at every edge of a high deck; of the places where the ship fits the one with the longest wall is best.
func _find_berth() -> Berth:
	var roads := _sim.roads
	var best: Berth = null
	var best_score := 0
	for cell: int in roads.kinds:
		if not RoadSystem.is_high(roads.kinds[cell]) or _sim.buildings.occupancy[cell] != 0:
			continue
		var at := _pos(cell)
		for out: Vector2i in PathGrid.NEIGHBOURS:
			var along := Vector2i(absi(out.y), absi(out.x))
			# not where a bollard, a post or a ladder stands
			if (at.x * along.x + at.y * along.y) % 4 != 3 or not _is_wall(at, out):
				continue
			var before := _wall_length(at, out, -along)
			var after := _wall_length(at, out, along)
			var score := mini(before, after) * 2 + before + after
			if mini(before, after) < 2 or before + after + 1 < CONTACT or score <= best_score:
				continue
			var b := _berth_at(at, out, along)
			if b and _reaches_land(cell):
				best = b
				best_score = score
	return best


func _is_wall(at: Vector2i, out: Vector2i) -> bool:
	var map := _sim.region
	if not map.in_bounds(at.x, at.y):
		return false
	var cell := map.index(at.x, at.y)
	var kind: int = _sim.roads.kinds.get(cell, RoadSystem.Kind.NONE)
	return RoadSystem.is_high(kind) and _sim.roads.decks[cell] == _sim.roads.level_of(kind) and _free(at + out)


func _wall_length(at: Vector2i, out: Vector2i, step: Vector2i) -> int:
	var n := 0
	while n < HALF_LENGTH and _is_wall(at + step * (n + 1), out):
		n += 1
	return n


## Deep water with nothing built over it. Beyond the southern edge is the open sea.
func _free(at: Vector2i) -> bool:
	var map := _sim.region
	if at.y >= map.size:
		return true
	if not map.in_bounds(at.x, at.y):
		return false
	return map.is_water(at.x, at.y) and map.water_level_m() - map.height_m(at.x, at.y) >= DEPTH \
		and not _sim.roads.has(map.index(at.x, at.y)) and _sim.buildings.occupancy[map.index(at.x, at.y)] == 0


func _row_free(middle: Vector2i, along: Vector2i) -> bool:
	for k: int in range(-HALF_LENGTH, HALF_LENGTH + 1):
		if not _free(middle + along * k):
			return false
	return true


func _berth_at(at: Vector2i, out: Vector2i, along: Vector2i) -> Berth:
	for row: int in range(1, 8):
		if not _row_free(at + out * row, along):
			return null
	var b := Berth.new()
	b.foot = at
	b.out = out
	b.place = Vector2(at) + Vector2(0.5, 0.5) + Vector2(out) * (0.5 + GAP + HALF_WIDTH)
	# away from the wall until there is room to turn
	for far: int in range(8, 41):
		if not _row_free(at + out * (far + 4), along):
			break
		if _set_turn(b, b.place + Vector2(out) * far, along):
			return b
	# or along it, towards the sea
	if along.y:
		for far: int in range(6, 41):
			var end := at + along * (HALF_LENGTH + far)
			var clear := true
			for row: int in range(1, 8):
				clear = clear and _free(end + out * row)
			if not clear:
				break
			if _set_turn(b, b.place + Vector2(along) * far, along):
				return b
	return null


func _set_turn(b: Berth, at: Vector2, along: Vector2i) -> bool:
	for cell: Vector2i in _disc(at, TURN_RADIUS):
		if not _free(cell):
			return false
	for i: int in 13:
		@warning_ignore("integer_division")
		var bearing := (i + 1) / 2 * 10 * (1 if i % 2 else -1)
		var o := Berth.direction(bearing)
		var clear := true
		var s := TURN_RADIUS
		while clear and at.y + o.y * s < _sim.region.size:
			for side: int in range(-floori(LANE), floori(LANE) + 1):
				var p := at + o * s + Vector2(o.y, -o.x) * side
				if not _free(Vector2i(p.floor())):
					clear = false
					break
			s += 1.0
		if clear:
			b.turn = at
			b.bearing = bearing
			# of the two ways to lie there, the one with the shorter turn
			b.yaw = 90 if along.x else 180
			if absf(wrapf(b.yaw - bearing - 180.0, -180.0, 180.0)) > 90.0:
				b.yaw = (b.yaw + 180) % 360
			return true
	return false


static func _disc(at: Vector2, radius: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for z: int in range(floori(at.y - radius), ceili(at.y + radius)):
		for x: int in range(floori(at.x - radius), ceili(at.x + radius)):
			if Vector2(x + 0.5, z + 0.5).distance_squared_to(at) <= radius * radius:
				out.append(Vector2i(x, z))
	return out


## One can walk from the deck to the land over decks.
func _reaches_land(cell: int) -> bool:
	var seen: Dictionary[int, bool] = {cell: true}
	var queue: Array[int] = [cell]
	while not queue.is_empty():
		var p := _pos(queue.pop_back())
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var n := p + d
			if not _sim.region.in_bounds(n.x, n.y):
				continue
			var next := _sim.region.index(n.x, n.y)
			if seen.has(next):
				continue
			if not _sim.region.is_water(n.x, n.y):
				return true
			if _sim.roads.has_deck(next) and _sim.buildings.occupancy[next] == 0:
				seen[next] = true
				queue.append(next)
	return false


## Notes the cells the ship needs until it has left.
func _reserve() -> void:
	reserved = _cells_for(ship.berth)


func _cells_for(b: Berth) -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	if b == null:
		return out
	var along := Vector2i(absi(b.out.y), absi(b.out.x))
	for k: int in range(-3, 4):
		for inland: int in 4:
			_keep(out, b.foot + along * k - b.out * inland)
	for x: int in range(2, 5):  # room for its cargo
		for inland: int in range(3, 6):
			_keep(out, b.foot + along * x - b.out * inland)
	var steps := ceili(b.place.distance_to(b.turn))
	for i: int in steps + 1:
		var middle := b.place.lerp(b.turn, i / float(maxi(steps, 1)))
		for k: int in range(-HALF_LENGTH, HALF_LENGTH + 1):
			for side: int in range(-3, 4):
				_keep(out, Vector2i((middle + Vector2(along) * k + Vector2(b.out) * side).floor()))
	for cell: Vector2i in _disc(b.turn, TURN_RADIUS):
		_keep(out, cell)
	var o := Berth.direction(b.bearing)
	var s := 0.0
	while b.turn.y + o.y * s < _sim.region.size + 1:
		for cell: Vector2i in _disc(b.turn + o * s, LANE):
			_keep(out, cell)
		s += 3.0
	return out


func _keep(out: Dictionary[int, bool], at: Vector2i) -> void:
	if _sim.region.in_bounds(at.x, at.y):
		out[_sim.region.index(at.x, at.y)] = true


@warning_ignore("integer_division")
func _pos(cell: int) -> Vector2i:
	return Vector2i(cell % _sim.region.size, cell / _sim.region.size)


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"ship": ship.to_dict() if ship else {}, "welcome": welcome, "visits": visits, "next": next_tick}


func from_dict(d: Dictionary) -> void:
	welcome = bool(d.get("welcome", true))
	visits = int(d.get("visits", 0))
	next_tick = int(d.get("next", -1))
	var s: Dictionary = d.get("ship", {})
	ship = Ship.from_dict(s) if not s.is_empty() else null
	_known = false
	_lane_version = -1
	reserved.clear()
	if ship:
		_reserve()
	_arrange()
