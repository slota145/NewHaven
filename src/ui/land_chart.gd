class_name LandChart
extends RefCounted
## What the parchment shows in the game (ParchmentView): the region and the land around it, true to scale, as a picture of
## numbers for assets/shaders/parchment.gdshader, and its drawn trees, rocks and mountains. Places are in metres of the
## region. Made on a worker thread from a few things copied from the simulation; regions from before the map of the coast
## (version < 4) have nothing known around them.

const STEP := 4.0
## So much of the land around the region is known (m).
const AROUND := Explorers.HOME_REACH
## The drawn things come in steps: each set is for a view with twice as many metres in a pixel as the one before.
const LEVELS := 5
const FINEST := 0.25
## Pictures of the stamps, in the order of the shader's list; their heights in pixels as on the map of the coast.
const PICTURES: Array[String] = ["leafy_a", "leafy_b", "leafy_c", "conifer_a", "conifer_b", "mountain_a", "mountain_b", "mountain_c", "rock"]
const CLEARED := 8
## MultiMesh: 2 x 4 numbers for the transform and 4 for the place, the height and the picture.
const NUMBERS := 12

var world_seed: int
var size: int
var version: int
var site: int
var heights := PackedInt32Array()
var water_level: int
var terrain := PackedByteArray()
## How many trees stand in every square of CLEARED metres of the region.
var standing := PackedInt32Array()
## The least metres in a pixel the map is seen with.
var closest := 0.25

var rect: Rect2
var field: Image
## Known are about so many metres from the middle of the region.
var known_half: float
## Per level: numbers for a MultiMesh (empty = not needed).
var stamps: Array[PackedFloat32Array] = []
var camp := Vector2.ZERO


## On the main thread: what the worker needs to know.
static func of(sim: Simulation, p_closest: float) -> LandChart:
	var c := LandChart.new()
	var map := sim.region
	c.world_seed = map.world_seed
	c.size = map.size
	c.version = map.version
	c.site = map.site
	c.heights = map.heights.duplicate()
	c.terrain = map.terrain.duplicate()
	c.water_level = map.water_level
	c.closest = p_closest
	c.camp = map.heart
	var wide := ceili(map.size / float(CLEARED))
	c.standing.resize(wide * wide)
	for cell: int in map.tree_cells:
		if not map.removed_trees.has(cell):
			@warning_ignore("integer_division")
			c.standing[(cell / map.size / CLEARED) * wide + (cell % map.size) / CLEARED] += 1
	return c


## On the worker thread.
func draw() -> void:
	var margin := AROUND if version >= 4 else -10.0
	known_half = size * 0.5 + margin
	var reach := known_half + 190.0
	if version < 4:
		reach = size * 0.5
	var wide := ceili(reach * 2.0 / STEP)
	rect = Rect2(Vector2.ONE * (size * 0.5 - wide * STEP * 0.5), Vector2.ONE * wide * STEP)
	var data := PackedFloat32Array()
	data.resize(wide * wide * 4)
	var shape: CoastShape = null
	if version >= 4:
		shape = RegionShape.make(world_seed, size, version, site) as CoastShape
		_draw_coast(shape, data, wide)
	else:
		_draw_region(data, wide)
	field = Image.create_from_data(wide, wide, false, Image.FORMAT_RGBAF, data.to_byte_array())
	for level: int in LEVELS:
		var metre := FINEST * pow(2.0, level)
		stamps.append(PackedFloat32Array() if metre * 1.42 < closest else _plant(shape, metre))


func at(place: Vector2) -> Color:
	var cell := Vector2i(((place - rect.position) / STEP).floor())
	return field.get_pixelv(cell.clamp(Vector2i.ZERO, field.get_size() - Vector2i.ONE))


func _draw_coast(shape: CoastShape, data: PackedFloat32Array, wide: int) -> void:
	for row: int in wide:
		var z := floori(rect.position.y + (row + 0.5) * STEP)
		shape.begin_row(z)
		var v := z - shape.origin().y
		var islands := shape.islands.filter(func(spot: CoastShape.Spot) -> bool: return absf(spot.at.y - v) < 300.0)
		for col: int in wide:
			var x := floori(rect.position.x + (col + 0.5) * STEP)
			var h := shape.height_in_row(x, z)
			var i := (row * wide + col) * 4
			data[i] = shape.inland
			if shape.inland < -30.0:
				# the shape forgets an island a little way off; the painted sea goes on around it without an edge
				for spot: CoastShape.Spot in islands:
					data[i] = maxf(data[i], minf(spot.radius - Vector2(x - shape.origin().x, z - shape.origin().y).distance_to(spot.at), -30.0))
			data[i + 1] = shape.fresh if shape.fresh > 0.0 else -3.0
			data[i + 2] = h
			data[i + 3] = shape.wood


## Older regions: metres to the water are counted from the ground itself.
func _draw_region(data: PackedFloat32Array, wide: int) -> void:
	var wet := PackedByteArray()
	wet.resize(wide * wide)
	for row: int in wide:
		for col: int in wide:
			var i := _cell(row, col)
			wet[row * wide + col] = 1 if heights[i] < water_level else 0
	var to_water := _far_from(wet, 1, wide)
	var to_land := _far_from(wet, 0, wide)
	for row: int in wide:
		for col: int in wide:
			var n := row * wide + col
			var i := _cell(row, col)
			data[n * 4] = (0.5 - to_land[n]) * STEP if wet[n] else (to_water[n] - 0.5) * STEP
			data[n * 4 + 1] = 99.0
			data[n * 4 + 2] = heights[i] * RegionMap.HEIGHT_STEP
			data[n * 4 + 3] = 0.35 if terrain[i] == RegionMap.FOREST else -0.2


