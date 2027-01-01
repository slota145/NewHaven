class_name CastleTowers
extends RefCounted
## The towers of the castle (`WallSystem.towers`). Their cells are walls of the kind TOWER: the walkway goes on through
## them. A tower put into a wall keeps in mind what stood there, and gives it back when it is taken down.
## Another tower drawn over one that stands changes it.

## A small door through a wall, for people only.
class Postern:
	## The cell at its outer face, and the way out.
	var cell := 0
	var out := Vector2i.ZERO
	var cells: Array[int] = []


const PROBLEM := RoadSystem.Problem
const Form := CastleTower.Form
const Shape := CastleTower.Shape
## The parts beside the middle of a gate: how far to the side (half metres).
const TWIN_AT := 11
const WATER_AT := 21
const Kind := WallSystem.Kind
## How near the finger a tower jumps into a wall, and onto a tower that stands there (cells).
const SNAP := 4
const NEAR := 3.0

var list: Dictionary[int, CastleTower] = {}
## Cell -> number of its tower.
var of: Dictionary[int, int] = {}
## Roads that belong to gates and posterns: nobody takes them away by themselves. Cells under a drawbridge, and those of
## a postern, too narrow for a cart. The open water of water gates.
var owned: Dictionary[int, bool] = {}
var spans: Dictionary[int, bool] = {}
var narrow: Dictionary[int, bool] = {}
var opening: Dictionary[int, bool] = {}
var posterns: Array[Postern] = []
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
		if t.shape != Shape.CHAIN and t.middle().distance_squared_to(p) < 64.0 and t.depth(p) > -margin:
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
		if not _fits(cell, [old.id] if old else [], p):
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
		if t.form == Form.TOWER and t.middle().distance_to(p) < NEAR and (best == null or t.middle().distance_to(p) < best.middle().distance_to(p)):
			best = t
	return best


func _fits(cell: int, old: Array, p: RoadPlan, over_roads := false) -> bool:
	var map := _sim.region
	if of.has(cell):
		return of[cell] in old
	if opening.has(cell) and not _walls.cells.has(cell) and not old.any(func(id: int) -> bool: return list[id].shape == Shape.CHAIN and cell in list[id].cells):
		return false
	if _sim.roads.has(cell) and not (over_roads and _sim.roads.kinds[cell] <= RoadSystem.Kind.PLANKS and (not owned.has(cell) or old.any(func(id: int) -> bool: return list[id].laid.has(cell) or cell in list[id].cells))) or cell == _sim.routine.campfire or map.is_crag(cell) or _sim.buildings.occupancy[cell] != 0 and not _walls.has(cell):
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


# --- gates -------------------------------------------------------------------------------------------------

## The parts of the gate it belongs to, or only itself.
func members(t: CastleTower) -> Array[CastleTower]:
	var out: Array[CastleTower] = [t]
	if t.group:
		out.assign(list.values().filter(func(one: CastleTower) -> bool: return one.group == t.group))
	return out


## Everything that goes when one points at this cell.
func standing_on(cell: int) -> Array[CastleTower]:
	if of.has(cell):
		return members(at_cell(cell))
	for t: CastleTower in list.values():
		if t.shape == Shape.CHAIN and cell in t.cells:
			return members(t)
	return []


func postern_at(cell: int) -> Postern:
	for one: Postern in posterns:
		if cell in one.cells:
			return one
	return null


