class_name CutterMesh
extends RefCounted
## The fishing cutter (assets/concepts/ships/cutter_sheet_v01.jpg and cutter_stages_v01.jpg), from 15 cm voxels: hull
## 11 × 3.6 m, deck 1 m above the water, mast 9 m. It looks towards +z; y = 0 is the waterline. Also what it is like
## while it is being built: keel, ribs, battens, planks row by row, deck and tar, and the mast.

const V := 0.15
const KEEL := -1.2
const DECK := 0.9
## Underside of the keel, on which it stands on the slipway.
const FOOT := -1.4
const MAST_Z := 1.2
const MAST_TOP := 9.7
const BOOM_Y := 2.65
## The big sail's upper edge, from its lower corner at the mast.
const THROAT := Vector3(0, 4.2, 0)
const PEAK := Vector3(0, 6.3, -3.4)
## [lower front corner, top, back corner] of the sails before the mast, from the first of these.
const STAYSAIL: Array[Vector3] = [Vector3(0, 1.75, 5.25), Vector3(0, 5.3, -3.85), Vector3(0, 0.15, -3.2)]
const JIB: Array[Vector3] = [Vector3(0, 2.45, 7.6), Vector3(0, 6.7, -6.2), Vector3(0, -0.35, -4.4)]
## Where people stand on deck: the helm, and a hand at the winch.
const HELM := Vector3(0.45, DECK, -4.55)
const FOREDECK := Vector3(-0.7, DECK, 2.6)
const GAFF_REST := Vector3(0, 0.26, 0)
const HOLD := Rect2(-0.65, -1.5, 1.3, 1.3)

const HULL: Array[Color] = [Color("#8a5a36", 0.0), Color("#7e5030", 0.0), Color("#94633d", 0.0)]
const FRESH: Array[Color] = [Color("#cfa66e", 0.0), Color("#c49a62", 0.0), Color("#d9b27c", 0.0)]
const TAR: Array[Color] = [Color("#2b2725", 0.0), Color("#322d2a", 0.0), Color("#262221", 0.0)]
const BLUE := Color("#3f638f", 0.0)
const FRAME := Color("#8a5c38", 0.0)
const FRAME_DARK := Color("#75492b", 0.0)
const RAIL := Color("#6d4429", 0.0)
const DARK := Color("#2a1f18", 0.0)
const MAST := ShipMesh.MAST
const ROPE := Color("#a88a5c", 0.0)
const DECK_COLORS := ShipMesh.DECK_COLORS
const PENNANT := Color("#2f55a4", 1.0)


## Half of the hull's width at a place, not cut into voxels (0 = outside of the hull).
static func side(y: float, z: float) -> float:
	var k := clampf((y - KEEL) / 2.7, 0.0, 1.0)
	var bow := lerpf(3.7, 5.65, pow(k, 0.6))
	var stern := lerpf(-4.75, -5.4, k)
	if z > bow or z < stern:
		return 0.0
	var w := 1.8
	if z > -0.5:
		w *= pow(1.0 - pow((z + 0.5) / (bow + 0.5), 2.4), 0.6)
	else:
		var t := (-0.5 - z) / 4.9
		w *= 1.0 - t * t * lerpf(0.8, 0.27, smoothstep(-0.9, 0.7, y))
	if y < 0.0:
		w *= sqrt(maxf(1.0 - pow(-y / 1.27, 2.2), 0.0))
	return maxf(w, 0.0)


static func half_width(y: float, z: float) -> float:
	var w := side(y, z)
	return maxf(roundf(w / V) * V, V) if w > 0.0 else 0.0


## Top of the rail: higher towards the bow, a little at the stern.
static func top(z: float) -> float:
	var up := 0.45 * pow(clampf((z - 0.5) / 5.0, 0.0, 1.0), 1.7) + 0.15 * smoothstep(-3.0, -5.0, z)
	return 1.5 + ceilf(up / V - 0.3) * V


static func _dice(i: int, k: int) -> float:
	return RegionGenerator.hash01(911, i, k)


static func _part(built: float, stage: int) -> float:
	return clampf(built - stage, 0.0, 1.0)


