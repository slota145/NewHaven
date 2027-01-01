class_name TorchesView
extends Node3D
## The torches of the castle (CastleTorches): iron stands behind the battlements, brackets beside the gates, and everything
## that burns. All of them together are three meshes; which ones burn is told to the shaders, so fifty torches cost the
## phone no more than one. Real lamps are lent by GarrisonView to the ones next to the camera.

const FLAME := preload("res://assets/shaders/torch_flame.gdshader")
const LIGHT := preload("res://assets/shaders/torch_light.gdshader")
const IRON := Color("#45444a")
const WOOD := Color("#6b492c")
const PITCH := Color("#33291f")
## Metres around a torch where the floor shines, and up to where the stands are drawn.
const POOL := 3.1
const FAR := 120.0
const NEAR := 30.0

var ears: SoundView
var _sim: Simulation
var _stands: MeshInstance3D
var _flames: MeshInstance3D
var _light: MeshInstance3D
var _version := -1
var _burns := PackedFloat32Array()
var _flame_ink := ShaderMaterial.new()
var _light_ink := ShaderMaterial.new()


func setup(sim: Simulation, lit: Material) -> void:
	_sim = sim
	_flame_ink.shader = FLAME
	_light_ink.shader = LIGHT
	_stands = _node(lit)
	_flames = _node(_flame_ink)
	_light = _node(_light_ink)
	for node: MeshInstance3D in [_flames, _light]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burns.resize(CastleTorches.MOST)


func _node(ink: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.material_override = ink
	add_child(node)
	return node


## Dark by day, 1 at night.
static func night_at(minute: float) -> float:
	return smoothstep(18.3 * 60, 20.3 * 60, minute) if minute > 720.0 else 1.0 - smoothstep(4.5 * 60, 5.6 * 60, minute)


## eye: what the camera looks at; fires gets [where, how strong] of those near it.
func step(time: float, delta: float, eye: Vector3, fires: Array[Array]) -> void:
	_sim.garrison.spots()
	var torches := _sim.garrison.torches
	if _version != torches.version:
		_version = torches.version
		_build()
		for n: int in torches.list.size():
			_burns[n] = 1.0 if torches.burns(torches.list[n]) else 0.0
		_tell()
	if torches.list.is_empty():
		return
	var changed := false
	for n: int in torches.list.size():
		var t := torches.list[n]
		var goal := 1.0 if torches.burns(t) else 0.0
		if _burns[n] != goal:
			if goal > 0.0 and _burns[n] == 0.0 and ears and torches.lit.has(t.key):
				ears.play(&"torch", t.at, maxf(ears.work_volume(), 0.3))
			# they do not go out all at once
			_burns[n] = move_toward(_burns[n], goal, delta * (1.1 if goal > 0.0 else 0.12 + 0.05 * (n % 5)))
			changed = true
		if _burns[n] > 0.3 and eye.distance_squared_to(t.at) < NEAR * NEAR:
			fires.append([t.at + Vector3(t.out.x, 0.35, t.out.y) * 0.5, _burns[n] * 0.8])
	if changed:
		_tell()
	var night := night_at(fposmod(_sim.calendar.minute_of_day(_sim.tick) + time - floorf(time), 1440.0))
	_light.visible = night > 0.01
	_light_ink.set_shader_parameter("night", night)
	var burning := false
	for n: int in torches.list.size():
		burning = burning or _burns[n] > 0.03
	_flames.visible = burning


func _tell() -> void:
	_flame_ink.set_shader_parameter("burns", _burns)
	_light_ink.set_shader_parameter("burns", _burns)


func _build() -> void:
	var stands := MeshBuilder.new()
	var flames := SurfaceTool.new()
	flames.begin(Mesh.PRIMITIVE_TRIANGLES)
	var light := SurfaceTool.new()
	light.begin(Mesh.PRIMITIVE_TRIANGLES)
	var list := _sim.garrison.torches.list
	for n: int in list.size():
		var t := list[n]
		stands.append(bracket() if t.gate else stand(), Transform3D(Basis(Vector3.UP, atan2(t.out.x, t.out.y)), t.at))
		_flame(flames, t.at, n)
		_shine(light, t, n)
	_stands.mesh = null if list.is_empty() else stands.build()
	_flames.mesh = null if list.is_empty() else flames.commit()
	_light.mesh = null if list.is_empty() else light.commit()
	_light.extra_cull_margin = 3.0


## An iron stand on the walkway, close to the breastwork; the flame is at the origin, +z points away from the wall.
static func stand() -> MeshBuilder:
	var m := MeshBuilder.new()
	for k: int in 3:
		var a := k * TAU / 3.0 + PI / 2.0
		m.beam(Vector3(0, -1.5, 0), Vector3(cos(a) * 0.22, -1.72, sin(a) * 0.22), 0.05, IRON)
	m.beam(Vector3(0, -1.52, 0), Vector3(0, -0.42, 0), 0.06, IRON)
	_torch(m, Vector3.ZERO)
	return m


## An arm out of the wall with the torch leaning away from it.
static func bracket() -> MeshBuilder:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.09, -0.75, -0.34), Vector3(0.09, -0.3, -0.29), IRON, true)
	m.beam(Vector3(0, -0.42, -0.3), Vector3(0, -0.36, -0.04), 0.055, IRON)
	m.beam(Vector3(0, -0.68, -0.3), Vector3(0, -0.4, -0.06), 0.045, IRON)
	m.beam(Vector3(0, -0.78, -0.14), Vector3(0, -0.3, -0.02), 0.07, WOOD)
	_torch(m, Vector3.ZERO)
	return m


