class_name SeaSky
extends RefCounted
## What the open sea is like on the day of a battle: a fine morning, a sunset, fog in which nobody sees far, or a storm with
## high waves; and rocks that stop ships and balls alike, so one can hide behind them.

enum Kind { DAY, SUNSET, FOG, STORM }

const NAMES: Array[String] = ["Pogodnie", "Zachód słońca", "Mgła", "Burza"]
## How far a captain sees an enemy (m), and how much farther off the shots of everybody fall.
const SEES: Array[float] = [999.0, 999.0, 62.0, 999.0]
const SHAKES: Array[float] = [1.0, 1.0, 1.15, 1.35]
const ROCKS := 9
## Between the edges of two rocks the biggest ship still fits, and where a ship begins there is none (m).
const LANE := 34.0
const START := 34.0
const RADIUS := Vector2(4.0, 8.5)
## From the middle of the field (m).
const SPREAD := Vector2(38.0, 190.0)


## x, z and radius of each.
static func scatter(number: int, middle: Vector2, starts: Array[Vector2]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i: int in 160:
		if out.size() >= ROCKS:
			break
		var a := RegionGenerator.hash01(number + 41, i, 1) * TAU
		var far := lerpf(SPREAD.x, SPREAD.y, sqrt(RegionGenerator.hash01(number + 41, i, 2)))
		var r := lerpf(RADIUS.x, RADIUS.y, RegionGenerator.hash01(number + 41, i, 3))
		var at := middle + Vector2(sin(a), cos(a)) * far
		if starts.any(func(s: Vector2) -> bool: return s.distance_to(at) < START + r):
			continue
		if out.any(func(o: Vector3) -> bool: return Vector2(o.x, o.y).distance_to(at) < o.z + r + LANE):
			continue
		out.append(Vector3(at.x, at.y, r))
	return out


## How high a rock stands at a distance from its middle (m above the calm sea).
static func height(r: float, away: float) -> float:
	return (1.6 + r * 0.95) * (1.0 - pow(clampf(away / r, 0.0, 1.0), 3.0))
