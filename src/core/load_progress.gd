class_name LoadProgress
extends RefCounted
## How far the game being loaded is, for the loading screen. Whoever does a part of the work says so; the parts are told
## where on the bar they lie, so they need not know of each other.

## 0..1 of everything, and where the part that runs now ends.
static var done := 0.0
static var next := 0.0
static var _from := 0.0
static var _width := 0.0


## The part that runs now goes from..to on the bar.
static func stage(from: float, to: float) -> void:
	_from = from
	_width = to - from
	done = from
	next = to


## share, up_to: of the running part (0..1), done already and done after the next piece of work.
static func part(share: float, up_to: float) -> void:
	if _width > 0.0:
		done = maxf(done, _from + _width * share)  # a part that starts over does not run backwards
		next = _from + _width * up_to


static func finish() -> void:
	stage(1.0, 1.0)
