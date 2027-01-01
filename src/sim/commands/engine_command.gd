class_name EngineCommand
extends SimCommand
## What the player wants with a gun or an engine of the castle (EngineSystem): a new one there, or one that stands turned,
## taken away or practised with.

## MAN: the governor stands at it (-1 = at none), so nobody else begins anything there.
enum What { BUILD, TURN, REMOVE, DRILL, MAN }

var what: What
## Of the engine; CastleEngine.Kind when it is new.
var id: int
var at: Vector2
var turn: int


func _init(p_what: What, p_id: int, p_turn := -1, p_at := Vector2.ZERO) -> void:
	what = p_what
	id = p_id
	turn = p_turn
	at = p_at


func apply(sim: Simulation) -> void:
	match what:
		What.BUILD:
			sim.engines.build(at, id, turn)
		What.TURN:
			sim.engines.turn_to(id, turn)
		What.REMOVE:
			sim.engines.remove(id)
		What.DRILL:
			sim.engines.call_drill(id)
		What.MAN:
			sim.engines.manned = id
