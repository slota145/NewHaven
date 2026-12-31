class_name Oars
extends Node3D
## Two pairs of long oars of a small ship: in the water while it moves slowly, along the rail at other times.

const SECONDS := 1.9
const INNER := 1.15
const OUTER := 2.7
## Half a stroke (radians), and where they lie when nobody rows.
const SWEEP := 0.4
const ASIDE := 1.45

static var _oar: ArrayMesh

var _holds: Array[Vector3] = []
var _oars: Array[MeshInstance3D] = []
var _k := 0.0
var _way := 0.0


func setup(look: ShipLook, wood: Material) -> void:
	if _oar == null:
		var m := MeshBuilder.new()
		m.beam(Vector3(-INNER, 0, 0), Vector3(OUTER - 0.6, 0, 0), 0.075, HullLook.FRESH[0])
		m.box(Vector3(OUTER - 0.75, -0.13, -0.025), Vector3(OUTER, 0.13, 0.025), HullLook.FRESH[2], true)
		m.box(Vector3(OUTER - 0.2, -0.135, -0.03), Vector3(OUTER - 0.08, 0.135, 0.03), ShipMesh.GOLD, true)
		m.box(Vector3(-0.12, -0.055, -0.055), Vector3(0.12, 0.055, 0.055), ShipMesh.ROPE, true)
		_oar = m.build()
	for seat: Vector3 in look.rowers:
		var z := seat.z + 0.5
		_holds.append(Vector3(look.side(1.3, z) - 0.06, 1.4 + 0.1, z))
		for s: int in 2:
			var one := MeshInstance3D.new()
			one.mesh = _oar
			one.material_override = wood
			add_child(one)
			_oars.append(one)


## The stroke now (0..1), or -1 when they are not out.
func stroke() -> float:
	return _way if _k > 0.6 else -1.0


func row(on: bool, delta: float) -> void:
	_k = move_toward(_k, 1.0 if on else 0.0, delta * 0.9)
	_way = fposmod(_way + delta / SECONDS, 1.0)
	var k := smoothstep(0.0, 1.0, _k)
	# the rowers sit with their backs to the bow and lean to the stern first (citizen.gdshader, 19..20)
	var a := _way * TAU
	var sweep := lerpf(-ASIDE, -SWEEP * sin(a), k)
	var dip := lerpf(0.03, -0.44 - 0.13 * cos(a), k)
	for i: int in _oars.size():
		@warning_ignore("integer_division")
		var hold := _holds[i / 2]
		var s := i % 2 * 2 - 1
		var turn := Basis(Vector3.UP, (0.0 if s > 0 else PI) - sweep * s) * Basis(Vector3.BACK, dip)
		_oars[i].transform = Transform3D(turn, Vector3(hold.x * s, hold.y, hold.z))
