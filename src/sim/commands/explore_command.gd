class_name ExploreCommand
extends SimCommand
## Two people (boat_id 0) or a ship are to see what is there; or a party on its way is called back.

var boat_id: int
var target: Vector2
var back: int


func _init(p_boat_id: int, p_target: Vector2, p_back := 0) -> void:
	boat_id = p_boat_id
	target = p_target
	back = p_back


func apply(sim: Simulation) -> void:
	if back:
		sim.explorers.call_back(back)
	else:
		sim.explorers.send(boat_id, target)
