class_name HopNode
extends FieldNode
## A hop garden: rows of earth with tall poles and ropes between their tops, inside low stone walls with gaps. The hops come
## out of the ground every spring, climb the strings up to the ropes and hang full of cones at the end of summer. Then some
## cut them down on stilts, others pull them down with hooks, and everybody plucks the cones into baskets on a stool.
## `crop` holds the cells of the vines, so that the strips of FieldNode share out vines.

const PATH := Color("#a08558")
## Metres between the rows, and between the poles in a row.
const ROWS := 3
const POLES := 4
## From the row to where somebody stands.
const BESIDE := 0.85
## In parts of the time for one vine: the step to it, and when it comes down.
const STEP := 0.22
const FALLS := 0.72
const LANDS := 0.9
const TEND := 70.0
## Of the time for one basket: on the way there, on the stool, and when the vine is plucked.
const THERE := 0.24
const PLUCKED := 0.6

var poles: Array[Vector3] = []
## Metres from row to row.
var gap := ROWS
## The time for things that go by the clock (CitizensView sets it).
var now := 0.0

var _row: Dictionary[int, bool] = {}
var _path: Dictionary[int, bool] = {}
## Unit steps along the rows and across them.
var _way := Vector2.RIGHT
var _across := Vector2.DOWN
var _nodes: Dictionary[Vector2i, Array] = {}
var _looks: Array[Vector2i] = []
var _tall := 0.0
var _next_look := 0.0


func setup(sim: Simulation, b: Building) -> void:
	super.setup(sim, b)
	_way = Vector2.DOWN if _along_z else Vector2.RIGHT
	_across = Vector2.RIGHT if _along_z else Vector2.DOWN
	_choose_rows()
	_make_path()


func scarecrow_cell() -> int:
	return -1


## Row and place in the row, from the corner of the plot.
func _row_of(cell: int) -> Vector2i:
	var q := _pos(cell) - _b.origin
	return Vector2i(q.x, q.y) if _along_z else Vector2i(q.y, q.x)


## The rows with the most room, always with free land on both sides of them.
func _choose_rows() -> void:
	var best := PackedInt32Array()
	for off: int in gap:
		var found := PackedInt32Array()
		for cell: int in order:
			var p := _pos(cell)
			var side := Vector2i(_across)
			if _row_of(cell).x % gap == off and not yard.has(cell) and _mine(p.x + side.x, p.y + side.y) and _mine(p.x - side.x, p.y - side.y) and _suits(cell):
				found.append(cell)
		if found.size() > best.size():
			best = found
	if best.is_empty():
		best.append(order[order.size() >> 1])
	for cell: int in best:
		_row[cell] = true
	crop.clear()
	for cell: int in best:
		var q := _row_of(cell)
		var p := _pos(cell)
		var step := Vector2i(_way)
		var end := not _in_row(p + step) or not _in_row(p - step)
		if _pole_at(q, end):
			poles.append(Vector3(p.x + 0.5, _sim.region.height_m(p.x, p.y), p.y + 0.5))
		else:
			crop.append(cell)
	if crop.is_empty():
		crop.append(best[0])


## More reasons for or against a plant there.
func _suits(_cell: int) -> bool:
	return true


func _pole_at(q: Vector2i, end: bool) -> bool:
	return end or q.y % POLES == 0


func _in_row(p: Vector2i) -> bool:
	return _sim.region.in_bounds(p.x, p.y) and _row.has(_sim.region.index(p.x, p.y))


## A trodden way around the gate; between the rows grass is left.
func _make_path() -> void:
	for cell: int in yard:
		_path[cell] = true
	var gate := _b.door()
	var p := _pos(yard[0])
	var into := p - gate
	if absi(into.x) + absi(into.y) != 1:
		return
	var q := p
	while _mine(q.x, q.y) and not _in_row(q):
		_path[_sim.region.index(q.x, q.y)] = true
		q += into
	if absi(into.x) != absi(int(_way.x)):
		return
	while _mine(q.x, q.y):
		q += into


func _soil_color(_cell: int) -> Color:
	return PATH


func _furrowed(_cell: int) -> bool:
	return false


