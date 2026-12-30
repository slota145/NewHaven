class_name GovernorSteersCommand
extends SimCommand
## Where the ship under the governor's hand is now (GovernorHelm).

var at: Vector2
var degrees: float


func _init(p_at: Vector2, p_degrees: float) -> void:
	at = p_at
	degrees = p_degrees


func apply(sim: Simulation) -> void:
	sim.governor.helm.steer(at, degrees)
