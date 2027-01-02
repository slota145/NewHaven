class_name CastleLaundry
extends RefCounted
## Washing between two towers: a rope over two pulleys, high above the courtyard. Somebody carries the basket up in the morning,
## pegs one thing after the other and pulls the rope on; in the afternoon it all comes back. When it begins to rain, somebody
## runs. Where two towers with open tops stand close enough and nothing is in the way there is a rope, without anybody asking.

## Metres between the edges of the towers, how much one may be higher, and how many ropes there are at most.
const NEAR := 4.5
const FAR := 24.0
const STEEP := 4.0
const MOST := 3
## Height of the rope above the floor, and how far inside the edge the pulley and the person stand (m).
const HIGH := 2.05
const POLE := 0.95
const STANDS := 1.5
## And so far beside the pole.
const BESIDE := 0.5
## What hangs down from it, and what it hangs clear of: people on a wall, trees, roofs (m).
const HANGS := 1.5
const OVER_WALL := 2.1
const OVER_TREE := 8.0
const OVER_ROOF := 11.0
## Metres between two things, and between the pulley and the first one.
const SPACE := 0.78
const FIRST := 0.15
## Pulled on a little more at the end, until the last one hangs free (in things).
const MORE := 0.7
const TICKS := 9
## It is hung out between these minutes, and comes in from then on.
const OUT := Vector2i(5 * 60 + 30, 11 * 60 + 30)
const IN := 15 * 60 + 40
const LEAST := 2


class Line:
	extends RefCounted
	var key := 0
	## The pulleys, and where one stands to peg.
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var stand := Vector2.ZERO
	var floor_ := 0.0
	## How many things fit, how many there are today, and how much of it is out (0..1).
	var room := 0
	var n := 0
	var share := 0.0
	## The day it was hung out last, and the tick somebody was called because of the rain.
	var day := -1
	var called := -999

	func flat() -> Vector2:
		return Vector2(to.x - from.x, to.z - from.z).normalized()

	## In things: how far the rope has been pulled when everything is out.
	func all() -> float:
		return n + MORE


var lines: Array[Line] = []
var _kept: Dictionary[int, Array] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## Finds the ropes: the shortest first, no tower has two.
func look_around() -> void:
	for l: Line in lines:
		_kept[l.key] = [l.n, l.share, l.day, l.called]
	lines.clear()
	var towers: Array[CastleTower] = []
	for t: CastleTower in _sim.walls.towers.list.values():
		if not t.solid() and not t.is_gate() and t.top == CastleTower.Top.BATTLEMENTS:
			towers.append(t)
	var pairs: Array[Array] = []
	for i: int in towers.size():
		for k: int in range(i + 1, towers.size()):
			var far := towers[i].middle().distance_to(towers[k].middle())
			if far < FAR + 9.0 and absi(towers[i].top_cm() - towers[k].top_cm()) <= STEEP * 100.0:
				pairs.append([far, towers[i], towers[k]])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var used: Dictionary[int, bool] = {}
	for pair: Array in pairs:
		var a: CastleTower = pair[1]
		var b: CastleTower = pair[2]
		if lines.size() >= MOST or used.has(a.id) or used.has(b.id):
			continue
		var l := _between(a, b)
		if l == null:
			l = _between(b, a)
		if l == null:
			continue
		used[a.id] = true
		used[b.id] = true
		if _kept.has(l.key):
			l.n = mini(int(_kept[l.key][0]), l.room)
			l.share = _kept[l.key][1]
			l.day = _kept[l.key][2]
			l.called = _kept[l.key][3]
		lines.append(l)
	_kept.clear()


static func _inside(t: CastleTower, way: Vector2, deep: float) -> Vector2:
	var at := t.middle()
	while t.depth(at + way * 0.05) > deep:
		at += way * 0.05
	return at


func _between(a: CastleTower, b: CastleTower) -> Line:
	var way := (b.middle() - a.middle()).normalized()
	var l := Line.new()
	l.key = a.id * 4096 + b.id
	l.floor_ = a.top_cm() / 100.0
	var p := _inside(a, way, POLE)
	var q := _inside(b, -way, POLE)
	l.from = Vector3(p.x, l.floor_ + HIGH, p.y)
	l.to = Vector3(q.x, b.top_cm() / 100.0 + HIGH, q.y)
	l.stand = _inside(a, way, STANDS) + Vector2(way.y, -way.x) * BESIDE
	var long := p.distance_to(q)
	var gap := long - 2.0 * POLE
	if gap < NEAR or gap > FAR or l.stand.distance_to(a.place(a.trapdoor())) < 0.75:
		return null
	l.room = floori((gap - 1.0) / SPACE)
	if _sim.engines.near(l.stand, 1.7) or _sim.engines.near(p, 1.2) or _sim.engines.near(q, 1.2) or _sim.garrison.places.near(l.stand, 1.3):
		return null
	# the guard on top looks out to the front
	if l.stand.distance_to(_inside(a, a.front(), 0.85)) < 1.1:
		return null
	for i: int in range(1, ceili(long)):
		var u := i / ceilf(long)
		var at := p.lerp(q, u)
		if a.depth(at) > -0.4 or b.depth(at) > -0.4:
			continue
		if _top_at(at) > lerpf(l.from.y, l.to.y, u) - HANGS:
			return null
	return l


