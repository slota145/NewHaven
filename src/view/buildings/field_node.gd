class_name FieldNode
extends MeshInstance3D
## One field, laid over the ground: ploughed soil in furrows and a fence (its own mesh), and the crop as
## MultiMeshes with one patch of stalks per cell. The crop's shader makes it grow, ripen and fall under the
## scythe, so nothing is built again while time goes by.
## The node stands at the corner of the region; everything is in the region's coordinates.

const CROP_SHADER := preload("res://assets/shaders/crop.gdshader")
## Beyond this distance the crop is a plain block in each cell (m).
const FAR := 55.0
const SOIL := Color("#6e4a2c")
const RIDGE := Color("#83592f")
const RIPE := Color("#cf8f2c")
const EAR := Color("#e3ac45")
const WOOD := Color("#7a5232")
const RAIL := Color("#9c6e45")
const STONE := Color("#88837c")
const ROPE := Color("#ddcda4")
const SOIL_Y := 0.05

static var _crop_material: ShaderMaterial
static var _near: ArrayMesh
static var _block: ArrayMesh
static var _sheaf: ArrayMesh
static var _waiting: ArrayMesh

## The field's cells in the order one walks over them: row by row, there and back.
var order := PackedInt32Array()
## Those with grain on them, and the free ones at the gate where the sheaves wait (nearest first).
var crop := PackedInt32Array()
var yard := PackedInt32Array()
var lanes := 1
var growth := -1.0

var _sim: Simulation
var _b: Building
## Furrows go along z (in fields longer that way).
var _along_z := false
var _stubble := false
var _crops: Array[GeometryInstance3D] = []
var _strips: Array[MultiMesh] = []
## Places in `crop` of the instances of each strip (empty = all of them in order).
var _places: Array[PackedInt32Array] = []
var _bundles: MultiMesh
var _pile: MultiMesh


static func crop_material() -> ShaderMaterial:
	if _crop_material == null:
		_crop_material = ShaderMaterial.new()
		_crop_material.shader = CROP_SHADER
	return _crop_material


func setup(sim: Simulation, b: Building) -> void:
	_sim = sim
	_b = b
	_along_z = _lengthwise()
	var keys: Array[Vector2i] = []
	for cell: int in b.cells:
		var p := _pos(cell)
		keys.append(Vector2i(p.x, p.y) if _along_z else Vector2i(p.y, p.x))
	keys.sort_custom(func(a: Vector2i, c: Vector2i) -> bool: return a.x < c.x or a.x == c.x and (a.y < c.y) == (a.x % 2 == 0) and a.y != c.y)
	for k: Vector2i in keys:
		order.append(sim.region.index(k.x, k.y) if _along_z else sim.region.index(k.y, k.x))
	var gate := Vector2(b.door())
	var near := Array(b.cells)
	near.sort_custom(func(a: int, c: int) -> bool:
		var da := gate.distance_squared_to(_pos(a))
		var dc := gate.distance_squared_to(_pos(c))
		return da < dc or da == dc and a < c)
	for i: int in clampi(ceili(near.size() / 30.0), 1, 5):
		yard.append(near[i])
	var scarecrow := scarecrow_cell()
	for cell: int in order:
		if not yard.has(cell) and cell != scarecrow:
			crop.append(cell)


## Rows go along z.
func _lengthwise() -> bool:
	return _b.size.y > _b.size.x


## Larger fields have a scarecrow in the middle (-1 = none).
func scarecrow_cell() -> int:
	return order[order.size() >> 1] if order.size() >= 50 else -1


## Construction: the ploughed part grows cell by cell, inside a line of stakes. At 1 the field has its fence.
func show_work(progress: float) -> void:
	var m := MeshBuilder.new()
	var ploughed: Dictionary[int, bool] = {}
	for i: int in floori(order.size() * progress):
		ploughed[order[i]] = true
	_soil(m, ploughed)
	if progress >= 1.0:
		_fence(m)
		_details(m)
		if _crops.is_empty():
			_plant()
	else:
		_stakes(m)
	mesh = m.build() if not m.is_empty() else null


