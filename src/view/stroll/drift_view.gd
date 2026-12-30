class_name DriftView
extends Node3D
## Crates that drift in the bay (GovernorHelm), and the steering wheel for the button.

const LOOK_EVERY := 0.4

var _sim: Simulation
var _nodes: Array[MeshInstance3D] = []
var _seconds := 0.0
var _wait := 0.0


func _init() -> void:
	name = "Drift"


func setup(sim: Simulation, wood: Material) -> void:
	_sim = sim
	for i: int in GovernorHelm.CRATES:
		var node := MeshInstance3D.new()
		node.material_override = wood
		node.visible = false
		node.scale = Vector3.ONE * 1.5
		add_child(node)
		_nodes.append(node)


func _process(delta: float) -> void:
	_seconds += delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK_EVERY
		look()
	for i: int in _nodes.size():
		if _nodes[i].visible:
			var t := _seconds + i * 2.1
			_nodes[i].rotation = Vector3(0.16 * sin(t * 1.1), i * 1.3 + 0.25 * sin(t * 0.3), 0.2 * sin(t * 0.9 + 1.0))
			_nodes[i].position.y = _sim.region.water_level_m() - 0.06 + 0.04 * sin(t * 1.3) + Waves.height(_nodes[i].position.x, _nodes[i].position.z)


func look() -> void:
	var drift := _sim.governor.helm.drifting()
	for i: int in _nodes.size():
		_nodes[i].visible = drift.has(i)
		if drift.has(i):
			var at: Vector2 = drift[i][0]
			_nodes[i].position = Vector3(at.x, _nodes[i].position.y, at.y)
			_nodes[i].mesh = CitizenMeshes.load_of(StringName("crated_" + String(drift[i][1])))


## Eight spokes with handles, facing +z.
static func wheel() -> ArrayMesh:
	var m := MeshBuilder.new()
	var wood := Color("#8a5a30", 0.0)
	var light := Color("#c08a4e", 0.0)
	for i: int in 8:
		var way := Vector3(cos(i * TAU / 8.0), sin(i * TAU / 8.0), 0)
		m.beam(way * 0.1, way * 0.72, 0.085, light)
		m.beam(way * 0.72, way * 0.92, 0.12, wood)
	for i: int in 16:
		var a := i * TAU / 16.0
		var b := (i + 1.1) * TAU / 16.0
		m.beam(Vector3(cos(a), sin(a), 0.02) * 0.58, Vector3(cos(b), sin(b), 0.02) * 0.58, 0.16, wood)
	m.box(Vector3(-0.17, -0.17, -0.08), Vector3(0.17, 0.17, 0.12), Color("#e9b44c", 0.0))
	return m.build()
