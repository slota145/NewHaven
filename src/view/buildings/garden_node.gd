class_name GardenNode
extends FieldNode
## A vegetable garden: beds with paths between them inside a woven fence, a barrel, a compost heap, a shelter for tools
## and sunflowers. The plants are those the player chose (Crops), or a row of each. The gardeners plant on their knees,
## water, pull up (now and then with too much zeal) and carry crates to the gate.

const GARDEN_SHADER := preload("res://assets/shaders/garden.gdshader")
const PATH := Color("#b3925f")
const GRASS := Color("#7f9a45")
const BED := GardenModels.BED
## Part of the time for one place that goes for the step to it.
const STEP := 0.14
## One plant in so many holds on tight.
const STUBBORN := 7
const TALL := 0.72

static var _garden_material: ShaderMaterial

## What is planted in the meshes now.
var kind: StringName = &""
## Cells that are no beds: path, barrel, compost, shelter and sunflowers.
var _paths: Dictionary[int, bool] = {}
var _things: Dictionary[int, StringName] = {}
## Where somebody with a watering can stands: [the cell of the path, the plants beside it].
var _sides: Array[Vector2i] = []


static func garden_material() -> ShaderMaterial:
	if _garden_material == null:
		_garden_material = ShaderMaterial.new()
		_garden_material.shader = GARDEN_SHADER
	return _garden_material


func _look() -> ShaderMaterial:
	return garden_material()


func setup(sim: Simulation, b: Building) -> void:
	super.setup(sim, b)
	for cell: int in order:
		var q := _row_of(cell)
		if (q.x % 4 == 3 or q.y % 7 == 6) and not yard.has(cell) and cell != scarecrow_cell():
			_paths[cell] = true
	_furnish()
	var beds := PackedInt32Array()
	for cell: int in crop:
		if not _paths.has(cell) and not _things.has(cell):
			beds.append(cell)
	if beds.size() * 2 < order.size():
		# an odd little plot: every cell is needed
		_paths.clear()
		beds.clear()
		for cell: int in crop:
			if not _things.has(cell):
				beds.append(cell)
	crop = _sorted(beds)
	for cell: int in crop:
		var p := _pos(cell)
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var q := p + d
			if sim.region.in_bounds(q.x, q.y) and _paths.has(sim.region.index(q.x, q.y)):
				_sides.append(Vector2i(sim.region.index(q.x, q.y), cell))
				break


## The order in which one goes from plant to plant.
func _sorted(beds: PackedInt32Array) -> PackedInt32Array:
	return beds


## The barrel by the gate, the compost far from it, the shelter somewhere at the side, sunflowers where there is room.
func _furnish() -> void:
	var gate := Vector2(_b.door())
	var edges: Array[int] = []
	for e: Array in _edges():
		var p: Vector2i = e[0]
		var cell := _sim.region.index(p.x, p.y)
		if not edges.has(cell) and not yard.has(cell) and cell != scarecrow_cell() and Vector2(p).distance_to(gate) > 2.0:
			edges.append(cell)
	edges.sort_custom(func(a: int, c: int) -> bool:
		var da := gate.distance_squared_to(_pos(a))
		var dc := gate.distance_squared_to(_pos(c))
		return da < dc or da == dc and a < c)
	if edges.size() < 8:
		return
	_things[edges[0]] = &"barrel"
	if order.size() < 36:
		return
	_things[edges[-1]] = &"compost"
	_things[edges[edges.size() >> 1]] = &"shelter"
	for part: float in [0.3, 0.75]:
		var cell := edges[floori(edges.size() * part)]
		if not _things.has(cell):
			_things[cell] = &"sunflowers"


## Row and place in the row, from the corner of the plot.
func _row_of(cell: int) -> Vector2i:
	var q := _pos(cell) - _b.origin
	return Vector2i(q.x, q.y) if _along_z else Vector2i(q.y, q.x)


func _soil_color(cell: int) -> Color:
	if _things.has(cell):
		return GRASS
	return PATH if _paths.has(cell) or yard.has(cell) else BED


func _furrowed(cell: int) -> bool:
	return not (_things.has(cell) or _paths.has(cell) or yard.has(cell))


func _fence(m: MeshBuilder) -> void:
	var map := _sim.region
	var gate := _b.door()
	for e: Array in _edges():
		var p: Vector2i = e[0]
		var d: Vector2i = e[1]
		var q := p + d
		var a := Vector3(p.x + maxi(d.x, 0), map.height_m(p.x, p.y), p.y + maxi(d.y, 0))
		var along := Vector3(absi(d.y), 0, absi(d.x))
		if q == gate:
			for end: int in 2:
				GardenModels.post(m, a + along * end, TALL + 0.3)
			continue
		var other := _sim.buildings.at(q)
		if other and other < _b.id and _sim.buildings.fields[map.index(q.x, q.y)]:
			continue
		GardenModels.fence(m, a, along, (p.x + p.y) % 2 == 0, TALL)


