class_name RoutineSystem
extends RefCounted
## What everybody does during the day (M7). Workers set out so that they arrive when work starts, woodcutters
## go to the tree being cut, the others work inside and step out for a breath now and then. Children play
## around their home, people without work stroll. In the evening everyone goes home.
## A person decides only when the last activity ends (Citizen.until_tick); a walk is planned as a whole.
## The choices come from a hash of the person and the tick, so they do not disturb the simulation's rng.
## Families without a house live in the camp: each has a tent spot around the campfire.
## Drivers fetch their cart from the shed, go from job to job with it and bring it back.
## Fishers go to the water with a rod or a boat, stay there for a while and bring what they caught to the hut.
## Sea fishers go on board of their cutter (SeaFishing) and carry its catch to the net house.
## Porters and people without a job carry goods; what and where to is LogisticsSystem's choice.

const LEISURE_START := 7 * 60
const LEISURE_END := 19 * 60
const PLAY_RADIUS := 9
const PUDDLE_RADIUS := 6
const STROLL_RADIUS := 22
## How often someone working outside looks whether the place changed (the next tree).
const OUTSIDE_WORK_TICKS := 10
## A woodcutter who brought logs splits some at the hut for so many ticks (and up to as many more).
const SPLIT_TICKS := 16
const CAMP_GAP := 4
## Ticks a fisher stays at one place with a rod or a boat (and up to as many more), and then at the hut.
const ROD_TICKS := 80
const BOAT_TICKS := 90
## Ticks to take one fish out of a boat, and to start with it. A rod in a boat catches this much faster.
const UNLOAD_TICKS := 5
const UNLOAD_START := 4
const BOAT_LUCK := 2
const HUT_TICKS := 25
## How much faster than walking (over water) a boat goes.
const ROW_PACE := 1.7
## How far from home people go to the harbour (m), and how far from the ship they stand.
const HARBOUR_WALK := 90
const CROWD := 9
const LAUNCH_WALK := 120
## How often someone with nothing to carry looks again.
const IDLE_TICKS := 15
## Keepers of a granary see to the grain and the cat between two trips.
const KEEP_TICKS := 25
## Of a hundred people with a free moment, how many go to talk to somebody who stands near, and how near that is.
const COMPANY := 45
const COMPANY_REACH := 14
## Ticks on the bench before the house (and up to as many more).
const REST_TICKS := 25
const TEND_TICKS := 24
## What nobody does in the rain.
const IN_THE_SUN: Array[Citizen.Act] = [Citizen.Act.STROLL, Citizen.Act.BREAK, Citizen.Act.REST, Citizen.Act.TEND, Citizen.Act.WATCH, Citizen.Act.MEND, Citizen.Act.PARK]
## People hurry home through the rain. Of so many children one stays out: there are puddles.
const RAIN_PACE := 1.35
const PUDDLES := 3
## Families that get their homes at the same time set out within so many ticks.
const MOVE_SPREAD := 20

## Campfire cell (-1 = no camp) and the tent spot of each family living there.
var campfire := -1
var tents: Dictionary[int, int] = {}
## Fishing grounds of each fisher's hut, worked out when first needed and again after something was built.
var _grounds: Dictionary[int, FishingGrounds] = {}
## People whose way to work has not been looked at yet, since the ways were forgotten the last time.
var _ahead: Array[int] = []
var _ahead_for := -1

var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func step() -> void:
	if _sim.calendar.minute_of_day(_sim.tick) == 0:
		_sim.paths.on_midnight()
	_think_ahead()
	var citizens := _sim.population.citizens
	for id: int in citizens:
		var c: Citizen = citizens[id]
		if c.until_tick > _sim.tick:
			continue
		if c.walk:
			_arrive(c)
		else:
			_decide(c)


## Finds the ways between homes and work before they are needed, one in a tick: in the morning everybody leaves at
## once, and all the searches together would stop the game for a moment. Changes nothing but the time of searching.
func _think_ahead() -> void:
	var citizens := _sim.population.citizens
	if _ahead_for != _sim.paths.forgotten:
		_ahead_for = _sim.paths.forgotten
		_ahead = citizens.keys()
	for i: int in 20:
		if _ahead.is_empty():
			return
		var c: Citizen = citizens.get(_ahead.pop_back())
		var work: Building = _sim.buildings.buildings.get(c.workplace_id) if c else null
		var home := _sim.population.home_of(c) if work else null
		if home == null:
			continue
		var from := door_cell(home)
		var to := door_cell(work)
		if not _sim.paths.knows(from, to):
			_sim.paths.route(from, to)
			return


## It begins to rain: whoever only passes the time outside goes home, a few at a time.
func on_rain() -> void:
	for id: int in _sim.population.citizens:
		var c: Citizen = _sim.population.citizens[id]
		if _in_the_sun(c) and not splashes(c):
			halt(c)
			c.until_tick = c.until_tick if c.walk else mini(c.until_tick, _sim.tick + 1 + _pick(c, 66, 9))


## Does something now that can wait for better weather. (A launch does not wait.)
func _in_the_sun(c: Citizen) -> bool:
	return c.act in IN_THE_SUN and not (c.act == Citizen.Act.WATCH and c.building_id)


## The person's job or home changed: decide again now (someone on the way finishes the walk first).
func replan(c: Citizen) -> void:
	if c.walk == null and c.act != Citizen.Act.ABOARD and _sim.fleet.fishing.ship_of(c) == null and _sim.hunting.hunt_of(c) == null and _sim.explorers.party_of(c) == null:
		c.until_tick = 0


func on_household_moved(h: Household) -> void:
	if h.dwelling_id:
		tents.erase(h.id)
	for id: int in h.members():
		var c: Citizen = _sim.population.citizens[id]
		replan(c)
		if c.until_tick == 0:
			c.until_tick = _sim.tick + h.id % MOVE_SPREAD  # not the whole camp in the same minute


## Something was built: whoever has a way through it finds another one, tents move away.
func on_building_placed(b: Building) -> void:
	_grounds.clear()
	for id: int in _sim.population.citizens:
		var c: Citizen = _sim.population.citizens[id]
		if not b.cells.is_empty() and c.walk:
			continue  # one can walk through a field
		if c.walk:
			var at := floori(c.walk.progress(_sim.tick))
			for i: int in range(at, c.walk.cells.size()):
				if _inside(c.walk.cells[i], b):
					c.cell = _free_cell(c.walk.cells[at])
					c.walk = null
					c.until_tick = 0
					break
		elif _inside(c.cell, b):
			c.cell = _free_cell(c.cell)
			c.until_tick = 0
	if campfire >= 0 and _inside(campfire, b):
		campfire = -1
		tents.clear()
	for family: int in tents.keys():
		var p := _pos(tents[family])
		for dz: int in range(-1, 2):
			for dx: int in range(-1, 2):
				if _sim.buildings.at(p + Vector2i(dx, dz)) == b.id:
					tents.erase(family)


