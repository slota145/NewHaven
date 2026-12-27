class_name SettleCommand
extends SimCommand
## Families sail to a place that was found, to found a settlement there.

var boat_id: int
var place: String
var families: int


func _init(p_boat_id: int, p_place: String, p_families: int) -> void:
	boat_id = p_boat_id
	place = p_place
	families = p_families


func apply(sim: Simulation) -> void:
	sim.explorers.settle(boat_id, place, families)
