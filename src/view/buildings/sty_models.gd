class_name StyModels
extends RefCounted
## The sty of a pig pen after assets/concepts/buildings/livestock_buildings_v01.jpg: rough stone walls on an L, a mossy
## shingle roof over the long side, a lower one over half of the short side, and the rest of that a small walled yard.
## As large as the shed of a pasture (PastureModels): 5 × 5 m around its middle, the nook towards +x and +z.
## Also the trough, and what the keeper carries (CitizenMeshes.load_of).

const PEN := &"pig_pen"
const STONES: Array[Color] = [Color("#a09784", 0.0), Color("#aea48f", 0.0), Color("#8f8675", 0.0), Color("#b8ae98", 0.0), Color("#979480", 0.0)]
const MOSS: Array[Color] = [Color("#66703f", 0.0), Color("#737c49", 0.0), Color("#5a6539", 0.0), Color("#7d7a4e", 0.0), Color("#6d6a46", 0.0)]
const EARTH := Color("#6f5337", 0.0)
const POST := PastureModels.POST
const RAIL := PastureModels.RAIL
const THICK := 0.32
## The long roof: height at the front and at the back; the low one: at the nook and outside.
const FRONT := 2.1
const BACK := 1.4
const LOW_IN := 1.62
const LOW_OUT := 1.15
const LOW_END := 1.0
const YARD := 0.8
## Where the walls and the boards stand (x, z), for whoever walks around them.
const SOLID: Array[Rect2] = [Rect2(-2.5, -2.5, 5.0, THICK), Rect2(-2.5, -2.5, THICK, 5.0), Rect2(2.5 - THICK, -2.5, THICK, 2.0),
	Rect2(-2.5, 2.5 - THICK, 2.0, THICK), Rect2(1.4, -0.64, 1.0, 0.07)]


## Metres to the nearest wall from a place in the space of the sty.
static func to_wall(p: Vector2) -> float:
	var near := INF
	for r: Rect2 in SOLID:
		near = minf(near, p.distance_to(p.clamp(r.position, r.end)))
	return near


## progress: 0..1 walls, posts and beams, roof. low: how far the walls go down (m).
static func sty(m: MeshBuilder, low: float, progress: float) -> void:
	var up := clampf(progress / 0.5, 0.15, 1.0)
	m.box(Vector3(-2.4, 0.0, -2.4), Vector3(2.4, 0.04, -0.5), EARTH)
	m.box(Vector3(-2.4, 0.0, -0.5), Vector3(-0.5, 0.04, 2.4), EARTH)
	var rng := HouseModels._dice(4, 23)
	for i: int in 34:
		var a := Vector2(rng.randf_range(-2.1, 1.8), rng.randf_range(-2.1, -0.9))
		if i > 22:
			a = Vector2(rng.randf_range(-2.1, -0.9), rng.randf_range(-0.6, 1.0))
		m.box(Vector3(a.x, 0.03, a.y), Vector3(a.x + rng.randf_range(0.15, 0.4), 0.06 + 0.03 * rng.randf(), a.y + rng.randf_range(0.08, 0.2)), PastureModels.STRAW[i % 4])
	var inner := m.colors.size()
	# the long side: back, both ends rising with the roof
	_wall(m, Vector3(-2.5, 0, -2.5), Vector3.RIGHT, 5.0, low, func(_t: float) -> float: return BACK * up, rng)
	for x: float in [-2.5, 2.5 - THICK]:
		_wall(m, Vector3(x, 0, -2.5), Vector3.BACK, 2.0, low, func(t: float) -> float: return lerpf(BACK, FRONT, t) * up, rng)
	# the short side, and the wall of the yard
	_wall(m, Vector3(-2.5, 0, -0.5), Vector3.BACK, LOW_END + 0.5, low, func(_t: float) -> float: return LOW_OUT * up, rng)
	_wall(m, Vector3(-2.5, 0, LOW_END), Vector3.BACK, 2.5 - LOW_END, low, func(_t: float) -> float: return YARD * up, rng)
	_wall(m, Vector3(-2.5, 0, 2.5 - THICK), Vector3.RIGHT, 2.0, low, func(_t: float) -> float: return YARD * up, rng)
	if progress >= 0.55:
		for x: float in [-0.6, 0.85]:
			m.box(Vector3(x - 0.09, -low, -0.69), Vector3(x + 0.09, FRONT - 0.08, -0.51), POST)
		m.box(Vector3(-2.4, FRONT - 0.2, -0.7), Vector3(2.4, FRONT - 0.04, -0.52), RAIL, true)
		m.box(Vector3(-0.69, -low, LOW_END - 0.2), Vector3(-0.51, LOW_IN - 0.08, LOW_END - 0.02), POST)
		m.box(Vector3(-0.7, LOW_IN - 0.2, -0.6), Vector3(-0.52, LOW_IN - 0.04, LOW_END), RAIL, true)
		for s: float in [-1.0, 1.0]:
			m.beam(Vector3(0.85, FRONT - 0.65, -0.6), Vector3(0.85 + s * 0.45, FRONT - 0.15, -0.6), 0.08, RAIL)
		# boards keep the straw in at one end
		for y: float in [0.12, 0.38, 0.64]:
			m.box(Vector3(1.4, y, -0.64), Vector3(2.4, y + 0.17, -0.57), PastureModels.RAIL_LIGHT if y > 0.3 else RAIL, true)
	if progress >= 1.0:
		# no snow under the roof; whole faces, or the shader takes what is between for a window
		for i: int in range(0, m.colors.size(), 4):
			if i < inner or (m.vertices[i].z + m.vertices[i + 2].z) * 0.5 < LOW_END - 0.05:
				for k: int in 4:
					m.colors[i + k].a = BuildingModels.INSIDE
	if progress >= 0.7:
		var share := clampf((progress - 0.6) / 0.4, 0.0, 1.0)
		_roof(m, share, false)
		_roof(m, share, true)


