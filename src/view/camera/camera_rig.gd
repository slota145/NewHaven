class_name CameraRig
extends Node3D
## City-builder camera (decision D7): free 360° rotation, zoom, panning over the region.
## The camera looks at a target point on the ground; closer zoom = lower, more cinematic angle,
## farther = more from above. Beyond the highest place over the land the view goes on over the map of the country
## (`highest`, ParchmentView): straight from above, north up. Movement is smoothed. Input comes from CameraInput (mouse, keys, touch).

const MIN_DISTANCE := 8.0
const MAX_DISTANCE := 170.0
const PITCH_NEAR := deg_to_rad(32.0)
const PITCH_FAR := deg_to_rad(62.0)
const SMOOTHING := 12.0
## On the map: straight down (almost: the camera needs to know where up is), and how far (times `farthest`) the view must be
## for the map to be all there.
const PITCH_MAP := deg_to_rad(89.0)
const MAP_FROM := 1.04
const MAP_ALL := 1.5
## At the top the view stops; this much more zooming out (times) lifts it onto the map.
const PULL := 1.2

## Wanted values (input changes these); the shown values follow them smoothly.
## How far away it may go; more over big regions.
var farthest := MAX_DISTANCE
## How far away it may go over the map (0 = there is no map), and how far beyond the region it may look there (m).
var highest := 0.0
var roam := 0.0
## What it looks at, beyond the target, which stays in the region.
var drift := Vector2.ZERO
var target := Vector3.ZERO
var yaw := deg_to_rad(-35.0)
var distance := 60.0
## Region area the target stays in (x, z).
var bounds := Rect2(0, 0, 128, 128)
## Ground height under a point: func(x: float, z: float) -> float.
var ground_height: Callable

## Behind somebody who walks (StrollMode): low, at eye level, the target is the walker. The wanted angle down (radians) and
## how far behind; func(from: Vector3, to: Vector3) -> float says how much of the way back is free of walls and hills.
const FOV := 40.0
const WALK_FOV := 55.0
const WALK_PITCH := Vector2(-0.45, 1.1)
const WALK_DISTANCE := Vector2(2.6, 11.0)
const EYES := 1.55
## Seconds from the sky to the ground.
const LANDING := 1.1
var walking := false
var walk_pitch := 0.26
var walk_distance := 6.0
var walk_reach := WALK_DISTANCE
## A place to look from instead of the one behind the walker, and how far the camera has gone there (0..1).
var eye := Vector3.ZERO
var eye_part := 0.0
var sight: Callable
## At the helm in a battle: the horizon tips (radians), and the view gets wider (degrees).
var tips := 0.0
var wider := 0.0
## The walker stands so far to the right of the middle (m): room for a panel.
var beside := 0.0
var _walk := 0.0
var _free := 1.0
var _above := 60.0
var _shown_beside := 0.0

var camera := Camera3D.new()
var _shown_target := Vector3.ZERO
var _shown_yaw := 0.0
var _shown_distance := 60.0
## How much the camera is raised to stay over a rock it would be inside of (m).
var _lift := 0.0
var _pull := 1.0
## The last zoom went away from the ground, and how long ago (s).
var _outwards := false
var _still := 10.0


func _ready() -> void:
	camera.fov = FOV
	camera.near = 0.2
	camera.far = maxf(600.0, farthest * 3.0)
	add_child(camera)
	snap()


## Jumps to the wanted values without smoothing.
func snap() -> void:
	_clamp()
	_shown_target = _looked_at()
	_shown_yaw = yaw
	_shown_distance = distance
	_lift = _needed_lift()
	_walk = 1.0 if walking else 0.0
	_free = 1.0
	_place()


## Down to somebody who walks there, or up again to where it was before.
func walk(on: bool) -> void:
	if walking == on:
		return
	if on:
		_above = ground_distance()
	walking = on
	if on:
		tips = 0.0
		wider = 0.0
		drift = Vector2.ZERO
		distance = walk_distance
		_free = 1.0
	else:
		distance = clampf(_above, 24.0, 60.0)


