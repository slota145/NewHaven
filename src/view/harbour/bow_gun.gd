class_name BowGun
extends ShipGuns
## The one gun of a gunboat: an iron barrel longer than a man, on a carriage that runs back on its slide with every shot until
## the ropes catch it, and is hauled forward again. It replaces the ports of other warships.

const BIG := 1.6
## Where the middle of the barrel is when it is run out, how high, and how far it runs back.
const AT := Vector3(0, 2.02, 3.62)
const RUNS := 1.3
const UP := 0.045
const RED := Color("#27427c", 0.0)

static var _parts: Array[ArrayMesh] = []

var _gun := Node3D.new()
var _ropes: Array[MeshInstance3D] = []
var _rail := 1.4


func setup(look: ShipLook, wood: Material, _water_y: float, _raven := false) -> void:
	_look = look
	_rail = look.side(1.2, 2.9) - 0.22
	if _parts.is_empty():
		_parts = [_carriage(), _iron(), _rope()]
	add_child(_gun)
	for i: int in 2:
		var part := MeshInstance3D.new()
		part.mesh = _parts[i]
		part.material_override = wood
		part.visibility_range_end = FAR
		_gun.add_child(part)
	for s: int in 2:
		var rope := MeshInstance3D.new()
		rope.mesh = _parts[2]
		rope.material_override = wood
		add_child(rope)
		_ropes.append(rope)
	show_guns(1.0, 1.0, Vector2.ONE)


func show_guns(_cut: float, fitted: float, _open: Vector2, since := Vector2(-1, -1), _flag := true) -> void:
	visible = fitted > 0.0
	_gun.position = AT - Vector3(0, 0, back_by(since.y - Gunnery.bang(0) if since.y >= 0.0 else -99.0))
	for s: int in 2:
		var x := s * 2.0 - 1.0
		var from := Vector3(x * _rail, 1.29, 2.92)
		var to := _gun.position + Vector3(x * 0.6, -0.52, -0.85)
		var way := to - from
		_ropes[s].transform = Transform3D(Basis.looking_at(way.normalized()) * Basis.from_scale(Vector3(1, 1, way.length())), from)


## How far it has run back; shot: ticks since its bang.
static func back_by(shot: float) -> float:
	if shot < 0.0:
		return 0.0
	return RUNS * (1.0 - exp(-shot * 2.2)) * (1.0 - smoothstep(11.0, 24.0, shot))


func muzzle(_gun_number: int, _s: int) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -UP), AT + Vector3(0, 0.1, 1.4 * BIG))


static func _rope() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.035, -0.035, -1.0), Vector3(0.035, 0.035, 0.0), ShipMesh.ROPE, true)
	return m.build()


