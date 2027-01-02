class_name LogisticsSystem
extends RefCounted
## Carrying goods (M10, decision D4): people take what buildings made to the nearest store and bring them what
## they need. The time is the time of the walk, so the distance to a store matters.
## Who carries: porters employed in storehouses, and grown-ups without a job. When a building stands because
## nobody comes, its own workers go themselves (and do not work meanwhile), so nothing is ever stuck for good.
## When there are too few to carry, workers do not wait for that: they take every full load to the store, towards
## the evening the rest, and what lies in buildings where nobody works.
## Drivers of a cart shed take much more at once and go faster, but only where a road leads to the door. What
## they can reach is left to them, unless a building is about to stand.
## Until there is a storehouse, the camp is the store; a granary takes only food, grain and flour. All stores share one stock of the settlement; goods in
## buildings and in people's hands are not in it.

## Smaller loads wait for more, unless the building stands or the day is ending.
const MIN_LOAD := 3
const CART_MIN_LOAD := 10
## Nobody carries more than one of these: a horse on a rope, a gun on its wheels.
const SINGLE: Array[StringName] = [HorseKeeping.HORSE, Battery.GUN]
## A buffer this full is a matter for everyone, not only for carts.
const CROWDED := 0.7
const TIDY_FROM := 17 * 60
## Ticks between looking at buildings that stand.
const HELP_EVERY := 10
## One who carries is enough for so many workshops; the last minutes of the working day are for the rest of the goods.
const SHOPS_EACH := 5
const LAST_TIDY := 80
## Metres of walking a load is worth more: by the building's priority, and when it stands.
const PRIORITY_METRES := 20.0
const URGENT_METRES := 60.0
## Goods for sale wait until the settlement has what it needs.
const SALE_METRES := 40.0
## Loads a docker takes at once to a ship (on a barrow).
const DOCKER_LOADS := 2

const GRAIN := &"grain"
## Days of bread for everybody that a brewery leaves in the stores as grain.
const WOOL := &"wool"
## Wool in one coat.
const WOOL_COAT := 3
const KEEP_GRAIN_DAYS := 10
## Kept in a granary though nobody eats it as it is.
const RAW_FOOD: Array[StringName] = [&"grain", &"flour"]

## Trips under way: person id -> trip.
var hauls: Dictionary[int, Haul] = {}
## Goods move at once, without people (tests of other systems).
var instant := false
## People who have a cart with them now (it stays in the shed otherwise).
var carts: Dictionary[int, bool] = {}

var _sim: Simulation
## Worked out from the trips and kept up to date by _count, so that nobody has to look through all of them:
## goods on the way to a building, goods somebody is coming to a building for (building -> good -> count)
## and goods in the stock somebody is coming for.
var _coming: Dictionary[int, Dictionary] = {}
var _claimed: Dictionary[int, Dictionary] = {}
var _booked: Dictionary[StringName, int] = {}
## Finished stores, and each building's door and the store nearest to it (_way_key), for the buildings' version.
var _stores: Array[Building] = []
## Numbers of the buildings that make something, finished or not.
var _workshops: Array[int] = []
## Which goods are food (is_food).
var _edible: Dictionary[StringName, bool] = {}
var _sheds: Array[Building] = []
## Buildings carts serve, for this tick.
var _served: Dictionary[int, bool] = {}
var _served_tick := -1
var _ways: Dictionary[int, Vector2i] = {}
var _places_version := -1
## Buildings that may still have something to carry in this tick (-1 = look at all of them again).
var _open: Array[int] = []
var _open_tick := -1
var _quay_score := INF
## Too few carry (food and other goods), for this tick.
var _short: Array[bool] = [false, false]
var _short_tick := -1


func _init(sim: Simulation) -> void:
	_sim = sim


func step() -> void:
	if instant:
		_move_all()
	elif _sim.tick % HELP_EVERY == 0 and working_hours():
		_call_help()


func working_hours() -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return minute >= _sim.balance.work_start_minute and minute < _sim.balance.work_end_minute


# --- stores -------------------------------------------------------------------------------------------------

func stores() -> Array[Building]:
	_update_places()
	return _stores


func _update_places() -> void:
	if _places_version == _sim.buildings.version:
		return
	_places_version = _sim.buildings.version
	_ways.clear()
	_stores = []
	_sheds = []
	_workshops = []
	_served_tick = -1
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if b.done and def and def.store:
			_stores.append(b)
		if b.done and def and def.carts:
			_sheds.append(b)
		if def and def.works():
			_workshops.append(id)


