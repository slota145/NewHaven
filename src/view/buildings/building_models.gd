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
const MIRROR := Transform3D(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3.ZERO)

## Mirror images of the shared meshes.
static var _mirrors: Dictionary[ArrayMesh, ArrayMesh] = {}


## The walled (or roofed) part of the footprint: x and z from position to end; the yard is in front of it,
## and some have a strip of ground at the right side too.
static func covered(def: BuildingDef) -> Rect2:
	if TownModels.has(def):
		return TownModels.RECT
	var half := Vector2(def.plot()) * 0.5
	return Rect2(-half.x + INSET, -half.y + INSET, half.x * 2.0 - INSET * 2.0 - def.side, half.y * 2.0 - INSET * 2.0 - def.yard)


## Where 0 of its model stands in the world. A mirrored building has mirrored meshes, never a mirrored transform.
static func place(b: Building) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, b.rotation * PI * 0.5), Vector3(b.middle().x, b.base_height * RegionMap.HEIGHT_STEP, b.middle().y))


## The same place in the building itself or in its mirror image.
static func at(b: Building, p: Vector3) -> Vector3:
	return Vector3(-p.x, p.y, p.z) if b.flip else p


## Where a thing of the building is in the world; the thing itself is not mirrored.
static func within(b: Building, t: Transform3D) -> Transform3D:
	return place(b) * (MIRROR * t * MIRROR if b.flip else t)


## Left and right swapped.
static func mirrored(mesh: ArrayMesh, keep := true) -> ArrayMesh:
	if _mirrors.has(mesh):
		return _mirrors[mesh]
	var out := ArrayMesh.new()
	if mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		points = MIRROR * points
		normals = MIRROR * normals
		for i: int in range(0, order.size(), 3):  # the faces keep their order: see-through ones are drawn in it
			var other := order[i + 1]
			order[i + 1] = order[i + 2]
			order[i + 2] = other
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = order
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if keep:
		if _mirrors.size() >= HouseModels.KEPT:
			_mirrors.clear()
		_mirrors[mesh] = out
	return out


## Only what is added to an older building, while it grows (1 = as it will be); alpha as in build().
static func annex(def: BuildingDef, b: Building, progress: float, alpha := -1.0) -> ArrayMesh:
	var mesh := AnnexModels.alone(def, b, progress, alpha)
	return mirrored(mesh, false) if b.flip else mesh


## The whole building as one mesh.
## alpha: vertex alpha for the see-through placing preview; below 0 = the normal look.
static func build(def: BuildingDef, b: Building, progress: float, alpha := -1.0) -> ArrayMesh:
	if b.done:
		return finished(def, b, true, alpha)
	return mirrored(_site(def, b, progress), false) if b.flip else _site(def, b, progress)


static func _site(def: BuildingDef, b: Building, progress: float) -> ArrayMesh:
	if def.pit:
		return QuarryModels.site(def, b, progress)
	if def.slip:
		return ShipyardModels.site(b, progress)
	if DockModels.has(def):
		return DockModels.site(def, b, progress)
	if FishMarketModels.has(def):
		return FishMarketModels.site(b, progress)
	if HarbourOfficeModels.has(def):
		return HarbourOfficeModels.site(b, progress)
	if WatchHouseModels.has(def):
		return WatchHouseModels.site(b, progress)
	if BatteryModels.has(def):
		return BatteryModels.site(b, progress)
	if KeepModels.has(def):
		return KeepModels.site(b, progress)
	if CastleHouseModels.has(def):
		return CastleHouseModels.site(def, b, progress)
	if ArmouryModels.has(def):
		return ArmouryModels.site(b, progress)
	if CourtyardModels.has(def):
		return CourtyardModels.site(def, b, progress)
	return HouseModels.site(def, b, progress) if HouseModels.is_house(def) else WorkshopModels.site(def, b, progress)