## What a gate there would be (CastleTower.Form). bridge: with a drawbridge.
func plan_gate(finger: Vector2i, form: int, storeys: int, top: int, bridge := false, turn := -1) -> RoadPlan:
	var map := _sim.region
	finger = finger.clamp(Vector2i.ZERO, Vector2i.ONE * (map.size - 1))
	if form == Form.POSTERN:
		return _plan_postern(finger)
	var p := RoadPlan.new()
	p.from = finger
	p.to = finger
	var lead := CastleTower.new()
	p.tower = lead
	lead.shape = Shape.MID if form == Form.TWIN else Shape.CHAIN if form == Form.WATER else Shape.GATE
	var old := _near_gate(Vector2(finger) + Vector2(0.5, 0.5))
	var old_parts: Array[CastleTower] = []
	if old:
		lead.id = old.id
		lead.at = old.at
		lead.deep = old.deep
		lead.turn = old.turn if turn < 0 else turn
		lead.shut = old.shut
		old_parts = members(old)
		p.turn_step = 4
	else:
		var in_wall := _snap_gate(lead, finger)
		p.turn_step = 4 if in_wall else 1
		lead.turn = turn if turn >= 0 else _gate_turn(lead)
		if form != Form.WATER:
			_to_road(lead)
	lead.bridge = bridge and form != Form.WATER
	p.parts = _parts(lead, form, clampi(storeys, 1, CastleTower.MOST), top as CastleTower.Top)
	var ids := old_parts.map(func(one: CastleTower) -> int: return one.id)
	var taken: Dictionary[int, bool] = {}
	for t: CastleTower in p.parts:
		t.form = form as Form
		t.lay_out()
		t.cells = _cells_of(t)
		if not Rect2(8, 8, map.size - 16, map.size - 16).has_point(t.middle()):
			p.problem = PROBLEM.NO_ROOM
		t.cells = t.cells.filter(func(cell: int) -> bool: return not taken.has(cell))
		for cell: int in t.cells:
			taken[cell] = true
	lead.sill = _sill(lead)
	var h := _common_floor(p.parts, taken)
	for t: CastleTower in p.parts:
		t.floor_cm = h
		var ground := 100000
		for cell: int in t.cells:
			ground = mini(ground, _walls._ground(cell))
			p.cells[cell] = Kind.TOWER
			p.decks[cell] = t.top_cm()
			if t.shape == Shape.CHAIN and (_sim.region.terrain[cell] != RegionMap.WATER or _sim.roads.has(cell)):
				p.problem = PROBLEM.NO_STRAIT
			elif not _fits(cell, ids, p, t.is_gate()):
				p.blocked.append(cell)
		for good: StringName in t.cost(ground):
			p.cost[good] = p.cost.get(good, 0) + t.cost(ground)[good]
	for t: CastleTower in old_parts:
		var ground := 100000
		for cell: int in t.cells:
			ground = mini(ground, _walls._ground(cell))
		var had := t.cost(ground)
		for good: StringName in had:
			p.cost[good] = maxi(p.cost.get(good, 0) - had[good], 0)
			if p.cost[good] == 0:
				p.cost.erase(good)
	p.area = Rect2i(Vector2i(lead.middle()), Vector2i.ONE)
	if lead.is_gate():
		_look_through(p, lead, ids)
	if old and p.problem == PROBLEM.NONE and _same(old_parts, p.parts):
		p.problem = PROBLEM.NOTHING
	if not _walls.allowed(Kind.GATE):
		p.problem = PROBLEM.PRIVILEGE
	elif p.problem == PROBLEM.NONE:
		if p.shortened:
			p.problem = PROBLEM.TOO_DEEP
		elif not p.blocked.is_empty():
			p.problem = PROBLEM.NO_ROOM
		elif not _sim.setup.free_building and not _sim.stockpile.has_all(p.cost):
			p.problem = PROBLEM.COST
	return p


static func _same(a: Array[CastleTower], b: Array[CastleTower]) -> bool:
	if a.size() != b.size():
		return false
	for i: int in a.size():
		if a[i].shape != b[i].shape or a[i].storeys != b[i].storeys or a[i].top != b[i].top or a[i].turn != b[i].turn or a[i].bridge != b[i].bridge:
			return false
	return true


func _near_gate(p: Vector2) -> CastleTower:
	for t: CastleTower in list.values():
		if t.group == t.id and t.group and t.middle().distance_to(p) < (CastleTower.STRAIT if t.shape == Shape.CHAIN else NEAR + 1.0):
			return t
	return null


## The first is the one with the way through.
func _parts(lead: CastleTower, form: int, storeys: int, top: CastleTower.Top) -> Array[CastleTower]:
	var out: Array[CastleTower] = [lead]
	lead.storeys = storeys
	lead.top = top
	if form == Form.GATE:
		return out
	lead.top = CastleTower.Top.BATTLEMENTS
	for side: int in [-1, 1]:
		var t := CastleTower.new()
		t.shape = Shape.ROUND if form == Form.TWIN else Shape.OCTAGON
		t.storeys = storeys + (1 if form == Form.TWIN else 0)
		t.top = top
		t.turn = lead.turn
		t.deep = lead.deep
		t.at = lead.at + Vector2i((lead.front().orthogonal() * side * (TWIN_AT if form == Form.TWIN else WATER_AT)).round())
		out.append(t)
	return out


