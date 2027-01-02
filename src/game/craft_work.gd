class_name CraftWork
extends RefCounted
## Something the governor makes with their own hands in a workshop (StrollMode): the smith's anvil (SmithWork), the potter's
## wheel (PotterWork). Here is what they have in common: which building it is, coming and going, and the camera beside them.

## So near to its plot (m).
const AT := 1.7

var building: Building
var _mode: StrollMode
var _choosing := false
var _came := Vector2.ZERO
var _pitch := 0.0
var _eye := Vector3.ZERO


func on() -> bool:
	return building != null


func works_at() -> StringName:
	return &""


## The workshop they stand at (null = none).
func near() -> Building:
	var at := _mode.walker.at
	for dz: int in [0, -1, 1]:
		for dx: int in [0, -1, 1]:
			var cell := Vector2i((at + Vector2(dx, dz) * AT).floor())
			var b: Building = _mode.sim.buildings.buildings.get(_mode.sim.buildings.at(cell))
			if b and b.done and b.def_id == works_at() and absf(BuildingModels.within(b, Transform3D.IDENTITY).origin.y - _mode.walker.height) < 3.0:
				return b
	return null


func _arrive(b: Building) -> void:
	building = b
	_came = _mode.walker.at
	_pitch = _mode.rig.walk_pitch
	_eye = _mode.rig.camera.global_position
	_mode.walker.speed = 0.0
	_mode.walker.running = false
	_mode.controls.smith(true)


func _depart() -> void:
	building = null
	_choosing = false
	_mode.controls.smith(false)
	_mode.controls.task("")
	_mode.figure.work = -1.0
	_mode.rig.eye_part = 0.0
	_mode.rig.wider = 0.0
	_mode.rig.walk_pitch = _pitch
	_mode.walker.start(_came)


## A place in the building, looking somewhere; never mirrored, even when the building is.
func _frame(at: Vector3, degrees: float) -> Transform3D:
	var t := BuildingModels.within(building, Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at))
	return Transform3D(Basis(Vector3.UP, atan2(t.basis.z.x, t.basis.z.z)), t.origin)


## Both in the building before it is turned. Returns where a lantern would be held.
func _watch(eye_at: Vector3, to_at: Vector3, closer: float, shake: float, delta: float) -> Vector3:
	var rig := _mode.rig
	var eye := BuildingModels.within(building, Transform3D(Basis.IDENTITY, eye_at)).origin
	var to := BuildingModels.within(building, Transform3D(Basis.IDENTITY, to_at)).origin
	var way := eye - to
	var k := 1.0 - exp(-delta * 5.0)
	_eye = _eye.lerp(eye, k)
	rig.eye = _eye + Vector3(0, shake, 0)
	rig.eye_part = 1.0
	rig.wider = lerpf(rig.wider, closer, k)
	var yaw := atan2(way.x, way.z)
	rig._shown_yaw = yaw + lerpf(wrapf(rig._shown_yaw - yaw, -PI, PI), 0.0, k)
	rig.yaw = yaw + wrapf(rig._shown_yaw - yaw, -PI, PI) * 0.5
	rig.walk_pitch = lerpf(rig.walk_pitch, atan2(way.y, Vector2(way.x, way.z).length()), k)
	return to.lerp(eye, 0.75) + Vector3(0, 0.7, 0)


# --- each in its own way ----------------------------------------------------------------------------------------

## Pieces in their hands, and what they are called.
func carried() -> int:
	return 0


func title() -> String:
	return ""


func half_done(_b: Building) -> bool:
	return false


func begin(_b: Building) -> void:
	pass


func leave() -> void:
	pass


func act() -> void:
	pass


func let_up() -> void:
	pass


func finger(_at: Vector2, _how: int) -> void:
	pass


func nudge(_by: int) -> void:
	pass


func next() -> void:
	pass


func step(_delta: float) -> void:
	pass


func pose() -> float:
	return 0.0


func offer() -> void:
	pass


## In their arms, on the way to a store.
func show_carried(_body: Transform3D) -> void:
	pass


## At a store. The words for it.
func store() -> String:
	return ""
