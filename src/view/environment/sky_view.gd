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
## Steps of light around a setting sun.
var _halo: Array[MeshInstance3D] = []
## The sky over a sunset or a storm is not of one colour (the shared material shows one of both).
var _dome := MeshInstance3D.new()
var _domes: Array[ArrayMesh] = []

## In the order of SeaSky.Kind.
enum Over { NOTHING, SUNSET, FOG, STORM }
## Height above the horizon (degrees), colour, how much of it; right at the horizon it is the colour of the mist.
const BANDS: Array[Array] = [
	[[-4.0, Color("#f2a45c"), 0.0], [1.0, Color("#f6b366"), 0.75], [6.0, Color("#ee9560"), 0.85], [14.0, Color("#d0717a"), 0.95], [26.0, Color("#8c5d92"), 1.0], [45.0, Color("#54508a"), 1.0], [90.0, Color("#3b4379"), 1.0]],
	[[-3.0, Color("#b7bfc3"), 1.0], [6.0, Color("#b7bfc3"), 1.0], [30.0, Color("#a6b3ba"), 1.0], [90.0, Color("#93a5b0"), 1.0]],
	[[-2.0, Color("#56646b"), 0.0], [8.0, Color("#3f4d57"), 0.6], [20.0, Color("#2b3743"), 0.9], [90.0, Color("#1f2933"), 1.0]]]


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
	for b: Array in BANDS:
		_domes.append(_dome_of(b))
	_dome.material_override = _plain()
	(_dome.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
	(_dome.material_override as StandardMaterial3D).vertex_color_is_srgb = true
	(_dome.material_override as StandardMaterial3D).render_priority = -40
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.hide()
	add_child(_dome)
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


static func _dome_of(bands: Array) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in bands.size() - 1:
		for k: int in 24:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var b: Array = bands[i + c.y]
				var up := deg_to_rad(b[0])
				var a := (k + c.x) * TAU / 24.0
				s.set_color(Color(b[1] as Color, b[2]))
				s.add_vertex(Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up)))
	return s.commit()


## Over a battle. The sun sets into the sea: it is bigger, and the sky around it burns.
func over(what: Over, flash := 0.0) -> void:
	_dome.visible = visible and what != Over.NOTHING
	if _dome.visible:
		_dome.mesh = _domes[what - 1]
		_dome.scale = _stars.scale * 1.05
		_dome.transparency = 0.7 * flash
	if what == Over.FOG:
		for c: Node3D in _clouds:
			c.hide()
		_disc.hide()
	elif visible:
		for c: Node3D in _clouds:
			c.show()
	if what != Over.SUNSET:
		for h: MeshInstance3D in _halo:
			h.hide()
		return
	if _halo.is_empty():
		for i: int in 4:
			var h := MeshInstance3D.new()
			h.mesh = _disc.mesh
			var m := _plain()
			m.albedo_color = Color(Color("#ffd98a").lerp(Color("#f08a4a"), i / 4.0), 0.3 - 0.05 * i)
			m.render_priority = -6 - i
			h.material_override = m
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(h)
			_halo.append(h)
	for i: int in _halo.size():
		_halo[i].visible = visible
		_halo[i].transform = _disc.transform.scaled_local(Vector3.ONE * (1.6 + i * (0.8 + 0.25 * i)))
		_halo[i].position = _disc.position * (1.0 + 0.004 * (i + 1))
	_disc.scale *= 1.25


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
	_disc.visible = _disc.visible and light.y > 0.0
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
