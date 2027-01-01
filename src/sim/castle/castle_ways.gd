class_name CastleWays
extends RefCounted
## Finds the ways on a castle: up to a place on its walls, towers and platforms (CastleWay), and along the walks.

var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## Height of the ground or the road there (m).
func ground(cell: int) -> float:
	return _sim.roads.height_m(cell % _sim.region.size, floori(float(cell) / _sim.region.size))


## Somebody can stand on the ground there.
func open(cell: int) -> bool:
	return not _sim.walls.has(cell) and _sim.paths.can_stand(cell % _sim.region.size, floori(float(cell) / _sim.region.size)) and not _sim.paths.is_water(cell) and not _sim.moats.dig.has(cell)


## The nearest way up to a place on the stones, so high (m): by stairs, through a tower, or with a ladder. null = none.
## far: nobody who can put up a ladder goes farther than this for a door or stairs (m).
func find(at_: Vector2, height: float, far := INF) -> CastleWay:
	# from there down, turned round at the end
	var down := CastleWay.new()
	down.add(Vector3(at_.x, height, at_.y))
	var tower := _sim.walls.towers.at(at_)
	var start := _sim.region.index(floori(at_.x), floori(at_.y))
	if tower and not tower.solid():
		var hatch := tower.place(tower.trapdoor())
		down.add(Vector3(hatch.x, height, hatch.y))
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
		if ladder >= 0 and at.distance_to(at_) > far:
			break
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
			elif not _sim.walls.has(next) and open(next):
				if _sim.walls.cells[cell] == WallSystem.Kind.STAIRS and _sim.walls.tops[cell] / 100.0 - ground(next) < 1.1:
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
	down.add(Vector3(low.x, ground(foot), low.y), 1)
	return _ends_at(down, foot)


func _walk_down(down: CastleWay, from: Dictionary[int, int], cell: int) -> void:
	var cells: Array[int] = []
	while cell >= 0:
		cells.append(cell)
		cell = from[cell]
	cells.reverse()
	for i: int in range(1, cells.size()):
		var p := Walk.centre(cells[i], _sim.region.size)
		down.add(Vector3(p.x, _sim.walls.tops[cells[i]] / 100.0, p.y))


func _through_door(down: CastleWay, t: CastleTower, hatch: Vector2) -> CastleWay:
	var step := t.step_of_gate()
	var foot := _sim.region.index(floori(step.x), floori(step.y))
	if not open(foot):
		foot = _sim.paths.nearest_free(floori(step.x), floori(step.y), 3)
		if foot < 0:
			return null
	var y := ground(foot)
	down.add(Vector3(hatch.x, y, hatch.y), 2)
	down.add(Vector3(step.x, y, step.y), 2)
	return _ends_at(down, foot)


func _ends_at(down: CastleWay, foot: int) -> CastleWay:
	var p := Walk.centre(foot, _sim.region.size)
	down.add(Vector3(p.x, ground(foot), p.y))
	var up := CastleWay.new()
	up.foot = foot
	for i: int in down.points.size():
		var k := down.points.size() - 1 - i
		up.add(down.points[k], down.parts[k + 1] if i > 0 else 0)
	return up


## A walk along the battlements from a cell to the farthest place within so many metres, as points. beside: which way from a
## cell people stand on guard; whoever walks keeps to the other side. shut: cells nobody goes on to.
func along(start: int, most: int, beside: Callable, shut: Dictionary[int, bool] = {}) -> Array[Vector3]:
	var from: Dictionary[int, int] = {start: -1}
	var far: Dictionary[int, int] = {start: 0}
	var queue: Array[int] = [start]
	var last := start
	var i := 0
	while i < queue.size() and i < 1200:
		var cell := queue[i]
		i += 1
		if far[cell] >= most:
			break
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var next := _sim.walls._next(cell, d)
			if next < 0 or from.has(next) or shut.has(next) or not _sim.walls.has_walkway(next) or _sim.walls.cells[next] == WallSystem.Kind.STAIRS or absi(_sim.walls.tops[next] - _sim.walls.tops[cell]) > 80:
				continue
			from[next] = cell
			far[next] = far[cell] + 1
			queue.append(next)
			if far[next] >= far[last]:
				last = next
	var cells: Array[int] = []
	while last >= 0:
		cells.append(last)
		last = from[last]
	cells.reverse()
	var out: Array[Vector3] = []
	for cell: int in cells:
		var p := Walk.centre(cell, _sim.region.size)
		var edge: Vector2i = beside.call(cell)
		if edge != Vector2i.ZERO:
			var inner := _sim.walls._next(cell, -edge)
			if inner >= 0 and _sim.walls.has_walkway(inner) and absi(_sim.walls.tops[inner] - _sim.walls.tops[cell]) < 30:
				p -= Vector2(edge) * 0.95
		out.append(Vector3(p.x, _sim.walls.tops[cell] / 100.0, p.y))
	# nobody walks along the squares of a grid
	for turn: int in 3:
		for k: int in range(1, out.size() - 1):
			out[k] = (out[k - 1] + out[k] * 2.0 + out[k + 1]) * 0.25
	return out
