class_name CoastShape
extends RegionShape
## The lie of the land since region version 4: a window onto the coast of CoastSites around one of its sites. Several bays,
## islands, mostly a river with a tributary and a lake on its way, cliffs and beaches, and mountains further inland.
## Everything is worked out in metres from the site (u = east, v = south of the coast), so it is the same land in a region
## of any size. The sea is a distance: `inland` tells how far the shore is, so bays and islands can have any shape.

## How far down the region the coast runs (part of its size).
const COAST_AT := 0.72
## Things are laid out this far from the site (m); beyond it there is only the coast, the hills and the woods.
const REACH := 850.0
const ROCK_FROM := 13.0
const SNOW_FROM := 25.0
## The clearing for the camp (m).
const CLEARING := 24.0
## Where the river is when there is none.
const NOWHERE := 20000.0

enum Land { PLAIN, STONY, LAKES, ISLANDS, WOODS }


## A round thing on the map: a bay, an island, a lake.
class Spot:
	var at: Vector2
	var radius: float
	## Longer east-west (> 1) or north-south.
	var wide := 1.0
	## An island: bare rock.
	var bare := false

	func _init(p_at: Vector2, p_radius: float, p_wide := 1.0) -> void:
		at = p_at
		radius = p_radius
		wide = p_wide


var site: int
var land: int
## 1 = the bay and the camp lie east of the river, -1 = west of it.
var side := 1.0
var bays: Array[Spot] = []
var islands: Array[Spot] = []
var lakes: Array[Spot] = []
## Of the place asked about last: metres to the nearest shore of a lake or a river (0 = in it).
var fresh := 0.0
## And how thick the wood is there: trees grow above 0.12.
var wood := 0.0
## The coast there is a cliff (0..1).
var cliff := 0.0

var _camp: Vector2
var _home_wood: Vector2
var _far_wood: Vector2
var _east: float
## Where hills and woods are looked up; the coast itself lies at _level.
var _south: float
var _level: float
var _origin: Vector2
## The rocks, in metres from the site.
var _stones: Array[RegionShape.Rock] = []
## Has it a river (with its tributary)? Without one everything lies "on the camp's side" of it.
var river := true
var _river_at := 33.0
var _joins: float
var _mountains_from: float
var _wood_bias: float
var _woods := FastNoiseLite.new()
var _big_woods := FastNoiseLite.new()
var _ridges := FastNoiseLite.new()
var _massif := FastNoiseLite.new()
var _cliffs := FastNoiseLite.new()
# of the row being worked on
var _v := 0.0
var _creek := 0.0
var _creek_half := 0.0
var _row_bays: Array[Spot] = []
var _row_islands: Array[Spot] = []
var _row_lakes: Array[Spot] = []
var _row := 1 << 30
var _edge: Dictionary[int, float] = {}
var _sheared: Dictionary[int, float] = {}


func _init(p_seed: int, p_size: int, p_version: int, p_site: int) -> void:
	site = p_site if p_site != GameSetup.NOWHERE else CoastSites.site_with(p_seed, GameSetup.LANDS[0])
	super(p_seed, p_size, p_version)


func _lay_out() -> void:
	land = CoastSites.land_of(world_seed, site)
	_origin = Vector2(roundf(size * 0.5), roundf(size * COAST_AT))
	_east = site * CoastSites.SITE_STEP
	_south = CoastSites.first_level(world_seed, site)
	_level = CoastSites.level(world_seed, site)
	_woods = noise(world_seed + 2, 0.035, 3)
	_big_woods = noise(world_seed + 6, 0.0095, 2)
	_ridges = noise(world_seed + 7, 0.0095, 4)
	_massif = noise(world_seed + 8, 0.005, 1)
	_cliffs = noise(world_seed + 9, 0.009, 1)
	_phase = _roll(1) * TAU
	side = 1.0 if _roll(2) < 0.5 else -1.0
	river = version < 5 or CoastSites.has_river(world_seed, site)
	_river_at = lerpf(29.0, 38.0, _roll(6))
	_joins = -lerpf(100.0, 135.0, _roll(3))
	_mountains_from = 105.0 if land == Land.STONY else 235.0
	_wood_bias = 0.3 if land == Land.WOODS else -0.06 if land == Land.STONY else 0.0
	# the bay of the settlement
	bay_half = 23.0 + 6.0 * _roll(4)
	var bay := Spot.new(Vector2(side * (15.0 + 7.0 * _roll(5)), bay_half * 0.2), bay_half, 1.15)
	bays.append(bay)
	bay_x = bay.at.x + _origin.x
	_camp = Vector2(roundf(bay.at.x * 0.55), roundf(-bay_half * 0.8 - 25.0))
	# wood to begin with on both sides of the river
	_home_wood = Vector2(side * 56.0, -52.0)
	_far_wood = Vector2(-side * 54.0, -48.0)
	_lay_bays()
	_lay_islands()
	_lay_lakes()
	_lay_rocks()