func show_work(progress: float) -> void:
	var m := MeshBuilder.new()
	if progress < 1.0:
		_stakes(m)
		_enclose(m, minf(progress / 0.5, 1.0))
		_frame(m, clampf((progress - 0.4) / 0.6, 0.0, 1.0))
	else:
		_soil(m, _path)
		_enclose(m, 1.0)
		_frame(m, 1.0)
		_details(m)
		if _crops.is_empty():
			_plant()
	mesh = m.build() if not m.is_empty() else null


func _enclose(m: MeshBuilder, part: float) -> void:
	var map := _sim.region
	var gate := _b.door()
	var edges := _edges()
	var middle := _b.origin + _b.size / 2
	for i: int in floori(edges.size() * part):
		var p: Vector2i = edges[i][0]
		var d: Vector2i = edges[i][1]
		var a := Vector3(p.x + maxi(d.x, 0), map.height_m(p.x, p.y), p.y + maxi(d.y, 0))
		var along := Vector3(absi(d.y), 0, absi(d.x))
		if p + d == gate:
			for end: int in 2:
				HopModels.pillar(m, a + along * end)
			continue
		# and an opening in the middle of each side, where the paths go on
		if (p.x == middle.x and d.y or p.y == middle.y and d.x) and _b.cells.size() >= 80:
			continue
		var other := _sim.buildings.at(p + d)
		if other and other < _b.id and _sim.buildings.fields[map.index(p.x + d.x, p.y + d.y)]:
			continue
		HopModels.wall(m, a, along, p.x * 31 + p.y * 7 + d.x)


## Beds, poles, and the ropes: along the rows, across from row to row, and down to the ground at the ends.
func _frame(m: MeshBuilder, part: float) -> void:
	var a3 := Vector3(_way.x, 0, _way.y)
	for i: int in floori(crop.size() * minf(part * 2.0, 1.0)):
		HopModels.mound(m, _foot(i), a3)
	var standing: Dictionary[Vector2i, Vector3] = {}
	for i: int in floori(poles.size() * minf(part * 1.4, 1.0)):
		HopModels.mound(m, poles[i], a3)
		HopModels.pole(m, poles[i])
		standing[Vector2i(floori(poles[i].x), floori(poles[i].z))] = poles[i] + Vector3(0, HopModels.ROPE_Y, 0)
	if part < 0.8:
		return
	for at: Vector2i in standing:
		var ahead := Vector2i(_way)
		for k: int in range(1, POLES + 1):
			if not _in_row(at + ahead * k):
				break
			if standing.has(at + ahead * k):
				HopModels.rope(m, standing[at], standing[at + ahead * k], 0.05 * k)
				break
		var over := at + Vector2i(_across) * gap
		if standing.has(over):
			HopModels.rope(m, standing[at], standing[over], 0.22)
		for s: int in [-1, 1]:
			if _in_row(at + ahead * s) or _in_row(at + ahead * s * 2):
				continue
			# held by a rope outside the last pole, if there is land for it
			var out := at + ahead * s
			if _mine(out.x, out.y) and not yard.has(_sim.region.index(out.x, out.y)):
				var foot := Vector3(at.x + 0.5 + _way.x * s * 1.2, _sim.region.height_m(out.x, out.y), at.y + 0.5 + _way.y * s * 1.2)
				m.beam(standing[at], foot, 0.04, HopModels.ROPE)
				m.box(foot - Vector3(0.05, 0.1, 0.05), foot + Vector3(0.05, 0.16, 0.05), HopModels.WOOD_DARK)


func _details(m: MeshBuilder) -> void:
	var out := (_heap() - Vector2(_b.door()) - Vector2(0.5, 0.5)).rotated(PI * 0.5)
	var n := 0
	for s: float in [1.0, -1.0]:
		var at := _heap() + out * s * 1.1
		if not _mine(floori(at.x), floori(at.y)):
			continue
		if n == 0:
			HopModels.coil(m, _on(at))
		else:
			m.append(HopModels.basket(0.0), Transform3D(Basis(Vector3.UP, 0.5), _on(at) + Vector3(0, 0.16, 0)))
		n += 1


func _on(at: Vector2) -> Vector3:
	return Vector3(at.x, _sim.region.height_m(floori(at.x), floori(at.y)), at.y)


func _foot(i: int) -> Vector3:
	var p := _pos(crop[i])
	return Vector3(p.x + 0.5, _sim.region.height_m(p.x, p.y), p.y + 0.5)


