class_name CastleHouseModels
extends RefCounted
## Barracks, kitchen and chapel after assets/concepts/military/castle_keep: grey stone below, timber above, blue roofs. The
## barracks are an L with bunks, the kitchen has a huge chimney, a brick oven outside and a window for the soup, the chapel
## has coloured windows, the golden sun and a little bell tower. What moves (the bell, candles, washing, bowls) is drawn by
## GarrisonView. Same local space as BuildingModels (+z = the front).

const WOOD := HouseModels.WOOD
const LIGHT := HouseModels.WOOD_LIGHT
const TIMBER := HouseModels.TIMBER
const IRON := HouseModels.IRON
const BLUE := KeepModels.BLUE
const GOLD := KeepModels.GOLD
const WHITE := KeepModels.WHITE
const RED := Color("#b8433a", 0.0)
const BRICK := Color("#b4593c", 0.0)
const DARK := Color("#2b2622", 0.0)
const INNER := Color(0.66, 0.64, 0.6, 0.0)
const THICK := 0.38
const FLOOR := 0.25
## The walls are cut here to look inside.
const CUT := 1.8

## Barracks: the L, stone up to STOREY, eaves and ridge; four bunks with their heads at the back wall, two beds high.
const L: Array[Vector2] = [Vector2(-5.6, -4.6), Vector2(5.6, -4.6), Vector2(5.6, -0.7), Vector2(0.6, -0.7), Vector2(0.6, 4.3), Vector2(-5.6, 4.3)]
const STOREY := 2.7
const EAVE := 4.3
const RIDGE := 7.3
const BUNKS: Array[float] = [-4.75, -3.35, -1.95, -0.55]
const BUNK_Z := Vector2(-4.1, -2.05)
const BEDS: Array[float] = [0.42, 1.42]
const STOVE := Vector3(4.35, FLOOR, -3.6)
const BENCH := Rect2(2.3, -1.55, 2.4, 0.38)
const SEAT := 0.45
const LINE_Z := 0.25
const LINE := Vector2(1.5, 5.3)
const LINE_Y := 2.05

## Kitchen.
const K: Array[Vector2] = [Vector2(-2.2, -4.0), Vector2(5.2, -4.0), Vector2(5.2, 0.9), Vector2(-2.2, 0.9)]
const K_WALL := 3.0
const K_RIDGE := 6.3
const HATCH_X := 3.0
const SILL := 1.0
const HEARTH := Vector3(1.6, FLOOR, -3.15)
const KETTLE := Vector3(1.6, FLOOR + 0.42, -3.0)
const OVEN := Vector3(-3.7, 0, -1.1)
const OVEN_R := 1.25
const TABLES: Array[float] = [-4.0, -1.1]
const TABLE_Z := 2.95
const TABLE_Y := 0.78
const BOARD := Rect2(-1.35, -2.45, 1.7, 0.8)
const K_CHIMNEY := Vector3(1.6, 8.3, -3.85)

## Chapel.
const N: Array[Vector2] = [Vector2(-2.6, -5.4), Vector2(2.6, -5.4), Vector2(2.6, 2.3), Vector2(-2.6, 2.3)]
const N_WALL := 3.6
const N_RIDGE := 6.9
const TOWER := Rect2(-1.35, 2.3, 2.7, 2.6)
const BELFRY := 5.5
const BELFRY_TOP := 7.2
const TIP := 9.9
const BELL := Vector3(0, 6.95, 3.6)
const PEWS: Array[float] = [-1.9, -0.55, 0.8]
const ALTAR := Vector3(0, FLOOR, -4.35)
const CANDLES := Vector3(1.75, FLOOR, -4.2)
const GLASSES: Array[Color] = [Color("#3f6fc4", HouseModels.GLASS), Color("#e0a93a", HouseModels.GLASS), Color("#b8463c", HouseModels.GLASS), Color("#4f9a78", HouseModels.GLASS), Color("#e8d9a8", HouseModels.GLASS)]

static var _slates: Array[Color] = []
static var _kept: Dictionary[String, ArrayMesh] = {}


static func has(def: BuildingDef) -> bool:
	return def.id in [Garrison.BARRACKS, Garrison.KITCHEN, Garrison.CHAPEL]


static func slates() -> Array[Color]:
	if _slates.is_empty():
		for c: Color in TowerModels.SLATE:
			_slates.append(Color(c.r, c.g, c.b, 0.0))
	return _slates


static func finished(def: BuildingDef, b: Building, detail: bool, alpha := -1.0) -> ArrayMesh:
	var key := "%s %d %s %.1f" % [def.id, b.base_height - b.ground_low, detail, alpha]
	if not _kept.has(key):
		var m := MeshBuilder.new()
		_ground(m, def, b, detail)
		_low(m, def, detail, 0.0, _wall_of(def), 1.0)
		_outside(m, def, detail)
		_high(m, def, detail)
		_roofs(m, def, detail, 1.0)
		if alpha >= 0.0:
			for i: int in m.colors.size():
				m.colors[i].a = alpha
		if _kept.size() > 30:
			_kept.clear()
		_kept[key] = m.build()
	return _kept[key]