## The cell in front of the building's door (x) and the one of the nearest store (y) that takes food, or other goods.
func _way_of(b: Building, food := false) -> Vector2i:
	_update_places()
	var key := _way_key(b, food)
	if not _ways.has(key):
		var door := _sim.routine.door_cell(b)
		_ways[key] = Vector2i(door, _store_or_camp(door, food))
	return _ways[key]


static func _way_key(b: Building, food: bool) -> int:
	return b.id * 2 + int(food)


func is_food(good: StringName) -> bool:
	if not _edible.has(good):
		_edible[good] = good in _sim.balance.foods or good in RAW_FOOD
	return _edible[good]


## What the building makes goes to a granary (if any of it can be eaten).
func makes_food(b: Building) -> bool:
	return food_maker(_sim.building_defs.get(b.def_id))


func food_maker(def: BuildingDef) -> bool:
	return def != null and def.recipe_outputs.keys().any(is_food)


## Somewhere goods that no granary takes must lie: in the camp, until there is a storehouse.
func camp_is_store() -> bool:
	for b: Building in stores():
		if not (_sim.building_defs[b.def_id] as BuildingDef).food_only:
			return false
	return true


## The cell where such goods are handed over in the store nearest to a cell.
func store_near(cell: int, good: StringName = &"") -> int:
	if good == HorseKeeping.HORSE:
		# horses do not live between barrels
		var gate := _sim.horse_keeping.gate_near(cell)
		if gate >= 0:
			return gate
	return _store_or_camp(cell, is_food(good))


func _store_or_camp(cell: int, food: bool) -> int:
	var best := _nearest_store(cell, food)
	return best if best >= 0 else _sim.routine.camp()


func _nearest_store(cell: int, food := false) -> int:
	var best := -1
	var best_d := INF
	for b: Building in stores():
		if not food and (_sim.building_defs[b.def_id] as BuildingDef).food_only:
			continue
		var door := _sim.routine.door_cell(b)
		var d := metres(cell, door)
		if d < best_d:
			best = door
			best_d = d
	return best


## The same, but -1 when there is no store and no camp yet (changes nothing).
func nearest_store_or_camp(cell: int, food := false) -> int:
	var best := _nearest_store(cell, food)
	return best if best >= 0 else _sim.routine.campfire


## Metres in a straight line from a cell to the nearest store (-1 = no store and no camp yet). For the UI:
## changes nothing.
func store_distance(cell: int, food := false) -> float:
	var store := _nearest_store(cell, food)
	if store < 0:
		store = _sim.routine.campfire
	return metres(cell, store) if store >= 0 else -1.0


## Finished cart sheds.
func sheds() -> Array[Building]:
	_update_places()
	return _sheds


## A road leads from the building's door to the nearest store and to a cart shed.
func on_cart_road(b: Building, food := false) -> bool:
	var way := _way_of(b, food)
	if _sim.paths.cart_way(way.x, way.y).is_empty():
		return false
	for shed: Building in sheds():
		if not _sim.paths.cart_way(_way_of(shed).x, way.x).is_empty():
			return true
	return false


## Carts come here, so people leave the goods to them.
func _is_served(b: Building, food: bool) -> bool:
	_update_places()
	if _sheds.is_empty():
		return false
	if _served_tick != _sim.tick:
		_served_tick = _sim.tick
		_served.clear()
	var key := _way_key(b, food)
	if not _served.has(key):
		var driven := false
		for shed: Building in _sheds:
			driven = driven or shed.workers > 0
		_served[key] = driven and on_cart_road(b, food)
	return _served[key]


# --- trips --------------------------------------------------------------------------------------------------

## Finds the best trip for the person and takes it on. only: the one building to help (0 = any). food_only: nothing else.
func take_job(c: Citizen, only := 0, cart := false, food_only := false, out_only := false) -> bool:
	var h: Haul = null
	if not instant:
		var work: Building = _sim.buildings.buildings.get(c.workplace_id)
		if only == 0 and work and (_sim.building_defs[work.def_id] as BuildingDef).docks:
			h = _for_the_ships(c.cell, DOCKER_LOADS)
		if h == null:
			h = _best(c.cell, only, cart, food_only, _sim.horse_teams.capacity(c) if cart else 0, out_only)
	if h == null:
		return false
	h.cart = cart
	if cart:
		carts[c.id] = true
	hauls[c.id] = h
	_count(h, 1)
	return true