## How far the crop is, 0..1, and how many sheaves wait at the gate.
func grow(value: float, waiting := 0) -> void:
	if _pile:
		# a big harvest is a big heap, but it does not cover the way in
		_pile.visible_instance_count = mini(ceili(float(waiting) / _loads() * _pile.instance_count), _pile.instance_count)
	if _b.harvested != _stubble:
		_stubble = _b.harvested
		for g: GeometryInstance3D in _crops:
			g.set_instance_shader_parameter("stubble", 1.0 if _stubble else 0.0)
	if absf(value - growth) < 0.001 and (value > 0.0) == (growth > 0.0):
		return
	growth = value
	for g: GeometryInstance3D in _crops:
		g.set_instance_shader_parameter("growth", value)


## What a farmer does now.
class Job:
	extends RefCounted
	## Place, and direction in w.
	var at := Vector4.ZERO
	## sow, hoe, mow, plant, water, pull, fall, walk, carry, bend (with empty hands), lift and lower (bending with a sheaf)
	var does := &"hoe"
	## What grows there (in a garden).
	var crop: StringName = &""
	## Metres walked, or 0..1 of bending down and up.
	var step := 0.0
	## Place and direction of something of their own that stands there meanwhile: a ladder (w), a stool (zero = nothing).
	var own := Vector4.ZERO


## How many farmers share the work: each has a strip of the field, sown and mown at the same time.
func share_out(farmers: int) -> void:
	if farmers <= 0 or farmers == lanes or crop.is_empty():
		return
	# not in the middle of the work: what is mown stays mown
	if lanes and not is_equal_approx(growth, 0.0) and (growth < Farming.SOWN or growth > Farming.MOW_FROM + 0.004) and growth < Farming.GATHER_FROM:
		return
	lanes = farmers
	for s: int in _strips.size():
		var mm := _strips[s]
		for i: int in mm.instance_count:
			var own := mm.get_instance_custom_data(i)
			var k := _places[s][i] if s < _places.size() else i
			own.r = _turn_of(k)
			own.a = _turn_takes(k)
			mm.set_instance_custom_data(i, own)
	if _bundles:
		for k: int in _bundles.instance_count:
			_bundles.set_instance_custom_data(k, Color(_turn_of(_sheaf_cell(k)), 0.5, _taken(k), _turn_takes(_sheaf_cell(k))))


## Farmer number `rank` at this moment of the field's year; pick = a random number for places to hoe.
func job(rank: int, p: float, pick: int) -> Job:
	var j := Job.new()
	if p < Farming.SOWN:
		_along(j, rank, p / Farming.SOWN, 0.0)
		j.does = &"sow"
	elif p < Farming.MOW_FROM:
		var q := _pos(crop[(pick & 0xffff) % crop.size()])
		j.at = Vector4(q.x + 0.3 + ((pick >> 8) & 15) / 40.0, _y(q.x, q.y), q.y + 0.3 + ((pick >> 12) & 15) / 40.0, ((pick >> 16) & 255) / 255.0 * TAU)
		# not over the fence: at the edge they turn to the field
		for i: int in 7:
			if _mine(floori(j.at.x + sin(j.at.w) * 1.5), floori(j.at.z + cos(j.at.w) * 1.5)):
				break
			j.at.w += PI * 0.25
	elif p < Farming.GATHER_FROM:
		# a step behind what is cut, the standing grain ahead
		_along(j, rank, (p - Farming.MOW_FROM) / (Farming.GATHER_FROM - Farming.MOW_FROM), 1.0)
		j.does = &"mow"
	else:
		_fetch(j, rank, (p - Farming.GATHER_FROM) / (1.0 - Farming.GATHER_FROM))
	return j


## On the way along the farmer's strip, row by row.
func _along(j: Job, rank: int, part: float, behind: float) -> void:
	var lane := rank % lanes
	# those who came later walk behind the others
	@warning_ignore("integer_division")
	behind += rank / lanes * 2.5
	var from := _strip(lane)
	var last := maxi(_strip(lane + 1) - 1, from)
	var s := clampf(from + part * (last + 1 - from) - behind, from, last)
	var i := mini(floori(s), last)
	var a := _pos(crop[i])
	var b := _pos(crop[mini(i + 1, last)])
	if i == last and i > from:
		a = _pos(crop[i - 1])
	var t := s - i if i < last else 1.0
	var at := Vector2(a).lerp(Vector2(b), t) + Vector2(0.5, 0.5)
	j.at = Vector4(at.x, lerpf(_y(a.x, a.y), _y(b.x, b.y), smoothstep(0.35, 0.65, t)), at.y, atan2(b.x - a.x, b.y - a.y))
	j.step = s - from


