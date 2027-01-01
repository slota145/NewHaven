class_name EngineSystem
extends RefCounted
## Guns and engines on the walls, towers and platforms of a castle (CastleEngine). The player puts each one where they like
## and turns it by hand. People with time to spare put them together and, once a day, practise: at barrels and a raft with
## straw ravens on the water, or at straw ravens on a meadow. They walk up by the stairs, through a tower, or by a ladder
## they bring along. Nobody has to practise, nothing gets worse without it, and nobody shoots where people, ships or houses are.

const PRIVILEGE := &"castle"
const COSTS: Array[Dictionary] = [{&"cannon": 1, &"wood": 2}, {&"planks": 6, &"wood": 8}, {&"planks": 8, &"stone": 6, &"wood": 14}, {&"planks": 14, &"stone": 20, &"wood": 30}]
const POWDER := &"powder"
const GUN := &"cannon"
## Shots of the governor from one barrel of powder.
const CHARGES := 4
const SPARED := 3
## Free stone beside it, before the battlements (m).
const EDGE := 0.25
const SEEKS := 3.0
## Metres people climb or walk up there in a tick.
const PACE := 0.36
## They start at the latest so long after the first is there; a drill nobody comes to is called off.
const PATIENCE := 70
const CALLED_OFF := 160
const CHEER := 16
const LAST := 70
## Drills begin between these minutes of the day, at so many engines at once.
const FROM := 9 * 60
const UNTIL := 15 * 60
const AT_ONCE := 2
## A target that was hit is back after so many ticks.
const BACK := 60
const KEPT := 4
## Water or meadow free around a target, and no deck or house so near (m).
const FREE := 3
const QUIET := 9.0
const EVERY_CHEESE := 9

## How people get up there: the cell where the way begins, and its points from there. parts: of the piece that leads to
## each point (0 = on foot, 1 = a ladder, 2 = within a tower).
class Way:
	extends RefCounted
	var foot := -1
	var points: Array[Vector3] = []
	var parts: Array[int] = []
	var long := 0.0

	func add(p: Vector3, part := 0) -> void:
		if not points.is_empty():
			long += points[-1].distance_to(p)
		points.append(p)
		parts.append(part)

	func ladder() -> int:
		return parts.find(1)

	func ticks() -> int:
		return ceili(long / PACE)


class Job:
	extends RefCounted
	var engine := 0
	var rank := 0
	## Ticks they came to the foot of the way, and began to go down (-1 = not yet).
	var came := -1
	var leaves := -1


## What putting one there would do.
class Plan:
	extends RefCounted
	var engine: CastleEngine
	## "" = it can be done.
	var problem := ""
	var cost: Dictionary[StringName, int] = {}
	## Goods are missing: it will wait for them.
	var waits := false
	## It stands there already.
	var old := false


