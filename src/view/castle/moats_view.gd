class_name MoatsView
extends Node3D
## Moats, ponds and stakes (MoatSystem): strings on pegs where people will dig, heaps of earth beside them, grass on the
## banks, puddles in dry ones, reeds and water lilies in wet ones, and the water that comes in cell by cell. Drawn in squares;
## only a square where something changed is made anew. (The ground itself and the water: RegionView.)

const SIDE := 16
const EVERY := 0.35
const PEG := Color("#b98d5a", 0.0)
const STRING := Color("#efe2c4", 0.0)
const SOIL := Color("#7d5433", 0.0)
const SOIL_DARK := Color("#5f3f26", 0.0)
const GRASS := Color("#6c9440", 0.9)
const REED := Color("#7f9a45", 0.0)
const CATTAIL := Color("#6a3f22", 0.0)
const PAD := Color("#4f8f45", 0.0)
const PAD_LIGHT := Color("#6aa850", 0.0)
const PETAL := Color("#f2a9c4", 0.0)
const PETAL_WHITE := Color("#f8eef0", 0.0)
const PUDDLE := Color("#6d6a58", 0.0)
const LOG := Color("#8a5f38", 0.0)
const TIP := Color("#e3c48e", 0.0)
const ROPE := Color("#cdb27a", 0.0)
const SOCK: Array[Color] = [Color("#d6483b", 0.0), Color("#f4ead2", 0.0)]
const WATER := Color(0.42, 0.74, 0.74, 0.75)
const FOAM := Color(0.93, 0.98, 0.96, 0.85)
## Seconds the water of a cell takes to rise; then the sea itself is drawn there.
const RISES := 1.1
const MOST_RISING := 160

var ears: SoundView
var region_view: RegionView
## Little boats nobody needs at the moment, for the ducks to swim around: place and radius.
var boats: Array[Vector2] = []
var _sim: Simulation
var _ground: Material
var _squares: Dictionary[int, Square] = {}
var _shown := -1
var _wait := 0.0
var _rising: Array[Vector2i] = []
var _since: Array[float] = []
var _rise := MultiMeshInstance3D.new()
var _foam := MultiMeshInstance3D.new()
var _seconds := 0.0
var _splash := 0.0
var _new_water := PackedInt32Array()
var _due := -1.0


class Square:
	extends RefCounted
	var node := MeshInstance3D.new()
	var look := 0
	var boat := Vector2.INF


func setup(sim: Simulation, ground: Material) -> void:
	_sim = sim
	_ground = ground
	for node: MultiMeshInstance3D in [_rise, _foam] as Array[MultiMeshInstance3D]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var m := MeshBuilder.new()
		m.top(-0.5, 0.0, -0.5, 1.0, Color.WHITE)
		mm.mesh = m.build()
		mm.instance_count = MOST_RISING
		mm.visible_instance_count = 0
		node.multimesh = mm
		var s := StandardMaterial3D.new()
		s.albedo_color = WATER if node == _rise else FOAM
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.roughness = 0.4
		node.material_override = s
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3.ZERO, Vector3(sim.region.size, 80, sim.region.size))
		add_child(node)
	sim.events.moat_filled.connect(_on_filled)


func _process(delta: float) -> void:
	if _sim == null:
		return
	_seconds += delta
	_wait -= delta
	_splash -= delta
	if _shown != _sim.moats.version and _wait <= 0.0:
		_shown = _sim.moats.version
		_wait = EVERY
		refresh()
	_show_rising()
	if _due >= 0.0 and _seconds >= _due:
		_join()


## Water comes into these cells (or leaves them).
func _on_filled(cells: PackedInt32Array) -> void:
	_new_water.append_array(cells)
	if _due < 0.0:
		_due = _seconds + RISES
	var size := _sim.region.size
	for cell: int in cells:
		if _sim.region.terrain[cell] == RegionMap.WATER and _rising.size() < MOST_RISING:
			@warning_ignore("integer_division")
			_rising.append(Vector2i(cell % size, cell / size))
			_since.append(_seconds)
	if ears and _splash <= 0.0 and not cells.is_empty() and _sim.region.terrain[cells[0]] == RegionMap.WATER:
		_splash = 1.6
		@warning_ignore("integer_division")
		ears.play(&"gush", Vector3(cells[0] % size, _sim.region.water_level_m(), cells[0] / size))


