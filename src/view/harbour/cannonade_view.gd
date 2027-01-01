class_name CannonadeView
extends Node3D
## Cannonballs of our warships on their way, the columns of water where they fall (Cannonade), now and then a herring that is
## thrown out by one, and the marks on the water that show the governor where a broadside will fall.

const BALLS := 64
const DROPS := 1600
const DROPS_EACH := 46
const TRAIL := 5
const FISH := 6
## Marks: dashes of a ring around every place, dots of the way there.
const RADIUS := 1.55
const DASHES := 10
const DOTS := 9
const LIFT := 0.35
## Balls and splashes of the big gun of a gunboat, and the splash of its bow.
const BIG := 1.7
const BOW := 0.42
const READY := Color(1.0, 0.86, 0.42, 0.95)
## It would hit a barrel.
const ON_TARGET := Color(0.45, 1.0, 0.5, 0.95)
const LOADING := Color(0.93, 0.95, 0.97, 0.42)
const BLOCKED := Color(0.93, 0.27, 0.2, 0.85)

var _sim: Simulation
var _balls := MultiMesh.new()
var _drops := MultiMesh.new()
var _fish := MultiMesh.new()
var _marks := MultiMesh.new()
var _ink := StandardMaterial3D.new()
var _marks_node: MultiMeshInstance3D
var _ball_n := 0
var _drop_n := 0
var _fish_n := 0


func setup(sim: Simulation) -> void:
	_sim = sim
	var ball := SphereMesh.new()
	ball.radius = 0.24
	ball.height = 0.48
	ball.radial_segments = 8
	ball.rings = 4
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#23262b")
	iron.roughness = 0.5
	_many(_balls, ball, iron, BALLS)
	var drop := BoxMesh.new()
	drop.size = Vector3.ONE
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("#eefaf8")
	water.roughness = 0.4
	_many(_drops, drop, water, DROPS)
	var silver := StandardMaterial3D.new()
	silver.vertex_color_use_as_albedo = true
	silver.vertex_color_is_srgb = true
	silver.roughness = 0.35
	_many(_fish, _herring(), silver, FISH)
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ink.render_priority = 5  # over the water, which is see-through as well
	_marks_node = _many(_marks, drop, _ink, (DASHES + DOTS) * Gunnery.TIER * 2)
	hide_marks()


func _many(mm: MultiMesh, mesh: Mesh, look: Material, most: int) -> MultiMeshInstance3D:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = most
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-150, -5, -150), Vector3(_sim.region.size + 300, 60, _sim.region.size + 500))
	add_child(node)
	return node


static func _herring() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.09, -0.15, -0.4), Vector3(0.09, 0.02, 0.34), Color("#dfe7ea", 0.0), true)
	m.box(Vector3(-0.08, 0.02, -0.36), Vector3(0.08, 0.14, 0.3), Color("#4c7d9c", 0.0), true)
	m.box(Vector3(-0.03, -0.2, -0.62), Vector3(0.03, 0.2, -0.4), Color("#4c7d9c", 0.0), true)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.09 - 0.02, -0.04, 0.18), Vector3(s * 0.09 + 0.02, 0.03, 0.25), Color("#16191d", 0.0), true)
	return m.build()


func begin() -> void:
	_ball_n = 0
	_drop_n = 0
	_fish_n = 0


func finish() -> void:
	_balls.visible_instance_count = _ball_n
	_drops.visible_instance_count = _drop_n
	_fish.visible_instance_count = _fish_n


static func height(at: Vector2, level: float) -> float:
	return level + Waves.height(at.x, at.y)


## Where a ball is: u = share of its way.
static func ball(from: Vector3, to: Vector3, u: float) -> Vector3:
	return from.lerp(to, u) + Vector3(0, 4.0 * Vector2(from.x - to.x, from.z - to.z).length() * Cannonade.ARCH * u * (1.0 - u), 0)