## The hull as far as it is built: 0 = nothing, 7 = ready (ShipOrder.STAGES).
static func hull(built := 7.0) -> ArrayMesh:
	var m := MeshBuilder.new()
	_spine(m, _part(built, 0), built > 5.3)
	if built > 1.0 and built < 6.0:
		_ribs(m, _part(built, 1), _part(built, 2))
	if built > 2.4 and built < 5.0:
		_battens(m, _part(built, 2))
	if built > 3.0:
		_shell(m, _part(built, 3) * 0.5 + _part(built, 4) * 0.5, _part(built, 5))
	if built > 2.6 and built < 6.0:
		_beams(m)
	if built > 5.0:
		_decks(m, _part(built, 5))
	if built > 5.55:
		_on_deck(m, _part(built, 5))
	return m.build()


## The keel, then the curved posts of the bow and the stern.
static func _spine(m: MeshBuilder, k: float, tarred: bool) -> void:
	var long := clampf(k * 2.0, 0.15, 1.0)
	m.box(Vector3(-0.13, FOOT, -4.9), Vector3(0.13, KEEL + 0.12, lerpf(-4.9, 3.6, long)), TAR[0] if tarred else FRAME_DARK, true)
	if k >= 0.6:
		var last := Vector3(0, KEEL - 0.05, 3.5)
		for i: int in range(1, 10):
			var y := KEEL + i * 0.355
			var p := Vector3(0, y, lerpf(3.7, 5.65, pow(clampf((y - KEEL) / 2.7, 0.0, 1.0), 0.6)) + 0.05)
			m.beam(last, p, 0.24, FRAME)
			last = p
	if k >= 0.8:
		m.beam(Vector3(0, FOOT + 0.1, -4.8), Vector3(0, 1.85, -5.42), 0.24, FRAME)


static func rib_places() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i: int in 17:
		out.append(-4.6 + i * 0.56)
	return out


## Every second rib in the first stage, from the stern to the bow, the others in the next.
static func _ribs(m: MeshBuilder, first: float, second: float) -> void:
	var places := rib_places()
	for i: int in places.size():
		var k := first if i % 2 == 0 else second * 1.7
		if (i + 1) / float(places.size()) > k + 0.02:
			continue
		var z := places[i]
		var c := FRAME if i % 2 == 0 else FRAME.lightened(0.05)
		for s: int in [-1, 1]:
			var last := Vector3(0, KEEL + 0.06, z)
			for j: int in 10:
				var y := KEEL + 0.03 + pow(j / 9.0, 1.35) * (top(z) - KEEL + 0.12)
				var w := maxf(side(minf(y, 1.45), z) - 0.13, 0.05)
				var p := Vector3(s * w, y, z)
				if p.distance_to(last) > 0.12:
					m.beam(last, p, 0.13, c)
					last = p


## Long thin laths along the ribs.
static func _battens(m: MeshBuilder, k: float) -> void:
	var rows: Array[float] = [-0.85, -0.3, 0.25, 0.8, 1.35]
	for r: int in rows.size():
		if 0.4 + r * 0.12 > k:
			continue
		for s: int in [-1, 1]:
			var last := Vector3.INF
			for i: int in 23:
				var z := -5.0 + i * 0.48
				var w := side(rows[r], z)
				if w <= 0.0:
					continue
				var p := Vector3(s * w, rows[r] + (top(z) - 1.5) * (r / 4.0), z)
				if last != Vector3.INF:
					m.beam(last, p, 0.07, FRESH[r % 3])
				last = p


## Beams across, on which the deck will lie.
static func _beams(m: MeshBuilder) -> void:
	for z: float in rib_places():
		var w := side(DECK - 0.1, z) - 0.1
		if w > 0.2 and not (z > HOLD.position.y - 0.1 and z < HOLD.end.y + 0.1):
			m.box(Vector3(-w, DECK - 0.17, z - 0.06), Vector3(w, DECK - 0.03, z + 0.06), FRAME, true)


