class_name BuildingModels
extends RefCounted
## Placeholder voxel models of buildings until the MagicaVoxel ones (M-art): a stone foundation that levels
## the ground, timber-framed walls, a stepped gable roof, a door, windows and a chimney, in the colours of
## the concepts. A construction site shows the foundation, wooden posts and walls growing with progress.
## Work can be watched (decision D22): a building may have a yard in front with work stations, be a shed
## without walls, or be opened: then it is drawn in parts, so the view can take away the roof and the walls
## between the camera and the furnished inside.
## Local space: x across the width, z across the depth, the door faces +z, y = 0 is the floor level.

const EARTH := Color("#6e4a2c")
const FURROW := Color("#83592f")
const SPROUT := Color("#7ea83a")
const RIPE := Color("#e0b44e")
const SAIL_LENGTH := 3.3
const STONE := Color("#88837c")
const BEAM := Color("#5a3a22")
const POST := Color("#9c6e45")
const DOOR := Color("#3b2415")
const WINDOW := Color("#26345c")
const SCAFFOLD := Color("#c09062")
const FLOOR := Color("#7a5232")
const CLOTH: Array[Color] = [Color("#b33a30"), Color("#3f6fb0"), Color("#c9a23e"), Color("#4f6f3e")]
const LINEN := Color("#f3ead6")
const LOG := Color("#7a5232")
const LOG_END := Color("#ddb98a")
const CRUST := Color("#c78040")
const PLANK := Color("#ddb98a")
## Height of the floor above the building's level, and of the wall left standing when a wall is taken away.
const FLOOR_Y := 0.25
const STUB := 0.35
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
## crop: 0..1 how far the grain on a field is.
static func build(def: BuildingDef, b: Building, progress: float, alpha := -1.0, crop := 0.0) -> ArrayMesh:
	var m := MeshBuilder.new()
	if def.field:
		_field(m, def, b, progress if not b.done else 1.0, crop)
		_mark(m, 0, alpha if alpha >= 0.0 else OUTSIDE)
		return m.build()
	if def.pit:
		_pit(m, def, b, progress if not b.done else 1.0)
		_mark(m, 0, alpha if alpha >= 0.0 else OUTSIDE)
		return m.build()
	var r := covered(def)
	_foundation(m, def, b)
	if not b.done:
		_site(m, def, r.position.x, r.end.x, r.position.y, r.end.y, def.wall_height, progress)
		_mark(m, 0, OUTSIDE)
	else:
		_yard(m, def)
		_mark(m, 0, OUTSIDE)
		if def.open_walls:
			_shed(m, def)
		else:
			for wall: int in 4:
				_wall(m, def, wall)
		_roof(m, def)
	if alpha >= 0.0:
		_mark(m, 0, alpha)
	return m.build()


## The building in pieces, for looking inside: {"base": foundation, floor, furniture and stubs of the walls,
## "walls": one mesh per WALL_DIRS (none for a shed), "roof"}.
static func parts(def: BuildingDef, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_foundation(base, def, b)
	_yard(base, def)
	_mark(base, 0, OUTSIDE)
	var walls: Array[ArrayMesh] = []
	if def.open_walls:
		_shed(base, def)
	else:
		var from := base.colors.size()
		_inside(base, def)
		for wall: int in 4:
			var box := _wall_box(def, wall)
			base.box(Vector3(box.position.x, FLOOR_Y, box.position.y),
				Vector3(box.end.x, FLOOR_Y + STUB, box.end.y), def.wall_color)
		_mark(base, from, INSIDE)
		for wall: int in 4:
			var m := MeshBuilder.new()
			_wall(m, def, wall)
			walls.append(m.build())
	var roof := MeshBuilder.new()
	_roof(roof, def)
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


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
	var r := covered(def)
	return Vector3(r.end.x - 0.55, FLOOR_Y, clampf(0.6, r.position.y + 0.6, r.end.y - 0.6))


## The four sails of a windmill, turning around z.
static func sails() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.2, -0.2, -0.3), Vector3(0.2, 0.2, 0.12), BEAM, true)
	for arm: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
		var side := Vector2(-arm.y, arm.x)
		for part: Array in [[0.0, SAIL_LENGTH, -0.06, 0.06, 0.04, BEAM], [0.6, SAIL_LENGTH - 0.1, 0.06, 0.95, 0.0, LINEN],
				[0.6, 0.7, 0.06, 1.0, 0.03, BEAM], [SAIL_LENGTH * 0.6, SAIL_LENGTH * 0.6 + 0.1, 0.06, 1.0, 0.03, BEAM]]:
			var p: Vector2 = arm * float(part[0]) + side * float(part[2])
			var q: Vector2 = arm * float(part[1]) + side * float(part[3])
			var lo := p.min(q)
			var hi := p.max(q)
			var deep: float = part[4]
			m.box(Vector3(lo.x, lo.y, -0.03 - deep), Vector3(hi.x, hi.y, 0.03 + deep), part[5], true)
	_mark(m, 0, OUTSIDE)
	return m.build()