## A road was built: tents move out of its way.
func on_roads_changed(cells: Dictionary[int, int]) -> void:
	_grounds.clear()
	for family: int in tents.keys():
		for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var p := _pos(tents[family]) + d
			if _sim.region.in_bounds(p.x, p.y) and cells.get(_sim.region.index(p.x, p.y), RoadSystem.Kind.NONE) != RoadSystem.Kind.NONE:
				tents.erase(family)
				break


## Our own ships lie somewhere else now.
func on_fleet_changed() -> void:
	_grounds.clear()


## The deck of a hut is finished: from now on its boats lie there.
func on_landing_changed() -> void:
	_grounds.clear()


func on_building_removed(b: Building) -> void:
	_grounds.clear()
	for id: int in _sim.population.citizens:
		var c: Citizen = _sim.population.citizens[id]
		if c.walk == null and c.building_id == b.id:
			replan(c)


## The cell in front of a building's door.
func door_cell(b: Building) -> int:
	var d := b.door()
	return _free_cell(_sim.region.index(clampi(d.x, 0, _sim.region.size - 1), clampi(d.y, 0, _sim.region.size - 1)))


## Where the person goes home: the house door or the family's tent.
func home_cell(c: Citizen) -> int:
	if _sim.garrison.veteran.is_one(c):
		return _sim.garrison.veteran.home_cell()
	var home := _sim.population.home_of(c)
	return door_cell(home) if home else _tent(c.household_id)


# --- decisions ------------------------------------------------------------------------------------------

func _decide(c: Citizen) -> void:
	c.splits = 0
	if _sim.fleet.fishing.ship_of(c):
		c.until_tick = SeaFishing.FAR  # until they go ashore
		return
	if _sim.hunting.hunt_of(c):
		c.until_tick = SeaFishing.FAR  # Hunting says what is next
		return
	if _sim.explorers.party_of(c):
		c.until_tick = SeaFishing.FAR  # and Explorers
		return
	if _sim.horse_shoes.holds(c):
		return
	if c.cell < 0:
		c.cell = home_cell(c)
	if _sim.forestry.jobs.has(c.id) and _sim.forestry.go_on(c):
		return
	if _sim.moats.jobs.has(c.id) and _sim.moats.go_on(c):
		return
	if _sim.engines.jobs.has(c.id) and _sim.engines.go_on(c):
		return
	if _sim.garrison.posts.has(c.id) and _sim.garrison.go_on(c):
		return
	if c.bundle:
		if c.cell != home_cell(c):
			_home(c, 20)
			return
		c.bundle = false
	if c.wood:
		var hut: Building = _sim.buildings.buildings.get(c.building_id)
		if hut and c.cell != door_cell(hut):
			_go(c, Citizen.Act.BRING, door_cell(hut), 1, hut.id)
			return
		_put_wood(c, hut)
	if c.errand in HarvestFeast.BROUGHT and _sim.feast.brings(c):
		return
	if c.errand == FishMarket.FISH:
		if _sim.market.go_on(c):
			return
	elif c.errand != &"" and _sim.comforts.go_on(c):
		return
	if c.basket_good == Amber.GOOD and _sim.amber.go_on(c):
		return
	if _sim.horse_shoes.visits.has(c.id) and _sim.horse_shoes.next(c):
		return
	if _sim.horse_teams.fetching.has(c.id) and _sim.horse_teams.next(c):
		return
	if _sim.logistics.hauls.has(c.id) and _carry(c):
		return
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var work: Building = _sim.buildings.buildings.get(c.workplace_id)
	if _sim.logistics.carts.has(c.id) and (work == null or not (_sim.building_defs[work.def_id] as BuildingDef).carts):
		_sim.logistics.carts.erase(c.id)  # no driver any more
	if c.fish_since >= 0 or c.fish or c.fish_effort:
		if work == null or (_sim.building_defs[work.def_id] as BuildingDef).harvest not in [&"fish", SeaFishing.HARVEST]:
			c.fish_since = -1
			c.fish = 0
			c.fish_effort = 0
	if (c.basket or c.plant >= 0) and (work == null or not (Poultry.keeps(_sim.building_defs[work.def_id]) if c.basket_good == Poultry.CRATE
			else _sim.herder(_sim.building_defs[work.def_id]) != null if c.basket_good in [Shepherding.LEADS, Shepherding.DUNG]
			else PigKeeping.pigs(_sim.building_defs[work.def_id]) if c.basket_good in [PigKeeping.SCRAPS, Truffles.LEASH]
			else ForageSystem.gathers(_sim.building_defs[work.def_id]))):
		_sim.forage.drop(c)
	if _sim.feast.calls(c):
		if _sim.feast.brings(c):
			return
		_go(c, Citizen.Act.FEAST, _sim.feast.cell_of(c), _sim.feast.left(), 0)
	elif work and _sim.watch.at_night(c):
		_worker(c, work, minute)
	elif _sim.garrison.at_night(c):
		_soldier(c, minute)
	elif _sim.chores.calls(c) and _sim.chores.light_next(c):
		return
	elif _sim.tavern.calls(c):
		_go(c, Citizen.Act.TAVERN, door_cell(_sim.tavern.house_of(c)), _sim.tavern.left(c), _sim.tavern.house_of(c).id)
	elif _sim.bath.calls(c):
		_go(c, Citizen.Act.BATH, door_cell(_sim.bath.house_of(c)), _sim.bath.left(c), _sim.bath.house_of(c).id)
	elif _sim.shoes.fetch(c, minute) or _sim.coats.fetch(c, minute) or _sim.coats.warm_up(c, minute) or _sim.comforts.fetch(c, minute) or _sim.market.fetch(c, minute):
		return
	elif _sim.garrison.volunteers.has(c.id) and _sim.garrison.go_on(c):
		return
	elif _sim.garrison.has(c):
		_soldier(c, minute)
	elif work:
		_worker(c, work, minute)
	elif _sim.engines.set_out(c) or _sim.moats.set_out(c) or _sim.forestry.set_out(c) or c.stage != Citizen.Stage.CHILD and _new_haul(c):
		return
	elif minute >= LEISURE_START + _pick(c, 1, 60, true) and minute < LEISURE_END:
		_leisure(c, minute)
	else:
		_home(c, _until_minute(minute, LEISURE_START + _pick(c, 1, 60, true)))


## Goes on with the trip. False when it is over.
func _carry(c: Citizen) -> bool:
	var cell := _sim.logistics.next_cell(c)
	if cell < 0:
		return false
	_go(c, Citizen.Act.HAUL, cell, 1, 0)
	return true