static func site(def: BuildingDef, b: Building, progress: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	_ground(m, def, b, true)
	_low(m, def, true, 0.0, _wall_of(def), clampf(progress / 0.45, 0.08, 1.0))
	if progress > 0.5:
		_high(m, def, true)
	if progress > 0.68:
		_roofs(m, def, true, clampf((progress - 0.68) / 0.3, 0.1, 0.97))
	if progress > 0.85:
		_outside(m, def, true)
	var half := Vector2(def.footprint) * 0.5
	# poles and a walkway before the longest wall, blocks and sacks
	var z := {Garrison.BARRACKS: 4.75, Garrison.KITCHEN: 1.6}.get(def.id, -99.0) as float
	if z > -90.0 and progress > 0.15 and progress < 0.9:
		var x0 := -5.5 if def.id == Garrison.BARRACKS else -2.0
		for i: int in 4:
			m.beam(Vector3(x0 + i * 1.9, 0, z), Vector3(x0 + i * 1.9, 3.6, z), 0.13, LIGHT)
		m.box(Vector3(x0 - 0.2, 1.9, z - 0.42), Vector3(x0 + 5.9, 1.97, z + 0.06), YardParts.tint(LIGHT, 1.08))
		YardParts.ladder(m, Vector3(x0 + 0.9, 0, z + 0.2), Vector3(x0 + 0.9, 2.2, z - 0.1), Vector3.RIGHT)
	if progress < 0.85:
		for i: int in 4:
			m.box(Vector3(half.x - 3.3 + i * 0.72, 0.05, half.y - 0.55 - 0.1 * (i % 2)), Vector3(half.x - 2.7 + i * 0.72, 0.42, half.y - 0.1), HouseModels.STONES[i % 4], true)
		PortMeshes._sacks(m, Vector3(half.x - 0.8, 0.05, half.y - 1.3))
	return m.build()


static func parts(def: BuildingDef, b: Building) -> Dictionary:
	var base := MeshBuilder.new()
	_ground(base, def, b, true)
	_low(base, def, true, 0.0, CUT, 1.0)
	_outside(base, def, true)
	_inside(base, def)
	KeepModels._mark(base)
	var roof := MeshBuilder.new()
	_low(roof, def, true, CUT, _wall_of(def), 1.0)
	_high(roof, def, true)
	_roofs(roof, def, true, 1.0)
	var walls: Array[ArrayMesh] = []
	return {"base": base.build(), "walls": walls, "roof": roof.build()}


static func _wall_of(def: BuildingDef) -> float:
	return STOREY if def.id == Garrison.BARRACKS else K_WALL if def.id == Garrison.KITCHEN else N_WALL


# --- common pieces ------------------------------------------------------------------------------------------

static func _ground(m: MeshBuilder, def: BuildingDef, b: Building, detail: bool) -> void:
	var low := (b.ground_low - b.base_height) * RegionMap.HEIGHT_STEP - 0.1
	var rows: Array[Rect2] = [Rect2(-5.9, -4.9, 11.8, 5.8), Rect2(-5.9, 0.9, 6.8, 4.0)]
	if def.id == Garrison.KITCHEN:
		rows = [Rect2(-3.4, -4.4, 8.8, 2.0), Rect2(-5.4, -2.4, 10.8, 6.8)]
	elif def.id == Garrison.CHAPEL:
		rows = [Rect2(-3.4, -5.9, 6.8, 8.8), Rect2(-1.75, 2.9, 3.5, 3.0)]
	for r: Rect2 in rows:
		m.box(Vector3(r.position.x, low, r.position.y), Vector3(r.end.x, 0.03, r.end.y), YardParts.tint(WallsView.JOINT, 1.0))
		var step := 0.7 if detail else 3.0
		var i := 0
		var z := r.position.y
		while z < r.end.y - 0.01:
			var x := r.position.x
			while x < r.end.x - 0.01:
				var c := WallsView.PAVING[floori(YardParts.dice(i, 23) * 2.99)]
				m.level(Vector2(x + 0.02, z + 0.02), Vector2(minf(x + step, r.end.x) - 0.02, minf(z + step, r.end.y) - 0.02), 0.05, Color(c.r, c.g, c.b, 0.0))
				x += step
				i += 1
			z += step


## The way side i of a plan looks, and the corner i moved inwards (outwards when `by` is negative).
static func _out(plan: Array[Vector2], i: int) -> Vector3:
	var d := (plan[(i + 1) % plan.size()] - plan[i]).normalized()
	return Vector3(d.y, 0, -d.x)


static func _moved(plan: Array[Vector2], by: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i: int in plan.size():
		var n := _out(plan, i) + _out(plan, posmod(i - 1, plan.size()))
		out.append(plan[i] - Vector2(n.x, n.z) * by)
	return out


## Thick stone walls around a plan: courses outside, smooth inside, and the top one sees when they are cut. open: the side
## without a wall.
static func _shell(m: MeshBuilder, plan: Array[Vector2], y0: float, y1: float, detail: bool, open := -1) -> void:
	var inner := _moved(plan, THICK)
	for i: int in plan.size():
		if i == open:
			continue
		var k := (i + 1) % plan.size()
		var out := _out(plan, i)
		KeepModels.stones(m, plan[i], plan[k], y0, y1, out, detail, 20 + i * 3)
		var a := Vector3(inner[i].x, 0, inner[i].y)
		var b := Vector3(inner[k].x, 0, inner[k].y)
		var low := Vector3(0, maxf(y0, 0.05), 0)
		var high := Vector3(0, y1, 0)
		m.quad(a + low, b + low, b + high, a + high, -out, INNER)
		m.quad(Vector3(plan[i].x, y1, plan[i].y), Vector3(plan[k].x, y1, plan[k].y), b + high, a + high, Vector3.UP, Color(0.74, 0.73, 0.7, 0.0))
		if y0 > 0.1:
			continue
		# a broad foot
		var wide := _moved(plan, -0.13)
		var p := wide[i]
		var q := wide[k]
		KeepModels.stones(m, p, q, 0.0, minf(0.45, y1), out, detail, 40 + i)
		m.quad(Vector3(p.x, minf(0.45, y1), p.y), Vector3(q.x, minf(0.45, y1), q.y), Vector3(plan[k].x, minf(0.45, y1) + 0.04, plan[k].y), Vector3(plan[i].x, minf(0.45, y1) + 0.04, plan[i].y), Vector3.UP, Color(WallsView.COPING, 0.0))


static func _low(m: MeshBuilder, def: BuildingDef, detail: bool, y0: float, y1: float, up: float) -> void:
	var plan: Array[Vector2] = L if def.id == Garrison.BARRACKS else K if def.id == Garrison.KITCHEN else N
	var top := maxf(lerpf(y0, y1, up), 0.15)
	_shell(m, plan, y0, top, detail, 2 if def.id == Garrison.CHAPEL else -1)
	if def.id == Garrison.CHAPEL:
		# the wall with the way through from the tower
		for s: int in [-1, 1]:
			KeepModels.block(m, Vector3(minf(s * 0.66, s * 2.6), y0, 2.3 - THICK), Vector3(maxf(s * 0.66, s * 2.6), top, 2.3), detail, 86)
		if top > 2.3:
			KeepModels.block(m, Vector3(-0.66, maxf(y0, 2.3), 2.3 - THICK), Vector3(0.66, top, 2.3), detail, 87)
	if detail and up >= 1.0:
		for i: int in plan.size():
			var n := _out(plan, i) + _out(plan, posmod(i - 1, plan.size()))
			if i != 3 or plan.size() == 4:
				KeepModels._corners(m, plan[i], Vector2(n.x, n.z), maxf(y0, 0.5), top - 0.05)
	if def.id == Garrison.CHAPEL:
		_tower_low(m, detail, y0, maxf(lerpf(y0, BELFRY if y1 > CUT else CUT, up), 0.15))
		for z: float in [-4.55, -2.15, 0.25, 2.0]:
			for s: int in [-1, 1]:
				_buttress(m, s, z, y0, minf(top, N_WALL), detail)
	if up < 1.0:
		return
	match def.id:
		Garrison.BARRACKS:
			for spot: Array in [[Vector2(-4.3, 4.3), Vector3.BACK], [Vector2(-0.8, 4.3), Vector3.BACK], [Vector2(-5.6, 2.2), Vector3.LEFT], [Vector2(-5.6, -0.6), Vector3.LEFT], [Vector2(-5.6, -3.2), Vector3.LEFT],
					[Vector2(0.6, 2.4), Vector3.RIGHT], [Vector2(2.2, -0.7), Vector3.BACK], [Vector2(4.3, -0.7), Vector3.BACK], [Vector2(-2.65, -4.6), Vector3.FORWARD], [Vector2(1.2, -4.6), Vector3.FORWARD], [Vector2(5.6, -2.4), Vector3.RIGHT]]:
				_window(m, spot[0], spot[1], 1.15, 1.95, 0.75, y0, y1, detail)
			if y0 < 0.1:
				_door(m, Vector3(-2.5, 0, 4.3), 0.62, detail)
		Garrison.KITCHEN:
			for spot: Array in [[Vector2(-1.1, 0.9), Vector3.BACK], [Vector2(5.2, -0.6), Vector3.RIGHT], [Vector2(5.2, -2.6), Vector3.RIGHT], [Vector2(-0.9, -4.0), Vector3.FORWARD], [Vector2(4.2, -4.0), Vector3.FORWARD]]:
				_window(m, spot[0], spot[1], 1.2, 2.0, 0.7, y0, y1, detail)
			if y0 < 0.1:
				_door(m, Vector3(0.75, 0, 0.9), 0.5, detail)
		Garrison.CHAPEL:
			for z: float in [-3.35, -0.95, 1.1]:
				for s: int in [-1, 1]:
					_stained(m, Vector2(s * 2.6, z), Vector3(s, 0, 0), y0, y1, roundi(z * 3.0) + s, detail)
			if y0 < 0.1:
				_door(m, Vector3(0, 0, TOWER.end.y), 0.68, detail)


## A plain window in a frame of pale stone, as much of it as there is of the wall.
static func _window(m: MeshBuilder, at: Vector2, out: Vector3, y0: float, y1: float, wide: float, from: float, to: float, detail: bool) -> void:
	var a := maxf(y0, from)
	var b := minf(y1, to)
	if b - a < 0.06:
		return
	var along := Vector3(out.z, 0, -out.x).abs()
	var o := out.abs()
	var p := Vector3(at.x, 0, at.y)
	var h := wide * 0.5
	m.box(p - along * (h + 0.13) - o * 0.06 + Vector3(0, a - (0.14 if a == y0 else 0.0), 0), p + along * (h + 0.13) + o * 0.06 + Vector3(0, b + (0.16 if b == y1 else 0.0), 0), Color(WallsView.COPING, 0.0), true)
	m.box(p - along * h - o * 0.09 + Vector3(0, a, 0), p + along * h + o * 0.09 + Vector3(0, b, 0), HouseModels.PANE, true)
	# the same from inside
	var inner := p - out * THICK
	m.box(inner - along * h - o * 0.03 + Vector3(0, a, 0), inner + along * h + o * 0.03 + Vector3(0, b, 0), YardParts.tint(HouseModels.PANE, 1.3), true)
	if not detail:
		return
	m.box(p - along * 0.03 - o * 0.11 + Vector3(0, a, 0), p + along * 0.03 + o * 0.11 + Vector3(0, b, 0), TIMBER, true)
	var mid := (y0 + y1) * 0.5
	if mid > a and mid < b:
		m.box(p - along * h - o * 0.11 + Vector3(0, mid - 0.025, 0), p + along * h + o * 0.11 + Vector3(0, mid + 0.025, 0), TIMBER, true)


## Oak planks under a round head of pale stone, with a step before it.
static func _door(m: MeshBuilder, at: Vector3, wide: float, detail: bool) -> void:
	# before the broad foot of the wall
	var z := at.z + 0.1
	m.box(Vector3(at.x - wide - 0.3, 0.0, z), Vector3(at.x + wide + 0.3, 0.14, z + 0.4), Color(WallsView.COPING, 0.0))
	for k: int in 3:
		var w := wide * [1.0, 0.82, 0.5][k] as float
		var y0: float = [0.1, 1.72, 2.0][k]
		var y1: float = [1.72, 2.0, 2.2][k]
		m.box(Vector3(at.x - w - 0.18, y0, z - 0.15), Vector3(at.x + w + 0.18, y1 + (0.15 if k == 2 else 0.0), z + 0.08), Color(WallsView.COPING, 0.0))
		m.box(Vector3(at.x - w, y0, z), Vector3(at.x + w, y1, z + 0.12), YardParts.tint(WOOD, 0.95))
	if not detail:
		return
	for i: int in 3:
		var x := at.x - wide + wide * (i + 1.0) * 0.5
		m.box(Vector3(x - 0.012, 0.14, z + 0.11), Vector3(x + 0.012, 1.9, z + 0.13), YardParts.tint(WOOD, 0.6))
	for y: float in [0.5, 1.45]:
		m.box(Vector3(at.x - wide + 0.02, y, z + 0.11), Vector3(at.x + wide * 0.75, y + 0.09, z + 0.16), IRON)
	m.box(Vector3(at.x + wide * 0.6, 1.0, z + 0.12), Vector3(at.x + wide * 0.6 + 0.1, 1.14, z + 0.2), GOLD)
	var from := m.colors.size()
	TowerModels.lantern(m, Vector3(at.x + wide + 0.45, 1.85, z - 0.1), 0.8)
	KeepModels.plain(m, from)


static func _chimney(m: MeshBuilder, lo: Vector3, hi: Vector3, detail: bool, salt: int) -> void:
	KeepModels.block(m, lo, hi, detail, salt)
	m.box(Vector3(lo.x - 0.1, hi.y, lo.z - 0.1), Vector3(hi.x + 0.1, hi.y + 0.18, hi.z + 0.1), Color(WallsView.COPING, 0.0), true)
	m.box(Vector3(lo.x + 0.14, hi.y + 0.18, lo.z + 0.14), Vector3(hi.x - 0.14, hi.y + 0.2, hi.z - 0.14), DARK)


static func _high(m: MeshBuilder, def: BuildingDef, detail: bool) -> void:
	match def.id:
		Garrison.BARRACKS:
			var plan := _moved(L, -0.22)
			var lights: Array = [[0.22, 0.5, 0.78], [0.5], [0.3, 0.75], [0.5], [0.24, 0.76], [0.2, 0.5, 0.8]]
			for i: int in plan.size():
				YardParts.wall(m, plan[i], plan[(i + 1) % plan.size()], STOREY, EAVE, _out(plan, i), lights[i] if detail else [], detail)
			# its floor seen from below, and the heads of the beams
			m.quad(Vector3(-5.8, STOREY - 0.02, -4.8), Vector3(5.8, STOREY - 0.02, -4.8), Vector3(5.8, STOREY - 0.02, -0.5), Vector3(-5.8, STOREY - 0.02, -0.5), Vector3.DOWN, YardParts.tint(WOOD, 0.8))
			m.quad(Vector3(-5.8, STOREY - 0.02, -0.5), Vector3(0.8, STOREY - 0.02, -0.5), Vector3(0.8, STOREY - 0.02, 4.5), Vector3(-5.8, STOREY - 0.02, 4.5), Vector3.DOWN, YardParts.tint(WOOD, 0.8))
			YardParts.gable(m, -2.5, 3.3, EAVE, RIDGE - 0.12, 4.5, 1, true)
			YardParts.gable(m, -2.5, 3.3, EAVE, RIDGE - 0.12, -4.8, -1, true)
			YardParts.gable(m, -2.65, 2.15, EAVE, RIDGE - 0.12, 5.8, 1, false)
			if detail:
				YardParts.window(m, Vector3(-2.5, 5.35, 4.5), Vector3.RIGHT, Vector3.BACK, 0.8, 0.8)
				YardParts.window(m, Vector3(-2.5, 5.35, -4.8), Vector3.RIGHT, Vector3.FORWARD, 0.8, 0.8)
				YardParts.window(m, Vector3(5.8, 5.25, -2.65), Vector3.BACK, Vector3.RIGHT, 0.7, 0.7)
				for i: int in 8:
					var x := -5.5 + i * 0.86
					m.box(Vector3(x - 0.09, STOREY - 0.2, 4.1), Vector3(x + 0.09, STOREY, 4.6), TIMBER, true)
		Garrison.KITCHEN:
			for side: int in [-1, 1]:
				var x := 5.2 if side > 0 else -2.2
				YardParts.gable(m, -1.55, 2.45, K_WALL, K_RIDGE - 0.12, x, side, false)
				if detail:
					YardParts.window(m, Vector3(x, 4.25, -1.55), Vector3.BACK, Vector3(side, 0, 0), 0.7, 0.75)
			m.beam(Vector3(-2.2, K_WALL - 0.05, 0.92), Vector3(5.2, K_WALL - 0.05, 0.92), 0.2, TIMBER)
		Garrison.CHAPEL:
			_stepped(m, -5.4, -1, detail)
			_stepped(m, 2.3, 1, detail)
			_belfry(m, detail)


static func _roofs(m: MeshBuilder, def: BuildingDef, detail: bool, share: float) -> void:
	match def.id:
		Garrison.BARRACKS:
			YardParts.roof(m, Rect2(-6.25, -5.25, 7.5, 10.1), EAVE - 0.1, RIDGE, true, slates(), detail, share)
			YardParts.roof(m, Rect2(-2.5, -5.2, 8.7, 5.1), EAVE - 0.1, RIDGE, false, slates(), detail, share)
			if share < 1.0:
				return
			_chimney(m, Vector3(3.95, 4.5, -4.35), Vector3(4.75, 8.2, -3.55), detail, 61)
			if detail:
				for x: float in [2.1, 4.3]:
					_dormer(m, Transform3D(Basis.IDENTITY, Vector3(x, 5.1, -0.75)))
				_dormer(m, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.55, 5.1, 2.6)))
				_dormer(m, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-5.55, 5.1, 1.2)))
		Garrison.KITCHEN:
			YardParts.roof(m, Rect2(-2.65, -4.4, 8.3, 5.7), K_WALL - 0.15, K_RIDGE, false, slates(), detail, share)
			if share < 1.0:
				return
			_chimney(m, Vector3(0.95, 3.6, -4.4), Vector3(2.25, K_CHIMNEY.y, -3.3), detail, 71)
			if detail:
				_dormer(m, Transform3D(Basis.IDENTITY, Vector3(-0.9, 3.95, 0.45)))
		Garrison.CHAPEL:
			YardParts.roof(m, Rect2(-3.05, -5.15, 6.1, 7.2), N_WALL - 0.15, N_RIDGE, true, slates(), detail, share)


