class_name SetCropCommand
extends SimCommand
## The player chooses what grows in a vegetable garden, from the next planting on.

var building_id: int
var crop: StringName


func _init(p_building_id: int, p_crop: StringName) -> void:
	building_id = p_building_id
	crop = p_crop


func apply(sim: Simulation) -> void:
	sim.farming.choose(building_id, crop)
