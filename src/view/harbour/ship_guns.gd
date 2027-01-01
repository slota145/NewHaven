class_name ShipGuns
extends Node3D
## The gun ports of a warship of ours (assets/concepts/military/warships_v01.jpg): golden frames, blue lids with a sun, bronze
## barrels behind them, on both sides of the hull. For a broadside the lids go up, the guns run out and jump back one after
## another (Gunnery says when). The same on the stocks, where port after port is cut and gun after gun put in.

const SIZE := 0.37
const BARREL := 0.86
## The muzzle behind the closed lid, half out as on other days, and run out (m from the planks).
const IN := -0.2
const REST := 0.42
const OUT := 0.86
const JUMP := 0.7
const NAVY := Color("#1e3466", 0.0)
const NAVY_LIGHT := Color("#223b74", 0.0)
const GOLD := ShipMesh.GOLD
const FAR := 260.0
## Out of the wind: a long pennant with a cut tail.
const STREAMER := Vector2(5.2, 0.62)

static var _made: Dictionary[StringName, ArrayMesh] = {}

var _look: ShipLook
var _ports: Array[Vector3] = []
var _painted: Array[Vector3] = []
var _frames := MultiMesh.new()
var _lids := MultiMesh.new()
var _barrels := MultiMesh.new()
var _state := -1
var _streamer := MeshInstance3D.new()


## raven: a ship of the Raven Brotherhood, whatever it was built as.
func setup(look: ShipLook, wood: Material, water_y: float, raven := false) -> void:
	raven = raven or look is RavenLook
	_look = look
	_ports = look.gun_ports()
	_painted = look.painted_ports()
	var many := (_ports.size() + _painted.size()) * 2
	for part: Array in [[_frames, &"frame", many], [_lids, &"lid", many], [_barrels, &"barrel", _ports.size() * 2]]:
		var mm: MultiMesh = part[0]
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = RavenLook.gun_part(part[1]) if raven else mesh(part[1])
		mm.instance_count = part[2]
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = wood
		node.custom_aabb = AABB(Vector3(-6.5, 0, -19), Vector3(13, 6, 38))
		node.visibility_range_end = FAR
		add_child(node)
	_streamer.mesh = mesh(&"streamer")
	_streamer.material_override = ShipRig.cloth(water_y, &"wave", 0.13)
	_streamer.position = look.streamer
	add_child(_streamer)


## cut: how many of the ports are there (0..1), fitted: how many guns; open: the lids of the -x and the +x side (0..1);
## since: ticks since a broadside of these sides began (-1 = none).
func show_guns(cut: float, fitted: float, open: Vector2, since := Vector2(-1, -1), flag := true) -> void:
	_streamer.visible = flag
	var now := hash([roundi(cut * 200.0), roundi(fitted * 200.0), roundi(open.x * 60.0), roundi(open.y * 60.0), since])
	if now == _state:
		return
	_state = now
	var n := _ports.size()
	var frames := 0
	var lids := 0
	var guns := 0
	for i: int in n:
		for s: int in 2:
			var number := i * 2 + s
			if number >= cut * n * 2 - 0.01:
				continue
			var at := place(_ports[i], s * 2 - 1)
			_frames.set_instance_transform(frames, at)
			frames += 1
			var share := clampf(fitted * n * 2 - number, 0.0, 1.0)
			if share <= 0.0:
				continue
			var up := (open.y if s else open.x) if share >= 1.0 else 1.0
			_lids.set_instance_transform(lids, at * lid(up))
			lids += 1
			var fired := since.y if s else since.x
			_barrels.set_instance_transform(guns, at * Transform3D(Basis.from_scale(Vector3.ONE * BARREL), Vector3(0, -0.02, out_by(up, fired - Gunnery.bang(i) if fired >= 0.0 else -99.0) * share - 1.35 * BARREL)))
			guns += 1
	for i: int in _painted.size() if cut >= 1.0 and fitted >= 0.999 else 0:
		for s: int in 2:
			var at := place(_painted[i], s * 2 - 1)
			_frames.set_instance_transform(frames, at)
			_lids.set_instance_transform(lids, at * lid(0.0))
			frames += 1
			lids += 1
	_frames.visible_instance_count = frames
	_lids.visible_instance_count = lids
	_barrels.visible_instance_count = guns


## How far the muzzle looks out of the planks; shot: ticks since its bang.
static func out_by(open: float, shot: float) -> float:
	var there := lerpf(IN, REST, smoothstep(0.35, 0.8, open)) if shot < -90.0 else lerpf(REST, OUT, smoothstep(-Gunnery.FIRST * 0.7, -0.6, shot)) if shot < 0.0 else OUT
	if shot >= 0.0:
		there -= JUMP * (1.0 - exp(-shot * 2.6)) * (1.0 - smoothstep(5.0, 13.0, shot))
		there = lerpf(there, REST, smoothstep(14.0, 24.0, shot))
	return there


