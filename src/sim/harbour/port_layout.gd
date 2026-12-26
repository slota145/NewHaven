class_name PortLayout
extends RefCounted
## What stands around on piers and quays: lanterns along the edges, goods and gear on the decks, rowing boats
## beside low decks, and the places from which one can look at the sea. It follows from the shape of the harbour
## alone, so it is not saved. People walk around the things (blocked), and where a ship moors it stays free.

## Large things take 3 × 2 m on quays, small ones one cell at an edge.
## SAIL is not among those chosen by turns: one of the others gives way to it, so that harbours look as they always have.
enum Prop { CARGO, NETS, HANDCART, BOAT, BARRELS, MONUMENT, SAIL }
enum Small { COIL, BARREL, POTS, CRATE, BUCKETS }

const LANTERN_GAP := 8
## At most one large thing in each square of this size (m).
const BLOCK := 7
const BOAT_GAP := 8
const BOAT_LENGTH := 4
const MONUMENT_AREA := 150
## Water at least this deep below a place to look at the sea from (m).
const VIEW_DEPTH := 0.75

## [x, z, dx, dz]: the cell and the direction of its edge.
var lanterns: Array[Vector4i] = []
## [x, z, what, turn]: the least corner of its cells and turned by a quarter so many times.
var props: Array[Vector4i] = []
## [x, z, what, 0..3 = index in PathGrid.NEIGHBOURS of the edge it stands at].
var small: Array[Vector4i] = []
## [x, z, dx, dz]: the first cell of the deck beside the boat and the direction to it.
var boats: Array[Vector4i] = []
## Cells at an edge over open water -> the direction of the water.
var views: Dictionary[int, Vector2i] = {}
var blocked: Dictionary[int, bool] = {}

var _sim: Simulation
var _keep: Dictionary[int, bool]


## Keep: cells a ship needs, on the deck and on the water.
func _init(sim: Simulation, keep: Dictionary[int, bool]) -> void:
	_sim = sim
	_keep = keep
	var cells: Array[int] = []
	for cell: int in sim.roads.decks:
		if RoadSystem.is_harbour(sim.roads.kinds[cell]):
			cells.append(cell)
	if cells.is_empty():
		return
	cells.sort()
	_place_lanterns(cells)
	_place_large(cells)
	_place_small(cells)
	_place_boats(cells)
	_make_room_for_work()
	for cell: int in cells:
		if blocked.has(cell) or keep.has(cell) or views.has(cell) or not _level(cell):
			continue
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var p := _pos(cell) + d
			if _open(p, Vector2i.ZERO) and sim.region.water_level_m() - sim.region.height_m(p.x, p.y) >= VIEW_DEPTH:
				views[cell] = d
				break


func _place_lanterns(cells: Array[int]) -> void:
	for cell: int in cells:
		var at := _pos(cell)
		if _keep.has(cell) or not _level(cell):
			continue
		for d: Vector2i in PathGrid.NEIGHBOURS:
			if _along(at, d) % LANTERN_GAP != 0 or not _open(at, d):
				continue
			var free := true
			for l: Vector4i in lanterns:
				free = free and maxi(absi(l.x - at.x), absi(l.y - at.y)) >= 5
			if free:
				lanterns.append(Vector4i(at.x, at.y, d.x, d.y))
				blocked[cell] = true
			break


func _place_large(cells: Array[int]) -> void:
	var blocks: Dictionary[Vector2i, bool] = {}
	var quay := 0
	for cell: int in cells:
		if RoadSystem.is_quay(_sim.roads.kinds[cell]):
			quay += 1
			blocks[_pos(cell) / BLOCK] = true
	var monument := quay >= MONUMENT_AREA
	for block: Vector2i in blocks:
		if _hash(block, 1) % 100 >= 80:
			continue
		for attempt: int in 8:
			var h := _hash(block, 10 + attempt)
			var turn := h % 4
			var size := Vector2i(3, 2) if turn % 2 == 0 else Vector2i(2, 3)
			var at := block * BLOCK + Vector2i((h >> 4) % BLOCK, (h >> 9) % BLOCK)
			if not _room(Rect2i(at, size)):
				continue
			var what := (block.x + block.y * 2) % Prop.MONUMENT  # never two alike side by side
			if monument:
				what = Prop.MONUMENT
				monument = false
			props.append(Vector4i(at.x, at.y, what, turn))
			for z: int in size.y:
				for x: int in size.x:
					blocked[_sim.region.index(at.x + x, at.y + z)] = true
			break