# --- the vines ----------------------------------------------------------------------------------------------

func _plant() -> void:
	_looks.resize(crop.size())
	_looks.fill(Vector2i(-1, 0))
	_pile = _multimesh(CitizenMeshes.load_of(waiting()), yard.size() * 4)
	for k: int in _pile.instance_count:
		@warning_ignore("integer_division")
		var q := _pos(yard[k / 4])
		_pile.set_instance_transform(k, Transform3D(Basis(Vector3.UP, 0.25 * (k % 3 - 1)),
			Vector3(q.x + 0.2 + 0.6 * (k % 2), _sim.region.height_m(q.x, q.y) + SOIL_Y + 0.17, q.y + (0.28 if k % 4 < 2 else 0.74))))
	_pile.visible_instance_count = 0
	_show(_pile, GeometryInstance3D.SHADOW_CASTING_SETTING_ON).visibility_range_end = FAR * 2.0
	lanes = 0
	share_out(maxi(_b.workers, 1))


## What stands at the gate.
func waiting() -> StringName:
	return &"hops"


func _show(mm: MultiMesh, shadows: GeometryInstance3D.ShadowCastingSetting) -> MultiMeshInstance3D:
	var node := super._show(mm, shadows)
	node.material_override = material_override
	return node


func grow(value: float, waiting := 0) -> void:
	if _crops.is_empty():
		return
	_pile.visible_instance_count = mini(ceili(float(waiting) / _loads() * _pile.instance_count), _pile.instance_count)
	growth = value
	var time := Time.get_ticks_msec() / 1000.0
	if time < _next_look and value < Farming.MOW_FROM and value > Farming.SOWN:
		return
	_next_look = time + 0.5
	refresh()


func refresh() -> void:
	var t := _season()
	var tall := clampf(remap(t, 0.55, 1.2, 0.22, 1.0), 0.22, 1.0)
	var changed := absf(tall - _tall) > 0.01 or growth >= Farming.MOW_FROM and growth < Farming.GATHER_FROM
	_tall = tall
	for i: int in crop.size():
		var look := look_of(i)
		if look != _looks[i]:
			_looks[i] = look
			changed = true
	if changed:
		_fill()


func _season() -> float:
	return _sim.calendar.season(_sim.tick) + _sim.calendar.season_progress(_sim.tick)


## How far a vine has come down (0..1) in the harvest.
func _fallen(i: int) -> float:
	if growth < Farming.MOW_FROM:
		return 0.0
	var part := (growth - Farming.MOW_FROM) / (Farming.GATHER_FROM - Farming.MOW_FROM)
	return clampf(((part - _turn_of(i)) / _turn_takes(i) - FALLS) / (LANDS - FALLS), 0.0, 1.0)


## Look and variant (look below 0 = nothing there).
func look_of(i: int) -> Vector2i:
	var variant := absi(hash(Vector2i(crop[i], _b.id))) % HopModels.VARIANTS
	if _b.sown_tick < 0:
		return Vector2i(HopModels.Look.STRING if growth / Farming.SOWN >= _turn_of(i) + _turn_takes(i) * 0.5 else -1, variant)
	if growth >= Farming.GATHER_FROM:
		# plucked in the order of the baskets
		var load := mini(floori((i + 0.5) / crop.size() * _loads()), _loads() - 1)
		var gone := (growth - Farming.GATHER_FROM) / (1.0 - Farming.GATHER_FROM) > _plucked(load)
		return Vector2i(HopModels.Look.CUT if gone else HopModels.Look.HEAP, variant)
	if growth > Farming.MOW_FROM - 0.001:
		return Vector2i(HopModels.Look.HEAP if _fallen(i) >= 1.0 else HopModels.Look.CONES, variant)
	var t := _season() + 0.12 * (RegionGenerator.hash01(_b.id, crop[i], 5) - 0.5)
	var year := float(_sim.calendar.days_per_year() * GameCalendar.MINUTES_PER_DAY)
	var left := (_sim.farming.ripe_of(_b, _sim.building_defs[_b.def_id]) - _sim.tick) / year
	if left <= 0.0:
		return Vector2i(HopModels.Look.CONES, variant)
	if t > 1.8 or left > 0.5:
		return Vector2i(HopModels.Look.CUT if _b.harvested else HopModels.Look.STRING, variant)
	var look := HopModels.Look.CONES
	if t < 0.2:
		look = HopModels.Look.STRING
	elif t < 0.55:
		look = HopModels.Look.SHOOTS
	elif t < 1.15:
		look = HopModels.Look.HALF
	elif t < 1.42:
		look = HopModels.Look.FULL
	return Vector2i(look, variant)