## Takes on a trip if there is something to carry (only: for this building).
func _new_haul(c: Citizen, only := 0, cart := false, food_only := false, out_only := false) -> bool:
	return _sim.logistics.working_hours() and _sim.logistics.take_job(c, only, cart, food_only, out_only) and _carry(c)


func _worker(c: Citizen, work: Building, minute: int) -> void:
	var b := _sim.balance
	var door := door_cell(work)
	var def: BuildingDef = _sim.building_defs[work.def_id]
	if _sim.logistics.carts.has(c.id):
		# the next job from here, or the cart goes back to its shed first
		if _new_haul(c, 0, true):
			return
		if c.cell != door:
			_go(c, Citizen.Act.WORK, door, 1, work.id)
			return
		_sim.logistics.carts.erase(c.id)
	if def.watch:
		_guard(c, work, minute)
		return
	# how long before work this person must leave home
	var fishes := def.harvest == &"fish"
	var at_sea := SeaFishing.fishes(def)
	if fishes and c.act == Citizen.Act.BOAT and _sim.paths.is_water(c.cell):
		_fish_on(c, work, b.work_end_minute - minute)
		return
	if fishes or at_sea:
		if fishes:
			_pull_in(c, def)
		if c.fish and c.cell == door:
			_land(c, work)
		elif c.fish:
			# also after hours: nobody takes the catch home
			_go(c, Citizen.Act.CATCH, door, 1, work.id)
			return
	var gathers := ForageSystem.gathers(def)
	if gathers and (c.plant >= 0 or c.basket) and _sim.forage.next(c, work, b.work_end_minute - minute):
		return
	var keeps := Poultry.keeps(def) or _sim.herder(def) != null
	if keeps and c.basket and _keep(c, work, def, 0):
		return
	var way := _sim.paths.route(home_cell(c), door)
	var lead := _pick(c, 2, 8, true)
	if not way.is_empty():
		lead += _sim.paths.walk_ticks(way, pace(c))
	var leave := maxi((TavernLife.OPEN if def.tavern else BathLife.OPEN if def.bath else b.work_start_minute) - lead, 0)
	var end := (TavernLife.CLOSE if def.tavern else BathLife.CLOSE if def.bath else b.work_end_minute) + _pick(c, 3, 12, true)
	if minute < leave or minute >= end:
		_home(c, _until_minute(minute, leave))
		return
	var left := end - minute
	if def.food_only and c.act == Citizen.Act.HAUL and _pick(c, 9, 2) == 0:
		_go(c, Citizen.Act.WORK, door, mini(KEEP_TICKS + _pick(c, 10, 30), left), work.id)
		return
	if def.carts and (_sim.horse_teams.set_out(c, work) or _sim.horse_shoes.set_out(c, work)):
		return
	if def.store or def.carts:
		if (def.carts and c.cell != door) or not _new_haul(c, 0, def.carts, def.food_only):
			if def.store and not def.food_only and not def.carts and minute >= b.work_start_minute and (_sim.engines.set_out(c) or _sim.moats.set_out(c) or _sim.forestry.set_out(c)):
				return
			_go(c, Citizen.Act.WORK, door, mini(IDLE_TICKS, left), work.id)
		return
	if at_sea and minute >= b.work_start_minute and _sailor(c, work):
		return
	if at_sea and minute >= b.work_start_minute and _sim.chores.mends(c, work, left):
		return
	var harvest := _sim.farming.busy(work, def)
	if not harvest and _sim.logistics.needs_help(work) and _new_haul(c, work.id):
		return
	if not harvest and _sim.logistics.own_load(work) and _new_haul(c, work.id, false, false, true):
		return
	if not harvest:
		var left_there := _sim.logistics.forsaken(c.cell)
		if left_there and _new_haul(c, left_there, false, false, true):
			return
	if def.slip and work.order == null:
		# nothing on the stocks: they carry goods for the others
		if not _new_haul(c):
			_go(c, Citizen.Act.WORK, door, mini(IDLE_TICKS, left), work.id)
		return
	if fishes and minute >= b.work_start_minute:
		_fisher(c, work, left)
		return
	if gathers and minute >= b.work_start_minute:
		# nothing ripe (winter): they carry goods for the others
		if not _sim.forage.next(c, work, b.work_end_minute - minute) and not _new_haul(c):
			_go(c, Citizen.Act.WORK, door, mini(IDLE_TICKS, left), work.id)
		return
	if keeps and minute >= b.work_start_minute:
		# the animals look after themselves for much of the day: meanwhile goods are carried
		if not _keep(c, work, def, b.work_end_minute - minute) and (minute >= Poultry.LAST_HAUL or not _new_haul(c)):
			_go(c, Citizen.Act.WORK, door, mini(IDLE_TICKS, left), work.id)
		return
	if def.office and minute >= b.work_start_minute and _sim.office.next(c, work, left):
		return
	if Hunting.hunts_here(def) and minute >= b.work_start_minute:
		if not _sim.hunting.set_out(c, work, b.work_end_minute - minute):
			_go(c, Citizen.Act.WORK, door, mini(IDLE_TICKS, left), work.id)
		return
	if work.target >= 0 and minute >= b.work_start_minute:
		var cell := beside(work.target, c.id)
		if cell >= 0:
			_go(c, Citizen.Act.CHOP, cell, mini(OUTSIDE_WORK_TICKS, left), work.id)
			return
	if c.act == Citizen.Act.WORK and c.cell == door and minute > b.work_start_minute and not harvest and not def.crane and not def.tavern and not def.bath and not def.market and not def.office and not def.battery and not _sim.weather.raining():
		var spot := _company(c)
		if spot < 0:
			spot = _spot(c, door, 3)
		if spot >= 0:
			_go(c, Citizen.Act.BREAK, spot, mini(10 + _pick(c, 4, 15), left), work.id)
			return
	_go(c, Citizen.Act.WORK, door, mini(60 + _pick(c, 5, 90), left), work.id)


## Guards work in shifts, also at night; what is left of the day is theirs.
func _guard(c: Citizen, work: Building, minute: int) -> void:
	var door := door_cell(work)
	var duty := _sim.watch.duty(c, work, minute)
	var leave := duty.x - _pick(c, 2, 8, true) - _sim.paths.walk_ticks(_sim.paths.route(home_cell(c), door), pace(c))
	if minute >= leave and minute < duty.y:
		if not _sim.watch.next(c, work, duty.y - minute):
			_go(c, Citizen.Act.WORK, door, mini(8 + _pick(c, 5, 8), duty.y - minute), work.id)
		return
	var up := NightWatch.UP if _sim.watch.sleeps_in(c) else 8 * 60
	if minute >= up and minute < mini(LEISURE_END, leave - 90):
		_leisure(c, minute)
	elif minute < up and leave > up:
		_home(c, up - minute)
	else:
		_home(c, _until_minute(minute, leave if leave > minute else 5 * 60))