## detail = false: the simple form for the distance.
static func finished(def: BuildingDef, b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	return mirrored(_finished(def, b, detail, alpha)) if b.flip else _finished(def, b, detail, alpha)


static func _finished(def: BuildingDef, b: Building, detail: bool, alpha: float) -> ArrayMesh:
	if def.pit:
		return QuarryModels.finished(def, b, detail, alpha)
	if def.slip:
		return ShipyardModels.finished(b, detail, alpha)
	if DockModels.has(def):
		return DockModels.finished(def, b, detail, alpha)
	if FishMarketModels.has(def):
		return FishMarketModels.finished(b, detail, alpha)
	if HarbourOfficeModels.has(def):
		return HarbourOfficeModels.finished(b, detail, alpha)
	if WatchHouseModels.has(def):
		return WatchHouseModels.finished(b, detail, alpha)
	if BatteryModels.has(def):
		return BatteryModels.finished(b, detail, alpha)
	if KeepModels.has(def):
		return KeepModels.finished(b, detail, alpha)
	if CastleHouseModels.has(def):
		return CastleHouseModels.finished(def, b, detail, alpha)
	if ArmouryModels.has(def):
		return ArmouryModels.finished(b, detail, alpha)
	if CourtyardModels.has(def):
		return CourtyardModels.finished(def, b, detail, alpha)
	return HouseModels.finished(def, b, detail, alpha) if HouseModels.is_house(def) else WorkshopModels.finished(def, b, detail, alpha)


## The building in pieces, for looking inside: {"base": ground, floor, furniture and the stone base of the walls,
## "walls": one mesh per WALL_DIRS (none for a shed), "roof"}.
static func parts(def: BuildingDef, b: Building) -> Dictionary:
	var out := KeepModels.parts(b) if KeepModels.has(def) else CastleHouseModels.parts(def, b) if CastleHouseModels.has(def) else ArmouryModels.parts(b) if ArmouryModels.has(def) else CourtyardModels.parts(def, b) if CourtyardModels.has(def) else DockModels.parts(def, b) if DockModels.has(def) else FishMarketModels.parts(b) if FishMarketModels.has(def) else HarbourOfficeModels.parts(b) if HarbourOfficeModels.has(def) else WatchHouseModels.parts(b) if WatchHouseModels.has(def) else BatteryModels.parts(b) if BatteryModels.has(def) else HouseModels.parts(def, b) if HouseModels.is_house(def) else WorkshopModels.parts(def, b)
	if b.flip:
		var walls: Array[ArrayMesh] = []
		for mesh: ArrayMesh in out["walls"]:
			walls.append(mirrored(mesh, false))
		if walls.size() == 4:
			walls = [walls[1], walls[0], walls[2], walls[3]]
		out = {"base": mirrored(out["base"], false), "walls": walls, "roof": mirrored(out["roof"], false)}
	return out


## Where people of a house are: in their beds (lying, head to the back wall) or around the table.
## Returns x, z and the direction they look in (radians).
static func bed(def: BuildingDef, index: int) -> Vector3:
	if TownModels.has(def):
		return TownModels.bed(index)
	var r := covered(def)
	var beds := bed_count(def)
	var pitch := r.size.x / beds
	return Vector3(r.position.x + pitch * (index % beds + 0.5), r.position.y + WALL + BED_LENGTH, 0.0)


static func seat(def: BuildingDef, index: int) -> Vector3:
	if TownModels.has(def):
		return TownModels.seat(index)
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
	if ArmouryModels.has(def):
		return ArmouryModels.FIRE
	if WorkshopModels.is_workshop(def):
		return WorkshopModels.hearth(def)
	if TownModels.has(def):
		return TownModels.hearth()
	var r := covered(def)
	return Vector3(r.end.x - 0.55, FLOOR_Y, clampf(0.6, r.position.y + 0.6, r.end.y - 0.6))


## Where smoke comes out.
static func chimney_top(def: BuildingDef) -> Vector3:
	if def.slip:
		return BigYardModels.chimney_top() if ShoreFace.yard_of(def.footprint.y).big else ShipyardModels.chimney_top()
	if ArmouryModels.has(def):
		return ArmouryModels.SMOKE
	if CastleHouseModels.has(def):
		return CastleHouseModels.K_CHIMNEY if def.id == Garrison.KITCHEN else Vector3(4.35, 8.4, -3.95)
	return HouseModels.chimney_top(def) if HouseModels.is_house(def) else WorkshopModels.chimney_top(def)


# --- pieces ------------------------------------------------------------------------------------------------

static func _foundation(m: MeshBuilder, def: BuildingDef, b: Building) -> void:
	var half := Vector2(def.plot()) * 0.5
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
