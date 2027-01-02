class_name ChoppingView
extends Node3D
## The governor's block at every woodcutters' hut: an axe in a stump, knotty logs beside it as many as there really are, and
## what happens there while the governor chops: the log, chips, the split wood, and a step to stand on, as befits an office.

const BLOCK := Vector3(-2.05, 0.61, 2.05)
## Where one can stand: before the yard or beside it.
const STANDS: Array[Vector3] = [Vector3(-2.05, 0, 3.14), Vector3(-3.14, 0, 2.05)]
const PILE: Array[Vector3] = [Vector3(-2.26, 0.25, 1.62), Vector3(-1.98, 0.25, 1.55), Vector3(-2.22, 0.25, 1.32), Vector3(-2.12, 0.6, 1.58), Vector3(-2.14, 0.6, 1.33)]
const SHARE := 0.62
## The governor's own logs (CitizenMeshes.load_of wood: three each) before the yard.
const OWN: Array[Vector3] = [Vector3(0.75, 0.33, 2.2), Vector3(0.75, 0.68, 2.2)]
const PUT_DOWN := 3.0
const CHIPS := 7
const MOST_HUTS := 64

## The hut whose axe is in the governor's hands (0 = none).
var hut := 0
var heap := Transform3D.IDENTITY
var _sim: Simulation
var _logs := MultiMesh.new()
var _axes := MultiMesh.new()
var _own: Array[MultiMesh] = [MultiMesh.new(), MultiMesh.new(), MultiMesh.new()]
var _huts: Array[Building] = []
var _version := -1
var _wait := 0.0
var _halves: Array[MeshInstance3D] = []
var _wood: Array[MeshInstance3D] = []
var _chips: Array[MeshInstance3D] = []
var _step: MeshInstance3D
var _put := 0.0
var _put_wood := 0
var _since_hit := 9.0


func _init() -> void:
	name = "Chopping"


func setup(sim: Simulation, wood: Material) -> void:
	_sim = sim
	_many(_logs, _whole_log(), wood, MOST_HUTS * GovernorDeeds.KNOTS)
	_many(_axes, _axe(), wood, MOST_HUTS)
	for i: int in 3:
		_many(_own[i], own_logs(i + 1), wood, MOST_HUTS * OWN.size())
	for i: int in 2:
		_halves.append(_piece(_half(i), wood))
	for i: int in GovernorDeeds.LOAD + 1:
		_wood.append(_piece(CitizenMeshes.load_of(&"split_wood"), wood))
	for i: int in CHIPS:
		_chips.append(_piece(CitizenMeshes.load_of(&"chip"), wood))
	var plank := MeshBuilder.new()
	plank.box(Vector3(-0.42, -0.07, -0.34), Vector3(0.42, 0.0, 0.34), WorkshopModels.LIGHT, true)
	plank.box(Vector3(-0.36, -1.0, -0.28), Vector3(0.36, -0.07, 0.28), WorkshopModels.WOOD, true)
	_step = _piece(plank.build(), wood)
	hide_all()


func _many(multi: MultiMesh, mesh: Mesh, wood: Material, most: int) -> void:
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = most
	multi.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = wood
	node.custom_aabb = AABB(Vector3(-50, -5, -50), Vector3(_sim.region.size + 100, 120, _sim.region.size + 100))
	add_child(node)


