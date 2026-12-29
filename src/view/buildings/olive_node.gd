class_name OliveNode
extends OrchardNode
## An olive grove: trees far apart on dry yellow grass, pieces of low stone walls around it, lavender. The trees keep their
## leaves in winter, bloom white in late spring and are full of black olives when autumn ends. Then a sheet is spread under
## a tree, the olives are combed down onto it with a rake, the sheet is hauled together and emptied into a basket.
## After a few harvests the trees are very old, thick and hollow.

const Looks := OliveModels.Look
const DRY_GRASS := Color("#b3a558")
const OLD_FROM := 4
## Of the time for one tree: when the sheet is spread, the olives are combed, the sheet hauled, carried and emptied.
const SPREADS := 0.16
const COMBS := 0.23
const HAULS := 0.62
const BEARS := 0.8
const TIPS := 0.88
## From the trunk to the middle of the sheet, and to whoever hauls it.
const SHEET_AT := 1.3
const HAUL_AT := 2.2
const STOOL := 0.3


func _init() -> void:
	empties = 0.94
	apart = 5
	reach = 2.0
	margin = 2


## Every cell is dry grass, a trodden path in between.
func show_work(progress: float) -> void:
	super.show_work(progress)
	if progress < 1.0:
		return
	var m := MeshBuilder.new()
	var all: Dictionary[int, bool] = {}
	for cell: int in order:
		all[cell] = true
	_soil(m, all)
	_enclose(m, 1.0)
	_details(m)
	mesh = m.build()


func _soil_color(cell: int) -> Color:
	if _path.has(cell):
		return Color("#c3a672")
	var p := _pos(cell)
	return DRY_GRASS.lerp(Color("#c9b468"), RegionGenerator.hash01(_b.id + 5, floori(p.x / 2.0), floori(p.y / 2.0)))


## Low walls with gaps, higher and lower.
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
				HopModels.pillar(m, a + along * end, OliveModels.STONES)
			continue
		if absi(q.x - gate.x) + absi(q.y - gate.y) <= 1:
			continue
		var other := _sim.buildings.at(q)
		if other and other < _b.id and _sim.buildings.fields[map.index(q.x, q.y)]:
			continue
		if RegionGenerator.hash01(_b.id * 5 + 3, floori((p.x + p.y) / 4.0), floori((p.x - p.y) / 4.0)) < 0.62:
			HopModels.wall(m, a, along, p.x * 31 + p.y * 7 + d.x, OliveModels.STONES)


## An empty basket at the gate.
func _details(m: MeshBuilder) -> void:
	var side := (_heap() - Vector2(_b.door()) - Vector2(0.5, 0.5)).rotated(PI * 0.5) * 1.3
	for s: float in [1.0, -1.0]:
		var at := _heap() + side * s
		if _mine(floori(at.x), floori(at.y)):
			OliveModels.basket(m, _on(at) + Vector3(0, SOIL_Y, 0), 0.24, false)
			break


func _on(at: Vector2) -> Vector3:
	return super._on(at) + Vector3(0, SOIL_Y * 0.5, 0)


func _litters() -> Array[StringName]:
	return [&"petals", &"fallen", &"tufts", &"lavender", &"lavender_bloom"]


func _litter_mesh(what: StringName) -> ArrayMesh:
	return OliveModels.litter(what)


func _litter_share(what: StringName) -> int:
	return 34 if what == &"tufts" else 7 if what.begins_with("lavender") else 70


func _under_trees(what: StringName) -> bool:
	return not what.begins_with("lavender")


func waiting() -> StringName:
	return &"olives"


func _show_litter() -> void:
	var season := _season()
	_litter[&"petals"].visible = season > 0.62 and season < 1.1 and _size_shown >= GROWN_FROM
	_litter[&"lavender_bloom"].visible = season > 0.8 and season < 2.6
	_litter[&"fallen"].visible = season > 2.4 and season < 3.2 and _size_shown >= GROWN_FROM


## Age, look and variant of a tree (age below 0 = not planted yet).
func look_of(i: int) -> Vector3i:
	var variant := absi(hash(Vector2i(crop[i], _b.id))) % OliveModels.VARIANTS
	if _b.sown_tick < 0 and growth / Farming.SOWN < _turn_of(i) + _turn_takes(i) * 0.5:
		return Vector3i(-1, 0, variant)
	var size := _size()
	var age := 0 if size < YOUNG_FROM else 1 if size < GROWN_FROM else 2
	# not all of them grow old at once
	if _b.harvests >= OLD_FROM + absi(hash(Vector2i(crop[i], 77))) % 3 - (1 if i % 5 == 0 else 0):
		age = 3
	var t := _season() + 0.2 * (RegionGenerator.hash01(_b.id, crop[i], 5) - 0.5)
	var look := Looks.LEAVES
	if growth >= Farming.MOW_FROM:
		var picked := (growth - Farming.MOW_FROM) / (Farming.GATHER_FROM - Farming.MOW_FROM)
		if picked < _turn_of(i) + _turn_takes(i) * (COMBS + HAULS) * 0.5:
			look = Looks.RIPE
	elif _b.sown_tick >= 0 and age >= 2:
		var days := float(_sim.farming.ripe_of(_b, _sim.building_defs[_b.def_id]) - _sim.tick) / GameCalendar.MINUTES_PER_DAY
		var season := float(_sim.calendar.days_per_season)
		if days < season * 0.5:
			look = Looks.RIPE
		elif days < season * 1.5:
			look = Looks.GREEN
		elif t > 0.55 and t < 1.05:
			look = Looks.BLOOM
	return Vector3i(age, look, variant)


