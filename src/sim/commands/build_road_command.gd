class_name BuildRoadCommand
extends SimCommand
## The player draws a road between two cells, or removes one (RoadSystem.Kind.NONE).

var from: Vector2i
var to: Vector2i
var kind: int


func _init(p_from: Vector2i, p_to: Vector2i, p_kind: int) -> void:
	from = p_from
	to = p_to
	kind = p_kind


func apply(sim: Simulation) -> void:
	sim.roads.build(from, to, kind)