## Soldiers of the castle: also in shifts, one in three at night; they sleep at home or in the barracks.
func _soldier(c: Citizen, minute: int) -> void:
	if _sim.garrison.veteran.is_one(c):
		if not _sim.garrison.veteran.next(c, minute):
			var near := _spot(c, home_cell(c), 5)
			_go(c, Citizen.Act.STROLL, near if near >= 0 else c.cell, 12 + _pick(c, 5, 10), 0)
		return
	var duty := _sim.garrison.duty(c, minute)
	var leave := duty.x - _pick(c, 2, 20, true) - 5
	if minute >= leave and minute < duty.y:
		if _sim.gear.fetch(c, minute) or _sim.engines.set_out(c) or _sim.garrison.next(c, duty.y - minute):
			return
		var keeps := _sim.garrison.keeps()
		var spot := _spot(c, door_cell(keeps[0]) if not keeps.is_empty() else home_cell(c), 5)
		_go(c, Citizen.Act.STROLL, spot if spot >= 0 else c.cell, 12 + _pick(c, 5, 10), 0)
		return
	if _sim.garrison.by_the_fire(c, minute):
		return
	var up := NightWatch.UP if _sim.garrison.sleeps_in(c) else 7 * 60
	if minute >= up and minute < mini(LEISURE_END, leave - 30):
		_leisure(c, minute)
		return
	var left := up - minute if minute < up and leave > up else _until_minute(minute, leave if leave > minute else 5 * 60)
	if (minute < up or minute >= LEISURE_END) and _sim.garrison.to_bunk(c, left):
		return
	_home(c, left)


## The next thing to do for the hens, the sheep or the pigs.
func _keep(c: Citizen, work: Building, def: BuildingDef, left: int) -> bool:
	return _sim.poultry.next(c, work, left) if Poultry.keeps(def) else _sim.herder(def).next(c, work, left)


## The tree is cut up: takes its logs to the hut (ProductionSystem).
func bring_wood(c: Citizen, hut: Building) -> void:
	_go(c, Citizen.Act.BRING, door_cell(hut), 1, hut.id)


## The logs are at the hut: only now there is more wood.
func _put_wood(c: Citizen, hut: Building) -> void:
	if hut:
		hut.output[&"wood"] = hut.output.get(&"wood", 0) + c.wood
	c.wood = 0


## For other systems: somebody goes to a cell and does something there for so many ticks.
func stay(c: Citizen, act: Citizen.Act, cell: int, ticks: int, building_id: int) -> void:
	_go(c, act, cell, ticks, building_id)


# --- hunters (Hunting) --------------------------------------------------------------------------------------

## Where somebody is now, also on the way.
func cell_now(c: Citizen) -> int:
	return c.walk.cells[clampi(roundi(c.walk.progress(_sim.tick)), 0, c.walk.cells.size() - 1)] if c.walk else c.cell


## Sends somebody to a place, where they wait for what is next.
func send(c: Citizen, act: Citizen.Act, cell: int, building_id: int, pace: float) -> void:
	c.cell = cell_now(c)
	c.walk = null
	c.act = act
	c.building_id = building_id
	c.until_tick = SeaFishing.FAR
	if c.cell == cell:
		return
	var way := _sim.paths.route(c.cell, cell)
	if way.is_empty():
		c.cell = cell
	else:
		c.walk = _sim.paths.walk(way, _sim.tick, pace)
		c.until_tick = c.walk.arrive_tick


## Ends the way at the next cell.
func halt(c: Citizen) -> void:
	if c.walk:
		c.walk.cut(ceili(c.walk.progress(_sim.tick)))
		c.until_tick = maxi(c.walk.arrive_tick, _sim.tick + 1)


## Decides on their own again.
func let_go(c: Citizen) -> void:
	c.until_tick = c.walk.arrive_tick if c.walk else 0


## At the workplace for a while after coming back.
func rest_at_work(c: Citizen, building_id: int, ticks: int) -> void:
	if c.walk:
		return
	c.act = Citizen.Act.WORK
	c.building_id = building_id
	var left := _sim.balance.work_end_minute - _sim.calendar.minute_of_day(_sim.tick)
	c.until_tick = _sim.tick + clampi(ticks, 1, maxi(left, 1))


# --- fishers ------------------------------------------------------------------------------------------------

func grounds(b: Building) -> FishingGrounds:
	if not _grounds.has(b.id):
		_grounds[b.id] = FishingGrounds.find(_sim, b, (_sim.building_defs[b.def_id] as BuildingDef).work_radius)
	return _grounds[b.id]


## The person's number in the team: every second one takes a boat.
func rank_of(c: Citizen) -> int:
	var n := 0
	for id: int in _sim.population.citizens:
		if id < c.id and _sim.population.citizens[id].workplace_id == c.workplace_id:
			n += 1
	return n


## What the crew of a cutter does next: carries the catch ashore, or goes on board. False when there is nothing to do
## at the pier; then they mend their nets.
func _sailor(c: Citizen, work: Building) -> bool:
	var sea := _sim.fleet.fishing
	var boat := sea.boat_of(work.id)
	if boat == null or boat.phase != Boat.Phase.MOORED or (boat.hold == 0 and not sea.wants_out(boat, work)):
		return false
	var cells := sea.gangway(boat, work)
	if cells.is_empty():
		return false
	var cell := cells[rank_of(c) % cells.size()]
	if c.cell != cell:
		_go(c, Citizen.Act.CREW, cell, 1, work.id)
	elif boat.hold:
		sea.fill_basket(boat, c)
	else:
		sea.board(boat, c)
	return true


## The boat somebody of that number uses (-1 = fishes with a rod from the bank).
@warning_ignore("integer_division")
static func boat_of(rank: int, g: FishingGrounds) -> int:
	return rank / 2 if rank % 2 == 1 and rank / 2 < g.boats else -1


## What a fisher does next: out to the water, or with the catch to the hut.
func _fisher(c: Citizen, work: Building, left: int) -> void:
	var door := door_cell(work)
	if work.paused or ProductionSystem.fish_full(work, _sim.building_defs[work.def_id]):
		_go(c, Citizen.Act.WORK, door, mini(HUT_TICKS, left), work.id)
		return
	var g := grounds(work)
	var rank := rank_of(c)
	if left > BOAT_TICKS * 2 and boat_of(rank, g) >= 0 and _sim.calendar.minute_of_day(_sim.tick) + BOAT_TICKS * 2 < _sim.weather.back_by():
		var shore := _sim.region.index(g.landing.x, g.landing.y)
		if c.cell != shore:
			_go(c, Citizen.Act.BOAT, shore, 1, work.id)
			return
		if _set_sail(c, g, left):
			return
	if left > HUT_TICKS * 2:
		var cell := _rod_place(c, g, rank)
		if cell >= 0:
			_go(c, Citizen.Act.FISH, cell, mini(ROD_TICKS + _pick(c, 60, ROD_TICKS), left), work.id)
			if c.walk == null:
				c.fish_since = _sim.tick
			return
	_go(c, Citizen.Act.WORK, door, mini(HUT_TICKS + _pick(c, 61, HUT_TICKS), left), work.id)