static func sails_place(def: BuildingDef) -> Vector3:
	return Vector3(0.0, FLOOR_Y + def.wall_height - 0.2, covered(def).end.y + 1.0)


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


## One wall with its corner posts, beams, windows and (in front) the door; seen from both sides.
static func _wall(m: MeshBuilder, def: BuildingDef, wall: int) -> void:
	var from := m.colors.size()
	var box := _wall_box(def, wall)
	var h := def.wall_height
	var lo := box.position
	var hi := box.end
	m.box(Vector3(lo.x, FLOOR_Y, lo.y), Vector3(hi.x, FLOOR_Y + h, hi.y), def.wall_color)
	var along_x := wall >= 2
	for corner: Vector2 in [lo, hi]:
		# the corner of the building, on the outer side of the wall
		var c := Vector2(corner.x, hi.y if wall == 2 else lo.y) if along_x else Vector2(hi.x if wall == 0 else lo.x, corner.y)
		m.box(Vector3(c.x - 0.15, FLOOR_Y, c.y - 0.15), Vector3(c.x + 0.15, FLOOR_Y + h, c.y + 0.15), BEAM)
	for y: float in [FLOOR_Y + h * 0.5, FLOOR_Y + h - 0.1]:
		m.box(Vector3(lo.x - 0.05, y - 0.1, lo.y - 0.05), Vector3(hi.x + 0.05, y + 0.1, hi.y + 0.05), BEAM, true)
	if along_x:
		var wy := FLOOR_Y + h * 0.55
		for share: float in [0.22, 0.78]:
			var wx := lerpf(lo.x, hi.x, share)
			m.box(Vector3(wx - 0.35, wy, lo.y - 0.08), Vector3(wx + 0.35, wy + 0.7, hi.y + 0.08), WINDOW, true)
	if wall == 2:
		m.box(Vector3(-0.5, FLOOR_Y, lo.y - 0.08), Vector3(0.5, 2.05, hi.y + 0.08), DOOR)
	_mark(m, from, OUTSIDE)


## A stepped gable roof along the longer side, with the chimney.
static func _roof(m: MeshBuilder, def: BuildingDef) -> void:
	var from := m.colors.size()
	var r := covered(def)
	var mid := r.get_center()
	var top := FLOOR_Y + def.wall_height
	var along_x := r.size.x >= r.size.y
	var span := r.size.y if along_x else r.size.x
	var length := r.size.x if along_x else r.size.y
	var layers := 6
	var roof_h := span * 0.55
	for i: int in layers:
		var half := (span * 0.5 + 0.45) * (1.0 - float(i) / layers)
		var y0 := top + roof_h * i / layers
		var y1 := top + roof_h * (i + 1) / layers
		var shade := 1.0 - 0.05 * (i % 2)
		var col := Color(def.roof_color.r * shade, def.roof_color.g * shade, def.roof_color.b * shade, 0.0)
		var hl := length * 0.5 + 0.35
		var e := Vector2(hl, half) if along_x else Vector2(half, hl)
		m.box(Vector3(mid.x - e.x, y0, mid.y - e.y), Vector3(mid.x + e.x, y1, mid.y + e.y), col, i == 0)
	if def.chimney:
		var at := hearth(def)
		m.box(Vector3(at.x - 0.3, top, at.z - 0.3), Vector3(at.x + 0.3, top + roof_h + 0.6, at.z + 0.3), STONE)
	_mark(m, from, OUTSIDE)