## A window in the roof, looking to its own +z.
static func _dormer(m: MeshBuilder, at: Transform3D) -> void:
	var one := MeshBuilder.new()
	one.box(Vector3(-0.5, -0.5, -1.4), Vector3(0.5, 0.5, 0), HouseModels.PLASTER)
	YardParts.window(one, Vector3(0, 0.02, 0), Vector3.RIGHT, Vector3.BACK, 0.62, 0.7)
	for s: int in [-1, 1]:
		one.beam(Vector3(s * 0.47, -0.5, 0.02), Vector3(s * 0.47, 0.5, 0.02), 0.1, TIMBER)
		one.quad(Vector3(s * 0.75, 0.33, 0.25), Vector3(s * 0.75, 0.33, -1.7), Vector3(0, 1.08, -1.7), Vector3(0, 1.08, 0.25), Vector3(s * 0.7, 0.7, 0), slates()[1 + s])
		one.beam(Vector3(s * 0.75, 0.3, 0.22), Vector3(0, 1.05, 0.22), 0.1, LIGHT)
	one.quad(Vector3(-0.5, 0.5, 0), Vector3(0.5, 0.5, 0), Vector3(0, 1.0, 0), Vector3(0, 1.0, 0), Vector3.BACK, HouseModels.PLASTER)
	m.append(one, at)


# --- outside ------------------------------------------------------------------------------------------------

