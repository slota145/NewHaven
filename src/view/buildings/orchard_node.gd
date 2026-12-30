class_name OrchardNode
extends FieldNode
## An orchard: the meadow with apple trees in loose rows inside a woven fence. The trees grow from saplings on stakes and
## go through the year one after the other: buds, blossom, small green apples, red ones, golden leaves, bare branches.
## A tree keeps its apples until it has been picked. Pickers carry a ladder from tree to tree, empty their bags into
## crates beside the trunk and take the crates to the gate.
## `crop` holds the cells of the trees, so that the strips of FieldNode share out trees.

const PATH := Color("#a98c5c")
const TALL := 0.85
## Metres between two trees.
const APART := 4
## From the trunk to where a picker stands, and to the crates.
const REACH := 1.55
const CRATES := 0.95
## So far from a trunk people pass it.
const PASS := 0.7
## How large a tree is when it is old enough for apples, and before that (parts of Farming.grown_up).
const YOUNG_FROM := 0.22
const GROWN_FROM := 0.62
## What a picker does at one tree, in parts of the time for it: from which part on.
const REACHES := 0.16
const EMPTIES := 0.4
const TO_LADDER := 0.5
const CLIMBS := 0.58
const TAKES := 0.95
## Ticks somebody with shears or a can stays at one tree.
const TEND := 90.0

## Where each trunk really stands, and the free sides of the tree (directions).
var trunks: Array[Vector3] = []
var sides: Array[Array] = []
## The time for things that go by the clock (CitizensView sets it).
var now := 0.0
## From which part of the time for a tree its crate is full.
var empties := EMPTIES
## The distances of this kind of tree.
var apart := APART
var reach := REACH
var margin := 1

var _path: Dictionary[int, bool] = {}
var _nodes: Dictionary[Vector3i, Array] = {}
var _looks: Array[Vector3i] = []
var _size_shown := 0.0
var _litter: Dictionary[StringName, MultiMeshInstance3D] = {}
var _crates: MultiMesh
var _shown_crates := Vector2(-1, -1)
var _next_look := 0.0


func setup(sim: Simulation, b: Building) -> void:
	super.setup(sim, b)
	_choose_places()
	_make_path()


func scarecrow_cell() -> int:
	return -1


## The offset of the grid that gives room for the most trees; none too near to the fence or in the way at the gate.
func _choose_places() -> void:
	var best: Array[int] = []
	for off: int in apart * apart:
		@warning_ignore("integer_division")
		var o := Vector2i(off % apart, off / apart)
		var found: Array[int] = []
		for cell: int in order:
			var p := _pos(cell)
			if posmod(p.x - _b.origin.x, apart) != o.x or posmod(p.y - _b.origin.y, apart) != o.y or yard.has(cell):
				continue
			var free := true
			for d: Vector2i in PathGrid.NEIGHBOURS:
				free = free and _mine(p.x + d.x * margin, p.y + d.y * margin)
			if free:
				found.append(cell)
		if found.size() > best.size():
			best = found
	if best.is_empty():
		best.append(order[order.size() >> 1])
	crop = PackedInt32Array(best)
	for cell: int in crop:
		var p := _pos(cell)
		var a := RegionGenerator.hash01(_b.id + 3, p.x, p.y) * TAU
		var at := Vector2(p) + Vector2(0.5, 0.5) + Vector2.from_angle(a) * 0.22
		trunks.append(Vector3(at.x, _sim.region.height_m(p.x, p.y), at.y))
		var open: Array[Vector2] = []
		for i: int in 4:
			var way := Vector2.from_angle((i + floori(a)) * PI * 0.5 + 0.35)
			var q := at + way * (reach + 0.25)
			if _mine(floori(q.x), floori(q.y)):
				open.append(way)
		if open.is_empty():
			open.append(Vector2.from_angle(a))
		sides.append(open)


## Trodden grass from the gate into the middle.
func _make_path() -> void:
	var gate := _b.door()
	for cell: int in yard:
		_path[cell] = true
	var p := _pos(yard[0])
	var into := p - gate
	if absi(into.x) + absi(into.y) != 1:
		return
	@warning_ignore("integer_division")
	for i: int in (_b.size.x if into.x else _b.size.y) * 2 / 3:
		var q := p + into * i
		if not _mine(q.x, q.y):
			break
		if not crop.has(_sim.region.index(q.x, q.y)):
			_path[_sim.region.index(q.x, q.y)] = true


