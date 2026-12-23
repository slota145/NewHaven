class_name EventScheduler
extends RefCounted
## Events planned for a given tick ("child #42 grows up at tick 183000"), so systems do not check every
## object on every tick. Events are plain data (type + Dictionary), not callables, so they can be saved.
## Order: by tick, and events of the same tick in the order they were scheduled (deterministic).
## A binary min-heap; cancelled events are skipped lazily when they come up.

## Heap of entries [tick, seq, id, type, data].
var _heap: Array[Array] = []
var _cancelled: Dictionary[int, bool] = {}
var _next_seq := 0
var _next_id := 1


## Plans an event; returns its id (for cancel()).
func schedule(at_tick: int, type: StringName, data: Dictionary = {}) -> int:
	var id := _next_id
	_next_id += 1
	_push([at_tick, _next_seq, id, type, data])
	_next_seq += 1
	return id


func cancel(id: int) -> void:
	_cancelled[id] = true


## Planned events that are not cancelled.
func size() -> int:
	var n := 0
	for entry: Array in _heap:
		if not _cancelled.has(entry[2]):
			n += 1
	return n


## The data of all planned events of a type, in no particular order.
func planned(type: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Array in _heap:
		if entry[3] == type and not _cancelled.has(entry[2]):
			out.append(entry[4])
	return out


## Tick of the next event, or -1 when there is none.
func next_tick() -> int:
	_drop_cancelled_top()
	return -1 if _heap.is_empty() else int(_heap[0][0])


## Removes and returns every event due at now or earlier, in order: [{id, tick, type, data}, ...].
func pop_due(now: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	while true:
		_drop_cancelled_top()
		if _heap.is_empty() or int(_heap[0][0]) > now:
			break
		var e := _pop()
		out.append({"id": e[2], "tick": e[0], "type": e[3], "data": e[4]})
	return out


func to_dict() -> Dictionary:
	var events: Array = []
	for entry: Array in _heap:
		if not _cancelled.has(entry[2]):
			events.append(entry.duplicate(true))
	return {"next_seq": _next_seq, "next_id": _next_id, "events": events}


func from_dict(d: Dictionary) -> void:
	_heap.clear()
	_cancelled.clear()
	_next_seq = int(d.get("next_seq", 0))
	_next_id = int(d.get("next_id", 1))
	for entry: Array in d.get("events", []):
		_push([int(entry[0]), int(entry[1]), int(entry[2]), StringName(entry[3]), entry[4]])


func _drop_cancelled_top() -> void:
	while not _heap.is_empty() and _cancelled.has(_heap[0][2]):
		_cancelled.erase(_heap[0][2])
		_pop()


static func _less(a: Array, b: Array) -> bool:
	return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1])


func _push(entry: Array) -> void:
	_heap.append(entry)
	var i := _heap.size() - 1
	while i > 0:
		@warning_ignore("integer_division")
		var parent := (i - 1) / 2
		if not _less(_heap[i], _heap[parent]):
			break
		var tmp := _heap[i]
		_heap[i] = _heap[parent]
		_heap[parent] = tmp
		i = parent


func _pop() -> Array:
	var top := _heap[0]
	var last: Array = _heap.pop_back()
	if not _heap.is_empty():
		_heap[0] = last
		var i := 0
		var n := _heap.size()
		while true:
			var smallest := i
			for child: int in [2 * i + 1, 2 * i + 2]:
				if child < n and _less(_heap[child], _heap[smallest]):
					smallest = child
			if smallest == i:
				break
			var tmp := _heap[i]
			_heap[i] = _heap[smallest]
			_heap[smallest] = tmp
			i = smallest
	return top