## A roof on posts with a low wall at the back: everyone can look in.
static func _shed(m: MeshBuilder, def: BuildingDef) -> void:
	var from := m.colors.size()
	var r := covered(def)
	var h := def.wall_height
	for x: float in [r.position.x, r.get_center().x, r.end.x]:
		for z: float in [r.position.y, r.end.y]:
			m.box(Vector3(x - 0.15, FLOOR_Y, z - 0.15), Vector3(x + 0.15, FLOOR_Y + h, z + 0.15), BEAM)
	for z: float in [r.position.y, r.end.y]:
		m.box(Vector3(r.position.x, FLOOR_Y + h - 0.25, z - 0.1), Vector3(r.end.x, FLOOR_Y + h, z + 0.1), BEAM, true)
	m.box(Vector3(r.position.x, FLOOR_Y, r.position.y - 0.06), Vector3(r.end.x, FLOOR_Y + 1.0, r.position.y + 0.06), def.wall_color)
	m.box(Vector3(r.position.x, FLOOR_Y, r.position.y), Vector3(r.end.x, FLOOR_Y + 0.02, r.end.y), FLOOR)
	if def.id == &"sawmill":
		# finished planks in stacks and a workbench
		for i: int in 5:
			var shade := 1.0 - 0.07 * (i % 2)
			var c := Color(PLANK.r * shade, PLANK.g * shade, PLANK.b * shade)
			m.box(Vector3(1.2, 0.27 + i * 0.16, -3.9), Vector3(3.3 - 0.1 * (i % 2), 0.4 + i * 0.16, -2.9), c, true)
			if i < 3:
				m.box(Vector3(1.2, 0.27 + i * 0.16, -2.5), Vector3(3.2, 0.4 + i * 0.16, -1.5), c, true)
		m.box(Vector3(-3.2, 1.0, -2.6), Vector3(-1.0, 1.12, -1.8), SCAFFOLD, true)
		for x: float in [-3.1, -1.2]:
			m.box(Vector3(x, FLOOR_Y, -2.5), Vector3(x + 0.12, 1.0, -1.9), BEAM)
		m.box(Vector3(-2.7, 1.12, -2.3), Vector3(-1.4, 1.2, -2.05), PLANK)
	elif def.id == &"cart_shed":
		# stalls with hay, sacks of oats
		for i: int in 4:
			var x := -3.2 + i * 1.7
			m.box(Vector3(x, FLOOR_Y, -4.3), Vector3(x + 1.3, 0.75 + 0.25 * (i % 2), -3.3), RIPE)
			m.box(Vector3(x - 0.02, 0.5, -4.32), Vector3(x + 1.32, 0.57, -3.28), POST, true)
		for x: float in [-1.75, 1.65]:
			m.box(Vector3(x, FLOOR_Y, -4.3), Vector3(x + 0.12, 1.4, -1.2), BEAM)
	_mark(m, from, INSIDE)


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


## A field: ploughed rows, the grain growing on them (0..0.7 grows, turns gold, from 0.85 it is mown row by row)
## and a low fence with a gap at the gate.
static func _field(m: MeshBuilder, def: BuildingDef, b: Building, progress: float, crop: float) -> void:
	var half := Vector2(def.footprint) * 0.5
	var drop := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.3
	m.box(Vector3(-half.x + 0.05, drop, -half.y + 0.05), Vector3(half.x - 0.05, 0.12, half.y - 0.05), EARTH)
	var rows := floori((half.x * 2.0 - 1.2) / 0.6)
	for i: int in ceili(rows * progress):
		var x := -rows * 0.3 + i * 0.6 + 0.3
		m.box(Vector3(x - 0.2, 0.12, -half.y + 0.6), Vector3(x + 0.2, FLOOR_Y, half.y - 0.6), FURROW)
		var mown := crop > 0.85 and i < rows * (crop - 0.85) / 0.15
		var tall := 0.95 * clampf((crop - 0.08) / 0.62, 0.0, 1.0)
		if tall < 0.05:
			continue
		var color := SPROUT.lerp(RIPE, smoothstep(0.55, 0.8, crop))
		var z := -half.y + 0.75
		var n := 0
		while z < half.y - 0.7:
			var r := RegionGenerator.hash01(77, i, n)
			if mown:
				if n % 5 == 2 and i % 2 == 0:  # a sheaf
					m.box(Vector3(x - 0.18, FLOOR_Y, z), Vector3(x + 0.18, 0.85, z + 0.36), RIPE)
					m.box(Vector3(x - 0.2, 0.5, z - 0.02), Vector3(x + 0.2, 0.57, z + 0.38), POST)
			else:
				var c := Color(color.r * (0.9 + 0.2 * r), color.g * (0.9 + 0.2 * r), color.b * (0.9 + 0.2 * r))
				m.box(Vector3(x - 0.15, FLOOR_Y, z), Vector3(x + 0.15, FLOOR_Y + tall * (0.85 + 0.3 * r), z + 0.3), c)
			z += 0.42
			n += 1
	# fence
	for side: float in [-1.0, 1.0]:
		var x := side * (half.x - 0.2)
		for i: int in 5:
			var z := lerpf(-half.y + 0.2, half.y - 0.2, i / 4.0)
			m.box(Vector3(x - 0.07, 0.0, z - 0.07), Vector3(x + 0.07, 0.95, z + 0.07), BEAM)
		if progress >= 1.0:
			m.box(Vector3(x - 0.04, 0.65, -half.y + 0.2), Vector3(x + 0.04, 0.77, half.y - 0.2), POST, true)
			m.box(Vector3(-half.x + 0.2, 0.65, -half.y + 0.16), Vector3(half.x - 0.2, 0.77, -half.y + 0.24), POST, true)
			m.box(Vector3(minf(x, side * 1.0), 0.65, half.y - 0.24), Vector3(maxf(x, side * 1.0), 0.77, half.y - 0.16), POST, true)