static func _outside(m: MeshBuilder, def: BuildingDef, detail: bool) -> void:
	match def.id:
		Garrison.BARRACKS:
			_line(m, detail)
			if not detail:
				return
			# a board with the list of snorers, a rack of helmets, a barrel
			m.box(Vector3(-4.0, 0.95, 4.3), Vector3(-3.35, 1.75, 4.37), LIGHT, true)
			for i: int in 4:
				m.box(Vector3(-3.92 + 0.3 * (i % 2), 1.38 - 0.36 * floorf(i / 2.0), 4.37), Vector3(-3.7 + 0.3 * (i % 2), 1.66 - 0.36 * floorf(i / 2.0), 4.385), YardParts.tint(WHITE, 0.94 + 0.03 * i))
			PortMeshes._barrel(m, Vector3(-1.3, 0.05, 4.6))
			PortMeshes._crate(m, Vector3(-0.55, 0.05, 4.62), 0.5)
			for i: int in 5:
				m.box(Vector3(-5.3 + i * 0.17, 0.05, 4.45), Vector3(-5.18 + i * 0.17, 0.5 + 0.1 * (i % 2), 4.75), HouseModels.GREEN if i % 2 else HouseModels.GREEN_DARK, true)
		Garrison.KITCHEN:
			_oven(m, detail)
			_hatch(m, detail)
			for x: float in TABLES:
				_table(m, x, detail)
			if not detail:
				return
			# firewood under its own little roof, herbs in a box, a cabbage somebody has dropped
			for i: int in 15:
				@warning_ignore("integer_division")
				var at := Vector3(4.95, 0.16 + 0.2 * (i / 5), 1.45 + 0.24 * (i % 5))
				m.box(at + Vector3(-0.42, -0.09, -0.1), at + Vector3(0.38, 0.09, 0.1), YardParts.tint(LIGHT if i % 3 else WOOD, 0.95 + 0.1 * (i % 2)), true)
			m.box(Vector3(-5.35, 0.05, 0.65), Vector3(-4.5, 0.36, 1.25), LIGHT)
			for i: int in 8:
				var p := Vector3(-5.25 + 0.2 * (i % 4), 0.36, 0.8 + 0.28 * floorf(i / 4.0))
				m.box(p + Vector3(-0.08, 0, -0.08), p + Vector3(0.08, 0.12 + 0.07 * (i % 3), 0.08), HouseModels.GREEN if i % 2 else HouseModels.GREEN_DARK)
			m.box(Vector3(4.2, 0.05, 3.2), Vector3(4.42, 0.25, 3.42), Color("#9cc06a", 0.0), true)
			m.box(Vector3(4.17, 0.05, 3.25), Vector3(4.45, 0.17, 3.37), Color("#7fa854", 0.0))
		Garrison.CHAPEL:
			for s: int in [-1, 1]:
				# a tub with flowers on each side of the door
				var x := s * 1.45
				m.box(Vector3(x - 0.24, 0.05, 5.15), Vector3(x + 0.24, 0.42, 5.63), LIGHT)
				if detail:
					for i: int in 6:
						var p := Vector3(x - 0.14 + 0.14 * (i % 3), 0.42, 5.3 + 0.18 * floorf(i / 3.0))
						m.box(p + Vector3(-0.07, 0, -0.07), p + Vector3(0.07, 0.2 + 0.06 * (i % 2), 0.07), HouseModels.GREEN)
						m.box(p + Vector3(-0.05, 0.2 + 0.06 * (i % 2), -0.05), p + Vector3(0.05, 0.3 + 0.06 * (i % 2), 0.05), GOLD if i % 2 else WHITE)


## Two stone posts and a rope between them: coats and socks are hung there by GarrisonView.
static func _line(m: MeshBuilder, detail: bool) -> void:
	for x: float in [LINE.x, LINE.y]:
		KeepModels.block(m, Vector3(x - 0.17, 0, LINE_Z - 0.17), Vector3(x + 0.17, 0.7, LINE_Z + 0.17), detail, 77)
		m.beam(Vector3(x, 0.7, LINE_Z), Vector3(x, LINE_Y + 0.15, LINE_Z), 0.12, WOOD)
		m.beam(Vector3(x, LINE_Y, LINE_Z - 0.35), Vector3(x, LINE_Y, LINE_Z + 0.35), 0.09, WOOD)
	m.beam(Vector3(LINE.x, LINE_Y, LINE_Z), Vector3(LINE.y, LINE_Y, LINE_Z), 0.03, HouseModels.ROPE)


## Rings of brick, smaller and smaller, a black mouth, and a chimney of its own.
static func _oven(m: MeshBuilder, detail: bool) -> void:
	var n := 12
	var rows: Array = [[0.0, 0.5, 1.0, 1.0], [0.5, 0.95, 1.0, 0.97], [0.95, 1.35, 0.97, 0.82], [1.35, 1.65, 0.82, 0.55], [1.65, 1.8, 0.55, 0.0]]
	for r: int in rows.size():
		for i: int in n:
			var a := Vector2.from_angle(i * TAU / n) * OVEN_R
			var b := Vector2.from_angle((i + 1) * TAU / n) * OVEN_R
			var mid := (a + b).normalized()
			var s0: float = rows[r][2]
			var s1: float = rows[r][3]
			var halves := 2 if detail and r < 4 else 1
			for h: int in halves:
				var t0 := float(h) / halves
				var t1 := (h + 1.0) / halves
				var c := YardParts.tint(BRICK, 0.86 + 0.24 * YardParts.dice(i + h * 31, r)) if r else YardParts.tint(HouseModels.STONES[i % 4], 1.0)
				var k0 := lerpf(s0, s1, t0)
				var k1 := lerpf(s0, s1, t1)
				var y0 := lerpf(rows[r][0], rows[r][1], t0)
				var y1 := lerpf(rows[r][0], rows[r][1], t1)
				m.quad(OVEN + Vector3(a.x * k0, y0, a.y * k0), OVEN + Vector3(b.x * k0, y0, b.y * k0), OVEN + Vector3(b.x * k1, y1, b.y * k1), OVEN + Vector3(a.x * k1, y1, a.y * k1), Vector3(mid.x, 1.0 - s1 + 0.01, mid.y).normalized(), c)
	var z := OVEN.z + OVEN_R
	for k: int in 2:
		m.box(Vector3(OVEN.x - 0.62 + 0.14 * k, 0.45, z - 0.5), Vector3(OVEN.x + 0.62 - 0.14 * k, 1.2 + 0.16 * k, z + 0.1), YardParts.tint(BRICK, 1.12), true)
	m.box(Vector3(OVEN.x - 0.7, 0.45, z - 0.3), Vector3(OVEN.x + 0.7, 0.58, z + 0.32), Color(WallsView.COPING, 0.0), true)
	m.box(Vector3(OVEN.x - 0.38, 0.58, z), Vector3(OVEN.x + 0.38, 1.05, z + 0.12), DARK)
	if detail:
		m.box(Vector3(OVEN.x - 0.3, 0.58, z + 0.02), Vector3(OVEN.x + 0.3, 0.68, z + 0.13), KeepModels.ORANGE)
		for i: int in 3:
			CoopWork._round(m, Vector3(OVEN.x - 0.42 + 0.42 * i, 0.58, z + 0.2), 0.11, 0.1, Color("#c98a45", 0.0))
	_chimney(m, OVEN + Vector3(-0.3, 1.4, -0.95), OVEN + Vector3(0.3, 3.1, -0.4), false, 75)
	m.beam(OVEN + Vector3(1.35, 0.05, 0.7), OVEN + Vector3(1.15, 2.0, 0.35), 0.05, LIGHT)
	m.box(OVEN + Vector3(0.98, 1.9, 0.3), OVEN + Vector3(1.32, 2.35, 0.36), LIGHT)


## The window the soup comes out of, with a striped awning.
static func _hatch(m: MeshBuilder, detail: bool) -> void:
	var z := K[2].y
	m.box(Vector3(HATCH_X - 1.05, SILL - 0.16, z - 0.03), Vector3(HATCH_X + 1.05, 2.3, z + 0.07), TIMBER)
	m.box(Vector3(HATCH_X - 0.9, SILL, z), Vector3(HATCH_X + 0.9, 2.14, z + 0.09), Color("#4a3a2c", 0.0))
	m.box(Vector3(HATCH_X - 1.1, SILL - 0.08, z - 0.3), Vector3(HATCH_X + 1.1, SILL, z + 0.5), LIGHT, true)
	for s: int in [-1, 1]:
		m.beam(Vector3(HATCH_X + s * 0.95, 0.55, z + 0.02), Vector3(HATCH_X + s * 0.95, SILL - 0.08, z + 0.42), 0.09, WOOD)
		m.beam(Vector3(HATCH_X + s * 1.15, 2.1, z + 1.15), Vector3(HATCH_X + s * 1.15, 1.85, z + 0.02), 0.08, WOOD)
	for i: int in 8 if detail else 4:
		var wide := 2.5 / (8 if detail else 4)
		var x := HATCH_X - 1.25 + i * wide
		var c := BLUE if i % 2 else WHITE
		m.quad(Vector3(x, 2.1, z + 1.2), Vector3(x + wide, 2.1, z + 1.2), Vector3(x + wide, 2.75, z + 0.02), Vector3(x, 2.75, z + 0.02), Vector3(0, 0.87, 0.48), c)
		m.quad(Vector3(x, 2.08, z + 1.2), Vector3(x + wide, 2.08, z + 1.2), Vector3(x + wide, 2.73, z + 0.02), Vector3(x, 2.73, z + 0.02), Vector3(0, -0.87, -0.48), YardParts.tint(c, 0.8))
		m.box(Vector3(x, 1.94, z + 1.18), Vector3(x + wide, 2.1, z + 1.21), YardParts.tint(c, 0.95), true)
	if detail:
		# a sign with a ladle and a bowl; what is in it stands nowhere
		m.box(Vector3(1.55, 1.25, z + 0.02), Vector3(1.85, 1.75, z + 0.08), LIGHT, true)
		m.box(Vector3(1.6, 1.33, z + 0.08), Vector3(1.8, 1.43, z + 0.1), Color("#c98c3a", 0.0))
		m.beam(Vector3(1.7, 1.43, z + 0.1), Vector3(1.78, 1.7, z + 0.1), 0.03, IRON)


