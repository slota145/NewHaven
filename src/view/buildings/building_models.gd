class_name BuildingModels
extends RefCounted
## Voxel models of buildings: measures they share, and where to find each. Dwelling houses are in HouseModels,
## workshops and stores in WorkshopModels, fields in FieldNode. Only the quarry is still drawn here.
## Work can be watched (decision D22): a building may have a yard in front with work stations, be a shed
## without walls, or be opened: then it is drawn in parts, so the view can take away the roof and the walls
## between the camera and the furnished inside.
## Local space: x across the width, z across the depth, the door faces +z, y = 0 is the floor level.

const SAIL_LENGTH := 3.3
const STONE := Color("#88837c")
const BEAM := Color("#5a3a22")
const POST := Color("#9c6e45")
const SCAFFOLD := Color("#c09062")
## Height of the floor above the building's level.
const FLOOR_Y := 0.25
const INSET := 0.45
const WALL := 0.18
## Vertex alpha for terrain.gdshader: outside (snow lands on top) and under a roof (no snow).
const OUTSIDE := 0.0
const INSIDE := 0.25
## Order of the walls in parts(): the direction each one faces.
const WALL_DIRS: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
const BED_LENGTH := 1.8


## The walled (or roofed) part of the footprint: x and z from position to end; the yard is in front of it.
static func covered(def: BuildingDef) -> Rect2:
	var half := Vector2(def.footprint) * 0.5
	return Rect2(-half.x + INSET, -half.y + INSET, half.x * 2.0 - INSET * 2.0, half.y * 2.0 - INSET * 2.0 - def.yard)


## The whole building as one mesh.
## alpha: vertex alpha for the see-through placing preview; below 0 = the normal look.
static func build(def: BuildingDef, b: Building, progress: float, alpha := -1.0) -> ArrayMesh:
	if has_far_form(def):
		if b.done:
			return finished(def, b, true, alpha)
		return HouseModels.site(def, b, progress) if HouseModels.is_house(def) else WorkshopModels.site(def, b, progress)
	var m := MeshBuilder.new()
	_pit(m, def, b, progress if not b.done else 1.0)
	_mark(m, 0, alpha if alpha >= 0.0 else OUTSIDE)
	return m.build()


## Whether the building has a simple form for the distance (see finished()).
static func has_far_form(def: BuildingDef) -> bool:
	return HouseModels.is_house(def) or WorkshopModels.is_workshop(def)


