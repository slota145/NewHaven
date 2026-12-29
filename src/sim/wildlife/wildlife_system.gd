class_name WildlifeSystem
extends RefCounted
## Wild animals of the region: herds of deer and boars, hares and pheasants. A herd has a middle that wanders slowly over
## meadows and through the woods, away from buildings; its animals graze, rest at night, and run from people.
## Young ones are born as long as there is a pair; hunters (Hunting) spare the young and the last pair, so the woods
## never become empty. Choices come from hashes, not from the simulation's rng.

## By Animal.Kind: herds in a region of 256 x 256 m, animals in a new herd and at most, reach of a herd (m), daily chance
## of a young one in percent, days until grown up, metres per tick walking and fleeing.
const HERDS: Array[int] = [4, 3, 5, 4]
const NEW: Array[int] = [5, 4, 2, 3]
const MOST: Array[int] = [8, 7, 4, 5]
const REACH: Array[int] = [9, 7, 7, 6]
const BIRTHS: Array[int] = [55, 55, 60, 50]
const GROWN: Array[int] = [4, 3, 2, 2]
const WALK: Array[float] = [0.45, 0.4, 0.5, 0.25]
const FLEE: Array[float] = [2.6, 2.0, 2.8, 2.2]
## People nearer than this frighten them (m); how far they run; how far from buildings a herd stays.
const SHY: Array[float] = [9.0, 7.0, 5.0, 4.5]
const RUN := 18
const FROM_BUILDINGS := 13
const LOOK_EVERY := 3
## The first herds are at least so far from the camp (m).
const NEAR_CAMP := 34
## Herds move on after so many ticks (and up to as many more), so far (m).
const STAY_TICKS := 260
const MOVE := 26
## The square of the grid people are sorted into (m); wider than SHY.
const SQUARE := 10
## Highest step on their way (in RegionMap.HEIGHT_STEP).
const STEP := 3


class Herd:
	extends RefCounted
	var id := 0
	var kind := Animal.Kind.DEER
	var middle := Vector2i.ZERO
	var move_tick := 0
	## Animals of the herd (not saved: worked out from them).
	var members: Array[int] = []


var animals: Dictionary[int, Animal] = {}
var herds: Dictionary[int, Herd] = {}
var _next := 1
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## Fills the region with animals (a new game, or a save from before there were any).
func populate() -> void:
	animals.clear()
	herds.clear()
	var area := float(_sim.region.size * _sim.region.size) / 65536.0
	if area > 1.0:
		area = sqrt(area)  # big regions have more game, but every herd is work for the simulation
	if _sim.gifts.percent(&"hunter_lodge"):
		area *= 1.4  # deep woods are full of them
	for kind: int in Animal.Kind.size():
		for i: int in maxi(roundi(HERDS[kind] * area), 1):
			var spot := _home(kind, i)
			if spot.x < 0:
				continue
			var h := Herd.new()
			h.id = _new_id()
			h.kind = kind as Animal.Kind
			h.middle = spot
			h.move_tick = _sim.tick + _pick(h.id, 1, STAY_TICKS)
			herds[h.id] = h
			for n: int in NEW[kind]:
				# one male to two females; the last of a big herd is still young
				var young := n >= 3 and kind <= Animal.Kind.BOAR
				_add(h, n % 3 != 0, _sim.tick - (0 if young else GROWN[kind] * GameCalendar.MINUTES_PER_DAY))


func _new_id() -> int:
	_next += 1
	return _next - 1


func _add(h: Herd, female: bool, born: int) -> Animal:
	var a := Animal.new()
	a.id = _new_id()
	a.kind = h.kind
	a.female = female
	a.born = born
	a.herd = h.id
	a.from = _near(a, h, h.middle)
	a.to = a.from
	a.until = _sim.tick + _pick(a.id, 2, 30)
	animals[a.id] = a
	h.members.append(a.id)
	return a


func grown(a: Animal) -> bool:
	return _sim.tick - a.born >= GROWN[a.kind] * GameCalendar.MINUTES_PER_DAY


