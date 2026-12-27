class_name CameraRig
extends Node3D
## City-builder camera (decision D7): free 360° rotation, zoom, panning over the region.
## The camera looks at a target point on the ground; closer zoom = lower, more cinematic angle,
## farther = more from above. Movement is smoothed. Input comes from CameraInput (mouse, keys, touch).

const MIN_DISTANCE := 8.0
const MAX_DISTANCE := 170.0
const PITCH_NEAR := deg_to_rad(32.0)
const PITCH_FAR := deg_to_rad(62.0)
const SMOOTHING := 12.0

## Wanted values (input changes these); the shown values follow them smoothly.
## How far away it may go; more over big regions.
var farthest := MAX_DISTANCE
var target := Vector3.ZERO
var yaw := deg_to_rad(-35.0)
var distance := 60.0
## Region area the target stays in (x, z).
var bounds := Rect2(0, 0, 128, 128)
## Ground height under a point: func(x: float, z: float) -> float.
var ground_height: Callable

var camera := Camera3D.new()
var _shown_target := Vector3.ZERO
var _shown_yaw := 0.0
var _shown_distance := 60.0
## How much the camera is raised to stay over a rock it would be inside of (m).
var _lift := 0.0


func _ready() -> void:
	camera.fov = 40.0
	camera.near = 0.2
	camera.far = maxf(600.0, farthest * 3.0)
	add_child(camera)
	snap()


## Jumps to the wanted values without smoothing.
func snap() -> void:
	_clamp()
	_shown_target = target
	_shown_yaw = yaw
	_shown_distance = distance
	_lift = _needed_lift()
	_place()


func pan(screen_delta: Vector2, viewport_height: float) -> void:
	# a drag across the whole screen moves the ground about as far as the screen shows
	var metres_per_pixel := distance * 0.85 / maxf(viewport_height, 1.0)
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	target -= (right * screen_delta.x - forward * screen_delta.y) * metres_per_pixel
	_clamp()


## Moves the target by metres along the camera's right and forward directions (keyboard).
func move(right_m: float, forward_m: float) -> void:
	target += Vector3(cos(yaw), 0.0, -sin(yaw)) * right_m + Vector3(-sin(yaw), 0.0, -cos(yaw)) * forward_m
	_clamp()


func rotate_by(radians: float) -> void:
	yaw = wrapf(yaw + radians, -PI, PI)
	_shown_yaw = yaw - wrapf(yaw - _shown_yaw, -PI, PI)  # turn the short way round


func zoom(factor: float) -> void:
	distance = clampf(distance * factor, MIN_DISTANCE, farthest)


## Turns the camera to look north (the top of the map).
func face_north() -> void:
	rotate_by(wrapf(0.0 - yaw, -PI, PI))


func pitch_for(d: float) -> float:
	return lerpf(PITCH_NEAR, PITCH_FAR, smoothstep(MIN_DISTANCE, MAX_DISTANCE * 0.6, d))


func _process(delta: float) -> void:
	var k := 1.0 - exp(-SMOOTHING * delta)
	_shown_target = _shown_target.lerp(target, k)
	_shown_yaw = lerpf(_shown_yaw, yaw, k)
	_shown_distance = lerpf(_shown_distance, distance, k)
	_lift = lerpf(_lift, _needed_lift(), k * 0.7)
	_place()


func _clamp() -> void:
	target.x = clampf(target.x, bounds.position.x, bounds.end.x)
	target.z = clampf(target.z, bounds.position.y, bounds.end.y)
	if ground_height.is_valid():
		target.y = ground_height.call(target.x, target.z)


func _offset() -> Vector3:
	var pitch := pitch_for(_shown_distance)
	return Vector3(sin(_shown_yaw) * cos(pitch), sin(pitch), cos(_shown_yaw) * cos(pitch)) * _shown_distance


func _needed_lift() -> float:
	if not ground_height.is_valid():
		return 0.0
	var at := _shown_target + _offset()
	var highest := -INF
	for d: Vector2 in [Vector2.ZERO, Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
		highest = maxf(highest, float(ground_height.call(at.x + d.x, at.z + d.y)))
	return maxf(highest + 1.5 - at.y, 0.0)


func _place() -> void:
	camera.global_position = _shown_target + _offset() + Vector3(0, _lift, 0)
	camera.look_at(_shown_target, Vector3.UP)