## The planking: share = how much of its height is on, paint = how far tar and paint have come up.
static func _shell(m: MeshBuilder, share: float, paint: float) -> void:
	const FROM := -37
	const TO := 39
	var rows := roundi((2.1 - KEEL) / V)
	var laid := ceili(share * 19.0) if share < 1.0 else rows
	var below := PackedFloat32Array()
	below.resize(TO - FROM + 1)
	for r: int in rows + 1:
		var y := KEEL + r * V
		var here := PackedFloat32Array()
		for i: int in range(FROM, TO + 1):
			var z := (i + 0.5) * V
			here.append(half_width(y + V * 0.5, z) if y + 0.01 < top(z) and r < laid else 0.0)
		var color := _plank(y, r, paint)
		var start := 0
		for k: int in here.size():
			var w := here[k]
			var z := (FROM + k) * V
			if k + 1 == here.size() or here[k + 1] != w:
				if w > 0.0:
					var z0 := (FROM + start) * V
					var z1 := z + V
					for s: int in [-1, 1]:
						m.quad(Vector3(s * w, y, z0), Vector3(s * w, y, z1), Vector3(s * w, y + V, z1), Vector3(s * w, y + V, z0), Vector3(s, 0, 0), color)
						if y + 0.01 > DECK and paint > 0.0:  # the inner side of the rail
							m.quad(Vector3(s * (w - V), y, z0), Vector3(s * (w - V), y, z1), Vector3(s * (w - V), y + V, z1), Vector3(s * (w - V), y + V, z0), Vector3(-s, 0, 0), RAIL)
				start = k + 1
			var next := here[k + 1] if k + 1 < here.size() else 0.0
			if next != w:
				var wide := maxf(w, next)
				var narrow := minf(w, next)
				# the rail goes round the deck; only the ends of the ship are closed
				var ends := side(y, (FROM + (k + 1 if next == 0.0 else k) + 0.5) * V) <= 0.0
				if y + 0.01 > DECK and (narrow > 0.0 or not ends):
					narrow = maxf(narrow, wide - V)
				elif y + 0.01 > DECK and paint > 0.0:
					var inner := z + V + (0.05 if next > w else -0.05)
					for s: int in [-1, 1]:
						m.quad(Vector3(0, y, inner), Vector3(s * wide, y, inner), Vector3(s * wide, y + V, inner), Vector3(0, y + V, inner), Vector3(0, 0, 1 if next > w else -1), RAIL)
				for s: int in [-1, 1]:
					m.quad(Vector3(s * narrow, y, z + V), Vector3(s * wide, y, z + V), Vector3(s * wide, y + V, z + V), Vector3(s * narrow, y + V, z + V),
						Vector3(0, 0, 1 if w > next else -1), color)
			var under := below[k]
			if under != w:
				var wide := maxf(w, under)
				var narrow := maxf(minf(w, under), wide - V if under > w and w == 0.0 else 0.0)
				for s: int in [-1, 1]:
					m.quad(Vector3(s * narrow, y, z), Vector3(s * wide, y, z), Vector3(s * wide, y, z + V), Vector3(s * narrow, y, z + V),
						Vector3.UP if under > w else Vector3.DOWN, _rail_color(paint) if y > 1.3 else color)
		below = here


static func _rail_color(paint: float) -> Color:
	return RAIL if paint > 0.6 else FRESH[1]


static func _plank(y: float, row: int, paint: float) -> Color:
	# the colour comes up from the keel
	if (y - KEEL) / 2.8 > paint * 1.05 - 0.02 and paint < 1.0:
		return FRESH[row % 3]
	if y < 0.05:
		return TAR[row % 3]
	if y > 1.04 and y < 1.21:
		return BLUE
	return HULL[row % 3]


static func _decks(m: MeshBuilder, k: float) -> void:
	var far := lerpf(-5.3, 5.4, clampf(k * 2.2, 0.0, 1.0))
	for i: int in range(-36, 37):
		var z := (i + 0.5) * V
		if z > far:
			break
		var w := half_width(DECK + 0.05, z) - V
		if w <= 0.0:
			continue
		var x := -w
		while x < w - 0.01:
			var to := minf((floorf(x / 0.3 + 0.001) + 1.0) * 0.3, w)
			var c := DECK_COLORS[absi(hash(Vector2i(roundi(floorf(x / 0.3 + 0.001)), floori((i + 200) / 14.0)))) % 3]
			var middle := (x + to) * 0.5
			if not HOLD.has_point(Vector2(middle, z)):
				m.quad(Vector3(x, DECK, i * V), Vector3(to, DECK, i * V), Vector3(to, DECK, (i + 1) * V), Vector3(x, DECK, (i + 1) * V), Vector3.UP, c)
			x = to