static func finished(def: BuildingDef, b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	return HouseModels.finished(def, b, detail, alpha) if HouseModels.is_house(def) else WorkshopModels.finished(def, b, detail, alpha)


## The building in pieces, for looking inside: {"base": ground, floor, furniture and the stone base of the walls,
## "walls": one mesh per WALL_DIRS (none for a shed), "roof"}.
static func parts(def: BuildingDef, b: Building) -> Dictionary:
	return HouseModels.parts(def, b) if HouseModels.is_house(def) else WorkshopModels.parts(def, b)


## Where people of a house are: in their beds (lying, head to the back wall) or around the table.
## Returns x, z and the direction they look in (radians).
static func bed(def: BuildingDef, index: int) -> Vector3:
	var r := covered(def)
	var beds := bed_count(def)
	var pitch := r.size.x / beds
	return Vector3(r.position.x + pitch * (index % beds + 0.5), r.position.y + WALL + BED_LENGTH, 0.0)


static func seat(def: BuildingDef, index: int) -> Vector3:
	var t := _table(def)
	var side := 1.0 if index % 2 == 0 else -1.0
	@warning_ignore("integer_division")
	var along := ((index / 2) % 3 - 1) * 0.55
	return Vector3(t.x + along, t.y + side * 0.75, PI if side > 0.0 else 0.0)


static func bed_count(def: BuildingDef) -> int:
	var n := 0
	for places: int in def.dwellings:
		n += places
	return maxi(n, 1)


static func hearth(def: BuildingDef) -> Vector3:
	if WorkshopModels.is_workshop(def):
		return WorkshopModels.hearth(def)
	var r := covered(def)
	return Vector3(r.end.x - 0.55, FLOOR_Y, clampf(0.6, r.position.y + 0.6, r.end.y - 0.6))


## Where smoke comes out.
static func chimney_top(def: BuildingDef) -> Vector3:
	return HouseModels.chimney_top(def) if HouseModels.is_house(def) else WorkshopModels.chimney_top(def)


# --- pieces ------------------------------------------------------------------------------------------------

## Sets the vertex alpha of everything added since `from`.
static func _mark(m: MeshBuilder, from: int, alpha: float) -> void:
	for i: int in range(from, m.colors.size()):
		m.colors[i].a = alpha


static func _foundation(m: MeshBuilder, def: BuildingDef, b: Building) -> void:
	var half := Vector2(def.footprint) * 0.5
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	m.box(Vector3(-half.x + 0.05, drop, -half.y + 0.05), Vector3(half.x - 0.05, FLOOR_Y, half.y - 0.05), STONE)


## The space a wall fills, as x and z.
static func _wall_box(def: BuildingDef, wall: int) -> Rect2:
	var r := covered(def)
	match wall:
		0:
			return Rect2(r.end.x - WALL, r.position.y, WALL, r.size.y)
		1:
			return Rect2(r.position.x, r.position.y, WALL, r.size.y)
		2:
			return Rect2(r.position.x, r.end.y - WALL, r.size.x, WALL)
	return Rect2(r.position.x, r.position.y, r.size.x, WALL)


## A quarry: ledges of rock at the back and on one side, cut blocks, a hoist and a stonecutter's bench.
static func _pit(m: MeshBuilder, def: BuildingDef, b: Building, progress: float) -> void:
	_foundation(m, def, b)
	var half := Vector2(def.footprint) * 0.5 - Vector2(0.1, 0.1)
	# ledges of big blocks; the building time cuts them out from the front
	for row: int in 3:
		var z := -half.y + row * 0.85
		var tall := 2.5 - row * 0.8
		var x := -half.x
		var i := 0
		while x < half.x - 0.05:
			var r := RegionGenerator.hash01(51, i, row)
			var w := minf(0.7 + 0.7 * r, half.x - x)
			var h := tall + 0.5 * (RegionGenerator.hash01(52, i, row) - 0.5)
			m.box(Vector3(x, FLOOR_Y, z), Vector3(x + w, FLOOR_Y + h, z + 0.87), _stone(0.85 + 0.25 * r))
			x += w
			i += 1
	for i: int in 4:
		var r := RegionGenerator.hash01(53, i, 0)
		var z := -half.y + 2.55 + i * 0.95
		m.box(Vector3(half.x - 0.7 - 0.5 * r, FLOOR_Y, z), Vector3(half.x, FLOOR_Y + 1.5 - i * 0.33, z + 0.95), _stone(0.85 + 0.25 * r))
	# rubble
	for i: int in 9:
		var p := Vector2(RegionGenerator.hash01(54, i, 0) - 0.5, RegionGenerator.hash01(54, i, 1)) * Vector2(6.0, 1.6) + Vector2(-0.3, -1.5)
		var s := 0.08 + 0.12 * RegionGenerator.hash01(54, i, 2)
		m.box(Vector3(p.x - s, FLOOR_Y, p.y - s), Vector3(p.x + s, FLOOR_Y + s * 1.4, p.y + s), _stone(1.0))
	if progress < 1.0:
		for x: float in [-half.x + 0.2, half.x - 0.2]:
			m.box(Vector3(x - 0.1, FLOOR_Y, half.y - 0.3), Vector3(x + 0.1, FLOOR_Y + 1.0 + progress, half.y - 0.1), POST)
		return
	# cut blocks waiting
	for row: int in 2:
		for i: int in 3 - row:
			for k: int in 2 - row:
				var at := Vector3(0.6 + i * 0.85 + row * 0.42, FLOOR_Y + row * 0.5, 2.0 + k * 0.7 + row * 0.35)
				var c := Color("#b0aba2") if (i + k + row) % 2 else Color("#c2bdb3")
				m.box(at, at + Vector3(0.78, 0.48, 0.62), c)
	# the stonecutter's bench with a block on it
	m.box(Vector3(-2.9, FLOOR_Y, 1.05), Vector3(-1.7, 0.95, 1.65), BEAM)
	m.box(Vector3(-2.65, 0.95, 1.12), Vector3(-1.95, 1.25, 1.58), Color("#c2bdb3"))
	# a hoist: a mast with an arm, a rope and a block hanging over the pit
	m.box(Vector3(-0.75, FLOOR_Y, 0.55), Vector3(-0.5, 4.0, 0.8), BEAM)
	m.box(Vector3(-0.72, 3.5, -1.9), Vector3(-0.53, 3.7, 1.7), POST, true)
	m.box(Vector3(-0.9, 3.3, 1.2), Vector3(-0.35, 3.75, 1.7), _stone(0.8), true)
	m.box(Vector3(-0.65, 2.3, -1.75), Vector3(-0.6, 3.5, -1.7), SCAFFOLD, true)
	m.box(Vector3(-0.95, 1.85, -1.95), Vector3(-0.3, 2.3, -1.5), Color("#c2bdb3"), true)


static func _stone(shade: float) -> Color:
	return Color(STONE.r * shade, STONE.g * shade, STONE.b * shade)


static func _table(def: BuildingDef) -> Vector2:
	var r := covered(def)
	return Vector2(r.get_center().x - 0.45, r.position.y + WALL + BED_LENGTH + (r.size.y - WALL * 2.0 - BED_LENGTH) * 0.55)
