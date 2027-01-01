class_name BuildTowerCommand
extends SimCommand
## The player puts a tower into a wall or on free ground, or changes one that stands there (CastleTower.Shape and Top).

var at: Vector2i
var shape: int
var storeys: int
var top: int
var turn: int


func _init(p_at: Vector2i, p_shape: int, p_storeys: int, p_top: int, p_turn := -1) -> void:
	at = p_at
	shape = p_shape
	storeys = p_storeys
	top = p_top
	turn = p_turn


func apply(sim: Simulation) -> void:
	sim.walls.towers.build(at, shape, storeys, top, turn)
