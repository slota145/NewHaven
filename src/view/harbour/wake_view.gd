class_name WakeView
extends MultiMeshInstance3D
## The wakes of all ships and rowing boats, one draw. A hull leaves voxels of foam where it really is: two lines from its bow,
## pushed aside, and churned water behind its stern. What it has left stays there, so the wake bends where the ship turned.
## Each voxel is written once; its shader (foam.gdshader) lets it drift, sink and go out.

const MOST := 3600
## As in the shader.
const ROUND := 1024.0
## Metres between two rows of foam.
const STEP := 0.45
## A hull that is further away than this from where it was has been put there, not sailed (m).
const JUMP := 14.0

var _clock: SimClock
var _look := ShaderMaterial.new()
## Of each hull: where it was (x, z), and the way since its last foam.
var _last: Dictionary[int, Vector3] = {}
var _next := 0
var _now := 0.0
var _until := 0.0
var _delta := 0.0
var _rng := RandomNumberGenerator.new()
## Somebody steers a ship: it sails in real seconds, though the game may be paused.
var steered := false
## Where the last foam was left.
var newest := Vector2.ZERO


func setup(clock: SimClock, water_y: float, size: float) -> void:
	_clock = clock
	_look.shader = preload("res://assets/shaders/foam.gdshader")
	_look.render_priority = 1
	_look.set_shader_parameter("trail", true)
	_look.set_shader_parameter("water_y", water_y)
	Waves.join(_look)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = voxel()
	multimesh.instance_count = MOST
	for i: int in MOST:
		multimesh.set_instance_custom_data(i, Color(0, 0, 0, 0))
		multimesh.set_instance_color(i, Color(0, 0, 0, 0))
	material_override = _look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, -5, -200), Vector3(size + 400, 20, size + 600))
	# before the hulls: they leave foam at the time of this frame
	process_priority = -2
	visible = false


## The edge of a hull, a flat mesh in its own space.
static func edge_look(water_y: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/foam.gdshader")
	m.render_priority = 1
	m.set_shader_parameter("water_y", water_y)
	Waves.join(m)
	return m


## A cube without a bottom, 1 m, its middle on the water.
static func voxel() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.5, 0, -0.5), Vector3(0.5, 1, 0.5), Color.WHITE)
	return m.build()


func _process(delta: float) -> void:
	_delta = delta * (1 if steered else _clock.speed() if _clock and not _clock.paused else 0)
	_now += _delta
	visible = _now < _until
	_look.set_shader_parameter("now", fmod(_now, ROUND))


## A hull is there now: x, z, direction. half: half its width and length at the water (m); life: how long its foam stays (s).
func sail(id: int, pose: Vector3, half: Vector2, life: float) -> void:
	var at := Vector2(pose.x, pose.y)
	var before: Vector3 = _last.get(id, Vector3(at.x, at.y, 0.0))
	var way := at - Vector2(before.x, before.y)
	var gone := way.length()
	if gone > JUMP or not _last.has(id):
		_last[id] = Vector3(at.x, at.y, 0.0)
		return
	if gone < 0.0001 or _delta <= 0.0:
		return
	var speed := gone / _delta
	var ahead := Vector2(sin(pose.z), cos(pose.z))
	var since := before.z + gone
	var steps := floori(since / STEP)
	_last[id] = Vector3(at.x, at.y, since - steps * STEP)
	# slow ones hardly ruffle the water
	var strong := smoothstep(0.35, 2.6, speed)
	if strong <= 0.0:
		return
	var side := Vector2(ahead.y, -ahead.x)
	# astern the stern goes first
	var fore := signf(way.dot(ahead)) if absf(way.dot(ahead)) > 0.0001 else 1.0
	for i: int in steps:
		var middle := at - way * minf(((steps - 1 - i) * STEP + _last[id].z) / gone, 1.0)
		for s: int in [-1, 1]:
			for j: int in 3:
				if _rng.randf() > 0.3 + 0.6 * strong:
					continue
				var from := middle + ahead * fore * half.y * (0.62 - 0.25 * j) + side * s * half.x * (0.74 + 0.25 * j + _rng.randf() * 0.2)
				var out := side * s * speed * _rng.randf_range(0.24, 0.36) - ahead * fore * speed * 0.05
				_leave(from, out, life * _rng.randf_range(0.5, 1.0), Color(0, (0.2 if j == 0 else 0.08) * strong * minf(half.x, 1.6), _rng.randf_range(0.16, 0.36), _rng.randf_range(0.5, 0.95)))
		for j: int in ceili(half.x * 2.2):
			if _rng.randf() > 0.8 * strong:
				continue
			var from := middle - ahead * fore * half.y * _rng.randf_range(0.9, 1.05) + side * half.x * _rng.randf_range(-0.8, 0.8)
			var out := Vector2(_rng.randf_range(-0.22, 0.22), _rng.randf_range(-0.22, 0.22)) + ahead * fore * speed * 0.04
			_leave(from, out, life * _rng.randf_range(0.35, 1.15), Color(0, 0.04, _rng.randf_range(0.18, 0.42), _rng.randf_range(0.3, 0.8)))


func _leave(at: Vector2, out: Vector2, life: float, look: Color) -> void:
	multimesh.set_instance_transform(_next, Transform3D(Basis.IDENTITY, Vector3(at.x, 0, at.y)))
	multimesh.set_instance_custom_data(_next, Color(fmod(_now, ROUND), life, out.x, out.y))
	multimesh.set_instance_color(_next, look)
	newest = at
	_next = (_next + 1) % MOST
	_until = maxf(_until, _now + life)


## The place where the next voxel goes.
func left() -> int:
	return _next
