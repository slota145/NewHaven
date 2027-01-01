class_name CastleTowers
extends RefCounted
## The towers of the castle (`WallSystem.towers`). Their cells are walls of the kind TOWER: the walkway goes on through
## them. A tower put into a wall keeps in mind what stood there, and gives it back when it is taken down.
## Another tower drawn over one that stands changes it.

const PROBLEM := RoadSystem.Problem
const Kind := WallSystem.Kind
## How near the finger a tower jumps into a wall, and onto a tower that stands there (cells).
const SNAP := 4
const NEAR := 3.0

var list: Dictionary[int, CastleTower] = {}
## Cell -> number of its tower.
var of: Dictionary[int, int] = {}
var _next_id := 1
var _sim: Simulation
var _walls: WallSystem


func _init(sim: Simulation, walls: WallSystem) -> void:
	_sim = sim
	_walls = walls


func at_cell(cell: int) -> CastleTower:
	return list.get(of.get(cell, 0))


## The highest point over a cell of the castle whose walkway lies so high (m).
func peak(cell: int, walkway: float) -> float:
	var t := at_cell(cell)
	if t == null:
		return walkway
	return t.top_cm() / 100.0 + (0.0 if t.solid() or t.top == CastleTower.Top.BATTLEMENTS else 4.5)


## The tower whose outline holds the place (null = none).
func at(p: Vector2, margin := 0.0) -> CastleTower:
	for t: CastleTower in list.values():
		if t.middle().distance_squared_to(p) < 64.0 and t.depth(p) > -margin:
			return t
	return null


## What a tower there would be. turn: -1 = the way that suits the place.
func plan(finger: Vector2i, shape: int, storeys: int, top: int, turn := -1) -> RoadPlan:
	var map := _sim.region
	var p := RoadPlan.new()
	p.from = finger.clamp(Vector2i.ZERO, Vector2i.ONE * (map.size - 1))
	p.to = p.from
	var t := CastleTower.new()
	p.tower = t
	t.shape = shape as CastleTower.Shape
	t.storeys = clampi(storeys, 1, CastleTower.MOST)
	t.top = top as CastleTower.Top
	var old := _near(Vector2(p.from) + Vector2(0.5, 0.5))
	if old:
		t.id = old.id
		t.at = old.at
		t.deep = old.deep
	else:
		_snap(t, p.from)
	t.turn = turn if turn >= 0 else _best_turn(t)
	t.lay_out()
	t.cells = _cells_of(t)
	t.floor_cm = _floor(t)
	p.area = Rect2i(Vector2i(t.middle()), Vector2i.ONE)
	var ground := 100000
	for cell: int in t.cells:
		p.cells[cell] = Kind.TOWER
		p.decks[cell] = t.top_cm()
		ground = mini(ground, _walls._ground(cell))
		if not _fits(cell, old, p):
			p.blocked.append(cell)
	if t.cells.size() < 20:
		p.problem = PROBLEM.NO_ROOM
	p.cost = t.cost(ground)
	if old:
		var had := old.cost(ground)
		for good: StringName in had:
			if p.cost.has(good):
				p.cost[good] = maxi(p.cost[good] - had[good], 0)
				if p.cost[good] == 0:
					p.cost.erase(good)
		if old.shape == t.shape and old.storeys == t.storeys and old.top == t.top and old.turn == t.turn:
			p.problem = PROBLEM.NOTHING
	if not _walls.allowed(Kind.TOWER):
		p.problem = PROBLEM.PRIVILEGE
	elif p.problem == PROBLEM.NONE:
		if p.shortened:
			p.problem = PROBLEM.TOO_DEEP
		elif not p.blocked.is_empty():
			p.problem = PROBLEM.NO_ROOM
		elif not _sim.setup.free_building and not _sim.stockpile.has_all(p.cost):
			p.problem = PROBLEM.COST
	return p


func _near(p: Vector2) -> CastleTower:
	var best: CastleTower = null
	for t: CastleTower in list.values():
		if t.middle().distance_to(p) < NEAR and (best == null or t.middle().distance_to(p) < best.middle().distance_to(p)):
			best = t
	return best


func _fits(cell: int, old: CastleTower, p: RoadPlan) -> bool:
	var map := _sim.region
	if of.has(cell):
		return old != null and of[cell] == old.id
	if _sim.roads.has(cell) or cell == _sim.routine.campfire or map.is_crag(cell) or _sim.buildings.occupancy[cell] != 0 and not _walls.has(cell):
		return false
	@warning_ignore("integer_division")
	var at_ := Vector2i(cell % map.size, cell / map.size)
	if map.is_water(at_.x, at_.y):
		var deep := map.water_level_m() - map.height_m(at_.x, at_.y)
		p.depth = maxf(p.depth, deep)
		if deep > _sim.roads.harbour_depth():
			p.shortened = true
			return false
		if _sim.harbour.reserved.has(cell) or _sim.fleet.occupied.has(cell):
			p.problem = PROBLEM.SHIP
	return true


