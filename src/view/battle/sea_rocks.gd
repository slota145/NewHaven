class_name SeaRocks
extends Node3D
## The rocks on the open sea (SeaBattle.rocks): steps of stone, wet and dark at the foot, moss and gulls on top, and surf all
## around. The ravens have put up boards to warn others, after they had found out for themselves.

const CELL := 0.8
const STEP := 0.4
const DEEP := -3.4
const STONE: Array[Color] = [Color("#8c8a84", 0.0), Color("#9b978e", 0.0), Color("#7d7c78", 0.0)]
const WET := Color("#4c5456", 0.0)
const MOSS := Color("#7f9450", 0.0)
const FOAM := 34
const BOARDS: Array[String] = ["SKAŁA\n(sprawdzone)", "UWAGA!\nTwarde", "Tu była\nnasza rufa", "NIE\nPARKOWAĆ"]

var _foam := MultiMesh.new()
var _rocks: Array[Vector3] = []


func setup(things: Material) -> void:
	_foam.transform_format = MultiMesh.TRANSFORM_3D
	_foam.mesh = CitizenMeshes.load_of(&"smoke_white")
	_foam.instance_count = FOAM * SeaSky.ROCKS
	_foam.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _foam
	node.material_override = things
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-4000, -10, -4000), Vector3(9000, 60, 9000))
	node.name = "Foam"
	add_child(node)


func build(rocks: Array[Vector3], number: int, level: float, things: Material) -> void:
	clear()
	_rocks = rocks
	for i: int in rocks.size():
		var r := rocks[i]
		var node := MeshInstance3D.new()
		node.mesh = rock(r.z, number + i * 7, i % 3 != 2)
		node.material_override = things
		node.position = Vector3(r.x, level, r.y)
		node.rotation.y = 0.0
		add_child(node)
		if i % 3 == 0:
			_board(node, r.z, BOARDS[(number + i) % BOARDS.size()], RegionGenerator.hash01(number, i, 9) * TAU, number + i * 7, things)


func clear() -> void:
	for n: Node in get_children():
		if n.name != &"Foam":
			n.queue_free()
	_rocks = []
	_foam.visible_instance_count = 0


static func top(r: float, number: int, x: int, z: int) -> float:
	var away := Vector2(x + 0.5, z + 0.5).length() * CELL
	if away > r:
		return DEEP
	# broad blocks that have split off, and a few crumbs
	var rough := (RegionGenerator.hash01(number, x, z) - 0.5) * 0.5 + (RegionGenerator.hash01(number + 1, floori((x + z * 0.4) / 3.0), floori((z - x * 0.3) / 3.0)) - 0.62) * r * 0.8
	return snappedf(maxf(SeaSky.height(r, away) * 0.92 + rough * smoothstep(0.0, 0.35, 1.0 - away / r), 0.3), STEP)


static func highest(r: float, number: int) -> Vector3:
	var best := Vector3.ZERO
	for x: int in range(-ceili(r / CELL), ceili(r / CELL)):
		for z: int in range(-ceili(r / CELL), ceili(r / CELL)):
			var h := top(r, number, x, z)
			if h > best.y:
				best = Vector3((x + 0.5) * CELL, h, (z + 0.5) * CELL)
	return best


static func rock(r: float, number: int, gulls: bool) -> ArrayMesh:
	var m := MeshBuilder.new()
	var n := ceili(r / CELL)
	var peak := highest(r, number)
	for x: int in range(-n, n):
		for z: int in range(-n, n):
			var h := top(r, number, x, z)
			if h <= DEEP:
				continue
			var lo := Vector3(x * CELL, DEEP, z * CELL)
			var hi := Vector3((x + 1) * CELL, h, (z + 1) * CELL)
			var k := RegionGenerator.hash01(number + 2, x, z)
			var stone := STONE[int(k * 2.99)]
			# only as deep as one can see it beside its neighbours
			var low := h
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				low = minf(low, top(r, number, x + d.x, z + d.y))
			var wet_to := minf(0.9 + 0.4 * k, h)
			if low < wet_to:
				m.box(Vector3(lo.x, maxf(low, DEEP), lo.z), Vector3(hi.x, wet_to, hi.z), WET)
			if h > wet_to:
				var moss := h > 2.4 and RegionGenerator.hash01(number + 3, floori(x / 2.0), floori(z / 2.0)) < 0.42
				m.box(Vector3(lo.x, maxf(wet_to, low - 0.01), lo.z), Vector3(hi.x, h - (0.12 if moss else 0.0), hi.z), stone)
				if moss:
					m.box(Vector3(lo.x, h - 0.12, lo.z), hi, MOSS.darkened(0.12 * k))
	if gulls:
		# (the peak itself may belong to a board)
		for i: int in range(1, 4):
			var a := i * 2.3 + number
			var gx := floori((peak.x + cos(a) * 1.3 * i) / CELL)
			var gz := floori((peak.z + sin(a) * 1.3 * i) / CELL)
			var h := top(r, number, gx, gz)
			if h > 1.0:
				_gull(m, Vector3((gx + 0.5) * CELL, h, (gz + 0.5) * CELL), a)
	return m.build()