static func _on_deck(m: MeshBuilder, k: float) -> void:
	var lo := Vector3(HOLD.position.x, 0, HOLD.position.y)
	var hi := Vector3(HOLD.end.x, 0, HOLD.end.y)
	# the hold: its frame, dark sides and the floor well above the water
	m.box(Vector3(lo.x, 0.3, lo.z), Vector3(hi.x, 0.36, hi.z), DARK)
	for s: int in [-1, 1]:
		var x := lo.x if s < 0 else hi.x
		m.quad(Vector3(x, 0.3, lo.z), Vector3(x, 0.3, hi.z), Vector3(x, DECK, hi.z), Vector3(x, DECK, lo.z), Vector3(-s, 0, 0), RAIL.darkened(0.35))
		var z := lo.z if s < 0 else hi.z
		m.quad(Vector3(lo.x, 0.3, z), Vector3(hi.x, 0.3, z), Vector3(hi.x, DECK, z), Vector3(lo.x, DECK, z), Vector3(0, 0, -s), RAIL.darkened(0.45))
		m.box(Vector3(minf(x, x + s * 0.15), DECK - 0.02, lo.z - 0.15), Vector3(maxf(x, x + s * 0.15), DECK + 0.2, hi.z + 0.15), RAIL)
		m.box(Vector3(lo.x, DECK - 0.02, minf(z, z + s * 0.15)), Vector3(hi.x, DECK + 0.2, maxf(z, z + s * 0.15)), RAIL)
	if k < 0.7:
		return
	# the cabin with its door to the stern, windows and a lantern
	var c := Rect2(-0.8, -3.75, 1.6, 1.65)
	m.box(Vector3(c.position.x, DECK, c.position.y), Vector3(c.end.x, DECK + 1.0, c.end.y), HULL[2])
	for i: int in 6:
		var x := c.position.x + 0.1 + i * 0.27
		m.box(Vector3(x, DECK, c.end.y), Vector3(x + 0.03, DECK + 1.0, c.end.y + 0.02), RAIL)
	m.box(Vector3(c.position.x - 0.12, DECK + 1.0, c.position.y - 0.12), Vector3(c.end.x + 0.12, DECK + 1.12, c.end.y + 0.12), RAIL, true)
	m.box(Vector3(c.position.x + 0.05, DECK + 1.12, c.position.y), Vector3(c.end.x - 0.05, DECK + 1.22, c.end.y), HULL[0])
	m.box(Vector3(-0.32, DECK, c.position.y - 0.03), Vector3(0.32, DECK + 0.88, c.position.y), RAIL.darkened(0.25))
	for s: int in [-1, 1]:
		var x := s * 0.8
		m.box(Vector3(x - 0.04, DECK + 0.4, -3.2), Vector3(x + 0.04, DECK + 0.8, -2.7), RAIL)
		m.box(Vector3(x - 0.055, DECK + 0.47, -3.12), Vector3(x + 0.055, DECK + 0.73, -2.78), ShipMesh.LIGHT)
	m.box(Vector3(0.45, DECK + 1.22, -2.5), Vector3(0.65, DECK + 1.45, -2.3), ShipMesh.LIGHT)
	m.box(Vector3(0.42, DECK + 1.45, -2.53), Vector3(0.68, DECK + 1.52, -2.27), DARK)
	# the rudder with blue irons and the tiller
	m.box(Vector3(-0.08, -1.25, -5.95), Vector3(0.08, 1.7, -5.45), HULL[1], true)
	for y: float in [-0.7, 0.3, 1.2]:
		m.box(Vector3(-0.1, y, -5.8), Vector3(0.1, y + 0.1, -5.3), BLUE, true)
	m.beam(Vector3(0, 1.75, -5.75), Vector3(0.05, 1.85, -4.35), 0.12, RAIL)
	if k < 0.85:
		return
	# the winch, with the rope for the nets
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.62 - 0.08, DECK, 3.2), Vector3(s * 0.62 + 0.08, DECK + 0.72, 3.6), FRAME_DARK)
		m.box(Vector3(s * 0.75 - 0.03, DECK + 0.32, 3.15), Vector3(s * 0.75 + 0.03, DECK + 0.4, 3.65), DARK, true)
	for part: Array in [[0.22, 0.3, ROPE], [0.3, 0.22, ROPE.darkened(0.12)]]:
		m.box(Vector3(-0.52, DECK + 0.38 - part[0], 3.4 - part[1]), Vector3(0.52, DECK + 0.38 + part[0], 3.4 + part[1]), part[2], true)
	# a barrel and a coil of rope
	m.box(Vector3(0.95, DECK, -1.9), Vector3(1.35, DECK + 0.55, -1.5), HULL[2])
	m.box(Vector3(0.92, DECK + 0.12, -1.93), Vector3(1.38, DECK + 0.2, -1.47), DARK)
	m.box(Vector3(-1.3, DECK, -1.4), Vector3(-0.9, DECK + 0.12, -1.0), ROPE)
	m.box(Vector3(-1.2, DECK + 0.12, -1.3), Vector3(-1.0, DECK + 0.13, -1.1), DARK)


