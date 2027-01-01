class_name TowerModels
extends RefCounted
## Meshes of castle towers (CastleTower) in the stone of the walls around (WallsView), in three parts: what lies below the room at the
## level of the walkway, the storeys above it with the battlements, and the roof. Looking into the room or standing on top,
## the player does not see the parts in the way.

const GLASS := HouseModels.GLASS
const PANE := Color("#3b3f45", GLASS)
const SLATE: Array[Color] = [Color("#3f5478"), Color("#4a6087"), Color("#374a6b"), Color("#556c93")]
const SHINGLE: Array[Color] = [Color("#9a6536"), Color("#8a5930"), Color("#a8713f"), Color("#7d502b")]
const WOOD: Array[Color] = [Color("#9c6a3c"), Color("#8f5f35"), Color("#a87445")]
const TIMBER := Color("#6b4526")
const IRON := Color("#3c3c42")
const INNER: Array[Color] = [Color("#9b978e"), Color("#a39f95"), Color("#938f87")]
const GOLD := Color("#e6b33c")
## The gallery leans out so far (m), and its openings.
const GALLERY := 1.05
const SILL := 0.95
const LINTEL := 1.5
const EAVES := 2.35
const DOOR := 2.25
const CONE := 5.4
const SLAB := 0.3
const PARAPET := 0.8

var _walls: WallsView
var _map: RegionMap
var _t: CastleTower
var _edges: Array[WallsView.Edge] = []


func _init(walls: WallsView, map: RegionMap) -> void:
	_walls = walls
	_map = map


## [below, storeys, roof] as fine meshes, or coarse ones for afar.
func build(t: CastleTower, fine: bool) -> Array[MeshBuilder]:
	_t = t
	_find_edges(fine)
	var low := MeshBuilder.new()
	var mid := MeshBuilder.new()
	var roof := MeshBuilder.new()
	_below(low, fine)
	if t.is_gate():
		_passage(low, fine)
	if t.solid():
		_deck(low, t.top_cm() / 100.0, fine)
		for e: WallsView.Edge in _edges:
			_walls._battlements(low, e, true, fine) if absf(e.out.dot(t.front()) + 1.0) > 0.1 else _kerb(low, e)
	else:
		_storeys(mid, low, fine)
		if fine:
			_room(low)
		match t.top:
			CastleTower.Top.CONE:
				_cone(roof, fine)
			CastleTower.Top.GALLERY:
				_gallery(mid, roof, fine)
		if fine and t.is_gate():
			_dress(low, mid, roof)
	var out: Array[MeshBuilder] = [low, mid, roof]
	for m: MeshBuilder in out:
		for i: int in m.colors.size():
			if m.colors[i].a > 0.5:
				m.colors[i].a = 0.0
	return out


## The pieces of the outline as those of a wall; from afar one for every side.
func _find_edges(fine: bool) -> void:
	_edges.clear()
	var n := _t.pieces.size() if fine else _t.corners.size()
	for i: int in n:
		var e := WallsView.Edge.new()
		e.cell = -1
		if fine:
			e.a = _t.pieces[i].a
			e.b = _t.pieces[i].b
			e.out = _t.pieces[i].out
		else:
			e.a = _t.corners[i]
			e.b = _t.corners[(i + 1) % n]
			e.out = Vector2((e.b - e.a).y, -(e.b - e.a).x).normalized()
		e.at = i
		e.top = _t.top_cm() / 100.0
		e.foot = INF
		for far: float in [0.6, -0.5]:
			var q := (e.a + e.b) * 0.5 + e.out * far
			if _map.in_bounds(floori(q.x), floori(q.y)):
				e.foot = minf(e.foot, _map.height_m(floori(q.x), floori(q.y)))
		_edges.append(e)
	for i: int in n:
		_edges[i].na = _edges[(i + n - 1) % n].out
		_edges[i].nb = _edges[(i + 1) % n].out


func _wet(e: WallsView.Edge) -> bool:
	var q := (e.a + e.b) * 0.5 + e.out * 0.6
	return _map.in_bounds(floori(q.x), floori(q.y)) and _map.is_water(floori(q.x), floori(q.y)) and e.foot < _map.water_level_m() - 0.2


# --- below -------------------------------------------------------------------------------------------------

func _below(m: MeshBuilder, fine: bool) -> void:
	var floor_y := _t.floor_cm / 100.0
	for i: int in _edges.size():
		var e := _edges[i]
		if _mouth(i):
			continue
		_walls._courses(m, e, e.foot - 0.2, floor_y - (0.12 if _t.solid() else 0.0), 0.0, fine)
		if _wet(e):
			_walls._sea_foot(m, e, _map.water_level_m(), fine)
			continue
		var wide := 0.95 if _t.solid() else 0.3
		var tall := 2.3 if _t.solid() else 0.85
		var c := WallsView.DARK.lerp(WallsView.MOSS, 0.15 + 0.35 * WallsView._hash(i, 3, 5))
		if _t.solid():
			_walls._slope(m, e, 0.0, wide * 0.5, e.foot + tall * 0.5, e.foot + tall, WallsView._stone(i, 41))
			_walls._slope(m, e, wide * 0.5, wide, e.foot - 0.2, e.foot + tall * 0.5, c)
		else:
			_walls._slope(m, e, wide, wide, e.foot - 0.2, e.foot + tall * 0.65, c)
			_walls._slope(m, e, 0.0, wide, e.foot + tall * 0.65, e.foot + tall, WallsView.COPING.darkened(0.1))
	if not fine:
		return
	if _t.gate >= 0:
		_door(m, _edges[_t.gate])
	if not _t.solid():
		for i: int in _slit_pieces():
			var e := _edges[i]
			var y := floor_y - 2.7
			if not _mouth(i) and not (_t.is_gate() and absf(_t.pieces[i].out.dot(_t.front())) > 0.5) and i != _t.gate and absi(i - _t.gate) > 1 and y > maxf(e.foot, _map.water_level_m()) + 1.6:
				_slit(m, e, y)