## From the gate to a sheaf and back with it; it is there exactly when the grain counts (ProductionSystem._gather).
func _fetch(j: Job, rank: int, g: float) -> void:
	var n := _loads()
	var k := rank % lanes
	while k < n and (k + 1.0) / n <= g:
		k += lanes
	var gate := _gate_spot(rank)
	j.does = &"stand"
	if k >= n:
		j.at = Vector4(gate.x, _y(floori(gate.x), floori(gate.y)), gate.y, rank * 1.7)
		return
	var from := maxf((k + 1.0 - lanes) / n, 0.0)
	var u := clampf((g - from) / ((k + 1.0) / n - from), 0.0, 1.0)
	var sheaf := _load_spot(k)
	var way := (sheaf - gate).normalized() if sheaf.distance_to(gate) > 0.1 else Vector2.DOWN
	var stop := sheaf - way * 0.55
	var long := gate.distance_to(stop)
	var at := stop
	var look := way
	if u < 0.42:
		at = _on_way(gate, stop, u / 0.42)
		j.does = &"walk"
		j.step = long * u / 0.42
	elif u < 0.5:
		j.step = (u - 0.42) / 0.08
		j.does = &"bend" if j.step < 0.5 else &"lift"
	elif u < 0.94:
		at = _on_way(stop, gate, (u - 0.5) / 0.44)
		look = -way
		j.does = &"carry"
		j.step = long * (u - 0.5) / 0.44
	else:
		at = gate
		look = (_heap() - gate).normalized()
		j.does = &"lower"
		j.step = (u - 0.94) / 0.06 * 0.5
	j.at = Vector4(at.x, _y(floori(at.x), floori(at.y)), at.y, atan2(look.x, look.y))


## Between two places (OrchardNode goes around its trees).
func _on_way(a: Vector2, b: Vector2, u: float) -> Vector2:
	return a.lerp(b, u)


## Where the k-th sheaf lies.
func _load_spot(k: int) -> Vector2:
	return Vector2(_pos(crop[_sheaf_cell(k)])) + Vector2(0.5, 0.5)


func _loads() -> int:
	return Farming.sheaves(_b, _sim.building_defs[_b.def_id])


func _sheaf_cell(k: int) -> int:
	return mini(floori((k + 0.5) / _loads() * crop.size()), crop.size() - 1)


## When (0..1 of gathering) the k-th sheaf is picked up.
func _taken(k: int) -> float:
	var n := float(_loads())
	var from := maxf((k + 1.0 - lanes) / n, 0.0)
	return lerpf(from, (k + 1.0) / n, 0.46)


## First cell of a strip.
func _strip(lane: int) -> int:
	@warning_ignore("integer_division")
	return mini(crop.size() * lane / lanes, crop.size() - 1) if lane < lanes else crop.size()


## Which place of the strip it is, and how far the work there is (0..1).
func _turn(rank: int, part: float) -> Vector2:
	var lane := rank % lanes
	var from := _strip(lane)
	var last := maxi(_strip(lane + 1) - 1, from)
	var s := clampf(from + part * (last + 1 - from), from, last + 0.9999)
	return Vector2(floorf(s), s - floorf(s))


## When in the sowing and in the mowing the turn of this cell comes.
func _turn_of(i: int) -> float:
	var lane := 0
	while lane < lanes - 1 and _strip(lane + 1) <= i:
		lane += 1
	return clampf(float(i - _strip(lane)) / maxi(_strip(lane + 1) - _strip(lane), 1), 0.0, 0.999)


## How long it takes, in the same measure.
func _turn_takes(i: int) -> float:
	var lane := 0
	while lane < lanes - 1 and _strip(lane + 1) <= i:
		lane += 1
	return 1.0 / maxi(_strip(lane + 1) - _strip(lane), 1)


## Middle of the place for sheaves at the gate.
func _heap() -> Vector2:
	return Vector2(_pos(yard[0])) + Vector2(0.5, 0.5)


## Where the farmers put them down: beside it, on the field's side.
func _gate_spot(rank: int) -> Vector2:
	var into := Vector2(_pos(crop[crop.size() >> 1])) - Vector2(_pos(yard[0]))
	return _heap() + into.normalized().rotated((rank % 3 - 1) * 0.7) * 0.95


func _y(x: int, z: int) -> float:
	return _sim.region.height_m(x, z) + SOIL_Y + 0.05


@warning_ignore("integer_division")
func _pos(cell: int) -> Vector2i:
	return Vector2i(cell % _sim.region.size, cell / _sim.region.size)


