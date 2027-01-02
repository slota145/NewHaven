class_name BearVisits
extends RefCounted
## A bear with a sweet tooth. Now and then from spring to autumn, late in the afternoon, it comes out of the woods,
## sits down beside the hives, empties one pot of honey and ambles back. The beekeeper pretends not to see it. It never takes more than one, never
## when the settlement has little (porters may have emptied the shelf meanwhile: then it finds something in a hive itself), hurts nobody, and is more ashamed than fierce: if it walks into somebody it runs away.
## Choices come from hashes, not from the simulation's rng.

enum Act { AWAY, COMES, EATS, GOES }

## It sets out early enough to be at the hives while the light is golden.
const WAKES := 13 * 60 + 20
const ARRIVES := 15 * 60 + 40
## Honey the settlement has to have, on the shelf or in the stores, before it comes, and days between two visits.
const PLENTY := 4
const PAUSE := 4
## Chance of a visit on a day when it could come, in percent; the first time it comes for sure.
const CHANCE := 50
## Ticks it sits there.
const MEAL := 90
## How far away the woods are it comes from (m).
const FROM: Array[int] = [46, 38, 30, 22]
const PACE := 0.75
const RUN := 2.6
## Nobody may be nearer when it arrives (m).
const SHY := 2.2
## Where it sits, in cells of the apiary before turning: beside the hives; and the cell it looks at.
const SEATS: Array[Vector2i] = [Vector2i(10, 3), Vector2i(10, 4), Vector2i(8, -1), Vector2i(6, -1), Vector2i(10, 1)]
const HIVES: Array[Vector2i] = [Vector2i(9, 3), Vector2i(9, 4), Vector2i(8, 0), Vector2i(6, 0), Vector2i(9, 1)]

var act := Act.AWAY
var apiary := 0
var walk: Walk
var until := 0
## It has a pot of honey (and takes it home on its nose).
var has_pot := false
var runs := false
## Cells: where it sits, and what it looks at.
var seat := 0
var hive := 0
## Where in the woods it came from.
var home := 0
var visits := 0
var last_day := -100
## When it last took a pot (-1 = never).
var last_pot := -1
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func here() -> bool:
	return act != Act.AWAY


func step() -> void:
	var tick := _sim.tick
	match act:
		Act.AWAY:
			if _sim.calendar.minute_of_day(tick) == WAKES:
				_think()
			return
		Act.COMES:
			if tick >= walk.arrive_tick:
				_sit_down()
		Act.EATS:
			if tick >= until:
				_go_home(false)
		Act.GOES:
			if tick >= walk.arrive_tick:
				act = Act.AWAY
				walk = null
				return
	if act == Act.COMES and tick % 2 == 0 and _somebody_near():
		_go_home(true)


## Where it is (m).
func at(time: float) -> Vector2:
	var size := _sim.region.size
	return walk.point(walk.progress(time), size) if walk else Walk.centre(seat, size)


func _think() -> void:
	var day := _sim.calendar.day(_sim.tick)
	if _sim.calendar.season(_sim.tick) == 3 or day - last_day < PAUSE:
		return  # in winter bears sleep as well
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if not b.done or b.def_id != &"apiary" or b.output.get(&"honey", 0) + _sim.stockpile.amount(&"honey") < PLENTY:
			continue
		if visits > 0 and _pick(id, 1, 100) >= CHANCE:
			continue
		if _come(b):
			last_day = day
			return


func _come(b: Building) -> bool:
	var def: BuildingDef = _sim.building_defs[b.def_id]
	var map := _sim.region
	for i: int in SEATS.size():
		var p := b.origin + BuildingSystem.turned(def, SEATS[i], b.rotation, b.flip)
		if not map.in_bounds(p.x, p.y) or not _sim.paths.can_stand(p.x, p.y):
			continue
		var to := map.index(p.x, p.y)
		var look := b.origin + BuildingSystem.turned(def, HIVES[i], b.rotation, b.flip)
		var from := _woods(p)
		if from < 0:
			return false
		var way := _sim.paths.route(from, to)
		if way.size() < 2:
			return false
		seat = to
		hive = map.index(look.x, look.y)
		home = from
		apiary = b.id
		has_pot = false
		runs = false
		var takes := _sim.paths.walk(way, 0, PACE).arrive_tick
		walk = _sim.paths.walk(way, _sim.tick + maxi(ARRIVES - WAKES - takes, 0), PACE)
		act = Act.COMES
		return true
	return false


