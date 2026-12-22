class_name PlaceFieldCommand
extends SimCommand
## The player lays out a field on the drawn cells (those that cannot be ploughed are left out).

var def_id: StringName
var cells: PackedInt32Array


func _init(p_def_id: StringName, p_cells: PackedInt32Array) -> void:
	def_id = p_def_id
	cells = p_cells


func apply(sim: Simulation) -> void:
	sim.buildings.place_field(def_id, cells)