## Oak with iron bands in a stone arch, and a step.
func _door(m: MeshBuilder, e: WallsView.Edge) -> void:
	var y := maxf(e.foot, _map.height_m(floori(e.a.lerp(e.b, 0.5).x + e.out.x * 0.9), floori(e.a.lerp(e.b, 0.5).y + e.out.y * 0.9)))
	var half := 0.56 / e.a.distance_to(e.b)
	var stone := 0.24 / e.a.distance_to(e.b)
	for s: float in [-1.0, 1.0]:
		var near := 0.5 + s * half
		_walls._block(m, e, minf(near, near + s * stone), maxf(near, near + s * stone), 0.36, -0.1, y - 0.2, y + 2.0, WallsView.COPING)
	_walls._block(m, e, 0.5 - half - stone * 0.6, 0.5 + half + stone * 0.6, 0.38, -0.1, y + 1.95, y + 2.25, WallsView.COPING.lightened(0.05))
	_walls._block(m, e, 0.5 - half * 0.6, 0.5 + half * 0.6, 0.4, -0.1, y + 2.2, y + 2.42, WallsView.COPING)
	for k: int in 4:
		_walls._block(m, e, 0.5 - half + half * 0.5 * k, 0.5 - half + half * 0.5 * (k + 1) - 0.01, 0.31, -0.1, y, y + 1.96, WOOD[k % 3].darkened(0.12))
	for h: float in [0.45, 1.45]:
		_walls._block(m, e, 0.5 - half, 0.5 + half * 0.7, 0.335, -0.1, y + h, y + h + 0.1, IRON)
	_walls._block(m, e, 0.5 + half * 0.55, 0.5 + half * 0.72, 0.36, 0.2, y + 0.92, y + 1.06, GOLD)
	_walls._block(m, e, 0.5 - half - stone, 0.5 + half + stone, 0.85, 0.3, y - 0.2, y + 0.12, WallsView.COPING.darkened(0.06))


func _slit_pieces() -> Array[int]:
	var out: Array[int] = []
	for i: int in _t.pieces.size():
		var side := _t.pieces[i].side
		var first := i
		while first > 0 and _t.pieces[first - 1].side == side:
			first -= 1
		var n := 0
		while first + n < _t.pieces.size() and _t.pieces[first + n].side == side:
			n += 1
		if _t.is_back(_t.pieces[i]):
			continue
		if n == 1 and i % 4 == 1 or n > 1 and i - first == n >> 1 and n > 2:
			out.append(i)
	return out


## A narrow window for archers; somebody has a light in there at night.
func _slit(m: MeshBuilder, e: WallsView.Edge, y: float) -> void:
	var w := 1.0 / e.a.distance_to(e.b)
	_walls._block(m, e, 0.5 - 0.24 * w, 0.5 + 0.24 * w, 0.05, -0.1, y - 0.12, y + 1.3, WallsView.COPING.darkened(0.05))
	_walls._block(m, e, 0.5 - 0.1 * w, 0.5 + 0.1 * w, 0.065, -0.1, y + 0.02, y + 1.14, PANE)


# --- storeys -----------------------------------------------------------------------------------------------

func _storeys(m: MeshBuilder, below: MeshBuilder, fine: bool) -> void:
	var low := _t.floor_cm / 100.0
	var top := _t.top_cm() / 100.0
	var ceiling := top - SLAB
	for i: int in _edges.size():
		var e := _edges[i]
		if e.out.dot(_t.front()) < -0.9 and _t.shape == CastleTower.Shape.HALF:
			_walls._bar(below, e, 0.0, 1.0, 0.03, -0.25, low - 0.25, low + 0.05, WallsView.COPING, false, false)
			_open_back(m, e, low, top)
			continue
		var door := fine and i in _t.doors
		if fine and not door:
			# the foot of the wall stays when one looks in
			_walls._courses(below, e, low, low + PARAPET, 0.0, true)
			_inside_wall(below, e, low, low + PARAPET, i)
			_walls._strip(below, e, 0.0, -CastleTower.THICK, low + PARAPET - 0.01, WallsView.COPING.darkened(0.1))
		_walls._courses(m, e, low + (DOOR if door else PARAPET if fine else 0.0), top - (0.12 if _t.top != CastleTower.Top.GALLERY else 0.0), 0.0, fine)
		if fine:
			_inside_wall(m, e, low + (DOOR if door else PARAPET), ceiling, i)
			if door:
				_doorway(m, e, low)
		if _t.top != CastleTower.Top.GALLERY and not (_t.shape == CastleTower.Shape.MID and absf(e.out.dot(_t.front())) < 0.5):
			_walls._battlements(m, e, true, fine)
	if fine:
		for i: int in _slit_pieces():
			for k: int in _t.storeys:
				if k > 0 or not _by_door(i):
					_slit(m, _edges[i], low + 1.0 + k * CastleTower.STOREY / 100.0)
		_fill(m, _inset(CastleTower.THICK), ceiling, Vector3.DOWN, WOOD[1].darkened(0.35))
	_deck(m, top, fine)
	if fine:
		# the trapdoor
		var c := _t.place(Vector2(-1.75, 1.4 if _t.shape != CastleTower.Shape.HALF else 1.6))
		m.box(Vector3(c.x - 0.5, top, c.y - 0.5), Vector3(c.x + 0.5, top + 0.1, c.y + 0.5), TIMBER)
		for k: int in 3:
			m.box(Vector3(c.x - 0.42 + k * 0.28, top + 0.1, c.y - 0.42), Vector3(c.x - 0.16 + k * 0.28, top + 0.14, c.y + 0.42), WOOD[k])


func _by_door(i: int) -> bool:
	for d: int in _t.doors:
		if _t.pieces[d].mid().distance_to(_t.pieces[i].mid()) < 2.2:
			return true
	return false


func _inside_wall(m: MeshBuilder, e: WallsView.Edge, low: float, high: float, i: int) -> void:
	var a := e.corner(false, -CastleTower.THICK)
	var b := e.corner(true, -CastleTower.THICK)
	var y := low
	var row := 0
	while y < high - 0.01:
		var to := minf(y + 0.7, high)
		m.quad(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(b.x, to, b.y), Vector3(a.x, to, a.y), Vector3(-e.out.x, 0, -e.out.y), INNER[(i * 2 + row) % 3])
		y = to
		row += 1


