class_name Practice
extends RefCounted
## Old barrels in the bay for the gunners of a warship: as long as the governor steers one they float there, three on a rope,
## with a flag on each. A ball that falls close enough counts; a barrel somebody sails over does not. When a rope has
## no barrel left, another one is put out elsewhere. Nobody has to do it, it costs only powder.

const ROPES := 3
const EACH := 3
## From barrel to barrel: as far as the balls of a broadside fall from each other, so that a ship lying straight beside them can hit all.
const GAP := Cannonade.GAP
## How near a ball has to fall, and how near a hull has to come (m).
const HIT := 2.2
const RAM := 0.5
## A ball of the big gun of a gunboat makes such a splash.
const BIG_HIT := 3.6
## So far from decks, from other ropes and from the middle of the bay (m).
const NEAR_DECK := 30.0
const APART := 34.0
const BAY := 110.0
## So many ticks after the last hit another rope comes.
const NEXT := 45

## [x, z in metres, tick when it was hit or run over (-1 = it floats), tick when it came], EACH after EACH.
var barrels: Array[Array] = []
## Hit so far, on this trip, and the most with one broadside.
var hits := 0
var trip := 0
var best := 0
## [tick, x, z, number of the broadside] of balls in the air.
var _flying: Array[Array] = []
var _salvo := 0
var _salvo_hits := 0
## Barrels ships have sailed over, and the broadside whose balls fell last.
var _ran_over := 0
var _falling := 0
## Three with one broadside are told once.
var _full := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## The ship that practises (null = none).
func ship() -> Boat:
	var helm := _sim.governor.helm
	return helm.boat() if helm.aboard and helm.afloat() and Gunnery.armed(helm.boat()) else null


func step() -> void:
	var boat := ship()
	if boat == null:
		if _sim.governor.helm.aboard == 0 and not barrels.is_empty():
			barrels.clear()
			_flying.clear()
			trip = 0
		return
	if barrels.is_empty():
		for i: int in ROPES:
			_put(i, _sim.tick + i * 4)
	_fall()
	for other: Boat in _sim.fleet.boats.values():
		if other.phase in [Boat.Phase.HELM, Boat.Phase.SAIL, Boat.Phase.OUT, Boat.Phase.VOYAGE, Boat.Phase.TO_YARD]:
			var def := _sim.fleet.def_of(other.kind)
			_run_over(other.pose(_sim.tick), def.half_long, def.half_width)
	var king := _sim.harbour.ship
	if king and king.phase != Ship.Phase.MOORED:
		_run_over(king.pose(_sim.tick), 12.0, 3.4)
	for i: int in ROPES:
		if _done(i):
			_put(i, _sim.tick)


## The balls of a broadside are on their way (Gunnery.fire).
func shot_at(boat: Boat, side: int) -> void:
	var shot: Array[float] = boat.shots[Gunnery.at(side)]
	if shot.is_empty() or barrels.is_empty():
		return
	_salvo += 1
	for gun: int in Gunnery.sides(boat):
		var at := Cannonade.fall(shot, gun, Gunnery.sides(boat), side, _sim.tick)
		_flying.append([_sim.tick + ceili(Gunnery.bang(gun) + Cannonade.flight(shot)), at.x, at.y, _salvo, reach(side)])


static func reach(side: int) -> float:
	return BIG_HIT if side == Cannonade.AHEAD else HIT


func floats(i: int) -> bool:
	return i < barrels.size() and int(barrels[i][2]) < 0 and int(barrels[i][3]) <= _sim.tick


func place(i: int) -> Vector2:
	return Vector2(barrels[i][0], barrels[i][1])


## How many barrels a broadside with that aim would hit, if every ball fell right on its mark.
func under(shot: Array[float], guns: int, side: int) -> int:
	var n := 0
	for i: int in barrels.size():
		if floats(i):
			for gun: int in guns:
				if Cannonade.mark(shot, gun, guns, side).distance_to(place(i)) < reach(side):
					n += 1
					break
	return n


## The nearest barrel (INF = there is none).
func nearest(at: Vector2) -> Vector2:
	var out := Vector2.INF
	for i: int in barrels.size():
		if floats(i) and place(i).distance_to(at) < out.distance_to(at):
			out = place(i)
	return out


## Its broadside of now: how many it has hit so far.
func this_salvo() -> int:
	return _salvo_hits


## Balls are still in the air.
func waits() -> bool:
	return not _flying.is_empty()


func ran_over() -> int:
	return _ran_over


func _fall() -> void:
	var left: Array[Array] = []
	for ball: Array in _flying:
		if int(ball[0]) > _sim.tick:
			left.append(ball)
			continue
		if int(ball[3]) != _falling:
			_falling = int(ball[3])
			_salvo_hits = 0
		var at := Vector2(ball[1], ball[2])
		var big: bool = ball.size() > 4 and float(ball[4]) > HIT
		var which := -1
		for i: int in barrels.size():
			if big and floats(i) and place(i).distance_to(at) < float(ball[4]):
				_got(i)  # one big splash takes all that are near
			elif not big and floats(i) and place(i).distance_to(at) < (HIT if which < 0 else place(which).distance_to(at)):
				which = i
		if which >= 0:
			_got(which)
	_flying = left


