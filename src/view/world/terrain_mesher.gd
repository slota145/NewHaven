class_name TerrainMesher
extends RefCounted
## Builds the meshes of one chunk of a region: ground (cell tops as terraces, sides where a neighbour is
## lower, a skirt at the region edge against gaps) and the surface of the water (coloured by its shader). Each 1 m cell is one quad on top; the 10 cm voxel look comes from the terrain shader.

const EARTH := Color("#6e4a2c")
const CLIFF := Color("#77726b")
const BED := Color("#c49a64")
## Surface of the water (m).
const WATER_Y := RegionShape.WATER_LEVEL_M - 0.1
## Bottom of the region block (metres).
const BOTTOM := -12.0
const NEIGHBOURS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## colors / vegetation: per terrain kind (RegionMap.TERRAIN_IDS order).
## Returns {"ground": MeshBuilder, "water": MeshBuilder}.
static func build_chunk(map: RegionMap, x0: int, z0: int, n: int, colors: Array[Color],
		vegetation: PackedFloat32Array) -> Dictionary:
	var ground := MeshBuilder.new()
	var water := MeshBuilder.new()
	var step := RegionMap.HEIGHT_STEP
	for z: int in range(z0, mini(z0 + n, map.size)):
		for x: int in range(x0, mini(x0 + n, map.size)):
			var kind := map.terrain_at(x, z)
			var top := map.height(x, z) * step
			var jitter := 0.95 + 0.1 * RegionGenerator.hash01(map.world_seed + 99, x, z)
			var base := colors[kind]
			if kind == RegionMap.WATER:
				base = BED
			var c := Color(base.r * jitter, base.g * jitter, base.b * jitter, vegetation[kind])
			ground.quad(Vector3(x, top, z), Vector3(x + 1, top, z), Vector3(x + 1, top, z + 1), Vector3(x, top, z + 1), Vector3.UP, c)
			for d: Vector2i in NEIGHBOURS:
				var nx := x + d.x
				var nz := z + d.y
				var low := BOTTOM if not map.in_bounds(nx, nz) else map.height(nx, nz) * step
				if low < top:
					_side(ground, x, z, d, low, top, base, side_color(kind))
			if kind == RegionMap.WATER:
				water.quad(Vector3(x, WATER_Y, z), Vector3(x + 1, WATER_Y, z), Vector3(x + 1, WATER_Y, z + 1),
					Vector3(x, WATER_Y, z + 1), Vector3.UP, Color.WHITE)
	return {"ground": ground, "water": water}


## A vertical face on the d side of cell (x, z) from low to top: a strip of the top colour, then earth (or bare rock).
static func _side(b: MeshBuilder, x: int, z: int, d: Vector2i, low: float, top: float, top_color: Color,
		below: Color) -> void:
	var strip := maxf(low, top - 0.25)
	var grass := Color(top_color.r * 0.8, top_color.g * 0.8, top_color.b * 0.8, 0.0)
	_side_quad(b, x, z, d, strip, top, grass)
	if strip > low:
		_side_quad(b, x, z, d, low, strip, below)


static func _side_quad(b: MeshBuilder, x: int, z: int, d: Vector2i, y0: float, y1: float, color: Color) -> void:
	var normal := Vector3(d.x, 0, d.y)
	if d.x != 0:
		var fx := x + (1 if d.x > 0 else 0)
		b.quad(Vector3(fx, y0, z), Vector3(fx, y0, z + 1), Vector3(fx, y1, z + 1), Vector3(fx, y1, z), normal, color)
	else:
		var fz := z + (1 if d.y > 0 else 0)
		b.quad(Vector3(x, y0, fz), Vector3(x + 1, y0, fz), Vector3(x + 1, y1, fz), Vector3(x, y1, fz), normal, color)


## Colour of the ground's side under the top layer.
static func side_color(kind: int) -> Color:
	var c := CLIFF if kind == RegionMap.ROCK else EARTH
	return Color(c.r * 0.9, c.g * 0.9, c.b * 0.9, 0.0)