func _soil_color(_cell: int) -> Color:
	return PATH


func _furrowed(_cell: int) -> bool:
	return false


## The fence goes up piece by piece; the grass stays as it is.
func show_work(progress: float) -> void:
	var m := MeshBuilder.new()
	if progress >= 1.0:
		_soil(m, _path)
		_enclose(m, 1.0)
		_details(m)
		if _crops.is_empty():
			_plant()
	else:
		_stakes(m)
		_enclose(m, progress)
	mesh = m.build() if not m.is_empty() else null


func _enclose(m: MeshBuilder, part: float) -> void:
	var map := _sim.region
	var gate := _b.door()
	var edges := _edges()
	for i: int in floori(edges.size() * part):
		var p: Vector2i = edges[i][0]
		var d: Vector2i = edges[i][1]
		var a := Vector3(p.x + maxi(d.x, 0), map.height_m(p.x, p.y), p.y + maxi(d.y, 0))
		var along := Vector3(absi(d.y), 0, absi(d.x))
		if p + d == gate:
			for end: int in 2:
				GardenModels.post(m, a + along * end, TALL + 0.35)
			OrchardModels.wicket(m, a, (Vector3(-d.x, 0, -d.y) * 0.9 + along * 0.35).normalized(), TALL)
			continue
		var other := _sim.buildings.at(p + d)
		if other and other < _b.id and _sim.buildings.fields[map.index(p.x + d.x, p.y + d.y)]:
			continue
		GardenModels.fence(m, a, along, (p.x + p.y) % 2 == 0, TALL)


## A basket and empty crates near the gate, props under some of the branches once the trees are large.
func _details(m: MeshBuilder) -> void:
	var free := _heap() + (_heap() - Vector2(_b.door()) - Vector2(0.5, 0.5)).rotated(PI * 0.5) * 1.3
	for s: float in [1.0, -1.0]:
		var at := _heap() + (free - _heap()) * s
		if _mine(floori(at.x), floori(at.y)):
			OrchardModels.basket(m, _on(at), &"")
			break
	if _size() < 1.0:
		return
	for i: int in range(0, trunks.size(), 3):
		var ways: Array = sides[i]
		var way := (ways[-1] as Vector2).angle() + 0.55
		var at := Vector2(trunks[i].x, trunks[i].z) + Vector2.from_angle(way) * 1.15
		OrchardModels.prop(m, _on(at), way)


func _on(at: Vector2) -> Vector3:
	return Vector3(at.x, _sim.region.height_m(floori(at.x), floori(at.y)), at.y)


# --- the trees ----------------------------------------------------------------------------------------------

func _size() -> float:
	return _sim.farming.grown_up(_b, _sim.building_defs[_b.def_id])