## Ticks one fish takes somebody.
func fish_ticks(c: Citizen, def: BuildingDef) -> int:
	@warning_ignore("integer_division")
	return maxi(def.recipe_time / (BOAT_LUCK if c.act == Citizen.Act.BOAT else 1), 1)


## How much somebody has caught at this place by the time, e.g. 1.5 = one fish and half the wait for the next.
func fished(c: Citizen, def: BuildingDef, time: float) -> float:
	return maxf(time - c.fish_since + c.fish_effort, 0.0) / fish_ticks(c, def) if c.fish_since >= 0 else 0.0


## Ends fishing at one place: what was caught there is theirs to carry.
func _pull_in(c: Citizen, def: BuildingDef) -> void:
	if c.fish_since < 0:
		return
	var each := fish_ticks(c, def)
	var spent := _sim.tick - c.fish_since + c.fish_effort
	@warning_ignore("integer_division")
	c.fish += spent / each
	c.fish_effort = spent % each
	c.fish_since = -1


## The catch is in the hut: only now there is more fish.
func _land(c: Citizen, work: Building) -> void:
	work.output[&"fish"] = work.output.get(&"fish", 0) + _sim.gifts.add(work, c.fish)
	c.fish = 0


## A place at the water nobody stands at; another one every day.
func _rod_place(c: Citizen, g: FishingGrounds, rank: int) -> int:
	var n := g.places.size()
	for i: int in n:
		@warning_ignore("integer_division")
		var p := g.places[(rank + i + _sim.tick / GameCalendar.MINUTES_PER_DAY) % n]
		var cell := _sim.region.index(p.x, p.y)
		if _sim.region.has_tree(cell):
			continue
		var free := true
		for id: int in _sim.population.citizens:
			var other := _sim.population.citizens[id]
			if id != c.id and other.act == Citizen.Act.FISH and (other.walk.cells[-1] if other.walk else other.cell) == cell:
				free = false
				break
		if free:
			return cell
	return -1


## Rows out from the landing. False when there is nowhere to go now.
func _set_sail(c: Citizen, g: FishingGrounds, left: int) -> bool:
	var to := g.waters[_pick(c, 62, g.waters.size())]
	return _row(c, g.way(_sim, c.cell, to), left - BOAT_TICKS)


func _row(c: Citizen, way: PackedInt32Array, within: int) -> bool:
	if way.size() < 2:
		return false
	var walk := _sim.paths.walk(way, _sim.tick, ROW_PACE)
	if (walk.arrive_tick - _sim.tick) * 2 > within:
		return false
	c.act = Citizen.Act.BOAT
	c.walk = walk
	c.until_tick = walk.arrive_tick
	return true


## A boat has been at one place for long enough (or its owner's day is over): back to the landing.
func _fish_on(c: Citizen, work: Building, left: int) -> void:
	c.building_id = work.id
	_pull_in(c, _sim.building_defs[work.def_id])
	var g := grounds(work)
	if g.boats and _row(c, g.way(_sim, c.cell, _sim.region.index(g.landing.x, g.landing.y)), 1 << 30):
		return
	# something was built in the way: ashore wherever that is
	_go(c, Citizen.Act.CATCH, door_cell(work), maxi(mini(HUT_TICKS, left), 1), work.id)


## Somebody arrived with a boat or at it.
func _boat_arrives(c: Citizen, from: int) -> void:
	var work: Building = _sim.buildings.buildings.get(c.workplace_id)
	if work == null or work.id != c.building_id:
		_decide(c)
	elif _sim.paths.is_water(c.cell):
		var left := _sim.balance.work_end_minute - _sim.calendar.minute_of_day(_sim.tick)
		c.until_tick = _sim.tick + clampi(BOAT_TICKS + _pick(c, 63, BOAT_TICKS), 1, maxi(left, 1))
		c.fish_since = _sim.tick
	elif c.fish and _sim.paths.is_water(from):
		c.act = Citizen.Act.UNLOAD
		c.until_tick = _sim.tick + UNLOAD_START + UNLOAD_TICKS * c.fish
	elif _sim.paths.is_water(from):
		_go(c, Citizen.Act.CATCH, door_cell(work), 1, work.id)
	else:
		_decide(c)


func _leisure(c: Citizen, minute: int) -> void:
	var child := c.stage == Citizen.Stage.CHILD
	var left := LEISURE_END - minute
	if not child:
		left = mini(left, IDLE_TICKS)  # soon ready to carry something
	if not (child and c.age_days(_sim.tick) < 1.0) and _launch_spot(c, left):
		return
	if _sim.garrison.drops_in(c, minute):
		return
	if (not child or c.age_days(_sim.tick) > 3.0) and _pick(c, 98, 2) == 0 and _sim.garrison.by_the_fire(c, minute):
		return
	var parade := _sim.garrison.relief.show_for(c)
	if parade.x >= 0 and not _sim.weather.raining():
		_go(c, Citizen.Act.WATCH, parade.x, GuardRelief.PARADE.y - minute, parade.y)
		return
	var copies := _sim.garrison.drill.show_for(c)
	if copies.x >= 0 and not _sim.weather.raining():
		_go(c, Citizen.Act.WATCH, copies.x, GuardDrill.DRILL.y - minute, copies.y)
		return
	var show := _sim.watch.show_for(c) if child else Vector2i(-1, 0)
	if show.x >= 0 and not _sim.weather.raining():
		_go(c, Citizen.Act.WATCH, show.x, maxi(NightWatch.SHOW_UNTIL - minute, 1), show.y)
		return
	if _sim.weather.raining():
		var spot := _spot(c, home_cell(c), PUDDLE_RADIUS) if splashes(c) else -1
		if spot >= 0:
			_go(c, Citizen.Act.STROLL, spot, mini(12 + _pick(c, 8, 20), left), 0)
		else:
			_home(c, mini(left, _sim.weather.left() + _pick(c, 67, 25) if child else left))
		return
	if not (child and c.age_days(_sim.tick) < 1.0) and _sim.amber.set_out(c):
		return
	# babies stay at home
	if (child and c.age_days(_sim.tick) < 1.0) or _pick(c, 6, 4) == 0:
		_home(c, mini(30 + _pick(c, 7, 60), left))
		return
	if not child and _pick(c, 9, 4) == 0 and _bench(c, left):
		return
	if not child and _pick(c, 64, 3) == 0 and _tend(c, left):
		return
	if _pick(c, 97, ParkLife.TURNS) == 0:
		var shade := _sim.park.place_for(c, home_cell(c))
		if shade >= 0:
			_go(c, Citizen.Act.PARK, shade, mini(REST_TICKS + _pick(c, 8, REST_TICKS), LEISURE_END - minute), 0)
			return
	var view := _harbour_spot(c, child)
	if view >= 0:
		_go(c, Citizen.Act.WATCH, view, mini(12 + _pick(c, 8, 30), left), 0)
		return
	var spot := _company(c)
	if spot < 0:
		spot = _spot(c, home_cell(c), PLAY_RADIUS if child else STROLL_RADIUS)
	if spot < 0:
		_home(c, mini(60, left))
	else:
		_go(c, Citizen.Act.STROLL, spot, mini(10 + _pick(c, 8, 30), left), 0)