func _roll(n: int) -> float:
	return RegionGenerator.hash01(world_seed + 811, site * 7919 + 13, n)


func _lay_bays() -> void:
	for way: float in [-1.0, 1.0]:
		var u := 95.0
		var i := 0
		while u < REACH:
			var n := 100 + i * 8 + (400 if way > 0.0 else 0)
			var r := lerpf(18.0, 62.0, pow(_roll(n), 1.3))
			u += r + 12.0 + 40.0 * _roll(n + 1)
			if _roll(n + 2) < (0.95 if land == Land.ISLANDS else 0.75):
				bays.append(Spot.new(Vector2(way * u, _line(way * u) + r * lerpf(-0.15, 0.55, _roll(n + 3))), r, lerpf(0.8, 1.35, _roll(n + 4))))
			u += r
			i += 1


## Islands, never in the way out of the bay.
func _lay_islands() -> void:
	# one is near enough to be seen from every bigger region
	_add_island(Vector2(-side * lerpf(66.0, 108.0, _roll(41)), lerpf(46.0, 56.0, _roll(42))), lerpf(9.0, 16.0, _roll(43)), 44)
	var many := 46 if land == Land.ISLANDS else 14
	for i: int in many:
		var n := 1000 + i * 8
		# the nearer to the site, the more of them
		var u := (_roll(n) * 2.0 - 1.0)
		u *= absf(u) * REACH if land == Land.ISLANDS else REACH
		var r := lerpf(4.0, 34.0, pow(_roll(n + 2), 1.8))
		_add_island(Vector2(u, _line(u) + lerpf(26.0 + r * 1.3, 190.0, _roll(n + 1))), r, n + 3)


func _add_island(at: Vector2, r: float, n: int) -> void:
	var bay := bays[0]
	if absf(at.x - bay.at.x) < r * 1.3 + 26.0 or absf(at.x - _river_u(0.0)) < r * 1.3 + 10.0:
		return
	for other: Spot in islands:
		if at.distance_to(other.at) < (r + other.radius) * 1.3 + 12.0:
			return
	var island := Spot.new(at, r, lerpf(0.75, 1.35, _roll(n)))
	island.bare = r < 6.0
	islands.append(island)


func _lay_lakes() -> void:
	var on_river := -lerpf(142.0, 172.0, _roll(61))
	_add_lake(Vector2(_bed_u(on_river), on_river), lerpf(17.0, 26.0, _roll(62)), 63)
	if land == Land.LAKES:
		_add_lake(Vector2(side * lerpf(44.0, 52.0, _roll(64)), -lerpf(66.0, 74.0, _roll(65))), 8.5, 66)
	for i: int in 40 if land == Land.LAKES else 9:
		var n := 2000 + i * 8
		var u := _roll(n) * 2.0 - 1.0
		u *= absf(u) * REACH if land == Land.LAKES else REACH
		_add_lake(Vector2(u, -lerpf(48.0, 330.0, _roll(n + 1))), lerpf(8.0, 30.0 if land == Land.LAKES else 18.0, _roll(n + 2)), n + 3)


func _add_lake(at: Vector2, r: float, n: int) -> void:
	if at.distance_to(_camp) < r * 1.3 + 32.0:
		return
	if -at.y < r * 1.3 + 16.0:
		return
	for bay: Spot in bays:
		if at.distance_to(bay.at) < (r + bay.radius) * 1.3 + 8.0:
			return
	for other: Spot in lakes:
		if at.distance_to(other.at) < (r + other.radius) * 1.3 + 8.0:
			return
	at.y += CoastSites.bend(world_seed, site, at.x)
	lakes.append(Spot.new(at, r, lerpf(0.75, 1.35, _roll(n))))


