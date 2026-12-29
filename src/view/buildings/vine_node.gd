class_name VineNode
extends HopNode
## A vineyard: rows of vines on stakes, along the slope if there is one, with a stone face under every terrace, roses at the
## ends of the rows and a round hut in larger ones. The vines are pruned in spring and summer. When autumn begins the grapes
## are picked into baskets on the back, tipped into crates between the rows, and the crates are carried to the gate, always
## around the rows and never through them.

const Looks := VineModels.Look
## A larger vineyard than this has a hut.
const HUT_FROM := 90
const HUT := 3
## Job.crop of whoever has the basket on the back.
const HOD := &"hod"
## How far from the vines somebody walks and works.
const NEAR := 0.72
const AISLE := 1.0
## Of the time for one vine with a crate beside it: when the basket is tipped.
const TIP := 0.66

var hut_at := Vector2i(-1, -1)
var _hut: Dictionary[int, bool] = {}
var _crates: MultiMesh
var _shown_crates := Vector2i(-1, -1)


func _init() -> void:
	gap = 2


## Along the slope, so that every row keeps its height; on even ground as long as they can be.
func _lengthwise() -> bool:
	var map := _sim.region
	var along_x := 0
	var along_z := 0
	for cell: int in _b.cells:
		var p := _pos(cell)
		if _mine(p.x + 1, p.y):
			along_x += absi(map.height(p.x + 1, p.y) - map.heights[cell])
		if _mine(p.x, p.y + 1):
			along_z += absi(map.height(p.x, p.y + 1) - map.heights[cell])
	if maxi(along_x, along_z) * 5 > _b.cells.size() and absi(along_x - along_z) * 4 > along_x + along_z:
		return along_z < along_x
	return super._lengthwise()


func _choose_rows() -> void:
	_find_hut()
	super._choose_rows()
	# up one row and down the next one, from whichever end is nearer
	var rows: Dictionary[int, Array] = {}
	for cell: int in crop:
		if not rows.has(_row_of(cell).x):
			rows[_row_of(cell).x] = []
		rows[_row_of(cell).x].append(cell)
	crop.clear()
	for row: int in rows:
		var cells: Array = rows[row]
		cells.sort_custom(func(a: int, b: int) -> bool: return _row_of(a).y < _row_of(b).y)
		if not crop.is_empty():
			var last := _row_of(crop[-1]).y
			if absi(_row_of(cells[-1] as int).y - last) < absi(_row_of(cells[0] as int).y - last):
				cells.reverse()
		for cell: int in cells:
			crop.append(cell)


## In a corner, on even ground, as far from the gate as there is room.
func _find_hut() -> void:
	if order.size() < HUT_FROM:
		return
	var best := 0.0
	for cell: int in order:
		var p := _pos(cell)
		var ok := true
		var low := _sim.region.heights[cell]
		var high := low
		for i: int in HUT * HUT:
			@warning_ignore("integer_division")
			var q := p + Vector2i(i % HUT, i / HUT)
			if not _mine(q.x, q.y) or yard.has(_sim.region.index(q.x, q.y)):
				ok = false
				break
			low = mini(low, _sim.region.height(q.x, q.y))
			high = maxi(high, _sim.region.height(q.x, q.y))
		if not ok or high - low > 1:
			continue
		# a corner has other land on two sides
		var free := 0
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var q := p + Vector2i.ONE + d * 2
			free += 0 if _mine(q.x, q.y) else 1
		var far := Vector2(p + Vector2i.ONE).distance_to(Vector2(_b.door())) + free * 40.0
		if free > 1 and far > best:
			best = far
			hut_at = p
	if hut_at.x >= 0:
		for i: int in HUT * HUT:
			@warning_ignore("integer_division")
			_hut[_sim.region.index(hut_at.x + i % HUT, hut_at.y + i / HUT)] = true


## With a way around both ends of the row, and not through the hut.
func _suits(cell: int) -> bool:
	var p := _pos(cell)
	var step := Vector2i(_way)
	return not _hut.has(cell) and _mine(p.x + step.x, p.y + step.y) and _mine(p.x - step.x, p.y - step.y)


func _pole_at(_q: Vector2i, _end: bool) -> bool:
	return false


func waiting() -> StringName:
	return &"grapes"


# --- what stands there ------------------------------------------------------------------------------------------