## Whether this child plays in the puddles instead of going home (by turns, another one in every shower).
func splashes(c: Citizen) -> bool:
	return c.stage == Citizen.Stage.CHILD and not _sim.weather.stormy() and c.age_days(_sim.tick) >= 1.0 and (c.id + _sim.calendar.day(_sim.tick)) % PUDDLES == 0


## Sits down before the own house for a while, if there is a bench with room on it (HomeLife).
func _bench(c: Citizen, left: int) -> bool:
	var h: Household = _sim.population.households.get(c.household_id)
	var home := _sim.population.home_of(c)
	if home == null or not HomeLife.has_bench(_sim, h):
		return false
	var others := HomeLife.resting(_sim, h)
	others.erase(c.id)
	if others.size() >= HomeLife.SEATS:
		return false
	_go(c, Citizen.Act.REST, home_cell(c), mini(REST_TICKS + _pick(c, 8, REST_TICKS), left), home.id)
	return true


## Looks after the plants in the own garden for a while.
func _tend(c: Citizen, left: int) -> bool:
	var home := _sim.population.home_of(c)
	var cell := _sim.gardens.to_tend(_sim.population.households.get(c.household_id))
	if cell < 0 or home == null:
		return false
	_go(c, Citizen.Act.TEND, cell, mini(TEND_TICKS + _pick(c, 65, TEND_TICKS), left), home.id)
	return true


## How fast somebody walks: good shoes and a merry evening help, the cold without a coat does not.
func pace(c: Citizen) -> float:
	return _sim.shoes.pace(c) * _sim.coats.pace(c) * _sim.tavern.pace(c)


## The campfire burns for those in tents, while the camp is the store, and all winter long.
func fire_burns() -> bool:
	return campfire >= 0 and (not tents.is_empty() or _sim.logistics.camp_is_store() or _sim.coats.winter())


func _home(c: Citizen, ticks: int) -> void:
	var home := _sim.population.home_of(c)
	_go(c, Citizen.Act.HOME, home_cell(c), ticks, home.id if home else 0)


## Starts the activity in the cell, walking there first when needed. Ticks: how long it lasts there.
func _go(c: Citizen, act: Citizen.Act, cell: int, ticks: int, building_id: int) -> void:
	c.splits = 0
	c.act = act
	c.building_id = building_id
	if c.cell != cell:
		var cart := _sim.logistics.carts.has(c.id)
		var way := _sim.paths.cart_way(c.cell, cell) if cart else PackedInt32Array()
		if way.is_empty():
			way = _on_foot(c.cell, cell)
		if not way.is_empty():
			c.walk = _sim.paths.walk(way, _sim.tick, _sim.battery.burden(c, cart) * _sim.balance.cart_pace * _sim.horse_shoes.pace(c) if cart else _sim.battery.burden(c, false) * pace(c) * (RAIN_PACE if act == Citizen.Act.HOME and _sim.weather.raining() else 1.0))
			c.until_tick = c.walk.arrive_tick
			return
		c.cell = cell  # no way there (walled in): just be there
	c.until_tick = _sim.tick + maxi(ticks, 1)


## The way on foot; over the yard and the deck of a hut when it begins or ends at its boats, through the gate of a garden.
func _on_foot(from: int, to: int) -> PackedInt32Array:
	var off := _over_deck(from)
	var on := _over_deck(to)
	if off.is_empty() and on.is_empty():
		return _sim.paths.route(from, to)
	off.reverse()
	var out := off if not off.is_empty() else PackedInt32Array([from])
	var goal := on[0] if not on.is_empty() else to
	if out[-1] != goal:
		var between := _sim.paths.route(out[-1], goal)
		if between.is_empty():
			return between
		out.append_array(between.slice(1))
	out.append_array(on.slice(1))
	return out


## From the gate into a garden, or from the door to the boats when the cell is where one gets into them; otherwise empty.
func _over_deck(cell: int) -> PackedInt32Array:
	if _sim.gardens.cells.has(cell):
		return _sim.gardens.way_in(cell)
	var b: Building = _sim.buildings.buildings.get(_sim.buildings.decks.get(cell, 0))
	if b == null or not b.done:
		return PackedInt32Array()
	var g := grounds(b)
	return g.walkway.duplicate() if g.stage and g.walkway[-1] == cell else PackedInt32Array()