## The way through the wall of the tower: its cheeks, the stone above, and light stones round it.
func _doorway(m: MeshBuilder, e: WallsView.Edge, low: float) -> void:
	var deep := -CastleTower.THICK
	var along := (e.b - e.a).normalized()
	for end: bool in [false, true]:
		var p := e.corner(end, 0.0)
		var q := e.corner(end, deep)
		var n := along * (-1.0 if end else 1.0)
		m.quad(Vector3(p.x, low, p.y), Vector3(q.x, low, q.y), Vector3(q.x, low + DOOR, q.y), Vector3(p.x, low + DOOR, p.y), Vector3(n.x, 0, n.y), INNER[1])
	_walls._strip(m, e, 0.0, deep, low + DOOR, WallsView.DARK)
	var w := 1.0 / e.a.distance_to(e.b)
	_walls._block(m, e, 0.0, 0.16 * w, 0.06, deep - 0.05, low, low + DOOR, WallsView.COPING)
	_walls._block(m, e, 1.0 - 0.16 * w, 1.0, 0.06, deep - 0.05, low, low + DOOR, WallsView.COPING)
	_walls._block(m, e, -0.08 * w, 1.0 + 0.08 * w, 0.08, deep - 0.05, low + DOOR - 0.14, low + DOOR + 0.2, WallsView.COPING.lightened(0.05))


## Nothing but the edge of the roof and two ends of wall: whoever holds the courtyard looks in.
func _open_back(m: MeshBuilder, e: WallsView.Edge, low: float, top: float) -> void:
	_kerb(m, e)
	_walls._bar(m, e, 0.0, 1.0, 0.0, -0.3, top - 0.55, top, WallsView.COPING.darkened(0.08), false, false)
	for s: bool in [false, true]:
		var p := e.b if s else e.a
		if p.distance_to(_t.corners[0]) > 0.1 and p.distance_to(_t.corners[_t.corners.size() - 1]) > 0.1:
			continue
		var w := CastleTower.THICK / e.a.distance_to(e.b)
		_walls._block(m, e, 1.0 - w if s else 0.0, 1.0 if s else w, 0.02, -0.1, low, top, WallsView.STONE[1])


func _kerb(m: MeshBuilder, e: WallsView.Edge) -> void:
	_walls._band(m, e, 0.1, 0.28, e.top - 0.16, e.top + 0.24, WallsView.COPING)


# --- floors ------------------------------------------------------------------------------------------------

## The outline moved inwards (m).
func _inset(by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for e: WallsView.Edge in _edges:
		out.append(e.corner(false, -by))
	return out


func _fill(m: MeshBuilder, poly: PackedVector2Array, y: float, n: Vector3, c: Color) -> void:
	var mid := _t.middle()
	for i: int in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		m.quad(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(mid.x, y, mid.y), Vector3(mid.x, y, mid.y), n, c)


func _deck(m: MeshBuilder, y: float, fine: bool) -> void:
	_fill(m, _inset(0.0), y - 0.015 if fine else y, Vector3.UP, WallsView.JOINT if fine else WallsView.PAVING[0])
	if fine:
		_rows(m, _inset(0.0), y, 0.5, 1.1, WallsView.PAVING, 0.02)


## Boards or stones in rows across a convex floor.
func _rows(m: MeshBuilder, poly: PackedVector2Array, y: float, wide: float, long: float, colors: Array[Color], gap: float) -> void:
	var along := _t.front()
	var across := along.orthogonal()
	var mid := _t.middle()
	var least := INF
	var most := -INF
	for p: Vector2 in poly:
		least = minf(least, (p - mid).dot(across))
		most = maxf(most, (p - mid).dot(across))
	var v := least
	var row := 0
	while v < most - 0.05:
		var to := minf(v + wide, most)
		var one := _span(poly, v + gap + 0.001, along, across)
		var two := _span(poly, to - gap - 0.001, along, across)
		var n := maxi(1, roundi((one.y - one.x + two.y - two.x) * 0.5 / long))
		var shift := 0.35 * (row % 2) / n
		for i: int in n + (1 if row % 2 else 0):
			var f := clampf((i - 0.0) / n - shift, 0.0, 1.0)
			var g := clampf((i + 1.0) / n - shift, 0.0, 1.0)
			if g - f < 0.02:
				continue
			var a := mid + across * (v + gap) + along * (lerpf(one.x, one.y, f) + gap)
			var b := mid + across * (v + gap) + along * (lerpf(one.x, one.y, g) - gap)
			var c := mid + across * (to - gap) + along * (lerpf(two.x, two.y, g) - gap)
			var d := mid + across * (to - gap) + along * (lerpf(two.x, two.y, f) + gap)
			m.quad(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), Vector3(d.x, y, d.y), Vector3.UP, colors[floori(WallsView._hash(row, i, 12) * 2.99)])
		v = to
		row += 1


## From where to where the floor reaches along a line.
func _span(poly: PackedVector2Array, v: float, along: Vector2, across: Vector2) -> Vector2:
	var out := Vector2(INF, -INF)
	for i: int in poly.size():
		var a := poly[i] - _t.middle()
		var b := poly[(i + 1) % poly.size()] - _t.middle()
		var va := a.dot(across) - v
		var vb := b.dot(across) - v
		if va * vb > 0.0 or is_equal_approx(va, vb):
			continue
		var u := a.lerp(b, va / (va - vb)).dot(along)
		out = Vector2(minf(out.x, u), maxf(out.y, u))
	return out if out.x < out.y else Vector2.ZERO