static func _table(m: MeshBuilder, x: float, detail: bool) -> void:
	m.box(Vector3(x - 1.15, TABLE_Y - 0.09, TABLE_Z - 0.38), Vector3(x + 1.15, TABLE_Y, TABLE_Z + 0.38), LIGHT, true)
	for s: int in [-1, 1]:
		m.box(Vector3(x + s * 0.85 - 0.07, 0.05, TABLE_Z - 0.28), Vector3(x + s * 0.85 + 0.07, TABLE_Y - 0.09, TABLE_Z + 0.28), WOOD)
		var z := TABLE_Z + s * 0.75
		m.box(Vector3(x - 1.1, SEAT - 0.07, z - 0.17), Vector3(x + 1.1, SEAT, z + 0.17), LIGHT, true)
		if detail:
			for k: int in [-1, 1]:
				m.box(Vector3(x + k * 0.8 - 0.06, 0.05, z - 0.13), Vector3(x + k * 0.8 + 0.06, SEAT - 0.07, z + 0.13), WOOD)
	if detail:
		# bread in a basket and a jug in the middle
		m.box(Vector3(x - 0.16, TABLE_Y, TABLE_Z - 0.12), Vector3(x + 0.16, TABLE_Y + 0.08, TABLE_Z + 0.12), YardParts.tint(LIGHT, 1.15))
		for i: int in 3:
			m.box(Vector3(x - 0.13 + i * 0.09, TABLE_Y + 0.06, TABLE_Z - 0.08), Vector3(x - 0.05 + i * 0.09, TABLE_Y + 0.15, TABLE_Z + 0.08), Color("#c98a45", 0.0))
		CoopWork._round(m, Vector3(x + 0.95, TABLE_Y, TABLE_Z), 0.07, 0.2, Color("#8a5a3a", 0.0))


## From the wall outwards in two steps.
static func _buttress(m: MeshBuilder, s: int, z: float, y0: float, y1: float, detail: bool) -> void:
	for k: int in 2:
		var far: float = 2.6 + [0.62, 0.34][k]
		var a := maxf(y0, [0.0, 1.9][k] as float)
		var b := minf(y1, [1.9, 3.1][k] as float)
		if b - a < 0.05:
			continue
		KeepModels.block(m, Vector3(minf(s * 2.6, s * far), a, z - 0.24), Vector3(maxf(s * 2.6, s * far), b, z + 0.24), detail, 81 + k)
		if b == [1.9, 3.1][k]:
			var n: float = 2.6 + [0.34, 0.0][k]
			m.quad(Vector3(s * (far + 0.05), b, z - 0.28), Vector3(s * (far + 0.05), b, z + 0.28), Vector3(s * n, b + 0.32, z + 0.28), Vector3(s * n, b + 0.32, z - 0.28), Vector3(s * 0.7, 0.7, 0), Color(WallsView.COPING, 0.0))
			for e: int in [-1, 1]:
				m.quad(Vector3(s * far, b, z + e * 0.24), Vector3(s * n, b, z + e * 0.24), Vector3(s * n, b + 0.3, z + e * 0.24), Vector3(s * n, b + 0.3, z + e * 0.24), Vector3(0, 0, e), Color(WallsView.COPING, 0.0))


## A tall pointed window of little coloured panes, the same from inside and outside.
static func _stained(m: MeshBuilder, at: Vector2, out: Vector3, from: float, to: float, salt: int, detail: bool) -> void:
	var along := Vector3(out.z, 0, -out.x).abs()
	var o := out.abs()
	var rows := 7
	for side: int in 2:
		var p := Vector3(at.x, 0, at.y) - out * THICK * side
		for i: int in rows:
			var y := 1.15 + i * 0.28
			if y < from - 0.01 or y + 0.28 > to + 0.12:
				continue
			var h: float = 0.4 if i < 5 else 0.28 if i == 5 else 0.14
			m.box(p - along * (h + 0.12) - o * 0.06 + Vector3(0, y - (0.12 if i == 0 else 0.0), 0), p + along * (h + 0.12) + o * 0.06 + Vector3(0, y + 0.28 + (0.12 if i == 6 else 0.0), 0), Color(WallsView.COPING, 0.0), true)
			if not detail:
				m.box(p - along * h - o * 0.085 + Vector3(0, y, 0), p + along * h + o * 0.085 + Vector3(0, y + 0.28, 0), GLASSES[posmod(i + salt, 5)], true)
				continue
			for k: int in 3:
				var c := GLASSES[floori(YardParts.dice(i * 3 + k, salt) * 4.99)]
				if i in [2, 3] and k == 1:
					c = GLASSES[1]
				m.box(p + along * (h * (-1.0 + k * 0.6667) + 0.012) - o * 0.085 + Vector3(0, y + 0.012, 0), p + along * (h * (-1.0 + (k + 1) * 0.6667) - 0.012) + o * 0.085 + Vector3(0, y + 0.268, 0), c, true)


## The round window over the altar: a golden sun on blue.
static func _sun_window(m: MeshBuilder, z: float, out: float) -> void:
	var at := Vector3(0, 2.75, z)
	var n := 12
	for i: int in n:
		var a := Vector2.from_angle(i * TAU / n)
		var b := Vector2.from_angle((i + 1) * TAU / n)
		for ring: Array in [[0.0, 0.3, GLASSES[1], 0.1], [0.3, 0.72, GLASSES[1] if i % 2 else GLASSES[0], 0.09], [0.72, 0.9, GLASSES[2] if i % 3 == 0 else GLASSES[0], 0.09], [0.9, 1.06, Color(WallsView.COPING, 0.0), 0.12]]:
			var r0: float = ring[0]
			var r1: float = ring[1]
			var d := Vector3(0, 0, float(ring[3]) * out)
			m.quad(at + d + Vector3(a.x * r0, a.y * r0, 0), at + d + Vector3(b.x * r0, b.y * r0, 0), at + d + Vector3(b.x * r1, b.y * r1, 0), at + d + Vector3(a.x * r1, a.y * r1, 0), Vector3(0, 0, out), ring[2])


static func _stepped(m: MeshBuilder, z: float, out: int, detail: bool) -> void:
	var steps := 6
	var lo := z - 0.38 if out > 0 else z
	for i: int in steps:
		var h := 2.75 * (1.0 - float(i) / steps)
		var y := lerpf(N_WALL, N_RIDGE + 0.05, float(i) / steps)
		var top := lerpf(N_WALL, N_RIDGE + 0.05, (i + 1.0) / steps) + 0.12
		KeepModels.block(m, Vector3(-h, y, lo), Vector3(h, top, lo + 0.38), detail, 90 + i)
		var next := 2.75 * (1.0 - (i + 1.0) / steps)
		for s: int in [-1, 1]:
			m.box(Vector3(minf(s * h, s * (next - 0.03)) - 0.03, top, lo - 0.05), Vector3(maxf(s * h, s * (next - 0.03)) + 0.03, top + 0.09, lo + 0.43), Color(WallsView.COPING, 0.0), true)
	if out < 0:
		_sun_window(m, z, -1.0)


static func _tower_low(m: MeshBuilder, detail: bool, y0: float, y1: float) -> void:
	var r := TOWER
	var plan: Array[Vector2] = [Vector2(r.position.x, r.position.y - 0.02), Vector2(r.end.x, r.position.y - 0.02), r.end, Vector2(r.position.x, r.end.y)]
	_shell(m, plan, y0, y1, detail, 0)
	if detail:
		KeepModels._corners(m, r.end, Vector2(1, 1), maxf(y0, 0.5), y1 - 0.05)
		KeepModels._corners(m, Vector2(r.position.x, r.end.y), Vector2(-1, 1), maxf(y0, 0.5), y1 - 0.05)
	if y1 > 4.0:
		# a golden sun over the door
		var at := Vector3(0, 3.55, r.end.y)
		m.box(at + Vector3(-0.52, -0.52, 0), at + Vector3(0.52, 0.52, 0.05), BLUE)
		for i: int in 4:
			var ray := MeshBuilder.new()
			ray.box(Vector3(-0.42, -0.045, 0), Vector3(0.42, 0.045, 0.03), GOLD)
			m.append(ray, Transform3D(Basis(Vector3.BACK, i * PI / 4.0), at + Vector3(0, 0, 0.05)))
		m.box(at + Vector3(-0.19, -0.19, 0.05), at + Vector3(0.19, 0.19, 0.11), YardParts.tint(GOLD, 1.1))
		m.box(Vector3(r.position.x - 0.1, BELFRY - 0.16, r.position.y - 0.1), Vector3(r.end.x + 0.1, BELFRY + 0.02, r.end.y + 0.1), Color(WallsView.COPING, 0.0), true)


