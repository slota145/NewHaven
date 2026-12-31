class_name GovernorBattlesCommand
extends SimCommand
## The governor is back from the open sea: how the battle ended, whose wish it was, and what the ship looks like (Gunnery.back_from_sea).

var ended: SeaBattle.State
## CommissionDef.
var commission: StringName
var hurt: Array


func _init(p_ended := SeaBattle.State.FIGHT, p_commission := &"", p_hurt: Array = []) -> void:
	ended = p_ended
	commission = p_commission
	hurt = p_hurt


func apply(sim: Simulation) -> void:
	sim.gunnery.back_from_sea(ended, commission, hurt)