## Level with the walkway: boards, a table with a candle and a jug, a barrel, the ladder up and the hatch down.
func _room(m: MeshBuilder) -> void:
	var y := _t.floor_cm / 100.0
	_fill(m, _inset(0.05), y + 0.015, Vector3.UP, TIMBER.darkened(0.2))
	_rows(m, _inset(0.02), y + 0.03, 0.32, 2.2, WOOD, 0.008)
	if _t.is_gate():
		_windlass_room(m, y)
		return
	var one := MeshBuilder.new()
	# +z is the front
	one.box(Vector3(-0.75, 0.72, -0.36), Vector3(0.75, 0.8, 0.36), WOOD[2], true)
	for x: float in [-0.62, 0.62]:
		one.box(Vector3(x - 0.07, 0, -0.28), Vector3(x + 0.07, 0.72, 0.28), TIMBER)
	for x: float in [-0.35, 0.4]:
		one.box(Vector3(x - 0.2, 0.36, -0.85), Vector3(x + 0.2, 0.43, -0.5), WOOD[0], true)
		one.box(Vector3(x - 0.15, 0, -0.8), Vector3(x + 0.15, 0.36, -0.55), TIMBER)
	one.box(Vector3(-0.1, 0.8, -0.1), Vector3(0.1, 0.84, 0.1), IRON)
	one.box(Vector3(-0.04, 0.84, -0.04), Vector3(0.04, 1.02, 0.04), Color("#f1e6c8"))
	one.box(Vector3(0.38, 0.8, -0.05), Vector3(0.54, 1.02, 0.11), Color("#b5643c"))
	one.box(Vector3(-0.5, 0.8, 0.0), Vector3(-0.28, 0.86, 0.16), Color("#d9a860"))
	m.append(one, _inside(Vector2(0.0, 1.85 if _t.shape != CastleTower.Shape.HALF else 2.6), y))
	var keg := MeshBuilder.new()
	keg.box(Vector3(-0.3, 0, -0.3), Vector3(0.3, 0.85, 0.3), WOOD[1])
	for h: float in [0.14, 0.62]:
		keg.box(Vector3(-0.325, h, -0.325), Vector3(0.325, h + 0.09, 0.325), IRON)
	m.append(keg, _inside(Vector2(1.65, 1.2), y))
	var high := CastleTower.STOREY / 100.0 - SLAB
	var ladder := MeshBuilder.new()
	for x: float in [-0.26, 0.26]:
		ladder.beam(Vector3(x, 0, 0), Vector3(x, high, 0.55), 0.09, TIMBER)
	for i: int in 9:
		var f := (i + 0.7) / 9.5
		ladder.box(Vector3(-0.26, high * f - 0.03, 0.55 * f - 0.03), Vector3(0.26, high * f + 0.03, 0.55 * f + 0.03), WOOD[2], true)
	m.append(ladder, _inside(Vector2(-1.75, 0.95), y))
	if _t.gate >= 0:
		var hatch := MeshBuilder.new()
		hatch.box(Vector3(-0.5, 0.0, -0.45), Vector3(0.5, 0.05, 0.45), TIMBER)
		for k: int in 3:
			hatch.box(Vector3(-0.44 + k * 0.3, 0.05, -0.38), Vector3(-0.16 + k * 0.3, 0.08, 0.38), WOOD[(k + 1) % 3])
		hatch.box(Vector3(-0.08, 0.08, 0.2), Vector3(0.08, 0.12, 0.26), IRON)
		m.append(hatch, _inside(_t.hatch(), y))


## A place in the tower: x to its left, y towards its front.
func _inside(p: Vector2, y: float) -> Transform3D:
	var f := _t.front()
	var at := _t.place(p)
	return Transform3D(Basis(Vector3(f.y, 0, -f.x), Vector3.UP, Vector3(f.x, 0, f.y)), Vector3(at.x, y, at.y))


# --- gates --------------------------------------------------------------------------------------------------

const PLANKS: Array[Color] = [Color("#8a5a33"), Color("#7b4f2c"), Color("#956339")]
const CLOTH := Color("#28457f")
## Where the arch begins to bend (m above the ground), and how far inside the front the portcullis, the leaves and the drum are.
const SPRING := 1.75
const GROOVE := 0.95
const LEAVES := 1.45
const DRUM := 1.68


## A piece of the outline over the opening of a gate.
func _mouth(i: int) -> bool:
	return _t.is_gate() and (i if _edges.size() == _t.corners.size() else _t.pieces[i].side) in CastleTower.MOUTHS


static func _bow(k: int, n: int, r := CastleTower.WAY) -> Vector2:
	return Vector2.from_angle(PI * k / n) * r


