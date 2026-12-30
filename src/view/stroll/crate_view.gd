class_name CrateView
extends Node3D
## A crate from a ship in the governor's arms, or put down at a store for a moment, and the gull that rides on it.

const PUT_DOWN := 3.0
const SEAT := 0.23
const CORNER := Vector3(0.12, 0, 0.06)
## The top of the hat (PersonMeshes.governor_hat).
const HAT := Vector3(0.02, 1.93, 0.0)

var gull := StowawayGull.new()
var _crate := MeshInstance3D.new()
var _bird := MultiMesh.new()
var _bird_node := MultiMeshInstance3D.new()
var _good := &""
var _at := Transform3D.IDENTITY
var _put := 0.0


func _init() -> void:
	name = "Crate"


func setup(wood: Material) -> void:
	gull.rng.randomize()
	_crate.material_override = wood
	add_child(_crate)
	_bird.transform_format = MultiMesh.TRANSFORM_3D
	_bird.use_custom_data = true
	_bird.mesh = PortMeshes.gull()
	_bird.instance_count = 1
	var look := ShaderMaterial.new()
	look.shader = PortLifeView.GULL_SHADER
	_bird_node.multimesh = _bird
	_bird_node.material_override = look
	_bird_node.custom_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)
	add_child(_bird_node)
	hide_all()


func hide_all() -> void:
	_put = 0.0
	_crate.hide()
	_bird_node.hide()
	gull.leave()


func lift() -> void:
	_put = 0.0


func put_down(at: Transform3D) -> void:
	_at = at
	_put = PUT_DOWN


## good: what is in the crate in their arms (&"" = there is none); body: feet and direction of the governor.
func show_at(good: StringName, body: Transform3D, speed: float, runs: bool, awake: bool, delta: float) -> void:
	_put = maxf(_put - delta, 0.0)
	var carries := good != &"" and _put <= 0.0
	gull.step(delta, carries, speed, awake)
	if carries:
		if good != _good:
			_good = good
			_crate.mesh = CitizenMeshes.load_of(StringName("crated_" + good))
		_at = body * Transform3D(Basis.IDENTITY, CitizensView.LOAD * 1.04)
	_crate.visible = carries or _put > 0.0
	_crate.transform = _at
	_bird_node.visible = gull.seen()
	if gull.seen():
		var top := _crate.mesh.get_aabb().end.y if _crate.mesh else 0.2
		_bird_node.transform = gull.pose(_at * Transform3D(Basis.IDENTITY, CORNER + Vector3(0, top + SEAT, 0)), body * (HAT + Vector3(0, SEAT, 0)), runs)
		_bird.set_instance_transform(0, Transform3D.IDENTITY)
		_bird.set_instance_custom_data(0, gull.wings(runs))
