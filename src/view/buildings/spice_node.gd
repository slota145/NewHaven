class_name SpiceNode
extends GardenNode
## The spice garden: a round pond in the middle with a path around it, more paths like spokes and rings, and between them
## low beds with another spice in each part. Those who walk go around the water. The gardeners pick flowers on their knees and
## pepper standing, pull the ginger, and whoever smells at the pepper is sorry for it.

const WANT := &"spices"
## Times of a cell's turn when the plant is in the hand.
const OFF := 0.5
const SMELLS := 5

## The pond: its middle, and how far from it people keep (0 = no room for a pond).
var pond := Vector2.ZERO
var keep_off := 0.0
## Where somebody goes just now, if not straight ahead.
var _heading := Vector2.ZERO
var _wide := 0
var _kind_of: Dictionary[int, StringName] = {}
var _wet: Dictionary[int, bool] = {}
var _shade := Transform3D.IDENTITY
var _has_shade := false


func setup(sim: Simulation, b: Building) -> void:
	kind = WANT
	super.setup(sim, b)


func scarecrow_cell() -> int:
	return -1


## Chooses the place of the pond, then paths, beds and what stands about (GardenNode.setup calls it before it plants).
func _furnish() -> void:
	_find_pond()
	if keep_off <= 0.0:
		super._furnish()
		_things.erase(_things.find_key(&"sunflowers"))
		return
	_paths.clear()
	for cell: int in order:
		var d := Vector2(_pos(cell)) + Vector2(0.5, 0.5) - pond
		var far := roundi(maxf(absf(d.x), absf(d.y)) - (_wide - 1) * 0.5)
		if far <= 0:
			_wet[cell] = true
			_things[cell] = &"pond"
		elif (far % 4 == 1 or absf(d.x) < 0.6 or absf(d.y) < 0.6) and not yard.has(cell):
			_paths[cell] = true
	_place_shade()
	_place_trees()


## The most even place near the middle of the plot with room for a pond and the path around it.
func _find_pond() -> void:
	var middle := Vector2.ZERO
	for cell: int in order:
		middle += Vector2(_pos(cell)) + Vector2(0.5, 0.5)
	middle /= order.size()
	for wide: int in range(3 if order.size() >= 90 else 2, 1, -1):
		var best := INF
		for cell: int in order:
			var corner := _pos(cell)
			var c := Vector2(corner) + Vector2.ONE * wide * 0.5
			var score := c.distance_to(middle)
			if score >= best:
				continue
			var level := _sim.region.height_m(corner.x, corner.y)
			for x: int in range(-1, wide + 1):
				for z: int in range(-1, wide + 1):
					var inside := x >= 0 and z >= 0 and x < wide and z < wide
					if not _mine(corner.x + x, corner.y + z) or yard.has(_sim.region.index(corner.x + x, corner.y + z)):
						score = INF
					elif _sim.region.height_m(corner.x + x, corner.y + z) != level:
						score += INF if inside else 0.6
			if score < best:
				best = score
				pond = c
		if best < INF:
			_wide = wide
			keep_off = wide * 0.5 + 0.32
			return


## Over the end of a path, away from the gate.
func _place_shade() -> void:
	var gate := Vector2(_b.door()) - pond
	var ways: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	ways.sort_custom(func(a: Vector2i, c: Vector2i) -> bool: return Vector2(a).dot(gate) < Vector2(c).dot(gate))
	for way: Vector2i in ways:
		var across := Vector2i(absi(way.y), absi(way.x))
		var at := Vector2i((pond + Vector2(way) * (_wide * 0.5 + 0.5)).floor())
		var last := at
		while _mine(last.x + way.x, last.y + way.y):
			last += way
		if maxi(absi(last.x - at.x), absi(last.y - at.y)) < 3:
			continue
		var cells: Array[int] = []
		var level := _sim.region.height_m(last.x, last.y)
		for back: int in 2:
			for side: int in [-1, 0, 1] as Array[int]:
				var q := last - way * back + across * side
				if _mine(q.x, q.y) and _sim.region.height_m(q.x, q.y) == level and not yard.has(_sim.region.index(q.x, q.y)):
					cells.append(_sim.region.index(q.x, q.y))
		if cells.size() < 6:
			continue
		for cell: int in cells:
			_things[cell] = &"shade"
			_paths.erase(cell)
		var middle := Vector2(last) + Vector2(0.5, 0.5) - Vector2(way) * 0.5
		_shade = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)), Vector3(middle.x, level + SOIL_Y, middle.y))
		_has_shade = true
		return