## An ordinary land has one big rock, a short walk from the camp on its side of the river; a stony one has them everywhere.
func _lay_rocks() -> void:
	_near_stone(0, [11.0, 10.0, 9.0, 8.0] as Array[float], true)
	if land == Land.STONY:
		_near_stone(1, [10.0, 8.5, 7.5] as Array[float], false)
		_near_stone(2, [9.0, 7.5] as Array[float], false)
	if land == Land.STONY:
		var i := 10
		for row: int in range(0, 7):
			for col: int in range(-9, 10):
				i += 1
				var n := 3000 + i * 4
				if _roll(n) > 0.8:
					continue
				var r := lerpf(8.0, 16.0, _roll(n + 1))
				var at := Vector2((col + 0.2 + 0.6 * _roll(n + 2)) * 58.0, -22.0 - r - (row + 0.6 * _roll(n + 3)) * 58.0).round()
				if _room_at(at, r):
					_add_stone(at, r, i)
	for stone: RegionShape.Rock in _stones:
		var rock := RegionShape.Rock.new()
		rock.at = stone.at + _origin
		rock.radius = stone.radius
		rock.ground = stone.ground
		rock.high = stone.high
		rock.turn = stone.turn
		rock.squash = stone.squash
		rocks.append(rock)
	if not rocks.is_empty():
		crag = rocks[0].at


## The nth rock within a short walk from the camp; every region has room for it. ours: on the camp's side of the river.
func _near_stone(nth: int, radii: Array[float], ours: bool) -> void:
	for r: float in radii:
		var places: Array[Vector2] = []
		for v: int in range(-92 + ceili(r) + 5, 0, 3):
			for u: int in range(-63 + ceili(r) + 5, 63 - ceili(r) - 5, 3):
				var at := Vector2(u, v)
				if (not ours or (u > _river_u(v)) == (side > 0.0)) and at.distance_to(_camp) < (58.0 if ours else 90.0) and _room_at(at, r):
					places.append(at)
		if places.is_empty():
			continue
		# not in the middle of the best ground for building: as far from the camp as a short walk allows
		places.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.distance_squared_to(_camp) > q.distance_squared_to(_camp))
		_add_stone(places[floori(_roll(81 + nth) * mini(places.size(), 10))], r, nth)
		return


## Dry flat land for a rock and for quarries around it, all of it on one side of the river.
func _room_at(at: Vector2, r: float) -> bool:
	var reach := r + 9.0
	if at.distance_to(_camp) < r + 17.0:
		return false
	for k: int in range(-1, 2):
		if absf(at.x - _river_u(at.y + k * reach)) < reach + 4.0:
			return false
		var creek := _creek_u(at.y + k * reach)
		if not is_nan(creek) and absf(at.x - creek) < reach + 3.0:
			return false
	for bay: Spot in bays:
		if _far(bay, at.x, at.y) < reach + 4.0:
			return false
	for lake: Spot in lakes:
		if _far(lake, at.x, at.y) < reach + 3.0:
			return false
	for other: RegionShape.Rock in _stones:
		if at.distance_to(other.at) < r + other.radius + 14.0:
			return false
	return -at.y > reach + 5.0


func _add_stone(at: Vector2, r: float, i: int) -> void:
	var rock := RegionShape.Rock.new()
	rock.at = at
	rock.radius = r
	rock.high = r * 0.5 + 1.0 + 2.5 * _roll(5000 + i * 3)
	rock.turn = _roll(5001 + i * 3) * PI
	rock.squash = lerpf(0.85, 1.15, _roll(5002 + i * 3))
	rock.ground = snappedf(clampf(_rolling(at.x, at.y), 2.75, 9.0), 0.25)
	_stones.append(rock)


## Metres from the edge of a round thing (less than 0 inside it).
static func _far(spot: Spot, u: float, v: float) -> float:
	var dx := (u - spot.at.x) / spot.wide
	var dy := (v - spot.at.y) * spot.wide
	return sqrt(dx * dx + dy * dy) - spot.radius


# --- the river ---

