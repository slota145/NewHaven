class_name GovernorLoaves
extends GovernorWares
## What the governor bakes (GovernorDeeds.baker). The best are shown at the stall before every bakery.

const WORKS := &"bakery"
const GOOD := &"bread"


func _init(sim: Simulation) -> void:
	super(sim)
	works = WORKS
	raw = &"flour"
	good = GOOD
	first_deed = &"first_deed_bread"
	master_deed = &"master_bread"
