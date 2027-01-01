class_name BowSpray
extends MultiMeshInstance3D
## Water that a fast bow throws up on the open sea: a little all the time, and a white burst to both sides whenever it comes down into a
## wave. Cubes, as everything here.

const MOST := 440
const FALLS := 9.8
## Ships farther from the player than this throw nothing (m).
const NEAR := 120.0
## Below this speed the bow only parts the water (m/s).
const SLOW := 1.6
const WHITES: Array[Color] = [Color("#f4fbfa"), Color("#dff1f3"), Color("#bfe0e8")]


class Drop:
	extends RefCounted
	var at := Vector3.ZERO
	var goes := Vector3.ZERO
	var size := 0.2
	var turn := 0.0
	var color := Color.WHITE


var drops: Array[Drop] = []
## How deep the bow of each ship was in the water before, and what is still to come of its next cube.
var _deep: Dictionary[int, float] = {}
var _rest: Dictionary[int, float] = {}
var _rng := RandomNumberGenerator.new()


func setup() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	multimesh.mesh = box
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.roughness = 0.5
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4000, -10, -4000), Vector3(8000, 80, 8000))
	_rng.seed = 11


func clear() -> void:
	drops.clear()
	_deep.clear()
	_rest.clear()
	multimesh.visible_instance_count = 0


## One ship: its hull, where its bow meets the water (m from its middle), its speed (m/s), and how much of it all (0..1).
func plough(id: int, hull: Transform3D, bow: float, wide: float, speed: float, level: float, delta: float, much := 1.0) -> void:
	var at := hull * Vector3(0, 0, bow)
	var water := level + Waves.height(at.x, at.z)
	var deep := water - at.y
	var dives: float = (deep - _deep.get(id, deep)) / maxf(delta, 0.001)
	_deep[id] = deep
	if speed < SLOW or delta <= 0.0:
		return
	var fast := clampf((speed - SLOW) / 4.5, 0.0, 1.3)
	var hard := clampf(dives * 0.8, 0.0, 1.6) * fast
	var n: float = _rest.get(id, 0.0) + delta * much * (55.0 * fast + 240.0 * hard)
	_rest[id] = n - floorf(n)
	var ahead := hull.basis.z
	ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	var aside := Vector3(ahead.z, 0, -ahead.x)
	for i: int in mini(floori(n), 30):
		if drops.size() >= MOST:
			return
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var d := Drop.new()
		# along the first metres of the side, more of it at the very bow
		var back := _rng.randf() * _rng.randf()
		var burst := _rng.randf() < hard * 0.8
		d.at = Vector3(at.x, water + 0.1, at.z) - ahead * back * bow * 0.42 + aside * side * (0.25 + wide * sqrt(back) * 1.05)
		d.goes = ahead * speed * _rng.randf_range(0.45, 0.8) + aside * side * _rng.randf_range(1.0, 4.4 if burst else 2.4) + Vector3.UP * (_rng.randf_range(2.5, 4.0 + 3.0 * minf(hard, 1.0)) * (1.0 - 0.6 * back) if burst else _rng.randf_range(0.8, 2.3))
		d.size = _rng.randf_range(0.14, 0.42) * (1.0 - 0.5 * back) if burst else _rng.randf_range(0.1, 0.24)
		d.turn = _rng.randf() * TAU
		d.color = WHITES[_rng.randi() % 3]
		drops.append(d)


func step(delta: float, level: float) -> void:
	for i: int in range(drops.size() - 1, -1, -1):
		var d := drops[i]
		d.goes.y -= FALLS * delta
		d.at += d.goes * delta
		if d.goes.y < 0.0 and d.at.y < level + Waves.height(d.at.x, d.at.z):
			drops[i] = drops.back()
			drops.pop_back()
	for i: int in drops.size():
		var d := drops[i]
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, d.turn).scaled(Vector3.ONE * d.size), d.at))
		multimesh.set_instance_color(i, d.color)
	multimesh.visible_instance_count = drops.size()
