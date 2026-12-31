class_name GovernorFiresCommand
extends SimCommand
## The governor at the helm of a warship lets the guns fire (Gunnery): all of them with powder alone, or one side, with
## cannonballs towards a place on the water.

## 1 = the ship's +x, -1 = the other, 0 = both; Cannonade.AHEAD = the gun at the bow.
var side: int
## Where to (radians, metres); 0 metres = without balls.
var bearing: float
var distance: float


func _init(p_side := 0, p_bearing := 0.0, p_distance := 0.0) -> void:
	side = p_side if p_side == Cannonade.AHEAD else signi(p_side)
	bearing = p_bearing
	distance = p_distance


func apply(sim: Simulation) -> void:
	sim.gunnery.fire_at_helm(side, bearing, distance)
