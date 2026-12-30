class_name GovernorBringsCommand
extends SimCommand
## The governor puts down what they have carried to a store (GovernorDeeds).

var good: StringName
var count: int


func _init(p_good: StringName, p_count: int) -> void:
	good = p_good
	count = p_count


func apply(sim: Simulation) -> void:
	sim.governor.bring(good, count)