## One that has seen better parking.
static func _gull(m: MeshBuilder, at: Vector3, turn: float) -> void:
	var g := MeshBuilder.new()
	g.box(Vector3(-0.1, 0.12, -0.2), Vector3(0.1, 0.32, 0.18), Color("#f4f1e8", 0.0))
	g.box(Vector3(-0.12, 0.2, -0.28), Vector3(0.12, 0.3, 0.06), Color("#a9b0b6", 0.0))
	g.box(Vector3(-0.07, 0.3, 0.1), Vector3(0.07, 0.46, 0.25), Color("#f8f6ef", 0.0))
	g.box(Vector3(-0.025, 0.35, 0.25), Vector3(0.025, 0.39, 0.35), Color("#e8a33a", 0.0))
	for s: float in [-0.05, 0.05]:
		g.box(Vector3(s - 0.015, 0, -0.02), Vector3(s + 0.015, 0.13, 0.02), Color("#e8a33a", 0.0))
	m.append(g, Transform3D(Basis(Vector3.UP, turn), at))


func _board(rock_: Node3D, r: float, words: String, turn: float, number: int, things: Material) -> void:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.09, -1.2, -0.09), Vector3(0.09, 2.2, 0.09), Color(RavenLook.WOOD[0], 0.0))
	m.box(Vector3(-1.25, 1.2, -0.1), Vector3(1.2, 2.5, 0.2), Color(RavenLook.WOOD[1], 0.0))
	m.box(Vector3(-1.3, 1.14, 0.08), Vector3(1.26, 1.24, 0.22), Color(RavenLook.BONE, 0.0))
	var node := MeshInstance3D.new()
	node.mesh = m.build()
	node.material_override = things
	node.position = highest(r, number)
	node.rotation = Vector3(0, turn, 0.09)
	rock_.add_child(node)
	for back: bool in [false, true]:
		_words(node, words, back)


static func _words(node: Node3D, words: String, back: bool) -> void:
	var text := Label3D.new()
	text.text = words
	text.font = ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() else ThemeDB.fallback_font
	text.font_size = 56
	text.outline_size = 0
	text.pixel_size = 0.0068
	text.modulate = Color("#e9dfc4")
	text.line_spacing = -14
	text.position = Vector3(-0.02, 1.86, -0.11 if back else 0.22)
	text.rotation.y = PI if back else 0.0
	text.double_sided = false
	node.add_child(text)


## The surf: lumps of foam that come up the stone and run back.
func surge(now: float, middle: Vector2, level: float, storm: bool) -> void:
	var n := 0
	for i: int in _rocks.size():
		var r := _rocks[i]
		if Vector2(r.x, r.y).distance_to(middle) > 170.0:
			continue
		for k: int in FOAM:
			var a := (k + 0.5 * RegionGenerator.hash01(77, k, i)) * TAU / FOAM
			var beat := 0.5 + 0.5 * sin(now * 1.5 + k * 1.9 + i)
			var far := r.z + 0.35 + 0.4 * (1.0 - beat)
			var at := Vector3(r.x + cos(a) * far, 0, r.y + sin(a) * far)
			at.y = level + Waves.height(at.x, at.z) + (1.1 if storm else 0.35) * beat * beat - 0.05
			_foam.set_instance_transform(n, Transform3D(Basis(Vector3.UP, a * 3.0).scaled(Vector3(1.5, 0.4 + 0.6 * beat, 1.5) * (0.5 + 0.5 * beat) * (1.3 if storm else 0.9)), at))
			n += 1
	_foam.visible_instance_count = n
