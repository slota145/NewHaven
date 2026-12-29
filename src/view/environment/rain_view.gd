class_name RainView
extends Node3D
## How a shower looks: the streaks of rain, wet ground with puddles (terrain.gdshader), rings on the water, and the splashes
## of children. The grey sky is DayNightView's. The weather itself is the simulation's (Weather); this only shows it.

const STREAKS := 1500
const SHADER := preload("res://assets/shaders/rain.gdshader")
## Seconds in which the picture follows the weather (when the game runs fast, or a feast stops the rain).
const FOLLOWS := 1.5
## Drops of one splash, how long they fly and how long the puddle under a child stays (s).
const DROPS := 9
const FLY := 0.42
const STAYS := 5.0
const WATER := Color(0.66, 0.76, 0.84, 0.0)

var rig: CameraRig
var buildings: BuildingsView
var region_view: RegionView
## What is shown now, 0..1.
var rain := 0.0
var wet := 0.0
## How hard a storm blows now, 0..1: for ships, boats and gulls.
static var gale := 0.0

var _sim: Simulation
var _clock: SimClock
var _node := MeshInstance3D.new()
var _material := ShaderMaterial.new()
var _drops := MultiMesh.new()
var _pools := MultiMesh.new()
## [place, age (s), number]
var _splashes: Array[Array] = []
## Puddles under children: cell -> [place, seconds left].
var _puddles: Dictionary[Vector2i, Array] = {}
var _count := 0


func setup(sim: Simulation, clock: SimClock, ground: Material) -> void:
	_sim = sim
	_clock = clock
	gale = 0.0
	_material.shader = SHADER
	_node.mesh = _streaks()
	_node.material_override = _material
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.custom_aabb = AABB(Vector3(-500, -100, -500), Vector3(2000, 400, 2000))
	_node.visible = false
	add_child(_node)
	var drop := MeshBuilder.new()
	drop.box(Vector3(-0.03, -0.03, -0.03), Vector3(0.03, 0.03, 0.03), WATER)
	var pool := MeshBuilder.new()
	for z: int in range(-4, 4):
		for x: int in range(-4, 4):
			# round, with a ragged rim
			if Vector2(x + 0.5, z + 0.5).length() < 3.5 + 0.7 * float(posmod(x * 5 + z * 3, 3)) / 2.0:
				pool.quad(Vector3(x, 0, z) * 0.1, Vector3(x + 1, 0, z) * 0.1, Vector3(x + 1, 0, z + 1) * 0.1, Vector3(x, 0, z + 1) * 0.1,
					Vector3.UP, WATER.darkened(0.2 + 0.06 * posmod(x + z * 3, 3)))
	for pair: Array in [[_drops, drop, 160], [_pools, pool, 16]]:
		var mm: MultiMesh = pair[0]
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = (pair[1] as MeshBuilder).build()
		mm.instance_count = pair[2]
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = ground
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(sim.region.size + 4, 70, sim.region.size + 4))
		add_child(node)


## Somebody jumps into a puddle here.
func splash(at: Vector3) -> void:
	_count += 1
	_splashes.append([at, 0.0, _count])
	_puddles[Vector2i(floori(at.x * 2.0), floori(at.z * 2.0))] = [at, STAYS]


func _process(delta: float) -> void:
	if _sim == null:
		return
	var time := _sim.tick + (_clock.alpha() if _clock else 0.0)
	var step := delta / FOLLOWS if _sim.weather.forced < 0.0 else 1.0
	rain = move_toward(rain, _sim.weather.rain_at(time), step)
	wet = move_toward(wet, _sim.weather.wet_at(time), step)
	if region_view:
		region_view.set_rain(wet, rain)
	var blows := move_toward(gale, _sim.weather.gale_at(time), delta / FOLLOWS if _sim.weather.forced_gale < 0.0 else 1.0)
	if blows != gale:
		gale = blows
		_material.set_shader_parameter("gale", gale)
		if region_view:
			region_view.set_gale(gale)
		if buildings:
			buildings.set_gale(gale)
	_fall()
	_splash(delta)


func _fall() -> void:
	_node.visible = rain > 0.01 and rig != null
	if not _node.visible:
		return
	var far := rig.distance
	var wide := clampf(far * 1.5, 26.0, 190.0)
	var box := Vector3(wide, clampf(far * 1.05, 16.0, 120.0), wide)
	_material.set_shader_parameter("strength", 0.25 + 0.75 * rain if rain > 0.15 else rain * 2.4)
	_material.set_shader_parameter("box", box)
	# more of it on the camera's side: there one looks through the rain
	var towards := rig.camera.global_position - rig.target
	_material.set_shader_parameter("centre", Vector3(rig.target.x + towards.x * 0.3, rig.target.y + box.y * 0.5 - 2.0, rig.target.z + towards.z * 0.3))
	_material.set_shader_parameter("size", clampf(far / 20.0, 0.8, 7.0))
	_material.set_shader_parameter("dry", buildings.open_rect() if buildings else Vector4.ZERO)


func _splash(delta: float) -> void:
	var n := 0
	for i: int in range(_splashes.size() - 1, -1, -1):
		var s := _splashes[i]
		s[1] += delta
		var t: float = s[1] / FLY
		if t >= 1.0:
			_splashes.remove_at(i)
			continue
		for k: int in DROPS:
			if n >= _drops.instance_count:
				break
			var way := Vector2.from_angle(k * TAU / DROPS + (s[2] as int) * 1.7) * (0.16 + 0.34 * t * (0.7 + 0.1 * (k % 4)))
			var up := 0.05 + (0.28 + 0.09 * (k % 3)) * 4.0 * t * (1.0 - t)
			_drops.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * (1.2 - 0.6 * t)), (s[0] as Vector3) + Vector3(way.x, up, way.y)))
			n += 1
	_drops.visible_instance_count = n
	n = 0
	for key: Vector2i in _puddles.keys():
		var p := _puddles[key]
		p[1] -= delta
		if p[1] <= 0.0:
			_puddles.erase(key)
		elif n < _pools.instance_count:
			var size := smoothstep(0.0, 1.0, p[1] as float)
			_pools.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(size, 1.0, size)), (p[0] as Vector3) + Vector3(0, 0.015, 0)))
			n += 1
	_pools.visible_instance_count = n


static func _streaks() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var points := PackedVector3Array()
	var corners := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i: int in STREAKS:
		var at := Vector3(rng.randf(), rng.randf(), rng.randf())
		var c := Color(float(i) / STREAKS, rng.randf(), rng.randf())
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			points.append(at)
			corners.append(corner)
			colors.append(c)
		for k: int in [0, 1, 2, 0, 2, 3]:
			indices.append(i * 4 + k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = corners
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