# --- mast and sails ------------------------------------------------------------------------------------------

## k: 0..1 how much of it stands.
static func rigging(k := 1.0) -> ArrayMesh:
	var m := MeshBuilder.new()
	var high := lerpf(3.0, MAST_TOP, clampf(k * 2.5, 0.0, 1.0))
	m.box(Vector3(-0.15, DECK, MAST_Z - 0.15), Vector3(0.15, minf(high, 6.6), MAST_Z + 0.15), MAST)
	if high > 6.6:
		m.box(Vector3(-0.1, 6.6, MAST_Z - 0.1), Vector3(0.1, high, MAST_Z + 0.1), MAST)
	m.box(Vector3(-0.3, DECK, MAST_Z - 0.3), Vector3(0.3, DECK + 0.14, MAST_Z + 0.3), FRAME_DARK)
	for y: float in [1.9, 4.2, 6.4]:
		if y < high:
			m.box(Vector3(-0.19, y, MAST_Z - 0.19), Vector3(0.19, y + 0.1, MAST_Z + 0.19), ROPE, true)
	if k >= 0.45:
		m.beam(Vector3(0, 1.5, 4.3), JIB[0] + Vector3(0, 0.02, 0.25), 0.2, MAST)
	if k >= 0.6:
		for s: int in [-1, 1]:
			for i: int in 3:
				var foot := Vector3(s * (side(1.3, MAST_Z - 0.8 + i * 0.5) + 0.04), 1.35, MAST_Z - 0.8 + i * 0.5)
				m.beam(foot, Vector3(s * 0.12, 7.6, MAST_Z - 0.05), 0.05, ROPE)
				m.box(foot - Vector3(0.05, 0.1, 0.07), foot + Vector3(0.05, 0.22, 0.07), FRAME_DARK, true)
	if k >= 0.75:
		m.beam(JIB[0], JIB[0] + JIB[1], 0.05, ROPE)
		m.beam(STAYSAIL[0], STAYSAIL[0] + STAYSAIL[1], 0.05, ROPE)
		m.beam(Vector3(0, 2.4, 7.4), Vector3(0, 0.3, 5.0), 0.05, ROPE)
	return m.build()


## The beam under the big sail, from the mast along -z (turns with the sail).
static func boom() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.beam(Vector3(0, -0.12, 0.1), Vector3(0, 0.27, -5.9), 0.16, ShipMesh.YARD)
	return m.build()


static func gaff() -> ArrayMesh:
	var m := MeshBuilder.new()
	m.beam(Vector3(0, 0, 0.1), Vector3(0, 0, -4.4), 0.14, ShipMesh.YARD)
	return m.build()


static func mainsail() -> ArrayMesh:
	return ShipMesh._sheet([THROAT, PEAK, Vector3(0, 0.34, -5.5), Vector3.ZERO], 0.4)