## 0 = just born, 1 = grown up.
func age(a: Animal, time: float) -> float:
	return clampf((time - a.born) / (GROWN[a.kind] * GameCalendar.MINUTES_PER_DAY), 0.0, 1.0)


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	var tick := _sim.tick
	if tick % LOOK_EVERY == 0:
		_look_around()
	for id: int in herds:
		var h := herds[id]
		if tick >= h.move_tick:
			_move_on(h)
	for id: int in animals:
		var a := animals[id]
		if tick >= a.until and a.act != Animal.Act.DEAD:
			_decide(a)
	if _sim.calendar.minute_of_day(tick) == 5 * 60:
		_births()


func _decide(a: Animal) -> void:
	if a.moving():
		var fled := a.act == Animal.Act.FLEE
		a.from = a.to
		a.act = Animal.Act.GRAZE
		a.until = _sim.tick + (12 if fled else 20) + _pick(a.id, 3, 50)
		return
	var h := herds[a.herd]
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var night := minute < 4 * 60 or minute >= 21 * 60
	var far := Vector2(a.from - h.middle).length() > REACH[a.kind] + 3
	if not far and _pick(a.id, 4, 100) < (85 if night else 12):
		a.act = Animal.Act.REST
		a.until = _sim.tick + 40 + _pick(a.id, 5, 60)
		return
	a.act = Animal.Act.GRAZE
	a.until = _sim.tick + 15 + _pick(a.id, 6, 45)
	if far or _pick(a.id, 7, 3) > 0:
		var spot := _near(a, h, a.from)
		if spot != a.from:
			_go(a, spot, Animal.Act.WALK, WALK[a.kind])


func _go(a: Animal, spot: Vector2i, act: Animal.Act, speed: float) -> void:
	a.act = act
	a.to = spot
	a.depart = _sim.tick
	a.until = _sim.tick + maxi(ceili(Vector2(a.to - a.from).length() / speed), 1)


## A place around the middle of the herd it can go to from here; far ones come nearer step by step.
func _near(a: Animal, h: Herd, here: Vector2i) -> Vector2i:
	for i: int in 6:
		var angle := _pick(a.id, 10 + i, 360) * TAU / 360.0
		var r := REACH[a.kind] * sqrt(_pick(a.id, 20 + i, 100) / 100.0)
		var goal := h.middle + Vector2i((Vector2.from_angle(angle) * r).round())
		var way := Vector2(goal - here)
		if way.length() > 14.0:
			goal = here + Vector2i((way.normalized().rotated((i - 2.5) * 0.35) * 12.0).round())
		if goal != here and _open_way(here, goal):
			return goal
	return here


## Free of water, trees, buildings and steep steps all the way.
func _open_way(from: Vector2i, to: Vector2i) -> bool:
	var map := _sim.region
	var n := ceili(Vector2(to - from).length())
	var before := map.height(clampi(from.x, 0, map.size - 1), clampi(from.y, 0, map.size - 1))
	for i: int in range(1, n + 1):
		var p := Vector2i((Vector2(from).lerp(Vector2(to), i / float(n))).round())
		if not _free(p):
			return false
		var h := map.height(p.x, p.y)
		if absi(h - before) > STEP:
			return false
		before = h
	return true


func _free(p: Vector2i) -> bool:
	return _sim.paths.can_stand(p.x, p.y) and not _sim.region.has_tree(_sim.region.index(p.x, p.y))


# --- people -------------------------------------------------------------------------------------------------

## Sorts the people outside into a grid; animals near one of them run away.
func _look_around() -> void:
	var people: Dictionary[Vector2i, PackedVector2Array] = {}
	for id: int in _sim.population.citizens:
		var c: Citizen = _sim.population.citizens[id]
		if not c.outside() or c.act == Citizen.Act.STALK or c.act == Citizen.Act.AIM:
			continue  # indoors, or a hunter who is careful
		var p := c.walk.point(c.walk.progress(_sim.tick), _sim.region.size) if c.walk else Walk.centre(c.cell, _sim.region.size)
		var key := Vector2i((p / SQUARE).floor())
		if not people.has(key):
			people[key] = PackedVector2Array()
		people[key].append(p)
	if people.is_empty():
		return
	for id: int in animals:
		var a := animals[id]
		if a.act == Animal.Act.DEAD or a.act == Animal.Act.FLEE:
			continue
		var here := a.at(_sim.tick)
		var near := _somebody_near(people, here, SHY[a.kind])
		if near != Vector2.INF:
			frighten(a, near)


