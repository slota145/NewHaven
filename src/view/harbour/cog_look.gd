class_name CogLook
extends HullLook
## The merchant cog (assets/concepts/ships/cog_sheet_v01.jpg): 12 × 4.2 m, short and chubby, green stripes, a stern castle
## with battlements, one mast with a barrel for a lookout and one big striped sail.

const DECK := 1.2
const CASTLE := 2.4
const CASTLE_FROM := -2.7
const MAST_Z := 1.35
const MAST_TOP := 11.0
const NEST := 9.6
const YARD_Y := 8.5
const GREEN: Array[Color] = [Color("#66804f", 0.0), Color("#5e7748", 0.0), Color("#6e8856", 0.0)]
const TRIM := Color("#c99c4a", 0.0)
const HOLD_FLOOR := 0.35

## Half of its greatest width.
var beam := 2.1


func _init() -> void:
	mast_breaks = Vector3(8.0, MAST_Z - 1.0, MAST_Z + 1.0)
	figure = Vector3(0, 1.4, 6.6)
	figure_box = AABB(Vector3(-0.2, 1.4, 5.9), Vector3(0.4, 0.9, 1.0))
	figure_size = 0.8
	lamps = [Vector3(1.1, DECK + 2.0, 3.2)]
	lamp_size = 0.95
	lamp_boxes = [AABB(Vector3(0.95, DECK + 2.01, 3.05), Vector3(0.3, 0.4, 0.3))]
	board = Vector3(2.15, -6.05, 1.9)
	foot = -1.4
	highest = 3.0
	hatch = Rect2(-0.9, -1.5, 1.8, 2.1)
	helm = Vector3(0.45, CASTLE, -4.2)
	bow_hand = Vector3(-0.8, DECK, 2.7)
	lantern = Vector3(1.05, 2.9, 3.2)
	rail = 1.85
	wake = 0.5
	tall = 1.0
	sun = Vector3(0, 2.0, 6.95)
	sun_size = 0.75


func bow_at(y: float) -> float:
	return lerpf(4.0, bow_end, pow(clampf((y - keel) / 3.4, 0.0, 1.0), 0.55))


func stern_at(y: float) -> float:
	return lerpf(-4.95, stern_end, clampf((y - keel) / 3.6, 0.0, 1.0))


func side(y: float, z: float) -> float:
	var bow := bow_at(y)
	var stern := stern_at(y)
	if z > bow or z < stern:
		return 0.0
	var w := beam
	if z > 0.0:
		w *= pow(1.0 - pow(z / bow, 2.7), 0.6)
	else:
		var t := z / stern
		w *= 1.0 - pow(t, 2.4) * lerpf(0.85, 0.24, smoothstep(-0.9, 0.9, y))
	if y < 0.0:
		w *= sqrt(maxf(1.0 - pow(-y / 1.27, 2.6), 0.0))
	return maxf(w, 0.0)


func deck(z: float) -> float:
	return CASTLE if z < CASTLE_FROM else DECK


func top(z: float) -> float:
	if z < CASTLE_FROM:
		return CASTLE + 0.3
	# the rail swings up to the castle and to the bow
	var up := 0.75 * pow(clampf((z - 1.6) / 4.2, 0.0, 1.0), 1.5) + 0.6 * smoothstep(-1.5, CASTLE_FROM, z)
	return DECK + 0.6 + ceilf(up / V - 0.3) * V


func paint(y: float, z: float, row: int) -> Color:
	if z < CASTLE_FROM + 0.9 and y > 1.6:
		return TRIM if absf(y - 2.1) < 0.08 else GREEN[row % 3]
	# overlapping planks: every second row darker; the green belt with its golden edges
	if absf(y - 0.75) < 0.08 or absf(y - 1.35) < 0.08:
		return TRIM
	if y > 0.8 and y < 1.3:
		return GREEN[row % 3]
	return HULL[1] if row % 2 else HULL[2]


func fittings(m: MeshBuilder, k: float) -> void:
	_hatch(m, DECK, HOLD_FLOOR)
	if k < 0.7:
		return
	_front(m)
	_castle(m)
	_rudder(m)
	m.beam(Vector3(0, 2.0, -6.05), Vector3(0, 3.15, -5.75), 0.14, RAIL)
	m.beam(Vector3(0, 3.15, -5.9), Vector3(0.05, 3.2, -4.3), 0.12, RAIL)
	if k < 0.85:
		return
	_gear(m)
	_anchors(m)


## The rudder with its irons.
func _rudder(m: MeshBuilder) -> void:
	m.box(Vector3(-0.09, foot + 0.1, -6.35), Vector3(0.09, 2.1, -5.75), HULL[1], true)
	for y: float in [-0.7, 0.4, 1.5]:
		m.box(Vector3(-0.11, y, -6.2), Vector3(0.11, y + 0.1, -5.5), IRON, true)


