class_name TerrainMesher
extends RefCounted
## Builds the meshes of one chunk of a region: ground (cell tops as terraces, sides where a neighbour is
## lower, a skirt at the region edge so it looks like a diorama) and water (colour by depth, foam at the
## shore). Each 1 m cell is one quad on top; the 10 cm voxel look comes from the terrain shader.

const EARTH := Color("#6e4a2c")
const SHALLOW := Color("#8fd3d0")
const MID := Color("#4fb3bf")
const DEEP := Color("#1f5d73")
const FOAM := Color("#d7f0ee")
## Bottom of the region block (metres).
const BOTTOM := -1.5
const NEIGHBOURS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## colors / vegetation: per terrain kind (RegionMap.TERRAIN_IDS order).
## Returns {"ground": MeshBuilder, "water": MeshBuilder}.
static func build_chunk(map: RegionMap, x0: int, z0: int, n: int, colors: Array[Color],
		vegetation: PackedFloat32Array) -> Dictionary:
	var ground := MeshBuilder.new()
	var water := MeshBuilder.new()
	var step := RegionMap.HEIGHT_STEP
	var water_y := map.water_level_m() - 0.1
	for z: int in range(z0, mini(z0 + n, map.size)):
		for x: int in range(x0, mini(x0 + n, map.size)):
			var kind := map.terrain_at(x, z)
			var top := map.height(x, z) * step
			var jitter := 0.95 + 0.1 * RegionGenerator.hash01(map.world_seed + 99, x, z)
			var base := colors[kind]
			if kind == RegionMap.WATER:
				base = Color("#c49a64")  # sea and river bed
			var c := Color(base.r * jitter, base.g * jitter, base.b * jitter, vegetation[kind])
			ground.quad(Vector3(x, top, z), Vector3(x + 1, top, z), Vector3(x + 1, top, z + 1), Vector3(x, top, z + 1), Vector3.UP, c)
			for d: Vector2i in NEIGHBOURS:
				var nx := x + d.x
				var nz := z + d.y
				var low := BOTTOM if not map.in_bounds(nx, nz) else map.height(nx, nz) * step
				if low < top:
					_side(ground, x, z, d, low, top, base)
			if kind == RegionMap.WATER:
				_water_cell(map, water, x, z, water_y)
	return {"ground": ground, "water": water}


## A vertical face on the d side of cell (x, z) from low to top: a strip of the top colour, then earth.
static func _side(b: MeshBuilder, x: int, z: int, d: Vector2i, low: float, top: float, top_color: Color) -> void:
	var strip := maxf(low, top - 0.25)
	var grass := Color(top_color.r * 0.8, top_color.g * 0.8, top_color.b * 0.8, 0.0)
	var earth := Color(EARTH.r * 0.9, EARTH.g * 0.9, EARTH.b * 0.9, 0.0)
	_side_quad(b, x, z, d, strip, top, grass)
	if strip > low:
		_side_quad(b, x, z, d, low, strip, earth)


static func _side_quad(b: MeshBuilder, x: int, z: int, d: Vector2i, y0: float, y1: float, color: Color) -> void:
	var normal := Vector3(d.x, 0, d.y)
	if d.x != 0:
		var fx := x + (1 if d.x > 0 else 0)
		b.quad(Vector3(fx, y0, z), Vector3(fx, y0, z + 1), Vector3(fx, y1, z + 1), Vector3(fx, y1, z), normal, color)
	else:
		var fz := z + (1 if d.y > 0 else 0)
		b.quad(Vector3(x, y0, fz), Vector3(x + 1, y0, fz), Vector3(x + 1, y1, fz), Vector3(x, y1, fz), normal, color)


static func _water_cell(map: RegionMap, b: MeshBuilder, x: int, z: int, y: float) -> void:
	var depth := map.water_level_m() - map.height(x, z) * RegionMap.HEIGHT_STEP
	var t := clampf(depth / 2.5, 0.0, 1.0)
	var c := SHALLOW.lerp(MID, clampf(t * 2.0, 0.0, 1.0)).lerp(DEEP, clampf(t * 2.0 - 1.0, 0.0, 1.0))
	var shore := false
	for d: Vector2i in NEIGHBOURS:
		if map.in_bounds(x + d.x, z + d.y) and not map.is_water(x + d.x, z + d.y):
			shore = true
	if shore:
		c = c.lerp(FOAM, 0.45)
	c.a = t
	b.quad(Vector3(x, y, z), Vector3(x + 1, y, z), Vector3(x + 1, y, z + 1), Vector3(x, y, z + 1), Vector3.UP, c)
	# the water's cut face at the region edge
	for d: Vector2i in NEIGHBOURS:
		if not map.in_bounds(x + d.x, z + d.y):
			var edge := Color(DEEP.r, DEEP.g, DEEP.b, 1.0)
			_side_quad(b, x, z, d, map.height(x, z) * RegionMap.HEIGHT_STEP, y, edge)