func _fill() -> void:
	var lists: Dictionary[Vector2i, Array] = {}
	for i: int in crop.size():
		if _looks[i].x < 0:
			continue
		if not lists.has(_looks[i]):
			lists[_looks[i]] = []
		lists[_looks[i]].append(i)
	for key: Vector2i in _nodes.keys():
		if not lists.has(key):
			for node: MultiMeshInstance3D in _nodes[key]:
				_crops.erase(node)
				node.queue_free()
			_nodes.erase(key)
	for key: Vector2i in lists:
		var tall := _tall_look(key.x)
		if not _nodes.has(key):
			var pair: Array[MultiMeshInstance3D] = []
			for far: int in (2 if tall else 1):
				var node := _show(_multimesh(_shape(key, far == 1), 0),
					GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tall else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
				if far:
					node.visibility_range_begin = FAR
					node.visibility_range_begin_margin = 3.0
				else:
					node.visibility_range_end = FAR
					node.visibility_range_end_margin = 3.0
				pair.append(node)
			_nodes[key] = pair
		var list: Array = lists[key]
		for node: MultiMeshInstance3D in _nodes[key]:
			node.multimesh.instance_count = list.size()
			for k: int in list.size():
				node.multimesh.set_instance_transform(k, _vine_place(list[k] as int, key.x))


## It throws a shadow and has a simple form for the distance.
func _tall_look(look: int) -> bool:
	return look in [HopModels.Look.HALF, HopModels.Look.FULL, HopModels.Look.CONES]


func _shape(key: Vector2i, far: bool) -> ArrayMesh:
	return HopModels.vine(key.x as HopModels.Look, key.y, far)


func _vine_place(i: int, look: int) -> Transform3D:
	var at := _foot(i) + Vector3(0, 0.1, 0)
	var turn := (absi(hash(Vector2i(crop[i], 3))) % 4) * PI * 0.5
	if look == HopModels.Look.HEAP:
		return Transform3D(Basis(Vector3.UP, turn), _on(_heap_of(i)) + Vector3(0, 0.02, 0))
	if look == HopModels.Look.HALF:
		return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(1, _tall, 1)), at)
	if look in [HopModels.Look.STRING, HopModels.Look.SHOOTS]:
		return Transform3D(Basis(Vector3.UP, 0.0 if not _along_z else PI * 0.5), at)
	var f := _fallen(i)
	if f <= 0.0:
		return Transform3D(Basis(Vector3.UP, turn), at)
	# it slides down its string, faster and faster, and folds up on the ground
	var to := _heap_of(i)
	var side := Vector3(to.x - at.x, 0, to.y - at.z) * f
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(1.0 + 0.3 * f, 1.0 - 0.9 * f * f, 1.0 + 0.3 * f)), at + side)


## Where a cut vine lies: beside the row, on the side of whoever cut it.
func _heap_of(i: int) -> Vector2:
	return _beside_vine(i, 0.62)


## A place beside the vine; every second one at the other side of the row.
func _beside_vine(i: int, out: float, other := false) -> Vector2:
	var p := _foot(i)
	var s := 1.0 if (_row_of(crop[i]).x / gap) % 2 == 0 else -1.0
	return Vector2(p.x, p.z) + _across * s * out * (-1.0 if other else 1.0)


# --- the work -----------------------------------------------------------------------------------------------

func _facing(j: Job, at: Vector2, to: Vector2) -> void:
	j.at = Vector4(at.x, _on(at).y + 0.02, at.y, atan2(to.x - at.x, to.y - at.y))


func _step(j: Job, a: Vector2, b: Vector2, u: float, does: StringName) -> void:
	j.does = does
	j.step = a.distance_to(b) * u
	_facing(j, a.lerp(b, u), b + (b - a))