## Into the middle line of a wall near the finger, where it runs straight. False = there is none.
func _snap_gate(t: CastleTower, finger: Vector2i) -> bool:
	t.at = finger * 2 + Vector2i.ONE
	for wide: int in [3, 2]:
		var best := INF
		for dz: int in range(-SNAP, SNAP + 1):
			for dx: int in range(-SNAP, SNAP + 1):
				var c := finger + Vector2i(dx, dz)
				var full := true
				for z: int in wide:
					for x: int in wide:
						full = full and _stone(c.x - 1 + x, c.y - 1 + z) and not of.has(_sim.region.index(c.x - 1 + x, c.y - 1 + z))
				if not full:
					continue
				var spot := c * 2 + (Vector2i.ONE if wide == 3 else Vector2i.ZERO)
				var score := (Vector2(spot) * 0.5).distance_to(Vector2(finger) + Vector2(0.5, 0.5))
				var ways := _ways(Vector2(spot) * 0.5, 5.0)
				if not ways.any(func(w: Vector2) -> bool: return ways.any(func(v: Vector2) -> bool: return w.dot(v) < -0.9)):
					score += 3.0
				if score < best:
					best = score
					t.at = spot
					t.deep = wide
		if best < INF:
			return true
	return false


## Across the wall and out of the castle; without a wall along the road.
func _gate_turn(t: CastleTower) -> int:
	var ways := _ways(t.middle(), 6.0)
	var road := Vector2.ZERO
	var size := _sim.region.size
	for dz: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var q := Vector2i(t.middle()) + Vector2i(dx, dz)
			if _sim.region.in_bounds(q.x, q.y) and _sim.roads.has(_sim.region.index(q.x, q.y)):
				road += Vector2.RIGHT if _sim.roads.along_x.has(_sim.region.index(q.x, q.y)) else Vector2.DOWN
	road = road.normalized()
	var fire := _sim.routine.campfire
	var home := Walk.centre(fire, size) if fire >= 0 else Vector2.ONE * size * 0.5
	var away := (t.middle() - home).normalized()
	var best := 0
	var most := -INF
	for i: int in 8:
		var d := Vector2.from_angle(i * PI / 4.0)
		var worth := 0.3 * d.dot(away)
		for w: Vector2 in ways:
			worth -= 3.0 * absf(d.dot(w))
		if ways.is_empty():
			worth += 2.0 * absf(d.dot(road)) - (0.1 if i % 2 else 0.0)
		for far: float in [4.0, 7.0]:
			worth += _within(t.middle() - d * far) - _within(t.middle() + d * far)
		if worth > most:
			most = worth
			best = i
	return best


## Along the wall, until the way through lies over the road that crosses there.
func _to_road(t: CastleTower) -> void:
	var map := _sim.region
	var sum := 0.0
	var n := 0
	var c := Vector2i(t.middle())
	for z: int in range(c.y - 6, c.y + 7):
		for x: int in range(c.x - 6, c.x + 7):
			if not map.in_bounds(x, z) or not _sim.roads.has(map.index(x, z)) or owned.has(map.index(x, z)):
				continue
			var q := t.local(Vector2(x + 0.5, z + 0.5))
			if absf(q.y) <= t.deep * 0.5 and absf(q.x) < 4.6:
				sum += q.x
				n += 1
	if n and absf(sum / n) > 0.3:
		t.at += Vector2i((Vector2(t.front().y, -t.front().x) * sum / n * 2.0).round())


func _sill(t: CastleTower) -> int:
	var h := -100000
	if t.is_gate():
		for cell: int in t.cells:
			if t.in_way(Walk.centre(cell, _sim.region.size), CastleTower.WALKED):
				h = maxi(h, _walls._ground(cell))
	return h


## The cells before the gate the drawbridge lies over.
func _bridge_cells(t: CastleTower) -> Array[int]:
	var out: Array[int] = []
	var c := Vector2i(t.middle())
	for z: int in range(c.y - 9, c.y + 10):
		for x: int in range(c.x - 9, c.x + 10):
			if _sim.region.in_bounds(x, z):
				var q := t.local(Vector2(x + 0.5, z + 0.5))
				if absf(q.x) <= CastleTower.WALKED and q.y > 0.0 and q.y <= t.deep_m() + CastleTower.BRIDGE and _sim.region.index(x, z) not in t.cells:
					out.append(_sim.region.index(x, z))
	return out


