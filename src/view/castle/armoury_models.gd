class_name ArmouryModels
extends RefCounted
## The open shed of the armourers after assets/concepts/military/castle_keep: an L of brown planks on posts, grey stone walls
## only at the back and at the left, a forge in the corner, racks, a grindstone and an anvil where one sees them from the
## yard. What moves or changes (the stone, spears and helmets in the racks, the fire, sparks) is drawn by GarrisonView through
## ArmouryWork. Same local space as BuildingModels (+z = the front).

const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const TIMBER := HouseModels.TIMBER
const IRON := HouseModels.IRON
const STEEL := Color("#9aa4ad", 0.0)
const SOOT := Color("#35302d", 0.0)
const T := CourtyardModels.TOP
const PLANKS: Array[Color] = [Color("#7d5837", 0.0), Color("#6c4a2d", 0.0), Color("#8a6440", 0.0)]

## The roof over the left wing, and the long one at the back that begins under its ridge.
const WING := Rect2(-5.95, -4.4, 4.2, 8.75)
const BACK := Rect2(-3.85, -4.4, 9.8, 4.2)
const EAVE := 2.65
const RIDGE := 4.55
## The stone walls: behind, and at the left.
const WALL_Z := -4.1
const WALL_X := -5.65
const THICK := 0.34
const CUT := 1.7
const POSTS: Array[Vector2] = [Vector2(-1.95, -0.45), Vector2(1.85, -0.45), Vector2(5.65, -0.45), Vector2(-1.95, 1.8), Vector2(-1.95, 3.9), Vector2(-5.5, 3.9)]
const FORGE := Rect2(-5.25, -3.75, 1.5, 1.25)
const FIRE := Vector3(-4.5, 0.84, -3.1)
const SMOKE := Vector3(-4.75, 6.35, -3.5)
## Who works here: the stump at the grindstone and its stone, the anvil, the bench for polishing, the shaft that is being
## shaved (from, to), the pile of cannonballs.
const STUMP := Vector3(0.75, T, 1.55)
const STONE := Vector3(0.75, 0.76, 2.38)
const ANVIL := Vector3(3.9, 0.7, 0.3)
const BENCH := Rect2(-1.72, 0.45, 0.42, 2.75)
const SEAT := 0.45
const SHAFT_HIGH := Vector3(-3.6, 0.68, 2.24)
const SHAFT_LOW := Vector3(-3.6, 0.3, 3.6)
const BALLS := Vector3(0.25, T, 0.1)
const BALL := 0.13
## Spears: a rack at the edge of the roof and one at the wall; helmets on two shelves over that and on a stand in the yard.
const RACK := Vector3(-1.62, T, -0.55)
const INNER_RACK := Vector3(-2.3, T, -3.5)
const STAND := Vector3(5.35, T, 1.05)
const MOST := 12

static var _kept: Dictionary[String, ArrayMesh] = {}


static func has(def: BuildingDef) -> bool:
	return def.id == Garrison.ARMOURY


