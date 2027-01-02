class_name GuardRelief
extends RefCounted
## The changing of the guard: every evening, in front of the keep, those who stood on the walls by day hand the lamps over to
## those who stand there at night. Up to three pairs, whoever leads the garrison gives the orders, one more beats the drum,
## and neighbours with children come to watch. Nobody has to: with too few people there simply is none.

## When they are chosen (whoever is up on a wall for hours has to be down in time), and when they come.
const PICKED := 9 * 60 + 40
const GATHER := 16 * 60 + 10
const PARADE := Vector2i(17 * 60 + 34, 18 * 60 + 46)
const PAIRS := 3
## Parts: 0.. = those who go, PAIRS.. = those who come.
const LEADER := 6
const DRUMMER := 7
## Places on the ground (m): x along the rows, away from the one who leads; y across them.
const ROWS: Array[float] = [0.3, 1.7, -1.1]
const APART := 1.8
const LEADS := Vector2(-2.7, 0)
const DRUMS := Vector2(-2.7, 1.7)
## Half of the ground that has to be free, in cells.
const HALF := Vector2i(3, 2)
const NEAR := 5
const FAR := 17
const WAYS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
## Who comes to watch: how many, from how far (m), from when on.
const CROWD := 7
const WALK := 75.0
const COME := PARADE.x - 45

## The middle cell of the ground and the way of its rows (0..3); x < 0 = none.
var ground := Vector3i(-1, -1, 0)
## Person -> part, tonight.
var parts: Dictionary[int, int] = {}
## The day they were chosen.
var day := -1
## Grows when the ground is another one.
var version := 0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func is_on() -> bool:
	return ground.x >= 0 and not parts.is_empty() and day == _sim.calendar.day(_sim.tick)


## Ticks since it began, at this (not whole) tick; negative = they still wait.
func clock(time: float) -> float:
	return time - float(_sim.tick) + _sim.calendar.minute_of_day(_sim.tick) - PARADE.x


func middle() -> Vector2:
	return Vector2(ground.x + 0.5, ground.y + 0.5)


## A place on the ground in the world.
func place(p: Vector2) -> Vector2:
	var along := Vector2(WAYS[ground.z])
	return middle() + along * p.x + Vector2(-along.y, along.x) * p.y


## Time for somebody to go there, so that they arrive a little before it begins.
func sets_out(c: Citizen, begins := PARADE.x, early := 38) -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var way := _sim.paths.route(c.cell, _sim.region.index(ground.x, ground.y))
	return minute + (_sim.paths.walk_ticks(way) if way.size() > 1 else 0) + early >= begins


func cell(p: Vector2) -> int:
	var at := place(p)
	return _sim.region.index(floori(at.x), floori(at.y))


## Where a part stands at first, and at the end.
static func stands(part: int, after := false) -> Vector2:
	if part == LEADER:
		return LEADS
	if part == DRUMMER:
		return DRUMS
	return Vector2(ROWS[part % PAIRS], APART * (-1.0 if (part < PAIRS) != after else 1.0))


## Chooses them for this evening.
func choose() -> void:
	parts.clear()
	day = _sim.calendar.day(_sim.tick)
	var g := _sim.garrison
	if g.keeps().is_empty() or g.soldiers.size() < 3:
		return
	var n := g.soldiers.size()
	var old: Array[int] = []
	var new: Array[int] = []
	var others: Array[int] = []
	var leader := 0
	var rank := -1
	for id: int in g.soldiers:
		rank += 1
		var c: Citizen = _sim.population.citizens.get(id)
		if c == null:
			continue
		if g.is_sergeant(c):
			leader = id
		elif not g.soldiers[id].arms:
			if not Garrison.has_night(rank, n, day):
				others.append(id)
		elif Garrison.has_night(rank, n, day):
			new.append(id)
		else:
			old.append(id)
	var pairs := mini(PAIRS, mini(old.size(), new.size()))
	if pairs == 0 or not find_ground():
		return
	for i: int in pairs:
		parts[old[i]] = i
		parts[new[i]] = PAIRS + i
	if leader:
		parts[leader] = LEADER
	others.append_array(old.slice(pairs))
	if not others.is_empty():
		parts[others[0]] = DRUMMER


