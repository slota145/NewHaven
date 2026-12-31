class_name DressShipCommand
extends SimCommand
## One of our ships shall look like that (ShipDress).

var boat_id: int
var wish: Dictionary[StringName, StringName]


func _init(p_boat_id: int, p_wish: Dictionary[StringName, StringName]) -> void:
	boat_id = p_boat_id
	wish = ShipDress.clean(p_wish)


func apply(sim: Simulation) -> void:
	sim.dressing.order(boat_id, wish)