func _enclose(m: MeshBuilder, part: float) -> void:
	var map := _sim.region
	var gate := _b.door()
	var edges := _edges()
	for i: int in floori(edges.size() * part):
		var p: Vector2i = edges[i][0]
		var d: Vector2i = edges[i][1]
		var a := Vector3(p.x + maxi(d.x, 0), map.height_m(p.x, p.y), p.y + maxi(d.y, 0))
		var along := Vector3(absi(d.y), 0, absi(d.x))
		var q := p + d
		if q == gate:
			for end: int in 2:
				HopModels.pillar(m, a + along * end)
			continue
		if absi(q.x - gate.x) + absi(q.y - gate.y) <= 1:
			continue
		var other := _sim.buildings.at(q)
		if other and other < _b.id and _sim.buildings.fields[map.index(q.x, q.y)]:
			continue
		# a low wall in pieces; where the ground falls away outside, the last terrace needs one
		var falls := map.in_bounds(q.x, q.y) and map.height(q.x, q.y) < map.height(p.x, p.y)
		if falls or RegionGenerator.hash01(_b.id * 5 + 3, floori((p.x + p.y) / 5.0), floori((p.x - p.y) / 5.0)) < 0.55:
			HopModels.wall(m, a, along, p.x * 31 + p.y * 7 + d.x)


func _frame(m: MeshBuilder, part: float) -> void:
	var a3 := Vector3(_way.x, 0, _way.y)
	_terraces(m, part)
	for i: int in floori(crop.size() * minf(part * 1.6, 1.0)):
		var at := _foot(i)
		HopModels.mound(m, at, a3)
		VineModels.stake(m, at - a3 * 0.5, a3, part > 0.7)
		if not _in_row(_pos(crop[i]) + Vector2i(_way)):
			VineModels.stake(m, at + a3 * 0.5, a3, false)
	if hut_at.x >= 0 and part > 0.5:
		var p := hut_at + Vector2i.ONE
		var to := Vector2(_b.origin) + Vector2(_b.size) * 0.5 - Vector2(p)
		var way := Vector2(signf(to.x), 0) if absf(to.x) > absf(to.y) else Vector2(0, signf(to.y))
		VineModels.hut(m, Vector3(p.x + 0.5, _sim.region.height_m(p.x, p.y), p.y + 0.5), way)


## Stones under every step down inside the vineyard.
func _terraces(m: MeshBuilder, part: float) -> void:
	var map := _sim.region
	for i: int in floori(order.size() * minf(part * 1.5, 1.0)):
		var p := _pos(order[i])
		var h := map.height_m(p.x, p.y)
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var q := p + d
			if not _mine(q.x, q.y) or map.height(q.x, q.y) >= map.height(p.x, p.y):
				continue
			var a := Vector3(p.x + maxi(d.x, 0), h, p.y + maxi(d.y, 0))
			VineModels.terrace(m, a, Vector3(absi(d.y), 0, absi(d.x)), Vector3(d.x, 0, d.y), map.height_m(q.x, q.y), h, p.x * 31 + p.y * 7)


func _details(m: MeshBuilder) -> void:
	for i: int in crop.size():
		var p := _pos(crop[i])
		for s: int in [-1, 1]:
			if _in_row(p + Vector2i(_way) * s):
				continue
			var at := Vector2(p) + Vector2(0.5, 0.5) + _way * s * 0.72
			VineModels.rose(m, _on(at), i + s)


func _plant() -> void:
	super._plant()
	_crates = _multimesh(CitizenMeshes.load_of(waiting()), _loads())
	_crates.visible_instance_count = 0
	_show(_crates, GeometryInstance3D.SHADOW_CASTING_SETTING_ON).visibility_range_end = FAR * 2.0


# --- through the year -------------------------------------------------------------------------------------------

func grow(value: float, waits := 0) -> void:
	super.grow(value, waits)
	if _crates:
		_put_crates()


## Between the rows stand those that are full and not yet fetched.
func _put_crates() -> void:
	var picking := growth >= Farming.MOW_FROM and growth < Farming.GATHER_FROM
	var part := (growth - Farming.MOW_FROM) / (Farming.GATHER_FROM - Farming.MOW_FROM)
	var gone := (growth - Farming.GATHER_FROM) / (1.0 - Farming.GATHER_FROM)
	var n := 0
	if picking or growth >= Farming.GATHER_FROM:
		for k: int in _loads():
			var i := _sheaf_cell(k)
			if picking and part < _turn_of(i) + _turn_takes(i) * TIP or not picking and gone > _taken(k):
				continue
			var at := _load_spot(k)
			_crates.set_instance_transform(n, Transform3D(Basis(Vector3.UP, (0.0 if not _along_z else PI * 0.5) + 0.12 * (k % 3 - 1)), _on(at) + Vector3(0, 0.13, 0)))
			n += 1
	_crates.visible_instance_count = n


