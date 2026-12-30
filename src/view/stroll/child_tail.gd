class_name ChildTail
extends RefCounted
## Children who play near by march behind the governor for a while, one after the other in the same footsteps, and run back to
## their play. Only in the picture: for the simulation they play on where they were.

const MOST := 4
const NEAR := 7.0
const FAR := 45.0
const APART := 3
const TREAD := 0.4
const STAY := Vector2(35.0, 70.0)
const AGAIN := 150.0
const HURRY := 5.4
## Whoever has not found the way back by then is simply there.
const LOST := 25.0
const KEEP := 700

class Follower:
	var id := 0
	var at := Vector2.ZERO
	## Where they play, for the simulation.
	var home := Vector2.ZERO
	var yaw := 0.0
	var speed := 0.0
	var walked := 0.0
	## The footstep they go to, and the one they joined at.
	var mark := 0
	var joined := 0
	var stay := 0.0
	var leaves := false
	var late := 0.0

var followers: Dictionary[int, Follower] = {}
## func(at: Vector2) -> bool: nothing stands there.
var free: Callable
var _trail: Array[Vector2] = []
var _rest: Dictionary[int, float] = {}
var _time := 0.0


func has(id: int) -> bool:
	return followers.has(id)


func clear() -> void:
	followers.clear()
	_trail.clear()


## Somebody who may come along: they stand and play near by.
func fits(id: int, at: Vector2, who: Vector2) -> bool:
	return followers.size() < MOST and not has(id) and at.distance_to(who) < NEAR and _time >= _rest.get(id, 0.0)


func join(id: int, at: Vector2) -> bool:
	var best := -1
	for i: int in range(maxi(_trail.size() - 40, 0), _trail.size()):
		if best < 0 or _trail[i].distance_squared_to(at) < _trail[best].distance_squared_to(at):
			best = i
	if best < 0:
		return false
	for k: int in range(1, 9):
		if not free.call(at.lerp(_trail[best], k / 8.0)):
			return false
	var f := Follower.new()
	f.id = id
	f.at = at
	f.home = at
	f.mark = best
	f.joined = best
	f.stay = randf_range(STAY.x, STAY.y)
	followers[id] = f
	return true


## who: where the governor is; plays: func(id: int) -> bool; place: func(id: int) -> Vector2, INF when indoors.
func step(who: Vector2, plays: Callable, place: Callable, delta: float) -> void:
	_time += delta
	if _trail.is_empty() or _trail[-1].distance_to(who) >= TREAD:
		_trail.append(who)
		if _trail.size() > KEEP:
			_trail.pop_front()
			for f: Follower in followers.values():
				f.mark = maxi(f.mark - 1, 0)
				f.joined = maxi(f.joined - 1, 0)
	var row := 0
	for id: int in followers.keys():
		var f: Follower = followers[id]
		var spot: Vector2 = place.call(id)
		if spot != Vector2.INF:
			f.home = spot
		f.stay -= delta
		f.leaves = f.leaves or f.stay <= 0.0 or not plays.call(id) or f.home.distance_to(who) > FAR
		if f.leaves:
			f.late += delta
		else:
			row += 1
		if _walk(f, _trail.size() - 1 - row * APART, who, delta) or f.late > LOST:
			followers.erase(id)
			_rest[id] = _time + AGAIN


## True when they are back at their play.
func _walk(f: Follower, last: int, who: Vector2, delta: float) -> bool:
	var wanted := 0.0
	if f.leaves:
		wanted = HURRY
	elif f.mark <= last:
		wanted = clampf(1.0 + (last - f.mark) * TREAD * 1.6, 0.0, HURRY)
	f.speed = move_toward(f.speed, wanted, delta * 14.0)
	var left := f.speed * delta if wanted > 0.0 else 0.0
	if wanted <= 0.0:
		f.speed = 0.0
	var before := f.at
	var back := false
	while left > 0.0001:
		var to := f.home if f.leaves and f.mark < f.joined else _trail[f.mark]
		var d := f.at.distance_to(to)
		f.at = f.at.move_toward(to, left)
		if d > left:
			break
		left -= d
		if f.leaves:
			if f.mark < f.joined:
				back = true
				break
			f.mark -= 1
			if f.mark < 0:
				f.mark = 0
				f.joined = 1
		elif f.mark < last:
			f.mark += 1
		else:
			break
	var gone := f.at - before
	f.walked += gone.length()
	var look := gone if gone.length() > 0.001 else who - f.at
	if gone.length() <= 0.001:
		f.speed = 0.0
	f.yaw = lerp_angle(f.yaw, atan2(look.x, look.y), 1.0 - exp(-delta * 10.0))
	return back


func pose(id: int) -> float:
	var f: Follower = followers[id]
	if f.speed < 0.2:
		return 0.0
	if f.speed > 3.4:
		return GovernorView.RUNS + fmod(f.walked / 1.7, 1.0) * 0.98
	return 1.0 + fmod(f.walked / 1.1, 1.0) * 0.98
