class_name GuestCommand
extends SimCommand
## The player's word to a merchant from far away: agrees to one of the offers, changes their mind, or says goodbye.

var what: SeaGuests.What
var index: int


func _init(p_what: SeaGuests.What, p_index := 0) -> void:
	what = p_what
	index = p_index


func apply(sim: Simulation) -> void:
	sim.fleet.guests.answer(what, index)
