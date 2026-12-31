class_name PracticeView
extends Node3D
## The barrels gunners shoot at (Practice): three on a rope, each with a pennant, up and down on the waves. One that is hit
## comes apart in staves. A gull likes to sit on one and leaves in good time, long before anything falls there.

const MOST := Practice.ROPES * Practice.EACH
const STAVES := 12
const POLE := 3.1
## Seconds of a barrel that comes up, and of one that comes apart.
const RISES := 1.3
const BREAKS := 1.9
## Seconds the gull stays away, and flies off or comes back.
const AWAY := 9.0
const FLIES := 2.6

## Where a barrel has just been hit: for the sound.
signal broke(at: Vector3)

var _sim: Simulation
var _barrels := MultiMesh.new()
var _flags := MultiMesh.new()
var _staves := MultiMesh.new()
var _ropes := MultiMesh.new()
var _gull := MultiMesh.new()
var _perch := -1
var _gull_at := Vector3.ZERO
var _gone := 99.0
var _time := 0.0
var _heard: Dictionary[int, int] = {}


func setup(sim: Simulation) -> void:
	_sim = sim
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.85
	var cloth := paint.duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	_many(_barrels, barrel(), paint, MOST)
	_many(_flags, pennant(), cloth, MOST)
	var stave := MeshBuilder.new()
	stave.box(Vector3(-0.14, -0.55, -0.05), Vector3(0.14, 0.55, 0.05), Color("#a8713c"), true)
	_many(_staves, stave.build(), paint, MOST * STAVES)
	var rope := MeshBuilder.new()
	rope.box(Vector3(-0.05, -0.05, -0.5), Vector3(0.05, 0.05, 0.5), Color("#d8c08a"), true)
	_many(_ropes, rope.build(), paint, MOST)
	_gull.use_custom_data = true
	var feathers := ShaderMaterial.new()
	feathers.shader = preload("res://assets/shaders/gull.gdshader")
	_many(_gull, PortMeshes.gull(), feathers, 1)


func _many(mm: MultiMesh, mesh: Mesh, look: Material, most: int) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = most
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = look
	node.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(_sim.region.size + 40, 40, _sim.region.size + 120))
	add_child(node)


## Lies in the water up to its lower hoop; eight-sided, with white and blue rings.
static func barrel() -> ArrayMesh:
	var m := MeshBuilder.new()
	var rings: Array[Array] = [[-0.5, 0.5, "#8f5a2e"], [-0.1, 0.62, "#41464c"], [0.04, 0.66, "#f3ead2"], [0.32, 0.69, "#2f63a8"], [0.6, 0.66, "#f3ead2"], [0.88, 0.6, "#41464c"], [1.0, 0.54, "#a8713c"], [1.12, 0.5, ""]]
	for i: int in rings.size() - 1:
		for k: int in 8:
			var a := Vector2.from_angle((k + 0.5) * TAU / 8.0)
			var b := Vector2.from_angle((k + 1.5) * TAU / 8.0)
			var lo: float = rings[i][0]
			var hi: float = rings[i + 1][0]
			var r: float = rings[i][1]
			var s: float = rings[i + 1][1]
			m.quad(Vector3(b.x * r, lo, b.y * r), Vector3(a.x * r, lo, a.y * r), Vector3(a.x * s, hi, a.y * s), Vector3(b.x * s, hi, b.y * s), Vector3(a.x + b.x, 0, a.y + b.y).normalized(), Color(String(rings[i][2])))
	m.box(Vector3(-0.35, 1.06, -0.35), Vector3(0.35, 1.13, 0.35), Color("#c08a50"))
	m.box(Vector3(-0.05, 1.05, -0.05), Vector3(0.05, POLE, 0.05), Color("#6b4526"))
	return m.build()


## From the pole at 0 along +x.
static func pennant() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in 5:
		var high := 0.36 - 0.06 * i
		m.box(Vector3(0.05 + i * 0.26, -high, -0.015), Vector3(0.05 + (i + 1) * 0.26, high, 0.015), Color("#f0b429" if i % 2 == 0 else "#fbf3dc"), true)
	return m.build()