func _piece(mesh: Mesh, wood: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = wood
	add_child(node)
	return node


## Half of a short log on its end, the flat side to +x, with the stub of a branch on the bark.
static func _half_into(m: MeshBuilder, side: int) -> void:
	var s := 1.0 if side == 0 else -1.0
	var box := func(a: Vector3, b: Vector3, c: Color) -> void:
		m.box(Vector3(minf(a.x * s, b.x * s), a.y, a.z), Vector3(maxf(a.x * s, b.x * s), b.y, b.z), c, true)
	box.call(Vector3(-0.14, 0, -0.125), Vector3(-0.002, 0.33, 0.125), WorkshopModels.BARK)
	box.call(Vector3(-0.105, 0, -0.095), Vector3(0.0, 0.337, 0.095), Color("#efd3a4", 0.0))
	box.call(Vector3(-0.2, 0.17 if side else 0.08, -0.04), Vector3(-0.13, 0.25 if side else 0.16, 0.04), WorkshopModels.BARK)
	box.call(Vector3(-0.206, 0.19 if side else 0.1, -0.022), Vector3(-0.13, 0.23 if side else 0.14, 0.022), Color("#b98a58", 0.0))


static func _half(side: int) -> ArrayMesh:
	var m := MeshBuilder.new()
	_half_into(m, side)
	return m.build()


static func _whole_log() -> ArrayMesh:
	var m := MeshBuilder.new()
	_half_into(m, 0)
	_half_into(m, 1)
	return m.build()


## One to three logs on a heap.
static func own_logs(n: int) -> ArrayMesh:
	var m := MeshBuilder.new()
	for at: Vector2 in ([Vector2(-0.18, 0.0), Vector2(0.18, 0.0), Vector2(0.0, 0.17)] as Array[Vector2]).slice(0, n):
		m.box(Vector3(-0.55, at.y - 0.08, at.x - 0.16), Vector3(0.55, at.y + 0.08, at.x + 0.16), WorkshopModels.BARK, true)
		m.box(Vector3(-0.55, at.y - 0.16, at.x - 0.08), Vector3(0.55, at.y + 0.16, at.x + 0.08), WorkshopModels.BARK, true)
		m.box(Vector3(-0.56, at.y - 0.11, at.x - 0.11), Vector3(0.56, at.y + 0.11, at.x + 0.11), Color("#efd3a4", 0.0), true)
		m.box(Vector3(-0.565, at.y - 0.05, at.x - 0.05), Vector3(0.565, at.y + 0.05, at.x + 0.05), Color("#c99a62", 0.0), true)
	return m.build()


## Stuck in the block; 0 = the top of the block.
static func _axe() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.beam(Vector3(0.02, 0.1, 0), Vector3(0.52, 0.5, 0.1), 0.05, WorkshopModels.LIGHT)
	m.box(Vector3(-0.07, -0.06, -0.035), Vector3(0.09, 0.18, 0.035), WorkshopModels.STEEL)
	return m.build()


func hide_all() -> void:
	hut = 0
	_put = 0.0
	_wait = 0.0
	_since_hit = 9.0
	for one: MeshInstance3D in _halves + _wood + _chips:
		one.hide()
	_step.hide()


static func block(b: Building) -> Vector3:
	return BuildingModels.within(b, Transform3D(Basis.IDENTITY, BLOCK)).origin


## The places from where one can chop.
static func stands(b: Building) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector3 in STANDS:
		out.append(BuildingModels.within(b, Transform3D(Basis.IDENTITY, p + Vector3(0, BuildingModels.FLOOR_Y, 0))).origin)
	return out


## The nearest hut whose block is within so many metres (null = none).
func hut_near(at: Vector2, reach: float) -> Building:
	_list()
	var best: Building = null
	for b: Building in _huts:
		var there := block(b)
		var d := Vector2(there.x, there.z).distance_to(at)
		if d < reach:
			reach = d
			best = b
	return best


func _list() -> void:
	if _version == _sim.buildings.version:
		return
	_version = _sim.buildings.version
	_huts.clear()
	for b: Building in _sim.buildings.buildings.values():
		if b.def_id == GovernorDeeds.HUT and b.done and _huts.size() < MOST_HUTS:
			_huts.append(b)


func _process(delta: float) -> void:
	_wait -= delta
	if _sim == null or _wait > 0.0:
		return
	_wait = 0.5
	refresh(false)


## on_block: one of the logs of the hut in use stands on the block.
func refresh(on_block: bool) -> void:
	_list()
	var logs := 0
	var axes := 0
	var own := [0, 0, 0]
	for b: Building in _huts:
		var mine: int = _sim.governor.laid.get(b.id, 0)
		var taken := int(on_block and b.id == hut)
		var left := _sim.governor.knots(b.id) - (taken if mine == 0 else 0)
		mine = maxi(mine - taken, 0)
		for i: int in ceili(mine / 3.0):
			var n := mini(mine - i * 3, 3) - 1
			_own[n].set_instance_transform(own[n], BuildingModels.within(b, Transform3D(Basis.IDENTITY, OWN[i])))
			own[n] += 1
		for i: int in maxi(left, 0):
			_logs.set_instance_transform(logs, BuildingModels.within(b, Transform3D(Basis(Vector3.UP, i * 1.9), PILE[i])))
			logs += 1
		if b.id != hut:
			_axes.set_instance_transform(axes, BuildingModels.within(b, Transform3D(Basis.IDENTITY, BLOCK)))
			axes += 1
	_logs.visible_instance_count = logs
	_axes.visible_instance_count = axes
	for n: int in 3:
		_own[n].visible_instance_count = own[n]


func put_down(at: Transform3D, count: int) -> void:
	heap = at
	_put = PUT_DOWN
	_put_wood = count


func struck() -> void:
	_since_hit = 0.0


## body: feet and direction of the governor; on_step: whether they stand at the block.
func show_at(c: Chopping, body: Transform3D, at_block: Vector3, on_step: bool, delta: float) -> void:
	_put = maxf(_put - delta, 0.0)
	_since_hit += delta
	_step.visible = on_step
	_step.transform = body
	if on_step:
		_wait = 0.5
		refresh(c.busy())
	var count := c.wood
	var where := heap
	if not on_step and c.wood > 0:
		where = body * Transform3D(Basis(Vector3.UP, PI * 0.5), CitizensView.LOAD * 1.04 + Vector3(0, -0.12, 0.02))
	elif not on_step and _put > 0.0:
		count = _put_wood
	for i: int in _wood.size():
		_wood[i].visible = i < count
		_wood[i].transform = where * Transform3D(Basis.from_scale(Vector3.ONE * SHARE), _slot(i))
	var turn := Basis(Vector3.UP, body.basis.get_euler().y + PI * 0.5)
	for side: int in 2:
		var half := _halves[side]
		half.visible = c.busy()
		var s := -1.0 if side == 0 else 1.0
		var grow := smoothstep(0.0, 0.35, c.part) if c.state == Chopping.State.PLACE else 1.0
		var gap := 0.012 * c.cracked
		var spot := Transform3D(turn * Basis(Vector3.BACK, -s * 0.05 * c.cracked) * Basis.from_scale(Vector3.ONE * maxf(grow, 0.01)), at_block + turn * Vector3(s * gap, 0, 0))
		if c.state == Chopping.State.SPLIT:
			# apart, to the ground, and from there to the heap
			var t := minf(c.part / 0.45, 1.0)
			var fall := at_block + turn * Vector3(s * (0.03 + 0.5 * t), -0.36 * t * t, 0)
			var gather := smoothstep(0.55, 1.0, c.part)
			fall = fall.lerp(heap * _slot(c.wood + (side if c.gives > 1 else 0)) + Vector3(0, 0.05, 0), gather) + Vector3(0, sin(gather * PI) * 0.35, 0)
			spot = Transform3D(turn * Basis(Vector3.BACK, -s * 1.5 * minf(t * 1.3, 1.0)) * Basis.from_scale(Vector3.ONE * (1.0 - 0.35 * gather)), fall)
		half.transform = spot
	for i: int in CHIPS:
		var h := hash(Vector2i(c.wood * 7 + c.cracked, i))
		var way := (h & 63) / 63.0 * TAU
		var fast := 0.7 + ((h >> 6) & 31) / 31.0 * 1.2
		var t := _since_hit
		_chips[i].visible = t < 0.75 and on_step
		var fly := Vector3(sin(way) * fast * t, maxf((1.5 + ((h >> 11) & 31) / 25.0) * t - 4.9 * t * t, -0.6), cos(way) * fast * t)
		_chips[i].transform = Transform3D(Basis(Vector3.UP, h % 7 + t * 9.0) * Basis(Vector3.RIGHT, t * 14.0 + i), at_block + Vector3(0, 0.3, 0) + fly)


static func _slot(i: int) -> Vector3:
	return Vector3([-0.135, 0.135, -0.135, 0.135, -0.135, 0.135, 0.0][i], [0.0, 0.0, 0.18, 0.18, 0.36, 0.36, 0.54][i], 0.0)
