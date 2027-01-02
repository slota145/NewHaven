class_name GovernorLogsCommand
extends SimCommand
## Logs of the governor's own tree: picked up, laid down at a woodcutters' hut, brought to a store, or back where they were.

enum What { TAKE, LAY, STORE, DROP }

var what: What
## The cell of the tree, or the number of the hut.
var id: int


func _init(p_what: What, p_id := 0) -> void:
	what = p_what
	id = p_id


func apply(sim: Simulation) -> void:
	match what:
		What.TAKE:
			sim.governor.take_logs(id)
		What.LAY:
			sim.governor.lay_logs(id)
		What.STORE:
			sim.governor.store_logs()
		What.DROP:
			sim.governor.drop_logs()