static func _belfry(m: MeshBuilder, detail: bool) -> void:
	var r := TOWER
	for x: float in [r.position.x, r.end.x - 0.42]:
		for z: float in [r.position.y, r.end.y - 0.42]:
			KeepModels.block(m, Vector3(x, BELFRY, z), Vector3(x + 0.42, BELFRY_TOP, z + 0.42), detail, 97)
	for side: int in 4:
		# the head of each opening
		var along := side < 2
		for k: int in 2:
			var lo := Vector3(r.position.x + 0.42, BELFRY_TOP - 0.2 - 0.2 * k, r.position.y)
			var hi := Vector3(r.end.x - 0.42, BELFRY_TOP - 0.2 * k, r.position.y + 0.42)
			if not along:
				lo = Vector3(r.position.x, lo.y, r.position.y + 0.42)
				hi = Vector3(r.position.x + 0.42, hi.y, r.end.y - 0.42)
			if side % 2:
				var by := Vector3(0, 0, r.size.y - 0.42) if along else Vector3(r.size.x - 0.42, 0, 0)
				lo += by
				hi += by
			if k == 0:
				m.box(lo, hi, Color(WallsView.COPING, 0.0), true)
				continue
			var span := Vector3(0.28, 0, 0) if along else Vector3(0, 0, 0.28)
			m.box(lo, Vector3(lo.x, hi.y, lo.z) + span + (Vector3(0, 0, 0.42) if along else Vector3(0.42, 0, 0)), Color(WallsView.COPING, 0.0), true)
			m.box(Vector3(hi.x, lo.y, hi.z) - span - (Vector3(0, 0, 0.42) if along else Vector3(0.42, 0, 0)), hi, Color(WallsView.COPING, 0.0), true)
	m.beam(Vector3(r.position.x + 0.2, BELFRY_TOP - 0.12, BELL.z), Vector3(r.end.x - 0.2, BELFRY_TOP - 0.12, BELL.z), 0.16, TIMBER)
	var mid := r.get_center()
	var rows := 9 if detail else 1
	for i: int in rows:
		for side: int in 4:
			var d: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][side]
			var s := Vector2(d.y, -d.x)
			var a := 1.75 * (1.0 - float(i) / rows)
			var b := 1.75 * (1.0 - (i + 1.0) / rows)
			var y0 := lerpf(BELFRY_TOP - 0.08, TIP, float(i) / rows) + 0.05
			var y1 := lerpf(BELFRY_TOP - 0.08, TIP, (i + 1.0) / rows)
			var tiles := maxi(roundi(a / 0.4), 1) if detail else 1
			for k: int in tiles:
				var t0 := -1.0 + 2.0 * k / tiles
				var t1 := -1.0 + 2.0 * (k + 1.0) / tiles
				var c := slates()[floori(YardParts.dice(i * 7 + k, side) * 3.99)]
				var p0 := mid + d * a + s * a * t0
				var p1 := mid + d * a + s * a * t1
				var q0 := mid + d * b + s * b * t0
				var q1 := mid + d * b + s * b * t1
				m.quad(Vector3(p0.x, y0, p0.y), Vector3(p1.x, y0, p1.y), Vector3(q1.x, y1, q1.y), Vector3(q0.x, y1, q0.y), Vector3(d.x * 0.84, 0.54, d.y * 0.84), c)
				m.quad(Vector3(p0.x, y0 - 0.1, p0.y), Vector3(p1.x, y0 - 0.1, p1.y), Vector3(p1.x, y0, p1.y), Vector3(p0.x, y0, p0.y), Vector3(d.x, 0, d.y), YardParts.tint(c, 0.75))
	m.quad(Vector3(mid.x - 1.75, BELFRY_TOP - 0.08, mid.y - 1.75), Vector3(mid.x + 1.75, BELFRY_TOP - 0.08, mid.y - 1.75), Vector3(mid.x + 1.75, BELFRY_TOP - 0.08, mid.y + 1.75), Vector3(mid.x - 1.75, BELFRY_TOP - 0.08, mid.y + 1.75), Vector3.DOWN, YardParts.tint(WOOD, 0.75))
	# the golden sun on the top
	var tip := Vector3(mid.x, TIP + 0.55, mid.y)
	m.box(Vector3(mid.x - 0.04, TIP - 0.1, mid.y - 0.04), Vector3(mid.x + 0.04, TIP + 0.4, mid.y + 0.04), GOLD)
	m.box(tip + Vector3(-0.15, -0.15, -0.05), tip + Vector3(0.15, 0.15, 0.05), YardParts.tint(GOLD, 1.1), true)
	for i: int in 4:
		var ray := MeshBuilder.new()
		ray.box(Vector3(-0.34, -0.03, -0.025), Vector3(0.34, 0.03, 0.025), GOLD, true)
		m.append(ray, Transform3D(Basis(Vector3.BACK, i * PI / 4.0), tip))
	if not detail:
		bell(m, BELL)


static func bell(m: MeshBuilder, at: Vector3) -> void:
	CoopWork._round(m, at + Vector3(0, -0.22, 0), 0.16, 0.16, GOLD)
	CoopWork._round(m, at + Vector3(0, -0.5, 0), 0.27, 0.28, YardParts.tint(GOLD, 0.95))
	CoopWork._round(m, at + Vector3(0, -0.72, 0), 0.38, 0.22, YardParts.tint(GOLD, 0.88))
	CoopWork._round(m, at + Vector3(0, -0.78, 0), 0.42, 0.07, YardParts.tint(GOLD, 1.08))
	m.box(at + Vector3(-0.05, -0.08, -0.05), at + Vector3(0.05, 0.06, 0.05), IRON)
	m.box(at + Vector3(-0.07, -0.92, -0.07), at + Vector3(0.07, -0.78, 0.07), IRON, true)


# --- inside -------------------------------------------------------------------------------------------------

static func _inside(m: MeshBuilder, def: BuildingDef) -> void:
	match def.id:
		Garrison.BARRACKS:
			_sleeping_room(m)
		Garrison.KITCHEN:
			_cooking_room(m)
		Garrison.CHAPEL:
			_nave(m)


