class_name AmberView
extends Node3D
## The beach after a storm (Amber): lumps half in the sand with a sparkle now and then, and seaweed and sticks around them.

const LIGHT := Color("#ffc24a", 0.0)
const HONEY := Color("#ee9420", 0.0)
const DARK := Color("#b8590f", 0.0)
const STONE := Color("#a9b0b4", 0.0)
const WEED := Color("#4c5a2a", 0.0)
const STICK := Color("#8d7a62", 0.0)
## Seconds between two sparkles of a lump, and how long one lasts.
const EVERY := 3.4
const FLASH := 0.7
## From this part of the digging on they hold the lump in their hands.
const HELD := 0.62

var _sim: Simulation
var _clock: SimClock
var _lumps := MeshInstance3D.new()
var _sparks := MultiMesh.new()
var _at: Array[Vector3] = []
var _shown := -1
## Lumps somebody holds up against the light just now: not on the ground any more.
var _held: Array[int] = []


func setup(sim: Simulation, clock: SimClock, ground: Material) -> void:
	_sim = sim
	_clock = clock
	_lumps.material_override = ground
	add_child(_lumps)
	var star := MeshBuilder.new()
	for r: Array in [[0.2, 0.025], [0.025, 0.2]]:
		star.box(Vector3(-r[0], -r[1], -0.012), Vector3(r[0], r[1], 0.012), Color.WHITE)
	star.box(Vector3(-0.06, -0.06, -0.014), Vector3(0.06, 0.06, 0.014), Color.WHITE)
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.albedo_color = Color("#fff1c0")
	_sparks.transform_format = MultiMesh.TRANSFORM_3D
	_sparks.mesh = star.build()
	var node := MultiMeshInstance3D.new()
	node.multimesh = _sparks
	node.material_override = shine
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(sim.region.size + 10, 80, sim.region.size + 10))
	add_child(node)


func _process(_delta: float) -> void:
	if _sim == null:
		return
	var held: Array[int] = []
	for id: int in _sim.amber.seekers:
		var c: Citizen = _sim.population.citizens.get(id)
		if c and c.walk == null and _sim.amber.part(c, _sim.tick + (_clock.alpha() if _clock else 0.0)) > HELD:
			held.append(c.cell)
	if _shown != _sim.amber.version or held != _held:
		_held = held
		_shown = _sim.amber.version
		_draw()
	if _at.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	for i: int in _at.size():
		var t := fposmod(now + i * 1.37, EVERY) / FLASH
		var size := sin(PI * t) * clampf(camera.global_position.distance_to(_at[i]) / 22.0, 0.8, 2.4) if t < 1.0 else 0.0
		_sparks.set_instance_transform(i, Transform3D((camera.global_basis * Basis(Vector3.BACK, t * 0.8)).scaled(Vector3.ONE * maxf(size, 0.001)), _at[i]))


func _draw() -> void:
	var m := MeshBuilder.new()
	var map := _sim.region
	_at.clear()
	for cell: int in _sim.amber.lumps:
		if cell in _held:
			continue
		@warning_ignore("integer_division")
		var p := Vector2i(cell % map.size, cell / map.size)
		var at := Vector3(p.x + 0.5, map.height_m(p.x, p.y), p.y + 0.5)
		var turn := RegionGenerator.hash01(5, cell, 1) * TAU
		var one := MeshBuilder.new()
		lump(one, Vector3(0, 0.05, 0), 0.15 if Amber.worth(cell) < 2 else 0.21, cell)
		m.append(one, Transform3D(Basis(Vector3.UP, turn), at))
		_at.append(at + Vector3(0, 0.24, 0))
		for i: int in 7:
			# seaweed and sticks the sea has left with it, on level ground only
			var d := Vector2.from_angle(RegionGenerator.hash01(9 + i, cell, 2) * TAU) * (0.5 + 1.3 * RegionGenerator.hash01(9 + i, cell, 3))
			var x := floori(at.x + d.x)
			var z := floori(at.z + d.y)
			if not map.in_bounds(x, z) or map.is_water(x, z) or map.height(x, z) != map.height(p.x, p.y):
				continue
			var bit := MeshBuilder.new()
			if i % 3 == 0:
				bit.box(Vector3(-0.32, 0.0, -0.03), Vector3(0.32, 0.06, 0.03), STICK)
				bit.box(Vector3(0.08, 0.0, 0.0), Vector3(0.13, 0.05, 0.16), STICK.darkened(0.1))
			else:
				for k: int in 5:
					var s := 0.06 * sin(k * 1.9 + i)
					bit.box(Vector3(-0.3 + k * 0.12, 0.0, s - 0.05), Vector3(-0.17 + k * 0.12, 0.035, s + 0.05), WEED.lightened(0.05 * (k % 3)))
			m.append(bit, Transform3D(Basis(Vector3.UP, RegionGenerator.hash01(9 + i, cell, 4) * TAU), at + Vector3(d.x, 0, d.y)))
	_lumps.mesh = m.build() if not _at.is_empty() else null
	_sparks.instance_count = _at.size()