func _river_u(v: float) -> float:
	return _bed_u(v) if river else -side * NOWHERE


func _bed_u(v: float) -> float:
	var bends := 4.0 + 46.0 * smoothstep(60.0, 330.0, -v)
	return -side * _river_at + bends * sin(v * 0.026 + _phase) - 46.0 * smoothstep(60.0, 330.0, -v) * sin(_phase) * 0.5 \
		+ 5.0 * meander.get_noise_1d(v + _south)


## The tributary, on the side away from the camp (NAN south of where it joins the river).
func _creek_u(v: float) -> float:
	if v > _joins or not river:
		return NAN
	var up := _joins - v
	return _river_u(_joins) - side * (up * 0.7 + (10.0 + up * 0.06) * sin(up * 0.032 + _phase * 3.0) - 10.0 * sin(_phase * 3.0) * maxf(1.0 - up / 40.0, 0.0) + 6.0 * meander.get_noise_1d(v + 900.0) * minf(up / 20.0, 1.0))


func river_x(z: float) -> float:
	return _river_u(z - _origin.y) + _origin.x


func river_half(z: float) -> float:
	var v := z - _origin.y
	return 2.5 + 1.2 * (0.5 + 0.5 * meander.get_noise_1d(v + 500.0)) + 3.0 * smoothstep(-26.0, 2.0, v)


# --- the coast ---

## The first sea north to south in a column (islands left out).
func coast_z(x: float) -> float:
	var u := x - _origin.x
	var v := -75.0 + CoastSites.bend(world_seed, site, u)
	_begin(v + 200.0, true)
	var last := v
	while v < 1000.0 and _to_sea(u, v, bays) > 0.0:
		last = v
		v += 1.0
	return (v + last) * 0.5 + _origin.y


## Metres to the open sea, islands left out (less than 0 in it).
func _to_sea(u: float, v: float, near: Array[Spot]) -> float:
	var d := _line(u) - v
	for bay: Spot in near:
		var e := _far(bay, u, v)
		if e > d + 30.0:
			continue
		if bay.radius > 30.0:
			e += bay.radius * 0.5 * shore.get_noise_2d((_east + u) * 0.4, (_south + v - _shear(u)) * 0.4)
		# a soft meeting of the bay and the coast
		var k := clampf(0.5 + 0.5 * (d - e) / 9.0, 0.0, 1.0)
		d = lerpf(d, e, k) - 9.0 * k * (1.0 - k)
	return d


## Hills and woods follow the coast where it bends more than it first did, and stay where they were around the sites.
func _shear(u: float) -> float:
	if absf(u) <= CoastSites.SITE_FLAT:
		return 0.0
	var key := roundi(u * 2.0)
	if not _sheared.has(key):
		_sheared[key] = CoastSites.bend(world_seed, site, u) - CoastSites.first_bend(world_seed, site, u)
	return _sheared[key]


## The coast without its bays.
func _line(u: float) -> float:
	var key := roundi(u * 2.0)
	if _edge.has(key):
		return _edge[key]
	var away := smoothstep(45.0, 100.0, absf(u - _camp.x))
	# long capes and gulfs further from the camp
	var far_out := 30.0 * away + 60.0 * smoothstep(80.0, 230.0, absf(u - _camp.x))
	var line := CoastSites.bend(world_seed, site, u) + 2.0 + far_out * shore.get_noise_1d((_east + u) * 0.14) \
		+ (3.0 + 7.0 * away) * shore.get_noise_1d(_east + u + 700.0)
	_edge[key] = line
	return line


func _begin(v: float, all := false) -> void:
	_v = v
	_river = _river_u(v)
	_half = river_half(v + _origin.y)
	_creek = _creek_u(v)
	_creek_half = 1.7 + 0.5 * meander.get_noise_1d(v + 300.0)
	if all:
		return
	_row_bays = _near_row(bays, v, 60.0)
	_row_islands = _near_row(islands, v, 62.0)
	_row_lakes = _near_row(lakes, v, 26.0)
	_row_rocks.clear()
	for rock: RegionShape.Rock in _stones:
		if absf(v - rock.at.y) <= rock.radius * 2.5:
			_row_rocks.append(rock)


