class_name SimRunner
extends Node
## Runs the simulation in real time: each frame asks the SimClock how many ticks are due and steps the
## Simulation that many times. The bridge between the engine's frames and the fixed-tick game logic.

signal ticked

## The settlement that is shown, and all of them.
var simulation: Simulation
var realm: Realm
var clock: SimClock
## Ticks actually run in the last real second (for the debug panel).
var measured_rate := 0.0
var _rate_ticks := 0
var _rate_time := 0.0


func start(sim: Simulation) -> void:
	simulation = sim
	if realm == null:
		realm = Realm.new(sim)
	clock = SimClock.new(simulation.balance.day_real_seconds)


func _process(delta: float) -> void:
	if simulation == null:
		return
	var ticks := clock.advance(delta)
	for i: int in ticks:
		if realm:
			realm.step()
		else:
			simulation.step()
	if ticks == 0:
		simulation.apply_commands()  # paused (or between ticks): orders still show at once
	else:
		ticked.emit()
	_rate_ticks += ticks
	_rate_time += delta
	if _rate_time >= 1.0:
		measured_rate = _rate_ticks / _rate_time
		_rate_ticks = 0
		_rate_time = 0.0
