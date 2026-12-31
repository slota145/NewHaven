class_name GovernorFiresCommand
extends SimCommand
## The governor at the helm of a warship lets all its guns fire, with powder alone (Gunnery).


func apply(sim: Simulation) -> void:
	sim.gunnery.fire_at_helm()