static func finished(b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var key := "%d %s %.1f" % [b.base_height - b.ground_low, detail, alpha]
	if not _kept.has(key):
		var m := MeshBuilder.new()
		_ground(m, b, detail)
		_walls(m, detail, 0.0, EAVE)
		_things(m, detail)
		_frame(m, detail)
		_roofs(m, detail, 1.0)
		if alpha >= 0.0:
			for i: int in m.colors.size():
				m.colors[i].a = alpha
		if _kept.size() > 20:
			_kept.clear()
		_kept[key] = m.build()
	return _kept[key]


static func site(b: Building, progress: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	_ground(m, b, true)
	_walls(m, true, 0.0, maxf(EAVE * clampf(progress / 0.4, 0.0, 1.0), 0.2))
	if progress > 0.35:
		_frame(m, true)
	if progress > 0.55:
		_roofs(m, true, clampf((progress - 0.55) / 0.4, 0.1, 0.97))
	if progress > 0.9:
		_things(m, true)
	else:
		for i: int in 4:
			m.beam(Vector3(-0.9, T + 0.08 + i * 0.13, 3.9 - i * 0.07), Vector3(1.4, T + 0.08 + i * 0.13, 3.9 - i * 0.07), 0.14, LIGHT)
			m.box(Vector3(-0.8 + i * 0.66, T, 1.5 - 0.1 * (i % 2)), Vector3(-0.25 + i * 0.66, 0.42, 1.95), HouseModels.STONES[i % 4], true)
		YardParts.ladder(m, Vector3(2.7, T, 0.5), Vector3(2.7, EAVE, -0.35), Vector3.RIGHT)
	return m.build()


static func parts(b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, b, true)
	_walls(base, true, 0.0, CUT)
	_things(base, true)
	KeepModels._mark(base)
	var roof := MeshBuilder.new()
	_walls(roof, true, CUT, EAVE)
	_frame(roof, true)
	_roofs(roof, true, 1.0)
	var walls: Array[ArrayMesh] = []
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func _ground(m: MeshBuilder, b: Building, detail: bool) -> void:
	var low := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.1
	var step := 0.72 if detail else 3.0
	var i := 0
	for r: Rect2 in [Rect2(-5.9, -4.4, 11.8, 5.8), Rect2(-5.9, 1.4, 8.8, 3.0)]:
		m.box(Vector3(r.position.x, low, r.position.y), Vector3(r.end.x, T - 0.03, r.end.y), Color(WallsView.JOINT, 0.0))
		var nx := ceili(r.size.x / step)
		var nz := ceili(r.size.y / step)
		var w := Vector2(r.size.x / nx, r.size.y / nz)
		for z: int in nz:
			for x: int in nx:
				var c := WallsView.PAVING[floori(YardParts.dice(i, 31) * 2.99)]
				var at := r.position + Vector2(x, z) * w
				# soot around the forge and the anvil
				var soot := maxf(1.0 - at.distance_to(Vector2(FIRE.x, FIRE.z + 0.8)) / 1.9, 1.0 - at.distance_to(Vector2(ANVIL.x - 0.3, ANVIL.z - 0.4)) / 1.2)
				m.level(at + Vector2(0.02, 0.02), at + w - Vector2(0.02, 0.02), T, YardParts.tint(Color(c.r, c.g, c.b, 0.0), 1.0 - 0.3 * maxf(soot, 0.0)))
				i += 1


static func _walls(m: MeshBuilder, detail: bool, y0: float, y1: float) -> void:
	var a := WALL_X
	var z := WALL_Z
	KeepModels.block(m, Vector3(a, y0, z), Vector3(5.65, y1, z + THICK), detail, 21)
	# the left one comes down towards the front in two steps
	KeepModels.block(m, Vector3(a, y0, z + THICK), Vector3(a + THICK, y1, 1.2), detail, 22)
	if y0 < 1.0:
		KeepModels.block(m, Vector3(a, y0, 1.2), Vector3(a + THICK, minf(y1, 1.15), 3.75), detail, 23)
		if y1 >= 1.15:
			m.box(Vector3(a - 0.05, 1.15, 1.2), Vector3(a + THICK + 0.05, 1.24, 3.8), Color(WallsView.COPING, 0.0), true)
		# a broad foot, and a pier at the end
		m.box(Vector3(a - 0.08, 0, z - 0.08), Vector3(5.72, minf(0.35, y1), z + 0.02), Color(WallsView.COPING, 0.0))
		m.box(Vector3(a - 0.08, 0, z), Vector3(a + 0.02, minf(0.35, y1), 3.8), Color(WallsView.COPING, 0.0))
	# the forge belongs to the walls: its hood and chimney go up with them
	var top := SMOKE.y - 0.2
	if y1 >= EAVE:
		KeepModels.block(m, Vector3(-5.15, maxf(y0, 2.1), -3.85), Vector3(-4.35, top, -3.15), detail, 24)
		m.box(Vector3(-5.25, top, -3.95), Vector3(-4.25, top + 0.16, -3.05), Color(WallsView.COPING, 0.0), true)
		m.box(Vector3(-5.0, top + 0.16, -3.7), Vector3(-4.5, top + 0.18, -3.3), SOOT)


static func _forge(m: MeshBuilder, detail: bool) -> void:
	var f := FORGE
	KeepModels.block(m, Vector3(f.position.x, T, f.position.y), Vector3(f.end.x, FIRE.y - 0.1, f.end.y), detail, 25)
	m.box(Vector3(f.position.x - 0.05, FIRE.y - 0.1, f.position.y), Vector3(f.end.x + 0.06, FIRE.y, f.end.y + 0.06), Color(WallsView.COPING, 0.0))
	m.box(Vector3(FIRE.x - 0.42, FIRE.y, FIRE.z - 0.35), Vector3(FIRE.x + 0.42, FIRE.y + 0.05, FIRE.z + 0.35), SOOT)
	if not detail:
		return
	for i: int in 9:
		var at := Vector3(FIRE.x - 0.3 + 0.28 * (i % 3), FIRE.y + 0.05, FIRE.z - 0.22 + 0.2 * floori(i / 3.0))
		m.box(at - Vector3(0.09, 0.0, 0.08), at + Vector3(0.09, 0.05 + 0.05 * YardParts.dice(i, 5), 0.08), SOOT if i % 2 else Color("#4a403b", 0.0))
	# a hood of stone, wider below
	for k: int in 3:
		var w := 0.95 - 0.2 * k
		m.box(Vector3(-4.7 - w * 0.5 - 0.1, 1.55 + k * 0.2, -3.85), Vector3(-4.7 + w * 0.5 + 0.1, 1.75 + k * 0.2, -2.85 - 0.13 * k), Color(WallsView.STONE[k], 0.0))
	# bellows against the wall, and a basket of charcoal
	m.box(Vector3(-5.2, 0.5, -2.35), Vector3(-4.75, 0.62, -1.5), WOOD, true)
	m.box(Vector3(-5.16, 0.62, -2.3), Vector3(-4.79, 0.8, -1.6), Color("#6b4527", 0.0), true)
	m.box(Vector3(-5.2, 0.8, -2.35), Vector3(-4.75, 0.88, -1.5), LIGHT, true)
	m.beam(Vector3(-4.97, T, -2.1), Vector3(-4.97, 0.5, -2.1), 0.12, TIMBER)
	m.box(Vector3(-3.6, T, -3.65), Vector3(-3.0, 0.42, -3.15), Color("#a9793e", 0.0), true)
	for i: int in 6:
		var at := Vector3(-3.45 + 0.17 * (i % 3), 0.42, -3.5 + 0.18 * floori(i / 3.0))
		m.box(at - Vector3(0.08, 0.02, 0.08), at + Vector3(0.08, 0.08, 0.08), SOOT)


static func _things(m: MeshBuilder, detail: bool) -> void:
	_forge(m, detail)
	_grindstone(m)
	_anvil(m)
	m.box(Vector3(BENCH.position.x, SEAT - 0.07, BENCH.position.y), Vector3(BENCH.end.x, SEAT, BENCH.end.y), LIGHT, true)
	for z: float in [BENCH.position.y + 0.2, BENCH.get_center().y, BENCH.end.y - 0.3]:
		m.box(Vector3(BENCH.position.x + 0.05, T, z), Vector3(BENCH.end.x - 0.05, SEAT - 0.07, z + 0.1), WOOD)
	_racks(m, detail)
	balls(m, detail)
	# the workbench along the low wall
	m.box(Vector3(-5.2, 0.78, 0.0), Vector3(-4.45, 0.88, 2.0), LIGHT, true)
	for z: float in [0.08, 1.78]:
		for x: float in [-5.15, -4.64]:
			m.box(Vector3(x, T, z), Vector3(x + 0.13, 0.78, z + 0.13), WOOD)
	if not detail:
		return
	m.box(Vector3(-5.1, 0.3, 0.1), Vector3(-4.55, 0.36, 1.9), WOOD, true)
	_helmet(m, Vector3(-4.85, 0.88, 0.4))
	m.box(Vector3(-4.95, 0.88, 0.85), Vector3(-4.9, 0.91, 1.3), LIGHT)
	m.box(Vector3(-5.02, 0.88, 1.22), Vector3(-4.82, 0.98, 1.32), IRON)
	m.box(Vector3(-4.75, 0.88, 1.5), Vector3(-4.55, 1.05, 1.68), Color("#8fa9b5", 0.0))
	for i: int in 3:
		m.box(Vector3(-5.05 + i * 0.16, 0.36, 0.4 + i * 0.4), Vector3(-4.8 + i * 0.16, 0.56, 0.65 + i * 0.4), [Color("#6b4527", 0.0), Color("#9c6b3c", 0.0), Color("#24407e", 0.0)][i])
	# shields on the wall, tools under them
	for i: int in 3:
		WatchHouseModels.shield(m, Vector3(1.75 + i * 1.15, 1.25, WALL_Z + THICK + 0.02), 0.4)
	PortMeshes._barrel(m, Vector3(5.2, T, -3.3))
	PortMeshes._barrel(m, Vector3(4.55, T, -3.4))
	# a tub to cool what is hot, and a chest
	WorkshopModels._barrel(m, Vector3(5.05, T, -0.95), 0.29, 0.62)
	m.box(Vector3(4.86, T + 0.58, -1.14), Vector3(5.24, T + 0.625, -0.76), Color("#3c6f86", 0.0))
	m.box(Vector3(1.5, T, -3.65), Vector3(2.6, 0.5, -3.1), WOOD)
	m.box(Vector3(1.46, 0.5, -3.69), Vector3(2.64, 0.64, -3.06), LIGHT, true)
	for x: float in [1.7, 2.3]:
		m.box(Vector3(x, T, -3.1), Vector3(x + 0.1, 0.65, -3.04), IRON)
	# raw shafts lie ready beside the trestle
	for i: int in 5:
		m.beam(Vector3(-2.75 + 0.1 * (i % 3), T + 0.05 + 0.09 * floori(i / 3.0), 0.9), Vector3(-2.75 + 0.1 * (i % 3), T + 0.05 + 0.09 * floori(i / 3.0), 3.1), 0.07, LIGHT)
	for end: Array in [[SHAFT_HIGH, 0.1], [SHAFT_LOW, -0.1]]:
		var p: Vector3 = end[0]
		for s: int in [-1, 1]:
			m.beam(Vector3(p.x + s * 0.24, T, p.z), Vector3(p.x - s * 0.1, p.y + 0.04, p.z), 0.08, WOOD)


static func _grindstone(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		var x := STONE.x + s * 0.2
		for z: float in [-0.28, 0.28]:
			m.beam(Vector3(x + s * 0.04, T, STONE.z + z * 1.25), Vector3(x, STONE.y - 0.04, STONE.z + z), 0.1, LIGHT)
		m.box(Vector3(x - 0.06, STONE.y - 0.11, STONE.z - 0.38), Vector3(x + 0.06, STONE.y - 0.01, STONE.z + 0.38), WOOD, true)
	# the trough under it, and the treadle
	m.box(Vector3(STONE.x - 0.13, 0.3, STONE.z - 0.34), Vector3(STONE.x + 0.13, 0.46, STONE.z + 0.34), WOOD)
	m.box(Vector3(STONE.x - 0.1, 0.44, STONE.z - 0.3), Vector3(STONE.x + 0.1, 0.47, STONE.z + 0.3), Color("#3c6f86", 0.0))
	WorkshopModels._stump(m, STUMP, 0.23, 0.36)


static func _anvil(m: MeshBuilder) -> void:
	var a := ANVIL
	CoopWork._round(m, Vector3(a.x, T, a.z), 0.27, 0.28, WorkshopModels.LIGHT)
	m.box(Vector3(a.x - 0.2, a.y - 0.36, a.z - 0.13), Vector3(a.x + 0.2, a.y - 0.28, a.z + 0.13), IRON)
	m.box(Vector3(a.x - 0.1, a.y - 0.28, a.z - 0.08), Vector3(a.x + 0.1, a.y - 0.16, a.z + 0.08), IRON)
	m.box(Vector3(a.x - 0.25, a.y - 0.16, a.z - 0.11), Vector3(a.x + 0.25, a.y, a.z + 0.11), YardParts.tint(IRON, 1.35), true)
	m.box(Vector3(a.x + 0.25, a.y - 0.11, a.z - 0.07), Vector3(a.x + 0.42, a.y - 0.01, a.z + 0.07), YardParts.tint(IRON, 1.3), true)
	m.box(Vector3(a.x + 0.42, a.y - 0.07, a.z - 0.035), Vector3(a.x + 0.54, a.y - 0.02, a.z + 0.035), YardParts.tint(IRON, 1.3), true)


static func _racks(m: MeshBuilder, detail: bool) -> void:
	for r: Vector3 in [RACK, INNER_RACK]:
		for x: float in [r.x - 0.1, r.x + 1.22]:
			m.box(Vector3(x, T, r.z - 0.07), Vector3(x + 0.1, 1.3, r.z + 0.07), TIMBER)
			m.box(Vector3(x - 0.02, T, r.z - 0.25), Vector3(x + 0.12, T + 0.1, r.z + 0.25), TIMBER)
		m.box(Vector3(r.x - 0.1, 1.1, r.z - 0.05), Vector3(r.x + 1.32, 1.18, r.z + 0.05), LIGHT, true)
		m.box(Vector3(r.x - 0.1, T + 0.1, r.z - 0.1), Vector3(r.x + 1.32, T + 0.18, r.z + 0.14), LIGHT, true)
	for y: float in [1.02, 1.56]:
		m.box(Vector3(INNER_RACK.x - 0.15, y - 0.06, WALL_Z + THICK), Vector3(INNER_RACK.x + 2.55, y, WALL_Z + THICK + 0.4), LIGHT, true)
	# the stand in the yard: a post with four pegs
	m.box(Vector3(STAND.x - 0.28, T, STAND.z - 0.28), Vector3(STAND.x + 0.28, T + 0.09, STAND.z + 0.28), TIMBER)
	m.beam(STAND, STAND + Vector3(0, 1.45, 0), 0.11, WOOD)
	for s: int in [-1, 1]:
		m.beam(STAND + Vector3(0, 0.72, 0), STAND + Vector3(s * 0.3, 0.82, 0), 0.07, LIGHT)
		m.beam(STAND + Vector3(0, 1.1, 0), STAND + Vector3(0, 1.2, s * 0.28), 0.07, LIGHT)
	if detail:
		m.box(STAND + Vector3(-0.08, 1.45, -0.08), STAND + Vector3(0.08, 1.55, 0.08), KeepModels.GOLD)


## Where the spear or the helmet of this number is (standing, or on its peg).
static func spear(i: int) -> Transform3D:
	var r := RACK if i < 6 else INNER_RACK
	return Transform3D(Basis(Vector3.RIGHT, -0.06), r + Vector3(0.12 + 0.2 * (i % 6), 0.18, 0.1))


static func helmet(i: int) -> Transform3D:
	if i < 4:
		var at: Vector3 = [Vector3(0, 1.17, 0.28), Vector3(-0.3, 0.8, 0), Vector3(0.3, 0.8, 0), Vector3(0, 1.17, -0.28)][i]
		return Transform3D(Basis(Vector3.UP, 0.4 * i), STAND + at)
	@warning_ignore("integer_division")
	var row := (i - 4) / 4
	return Transform3D(Basis(Vector3.UP, 0.15 * (i % 3 - 1)), Vector3(INNER_RACK.x + 0.15 + 0.62 * ((i - 4) % 4), 1.02 + 0.54 * row, WALL_Z + THICK + 0.2))


## Fourteen of them, however often one counts.
static func balls(m: MeshBuilder, detail: bool) -> void:
	m.box(BALLS + Vector3(-0.5, 0, -0.5), BALLS + Vector3(0.5, 0.07, 0.5), WOOD)
	for k: int in 3:
		var n := 3 - k
		for i: int in n * n:
			@warning_ignore("integer_division")
			var at := BALLS + Vector3((i % n - (n - 1) * 0.5) * BALL * 2.05, 0.07 + BALL + k * BALL * 1.45, (i / n - (n - 1) * 0.5) * BALL * 2.05)
			_ball(m, at, BALL, YardParts.tint(Color("#4b4d52", 0.0), 0.92 + 0.2 * YardParts.dice(i, k)), detail)


static func _ball(m: MeshBuilder, at: Vector3, r: float, c: Color, detail: bool) -> void:
	if not detail:
		m.box(at - Vector3.ONE * r * 0.85, at + Vector3.ONE * r * 0.85, c)
		return
	for w: Vector3 in [Vector3(1, 0.42, 0.42), Vector3(0.42, 1, 0.42), Vector3(0.42, 0.42, 1), Vector3(0.84, 0.66, 0.5), Vector3(0.5, 0.66, 0.84), Vector3(0.66, 0.84, 0.5)]:
		m.box(at - w * r, at + w * r, c if w.y < 1.0 else YardParts.tint(c, 1.25), true)


## A kettle hat with its brim, standing on something.
static func _helmet(m: MeshBuilder, at: Vector3) -> void:
	for p: Array in [[0.2, 0.0, 0.035, 0.86], [0.15, 0.035, 0.12, 1.0], [0.11, 0.12, 0.165, 1.12]]:
		for k: int in 2:
			var x: float = float(p[0]) * (1.0 if k == 0 else 0.7)
			var z: float = float(p[0]) * (0.7 if k == 0 else 1.0)
			m.box(at + Vector3(-x, p[1], -z), at + Vector3(x, p[2], z), YardParts.tint(STEEL, p[3]), true)
	m.box(at + Vector3(-0.014, 0.03, -0.155), at + Vector3(0.014, 0.185, 0.155), YardParts.tint(STEEL, 1.22), true)


static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"rack_spear":
			m.beam(Vector3.ZERO, Vector3(0, 1.75, 0), 0.05, LIGHT)
			m.box(Vector3(-0.035, 1.72, -0.035), Vector3(0.035, 1.82, 0.035), KeepModels.GOLD)
			m.box(Vector3(-0.055, 1.82, -0.014), Vector3(0.055, 1.96, 0.014), STEEL, true)
			m.box(Vector3(-0.03, 1.96, -0.012), Vector3(0.03, 2.06, 0.012), YardParts.tint(STEEL, 1.15), true)
		&"rack_helmet":
			_helmet(m, Vector3.ZERO)
		&"ground_sword":
			# along x, one hand at the grip and one behind the point
			m.box(Vector3(-0.34, -0.012, -0.035), Vector3(0.42, 0.012, 0.035), YardParts.tint(STEEL, 1.1), true)
			m.box(Vector3(-0.34, -0.014, -0.008), Vector3(0.3, 0.014, 0.008), YardParts.tint(STEEL, 0.8), true)
			m.box(Vector3(0.42, -0.02, -0.1), Vector3(0.455, 0.02, 0.1), KeepModels.GOLD, true)
			m.box(Vector3(0.455, -0.022, -0.022), Vector3(0.58, 0.022, 0.022), Color("#6b4527", 0.0), true)
			m.box(Vector3(0.58, -0.035, -0.035), Vector3(0.64, 0.035, 0.035), KeepModels.GOLD, true)
		&"shaved_shaft":
			# along z, its first part is still bark
			m.box(Vector3(-0.035, -0.035, 0.0), Vector3(0.035, 0.035, 1.0), YardParts.tint(LIGHT, 1.2), true)
		&"raw_shaft":
			m.box(Vector3(-0.045, -0.045, 0.0), Vector3(0.045, 0.045, 1.0), YardParts.tint(WOOD, 0.85), true)
		&"curl":
			m.box(Vector3(-0.05, 0, -0.03), Vector3(0.05, 0.012, 0.03), Color("#e6c48d", 0.0), true)
			m.box(Vector3(0.035, 0.012, -0.03), Vector3(0.05, 0.05, 0.03), Color("#dcb679", 0.0), true)


static func _frame(m: MeshBuilder, detail: bool) -> void:
	for p: Vector2 in POSTS:
		var foot := 1.24 if p.x < -5.0 else T
		if p.x >= -5.0:
			m.box(Vector3(p.x - 0.17, T, p.y - 0.17), Vector3(p.x + 0.17, T + 0.16, p.y + 0.17), Color(WallsView.COPING, 0.0))
		else:
			m.box(Vector3(p.x - 0.2, T, p.y - 0.2), Vector3(p.x + 0.2, 1.24, p.y + 0.12), Color(WallsView.COPING, 0.0))
		m.box(Vector3(p.x - 0.1, foot, p.y - 0.1), Vector3(p.x + 0.1, EAVE, p.y + 0.1), TIMBER)
	# the beams on them
	m.beam(Vector3(-1.95, EAVE - 0.08, -0.45), Vector3(5.75, EAVE - 0.08, -0.45), 0.18, TIMBER)
	m.beam(Vector3(-1.95, EAVE - 0.08, -0.5), Vector3(-1.95, EAVE - 0.08, 4.05), 0.18, TIMBER)
	m.beam(Vector3(-5.5, EAVE - 0.08, 1.0), Vector3(-5.5, EAVE - 0.08, 4.05), 0.18, TIMBER)
	m.beam(Vector3(-5.6, EAVE - 0.08, 3.9), Vector3(-1.85, EAVE - 0.08, 3.9), 0.16, TIMBER)
	m.beam(Vector3(5.65, EAVE - 0.08, -4.0), Vector3(5.65, EAVE - 0.08, -0.4), 0.16, TIMBER)
	if not detail:
		return
	for x: float in [-1.95, 1.85, 5.65]:
		for s: int in [-1, 1]:
			if x + s * 0.6 > -2.0 and x + s * 0.6 < 5.8:
				m.beam(Vector3(x, EAVE - 0.68, -0.45), Vector3(x + s * 0.6, EAVE - 0.1, -0.45), 0.1, TIMBER)
	for z: float in [1.8, 3.9]:
		for s: int in [-1, 1]:
			if z + s * 0.6 < 4.0:
				m.beam(Vector3(-1.95, EAVE - 0.68, z), Vector3(-1.95, EAVE - 0.1, z + s * 0.6), 0.1, TIMBER)


static func _roofs(m: MeshBuilder, detail: bool, share: float) -> void:
	YardParts.roof(m, BACK, EAVE, RIDGE, false, PLANKS, detail, share)
	YardParts.roof(m, WING, EAVE, RIDGE, true, PLANKS, detail, share)
	if share < 1.0:
		return
	# boards in the gable at the right, open timbers with a shield at the front
	YardParts.gable(m, BACK.get_center().y, 1.9, EAVE, RIDGE - 0.15, 5.65, 1, false, PLANKS[2])
	var x := WING.get_center().x
	YardParts.gable(m, x, 1.9, EAVE, RIDGE - 0.15, -4.1, -1, true, PLANKS[2])
	m.beam(Vector3(x, EAVE, 3.95), Vector3(x, RIDGE - 0.1, 3.95), 0.14, TIMBER)
	for s: int in [-1, 1]:
		m.beam(Vector3(x, EAVE + 0.1, 3.95), Vector3(x + s * 0.95, EAVE + 0.85, 3.95), 0.11, TIMBER)
	if detail:
		WatchHouseModels.shield(m, Vector3(x, EAVE + 0.75, 4.05), 0.42)
		for p: Vector3 in [Vector3(-1.95, 2.15, 4.0), Vector3(1.85, 2.15, -0.35)]:
			var from := m.colors.size()
			TowerModels.lantern(m, p, 0.7)
			KeepModels.plain(m, from)
