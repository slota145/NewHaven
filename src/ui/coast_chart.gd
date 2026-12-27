class_name CoastChart
extends RefCounted
## What the map of the coast shows (SiteScreen): the land a world_seed gives, the same the regions are made of (CoastShape),
## as a small picture of numbers for assets/shaders/coast_chart.gdshader, and the places of its drawn trees and mountains.
## Like every old mapmaker's work it is not quite to scale: bays, rivers, lakes and islands are drawn bigger than they are.
## Places on the coast: x = metres east of site 0, y = metres south of the middle of the continent's coast.

const SITES := 5
## What the whole map shows.
const COAST := Rect2(-1150.0, -4850.0, 10300.0, 7200.0)
const STEP := 20.0
## Nobody has been further inland than this.
const KNOWN := 2500.0

## Metres to the sea (less than 0 = in it), to fresh water (less than 0 = in it), the height, how thick the wood is.
var field: Image
var rect: Rect2
var step: float
## [kind, place, which of its kind], north to south.
var stamps: Array[Array] = []


## The whole coast.
static func coast(world_seed: int) -> CoastChart:
	var chart := CoastChart.new()
	chart.rect = COAST
	chart.step = STEP
	chart._draw_coast(world_seed)
	chart._plant(world_seed)
	return chart


## The region of a new game around a site, true to scale. part: how much of it, from north to south.
static func region(world_seed: int, site: int, size: int) -> CoastChart:
	var chart := CoastChart.new()
	var shape := RegionShape.make(world_seed, size, RegionShape.LATEST, site) as CoastShape
	chart.step = size / 128.0
	chart.rect = Rect2(Vector2(site * CoastSites.SITE_STEP, shape.level()) - shape.origin(), Vector2(size, size))
	var data := PackedFloat32Array()
	data.resize(128 * 128 * 4)
	for row: int in 128:
		var z := floori((row + 0.5) * chart.step)
		shape.begin_row(z)
		for col: int in 128:
			var h := shape.height_in_row(floori((col + 0.5) * chart.step), z)
			var i := (row * 128 + col) * 4
			data[i] = shape.inland
			data[i + 1] = shape.fresh if shape.fresh > 0.0 else -3.0
			data[i + 2] = h
			data[i + 3] = shape.wood
	chart.field = Image.create_from_data(128, 128, false, Image.FORMAT_RGBAF, data.to_byte_array())
	chart._plant_region(shape, size / 480.0)
	return chart


## The same for the true map of a region: metre = metres in one pixel of the picture.
func _plant_region(shape: CoastShape, metre: float) -> void:
	var camp := rect.position + shape.camp()
	for rock: RegionShape.Rock in shape.rocks:
		if rect.has_point(rect.position + rock.at):
			stamps.append([&"rock", rect.position + rock.at + Vector2(0, rock.radius * 0.6), 0, clampf(rock.radius * 2.0 / metre / 34.0, 0.75, 3.0)])
	for kind: Array in [[&"mountain", 74.0, 46.0], [&"leafy", 19.0, 16.0]]:
		var across := float(kind[1]) * metre
		var down := float(kind[2]) * metre
		for row: int in ceili(rect.size.y / down):
			for col: int in ceili(rect.size.x / across):
				var n := row * 1000 + col
				var place := rect.position + Vector2((col + 0.5 * (row % 2) + 0.5 * _roll(shape.world_seed, n, 31)) * across, (row + 0.5 * _roll(shape.world_seed, n, 32)) * down)
				var here := at(place)
				if here.r < 6.0 * metre or here.g < 9.0 * metre or place.distance_to(camp) < 30.0 * metre:
					continue
				if kind[0] == &"mountain":
					if here.b > 15.0:
						stamps.append([&"mountain", place, floori(_roll(shape.world_seed, n, 33) * 3.0), clampf(0.6 + (here.b - 15.0) * 0.03, 0.6, 1.1)])
				elif here.a > 0.12 and here.b < 15.0:
					var conifer := _roll(shape.world_seed, n, 34) < 0.3
					stamps.append([&"conifer" if conifer else &"leafy", place, floori(_roll(shape.world_seed, n, 35) * (2.0 if conifer else 3.0)), 0.8 + 0.3 * _roll(shape.world_seed, n, 36)])
	stamps.append([&"camp", camp + Vector2(0, 16.0 * metre), 0, 1.0])
	_sort()


## The site's bay on the map.
static func place_of(world_seed: int, site: int) -> Vector2:
	var shape := RegionShape.make(world_seed, 512, RegionShape.LATEST, site) as CoastShape
	return Vector2(site * CoastSites.SITE_STEP, shape.level()) + shape.camp() - shape.origin()


func at(place: Vector2) -> Color:
	var cell := Vector2i(((place - rect.position) / step).floor())
	return field.get_pixelv(cell.clamp(Vector2i.ZERO, field.get_size() - Vector2i.ONE))