## Work stations and stores outdoors, in front of the building.
static func _yard(m: MeshBuilder, def: BuildingDef) -> void:
	match def.id:
		&"sawmill":
			# a log on two trestles, where two people saw
			for x: float in [-2.7, -1.0]:
				m.box(Vector3(x - 0.08, FLOOR_Y, 2.35), Vector3(x + 0.08, 0.85, 2.85), BEAM)
			_log(m, Vector3(-3.2, 0.85, 2.42), Vector3(-0.5, 1.2, 2.78))
			# logs waiting
			for row: int in 3:
				for i: int in 3 - row:
					var z := 1.9 + i * 0.5 + row * 0.25
					_log(m, Vector3(1.0, FLOOR_Y + row * 0.42, z), Vector3(3.5, FLOOR_Y + 0.42 + row * 0.42, z + 0.44))
		&"bakery":
			# a stall with a striped awning and loaves
			m.box(Vector3(0.5, 0.95, 2.5), Vector3(2.5, 1.05, 3.2), SCAFFOLD, true)
			for x: float in [0.55, 2.35]:
				m.box(Vector3(x, FLOOR_Y, 2.55), Vector3(x + 0.1, 0.95, 3.15), BEAM)
				m.box(Vector3(x, 1.05, 3.1), Vector3(x + 0.1, 2.5, 3.2), BEAM)
			for i: int in 5:
				var x := 0.4 + i * 0.44
				m.box(Vector3(x, 2.5, 1.7), Vector3(x + 0.44, 2.58, 3.45), CLOTH[0] if i % 2 == 0 else LINEN, true)
			for i: int in 6:
				var x := 0.7 + (i % 3) * 0.55
				@warning_ignore("integer_division")
				var z := 2.6 + (i / 3) * 0.3
				m.box(Vector3(x, 1.05, z), Vector3(x + 0.36, 1.2, z + 0.2), CRUST)
		&"cart_shed":
			# a trough and a spare wheel's worth of logs
			m.box(Vector3(-0.6, FLOOR_Y, -0.35), Vector3(0.6, 0.8, 0.1), POST)
			m.box(Vector3(-0.5, 0.78, -0.27), Vector3(0.5, 0.82, 0.02), Color("#4fb3bf"))
		&"mill":
			for i: int in 3:
				m.box(Vector3(1.3 + i * 0.42, FLOOR_Y, 2.62), Vector3(1.68 + i * 0.42, 0.8, 2.92), LINEN)
		&"woodcutter":
			# the chopping block with a billet, split wood along the wall
			m.box(Vector3(-1.35, FLOOR_Y, 1.05), Vector3(-0.85, 0.7, 1.55), LOG)
			m.box(Vector3(-1.32, 0.7, 1.08), Vector3(-0.88, 0.72, 1.52), LOG_END)
			m.box(Vector3(-1.2, 0.72, 1.2), Vector3(-1.0, 1.0, 1.4), LOG_END)
			for row: int in 3:
				for i: int in 5 - row:
					var x := 0.75 + i * 0.27 + row * 0.13
					m.box(Vector3(x, FLOOR_Y + row * 0.24, 0.2), Vector3(x + 0.24, FLOOR_Y + 0.22 + row * 0.24, 0.65),
						LOG_END if (i + row) % 2 else LOG)