## The big sail taken in: a thick roll along the boom, tied with ropes (in the boom's space).
static func rolled_main() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in 10:
		var z := -0.35 - i * 0.5
		var y := lerpf(0.05, 0.36, i / 10.0)
		var r := lerpf(0.23, 0.13, i / 10.0)
		var c := Color(ShipMesh.CLOTH[i % 3], 0.0)
		m.box(Vector3(-r, y, z - 0.5), Vector3(r, y + r * 1.5, z), c)
		m.box(Vector3(-r * 0.7, y + r * 1.5, z - 0.46 - 0.03 * (i % 2)), Vector3(r * 0.75, y + r * 1.9, z - 0.02), c.darkened(0.06))
		m.box(Vector3(r * (1.0 if i % 2 else -1.25), y + 0.03, z - 0.4), Vector3(r * (1.25 if i % 2 else -1.0), y + r, z - 0.1), c.darkened(0.04))
		if i % 2:
			m.box(Vector3(-r - 0.03, y - 0.14, z - 0.05), Vector3(r + 0.03, y + r * 1.9 + 0.02, z + 0.03), ShipMesh.ROPE)
	return m.build()


## The big sail folded onto its boom.
static func furled_main() -> Basis:
	return Basis(Vector3(0.8, 0, 0), Vector3(0, 0.07, 0), Vector3(0, -0.065, 1))


static func headsail(corners: Array[Vector3]) -> ArrayMesh:
	return ShipMesh._sheet([Vector3.ZERO, corners[1], corners[2], corners[2] * 0.06], 0.35)


## A sail before the mast rolled up along its stay: the stay stays, the back corner comes to it.
static func furled_head(corners: Array[Vector3]) -> Basis:
	var a := corners[1]
	var c := corners[2]
	var ahead := a.normalized()
	var to := a * 0.42 + Vector3(0, -ahead.z, ahead.y) * -0.16
	# the map that keeps a and sends c to `to`
	var det := a.y * c.z - c.y * a.z
	var y := (a * c.z - to * a.z) / det
	var z := (to * a.y - a * c.y) / det
	return Basis(Vector3(0.35, 0, 0), y, z)


## A pennant flying along -z from the mast's top.
static func pennant() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in 9:
		var z := -i * 0.15
		var half := lerpf(0.28, 0.16, i / 8.0)
		for part: int in 2:
			var a := 0.0 if part == 0 else -half
			if i >= 7:
				a = 0.08 if part == 0 else -half
			m.quad(Vector3(0, a, z), Vector3(0, half if part == 0 else (0.0 if i < 7 else -0.08), z), Vector3(0, half if part == 0 else (0.0 if i < 7 else -0.08), z - 0.15), Vector3(0, a, z - 0.15), Vector3.RIGHT, PENNANT)
	return m.build()


## Foam along the waterline, lying on the water.
static func foam() -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in range(-36, 36):
		var z := i * V
		var w := half_width(0.05, z + V * 0.5)
		if w <= 0.0:
			continue
		var wide := 0.12 + 0.16 * _dice(i, 1)
		for s: int in [-1, 1]:
			m.quad(Vector3(s * (w - V), 0, z), Vector3(s * (w + wide), 0, z), Vector3(s * (w + wide), 0, z + V), Vector3(s * (w - V), 0, z + V), Vector3.UP, Color(0.93, 0.98, 0.97, 0.75))
	return m.build()


## The part of a plank on the bow for the ship's name: its middle and direction on one side (s = 1 or -1), in the ship's space.
static func name_board(s: int) -> Transform3D:
	var a := Vector3(s * (side(1.3, 2.4) + 0.16), 1.42, 2.4)
	var b := Vector3(s * (side(1.3, 4.2) + 0.16), 1.5, 4.2)
	var ahead := (b - a).normalized()
	# the text runs towards the stern on its right side, towards the bow on its left
	var right := -ahead if s > 0 else ahead
	return Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)).orthonormalized(), (a + b) * 0.5)


static func boards() -> ArrayMesh:
	var m := MeshBuilder.new()
	for s: int in [-1, 1]:
		var at := name_board(s)
		var plank := MeshBuilder.new()
		plank.box(Vector3(-0.95, -0.17, -0.12), Vector3(0.95, 0.17, 0.0), FRAME_DARK, true)
		m.append(plank, at)
	return m.build()
