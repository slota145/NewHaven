class_name BuildGateCommand
extends SimCommand
## The player puts a gate into a wall or over a road, or changes one that stands there (CastleTower.Form).

var at: Vector2i
var form: int
var storeys: int
var top: int
var bridge: bool
var turn: int


func _init(p_at: Vector2i, p_form: int, p_storeys: int, p_top: int, p_bridge := false, p_turn := -1) -> void:
	at = p_at
	form = p_form
	storeys = p_storeys
	top = p_top
	bridge = p_bridge
	turn = p_turn


func apply(sim: Simulation) -> void:
	sim.walls.towers.build_gate(at, form, storeys, top, bridge, turn)
