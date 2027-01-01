class_name CastleWay
extends RefCounted
## How somebody gets up to a place on a castle: the cell where the way begins, and its points from there (CastleWays finds them).

## Metres people climb or walk up there in a tick.
const PACE := 0.36

var foot := -1
var points: Array[Vector3] = []
## Of the piece that leads to each point: 0 = on foot, 1 = a ladder, 2 = within a tower.
var parts: Array[int] = []
var long := 0.0


func add(p: Vector3, part := 0) -> void:
	if not points.is_empty():
		long += points[-1].distance_to(p)
	points.append(p)
	parts.append(part)


func ladder() -> int:
	return parts.find(1)


func ticks() -> int:
	return ceili(long / PACE)


## Where somebody is after so many metres: the place, the direction along the way there, and which part it is (w of the first).
func at(gone: float) -> Array:
	var left := gone
	for i: int in range(1, points.size()):
		var far := points[i - 1].distance_to(points[i])
		if left > far and i < points.size() - 1:
			left -= far
			continue
		return [points[i - 1].lerp(points[i], clampf(left / maxf(far, 0.01), 0.0, 1.0)), points[i] - points[i - 1], parts[i]]
	return [points[-1], Vector3.ZERO, 0]