func _show_rising() -> void:
	var water := _sim.region.water_level_m() - 0.1
	var n := 0
	var k := 0
	for i: int in range(_rising.size() - 1, -1, -1):
		var t := _seconds - _since[i]
		if t > RISES * 2.0 + 0.3:
			_rising.remove_at(i)
			_since.remove_at(i)
			continue
		var at := _rising[i]
		var bed := _sim.region.height_m(at.x, at.y)
		var y := lerpf(bed + 0.05, water - 0.012, smoothstep(0.0, 1.0, t / RISES))
		_rise.multimesh.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(at.x + 0.5, y, at.y + 0.5)))
		n += 1
		var s := 1.0 - clampf(t / RISES, 0.0, 1.0)
		if s > 0.0:
			for side: int in 2:
				if k < MOST_RISING:
					var h := absi(hash(Vector3i(at.x, at.y, side)))
					var way := Vector3((h % 60) / 100.0 - 0.3, 0.02 + side * 0.01, (h / 60 % 60) / 100.0 - 0.3)
					_foam.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(0.2 + 0.5 * s, 1, 0.16 + 0.3 * s)), Vector3(at.x + 0.5, y, at.y + 0.5) + way))
					k += 1
	_rise.multimesh.visible_instance_count = n
	_foam.multimesh.visible_instance_count = k
	_rise.visible = n > 0
	_foam.visible = k > 0


## The sea is drawn there as well from now on.
func _join() -> void:
	_due = -1.0
	var cells := _new_water
	_new_water = PackedInt32Array()
	if region_view == null or cells.is_empty():
		return
	var size := _sim.region.size
	var box := Rect2i()
	for cell: int in cells:
		@warning_ignore("integer_division")
		var one := Rect2i(cell % size, cell / size, 1, 1)
		box = one if box.size == Vector2i.ZERO else box.merge(one)
	region_view.rebuild_area(box)
	region_view.show_sea(_sim.walls.shore(), cells)


## Everything as it is now, at once (pictures).
func settle() -> void:
	_rising.clear()
	_since.clear()
	_join()
	refresh()


func refresh() -> void:
	var size := _sim.region.size
	var by: Dictionary[int, PackedInt32Array] = {}
	for list: Dictionary in [_sim.moats.dug, _sim.moats.dig, _sim.moats.stakes, _sim.moats.posts]:
		for cell: int in list:
			@warning_ignore("integer_division")
			var key := cell / size / SIDE * 4096 + cell % size / SIDE
			if not by.has(key):
				by[key] = PackedInt32Array()
			by[key].append(cell)
	for key: int in _squares.keys():
		if not by.has(key):
			_squares[key].node.queue_free()
			_squares.erase(key)
	var heaps: Dictionary[int, Array] = {}
	for j: MoatSystem.Job in _sim.moats.jobs.values():
		if j.kind in [MoatSystem.Kind.DIG, MoatSystem.Kind.FILL] and not j.cells.is_empty():
			@warning_ignore("integer_division")
			var key := j.cells[0] / size / SIDE * 4096 + j.cells[0] % size / SIDE
			if not heaps.has(key):
				heaps[key] = []
			heaps[key].append([_heap_at(j), j.layer if j.kind == MoatSystem.Kind.DIG else MoatSystem.LAYERS - j.layer])
	boats.clear()
	var sock := _sock()
	for key: int in by:
		var parts: Array = [heaps.get(key, []), sock]
		for cell: int in by[key]:
			parts.append_array([cell, _sim.region.heights[cell], _sim.region.terrain[cell], _sim.moats.dig.has(cell), _sim.moats.stakes.has(cell), _sim.moats.posts.get(cell, 0), _sim.roads.has(cell), _sim.walls.has(cell)])
		var look := hash(parts)
		if not _squares.has(key):
			_squares[key] = Square.new()
			_squares[key].node.material_override = _ground
			add_child(_squares[key].node)
		var s := _squares[key]
		if s.look != look:
			s.look = look
			s.boat = Vector2.INF
			var m := MeshBuilder.new()
			for cell: int in by[key]:
				_cell(m, cell, sock, s)
			for h: Array in heaps.get(key, []):
				_heap(m, h[0], h[1])
			s.node.mesh = null if m.is_empty() else m.build()
		if s.boat != Vector2.INF:
			boats.append(s.boat)


