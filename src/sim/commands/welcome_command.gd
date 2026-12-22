class_name WelcomeCommand
extends SimCommand
## The player decides whether settlers from ships are taken in.

var welcome: bool


func _init(p_welcome: bool) -> void:
	welcome = p_welcome


func apply(sim: Simulation) -> void:
	sim.harbour.welcome = welcome
	sim.events.harbour_changed.emit()