func _cell(row: int, col: int) -> int:
	var x := clampi(floori(rect.position.x + (col + 0.5) * STEP), 0, size - 1)
	var z := clampi(floori(rect.position.y + (row + 0.5) * STEP), 0, size - 1)
	return z * size + x


## Cells to the nearest one that is `what`, by two sweeps.
static func _far_from(wet: PackedByteArray, what: int, wide: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(wide * wide)
	for i: int in wide * wide:
		out[i] = 0.0 if wet[i] == what else 999.0
	for turn: int in 2:
		var way := 1 if turn == 0 else -1
		for a: int in wide:
			var row := a if turn == 0 else wide - 1 - a
			for b: int in wide:
				var col := b if turn == 0 else wide - 1 - b
				var i := row * wide + col
				var d := out[i]
				if col - way >= 0 and col - way < wide:
					d = minf(d, out[i - way] + 1.0)
				if row - way >= 0 and row - way < wide:
					d = minf(d, out[i - way * wide] + 1.0)
					if col - way >= 0 and col - way < wide:
						d = minf(d, out[i - way * wide - way] + 1.414)
					if col + way >= 0 and col + way < wide:
						d = minf(d, out[i - way * wide + way] + 1.414)
				out[i] = d
	return out


## Trees where they stand (outside of the region: where woods are), rocks and mountains, north to south.
func _plant(shape: CoastShape, metre: float) -> PackedFloat32Array:
	var found := PackedFloat32Array()  # x, z, height, picture
	var middle := Vector2.ONE * size * 0.5
	var area := Rect2(middle, Vector2.ZERO).grow(minf(size * 0.5 + 500.0 * metre, known_half + 80.0))
	if shape:
		for rock: RegionShape.Rock in shape.rocks:
			found.append_array([rock.at.x, rock.at.y + rock.radius * 0.6, maxf(26.0 * clampf(rock.radius * 2.0 / metre / 34.0, 0.75, 3.0), 18.0), 8.0])
	for mountains: bool in [true, false]:
		var across := (74.0 if mountains else 19.0) * metre
		var down := (46.0 if mountains else 16.0) * metre
		for row: int in ceili(area.size.y / down):
			for col: int in ceili(area.size.x / across):
				var n := row * 1000 + col + (500000 if mountains else 0)
				var place := area.position + Vector2((col + 0.5 * (row % 2) + 0.5 * _roll(n, 31)) * across, (row + 0.5 * _roll(n, 32)) * down)
				var here := at(place)
				_stand(found, here, place, n, metre, mountains, not mountains and _wooded(place, here.a), world_seed)
	return _sorted(found, rect.position.y)


## A mountain or a tree at this place, if there is one.
static func _stand(found: PackedFloat32Array, here: Color, place: Vector2, n: int, metre: float, mountains: bool, wooded: bool, roll: int) -> void:
	if here.r < 5.0 * metre or here.g < 8.0 * metre:
		return
	if mountains:
		if here.b > 15.0:
			found.append_array([place.x, place.y, 76.0 * clampf(0.6 + (here.b - 15.0) * 0.03, 0.6, 1.1), 5.0 + floorf(_dice(roll, n, 33) * 3.0)])
	elif here.b < 15.0 and wooded:
		var conifer := _dice(roll, n, 34) < clampf(0.12 + (here.b - 3.5) * 0.12, 0.12, 0.9)
		var tall := (28.0 if conifer else 25.0) * (0.8 + 0.3 * _dice(roll, n, 36))
		found.append_array([place.x, place.y, tall, 3.0 + floorf(_dice(roll, n, 35) * 2.0) if conifer else floorf(_dice(roll, n, 35) * 3.0)])


## Numbers for a MultiMesh; those further south stand in front.
static func _sorted(found: PackedFloat32Array, top: float) -> PackedFloat32Array:
	var order := PackedInt64Array()
	@warning_ignore("integer_division")
	var count := found.size() / 4
	order.resize(count)
	for i: int in count:
		order[i] = (roundi((found[i * 4 + 1] - top) * 16.0) << 24) + i
	order.sort()
	var out := PackedFloat32Array()
	out.resize(count * NUMBERS)
	for k: int in count:
		var from := (order[k] & 0xffffff) * 4
		var to := k * NUMBERS
		out[to] = 1.0
		out[to + 5] = 1.0
		for j: int in 4:
			out[to + 8 + j] = found[from + j]
	return out


func _wooded(place: Vector2, wood: float) -> bool:
	if place.x < 0.0 or place.y < 0.0 or place.x >= size or place.y >= size:
		return wood > 0.12
	return standing[floori(place.y / CLEARED) * ceili(size / float(CLEARED)) + floori(place.x / CLEARED)] >= 4


func _roll(n: int, what: int) -> float:
	return _dice(world_seed, n, what)


static func _dice(roll: int, n: int, what: int) -> float:
	return RegionGenerator.hash01(roll + 977, n, what)