func _gear(m: MeshBuilder) -> void:
	# the little crane for the cargo, with the lantern on it
	m.box(Vector3(1.0, DECK, 3.1), Vector3(1.2, DECK + 2.0, 3.3), FRAME_DARK)
	m.beam(Vector3(1.1, DECK + 1.95, 3.3), Vector3(1.0, DECK + 2.25, 1.75), 0.15, FRAME_DARK)
	m.beam(Vector3(1.1, DECK + 1.1, 3.2), Vector3(1.05, DECK + 2.05, 2.5), 0.1, FRAME)
	m.beam(Vector3(1.0, DECK + 2.2, 1.85), Vector3(1.0, DECK + 1.35, 1.85), 0.045, ROPE)
	m.box(Vector3(0.95, DECK + 1.2, 1.8), Vector3(1.05, DECK + 1.35, 1.9), IRON, true)
	_lamp(m, Vector3(1.1, DECK + 2.0, 3.2))
	# the anchor winch, a water barrel, a coil of rope
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.6 - 0.08, DECK, 4.0), Vector3(s * 0.6 + 0.08, DECK + 0.6, 4.3), FRAME_DARK)
	m.box(Vector3(-0.55, DECK + 0.25, 4.0), Vector3(0.55, DECK + 0.55, 4.3), ROPE, true)
	_barrel(m, Vector3(-1.45, DECK, 0.2))
	_barrel(m, Vector3(-1.45, DECK, -0.4), 0.22, 0.52)
	m.box(Vector3(-1.2, DECK, 3.2), Vector3(-0.75, DECK + 0.14, 3.65), ROPE)
	m.box(Vector3(-1.08, DECK + 0.14, 3.32), Vector3(-0.87, DECK + 0.15, 3.53), DARK)
	# a golden scroll under the bowsprit
	for i: int in 5:
		var y := 0.75 + i * 0.24
		var z := bow_at(y) + 0.12 + 0.05 * i
		m.box(Vector3(-0.1, y, z - 0.12), Vector3(0.1, y + 0.26, z + 0.12), TRIM, true)
	m.box(Vector3(-0.12, 1.85, 6.15), Vector3(0.12, 2.15, 6.6), TRIM, true)


