class_name FieldNode
extends MeshInstance3D
## One field, laid over the ground: ploughed soil in furrows and a fence (its own mesh), and the crop as
## MultiMeshes with one patch of stalks per cell. The crop's shader makes it grow, ripen and fall under the
## scythe, so nothing is built again while time goes by.
## The node stands at the corner of the region; everything is in the region's coordinates.

const CROP_SHADER := preload("res://assets/shaders/crop.gdshader")
## Beyond this distance the crop is a plain block in each cell (m).
const FAR := 55.0
## Growth at which mowing starts (also in crop.gdshader).
const MOWN_FROM := 0.85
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

## The field's cells in the order they are mown.
var order := PackedInt32Array()
var growth := -1.0

var _sim: Simulation
var _b: Building
## Furrows go along z (in fields longer that way).
var _along_z := false
var _crops: Array[GeometryInstance3D] = []


static func crop_material() -> ShaderMaterial:
	if _crop_material == null:
		_crop_material = ShaderMaterial.new()
		_crop_material.shader = CROP_SHADER
	return _crop_material


func setup(sim: Simulation, b: Building) -> void:
	_sim = sim
	_b = b
	_along_z = b.size.y > b.size.x
	order = b.cells.duplicate()
	if _along_z:
		var size := sim.region.size
		var keys: Array[Vector2i] = []
		for cell: int in order:
			@warning_ignore("integer_division")
			keys.append(Vector2i(cell % size, cell / size))
		keys.sort()
		for i: int in keys.size():
			order[i] = keys[i].y * size + keys[i].x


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


## How far the crop is, 0..1.
func grow(value: float) -> void:
	if absf(value - growth) < 0.001 and (value > 0.0) == (growth > 0.0):
		return
	growth = value
	for g: GeometryInstance3D in _crops:
		g.set_instance_shader_parameter("growth", value)


## Where somebody working here stands: while mowing at the edge of the standing crop, else anywhere.
func work_place(pick: int) -> Vector4:
	var i := (pick & 0xffff) % order.size()
	var turn := ((pick >> 16) & 255) / 255.0 * TAU
	if growth > MOWN_FROM:
		var front := (growth - MOWN_FROM) / (1.0 - MOWN_FROM) * order.size()
		i = clampi(floori(front) - (pick & 0xff) % 9, 0, order.size() - 1)
		turn = PI * 0.5 if _along_z else 0.0
	var p := _pos(order[i])
	return Vector4(p.x + 0.3 + ((pick >> 8) & 15) / 40.0, _sim.region.height_m(p.x, p.y) + SOIL_Y + 0.05,
		p.y + 0.3 + ((pick >> 12) & 15) / 40.0, turn)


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
		var c := Color(SOIL.r * shade, SOIL.g * shade, SOIL.b * shade, 0.0)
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
		# two furrows, each in one piece over even ground
		var back := p - (Vector2i(0, 1) if _along_z else Vector2i(1, 0))
		if map.in_bounds(back.x, back.y) and ploughed.has(map.index(back.x, back.y)) and map.height_m(back.x, back.y) == h:
			continue
		var end := p
		var step := Vector2i(0, 1) if _along_z else Vector2i(1, 0)
		while map.in_bounds(end.x + step.x, end.y + step.y) and ploughed.has(map.index(end.x + step.x, end.y + step.y)) \
				and map.height_m(end.x + step.x, end.y + step.y) == h:
			end += step
		for side: float in [0.25, 0.75]:
			if _along_z:
				m.box(Vector3(p.x + side - 0.15, y, p.y + 0.04), Vector3(p.x + side + 0.15, y + 0.09, end.y + 0.96), Color(RIDGE, 0.0))
			else:
				m.box(Vector3(p.x + 0.04, y, p.y + side - 0.15), Vector3(end.x + 0.96, y + 0.09, p.y + side + 0.15), Color(RIDGE, 0.0))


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
	if order.size() < 50:
		return
	var p := _pos(order[order.size() >> 1])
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
		_sheaf = _sheaf_mesh()
	var turn := Basis(Vector3.UP, PI * 0.5) if _along_z else Basis.IDENTITY
	var stalks := _multimesh(_near, order.size())
	var blocks := _multimesh(_block, order.size())
	var sheaves: Array[int] = []
	for i: int in order.size():
		var p := _pos(order[i])
		var r := RegionGenerator.hash01(_b.id, p.x, p.y)
		var r2 := RegionGenerator.hash01(_b.id + 9, p.x, p.y)
		var at := Vector3(p.x + 0.5, _sim.region.height_m(p.x, p.y) + SOIL_Y, p.y + 0.5)
		var basis := (turn * Basis(Vector3.UP, PI if r > 0.5 else 0.0)).scaled(Vector3(1.0, 0.88 + 0.24 * r2, 1.0))
		var own := Color(float(i) / order.size(), r2, 0, 0)
		for mm: MultiMesh in [stalks, blocks]:
			mm.set_instance_transform(i, Transform3D(basis, at))
			mm.set_instance_custom_data(i, own)
		if r < 0.16:
			sheaves.append(i)
	var bundles := _multimesh(_sheaf, sheaves.size())
	for k: int in sheaves.size():
		bundles.set_instance_transform(k, stalks.get_instance_transform(sheaves[k]))
		bundles.set_instance_custom_data(k, stalks.get_instance_custom_data(sheaves[k]))
	var near := _show(stalks, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	near.visibility_range_end = FAR
	near.visibility_range_end_margin = 3.0
	var far := _show(blocks, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	far.visibility_range_begin = FAR
	far.visibility_range_begin_margin = 3.0
	# the simple blocks throw the shadow, a little lower than the stalks so that their ears stay in the sun
	var shadow := _show(blocks, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	shadow.position.y = -0.2
	if not sheaves.is_empty():
		_show(bundles, GeometryInstance3D.SHADOW_CASTING_SETTING_ON).visibility_range_end = FAR * 2.0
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
	node.material_override = crop_material()
	node.cast_shadow = shadows
	add_child(node)
	_crops.append(node)
	return node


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


static func _sheaf_mesh() -> ArrayMesh:
	var m := MeshBuilder.new()
	_grown(m, Vector3(-0.2, 0.0, -0.2), Vector3(0.2, 0.42, 0.2), RIPE)
	_grown(m, Vector3(-0.14, 0.42, -0.14), Vector3(0.14, 0.56, 0.14), WOOD)
	_grown(m, Vector3(-0.27, 0.56, -0.27), Vector3(0.27, 0.95, 0.27), EAR)
	return _with_kind(m, 1.0)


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