func _details(m: MeshBuilder) -> void:
	super._details(m)
	var guard := scarecrow_cell()
	if guard >= 0:
		var p := _pos(guard)
		GardenModels.crow(m, Vector3(p.x + 1.05, _sim.region.height_m(p.x, p.y) + 1.42, p.y + 0.5))
	for cell: int in _things:
		var p := _pos(cell)
		var at := Vector3(p.x + 0.5, _sim.region.height_m(p.x, p.y) + SOIL_Y, p.y + 0.5)
		var out := Vector2i.ZERO
		for d: Vector2i in PathGrid.NEIGHBOURS:
			if not _mine(p.x + d.x, p.y + d.y):
				out = d
		match _things[cell]:
			&"barrel":
				GardenModels.barrel(m, at + Vector3(out.x, 0, out.y) * 0.14)
			&"sunflowers":
				GardenModels.sunflowers(m, at + Vector3(out.x, 0, out.y) * 0.2, -Vector3(out.x, 0, out.y), 3)
			&"compost", &"shelter":
				var one := MeshBuilder.new()
				if _things[cell] == &"compost":
					GardenModels.compost(one, Vector3.ZERO)
				else:
					GardenModels.shelter(one, Vector3.ZERO)
				# its back to the fence
				m.append(one, Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.y)), at))


## New plants as soon as the gardeners begin with them; until then the old bed stays as it was.
func grow(value: float, waiting := 0) -> void:
	var want := _wanted_kind()
	if want != kind and not _crops.is_empty():
		kind = want
		for g: GeometryInstance3D in _crops:
			g.queue_free()
		_crops.clear()
		_plant()
		_stubble = false
	super.grow(value, waiting)


## What grows there now, or will next.
func _wanted_kind() -> StringName:
	if _b.planted != &"":
		return _b.planted
	return kind if kind != &"" else _b.previous if _b.previous != &"" else _b.crop if _b.crop != &"" else Crops.MIXED


## Which plants there are, and their meshes near by and from far away (the spice garden has its own).
func _kinds() -> Array[StringName]:
	if kind == Crops.MIXED:
		return Crops.KINDS
	return [kind] as Array[StringName]


func _patch_of(what: StringName) -> ArrayMesh:
	return GardenModels.patch(what)


func _far_of(what: StringName) -> ArrayMesh:
	return GardenModels.far_patch(what)


func _crate_of(waiting: bool) -> ArrayMesh:
	return GardenModels.crate(kind, waiting)


func kind_at(i: int) -> StringName:
	if kind != Crops.MIXED:
		return kind
	var q := _row_of(crop[i])
	@warning_ignore("integer_division")
	return Crops.KINDS[(q.x - q.x / 4 + q.y / 7 * 2) % Crops.KINDS.size()]


func _plant() -> void:
	if kind == &"":
		kind = _wanted_kind()
	_strips.clear()
	_places.clear()
	var turn := PI * 0.5 if _along_z else 0.0
	for what: StringName in _kinds():
		var places := PackedInt32Array()
		for i: int in crop.size():
			if kind_at(i) == what:
				places.append(i)
		if places.is_empty():
			continue
		var plants := _multimesh(_patch_of(what), places.size())
		var blocks := _multimesh(_far_of(what), places.size())
		for i: int in places.size():
			var p := _pos(crop[places[i]])
			var r := RegionGenerator.hash01(_b.id, p.x, p.y)
			var at := Vector3(p.x + 0.5, _sim.region.height_m(p.x, p.y) + SOIL_Y + 0.08, p.y + 0.5)
			var place := Transform3D(Basis(Vector3.UP, turn + (PI if r > 0.5 else 0.0)), at)
			for mm: MultiMesh in [plants, blocks]:
				mm.set_instance_transform(i, place)
				mm.set_instance_custom_data(i, Color(0, RegionGenerator.hash01(_b.id + 9, p.x, p.y), 0, 0))
		for mm: MultiMesh in [plants, blocks]:
			_strips.append(mm)
			_places.append(places)
		var near := _show(plants, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		near.visibility_range_end = FAR
		near.visibility_range_end_margin = 3.0
		var far := _show(blocks, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		far.visibility_range_begin = FAR
		far.visibility_range_begin_margin = 3.0
		# the blocks throw the shadow of all
		_show(blocks, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	_bundles = _multimesh(_crate_of(false), _loads())
	for k: int in _bundles.instance_count:
		var p := _pos(crop[_sheaf_cell(k)])
		_bundles.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 2.1), Vector3(p.x + 0.5, _sim.region.height_m(p.x, p.y) + SOIL_Y + 0.08, p.y + 0.5)))
	_pile = _multimesh(_crate_of(true), yard.size() * 6)
	for k: int in _pile.instance_count:
		@warning_ignore("integer_division")
		var q := _pos(yard[k / 6])
		var top := k % 6 >= 4
		var spot := Vector2(0.5, 0.34 if k % 6 == 4 else 0.7) if top else Vector2(0.24 + 0.52 * (k % 2), 0.28 if k % 4 < 2 else 0.72)
		_pile.set_instance_transform(k, Transform3D(Basis(Vector3.UP, (PI * 0.5 if top else 0.0) + 0.12 * (k % 3 - 1)),
			Vector3(q.x + spot.x, _sim.region.height_m(q.x, q.y) + SOIL_Y + (0.25 if top else 0.0), q.y + spot.y)))
		_pile.set_instance_custom_data(k, Color(0, 0.5, 0, 0))
	_pile.visible_instance_count = 0
	for crates: MultiMesh in [_bundles, _pile]:
		_show(crates, GeometryInstance3D.SHADOW_CASTING_SETTING_ON).visibility_range_end = FAR * 2.0
	lanes = 0
	growth = -1.0
	share_out(maxi(_b.workers, 1))
	super.grow(0.0)