## A rounded lump about r in every direction from its middle; pebbles are grey (cell: which one, -1 = amber for certain).
static func lump(m: MeshBuilder, at: Vector3, r: float, cell := -1) -> void:
	var stone := cell >= 0 and Amber.worth(cell) == 0
	var a := STONE if stone else HONEY
	m.box(at + Vector3(-0.8, -0.6, -0.65) * r, at + Vector3(0.8, 0.6, 0.65) * r, a, true)
	m.box(at + Vector3(-1.0, -0.4, -0.4) * r, at + Vector3(1.0, 0.35, 0.45) * r, a.darkened(0.08) if stone else DARK.lerp(HONEY, 0.5), true)
	m.box(at + Vector3(-0.5, -0.4, -0.9) * r, at + Vector3(0.45, 0.4, 0.9) * r, a.lightened(0.06) if stone else HONEY.lerp(LIGHT, 0.35), true)
	m.box(at + Vector3(-0.45, 0.55, -0.4) * r, at + Vector3(0.5, 0.82, 0.35) * r, a.lightened(0.15) if stone else LIGHT, true)
	if not stone:
		m.box(at + Vector3(0.1, 0.8, -0.1) * r, at + Vector3(0.35, 0.86, 0.12) * r, Color("#fff0b8", 0.0), true)


static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"amber_lump":
			lump(m, Vector3.ZERO, 0.12)
		&"pebble":
			m.box(Vector3(-0.1, -0.06, -0.08), Vector3(0.1, 0.06, 0.08), STONE, true)
			m.box(Vector3(-0.07, 0.04, -0.05), Vector3(0.06, 0.09, 0.05), STONE.lightened(0.15), true)
		&"heap_amber":
			for i: int in 3:
				lump(m, [Vector3(-0.1, 0.02, 0.0), Vector3(0.11, 0.0, 0.03), Vector3(0.0, 0.1, -0.02)][i] as Vector3, 0.11)
		&"amber":
			for i: int in 6:
				@warning_ignore("integer_division")
				lump(m, Vector3(-0.15 + (i % 3) * 0.15, 0.06 + 0.02 * (i % 2), -0.07 + (i / 3) * 0.14), 0.09)
		&"amber_big":
			for i: int in 3:
				var one := MeshBuilder.new()
				lump(one, Vector3.ZERO, [0.48, 0.32, 0.3][i])
				m.append(one, Transform3D(Basis(Vector3.UP, [0.4, -0.5, 0.8][i]), [Vector3(-0.15, 0.34, -0.15), Vector3(0.48, 0.22, 0.2), Vector3(-0.35, 0.2, 0.5)][i] as Vector3))
		&"amber_sun":
			# the sun on the bow of a ship, looking along +z: a round amber heart in a golden ring, with golden rays; it shines at night
			var glow := func(c: Color) -> Color: return Color(c, 0.65)
			for b: Array in [[0.42, 0.26, 0.3], [0.26, 0.42, 0.3], [0.34, 0.34, 0.36], [0.2, 0.2, 0.44]]:
				m.box(Vector3(-b[0], -b[1], -b[2]), Vector3(b[0], b[1], b[2]), glow.call(HONEY.lerp(DARK, 0.45) if b[0] != b[1] else HONEY.lerp(LIGHT, 0.55) if b[0] < 0.3 else HONEY), true)
			for i: int in 12:
				var d := Vector3(cos(i * TAU / 12.0), sin(i * TAU / 12.0), 0.0)
				m.beam(d * 0.4, d * (0.82 if i % 2 == 0 else 0.62), 0.13, ShipMesh.GOLD if i % 2 == 0 else ShipMesh.GOLD_LIGHT)
				m.box(d * 0.47 - Vector3(0.1, 0.1, 0.13), d * 0.47 + Vector3(0.1, 0.1, 0.13), ShipMesh.GOLD, true)
