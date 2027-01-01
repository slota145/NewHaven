class_name CastleTorches
extends RefCounted
## The torches of a castle: they stand by themselves along the battlements and beside the gates, and cost nothing. Before it
## gets dark soldiers go round with a pole and light them one after the other (Garrison); whatever nobody has lit by then
## burns by itself, and in a castle without people all of them do. At dawn they have burned down.

## Metres between two torches, how many there are at most, and how far they keep from guards and engines.
const APART := 7.0
const MOST := 128
const ROOM := 1.6
const ENGINE := 2.2
## Between these minutes soldiers set out to light them. What nobody is on the way to by then burns by itself, without
## soldiers a little earlier; for the others people have until SELF. In the morning they go out.
const FROM := 17 * 60 + 25
const LAST := 20 * 60 + 10
const SELF := 21 * 60 + 15
const ALONE := 19 * 60 + 40
const OUT := 5 * 60 + 30
## Ticks it takes to light one, and after which part of them it burns.
const LIGHTING := 9
const CATCHES := 0.55
## Metres from the walk of a round to a torch beside it, and how long such a walk is.
const REACH := 2.4
const ROUND := 32
## Ticks one way: nobody walks farther for the last torch of all.
const FARTHEST := 200
## Metres in a tick: brisk, it is getting dark. With stairs farther away than this (m) they put up a ladder.
const BRISK := 0.56
const STAIRS := 20.0


class Torch:
	extends RefCounted
	var key := 0
	## Where the flame is, and the way from the wall to it.
	var at := Vector3.ZERO
	var out := Vector2.ZERO
	## Height one stands on below it (m).
	var level := 0.0
	## The gate it hangs at (0 = it stands on a wall), and whether before it or behind.
	var gate := 0
	var outside := false


var list: Array[Torch] = []
## Torch -> the tick somebody lit it, tonight.
var lit: Dictionary[int, int] = {}
## Torches somebody is on the way to just now.
var awaited: Dictionary[int, bool] = {}
## Grows when other torches stand there.
var version := 0
var _places := 0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## They are dark by day; then it is up to people, and at last they burn anyway.
func burns(t: Torch) -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute < OUT:
		return true
	return lit.has(t.key) or minute >= SELF or minute >= (ALONE if _sim.garrison.soldiers.is_empty() else LAST) and not awaited.has(t.key)


func light(t: Torch) -> bool:
	if burns(t):
		return false
	lit[t.key] = _sim.tick
	return true


## Time to light them, and somebody has to.
func wait() -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return minute >= FROM and minute < LAST and lit.size() < list.size()


func step() -> void:
	if not lit.is_empty() and _sim.calendar.minute_of_day(_sim.tick) == OUT:
		lit.clear()


## Looks for their places again; guards: where people stand on the walls.
func look_around(guards: Array[Vector2], outwards: Callable) -> void:
	list.clear()
	var taken: Array[Vector2] = []
	for t: CastleTower in _sim.walls.towers.list.values():
		if t.is_gate():
			_at_gate(t)
	var size := _sim.region.size
	for cell: int in _sim.walls.cells:
		if list.size() >= MOST:
			break
		if not _sim.walls.cells[cell] in [WallSystem.Kind.LOW, WallSystem.Kind.HIGH] or not _sim.walls.has_walkway(cell) or _sim.walls.rise(cell) != Vector2i.ZERO:
			continue
		var at := Walk.centre(cell, size)
		if taken.any(func(o: Vector2) -> bool: return o.distance_squared_to(at) < APART * APART):
			continue
		var out: Vector2i = outwards.call(cell)
		if out == Vector2i.ZERO or guards.any(func(o: Vector2) -> bool: return o.distance_to(at) < ROOM) or _sim.engines.near(at, ENGINE):
			continue
		var tower := _sim.walls.towers.at(at, 1.2)
		if tower:
			continue
		taken.append(at)
		var one := Torch.new()
		one.key = cell + 1
		one.out = -Vector2(out)
		one.level = _sim.walls.tops[cell] / 100.0
		one.at = Vector3(at.x + out.x * 0.36, one.level + 1.72, at.y + out.y * 0.36)
		list.append(one)
	var places := hash(list.map(func(one: Torch) -> Vector3: return one.at))
	if places != _places:
		_places = places
		version += 1


func _at_gate(t: CastleTower) -> void:
	for front: float in [1.0, -1.0]:
		for side: float in [-1.0, 1.0]:
			var one := Torch.new()
			one.key = -(t.id * 4 + (2 if front > 0.0 else 0) + (1 if side > 0.0 else 0))
			one.gate = t.id
			one.outside = front > 0.0
			one.out = t.front() * front
			var at := t.place(Vector2(side * (2.28 if t.shape == CastleTower.Shape.GATE else 2.2), front * (t.deep_m() + 0.34)))
			one.level = t.sill / 100.0
			one.at = Vector3(at.x, one.level + 2.35, at.y)
			list.append(one)


## The metre of a walk where somebody lights each torch beside it: [metre, number in the list], in this order.
func beside(way: CastleWay, from: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for n: int in list.size():
		var t := list[n]
		if t.gate:
			continue
		var best := INF
		var mark := 0.0
		var gone := 0.0
		for i: int in range(1, way.points.size()):
			var a := way.points[i - 1]
			var b := way.points[i]
			var long := a.distance_to(b)
			if gone + long >= from and absf(b.y - t.level) < 0.9:
				var p := Geometry3D.get_closest_point_to_segment(Vector3(t.at.x, b.y, t.at.z), a, b)
				var d := Vector2(p.x - t.at.x, p.z - t.at.z).length()
				if d < best - 0.01:
					best = d
					mark = gone + a.distance_to(p)
			gone += long
		if best < REACH:
			out.append(Vector2(mark, n))
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return out


# --- save ---------------------------------------------------------------------------------------------------

func to_array() -> Array:
	var out: Array = []
	for key: int in lit:
		out.append([key, lit[key]])
	return out


func from_array(saved: Array) -> void:
	lit.clear()
	for a: Array in saved:
		lit[int(a[0])] = int(a[1])