## The first of the people closer than that (INF = nobody).
static func _somebody_near(people: Dictionary[Vector2i, PackedVector2Array], here: Vector2, reach: float) -> Vector2:
	var from := Vector2i(((here - Vector2(reach, reach)) / SQUARE).floor())
	var to := Vector2i(((here + Vector2(reach, reach)) / SQUARE).floor())
	for z: int in range(from.y, to.y + 1):
		for x: int in range(from.x, to.x + 1):
			var key := Vector2i(x, z)
			if people.has(key):
				for p: Vector2 in people[key]:
					if p.distance_to(here) < reach:
						return p
	return Vector2.INF


## Runs away from the place.
func frighten(a: Animal, danger: Vector2) -> void:
	if a.act == Animal.Act.DEAD:
		return
	var here := a.at(_sim.tick)
	var away := (here - danger).normalized() if here.distance_to(danger) > 0.1 else Vector2.RIGHT
	var cell := Vector2i(here.floor())
	if not _free(cell):
		cell = a.from
	a.from = cell
	a.to = cell
	for length: int in [RUN, 11, 6]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
			var goal := cell + Vector2i((away.rotated(turn + (_pick(a.id, 30, 40) - 20) * 0.01) * length).round())
			if _open_way(cell, goal):
				_go(a, goal, Animal.Act.FLEE, FLEE[a.kind])
				return
	a.act = Animal.Act.GRAZE
	a.until = _sim.tick + 6


## A bang or a miss: the whole herd is gone.
func frighten_herd(herd_id: int, danger: Vector2) -> void:
	if herds.has(herd_id):
		for id: int in herds[herd_id].members:
			frighten(animals[id], danger)


## Something was built: whoever stood there or was on the way through it jumps aside.
func on_building_placed(rect: Rect2i) -> void:
	for id: int in animals:
		var a := animals[id]
		if a.act == Animal.Act.DEAD:
			continue
		var here := Vector2i(a.at(_sim.tick).floor())
		if rect.has_point(here) or rect.has_point(a.to):
			var cell := _sim.paths.nearest_free(here.x, here.y, 24)
			if cell >= 0:
				a.from = _pos(cell)
				a.to = a.from
				a.act = Animal.Act.GRAZE
				a.until = _sim.tick + 1


# --- herds --------------------------------------------------------------------------------------------------

func _move_on(h: Herd) -> void:
	h.move_tick = _sim.tick + STAY_TICKS + _pick(h.id, 8, STAY_TICKS)
	var best := h.middle
	var best_worth := _worth(h.kind, h.middle) - 4.0
	for i: int in 5:
		var way := Vector2.from_angle(_pick(h.id, 40 + i, 360) * TAU / 360.0) * (8 + _pick(h.id, 50 + i, MOVE - 8))
		var p := h.middle + Vector2i(way.round())
		var worth := _worth(h.kind, p) + _pick(h.id, 60 + i, 8)
		if worth > best_worth and _open_ground(h.middle, p):
			best = p
			best_worth = worth
	h.middle = best


## A herd does not cross water.
func _open_ground(from: Vector2i, to: Vector2i) -> bool:
	for i: int in 13:
		var p := Vector2i(Vector2(from).lerp(Vector2(to), i / 12.0).round())
		if not _sim.region.in_bounds(p.x, p.y) or _sim.region.is_water(p.x, p.y):
			return false
	return true


## How good a place is for a herd: grass between trees, no buildings, no water.
func _worth(kind: int, p: Vector2i) -> float:
	var map := _sim.region
	var worth := 0.0
	for dz: int in range(-FROM_BUILDINGS, FROM_BUILDINGS + 1, 3):
		for dx: int in range(-FROM_BUILDINGS, FROM_BUILDINGS + 1, 3):
			var x := p.x + dx
			var z := p.y + dz
			if not map.in_bounds(x, z):
				worth -= 1.0
				continue
			var cell := map.index(x, z)
			if _sim.buildings.occupancy[cell]:
				worth -= 12.0
			if absi(dx) > 6 or absi(dz) > 6:
				continue
			match map.terrain[cell]:
				RegionMap.MEADOW:
					worth += 1.0 if kind != Animal.Kind.BOAR else 0.4
				RegionMap.FOREST:
					worth += 0.7 if kind != Animal.Kind.BOAR else 1.2
				RegionMap.WATER, RegionMap.ROCK:
					worth -= 2.0
	return worth


