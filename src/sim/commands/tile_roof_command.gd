class_name TileRoofCommand
extends SimCommand
## The player wants a roof of glazed tiles on a house, in one of HomeComforts.ROOFS; -1 = not any more.

var building_id: int
var colour: int


func _init(p_building_id: int, p_colour: int) -> void:
	building_id = p_building_id
	colour = p_colour


func apply(sim: Simulation) -> void:
	sim.comforts.order_roof(building_id, colour)