## Every harbour with a wide quay has a frame with a sail to mend, and with three things on it one with nets.
func _make_room_for_work() -> void:
	var others: Array[int] = []
	var nets := false
	for i: int in props.size():
		nets = nets or props[i].z == Prop.NETS
		if props[i].z not in [Prop.NETS, Prop.MONUMENT]:
			others.append(i)
	if not others.is_empty():
		props[others[0]].z = Prop.SAIL
	if not nets and others.size() >= 2:
		props[others[1]].z = Prop.NETS


## Level quay with a free cell all around.
func _room(rect: Rect2i) -> bool:
	var around := rect.grow(1)
	for z: int in range(around.position.y, around.end.y):
		for x: int in range(around.position.x, around.end.x):
			if not _sim.region.in_bounds(x, z):
				return false
			var cell := _sim.region.index(x, z)
			if not RoadSystem.is_quay(_sim.roads.kinds.get(cell, RoadSystem.Kind.NONE)) or not _level(cell) or blocked.has(cell):
				return false
			if rect.has_point(Vector2i(x, z)) and _keep.has(cell):
				return false
	return true


func _place_small(cells: Array[int]) -> void:
	for cell: int in cells:
		var at := _pos(cell)
		if blocked.has(cell) or _keep.has(cell) or not _level(cell):
			continue
		for i: int in 4:
			var d := PathGrid.NEIGHBOURS[i]
			if _along(at, d) % 4 != 1 or not _open(at, d) or _hash(at, 3) % 100 >= 40:
				continue
			# there is still a way past it
			var free := true
			var side := Vector2i(absi(d.y), absi(d.x))
			for k: int in range(-1, 2):
				free = free and _walkable(at - d + side * k)
			if free:
				small.append(Vector4i(at.x, at.y, _hash(at, 4) % Small.size(), i))
				blocked[cell] = true
			break


func _place_boats(cells: Array[int]) -> void:
	var taken: Dictionary[Vector2i, bool] = {}
	for cell: int in cells:
		var at := _pos(cell)
		if not RoadSystem.is_low(_sim.roads.kinds[cell]):
			continue
		for d: Vector2i in PathGrid.NEIGHBOURS:
			if _along(at, d) % BOAT_GAP != 2 or _hash(at + d, 5) % 100 >= 70:
				continue
			var side := Vector2i(absi(d.y), absi(d.x))
			var free := true
			for k: int in range(0, BOAT_LENGTH):
				var deck := at + side * k
				free = free and _open(deck, d) and _level(_sim.region.index(deck.x, deck.y))
				for out: int in [1, 2]:
					free = free and _afloat(deck + d * out) and not taken.has(deck + d * out)
			if not free:
				continue
			boats.append(Vector4i(at.x, at.y, d.x, d.y))
			for k: int in range(0, BOAT_LENGTH):
				taken[at + side * k + d] = true
				taken[at + side * k + d * 2] = true


# --- cells -------------------------------------------------------------------------------------------------

## Water with nothing over it lies on that side.
func _open(at: Vector2i, d: Vector2i) -> bool:
	var p := at + d
	return _sim.region.in_bounds(p.x, p.y) and _sim.region.is_water(p.x, p.y) and not _sim.roads.has(_sim.region.index(p.x, p.y)) \
		and _sim.buildings.occupancy[_sim.region.index(p.x, p.y)] == 0


func _afloat(at: Vector2i) -> bool:
	var map := _sim.region
	return _open(at, Vector2i.ZERO) and map.water_level_m() - map.height_m(at.x, at.y) >= 0.75 and not _keep.has(map.index(at.x, at.y))


## Part of a level deck, not a ramp or stairs.
func _level(cell: int) -> bool:
	var kind: int = _sim.roads.kinds.get(cell, RoadSystem.Kind.NONE)
	return RoadSystem.is_harbour(kind) and _sim.roads.decks[cell] == _sim.roads.level_of(kind) and _sim.buildings.occupancy[cell] == 0


func _walkable(at: Vector2i) -> bool:
	if not _sim.region.in_bounds(at.x, at.y):
		return false
	var cell := _sim.region.index(at.x, at.y)
	return _level(cell) and not blocked.has(cell)


static func _along(at: Vector2i, d: Vector2i) -> int:
	return at.y if d.x != 0 else at.x


static func _hash(at: Vector2i, salt: int) -> int:
	return hash(Vector3i(at.x, at.y, salt)) & 0x7fffffff


@warning_ignore("integer_division")
func _pos(cell: int) -> Vector2i:
	return Vector2i(cell % _sim.region.size, cell / _sim.region.size)