func _got(i: int) -> void:
	barrels[i][2] = _sim.tick
	hits += 1
	trip += 1
	_salvo_hits += 1
	best = maxi(best, _salvo_hits)
	if hits == 1:
		_sim.chronicle.add(&"first_target", [ship().name])
	if _salvo_hits == EACH and not _full:
		_full = true
		_sim.chronicle.add(&"target_row", [ship().name])


func _run_over(pose: Vector3, half_long: float, half_width: float) -> void:
	var ahead := Vector2(sin(pose.z), cos(pose.z)) * (half_long - 1.0)
	var at := Vector2(pose.x, pose.y)
	for i: int in barrels.size():
		if floats(i) and Geometry2D.get_closest_point_to_segment(place(i), at - ahead, at + ahead).distance_to(place(i)) < half_width + RAM:
			barrels[i][2] = _sim.tick
			_ran_over += 1


func _done(rope: int) -> bool:
	var last := -1
	for k: int in EACH:
		var hit := int(barrels[rope * EACH + k][2])
		if hit < 0:
			return false
		last = maxi(last, hit)
	return _sim.tick - last > NEXT


## A new rope with barrels where there is open water all around; without such a place the old one stays gone.
func _put(rope: int, tick: int) -> void:
	while barrels.size() < (rope + 1) * EACH:
		barrels.append([-999.0, -999.0, _sim.tick, tick])
	var shape := RegionShape.of(_sim.region)
	var size := _sim.region.size
	var from := ship().pose(_sim.tick)
	for k: int in 120:
		var h := absi(hash(Vector3i(_sim.world_seed + rope, _sim.tick, k)))
		var at := Vector2(shape.bay_x + ((h & 1023) / 1023.0 * 2.0 - 1.0) * BAY, size - 34.0 + ((h >> 10) & 1023) / 1023.0 * (34.0 + SeaVoyage.OFFING - 6.0))
		if at.x < 20.0 or at.x > size - 20.0 or at.distance_to(Vector2(from.x, from.y)) < APART:
			continue
		var along := Vector2.from_angle(((h >> 20) & 255) / 255.0 * PI)
		if not _open(at, along) or _crowded(at, rope):
			continue
		for i: int in EACH:
			var p := at + along * GAP * (i - (EACH - 1) * 0.5)
			barrels[rope * EACH + i] = [p.x, p.y, -1, tick]
		return


func _crowded(at: Vector2, rope: int) -> bool:
	for i: int in barrels.size():
		@warning_ignore("integer_division")
		if i / EACH != rope and place(i).distance_to(at) < APART:
			return true
	for crate: Array in _sim.governor.helm.drifting().values():
		if (crate[0] as Vector2).distance_to(at) < 12.0:
			return true
	for boat: Boat in _sim.fleet.boats.values():
		var pose := boat.pose(_sim.tick)
		if boat.phase != Boat.Phase.AWAY and boat != ship() and Vector2(pose.x, pose.y).distance_to(at) < APART:
			return true
		if boat.has_place and (Vector2(boat.place.x, boat.place.y) / 100.0).distance_to(at) < APART:
			return true
	return false


## Water for balls all around, and no deck near.
func _open(at: Vector2, along: Vector2) -> bool:
	for a: int in 12:
		var way := Vector2.from_angle(a * TAU / 12.0)
		for far: float in [6.0, 12.0, 16.0]:
			var p := at + way * far + along * signf(along.dot(way)) * GAP
			if not SeaChart.free_water(_sim, Vector2i(clampi(floori(p.x), 0, _sim.region.size - 1), floori(p.y)), 1.0):
				return false
	return not GovernorHelm.near_deck(_sim, at, NEAR_DECK)


func to_dict() -> Dictionary:
	if hits == 0 and barrels.is_empty():
		return {}
	return {"hits": hits, "best": best, "full": _full, "trip": trip, "barrels": barrels.duplicate(true), "flying": _flying.duplicate(true), "salvo": [_salvo, _salvo_hits, _falling, _ran_over]}


func from_dict(d: Dictionary) -> void:
	hits = int(d.get("hits", 0))
	best = int(d.get("best", 0))
	_full = bool(d.get("full", false))
	trip = int(d.get("trip", 0))
	barrels.clear()
	for b: Array in d.get("barrels", []):
		barrels.append([float(b[0]), float(b[1]), int(b[2]), int(b[3])])
	_flying.clear()
	for b: Array in d.get("flying", []):
		_flying.append([int(b[0]), float(b[1]), float(b[2]), int(b[3]), float(b[4]) if b.size() > 4 else HIT])
	var salvo: Array = d.get("salvo", [0, 0, 0, 0])
	_salvo = int(salvo[0])
	_salvo_hits = int(salvo[1])
	_falling = int(salvo[2])
	_ran_over = int(salvo[3])