func _mine(x: int, z: int) -> bool:
	return _sim.buildings.at(Vector2i(x, z)) == _b.id


# --- the ground ---------------------------------------------------------------------------------------------

func _soil(m: MeshBuilder, ploughed: Dictionary[int, bool]) -> void:
	var map := _sim.region
	for cell: int in ploughed:
		var p := _pos(cell)
		var h := map.height_m(p.x, p.y)
		var y := h + SOIL_Y
		var shade := 0.94 + 0.12 * RegionGenerator.hash01(61, p.x, p.y)
		var soil := _soil_color(cell)
		var c := Color(soil.r * shade, soil.g * shade, soil.b * shade, 0.0)
		m.quad(Vector3(p.x, y, p.y), Vector3(p.x + 1, y, p.y), Vector3(p.x + 1, y, p.y + 1), Vector3(p.x, y, p.y + 1), Vector3.UP, c)
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var q := p + d
			var next := map.height_m(q.x, q.y)
			var inside := map.in_bounds(q.x, q.y) and ploughed.has(map.index(q.x, q.y))
			if inside and next >= h:
				continue
			# the step down to the next cell is earth as well
			var low := next if inside else h - 0.02
			var a := Vector3(p.x + maxi(d.x, 0), y, p.y + maxi(d.y, 0)) + Vector3(d.x, 0, d.y) * 0.015
			var e := a + Vector3(absi(d.y), 0, absi(d.x))
			m.quad(a, e, Vector3(e.x, low, e.z), Vector3(a.x, low, a.z), Vector3(d.x, 0, d.y), c.darkened(0.12))
			var in_ := Vector3(d.x, 0, d.y) * 0.015
			m.quad(a, e, e - in_, a - in_, Vector3.UP, c)  # no grass between
		# two furrows, each in one piece over even ground
		if not _furrowed(cell):
			continue
		var back := p - (Vector2i(0, 1) if _along_z else Vector2i(1, 0))
		if map.in_bounds(back.x, back.y) and ploughed.has(map.index(back.x, back.y)) and _furrowed(map.index(back.x, back.y)) and map.height_m(back.x, back.y) == h:
			continue
		var end := p
		var step := Vector2i(0, 1) if _along_z else Vector2i(1, 0)
		while map.in_bounds(end.x + step.x, end.y + step.y) and ploughed.has(map.index(end.x + step.x, end.y + step.y)) and _furrowed(map.index(end.x + step.x, end.y + step.y)) \
				and map.height_m(end.x + step.x, end.y + step.y) == h:
			end += step
		for side: float in [0.25, 0.75]:
			if _along_z:
				m.box(Vector3(p.x + side - 0.15, y, p.y + 0.04), Vector3(p.x + side + 0.15, y + 0.09, end.y + 0.96), Color(RIDGE, 0.0))
			else:
				m.box(Vector3(p.x + 0.04, y, p.y + side - 0.15), Vector3(end.x + 0.96, y + 0.09, p.y + side + 0.15), Color(RIDGE, 0.0))


func _soil_color(_cell: int) -> Color:
	return SOIL


func _furrowed(_cell: int) -> bool:
	return true


## Sides of the field facing other land: [cell, direction].
func _edges() -> Array[Array]:
	var out: Array[Array] = []
	for cell: int in _b.cells:
		var p := _pos(cell)
		for d: Vector2i in PathGrid.NEIGHBOURS:
			if not _mine(p.x + d.x, p.y + d.y):
				out.append([p, d])
	return out


func _stakes(m: MeshBuilder) -> void:
	for e: Array in _edges():
		var p: Vector2i = e[0]
		var d: Vector2i = e[1]
		var y := _sim.region.height_m(p.x, p.y)
		var lo := Vector3(p.x + maxi(d.x, 0), y, p.y + maxi(d.y, 0))
		var hi := lo + Vector3(absi(d.y), 0, absi(d.x))
		if (p.x + p.y) % 3 == 0:
			m.box(lo + Vector3(-0.05, 0, -0.05), lo + Vector3(0.05, 0.6, 0.05), Color(WOOD, 0.0))
		m.box(lo + Vector3(-0.015, 0.45, -0.015), hi + Vector3(0.015, 0.48, 0.015), Color(ROPE, 0.0), true)