func tilt(radians: float) -> void:
	walk_pitch = clampf(walk_pitch + radians, WALK_PITCH.x, WALK_PITCH.y)


## How near to the ground of the walker the camera is (0 = the view from above, 1 = right behind).
func walk_part() -> float:
	return smoothstep(0.0, 1.0, _walk)


func pan(screen_delta: Vector2, viewport_height: float) -> void:
	# a drag across the whole screen moves the ground about as far as the screen shows
	var metres_per_pixel := distance * 0.85 / maxf(viewport_height, 1.0)
	if north():
		metres_per_pixel = lerpf(metres_per_pixel, distance * 2.0 * tan(deg_to_rad(camera.fov * 0.5)) / maxf(viewport_height, 1.0), north())
	move(-screen_delta.x * metres_per_pixel, screen_delta.y * metres_per_pixel)


## Moves the target by metres along the camera's right and forward directions (keyboard).
func move(right_m: float, forward_m: float) -> void:
	var way := lerp_angle(yaw, 0.0, north())
	_look_at(Vector2(target.x, target.z) + drift + Vector2(cos(way), -sin(way)) * right_m + Vector2(-sin(way), -cos(way)) * forward_m)
	_clamp()


func rotate_by(radians: float) -> void:
	if north() > 0.5:
		return  # the map lies with the north up
	yaw = wrapf(yaw + radians, -PI, PI)
	_shown_yaw = yaw - wrapf(yaw - _shown_yaw, -PI, PI)  # turn the short way round


func zoom(factor: float) -> void:
	if walking:
		walk_distance = clampf(walk_distance * factor, walk_reach.x, walk_reach.y)
		distance = walk_distance
		return
	_outwards = factor > 1.0
	_still = 0.0
	if not _outwards:
		_pull = 1.0
	elif distance <= farthest and distance * factor > farthest and highest > farthest:
		_pull *= distance * factor / farthest
		distance = minf(farthest * _pull, highest) if _pull > PULL else farthest
		return
	distance = clampf(distance * factor, MIN_DISTANCE, maxf(farthest, highest))


## Goes to a place in the region and looks at it from so far.
func fly_to(at: Vector2, from: float) -> void:
	target = Vector3(at.x, 0.0, at.y)
	drift = Vector2.ZERO
	distance = from
	_clamp()


## On the map: looks there, from as high as it is.
func look_at_place(at: Vector2) -> void:
	_look_at(at)
	_clamp()


## How much of the map covers the land (0..1).
func map_part() -> float:
	return smoothstep(farthest * MAP_FROM, farthest * (MAP_ALL - 0.06), _shown_distance) if highest > farthest else 0.0


## How far the view has turned to the north and straight down.
func north(d := distance) -> float:
	return smoothstep(farthest * 1.2, farthest * 2.2, d) if highest > farthest else 0.0


## Over the map or on the way there.
func on_map() -> bool:
	return highest > farthest and distance > farthest


## How far away it is over the land; from the map it comes back to the highest place.
func ground_distance() -> float:
	return _above if walking else minf(distance, farthest)


## Turns the camera to look north (the top of the map).
func face_north() -> void:
	if north() > 0.5:
		yaw = 0.0
		return
	rotate_by(wrapf(0.0 - yaw, -PI, PI))


func pitch_for(d: float) -> float:
	return lerpf(lerpf(PITCH_NEAR, PITCH_FAR, smoothstep(MIN_DISTANCE, MAX_DISTANCE * 0.6, d)), PITCH_MAP, north(d))