## The person stands somewhere on their trip: loads or unloads if this is the place. Returns the cell to walk
## to next, or -1 when the trip is over.
func next_cell(c: Citizen) -> int:
	var h: Haul = hauls[c.id]
	if h.building_id < 0:
		var cell := _next_at_quay(c, h)
		if cell != -2:
			return cell
	var b: Building = _sim.buildings.buildings.get(h.building_id)
	if not h.loaded:
		if b == null:
			_end(c.id)
			return -1
		var way := _way_of(b, is_food(h.good))
		var source := way.y if h.deliver else way.x
		if c.cell != source:
			return source
		_load(h, b, _sim.horse_teams.capacity(c) if h.cart else _sim.balance.carry_capacity)
		if h.count <= 0:
			_end(c.id)
			return -1
	if h.deliver and b == null:
		_count(h, -1)
		h.deliver = false
		_count(h, 1)
	var goal := _sim.routine.door_cell(b) if h.deliver else store_near(c.cell, h.good)
	if c.cell != goal:
		return goal
	if h.deliver:
		b.input[h.good] = b.input.get(h.good, 0) + h.count
		if h.good == Battery.GUN and (_sim.building_defs[b.def_id] as BuildingDef).battery:
			_sim.battery.brought(b)
	else:
		_sim.stockpile.add(h.good, h.count)
	_end(c.id)
	return -1



## The same for goods that go to a ship, or back from the quay. -2 = from here on it is a trip to a store.
func _next_at_quay(c: Citizen, h: Haul) -> int:
	var place := quayside(h.building_id)
	var quay := place.porter_cell() if place else -1
	if not h.loaded:
		if quay < 0 or (place.short(h.good) <= 0 if h.deliver else place.short(h.good) >= 0):
			_end(c.id)
			return -1
		var source := store_near(quay, h.good) if h.deliver else quay
		if c.cell != source:
			return source
		_count(h, -1)
		h.count = mini(h.count, place.spare(h.good) if h.deliver else -place.short(h.good))
		h.loaded = h.count > 0
		if h.loaded and h.deliver:
			if h.good == HorseKeeping.HORSE:
				_sim.horse_teams.take(c)
			else:
				_sim.stockpile.add(h.good, -h.count)
		elif h.loaded:
			place.take(h.good, h.count)
			if h.good == HorseKeeping.HORSE:
				_sim.horse_teams.meet(c)
			_sim.cranes.note(h.building_id, h.good)
			h.building_id = 0
		_count(h, 1)
		if not h.loaded:
			_end(c.id)
			return -1
		if not h.deliver:
			return -2
	if quay < 0 or not place.accepts(h.good):
		_count(h, -1)
		h.deliver = false  # nobody waits for it any more
		h.building_id = 0
		_count(h, 1)
		return -2
	if c.cell != quay:
		return quay
	place.put(h.good, h.count)
	_sim.cranes.note(h.building_id, h.good)
	_end(c.id)
	return -1


## The quay, or the hold of one of our ships; null when it has sailed.
func quayside(id: int) -> Quayside:
	if id == Letters.QUAY:
		return _sim.letters
	return _sim.fleet.guests.dock() if _sim.fleet.guests.is_place(id) else _sim.fleet.trade.dock(id)


## Somebody is on the way to such a place with goods.
func expected(id: int) -> bool:
	return _coming.has(id) and _coming[id].values().any(func(n: int) -> bool: return n > 0)


## The best trip between the stores and the ships, or null; its score is in _quay_score.
func _for_the_ships(from: int, loads := 1) -> Haul:
	_quay_score = INF
	var best: Haul = null
	if not (_sim.letters.list.is_empty() and _sim.letters.quay.is_empty() and _sim.privileges.order() == null):
		best = _for_the_ship(from, Letters.QUAY, null, 0.0, loads)
	for boat: Boat in _sim.fleet.boats.values():
		if boat.phase == Boat.Phase.MOORED and (_sim.fleet.trade.served(boat) or _sim.fleet.guests.here(boat)):
			best = _for_the_ship(from, SeaTrade.place_id(boat.id), best, SALE_METRES, loads)
	return best