## Wooden fences and low stone walls in turns, with gaps and a way in at the gate.
func _fence(m: MeshBuilder) -> void:
	var map := _sim.region
	var gate := _b.door()
	for e: Array in _edges():
		var p: Vector2i = e[0]
		var d: Vector2i = e[1]
		var q := p + d
		if absi(q.x - gate.x) + absi(q.y - gate.y) <= 1:
			continue
		var other := _sim.buildings.at(q)
		if other and other < _b.id and _sim.buildings.fields[map.index(q.x, q.y)]:
			continue  # the older field next to it has a fence there already
		var y := map.height_m(p.x, p.y)
		var a := Vector3(p.x + maxi(d.x, 0), y, p.y + maxi(d.y, 0))
		var along := Vector3(absi(d.y), 0, absi(d.x))
		var kind := RegionGenerator.hash01(_b.id * 7 + 5, floori((p.x + p.y) / 6.0), floori((p.x - p.y) / 6.0))
		if kind < 0.5:
			var post := Vector3(0.07, 0, 0.07)
			m.box(a - post - Vector3(0, 0.3, 0), a + post + Vector3(0, 0.85, 0), Color(WOOD, 0.0))
			m.box(a + along - post - Vector3(0, 0.3, 0), a + along + post + Vector3(0, 0.85, 0), Color(WOOD, 0.0))
			for rail: float in [0.34, 0.64]:
				var w := (Vector3.ONE - along - Vector3.UP) * 0.035
				m.box(a - w + Vector3(0, rail, 0), a + along + w + Vector3(0, rail + 0.1, 0), Color(RAIL, 0.0), true)
		elif kind < 0.82:
			for i: int in 2:
				var r := RegionGenerator.hash01(83 + i, p.x * 3 + d.x, p.y * 3 + d.y)
				var c := Color(STONE.r * (0.88 + 0.24 * r), STONE.g * (0.88 + 0.24 * r), STONE.b * (0.88 + 0.24 * r), 0.0)
				var w := (Vector3.ONE - along - Vector3.UP) * (0.13 + 0.05 * r)
				m.box(a + along * i * 0.5 - w - Vector3(0, 0.3, 0), a + along * (i * 0.5 + 0.5) + w + Vector3(0, 0.38 + 0.2 * r, 0), c)


## A scarecrow in the middle of larger fields.
func _details(m: MeshBuilder) -> void:
	if scarecrow_cell() < 0:
		return
	var p := _pos(scarecrow_cell())
	var o := Vector3(p.x + 0.5, _sim.region.height_m(p.x, p.y), p.y + 0.5)
	var coat := Color("#3f6fb0") if _b.id % 2 else Color("#b33a30")
	for part: Array in [[Vector3(-0.05, 0, -0.05), Vector3(0.05, 1.5, 0.05), WOOD], [Vector3(-0.7, 1.3, -0.04), Vector3(0.7, 1.38, 0.04), WOOD],
			[Vector3(-0.2, 0.85, -0.12), Vector3(0.2, 1.42, 0.12), coat], [Vector3(-0.55, 1.22, -0.08), Vector3(0.55, 1.42, 0.08), coat],
			[Vector3(-0.15, 1.42, -0.15), Vector3(0.15, 1.72, 0.15), Color("#ddb98a")],
			[Vector3(-0.27, 1.7, -0.27), Vector3(0.27, 1.76, 0.27), RIPE], [Vector3(-0.15, 1.76, -0.15), Vector3(0.15, 1.92, 0.15), RIPE]]:
		m.box(o + (part[0] as Vector3), o + (part[1] as Vector3), Color(part[2] as Color, 0.0), true)


# --- the crop -----------------------------------------------------------------------------------------------