# --- what grows and stands there ---------------------------------------------------------------------------

func _cell(m: MeshBuilder, cell: int, sock: int, s: Square) -> void:
	var map := _sim.region
	var moats := _sim.moats
	@warning_ignore("integer_division")
	var at := Vector2i(cell % map.size, cell / map.size)
	var y := map.height_m(at.x, at.y)
	var base := Vector3(at.x, y, at.y)
	var h := absi(hash(Vector3i(at.x, at.y, 5)))
	if moats.dig.has(cell) and not _sim.walls.has(cell):
		_strings(m, cell, at, y)
	if moats.stakes.has(cell):
		_stake(m, cell, base, h, cell == sock)
	elif moats.posts.get(cell, 0) == MoatSystem.Kind.DRIVE:
		for i: int in 2:
			m.box(base + Vector3(0.22 + 0.5 * i, 0, 0.46), base + Vector3(0.3 + 0.5 * i, 0.32, 0.54), PEG)
	if not moats.dug.has(cell) or moats.dig.has(cell) or _sim.roads.has(cell) or _sim.walls.has(cell) or moats.stakes.has(cell):
		return
	if map.terrain[cell] == RegionMap.WATER:
		_wet(m, cell, at, h, s)
		return
	# a dry bank or floor
	var deep := int(moats.dug[cell][0]) - map.heights[cell]
	var floor_ := _level_around(cell)
	if floor_ and h % 11 == 0 and map.terrain[cell] == RegionMap.SAND:
		var wide := 0.3 + (h / 11 % 5) * 0.05
		m.top(at.x + 0.5 - wide, y + 0.012, at.y + 0.5 - wide, wide * 2.0, SOIL_DARK)
		m.top(at.x + 0.55 - wide * 0.8, y + 0.02, at.y + 0.52 - wide * 0.8, wide * 1.6, PUDDLE)
		return
	var many := (1 + h % 3) if deep <= MoatSystem.BANK else int(h % 4 == 0)
	for i: int in many:
		var k := h / (7 + i * 13)
		_tuft(m, base + Vector3(0.15 + (k % 70) / 100.0, 0, 0.15 + (k / 70 % 70) / 100.0), 0.14 + (k % 5) * 0.03, k)
	if h % 9 == 4:
		var p := base + Vector3(0.2 + (h / 9 % 50) / 100.0, 0, 0.3)
		m.box(p, p + Vector3(0.2, 0.12, 0.16), Color(0.55, 0.53, 0.5, 0.0))


static func _tuft(m: MeshBuilder, p: Vector3, high: float, k: int) -> void:
	for i: int in 3:
		var q := p + Vector3((i - 1) * 0.06, 0, ((k + i) % 3 - 1) * 0.05)
		m.box(q - Vector3(0.022, 0, 0.022), q + Vector3(0.022, high * (1.0 if i == 1 else 0.7), 0.022), GRASS)


func _level_around(cell: int) -> bool:
	for d: Vector2i in PathGrid.NEIGHBOURS:
		var next := _sim.walls._next(cell, d)
		if next < 0 or _sim.region.heights[next] != _sim.region.heights[cell]:
			return false
	return true


## How many sides of a wet cell are banks, and where the first one is.
func _bank(cell: int) -> Vector2i:
	for d: Vector2i in PathGrid.NEIGHBOURS:
		var next := _sim.walls._next(cell, d)
		if next >= 0 and _sim.region.terrain[next] != RegionMap.WATER and not _sim.walls.has(next):
			return d
	return Vector2i.ZERO


