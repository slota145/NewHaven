class_name SimClock
extends RefCounted
## Real-time pacing of the simulation: how many ticks to run this frame (pause, 1×, 2×, 4×, 8×).
## The game logic never sees the frame delta, only whole ticks, so it behaves the same at any FPS and speed.
## Speed changes how many ticks run per second, never how long a tick is.

const SPEEDS: Array[int] = [1, 2, 4, 8]
## Upper limit of ticks in one frame. A slow device at a high speed slows the game down instead of freezing
## (the "spiral of death"); the ticks over the limit are dropped.
const MAX_TICKS_PER_FRAME := 20

signal changed

## Ticks per real second at 1×.
var base_rate: float
var paused := false
var speed_index := 0
var _accumulator := 0.0


func _init(day_real_seconds: float = 420.0) -> void:
	base_rate = GameCalendar.MINUTES_PER_DAY / maxf(day_real_seconds, 0.001)


func speed() -> int:
	return SPEEDS[speed_index]


func set_speed_index(index: int) -> void:
	speed_index = clampi(index, 0, SPEEDS.size() - 1)
	paused = false
	changed.emit()


func set_paused(value: bool) -> void:
	paused = value
	changed.emit()


func toggle_pause() -> void:
	set_paused(not paused)


## How many ticks to run for a frame that took real_delta seconds.
func advance(real_delta: float) -> int:
	if paused:
		return 0
	_accumulator += maxf(real_delta, 0.0) * base_rate * speed()
	var ticks := floori(_accumulator)
	if ticks > MAX_TICKS_PER_FRAME:
		_accumulator = 0.0
		return MAX_TICKS_PER_FRAME
	_accumulator -= ticks
	return ticks


## 0..1 between the last tick and the next one, for smooth movement in the view.
func alpha() -> float:
	return clampf(_accumulator, 0.0, 1.0)