## A small tree in the far corner of each quarter with enough room.
func _place_trees() -> void:
	for quarter: int in 4:
		var way := Vector2(1 if quarter % 2 else -1, 1 if quarter > 1 else -1)
		var best := -1
		var far := 4.5
		for cell: int in crop:
			var d := (Vector2(_pos(cell)) + Vector2(0.5, 0.5) - pond) * way
			if d.x > 0.6 and d.y > 0.6 and minf(d.x, d.y) * 2.0 + maxf(d.x, d.y) * 0.1 > far and not _things.has(cell) and not _paths.has(cell):
				far = minf(d.x, d.y) * 2.0 + maxf(d.x, d.y) * 0.1
				best = cell
		if best >= 0:
			_things[best] = &"cinnamon"


## The strips go from bed to bed around the pond, so that nobody has far to the next plant.
func _sorted(beds: PackedInt32Array) -> PackedInt32Array:
	if keep_off <= 0.0:
		return beds
	var groups: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for cell: int in beds:
		var d := Vector2(_pos(cell)) + Vector2(0.5, 0.5) - pond
		groups[(0 if d.x < 0.0 else 1) if d.y < 0.0 else (2 if d.x >= 0.0 else 3)].append(cell)
	var out := PackedInt32Array()
	for group: PackedInt32Array in groups:
		out.append_array(group)
	return out


func _soil_color(cell: int) -> Color:
	if _things.get(cell) in [&"cinnamon"]:
		return GRASS
	return PATH if _things.has(cell) else super._soil_color(cell)


func _bed(p: Vector2i) -> bool:
	return _mine(p.x, p.y) and _furrowed(_sim.region.index(p.x, p.y))


## No fence around it: wattle around every bed.
func _fence(m: MeshBuilder) -> void:
	for cell: int in crop:
		var p := _pos(cell)
		for d: Vector2i in PathGrid.NEIGHBOURS:
			if _bed(p + d):
				continue
			var a := Vector3(p.x + maxi(d.x, 0), _sim.region.height_m(p.x, p.y) + SOIL_Y, p.y + maxi(d.y, 0))
			SpiceModels.edging(m, a - Vector3(d.x, 0, d.y) * 0.05, Vector3(absi(d.y), 0, absi(d.x)), (p.x + p.y) % 2 == 0)


func _details(m: MeshBuilder) -> void:
	if keep_off <= 0.0:
		super._details(m)
		return
	var y := _sim.region.height_m(floori(pond.x), floori(pond.y)) + SOIL_Y
	SpiceModels.pond(m, Vector3(pond.x, y, pond.y), _wide * 0.5 - 0.08)
	if _has_shade:
		var one := MeshBuilder.new()
		SpiceModels.sunshade(one)
		m.append(one, _shade)
	for cell: int in _things:
		if _things[cell] == &"cinnamon":
			var p := _pos(cell)
			SpiceModels.cinnamon(m, Vector3(p.x + 0.5, _sim.region.height_m(p.x, p.y) + SOIL_Y, p.y + 0.5), 0.95 + 0.15 * RegionGenerator.hash01(3, p.x, p.y), cell * 1.3)
	# pots in the corners of the path around the water
	var out := _wide * 0.5 + 0.6
	for i: int in 3:
		var at := pond + Vector2(-out if i % 2 else out, -out if i < 2 else out)
		var q := Vector2i(at.floor())
		if _mine(q.x, q.y) and _paths.has(_sim.region.index(q.x, q.y)):
			SpiceModels.pot(m, Vector3(at.x, _sim.region.height_m(q.x, q.y) + SOIL_Y, at.y), 1.15 - 0.15 * i, [1, 2, 3][i], i != 1)


