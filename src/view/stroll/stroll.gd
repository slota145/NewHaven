class_name Stroll
extends RefCounted
## Somebody led by the player through the settlement: where one can walk, sliding along walls, round trees and up steps.
## Only looks at the simulation, which knows nothing of the walker. In real seconds, whatever the speed of the game.

const WALK := 2.5
const RUN := 5.4
const RADIUS := 0.3
const TRUNK := 0.62
## The highest step up or down (m): a slope, a kerb or stairs, but no wall of a quay.
const STEP := 0.8
const CORNERS: Array[Vector2] = [Vector2(RADIUS, 0), Vector2(-RADIUS, 0), Vector2(0, RADIUS), Vector2(0, -RADIUS)]

var at := Vector2.ZERO
var height := 0.0
## Where they look (0 = +z).
var yaw := 0.0
## Metres a second now, and the way walked since the start.
var speed := 0.0
var walked := 0.0
var running := false
## The tower they stand on top of.
var perch: CastleTower
var _sim: Simulation
## func(at: Vector2) -> float: what one stands on there.
var _ground: Callable
## The same without slopes, cell by cell: how high the next step is.
var _level: Callable


func _init(sim: Simulation, ground: Callable, level: Callable) -> void:
	_sim = sim
	_ground = ground
	_level = level


## Starts at the free place nearest to this one; false when there is none around.
func start(near: Vector2) -> bool:
	speed = 0.0  # every height is welcome
	perch = null
	var size := _sim.region.size
	var from := Vector2i(near.floor()).clamp(Vector2i.ZERO, Vector2i.ONE * (size - 1))
	for r: int in 60:
		var best := Vector2.INF
		for dz: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				var p := Vector2(from) + Vector2(dx + 0.5, dz + 0.5)
				if maxi(absi(dx), absi(dz)) == r and p.distance_squared_to(near) < best.distance_squared_to(near) and _free(p) and _roomy(p):
					best = p
		if best != Vector2.INF:
			at = best
			height = _ground.call(at)
			speed = 0.0
			return true
	return false


## way: the direction in the world, its length how much of the full pace (0..1).
func step(way: Vector2, run: bool, delta: float) -> void:
	var share := minf(way.length(), 1.0)
	var wanted := (RUN if run else WALK * maxf(share, 0.35)) if share > 0.08 else 0.0
	speed = move_toward(speed, wanted, delta * (12.0 if wanted > speed else 20.0))
	running = speed > WALK * 1.25
	var before := at
	if share > 0.08:
		var aim := way.normalized()
		yaw = lerp_angle(yaw, atan2(aim.x, aim.y), 1.0 - exp(-delta * 11.0))
		# in small pieces: also at a poor frame rate nobody gets through a wall
		var left := aim * speed * delta
		while left.length() > 0.001:
			var piece := left.limit_length(0.2)
			left -= piece
			_move(piece)
	var gone := at.distance_to(before)
	walked += gone
	if delta > 0.0 and gone < speed * delta * 0.25:
		speed = minf(speed, 0.4)  # against a wall
	height = lerpf(height, perch.top_cm() / 100.0 if perch else float(_ground.call(at)), 1.0 - exp(-delta * 13.0))


func _move(d: Vector2) -> void:
	for one: Vector2 in [d, Vector2(d.x, 0), Vector2(0, d.y)]:
		if one != Vector2.ZERO:
			var to := _round_trees(at + one)
			if (to - at).dot(d) > 0.0 and _free(to):
				at = to
				return


## Out of the trunks it would be in.
func _round_trees(p: Vector2) -> Vector2:
	var map := _sim.region
	var c := Vector2i(p.floor())
	for dz: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if map.in_bounds(c.x + dx, c.y + dz) and map.has_tree(map.index(c.x + dx, c.y + dz)):
				var root := FellingView.tree_at(map, map.index(c.x + dx, c.y + dz)).origin
				p = _out_of(p, Vector2(root.x, root.z), TRUNK)
	var camp := _sim.routine.campfire
	if camp >= 0:
		p = _out_of(p, Walk.centre(camp, map.size), 0.95)
	for cell: int in _sim.routine.tents.values():
		if cell != camp:
			p = _out_of(p, Walk.centre(cell, map.size), 1.25)
	return p


static func _out_of(p: Vector2, middle: Vector2, radius: float) -> Vector2:
	var away := p - middle
	return middle + away.normalized() * radius if away.length() < radius and away != Vector2.ZERO else p


func _free(p: Vector2) -> bool:
	if perch:
		return open(p)
	var level: float = _level.call(at) if speed > 0.0 else _level.call(p)
	for corner: Vector2 in CORNERS:
		if not open(p + corner) or absf(float(_level.call(p + corner)) - level) > STEP:
			return false
	return true


## Nothing stands there.
func free_at(p: Vector2) -> bool:
	return open(p) and _round_trees(p) == p


## Not a cell that is shut in on all sides, and not inside a trunk or a tent.
func _roomy(p: Vector2) -> bool:
	var fire := _sim.routine.campfire
	if _round_trees(p) != p or fire >= 0 and Walk.centre(fire, _sim.region.size).distance_to(p) < 2.6:
		return false
	var ways := 0
	for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		ways += 1 if open(p + d) and absf(float(_level.call(p + d)) - float(_level.call(p))) <= STEP else 0
	return ways >= 2


## Whether one can walk there at all: dry land, roads, quays and piers, fields without a fence, the deck of a hut.
func open(p: Vector2) -> bool:
	if perch:
		return perch.depth(p) > (-0.6 if perch.top == CastleTower.Top.GALLERY else CastleTower.EDGE)
	var map := _sim.region
	var x := floori(p.x)
	var z := floori(p.y)
	if not map.in_bounds(x, z):
		return false
	var cell := map.index(x, z)
	if _sim.paths.is_water(cell) or _sim.paths.is_cluttered(cell):
		return false
	if _sim.buildings.decks.has(cell):
		return true
	if not _sim.walls.towers.list.is_empty():
		var tower := _sim.walls.towers.at(p)
		if tower and not tower.open_at(p):
			return false
	if _sim.walls.has(cell) and _sim.walls.cut(cell) != Vector2i.ZERO:
		return (p - Vector2(x + 0.5, z + 0.5)).dot(Vector2(_sim.walls.cut(cell))) < 0.0
	return not _sim.paths.is_blocked(cell) and _sim.buildings.fields[cell] < 2


## How much of the way from here to there is free to look along (0..1): the ground and houses are in the way, trees are not.
func sight(from: Vector3, to: Vector3) -> float:
	var map := _sim.region
	var steps := ceili(from.distance_to(to) / 0.25)
	for i: int in range(1, steps + 1):
		var p := from.lerp(to, float(i) / steps)
		var x := floori(p.x)
		var z := floori(p.z)
		if not map.in_bounds(x, z):
			continue
		var cell := map.index(x, z)
		var top := maxf(_sim.roads.height_m(x, z), map.water_level_m()) + 0.35
		if _sim.buildings.occupancy[cell] and not _sim.walls.has(cell) and _sim.buildings.fields[cell] == 0 and not _sim.buildings.decks.has(cell):
			top += PortLifeView.ROOF
		if p.y < top:
			return maxf(float(i - 1) / steps, 0.0)
	return 1.0
