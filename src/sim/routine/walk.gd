class_name Walk
extends RefCounted
## One walk of a person: the cells and when each of them is reached. The simulation only plans it and waits
## for the end; the view works out the position in between (docs/ARCHITECTURE.md, section 5).

## Times are whole hundredths of a tick after the departure.
const UNITS := 100

var cells := PackedInt32Array()
var times := PackedInt32Array()
var depart_tick := 0
var arrive_tick := 0


## Where on the way at the time (ticks, may be fractional): cell number along the walk, e.g. 3.5 = halfway
## between the cells 3 and 4.
func progress(time: float) -> float:
	var t := (time - depart_tick) * UNITS
	if t <= 0.0 or times.is_empty():
		return 0.0
	if t >= times[-1]:
		return cells.size() - 1.0
	var i := times.bsearch(ceili(t))  # the first cell not reached yet
	var before := times[i - 1]
	return i - 1 + (t - before) / maxf(times[i] - before, 1.0)


## Position in metres (x, z) at a progress along the way.
func point(at: float, map_size: int) -> Vector2:
	var i := clampi(floori(at), 0, cells.size() - 1)
	var a := centre(cells[i], map_size)
	return a.lerp(centre(cells[mini(i + 1, cells.size() - 1)], map_size), clampf(at - i, 0.0, 1.0))


@warning_ignore("integer_division")
static func centre(cell: int, map_size: int) -> Vector2:
	return Vector2(cell % map_size + 0.5, cell / map_size + 0.5)


## Ends the way at that cell of it.
func cut(at: int) -> void:
	if at < cells.size() - 1:
		cells = cells.slice(0, at + 1)
		times = times.slice(0, at + 1)
		arrive_tick = depart_tick + ceili(times[-1] / float(UNITS))


func to_dict() -> Dictionary:
	return {"c": Array(cells), "t": Array(times), "from": depart_tick, "to": arrive_tick}


static func from_dict(d: Dictionary) -> Walk:
	var w := Walk.new()
	for c: Variant in d["c"]:
		w.cells.append(int(c))
	for t: Variant in d["t"]:
		w.times.append(int(t))
	w.depart_tick = int(d["from"])
	w.arrive_tick = int(d["to"])
	return w