## Rows of blocks, no two alike. top: height at 0..1 along the wall.
static func _wall(m: MeshBuilder, from: Vector3, along: Vector3, long: float, low: float, top: Callable, rng: RandomNumberGenerator) -> void:
	const COURSE := 0.23
	var out := Vector3(absf(along.z), 0, absf(along.x)) * THICK
	var y := -low
	var row := 0
	while y < maxf(top.call(0.0), top.call(1.0)) - 0.05:
		var at := 0.0
		while at < long - 0.01:
			var w := minf(rng.randf_range(0.26, 0.55), long - at)
			if long - at - w < 0.18:
				w = long - at
			var high := minf(COURSE, float(top.call((at + w * 0.5) / long)) - y)
			if high > 0.05:
				var push := 0.02 * rng.randf()
				var c := STONES[rng.randi() % STONES.size()]
				if y > 0.7 and rng.randf() < 0.12:
					c = MOSS[1]
				var a := from + along * at - out.normalized() * push
				var b := from + along * (at + w - 0.012) + out + out.normalized() * push
				m.box(Vector3(minf(a.x, b.x), y, minf(a.z, b.z)), Vector3(maxf(a.x, b.x), y + high - 0.012, maxf(a.z, b.z)), c, true)
			at += w
		y += COURSE
		row += 1


## Overlapping shingles on a slope. small: the one over the short side.
static func _roof(m: MeshBuilder, share: float, small: bool) -> void:
	const ROWS := 9
	var rng := HouseModels._dice(8 if small else 6, 37)
	var span := 2.55
	var a := -0.55 if small else -2.75
	var end := LOW_END + 0.2 if small else 2.75
	for i: int in ROWS:
		if (i + 1.0) / ROWS > share:
			break
		# from the low edge up
		var d := -2.78 + span * i / ROWS
		var y := lerpf(LOW_OUT if small else BACK, LOW_IN if small else FRONT, (d + 2.5) / 2.0)
		var at := a
		while at < end - 0.01:
			var w := minf(rng.randf_range(0.2, 0.34), end - at)
			if end - at - w < 0.12:
				w = end - at
			var lift := 0.02 * rng.randf()
			var c := MOSS[rng.randi() % MOSS.size()]
			var lo := Vector3(at, y - 0.02, d)
			var hi := Vector3(at + w - 0.01, y + 0.09 + lift, d + span / ROWS + 0.06)
			if small:
				lo = Vector3(lo.z, lo.y, lo.x)
				hi = Vector3(hi.z, hi.y, hi.x)
			m.box(lo, hi, c, true, 0.92)
			at += w
	if share < 1.0:
		return
	var rim := RAIL
	if small:
		m.beam(Vector3(-2.78, LOW_OUT - 0.08, LOW_END + 0.2), Vector3(-0.28, LOW_IN + 0.04, LOW_END + 0.2), 0.1, rim)
	else:
		for x: float in [-2.75, 2.75]:
			m.beam(Vector3(x, BACK - 0.08, -2.78), Vector3(x, FRONT + 0.04, -0.28), 0.1, rim)


# --- things -------------------------------------------------------------------------------------------------

## A long trough hewn from a log, along x; what is in it is a thing of its own (&"swill", &"peelings").
static func trough(m: MeshBuilder, at: Transform3D) -> void:
	var one := MeshBuilder.new()
	for x: float in [-0.62, 0.5]:
		one.box(Vector3(x, 0, -0.3), Vector3(x + 0.12, 0.12, 0.3), POST)
	one.box(Vector3(-0.86, 0.08, -0.26), Vector3(0.86, 0.15, 0.26), RAIL, true)
	for z: float in [-0.31, 0.23]:
		one.box(Vector3(-0.86, 0.1, z), Vector3(0.86, 0.36, z + 0.08), PastureModels.RAIL_LIGHT, true)
	for x: float in [-0.92, 0.82]:
		one.box(Vector3(x, 0.08, -0.33), Vector3(x + 0.1, 0.42, 0.33), RAIL, true)
	m.append(one, at)


static func thing(b: MeshBuilder, what: StringName) -> void:
	match what:
		&"swill", &"peelings":
			b.box(Vector3(-0.82, 0.14, -0.23), Vector3(0.82, 0.25, 0.23), Color("#a98a54", 0.0) if what == &"peelings" else Color("#b59a5a", 0.0), true)
			var rng := HouseModels._dice(3, 12)
			for i: int in 26:
				var p := Vector3(rng.randf_range(-0.78, 0.7), 0.24, rng.randf_range(-0.2, 0.14))
				b.box(p, p + Vector3(rng.randf_range(0.05, 0.13), 0.03 + 0.05 * rng.randf(), 0.06), _scrap(i, what == &"swill"), true)
		&"scrap_0", &"scrap_1", &"scrap_2":
			b.box(Vector3(-0.035, -0.03, -0.05), Vector3(0.035, 0.03, 0.05), _scrap(String(what).right(1).to_int(), true), true)
		&"mud_drop":
			b.box(Vector3.ONE * -0.035, Vector3.ONE * 0.035, Color("#5d432d", 0.0), true)


static func _scrap(i: int, rich: bool) -> Color:
	if rich:
		return [Color("#e07a2c", 0.0), Color("#7fa63f", 0.0), Color("#d9cfae", 0.0), Color("#b3476b", 0.0), Color("#a8c25a", 0.0)][i % 5]
	return [Color("#b59b63", 0.0), Color("#8f8a4a", 0.0), Color("#c9b88a", 0.0), Color("#8a6238", 0.0), Color("#a98a54", 0.0)][i % 5]