## The barrel, thick as a hug, with golden rings.
static func _iron() -> ArrayMesh:
	const DARK := Color("#3b3e45", 0.0)
	var one := MeshBuilder.new()
	var rings: Array[Vector3] = [Vector3(-0.92, -0.8, 0.24), Vector3(-0.8, -0.2, 0.29), Vector3(-0.2, -0.09, 0.315), Vector3(-0.09, 0.45, 0.25), Vector3(0.45, 0.53, 0.275), Vector3(0.53, 1.1, 0.205), Vector3(1.1, 1.18, 0.24), Vector3(1.18, 1.35, 0.275)]
	for i: int in rings.size():
		var g := rings[i]
		var c := ShipMesh.GOLD if i in [2, 4, 6] else DARK.lightened(0.02 * (i % 3))
		var a := g.z * 0.58
		one.box(Vector3(-g.z, -a, g.x), Vector3(g.z, a, g.y), c, true)
		one.box(Vector3(-a, -g.z, g.x), Vector3(a, g.z, g.y), c.lightened(0.05), true)
		one.box(Vector3(-g.z * 0.83, -g.z * 0.83, g.x + 0.005), Vector3(g.z * 0.83, g.z * 0.83, g.y - 0.005), c.lightened(0.02), true)
	one.box(Vector3(-0.15, -0.15, 1.33), Vector3(0.15, 0.15, 1.356), Color("#111013", 0.0), true)
	one.box(Vector3(-0.08, -0.08, -1.02), Vector3(0.08, 0.08, -0.9), ShipMesh.GOLD, true)
	one.box(Vector3(-0.48, -0.09, -0.09), Vector3(0.48, 0.07, 0.07), DARK, true)
	# a sun on its back, and the hole for the match
	one.box(Vector3(-0.09, 0.285, -0.56), Vector3(0.09, 0.305, -0.38), ShipMesh.GOLD)
	for i: int in 4:
		var ray := MeshBuilder.new()
		ray.box(Vector3(-0.02, 0.284, -0.17), Vector3(0.02, 0.299, 0.17), ShipMesh.GOLD)
		one.append(ray, Transform3D(Basis(Vector3.UP, i * PI / 4.0), Vector3(0, 0, -0.47)))
	one.box(Vector3(-0.025, 0.28, -0.74), Vector3(0.025, 0.31, -0.69), Color("#111013", 0.0))
	var m := MeshBuilder.new()
	m.append(one, Transform3D(Basis(Vector3.RIGHT, -UP) * Basis.from_scale(Vector3.ONE * BIG), Vector3.ZERO))
	return m.build()


## Two stepped cheeks on four small wheels, which run on the slide. Its middle is that of the barrel.
static func _carriage() -> ArrayMesh:
	var m := MeshBuilder.new()
	var low := GunboatLook.SLIDE_TOP - AT.y
	var wood := HullLook.FRAME
	for s: int in [-1, 1]:
		var x := s * 0.58
		for step: Vector3 in [Vector3(-1.45, -0.95, -0.42), Vector3(-0.95, -0.45, -0.22), Vector3(-0.45, 0.62, -0.02)]:
			m.box(Vector3(x - 0.09, low + 0.2, step.x), Vector3(x + 0.09, step.z, step.y), wood.lightened(0.04 + 0.05 * step.z), true)
			m.box(Vector3(x - 0.1, step.z - 0.05, step.x), Vector3(x + 0.1, step.z, step.y), SchoonerLook.TRIM_DARK, true)
		m.box(Vector3(x - 0.11, -0.12, -0.17), Vector3(x + 0.11, 0.06, 0.17), ShipMesh.IRON, true)
		# a golden sun on each cheek
		for i: int in 4:
			var ray := MeshBuilder.new()
			ray.box(Vector3(-0.012, -0.035, -0.2), Vector3(0.012, 0.035, 0.2), ShipMesh.GOLD, true)
			m.append(ray, Transform3D(Basis(Vector3.RIGHT, i * PI / 4.0), Vector3(x + s * 0.095, -0.4, 0.08)))
		m.box(Vector3(x + s * 0.1 - 0.02, -0.5, -0.02), Vector3(x + s * 0.1 + 0.02, -0.3, 0.18), ShipMesh.GOLD, true)
		for z: float in [-1.15, 0.38]:
			BatteryModels.wheel(m, Vector3(s * 0.62, low + 0.2, z), 0.2, s)
		m.box(Vector3(x - 0.05 + s * 0.06, -0.58, -0.92), Vector3(x + 0.05 + s * 0.06, -0.46, -0.78), ShipMesh.IRON, true)
	for z: float in [-1.15, 0.38]:
		m.box(Vector3(-0.6, low + 0.14, z - 0.08), Vector3(0.6, low + 0.27, z + 0.08), HullLook.FRAME_DARK, true)
	m.box(Vector3(-0.5, low + 0.26, -1.4), Vector3(0.5, low + 0.4, 0.5), wood.darkened(0.08), true)
	# the wedge under the breech
	m.box(Vector3(-0.22, low + 0.4, -1.35), Vector3(0.22, -0.4, -0.8), SchoonerLook.PLANKS[2], true)
	return m.build()