func _plant() -> void:
	if _near == null:
		_near = _patch()
		_block = _far_patch()
		_sheaf = _sheaf_mesh(1.0)
		_waiting = _sheaf_mesh(2.0)
	var turn := Basis(Vector3.UP, PI * 0.5) if _along_z else Basis.IDENTITY
	var stalks := _multimesh(_near, crop.size())
	var blocks := _multimesh(_block, crop.size())
	for i: int in crop.size():
		var p := _pos(crop[i])
		var r := RegionGenerator.hash01(_b.id, p.x, p.y)
		var r2 := RegionGenerator.hash01(_b.id + 9, p.x, p.y)
		var at := Vector3(p.x + 0.5, _sim.region.height_m(p.x, p.y) + SOIL_Y, p.y + 0.5)
		var basis := (turn * Basis(Vector3.UP, PI if r > 0.5 else 0.0)).scaled(Vector3(1.0, 0.88 + 0.24 * r2, 1.0))
		for mm: MultiMesh in [stalks, blocks]:
			mm.set_instance_transform(i, Transform3D(basis, at))
			mm.set_instance_custom_data(i, Color(0, r2, 0, 0))
	_strips = [stalks, blocks]
	_bundles = _multimesh(_sheaf, _loads())
	for k: int in _bundles.instance_count:
		_bundles.set_instance_transform(k, stalks.get_instance_transform(_sheaf_cell(k)))
	_pile = _multimesh(_waiting, yard.size() * 4)
	for k: int in _pile.instance_count:
		@warning_ignore("integer_division")
		var q := _pos(yard[k / 4])
		_pile.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.3),
			Vector3(q.x + 0.26 + 0.48 * (k % 2), _sim.region.height_m(q.x, q.y) + SOIL_Y, q.y + (0.26 if k % 4 < 2 else 0.74))))
		_pile.set_instance_custom_data(k, Color(0, 0.3 + 0.4 * (k % 3) / 2.0, 0, 0))
	_pile.visible_instance_count = 0
	lanes = 0
	share_out(maxi(_b.workers, 1))
	var near := _show(stalks, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	near.visibility_range_end = FAR
	near.visibility_range_end_margin = 3.0
	var far := _show(blocks, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	far.visibility_range_begin = FAR
	far.visibility_range_begin_margin = 3.0
	# the simple blocks throw the shadow, a little lower than the stalks so that their ears stay in the sun
	var shadow := _show(blocks, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	shadow.position.y = -0.2
	for sheaves: MultiMesh in [_bundles, _pile]:
		_show(sheaves, GeometryInstance3D.SHADOW_CASTING_SETTING_ON).visibility_range_end = FAR * 2.0
	growth = -1.0
	grow(0.0)


func _multimesh(p_mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = p_mesh
	mm.instance_count = count
	return mm


func _show(mm: MultiMesh, shadows: GeometryInstance3D.ShadowCastingSetting) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _look()
	node.cast_shadow = shadows
	add_child(node)
	_crops.append(node)
	return node


func _look() -> ShaderMaterial:
	return crop_material()


## One cell of grain around its middle: two rows of stalks with ears.
static func _patch() -> ArrayMesh:
	var m := MeshBuilder.new()
	for row: int in 2:
		for i: int in 4:
			var r := RegionGenerator.hash01(5, row, i)
			var x := -0.375 + i * 0.25 + (r - 0.5) * 0.06
			var z := -0.25 + row * 0.5 + (RegionGenerator.hash01(6, row, i) - 0.5) * 0.12
			var top := 0.78 + 0.32 * r
			var c := RIPE.lerp(EAR, r)
			_grown(m, Vector3(x - 0.115, 0.0, z - 0.19), Vector3(x + 0.115, top, z + 0.19), c)
	return _with_kind(m, 0.0)


static func _far_patch() -> ArrayMesh:
	var m := MeshBuilder.new()
	_grown(m, Vector3(-0.47, 0.0, -0.44), Vector3(0.47, 0.88, 0.44), RIPE.lerp(EAR, 0.4))
	return _with_kind(m, 0.0)


static func _sheaf_mesh(kind: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	_grown(m, Vector3(-0.2, 0.0, -0.2), Vector3(0.2, 0.42, 0.2), RIPE)
	_grown(m, Vector3(-0.14, 0.42, -0.14), Vector3(0.14, 0.56, 0.14), WOOD)
	_grown(m, Vector3(-0.27, 0.56, -0.27), Vector3(0.27, 0.95, 0.27), EAR)
	return _with_kind(m, kind)


## A box whose vertices know how high above the soil they are.
static func _grown(m: MeshBuilder, lo: Vector3, hi: Vector3, c: Color) -> void:
	var from := m.vertices.size()
	m.box(lo, hi, c)
	for i: int in range(from, m.vertices.size()):
		m.colors[i].a = m.vertices[i].y * 0.5


static func _with_kind(m: MeshBuilder, kind: float) -> ArrayMesh:
	var uvs := PackedVector2Array()
	uvs.resize(m.vertices.size())
	uvs.fill(Vector2(0.0, kind))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m.vertices
	arrays[Mesh.ARRAY_NORMAL] = m.normals
	arrays[Mesh.ARRAY_COLOR] = m.colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = m.indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