## A place for a new herd, apart from the others of its kind and from the camp. The first herd of each kind lives where
## one can walk to from the camp.
func _home(kind: int, n: int) -> Vector2i:
	var size := _sim.region.size
	var best := Vector2i(-1, -1)
	var best_worth := 0.0
	var camp := _pos(_sim.routine.camp())
	for i: int in 60 if n == 0 else 14:
		if i >= 24 and best.x >= 0:
			break  # the first herd looks farther only when there was nothing near the camp
		var h := absi(hash(Vector4i(_sim.world_seed, kind, n, i)))
		var p := Vector2i(12 + h % (size - 24), 12 + (h >> 10) % (size - 24))
		if n == 0:
			p = camp + Vector2i((Vector2.from_angle((h % 360) * TAU / 360.0) * (NEAR_CAMP + (h >> 10) % (28 if i < 24 else 70))).round())
		if not _sim.region.in_bounds(p.x, p.y):
			continue
		var clear := _sim.paths.nearest_free(p.x, p.y, 4)
		if clear < 0:
			continue
		p = _pos(clear)
		var worth := _worth(kind, p)
		for id: int in herds:
			var d := Vector2(herds[id].middle - p).length()
			if d < (45.0 if herds[id].kind == kind else 14.0):
				worth -= 12.0
		if Vector2(p).distance_to(camp) < 30.0:
			worth -= 20.0
		if worth > best_worth and (n > 0 or _sim.fleet.fishing.dry_way(_sim.region.index(camp.x, camp.y), _sim.region.index(p.x, p.y))):
			best = p
			best_worth = worth
	return best


func _births() -> void:
	var winter := _sim.calendar.season(_sim.tick) == 3
	for id: int in herds:
		var h := herds[id]
		if winter or h.members.size() >= MOST[h.kind] or _pick(h.id, 9, 100) >= BIRTHS[h.kind]:
			continue
		if _count(h, false) > 0 and _count(h, true) > 0:
			var baby := _add(h, _pick(h.id, 11, 2) == 0 if _count(h, false) > 1 else _pick(h.id, 12, 3) > 0, _sim.tick)
			for other: int in h.members:
				if animals[other].female and grown(animals[other]):
					baby.from = Vector2i(animals[other].at(_sim.tick).floor())  # beside its mother
					baby.to = baby.from
					break


## Grown-up animals of the herd of one sex.
func _count(h: Herd, female: bool) -> int:
	var n := 0
	for id: int in h.members:
		var a := animals[id]
		n += 1 if a.female == female and a.act != Animal.Act.DEAD and grown(a) else 0
	return n


## Hunters may take it: grown up, and not one of the last pair of its herd.
func may_hunt(a: Animal) -> bool:
	return a.act != Animal.Act.DEAD and grown(a) and _count(herds[a.herd], a.female) >= 2


func kill(a: Animal) -> void:
	var here := Vector2i(a.at(_sim.tick).floor())
	a.act = Animal.Act.DEAD
	a.from = here
	a.to = here
	a.depart = _sim.tick


func remove(a: Animal) -> void:
	animals.erase(a.id)
	herds[a.herd].members.erase(a.id)


# --- small things -------------------------------------------------------------------------------------------

func _pos(cell: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(cell % _sim.region.size, cell / _sim.region.size)


func _pick(id: int, what: int, n: int) -> int:
	return absi(hash(Vector4i(_sim.world_seed, id, _sim.tick, what))) % n


func to_dict() -> Dictionary:
	var a: Array = []
	for id: int in animals:
		a.append(animals[id].to_list())
	var h: Array = []
	for id: int in herds:
		h.append([id, herds[id].kind, herds[id].middle.x, herds[id].middle.y, herds[id].move_tick])
	return {"next": _next, "animals": a, "herds": h}


func from_dict(d: Dictionary) -> void:
	if d.is_empty():
		populate()  # saved before there were animals
		return
	animals.clear()
	herds.clear()
	_next = int(d["next"])
	for l: Array in d["herds"]:
		var h := Herd.new()
		h.id = int(l[0])
		h.kind = int(l[1]) as Animal.Kind
		h.middle = Vector2i(int(l[2]), int(l[3]))
		h.move_tick = int(l[4])
		herds[h.id] = h
	for l: Array in d["animals"]:
		var a := Animal.from_list(l)
		animals[a.id] = a
		herds[a.herd].members.append(a.id)