func _wet(m: MeshBuilder, cell: int, at: Vector2i, h: int, s: Square) -> void:
	var water := _sim.region.water_level_m() - 0.1
	var bank := _bank(cell)
	# one corner of the moat belongs to the plants, another is free
	var lush := absi(hash(Vector3i(floori(at.x / 5.0), floori(at.y / 5.0), 3))) % 5
	if bank != Vector2i.ZERO and lush < 3:
		for i: int in 2 + h % 4:
			var k := h / (3 + i * 17)
			var p := Vector3(at.x + 0.5 + bank.x * 0.3, 0, at.y + 0.5 + bank.y * 0.3)
			p += Vector3(((k % 60) / 100.0 - 0.3) * (1.0 if bank.x == 0 else 0.5), 0, ((k / 60 % 60) / 100.0 - 0.3) * (1.0 if bank.y == 0 else 0.5))
			var high := water + 0.65 + (k % 9) * 0.07
			m.box(Vector3(p.x - 0.02, water - 0.5, p.z - 0.02), Vector3(p.x + 0.02, high, p.z + 0.02), REED)
			if k % 3 == 0:
				m.box(Vector3(p.x - 0.045, high - 0.05, p.z - 0.045), Vector3(p.x + 0.045, high + 0.2, p.z + 0.045), CATTAIL)
				m.box(Vector3(p.x - 0.012, high + 0.2, p.z - 0.012), Vector3(p.x + 0.012, high + 0.3, p.z + 0.012), REED)
			elif k % 3 == 1:
				m.box(Vector3(p.x + 0.02, high - 0.35, p.z - 0.02), Vector3(p.x + 0.14, high - 0.31, p.z + 0.02), REED.lightened(0.1))
	elif lush >= 2 and h % 5 < 2:
		for i: int in 1 + h % 2:
			var k := h / (5 + i * 7)
			var p := Vector2(at.x + 0.3 + (k % 40) / 100.0, at.y + 0.3 + (k / 40 % 40) / 100.0)
			var r := 0.15 + (k % 4) * 0.03
			var y := water + 0.045 + i * 0.012
			var c := PAD if k % 2 else PAD_LIGHT
			_plate(m, p, Vector2(r, r * 0.62), y, c)
			_plate(m, p, Vector2(r * 0.62, r), y + 0.003, c)
			if i == 0 and k % 3 == 0:
				var flower := PETAL if k % 2 else PETAL_WHITE
				m.box(Vector3(p.x - 0.09, y, p.y - 0.04), Vector3(p.x + 0.09, y + 0.07, p.y + 0.04), flower)
				m.box(Vector3(p.x - 0.04, y, p.y - 0.09), Vector3(p.x + 0.04, y + 0.07, p.y + 0.09), flower.darkened(0.06))
				m.box(Vector3(p.x - 0.03, y + 0.07, p.y - 0.03), Vector3(p.x + 0.03, y + 0.1, p.y + 0.03), Color(0.95, 0.78, 0.3, 0.0))
	elif h % 37 == 0 and s.boat == Vector2.INF and _open_around(at):
		s.boat = Vector2(at) + Vector2(0.5, 0.5)
		_boat(m, Transform3D(Basis(Vector3.UP, (h % 628) / 100.0), Vector3(s.boat.x, water, s.boat.y)))


static func _plate(m: MeshBuilder, p: Vector2, half: Vector2, y: float, c: Color) -> void:
	m.quad(Vector3(p.x - half.x, y, p.y - half.y), Vector3(p.x + half.x, y, p.y - half.y), Vector3(p.x + half.x, y, p.y + half.y), Vector3(p.x - half.x, y, p.y + half.y), Vector3.UP, c)


## Water enough for a little boat.
func _open_around(at: Vector2i) -> bool:
	for z: int in range(-2, 3):
		for x: int in range(-2, 3):
			if not _sim.region.in_bounds(at.x + x, at.y + z):
				return false
			var cell := _sim.region.index(at.x + x, at.y + z)
			if _sim.region.terrain[cell] != RegionMap.WATER or not _sim.moats.dug.has(cell) or _sim.roads.has(cell) or _sim.moats.stakes.has(cell):
				return false
	return true


