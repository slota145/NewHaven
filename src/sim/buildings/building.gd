class_name Building
extends RefCounted
## One building in the region (or its construction site while not done).

var id: int
var def_id: StringName
## Corner cell with the smallest x and z.
var origin: Vector2i
## Quarter turns, 0..3 (1 and 3 swap width and depth).
var rotation: int
## Size on the grid after rotation.
var size: Vector2i
## Floor level in 0.25 m steps (the highest ground under it; the foundation fills down to the lowest).
var base_height: int
var ground_low: int
var done := false
var started_tick: int
var finish_tick: int
## Scheduler event that finishes the construction.
var finish_event: int


func rect() -> Rect2i:
	return Rect2i(origin, size)


## 0..1 construction progress.
func progress(now: int) -> float:
	if done:
		return 1.0
	return clampf(float(now - started_tick) / maxf(finish_tick - started_tick, 1), 0.0, 1.0)


func to_dict() -> Dictionary:
	return {"id": id, "def": def_id, "x": origin.x, "z": origin.y, "rot": rotation, "w": size.x, "d": size.y,
		"base": base_height, "low": ground_low, "done": done, "start": started_tick, "finish": finish_tick,
		"event": finish_event}


static func from_dict(d: Dictionary) -> Building:
	var b := Building.new()
	b.id = int(d["id"])
	b.def_id = StringName(d["def"])
	b.origin = Vector2i(int(d["x"]), int(d["z"]))
	b.rotation = int(d["rot"])
	b.size = Vector2i(int(d["w"]), int(d["d"]))
	b.base_height = int(d["base"])
	b.ground_low = int(d["low"])
	b.done = bool(d["done"])
	b.started_tick = int(d["start"])
	b.finish_tick = int(d["finish"])
	b.finish_event = int(d["event"])
	return b