## The best trip between the stores and one place at the water, if it is better than the best so far.
func _for_the_ship(from: int, id: int, so_far: Haul, extra: float, loads: int) -> Haul:
	var best := so_far
	var place := quayside(id)
	var quay := place.porter_cell() if place else -1
	if quay < 0:
		return best
	var capacity := _sim.balance.carry_capacity * (loads + _sim.cranes.lift(id) - 1)
	var room := place.room()
	if room < Quayside.ANY and _coming.has(id):
		for good: StringName in _coming[id]:
			room -= _coming[id][good]
	for good: StringName in place.goods():
		var short := place.short(good)
		var deliver := short > 0
		var left := absi(short) - _promised(id, good, deliver)
		# one horse on one rope
		var count := mini(left, 1 if good in SINGLE else capacity)
		if deliver:
			left = mini(left, room)
			count = mini(mini(count, room), place.spare(good) - _booked.get(good, 0))
		if count <= 0 or count < mini(left, MIN_LOAD) and good not in SINGLE:
			continue
		var store := store_near(quay, good)
		var score := metres(from, store if deliver else quay) + metres(store, quay) + extra
		if score < _quay_score:
			_quay_score = score
			best = Haul.new()
			best.good = good
			best.count = count
			best.building_id = id
			best.deliver = deliver
	return best


## The trip is over: what was promised is free again.
func _end(person: int) -> void:
	_sim.horse_teams.led.erase(person)
	_count(hauls[person], -1)
	hauls.erase(person)
	_open_tick = -1


## Adds the trip to the sums (1) or takes it out of them (-1); call around every change of a trip.
func _count(h: Haul, sign_: int) -> void:
	var n := h.count * sign_
	if h.deliver:
		_add(_coming, h.building_id, h.good, n)
		if not h.loaded:
			_booked[h.good] = _booked.get(h.good, 0) + n
	elif not h.loaded:
		_add(_claimed, h.building_id, h.good, n)


static func _add(sums: Dictionary[int, Dictionary], building_id: int, good: StringName, n: int) -> void:
	if not sums.has(building_id):
		sums[building_id] = {}
	var goods := sums[building_id]
	goods[good] = goods.get(good, 0) + n


## How many of the building's workers are away carrying.
func away_from(building_id: int) -> int:
	var n := 0
	for id: int in hauls:
		if _sim.population.citizens[id].workplace_id == building_id:
			n += 1
	return n


## The same for all buildings at once.
func away() -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	for id: int in hauls:
		var place := _sim.population.citizens[id].workplace_id
		if place:
			out[place] = out.get(place, 0) + 1
	return out


## Goods in people's hands.
func carried() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for id: int in hauls:
		var h := hauls[id]
		if h.loaded:
			out[h.good] = out.get(h.good, 0) + h.count
	return out


## The promise becomes a load: as much as there really is (and some more, if more has been made meanwhile).
func _load(h: Haul, b: Building, capacity: int) -> void:
	_count(h, -1)
	_open_tick = -1
	if h.good in SINGLE:
		capacity = 1
	if h.deliver:
		h.count = mini(h.count, _sim.stockpile.amount(h.good))
		_sim.stockpile.add(h.good, -h.count)
	else:
		var there: int = b.output.get(h.good, 0)
		var others := _promised(b.id, h.good, false)
		h.count = clampi(there - others, mini(h.count, there), mini(capacity, there))
		b.output[h.good] = there - h.count
	h.loaded = true
	_count(h, 1)


## How much of a good may be taken out of the stores for a building: for a brewery only what nobody will miss.
func to_spare(def: BuildingDef, good: StringName) -> int:
	if good == BlackPowder.GOOD:
		return maxi(_sim.stockpile.amount(good) - BlackPowder.KEPT, 0)
	if good == TimberReserve.WOOD and TimberReserve.eats(def):
		return _sim.timber.spare()
	if not def.luxury:
		return _sim.stockpile.amount(good)
	if good == GRAIN:
		return maxi(_sim.stockpile.amount(good) - ceili(_sim.food.daily_need() * KEEP_GRAIN_DAYS), 0)
	if good == WOOL:
		# first a winter coat for everybody, then cloth for dyeing and little bags for the moths
		var n := _sim.coats.count()
		return maxi(_sim.stockpile.amount(good) - (n.y - n.x) * WOOL_COAT, 0)
	return _sim.letters.spare(good)