func _cells_of(t: CastleTower) -> Array[int]:
	var out: Array[int] = []
	var map := _sim.region
	var c := Vector2i(t.middle())
	for z: int in range(c.y - 7, c.y + 8):
		for x: int in range(c.x - 7, c.x + 8):
			if map.in_bounds(x, z) and t.depth(Vector2(x + 0.5, z + 0.5)) > -CastleTower.RIM:
				out.append(map.index(x, z))
	return out


func _stone(x: int, z: int) -> bool:
	return _sim.region.in_bounds(x, z) and _walls.cells.get(_sim.region.index(x, z), 0) in [Kind.LOW, Kind.HIGH, Kind.TOWER]


## Into the middle line of a wall near the finger, rather at its bend or its end.
func _snap(t: CastleTower, finger: Vector2i) -> void:
	t.at = finger * 2 + Vector2i.ONE
	var best := INF
	# walls of three metres have their middle in a cell, those of two between cells
	for wide: int in [3, 2]:
		if best < INF:
			return
		for dz: int in range(-SNAP, SNAP + 1):
			for dx: int in range(-SNAP, SNAP + 1):
				var c := finger + Vector2i(dx, dz)
				var full := true
				for z: int in wide:
					for x: int in wide:
						full = full and _stone(c.x - 1 + x, c.y - 1 + z)
				if not full:
					continue
				var spot := c * 2 + (Vector2i.ONE if wide == 3 else Vector2i.ZERO)
				var score := (Vector2(spot) * 0.5).distance_to(Vector2(finger) + Vector2(0.5, 0.5))
				var ways := _ways(Vector2(spot) * 0.5, 6.0)
				if not (ways.size() == 2 and ways[0].dot(ways[1]) < -0.9):
					score -= 2.5 if ways.size() > 1 else 0.5
				if score < best:
					best = score
					t.at = spot
					t.deep = wide