func _near_row(spots: Array[Spot], v: float, reach: float) -> Array[Spot]:
	var out: Array[Spot] = []
	for spot: Spot in spots:
		if absf(v - spot.at.y) < spot.radius * 1.4 + reach:
			out.append(spot)
	return out


# --- the height ---

func begin_row(z: int) -> void:
	_row = z
	_begin(z - _origin.y)


func height_in_row(x: int, z: int) -> float:
	return _at(x - _origin.x, z - _origin.y)


func height_m(x: int, z: int) -> float:
	if _row != z:
		begin_row(z)
	return _at(x - _origin.x, z - _origin.y)


## Hills, and mountains far from the coast.
func _rolling(u: float, v: float) -> float:
	var x := _east + u
	var z := _south + v - _shear(u)
	var from_camp := Vector2(u, v).distance_to(_camp)
	var tall := lerpf(3.0, 7.0, smoothstep(45.0, 150.0, from_camp))
	var h := 2.7 + tall * pow(0.5 + 0.5 * hills.get_noise_2d(x, z), 1.6) + 0.35 * detail.get_noise_2d(x, z)
	var up := _line(u) - v - _mountains_from
	if up > 0.0:
		var ridge := 1.0 - absf(_ridges.get_noise_2d(x, z)) * 1.7
		var massif := 0.5 + 0.5 * _massif.get_noise_2d(x, z)
		var valley := smoothstep(6.0, 75.0, absf(u - _river_u(v)))
		var creek := _creek_u(v)
		if not is_nan(creek):
			valley *= smoothstep(4.0, 45.0, absf(u - creek))
		h += smoothstep(0.0, 170.0, up) * valley * (4.0 + 27.0 * pow(maxf(ridge, 0.0), 1.7) * smoothstep(0.2, 0.75, massif))
	return h


func _at(u: float, v: float) -> float:
	var x := _east + u
	var z := _south + v - _shear(u)
	var small := detail.get_noise_2d(x, z)
	sea = 0.0
	on_crag = false
	on_rubble = false
	by_rock = false
	cliff = 0.0
	inland = _to_sea(u, v, _row_bays) + 1.6 * small
	var bay := 1.0 - smoothstep(bay_half * 0.7, bay_half * 1.6, Vector2(u, v).distance_to(bays[0].at))
	var ashore := true
	if inland < 0.0 and not _row_islands.is_empty():
		for spot: Spot in _row_islands:
			if absf(u - spot.at.x) > spot.radius * 1.5 + 62.0:
				continue
			var d := -_far(spot, u, v) + 2.0 * small + spot.radius * 0.3 * shore.get_noise_2d(x, z)
			if d > inland:
				inland = d
				ashore = false
				if d > 0.0:
					var top := 2.7 + minf(d, 9.0) * (0.25 + 0.25 * _roll(roundi(spot.at.x))) + 0.6 * small
					if spot.bare:
						on_rubble = true
						top = 2.6 + minf(d, 3.0) * 0.8 + small
					fresh = 99.0
					wood = -1.0 if spot.bare else 0.3 + 0.5 * _woods.get_noise_2d(x, z)
					return lerpf(WATER_LEVEL_M + 0.25, top, smoothstep(0.0, 3.0 if spot.bare else 6.0, d))
	if inland <= 0.0:
		sea = maxf(-inland, 0.01)
		fresh = 99.0
		wood = -1.0
		var h_bed := WATER_LEVEL_M - _depth(sea, bay if ashore else 0.4, small)
		var mouth := absf(u - _river)
		return minf(h_bed, WATER_LEVEL_M - 0.75) if mouth < _half and sea < 6.0 else h_bed

	var h := _rolling_in_row(u, x, z, small)
	if not _row_rocks.is_empty():
		h = _with_rocks(roundi(u), roundi(v), h, _row_rocks)
	# beaches in the bays and by the camp, cliffs here and there on the open coast
	if inland < 26.0:
		var wild := (1.0 - bay) * smoothstep(50.0, 85.0, absf(u - _camp.x))
		cliff = wild * smoothstep(0.02, 0.2, _cliffs.get_noise_2d(x, z))
		if cliff > 0.0:
			h = maxf(h, lerpf(h, 5.0 + 5.0 * _cliffs.get_noise_2d(x * 2.0, z * 2.0) + 0.6 * small, cliff * (1.0 - smoothstep(8.0, 26.0, inland))))
		h = lerpf(WATER_LEVEL_M + 0.25, h, smoothstep(0.0, lerpf(11.0, 2.0, cliff), inland))
	# fresh water, with banks sloping down to it
	fresh = 99.0
	var deep := 0.0
	var d := absf(u - _river) - _half
	if d < fresh:
		fresh = d
		deep = 0.6 + 0.3 * clampf(-d / _half, 0.0, 1.0)
	if not is_nan(_creek):
		d = absf(u - _creek) * 0.75 - _creek_half
		if d < fresh:
			fresh = d
			deep = 0.6
	for lake: Spot in _row_lakes:
		d = _far(lake, u, v) + 1.6 * small + lake.radius * 0.45 * shore.get_noise_2d(x * 0.8, z * 0.8)
		if d < fresh:
			fresh = d
			deep = 0.6 + minf(-d * 0.14, 1.6)
	if fresh < 0.0:
		h = minf(h, WATER_LEVEL_M - deep)
	elif fresh < 7.0:
		h = minf(h, lerpf(WATER_LEVEL_M + 0.25, h, smoothstep(0.0, 7.0, fresh)))
	fresh = maxf(fresh, 0.0)
	var from_camp := Vector2(u, v).distance_to(_camp)
	wood = 1.0 * _big_woods.get_noise_2d(x, z) + 0.35 * _woods.get_noise_2d(x, z) + 0.02 + _wood_bias \
		- 0.7 * (1.0 - smoothstep(CLEARING, CLEARING * 2.0, from_camp)) \
		+ 0.7 * (1.0 - smoothstep(12.0, 32.0, minf(Vector2(u, v).distance_to(_home_wood), Vector2(u, v).distance_to(_far_wood))))
	return h