## Anchors at the bow, and round holes along the side.
func _anchors(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		var x := s * (side(1.2, 4.7) + 0.1)
		m.box(Vector3(x - 0.05, 0.55, 4.65), Vector3(x + 0.05, 1.7, 4.75), IRON, true)
		m.box(Vector3(x - 0.05, 0.5, 4.35), Vector3(x + 0.05, 0.64, 5.05), IRON, true)
		for z: float in [4.3, 4.98]:
			m.box(Vector3(x - 0.05, 0.6, z), Vector3(x + 0.05, 0.85, z + 0.12), IRON, true)
		m.box(Vector3(x - 0.06, 1.45, 4.42), Vector3(x + 0.06, 1.55, 4.98), RAIL, true)
		for z: float in [-1.6, -0.4, 0.8, 2.0]:
			var w := half_width(0.95, z)
			m.box(Vector3(s * w - 0.05, 0.93, z - 0.16), Vector3(s * w + 0.05, 1.21, z + 0.16), TRIM, true)
			m.box(Vector3(s * w - 0.07, 0.98, z - 0.1), Vector3(s * w + 0.07, 1.16, z + 0.1), DARK, true)


## The front of the castle with a door, and steps up to it.
func _front(m: MeshBuilder) -> void:
	var w := half_width(DECK + 0.6, CASTLE_FROM) - V
	m.box(Vector3(-w, DECK, CASTLE_FROM - 0.1), Vector3(w, CASTLE, CASTLE_FROM + 0.05), HULL[1])
	m.box(Vector3(-0.36, DECK, CASTLE_FROM + 0.05), Vector3(0.36, DECK + 1.0, CASTLE_FROM + 0.1), RAIL.darkened(0.25))
	m.box(Vector3(0.2, DECK + 0.45, CASTLE_FROM + 0.1), Vector3(0.28, DECK + 0.55, CASTLE_FROM + 0.14), GOLD)
	var edge := minf(1.85, half_width(DECK + 0.05, CASTLE_FROM) - V - 0.02)
	for i: int in 5:
		var y := DECK + 0.24 * (i + 1)
		m.box(Vector3(edge - 0.75, DECK, CASTLE_FROM + 0.05), Vector3(edge, y, CASTLE_FROM + 1.25 - i * 0.24), ShipMesh.DECK_COLORS[i % 3])


func _castle(m: MeshBuilder) -> void:
	# battlements: a low rail with teeth
	var from := CASTLE + 0.3
	var z := CASTLE_FROM - 0.25
	while z > stern_end + 0.1:
		for s: int in [-1, 1]:
			var x := s * (half_width(CASTLE + 0.2, z) - 0.075)
			m.box(Vector3(x - 0.1, from, z - 0.16), Vector3(x + 0.1, from + 0.42, z + 0.16), RAIL if absf(z) > 9.0 else HULL[2])
		z -= 0.6
	for i: int in 5:
		var x := (i - 2) * 0.62
		m.box(Vector3(x - 0.16, from, stern_end), Vector3(x + 0.16, from + 0.42, stern_end + 0.2), HULL[2])
	for x: float in [-1.35, 1.1]:
		m.box(Vector3(x, from, CASTLE_FROM - 0.25), Vector3(x + 0.12, from + 0.42, CASTLE_FROM - 0.1), HULL[2])
	m.box(Vector3(-1.35, from + 0.3, CASTLE_FROM - 0.23), Vector3(1.1, from + 0.42, CASTLE_FROM - 0.12), HULL[0], true)
	# four little windows at the back
	var back := floorf(stern_at(1.8) / V) * V
	for i: int in 4:
		var x := (i - 1.5) * 0.62
		m.box(Vector3(x - 0.2, 1.62, back - 0.05), Vector3(x + 0.2, 2.05, back + 0.3), TRIM, true)
		m.box(Vector3(x - 0.13, 1.69, back - 0.07), Vector3(x + 0.13, 1.98, back), DARK, true)
		m.box(Vector3(x - 0.1, 1.72, back - 0.09), Vector3(x + 0.1, 1.95, back), LIGHT)


func rigging(k: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	var high := lerpf(3.0, MAST_TOP, clampf(k * 2.5, 0.0, 1.0))
	m.box(Vector3(-0.18, DECK, MAST_Z - 0.18), Vector3(0.18, minf(high, 7.4), MAST_Z + 0.18), MAST)
	if high > 7.4:
		m.box(Vector3(-0.12, 7.4, MAST_Z - 0.12), Vector3(0.12, high, MAST_Z + 0.12), MAST)
	m.box(Vector3(-0.32, DECK, MAST_Z - 0.32), Vector3(0.32, DECK + 0.15, MAST_Z + 0.32), FRAME_DARK)
	for y: float in [2.2, 5.0, 7.3]:
		if y < high:
			m.box(Vector3(-0.22, y, MAST_Z - 0.22), Vector3(0.22, y + 0.12, MAST_Z + 0.22), ROPE, true)
	if k >= 0.4:
		m.beam(Vector3(0, 1.9, 4.6), Vector3(0, 3.0, 7.6), 0.22, MAST)
	if k >= 0.5:
		# the barrel for the lookout: eight staves, open at the top
		for i: int in 8:
			var a := i * TAU / 8.0
			var d := Vector3(cos(a), 0, sin(a))
			var c := Vector3(0, NEST, MAST_Z)
			m.beam(c + d * 0.4, c + d * 0.52 + Vector3(0, 0.75, 0), 0.3, HULL[i % 3])
		m.box(Vector3(-0.42, NEST - 0.06, MAST_Z - 0.42), Vector3(0.42, NEST + 0.05, MAST_Z + 0.42), RAIL, true)
	if k >= 0.65:
		for s: int in [-1, 1]:
			var feet: Array[Vector3] = []
			for i: int in 4:
				var z := MAST_Z - 1.5 + i * 0.45
				var at := Vector3(s * (side(1.6, z) + 0.05), 1.75, z)
				feet.append(at)
				m.beam(at, Vector3(s * 0.2, NEST - 0.1, MAST_Z - 0.08), 0.05, ROPE)
				m.box(at - Vector3(0.05, 0.3, 0.07), at + Vector3(0.05, 0.12, 0.07), FRAME_DARK, true)
			for r: int in 9:
				var t := 0.08 + r * 0.095
				var to := Vector3(s * 0.2, NEST - 0.1, MAST_Z - 0.08)
				m.beam(feet[0].lerp(to, t), feet[3].lerp(to, t), 0.035, ROPE)
	if k >= 0.8:
		m.beam(Vector3(0, 2.9, 7.4), Vector3(0, NEST - 0.2, MAST_Z + 0.1), 0.05, ROPE)
		for s: int in [-1, 1]:
			m.beam(Vector3(s * 1.4, CASTLE + 0.5, stern_end + 0.3), Vector3(s * 0.1, NEST - 0.2, MAST_Z - 0.1), 0.05, ROPE)
	return m.build()


func rig() -> ShipRig:
	return CogRig.new()


func name_board(s: int) -> Transform3D:
	return _board_at(s, 1.5, 2.5, 4.2)


## The beam the sail hangs from, its middle at the origin.
static func yard() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.box(Vector3(-3.4, -0.09, -0.09), Vector3(3.4, 0.09, 0.09), ShipMesh.YARD, true)
	m.box(Vector3(-1.6, -0.13, -0.13), Vector3(1.6, 0.13, 0.13), ShipMesh.YARD, true)
	for x: float in [-3.2, 3.2]:
		m.box(Vector3(x - 0.05, -0.12, -0.12), Vector3(x + 0.05, 0.12, 0.12), ROPE, true)
	return m.build()


## The striped sail, hanging from y = 0 and full of wind from behind.
static func sail() -> ArrayMesh:
	var m := MeshBuilder.new()
	const COLUMNS := 10
	const ROWS := 10
	const TALL := 5.1
	var at := func(c: int, r: int) -> Vector3:
		var u := c / float(COLUMNS) * 2.0 - 1.0
		var v := r / float(ROWS)
		return Vector3(u * lerpf(3.1, 3.2, v), -v * TALL + 0.4 * (1.0 - u * u) * v, sin(PI * minf(v * 0.8 + 0.08, 1.0)) * (1.0 - 0.55 * u * u))
	for r: int in ROWS:
		for c: int in COLUMNS:
			var a: Vector3 = at.call(c, r)
			var b: Vector3 = at.call(c + 1, r)
			var d: Vector3 = at.call(c + 1, r + 1)
			var e: Vector3 = at.call(c, r + 1)
			var normal := (b - a).cross(e - a).normalized()
			var green := r in [2, 3, 6, 7]
			var color := Color(GREEN[c % 2].lightened(0.12), 1.0) if green else ShipMesh.CLOTH[0 if c % 2 else 2]
			m.quad(a, b, d, e, normal if normal.z > 0.0 else -normal, color)
	return m.build()


## The sail taken in: a thick roll under the yard, tied with ropes.
static func rolled() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in 12:
		var x := -3.0 + i * 0.5
		var r := lerpf(0.2, 0.13, absf(x + 0.25) / 3.0) + 0.015 * (i % 2)
		m.box(Vector3(x, -0.12 - r * 2.0, -r), Vector3(x + 0.5, -0.06, r), Color((GREEN[0].lightened(0.12) if i % 4 == 1 else ShipMesh.CLOTH[i % 3]), 0.0), true)
		m.box(Vector3(x - 0.03, -0.15 - r * 2.0, -r - 0.03), Vector3(x + 0.03, 0.1, r + 0.03), ShipMesh.ROPE, true)
	return m.build()


## A blue pennant with a golden sun, flying along -z.
static func pennant() -> ArrayMesh:
	var m := MeshBuilder.new()
	const PIXEL := 0.09
	for r: int in 9:
		for c: int in 17:
			# a swallow's tail at the end
			if c > 12 and absi(r - 4) < c - 12:
				continue
			var p := Vector2(c - 5, r - 4)
			var ray := p.length() < 3.6 and (p.x == 0.0 or p.y == 0.0 or absf(p.x) == absf(p.y))
			var gold := p.length() < 2.0 or ray and p.length() > 2.6
			var y := 0.4 - r * PIXEL
			var z := -c * PIXEL
			m.quad(Vector3(0, y, z), Vector3(0, y, z - PIXEL), Vector3(0, y - PIXEL, z - PIXEL), Vector3(0, y - PIXEL, z), Vector3.RIGHT, ShipMesh.FLAG_GOLD if gold else CutterMesh.PENNANT)
	return m.build()


## What lies in the hold, piece by piece: exactly what is on board. pieces: goods, a load of a porter each.
static func stowed(pieces: Array[StringName]) -> ArrayMesh:
	var st := SurfaceTool.new()
	const ROWS := 4
	if pieces.size() == 1 and pieces[0] == Letters.GOLD:
		# the chest stands on deck, where everybody can see it
		st.append_from(CitizenMeshes.load_of(Letters.GOLD), 0, Transform3D(Basis.from_scale(Vector3.ONE * 1.5), Vector3(0, DECK + 0.27, -2.05)))
		return st.commit()
	var high: Array[float] = [HOLD_FLOOR, HOLD_FLOOR, HOLD_FLOOR, HOLD_FLOOR]
	for i: int in pieces.size():
		var mesh := CitizenMeshes.piece_of(pieces[i])
		var box := mesh.get_aabb()
		var row := 0
		for r: int in ROWS:
			if high[r] < high[row] - 0.01:
				row = r
		var small := box.size.x < 0.85
		# two small things side by side
		for x: float in [-0.43, 0.43] if small else [0.0]:
			var fit := minf(1.0, minf((0.82 if small else 1.7) / box.size.x, 0.52 / box.size.z))
			st.append_from(mesh, 0, Transform3D(Basis.from_scale(Vector3(fit, 1.0, fit)), Vector3(x, high[row] - box.position.y, -1.5 + 0.27 + row * 0.52)))
		high[row] += box.size.y
	return st.commit()
