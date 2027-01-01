class_name ShipFire
extends RefCounted
## A small fire on the deck of a ship in a battle: a ball has knocked over a lantern or the stove. It grows for a moment, costs
## a little strength, and then the crew has put it out with its buckets, always.

const GROWS := 3.0
## When the first bucket arrives, and when nothing is left but steam (s).
const WET := 4.5
const OUT := 11.0
## Seconds between two planks that are singed.
const BITES := 3.2

## On the deck: across and along (m, in the ship's space), when it began (steps).
var at := Vector2.ZERO
var since := 0
var number := 0


func _init(where := Vector2.ZERO, step := 0, n := 0) -> void:
	at = where
	since = step
	number = n


## Seconds it has burned.
func age(steps: float) -> float:
	return (steps - since) * SeaBattle.STEP_SECONDS


## How high it burns (0..1).
func size(steps: float) -> float:
	var t := age(steps)
	return smoothstep(0.0, GROWS, t) * (1.0 - smoothstep(WET, OUT, t))


func bites(steps: int) -> bool:
	var every := roundi(BITES / SeaBattle.STEP_SECONDS)
	return steps > since and (steps - since) % every == 0
