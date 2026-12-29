class_name RegionPreview
extends TextureRect
## A small map of the region a seed gives (north up). The region is generated on a worker thread, so the
## screen stays smooth; when the seed changes meanwhile, the newest one is generated next.

## Maps of bigger regions than this are only sketched, a dot for every STEP metres: making the region would take too long.
const SKETCHED_FROM := 512
const STEP := 4

var _task := -1
## Seed, size, which land.
var _wanted := Vector3i.ZERO
var _running := Vector3i.ZERO
var _shown := Vector3i.ZERO
var _colors: Array[Color] = []
var _result: Image


func _ready() -> void:
	custom_minimum_size = Vector2(300, 300)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for id: StringName in RegionMap.TERRAIN_IDS:
		var def := DefDatabase.terrain(id)
		_colors.append(def.color if def else Color.MAGENTA)


func show_region(world_seed: int, region_size: int, land: StringName) -> void:
	_wanted = Vector3i(world_seed, region_size, maxi(GameSetup.LANDS.find(land), 0))


func is_current() -> bool:
	return _task < 0 and _shown == _wanted


func _process(_delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_shown = _running
		texture = ImageTexture.create_from_image(_result)
	if _task < 0 and _wanted != _shown:
		_running = _wanted
		_task = WorkerThreadPool.add_task(_generate.bind(_running))
	modulate.a = 1.0 if is_current() else 0.5


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _generate(what: Vector3i) -> void:
	var site := CoastSites.site_with(what.x, GameSetup.LANDS[what.z])
	if what.y > SKETCHED_FROM:
		_result = draw_shape(RegionShape.make(what.x, what.y, RegionShape.LATEST, site), what.y, _colors)
		return
	_result = draw_map(RegionGenerator.generate(what.x, what.y, RegionShape.LATEST, site), _colors)


static func draw_map(map: RegionMap, colors: Array[Color]) -> Image:
	var size := map.size
	var heights := map.heights
	var terrain := map.terrain
	var snow := Color("#eef2f4")
	var data := PackedByteArray()
	data.resize(size * size * 3)
	for z: int in size:
		for x: int in size:
			var i := z * size + x
			var depth := (heights[i] - map.water_level) * RegionMap.HEIGHT_STEP
			var light := 0.85 + clampf(depth * (0.05 if depth < 0.0 else 0.03), -0.5, 0.3)
			# slopes facing north-west are lighter, like on a drawn map
			light += clampf((heights[i] - heights[maxi(z - 1, 0) * size + maxi(x - 1, 0)]) * RegionMap.HEIGHT_STEP * 0.25, -0.2, 0.2)
			var c := colors[terrain[i]]
			if terrain[i] == RegionMap.ROCK and map.version >= 4 and heights[i] * RegionMap.HEIGHT_STEP > CoastShape.SNOW_FROM:
				c = snow
			data[i * 3] = clampi(roundi(c.r * light * 255.0), 0, 255)
			data[i * 3 + 1] = clampi(roundi(c.g * light * 255.0), 0, 255)
			data[i * 3 + 2] = clampi(roundi(c.b * light * 255.0), 0, 255)
	var leafy := Color("#2f6b34")
	var conifer := Color("#1f4a3a")
	for i: int in map.tree_cells.size():
		var at := map.tree_cells[i] * 3
		var shade := leafy if map.tree_kinds[i] == RegionMap.TREE_LEAFY else conifer
		data[at] = shade.r8
		data[at + 1] = shade.g8
		data[at + 2] = shade.b8
	return Image.create_from_data(size, size, false, Image.FORMAT_RGB8, data)


## The same drawing from the shape of the land alone.
static func draw_shape(shape: RegionShape, size: int, colors: Array[Color]) -> Image:
	@warning_ignore("integer_division")
	var n := size / STEP
	var image := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	var before := PackedFloat32Array()
	before.resize(n + 1)
	for j: int in n:
		var corner := 0.0
		for i: int in n:
			var x := i * STEP + 2
			var z := j * STEP + 2
			var top := shape.height_m(x, z)
			var depth := top - RegionShape.WATER_LEVEL_M
			var light := 0.85 + clampf(depth * (0.05 if depth < 0.0 else 0.03), -0.5, 0.3)
			var over := before[i + 1]
			if i and j:
				light += clampf((top - corner) * 0.12, -0.2, 0.2)
			corner = over
			before[i + 1] = top
			var c := colors[RegionMap.MEADOW]
			if depth < 0.0:
				c = colors[RegionMap.WATER]
			elif top > CoastShape.SNOW_FROM:
				c = Color("#eef2f4")
			elif top > shape.rock_from():
				c = colors[RegionMap.ROCK]
			elif shape.inland < 5.0 and depth < 2.5:
				c = colors[RegionMap.SAND]
			elif shape.wooded(x, z):
				c = Color("#2f6b34") if RegionGenerator.hash01(shape.world_seed, x, z) < 0.7 else Color("#1f4a3a")
			image.set_pixel(i, j, Color(c.r * light, c.g * light, c.b * light))
	return image