## The way through: a vault of stone between two walls, the faces over the arches, and light stones round them.
func _passage(m: MeshBuilder, fine: bool) -> void:
	var one := MeshBuilder.new()
	var sill := _t.sill / 100.0
	var spring := sill + SPRING
	var crown := sill + CastleTower.ARCH
	var floor_y := _t.floor_cm / 100.0
	var low := sill - 1.3
	var deep := _t.deep_m()
	var n := 12 if fine else 6
	var rows := 5 if fine else 1
	for s: float in [-1.0, 1.0]:
		var x := CastleTower.WAY * s
		for r: int in rows:
			var z0 := lerpf(-deep, deep, float(r) / rows)
			var z1 := lerpf(-deep, deep, float(r + 1) / rows)
			var y := low
			var row := 0
			while y < spring - 0.01:
				var to := minf(y + (0.5 if fine else 9.0), spring)
				one.quad(Vector3(x, y, z0), Vector3(x, y, z1), Vector3(x, to, z1), Vector3(x, to, z0), Vector3(-s, 0, 0), WallsView._stone(r * 7 + row, 61 + int(s)).darkened(0.08))
				y = to
				row += 1
	for k: int in n:
		var a := _bow(k, n)
		var b := _bow(k + 1, n)
		for r: int in rows:
			var z0 := lerpf(-deep, deep, float(r) / rows)
			var z1 := lerpf(-deep, deep, float(r + 1) / rows)
			one.quad(Vector3(a.x, spring + a.y, z0), Vector3(b.x, spring + b.y, z0), Vector3(b.x, spring + b.y, z1), Vector3(a.x, spring + a.y, z1), Vector3(-a.x - b.x, -a.y - b.y, 0).normalized(), WallsView._stone(k + r * 5, 63).darkened(0.16))
		for s: float in [-1.0, 1.0]:
			var y := minf(a.y, b.y) + spring
			while y < crown - 0.01:
				var to := minf((floorf(y / 0.5 + 0.001) + 1.0) * 0.5, crown) if fine else crown
				var ya := clampf(spring + a.y, y, to)
				var yb := clampf(spring + b.y, y, to)
				one.quad(Vector3(a.x, ya, deep * s), Vector3(b.x, yb, deep * s), Vector3(b.x, to, deep * s), Vector3(a.x, to, deep * s), Vector3(0, 0, s), WallsView._stone(floori(a.x * 1.1 + 9.0), floori(y * 2.0) + 64))
				y = to
	for s: float in [-1.0, 1.0]:
		for e: int in (3 if fine else 1):
			var w := CastleTower.WAY * 2.0 / (3 if fine else 1)
			var y := crown
			while y < floor_y - 0.01:
				var to := minf(y + (0.5 if fine else 9.0), floor_y)
				one.quad(Vector3(-CastleTower.WAY + e * w, y, deep * s), Vector3(-CastleTower.WAY + (e + 1) * w, y, deep * s), Vector3(-CastleTower.WAY + (e + 1) * w, to, deep * s), Vector3(-CastleTower.WAY + e * w, to, deep * s), Vector3(0, 0, s), WallsView._stone(e + 11, floori(y * 2.0)))
				y = to
		# the stones round the arch stand out a little
		var stones := 11 if fine else 5
		for k: int in stones:
			var c := WallsView.COPING.lightened(0.12) if k % 2 else WallsView.DARK
			var wide := 0.5 if k == stones / 2 else 0.38
			_wedge(one, _bow(k, stones), _bow(k + 1, stones), _bow(k, stones, CastleTower.WAY + wide), _bow(k + 1, stones, CastleTower.WAY + wide), spring, deep * s, (deep + 0.15) * s, c)
		if fine:
			for side: float in [-1.0, 1.0]:
				var y := low
				var row := 0
				while y < spring - 0.01:
					var wide := 0.5 if row % 2 else 0.34
					var x0 := CastleTower.WAY * side
					one.box(Vector3(minf(x0, x0 + wide * side), y, minf(deep * s, (deep + 0.15) * s)), Vector3(maxf(x0, x0 + wide * side), minf(y + 0.44, spring), maxf(deep * s, (deep + 0.15) * s)), WallsView.COPING.lightened(0.1) if row % 2 else WallsView.DARK)
					y += 0.44
					row += 1
	m.append(one, _inside(Vector2.ZERO, 0.0))
	# cobbles
	for cell: int in _t.cells:
		var x := cell % _map.size
		var z := floori(float(cell) / _map.size)
		if not _t.in_way(Vector2(x + 0.5, z + 0.5), CastleTower.WAY + 0.5):
			continue
		var y := _map.height_m(x, z)
		m.top(x, y + 0.045, z, 1.0, WallsView.JOINT)
		if fine:
			for i: int in 9:
				var c := Vector2(x + (i % 3) / 3.0, z + floori(i / 3.0) / 3.0)
				m.level(c + Vector2(0.025, 0.025), c + Vector2(0.31, 0.31), y + 0.06, WallsView.PAVING[floori(WallsView._hash(cell, i, 15) * 2.99)].darkened(0.08))
		for d: Vector2i in PathGrid.NEIGHBOURS:
			if _map.in_bounds(x + d.x, z + d.y) and _map.height_m(x + d.x, z + d.y) < y - 0.1:
				HarbourView._edge_box(m, x, z, d, 0.0, 1.0, 0.0, 0.03, _map.height_m(x + d.x, z + d.y) - 0.1, y + 0.05, WallsView.JOINT)


## One stone of an arch: a to b inside, c to d outside (x and height over the spring), from the wall to its face.
static func _wedge(m: MeshBuilder, a: Vector2, b: Vector2, c: Vector2, d: Vector2, y: float, back: float, face: float, color: Color) -> void:
	var s := signf(face)
	m.quad(Vector3(a.x, y + a.y, face), Vector3(b.x, y + b.y, face), Vector3(d.x, y + d.y, face), Vector3(c.x, y + c.y, face), Vector3(0, 0, s), color)
	m.quad(Vector3(c.x, y + c.y, face), Vector3(d.x, y + d.y, face), Vector3(d.x, y + d.y, back), Vector3(c.x, y + c.y, back), Vector3(c.x + d.x, c.y + d.y, 0).normalized(), color.darkened(0.1))
	m.quad(Vector3(a.x, y + a.y, face), Vector3(b.x, y + b.y, face), Vector3(b.x, y + b.y, back), Vector3(a.x, y + a.y, back), -Vector3(a.x + b.x, a.y + b.y, 0).normalized(), color.darkened(0.1))


