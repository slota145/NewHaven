class_name WoadNode
extends GardenNode
## A field of woad: bluish rosettes in rows inside a woven fence, and one corner left to flower tall and yellow for the seeds.
## The leaves are picked on the knees, basket after basket.

const WANT := &"woad"
const BLOOMING := 5


func setup(sim: Simulation, b: Building) -> void:
	kind = WANT
	super.setup(sim, b)


func scarecrow_cell() -> int:
	return -1


func _furnish() -> void:
	super._furnish()
	for cell: int in _things.keys():
		if _things[cell] == &"sunflowers" or _things[cell] == &"compost":
			_things.erase(cell)
	if order.size() < 24:
		return
	# the corner farthest from the gate
	var gate := Vector2(_b.door())
	var free: Array[int] = []
	for cell: int in order:
		if not yard.has(cell) and not _things.has(cell):
			free.append(cell)
	var far := free[0]
	for cell: int in free:
		if Vector2(_pos(cell)).distance_squared_to(gate) > Vector2(_pos(far)).distance_squared_to(gate):
			far = cell
	var corner := Vector2(_pos(far))
	free.sort_custom(func(a: int, c: int) -> bool:
		var da := corner.distance_squared_to(_pos(a))
		var dc := corner.distance_squared_to(_pos(c))
		return da < dc or da == dc and a < c)
	for i: int in mini(BLOOMING + int(order.size() > 90) * 2, free.size()):
		_things[free[i]] = &"bloom"
		_paths.erase(free[i])


func _details(m: MeshBuilder) -> void:
	super._details(m)
	for cell: int in _things:
		if _things[cell] == &"bloom":
			var p := _pos(cell)
			WoadModels.bloom(m, Vector3(p.x + 0.5, _sim.region.height_m(p.x, p.y) + SOIL_Y, p.y + 0.5), cell % 7)


func _wanted_kind() -> StringName:
	return WANT


func _patch_of(_what: StringName) -> ArrayMesh:
	return WoadModels.patch()


func _far_of(_what: StringName) -> ArrayMesh:
	return WoadModels.far_patch()


func _crate_of(waiting: bool) -> ArrayMesh:
	return WoadModels.crate(waiting)


func _pull(j: Job, rank: int, part: float) -> void:
	_beside(j, rank, part, -0.62)
	j.crop = WANT
	j.does = &"walk" if j.step < 0.0 else &"pick_low"
