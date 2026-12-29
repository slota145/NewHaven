class_name FieldPlan
extends RefCounted
## A field the player draws: which of the wanted cells can be ploughed and what the field would be like.
## Made by BuildingSystem.plan_field.

## Largest field (cells = m²) without a privilege, see BuildingSystem.most_cells; the smallest one: BuildingDef.least_cells.
const MAX_CELLS := 400
## Largest step (in 0.25 m) to a neighbouring cell that can still be ploughed.
const MAX_STEP := 2
## Vines are planted on terraces.
const TERRACE := 3

## Cells of the field: one connected piece, from the smallest index.
var cells := PackedInt32Array()
## Wanted cells left out -> why (BuildingSystem.Problem).
var skipped: Dictionary[int, int] = {}
var problem: BuildingSystem.Problem = BuildingSystem.Problem.NONE
var cost: Dictionary[StringName, int] = {}
## At full staff.
var workers := 0
var harvest: Dictionary[StringName, int] = {}


static func rect_cells(rect: Rect2i, map_size: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for z: int in range(maxi(rect.position.y, 0), mini(rect.end.y, map_size)):
		for x: int in range(maxi(rect.position.x, 0), mini(rect.end.x, map_size)):
			out.append(z * map_size + x)
	return out


## The smallest rectangle around the cells.
@warning_ignore("integer_division")
static func bounds(list: PackedInt32Array, map_size: int) -> Rect2i:
	if list.is_empty():
		return Rect2i()
	var lo := Vector2i(map_size, map_size)
	var hi := Vector2i(-1, -1)
	for cell: int in list:
		var p := Vector2i(cell % map_size, cell / map_size)
		lo = lo.min(p)
		hi = hi.max(p)
	return Rect2i(lo, hi - lo + Vector2i.ONE)


## The largest piece of cells joined by their sides, sorted.
static func largest_piece(free: Dictionary[int, bool], map_size: int) -> PackedInt32Array:
	var best := PackedInt32Array()
	var seen: Dictionary[int, bool] = {}
	for start: int in free:
		if seen.has(start):
			continue
		var piece := PackedInt32Array([start])
		seen[start] = true
		var i := 0
		while i < piece.size():
			var cell := piece[i]
			i += 1
			var x := cell % map_size
			for next: int in [cell - map_size, cell + map_size, cell - 1 if x > 0 else -1, cell + 1 if x < map_size - 1 else -1]:
				if free.has(next) and not seen.has(next):
					seen[next] = true
					piece.append(next)
		if piece.size() > best.size():
			best = piece
	best.sort()
	return best
