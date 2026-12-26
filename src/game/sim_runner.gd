class_name SimRunner
extends Node
## Runs the simulation in real time: each frame asks the SimClock how many ticks are due and steps the
## Simulation that many times. The bridge between the engine's frames and the fixed-tick game logic.

signal ticked

var simulation: Simulation
var clock: SimClock
## Ticks actually run in the last real second (for the debug panel).
var measured_rate := 0.0
var _rate_ticks := 0
var _rate_time := 0.0


func start_new(balance: BalanceConfig, setup: GameSetup, building_defs: Dictionary[StringName, BuildingDef],
		terrain_defs: Dictionary[StringName, TerrainDef], names: NameList = null,
		letter_defs: Dictionary[StringName, LetterDef] = {},
		privilege_defs: Dictionary[StringName, PrivilegeDef] = {},
		ship_defs: Dictionary[StringName, ShipDef] = {},
		merchant_defs: Dictionary[StringName, MerchantDef] = {}) -> void:
	simulation = Simulation.new(balance, setup, building_defs, terrain_defs, names, letter_defs, privilege_defs, ship_defs, merchant_defs)
	clock = SimClock.new(simulation.balance.day_real_seconds)


func _process(delta: float) -> void:
	if simulation == null:
		return
	var ticks := clock.advance(delta)
	for i: int in ticks:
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
