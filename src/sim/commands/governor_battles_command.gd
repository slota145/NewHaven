class_name GovernorBattlesCommand
extends SimCommand
## The governor is back from the open sea: how the battle ended, whose wish it was, and what the ship looks like (Gunnery.back_from_sea).

var ended: SeaBattle.State
## CommissionDef.
var commission: StringName
var hurt: Array
## The same of the ships that sailed along, by their numbers.
var with: Dictionary[int, Array]
## Ravens whose cabin was searched (Boarding).
var cabins := 0


func _init(p_ended := SeaBattle.State.FIGHT, p_commission := &"", p_hurt: Array = [], p_with: Dictionary[int, Array] = {}, p_cabins := 0) -> void:
	ended = p_ended
	commission = p_commission
	hurt = p_hurt
	with = p_with
	cabins = p_cabins


func apply(sim: Simulation) -> void:
	sim.gunnery.back_from_sea(ended, commission, hurt, with, cabins)