# --- the plants -----------------------------------------------------------------------------------------------

func _wanted_kind() -> StringName:
	return WANT


func _kinds() -> Array[StringName]:
	return SpiceModels.KINDS


func _patch_of(what: StringName) -> ArrayMesh:
	return SpiceModels.patch(what)


func _far_of(what: StringName) -> ArrayMesh:
	return SpiceModels.far_patch(what)


func _crate_of(waiting: bool) -> ArrayMesh:
	return SpiceModels.crate(waiting)


## Another spice in every eighth of the circle, and in every ring of beds.
func kind_at(i: int) -> StringName:
	var cell := crop[i]
	if not _kind_of.has(cell):
		var d := Vector2(_pos(cell)) + Vector2(0.5, 0.5) - (pond if keep_off > 0.0 else Rect2(_b.rect()).get_center())
		var eighth := floori(fposmod(d.angle(), TAU) / TAU * 8.0) % 8
		var ring := floori(maxf(absf(d.x), absf(d.y)) / 4.0 - 0.6)
		_kind_of[cell] = SpiceModels.KINDS[posmod(eighth * 3 + ring * 2 + _b.id, SpiceModels.KINDS.size())]
	return _kind_of[cell]


# --- the people -----------------------------------------------------------------------------------------------

func job(rank: int, p: float, pick: int) -> Job:
	_heading = Vector2.ZERO
	var j := super.job(rank, p, pick)
	if p >= Farming.SOWN and p < Farming.MOW_FROM and growth > 0.4 and (pick >> 9) % SMELLS == 0:
		j.does = &"sneeze"
	elif _heading != Vector2.ZERO and j.does in [&"walk", &"carry"]:
		j.at.w = atan2(_heading.x, _heading.y)
	# whoever helps on the other side of a bed stays dry too
	var off := Vector2(j.at.x, j.at.z) - pond
	if off.length() < keep_off and off != Vector2.ZERO:
		off = pond + off.normalized() * keep_off
		j.at.x = off.x
		j.at.z = off.y
	return j


## Flowers are picked kneeling before them, pepper standing; ginger is pulled like a turnip.
func _pull(j: Job, rank: int, part: float) -> void:
	var what := kind_at(floori(_turn(rank, part).x))
	if what == SpiceModels.GINGER:
		super._pull(j, rank, part)
		return
	_beside(j, rank, part, -0.62)
	j.crop = what
	j.does = &"walk" if j.step < 0.0 else &"pick_high" if what == SpiceModels.PEPPER else &"pick_low"


## Around the water rather than through it: straight to its edge, along it, and straight on.
func _on_way(a: Vector2, b: Vector2, u: float) -> Vector2:
	_heading = Vector2.ZERO
	if keep_off <= 0.0:
		return a.lerp(b, u)
	var from := a - pond
	var to := b - pond
	var near := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, to)
	if near.length() >= keep_off:
		return a.lerp(b, u)
	var da := maxf(from.length(), keep_off + 0.001)
	var db := maxf(to.length(), keep_off + 0.001)
	var side := 1.0 if from.angle_to(to) >= 0.0 else -1.0
	var start := from.angle() + side * acos(keep_off / da)
	var turn := maxf(absf(from.angle_to(to)) - acos(keep_off / da) - acos(keep_off / db), 0.0)
	var one := sqrt(da * da - keep_off * keep_off)
	var three := sqrt(db * db - keep_off * keep_off)
	var gone := u * (one + turn * keep_off + three)
	var edge := pond + Vector2.from_angle(start) * keep_off
	if gone < one:
		_heading = edge - a
		return a.lerp(edge, gone / one)
	gone -= one
	if gone < turn * keep_off:
		var angle := start + side * gone / keep_off
		_heading = Vector2.from_angle(angle + side * PI * 0.5)
		return pond + Vector2.from_angle(angle) * keep_off
	gone -= turn * keep_off
	edge = pond + Vector2.from_angle(start + side * turn) * keep_off
	_heading = b - edge
	return edge.lerp(b, clampf(gone / maxf(three, 0.001), 0.0, 1.0))