func _arrive(c: Citizen) -> void:
	_sim.paths.tread(c.walk.cells)
	var from := c.walk.cells[0]
	c.cell = c.walk.cells[-1]
	c.walk = null
	# back to the same choice: the activity now starts in place (or something changed on the way)
	if _sim.weather.raining() and _in_the_sun(c) and not splashes(c):
		_decide(c)
	elif c.act == Citizen.Act.STROLL or c.act == Citizen.Act.BREAK or c.act == Citizen.Act.WATCH:
		c.until_tick = _sim.tick + 10 + _pick(c, 8, 25)
	elif c.act == Citizen.Act.REST or c.act == Citizen.Act.PARK:
		c.until_tick = _sim.tick + REST_TICKS + _pick(c, 8, REST_TICKS)
	elif c.act == Citizen.Act.TEND:
		c.until_tick = _sim.tick + TEND_TICKS + _pick(c, 65, TEND_TICKS)
	elif c.act == Citizen.Act.FISH:
		c.until_tick = _sim.tick + ROD_TICKS + _pick(c, 60, ROD_TICKS)
		c.until_tick = mini(c.until_tick, _sim.tick + maxi(_sim.balance.work_end_minute - _sim.calendar.minute_of_day(_sim.tick), 1))
		c.fish_since = _sim.tick
	elif c.act == Citizen.Act.BOAT:
		_boat_arrives(c, from)
	elif c.act == Citizen.Act.CATCH:
		# guts the fish and hangs it up, or mends the nets for a while
		var hut: Building = _sim.buildings.buildings.get(c.workplace_id)
		if hut and hut.id == c.building_id:
			if (_sim.building_defs[hut.def_id] as BuildingDef).harvest == &"fish":
				c.splits = c.fish
			_land(c, hut)
		c.act = Citizen.Act.WORK
		c.until_tick = _sim.tick + HUT_TICKS + _pick(c, 61, HUT_TICKS)
	elif c.act == Citizen.Act.SHOES:
		if not _sim.shoes.put_on(c):
			_decide(c)
	elif c.act == Citizen.Act.COAT:
		if not _sim.coats.put_on(c):
			_decide(c)
	elif c.act == Citizen.Act.GEAR:
		if not _sim.gear.put_on(c):
			_decide(c)
	elif c.act == Citizen.Act.WARM:
		_sim.coats.at_fire(c)
	elif c.act == Citizen.Act.LAMPS:
		c.until_tick = _sim.tick + HarbourChores.LIGHTING
	elif c.act == Citizen.Act.MEND:
		c.until_tick = _sim.tick + HarbourChores.FISHERS_STAY + _pick(c, 66, HarbourChores.FISHERS_STAY)
	elif c.act == Citizen.Act.PATROL:
		c.until_tick = _sim.tick + NightWatch.STAY
	elif c.act == Citizen.Act.WELCOME:
		c.until_tick = _sim.tick + HarbourOffice.WELCOME
	elif c.act == Citizen.Act.SHOP:
		if not _sim.market.go_on(c):
			_decide(c)
	elif c.act == Citizen.Act.ERRAND:
		if c.errand in HarvestFeast.BROUGHT or c.errand == &"" and _sim.feast.rollers.has(c.id):
			if not _sim.feast.brings(c):
				_decide(c)
		elif not _sim.comforts.go_on(c):
			_decide(c)
	elif c.act == Citizen.Act.PICK:
		_sim.forage.arrive(c)
	elif c.act == Citizen.Act.BRING:
		var hut: Building = _sim.buildings.buildings.get(c.building_id)
		var brought := c.wood
		_put_wood(c, hut)
		if hut and hut.id == c.workplace_id and _sim.calendar.minute_of_day(_sim.tick) < _sim.balance.work_end_minute:
			c.act = Citizen.Act.WORK
			c.splits = brought
			c.until_tick = _sim.tick + SPLIT_TICKS + _pick(c, 64, SPLIT_TICKS)
		else:
			_decide(c)
	elif c.act == Citizen.Act.WORK:
		c.until_tick = _sim.tick + 30 + _pick(c, 5, 90)
		var left := _sim.balance.work_end_minute - _sim.calendar.minute_of_day(_sim.tick)
		if left > 0:
			c.until_tick = mini(c.until_tick, _sim.tick + left)
		var place: Building = _sim.buildings.buildings.get(c.building_id)
		if place == null or c.workplace_id != place.id or place.target >= 0 \
				or (_sim.building_defs[place.def_id] as BuildingDef).store \
				or place.flock or place.herd or (_sim.building_defs[place.def_id] as BuildingDef).watch \
				or (_sim.building_defs[place.def_id] as BuildingDef).carts:
			_decide(c)
	else:
		_decide(c)


# --- places -----------------------------------------------------------------------------------------------

## A free cell near the given one that can be reached on foot without crossing water (-1 = none found).
func _spot(c: Citizen, around: int, radius: int) -> int:
	var centre := _pos(around)
	for i: int in 4:
		var x := centre.x + _pick(c, 20 + i, radius * 2 + 1) - radius
		var z := centre.y + _pick(c, 30 + i, radius * 2 + 1) - radius
		if not _sim.paths.can_stand(x, z):
			continue
		var cell := _sim.region.index(x, z)
		if cell == c.cell or _sim.region.has_tree(cell):
			continue
		if campfire >= 0 and maxi(absi(x - _pos(campfire).x), absi(z - _pos(campfire).y)) <= 1:
			continue  # not in the fire
		if dry_way(c.cell, cell):
			return cell
	return -1


## A cell beside somebody who stands about near here alone (-1 = nobody, or no wish to talk): the two will chat.
## Children go to children, grown-ups to grown-ups. Only ever two, so that no crowd gathers.
func _company(c: Citizen) -> int:
	if _pick(c, 80, 100) >= COMPANY:
		return -1
	var here := _pos(c.cell)
	var child := c.stage == Citizen.Stage.CHILD
	var host: Citizen = null
	var near := COMPANY_REACH + 1
	for id: int in _sim.population.citizens:
		var o: Citizen = _sim.population.citizens[id]
		if o == c or o.walk or (o.act != Citizen.Act.STROLL and o.act != Citizen.Act.BREAK) or (o.stage == Citizen.Stage.CHILD) != child:
			continue
		var d := _pos(o.cell) - here
		var far := maxi(absi(d.x), absi(d.y))
		if far < near and o.until_tick > _sim.tick + far + 4 and _alone(o, c):
			near = far
			host = o
	if host == null:
		return -1
	var at := _pos(host.cell)
	for i: int in 4:
		var p := at + ([Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP][(i + c.id) % 4] as Vector2i)
		if not _sim.paths.can_stand(p.x, p.y):
			continue
		var cell := _sim.region.index(p.x, p.y)
		if not _sim.region.has_tree(cell) and (cell == c.cell or dry_way(c.cell, cell)):
			return cell
	return -1


## Nobody else stands beside this person or is on the way there.
func _alone(o: Citizen, but: Citizen) -> bool:
	var at := _pos(o.cell)
	for id: int in _sim.population.citizens:
		var other: Citizen = _sim.population.citizens[id]
		if other == o or other == but or not other.outside() or (other.act != Citizen.Act.STROLL and other.act != Citizen.Act.BREAK):
			continue
		var d := _pos(other.walk.cells[-1] if other.walk else other.cell) - at
		if maxi(absi(d.x), absi(d.y)) <= 1:
			return false
	return true


func dry_way(from: int, to: int) -> bool:
	var way := _sim.paths.route(from, to)
	for cell: int in way:
		if _sim.paths.is_water(cell):
			return false
	return not way.is_empty()


## Goes to look at a launch if there is one now and not too many people are there already.
func _launch_spot(c: Citizen, left: int) -> bool:
	var yard := _sim.fleet.festive()
	if yard == null or (Vector2(_pos(home_cell(c))) - ProductionSystem.centre(yard)).length() > LAUNCH_WALK:
		return false
	var cell := _sim.fleet.stand_for(c, yard)
	if cell < 0:
		return false
	# through water only when there is no other way to the yard at all (it is across a river without a bridge)
	if cell != c.cell and not dry_way(c.cell, cell) and dry_way(c.cell, door_cell(yard)):
		return false
	_go(c, Citizen.Act.WATCH, cell, mini(10 + _pick(c, 70, 8), left), yard.id)
	return true