## How high something may hang over a place.
func _top_at(at: Vector2) -> float:
	var x := floori(at.x)
	var z := floori(at.y)
	if not _sim.region.in_bounds(x, z):
		return INF
	var t := _sim.walls.towers.at(at, 0.3)
	if t:
		return t.top_cm() / 100.0 + (3.4 if t.top == CastleTower.Top.BATTLEMENTS else 9.0)
	var cell := _sim.region.index(x, z)
	if _sim.walls.has(cell):
		return _sim.walls.tops[cell] / 100.0 + (OVER_WALL if _sim.engines.near(at, 2.5) == null else 4.0)
	var ground := _sim.region.height_m(x, z)
	if _sim.buildings.occupancy[cell] != 0:
		return ground + OVER_ROOF
	return ground + (OVER_TREE if _sim.region.has_tree(cell) else 2.5)


## The places where one pegs; the same one for taking it in.
func add_spots(add: Callable) -> void:
	for l: Line in lines:
		for what: int in [Garrison.Does.HANG, Garrison.Does.UNPEG]:
			var s := Garrison.Spot.new()
			s.does = what as Garrison.Does
			s.index = l.key
			s.at = l.stand
			s.height = l.floor_
			s.out = l.flat()
			add.call(s, -150000000 - l.key * 2 - (1 if what == Garrison.Does.UNPEG else 0))


func of(s: Garrison.Spot) -> Line:
	for l: Line in lines:
		if l.key == s.index:
			return l
	return null


## Somebody is at it, or on the way.
func _seen_to(l: Line) -> bool:
	for p: Garrison.Post in _sim.garrison.posts.values():
		if p.does in [Garrison.Does.HANG, Garrison.Does.UNPEG] and (p.ends < 0 or _sim.tick < p.ends):
			var s: Garrison.Spot = _sim.garrison._spots.get(p.key)
			if s and s.index == l.key:
				return true
	return false


## It is time for that there.
func waits(s: Garrison.Spot) -> bool:
	var l := of(s)
	if l == null or _seen_to(l):
		return false
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var today := _sim.calendar.day(_sim.tick)
	if s.does == Garrison.Does.UNPEG:
		return l.share > 0.0 and (_sim.weather.raining() or minute >= IN or l.day != today and (l.day >= 0 or minute >= OUT.y))
	return l.share < 1.0 and l.day != today and minute >= OUT.x and minute < OUT.y and _sim.garrison.soldiers.size() >= LEAST and not _sim.weather.raining()


func any(does: int) -> bool:
	for s: Garrison.Spot in _sim.garrison.spots().values():
		if s.does == does and waits(s):
			return true
	return false


## Ticks it takes from now on.
func lasts(s: Garrison.Spot) -> int:
	var l := of(s)
	if s.does == Garrison.Does.UNPEG:
		return maxi(ceili(l.share * l.all() * TICKS), 1)
	if l.share <= 0.0:
		# as much as there are people to dress, and never an empty looking rope
		l.n = mini(l.room, 5 + _sim.garrison.soldiers.size())
	return maxi(ceili((1.0 - l.share) * l.all() * TICKS), 1)


## Every tick: the rope moves with whoever stands there.
func step() -> void:
	var g := _sim.garrison
	if not _kept.is_empty():
		g.spots()  # just loaded
	if lines.is_empty():
		return
	for p: Garrison.Post in g.posts.values():
		if not p.does in [Garrison.Does.HANG, Garrison.Does.UNPEG] or p.came < 0:
			continue
		var s: Garrison.Spot = g.spots().get(p.key)
		var l := of(s) if s else null
		if l == null or l.n <= 0 or _sim.tick <= p.came + g.travel(s) or _sim.tick > p.ends - g.back(s):
			continue
		var by := 1.0 / (l.all() * TICKS)
		if p.does == Garrison.Does.HANG and l.share < 1.0:
			l.share = minf(l.share + by, 1.0)
			if l.share > 0.9999:
				l.share = 1.0
				l.day = _sim.calendar.day(_sim.tick)
				g._once(&"first_laundry")
		elif p.does == Garrison.Does.UNPEG and l.share > 0.0:
			l.share = l.share - by
			if l.share < 0.0001:
				l.share = 0.0
				if _sim.weather.raining():
					g._once(&"laundry_rain")
	if _sim.tick % 7 != 5 or not _sim.weather.raining():
		return
	for l: Line in lines:
		if l.share > 0.0 and _sim.tick - l.called > 80 and not _seen_to(l):
			l.called = _sim.tick
			g.call_over(l.stand)


# --- save ---------------------------------------------------------------------------------------------------

func to_array() -> Array:
	if not _kept.is_empty():
		_sim.garrison.spots()
	var out: Array = []
	for l: Line in lines:
		out.append([l.key, l.n, l.share, l.day, l.called])
	return out


func from_array(a: Array) -> void:
	lines.clear()
	_kept.clear()
	for one: Array in a:
		_kept[int(one[0])] = [int(one[1]), float(one[2]), int(one[3]), int(one[4])]