static func _sleeping_room(m: MeshBuilder) -> void:
	YardParts.floor_boards(m, Rect2(-5.22, -4.22, 10.44, 3.14), FLOOR, true)
	YardParts.floor_boards(m, Rect2(-5.22, -1.08, 5.44, 5.0), FLOOR, true)
	for n: int in BUNKS.size():
		_bunk(m, BUNKS[n], n)
	# an iron-bound stove of tiles, a kettle on it, boots that dry in a row
	var s := STOVE
	KeepModels.block(m, s + Vector3(-0.55, 0, -0.5), s + Vector3(0.55, 0.3, 0.5), true, 63)
	m.box(s + Vector3(-0.48, 0.3, -0.45), s + Vector3(0.48, 1.15, 0.42), Color("#4f7f94", 0.0))
	for i: int in 9:
		@warning_ignore("integer_division")
		var at := s + Vector3(-0.44 + 0.3 * (i % 3), 0.34 + 0.27 * (i / 3), 0.42)
		m.box(at, at + Vector3(0.27, 0.24, 0.02), YardParts.tint(Color("#5f94a8", 0.0), 0.92 + 0.14 * YardParts.dice(i, 3)))
	m.box(s + Vector3(-0.2, 0.34, 0.43), s + Vector3(0.2, 0.66, 0.47), IRON)
	m.box(s + Vector3(-0.14, 0.4, 0.46), s + Vector3(0.14, 0.58, 0.48), KeepModels.ORANGE)
	m.box(s + Vector3(-0.54, 1.15, -0.5), s + Vector3(0.54, 1.25, 0.48), IRON, true)
	m.beam(s + Vector3(0, 1.25, -0.2), s + Vector3(0, 2.3, -0.2), 0.2, IRON)
	CoopWork._round(m, s + Vector3(0.25, 1.25, 0.12), 0.15, 0.2, Color("#8f5a3a", 0.0))
	for i: int in 4:
		var x := 2.15 + i * 0.4
		for k: int in 2:
			m.box(Vector3(x + k * 0.15, FLOOR, -3.95), Vector3(x + 0.12 + k * 0.15, FLOOR + 0.34, -3.8), YardParts.tint(Color("#5a3b25", 0.0), 0.9 + 0.1 * i))
			m.box(Vector3(x + k * 0.15, FLOOR, -3.8), Vector3(x + 0.12 + k * 0.15, FLOOR + 0.12, -3.65), YardParts.tint(Color("#5a3b25", 0.0), 0.9 + 0.1 * i))
	# the bench where boots are made to shine
	var b := BENCH
	m.box(Vector3(b.position.x, FLOOR + SEAT - 0.07, b.position.y), Vector3(b.end.x, FLOOR + SEAT, b.end.y), LIGHT, true)
	for x: float in [b.position.x + 0.15, b.end.x - 0.28]:
		m.box(Vector3(x, FLOOR, b.position.y + 0.04), Vector3(x + 0.13, FLOOR + SEAT - 0.07, b.end.y - 0.04), WOOD)
	m.box(Vector3(3.35, FLOOR, -2.25), Vector3(3.65, FLOOR + 0.12, -2.05), DARK)
	# a table with draughts that were never finished, stools around it
	m.box(Vector3(-4.6, FLOOR + 0.68, 0.7), Vector3(-3.3, FLOOR + 0.78, 1.7), LIGHT, true)
	for x: float in [-4.5, -3.52]:
		for z: float in [0.8, 1.48]:
			m.box(Vector3(x, FLOOR, z), Vector3(x + 0.12, FLOOR + 0.68, z + 0.12), WOOD)
	for i: int in 16:
		@warning_ignore("integer_division")
		var at := Vector3(-4.2 + 0.12 * (i % 4), FLOOR + 0.78, 0.95 + 0.12 * (i / 4))
		@warning_ignore("integer_division")
		m.box(at, at + Vector3(0.12, 0.02, 0.12), WHITE if (i + i / 4) % 2 else TIMBER)
		if i in [1, 4, 11, 14]:
			m.box(at + Vector3(0.03, 0.02, 0.03), at + Vector3(0.09, 0.05, 0.09), RED if i < 8 else GOLD)
	for p: Vector2 in [Vector2(-3.95, 2.15), Vector2(-3.95, 0.25), Vector2(-5.0, 1.2)]:
		m.box(Vector3(p.x - 0.18, FLOOR + 0.38, p.y - 0.18), Vector3(p.x + 0.18, FLOOR + SEAT, p.y + 0.18), LIGHT, true)
		m.box(Vector3(p.x - 0.11, FLOOR, p.y - 0.11), Vector3(p.x + 0.11, FLOOR + 0.38, p.y + 0.11), WOOD)
	# spears in a rack, helmets on pegs, shields, chests with names
	m.box(Vector3(-0.02, FLOOR, 0.3), Vector3(0.18, FLOOR + 0.18, 2.5), WOOD)
	m.box(Vector3(0.06, FLOOR + 1.15, 0.3), Vector3(0.18, FLOOR + 1.27, 2.5), WOOD)
	for i: int in 6:
		var z := 0.5 + i * 0.36
		m.beam(Vector3(-0.02, FLOOR + 0.1, z), Vector3(0.14, FLOOR + 1.9, z), 0.05, LIGHT)
		m.box(Vector3(0.1, FLOOR + 1.88, z - 0.05), Vector3(0.17, FLOOR + 2.15, z + 0.05), Color("#9aa4ad", 0.0))
	for i: int in 3:
		_chest(m, Vector3(-4.75 + i * 1.2, FLOOR, 3.5) if i else Vector3(-4.75, FLOOR, 3.5), [BLUE, RED, GOLD][i])
	m.level(Vector2(-3.2, -0.7), Vector2(-1.4, 0.6), FLOOR + 0.012, RED)
	m.level(Vector2(-3.05, -0.55), Vector2(-1.55, 0.45), FLOOR + 0.02, YardParts.tint(WHITE, 0.92))


static func _chest(m: MeshBuilder, at: Vector3, c: Color) -> void:
	if absf(at.x + 2.35) < 0.6:
		return  # the way to the door
	m.box(at + Vector3(-0.42, 0, -0.27), at + Vector3(0.42, 0.38, 0.27), LIGHT)
	m.box(at + Vector3(-0.45, 0.38, -0.3), at + Vector3(0.45, 0.5, 0.3), WOOD)
	m.box(at + Vector3(-0.06, 0.28, -0.31), at + Vector3(0.06, 0.44, -0.27), IRON)
	m.box(at + Vector3(-0.3, 0.1, -0.285), at + Vector3(-0.12, 0.26, -0.27), c)


## Two beds, one over the other, a ladder at the foot; no blanket lies quite like the next one.
static func _bunk(m: MeshBuilder, x: float, n: int) -> void:
	var z0 := BUNK_Z.x
	var z1 := BUNK_Z.y
	for s: int in [-1, 1]:
		for z: float in [z0, z1]:
			m.beam(Vector3(x + s * 0.47, FLOOR, z), Vector3(x + s * 0.47, FLOOR + 1.95, z), 0.1, TIMBER)
	for k: int in 2:
		var y := FLOOR + BEDS[k]
		m.box(Vector3(x - 0.47, y - 0.16, z0), Vector3(x + 0.47, y - 0.06, z1), LIGHT, true)
		m.box(Vector3(x - 0.42, y - 0.06, z0 + 0.04), Vector3(x + 0.42, y + 0.05, z1 - 0.04), YardParts.tint(WHITE, 0.95))
		m.box(Vector3(x - 0.27, y + 0.05, z0 + 0.06), Vector3(x + 0.27, y + 0.15, z0 + 0.38), WHITE)
		var c: Color = [BLUE, Color("#4f6f96", 0.0), Color("#8c3a34", 0.0), Color("#6b7c4f", 0.0)][(n + k * 2) % 4]
		# folded at the foot: whoever lies there has it on the legs
		m.box(Vector3(x - 0.44, y + 0.05, z1 - 0.62), Vector3(x + 0.44, y + 0.13 + 0.03 * (n % 2), z1 - 0.06), c, true)
		m.box(Vector3(x - 0.445, y + 0.07, z1 - 0.5), Vector3(x + 0.445, y + 0.165, z1 - 0.44), GOLD)
	for y: int in 4:
		m.beam(Vector3(x + 0.12, FLOOR + 0.3 + y * 0.36, z1 + 0.06), Vector3(x + 0.47, FLOOR + 0.3 + y * 0.36, z1 + 0.06), 0.05, LIGHT)


static func _cooking_room(m: MeshBuilder) -> void:
	m.box(Vector3(-1.82, 0.05, -3.62), Vector3(4.82, FLOOR, 0.52), YardParts.tint(WallsView.JOINT, 1.0))
	for i: int in 60:
		@warning_ignore("integer_division")
		var at := Vector2(-1.82 + 0.664 * (i % 10), -3.62 + 0.69 * (i / 10))
		var c := YardParts.tint(Color("#b98a66", 0.0), 0.85 + 0.25 * YardParts.dice(i, 9))
		m.level(at + Vector2(0.015, 0.015), at + Vector2(0.65, 0.675), FLOOR + 0.006, c)
	# the hearth under its hood
	var h := HEARTH
	for s: int in [-1, 1]:
		KeepModels.block(m, Vector3(h.x + s * 1.1 - 0.22, FLOOR, -3.62), Vector3(h.x + s * 1.1 + 0.22, FLOOR + 1.35, -2.75), true, 73)
	m.box(Vector3(h.x - 0.9, FLOOR, -3.62), Vector3(h.x + 0.9, FLOOR + 0.12, -2.7), Color("#4b4642", 0.0))
	m.box(Vector3(h.x - 1.4, FLOOR + 1.35, -3.62), Vector3(h.x + 1.4, FLOOR + 1.55, -2.65), Color(WallsView.COPING, 0.0), true)
	m.box(Vector3(h.x - 0.88, FLOOR, -3.63), Vector3(h.x + 0.88, FLOOR + 1.35, -3.58), Color("#2f2a28", 0.0))
	m.beam(Vector3(h.x - 0.88, FLOOR + 1.22, KETTLE.z), Vector3(h.x + 0.88, FLOOR + 1.22, KETTLE.z), 0.05, IRON)
	for i: int in 3:
		m.beam(Vector3(h.x - 0.4, FLOOR + 0.17 + 0.06 * i, KETTLE.z - 0.15 + 0.15 * i), Vector3(h.x + 0.4, FLOOR + 0.17 + 0.06 * i, KETTLE.z + 0.12 - 0.12 * i), 0.1, WOOD)
	# pans in a row by size; the biggest is called Helga
	for i: int in 4:
		var x := -1.3 + i * 0.4
		var r := 0.17 - 0.025 * i
		m.beam(Vector3(x, 1.62, -3.58), Vector3(x, 1.35, -3.56), 0.035, IRON)
		m.box(Vector3(x - r, 1.35 - r * 2.0, -3.6), Vector3(x + r, 1.35, -3.53), [Color("#a8683c", 0.0), IRON, Color("#a8683c", 0.0), IRON][i], true)
	m.beam(Vector3(-1.6, 1.63, -3.58), Vector3(0.1, 1.63, -3.58), 0.06, WOOD)
	# the board where things are cut
	var b := BOARD
	m.box(Vector3(b.position.x, FLOOR + 0.66, b.position.y), Vector3(b.end.x, FLOOR + 0.78, b.end.y), LIGHT, true)
	for x: float in [b.position.x + 0.08, b.end.x - 0.22]:
		m.box(Vector3(x, FLOOR, b.position.y + 0.1), Vector3(x + 0.14, FLOOR + 0.66, b.end.y - 0.1), WOOD)
	m.box(Vector3(-1.2, FLOOR + 0.78, -2.25), Vector3(-0.95, FLOOR + 1.0, -2.0), Color("#8a5a3a", 0.0), true)
	m.box(Vector3(0.05, FLOOR + 0.78, -2.3), Vector3(0.25, FLOOR + 0.9, -2.1), Color("#e07b35", 0.0), true)
	# the counter behind the window
	m.box(Vector3(HATCH_X - 1.15, FLOOR, 0.1), Vector3(HATCH_X + 1.15, SILL - 0.08, 0.52), WOOD)
	m.box(Vector3(HATCH_X - 1.2, SILL - 0.08, 0.05), Vector3(HATCH_X + 1.2, SILL, 0.9), LIGHT, true)
	# shelves with bowls and jars, a sack, barrels
	for y: float in [0.75, 1.3]:
		m.box(Vector3(4.5, FLOOR + y - 0.05, -3.4), Vector3(4.82, FLOOR + y, -1.1), LIGHT, true)
		for i: int in 5:
			var z := -3.2 + i * 0.44
			CoopWork._round(m, Vector3(4.66, FLOOR + y, z), 0.11, 0.16 + 0.06 * (i % 2), [Color("#8a5a3a", 0.0), WHITE, Color("#5f94a8", 0.0)][(i + roundi(y)) % 3])
	PortMeshes._barrel(m, Vector3(-1.45, FLOOR, -0.15))
	PortMeshes._barrel(m, Vector3(-1.4, FLOOR, 0.35))