static func _log(m: MeshBuilder, lo: Vector3, hi: Vector3) -> void:
	m.box(lo, hi, LOG, true)
	for x: float in [lo.x, hi.x]:
		m.box(Vector3(x - 0.02, lo.y + 0.05, lo.z + 0.05), Vector3(x + 0.02, hi.y - 0.05, hi.z - 0.05), LOG_END)


## Floor and furniture of a closed building.
static func _inside(m: MeshBuilder, def: BuildingDef) -> void:
	var r := covered(def)
	for i: int in ceili(r.size.x / 0.5):
		var x := r.position.x + i * 0.5
		var shade := 0.92 + 0.12 * (i % 2)
		m.box(Vector3(x, FLOOR_Y, r.position.y), Vector3(minf(x + 0.5, r.end.x), FLOOR_Y + 0.02, r.end.y),
			Color(FLOOR.r * shade, FLOOR.g * shade, FLOOR.b * shade))
	if def.chimney:
		var at := hearth(def)
		m.box(Vector3(at.x - 0.35, FLOOR_Y, at.z - 0.5), Vector3(at.x + 0.35, 1.3, at.z + 0.5), STONE)
		m.box(Vector3(at.x - 0.38, FLOOR_Y + 0.05, at.z - 0.28), Vector3(at.x - 0.34, 0.85, at.z + 0.28), Color("#ffb84a"))
	if def.id == &"mill":
		# the millstones, a hopper with grain and sacks of flour
		m.box(Vector3(-0.9, FLOOR_Y, -1.3), Vector3(0.9, 0.7, 0.4), BEAM)
		m.box(Vector3(-0.75, 0.7, -1.15), Vector3(0.75, 0.9, 0.25), STONE)
		m.box(Vector3(-0.65, 0.92, -1.05), Vector3(0.65, 1.12, 0.15), Color("#b0aba2"))
		m.box(Vector3(-0.3, 1.12, -0.75), Vector3(0.3, 1.5, -0.15), POST)
		m.box(Vector3(-0.22, 1.5, -0.67), Vector3(0.22, 1.54, -0.23), RIPE)
		for i: int in 4:
			m.box(Vector3(r.position.x + 0.35, FLOOR_Y, r.position.y + 0.4 + i * 0.6),
				Vector3(r.position.x + 0.85, 0.95, r.position.y + 0.85 + i * 0.6), LINEN)
	elif def.id == &"bakery":
		# the kneading table, loaves on a shelf, sacks of flour
		m.box(Vector3(-1.9, 0.95, -1.9), Vector3(-0.1, 1.05, -1.1), SCAFFOLD, true)
		for x: float in [-1.8, -0.3]:
			m.box(Vector3(x, FLOOR_Y, -1.8), Vector3(x + 0.1, 0.95, -1.2), BEAM)
		m.box(Vector3(-1.2, 1.05, -1.7), Vector3(-0.75, 1.17, -1.35), LINEN)
		m.box(Vector3(-2.2, 1.5, r.position.y + WALL), Vector3(0.6, 1.58, r.position.y + 0.6), POST, true)
		for i: int in 6:
			m.box(Vector3(-2.1 + i * 0.44, 1.58, r.position.y + 0.25), Vector3(-1.76 + i * 0.44, 1.74, r.position.y + 0.5), CRUST)
		for i: int in 2:
			m.box(Vector3(1.2 + i * 0.6, FLOOR_Y, -3.2), Vector3(1.65 + i * 0.6, 0.95, -2.8), LINEN)
	elif not def.dwellings.is_empty():
		_home(m, def)
	elif def.category == &"storage":
		var i := 0
		for z: float in [r.position.y + 0.9, r.position.y + 2.5, r.position.y + 4.1, r.position.y + 5.7]:
			for side: float in [-1.0, 1.0]:
				var x := r.get_center().x + side * (r.size.x * 0.5 - 1.0)
				var c := SCAFFOLD if i % 3 else POST
				m.box(Vector3(x - 0.6, FLOOR_Y, z - 0.55), Vector3(x + 0.6, 1.25, z + 0.55), c)
				m.box(Vector3(x - 0.63, 0.7, z - 0.58), Vector3(x + 0.63, 0.82, z + 0.58), BEAM)
				if i % 2:
					m.box(Vector3(x - 0.4, 1.25, z - 0.4), Vector3(x + 0.4, 1.9, z + 0.35), LINEN)
				i += 1
	else:
		# a small workshop hut: a bench with tools and a chest
		m.box(Vector3(r.position.x + 0.3, 1.0, r.position.y + 0.3), Vector3(r.position.x + 2.0, 1.1, r.position.y + 0.9), SCAFFOLD, true)
		m.box(Vector3(r.position.x + 0.4, FLOOR_Y, r.position.y + 0.4), Vector3(r.position.x + 0.55, 1.0, r.position.y + 0.8), BEAM)
		m.box(Vector3(r.position.x + 1.7, FLOOR_Y, r.position.y + 0.4), Vector3(r.position.x + 1.85, 1.0, r.position.y + 0.8), BEAM)