## Dry and level enough for carts; room for the drawbridge.
func _look_through(p: RoadPlan, t: CastleTower, ids: Array) -> void:
	var size := _sim.region.size
	for cell: int in t.cells:
		if t.in_way(Walk.centre(cell, size), CastleTower.WALKED):
			if _sim.region.terrain[cell] == RegionMap.WATER:
				p.problem = PROBLEM.WET_GATE
			elif t.sill - _walls._ground(cell) > 100:
				p.problem = PROBLEM.STEEP_GATE
	if not t.bridge:
		return
	for cell: int in _bridge_cells(t):
		p.cells[cell] = RoadSystem.Kind.BRIDGE
		p.decks[cell] = t.sill + 10
		if _walls._ground(cell) > t.sill + 30:
			p.problem = PROBLEM.STEEP_BRIDGE
		if _sim.roads.has_deck(cell) and not (spans.has(cell) and ids.any(func(id: int) -> bool: return list[id].laid.has(cell))) or _walls.has(cell) and of.get(cell, 0) not in ids or _sim.buildings.occupancy[cell] != 0 and not of.has(cell) or cell == _sim.routine.campfire or _sim.region.is_crag(cell):
			p.blocked.append(cell)


## The cells of the wall behind this one, and whether it ends within reach.
func _through(cell: int, out: Vector2i) -> Array[int]:
	var cells: Array[int] = []
	var none: Array[int] = []
	while _walls.cells.get(cell, 0) in [Kind.LOW, Kind.HIGH]:
		cells.append(cell)
		if cells.size() > 5:
			return none
		cell = _walls._next(cell, -out)
	return cells if cell >= 0 and not _walls.has(cell) else none


## A postern through the straight piece of wall nearest to the finger.
func _plan_postern(finger: Vector2i) -> RoadPlan:
	var map := _sim.region
	var p := RoadPlan.new()
	p.from = finger
	p.to = finger
	p.problem = PROBLEM.NO_STRAIGHT
	var best := INF
	for dz: int in range(-4, 5):
		for dx: int in range(-4, 5):
			var at_ := finger + Vector2i(dx, dz)
			if not map.in_bounds(at_.x, at_.y) or not _walls.cells.get(map.index(at_.x, at_.y), 0) in [Kind.LOW, Kind.HIGH]:
				continue
			for out: Vector2i in PathGrid.NEIGHBOURS:
				var first := map.index(at_.x, at_.y)
				var before := _walls._next(first, out)
				if before < 0 or _walls.has(before) or not _ground_free(at_.x + out.x, at_.y + out.y):
					continue
				var cells := _through(first, out)
				if cells.is_empty() or not _door_fits(cells, out):
					continue
				var score := Vector2(dx, dz).length() + (6.0 if _walls.inside(before) else 0.0)
				if score < best:
					best = score
					p.problem = PROBLEM.NONE
					p.postern = Postern.new()
					p.postern.cell = first
					p.postern.out = out
					p.postern.cells = cells
	if p.postern:
		for cell: int in p.postern.cells:
			p.cells[cell] = RoadSystem.Kind.DIRT
		p.cost = {&"planks": 4, &"stone": 2}
		p.along_x = p.postern.out.x != 0
	if not _walls.allowed(Kind.GATE):
		p.problem = PROBLEM.PRIVILEGE
	elif p.problem == PROBLEM.NONE and not _sim.setup.free_building and not _sim.stockpile.has_all(p.cost):
		p.problem = PROBLEM.COST
	return p


## Stone on both sides, no other way through beside it, and about level ground.
func _door_fits(cells: Array[int], out: Vector2i) -> bool:
	var end := _walls._next(cells[-1], -out)
	var at_ := _walls._pos(end)
	if not _ground_free(at_.x, at_.y):
		return false
	var level := _walls._ground(cells[0])
	for cell: int in cells + [end, _walls._next(cells[0], out)]:
		if absi(_walls._ground(cell) - level) > 75:
			return false
	for cell: int in cells:
		if _sim.roads.has(cell) or _sim.region.terrain[cell] == RegionMap.WATER or _walls.tops[cell] - _walls._ground(cell) < 300:
			return false
		for side: Vector2i in [Vector2i(out.y, out.x), Vector2i(-out.y, -out.x)]:
			var next := _walls._next(cell, side)
			if not _walls.cells.get(next, 0) in [Kind.LOW, Kind.HIGH] or _walls.is_arch(next):
				return false
	return true