## A port in the ship's space, +z out of the hull. s: 1 or -1, its side.
static func place(port: Vector3, s: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(port.x * s, port.y, port.z))


## The lid hangs from the upper edge: 0 = shut, 1 = up.
static func lid(open: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -smoothstep(0.0, 0.7, open) * 1.95), Vector3(0, SIZE, 0.07))


## The muzzle of a gun, +z out of it, in the ship's space.
func muzzle(gun: int, s: int) -> Transform3D:
	return place(_ports[gun], s) * Transform3D(Basis.IDENTITY, Vector3(0, 0, OUT + 0.05))


static func mesh(what: StringName) -> ArrayMesh:
	if _made.has(what):
		return _made[what]
	var m := MeshBuilder.new()
	var r := SIZE
	match what:
		&"frame":
			# the hole reaches a little into the hull, where that gets narrower
			m.box(Vector3(-r, -r, -0.3), Vector3(r, r, 0.02), Color("#1b1512", 0.0), true)
			for s: int in [-1, 1]:
				m.box(Vector3(s * (r + 0.04) - 0.05, -r - 0.09, -0.3), Vector3(s * (r + 0.04) + 0.05, r + 0.09, 0.07), GOLD, true)
				m.box(Vector3(-r, s * (r + 0.04) - 0.05, -0.3), Vector3(r, s * (r + 0.04) + 0.05, 0.07), GOLD, true)
		&"lid":
			m.box(Vector3(-r, -r * 2.0, -0.02), Vector3(r, 0, 0.045), GOLD, true)
			m.box(Vector3(-r + 0.05, -r * 2.0 + 0.05, -0.04), Vector3(r - 0.05, -0.05, 0.065), NAVY, true)
			var c := Vector3(0, -r, 0.0)
			m.box(c + Vector3(-0.09, -0.09, -0.05), c + Vector3(0.09, 0.09, 0.08), GOLD, true)
			for i: int in 4:
				var ray := MeshBuilder.new()
				ray.box(Vector3(-0.02, -0.17, 0.06), Vector3(0.02, 0.17, 0.075), GOLD, true)
				m.append(ray, Transform3D(Basis(Vector3.BACK, i * PI / 4.0), c))
			for s: int in [-1, 1]:  # hinges
				m.box(Vector3(s * 0.2 - 0.035, -0.2, 0.05), Vector3(s * 0.2 + 0.035, 0.04, 0.085), ShipMesh.IRON, true)
		&"barrel":
			BatteryModels.barrel(m)
		&"streamer":
			const N := 26
			for i: int in N:
				var z0 := STREAMER.x * i / N
				var z1 := STREAMER.x * (i + 1) / N
				var half := func(z: float) -> float: return STREAMER.y * 0.5 * (1.0 - 0.55 * z / STREAMER.x)
				var a: float = half.call(z0)
				var b: float = half.call(z1)
				# split in two at its end
				var cut := maxf((z1 - STREAMER.x * 0.72) / (STREAMER.x * 0.28), 0.0) * 0.6
				for s: int in [-1, 1]:
					for band: Array in [[cut, 0.62, ShipMesh.FLAG_BLUE], [maxf(cut, 0.62), 1.0, ShipMesh.FLAG_GOLD]]:
						m.quad(Vector3(0, s * a * float(band[0]), z0), Vector3(0, s * b * float(band[0]), z1), Vector3(0, s * b * float(band[1]), z1), Vector3(0, s * a * float(band[1]), z0), Vector3.RIGHT, band[2])
	_made[what] = m.build()
	return _made[what]


## The hull in the colours of a warship: the belt of the ports is of dark planks, the planks under the rail are blue.
static func painted(hull: ArrayMesh, belt: Color, from: float) -> ArrayMesh:
	const DARK: Array[Color] = [Color("#4b3121", 0.0), Color("#44301f", 0.0)]
	var arrays := hull.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i: int in colors.size():
		var c := colors[i]
		if points[i].y < 1.75 and absf(c.r - belt.r) + absf(c.g - belt.g) + absf(c.b - belt.b) < 0.09:
			colors[i] = DARK[0]
	if from > 0.0:
		# whole quads (two triangles each), so that no colour runs into another
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
		for t: int in range(0, index.size() - 5, 6):
			var a := index[t]
			var low := INF
			var high := -INF
			for k: int in 6:
				low = minf(low, points[index[t + k]].y)
				high = maxf(high, points[index[t + k]].y)
			if low < from - 0.05 or absf(normals[a].y) > 0.5 or absf(points[a].x) < 1.0:
				continue
			if ShipMesh.HULL.any(func(h: Color) -> bool: return absf(colors[a].r - h.r) + absf(colors[a].g - h.g) + absf(colors[a].b - h.b) < 0.02):
				for k: int in 6:
					colors[index[t + k]] = NAVY if fposmod((low + high) * 0.5, 0.4) < 0.2 else NAVY_LIGHT
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
