class_name QuarryCrane
extends Node3D
## The moving part of a quarry's crane and the stone waiting beside it. The crane follows the work: while the
## stonecutters free blocks from the ledge its hook comes for them, lifts them and puts them on the stack
## just as the stone is ready. The stack shows the stone that really waits there.

## Where the mast stands, how far the arm and its counterweight reach, its underside (m, in the building's own space).
const MAST := Vector2(2.65, -0.7)
const REACH := 3.3
const TAIL := 1.35
const ARM_Y := 4.75
## Middle of the blocks on the ledge, before they are lifted.
const PICK := Vector2(0.65, -2.45)
const BLOCK := Vector3(0.69, 0.44, 0.6)
const STACK := Vector2(2.55, 1.55)
## Bottom of the load on its way: over people's heads and the stack.
const TRAVEL_Y := 2.75
## From the bottom of the load to the hook.
const SLING := 0.72
const MAX_BLOCKS := 12

var _b: Building
var _def: BuildingDef
var _arm := MeshInstance3D.new()
var _trolley := MeshInstance3D.new()
var _rope := MeshInstance3D.new()
var _hook := MeshInstance3D.new()
var _load := MeshInstance3D.new()
var _stack: Array[MeshInstance3D] = []
## The stone on the mason's bench and what is still to come off it.
var _piece := MeshInstance3D.new()
var _rough := MeshInstance3D.new()
var _ledge := 0.0
## Progress of the work as shown (it runs smoothly between the game's minutes).
var _shown := 0.0
var _lands_y := 0.0
var _lands_z := 0.0


## ledge: height of the ledge at PICK over the building's base.
func setup(b: Building, def: BuildingDef, material: Material, ledge: float, seen_to: float) -> void:
	_b = b
	_def = def
	_ledge = ledge
	_shown = ProductionSystem.progress(b, def)
	_arm.mesh = QuarryModels.arm_mesh()
	_trolley.mesh = QuarryModels.trolley_mesh()
	_rope.mesh = QuarryModels.rope_mesh()
	_hook.mesh = QuarryModels.hook_mesh()
	_load.mesh = QuarryModels.load_mesh()
	_piece.mesh = QuarryModels.piece_mesh()
	_rough.mesh = QuarryModels.rough_mesh()
	_piece.position = StoneWork.PIECE
	_rough.position = StoneWork.PIECE
	var parts: Array[MeshInstance3D] = [_arm, _trolley, _rope, _hook, _load, _piece, _rough]
	for i: int in MAX_BLOCKS:
		var block := MeshInstance3D.new()
		block.mesh = QuarryModels.block_mesh(i % 3)
		block.position = place_of(i)
		_stack.append(block)
		parts.append(block)
	for part: MeshInstance3D in parts:
		part.material_override = material
		part.visibility_range_end = seen_to
		part.visibility_range_end_margin = 3.0
		add_child(part)
	_arm.position = Vector3(MAST.x, 0, MAST.y)
	_aim(_waiting(), 1.0)
	_pose()


## Middle of the bottom of the i-th block of the stack: pairs beside each other, two pairs in a layer.
static func place_of(i: int) -> Vector3:
	@warning_ignore("integer_division")
	var pair := i / 2
	@warning_ignore("integer_division")
	var layer := pair / 2
	return Vector3(STACK.x + (0.355 if i % 2 else -0.355) + 0.05 * (layer % 2), BuildingModels.FLOOR_Y + layer * (BLOCK.y + 0.01),
		STACK.y + (pair % 2) * (BLOCK.z + 0.05))


func advance(delta: float) -> void:
	var goal := ProductionSystem.progress(_b, _def)
	var next := goal < _shown - 0.4
	if next:
		goal += 1.0  # the next blocks are begun: first put these down
	_shown += (goal - _shown) * (1.0 - exp(-5.0 * delta))
	if next and _shown > 0.985:
		_shown = maxf(_shown - 1.0, 0.0)
	_aim(_waiting(), 1.0 - exp(-4.0 * delta))
	_pose()


## Blocks lying in the stack; those still hanging are already counted by the simulation, but not here.
func _waiting() -> int:
	var made: int = _def.recipe_outputs.get(&"stone", 0)
	var hanging := _shown > 0.6 and ProductionSystem.progress(_b, _def) < _shown - 0.4
	return clampi(_b.output.get(&"stone", 0) - (made if hanging else 0), 0, MAX_BLOCKS)


func _aim(count: int, weight: float) -> void:
	for i: int in MAX_BLOCKS:
		_stack[i].visible = i < count
	var a := place_of(count)
	var b := place_of(count + 1)
	_lands_y = lerpf(_lands_y, maxf(a.y, b.y), weight)
	_lands_z = lerpf(_lands_z, (a.z + b.z) * 0.5, weight)


## Everything where it belongs at this moment of the work.
func _pose() -> void:
	var p := _shown
	var pick := Vector3(PICK.x, _ledge, PICK.y)
	var drop := Vector3(STACK.x, _lands_y, _lands_z)
	# 1 = over the stack, 0 = over the ledge
	var over := 1.0 - smoothstep(0.08, 0.3, p) + smoothstep(0.62, 0.86, p)
	var from := polar(pick)
	var to := polar(drop)
	var turn := lerpf(from.x, to.x, over)
	var out := lerpf(from.y, to.y, over)
	var low := drop.y if p < 0.15 or p > 0.8 else pick.y
	var raised := 1.0
	if p < 0.15:
		raised = smoothstep(0.0, 0.09, p)
	elif p < 0.6:
		raised = 1.0 - smoothstep(0.3, 0.4, p) + smoothstep(0.5, 0.62, p)
	elif p > 0.8:
		raised = 1.0 - smoothstep(0.86, 0.98, p)
	var y := lerpf(low, maxf(TRAVEL_Y, low), raised)
	var at := Vector3(MAST.x + sin(turn) * out, y, MAST.y + cos(turn) * out)
	_arm.rotation.y = turn
	_trolley.transform = Transform3D(Basis(Vector3.UP, turn), Vector3(at.x, ARM_Y, at.z))
	_hook.position = at + Vector3(0, SLING, 0)
	_rope.transform = Transform3D(Basis.from_scale(Vector3(1, ARM_Y - y - SLING, 1)), Vector3(at.x, ARM_Y, at.z))
	if p < 0.5:
		# cut around, then levered out of the rock onto the ledge
		_load.position = pick + Vector3(0, 0, -0.95 * (1.0 - StoneWork.pried(p)))
	else:
		_load.position = at
	_piece.visible = p < StoneWork.DRESSED
	_rough.visible = _piece.visible
	_rough.scale = Vector3.ONE * lerpf(1.0, 0.72, smoothstep(0.03, 0.85, p))


## Angle and distance of a point from the mast.
static func polar(at: Vector3) -> Vector2:
	var d := Vector2(at.x, at.z) - MAST
	return Vector2(atan2(d.x, d.y), d.length())
