class_name Simulation
extends RefCounted
## Root of the game state and the fixed order of systems in one tick (docs/ARCHITECTURE.md, section 3).
## Pure data and logic: no nodes, no rendering, runs headless. Driven from the game layer (or by tests) via step().
## 1 tick = 1 game minute.

var tick: int
var world_seed: int
var calendar: GameCalendar
## The ground of the region (one region = one settlement, decision D11).
var region: RegionMap
var scheduler := EventScheduler.new()
var events := SimEvents.new()
var _commands: Array[SimCommand] = []
var _handlers: Dictionary[StringName, Callable] = {}
var _region_size: int


func _init(balance: BalanceConfig = null, p_world_seed: int = 1) -> void:
	if balance == null:
		balance = BalanceConfig.new()
	_region_size = balance.region_size
	calendar = GameCalendar.new(balance.days_per_season)
	tick = balance.start_minute_of_day
	world_seed = p_world_seed
	region = RegionGenerator.generate(world_seed, _region_size)


## Queues a player action for the start of the next tick.
func submit(command: SimCommand) -> void:
	_commands.append(command)


## A system registers the handler of its scheduled events: handler(event: Dictionary).
func on_event(type: StringName, handler: Callable) -> void:
	_handlers[type] = handler


## One tick of the game.
func step() -> void:
	# 1. player commands
	var commands := _commands
	_commands = []
	for command: SimCommand in commands:
		command.apply(self)
	# 2. time and planned events
	tick += 1
	for event: Dictionary in scheduler.pop_due(tick):
		var handler: Callable = _handlers.get(event["type"], Callable())
		if handler.is_valid():
			handler.call(event)
		else:
			push_warning("Simulation: no handler for event %s" % event["type"])
	# (later: construction, workforce, production, logistics, needs, population, settlements)
	# last: calendar events for the view
	if calendar.minute_of_day(tick) == 0:
		var day := calendar.day(tick)
		events.day_started.emit(day)
		if calendar.day_of_season(tick) == 0:
			events.season_changed.emit(calendar.season(tick), calendar.year(tick))
			if calendar.season(tick) == 0:
				events.year_started.emit(calendar.year(tick))


func to_dict() -> Dictionary:
	# the region is not saved: it is generated again from the seed (later: plus the list of changes)
	return {"tick": tick, "seed": world_seed, "scheduler": scheduler.to_dict()}


func from_dict(d: Dictionary) -> void:
	tick = int(d.get("tick", tick))
	var saved_seed := int(d.get("seed", world_seed))
	if saved_seed != world_seed:
		world_seed = saved_seed
		region = RegionGenerator.generate(world_seed, _region_size)
	scheduler.from_dict(d.get("scheduler", {}))