func _plant() -> void:
	_looks.resize(crop.size())
	_looks.fill(Vector3i(-1, 0, 0))
	for what: StringName in _litters():
		var cells: Array[Transform3D] = []
		for cell: int in order:
			var p := _pos(cell)
			var h := absi(hash(Vector3i(cell, _b.id, hash(what.get_slice("_", 0)))))
			if _path.has(cell) or h % 100 >= _litter_share(what):
				continue
			var near := INF
			for t: Vector3 in trunks:
				near = minf(near, Vector2(t.x, t.z).distance_to(Vector2(p) + Vector2(0.5, 0.5)))
			if _under_trees(what) != (near < 1.75) and what not in [&"flowers", &"tufts"] or near < 0.4:
				continue
			cells.append(Transform3D(Basis(Vector3.UP, (h >> 8) % 4 * PI * 0.5), Vector3(p.x + 0.5, _sim.region.height_m(p.x, p.y) + 0.01, p.y + 0.5)))
		var mm := _multimesh(_litter_mesh(what), cells.size())
		for i: int in cells.size():
			mm.set_instance_transform(i, cells[i])
		_litter[what] = _show(mm, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_litter[what].visibility_range_end = FAR * 0.7
	_crates = _multimesh(CitizenMeshes.load_of(waiting()), _loads())
	_show(_crates, GeometryInstance3D.SHADOW_CASTING_SETTING_ON).visibility_range_end = FAR * 1.5
	_crates.visible_instance_count = 0
	_pile = _multimesh(CitizenMeshes.load_of(waiting()), yard.size() * 6)
	for k: int in _pile.instance_count:
		@warning_ignore("integer_division")
		var q := _pos(yard[k / 6])
		var top := k % 6 >= 4
		var spot := Vector2(0.5, 0.32 if k % 6 == 4 else 0.7) if top else Vector2(0.2 + 0.6 * (k % 2), 0.28 if k % 4 < 2 else 0.72)
		_pile.set_instance_transform(k, Transform3D(Basis(Vector3.UP, 0.1 * (k % 3 - 1)),
			Vector3(q.x + spot.x, _sim.region.height_m(q.x, q.y) + SOIL_Y + 0.12 + (0.29 if top else 0.0), q.y + spot.y)))
	_pile.visible_instance_count = 0
	_show(_pile, GeometryInstance3D.SHADOW_CASTING_SETTING_ON).visibility_range_end = FAR * 2.0
	lanes = 0
	share_out(maxi(_b.workers, 1))


func _litters() -> Array[StringName]:
	return [&"petals", &"apples", &"leaves", &"flowers"]


func _litter_mesh(what: StringName) -> ArrayMesh:
	return OrchardModels.litter(what)


func _under_trees(_what: StringName) -> bool:
	return true


## Percent of the cells where it lies.
func _litter_share(what: StringName) -> int:
	return 40 if what == &"flowers" else 30 if what == &"apples" else 85


## What is picked, in crates or baskets.
func waiting() -> StringName:
	return &"crate_apples"


func _show(mm: MultiMesh, shadows: GeometryInstance3D.ShadowCastingSetting) -> MultiMeshInstance3D:
	var node := super._show(mm, shadows)
	node.material_override = material_override
	return node


func grow(value: float, waiting := 0) -> void:
	if _crops.is_empty():
		return
	_pile.visible_instance_count = mini(ceili(float(waiting) / _loads() * _pile.instance_count), _pile.instance_count)
	growth = value
	_show_crates()
	var time := Time.get_ticks_msec() / 1000.0
	if time < _next_look and value < SOWN_AND_MORE and value > Farming.SOWN:
		return
	_next_look = time + 0.5
	refresh()


const SOWN_AND_MORE := Farming.MOW_FROM


## Every tree as the calendar and the pickers left it.
func refresh() -> void:
	var size := _size()
	var changed := false
	if absf(size - _size_shown) > 0.02 or (size >= 1.0) != (_size_shown >= 1.0):
		changed = true
		if size >= 1.0:
			show_work.call_deferred(1.0)  # the props
		_size_shown = size
	for i: int in crop.size():
		var look := look_of(i)
		if look != _looks[i]:
			_looks[i] = look
			changed = true
	if changed:
		_fill()
	_show_litter()


func _show_litter() -> void:
	var season := _season()
	var blooms := season > 0.5 and season < 1.25 and _size_shown >= GROWN_FROM
	_litter[&"petals"].visible = blooms
	_litter[&"flowers"].visible = season > 0.2 and season < 2.4
	_litter[&"leaves"].visible = season > 2.55 and season < 3.1 and _size_shown >= GROWN_FROM
	var ripe := 0
	for look: Vector3i in _looks:
		ripe += 1 if look.y == OrchardModels.Look.RIPE else 0
	_litter[&"apples"].visible = ripe * 2 >= crop.size()


## 0..4 through the year, 0 = the first day of spring.
func _season() -> float:
	return _sim.calendar.season(_sim.tick) + _sim.calendar.season_progress(_sim.tick)


## The crowns of a few trees in bloom, for bees.
func blossom() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i: int in _looks.size():
		if _looks[i].y == OrchardModels.Look.BLOOM and _looks[i].x == 2 and out.size() < 14:
			out.append(trunks[i] + Vector3(0, 2.1, 0))
	return out


## Age, look and variant of a tree (age below 0 = not planted yet).
func look_of(i: int) -> Vector3i:
	var variant := absi(hash(Vector2i(crop[i], _b.id))) % OrchardModels.VARIANTS
	if _b.sown_tick < 0 and growth / Farming.SOWN < _turn_of(i) + _turn_takes(i) * 0.5:
		return Vector3i(-1, 0, variant)
	var size := _size()
	var age := 0 if size < YOUNG_FROM else 1 if size < GROWN_FROM else 2
	# neighbours are never quite as far as each other
	var t := _season() + 0.24 * (RegionGenerator.hash01(_b.id, crop[i], 5) - 0.5)
	var def: BuildingDef = _sim.building_defs[_b.def_id]
	var year := _sim.calendar.days_per_year() * GameCalendar.MINUTES_PER_DAY
	var left := float(_sim.farming.ripe_of(_b, def) - _sim.tick) / year if _b.sown_tick >= 0 else 1.0
	var harvest := growth >= Farming.MOW_FROM or left <= 0.0
	if harvest and (growth - Farming.MOW_FROM) / (Farming.GATHER_FROM - Farming.MOW_FROM) >= _turn_of(i) + _turn_takes(i) * CLIMBS + _turn_takes(i) * 0.25:
		harvest = false
		left = 1.0
	var bears := age == 2 and (harvest or left < 0.6)
	var look := OrchardModels.Look.GREEN
	if t < 0.0 or t >= 3.0:
		look = OrchardModels.Look.BARE_RIPE if bears and harvest else OrchardModels.Look.BARE
	elif bears and (harvest or left < 0.13):
		look = OrchardModels.Look.RIPE
	elif t < 0.3:
		look = OrchardModels.Look.BUDS
	elif t < 1.0 and age:
		look = OrchardModels.Look.BLOOM
	elif t < 1.4:
		look = OrchardModels.Look.GREEN
	elif bears:
		look = OrchardModels.Look.SMALL
	elif t >= 2.62:
		look = OrchardModels.Look.GOLD
	elif t >= 2.0:
		look = OrchardModels.Look.PICKED
	return Vector3i(age, look, variant)


## One MultiMesh for every kind of tree there is now, near and far.
func _fill() -> void:
	var lists: Dictionary[Vector3i, Array] = {}
	for i: int in crop.size():
		if _looks[i].x < 0:
			continue
		if not lists.has(_looks[i]):
			lists[_looks[i]] = []
		lists[_looks[i]].append(i)
	for key: Vector3i in _nodes.keys():
		if not lists.has(key):
			for node: MultiMeshInstance3D in _nodes[key]:
				_crops.erase(node)
				node.queue_free()
			_nodes.erase(key)
	for key: Vector3i in lists:
		if not _nodes.has(key):
			var pair: Array[MultiMeshInstance3D] = []
			for far: int in 2:
				var node := _show(_multimesh(_tree_mesh(key, far == 1), 0), GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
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
				node.multimesh.set_instance_transform(k, _tree_place(list[k] as int, key.x))


func _tree_mesh(key: Vector3i, far: bool) -> ArrayMesh:
	return OrchardModels.tree(key.x, key.y as OrchardModels.Look, key.z, far)


func _tree_place(i: int, age: int) -> Transform3D:
	var r := RegionGenerator.hash01(_b.id + 9, crop[i], 1)
	var from: float = [0.0, YOUNG_FROM, GROWN_FROM][age]
	var to: float = [YOUNG_FROM, GROWN_FROM, 1.0][age]
	var s := lerpf([0.85, 0.85, 0.68][age] as float, [1.15, 1.3, 1.0][age] as float, clampf(inverse_lerp(from, to, _size_shown), 0.0, 1.0)) * (0.94 + 0.12 * r)
	return Transform3D(Basis(Vector3.UP, r * TAU).scaled(Vector3.ONE * s), trunks[i])


# --- the crates ---------------------------------------------------------------------------------------------

## Tree of the k-th crate, and which of its crates it is.
func _crate_of(k: int) -> Vector2i:
	var i := _sheaf_cell(k)
	var first := k
	while first > 0 and _sheaf_cell(first - 1) == i:
		first -= 1
	return Vector2i(i, k - first)


func _crate_at(k: int) -> Vector3:
	var c := _crate_of(k)
	var way: Vector2 = sides[c.x][0]
	var across := Vector2(-way.y, way.x)
	@warning_ignore("integer_division")
	var at := Vector2(trunks[c.x].x, trunks[c.x].z) + way * CRATES + across * ((c.y % 3 - 1) * 0.62)
	@warning_ignore("integer_division")
	return _on(at) + Vector3(0, 0.12 + c.y / 3 * 0.29, 0)


func _show_crates() -> void:
	if growth < Farming.MOW_FROM or _crates == null:
		if _crates and _shown_crates.x >= 0.0:
			_crates.visible_instance_count = 0
			_shown_crates = Vector2(-1, -1)
		return
	var picked := (growth - Farming.MOW_FROM) / (Farming.GATHER_FROM - Farming.MOW_FROM)
	var taken := (growth - Farming.GATHER_FROM) / (1.0 - Farming.GATHER_FROM)
	var n := 0
	for k: int in _loads():
		var c := _crate_of(k)
		if picked < _turn_of(c.x) + _turn_takes(c.x) * empties or taken > _taken(k):
			continue
		var way: Vector2 = sides[c.x][0]
		_crates.set_instance_transform(n, Transform3D(Basis(Vector3.UP, -way.angle() + PI * 0.5 + 0.12 * (k % 3 - 1)), _crate_at(k)))
		n += 1
	_crates.visible_instance_count = n
	_shown_crates = Vector2(picked, taken)


# --- the work -----------------------------------------------------------------------------------------------

func _side(i: int, k: int, out := REACH) -> Vector2:
	var way: Vector2 = sides[i][posmod(k, sides[i].size())]
	return Vector2(trunks[i].x, trunks[i].z) + way * out


## Somebody at `at` who looks at the trunk.
func _facing(j: Job, i: int, at: Vector2) -> void:
	var look := Vector2(trunks[i].x, trunks[i].z) - at
	j.at = Vector4(at.x, _on(at).y + 0.02, at.y, atan2(look.x, look.y))


## Around the trunk rather than through it.
func _on_way(a: Vector2, b: Vector2, u: float) -> Vector2:
	var at := a.lerp(b, u)
	var way := b - a
	var ahead := way.normalized()
	var side := Vector2(-ahead.y, ahead.x)
	for t: Vector3 in trunks:
		var trunk := Vector2(t.x, t.z)
		var off := (a - trunk).dot(side)
		var from := (a - trunk).dot(ahead)
		var to := (b - trunk).dot(ahead)
		if absf(off) >= PASS or from >= 0.0 or to <= 0.0:
			continue
		# a bow, widest beside the trunk, that begins and ends on the straight line
		var wide := clampf(minf(-from, to), 0.3, 1.5)
		var near := absf((at - trunk).dot(ahead)) / wide
		if near < 1.0:
			at += side * (PASS - absf(off)) * (1.0 if off >= 0.0 else -1.0) * (0.5 + 0.5 * cos(near * PI))
	return at


func _step(j: Job, a: Vector2, b: Vector2, u: float, does: StringName) -> void:
	var at := _on_way(a, b, u)
	var way := b - a
	j.does = does
	j.step = way.length() * u
	j.at = Vector4(at.x, _on(at).y + 0.02, at.y, atan2(way.x, way.y))


func job(rank: int, p: float, pick: int) -> Job:
	var j := Job.new()
	if p < Farming.SOWN:
		var t := _turn(rank, p / Farming.SOWN)
		var i := floori(t.x)
		@warning_ignore("integer_division")
		var side := rank / maxi(lanes, 1) + (rank % maxi(lanes, 1) - _same_before(rank))
		var at := _side(i, side, 0.72)
		# one after the other, or they would walk through each other
		var goes := 0.2 * mini(side, 2)
		if t.y < goes and i > _strip(rank % lanes):
			_facing(j, i - 1, _side(i - 1, side, 0.72))
			j.does = &"plant"
			j.step = 0.999
			return j
		if t.y < goes + 0.2 and i > _strip(rank % lanes):
			_step(j, _side(i - 1, side, 0.72), at, (t.y - goes) / 0.2, &"walk")
			return j
		_facing(j, i, at)
		j.does = &"plant"
		j.step = clampf((t.y - goes - 0.2) / (0.8 - goes), 0.0, 0.999)
	elif p < Farming.MOW_FROM:
		_tend(j, rank, pick)
	elif p < Farming.GATHER_FROM:
		_pick(j, rank, (p - Farming.MOW_FROM) / (Farming.GATHER_FROM - Farming.MOW_FROM))
	else:
		_fetch(j, rank, (p - Farming.GATHER_FROM) / (1.0 - Farming.GATHER_FROM))
	return j


## The tree somebody looks after now: another one than the others.
func _whose(turn: int, rank: int) -> int:
	return (absi(hash(turn)) % crop.size() + rank * maxi(floori(crop.size() / 3.0), 1)) % crop.size()


## Goes from tree to tree: with a can while they are small, later with shears in spring.
func _tend(j: Job, rank: int, _pick_: int) -> void:
	var turn := floori(now / TEND)
	var u := now / TEND - turn
	var here := _whose(turn, rank)
	var before := _whose(turn - 1, rank)
	var large := _size() >= GROWN_FROM
	var out := 1.45 if large else 0.85
	if u < 0.3 and here != before:
		_step(j, _side(before, turn - 1, out), _side(here, turn, out), u / 0.3, &"walk")
		return
	_facing(j, here, _side(here, turn, out))
	j.does = &"prune" if large else &"water"


## First what can be reached from the ground, then the bag is emptied, then the rest from the ladder. Those who come second
## to a tree have no ladder.
func _pick(j: Job, rank: int, part: float) -> void:
	var t := _turn(rank, part)
	var i := floori(t.x)
	var u := t.y
	@warning_ignore("integer_division")
	var second := rank / maxi(lanes, 1) + (rank % maxi(lanes, 1) - _same_before(rank))
	var ground := _side(i, second + 1, REACH - 0.1)
	var climb := _side(i, second + 2, REACH + 0.12)
	var crates: Vector2 = Vector2(trunks[i].x, trunks[i].z) + (sides[i][0] as Vector2) * (CRATES + 0.62)
	j.crop = &"apples"
	if u < REACHES:
		var from := _side(i - 1, second + 2, REACH + 0.12) if i > _strip(rank % lanes) else ground
		if from.distance_to(ground) < 0.1:
			_facing(j, i, ground)
			j.does = &"reach"
		else:
			_step(j, from, ground, u / REACHES, &"ladder_walk")
	elif u < EMPTIES - 0.06:
		_facing(j, i, ground)
		j.does = &"reach"
	elif u < EMPTIES:
		_step(j, ground, crates, (u - EMPTIES + 0.06) / 0.06, &"walk")
	elif u < TO_LADDER:
		_facing(j, i, crates)
		j.does = &"empty"
		j.step = (u - EMPTIES) / (TO_LADDER - EMPTIES)
	elif u < CLIMBS:
		_step(j, crates, climb, (u - TO_LADDER) / (CLIMBS - TO_LADDER), &"walk")
	elif u < TAKES:
		_facing(j, i, climb)
		var up := smoothstep(CLIMBS, CLIMBS + 0.025, u) * (1.0 - smoothstep(TAKES - 0.025, TAKES, u))
		j.at.y += OrchardModels.LADDER * up
		j.does = &"climb"
	else:
		_facing(j, i, climb)
		j.does = &"empty"
		j.step = (u - TAKES) / (1.0 - TAKES)
	j.own = Vector4.ZERO
	if u >= REACHES or i == _strip(rank % lanes):
		# where the ladder waits meanwhile
		var foot := Vector2(trunks[i].x, trunks[i].z) - climb
		var base := climb + foot.normalized() * 0.12
		j.own = Vector4(base.x, _on(base).y, base.y, atan2(foot.x, foot.y))


## With more pickers than trees several have the same one: how many of those before this one do not.
func _same_before(rank: int) -> int:
	var lane := rank % maxi(lanes, 1)
	while lane > 0 and _strip(lane - 1) == _strip(lane):
		lane -= 1
	return lane


## As in FieldNode, but the crate stands beside the trunk.
func _load_spot(k: int) -> Vector2:
	var at := _crate_at(k)
	return Vector2(at.x, at.z)
