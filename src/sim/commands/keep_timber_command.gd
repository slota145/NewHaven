class_name KeepTimberCommand
extends SimCommand
## How much wood stays in the stores for building (TimberReserve).

var count: int


func _init(p_count: int) -> void:
	count = p_count


func apply(sim: Simulation) -> void:
	sim.timber.kept = maxi(count, 0)
