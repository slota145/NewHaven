class_name ForestTool
extends FieldTool
## Drawing around woods: what shall be felled, or where a new wood shall be planted (def_id FELL or PLANT), or which trees shall stay for good (PARK). A stroke works
## as for a field; a tap on a single tree (or a free place) takes just that one. The same over what is marked calls it off.

const FELL := &"fell"
const PLANT := &"plant"
const PARK := &"park"
const COLORS: Array[Color] = [Color(1.0, 0.5, 0.2), Color(0.35, 0.95, 0.45), Color(1.0, 0.55, 0.8)]
## How far beside the trunk a finger may be (cells).
const NEAR_TREE := 2.6

var sort: Forestry.Sort = Forestry.Sort.MIXED
var order: Forestry.Plan
## Only one place was pointed at.
var _one := false
var _old := -1


func _init() -> void:
	reach = 64


func fells() -> bool:
	return def_id == FELL


func parks() -> bool:
	return def_id == PARK


## Mixed, leafy, conifers, mixed...
func next_sort() -> void:
	sort = (sort + 1) % Forestry.Sort.size() as Forestry.Sort
	_refresh()


func confirm() -> void:
	if active() and ready_to_go():
		runner.simulation.submit(OrderTreesCommand.new(_kind(), PackedInt32Array(_wanted.keys()), sort, _one))
		UiSound.play(&"place", 250)
		_clear()


func ready_to_go() -> bool:
	return order != null and not (order.trees.is_empty() and order.dropped.is_empty())


## Why nothing can be planted where the player drew.
func why_not() -> String:
	if fells():
		return "tu nie ma ani jednego drzewa"
	if parks():
		return "tu nie ma drzew, najpierw je posadź"
	var counts: Dictionary[String, int] = {}
	for cell: int in _wanted:
		var why := runner.simulation.forestry.fits(cell)
		if why != "":
			counts[why] = counts.get(why, 0) + 1
	var best := "las jest tu już tak gęsty, że zające chodzą gęsiego"
	for why: String in counts:
		if counts[why] * 2 > _wanted.size():
			best = why
	return best


func _kind() -> Forestry.Kind:
	return Forestry.Kind.FELL if fells() else Forestry.Kind.PARK if parks() else Forestry.Kind.PLANT


## A single tree or place.
func _tap(cell: Vector2i) -> void:
	var map := runner.simulation.region
	var at := map.index(cell.x, cell.y)
	if fells() or parks():
		var near := NEAR_TREE
		for z: int in range(cell.y - 2, cell.y + 3):
			for x: int in range(cell.x - 2, cell.x + 3):
				if map.in_bounds(x, z) and _tree_at(map.index(x, z)):
					var d := Vector2(x - cell.x, z - cell.y).length()
					if d < near:
						near = d
						at = map.index(x, z)
	_wanted.clear()
	_wanted[at] = true
	_one = true
	_refresh()


func _tree_at(cell: int) -> bool:
	var woods := runner.simulation.forestry
	return runner.simulation.region.has_tree(cell) or woods.saplings.has(cell) or woods.plant.has(cell)


func _begin(cell: Vector2i) -> void:
	super(cell)
	_one = false


func _in_plan(cell: Vector2i) -> bool:
	if cell == NONE or order == null:
		return false
	if not _one:
		return _wanted.has(runner.simulation.region.index(cell.x, cell.y))
	var map := runner.simulation.region
	@warning_ignore("integer_division")
	var there := Vector2i(_wanted.keys()[0] % map.size, _wanted.keys()[0] / map.size)
	return Vector2(there - cell).length() < (NEAR_TREE if fells() or parks() else 1.5)


func _clear() -> void:
	_one = false
	super()


func _process(delta: float) -> void:
	_check_in -= delta
	if active() and _touch < 0 and _check_in <= 0.0:
		_check_in = 0.5
		if _old != runner.simulation.forestry.version:
			_refresh()


func _refresh() -> void:
	plan = null
	order = null
	_mesh.mesh = null
	if active():
		_old = runner.simulation.forestry.version
		if not _wanted.is_empty():
			order = runner.simulation.forestry.plan(_kind(), PackedInt32Array(_wanted.keys()), sort, _one)
		_mesh.mesh = _picture()
	changed.emit()


## The drawn ground, each tree or place in it, and what was ordered before.
func _picture() -> ArrayMesh:
	var map := runner.simulation.region
	var woods := runner.simulation.forestry
	var m := MeshBuilder.new()
	var color := COLORS[_kind()]
	for cell: int in _wanted:
		_square(m, map, cell, Color(color, 0.2))
	if order:
		for cell: int in order.trees:
			_square(m, map, cell, Color(color, 0.75))
		for cell: int in order.dropped:
			_square(m, map, cell, Color(1.0, 1.0, 1.0, 0.6))
	var before: Array[Dictionary] = [woods.fell, woods.plant, runner.simulation.park.cells]
	for kind: int in before.size():
		for cell: int in before[kind]:
			if not _wanted.has(cell):
				_square(m, map, cell, Color(COLORS[kind], 0.5))
	return null if m.is_empty() else m.build()