func refresh() -> void:
	var changed := false
	for i: int in crop.size():
		var look := look_of(i)
		if look != _looks[i]:
			_looks[i] = look
			changed = true
	if changed:
		_fill()


func look_of(i: int) -> Vector2i:
	var variant := absi(hash(Vector2i(crop[i], _b.id))) % VineModels.VARIANTS
	if _b.sown_tick < 0:
		return Vector2i(Looks.YOUNG if growth / Farming.SOWN >= _turn_of(i) + _turn_takes(i) * 0.5 else -1, variant)
	if growth >= Farming.GATHER_FROM:
		return Vector2i(Looks.PICKED, variant)
	if growth > Farming.MOW_FROM - 0.001:
		var part := (growth - Farming.MOW_FROM) / (Farming.GATHER_FROM - Farming.MOW_FROM)
		return Vector2i(Looks.PICKED if part >= _turn_of(i) + _turn_takes(i) * 0.6 and growth > Farming.MOW_FROM else Looks.RIPE, variant)
	var t := _season() + 0.14 * (RegionGenerator.hash01(_b.id, crop[i], 5) - 0.5)
	if not _b.harvested and _sim.tick - _b.sown_tick < 2 * GameCalendar.MINUTES_PER_DAY or t > 3.0:
		return Vector2i(Looks.BARE if _b.harvested else Looks.YOUNG, variant)
	if t < 0.3:
		return Vector2i(Looks.BARE, variant)
	if t < 0.62:
		return Vector2i(Looks.SHOOTS, variant)
	if t < 1.0:
		return Vector2i(Looks.LEAVES, variant)
	if t < 1.2:
		return Vector2i(Looks.BLOOM, variant)
	if t < 1.72:
		return Vector2i(Looks.GREEN, variant)
	if t < 2.0 or _sim.farming.ripe_of(_b, _sim.building_defs[_b.def_id]) - _sim.tick < 6 * GameCalendar.MINUTES_PER_DAY:
		return Vector2i(Looks.RIPE, variant)
	return Vector2i(Looks.PICKED if t < 2.35 else Looks.GOLD if t < 2.85 else Looks.BARE, variant)


func _tall_look(look: int) -> bool:
	return VineModels.leafy(look as VineModels.Look)


func _shape(key: Vector2i, far: bool) -> ArrayMesh:
	return VineModels.vine(key.x as VineModels.Look, key.y, far)


func _vine_place(i: int, _look: int) -> Transform3D:
	var turn := (PI * 0.5 if _along_z else 0.0) + (PI if absi(hash(Vector2i(crop[i], 3))) % 2 else 0.0)
	return Transform3D(Basis(Vector3.UP, turn), _foot(i) + Vector3(0, 0.1, 0))


func _heap_of(i: int) -> Vector2:
	return _beside_vine(i, AISLE)


func _load_spot(k: int) -> Vector2:
	return _heap_of(_sheaf_cell(k))


# --- the work --------------------------------------------------------------------------------------------------

func job(rank: int, p: float, _pick: int) -> Job:
	var j := Job.new()
	if p < Farming.SOWN:
		_at_vines(j, rank, p / Farming.SOWN, &"plant")
	elif p < Farming.MOW_FROM:
		_tend(j, rank)
	elif p < Farming.GATHER_FROM:
		_at_vines(j, rank, (p - Farming.MOW_FROM) / (Farming.GATHER_FROM - Farming.MOW_FROM), &"gather")
	else:
		_carry(j, rank, (p - Farming.GATHER_FROM) / (1.0 - Farming.GATHER_FROM))
	return j


## From vine to vine through the strip.
func _at_vines(j: Job, rank: int, part: float, does: StringName) -> void:
	var t := _turn(rank, part)
	var i := floori(t.x)
	var other := rank >= lanes
	if t.y < STEP and i > _strip(rank % lanes):
		_follow(j, _around(i - 1, i, other), t.y / STEP, &"walk" if does == &"plant" else &"hod_walk")
		j.crop = HOD if does != &"plant" else &""
		return
	var at := _beside_vine(i, NEAR, other)
	_facing(j, at, _beside_vine(i, 0.0))
	j.does = does
	j.step = clampf((t.y - STEP) / (1.0 - STEP), 0.0, 0.999)
	if does == &"plant":
		return
	j.crop = HOD
	if not other and _has_crate(i) and t.y > TIP - 0.1:
		# the basket goes into the crate
		_facing(j, at, _heap_of(i) + _way * 0.01)
		j.does = &"tip"
		j.step = clampf((t.y - TIP + 0.1) / (1.1 - TIP), 0.0, 0.999)
	elif posmod(crop[i] * 7 + rank, 5) == 0 and t.y > 0.45:
		j.does = &"nibble"
		j.step = clampf((t.y - 0.45) / 0.55, 0.0, 0.999)


