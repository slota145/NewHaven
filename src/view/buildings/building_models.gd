class_name BuildingModels
extends RefCounted
## Voxel models of buildings: measures they share, and where to find each. Dwelling houses are in HouseModels,
## workshops and stores in WorkshopModels, the quarry in QuarryModels, the shipyard in ShipyardModels, fields in FieldNode.
## Work can be watched (decision D22): a building may have a yard in front with work stations, be a shed
## without walls, or be opened: then it is drawn in parts, so the view can take away the roof and the walls
## between the camera and the furnished inside.
## Local space: x across the width, z across the depth, the door faces +z, y = 0 is the floor level.

const SAIL_LENGTH := 3.3
const STONE := Color("#88837c", 0.0)
## Height of the floor above the building's level.
const FLOOR_Y := 0.25
const INSET := 0.45
const WALL := 0.18
## Vertex alpha for terrain.gdshader: outside (snow lands on top) and under a roof (no snow).
const INSIDE := 0.25
## Order of the walls in parts(): the direction each one faces.
const WALL_DIRS: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
const BED_LENGTH := 1.8


## The walled (or roofed) part of the footprint: x and z from position to end; the yard is in front of it,
## and some have a strip of ground at the right side too.
static func covered(def: BuildingDef) -> Rect2:
	var half := Vector2(def.footprint) * 0.5
	return Rect2(-half.x + INSET, -half.y + INSET, half.x * 2.0 - INSET * 2.0 - def.side, half.y * 2.0 - INSET * 2.0 - def.yard)


## The whole building as one mesh.
## alpha: vertex alpha for the see-through placing preview; below 0 = the normal look.
static func build(def: BuildingDef, b: Building, progress: float, alpha := -1.0) -> ArrayMesh:
	if b.done:
		return finished(def, b, true, alpha)
	if def.pit:
		return QuarryModels.site(def, b, progress)
	if def.slip:
		return ShipyardModels.site(b, progress)
	return HouseModels.site(def, b, progress) if HouseModels.is_house(def) else WorkshopModels.site(def, b, progress)


## detail = false: the simple form for the distance.
static func finished(def: BuildingDef, b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	if def.pit:
		return QuarryModels.finished(def, b, detail, alpha)
	if def.slip:
		return ShipyardModels.finished(b, detail, alpha)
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
	if def.slip:
		return ShipyardModels.chimney_top()
	return HouseModels.chimney_top(def) if HouseModels.is_house(def) else WorkshopModels.chimney_top(def)


# --- pieces ------------------------------------------------------------------------------------------------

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


static func _table(def: BuildingDef) -> Vector2:
	var r := covered(def)
	return Vector2(r.get_center().x - 0.45, r.position.y + WALL + BED_LENGTH + (r.size.y - WALL * 2.0 - BED_LENGTH) * 0.55)
