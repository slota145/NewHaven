class_name RegionShape
extends RefCounted
## The lie of the land a world_seed gives, as a function of place: height of the ground, coast, river, the
## bay with deep water by the shore, and crags. Also answers outside the region (the view draws the land and
## sea around it). RegionGenerator turns it into the cells of a RegionMap.
## Versions: 1 = regions of games started before the harbours (the same land for old saves, only a deeper
## sea), 2 = a wider sea, a natural bay and a crag to quarry, 3 = big rocks standing out of the land instead of it,
## 4 = a piece of the coast of CoastSites, with one such rock (CoastShape; ask for the right shape with `make` or `of`),
## 5 = the same, but not every piece has a river.

const LATEST := 5
const WATER_LEVEL_M := 2.0
## The deepest sea bed under the water level (m).
const DEEPEST := 10.0
## Depth where the steep fall by the shore ends (m).
const SHELF := 4.5

var world_seed: int
var size: int
var version: int
var hills: FastNoiseLite
var detail: FastNoiseLite
var shore: FastNoiseLite
var meander: FastNoiseLite
## The middle of the bay (x), and half its width.
var bay_x := 0.0
var bay_half := 20.0
## The rock to quarry nearest to the start (its radius only in version 2).
var crag := Vector2.ZERO
var crag_radius := 0.0
var rocks: Array[Rock] = []
## > 0: how far into the sea the place asked about last is (m).
var sea := 0.0
## And how far inland it is (less than 0 in the sea).
var inland := 0.0
## The place asked about last is a crag.
var on_crag := false
## Fallen stones around a big rock.
var on_rubble := false
## At the foot of a big rock, where few trees grow.
var by_rock := false
var _phase: float
var _wood_noise: FastNoiseLite
## How many times bigger than 256 m the region is (at least 1): its bays and the bends of its river are longer, not only deeper.
var _stretch := 1.0
## Of the row being worked on; and the coast in every column (_coast is full precision: the same land as asked one by one).
var _river := 0.0
var _half := 0.0
var _row_rocks: Array[Rock] = []
var _coast := PackedFloat64Array()


## A big rock: steep walls all around, higher ledges towards its middle.
class Rock:
	var at: Vector2
	var radius: float
	## Height of the ground it stands on and of its top above that (m).
	var ground: float
	var high: float
	var turn: float
	## Longer one way than the other.
	var squash: float


func _init(p_seed: int, p_size: int, p_version: int) -> void:
	world_seed = p_seed
	size = p_size
	version = p_version
	_stretch = maxf(size / 256.0, 1.0)
	hills = noise(p_seed, 0.018, 4)
	detail = noise(p_seed + 1, 0.08, 2)
	shore = noise(p_seed + 4, 0.03, 2)
	meander = noise(p_seed + 5, 0.02, 2)
	_lay_out()


## The shape of a region of this version.
static func make(p_seed: int, p_size: int, p_version: int = LATEST, site: int = GameSetup.NOWHERE) -> RegionShape:
	return CoastShape.new(p_seed, p_size, p_version, site) if p_version >= 4 else RegionShape.new(p_seed, p_size, p_version)


static func of(map: RegionMap) -> RegionShape:
	return make(map.world_seed, map.size, map.version, map.site)


func _lay_out() -> void:
	var p_seed := world_seed
	_phase = RegionGenerator.hash01(p_seed, 7, 7) * TAU
	# the bay lies on the wider side of the river's mouth, the crag on the other or further inland
	var mouth := river_x(size * 0.75)
	var left := mouth > size * 0.5
	var width := mouth if left else size - mouth
	bay_half = clampf(width * 0.32, 8.0, 26.0 * sqrt(_stretch))
	var play := (RegionGenerator.hash01(p_seed, 11, 3) - 0.5) * 0.16 * width
	bay_x = (width * 0.48 if left else size - width * 0.48) + play
	if version >= 3:
		_place_rocks()
	elif version == 2:
		crag_radius = clampf(size * 0.075, 6.0, 13.0)
		var z := size * (0.3 + 0.12 * RegionGenerator.hash01(p_seed, 13, 5))
		var river := river_x(z)
		var side := river * 0.45 if river > size * 0.5 else river + (size - river) * 0.55
		crag = Vector2(side, z)


