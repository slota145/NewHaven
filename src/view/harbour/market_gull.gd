class_name MarketGull
extends RefCounted
## A gull with an interest in the fish market: sits somewhere high and looks innocent, glides down, takes a fish from
## under the seller's nose, carries it up again and swallows it. Only a decoration: no fish is taken from the stock.

enum Does { AWAY, COME, SIT, GO, GRAB, BACK, EAT, LEAVE }

const GLIDE := 1.9
const COMES := 4.0

var does := Does.AWAY
## Seconds since it began that.
var since := 0.0
var at := Vector3.ZERO
var yaw := 0.0
## For gull.gdshader: the lift of the wings, and 1 = sitting with folded wings.
var wings := 0.0
var folded := 0.0
var lean := 0.0
## The place on the counter it has robbed (-1 = none).
var slot := -1
var _perch := Vector3.ZERO
var _goal := Vector3.ZERO
var _sky := Vector3.ZERO
var _left := 2.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()


func _init(perch: Vector3, sky: Vector3, salt: int) -> void:
	_rng.seed = salt
	_perch = perch
	_sky = sky
	at = sky
	_left = _rng.randf_range(1.0, 6.0)


## It has a fish in its beak.
func has_fish() -> bool:
	return does == Does.BACK or does == Does.EAT and since < 3.2


func robs() -> bool:
	return does == Does.GRAB or does == Does.GO and since > GLIDE * 0.55 or does == Does.BACK


func seen() -> bool:
	return does != Does.AWAY


## fish: places on the counters where fish lies, with their number. Returns true when it calls.
func live(delta: float, fish: Dictionary[int, Vector3], asleep: bool) -> bool:
	since += delta
	_clock += delta
	var calls := false
	match does:
		Does.AWAY:
			_left -= delta
			if _left <= 0.0 and not asleep and not fish.is_empty():
				_begin(Does.COME)
		Does.COME:
			if since > COMES:
				_begin(Does.SIT)
				_left = _rng.randf_range(5.0, 12.0)
				calls = true
		Does.SIT:
			_left -= delta
			if asleep or fish.is_empty():
				_begin(Does.LEAVE)
			elif _left <= 0.0:
				var all := fish.keys()
				slot = all[_rng.randi() % all.size()]
				_goal = fish[slot] + Vector3(0, 0.27, 0)
				_begin(Does.GO)
		Does.GO:
			if since > GLIDE:
				_begin(Does.GRAB)
		Does.GRAB:
			if since > 0.55:
				_begin(Does.BACK)
				calls = true
		Does.BACK:
			if since > GLIDE:
				_begin(Does.EAT)
		Does.EAT:
			if since > 6.0:
				slot = -1
				_begin(Does.SIT if _rng.randf() < 0.5 else Does.LEAVE)
				_left = _rng.randf_range(14.0, 30.0)
		Does.LEAVE:
			if since > COMES:
				_begin(Does.AWAY)
				_left = _rng.randf_range(6.0, 20.0)
	_pose()
	return calls


func _begin(what: Does) -> void:
	does = what
	since = 0.0


func _pose() -> void:
	folded = 0.0
	lean = 0.0
	wings = sin(_clock * 9.0) * 0.8
	match does:
		Does.COME:
			_fly(_sky, _perch, since / COMES, 0.0)
		Does.LEAVE, Does.AWAY:
			_fly(_perch, _sky, clampf(since / COMES, 0.0, 1.0) if does == Does.LEAVE else 1.0, 0.0)
		Does.GO:
			_fly(_perch, _goal, since / GLIDE, 0.25)
			wings = 0.35 + 0.1 * sin(_clock * 5.0) if since < GLIDE * 0.75 else sin(_clock * 16.0) * 0.8
			lean = 0.35 * sin(clampf(since / GLIDE, 0.0, 1.0) * PI)
		Does.GRAB:
			at = _goal
			wings = sin(_clock * 18.0) * 0.9
			lean = 0.75
		Does.BACK:
			_fly(_goal, _perch, since / GLIDE, 0.5)
			wings = sin(_clock * 14.0) * 0.95
			lean = -0.25 * sin(clampf(since / GLIDE, 0.0, 1.0) * PI)
		Does.SIT:
			at = _perch
			folded = 1.0
			# looks at the fish, then elsewhere, as if it had only come for the view
			yaw = lerp_angle(yaw, _yaw_to_goal() + 1.1 * sin(floorf(_clock * 0.4) * 2.3), 0.08)
			lean = 0.12 if fmod(_clock, 7.0) < 1.5 else 0.0
		Does.EAT:
			at = _perch
			folded = 1.0
			lean = -0.75 * absf(sin(since * 3.4)) if since < 3.2 else 0.1 * sin(since * 6.0)


func _yaw_to_goal() -> float:
	return atan2(_goal.x - _perch.x, _goal.z - _perch.z) if _goal != Vector3.ZERO else 0.0


func _fly(from: Vector3, to: Vector3, share: float, high: float) -> void:
	var u := smoothstep(0.0, 1.0, clampf(share, 0.0, 1.0))
	at = from.lerp(to, u) + Vector3(0, high * sin(PI * u), 0)
	if Vector2(to.x - from.x, to.z - from.z).length_squared() > 0.01:
		yaw = atan2(to.x - from.x, to.z - from.z)
	folded = smoothstep(0.96, 1.0, share) if does == Does.COME or does == Does.BACK else 1.0 - smoothstep(0.0, 0.08, share)