func job(rank: int, p: float, pick: int) -> Job:
	if p >= Farming.GATHER_FROM:
		return super.job(rank, p, pick)
	var j := Job.new()
	if p < Farming.SOWN:
		_kneel(j, rank, p / Farming.SOWN)
	elif p < Farming.MOW_FROM:
		j.does = &"water"
		if _sides.is_empty():
			return super.job(rank, p, pick)
		var side := _sides[(pick & 0xffff) % _sides.size()]
		var from := Vector2(_pos(side.x)) + Vector2(0.5, 0.5)
		var to := Vector2(_pos(side.y)) + Vector2(0.5, 0.5)
		from = from.lerp(to, 0.12)
		j.at = Vector4(from.x, _y(floori(from.x), floori(from.y)), from.y, atan2(to.x - from.x, to.y - from.y))
	else:
		_pull(j, rank, (p - Farming.MOW_FROM) / (Farming.GATHER_FROM - Farming.MOW_FROM))
	return j


## From a place to the next one in the strip.
func _ahead(i: int) -> Vector2:
	var next := Vector2(_pos(crop[mini(i + 1, crop.size() - 1)]) - _pos(crop[i]))
	if next.length() > 1.5 or next == Vector2.ZERO:
		var before := Vector2(_pos(crop[i]) - _pos(crop[maxi(i - 1, 0)]))
		next = before if before.length() < 1.5 and before != Vector2.ZERO else Vector2.RIGHT
	return next.normalized()


## Going backwards, so that nobody kneels on what has just been planted.
func _kneel(j: Job, rank: int, part: float) -> void:
	_beside(j, rank, part, 0.72)
	j.does = &"plant" if j.step >= 0.0 else &"walk"


func _pull(j: Job, rank: int, part: float) -> void:
	_beside(j, rank, part, -0.6)
	j.does = &"walk"
	j.crop = kind_at(floori(_turn(rank, part).x))
	if j.step >= 0.0:
		j.does = &"fall" if hash(Vector2i(_b.id, floori(_turn(rank, part).x))) % STUBBORN == 0 else &"pull"


## Where somebody kneels or stands for a plant, `off` metres further on, but not in the fence.
func _stand(i: int, off: float) -> Vector2:
	var plant := Vector2(_pos(crop[i])) + Vector2(0.5, 0.5)
	var at := plant + _ahead(i) * off
	return at if _mine(floori(at.x), floori(at.y)) else plant + _ahead(i) * off * 0.55


## At its plant; first the step there (step below 0: metres walked), then the work (0..1).
func _beside(j: Job, rank: int, part: float, off: float) -> void:
	var t := _turn(rank, part)
	var i := floori(t.x)
	var way := _ahead(i)
	var at := _stand(i, off)
	var look := -way if off > 0.0 else way
	j.step = maxf((t.y - STEP) / (1.0 - STEP), 0.0)
	if t.y < STEP and i > _strip(rank % lanes):
		var before := _stand(i - 1, off)
		var long := before.distance_to(at)
		j.step = -maxf(long * t.y / STEP, 0.001)
		look = (at - before).normalized() if long > 1.3 else look
		at = _on_way(before, at, t.y / STEP)
	# a second one at the same strip works at its other side
	if rank >= lanes:
		var aside := at + Vector2(way.y, -way.x) * 0.8
		at = aside if _mine(floori(aside.x), floori(aside.y)) else at - Vector2(way.y, -way.x) * 0.8
	j.at = Vector4(at.x, _y(floori(at.x), floori(at.y)) + 0.05, at.y, atan2(look.x, look.y))
