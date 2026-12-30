class_name FireworkView
extends Node3D
## The fireworks late at the harvest feast (HarvestFeast.show_since): rockets rise from a rack beside the bonfire and open
## high above the roofs, gold and blue for our flag, now and then red. Everything comes from the ticks since the first one,
## so it stands still when the game does. Only little cubes that shine, in one MultiMesh, and a light on the roofs.

## Where the rockets stand, in metres from the fire.
const RACK := Vector2(5.3, -4.3)
## Seconds between two rockets, how long each climbs and glitters, and how long the last many together are.
const EVERY := 0.85
const CLIMB := 1.15
const GLITTER := 2.1
const FINALE := 3.4
const SPARKS := 46
const TAIL := 3
const GOLD := Color("#ffd36b")
const BLUE := Color("#7fb6ff")
const RED := Color("#ff7a5c")
const WHITE := Color("#fff6dc")

## Where one has just opened, for whoever listens (SoundView takes them away).
var pops: Array[Vector3] = []
var _sim: Simulation
var _clock: SimClock
var _feast: FeastView
var _cubes := MultiMesh.new()
var _node := MultiMeshInstance3D.new()
var _light := OmniLight3D.new()
var _before := -1.0
var _shown := 0


func setup(sim: Simulation, clock: SimClock, feast: FeastView) -> void:
	_sim = sim
	_clock = clock
	_feast = feast
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.vertex_color_use_as_albedo = true
	hot.vertex_color_is_srgb = true
	hot.disable_fog = true
	box.material = hot
	_cubes.transform_format = MultiMesh.TRANSFORM_3D
	_cubes.use_colors = true
	_cubes.mesh = box
	_cubes.instance_count = 1600
	_cubes.visible_instance_count = 0
	_node.multimesh = _cubes
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.custom_aabb = AABB(Vector3(-500, -100, -500), Vector3(3000, 500, 3000))
	_node.visible = false
	add_child(_node)
	_light.omni_range = 46.0
	_light.omni_attenuation = 0.7
	_light.shadow_enabled = false
	_light.visible = false
	add_child(_light)


## [second it starts, x and z from the rack where it opens, height, 0..3 colour, 0..2 shape]
static func rockets() -> Array[Array]:
	var out: Array[Array] = []
	var last := (HarvestFeast.SHOW_TO - HarvestFeast.SHOW_FROM) * BlastWork.SECOND - CLIMB - GLITTER
	var at := 0.0
	var i := 0
	while at < last:
		var h := func(k: int) -> float: return RegionGenerator.hash01(81 + k, i, 5)
		out.append([at, (float(h.call(0)) - 0.5) * 13.0, (float(h.call(1)) - 0.6) * 9.0, 11.0 + 6.0 * float(h.call(2)), [0, 1, 0, 1, 3, 0, 1, 2][i % 8], [0, 0, 1, 2, 0][i % 5]])
		at += EVERY * (0.8 + 0.4 * float(h.call(3))) if at < last - FINALE else 0.24
		i += 1
	return out


func _process(_delta: float) -> void:
	if _sim == null:
		return
	var since := _sim.feast.show_since()
	if since < 0:
		if _node.visible:
			_node.visible = false
			_light.visible = false
		_before = -1.0
		return
	var time := (since + (_clock.alpha() if _clock else 0.0)) * BlastWork.SECOND
	var from := _feast.fire_at() + Vector3(RACK.x, 0.6, RACK.y)
	_node.visible = true
	_shown = 0
	var bright := 0.0
	for r: Array in rockets():
		var s := time - float(r[0])
		if s < 0.0 or s > CLIMB + GLITTER:
			continue
		var top := from + Vector3(float(r[1]), float(r[3]), float(r[2]))
		if s < CLIMB:
			_rises(from, top, s / CLIMB)
			continue
		var open := float(r[0]) + CLIMB
		if _before >= 0.0 and _before < open and time - _before < 2.0:
			pops.append(top)
		_opens(top, s - CLIMB, int(r[4]), int(r[5]), roundi(float(r[0]) * 100.0))
		var glare := exp(-(s - CLIMB) * 3.0)
		if glare > bright:
			bright = glare
			_light.global_position = top - Vector3(0, 3.0, 0)
			_light.light_color = [GOLD, BLUE, RED, WHITE][int(r[4])]
	_light.visible = bright > 0.03
	_light.light_energy = 5.0 * bright
	_cubes.visible_instance_count = _shown
	_before = time