static func _boat(to: MeshBuilder, at: Transform3D) -> void:
	var m := MeshBuilder.new()
	var side := Color("#8d6138", 0.0)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(minf(s * 0.42, s * 0.5), -0.1, -0.85), Vector3(maxf(s * 0.42, s * 0.5), 0.3, 0.8), side)
		m.box(Vector3(minf(s * 0.18, s * 0.42), -0.1, 0.8), Vector3(maxf(s * 0.18, s * 0.42), 0.34, 1.0), side)
		# an oar inside
		m.box(Vector3(s * 0.2 - 0.025, 0.23, -0.7), Vector3(s * 0.2 + 0.025, 0.28, 0.6), TIP)
	m.box(Vector3(-0.2, -0.1, 1.0), Vector3(0.2, 0.38, 1.14), side.darkened(0.12))
	m.box(Vector3(-0.42, -0.1, -0.93), Vector3(0.42, 0.3, -0.85), side.darkened(0.12))
	m.box(Vector3(-0.42, -0.06, -0.85), Vector3(0.42, 0.04, 0.9), side.darkened(0.3))
	for z: float in [-0.4, 0.3]:
		m.box(Vector3(-0.45, 0.17, z - 0.1), Vector3(0.45, 0.23, z + 0.1), side.lightened(0.15))
	to.append(m, at)


# --- stakes ------------------------------------------------------------------------------------------------

## The way the tips look: across the row, away from the settlement.
func _out_of(cell: int) -> Vector2:
	var along := Vector2i.ZERO
	for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)] as Array[Vector2i]:
		for s: int in [-1, 1]:
			var next := _sim.walls._next(cell, d * s)
			if next >= 0 and (_sim.moats.stakes.has(next) or _sim.moats.posts.has(next)):
				along += d
	var across := Vector2(along.y, along.x)
	var size := _sim.region.size
	var home := Walk.centre(_sim.routine.campfire, size) if _sim.routine.campfire >= 0 else Vector2(_sim.region.heart)
	var away := (Walk.centre(cell, size) - home).normalized()
	if across == Vector2.ZERO:
		across = away
	if absf(across.x) > 0.0 and absf(across.y) > 0.0:
		across = Vector2(signf(away.x) if away.x else 1.0, signf(away.y) if away.y else 1.0)
	return across.normalized() * (1.0 if across.dot(away) >= 0.0 else -1.0)


func _stake(m: MeshBuilder, cell: int, base: Vector3, h: int, sock: bool) -> void:
	var out := _out_of(cell)
	var turn := Basis(Vector3.UP, atan2(out.x, out.y))
	var mid := base + Vector3(0.5, 0, 0.5)
	for i: int in 2:
		var k := h / (3 + i * 11)
		var one := MeshBuilder.new()
		var high := 1.55 + (k % 5) * 0.06
		var r := 0.085 + (k % 3) * 0.008
		var c := LOG.lightened((k % 4) * 0.04)
		one.box(Vector3(-r, -0.35, -r), Vector3(r, high, r), c)
		# sharpened with an axe
		one.box(Vector3(-r * 0.7, high, -r * 0.7), Vector3(r * 0.7, high + 0.14, r * 0.7), TIP)
		one.box(Vector3(-r * 0.36, high + 0.14, -r * 0.36), Vector3(r * 0.36, high + 0.28, r * 0.36), TIP.lightened(0.1))
		if sock and i == 0:
			for n: int in 5:
				one.box(Vector3(-0.13, high - 0.1 - n * 0.07, -0.13), Vector3(0.13, high - 0.03 - n * 0.07, 0.13), SOCK[n % 2])
			one.box(Vector3(-0.12, high - 0.5, -0.13), Vector3(0.12, high - 0.36, 0.3), SOCK[0])
			one.box(Vector3(-0.12, high - 0.5, 0.3), Vector3(0.12, high - 0.38, 0.38), SOCK[1])
		var lean := Basis(Vector3.RIGHT, 0.62 if i == 0 else 0.42)
		m.append(one, Transform3D(turn * lean, mid + turn * Vector3(-0.25 + 0.5 * i, 0, -0.35 if i == 0 else -0.12)))
	# a pole behind, tied on with rope
	var rail := MeshBuilder.new()
	rail.box(Vector3(-0.52, 0.42, -0.2), Vector3(0.52, 0.53, -0.09), LOG.darkened(0.12))
	rail.box(Vector3(-0.31, 0.38, -0.22), Vector3(-0.19, 0.57, -0.05), ROPE)
	m.append(rail, Transform3D(turn, mid))


