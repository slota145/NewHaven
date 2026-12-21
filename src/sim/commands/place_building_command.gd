class_name PlaceBuildingCommand
extends SimCommand
## The player places a building (a construction site starts).

var def_id: StringName
var origin: Vector2i
var rotation: int


func _init(p_def_id: StringName, p_origin: Vector2i, p_rotation: int = 0) -> void:
	def_id = p_def_id
	origin = p_origin
	rotation = p_rotation


func apply(sim: Simulation) -> void:
	sim.buildings.place(def_id, origin, rotation)