func _best(from: int, only: int, cart := false, food_only := false, takes := 0, out_only := false) -> Haul:
	var best: Haul = null
	var best_score := INF
	var late := _sim.calendar.minute_of_day(_sim.tick) >= TIDY_FROM
	var capacity := takes if cart else _sim.balance.carry_capacity
	var least := CART_MIN_LOAD if cart else MIN_LOAD
	var tools := _sim.stockpile.amount(ToolKits.GOOD) >= ToolKits.SET
	# within a tick others only take jobs, so a building with nothing left to carry can be skipped
	var fresh := _open_tick != _sim.tick
	var left: Array[int] = []
	var ids: Array[int] = []
	if only:
		ids.append(only)
	elif fresh or cart or food_only:
		_update_places()
		ids = _workshops
	else:
		ids = _open
	for id: int in ids:
		var b: Building = _sim.buildings.buildings[id]
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if not b.done or def == null or not def.works():
			continue
		var seen := false
		for deliver: bool in [false, true]:
			if deliver and (out_only or b.paused or b.wanted_workers <= 0) or not deliver and not _holds(b):
				continue
			var recipe := ProductionSystem.needs(b, def) if deliver else ProductionSystem.made(b, def)
			var kit: int = _sim.tool_kits.wanted(b) if deliver and tools and not cart else 0
			if kit:
				recipe = recipe.merged({ToolKits.GOOD: kit} as Dictionary[StringName, int])
			for good: StringName in recipe:
				var food := is_food(good)
				if food_only and not food or not deliver and good in def.inner_goods:
					continue
				var count := 0
				var urgent := false
				if deliver:
					var coming: int = b.input.get(good, 0) + _promised(id, good, true)
					# a yard waits for the last two coins of a ship as well
					urgent = coming < recipe[good] and (def.slip or def.recipe_inputs.has(good)) and b.flock == null
					count = mini((kit if good == ToolKits.GOOD else ProductionSystem.wanted(b, def, good)) - coming,
						to_spare(def, good) - _booked.get(good, 0))
				else:
					count = b.output.get(good, 0) - _promised(id, good, false)
					if b.status != ProductionSystem.Status.OUTPUT_FULL:
						if good == ShoeSystem.SHOES:
							count -= _sim.shoes.kept_back(b)
						elif good == CoatSystem.COATS:
							count -= _sim.coats.kept_back(b)
						elif good == CoatSystem.BLUE:
							count -= _sim.coats.blue_kept(b)
						elif good in GearSystem.GOODS:
							count -= _sim.gear.kept_back(b)
				if count <= 0:
					continue
				var by_hand := deliver and (good == ToolKits.GOOD or def.extra_inputs.has(good))
				if good == ToolKits.GOOD and by_hand and count < kit:
					continue
				if good == Battery.GUN and deliver and _promised(id, good, true) > 0:
					# one after the other, there is no overtaking with guns
					continue
				var served := not by_hand and not cart and not only and _is_served(b, food)
				if not deliver:
					urgent = b.status == ProductionSystem.Status.OUTPUT_FULL \
						or (served and b.output.get(good, 0) >= ProductionSystem.buffer_limit(def, recipe, good) * CROWDED)
				count = mini(count, 1 if good in SINGLE else capacity)
				if served and not urgent and not b.paused:
					continue
				if count < least and good not in SINGLE and not by_hand and not urgent and not (late and not deliver) and not b.paused:
					continue
				var way := _way_of(b, food)
				if not seen:
					seen = true
					left.append(id)
				if cart and (_sim.paths.cart_way(from, way.y if deliver else way.x).is_empty() \
						or _sim.paths.cart_way(way.x, way.y).is_empty()):
					continue
				var score := metres(from, way.y if deliver else way.x) + metres(way.x, way.y) \
					- b.priority * PRIORITY_METRES - (URGENT_METRES if urgent else 0.0)
				if score < best_score:
					best_score = score
					best = Haul.new()
					best.good = good
					best.count = count
					best.building_id = id
					best.deliver = deliver
	if not only and not cart and not food_only:
		_open = left
		_open_tick = _sim.tick
		var ship := _for_the_ships(from)
		if ship and _quay_score < best_score:
			return ship
	return best


## Anything lies ready there.
static func _holds(b: Building) -> bool:
	for good: StringName in b.output:
		if b.output[good] > 0:
			return true
	return false


## Goods others are already coming for (or bringing) in this building.
func _promised(building_id: int, good: StringName, deliver: bool) -> int:
	var sums := _coming if deliver else _claimed
	return sums[building_id].get(good, 0) if sums.has(building_id) else 0