## A place among trees and away from houses to come from (-1 = none it could walk from).
func _woods(p: Vector2i) -> int:
	var map := _sim.region
	var turn := _pick(p.x * 1000 + p.y, 2, 360)
	for far: int in FROM:
		var found: Array[Vector2] = []  # (worth, cell)
		for i: int in 12:
			var q := p + Vector2i((Vector2.from_angle((i * 30 + turn) * PI / 180.0) * far).round())
			if not map.in_bounds(q.x, q.y) or _water_between(p, q):
				continue
			var cell := _sim.paths.nearest_free(q.x, q.y, 3)
			if cell < 0:
				continue
			var worth := 4.0 if map.terrain[cell] == RegionMap.FOREST else 0.0
			for dz: int in range(-9, 10, 3):
				for dx: int in range(-9, 10, 3):
					if map.in_bounds(q.x + dx, q.y + dz):
						var c := map.index(q.x + dx, q.y + dz)
						worth += (0.5 if map.has_tree(c) else 0.0) - (3.0 if _sim.buildings.occupancy[c] else 0.0)
			found.append(Vector2(worth, cell))
		found.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x > b.x or a.x == b.x and a.y < b.y)
		# the search for a way is slow, so only the best places are tried
		for i: int in mini(found.size(), 2):
			if _sim.fleet.fishing.dry_way(int(found[i].y), map.index(p.x, p.y)):
				return int(found[i].y)
	return -1


func _water_between(a: Vector2i, b: Vector2i) -> bool:
	for i: int in 13:
		var p := Vector2i(Vector2(a).lerp(Vector2(b), i / 12.0).round())
		if _sim.region.is_water(p.x, p.y):
			return true
	return false


func _sit_down() -> void:
	var b: Building = _sim.buildings.buildings.get(apiary)
	if b == null:
		_go_home(false)  # nothing here after all
		return
	if b.output.get(&"honey", 0) > 0:
		b.output[&"honey"] -= 1
	act = Act.EATS
	walk = null
	until = _sim.tick + MEAL
	has_pot = true
	visits += 1
	last_pot = _sim.tick
	_sim.chronicle.add(&"first_bear" if visits == 1 else &"bear")


func _go_home(frightened: bool) -> void:
	var here_ := seat
	if walk:
		here_ = walk.cells[clampi(roundi(walk.progress(_sim.tick)), 0, walk.cells.size() - 1)]
	var way := _sim.paths.route(here_, home)
	runs = frightened
	if way.size() < 2:
		act = Act.AWAY
		walk = null
		return
	if frightened and not has_pot:
		last_day -= PAUSE - 1  # tomorrow it tries again
	walk = _sim.paths.walk(way, _sim.tick, RUN if frightened else PACE)
	act = Act.GOES


func _somebody_near() -> bool:
	var me := at(_sim.tick)
	if _sim.garrison.places.guarded(me, GuardPlaces.BEAR):
		_sim.garrison._once(&"bear_guard")
		return true
	for id: int in _sim.population.citizens:
		var c: Citizen = _sim.population.citizens[id]
		if c.outside():
			var p := c.walk.point(c.walk.progress(_sim.tick), _sim.region.size) if c.walk else Walk.centre(c.cell, _sim.region.size)
			if p.distance_to(me) < SHY:
				return true
	return false


func _pick(id: int, what: int, n: int) -> int:
	return absi(hash(Vector4i(_sim.world_seed, id, _sim.tick, 700 + what))) % n


func to_dict() -> Dictionary:
	return {"act": act, "apiary": apiary, "walk": walk.to_dict() if walk else {}, "until": until, "pot": has_pot, "runs": runs, "seat": seat,
		"hive": hive, "home": home, "visits": visits, "day": last_day, "last": last_pot}


func from_dict(d: Dictionary) -> void:
	act = int(d.get("act", Act.AWAY)) as Act
	apiary = int(d.get("apiary", 0))
	var w: Dictionary = d.get("walk", {})
	walk = Walk.from_dict(w) if not w.is_empty() else null
	until = int(d.get("until", 0))
	has_pot = bool(d.get("pot", false))
	runs = bool(d.get("runs", false))
	seat = int(d.get("seat", 0))
	hive = int(d.get("hive", 0))
	home = int(d.get("home", 0))
	visits = int(d.get("visits", 0))
	last_day = int(d.get("day", -100))
	last_pot = int(d.get("last", -1))