## Above a gate: the posts of the windlass (its drum turns: GatesView), a barrel, the ladder and the hatch.
func _windlass_room(m: MeshBuilder, y: float) -> void:
	var z := _t.deep_m() - DRUM
	var one := MeshBuilder.new()
	for s: float in [-1.0, 1.0]:
		one.box(Vector3(s * 1.15 - 0.11, 0, z - 0.3), Vector3(s * 1.15 + 0.11, 0.16, z + 0.3), TIMBER)
		one.beam(Vector3(s * 1.15, 0.1, z - 0.24), Vector3(s * 1.15, 1.0, z), 0.13, TIMBER)
		one.beam(Vector3(s * 1.15, 0.1, z + 0.24), Vector3(s * 1.15, 1.0, z), 0.13, TIMBER)
		one.box(Vector3(s * 1.15 - 0.13, 0.78, z - 0.14), Vector3(s * 1.15 + 0.13, 1.02, z + 0.14), IRON)
	# the slot in the floor
	one.box(Vector3(-1.9, 0.02, _t.deep_m() - GROOVE - 0.16), Vector3(1.9, 0.045, _t.deep_m() - GROOVE + 0.16), Color("#2c2a28"))
	m.append(one, _inside(Vector2.ZERO, y))
	var big := _t.shape == CastleTower.Shape.GATE
	var keg := MeshBuilder.new()
	keg.box(Vector3(-0.28, 0, -0.28), Vector3(0.28, 0.8, 0.28), WOOD[1])
	for h: float in [0.14, 0.58]:
		keg.box(Vector3(-0.305, h, -0.305), Vector3(0.305, h + 0.08, 0.305), IRON)
	keg.box(Vector3(-0.1, 0.8, -0.08), Vector3(0.08, 1.0, 0.1), Color("#b5643c"))
	m.append(keg, _inside(Vector2(2.5, 1.5) if big else Vector2(1.55, 0.95), y))
	var high := CastleTower.STOREY / 100.0 - SLAB
	var ladder := MeshBuilder.new()
	for x: float in [-0.26, 0.26]:
		ladder.beam(Vector3(x, 0, 0), Vector3(x, high, 0.5), 0.09, TIMBER)
	for i: int in 9:
		var f := (i + 0.7) / 9.5
		ladder.box(Vector3(-0.26, high * f - 0.03, 0.5 * f - 0.03), Vector3(0.26, high * f + 0.03, 0.5 * f + 0.03), WOOD[2], true)
	m.append(ladder, _inside(Vector2(-2.5, 1.0) if big else Vector2(-1.5, 0.85), y))
	if _t.gate >= 0:
		var hatch := MeshBuilder.new()
		hatch.box(Vector3(-0.5, 0.0, -0.45), Vector3(0.5, 0.05, 0.45), TIMBER)
		for k: int in 3:
			hatch.box(Vector3(-0.44 + k * 0.3, 0.05, -0.38), Vector3(-0.16 + k * 0.3, 0.08, 0.38), WOOD[(k + 1) % 3])
		hatch.box(Vector3(-0.08, 0.08, 0.2), Vector3(0.08, 0.12, 0.26), IRON)
		m.append(hatch, _inside(_t.hatch(), y))


## Lanterns at the arch, our cloths beside it, the holes for the chains of a drawbridge; on a roofed gate four turrets,
## a balcony and the golden sun.
func _dress(low: MeshBuilder, mid: MeshBuilder, roof: MeshBuilder) -> void:
	var one := MeshBuilder.new()
	var up := MeshBuilder.new()
	var sill := _t.sill / 100.0
	var floor_y := _t.floor_cm / 100.0
	var top := _t.top_cm() / 100.0
	var deep := _t.deep_m()
	var big := _t.shape == CastleTower.Shape.GATE
	for s: float in [-1.0, 1.0]:
		lantern(one, Vector3(s * (2.28 if big else 2.2), sill + 2.5, deep), 1.0)
	lantern(one, Vector3(2.28 if big else 2.2, sill + 2.5, -deep), -1.0)
	if big:
		for s: float in [-1.0, 1.0]:
			_banner(one, Vector3(s * 3.05, minf(floor_y - 0.15, sill + 5.6), deep + 0.06), 0.78, minf(floor_y - 0.15, sill + 5.6) - sill - 1.45)
	if _t.bridge:
		for s: float in [-1.0, 1.0]:
			one.box(Vector3(s * 1.5 - 0.24, sill + 3.98, deep), Vector3(s * 1.5 + 0.24, sill + 4.6, deep + 0.07), WallsView.COPING)
			one.box(Vector3(s * 1.5 - 0.13, sill + 4.08, deep), Vector3(s * 1.5 + 0.13, sill + 4.5, deep + 0.085), Color("#2c2a28"))
	if _t.top == CastleTower.Top.CONE and big:
		var wide := CastleTower.GATE_WIDE
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_turret(up, roof, Vector2(sx * (wide + 0.12), sz * (deep + 0.12)), top)
		var at := Vector3(0, top - 1.75, deep + 0.05)
		for i: int in 12:
			var a := i * TAU / 12.0
			up.beam(at + Vector3(cos(a), sin(a), 0) * 0.3, at + Vector3(cos(a), sin(a), 0) * (0.78 if i % 2 == 0 else 0.58), 0.1, GOLD)
		up.box(at - Vector3(0.36, 0.2, 0.05), at + Vector3(0.36, 0.2, 0.08), GOLD.lightened(0.15))
		up.box(at - Vector3(0.2, 0.36, 0.05), at + Vector3(0.2, 0.36, 0.08), GOLD.lightened(0.15))
		if _t.storeys > 1:
			_balcony(up, floor_y, deep)
	low.append(one, _inside(Vector2.ZERO, 0.0))
	mid.append(up, _inside(Vector2.ZERO, 0.0))


## An iron arm with a lantern; way: +1 towards +z.
static func lantern(m: MeshBuilder, at: Vector3, way: float) -> void:
	m.beam(at + Vector3(0, 0.3, 0), at + Vector3(0, 0.3, 0.52 * way), 0.06, IRON)
	m.beam(at + Vector3(0, -0.05, 0), at + Vector3(0, 0.3, 0.36 * way), 0.05, IRON)
	var c := at + Vector3(0, 0, 0.48 * way)
	m.box(c + Vector3(-0.13, -0.3, -0.13), c + Vector3(0.13, -0.24, 0.13), IRON, true)
	m.box(c + Vector3(-0.1, -0.24, -0.1), c + Vector3(0.1, 0.06, 0.1), Color("#f2c65a", GLASS))
	m.box(c + Vector3(-0.15, 0.06, -0.15), c + Vector3(0.15, 0.13, 0.15), IRON, true)
	m.box(c + Vector3(-0.07, 0.13, -0.07), c + Vector3(0.07, 0.24, 0.07), IRON)