## The same ground as yesterday, or the best one near the door of the keep.
func find_ground() -> bool:
	var known: Dictionary[int, bool] = {}
	if ground.x >= 0 and _fits(ground, known):
		return true
	var was := ground
	ground.x = -1
	var size := _sim.region.size
	var start := _sim.routine.door_cell(_sim.garrison.keeps()[0])
	@warning_ignore("integer_division")
	var door := Vector2i(start % size, start / size)
	var found: Array[Array] = []
	for z: int in range(-FAR, FAR + 1, 2):
		for x: int in range(-FAR, FAR + 1, 2):
			var far := Vector2(x, z).length()
			if far < NEAR or far > FAR:
				continue
			# whoever leads has the keep behind them
			var turn := (0 if x > 0 else 2) if absi(x) > absi(z) else (1 if z > 0 else 3)
			for side: int in [0, 1]:
				var one := Vector3i(door.x + x, door.y + z, (turn + side) % 4)
				if not _fits(one, known):
					continue
				var middle_ := _sim.region.index(one.x, one.y)
				var score := absf(far - 7.0) + side * 1.5 + (0.0 if _sim.walls.inside(middle_) else 4.0)
				for c: int in _cells(one):
					# where people walk all day they would walk through the rows
					score += 0.25 if _sim.roads.has(c) else 0.12 * _sim.paths.levels.get(c, 0)
				found.append([score, one])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for one: Array in found.slice(0, 6):
		var at: Vector3i = one[1]
		if _sim.routine.dry_way(start, _sim.region.index(at.x, at.y)):
			ground = at
			break
	if ground != was:
		version += 1
	return ground.x >= 0


static func _half(at: Vector3i) -> Vector2i:
	return HALF if at.z % 2 == 0 else Vector2i(HALF.y, HALF.x)


func _cells(at: Vector3i) -> Array[int]:
	var out: Array[int] = []
	var half := _half(at)
	for z: int in range(at.y - half.y, at.y + half.y + 1):
		for x: int in range(at.x - half.x, at.x + half.x + 1):
			out.append(_sim.region.index(x, z))
	return out


func _fits(at: Vector3i, known: Dictionary[int, bool]) -> bool:
	var half := _half(at)
	if not _sim.region.in_bounds(at.x - half.x - 1, at.y - half.y - 1) or not _sim.region.in_bounds(at.x + half.x + 1, at.y + half.y + 1):
		return false
	var low := INF
	var high := -INF
	for c: int in _cells(at):
		if not known.has(c):
			known[c] = _sim.castle_ways.open(c) and not _sim.region.has_tree(c) and not _sim.walls.towers.spans.has(c)
		if not known[c]:
			return false
		var y := _sim.castle_ways.ground(c)
		low = minf(low, y)
		high = maxf(high, y)
		if high - low > 0.55:
			return false
	return true


## Where somebody stands to watch it now (-1 = not this one, or not now), and the keep.
func show_for(c: Citizen) -> Vector2i:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute < COME or minute >= PARADE.y - 20 or not is_on() or c.age_days(_sim.tick) < 1.0 or _sim.garrison.posts.has(c.id):
		return Vector2i(-1, 0)
	return seat(c, CROWD)


## A free place beside the ground for a neighbour who lives near, for so many at most (-1 = none), and the keep.
func seat(c: Citizen, most: int) -> Vector2i:
	var home := _sim.routine.home_cell(c)
	if home < 0 or Walk.centre(home, _sim.region.size).distance_to(middle()) > WALK:
		return Vector2i(-1, 0)
	var keep := _sim.garrison.keeps()[0].id
	var others := 0
	var taken: Dictionary[int, bool] = {}
	for o: Citizen in _sim.population.citizens.values():
		if o != c and o.act == Citizen.Act.WATCH and o.building_id == keep:
			others += 1
			taken[o.walk.cells[-1] if o.walk else o.cell] = true
	if others >= most:
		return Vector2i(-1, 0)
	for p: Vector2 in [Vector2(1, 4), Vector2(0, -4), Vector2(2, 4), Vector2(1, -4), Vector2(0, 4), Vector2(-1, -4), Vector2(3, 4), Vector2(2, -4), Vector2(5, 1), Vector2(5, 0), Vector2(5, -1)]:
		var at := place(p)
		if not _sim.region.in_bounds(floori(at.x), floori(at.y)):
			continue
		var there := cell(p)
		if not taken.has(there) and _sim.castle_ways.open(there) and not _sim.region.has_tree(there) and (there == c.cell or _sim.routine.dry_way(c.cell, there)):
			return Vector2i(there, keep)
	return Vector2i(-1, 0)


# --- save ---------------------------------------------------------------------------------------------------

func to_array() -> Array:
	return [] if day < 0 else [ground.x, ground.y, ground.z, day, parts.keys(), parts.values()]


func from_array(a: Array) -> void:
	parts.clear()
	day = -1
	ground = Vector3i(-1, -1, 0)
	if a.size() < 6:
		return
	ground = Vector3i(int(a[0]), int(a[1]), int(a[2]))
	day = int(a[3])
	var who: Array = a[4]
	for i: int in who.size():
		parts[int(who[i])] = int((a[5] as Array)[i])
