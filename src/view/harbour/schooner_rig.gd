class_name SchoonerRig
extends ShipRig
## Two big gaff sails, two narrow triangular ones before them, a small square topsail and a long pennant with a golden sun.

## [lower front corner, top, back corner] as in CutterMesh.
const STAYSAIL: Array[Vector3] = [Vector3(0, 2.35, 6.95), Vector3(0, 4.6, -4.35), Vector3(0, -0.05, -3.3)]
const JIB: Array[Vector3] = [Vector3(0, 2.9, 9.05), Vector3(0, 6.3, -6.55), Vector3(0, -0.2, -4.7)]
const LONG := 34

static var _made: Array[ArrayMesh] = []

var _fore := GaffSail.new()
var _main := GaffSail.new()
var _staysail: MeshInstance3D
var _jib: MeshInstance3D
var _yard := Node3D.new()
var _top: MeshInstance3D
var _top_roll: MeshInstance3D


func setup(wood: Material, water_y: float) -> void:
	if _made.is_empty():
		_made = [CutterMesh.headsail(STAYSAIL), CutterMesh.headsail(JIB), _topyard(), ShipMesh._square(1.45, 1.8, 1.95, 0.45), _rolled_top(), streamer(LONG)]
	var sails := cloth(water_y, &"swell", 0.05)
	add_child(_fore)
	add_child(_main)
	_fore.setup(3.75, Vector2(5.0, -2.7), Vector2(0.55, -3.55), SchoonerLook.RAKE, wood, sails)
	_main.setup(4.3, Vector2(6.0, -3.2), Vector2(0.65, -4.1), SchoonerLook.RAKE, wood, sails)
	_fore.position = SchoonerLook.mast_at(SchoonerLook.FORE, SchoonerLook.FORE_BOOM) - Vector3(0, 0, 0.18)
	_main.position = SchoonerLook.mast_at(SchoonerLook.MAIN, SchoonerLook.MAIN_BOOM) - Vector3(0, 0, 0.18)
	_staysail = _part(self, _made[0], sails)
	_jib = _part(self, _made[1], sails)
	_staysail.position = STAYSAIL[0]
	_jib.position = JIB[0]
	add_child(_yard)
	_yard.position = SchoonerLook.mast_at(SchoonerLook.FORE, SchoonerLook.TOPSAIL_Y) + Vector3(0, 0, 0.3)
	_part(_yard, _made[2], wood)
	_top = _part(_yard, _made[3], sails)
	_top_roll = _part(_yard, _made[4], wood)
	pennant = _part(self, _made[5], cloth(water_y, &"wave", 0.12))
	pennant.position = SchoonerLook.mast_at(SchoonerLook.MAIN, SchoonerLook.MAIN.y - 0.5) - Vector3(0, 0, 0.08)
	pennant_size = 1.2


static func _part(to: Node3D, mesh: ArrayMesh, material: Material) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = mesh
	p.material_override = material
	to.add_child(p)
	return p


func pose(k: float, out: float) -> void:
	_fore.pose(k, out)
	_main.pose(smoothstep(0.1, 1.0, k), out * 0.9)
	_staysail.basis = CutterRig._between(CutterMesh.furled_head(STAYSAIL), smoothstep(0.35, 0.85, k))
	_jib.basis = CutterRig._between(CutterMesh.furled_head(JIB), smoothstep(0.5, 1.0, k))
	_yard.rotation.y = out * 0.5
	var open := smoothstep(0.4, 1.0, k)
	_top.basis = Basis.from_scale(Vector3(lerpf(0.95, 1.0, open), lerpf(0.05, 1.0, open), lerpf(0.15, 1.0, open)))
	_top.visible = open > 0.02
	var rolled := 1.0 - smoothstep(0.05, 0.6, open)
	_top_roll.visible = rolled > 0.01
	_top_roll.scale = Vector3(1.0, maxf(rolled, 0.01), maxf(rolled, 0.01))


static func _topyard() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-1.7, -0.06, -0.06), Vector3(1.7, 0.06, 0.06), ShipMesh.YARD, true)
	m.box(Vector3(-0.7, -0.09, -0.09), Vector3(0.7, 0.09, 0.09), ShipMesh.YARD, true)
	return m.build()


static func _rolled_top() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in 6:
		var x := -1.44 + i * 0.48
		var r := lerpf(0.13, 0.08, absf(x + 0.24) / 1.44)
		m.box(Vector3(x, -0.08 - r * 2.0, -r), Vector3(x + 0.48, -0.05, r), Color(ShipMesh.CLOTH[i % 3], 0.0), true)
		m.box(Vector3(x - 0.02, -0.1 - r * 2.0, -r - 0.02), Vector3(x + 0.02, 0.08, r + 0.02), ShipMesh.ROPE, true)
	return m.build()


## A long blue pennant with a golden sun, flying along -z: it gets narrower and ends in a swallow's tail.
static func streamer(long: int) -> ArrayMesh:
	var m := MeshBuilder.new()
	const PIXEL := 0.09
	for c: int in long:
		var half := lerpf(4.5, 1.6, clampf((c - 9.0) / (long - 9.0), 0.0, 1.0))
		for r: int in range(-4, 5):
			if absf(r) + 0.5 > half + 0.4 or c > long - 5 and absi(r) < c - (long - 5):
				continue
			var p := Vector2(c - 5, r)
			var ray := p.length() < 3.8 and (p.x == 0.0 or p.y == 0.0 or absf(p.x) == absf(p.y))
			var gold := p.length() < 2.1 or ray and p.length() > 2.6
			var y := 0.4 - (r + 4) * PIXEL
			var z := -c * PIXEL
			m.quad(Vector3(0, y, z), Vector3(0, y, z - PIXEL), Vector3(0, y - PIXEL, z - PIXEL), Vector3(0, y - PIXEL, z), Vector3.RIGHT, ShipMesh.FLAG_GOLD if gold else CutterMesh.PENNANT)
	return m.build()