func _process(delta: float) -> void:
	var k := 1.0 - exp(-SMOOTHING * delta)
	_walk = move_toward(_walk, 1.0 if walking else 0.0, delta / LANDING)
	if walking:
		_follow(delta, k)
		return
	_still += delta
	if _still > 0.6:
		_pull = 1.0
	if _still > 0.25 and on_map() and distance < farthest * MAP_ALL:
		distance = farthest * MAP_ALL if _outwards else farthest  # never half a map
	if drift != Vector2.ZERO:
		_look_at(Vector2(target.x, target.z) + drift)
		_clamp()
	if maxf(distance, _shown_distance) > farthest:
		# evenly at every height, and slowly enough to see the land turn into a drawing
		var slow := 1.0 - exp(-SMOOTHING * 0.45 * delta)
		_shown_distance = exp(lerpf(log(_shown_distance), log(distance), slow))
		_shown_target = _shown_target.lerp(_looked_at(), k if north(_shown_distance) == 1.0 and distance > farthest else slow)
	else:
		_shown_distance = lerpf(_shown_distance, distance, k)
		_shown_target = _shown_target.lerp(_looked_at(), k)
	_shown_yaw = lerpf(_shown_yaw, yaw, k)
	_lift = lerpf(_lift, _needed_lift(), k * 0.7)
	_place()


func _follow(delta: float, k: float) -> void:
	_shown_distance = lerpf(_shown_distance, distance, k * lerpf(0.35, 1.0, _walk))
	_shown_target = _shown_target.lerp(target, lerpf(k * 0.6, 1.0 - exp(-delta * 22.0), walk_part()))
	_shown_yaw = lerpf(_shown_yaw, yaw, minf(k * 1.5, 1.0))
	_lift = lerpf(_lift, 0.0, k)
	_shown_beside = lerpf(_shown_beside, beside, k)
	var free := 1.0
	if sight.is_valid() and _walk > 0.6:
		var eyes := _shown_target + Vector3(0, EYES, 0)
		free = maxf(float(sight.call(eyes, eyes + _offset())), 0.16)
	# in at once, out again slowly
	_free = free if free < _free else lerpf(_free, free, 1.0 - exp(-delta * 3.0))
	_place()


func _looked_at() -> Vector3:
	return target + Vector3(drift.x, 0.0, drift.y)


## The target goes there as far as the region reaches; on the map the look goes on beyond it.
func _look_at(at: Vector2) -> void:
	var inside := at.clamp(bounds.position, bounds.end)
	var wide := bounds.grow(roam * north())
	target = Vector3(inside.x, target.y, inside.y)
	drift = at.clamp(wide.position, wide.end) - inside


func _clamp() -> void:
	target.x = clampf(target.x, bounds.position.x, bounds.end.x)
	target.z = clampf(target.z, bounds.position.y, bounds.end.y)
	if ground_height.is_valid():
		target.y = ground_height.call(target.x, target.z)


func _offset() -> Vector3:
	var pitch := lerpf(pitch_for(_shown_distance), walk_pitch, walk_part())
	var way := lerp_angle(_shown_yaw, 0.0, north(_shown_distance))
	return Vector3(sin(way) * cos(pitch), sin(pitch), cos(way) * cos(pitch)) * _shown_distance


func _needed_lift() -> float:
	if not ground_height.is_valid() or north(_shown_distance) > 0.0:
		return 0.0
	var at := _shown_target + _offset()
	var highest := -INF
	for d: Vector2 in [Vector2.ZERO, Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
		highest = maxf(highest, float(ground_height.call(at.x + d.x, at.z + d.y)))
	return maxf(highest + 1.5 - at.y, 0.0)


func _place() -> void:
	var near := walk_part()
	var at := _shown_target + Vector3(0, EYES * near, 0)
	camera.h_offset = -_shown_beside * near
	camera.fov = lerpf(FOV, WALK_FOV + wider, near)
	var from := at + _offset() * lerpf(1.0, _free, near) + Vector3(0, _lift * (1.0 - near), 0)
	if eye_part > 0.0:
		camera.global_position = from.lerp(eye, eye_part * near)
		camera.look_at(camera.global_position - _offset(), Vector3.UP)
	else:
		camera.global_position = from
		camera.look_at(at, Vector3.UP)
	if tips != 0.0:
		camera.rotate_object_local(Vector3.BACK, tips * near)