## The head: pitch and cloth in a small iron basket.
static func _torch(m: MeshBuilder, at: Vector3) -> void:
	m.box(at + Vector3(-0.08, -0.4, -0.08), at + Vector3(0.08, -0.12, 0.08), WOOD)
	m.box(at + Vector3(-0.1, -0.16, -0.1), at + Vector3(0.1, 0.03, 0.1), PITCH)
	for s: float in [-1.0, 1.0]:
		m.beam(at + Vector3(s * 0.08, -0.32, -0.08), at + Vector3(s * 0.15, 0.02, -0.13), 0.035, IRON)
		m.beam(at + Vector3(s * 0.08, -0.32, 0.08), at + Vector3(s * 0.15, 0.02, 0.13), 0.035, IRON)
	m.box(at + Vector3(-0.17, -0.06, -0.15), at + Vector3(0.17, -0.02, -0.12), IRON, true)
	m.box(at + Vector3(-0.17, -0.06, 0.12), at + Vector3(0.17, -0.02, 0.15), IRON, true)
	m.box(at + Vector3(-0.17, -0.06, -0.15), at + Vector3(-0.14, -0.02, 0.15), IRON, true)
	m.box(at + Vector3(0.14, -0.06, -0.15), at + Vector3(0.17, -0.02, 0.15), IRON, true)


## Three tongues of blocks, one within the other.
static func _flame(m: SurfaceTool, at: Vector3, n: int) -> void:
	var tongues: Array[Array] = [
		[Vector2(-0.01, 0.0), 0.13, 0.5, Color("#f0711c")], [Vector2(0.06, 0.05), 0.085, 0.34, Color("#e85a14")], [Vector2(-0.07, 0.03), 0.08, 0.3, Color("#f58a24")],
		[Vector2(0.0, 0.0), 0.1, 0.33, Color("#ffb732")], [Vector2(0.0, 0.0), 0.06, 0.2, Color("#ffe9a0")]]
	for k: int in tongues.size():
		var one: Array = tongues[k]
		var foot := at + Vector3((one[0] as Vector2).x, 0.0, (one[0] as Vector2).y)
		var wide: float = one[1]
		var high: float = one[2]
		var c: Color = one[3]
		c.a = n / 255.0
		# the brighter ones have to show through: they stand a little out of the others, so draw them wider at the foot
		for part: Vector3 in [Vector3(wide * (1.0 if k < 3 else 1.34), 0.0, 0.45), Vector3(wide * 0.68, 0.45, 0.78), Vector3(wide * 0.34, 0.78, 1.0)]:
			_block(m, foot, part.x, part.y * high, part.z * high, at, c, k)


static func _block(m: SurfaceTool, foot: Vector3, r: float, low: float, high: float, at: Vector3, c: Color, k: int) -> void:
	var corners: Array[Vector2] = [Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)]
	var put := func(p: Vector2, y: float) -> void:
		m.set_color(c)
		m.set_normal(Vector3(k, 1, 0))
		m.set_uv(Vector2(at.y, y / 0.5))
		m.set_uv2(Vector2(at.x, at.z))
		m.add_vertex(foot + Vector3(p.x, y, p.y))
	for i: int in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		for v: Array in [[a, low], [b, low], [b, high], [a, low], [b, high], [a, high]]:
			put.call(v[0], v[1])
	for v: Vector2 in [corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]]:
		put.call(v, high)


