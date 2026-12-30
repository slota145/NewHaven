class_name SkyView
extends Node3D
## What one sees looking up: the sun or the moon, stars and clouds made of cubes. From above nobody ever looks there, so it
## is only drawn while the governor walks (CameraRig.walk_part).

const STARS := 260
const CLOUDS := 16
## Of the farthest the camera sees.
const FAR := 0.9
const CLOUD_HEIGHT := Vector2(70.0, 130.0)

var _stars := MultiMeshInstance3D.new()
var _clouds: Array[MeshInstance3D] = []
var _places: Array[Vector3] = []
var _disc := MeshInstance3D.new()
var _star_material := _plain()
var _cloud_material := _plain()
var _disc_material := _plain()


func _init() -> void:
	name = "Sky"
	visible = false
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var star := QuadMesh.new()
	star.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = star
	mm.instance_count = STARS
	for i: int in STARS:
		var way := Vector3(random.randf_range(-1, 1), random.randf_range(0.03, 1), random.randf_range(-1, 1)).normalized()
		var big := 0.0026 if i % 9 else 0.0052
		mm.set_instance_transform(i, Transform3D(Basis.looking_at(way, Vector3.UP if way.y < 0.98 else Vector3.RIGHT).scaled_local(Vector3.ONE * big), way))
	_stars.multimesh = mm
	_stars.material_override = _star_material
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stars)
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 0.1)
	_disc.mesh = box
	_disc.material_override = _disc_material
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_disc)
	_cloud_material.vertex_color_use_as_albedo = true
	_cloud_material.vertex_color_is_srgb = true
	for i: int in CLOUDS:
		var cloud := MeshInstance3D.new()
		cloud.mesh = _cloud(random)
		cloud.material_override = _cloud_material
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloud)
		_clouds.append(cloud)
		_places.append(Vector3(random.randf_range(-1, 1), random.randf_range(CLOUD_HEIGHT.x, CLOUD_HEIGHT.y), random.randf_range(-1, 1)))


static func _plain() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## A few flat boxes: light above, a little darker below.
static func _cloud(random: RandomNumberGenerator) -> ArrayMesh:
	var m := MeshBuilder.new()
	var long := random.randf_range(26.0, 48.0)
	for i: int in 5:
		var wide := long * random.randf_range(0.3, 0.6) * (0.7 if i else 1.4)
		var x := (random.randf() - 0.5) * long * (1.0 if i else 0.0)
		var z := (random.randf() - 0.5) * long * 0.4
		var low := 0.0 if i < 3 else 4.0
		m.box(Vector3(x - wide * 0.5, low, z - wide * 0.32), Vector3(x + wide * 0.5, low + 4.0 + (2.0 if i == 0 else 0.0), z + wide * 0.32), Color(1, 1, 1, 1), true, 0.93)
	return m.build()


## sky: its colour, night and clouds 0..1, light: where the sun or the moon stands, now: seconds.
func show_from(camera: Camera3D, part: float, sky: Color, night: float, clouds: float, light: Vector3, now: float) -> void:
	visible = part > 0.4
	if not visible:
		return
	var far := camera.far * FAR
	global_position = camera.global_position
	_stars.scale = Vector3.ONE * far
	_stars.rotation.y = now * 0.002
	_star_material.albedo_color = Color(1.0, 0.98, 0.9, night * night * (1.0 - clouds))
	_stars.visible = _star_material.albedo_color.a > 0.02
	var size := far * (0.05 if night > 0.5 else 0.062)
	_disc.transform = Transform3D(Basis.looking_at(light, Vector3.UP).scaled_local(Vector3.ONE * size), light * far * 0.97)
	_disc_material.albedo_color = Color(Color("#f3efdc") if night > 0.5 else Color("#fff0b0"), 1.0 - smoothstep(0.35, 0.8, clouds))
	_disc.visible = _disc_material.albedo_color.a > 0.02
	var bright := lerpf(1.0, 0.16, night) * (1.0 - 0.4 * clouds)
	var tint := Color(bright, bright, bright).lerp(sky, 0.25 + 0.5 * clouds)
	_cloud_material.albedo_color = Color(tint.r, tint.g, tint.b, 0.92)
	# they stay where they are over the land and drift away slowly
	var wide := minf(far * 0.8, 480.0)
	for i: int in CLOUDS:
		var p := _places[i]
		var x := wrapf(p.x * wide + now * 1.1 - global_position.x, -wide, wide)
		var z := wrapf(p.z * wide + now * 0.4 - global_position.z, -wide, wide)
		_clouds[i].position = Vector3(x, p.y - global_position.y * 0.5, z)
		# at the edge they come and go
		_clouds[i].scale = Vector3.ONE * clampf((wide - maxf(absf(x), absf(z))) / (wide * 0.2), 0.01, 1.0)
