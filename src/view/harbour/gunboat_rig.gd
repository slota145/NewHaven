class_name GunboatRig
extends ShipRig
## One gaff sail with a boom over the heads of the rowers, one small triangular sail, a pennant that is longer than needed.

const TACK_X := 0.85
const FORESAIL: Array[Vector3] = [Vector3(TACK_X, 2.75, 3.75), Vector3(0, 3.7, -3.0), Vector3(0, 0.1, -3.0)]

static var _made: Array[ArrayMesh] = []

var _main := GaffSail.new()
var _foresail: MeshInstance3D
var _lean := Node3D.new()


func setup(wood: Material, water_y: float) -> void:
	if _made.is_empty():
		_made = [CutterMesh.headsail(FORESAIL), SchoonerRig.streamer(26)]
	var sails := cloth(water_y, &"swell", 0.05)
	add_child(_main)
	_main.setup(3.1, Vector2(4.6, -2.4), Vector2(0.4, -3.7), 0.0, wood, sails)
	_main.position = Vector3(0, GunboatLook.BOOM, GunboatLook.MAST_Z - 0.17)
	add_child(_lean)
	# its lower corner is beside the gun, its upper one at the mast
	_lean.position = FORESAIL[0]
	_lean.rotation.z = atan(TACK_X / FORESAIL[1].y)
	_foresail = SchoonerRig._part(_lean, _made[0], sails)
	pennant = SchoonerRig._part(self, _made[1], cloth(water_y, &"wave", 0.11))
	pennant.position = Vector3(0, GunboatLook.MAST_TOP - 0.45, GunboatLook.MAST_Z - 0.1)
	pennant_size = 1.0


func pose(k: float, out: float) -> void:
	_main.pose(k, out)
	_foresail.basis = CutterRig._between(CutterMesh.furled_head(FORESAIL), smoothstep(0.35, 0.9, k))
