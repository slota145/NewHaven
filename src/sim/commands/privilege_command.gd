class_name PrivilegeCommand
extends SimCommand
## The player chooses the privilege goods are sent for, or stops sending (an empty id).

var id: StringName


func _init(p_id: StringName) -> void:
	id = p_id


func apply(sim: Simulation) -> void:
	if id == &"":
		sim.privileges.stop()
	else:
		sim.privileges.choose(id)
