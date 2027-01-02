class_name GovernorLoavesCommand
extends SimCommand
## The governor finished a loaf, or brought it to a store.

var building: int
## GovernorLoaves.best (-1 = it is brought to a store), its marks (0..100) and how it looks.
var kind: int
var marks: int
var look: Dictionary


func _init(p_building := 0, p_kind := -1, p_marks := 0, p_look := {}) -> void:
	building = p_building
	kind = p_kind
	marks = p_marks
	look = p_look


func apply(sim: Simulation) -> void:
	if kind < 0:
		sim.governor.baker.store()
	else:
		sim.governor.baker.finish(building, kind, marks, look)
