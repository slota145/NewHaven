class_name RegionPreview
extends TextureRect
## A small map of the region a seed gives (north up). The region is generated on a worker thread, so the
## screen stays smooth; when the seed changes meanwhile, the newest one is generated next.

var _task := -1
var _wanted := Vector2i.ZERO
var _running := Vector2i.ZERO
var _shown := Vector2i.ZERO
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


func show_region(world_seed: int, region_size: int) -> void:
	_wanted = Vector2i(world_seed, region_size)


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
		_task = WorkerThreadPool.add_task(_generate.bind(_running.x, _running.y))
	modulate.a = 1.0 if is_current() else 0.5


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _generate(world_seed: int, region_size: int) -> void:
	_result = draw_map(RegionGenerator.generate(world_seed, region_size), _colors)


static func draw_map(map: RegionMap, colors: Array[Color]) -> Image:
	var image := Image.create_empty(map.size, map.size, false, Image.FORMAT_RGB8)
	for z: int in map.size:
		for x: int in map.size:
			var kind := map.terrain_at(x, z)
			var depth := map.height_m(x, z) - map.water_level_m()
			var light := 0.85 + clampf(depth * (0.05 if depth < 0.0 else 0.03), -0.5, 0.3)
			# slopes facing north-west are lighter, like on a drawn map
			light += clampf((map.height_m(x, z) - map.height_m(x - 1, z - 1)) * 0.25, -0.2, 0.2)
			var c := colors[kind]
			image.set_pixel(x, z, Color(c.r * light, c.g * light, c.b * light))
	for i: int in map.tree_cells.size():
		var cell := map.tree_cells[i]
		var shade := Color("#2f6b34") if map.tree_kinds[i] == RegionMap.TREE_LEAFY else Color("#1f4a3a")
		@warning_ignore("integer_division")
		image.set_pixel(cell % map.size, cell / map.size, shade)
	return image