static func _table(def: BuildingDef) -> Vector2:
	var r := covered(def)
	return Vector2(r.get_center().x - 0.45, r.position.y + WALL + BED_LENGTH + (r.size.y - WALL * 2.0 - BED_LENGTH) * 0.55)


static func _home(m: MeshBuilder, def: BuildingDef) -> void:
	var r := covered(def)
	var beds := bed_count(def)
	var pitch := r.size.x / beds
	var back := r.position.y + WALL
	for i: int in beds:
		var x := r.position.x + pitch * (i + 0.5)
		var w := minf(pitch * 0.5 - 0.06, 0.42)
		m.box(Vector3(x - w, FLOOR_Y, back), Vector3(x + w, 0.6, back + BED_LENGTH), POST)
		m.box(Vector3(x - w + 0.05, 0.6, back + 0.02), Vector3(x + w - 0.05, 0.63, back + 0.5), LINEN)
		m.box(Vector3(x - w - 0.01, 0.6, back + 0.6), Vector3(x + w + 0.01, 0.79, back + BED_LENGTH + 0.01), CLOTH[i % CLOTH.size()])
	var t := _table(def)
	m.box(Vector3(t.x - 0.85, 0.92, t.y - 0.38), Vector3(t.x + 0.85, 1.0, t.y + 0.38), SCAFFOLD, true)
	for x: float in [-0.7, 0.6]:
		m.box(Vector3(t.x + x, FLOOR_Y, t.y - 0.25), Vector3(t.x + x + 0.1, 0.92, t.y + 0.25), BEAM)
	for side: float in [-1.0, 1.0]:
		var z := t.y + side * 0.75
		m.box(Vector3(t.x - 0.85, 0.6, z - 0.15), Vector3(t.x + 0.85, 0.68, z + 0.15), POST, true)
	m.box(Vector3(t.x - 0.15, 1.0, t.y - 0.12), Vector3(t.x + 0.15, 1.12, t.y + 0.12), Color("#cf6a45"))


static func _site(m: MeshBuilder, def: BuildingDef, x0: float, x1: float, z0: float, z1: float, h: float,
		progress: float) -> void:
	var post_h := h * clampf(progress * 1.6, 0.15, 1.0)
	for c: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x0, z1), Vector2(x1, z1)]:
		m.box(Vector3(c.x - 0.15, 0.25, c.y - 0.15), Vector3(c.x + 0.15, 0.25 + post_h, c.y + 0.15), POST)
	var wall_h := h * clampf((progress - 0.25) / 0.75, 0.0, 1.0)
	if wall_h > 0.05 and not def.open_walls:
		var c := def.wall_color.lerp(SCAFFOLD, 0.35)
		m.box(Vector3(x0 + 0.1, 0.25, z0 + 0.1), Vector3(x1 - 0.1, 0.25 + wall_h, z1 - 0.1), c)
	# scaffolding planks along the front and back
	var y := 0.25 + minf(post_h, maxf(wall_h, 1.0))
	for z: float in [z0 - 0.4, z1 + 0.4]:
		m.box(Vector3(x0 - 0.3, y - 0.08, z - 0.25), Vector3(x1 + 0.3, y + 0.08, z + 0.25), SCAFFOLD)