## One stake of all wears somebody's sock. Nobody has asked for it back yet.
func _sock() -> int:
	var best := -1
	var least := 1 << 60
	for cell: int in _sim.moats.stakes:
		var h := absi(hash(cell))
		if h < least:
			least = h
			best = cell
	return best if _sim.moats.stakes.size() >= 6 else -1


# --- where people dig --------------------------------------------------------------------------------------

func _strings(m: MeshBuilder, cell: int, at: Vector2i, y: float) -> void:
	for d: Vector2i in PathGrid.NEIGHBOURS:
		var next := _sim.walls._next(cell, d)
		if next < 0 or _sim.moats.has(next) or _sim.region.terrain[next] == RegionMap.WATER or _sim.walls.has(next):
			continue
		var mid := Vector2(at.x + 0.5, at.y + 0.5) + Vector2(d) * 0.5
		var along := Vector2(-d.y, d.x) * 0.5
		var a := mid - along
		var b := mid + along
		var high := maxf(y, _sim.region.height_m(at.x + d.x, at.y + d.y))
		m.box(Vector3(minf(a.x, b.x) - 0.012, high + 0.34, minf(a.y, b.y) - 0.012), Vector3(maxf(a.x, b.x) + 0.012, high + 0.365, maxf(a.y, b.y) + 0.012), STRING)
		if (at.x + at.y) % 3 == 0:
			m.box(Vector3(a.x - 0.035, high - 0.1, a.y - 0.035), Vector3(a.x + 0.035, high + 0.45, a.y + 0.035), PEG)


## Dry ground near the piece where the earth goes.
func _heap_at(j: MoatSystem.Job) -> Vector3:
	var map := _sim.region
	@warning_ignore("integer_division")
	var mid := Vector2i(j.cells[0] % map.size, j.cells[0] / map.size)
	for r: int in range(2, 9):
		for i: int in r * 4:
			var at := mid + Vector2i((Vector2.from_angle(i * TAU / (r * 4.0)) * r).round())
			if not map.in_bounds(at.x, at.y):
				continue
			var cell := map.index(at.x, at.y)
			if not _sim.moats.has(cell) and not _sim.roads.has(cell) and not map.has_tree(cell) and _sim.paths.can_stand(at.x, at.y) and _sim.buildings.occupancy[cell] == 0:
				return Vector3(at.x + 0.5, map.height_m(at.x, at.y), at.y + 0.5)
	return Vector3.INF


func _heap(m: MeshBuilder, at: Vector3, grown: int) -> void:
	if at == Vector3.INF:
		return
	var r := 0.32 + grown * 0.14
	for i: int in 3 + grown:
		var q := 1.0 - i / (3.5 + grown)
		m.box(at + Vector3(-r * q, i * 0.14 - 0.02, -r * q * 0.85), at + Vector3(r * q, i * 0.14 + 0.13, r * q * 0.9), SOIL if i % 2 else SOIL.darkened(0.1))
	# a spare spade, stuck in
	var spade := MeshBuilder.new()
	spade.box(Vector3(-0.02, 0.2, -0.02), Vector3(0.02, 1.15, 0.02), PEG)
	spade.box(Vector3(-0.09, 1.13, -0.025), Vector3(0.09, 1.18, 0.025), PEG.darkened(0.2))
	m.append(spade, Transform3D(Basis(Vector3.BACK, 0.22), at + Vector3(r * 0.4, 0.05, 0)))
