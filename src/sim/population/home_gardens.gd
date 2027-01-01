class_name HomeGardens
extends RefCounted
## Small fenced gardens families lay out by their houses once they feel at home (HomeLife.GARDEN). Three cells along the
## house and two away from it, on free ground only; a gate in the middle of the outer side. People walk around them, and
## somebody of the family looks after the plants now and then. They give nothing but joy, and way to whatever is built.

const ALONG := 3
const DEEP := 2
## Height steps between its lowest and highest cell, and between it and the house.
const SLOPE := 1
const LEVEL := 3
const EACH := 60

## House -> x, z of the first cell by the wall and the direction away from the house.
var plots: Dictionary[int, Vector4i] = {}
## Cell -> house.
var cells: Dictionary[int, int] = {}

var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## Once an hour: gardens of houses left empty go, new ones come, a few houses at a time.
func step() -> void:
	if _sim.tick % EACH:
		return
	var homes: Dictionary[int, Household] = {}
	for id: int in _sim.population.dwellings:
		var w := _sim.population.dwellings[id]
		if w.household_id and not homes.has(w.building_id):
			homes[w.building_id] = _sim.population.households.get(w.household_id)
	for house: int in plots.keys():
		if not homes.has(house):
			remove(house)
	if _sim.calendar.season(_sim.tick) == 3:
		return  # the ground is frozen
	@warning_ignore("integer_division")
	var hour := _sim.tick / EACH
	for house: int in homes:
		if plots.has(house) or (house + hour) % 3 or homes[house] == null or HomeLife.days(_sim, homes[house]) < HomeLife.GARDEN:
			continue
		var b: Building = _sim.buildings.buildings.get(house)
		if b and b.done and not b.adding:
			var p := find(b)
			if p.z or p.w:
				_lay_out(house, p)


func _lay_out(house: int, p: Vector4i) -> void:
	plots[house] = p
	var own := cells_of(p)
	for cell: int in own:
		cells[cell] = house
	_sim.paths.clear_wear(own)
	_sim.paths.update_cells(own)


func remove(house: int) -> void:
	if not plots.has(house):
		return
	var own := cells_of(plots[house])
	for cell: int in own:
		cells.erase(cell)
	plots.erase(house)
	_sim.paths.update_cells(own)


## Something was built: gardens there are gone, and those that would now be in the way.
func on_ground_taken() -> void:
	for house: int in plots.keys():
		var gone := not _way_around(plots[house], house)
		for cell: int in cells_of(plots[house]):
			gone = gone or _sim.buildings.occupancy[cell] != 0 or _sim.roads.has(cell) or _sim.moats.has(cell)
		if gone:
			remove(house)


## Whether one can walk around it, so that a garden never closes a passage or shuts anybody in.
func _way_around(p: Vector4i, house: int) -> bool:
	for j: int in DEEP + 1:
		for i: int in range(-1, ALONG + 1):
			if j < DEEP and i >= 0 and i < ALONG:
				continue
			var q := Vector2i(p.x, p.y) + along(p) * i + Vector2i(p.z, p.w) * j
			if not _sim.region.in_bounds(q.x, q.y):
				return false
			if not _sim.paths.can_stand(q.x, q.y) and (j == DEEP or _sim.buildings.occupancy[_sim.region.index(q.x, q.y)] != house):
				return false
	return true


# --- places -------------------------------------------------------------------------------------------------

static func along(p: Vector4i) -> Vector2i:
	return Vector2i(p.w, -p.z)


func cells_of(p: Vector4i) -> PackedInt32Array:
	var out := PackedInt32Array()
	for j: int in DEEP:
		for i: int in ALONG:
			out.append(_at(p, i, j))
	return out


## Where somebody stands who looks after it, and the cell before the gate.
func inside(p: Vector4i) -> int:
	return _at(p, 1, DEEP - 1)


func gate(p: Vector4i) -> int:
	return _at(p, 1, DEEP)


func _at(p: Vector4i, i: int, j: int) -> int:
	var at := Vector2i(p.x, p.y) + along(p) * i + Vector2i(p.z, p.w) * j
	return _sim.region.index(at.x, at.y)


## Height of its soil in steps.
func level(p: Vector4i) -> int:
	var high := 0
	for cell: int in cells_of(p):
		high = maxi(high, _sim.region.heights[cell])
	return high


