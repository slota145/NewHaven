class_name TradeCommand
extends SimCommand
## The player takes one of the offers of the merchant whose ship is in the harbour.

var offer: int


func _init(p_offer: int) -> void:
	offer = p_offer


func apply(sim: Simulation) -> void:
	sim.harbour.trade(offer)
