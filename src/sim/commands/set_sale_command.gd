class_name SetSaleCommand
extends SimCommand
## The player puts a good up for sale overseas and says how much of it stays, or takes it off the list.

var good: StringName
var on: bool
var keep: int


func _init(p_good: StringName, p_on: bool, p_keep := 0) -> void:
	good = p_good
	on = p_on
	keep = p_keep


func apply(sim: Simulation) -> void:
	sim.fleet.trade.set_sale(good, on, keep)