## t: ticks since its bang; takes: ticks in the air.
func fly(from: Vector3, to: Vector3, t: float, takes: float, size := 1.0) -> void:
	if t < 0.0 or t > takes or _ball_n >= BALLS:
		return
	_balls.set_instance_transform(_ball_n, Transform3D(Basis.from_scale(Vector3.ONE * size), ball(from, to, t / takes)))
	_ball_n += 1
	for i: int in TRAIL:
		var before := t - 0.16 * (i + 1)
		if before > 0.0:
			_drop(ball(from, to, before / takes), (0.2 - 0.03 * i) * size, i)


func splash(at: Vector3, t: float, id: int, size := 1.0) -> void:
	var s := t * BatteryView.SECOND
	if s < 0.0 or t > Cannonade.SPLASH:
		return
	for i: int in DROPS_EACH:
		var a := RegionGenerator.hash01(83, i, id) * TAU
		var far := RegionGenerator.hash01(84, i, id)
		# the middle goes high, the rest falls over all around
		var up := lerpf(11.5, 3.6, far) * lerpf(0.75, 1.0, RegionGenerator.hash01(85, i, id)) * lerpf(1.0, sqrt(size), 0.8)
		var y := up * s - 4.9 * s * s
		if y < -0.1:
			continue
		var out := (0.25 + lerpf(0.5, 2.3, far) * s) * (size if size > 1.0 else 1.0 + (1.0 - size))
		_drop(at + Vector3(cos(a) * out, y, sin(a) * out), lerpf(0.62, 0.28, far) * (1.0 - 0.35 * s) * lerpf(1.0, size, 0.7), i + id)
	# foam that spreads on the water
	var fades := 1.0 - smoothstep(0.45, 1.0, t / Cannonade.SPLASH)
	for i: int in 16:
		var a := i * TAU / 16.0
		var out := 0.6 + 2.2 * (1.0 - exp(-s * 1.8)) * size
		_drop(at + Vector3(cos(a) * out, 0.02, sin(a) * out), 0.5 * fades, i)
	if absi(id) % 4 == 0 and size >= 1.0 and _fish_n < FISH:
		var y := 7.6 * s - 4.9 * s * s
		if y > -0.3:
			_fish.set_instance_transform(_fish_n, Transform3D(Basis(Vector3.UP, id * 1.3) * Basis(Vector3.RIGHT, -1.2 + s * 5.0) * Basis.from_scale(Vector3.ONE * 1.5), at + Vector3(sin(id * 1.3) * s * 1.6, y, cos(id * 1.3) * s * 1.6)))
			_fish_n += 1


func _drop(at: Vector3, size: float, turn: int) -> void:
	if _drop_n < DROPS and size > 0.02:
		_drops.set_instance_transform(_drop_n, Transform3D(Basis(Vector3.UP, turn * 0.7).scaled(Vector3.ONE * size), at))
		_drop_n += 1


# --- where it will fall ---------------------------------------------------------------------------------------

func hide_marks() -> void:
	_marks_node.visible = false


## shot: Cannonade.aim(); muzzles: from the stern to the bow, in the world; way: with the dots of the flight.
func show_marks(shot: Array[float], side: int, muzzles: Array[Vector3], level: float, ink: Color, way := true) -> void:
	_marks_node.visible = true
	_ink.albedo_color = ink
	var n := 0
	var turn := Time.get_ticks_msec() / 2600.0
	for gun: int in muzzles.size():
		var place := Cannonade.mark(shot, gun, muzzles.size(), side)
		for i: int in DASHES:
			var a := i * TAU / DASHES + turn
			var p := place + Vector2(cos(a), sin(a)) * RADIUS
			_marks.set_instance_transform(n, Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(0.26, 0.1, 0.62)), Vector3(p.x, height(p, level) + LIFT, p.y)))
			n += 1
		var to := Vector3(place.x, height(place, level), place.y)
		for i: int in DOTS if way else 0:
			var u := (i + fposmod(turn * 2.0, 1.0)) / DOTS
			_marks.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.1, 0.24, u)), ball(muzzles[gun], to, u)))
			n += 1
	_marks.visible_instance_count = n