## The first rock stands a short walk from where the settlers camp, on the same side of the river as the bay if there
## is room; the others anywhere with room around them.
func _place_rocks() -> void:
	var middle := camp()
	_place_first_rock(middle)
	for i: int in range(1, clampi(roundi(size / 32.0) - 1, 1, 8)):
		var r := minf(size * 0.12, 9.0 + 6.0 * _dice(i, 0))
		for attempt: int in range(1, 300):
			var at := Vector2(_dice(i, attempt), _dice(i + 500, attempt)) * (size - 2.0 * r - 8.0) + Vector2.ONE * (r + 4.0)
			if _room_for_rock(at, r, middle):
				_add_rock(at, r, i)
				break


func _place_first_rock(middle: Vector2) -> void:
	var bay_right := bay_x > river_x(size * 0.8)
	for bay_side: bool in [true, false]:
		for r: float in [12.0, 10.0, 8.0]:
			var places: Array[Vector2] = []
			for z: int in range(0, size, 4):
				for x: int in range(0, size, 4):
					var at := Vector2(x, z)
					if at.distance_to(middle) < 65.0 and (not bay_side or (x > river_x(z)) == bay_right) and _room_for_rock(at, r, middle):
						places.append(at)
			if places.is_empty():
				continue
			places.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.distance_squared_to(middle) < q.distance_squared_to(middle))
			# one of the nearest
			_add_rock(places[floori(_dice(0, 1) * mini(places.size(), 12))], r, 0)
			crag = rocks[0].at
			return


func _add_rock(at: Vector2, r: float, i: int) -> void:
	var rock := Rock.new()
	rock.at = at.round()
	rock.radius = r
	rock.ground = snappedf(clampf(_hills(rock.at.x, rock.at.y), 2.75, 4.5), 0.25)
	rock.high = r * 0.5 + 1.0 + 2.5 * _dice(i, 9001)
	rock.turn = _dice(i + 500, 9002) * PI
	rock.squash = lerpf(0.85, 1.15, _dice(i + 1000, 9003))
	rocks.append(rock)


func _dice(rock: int, n: int) -> float:
	return RegionGenerator.hash01(world_seed + 61, rock * 131 + 7, n)


## Dry flat land for a rock and for quarries around it.
func _room_for_rock(at: Vector2, r: float, middle: Vector2) -> bool:
	var reach := r + 9.0
	if at.x < r + 4.0 or at.y < r + 4.0 or at.x > size - r - 4.0 or at.distance_to(middle) < r + 13.0:
		return false
	for k: int in range(-1, 2):
		if coast_z(at.x + k * r) - at.y < reach + 3.0 or absf(at.x - river_x(at.y + k * reach)) < reach + 3.0:
			return false
	for other: Rock in rocks:
		if at.distance_to(other.at) < r + other.radius + 16.0:
			return false
	return true


## The land without the sea, the river and rocks (m).
func _hills(x: float, z: float) -> float:
	return 2.6 + 5.5 * pow(0.5 + 0.5 * hills.get_noise_2d(x, z), 1.6) + 0.35 * detail.get_noise_2d(x, z)


## The land with the big rocks: flat around each, then steep walls.
func _with_rocks(x: int, z: int, h: float, near: Array[Rock]) -> float:
	for rock: Rock in near:
		var d := Vector2(x, z) - rock.at
		if d.length_squared() > rock.radius * rock.radius * 6.0:
			continue
		d = d.rotated(rock.turn)
		var ragged := RegionGenerator.hash01(world_seed + 31, floori(x / 2.0), floori(z / 2.0))
		var far := Vector2(d.x * rock.squash, d.y / rock.squash).length() / rock.radius + 0.2 * detail.get_noise_2d(x + 300, z) + 0.12 * (ragged - 0.5)
		h = lerpf(rock.ground, h, smoothstep(1.35, 2.1, far))
		by_rock = by_rock or far < 1.8
		if far < 1.0:
			on_crag = true
			var block := RegionGenerator.hash01(world_seed + 37, floori((x + 1) / 3.0), floori(z / 3.0))
			var ledge := snappedf((rock.high - 3.0) * smoothstep(0.1, 0.8, 1.0 - far), 1.25)
			h = rock.ground + snappedf(3.0 + ledge + 1.1 * block + 0.3 * ragged, 0.25)
		elif far < 1.35 and RegionGenerator.hash01(world_seed + 43, x, z) < 0.05:
			on_rubble = true
			h += 0.5 if ragged < 0.6 else 0.75
	return h


func river_x(z: float) -> float:
	return size * 0.55 + size * 0.12 * sin(z * 0.045 / _stretch + _phase) + 10.0 * meander.get_noise_1d(z)


func river_half(z: float) -> float:
	return 2.5 + 1.5 * (0.5 + 0.5 * meander.get_noise_1d(z + 500.0))


