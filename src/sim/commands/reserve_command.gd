class_name ReserveCommand
extends SimCommand
## The iron works cast some guns for the stores, or only those a battery waits for.

var on: bool


func _init(p_on: bool) -> void:
	on = p_on


func apply(sim: Simulation) -> void:
	sim.battery.reserve = on