## The directions in which walls lead away from there.
func _ways(from: Vector2, far: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i: int in 8:
		var d := Vector2.from_angle(i * PI / 4.0)
		var q := from + d * far
		var near := from + d * far * 0.75
		if _stone(floori(q.x), floori(q.y)) and _stone(floori(near.x), floori(near.y)):
			out.append(d)
	return out


## The front away from the walls and out of the castle; a square tower stands along its walls.
func _best_turn(t: CastleTower) -> int:
	var ways := _ways(t.middle(), 6.0)
	var slant := 0
	for w: Vector2 in ways:
		slant += 1 if absf(w.x * w.y) > 0.1 else -1
	var fire := _sim.routine.campfire
	var home := Walk.centre(fire, _sim.region.size) if fire >= 0 else Vector2.ONE * _sim.region.size * 0.5
	var away := (t.middle() - home).normalized()
	var best := 0
	var most := -INF
	for i: int in 8:
		if t.shape in [CastleTower.Shape.SQUARE, CastleTower.Shape.OCTAGON] and i % 2 != int(slant > 0 and t.shape == CastleTower.Shape.SQUARE):
			continue
		var d := Vector2.from_angle(i * PI / 4.0)
		var worth := 0.3 * d.dot(away)
		for w: Vector2 in ways:
			worth -= 2.0 * maxf(d.dot(w) + 0.2, 0.0)
		for far: float in [5.0, 8.0]:
			worth += _within(t.middle() - d * far) - _within(t.middle() + d * far)
		if worth > most:
			most = worth
			best = i
	return best


func _within(p: Vector2) -> float:
	var map := _sim.region
	return 1.0 if map.in_bounds(floori(p.x), floori(p.y)) and _walls.inside(map.index(floori(p.x), floori(p.y))) else 0.0


## The walls that touch it.
func _beside(t: CastleTower) -> Array[int]:
	var out: Array[int] = []
	var own: Dictionary[int, bool] = {}
	for cell: int in t.cells:
		own[cell] = true
	for cell: int in t.cells:
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var next := _walls._next(cell, d)
			if next >= 0 and not own.has(next) and _walls.cells.get(next, 0) in [Kind.LOW, Kind.HIGH] and next not in out:
				out.append(next)
	return out


## Level with the highest walkway that runs into it.
func _floor(t: CastleTower) -> int:
	var h := -100000
	for cell: int in _beside(t):
		h = maxi(h, _walls.bases[cell])
	if h == -100000:
		for cell: int in t.cells:
			h = maxi(h, _walls._even(cell) + CastleTower.ALONE)
	return h


# --- building ----------------------------------------------------------------------------------------------

func build(finger: Vector2i, shape: int, storeys: int, top: int, turn := -1) -> bool:
	var p := plan(finger, shape, storeys, top, turn)
	if p.problem != PROBLEM.NONE:
		_sim.events.command_failed.emit(RoadSystem.PROBLEM_TEXT[p.problem])
		return false
	if not _sim.setup.free_building:
		_sim.stockpile.take_all(p.cost)
	var t := p.tower
	var changed: Dictionary[int, bool] = {}
	if t.id:
		take_down(list[t.id], changed)
	else:
		t.id = _next_id
		_next_id += 1
	var size := _sim.region.size
	var trees := PackedInt32Array()
	for cell: int in t.cells:
		changed[cell] = true
		if _walls.cells.has(cell):
			t.under[cell] = [_walls.cells[cell], _walls.bases[cell]]
		@warning_ignore("integer_division")
		var at_ := Vector2i(cell % size, cell / size)
		trees.append_array(_sim.region.remove_trees_in(Rect2i(at_ - Vector2i.ONE, Vector2i.ONE * 3).intersection(Rect2i(0, 0, size, size))))
	_stand(t)
	_walls.finish(changed, trees)
	return true


## The cells become those of the tower.
func _stand(t: CastleTower) -> void:
	list[t.id] = t
	for cell: int in t.cells:
		of[cell] = t.id
		_walls.cells[cell] = Kind.TOWER
		_walls.tops[cell] = t.floor_cm
		_walls.bases[cell] = t.floor_cm
		_walls.mark(cell)


## The tower goes, and the walls it stood in are there again, but not on these cells.
func take_down(t: CastleTower, changed: Dictionary[int, bool], without: Dictionary[int, bool] = {}) -> void:
	list.erase(t.id)
	for cell: int in t.cells:
		of.erase(cell)
		changed[cell] = true
		if t.under.has(cell) and not without.has(cell):
			_walls.cells[cell] = t.under[cell][0]
			_walls.tops[cell] = t.under[cell][1]
			_walls.bases[cell] = t.under[cell][1]
		else:
			_walls.cells.erase(cell)
			_walls.tops.erase(cell)
			_walls.bases.erase(cell)
		_walls.mark(cell)


func refund(t: CastleTower) -> Dictionary[StringName, int]:
	var ground := 100000
	for cell: int in t.cells:
		ground = mini(ground, _walls._ground(cell))
	var out := t.cost(ground)
	for good: StringName in out:
		@warning_ignore("integer_division")
		out[good] = out[good] / 2
	return out


## Before the walls find their stairs: the rooms are level with the walkways.
func settle(changed: Dictionary[int, bool]) -> void:
	for t: CastleTower in list.values():
		var h := _floor(t)
		if h == t.floor_cm:
			continue
		t.floor_cm = h
		for cell: int in t.cells:
			_walls.tops[cell] = h
			_walls.bases[cell] = h
			changed[cell] = true


## After it: a doorway where each walkway runs in, and the door at the ground.
func open_doors() -> void:
	for t: CastleTower in list.values():
		t.doors.clear()
		t.gate = -1
		if t.solid():
			continue
		var size := _sim.region.size
		var left := _beside(t)
		while not left.is_empty():
			# one walkway: cells that touch one another
			var group: Array[int] = [left.pop_back()]
			var i := 0
			var sum := Vector2.ZERO
			while i < group.size():
				sum += Walk.centre(group[i], size)
				for k: int in range(left.size() - 1, -1, -1):
					if Walk.centre(left[k], size).distance_to(Walk.centre(group[i], size)) < 1.6:
						group.append(left[k])
						left.remove_at(k)
				i += 1
			if absi(_walls.tops[group[0]] - t.floor_cm) <= 80:
				var door := _nearest(t, sum / group.size())
				if door >= 0 and door not in t.doors:
					t.doors.append(door)
		var best := -INF
		for k: int in t.pieces.size():
			var piece := t.pieces[k]
			var q := piece.mid() + piece.out * 0.9
			if not _ground_free(floori(q.x), floori(q.y)):
				continue
			var edge := (piece.a.distance_to(t.corners[piece.side]) - piece.b.distance_to(t.corners[(piece.side + 1) % t.corners.size()]))
			var worth := -piece.out.dot(t.front()) * 4.0 - absf(edge) * 0.2
			if worth > best:
				best = worth
				t.gate = k


func _ground_free(x: int, z: int) -> bool:
	var map := _sim.region
	return map.in_bounds(x, z) and not map.is_water(x, z) and not map.is_crag(map.index(x, z)) and _sim.buildings.occupancy[map.index(x, z)] == 0


func _nearest(t: CastleTower, p: Vector2) -> int:
	var best := -1
	for i: int in t.pieces.size():
		if not t.is_back(t.pieces[i]) and (best < 0 or t.pieces[i].mid().distance_to(p) < t.pieces[best].mid().distance_to(p)):
			best = i
	return best


func to_array() -> Array:
	return list.values().map(func(t: CastleTower) -> Array: return t.to_array())


## After the walls, which hold the cells of the towers as well.
func from_array(saved: Array) -> void:
	list.clear()
	of.clear()
	_next_id = 1
	for one: Array in saved:
		var t := CastleTower.from_array(one)
		t.lay_out()
		t.cells = _cells_of(t)
		_stand(t)
		_next_id = maxi(_next_id, t.id + 1)
	open_doors()