## The best free ground by the house: before it, beside it, or behind it; all zero = none.
func find(b: Building) -> Vector4i:
	var size := _sim.region.size
	var own: Dictionary[int, bool] = {}
	for cell: int in _sim.buildings.cells_of(b):
		own[cell] = true
	var front := Vector2i(Vector2(0, 1).rotated(-b.rotation * PI * 0.5).round())
	var door := b.door()
	var doors := _doors(b)
	# not all houses prefer the same side
	var first := absi(hash(Vector2i(b.id, 15))) % 3
	var sides: Array[Vector2i] = [front, Vector2i(front.y, -front.x), Vector2i(-front.y, front.x), -front]
	if first == 1:
		sides = [sides[1], sides[0], sides[2], sides[3]]
	elif first == 2:
		sides = [sides[2], sides[0], sides[1], sides[3]]
	for out: Vector2i in sides:
		var best := Vector4i.ZERO
		var best_d := INF
		for cell: int in own:
			@warning_ignore("integer_division")
			var near := Vector2i(cell % size, cell / size) + out
			var p := Vector4i(near.x, near.y, out.x, out.y)
			var middle := near + along(p)
			var d := Vector2(middle).distance_to(Vector2(door))
			if d < best_d and _fits(b, p, own, doors):
				best = p
				best_d = d
		if best_d < INF:
			return best
	return Vector4i.ZERO


## Cells around all doors near the house, which stay free.
func _doors(b: Building) -> Dictionary[Vector2i, bool]:
	var out: Dictionary[Vector2i, bool] = {}
	var around := b.rect().grow(6)
	for other: Building in _sim.buildings.buildings.values():
		var door := other.door()
		if around.has_point(door):
			for dz: int in range(-1, 2):
				for dx: int in range(-1, 2):
					out[door + Vector2i(dx, dz)] = true
	return out


func _fits(b: Building, p: Vector4i, own: Dictionary[int, bool], doors: Dictionary[Vector2i, bool]) -> bool:
	var map := _sim.region
	var low := 1 << 20
	var high := -1
	var a := along(p)
	var out := Vector2i(p.z, p.w)
	for i: int in ALONG:
		var wall := Vector2i(p.x, p.y) + a * i - out
		if not map.in_bounds(wall.x, wall.y) or not own.has(map.index(wall.x, wall.y)):
			return false
	for j: int in DEEP + 1:
		for i: int in ALONG:
			if j == DEEP and i != 1:
				continue  # only the cell before the gate
			var q := Vector2i(p.x, p.y) + a * i + out * j
			if not map.in_bounds(q.x, q.y):
				return false
			var cell := map.index(q.x, q.y)
			low = mini(low, map.heights[cell])
			high = maxi(high, map.heights[cell])
			if high - low > SLOPE or absi(map.heights[cell] - b.base_height) > LEVEL or not _sim.paths.can_stand(q.x, q.y):
				return false
			if j < DEEP and (doors.has(q) or map.has_tree(cell) or _sim.roads.has(cell) or _sim.moats.has(cell) or _sim.paths.levels.has(cell) or _sim.forage.plants.has(cell) or _in_camp(q)):
				return false
	return _way_around(p, b.id)


func _in_camp(q: Vector2i) -> bool:
	var size := _sim.region.size
	var fire := _sim.routine.campfire
	@warning_ignore("integer_division")
	if fire >= 0 and Vector2(q - Vector2i(fire % size, fire / size)).length() < 5.0:
		return true
	for tent: int in _sim.routine.tents.values():
		@warning_ignore("integer_division")
		if maxi(absi(tent % size - q.x), absi(tent / size - q.y)) < 3:
			return true
	return false


# --- people -------------------------------------------------------------------------------------------------

## The way in through the gate, when the cell is where one stands in a garden; otherwise empty.
func way_in(cell: int) -> PackedInt32Array:
	var p: Vector4i = plots.get(cells.get(cell, 0), Vector4i.ZERO)
	return PackedInt32Array([gate(p), cell]) if (p.z or p.w) and inside(p) == cell else PackedInt32Array()


## Where somebody of the family can look after the plants now (-1 = nowhere, or another one does it already).
func to_tend(h: Household) -> int:
	var home := _sim.population.home_of(_sim.population.citizens[h.members()[0]]) if h and not h.members().is_empty() else null
	if home == null or not plots.has(home.id) or _sim.calendar.season(_sim.tick) == 3:
		return -1
	var cell := inside(plots[home.id])
	for w: Dwelling in _sim.population.dwellings_of(home.id):
		var family: Household = _sim.population.households.get(w.household_id)
		if family:
			for id: int in family.members():
				if (_sim.population.citizens[id] as Citizen).act == Citizen.Act.TEND:
					return -1
	return cell


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Array:
	var out: Array = []
	for house: int in plots:
		var p := plots[house]
		out.append([house, p.x, p.y, p.z, p.w])
	return out


## Called before the ways are read again.
func from_dict(list: Array) -> void:
	plots.clear()
	cells.clear()
	for entry: Array in list:
		var house := int(entry[0])
		plots[house] = Vector4i(int(entry[1]), int(entry[2]), int(entry[3]), int(entry[4]))
		for cell: int in cells_of(plots[house]):
			cells[cell] = house