func job(rank: int, p: float, _pick: int) -> Job:
	var j := Job.new()
	if p < Farming.SOWN:
		var t := _turn(rank, p / Farming.SOWN)
		var i := floori(t.x)
		var other := rank >= lanes
		var at := _beside_vine(i, 0.8, other)
		if t.y < STEP and i > _strip(rank % lanes):
			_step(j, _beside_vine(i - 1, 0.8, other), at, t.y / STEP, &"walk")
			return j
		_facing(j, at, _beside_vine(i, 0.0))
		j.does = &"plant"
		j.step = clampf((t.y - STEP) / (1.0 - STEP), 0.0, 0.999)
	elif p < Farming.MOW_FROM:
		_tend(j, rank)
	elif p < Farming.GATHER_FROM:
		_cut(j, rank, (p - Farming.MOW_FROM) / (Farming.GATHER_FROM - Farming.MOW_FROM))
	else:
		_pluck(j, rank, (p - Farming.GATHER_FROM) / (1.0 - Farming.GATHER_FROM))
	return j


## On stilts from vine to vine, along the rows.
func _tend(j: Job, rank: int) -> void:
	var turn := floori(now / TEND)
	var u := now / TEND - turn
	var here := posmod(turn + rank * 7, crop.size())
	var before := posmod(turn - 1 + rank * 7, crop.size())
	var at := _beside_vine(here, BESIDE)
	if u < 0.3 and here != before and here > 0:
		_step(j, _beside_vine(before, BESIDE), at, u / 0.3, &"stilts")
	else:
		_facing(j, at, _beside_vine(here, 0.0))
		j.does = &"tie"
	j.at.y += HopModels.STILTS


## Every second one cuts on stilts, the others pull with a hook.
func _cut(j: Job, rank: int, part: float) -> void:
	var t := _turn(rank, part)
	var i := floori(t.x)
	var high := on_stilts(rank)
	var other := rank >= lanes
	var out := BESIDE if high else 1.15
	var at := _beside_vine(i, out, other)
	if t.y < STEP and i > _strip(rank % lanes):
		_step(j, _beside_vine(i - 1, out, other), at, t.y / STEP, &"stilts" if high else &"hook_walk")
	else:
		_facing(j, at, _beside_vine(i, 0.0))
		j.does = &"tie" if high else &"hook"
		j.step = clampf((t.y - STEP) / (LANDS - STEP), 0.0, 0.999)
	if high:
		j.at.y += HopModels.STILTS


static func on_stilts(rank: int) -> bool:
	return rank % 2 == 0


## When (0..1 of gathering) the vine of the k-th basket is plucked.
func _plucked(k: int) -> float:
	return _moment(k, PLUCKED)


func _moment(k: int, u: float) -> float:
	var n := float(_loads())
	return lerpf(maxf((k + 1.0 - lanes) / n, 0.0), (k + 1.0) / n, u)


## Takes a stool and a basket to a heap, plucks it, carries the full basket to the gate.
func _pluck(j: Job, rank: int, g: float) -> void:
	var n := _loads()
	var k := rank % lanes
	while k < n and (k + 1.0) / n <= g:
		k += lanes
	var gate := _gate_spot(rank)
	if k >= n:
		_facing(j, gate, _heap())
		j.does = &"stand"
		return
	var from := maxf((k + 1.0 - lanes) / n, 0.0)
	var u := clampf((g - from) / ((k + 1.0) / n - from), 0.0, 1.0)
	var i := _sheaf_cell(k)
	var heap := _heap_of(i)
	var way := (heap - _beside_vine(i, 0.0)).normalized()
	var seat := heap + way * 0.78
	if u < THERE:
		_step(j, gate, seat, u / THERE, &"to_stool")
	elif u < PLUCKED:
		_facing(j, seat, heap)
		j.does = &"pluck"
		j.step = (u - THERE) / (PLUCKED - THERE)
		j.own = Vector4(seat.x, _on(seat).y, seat.y, j.at.w)
	elif u < 0.65:
		_facing(j, seat, heap)
		j.does = &"lift"
		j.step = 0.5 + 0.5 * (u - PLUCKED) / (0.65 - PLUCKED)
	elif u < 0.95:
		_step(j, seat, gate, (u - 0.65) / 0.3, &"carry")
	else:
		_facing(j, gate, _heap())
		j.does = &"lower"
		j.step = (u - 0.95) / 0.05 * 0.5