func build_gate(finger: Vector2i, form: int, storeys: int, top: int, bridge := false, turn := -1) -> bool:
	var p := plan_gate(finger, form, storeys, top, bridge, turn)
	if p.problem != PROBLEM.NONE:
		_sim.events.command_failed.emit(RoadSystem.PROBLEM_TEXT[p.problem])
		return false
	if not _sim.setup.free_building:
		_sim.stockpile.take_all(p.cost)
	var changed: Dictionary[int, bool] = {}
	var trees := PackedInt32Array()
	if p.postern:
		posterns.append(p.postern)
		for cell: int in p.postern.cells:
			changed[cell] = true
		_walls.finish(changed, trees)
		return true
	var id := p.tower.id
	if id:
		for one: CastleTower in members(list[id]):
			take_down(one, changed)
	else:
		id = _next_id
		_next_id += 1
	p.tower.id = id
	var size := _sim.region.size
	for t: CastleTower in p.parts:
		if t != p.tower:
			t.id = _next_id
			_next_id += 1
		t.group = id
		for cell: int in t.cells:
			changed[cell] = true
			if _walls.cells.has(cell):
				t.under[cell] = [_walls.cells[cell], _walls.bases[cell]]
			if t.shape != Shape.CHAIN:
				var at_ := _walls._pos(cell)
				trees.append_array(_sim.region.remove_trees_in(Rect2i(at_ - Vector2i.ONE, Vector2i.ONE * 3).intersection(Rect2i(0, 0, size, size))))
		if t.is_gate():
			_lay_roads(t, changed, trees)
		_stand(t)
	_walls.finish(changed, trees)
	return true


## The way through is a road; others go where the gate stands. Trees right before it are cut.
func _lay_roads(t: CastleTower, changed: Dictionary[int, bool], trees: PackedInt32Array) -> void:
	var roads := _sim.roads
	var along := absf(t.front().x) > 0.5
	for cell: int in t.cells:
		var way := t.in_way(Walk.centre(cell, _sim.region.size), CastleTower.WALKED)
		if way == roads.has(cell):
			continue
		t.laid[cell] = [roads.kinds.get(cell, 0), int(roads.along_x.has(cell))]
		roads.put(cell, RoadSystem.Kind.DIRT if way else RoadSystem.Kind.NONE, along)
	var before := _bridge_cells(t)
	for cell: int in before:
		var at_ := _walls._pos(cell)
		trees.append_array(_sim.region.remove_trees_in(Rect2i(at_ - Vector2i.ONE, Vector2i.ONE * 3)))
		changed[cell] = true
		if t.bridge:
			t.laid[cell] = [roads.kinds.get(cell, 0), int(roads.along_x.has(cell))]
			roads.put(cell, RoadSystem.Kind.BRIDGE, along, t.sill + 10)


## Before anything else after a change: posterns whose wall is gone go too, the others reach through the wall as it is now.
func settle_posterns(changed: Dictionary[int, bool]) -> void:
	for one: Postern in posterns.duplicate():
		for cell: int in one.cells:
			narrow.erase(cell)
			owned.erase(cell)
		var outer := _walls._next(one.cell, one.out)
		while _walls.cells.get(outer, 0) in [Kind.LOW, Kind.HIGH]:
			one.cell = outer
			outer = _walls._next(outer, one.out)
		var now := _through(one.cell, one.out)
		for cell: int in one.cells:
			if cell not in now:
				if not of.has(cell):
					_sim.roads.put(cell, RoadSystem.Kind.NONE)
				_walls.mark(cell)
				changed[cell] = true
		one.cells = now
		if now.is_empty():
			posterns.erase(one)
		for cell: int in now:
			if not _sim.roads.has(cell):
				_sim.roads.put(cell, RoadSystem.Kind.DIRT, one.out.x != 0)
				changed[cell] = true
			narrow[cell] = true
			owned[cell] = true
			_walls.mark(cell)


func drop_postern(one: Postern, changed: Dictionary[int, bool]) -> void:
	posterns.erase(one)
	for cell: int in one.cells:
		narrow.erase(cell)
		owned.erase(cell)
		_sim.roads.put(cell, RoadSystem.Kind.NONE)
		_walls.mark(cell)
		changed[cell] = true


