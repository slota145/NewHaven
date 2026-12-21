class_name SimCommand
extends RefCounted
## A player action (place a building, demolish, ...). The UI never changes the simulation state itself:
## it submits a command, and the simulation applies it at the start of its next tick.


## Overridden by commands.
func apply(_sim: Simulation) -> void:
	pass
