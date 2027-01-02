class_name GuardPlaceCommand
extends SimCommand
## Where the player wants a guard (GuardPlaces): a new place, or one that is there turned, for other hours, or no longer.

enum What { ADD, TURN, HOURS, REMOVE }

var what: What
var id: int
## TURN, ADD: which way; HOURS: GuardPlaces.Hours.
var value: int
var at: Vector2
var hours: int


func _init(p_what: What, p_id: int, p_value := -1, p_at := Vector2.ZERO, p_hours := 0) -> void:
	what = p_what
	id = p_id
	value = p_value
	at = p_at
	hours = p_hours


func apply(sim: Simulation) -> void:
	match what:
		What.ADD:
			sim.garrison.places.add(at, value, hours)
		What.TURN:
			sim.garrison.places.turn_to(id, value)
		What.HOURS:
			sim.garrison.places.set_hours(id, value)
		What.REMOVE:
			sim.garrison.places.remove(id)
