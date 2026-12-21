class_name BuildingModels
extends RefCounted
## Placeholder voxel models of buildings until the MagicaVoxel ones (M-art): a stone foundation that levels
## the ground, timber-framed walls, a stepped gable roof, a door, windows and a chimney, in the colours of
## the concepts. A construction site shows the foundation, wooden posts and walls growing with progress.
## Local space: x across the width, z across the depth, the door faces +z, y = 0 is the floor level.

const STONE := Color("#88837c")
const BEAM := Color("#5a3a22")
const POST := Color("#9c6e45")
const DOOR := Color("#3b2415")
const WINDOW := Color("#26345c")
const SCAFFOLD := Color("#c09062")


## alpha: vertex alpha (0 for the terrain shader = not alive; 1 for the see-through placing preview).
static func build(def: BuildingDef, b: Building, progress: float, alpha := 0.0) -> ArrayMesh:
	var m := MeshBuilder.new()
	var w := float(def.footprint.x)
	var d := float(def.footprint.y)
	var hw := w * 0.5
	var hd := d * 0.5
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	# foundation
	m.box(Vector3(-hw + 0.05, drop, -hd + 0.05), Vector3(hw - 0.05, 0.25, hd - 0.05), STONE)
	var inset := 0.45
	var x0 := -hw + inset
	var x1 := hw - inset
	var z0 := -hd + inset
	var z1 := hd - inset
	var h := def.wall_height
	if not b.done:
		_site(m, def, x0, x1, z0, z1, h, progress)
		return _finish(m, alpha)
	# walls with a timber frame
	m.box(Vector3(x0, 0.25, z0), Vector3(x1, 0.25 + h, z1), def.wall_color)
	for c: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x0, z1), Vector2(x1, z1)]:
		m.box(Vector3(c.x - 0.15, 0.25, c.y - 0.15), Vector3(c.x + 0.15, 0.25 + h, c.y + 0.15), BEAM)
	for y: float in [0.25 + h * 0.5, 0.25 + h - 0.1]:
		m.box(Vector3(x0 - 0.05, y - 0.1, z0 - 0.05), Vector3(x1 + 0.05, y + 0.1, z1 + 0.05), BEAM)
	# door and windows
	m.box(Vector3(-0.5, 0.25, z1 - 0.05), Vector3(0.5, 2.05, z1 + 0.08), DOOR)
	var wy := 0.25 + h * 0.55
	for wx: float in [x0 + (x1 - x0) * 0.22, x1 - (x1 - x0) * 0.22]:
		for wz: float in [z0, z1]:
			var out := 0.08 if wz == z1 else -0.08
			m.box(Vector3(wx - 0.35, wy, minf(wz, wz + out)), Vector3(wx + 0.35, wy + 0.7, maxf(wz, wz + out)), WINDOW)
	# stepped gable roof along the longer side
	var top := 0.25 + h
	var along_x := (x1 - x0) >= (z1 - z0)
	var span := (z1 - z0) if along_x else (x1 - x0)
	var length := (x1 - x0) if along_x else (z1 - z0)
	var layers := 6
	var roof_h := span * 0.55
	for i: int in layers:
		var half := (span * 0.5 + 0.45) * (1.0 - float(i) / layers)
		var y0 := top + roof_h * i / layers
		var y1 := top + roof_h * (i + 1) / layers
		var shade := 1.0 - 0.05 * (i % 2)
		var col := Color(def.roof_color.r * shade, def.roof_color.g * shade, def.roof_color.b * shade, 0.0)
		var hl := length * 0.5 + 0.35
		if along_x:
			m.box(Vector3(-hl, y0, -half), Vector3(hl, y1, half), col)
		else:
			m.box(Vector3(-half, y0, -hl), Vector3(half, y1, hl), col)
	if def.chimney:
		var cx := (x1 - 0.9) if along_x else 0.6
		var cz := 0.6 if along_x else (z0 + 0.9)
		m.box(Vector3(cx - 0.3, top, cz - 0.3), Vector3(cx + 0.3, top + roof_h + 0.6, cz + 0.3), STONE)
	return _finish(m, alpha)


## Buildings are not alive: alpha 0 keeps the seasons' colours off them (only snow lands on top).
static func _finish(m: MeshBuilder, alpha: float) -> ArrayMesh:
	for i: int in m.colors.size():
		m.colors[i].a = alpha
	return m.build()


static func _site(m: MeshBuilder, def: BuildingDef, x0: float, x1: float, z0: float, z1: float, h: float,
		progress: float) -> void:
	var post_h := h * clampf(progress * 1.6, 0.15, 1.0)
	for c: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x0, z1), Vector2(x1, z1)]:
		m.box(Vector3(c.x - 0.15, 0.25, c.y - 0.15), Vector3(c.x + 0.15, 0.25 + post_h, c.y + 0.15), POST)
	var wall_h := h * clampf((progress - 0.25) / 0.75, 0.0, 1.0)
	if wall_h > 0.05:
		var c := def.wall_color.lerp(SCAFFOLD, 0.35)
		m.box(Vector3(x0 + 0.1, 0.25, z0 + 0.1), Vector3(x1 - 0.1, 0.25 + wall_h, z1 - 0.1), c)
	# scaffolding planks along the front and back
	var y := 0.25 + minf(post_h, maxf(wall_h, 1.0))
	for z: float in [z0 - 0.4, z1 + 0.4]:
		m.box(Vector3(x0 - 0.3, y - 0.08, z - 0.25), Vector3(x1 + 0.3, y + 0.08, z + 0.25), SCAFFOLD)