## A place at the harbour if the person feels like going there (-1 = not now): a crowd gathers when a ship
## comes in, a few come to look at a moored one, and children sit at the water on other days too.
func _harbour_spot(c: Citizen, child: bool) -> int:
	var h := _sim.harbour
	if h.layout.views.is_empty():
		return -1
	if _sim.gunnery.prize.arriving() and _pick(c, 39, 100) < 85:
		var place := _sim.gunnery.prize.stand_for(c)
		if place >= 0 and (_pos(place) - _pos(home_cell(c))).length() < HARBOUR_WALK and (place == c.cell or dry_way(c.cell, place)):
			return place
	var sight := h.sight()
	var there := c.act == Citizen.Act.WATCH
	var chance: int = [[4, 25], [15, 40], [45, 80]][sight][1 if child else 0]
	if there:
		chance = [55, 60, 92][sight]
	if _pick(c, 40, 100) >= chance:
		return -1
	if there and _pick(c, 41, 3) > 0:
		return c.cell  # stays where it is
	var home := _pos(home_cell(c))
	if sight:
		var b := h.ship.berth
		var along := Vector2i(absi(b.out.y), absi(b.out.x))
		for i: int in 4:
			# beside the gangplank, not in the way of the sailors
			var k := 3 + _pick(c, 42 + i, CROWD - 2)
			var p := b.foot + along * (k if _pick(c, 46 + i, 2) else -k) - b.out * (1 + _pick(c, 50 + i, 4))
			if (p - home).length() < HARBOUR_WALK and _sim.paths.can_stand(p.x, p.y) and _sim.roads.has_deck(_sim.region.index(p.x, p.y)):
				var cell := _sim.region.index(p.x, p.y)
				if cell == c.cell or dry_way(c.cell, cell):
					return cell
		return -1
	var cells := h.layout.views.keys()
	for i: int in 3:
		var cell: int = cells[_pick(c, 54 + i, cells.size())]
		if (_pos(cell) - home).length() < HARBOUR_WALK and (cell == c.cell or dry_way(c.cell, cell)):
			return cell
	return -1


## A free cell next to a tree; people with different ids take different sides.
## A free cell next to a tree or a plant (-1 = none).
func beside(tree: int, id: int) -> int:
	var p := _pos(tree)
	for i: int in 4:
		var d := PathGrid.NEIGHBOURS[(id + i) % 4]
		if _sim.paths.can_stand(p.x + d.x, p.y + d.y):
			return _sim.region.index(p.x + d.x, p.y + d.y)
	return -1


## The camp's cell (the campfire); the camp is set up when it is first needed.
func camp() -> int:
	var size := _sim.region.size
	if campfire < 0:
		var centre := Vector2i(_sim.region.heart)
		if _sim.region.version >= 3:
			# on the same side of the river as the nearest big rock
			var shape := RegionShape.of(_sim.region)
			if not shape.rocks.is_empty():
				campfire = _camp_spot(centre, 1, false, shape)
		if campfire < 0:
			campfire = _camp_spot(centre, 1, false)
		if campfire < 0:
			campfire = _free_cell(_sim.region.index(size >> 1, size >> 1))
	return campfire


## The family's tent spot, chosen when first needed: free ground around the campfire.
func _tent(family: int) -> int:
	if tents.has(family):
		return tents[family]
	var spot := _camp_spot(_pos(camp()), CAMP_GAP, true)
	tents[family] = spot if spot >= 0 else campfire
	return tents[family]


## The nearest free flat 3 × 3 place around the centre, looking every `gap` cells. shape: only on the side of the river
## where its first rock is.
func _camp_spot(centre: Vector2i, gap: int, for_tent: bool, shape: RegionShape = null) -> int:
	var size := _sim.region.size
	var taken: Dictionary[int, bool] = {}
	for family: int in tents:
		taken[tents[family]] = true
	@warning_ignore("integer_division")
	for r: int in range(1 if for_tent else 0, size / 2 / gap):
		for dz: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var p := centre + Vector2i(dx, dz) * gap
				if shape and (p.x > shape.river_x(p.y)) != (shape.crag.x > shape.river_x(shape.crag.y)):
					continue
				if not for_tent and not _clearing(p):
					continue
				if not taken.has(_sim.region.index(p.x, p.y)) and _free_place(Rect2i(p - Vector2i.ONE, Vector2i(3, 3))):
					return _sim.region.index(p.x, p.y)
	return -1


## Open ground for a whole camp: dry, no buildings and hardly any trees around.
func _clearing(p: Vector2i) -> bool:
	var trees := 0
	for z: int in range(p.y - 6, p.y + 7):
		for x: int in range(p.x - 6, p.x + 7):
			if not _sim.paths.can_stand(x, z) or _sim.roads.has_deck(_sim.region.index(x, z)):
				return false
			if _sim.region.has_tree(_sim.region.index(x, z)):
				trees += 1
				if trees > 4:
					return false
	return true


func _free_place(rect: Rect2i) -> bool:
	for z: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if not _sim.paths.can_stand(x, z) or _sim.region.has_tree(_sim.region.index(x, z)) \
					or _sim.roads.has(_sim.region.index(x, z)):
				return false
	var heights := _sim.region.height_range(rect)
	return heights.y - heights.x <= 2


func _free_cell(cell: int) -> int:
	var p := _pos(cell)
	var free := _sim.paths.nearest_free(p.x, p.y)
	return free if free >= 0 else cell


func _inside(cell: int, b: Building) -> bool:
	return cell >= 0 and _sim.buildings.occupancy[cell] == b.id


@warning_ignore("integer_division")
func _pos(cell: int) -> Vector2i:
	return Vector2i(cell % _sim.region.size, cell / _sim.region.size)


## Ticks from this minute of the day to the next time it is `target`.
static func _until_minute(minute: int, target: int) -> int:
	return target - minute if target > minute else target - minute + GameCalendar.MINUTES_PER_DAY


## A number 0..count-1 for this person now (per_person: always the same one).
func _pick(c: Citizen, salt: int, count: int, per_person := false) -> int:
	return (hash(Vector3i(c.id, 0 if per_person else _sim.tick, salt)) & 0x7fffffff) % count


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var list: Array = []
	for family: int in tents:
		list.append_array([family, tents[family]])
	return {"fire": campfire, "tents": list}


func from_dict(d: Dictionary) -> void:
	campfire = int(d.get("fire", -1))
	tents.clear()
	var list: Array = d.get("tents", [])
	for i: int in range(0, list.size() - 1, 2):
		tents[int(list[i])] = int(list[i + 1])
