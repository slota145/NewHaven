class_name GovernorPots
extends GovernorWares
## What the governor makes at the potter's wheel (GovernorDeeds.potter). The best stand on the bench before every pottery.

const WORKS := &"pottery"
const GOOD := &"pots"


func _init(sim: Simulation) -> void:
	super(sim)
	works = WORKS
	raw = &"clay"
	good = GOOD
	first_deed = &"first_deed_pot"
	master_deed = &"master_pot"