## Light on the floor below, on the wall behind, and in the air around the flame.
func _shine(m: SurfaceTool, t: CastleTorches.Torch, n: int) -> void:
	var size := _sim.region.size
	var walls := _sim.walls
	var x0 := floori(t.at.x - POOL)
	var z0 := floori(t.at.z - POOL)
	for z: int in range(z0, ceili(t.at.z + POOL)):
		for x: int in range(x0, ceili(t.at.x + POOL)):
			if not _sim.region.in_bounds(x, z):
				continue
			var cell := _sim.region.index(x, z)
			var y := t.level
			if t.gate:
				if walls.has(cell) or (Vector2(x + 0.5, z + 0.5) - Vector2(t.at.x, t.at.z)).dot(t.out) < -0.6:
					continue
				y = _sim.castle_ways.ground(cell)
			elif not walls.has_walkway(cell) or walls.rise(cell) != Vector2i.ZERO or absf(walls.tops[cell] / 100.0 - t.level) > 0.5 or walls.towers.at_cell(cell):
				continue
			else:
				y = walls.tops[cell] / 100.0
			if absf(y - t.level) > 1.2:
				continue
			for i: int in 4:
				var a := Vector2(x + (i % 2) * 0.5, z + (i >> 1) * 0.5)
				if (a + Vector2(0.25, 0.25)).distance_to(Vector2(t.at.x, t.at.z)) > POOL + 0.3:
					continue
				var c: Array[Vector3] = []
				for p: Vector2 in [a, a + Vector2(0.5, 0), a + Vector2(0.5, 0.5), a + Vector2(0, 0.5)]:
					c.append(Vector3(p.x, y + 0.035, p.y))
				_lit_quad(m, c, t.at, n, 1.0)
	var out := Vector3(t.out.x, 0, t.out.y)
	var side := Vector3(out.z, 0, -out.x)
	if t.gate:
		# the stones of the gate behind it, but not the opening
		var tower: CastleTower = walls.towers.list[t.gate]
		var mid := tower.place(Vector2(0, (1.0 if t.outside else -1.0) * (tower.deep_m() + 0.035)))
		var s := signf(side.dot(t.at - Vector3(mid.x, t.at.y, mid.y)))
		var wide := CastleTower.GATE_WIDE if tower.shape == CastleTower.Shape.GATE else CastleTower.MID_WIDE
		var x_ := CastleTower.WAY
		var lamp := t.at - out * 0.3
		while x_ < wide - 0.01:
			var to := minf(x_ + 0.3, wide)
			for k: int in 8:
				var low := t.at.y - 1.5 + k * 0.5
				var c: Array[Vector3] = []
				for p: Vector2 in [Vector2(x_, low), Vector2(to, low), Vector2(to, low + 0.5), Vector2(x_, low + 0.5)]:
					c.append(Vector3(mid.x, p.y, mid.y) + side * s * p.x)
				_lit_quad(m, c, lamp, n, 1.1, 1.75, 1.0)
			x_ = to
	else:
		# the breastwork in front of it: its inner face, as high as it is everywhere, and fading towards its top
		var steps := ceili(POOL / 0.5)
		for k: int in steps * 2:
			var from := (k - steps) * 0.5
			var face := t.at - out * 0.235
			var c: Array[Vector3] = []
			for p: Vector2 in [Vector2(from, 0.0), Vector2(from + 0.5, 0.0), Vector2(from + 0.5, WallsView.BREAST), Vector2(from, WallsView.BREAST)]:
				c.append(Vector3(face.x, t.level + p.y, face.z) + side * p.x)
			var cell := _sim.region.index(clampi(floori(c[0].x + side.x * 0.25 + out.x * 0.3), 0, size - 1), clampi(floori(c[0].z + side.z * 0.25 + out.z * 0.3), 0, size - 1))
			if walls.has_walkway(cell) and not walls.towers.at_cell(cell):
				_lit_quad(m, c, t.at, n, 1.0, POOL, 0.55, t.level + WallsView.BREAST)
	for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		m.set_color(Color(0.0, n / 255.0, 1.0))
		m.set_uv(v)
		m.add_vertex(t.at + Vector3(0, 0.16, 0))


static func _lit_quad(m: SurfaceTool, c: Array[Vector3], lamp: Vector3, n: int, much: float, reach := POOL, tall := 0.55, top := INF) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		var far := Vector3(c[i].x - lamp.x, (c[i].y - lamp.y) * tall, c[i].z - lamp.z).length()
		var fade := much if top == INF else much * clampf((top - c[i].y) / WallsView.BREAST, 0.0, 1.0)
		m.set_color(Color(clampf(1.0 - (far - 0.25) / (reach - 0.25), 0.0, 1.0) * fade, n / 255.0, 0.0))
		m.set_uv(Vector2.ZERO)
		m.add_vertex(c[i])