## Goods in a building somebody is coming to carry away.
func claimed(building_id: int, good: StringName) -> int:
	return _promised(building_id, good, false)


## Buildings that stand for want of transport send one of their own.
func _call_help() -> void:
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		var stands := needs_help(b)
		if not stands and not own_load(b) or _best(_sim.routine.door_cell(b), id, false, false, 0, not stands) == null:
			continue
		for c: Citizen in _sim.workforce.workers_of(id):
			if c.walk == null and not hauls.has(c.id) and c.act != Citizen.Act.HOME:
				_sim.routine.replan(c)
				break


## The building stands and its own people could do something about it.
func needs_help(b: Building) -> bool:
	return b.status == ProductionSystem.Status.OUTPUT_FULL or b.status == ProductionSystem.Status.NO_INPUT


## Fewer people carry than the settlement needs: porters of the stores and everybody without a job.
func short_of_hands(food := false) -> bool:
	if _short_tick != _sim.tick:
		_short_tick = _sim.tick
		_update_places()
		var carriers := _sim.workforce.unemployed()
		var keepers := 0
		for b: Building in _stores:
			if (_sim.building_defs[b.def_id] as BuildingDef).food_only:
				keepers += b.workers
			else:
				carriers += b.workers
		var shops := 0
		for id: int in _workshops:
			shops += int(_sim.buildings.buildings[id].workers > 0)
		_short = [carriers * SHOPS_EACH < shops, (carriers + keepers) * SHOPS_EACH < shops]
	return _short[int(food)]


## Its own people should take goods from there to a store now, though the building does not stand.
func own_load(b: Building) -> bool:
	if not b.done or not _holds(b):
		return false
	var evening := _sim.calendar.minute_of_day(_sim.tick) >= _sim.balance.work_end_minute - LAST_TIDY
	for good: StringName in b.output:
		if b.output[good] - _promised(b.id, good, false) >= (1 if evening else _sim.balance.carry_capacity):
			var food := is_food(good)
			if short_of_hands(food) and not _is_served(b, food):
				return true
	return false


## A building where nobody works and goods are left, for somebody whose own work is done (0 = none).
func forsaken(from: int) -> int:
	if _sim.calendar.minute_of_day(_sim.tick) < _sim.balance.work_end_minute - LAST_TIDY or not short_of_hands():
		return 0
	_update_places()
	var best := 0
	var least := INF
	for id: int in _workshops:
		var b: Building = _sim.buildings.buildings[id]
		if b.workers == 0 and own_load(b) and metres(from, _sim.routine.door_cell(b)) < least \
				and _best(from, id, false, false, 0, true) != null:
			least = metres(from, _sim.routine.door_cell(b))
			best = id
	return best


func _move_all() -> void:
	var stock := _sim.stockpile
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if not b.done or def == null or not def.works():
			continue
		for good: StringName in b.output:
			stock.add(good, b.output[good])
			b.output[good] = 0
		if b.paused:
			continue
		var kit: int = _sim.tool_kits.wanted(b) - b.input.get(ToolKits.GOOD, 0)
		if kit > 0 and stock.amount(ToolKits.GOOD) >= kit:
			stock.add(ToolKits.GOOD, -kit)
			b.input[ToolKits.GOOD] = b.input.get(ToolKits.GOOD, 0) + kit
		for good: StringName in ProductionSystem.needs(b, def):
			var want: int = ProductionSystem.wanted(b, def, good) - b.input.get(good, 0)
			var part := clampi(want, 0, to_spare(def, good) if TimberReserve.eats(def) else stock.amount(good))
			stock.add(good, -part)
			b.input[good] = b.input.get(good, 0) + part


@warning_ignore("integer_division")
func metres(a: int, b: int) -> float:
	var size := _sim.region.size
	return Vector2(a % size, a / size).distance_to(Vector2(b % size, b / size))


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var list: Array = []
	for id: int in hauls:
		var d := hauls[id].to_dict()
		d["who"] = id
		list.append(d)
	return {"hauls": list, "carts": carts.keys()}


func from_dict(d: Dictionary) -> void:
	hauls.clear()
	carts.clear()
	for id: Variant in d.get("carts", []):
		carts[int(id)] = true
	_coming.clear()
	_claimed.clear()
	_booked.clear()
	_open_tick = -1
	for e: Dictionary in d.get("hauls", []):
		hauls[int(e["who"])] = Haul.from_dict(e)
		_count(hauls[int(e["who"])], 1)
