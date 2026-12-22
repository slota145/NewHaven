class_name RockFace
extends RefCounted
## A quarry at a big rock (regions since version 3): its back is cut into the rock, its front lies on the flat ground
## before it, so the uncut rock around makes its walls. Several quarries find room around one rock.
## Rows count from the back of the building to its front, u along its width, both as seen by the building.

## Rows at the back that must be in the rock, and at the front that must be out of it.
const BACK := 3
const FRONT := 3
## Rock is a wall when it is this much above the floor (steps).
const WALL := 8
## Ledges left standing at the back, from the last row on (steps above the floor).
const LEDGES: Array[int] = [11, 5]
const UNEVEN := 3


static func applies(map: RegionMap) -> bool:
	return map.version >= 3


## The cell at u and row of a building there; rows and u may lie outside of it.
static func cell_at(rect: Rect2i, rotation: int, u: int, row: int) -> Vector2i:
	match posmod(rotation, 4):
		1:
			return Vector2i(rect.position.x + row, rect.end.y - 1 - u)
		2:
			return Vector2i(rect.end.x - 1 - u, rect.end.y - 1 - row)
		3:
			return Vector2i(rect.end.x - 1 - row, rect.position.y + u)
	return Vector2i(rect.position.x + u, rect.position.y + row)


static func _width(rect: Rect2i, rotation: int) -> int:
	return rect.size.y if rotation % 2 else rect.size.x


static func _depth(rect: Rect2i, rotation: int) -> int:
	return rect.size.x if rotation % 2 else rect.size.y


## The floor of a quarry there, in steps: level with the ground before its door.
static func floor_of(map: RegionMap, rect: Rect2i, rotation: int) -> int:
	@warning_ignore("integer_division")
	var p := cell_at(rect, rotation, _width(rect, rotation) / 2, _depth(rect, rotation))
	return map.height(clampi(p.x, 0, map.size - 1), clampi(p.y, 0, map.size - 1))


## Whether the place is at the foot of a big rock with the back to it. Where a quarry once was there is room for
## a new one.
static func fits(map: RegionMap, rect: Rect2i, rotation: int) -> bool:
	var width := _width(rect, rotation)
	var depth := _depth(rect, rotation)
	@warning_ignore("integer_division")
	var mid := width / 2
	# the quick answers first
	var behind := cell_at(rect, rotation, mid, 0)
	var door := cell_at(rect, rotation, mid, depth)
	if not map.in_bounds(behind.x, behind.y) or not map.in_bounds(door.x, door.y) or map.crags[map.index(behind.x, behind.y)] == 0 \
			or map.is_crag(map.index(door.x, door.y)) or map.is_water(door.x, door.y):
		return false
	var base := floor_of(map, rect, rotation)
	var walls := 0
	var closing := 0
	var in_the_way := 0
	var even := 0
	for u: int in width:
		for row: int in range(-1, depth + 1):
			var p := cell_at(rect, rotation, u, row)
			if not map.in_bounds(p.x, p.y):
				return false
			var cell := map.index(p.x, p.y)
			var crag := map.is_crag(cell)
			var above := map.heights[cell] - base
			if row < 0:
				closing += 1 if crag and above >= WALL else 0
			elif row < BACK:
				walls += 1 if (crag and above >= WALL) or (map.crags[cell] != 0 and not crag) else 0
			elif row == depth:
				even += 1 if not crag and absi(above) <= UNEVEN else 0
			elif row >= depth - FRONT:
				in_the_way += 1 if crag else 0
				if above < -UNEVEN:
					return false
	return walls * 5 >= width * BACK * 4 and closing * 4 >= width * 3 and even * 4 >= width * 3 and in_the_way * 4 <= width * FRONT


## Cuts the quarry out: a flat floor and two ledges at the back.
static func carve(map: RegionMap, rect: Rect2i, rotation: int) -> void:
	var base := floor_of(map, rect, rotation)
	for row: int in _depth(rect, rotation):
		for u: int in _width(rect, rotation):
			var p := cell_at(rect, rotation, u, row)
			var to := base
			if row < LEDGES.size():
				# broken blocks, two cells wide
				@warning_ignore("integer_division")
				var ragged := roundi(3.0 * RegionGenerator.hash01(map.world_seed + 41, p.x / 2, p.y / 2)) - 1
				to = maxi(base, mini(base + LEDGES[row] + ragged, map.height(p.x, p.y)))
			map.set_height(p.x, p.y, to)


## The nearest free place for a quarry whose middle should be at `centre`: (x, z, rotation), rotation -1 when there is
## none within `reach`. only: just this rotation (-1 = any).
static func nearest(sim: Simulation, def: BuildingDef, centre: Vector2i, reach: int, only := -1) -> Vector3i:
	if not _rock_near(sim.region, centre, reach + def.footprint.y):
		return Vector3i(0, 0, -1)
	# ring after ring, so that the search can stop early
	var best := Vector3i(0, 0, -1)
	var best_d := reach * reach + 1
	for r: int in reach + 1:
		if r * r >= best_d:
			break
		for dz: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1, 1 if absi(dz) == r else maxi(2 * r, 1)):
				var d := dx * dx + dz * dz
				if d >= best_d:
					continue
				for turn: int in 4:
					if only >= 0 and turn != only:
						continue
					var size := BuildingSystem.rotated_size(def, turn)
					@warning_ignore("integer_division")
					var rect := Rect2i(centre + Vector2i(dx, dz) - size / 2, size)
					if fits(sim.region, rect, turn) and sim.buildings.check(def.id, rect.position, turn) \
							in [BuildingSystem.Problem.NONE, BuildingSystem.Problem.COST]:
						best = Vector3i(rect.position.x, rect.position.y, turn)
						best_d = d
						break
	return best


## Rocks are much wider than the gaps of this look around.
static func _rock_near(map: RegionMap, centre: Vector2i, reach: int) -> bool:
	for z: int in range(maxi(centre.y - reach, 0), mini(centre.y + reach + 1, map.size), 3):
		for x: int in range(maxi(centre.x - reach, 0), mini(centre.x + reach + 1, map.size), 3):
			if map.crags[map.index(x, z)]:
				return true
	return false
