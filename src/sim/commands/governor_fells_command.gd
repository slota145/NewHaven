class_name GovernorFellsCommand
extends SimCommand
## The governor at a tree (GovernorDeeds): this one is theirs now, or it falls, or they leave it alone again.

enum What { CHOOSE, FELL, LEAVE }

var cell: int
var what: What


func _init(p_cell: int, p_what: What) -> void:
	cell = p_cell
	what = p_what


func apply(sim: Simulation) -> void:
	match what:
		What.CHOOSE:
			sim.governor.choose(cell)
		What.FELL:
			sim.governor.fell(cell)
		What.LEAVE:
			sim.governor.tree = -1