func _cube(at: Vector3, size: float, c: Color) -> void:
	if _shown >= _cubes.instance_count or size < 0.01:
		return
	_cubes.set_instance_transform(_shown, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
	_cubes.set_instance_color(_shown, c)
	_shown += 1


## A bright point with a tail that sways a little.
func _rises(from: Vector3, to: Vector3, t: float) -> void:
	for k: int in 9:
		var u := t - k * 0.022
		if u < 0.0:
			return
		var eased := 1.0 - (1.0 - u) * (1.0 - u)
		var at := from.lerp(to, eased)
		at.x += 0.12 * sin(u * 24.0)
		_cube(at, 0.2 - 0.018 * k, WHITE.lerp(GOLD, k / 8.0) * (1.0 - 0.06 * k))


## Sparks fly apart, slow down, sink and go out one after the other. shape: a ball, a ring, a willow of gold.
func _opens(top: Vector3, s: float, colour: int, shape: int, salt: int) -> void:
	var main: Color = [GOLD, BLUE, RED, WHITE][colour]
	var other: Color = [WHITE, GOLD, GOLD, BLUE][colour]
	if shape == 2:
		main = GOLD
		other = Color("#ffb347")
	if s < 0.12:
		_cube(top, 0.9 * (1.0 - s * 4.0), WHITE)
	for i: int in SPARKS:
		var y := 1.0 - 2.0 * (i + 0.5) / SPARKS
		var a := i * 2.39996
		var way := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if shape == 1:
			a = i * TAU / SPARKS
			way = Vector3(cos(a), sin(a), 0.35 * sin(a * 2.0)).rotated(Vector3.UP, salt * 0.7)
		var fast := (4.6 if shape == 1 else 5.4) * (0.86 + 0.28 * RegionGenerator.hash01(90, i, salt))
		var ends := GLITTER * lerpf(0.62, 1.0, RegionGenerator.hash01(91, i, salt))
		for k: int in TAIL + (2 if shape == 2 else 0):
			var u := s - k * 0.075
			if u < 0.0:
				break
			var out := (1.0 - exp(-u * 2.6)) / 2.6 * 2.0
			var at := top + way * fast * out - Vector3(0, (1.5 if shape == 2 else 0.8) * u * u, 0)
			var fades := 1.0 - smoothstep(ends * 0.55, ends, u + k * 0.1)
			# they twinkle at the end
			if u > ends * 0.6 and fposmod(u * 9.0 + i * 0.37, 1.0) < 0.35:
				continue
			_cube(at, (0.2 - 0.045 * k) * fades, (other if i % 4 == 0 else main) * (1.0 - 0.14 * k))


## A frame with rockets in it, a keg beside it and a bucket of water.
static func rack() -> MeshBuilder:
	var m := MeshBuilder.new()
	for x: float in [-0.55, 0.55]:
		m.box(Vector3(x - 0.05, -0.25, -0.05), Vector3(x + 0.05, 0.75, 0.05), FeastView.WOOD)
	for y: float in [0.25, 0.62]:
		m.box(Vector3(-0.62, y, -0.04), Vector3(0.62, y + 0.06, 0.04), FeastView.PALE, true)
	var paint: Array[Color] = [Color("#c9392f", 0.0), Color("#e5b13a", 0.0), Color("#3a68b4", 0.0), Color("#c9392f", 0.0), Color("#3a68b4", 0.0)]
	for i: int in 5:
		var one := MeshBuilder.new()
		one.box(Vector3(-0.012, -0.1, -0.012), Vector3(0.012, 0.6, 0.012), FeastView.PALE)
		one.box(Vector3(-0.05, 0.5, -0.05), Vector3(0.05, 0.8, 0.05), paint[i], true)
		one.box(Vector3(-0.052, 0.6, -0.052), Vector3(0.052, 0.65, 0.052), FeastView.LINEN)
		one.box(Vector3(-0.065, 0.8, -0.065), Vector3(0.065, 0.85, 0.065), paint[(i + 1) % 5])
		one.box(Vector3(-0.035, 0.85, -0.035), Vector3(0.035, 0.93, 0.035), paint[(i + 1) % 5])
		m.append(one, Transform3D(Basis(Vector3.BACK, 0.1 * (2 - i)), Vector3(-0.42 + 0.21 * i, 0.12, 0.09)))
	PowderWork.keg(m, Vector3(-0.95, 0.0, 0.15), 0.95)
	PowderMillModels._bucket(m, Vector3(1.0, 0.0, 0.2))
	return m