## 0..1: how much a place along the coast belongs to the bay.
func in_bay(x: float) -> float:
	return 1.0 - smoothstep(0.45, 1.15, absf(x - bay_x) / bay_half)


func coast_z(x: float) -> float:
	if version < 2:
		return size * (0.80 + 0.06 * shore.get_noise_1d(x))
	# headlands on both sides of the bay
	var side := absf(absf(x - bay_x) / bay_half - 1.45)
	var ragged := 0.06 * shore.get_noise_1d(x)
	if _stretch > 1.0:
		ragged = ragged / _stretch + 0.075 * shore.get_noise_1d(x / _stretch / 1.5 + 4000.0)
	return size * (0.75 + ragged) - bay_half * 0.75 * in_bay(x) \
		+ bay_half * 0.25 * (1.0 - smoothstep(0.0, 0.5, side))


## How deep the sea is `d` metres from the coast: shallows first, then it falls (in the bay
## almost at once) to a shelf where ships can lie and harbours stand, which goes down slowly to the open sea.
func depth_at(x: float, z: float, d: float) -> float:
	var bay := in_bay(x)
	var shallow := lerpf(10.0, 2.5, bay) + 3.0 * detail.get_noise_2d(x * 0.4, 900.0)
	var depth := 0.4 + 0.16 * minf(d, shallow) + maxf(d - shallow, 0.0) * lerpf(0.34, 0.7, bay)
	if depth > SHELF:
		var edge := shallow + (SHELF - 0.4 - 0.16 * shallow) / lerpf(0.34, 0.7, bay)
		depth = SHELF + (d - edge) * (DEEPEST - SHELF) / (0.24 * size) + 0.4 * detail.get_noise_2d(x * 0.5, z * 0.5)
	return clampf(depth, 0.4, DEEPEST)


## Height of the ground (m). Also sets `sea`, `on_crag`, `on_rubble` and `by_rock`.
func height_m(x: int, z: int) -> float:
	return _height(x, z, river_x(z), river_half(z), coast_z(x), rocks)


## Gets ready for the cells of one row of the region (height_in_row), faster than one place after another.
func begin_row(z: int) -> void:
	if _coast.is_empty():
		_coast.resize(size)
		for x: int in size:
			_coast[x] = coast_z(x)
	_river = river_x(z)
	_half = river_half(z)
	_row_rocks.clear()
	for rock: Rock in rocks:
		if absf(z - rock.at.y) <= rock.radius * 2.5:
			_row_rocks.append(rock)


func height_in_row(x: int, z: int) -> float:
	return _height(x, z, _river, _half, _coast[x], _row_rocks)


func _height(x: int, z: int, river: float, half: float, coast: float, near: Array[Rock]) -> float:
	var hill := 0.5 + 0.5 * hills.get_noise_2d(x, z)
	var h := 2.6 + 5.5 * pow(hill, 1.6) + 0.35 * detail.get_noise_2d(x, z)
	sea = 0.0
	on_crag = false
	on_rubble = false
	by_rock = false
	if not near.is_empty():
		h = _with_rocks(x, z, h, near)
	if crag_radius > 0.0:
		var far := Vector2(x, z).distance_to(crag) / crag_radius + 0.35 * detail.get_noise_2d(x + 300, z)
		if far < 1.0:
			on_crag = true
			# broad ledges
			h += snappedf(3.5 * (1.0 - smoothstep(0.2, 1.0, far)), 1.0)
	inland = coast - z
	if inland < 0.0:
		sea = -inland
		h = WATER_LEVEL_M - depth_at(x, z, sea)
	elif inland < 10.0:
		h = lerpf(WATER_LEVEL_M + 0.25, h, smoothstep(0.0, 10.0, inland))
	# river, with banks sloping down to it
	var d := absf(x - river)
	if inland > -2.0:
		if d < half:
			h = minf(h, WATER_LEVEL_M - 0.6 - 0.3 * (1.0 - d / half))
		elif d < half + 5.0:
			h = minf(h, lerpf(WATER_LEVEL_M + 0.25, h, (d - half) / 5.0))
	return h


## Where the settlers make their camp, or near it.
func camp() -> Vector2:
	return Vector2(size * 0.5, size * 0.55)


## A wood grows there (after asking about the height of the place).
func wooded(x: float, z: float) -> bool:
	if _wood_noise == null:
		_wood_noise = noise(world_seed + 2, 0.035, 3)
	return _wood_noise.get_noise_2d(x, z) > 0.12


## Ground higher than this is bare rock (m).
func rock_from() -> float:
	return 6.3


static func noise(p_seed: int, frequency: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = p_seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = frequency
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	return n