static func _nave(m: MeshBuilder) -> void:
	m.box(Vector3(-2.22, 0.05, -5.02), Vector3(2.22, FLOOR, 2.3), YardParts.tint(WallsView.JOINT, 1.0))
	for i: int in 66:
		@warning_ignore("integer_division")
		var row := i / 6
		var at := Vector2(-2.22 + 0.74 * (i % 6), -5.02 + 0.665 * row)
		var c := WallsView.PAVING[(i + row) % 2]
		m.level(at + Vector2(0.01, 0.01), at + Vector2(0.73, 0.655), FLOOR + 0.006, YardParts.tint(Color(c.r, c.g, c.b, 0.0), 1.05 if (i + row) % 2 else 0.9))
	m.box(Vector3(-0.95, 0.05, 2.28), Vector3(0.95, FLOOR, 4.55), YardParts.tint(WallsView.JOINT, 1.08))
	m.box(Vector3(-0.62, FLOOR, 1.9), Vector3(0.62, FLOOR + 0.01, 2.75), YardParts.tint(WallsView.JOINT, 1.1))
	m.level(Vector2(-0.45, -3.6), Vector2(0.45, 4.4), FLOOR + 0.012, GOLD)
	m.level(Vector2(-0.38, -3.53), Vector2(0.38, 4.33), FLOOR + 0.02, BLUE)
	# the back wall stays, with the sun in it
	KeepModels.block(m, Vector3(-2.6, CUT, -5.4), Vector3(2.6, N_WALL, -5.0), true, 88)
	KeepModels.block(m, Vector3(-1.5, N_WALL, -5.4), Vector3(1.5, N_WALL + 0.35, -5.0), true, 89)
	_sun_window(m, -5.0, 1.0)
	_sun_window(m, -5.4, -1.0)
	for z: float in PEWS:
		for s: int in [-1, 1]:
			var x0 := minf(s * 0.52, s * 2.12)
			var x1 := maxf(s * 0.52, s * 2.12)
			m.box(Vector3(x0, FLOOR + SEAT - 0.07, z - 0.17), Vector3(x1, FLOOR + SEAT, z + 0.2), LIGHT, true)
			m.box(Vector3(x0, FLOOR + 0.1, z + 0.2), Vector3(x1, FLOOR + 0.92, z + 0.27), YardParts.tint(LIGHT, 0.92), true)
			for x: float in [x0, x1 - 0.09]:
				m.box(Vector3(x, FLOOR, z - 0.2), Vector3(x + 0.09, FLOOR + 0.98, z + 0.28), WOOD)
	# two steps, the table with a blue cloth, and a golden sun on it
	m.box(Vector3(-1.3, FLOOR, -5.0), Vector3(1.3, FLOOR + 0.12, -3.55), Color(WallsView.COPING, 0.0))
	m.box(ALTAR + Vector3(-0.85, 0.12, -0.35), ALTAR + Vector3(0.85, 0.95, 0.3), Color(WallsView.COPING, 0.0))
	m.box(ALTAR + Vector3(-0.92, 0.95, -0.4), ALTAR + Vector3(0.92, 1.03, 0.36), WHITE, true)
	m.box(ALTAR + Vector3(-0.4, 0.35, 0.3), ALTAR + Vector3(0.4, 1.035, 0.37), BLUE)
	m.box(ALTAR + Vector3(-0.4, 0.31, 0.3), ALTAR + Vector3(0.4, 0.36, 0.375), GOLD)
	m.box(ALTAR + Vector3(-0.1, 0.6, 0.37), ALTAR + Vector3(0.1, 0.8, 0.385), GOLD)
	for s: int in [-1, 1]:
		m.box(ALTAR + Vector3(s * 0.65 - 0.05, 1.03, -0.05), ALTAR + Vector3(s * 0.65 + 0.05, 1.09, 0.05), GOLD)
		m.box(ALTAR + Vector3(s * 0.65 - 0.03, 1.09, -0.03), ALTAR + Vector3(s * 0.65 + 0.03, 1.36, 0.03), WHITE)
	for i: int in 5:
		m.box(ALTAR + Vector3(-0.16 + 0.08 * i, 1.03, -0.22), ALTAR + Vector3(-0.1 + 0.08 * i, 1.24 + 0.05 * (i % 2), -0.14), HouseModels.GREEN)
		m.box(ALTAR + Vector3(-0.17 + 0.08 * i, 1.22 + 0.05 * (i % 2), -0.23), ALTAR + Vector3(-0.09 + 0.08 * i, 1.31 + 0.05 * (i % 2), -0.13), [RED, WHITE, GOLD][i % 3])
	# the iron stand for the candles of the ships
	m.box(CANDLES + Vector3(-0.06, 0, -0.06), CANDLES + Vector3(0.06, 0.8, 0.06), IRON)
	m.box(CANDLES + Vector3(-0.3, 0, -0.2), CANDLES + Vector3(0.3, 0.05, 0.2), IRON)
	for k: int in 3:
		m.box(CANDLES + Vector3(-0.4, 0.74 + 0.14 * k, 0.16 - 0.2 * k), CANDLES + Vector3(0.4, 0.78 + 0.14 * k, 0.3 - 0.2 * k), IRON, true)
	# tie beams on posts; little ships hang from them
	for z: float in [-2.55, 0.15]:
		for s: int in [-1, 1]:
			m.beam(Vector3(s * 2.2, CUT, z), Vector3(s * 2.2, 2.95, z), 0.13, TIMBER)
			m.beam(Vector3(s * 2.2, 2.4, z), Vector3(s * 1.65, 2.95, z), 0.1, TIMBER)
		m.beam(Vector3(-2.3, 2.95, z), Vector3(2.3, 2.95, z), 0.15, TIMBER)


## A model of a ship as sailors give it to a chapel, so long (m).
static func votive(m: MeshBuilder) -> void:
	m.box(Vector3(-0.09, 0, -0.32), Vector3(0.09, 0.11, 0.24), YardParts.tint(WOOD, 1.1))
	m.box(Vector3(-0.06, -0.05, -0.28), Vector3(0.06, 0, 0.2), YardParts.tint(WOOD, 0.85))
	m.box(Vector3(-0.1, 0.08, -0.34), Vector3(0.1, 0.11, 0.26), GOLD)
	m.box(Vector3(-0.08, 0.11, -0.33), Vector3(0.08, 0.2, -0.18), YardParts.tint(WOOD, 1.2))
	m.beam(Vector3(0, 0.1, 0.24), Vector3(0, 0.22, 0.42), 0.025, LIGHT)
	for i: int in 2:
		var z := 0.1 - 0.24 * i
		m.beam(Vector3(0, 0.1, z), Vector3(0, 0.55 - 0.06 * i, z), 0.025, LIGHT)
		m.box(Vector3(-0.15 + 0.02 * i, 0.19, z + 0.015), Vector3(0.15 - 0.02 * i, 0.34, z + 0.03), WHITE)
		m.box(Vector3(-0.11 + 0.02 * i, 0.36, z + 0.015), Vector3(0.11 - 0.02 * i, 0.47, z + 0.03), WHITE)
	m.box(Vector3(-0.005, 0.5, -0.02), Vector3(0.005, 0.56, 0.1), BLUE)
	m.beam(Vector3(0, 0.45, 0.0), Vector3(0, 0.95, 0.0), 0.012, HouseModels.ROPE)