func _draw_coast(world_seed: int) -> void:
	var wide := roundi(rect.size.x / step)
	var high := roundi(rect.size.y / step)
	var data := PackedFloat32Array()
	data.resize(wide * high * 4)
	var half := CoastSites.SITE_STEP * 0.5
	for site: int in range(floori((rect.position.x + half) / CoastSites.SITE_STEP), floori((rect.end.x + half) / CoastSites.SITE_STEP) + 1):
		var shape := RegionShape.make(world_seed, 512, RegionShape.LATEST, site) as CoastShape
		var east := site * CoastSites.SITE_STEP
		var from := maxi(ceili((east - half - rect.position.x) / step - 0.5), 0)
		var to := mini(ceili((east + half - rect.position.x) / step - 0.5), wide)
		var lines: Array[float] = []
		for col: int in range(from, to):
			lines.append(shape.line_at(rect.position.x + (col + 0.5) * step - east))
		for row: int in high:
			_draw_row(shape, data, row * wide, from, lines, rect.position.x + 0.5 * step - east, rect.position.y + (row + 0.5) * step - shape.level())
	field = Image.create_from_data(wide, high, false, Image.FORMAT_RGBAF, data.to_byte_array())


## One row of a site's part of the coast. first: u of column 0.
func _draw_row(shape: CoastShape, data: PackedFloat32Array, row_at: int, from: int, lines: Array[float], first: float, v: float) -> void:
	var z := roundi(v + shape.origin().y)
	var east := roundi(shape.origin().x)
	shape.begin_row(z)
	var bays := _near(shape.bays, v, 140.0)
	var islands := _near(shape.islands, v, 160.0).filter(func(spot: CoastShape.Spot) -> bool: return spot.radius > 14.0 or spot == shape.islands[0]) as Array[CoastShape.Spot]
	var lakes := _near(shape.lakes, v, 160.0).filter(func(spot: CoastShape.Spot) -> bool: return spot.radius > 11.5) as Array[CoastShape.Spot]
	var river := shape.river_at(v)
	var river_half := lerpf(20.0, 12.0, smoothstep(-100.0, -1300.0, v)) - 40.0 * smoothstep(-1200.0, -1500.0, v)
	var creek := shape.creek_at(v)
	var creek_half := 11.0 - 30.0 * smoothstep(-600.0, -900.0, v)
	for n: int in lines.size():
		var u := first + (from + n) * step
		var i := (row_at + from + n) * 4
		var inland := lines[n] - v
		if inland > KNOWN + 700.0 or inland < -900.0:
			data[i] = inland
			data[i + 1] = 999.0
			data[i + 2] = 3.0
			data[i + 3] = -1.0
			continue
		var h := shape.height_in_row(roundi(u) + east, z)
		inland = minf(inland, shape.inland) if shape.inland > 0.0 or shape.inland > inland else inland
		for spot: CoastShape.Spot in bays:
			var home := spot == shape.bays[0]
			# the bay of the site: wide, but not so deep that the pin would stand in the water
			var down := v - spot.at.y
			inland = minf(inland, Vector2(u - spot.at.x, down * 2.4 if home and down < 0.0 else down).length() - (88.0 if home else spot.radius * 1.5))
		for spot: CoastShape.Spot in islands:
			inland = maxf(inland, spot.radius * 1.7 + 10.0 - Vector2((u - spot.at.x) / spot.wide, (v - spot.at.y) * spot.wide).length())
		var fresh := 999.0
		if v < 60.0:
			fresh = absf(u - river) - river_half
			if not is_nan(creek):
				fresh = minf(fresh, absf(u - creek) * 0.75 - creek_half)
		for spot: CoastShape.Spot in lakes:
			fresh = minf(fresh, Vector2((u - spot.at.x) / spot.wide, (v - spot.at.y) * spot.wide).length() - spot.radius * 1.5 - 10.0)
		data[i] = inland
		data[i + 1] = fresh
		data[i + 2] = h
		data[i + 3] = shape.wood


static func _near(spots: Array[CoastShape.Spot], v: float, reach: float) -> Array[CoastShape.Spot]:
	var out: Array[CoastShape.Spot] = []
	for spot: CoastShape.Spot in spots:
		if absf(v - spot.at.y) < spot.radius * 2.0 + reach:
			out.append(spot)
	return out


