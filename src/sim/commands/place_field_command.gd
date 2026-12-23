class_name PlaceFieldCommand
extends SimCommand
## The player lays out a field on the drawn cells (those that cannot be ploughed are left out).

var def_id: StringName
var cells: PackedInt32Array
## For a vegetable garden.
var crop: StringName


func _init(p_def_id: StringName, p_cells: PackedInt32Array, p_crop := Crops.MIXED) -> void:
	def_id = p_def_id
	cells = p_cells
	crop = p_crop


func apply(sim: Simulation) -> void:
	sim.buildings.place_field(def_id, cells, crop)