## Blue with a golden border and the sun, hanging from a rod.
static func _banner(m: MeshBuilder, at: Vector3, wide: float, high: float) -> void:
	var w := wide * 0.5
	m.box(at + Vector3(-w - 0.1, -0.05, -0.04), at + Vector3(w + 0.1, 0.05, 0.06), GOLD.darkened(0.1))
	var z := at.z
	m.box(Vector3(at.x - w, at.y - high, z - 0.03), Vector3(at.x + w, at.y - 0.03, z), GOLD)
	m.box(Vector3(at.x - w + 0.07, at.y - high + 0.07, z - 0.03), Vector3(at.x + w - 0.07, at.y - 0.03, z + 0.015), CLOTH)
	# a cut at the lower end
	for s: float in [-1.0, 1.0]:
		m.quad(Vector3(at.x + s * w, at.y - high, z), Vector3(at.x, at.y - high, z), Vector3(at.x + s * w, at.y - high - 0.3, z), Vector3(at.x + s * w, at.y - high - 0.3, z), Vector3(0, 0, 1), GOLD)
	var c := Vector3(at.x, at.y - high * 0.42, z + 0.02)
	for i: int in 8:
		var a := i * TAU / 8.0
		m.beam(c, c + Vector3(cos(a), sin(a), 0) * 0.27, 0.05, GOLD)
	m.box(c - Vector3(0.11, 0.11, 0.0), c + Vector3(0.11, 0.11, 0.045), GOLD.lightened(0.15))


## A little round turret hanging at a corner, with its own blue roof.
static func _turret(m: MeshBuilder, roof: MeshBuilder, at: Vector2, top: float) -> void:
	const N := 8
	const R := 0.82
	var levels: Array[Vector2] = [Vector2(0.1, top - 3.0), Vector2(R, top - 1.9), Vector2(R, top + 1.7)]
	for i: int in N:
		var a := Vector2.from_angle((i + 0.5) * TAU / N)
		var b := Vector2.from_angle((i + 1.5) * TAU / N)
		var n := (a + b).normalized()
		for k: int in 2:
			var p := levels[k]
			var q := levels[k + 1]
			var rows := 1 if k == 0 else 7
			for r: int in rows:
				var y0 := lerpf(p.y, q.y, float(r) / rows)
				var y1 := lerpf(p.y, q.y, float(r + 1) / rows)
				m.quad(Vector3(at.x + a.x * p.x, y0, at.y + a.y * p.x), Vector3(at.x + b.x * p.x, y0, at.y + b.y * p.x), Vector3(at.x + b.x * q.x, y1, at.y + b.y * q.x), Vector3(at.x + a.x * q.x, y1, at.y + a.y * q.x),
					Vector3(n.x, -0.4 if k == 0 else 0.0, n.y).normalized(), WallsView._stone(i * 3, r + 70) if k else WallsView.CORBEL)
		if i % 2 == 0:
			var c := at + n * (R * cos(PI / N) + 0.01)
			var side := n.orthogonal() * 0.09
			m.quad(Vector3(c.x - side.x, top + 0.1, c.y - side.y), Vector3(c.x + side.x, top + 0.1, c.y + side.y), Vector3(c.x + side.x, top + 1.0, c.y + side.y), Vector3(c.x - side.x, top + 1.0, c.y - side.y), Vector3(n.x, 0, n.y), PANE)
		for r: int in 4:
			var s0 := (R + 0.25) * (1.0 - r / 4.0)
			var s1 := (R + 0.25) * (1.0 - (r + 1) / 4.0)
			var y0 := top + 1.65 + r * 0.72
			roof.quad(Vector3(at.x + a.x * s0, y0, at.y + a.y * s0), Vector3(at.x + b.x * s0, y0, at.y + b.y * s0), Vector3(at.x + b.x * s1, y0 + 0.66, at.y + b.y * s1), Vector3(at.x + a.x * s1, y0 + 0.66, at.y + a.y * s1), Vector3(n.x, 0.4, n.y).normalized(), SLATE[(i + r) % 4])
			roof.quad(Vector3(at.x + a.x * s0, y0 - 0.07, at.y + a.y * s0), Vector3(at.x + b.x * s0, y0 - 0.07, at.y + b.y * s0), Vector3(at.x + b.x * s0, y0, at.y + b.y * s0), Vector3(at.x + a.x * s0, y0, at.y + a.y * s0), Vector3(n.x, 0, n.y), SLATE[2].darkened(0.2))
	roof.box(Vector3(at.x - 0.05, top + 4.3, at.y - 0.05), Vector3(at.x + 0.05, top + 5.0, at.y + 0.05), GOLD)


static func _balcony(m: MeshBuilder, y: float, z: float) -> void:
	m.box(Vector3(-1.3, y - 0.12, z - 0.05), Vector3(1.3, y + 0.08, z + 1.0), WallsView.COPING)
	for x: float in [-0.95, 0.0, 0.95]:
		m.box(Vector3(x - 0.14, y - 0.5, z), Vector3(x + 0.14, y - 0.12, z + 0.45), WallsView.CORBEL)
		m.box(Vector3(x - 0.14, y - 0.3, z), Vector3(x + 0.14, y - 0.12, z + 0.8), WallsView.CORBEL)
	for i: int in 11:
		var x := lerpf(-1.22, 1.22, i / 10.0)
		m.box(Vector3(x - 0.05, y + 0.08, z + 0.88), Vector3(x + 0.05, y + 0.72, z + 0.96), WallsView.STONE[i % 3])
	for s: float in [-1.0, 1.0]:
		for i: int in 3:
			m.box(Vector3(s * 1.24 - 0.04, y + 0.08, z + 0.15 + i * 0.28), Vector3(s * 1.24 + 0.04, y + 0.72, z + 0.25 + i * 0.28), WallsView.STONE[i])
		m.box(Vector3(s * 1.24 - 0.07, y + 0.72, z), Vector3(s * 1.24 + 0.07, y + 0.84, z + 1.0), WallsView.COPING)
	m.box(Vector3(-1.31, y + 0.72, z + 0.84), Vector3(1.31, y + 0.84, z + 1.0), WallsView.COPING)
	# its door
	m.box(Vector3(-0.62, y + 0.08, z - 0.05), Vector3(0.62, y + 2.3, z + 0.05), WallsView.COPING)
	for k: int in 4:
		m.box(Vector3(-0.44 + k * 0.22, y + 0.08, z - 0.05), Vector3(-0.23 + k * 0.22, y + (2.1 if k in [1, 2] else 1.95), z + 0.075), PLANKS[k % 3])


# --- roofs -------------------------------------------------------------------------------------------------