func _has_crate(i: int) -> bool:
	var k := floori((i + 0.5) / crop.size() * _loads())
	return _sheaf_cell(clampi(k, 0, _loads() - 1)) == i


## The way from one vine to the next one: straight on, or around the end of the row.
func _around(from: int, to: int, other: bool) -> Array[Vector2]:
	var a := _beside_vine(from, NEAR, other)
	var b := _beside_vine(to, NEAR, other)
	var out: Array[Vector2] = [a]
	if _row_of(crop[from]).x != _row_of(crop[to]).x and signf((a - _beside_vine(from, 0.0)).dot(_across)) != signf((_beside_vine(to, 0.0) - a).dot(_across)):
		out.append_array(_past(from, to, a, b))
	out.append(b)
	return out


## Two places before the ends of the rows.
func _past(from: int, to: int, a: Vector2, b: Vector2) -> Array[Vector2]:
	var end := _end_of(from, to)
	var far := _end_of(to, from)
	return [a + _way * (end - a).dot(_way), b + _way * (far - b).dot(_way)]


## Just outside the end of the row of vine i, the one nearer to vine `near`.
func _end_of(i: int, near: int) -> Vector2:
	var p := _pos(crop[i])
	var s := 1 if Vector2(_pos(crop[near]) - p).dot(_way) >= 0.0 else -1
	return _row_end(p, s)


func _row_end(p: Vector2i, s: int) -> Vector2:
	var step := Vector2i(_way) * s
	while _in_row(p + step):
		p += step
	return Vector2(p) + Vector2(0.5, 0.5) + _way * s * 1.02


## Somebody a part u of the way along these places.
func _follow(j: Job, way: Array[Vector2], u: float, does: StringName) -> void:
	var long := 0.0
	for i: int in way.size() - 1:
		long += way[i].distance_to(way[i + 1])
	var left := long * clampf(u, 0.0, 1.0)
	j.does = does
	j.step = left
	for i: int in way.size() - 1:
		var part := way[i].distance_to(way[i + 1])
		if left <= part or i == way.size() - 2:
			var at := way[i].lerp(way[i + 1], clampf(left / maxf(part, 0.001), 0.0, 1.0))
			_facing(j, at, at + (way[i + 1] - way[i] if part > 0.01 else _way))
			return
		left -= part


## Snips the shoots, a few vines a day, and tastes what is not ripe yet.
func _tend(j: Job, rank: int) -> void:
	var turn := floori(now / TEND)
	var u := now / TEND - turn
	var here := posmod(turn + rank * 7, crop.size())
	var before := posmod(turn - 1 + rank * 7, crop.size())
	if u < 0.3 and here != before and here > 0:
		_follow(j, _around(before, here, false), u / 0.3, &"walk")
		return
	_facing(j, _beside_vine(here, NEAR), _beside_vine(here, 0.0))
	j.does = &"nibble" if here % 4 == 1 and u > 0.6 and _looks[here].x >= Looks.GREEN and _looks[here].x <= Looks.RIPE else &"snip"
	j.step = (u - 0.6) / 0.4 if j.does == &"nibble" else 0.0


## To a crate, back with it, around the rows.
func _carry(j: Job, rank: int, g: float) -> void:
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
	var way := _to_crate(k, gate)
	if u < 0.42:
		_follow(j, way, u / 0.42, &"walk")
	elif u < 0.5:
		_follow(j, way, 1.0, &"lift")
		j.step = (u - 0.42) / 0.08
		if j.step < 0.5:
			j.does = &"bend"
	elif u < 0.94:
		way.reverse()
		_follow(j, way, (u - 0.5) / 0.44, &"carry")
	else:
		_facing(j, gate, _heap())
		j.does = &"lower"
		j.step = (u - 0.94) / 0.06 * 0.5


func _to_crate(k: int, gate: Vector2) -> Array[Vector2]:
	var i := _sheaf_cell(k)
	var spot := _heap_of(i)
	var best: Array[Vector2] = []
	var best_long := INF
	for s: int in [-1, 1]:
		var end := _row_end(_pos(crop[i]), s)
		var turn := spot + _way * (end - spot).dot(_way)
		var side := gate + _way * (end - gate).dot(_way)
		var way: Array[Vector2] = [gate]
		if _mine(floori(side.x), floori(side.y)):
			way.append(side)
		way.append(turn)
		way.append(spot - _way * s * -0.6)
		var long := 0.0
		for q: int in way.size() - 1:
			long += way[q].distance_to(way[q + 1])
		if long < best_long:
			best_long = long
			best = way
	return best