func blossom() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i: int in _looks.size():
		if _looks[i].y == Looks.BLOOM and out.size() < 14:
			out.append(trunks[i] + Vector3(0, 2.2, 0))
	return out


func _tree_mesh(key: Vector3i, far: bool) -> ArrayMesh:
	return OliveModels.tree(key.x, key.y as OliveModels.Look, key.z, far)


func _tree_place(i: int, age: int) -> Transform3D:
	if age < 3:
		return super._tree_place(i, age)
	var r := RegionGenerator.hash01(_b.id + 9, crop[i], 1)
	return Transform3D(Basis(Vector3.UP, r * TAU).scaled(Vector3.ONE * (0.92 + 0.12 * r)), trunks[i])


## Now and then somebody listens to an old tree.
func _tend(j: Job, rank: int, pick: int) -> void:
	super._tend(j, rank, pick)
	var turn := floori(now / TEND)
	var here := absi(hash(Vector2i(turn, rank))) % crop.size()
	if j.does == &"prune" and _looks[here].x == 3 and turn % 3 == 0:
		_facing(j, here, _side(here, turn, lerpf(1.45, 1.0, smoothstep(0.3, 0.42, now / TEND - turn))))
		j.does = &"listen"


## Where the k-th helper (from 1) puts the stool: not where the sheet lies, nor by the baskets, near the trunk where the
## wall is close.
func _stool(i: int, k: int) -> Vector2:
	var trunk := Vector2(trunks[i].x, trunks[i].z)
	var sheet: Vector2 = sides[i][posmod(1, sides[i].size())]
	var baskets: Vector2 = sides[i][0]
	var free: Array[Vector2] = []
	for turn: float in [0.5, -0.5, 1.0, 0.75, -0.75]:
		var way := sheet.rotated(turn * PI)
		if way.dot(baskets) > 0.5:
			continue
		var at := trunk + way * (reach + 0.05)
		free.append(at if _mine(floori(at.x), floori(at.y)) else trunk + way * 1.4)
	return free[(k - 1) % free.size()]


func _pick(j: Job, rank: int, part: float) -> void:
	var t := _turn(rank, part)
	var i := floori(t.x)
	var u := t.y
	@warning_ignore("integer_division")
	var second := rank / maxi(lanes, 1) + (rank % maxi(lanes, 1) - _same_before(rank))
	var first := i == _strip(rank % lanes)
	j.own = Vector4.ZERO
	if second > 0:
		# those who come second pluck what is left, on a stool
		var at := _stool(i, second)
		if u < SPREADS and not first:
			_step(j, _stool(i - 1, second), at, u / SPREADS, &"walk")
			return
		_facing(j, i, at)
		j.does = &"stool"
		j.own = Vector4(at.x, j.at.y, at.y, j.at.w)
		j.at.y += STOOL
		return
	var ground := _side(i, 1, reach)
	var haul := _side(i, 1, HAUL_AT)
	var way: Vector2 = sides[i][posmod(1, sides[i].size())]
	var basket: Vector2 = Vector2(trunks[i].x, trunks[i].z) + (sides[i][0] as Vector2) * (CRATES + 0.95)
	if u < SPREADS and not first:
		var from: Vector2 = Vector2(trunks[i - 1].x, trunks[i - 1].z) + (sides[i - 1][0] as Vector2) * (CRATES + 0.95)
		_step(j, from, ground, u / SPREADS, &"sheet_walk")
		return
	if u < BEARS:
		_facing(j, i, ground if u < HAULS else haul)
		j.does = &"spread" if u < COMBS else &"comb" if u < HAULS else &"haul"
		j.step = clampf(inverse_lerp(COMBS, HAULS, u), 0.0, 1.0) if u < HAULS else (u - HAULS) / (BEARS - HAULS)
		var at := Vector2(trunks[i].x, trunks[i].z) + way * SHEET_AT
		if u < HAULS:
			j.own = Vector4(at.x, _on(at).y + 0.03, at.y, -way.angle() + PI * 0.5)
	elif u < TIPS:
		_step(j, haul, basket, (u - BEARS) / (TIPS - BEARS), &"bundle_walk")
	else:
		_facing(j, i, basket)
		j.does = &"empty"
		j.crop = &"olives"
		j.step = (u - TIPS) / (1.0 - TIPS)