## Rows of tiles from an eave to a point over the middle.
func _tiles(m: MeshBuilder, far: float, low: float, high: float, rows: int, colors: Array[Color], lip: float) -> void:
	var mid := _t.middle()
	if _t.shape == CastleTower.Shape.HALF:
		mid += _t.front() * 0.9
	for r: int in rows:
		var s := 1.0 - float(r) / rows
		var t := 1.0 - float(r + 1) / rows
		var y := lerpf(low, high, float(r) / rows)
		var to := lerpf(low, high, float(r + 1) / rows)
		for i: int in _edges.size():
			var e := _edges[i]
			var a := mid + (e.corner(false, far) - mid) * s
			var b := mid + (e.corner(true, far) - mid) * s
			var c := mid + (e.corner(true, far) - mid) * t
			var d := mid + (e.corner(false, far) - mid) * t
			var flat := (a + b) * 0.5 - (c + d) * 0.5
			var n := Vector3(flat.x, 0, flat.y).normalized() * (to - y) + Vector3.UP * flat.length()
			var color := colors[floori(WallsView._hash(i, r, 31) * (colors.size() - 0.01))]
			m.quad(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, to - lip, c.y), Vector3(d.x, to - lip, d.y), n.normalized(), color)
			# the edge of the row
			m.quad(Vector3(a.x, y - lip, a.y), Vector3(b.x, y - lip, b.y), Vector3(b.x, y, b.y), Vector3(a.x, y, a.y), Vector3(e.out.x, 0, e.out.y), color.darkened(0.25))


func _cone(m: MeshBuilder, fine: bool) -> void:
	var top := _t.top_cm() / 100.0
	_tiles(m, 0.02, top + 0.35, top + CONE, 9 if fine else 1, SLATE, 0.12 if fine else 0.0)
	var mid := tip(_t)
	m.box(Vector3(mid.x - 0.16, mid.y - 0.5, mid.z - 0.16), Vector3(mid.x + 0.16, mid.y + 0.1, mid.z + 0.16), SLATE[2])
	m.box(Vector3(mid.x - 0.05, mid.y, mid.z - 0.05), Vector3(mid.x + 0.05, mid.y + 2.3, mid.z + 0.05), TIMBER)
	m.box(Vector3(mid.x - 0.1, mid.y + 2.3, mid.z - 0.1), Vector3(mid.x + 0.1, mid.y + 2.5, mid.z + 0.1), GOLD)


## Where a gull likes to sit: on the battlements, or on the point of a wooden roof.
static func perches(t: CastleTower) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if t.shape in [CastleTower.Shape.MID, CastleTower.Shape.CHAIN]:
		return out
	var y := t.top_cm() / 100.0
	if t.top == CastleTower.Top.GALLERY and not t.solid():
		return [Vector3(t.middle().x, y + EAVES + 2.5, t.middle().y)]
	for k: int in 3:
		var piece := t.pieces[(k * 5 + 1) % t.pieces.size()]
		if t.is_back(piece) or t.solid() and piece.out.dot(t.front()) < -0.9:
			continue
		if piece.a.distance_to(piece.b) < 1.2 and (k * 5 + 1) % t.pieces.size() % 2:
			piece = t.pieces[(k * 5 + 2) % t.pieces.size()]
		var at := piece.mid() + piece.out * (WallsView.OUT - WallsView.THICK * 0.5)
		out.append(Vector3(at.x, y + WallsView.MERLON + 0.09, at.y))
	return out


## The point of a blue roof (m).
static func tip(t: CastleTower) -> Vector3:
	var at := t.middle() + (t.front() * 0.9 if t.shape == CastleTower.Shape.HALF else Vector2.ZERO)
	return Vector3(at.x, t.top_cm() / 100.0 + CONE, at.y)


## A passage of wood around the top, on struts, with openings to look down through and a roof of shingles.
func _gallery(m: MeshBuilder, roof: MeshBuilder, fine: bool) -> void:
	var y := _t.top_cm() / 100.0
	for i: int in _edges.size():
		var e := _edges[i]
		_walls._band(m, e, GALLERY, 0.05, y - 0.2, y + 0.02, WOOD[i % 3])
		_walls._band(m, e, GALLERY + 0.03, GALLERY - 0.1, y - 0.3, y + SILL, WOOD[(i * 2) % 3], true)
		_walls._band(roof, e, GALLERY + 0.03, GALLERY - 0.1, y + LINTEL, y + EAVES, WOOD[(i * 2 + 1) % 3], true)
		if not fine:
			_walls._band(roof, e, GALLERY - 0.1, GALLERY - 0.2, y + SILL, y + LINTEL, TIMBER.darkened(0.5), true)
			continue
		_walls._band(m, e, GALLERY + 0.08, GALLERY - 0.14, y + SILL - 0.1, y + SILL + 0.02, TIMBER, true)
		var w := 0.08 / e.a.distance_to(e.b)
		_walls._block(roof, e, -w, w, GALLERY + 0.07, GALLERY - 0.14, y + SILL, y + EAVES, TIMBER)
		_walls._block(m, e, -w, w, GALLERY + 0.07, GALLERY - 0.14, y - 0.35, y + SILL, TIMBER)
		for k: int in 2:
			_walls._block(m, e, 0.33 * (k + 1) - 0.01, 0.33 * (k + 1) + 0.01, GALLERY + 0.045, GALLERY, y - 0.28, y + SILL - 0.1, TIMBER.lightened(0.08))
		# the strut
		var from := e.corner(false, 0.04)
		var to := e.corner(false, GALLERY - 0.1)
		m.beam(Vector3(from.x, y - 1.55, from.y), Vector3(to.x, y - 0.2, to.y), 0.17, TIMBER)
	_tiles(roof, GALLERY + 0.4, y + EAVES - 0.1, y + EAVES + 2.3, 6 if fine else 1, SHINGLE, 0.1 if fine else 0.0)
	var mid := _t.middle() + (_t.front() * 0.9 if _t.shape == CastleTower.Shape.HALF else Vector2.ZERO)
	roof.box(Vector3(mid.x - 0.2, y + EAVES + 2.05, mid.y - 0.2), Vector3(mid.x + 0.2, y + EAVES + 2.5, mid.y + 0.2), TIMBER)
