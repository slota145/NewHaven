class_name Angling
extends RefCounted
## The governor with a rod: cast, wait, and pull at the right moment. In real seconds, like the walk. The catch lies in a
## basket and is worth nothing yet: it has to be carried to a store.

signal told(words: String)
signal splashed(strong: bool)
signal landed(boot: bool)

enum State { IDLE, CAST, WAIT, BITE, LIFT, MISS }

const BASKET := GovernorDeeds.LOAD
const CAST_TIME := 0.9
const BITE_TIME := 1.4
const LIFT_TIME := 1.1
const MISS_TIME := 1.3
const WAIT_TIME := Vector2(3.5, 9.0)
## The float is this far in front of the feet, and one stands at most so far from the water.
const LINE := 2.58
const SHORE := 1.7
## One catch in so many is an old boot.
const BOOTS := 13
const BOOT_WORDS: Array[String] = ["But! Lewy. Ktoś tu wracał do domu na jednej nodze.", "Stary but. Ryby pewnie odetchnęły, że to już nie ich kłopot.",
	"Znowu but? Nie, pierwszy raz. Ale mewa już wie."]

## What is said when nothing more goes into it.
const FULL := "Kosz pełny! Zanieś go do składu."
var full_words := FULL

var state := State.IDLE
var fish := 0
## 0..1 through the present state.
var part := 0.0
var boot := false
## How far the float is pulled about by somebody who only tastes (0..1).
var nibble := 0.0
var rng := RandomNumberGenerator.new()
var _time := 0.0
var _long := 1.0
var _nibble_at := 0.0


## The direction to fish in from here, the nearest to where one looks; INF when no water is in reach.
## free: func(at: Vector2) -> bool, whether the line can come down there (no ship lies there).
static func spot(sim: Simulation, at: Vector2, yaw: float, free := Callable()) -> float:
	# rather into open water than between two quays
	for i: int in 32:
		var open_ := i < 16
		i %= 16
		var a := yaw + ((i + 1) >> 1) * (1 if i % 2 else -1) * TAU / 16.0
		var way := Vector2(sin(a), cos(a))
		var near := false
		for d: float in [0.8, 1.2, SHORE]:
			near = near or _wet(sim, at + way * d)
		if near and _wet(sim, at + way * LINE) and _wet(sim, at + way * (LINE - 0.5)) and (not open_ or _wet(sim, at + way * (LINE + 1.5)) and _wet(sim, at + way * (LINE + 3.0))) and (not free.is_valid() or free.call(at + way * LINE)):
			return a
	return INF


static func _wet(sim: Simulation, p: Vector2) -> bool:
	var x := floori(p.x)
	var z := floori(p.y)
	return sim.region.in_bounds(x, z) and sim.paths.is_water(sim.region.index(x, z)) and sim.buildings.occupancy[sim.region.index(x, z)] == 0


func busy() -> bool:
	return state != State.IDLE


func full() -> bool:
	return fish >= BASKET


func start() -> void:
	if not busy() and not full():
		_go(State.CAST, CAST_TIME)


func stop() -> void:
	state = State.IDLE
	nibble = 0.0


## The player pulls.
func strike() -> void:
	if state == State.BITE:
		boot = rng.randi() % BOOTS == 0
		_go(State.LIFT, LIFT_TIME)
		splashed.emit(true)
	elif state == State.WAIT:
		told.emit("Za wcześnie! Poczekaj, aż spławik zniknie pod wodą.")
		_go(State.MISS, MISS_TIME)


func step(delta: float) -> void:
	if state == State.IDLE:
		return
	_time += delta
	part = clampf(_time / _long, 0.0, 1.0)
	nibble = 0.0
	if state == State.WAIT:
		# now and then only a taste of the bait
		var t := _time - _nibble_at
		nibble = sin(t / 0.5 * PI) * 0.4 if t > 0.0 and t < 0.5 and _nibble_at < _long - 1.0 else 0.0
		if t >= 0.5:
			_nibble_at = _time + rng.randf_range(1.0, 3.0)
	if part < 1.0:
		return
	match state:
		State.CAST:
			splashed.emit(false)
			_go(State.WAIT, rng.randf_range(WAIT_TIME.x, WAIT_TIME.y))
			_nibble_at = rng.randf_range(1.0, 3.0)
		State.WAIT:
			splashed.emit(true)
			_go(State.BITE, BITE_TIME)
		State.BITE:
			told.emit("Uciekła! Pewnie opowiada teraz koleżankom.")
			_go(State.MISS, MISS_TIME)
		State.MISS:
			_go(State.CAST, CAST_TIME)
		State.LIFT:
			fish += 0 if boot else 1
			landed.emit(boot)
			if boot:
				told.emit(BOOT_WORDS[rng.randi() % BOOT_WORDS.size()])
			if full():
				told.emit(full_words)
				stop()
			else:
				_go(State.CAST, CAST_TIME)


func _go(next: State, long: float) -> void:
	state = next
	_time = 0.0
	part = 0.0
	_long = long
	nibble = 0.0
