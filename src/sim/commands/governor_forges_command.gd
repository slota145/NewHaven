class_name GovernorForgesCommand
extends SimCommand
## The governor finished a piece at the forge, or brought it to a store.

var building: int
## The kind of piece as in GovernorForge.GOODS (-1 = it is brought to a store), and its marks (0..100).
var kind: int
var marks: int


func _init(p_building := 0, p_kind := -1, p_marks := 0) -> void:
	building = p_building
	kind = p_kind
	marks = p_marks


func apply(sim: Simulation) -> void:
	if kind < 0:
		sim.governor.smith.store()
	else:
		sim.governor.smith.finish(building, kind, marks)