## The level of all rooms of a gate: that of the highest walkway, and high enough for the arch.
func _common_floor(parts: Array[CastleTower], own: Dictionary[int, bool] = {}) -> int:
	var h := -100000
	var alone := -100000
	var sill := -100000
	for t: CastleTower in parts:
		sill = maxi(sill, t.sill if t.is_gate() else -100000)
		if t.shape == Shape.CHAIN:
			continue
		for cell: int in _beside(t):
			if not own.has(cell):
				h = maxi(h, _walls.bases[cell])
		for cell: int in t.cells:
			alone = maxi(alone, _walls._even(cell) + CastleTower.ALONE)
	return maxi(h if h > -100000 else alone, sill + CastleTower.ALONE)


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
	if t.shape == Shape.CHAIN:
		for cell: int in t.cells:
			opening[cell] = true
			for known: Dictionary[int, int] in [_walls.cells, _walls.tops, _walls.bases]:
				known.erase(cell)
			_walls.mark(cell)
		return
	if t.is_gate():
		t.cells = t.cells.filter(func(cell: int) -> bool: return not of.has(cell))
		t.sill = _sill(t)
		for cell: int in t.cells + t.laid.keys():
			if _sim.roads.has(cell):
				owned[cell] = true
				if not t.cells.has(cell):
					spans[cell] = true
	elif t.group:
		t.cells = t.cells.filter(func(cell: int) -> bool: return not of.has(cell))
	for cell: int in t.cells:
		of[cell] = t.id
		_walls.cells[cell] = Kind.TOWER
		_walls.tops[cell] = t.floor_cm
		_walls.bases[cell] = t.floor_cm
		_walls.mark(cell)


## The tower goes, and the walls it stood in are there again, but not on these cells.
func take_down(t: CastleTower, changed: Dictionary[int, bool], without: Dictionary[int, bool] = {}) -> void:
	list.erase(t.id)
	for cell: int in t.laid:
		changed[cell] = true
		owned.erase(cell)
		spans.erase(cell)
		_sim.roads.put(cell, t.laid[cell][0], t.laid[cell][1] == 1)
	for cell: int in t.cells:
		of.erase(cell)
		owned.erase(cell)
		if t.shape == Shape.CHAIN:
			opening.erase(cell)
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
	for lead: CastleTower in list.values():
		if lead.group and lead.group != lead.id:
			continue
		var parts := members(lead)
		var h := _common_floor(parts)
		if h == lead.floor_cm:
			continue
		for t: CastleTower in parts:
			t.floor_cm = h
			if t.shape == Shape.CHAIN:
				continue
			for cell: int in t.cells:
				_level(cell, h, changed)


func _level(cell: int, h: int, changed: Dictionary[int, bool]) -> void:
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
		# from one part of a gate into the next
		for other: CastleTower in members(t):
			if other != t and Form.TWIN == t.form and (t.shape == Shape.MID or other.shape == Shape.MID):
				var side := signf((other.middle() - t.middle()).dot(t.front().orthogonal()))
				var middle := t if t.shape == Shape.MID else other
				var door := _nearest(t, middle.middle() + t.front().orthogonal() * side * (1.0 if middle == t else -1.0) * CastleTower.MID_WIDE)
				if door not in t.doors:
					t.doors.append(door)
		if t.shape == Shape.MID:
			continue  # one goes up in the towers beside it
		var best := -INF
		for k: int in t.pieces.size():
			var piece := t.pieces[k]
			if t.is_gate() and piece.side in CastleTower.MOUTHS:
				continue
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


## [cell, x and y of the way out, ...]
func posterns_to_array() -> Array:
	var out: Array = []
	for one: Postern in posterns:
		out.append_array([one.cell, one.out.x, one.out.y])
	return out


## After the walls, which hold the cells of the towers as well.
func from_array(saved: Array, doors: Array = []) -> void:
	list.clear()
	posterns.clear()
	for known: Dictionary in [of, owned, spans, narrow, opening]:
		known.clear()
	_next_id = 1
	for one: Array in saved:
		var t := CastleTower.from_array(one)
		t.lay_out()
		t.cells = _cells_of(t)
		_stand(t)
		_next_id = maxi(_next_id, t.id + 1)
	for i: int in range(0, doors.size() - 2, 3):
		var one := Postern.new()
		one.cell = int(doors[i])
		one.out = Vector2i(int(doors[i + 1]), int(doors[i + 2]))
		posterns.append(one)
		one.cells = _through(one.cell, one.out)
		for cell: int in one.cells:
			owned[cell] = true
			narrow[cell] = true
			_walls.mark(cell)
	open_doors()
