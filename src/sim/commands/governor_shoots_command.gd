class_name GovernorShootsCommand
extends SimCommand
## The governor lets an engine of the castle go (EngineSystem.governor_shoots).

var id: int
var direction: float
var far: float


func _init(p_id: int, p_direction: float, p_far: float) -> void:
	id = p_id
	direction = p_direction
	far = p_far


func apply(sim: Simulation) -> void:
	sim.engines.governor_shoots(id, direction, far)
