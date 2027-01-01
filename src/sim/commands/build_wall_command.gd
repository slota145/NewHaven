class_name BuildWallCommand
extends SimCommand
## The player draws a wall, a palisade or stairs between two cells, or removes them (WallSystem.Kind).

var from: Vector2i
var to: Vector2i
var kind: int
## The whole rectangle instead of a line.
var block: bool


func _init(p_from: Vector2i, p_to: Vector2i, p_kind: int, p_block := false) -> void:
	from = p_from
	to = p_to
	kind = p_kind
	block = p_block


func apply(sim: Simulation) -> void:
	sim.walls.build(from, to, kind, block)
