class_name StoneWork
extends RefCounted
## What the stonecutters do, by the progress of the quarry's cycle, so that it fits QuarryCrane: two cut around the blocks
## with pickaxes, lever them out onto the ledge, step back and wave to the crane, and begin the next ones while it swings.
## The third dresses a stone at the bench and takes it to the wheelbarrow. Places are in the building before turning.

const CUT := 0.28
const LOOSE := 0.4
const LIFTED := 0.6
const DRESSED := 0.88
## The stone on the bench.
const PIECE := Vector3(-2.3, 0.95, 1.33)
const BENCH := Vector3(-2.3, 2.02, 180)
const BARROW := Vector3(-0.78, 2.6, 90)


## How far the blocks have come out of the rock: in short heaves.
static func pried(p: float) -> float:
	var t := clampf((p - CUT) / (LOOSE - CUT), 0.0, 1.0) * 4.0
	return (floorf(t) + smoothstep(0.3, 0.8, fract(t))) / 4.0


static func fract(x: float) -> float:
	return x - floorf(x)


## [x, z and direction in degrees; what: pick, pry, wait, wave, dress, take, carry, put, walk; 0..1 of it]
static func job(spot: int, p: float) -> Array:
	if spot % 3 == 2:
		return _mason(p)
	var own := Vector3(-1.75, -0.95, 180) if spot % 3 == 0 else Vector3(0.95, -0.95, 180)
	if p < CUT or p >= LIFTED:
		return [own, &"pick", 0.0]
	if p < LOOSE:
		return [Vector3(-0.1 if spot % 3 == 0 else 1.2, -1.0, 180), &"pry", fract((p - CUT) / (LOOSE - CUT) * 4.0)]
	return [Vector3(-0.35 if spot % 3 == 0 else 1.0, -0.15, 170), &"wait" if spot % 3 == 0 else &"wave", 0.0]


static func _mason(p: float) -> Array:
	if p < 0.03:
		return [BENCH, &"put", 0.5 - p / 0.03 * 0.5]
	if p < DRESSED - 0.02:
		return [BENCH, &"dress", 0.0]
	if p < DRESSED:
		return [BENCH, &"take", 0.0]
	if p < 0.94:
		var t := (p - DRESSED) / (0.94 - DRESSED)
		return [BENCH.lerp(BARROW, t) if t < 1.0 else BARROW, &"carry", t * 1.7]
	if p < 0.96:
		return [BARROW, &"put", 0.0]
	return [Vector3(lerpf(BARROW.x, BENCH.x, (p - 0.96) / 0.04), lerpf(BARROW.y, BENCH.y, (p - 0.96) / 0.04), 250), &"walk", (p - 0.96) / 0.04 * 1.7]
