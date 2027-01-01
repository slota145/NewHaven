class_name DigCommand
extends SimCommand
## The player draws a moat, a pond or a row of stakes, or wants them gone (MoatSystem).

var from: Vector2i
var to: Vector2i
## WallSystem.Kind.MOAT or STAKES.
var kind: int
var wide: int
var block: bool
var undo: bool


func _init(p_from: Vector2i, p_to: Vector2i, p_kind: int, p_wide: int, p_block := false, p_undo := false) -> void:
	from = p_from
	to = p_to
	kind = p_kind
	wide = p_wide
	block = p_block
	undo = p_undo


func apply(sim: Simulation) -> void:
	sim.moats.order(from, to, kind, wide, block, undo)
