class_name WideChart
extends RefCounted
## The parchment beyond the land around the region (LandChart): what explorers have seen, drawn square by square on a worker
## thread as the mist lifts. The same numbers, only coarser. Places are in metres of the region.

const STEP := 8.0
const SIDE := 64
const TILE := STEP * SIDE
## Drawn things are needed from this level of LandChart on; a nearer view uses the first ones.
const FIRST_LEVEL := 2
## Squares of the mist in one of these.
const CELLS := 16
## A river is drawn a little wider than it is, or it would be lost between two points.
const WIDER := 2.5

var rect: Rect2
var cols: int
var rows: int
## Drawn, but not on the picture yet: [square, Image].
var ready: Array[Array] = []
## Per level of LandChart (the first ones empty).
var stamps: Array[PackedFloat32Array] = []

var _land: WideLand
var _seed: int
var _have: Dictionary[Vector2i, bool] = {}
var _next: Array[Vector2i] = []
var _found: Dictionary[Vector2i, Array] = {}


func _init(map: RegionMap) -> void:
	_seed = map.world_seed
	_land = WideLand.new(map.world_seed, map.size, map.version, map.site)
	cols = ceili(_land.rect.size.x / TILE)
	rows = ceili(_land.rect.size.y / TILE)
	rect = Rect2(_land.rect.position, Vector2(cols, rows) * TILE)
	for level: int in LandChart.LEVELS:
		stamps.append(PackedFloat32Array())


## Squares that can be seen now and are not drawn yet. True = there are some, and draw() has something to do.
func wants(seen: PackedByteArray) -> bool:
	_next.clear()
	for row: int in rows:
		for col: int in cols:
			var tile := Vector2i(col, row)
			if not _have.has(tile) and _touched(seen, tile):
				_next.append(tile)
	return not _next.is_empty()


func _touched(seen: PackedByteArray, tile: Vector2i) -> bool:
	var from := maxi(tile.x * CELLS - 1, 0)
	var to := mini(tile.x * CELLS + CELLS + 1, WideLand.COLS)
	for y: int in range(maxi(tile.y * CELLS - 1, 0), mini(tile.y * CELLS + CELLS + 1, WideLand.ROWS)):
		var line := seen.slice(y * WideLand.COLS + from, y * WideLand.COLS + to)
		if line.count(0) < line.size():
			return true
	return false


## On the worker thread.
func draw() -> void:
	for tile: Vector2i in _next:
		_have[tile] = true
		_draw_tile(tile)
	for level: int in range(FIRST_LEVEL, LandChart.LEVELS):
		var all := PackedFloat32Array()
		for tile: Vector2i in _found:
			all.append_array(_found[tile][level - FIRST_LEVEL])
		stamps[level] = LandChart._sorted(all, rect.position.y)


func _draw_tile(tile: Vector2i) -> void:
	var from := rect.position + Vector2(tile) * TILE
	var data := PackedFloat32Array()
	data.resize(SIDE * SIDE * 4)
	for row: int in SIDE:
		for col: int in SIDE:
			_land.look(from + (Vector2(col, row) + Vector2(0.5, 0.5)) * STEP)
			var i := (row * SIDE + col) * 4
			data[i] = _land.inland
			data[i + 1] = _land.fresh - WIDER if _land.fresh > 0.0 else -3.0
			data[i + 2] = _land.height
			data[i + 3] = _land.wood
	var image := Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBAF, data.to_byte_array())
	var sets: Array[PackedFloat32Array] = []
	for level: int in range(FIRST_LEVEL, LandChart.LEVELS):
		sets.append(_plant(image, from, LandChart.FINEST * pow(2.0, level)))
	_found[tile] = sets
	image.convert(Image.FORMAT_RGBAH)
	ready.append([tile, image])


func _plant(image: Image, from: Vector2, metre: float) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	for mountains: bool in [true, false]:
		var across := (74.0 if mountains else 19.0) * metre
		var down := (46.0 if mountains else 16.0) * metre
		for row: int in range(floori((from.y - rect.position.y) / down) - 1, ceili((from.y - rect.position.y + TILE) / down)):
			for col: int in range(floori((from.x - rect.position.x) / across) - 1, ceili((from.x - rect.position.x + TILE) / across)):
				var n := row * 1000 + col + (500000 if mountains else 0) + 7000000
				var place := rect.position + Vector2((col + 0.5 * (row % 2) + 0.5 * LandChart._dice(_seed, n, 31)) * across, (row + 0.5 * LandChart._dice(_seed, n, 32)) * down)
				var cell := Vector2i(((place - from) / STEP).floor())
				if cell.x < 0 or cell.y < 0 or cell.x >= SIDE or cell.y >= SIDE or _land.near_home(place) < 80.0:
					continue
				var here := image.get_pixelv(cell)
				LandChart._stand(found, here, place, n, metre, mountains, here.a > 0.12, _seed)
	return found