## Trees where the woods are, mountains where the land is high; every place has room for its pin.
func _plant(world_seed: int) -> void:
	var pins: Array[Vector2] = []
	for site: int in SITES:
		pins.append(place_of(world_seed, site))
	# mountains first: no trees in the middle of them
	var peaks: Array[Vector2] = []
	var ranges := FastNoiseLite.new()
	ranges.seed = world_seed + 978
	ranges.frequency = 0.0008
	for row: int in roundi(rect.size.y / 270.0):
		for col: int in roundi(rect.size.x / 380.0):
			var n := row * 1000 + col
			var place := rect.position + Vector2((col + 0.5 * (row % 2) + 0.6 * _roll(world_seed, n, 1)) * 380.0, (row + 0.7 * _roll(world_seed, n, 2)) * 270.0)
			var here := at(place)
			if here.r < 420.0 or here.r > KNOWN - 300.0 * _roll(world_seed, n, 3) or here.g < 60.0 or not _clear(pins, place, 430.0):
				continue
			var top := 0.0
			for way: Vector2 in [Vector2.ZERO, Vector2(-70, 0), Vector2(70, 0), Vector2(0, -70), Vector2(0, 70)]:
				top = maxf(top, at(place + way).b)
			# ranges with valleys between them: too many peaks and nobody would see the map
			if top < 19.0 or ranges.get_noise_2dv(place * Vector2(1.0, 1.7)) < -0.06:
				continue
			peaks.append(place)
			stamps.append([&"mountain", place, floori(_roll(world_seed, n, 4) * 3.0), clampf(0.62 + (top - 19.0) * 0.03, 0.62, 1.0)])
	for row: int in roundi(rect.size.y / 62.0):
		for col: int in roundi(rect.size.x / 70.0):
			var n := 500000 + row * 1000 + col
			var place := rect.position + Vector2((col + 0.5 * (row % 2) + 0.5 * _roll(world_seed, n, 1)) * 70.0, (row + 0.5 * _roll(world_seed, n, 2)) * 62.0)
			var here := at(place)
			if here.r < 45.0 or here.r > KNOWN - 500.0 * _roll(world_seed, n, 3) or here.g < 26.0 or not _clear(pins, place, 95.0):
				continue
			if here.a < 0.12 and _roll(world_seed, n, 5) > 0.05:
				continue
			if not _clear(peaks, place + Vector2(0, -70), 190.0):
				continue
			var conifer := _roll(world_seed, n, 6) < smoothstep(150.0, 700.0, here.r)
			stamps.append([&"conifer" if conifer else &"leafy", place, floori(_roll(world_seed, n, 4) * (2.0 if conifer else 3.0)), 0.8 + 0.35 * _roll(world_seed, n, 7)])
	for site: int in SITES:
		if GameSetup.LANDS[CoastSites.land_of(world_seed, site)] != &"stony":
			continue
		for i: int in 11:
			var place := pins[site] + Vector2((_roll(world_seed, i, 21) - 0.5) * 900.0, -90.0 - 420.0 * _roll(world_seed, i, 22))
			var here := at(place)
			if here.r > 60.0 and here.g > 40.0 and _clear(pins, place, 110.0):
				stamps.append([&"rock", place, 0, 0.7 + 0.5 * _roll(world_seed, i, 23)])
	_sort()


func _sort() -> void:
	stamps.sort_custom(func(a: Array, b: Array) -> bool: return a[1].y < b[1].y)


static func _clear(places: Array[Vector2], place: Vector2, reach: float) -> bool:
	for other: Vector2 in places:
		if absf(other.y - place.y) < reach and other.distance_to(place) < reach:
			return false
	return true


static func _roll(world_seed: int, n: int, what: int) -> float:
	return RegionGenerator.hash01(world_seed + 977, n, what)


## What the region of a site has: {river: 1 or 0, wood, fields: parts of its land, rocks, lakes, bays, islands: how many}.
static func facts(chart: CoastChart, world_seed: int, site: int, size: int) -> Dictionary[StringName, float]:
	var shape := RegionShape.make(world_seed, size, RegionShape.LATEST, site) as CoastShape
	var wide := chart.field.get_width()
	var land := 0
	var wood := 0
	var fields := 0
	for y: int in wide:
		for x: int in wide:
			var c := chart.field.get_pixel(x, y)
			if c.r < 0.0:
				continue
			land += 1
			if c.g > 0.0 and c.a > 0.12 and c.b < CoastShape.ROCK_FROM:
				wood += 1
			elif c.b < 8.0 and c.r > 10.0 and c.g > 3.0:
				fields += 1
	var inside := Rect2(Vector2.ZERO, Vector2(size, size))
	var rocks := 0
	for rock: RegionShape.Rock in shape.rocks:
		if inside.grow(-rock.radius).has_point(rock.at):
			rocks += 1
	return {&"river": 1.0 if shape.river else 0.0, &"wood": wood / float(maxi(land, 1)), &"fields": fields / float(maxi(land, 1)), &"rocks": float(rocks),
		&"lakes": _count(shape.lakes, inside, shape), &"bays": _count(shape.bays, inside, shape), &"islands": _count(shape.islands, inside, shape)}


static func _count(spots: Array[CoastShape.Spot], inside: Rect2, shape: CoastShape) -> float:
	var n := 0.0
	for spot: CoastShape.Spot in spots:
		if inside.has_point(spot.at + shape.origin()):
			n += 1.0
	return n
