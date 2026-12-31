class_name GovernorBattlesCommand
extends SimCommand
## The governor is back from the open sea: how the battle ended (Gunnery.back_from_sea).

var ended: SeaBattle.State


func _init(p_ended := SeaBattle.State.FIGHT) -> void:
	ended = p_ended


func apply(sim: Simulation) -> void:
	sim.gunnery.back_from_sea(ended)