## time: ticks with their fraction; level: of the calm water.
func show_at(time: float, delta: float, level: float) -> void:
	_time += delta
	var practice := _sim.gunnery.practice
	var barrels := 0
	var staves := 0
	var ropes := 0
	var up: Dictionary[int, Vector3] = {}
	for i: int in practice.barrels.size():
		var at := practice.place(i)
		if at.x < 0.0:
			continue
		var came := (time - int(practice.barrels[i][3])) * BatteryView.SECOND
		if came < 0.0:
			continue
		var hit := int(practice.barrels[i][2])
		var spot := Vector3(at.x, CannonadeView.height(at, level), at.y)
		if hit >= 0:
			var s := (time - hit) * BatteryView.SECOND
			if s < 0.6 and _heard.get(i, -1) != hit:
				broke.emit(spot)
			_heard[i] = hit
			if s < BREAKS:
				staves = _break(spot, s, i, staves)
			continue
		var tilt := Basis(Vector3.RIGHT, 0.13 * sin(_time * 1.5 + i * 1.9)) * Basis(Vector3.BACK, 0.11 * sin(_time * 1.2 + i * 2.7))
		var place := Transform3D(tilt, spot + Vector3(0, -2.6 * pow(1.0 - clampf(came / RISES, 0.0, 1.0), 2.0) + 0.05, 0))
		up[i] = place * Vector3(0, 1.09, 0)
		_barrels.set_instance_transform(barrels, place)
		_flags.set_instance_transform(barrels, place * Transform3D(Basis(Vector3.UP, 0.6 + 0.22 * sin(_time * 3.1 + i)), Vector3(0, POLE - 0.4, 0)))
		barrels += 1
		if i % Practice.EACH > 0 and practice.floats(i - 1) and up.has(i - 1):
			var a := up[i - 1] - Vector3(0, 0.95, 0)
			var b := up[i] - Vector3(0, 0.95, 0)
			_ropes.set_instance_transform(ropes, Transform3D(Basis.looking_at(b - a, Vector3.UP).scaled_local(Vector3(1, 1, a.distance_to(b))), (a + b) * 0.5))
			ropes += 1
	_barrels.visible_instance_count = barrels
	_flags.visible_instance_count = barrels
	_staves.visible_instance_count = staves
	_ropes.visible_instance_count = ropes
	_sit(up, delta)


func _break(at: Vector3, s: float, id: int, n: int) -> int:
	for k: int in STAVES:
		var a := k * TAU / STAVES + RegionGenerator.hash01(91, k, id)
		var out := lerpf(1.6, 4.2, RegionGenerator.hash01(92, k, id)) * s
		var y := 0.5 + lerpf(5.0, 9.0, RegionGenerator.hash01(93, k, id)) * s - 4.9 * s * s
		# what comes down floats for a moment
		var sinks := maxf(s - 1.5, 0.0) * 2.0
		_staves.set_instance_transform(n, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, s * (5.0 + k % 4) if y > 0.0 else PI * 0.5), at + Vector3(cos(a) * out, maxf(y, 0.0) - sinks, sin(a) * out)))
		n += 1
	return n


## Balls are in the air, or a ship comes near: the gull does not wait for them.
func _sit(up: Dictionary[int, Vector3], delta: float) -> void:
	_gone += delta
	var practice := _sim.gunnery.practice
	if up.is_empty() or PortLifeView.night_of(_sim) > 0.5:
		_gull.visible_instance_count = 0
		_gone = AWAY
		return
	var ship := practice.ship()
	var pose := ship.pose(_sim.tick) if ship else Vector3.INF
	var here := Vector2(_gull_at.x, _gull_at.z)
	var scared := practice.waits() or not up.has(_perch) or Vector2(pose.x, pose.y).distance_to(here) < 14.0
	if scared and _gone > AWAY:
		_gone = 0.0
	elif scared and _gone > FLIES:
		_gone = FLIES  # it waits in the air till there is peace
	if _gone >= FLIES and not up.has(_perch):
		_perch = up.keys()[randi() % up.size()]
	if up.has(_perch) and _gone >= FLIES:
		_gull_at = up[_perch]
	var far := smoothstep(0.0, 1.0, _gone / FLIES) if _gone < FLIES else 1.0 - smoothstep(0.0, 1.0, (_gone - AWAY + FLIES) / FLIES)
	var sits := _gone >= AWAY
	var yaw := 0.8 * sin(floorf(_time * 0.5) * 2.3) if sits else 2.2 + far * 1.4 + (0.0 if _gone < FLIES else PI)
	var off := Vector3(sin(2.2 + far * 1.4), 0, cos(2.2 + far * 1.4)) * 16.0 * far
	_gull.visible_instance_count = 1 if far < 0.99 else 0
	_gull.set_instance_transform(0, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 1.25), _gull_at + Vector3(0.22, 0.14, 0.2) + off + Vector3(0, 11.0 * far, 0)))
	_gull.set_instance_custom_data(0, Color(0, 1, 0, 0) if sits else Color(sin(_time * 12.0) * 0.8, 0, 0, 0))