## The same as _rolling, with what is known about the row.
func _rolling_in_row(u: float, x: float, z: float, small: float) -> float:
	var from_camp := Vector2(u, _v).distance_to(_camp)
	var tall := lerpf(3.0, 7.0, smoothstep(45.0, 150.0, from_camp))
	var h := 2.7 + tall * pow(0.5 + 0.5 * hills.get_noise_2d(x, z), 1.6) + 0.35 * small
	var up := _line(u) - _v - _mountains_from
	if up > 0.0:
		var ridge := 1.0 - absf(_ridges.get_noise_2d(x, z)) * 1.7
		var massif := 0.5 + 0.5 * _massif.get_noise_2d(x, z)
		var valley := smoothstep(6.0, 75.0, absf(u - _river))
		if not is_nan(_creek):
			valley *= smoothstep(4.0, 45.0, absf(u - _creek))
		h += smoothstep(0.0, 170.0, up) * valley * (4.0 + 27.0 * pow(maxf(ridge, 0.0), 1.7) * smoothstep(0.2, 0.75, massif))
	return h


## Shallows first, then the bed falls (in the bay almost at once) to a shelf, which goes down slowly to the open sea.
func _depth(d: float, bay: float, small: float) -> float:
	var shallow := lerpf(6.0, 2.5, bay) + 1.2 * small
	var fall := lerpf(0.45, 0.7, bay)
	var depth := 0.4 + 0.16 * minf(d, shallow) + maxf(d - shallow, 0.0) * fall
	if depth > SHELF:
		var edge := shallow + (SHELF - 0.4 - 0.16 * shallow) / fall
		depth = SHELF + (d - edge) * (DEEPEST - SHELF) / lerpf(20.0, 30.0, bay) + 0.5 * small
	return clampf(depth, 0.4, DEEPEST)


# --- for the map of the coast: places in metres from the site ---

## Where the site itself lies in the region.
func origin() -> Vector2:
	return _origin


## North or south of the middle of the continent's coast.
func level() -> float:
	return _level


## How far south the coast lies without its bays.
func line_at(u: float) -> float:
	return _line(u)


func river_at(v: float) -> float:
	return _river_u(v)


## NAN where there is no tributary.
func creek_at(v: float) -> float:
	return _creek_u(v)


func camp() -> Vector2:
	return _camp + _origin


func wooded(_x: float, _z: float) -> bool:
	return wood > 0.12


func rock_from() -> float:
	return ROCK_FROM
