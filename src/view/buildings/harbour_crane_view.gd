class_name HarbourCraneView
extends Node3D
## The moving parts of the harbour's crane: two treadwheels, the arm and its hook with a board of goods. It lifts what
## really moves: for our ships from the quay on board, from the king's ship ashore. One round ends before the next begins.

const FAR := 140.0
## Ticks of the game one round takes, and radians the wheels turn while the load goes all the way up.
const ROUND := 34.0
const TURNS := 9.0
const PIECES := 4
## The part of the round when the load touches the deck.
const DOWN := 0.61

var _sim: Simulation
var _b: Building
var _arm := MeshInstance3D.new()
var _rope := MeshInstance3D.new()
var _hook := MeshInstance3D.new()
var _board := MeshInstance3D.new()
var _goods: Array[MeshInstance3D] = []
var _wheels: Array[MeshInstance3D] = []
## Part of the round (0..1), or less than 0 while it waits.
var _t := -1.0
var _was := -1.0
var _down := false
var _ashore := false
var _deck_y := 0.0
var _ship_turn := 0.0
var _quay_turn := PI * 0.5


func setup(sim: Simulation, b: Building, material: Material) -> void:
	_sim = sim
	_b = b
	_arm.mesh = DockModels.arm_mesh()
	_rope.mesh = ShipyardModels.rope_mesh()
	_hook.mesh = ShipyardModels.hook_mesh()
	_hook.scale = Vector3.ONE * 2.0
	_board.mesh = DockModels.board_mesh()
	var parts: Array[MeshInstance3D] = [_arm, _rope, _hook, _board]
	for s: int in [-1, 1]:
		var wheel := MeshInstance3D.new()
		wheel.mesh = YardParts.treadwheel(DockModels.WHEEL_RADIUS, 1.0)
		wheel.position = Vector3(DockModels.WHEEL.x * s, DockModels.FLOOR + DockModels.WHEEL.y, DockModels.WHEEL.z)
		_wheels.append(wheel)
		parts.append(wheel)
	for i: int in PIECES:
		var piece := MeshInstance3D.new()
		_board.add_child(piece)
		piece.material_override = material
		piece.position = Vector3(-0.38 + 0.76 * (i % 2), -1.5, -0.38 + 0.76 * floorf(i * 0.5))
		_goods.append(piece)
	for part: MeshInstance3D in parts:
		part.material_override = material
		part.visibility_range_end = FAR
		add_child(part)
	var side := _sim.cranes.side(b)
	_quay_turn = (side if side else 1) * PI * 0.5
	_pose()


## How far the people in the wheels have walked (m), and whether they walk now.
func steps() -> float:
	return rope(maxf(_t, 0.0)) * TURNS * DockModels.WHEEL_RADIUS


func turning() -> bool:
	return _t >= 0.0 and absf(rope(_t + 0.004) - rope(_t - 0.004)) > 0.0005


## Whether a load has been put down since this was asked last.
func put_down() -> bool:
	var down := _down
	_down = false
	return down


func load_at() -> Vector3:
	return _board.global_position


func busy() -> bool:
	return _t >= 0.0


## ticks: how much of the game's time has gone by.
func advance(ticks: float) -> void:
	if _t < 0.0:
		_begin()
	else:
		var before := _t
		_t += ticks / ROUND
		if before < DOWN and _t >= DOWN:
			_down = true
		if _t >= 1.0:
			_t = -1.0
			_begin()
	if _t != _was:
		_was = _t
		_pose()


func _begin() -> void:
	var job := _sim.cranes.job(_b)
	if job.is_empty():
		return
	_t = 0.0
	_ashore = job["ashore"]
	var at: Vector2 = (job["at"] as Vector2) - _b.middle()
	at = at.rotated(_b.rotation * PI * 0.5) - Vector2(0, DockModels.MAST_Z)
	_ship_turn = clampf(atan2(at.x, at.y), -1.0, 1.0)
	_deck_y = float(job["deck"]) - _b.base_height * RegionMap.HEIGHT_STEP
	var mesh := CitizenMeshes.piece_of(job["good"])
	var box := mesh.get_aabb()
	var fit := minf(1.0, 0.8 / maxf(box.size.x, box.size.z))
	for i: int in PIECES:
		_goods[i].mesh = mesh
		_goods[i].scale = Vector3.ONE * fit
		_goods[i].position.y = -1.5 - box.position.y * fit


## 0 = down where it picks up, 1 = up; down once more where it puts the load.
static func rope(t: float) -> float:
	if t < 0.5:
		return smoothstep(0.06, 0.3, t)
	return 1.0 - smoothstep(0.5, 0.62, t) + smoothstep(0.68, 0.78, t) - smoothstep(0.9, 1.0, t)


static func over(t: float) -> float:
	return smoothstep(0.28, 0.5, t) - smoothstep(0.76, 0.94, t)


func _pose() -> void:
	var t := maxf(_t, 0.0)
	var from := _ship_turn if _ashore else _quay_turn
	var to := _quay_turn if _ashore else _ship_turn
	var turn := lerpf(from, to, over(t))
	var foot := Vector3(0, 0, DockModels.MAST_Z)
	var tip := foot + Vector3(sin(turn) * DockModels.REACH, DockModels.FLOOR + DockModels.ARM_Y, cos(turn) * DockModels.REACH)
	var ground := DockModels.FLOOR + 1.75
	var deck := _deck_y + 1.75
	var second := t > 0.4 and t < 0.86
	var low := deck if second != _ashore else ground
	var y := lerpf(low, tip.y - 0.7, rope(t))
	_arm.transform = Transform3D(Basis(Vector3.UP, turn), foot)
	for wheel: MeshInstance3D in _wheels:
		wheel.rotation.x = -rope(t) * TURNS
	_rope.transform = Transform3D(Basis.from_scale(Vector3(1.5, maxf(tip.y - y, 0.05), 1.5)), tip)
	_hook.position = Vector3(tip.x, y, tip.z)
	_board.transform = Transform3D(Basis(Vector3.UP, turn * 0.5 + 0.06 * sin(t * 30.0)), Vector3(tip.x, y - 0.1, tip.z))
	for piece: MeshInstance3D in _goods:
		piece.visible = _t >= 0.0 and _t < 0.65