var list: Dictionary[int, CastleEngine] = {}
## By person.
var jobs: Dictionary[int, Job] = {}
## Counts every change to what stands there.
var version := 0
## Targets the governor has hit, and the crews.
var hits := 0
## The governor stands at this one.
var manned := -1
var crew_hits := 0
var _next_id := 1
var _ways: Dictionary[int, Way] = {}
var _ways_key := 0
var _walls_version := 0
var _told: Dictionary[StringName, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func allowed() -> bool:
	return _sim.walls.allowed(WallSystem.Kind.LOW)


static func cost_of(kind: int) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for good: StringName in COSTS[kind]:
		out[good] = COSTS[kind][good]
	return out


# --- where one can stand ------------------------------------------------------------------------------------

## The height of the stone one would stand on there (cm), -1 = none. Tops of towers count, rooms do not.
func stone(p: Vector2) -> int:
	var x := floori(p.x)
	var z := floori(p.y)
	if not _sim.region.in_bounds(x, z):
		return -1
	var tower := _sim.walls.towers.at(p)
	if tower:
		return tower.top_cm() if tower.solid() and tower.shape != CastleTower.Shape.CHAIN or not tower.solid() and tower.top == CastleTower.Top.BATTLEMENTS else -1
	var cell := _sim.region.index(x, z)
	return _sim.walls.tops[cell] if _sim.walls.has_walkway(cell) and _sim.walls.cells[cell] != WallSystem.Kind.STAIRS else -1


func _fits(p: Vector2, room: float, level: int) -> bool:
	# the biggest would stand on the trapdoor of a tower
	if room > 2.0 and _sim.walls.towers.at(p) and not _sim.walls.towers.at(p).solid():
		return false
	if stone(p) != level:
		return false
	for i: int in 12:
		if stone(p + Vector2.from_angle(i * TAU / 12.0) * (room + EDGE)) != level:
			return false
	return stone(p + Vector2(room * 0.5, 0)) == level and stone(p - Vector2(room * 0.5, 0)) == level


## The place nearest to a finger where it fits. INF = none.
func _seek(finger: Vector2, kind: int, own: int) -> Vector2:
	var room := CastleEngine.ROOM[kind]
	var best := Vector2.INF
	var tower := _sim.walls.towers.at(finger, -0.3)
	if tower and tower.corners.size() > 0 and not tower.solid():
		var mid := (tower.middle() * 4.0).round() * 0.25
		if _fits(mid, room, tower.top_cm()) and _apart(mid, room, own):
			# small towers have one good place: the middle
			return mid
	for z: int in range(-6, 7):
		for x: int in range(-6, 7):
			var p := (finger * 4.0).round() * 0.25 + Vector2(x, z) * 0.5
			var d := p.distance_squared_to(finger)
			if d < SEEKS * SEEKS and (best == Vector2.INF or d < best.distance_squared_to(finger)):
				var level := stone(p)
				if level >= 0 and _fits(p, room, level) and _apart(p, room, own):
					best = p
	return best


func _apart(p: Vector2, room: float, own: int) -> bool:
	for e: CastleEngine in list.values():
		if e.id != own and e.at().distance_to(p) < room + CastleEngine.ROOM[e.kind] - 0.1:
			return false
	return true


func near(p: Vector2, reach := 1.5) -> CastleEngine:
	var best: CastleEngine = null
	for e: CastleEngine in list.values():
		var d := e.at().distance_to(p)
		if d < maxf(reach, CastleEngine.ROOM[e.kind]) and (best == null or d < best.at().distance_to(p)):
			best = e
	return best


## turn -1 = towards the best targets.
func plan(finger: Vector2, kind: int, turn := -1) -> Plan:
	var p := Plan.new()
	p.cost = cost_of(kind)
	var e := CastleEngine.new()
	e.kind = kind as CastleEngine.Kind
	p.engine = e
	if not allowed():
		p.problem = "Machiny należą do zamku. Najpierw przywilej zamkowy w Księdze Przywilejów"
	var at := _seek(finger, kind, 0)
	if at == Vector2.INF:
		e.spot = Vector2i((finger * 4.0).round())
		e.floor_cm = maxi(stone(finger), roundi(_sim.region.surface_m(clampi(floori(finger.x), 0, _sim.region.size - 1), clampi(floori(finger.y), 0, _sim.region.size - 1)) * 100.0))
		e.turn = maxi(turn, 0)
		if p.problem == "":
			p.problem = _no_room(finger, kind)
		return p
	e.spot = Vector2i((at * 4.0).round())
	e.floor_cm = stone(at)
	e.turn = turn if turn >= 0 else _best_turn(e)
	_lay_targets(e)
	if p.problem == "" and _find_way(e) == null:
		p.problem = "Nikt tu nie wejdzie: dobuduj schody albo wieżę z drzwiami"
	p.waits = not _sim.setup.free_building and not _sim.stockpile.has_all(p.cost)
	return p


func _no_room(finger: Vector2, kind: int) -> String:
	var tower := _sim.walls.towers.at(finger)
	if tower and stone(finger) < 0:
		return "Na tej wieży jest dach. Machina potrzebuje góry z blankami"
	if stone(finger) < 0:
		return "Postaw ją na murze, wieży, bastionie albo kamiennej platformie"
	if near(finger, 2.5):
		return "Za blisko innej machiny"
	if kind == CastleEngine.Kind.TREBUCHET:
		return "Za ciasno: trebusz staje na bastionie albo platformie 6 × 6 m"
	if kind == CastleEngine.Kind.MANGONEL:
		return "Za ciasno: mangonela staje na bastionie, wieży albo platformie 4 × 4 m"
	return "Za ciasno: działo staje na wysokim murze, wieży albo platformie" if kind == CastleEngine.Kind.CANNON else "Za ciasno"


## Out of the castle, best of all over the water.
func _best_turn(e: CastleEngine) -> int:
	var best := 0
	var most := -INF
	for t: int in CastleEngine.TURNS:
		var way := Vector2.from_angle(PI * 0.5 - t * TAU / CastleEngine.TURNS)
		var score := 0.0
		for far: float in [3.0, 5.0, 8.0]:
			var p := e.at() + way * far
			if stone(p) >= 0:
				score -= 3.0
			elif _sim.region.in_bounds(floori(p.x), floori(p.y)) and _sim.walls.inside(_sim.region.index(floori(p.x), floori(p.y))):
				score -= 4.0
		for k: int in 4:
			var p := e.at() + way * lerpf(CastleEngine.NEAR[e.kind], CastleEngine.FAR[e.kind], k / 4.0)
			score += 2.0 if _wet(p) else 0.5 if _fit_for(p, CastleEngine.Target.DUMMY) else 0.0
		if score > most:
			most = score
			best = t
	return best


func _wet(p: Vector2) -> bool:
	return p.x > 1.0 and p.x < _sim.region.size - 1.0 and p.y > 1.0 and p.y < _sim.region.size + 40.0 and SeaChart.free_water(_sim, Vector2i(floori(p.x), floori(p.y)), 1.0)


## Changes when something about the battlements near there does.
func mark_near(p: Vector2) -> int:
	var out := 0
	for e: CastleEngine in list.values():
		if e.kind <= CastleEngine.Kind.BALLISTA and e.phase != CastleEngine.Phase.WAITS and e.at().distance_to(p) < 9.0:
			out = hash([out, e.spot, e.turn, e.kind])
	return out


## A merlon there would stand before its muzzle: the masons leave it out.
func opens(p: Vector2, out: Vector2) -> bool:
	for e: CastleEngine in list.values():
		if e.kind > CastleEngine.Kind.BALLISTA or e.phase == CastleEngine.Phase.WAITS:
			continue
		var v := p - e.at()
		var way := e.way()
		if v.dot(way) > 0.0 and v.dot(way) < CastleEngine.ROOM[e.kind] + 2.4 and absf(v.cross(way)) < 0.8 and out.dot(way) > 0.4:
			return true
	return false


# --- commands of the player ---------------------------------------------------------------------------------

func build(finger: Vector2, kind: int, turn := -1) -> bool:
	var p := plan(finger, kind, turn)
	if p.problem != "":
		_sim.events.command_failed.emit(p.problem)
		return false
	var e := p.engine
	e.id = _next_id
	_next_id += 1
	list[e.id] = e
	if p.waits:
		_sim.events.command_failed.emit("%s czeka na swoje towary. Gdy będą w magazynie, ludzie sami ją złożą" % e.title() if kind != CastleEngine.Kind.CANNON else "Miejsce na działo gotowe. Czeka, aż huta je odleje albo przywiezie je królewski statek")
	_pay(e)
	version += 1
	_once(&"first_engine", [e.title()])
	return true


func _pay(e: CastleEngine) -> void:
	if e.phase != CastleEngine.Phase.WAITS:
		return
	if _sim.setup.free_building or _sim.stockpile.take_all(cost_of(e.kind)):
		e.phase = CastleEngine.Phase.BUILDS
		version += 1


func turn_to(id: int, turn: int) -> void:
	var e: CastleEngine = list.get(id)
	if e == null or e.work and e.work.start >= 0:
		return
	e.turn = posmod(turn, CastleEngine.TURNS)
	_lay_targets(e)
	version += 1


## Half of it comes back, a gun as it is.
func remove(id: int) -> void:
	var e: CastleEngine = list.get(id)
	if e == null:
		return
	if e.phase != CastleEngine.Phase.WAITS and not _sim.setup.free_building:
		var cost := cost_of(e.kind)
		for good: StringName in cost:
			_sim.stockpile.add(good, cost[good] if good == GUN else floori(cost[good] * 0.5))
	list.erase(id)
	version += 1


## The player would like to see it.
func call_drill(id: int) -> bool:
	var e: CastleEngine = list.get(id)
	var why := ""
	if e == null or e.phase != CastleEngine.Phase.READY:
		why = "Ta machina nie jest jeszcze gotowa"
	elif e.work:
		why = "Załoga już tu idzie"
	elif not _may_begin():
		why = "Na ćwiczenia jest już za późno. Jutro od rana!"
	elif _sim.workforce.unemployed() == 0:
		why = "Nikt nie ma wolnej chwili: w osadzie brakuje ludzi bez pracy"
	if why != "":
		_sim.events.command_failed.emit(why)
		return false
	_begin_drill(e, true)
	return true


## Guns wanted, for the iron works and the king's ship.
func short() -> int:
	var n := 0
	for e: CastleEngine in list.values():
		n += 1 if e.phase == CastleEngine.Phase.WAITS and e.kind == CastleEngine.Kind.CANNON else 0
	return n


# --- the governor at an engine ------------------------------------------------------------------------------

## Why nobody shoots there now ("" = all is clear).
func in_the_way(e: CastleEngine, to: Vector2) -> String:
	var from := e.at()
	var over := to + (to - from).normalized() * 3.0
	var king := _sim.harbour.ship
	if king:
		var pose := king.pose(_sim.tick)
		if Geometry2D.get_closest_point_to_segment(Vector2(pose.x, pose.y), from, over).distance_to(Vector2(pose.x, pose.y)) < 18.0:
			return "Tam płynie statek!"
	for boat: Boat in _sim.fleet.boats.values():
		if boat.phase == Boat.Phase.AWAY:
			continue
		var pose := boat.pose(_sim.tick)
		if Geometry2D.get_closest_point_to_segment(Vector2(pose.x, pose.y), from, over).distance_to(Vector2(pose.x, pose.y)) < _sim.fleet.def_of(boat.kind).half_long + 5.0:
			return "Tam płynie statek!"
	if not _quiet_ground(from, to, CastleEngine.REACH[e.kind] + CastleEngine.SPREAD[e.kind] + 3.0):
		return "Tam ktoś mieszka!"
	for c: Citizen in _sim.population.citizens.values():
		if c.outside() and (c.cell >= 0 or c.walk):
			var cell := _sim.routine.cell_now(c)
			if cell >= 0 and Walk.centre(cell, _sim.region.size).distance_to(to) < 9.0:
				return "Tam są ludzie!"
	return ""


## No house, road, field or wall where it falls, and no house on the way there.
func _quiet_ground(from: Vector2, to: Vector2, reach: float) -> bool:
	var map := _sim.region
	var r := ceili(reach)
	for z: int in range(-r, r + 1):
		for x: int in range(-r, r + 1):
			var p := Vector2i(floori(to.x) + x, floori(to.y) + z)
			if Vector2(x, z).length() > reach or not map.in_bounds(p.x, p.y):
				continue
			var cell := map.index(p.x, p.y)
			if _sim.buildings.occupancy[cell] != 0 or _sim.roads.has(cell) or _sim.buildings.fields[cell] != 0 or _sim.gardens.cells.has(cell):
				return false
	var steps := ceili(from.distance_to(to) / 2.0)
	for i: int in range(1, steps):
		var p := from.lerp(to, float(i) / steps)
		if map.in_bounds(floori(p.x), floori(p.y)) and _sim.buildings.occupancy[map.index(floori(p.x), floori(p.y))] > 0:
			return false
	for tent: int in _sim.routine.tents.values():
		if Walk.centre(tent, map.size).distance_to(to) < 12.0:
			return false
	return true


func free_for_governor(e: CastleEngine) -> bool:
	return e.phase == CastleEngine.Phase.READY and e.work == null


## direction and distance as the governor aims. False = it stays loaded.
func governor_shoots(id: int, direction: float, far: float) -> bool:
	var e: CastleEngine = list.get(id)
	if e == null or not free_for_governor(e):
		return false
	var aim := e.within(direction, far)
	var to := e.at() + Vector2(sin(aim.x), cos(aim.x)) * aim.y
	if in_the_way(e, to) != "":
		return false
	if e.kind == CastleEngine.Kind.CANNON:
		if e.charges == 0:
			if _sim.stockpile.amount(POWDER) == 0 and not _sim.setup.free_building:
				_sim.events.command_failed.emit("Brakuje prochu. Działo bez prochu to tylko bardzo ciężka ławka")
				return false
			if not _sim.setup.free_building:
				_sim.stockpile.add(POWDER, -1)
			e.charges = CHARGES
		e.charges -= 1
	_shoot(e, to, true, false)
	return true


func _shoot(e: CastleEngine, to: Vector2, governor: bool, dry: bool) -> void:
	var s := CastleEngine.Shot.new()
	s.tick = _sim.tick
	s.to = to
	s.governor = governor
	s.dry = dry
	e.count += 1
	s.cheese = e.kind == CastleEngine.Kind.TREBUCHET and e.count % EVERY_CHEESE == 5
	s.landed = dry
	e.shots.append(s)
	if e.shots.size() > KEPT:
		e.shots.pop_front()
	if s.cheese:
		_once(&"flying_cheese")


func _land(e: CastleEngine, s: CastleEngine.Shot) -> void:
	s.landed = true
	for i: int in e.under(s):
		e.targets[i][3] = _sim.tick
		if s.governor:
			hits += 1
			_once(&"first_engine_hit", [e.title()])
		else:
			crew_hits += 1


# --- targets ------------------------------------------------------------------------------------------------

func _fit_for(p: Vector2, what: int) -> bool:
	var r := FREE + (2 if what == CastleEngine.Target.RAFT else 0)
	var map := _sim.region
	if what != CastleEngine.Target.DUMMY:
		for i: int in 8:
			if not _wet(p + Vector2.from_angle(i * TAU / 8.0) * r):
				return false
		return _wet(p) and _far_from_decks(p)
	var at := Vector2i(floori(p.x), floori(p.y))
	if at.x < 4 or at.y < 4 or at.x > map.size - 5 or at.y > map.size - 5:
		return false
	for z: int in range(-1, 2):
		for x: int in range(-1, 2):
			var cell := map.index(at.x + x, at.y + z)
			if map.terrain[cell] == RegionMap.WATER or map.has_tree(cell) or map.is_crag(cell) or _sim.moats.has(cell) or _sim.moats.stakes.has(cell) or not _sim.paths.can_stand(at.x + x, at.y + z):
				return false
	return not _sim.walls.inside(map.index(at.x, at.y))


func _far_from_decks(p: Vector2) -> bool:
	var map := _sim.region
	for i: int in 12:
		for far: float in [QUIET * 0.5, QUIET]:
			var q := p + Vector2.from_angle(i * TAU / 12.0) * far
			if map.in_bounds(floori(q.x), floori(q.y)):
				var cell := map.index(floori(q.x), floori(q.y))
				if _sim.roads.has(cell) or _sim.buildings.occupancy[cell] > 0:
					return false
	for boat: Boat in _sim.fleet.boats.values():
		if boat.has_place and (Vector2(boat.place.x, boat.place.y) / 100.0).distance_to(p) < 20.0:
			return false
	return true


## Three of them before it: on the water if it can, else on a meadow. None where it would be dangerous.
func _lay_targets(e: CastleEngine) -> void:
	e.targets.clear()
	var wants: Array[int] = [CastleEngine.Target.RAFT, CastleEngine.Target.BARREL, CastleEngine.Target.BARREL]
	for wet: bool in [true, false]:
		for what: int in wants if wet else [CastleEngine.Target.DUMMY, CastleEngine.Target.DUMMY, CastleEngine.Target.DUMMY] as Array[int]:
			var p := _place_for(e, what)
			if p != Vector2.INF:
				e.targets.append([p.x, p.y, what, -1])
		if e.targets.size() > 1:
			return


func _place_for(e: CastleEngine, what: int) -> Vector2:
	var near_ := CastleEngine.NEAR[e.kind] + 4.0
	var far := minf(CastleEngine.FAR[e.kind] - 4.0, near_ + 44.0)
	var n := e.targets.size()
	for k: int in 40:
		var h := absi(hash(Vector4i(e.spot.x, e.spot.y, k, n + e.turn * 8)))
		var aside := ((h & 255) / 255.0 * 2.0 - 1.0) * minf(CastleEngine.ASIDE[e.kind] * 0.85, 0.2 + k * 0.03)
		var d := lerpf(near_, far, ((h >> 8) & 255) / 255.0 * minf(1.0, 0.35 + k * 0.03))
		var p := e.at() + Vector2(sin(e.yaw() + aside), cos(e.yaw() + aside)) * d
		if not _fit_for(p, what) or not _quiet_ground(e.at(), p, CastleEngine.REACH[e.kind] + CastleEngine.SPREAD[e.kind] + 5.0):
			continue
		if e.targets.any(func(t: Array) -> bool: return Vector2(t[0], t[1]).distance_to(p) < 8.0) or _others(e, p):
			continue
		return p
	return Vector2.INF


func _others(e: CastleEngine, p: Vector2) -> bool:
	for other: CastleEngine in list.values():
		if other.id != e.id:
			for t: Array in other.targets:
				if Vector2(t[0], t[1]).distance_to(p) < 6.0:
					return true
	return false


## Something may have been built there since.
func _check_targets(e: CastleEngine) -> void:
	for i: int in e.targets.size():
		if not _fit_for(e.target(i), e.targets[i][2]) or not _quiet_ground(e.at(), e.target(i), CastleEngine.REACH[e.kind] + CastleEngine.SPREAD[e.kind] + 5.0):
			_lay_targets(e)
			version += 1
			return
	if e.targets.is_empty():
		_lay_targets(e)
		version += 1 if not e.targets.is_empty() else 0


# --- the way up ---------------------------------------------------------------------------------------------

func way_of(e: CastleEngine) -> Way:
	var key := hash([_sim.walls.version, _sim.roads.version, _sim.buildings.version])
	if key != _ways_key:
		_ways_key = key
		_ways.clear()
	if not _ways.has(e.id):
		_ways[e.id] = _find_way(e)
	return _ways[e.id]


func _ground(cell: int) -> float:
	return _sim.roads.height_m(cell % _sim.region.size, floori(float(cell) / _sim.region.size))


func _open(cell: int) -> bool:
	return not _sim.walls.has(cell) and _sim.paths.can_stand(cell % _sim.region.size, floori(float(cell) / _sim.region.size)) and not _sim.paths.is_water(cell) and not _sim.moats.dig.has(cell)


func _find_way(e: CastleEngine) -> Way:
	# from the engine down, turned round at the end
	var down := Way.new()
	down.add(Vector3(e.at().x, e.height(), e.at().y))
	var tower := _sim.walls.towers.at(e.at())
	var start := _sim.region.index(floori(e.at().x), floori(e.at().y))
	if tower and not tower.solid():
		var hatch := tower.place(tower.trapdoor())
		down.add(Vector3(hatch.x, e.height(), hatch.y))
		if tower.gate >= 0:
			return _through_door(down, tower, hatch)
		var room := tower.middle()
		down.add(Vector3(hatch.x, tower.floor_cm / 100.0, hatch.y), 2)
		start = _sim.region.index(floori(room.x), floori(room.y))
	var from: Dictionary[int, int] = {start: -1}
	var queue: Array[int] = [start]
	var ladder := -1
	var ladder_side := Vector2i.ZERO
	var i := 0
	while i < queue.size() and i < 500:
		var cell := queue[i]
		i += 1
		var at := Walk.centre(cell, _sim.region.size)
		var t := _sim.walls.towers.at(at)
		if t and not t.solid() and t.gate >= 0:
			_walk_down(down, from, cell)
			var hatch := t.place(t.hatch())
			down.add(Vector3(hatch.x, t.floor_cm / 100.0, hatch.y))
			return _through_door(down, t, hatch)
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var next := _sim.walls._next(cell, d)
			if next < 0 or from.has(next):
				continue
			if _sim.walls.has_walkway(next) and absi(_sim.walls.tops[next] - _sim.walls.tops[cell]) <= 80:
				from[next] = cell
				queue.append(next)
			elif not _sim.walls.has(next) and _open(next):
				if _sim.walls.cells[cell] == WallSystem.Kind.STAIRS and _sim.walls.tops[cell] / 100.0 - _ground(next) < 1.1:
					_walk_down(down, from, cell)
					return _ends_at(down, next)
				if (ladder < 0 or _sim.walls.inside(next) and not _sim.walls.inside(_sim.walls._next(ladder, ladder_side))) and not t:
					ladder = cell
					ladder_side = d
	if ladder < 0:
		return null
	_walk_down(down, from, ladder)
	var mid := Walk.centre(ladder, _sim.region.size)
	var foot := _sim.walls._next(ladder, ladder_side)
	var top := mid + Vector2(ladder_side) * 0.42
	var low := mid + Vector2(ladder_side) * 1.05
	down.add(Vector3(top.x, _sim.walls.tops[ladder] / 100.0, top.y))
	down.add(Vector3(low.x, _ground(foot), low.y), 1)
	return _ends_at(down, foot)


func _walk_down(down: Way, from: Dictionary[int, int], cell: int) -> void:
	var cells: Array[int] = []
	while cell >= 0:
		cells.append(cell)
		cell = from[cell]
	cells.reverse()
	for i: int in range(1, cells.size()):
		var p := Walk.centre(cells[i], _sim.region.size)
		down.add(Vector3(p.x, _sim.walls.tops[cells[i]] / 100.0, p.y))


func _through_door(down: Way, t: CastleTower, hatch: Vector2) -> Way:
	var step := t.step_of_gate()
	var foot := _sim.region.index(floori(step.x), floori(step.y))
	if not _open(foot):
		foot = _sim.paths.nearest_free(floori(step.x), floori(step.y), 3)
		if foot < 0:
			return null
	var y := _ground(foot)
	down.add(Vector3(hatch.x, y, hatch.y), 2)
	down.add(Vector3(step.x, y, step.y), 2)
	return _ends_at(down, foot)


func _ends_at(down: Way, foot: int) -> Way:
	var p := Walk.centre(foot, _sim.region.size)
	down.add(Vector3(p.x, _ground(foot), p.y))
	var up := Way.new()
	up.foot = foot
	for i: int in down.points.size():
		var k := down.points.size() - 1 - i
		up.add(down.points[k], down.parts[k + 1] if i > 0 else 0)
	return up


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	if list.is_empty():
		if not jobs.is_empty():
			jobs.clear()
		return
	for e: CastleEngine in list.values():
		for s: CastleEngine.Shot in e.shots:
			if not s.landed and _sim.tick >= e.lands(s):
				_land(e, s)
		if e.work:
			_step_work(e)
	if _sim.tick % 10 == 5:
		_look_after()
	if _walls_version != _sim.walls.version:
		_walls_version = _sim.walls.version
		_settle()


## The stone under them may be gone, or higher now.
func _settle() -> void:
	for id: int in list.keys():
		var e := list[id]
		var level := stone(e.at())
		if level < 0 or not _fits(e.at(), CastleEngine.ROOM[e.kind] - 0.05, level):
			remove(id)
			_sim.events.command_failed.emit("%s straciła podłogę. Ludzie znieśli ją do magazynu" % e.title() if e.kind in [CastleEngine.Kind.BALLISTA, CastleEngine.Kind.MANGONEL] else "%s: nie ma już na czym stać, trafia do magazynu" % e.title())
		elif level != e.floor_cm:
			e.floor_cm = level
			version += 1


func _may_begin() -> bool:
	return _sim.logistics.working_hours() and _sim.calendar.minute_of_day(_sim.tick) < _sim.balance.work_end_minute - LAST


func _look_after() -> void:
	for id: int in jobs.keys():
		var c: Citizen = _sim.population.citizens.get(id)
		if c == null or c.act != Citizen.Act.ENGINE:
			_drop(id)
	var busy := 0
	for e: CastleEngine in list.values():
		if e.work:
			busy += 1
		for t: Array in e.targets:
			if int(t[3]) >= 0 and _sim.tick - int(t[3]) > BACK:
				t[3] = -1
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	@warning_ignore("integer_division")
	var day := _sim.tick / 1440
	for e: CastleEngine in list.values():
		if e.phase == CastleEngine.Phase.WAITS:
			_pay(e)
		if e.work or e.id == manned or busy >= AT_ONCE or not _may_begin():
			continue
		if e.phase == CastleEngine.Phase.BUILDS:
			e.work = CastleEngine.Work.new()
			e.work.since = _sim.tick
			busy += 1
		elif e.phase == CastleEngine.Phase.READY and e.last_day != day and minute >= FROM + (e.id * 37) % 90 and minute < UNTIL and not _sim.weather.raining() and _sim.workforce.unemployed() >= CastleEngine.CREW[e.kind]:
			_begin_drill(e, false)
			busy += 1


func _begin_drill(e: CastleEngine, called: bool) -> void:
	_check_targets(e)
	e.work = CastleEngine.Work.new()
	e.work.drill = true
	e.work.called = called
	e.work.since = _sim.tick
	@warning_ignore("integer_division")
	e.last_day = _sim.tick / 1440


static func need(e: CastleEngine) -> int:
	return CastleEngine.CREW[e.kind] if e.work and e.work.drill else 2


## Who is up there.
func present(e: CastleEngine) -> int:
	var n := 0
	var way := way_of(e)
	for id: int in e.work.crew:
		var j: Job = jobs.get(id)
		if j and j.engine == e.id and j.came >= 0 and way and _sim.tick >= j.came + way.ticks():
			n += 1
	return n


func _step_work(e: CastleEngine) -> void:
	var w := e.work
	var there := present(e)
	if w.start < 0:
		if there >= need(e) or there > 0 and _first(e) >= 0 and _sim.tick - _first(e) > PATIENCE + way_of(e).ticks():
			w.start = _sim.tick
			if w.drill and e.kind == CastleEngine.Kind.CANNON and not _sim.setup.free_building:
				# what is needed for salutes stays
				w.dry = _sim.stockpile.amount(POWDER) <= (0 if w.called else SPARED)
				if not w.dry:
					_sim.stockpile.add(POWDER, -1)
		elif w.drill and there == 0 and _sim.tick - w.since > CALLED_OFF:
			if w.called:
				_sim.events.command_failed.emit("%s: na ćwiczenia nikt nie przyszedł. Wszyscy mają ręce pełne roboty" % e.title())
			e.work = null
		return
	if not w.drill:
		e.built += there
		if e.built >= CastleEngine.BUILD[e.kind] * 2:
			e.phase = CastleEngine.Phase.READY
			e.work = null
			version += 1
		elif there == 0 and not _sim.logistics.working_hours():
			e.work = null
		return
	var t := _sim.tick - w.start
	var every := CastleEngine.ROUND[e.kind]
	if there == 0 or t >= every * CastleEngine.SHOTS + CHEER:
		e.drills += 1 if there > 0 else 0
		e.work = null
		return
	@warning_ignore("integer_division")
	var k := t / every
	if k < CastleEngine.SHOTS and t % every == every - CastleEngine.AFTER:
		_crew_shoots(e, k)


func _first(e: CastleEngine) -> int:
	var out := -1
	for id: int in e.work.crew:
		var j: Job = jobs.get(id)
		if j and j.came >= 0:
			out = j.came if out < 0 else mini(out, j.came)
	return out


## The more they have practised, the better they are.
func _crew_shoots(e: CastleEngine, k: int) -> void:
	var goal := -1
	for i: int in e.targets.size():
		var j := (i + k) % e.targets.size()
		if e.stands(j):
			goal = j
			break
	var h := absi(hash(Vector3i(_sim.tick, e.id, k)))
	if e.work.dry or goal < 0:
		_shoot(e, e.at() + e.way() * CastleEngine.NEAR[e.kind], false, true)
		return
	var to := e.target(goal)
	if (h & 1023) / 1023.0 > skill(e):
		to += Vector2.from_angle(((h >> 10) & 255) / 255.0 * TAU) * lerpf(3.0, 5.5, ((h >> 18) & 255) / 255.0)
	_shoot(e, to, false, in_the_way(e, to) != "")


static func skill(e: CastleEngine) -> float:
	return 0.4 + 0.07 * mini(e.drills, 7)


# --- those who do it ----------------------------------------------------------------------------------------

## Somebody with time to spare goes up. False = not now.
func set_out(c: Citizen) -> bool:
	if list.is_empty() or jobs.has(c.id) or c.stage == Citizen.Stage.CHILD or not _may_begin():
		return false
	if c.wood or c.basket or c.bundle or c.errand != &"":
		return false
	for e: CastleEngine in list.values():
		if e.work == null or e.work.start >= 0 and e.work.drill or e.work.crew.size() >= need(e):
			continue
		var way := way_of(e)
		if way == null or way.foot != c.cell and _sim.paths.route(c.cell, way.foot).is_empty():
			continue
		var j := Job.new()
		j.engine = e.id
		j.rank = e.work.crew.size()
		e.work.crew.append(c.id)
		jobs[c.id] = j
		return go_on(c)
	return false


func _drop(id: int) -> void:
	var e: CastleEngine = list.get(jobs[id].engine) if jobs.has(id) else null
	if e and e.work and e.work.start < 0:
		e.work.crew.erase(id)
		for i: int in e.work.crew.size():
			if jobs.has(e.work.crew[i]):
				jobs[e.work.crew[i]].rank = i
	jobs.erase(id)


## The next thing somebody does who goes up, works there or comes down. False when they are done.
func go_on(c: Citizen) -> bool:
	var j := jobs[c.id]
	var e: CastleEngine = list.get(j.engine)
	var way := way_of(e) if e else null
	if way == null:
		_drop(c.id)
		return false
	var busy := e.work != null and c.id in e.work.crew
	if j.came < 0:
		if not busy:
			_drop(c.id)
			return false
		if c.cell != way.foot:
			_sim.routine.stay(c, Citizen.Act.ENGINE, way.foot, 1, 0)
			if c.walk:
				return true
		j.came = _sim.tick
	if busy and not e.work.drill and not _sim.logistics.working_hours():
		e.work.crew.erase(c.id)
		busy = false
	if not busy and j.leaves < 0:
		# also from half the way up
		j.leaves = _sim.tick - maxi(way.ticks() - (_sim.tick - j.came), 0)
	if j.leaves >= 0 and _sim.tick >= j.leaves + way.ticks():
		_drop(c.id)
		return false
	_sim.routine.stay(c, Citizen.Act.ENGINE, c.cell, mini(j.leaves + way.ticks() - _sim.tick, 4) if j.leaves >= 0 else 4, 0)
	return true


## How far along the way up somebody is (m), for the eye.
func climbed(j: Job, way: Way, time: float) -> float:
	if j.came < 0:
		return 0.0
	return clampf((time - j.came) * PACE if j.leaves < 0 else way.long - (time - j.leaves) * PACE, 0.0, way.long)


func _once(kind: StringName, args: Array[String] = []) -> void:
	if not _told.has(kind):
		_told[kind] = true
		_sim.chronicle.add(kind, args)


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	if list.is_empty() and _told.is_empty():
		return {}
	var engines: Array = []
	for e: CastleEngine in list.values():
		engines.append(e.to_array())
	var people: Array = []
	for id: int in jobs:
		people.append([id, jobs[id].engine, jobs[id].rank, jobs[id].came, jobs[id].leaves])
	return {"list": engines, "jobs": people, "next": _next_id, "hits": hits, "crew_hits": crew_hits, "told": _told.keys()}


func from_dict(d: Dictionary) -> void:
	list.clear()
	jobs.clear()
	_ways.clear()
	_told.clear()
	for a: Array in d.get("list", []):
		var e := CastleEngine.from_array(a)
		list[e.id] = e
	for a: Array in d.get("jobs", []):
		var j := Job.new()
		j.engine = int(a[1])
		j.rank = int(a[2])
		j.came = int(a[3])
		j.leaves = int(a[4])
		jobs[int(a[0])] = j
	_next_id = int(d.get("next", 1))
	hits = int(d.get("hits", 0))
	crew_hits = int(d.get("crew_hits", 0))
	for kind: Variant in d.get("told", []):
		_told[StringName(kind)] = true
	version += 1
	_walls_version = _sim.walls.version
